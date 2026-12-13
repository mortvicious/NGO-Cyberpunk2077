// Enemy tactics: evasive approach (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: an enemy closing on V ran straight down her sights. Much Better AI's sidesteps only happen while an enemy
// is standing and strafing, the game's own "dodge out of her aim" is for melee enemies and its trigger is not
// part of an approach, and the game zeroes its route-bending for every approach move.
//
// Two pieces, each with its own switch (Settings -> Mods -> NGO - Enemy Tactics -> Evasive approach):
//
// 1. Sidestep under the crosshair. Three times a second, the enemy V has her crosshair on is looked at. If it is
//    one of the squad, in the open, running at her from 6-45 m away - or (since 2026-12-01 21:30, "they hold still
//    too long") standing or strafing 4-45 m away with the crosshair on it for evadeReact seconds - and has not
//    sidestepped for evadeRest seconds, it is asked to dodge with the game's sidestep event - the same one Much
//    Better AI's threat hops use ("CarDodgeOpportunity": the dive an NPC does out of a car's way, about 2 m; the
//    Kerenzikov version for Kerenzikov users). The dodge itself, its direction and whether there is room are the
//    game's. At most one enemy every evadeGap seconds, so a whole squad does not hop in step.
//    Until 21:30 the game's in-place bullet dodge was tried first: that one moves nobody, and the game already plays
//    it by itself when V fires at a Kerenzikov user. The log counts whether a standing enemy really moved.
//
// 2. Curved approach. When a melee enemy starts a sprint at V from more than 12 m (Melee.reds), or a gunman
//    is sent running or sprinting at her by the gait mix, the route is given a patch of expensive ground a little
//    to one side of the middle of the straight line - the game's own route-cost circle, which it uses for
//    keeping away from threats and switches off for approaches. The cheap way is then round the other side:
//    an arc instead of a line, left for some enemies and right for others. It is a cost, not a wall: where
//    there is only one way, they take it.
//
// What this is not: moving from cover to cover. The game gives scripts no way to ask for the cover spots near
// a point; only its own cover selection knows them.
// Both pieces only touch enemies that are moving on V. Not touched: the maimed, enemies in cover, enemies on a
// flank order (Flank.reds) or told to throw (Grenade.reds).
// Counted in EnemyTactics\tactics_log.txt ("sidesteps N, curved approaches N").

public class LFEvadeTick extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.EvadeTick(this.gen);
        }
    }
}

public abstract class LFEvade {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }

    // Three times a second in a fight: the enemy under V's crosshair.
    // Since 2026-12-01 21:30 not only runners: an enemy standing or strafing under the crosshair dives aside too, once
    // the crosshair has rested on it for evadeReact seconds (it sees the muzzle come round - no dive at a glance).
    // Always the dive (it moves them; Kerenzikov users get its Kerenzikov version, quicker), never the in-place
    // bullet dodge: that one the game already plays by itself when V fires at an enemy with a Kerenzikov, and the
    // player wants it a little rarer, not more often (its rest is StrafeTuning's "Kerenzikov stand-still dodge rest").
    public static func Look(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        LFEvade.Settle(sys, now);
        let game: GameInstance = player.GetGame();
        let npc: ref<NPCPuppet> = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, true, false) as NPCPuppet;
        if !IsDefined(npc) || !npc.IsAttached() {
            sys.lfAimOn = false;
            return;
        }
        let id: EntityID = npc.GetEntityID();
        if !sys.lfAimOn || !Equals(id, sys.lfAimId) {
            sys.lfAimOn = true;
            sys.lfAimId = id;
            sys.lfAimSince = now;
        }
        if now < sys.evadeNext || now < npc.m_lfHopNext {
            return;
        }
        // one of the squad the last look counted (alive, hostile, in the fight, not maimed)
        if !ArrayContains(sys.alive, id) {
            return;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let to: Vector4 = player.GetWorldPosition();
        let dx: Float = to.X - from.X;
        let dy: Float = to.Y - from.Y;
        let distance: Float = SqrtF(dx * dx + dy * dy);
        // running, and towards her
        let speed: Vector4 = npc.GetVelocity();
        let running: Bool = speed.X * speed.X + speed.Y * speed.Y >= 6.0 && speed.X * dx + speed.Y * dy > 0.0;
        if running {
            // (2026-12-05 21:30) not a charging brawler: a dive costs it the ground it just made (Rush.reds)
            if !sys.evadeHop || distance < 6.0 || distance > 45.0 || LFRush.Brawler(npc) {
                return;
            }
        } else {
            if !sys.evadeAim || distance < 4.0 || distance > 45.0 || now - sys.lfAimSince < sys.evadeReact {
                return;
            }
        }
        if AICoverHelper.IsCurrentlyInCover(npc) || LFOrders.Busy(sys, npc) {   // (Orders.reds; a dive cancelled a flash throw)
            return;
        }
        npc.m_lfHopNext = now + sys.evadeRest + RandRangeF(0.0, 1.0);
        sys.evadeNext = now + sys.evadeGap;
        let hop: ref<StimuliEvent> = new StimuliEvent();
        hop.name = n"CarDodgeOpportunity";
        npc.QueueEvent(hop);
        sys.CountHop();
        if !running {
            // did it move? looked at again 1.2 s later (a standing enemy that is 1 m or more away from where it stood)
            ArrayPush(sys.lfHopNpc, npc);
            ArrayPush(sys.lfHopPos, from);
            ArrayPush(sys.lfHopAt, now);
        }
    }

    // the standing enemies told to dive: moved or not, 1.2 s later
    private static func Settle(sys: ref<LFBreach>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.lfHopAt) - 1;
        while i >= 0 {
            if now - sys.lfHopAt[i] >= 1.2 {
                let npc: ref<NPCPuppet> = sys.lfHopNpc[i];
                if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                    let p: Vector4 = npc.GetWorldPosition();
                    let q: Vector4 = sys.lfHopPos[i];
                    if SqrtF((p.X - q.X) * (p.X - q.X) + (p.Y - q.Y) * (p.Y - q.Y)) >= 1.0 {
                        sys.lfHopMoved += 1;
                    } else {
                        sys.lfHopStill += 1;
                    }
                }
                ArrayErase(sys.lfHopNpc, i);
                ArrayErase(sys.lfHopPos, i);
                ArrayErase(sys.lfHopAt, i);
            }
            i -= 1;
        }
    }

    public static func Reset(sys: ref<LFBreach>) -> Void {
        sys.lfAimOn = false;
        ArrayClear(sys.lfHopNpc);
        ArrayClear(sys.lfHopPos);
        ArrayClear(sys.lfHopAt);
    }

    // for the gait line, after "sidesteps N"
    public static func Line(sys: ref<LFBreach>) -> String {
        return " (standing: " + IntToString(sys.lfHopMoved) + " moved / " + IntToString(sys.lfHopStill) + " did not)";
    }

    // An approach of more than 12 m: expensive ground a little to one side of the middle of the straight line.
    public static func Bend(sys: ref<LFBreach>, npc: ref<NPCPuppet>, target: wref<GameObject>, policy: ref<MovePolicies>) -> Void {
        if !sys.evadeBend {
            return;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let to: Vector4 = target.GetWorldPosition();
        let dx: Float = to.X - from.X;
        let dy: Float = to.Y - from.Y;
        let distance: Float = SqrtF(dx * dx + dy * dy);
        if distance < 12.0 {
            return;
        }
        if npc.m_lfBendSide == 0 {
            npc.m_lfBendSide = RandF() < 0.5 ? -1 : 1;
        }
        let radius: Float = ClampF(distance * 0.25, 4.0, 7.0);
        let side: Float = Cast<Float>(npc.m_lfBendSide) * radius * 0.5;
        let patch: ref<NavigationCostModCircle> = new NavigationCostModCircle();
        patch.pos = new Vector4(from.X + dx * 0.5 - dy / distance * side, from.Y + dy * 0.5 + dx / distance * side, from.Z + (to.Z - from.Z) * 0.5, 1.0);
        patch.range = radius;
        patch.cost = 4.0;
        policy.SetCostModCircle(patch);
        sys.CountBend();
    }
}

@addField(NPCPuppet)
public let m_lfHopNext: Float;

// the enemy under the crosshair, and since when (for evadeReact); the standing ones told to dive, to see if they moved
@addField(LFBreach)
public let lfAimOn: Bool;

@addField(LFBreach)
public let lfAimId: EntityID;

@addField(LFBreach)
public let lfAimSince: Float;

@addField(LFBreach)
public let lfHopNpc: array<wref<NPCPuppet>>;

@addField(LFBreach)
public let lfHopPos: array<Vector4>;

@addField(LFBreach)
public let lfHopAt: array<Float>;

@addField(LFBreach)
public let lfHopMoved: Int32;

@addField(LFBreach)
public let lfHopStill: Int32;

@addField(NPCPuppet)
public let m_lfBendSide: Int32;

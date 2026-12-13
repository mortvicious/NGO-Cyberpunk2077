// Enemy tactics: kill-zone memory (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// The squad learns where its people die. When zoneDeaths of them go down within zoneRadius metres of each
// other inside zoneWindow seconds, that spot is a kill zone for zoneLock seconds:
//   - every enemy whose straight way to V runs through the zone holds: it is not sent in a breach or a punish
//     push, a mark it already has is taken off, and it carries BaseStatusEffect.LF_Wary
//     (r6\tweaks\LocalFixes\breach.yaml), which MBAIBridge\init.lua wires into the game's catch-up and into
//     Enemies of NC's push out of cover as "not while wary";
//   - enemies who can reach V another way are still sent, so the next push comes from somewhere else.
// "Straight way" is a straight line on the ground, not the path the enemy would walk: a zone in a doorway
// blocks whoever stands behind that doorway, which is the case this is for.
// How deaths are seen: once a second the fighters of the last look are compared with this one; whoever is
// missing and is dead, defeated or unconscious went down where it lies.
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Kill-zone memory.

public abstract class LFKillZone {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Hot(sys: ref<LFBreach>, now: Float) -> Bool {
        return sys.zoneOn && now < sys.zoneUntil;
    }

    // does the straight way from an enemy to V run through the zone?
    public static func Blocks(sys: ref<LFBreach>, from: Vector4, to: Vector4, now: Float) -> Bool {
        if !LFKillZone.Hot(sys, now) {
            return false;
        }
        // (2026-12-02 21:50, cross-check) two who fell right next to V close no approach: every line to V would pass
        // through it and the whole side would hold - the squad went passive after V killed two rushers up close
        let zx: Float = sys.zoneCenter.X - to.X;
        let zy: Float = sys.zoneCenter.Y - to.Y;
        let near: Float = sys.zoneRadius + 3.0;
        if zx * zx + zy * zy <= near * near {
            return false;
        }
        let ax: Float = to.X - from.X;
        let ay: Float = to.Y - from.Y;
        let len2: Float = ax * ax + ay * ay;
        if len2 < 1.0 {
            return false;
        }
        let t: Float = ((sys.zoneCenter.X - from.X) * ax + (sys.zoneCenter.Y - from.Y) * ay) / len2;
        if t <= 0.0 || t >= 1.0 {
            return false;
        }
        let dx: Float = from.X + ax * t - sys.zoneCenter.X;
        let dy: Float = from.Y + ay * t - sys.zoneCenter.Y;
        let reach: Float = sys.zoneRadius + 1.5;
        return dx * dx + dy * dy <= reach * reach;
    }

    // once a second: who went down since the last look, and does that make a kill zone
    public static func Track(sys: ref<LFBreach>, game: GameInstance, aliveNow: array<EntityID>, now: Float) -> Void {
        if !sys.zoneOn {
            ArrayClear(sys.deathPos);
            ArrayClear(sys.deathAt);
            sys.zoneUntil = 0.0;
            return;
        }
        let i: Int32 = ArraySize(sys.deathAt) - 1;
        while i >= 0 {
            if now - sys.deathAt[i] > sys.zoneWindow {
                ArrayErase(sys.deathAt, i);
                ArrayErase(sys.deathPos, i);
            }
            i -= 1;
        }
        for id in sys.alive {
            if !ArrayContains(aliveNow, id) {
                let body: ref<ScriptedPuppet> = GameInstance.FindEntityByID(game, id) as ScriptedPuppet;
                // (a body that has already left the world is not asked anything: it does not count)
                if IsDefined(body) && body.IsAttached() && (body.IsDead() || ScriptedPuppet.IsDefeated(body) || ScriptedPuppet.IsUnconscious(body) || LFWounded.Maimed(sys, body)) {
                    let where: Vector4 = body.GetWorldPosition();
                    let near: Int32 = 1;
                    for earlier in sys.deathPos {
                        let dx: Float = earlier.X - where.X;
                        let dy: Float = earlier.Y - where.Y;
                        if dx * dx + dy * dy <= sys.zoneRadius * sys.zoneRadius {
                            near += 1;
                        }
                    }
                    ArrayPush(sys.deathPos, where);
                    ArrayPush(sys.deathAt, now);
                    if near >= sys.zoneDeaths && now >= sys.zoneUntil {
                        sys.zoneCenter = where;
                        sys.zoneUntil = now + sys.zoneLock;
                        ArrayClear(sys.deathPos);
                        ArrayClear(sys.deathAt);
                        sys.Event("kill zone: " + IntToString(near) + " went down within " + IntToString(RoundF(sys.zoneRadius)) + " m of each other - that approach is closed for "
                            + IntToString(RoundF(sys.zoneLock)) + " s (whoever stands behind it holds; the others may still be sent)");
                    }
                }
            }
        }
    }
}

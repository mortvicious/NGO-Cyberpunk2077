// Enemy tactics: reload discipline (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// The game lets an enemy reload once its magazine is under half and its burst is over. A squad that opened fire
// together therefore runs low together, and reloads together - the silence V waits for.
//
// This module makes the squad use its quiet moments instead. Once a second, while nobody of the squad is
// reloading: the one enemy that does NOT have V in sight, is in cover or standing still (Settled below), and has
// the emptiest magazine among those between half
// and reloadBelow (80 %) full gets the marker BaseStatusEffect.LF_ReloadNow, and tops up now. One at a time, with
// reloadRest seconds between two of them, so their magazines drift apart: when V shows herself again most of them
// are full, and the ones that are not are not empty at the same moment.
//
// How: MBAIBridge\init.lua adds "carries the marker" to the game's own "magazine under half" check
// (Condition.AmmoCountBelowHalf - every reload of every archetype, in and out of cover, asks it, and no installed
// mod rewrites it), so the reload itself is the game's own action, animation and squad ticket. The marker comes
// off the moment the reload starts (the wrap below), or by itself after 2.5 s.
// What it does not do: stop two enemies that are both under half from reloading together - an enemy with an empty
// gun that is not allowed to reload just stands there, which is worse.
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Reload discipline.

public abstract class LFReload {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua, which only then wires the marker in)
    public static func Hooked() -> Bool {
        return true;
    }

    public static func IsReloading(npc: ref<NPCPuppet>) -> Bool {
        return Equals(npc.GetUpperBodyStateFromBlackboard(), gamedataNPCUpperBodyState.Reload);
    }

    // How full the gun in hand is, 0..1; -1 = no gun (melee, fists, nothing) or the game does not count its rounds
    public static func Magazine(npc: ref<NPCPuppet>) -> Float {
        let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(npc);
        if !IsDefined(weapon) || !weapon.IsAttached() || WeaponObject.IsMelee(weapon.GetItemID()) {
            return -1.0;
        }
        if WeaponObject.GetMagazineCapacity(weapon) == 0u {
            return -1.0;
        }
        return WeaponObject.GetMagazinePercentage(weapon);
    }

    // In cover, or standing still. The game reloads nobody who is on the move (its weapon handling stops at "is
    // sprinting" before it reaches the reload), and an enemy that cannot see V is usually on its way to her: in
    // the session of 2026-12-01 16:36, 13 were told to top up and 2 did. Only the settled ones are told now.
    public static func Settled(npc: ref<NPCPuppet>) -> Bool {
        return AICoverHelper.IsCurrentlyInCover(npc) || Vector4.Length2D(npc.GetVelocity()) < 0.5;
    }

    // Called once a second by Breach.reds with what its look found: how many of the squad are reloading, and the
    // enemy that could top up (the emptiest magazine between half and reloadBelow among those who do not see V).
    public static func Stagger(sys: ref<LFBreach>, fighters: Int32, reloading: Int32, pick: ref<NPCPuppet>, now: Float) -> Void {
        if !sys.reloadOn || fighters < 2 || reloading > 0 || now < sys.reloadNext || !IsDefined(pick) || !pick.IsAttached() {
            return;
        }
        StatusEffectHelper.ApplyStatusEffect(pick, t"BaseStatusEffect.LF_ReloadNow");
        sys.reloadNext = now + sys.reloadRest;
        sys.CountTopUp();
    }
}

// the reload has started: the marker has done its work (left on, it would start a second reload on a full magazine)
@wrapMethod(AISubActionReloadWeapon_Record_Implementation)
public final static func Activate(context: ScriptExecutionContext, record: wref<AISubActionReloadWeapon_Record>) -> Void {
    wrappedMethod(context, record);
    let owner: ref<GameObject> = ScriptExecutionContext.GetOwner(context);
    if IsDefined(owner) && owner.IsAttached() && StatusEffectSystem.ObjectHasStatusEffect(owner, t"BaseStatusEffect.LF_ReloadNow") {
        StatusEffectHelper.RemoveStatusEffect(owner, t"BaseStatusEffect.LF_ReloadNow");
        // counted once per reload: the reload has a part for each hand, and the marker is still on when the second
        // one starts in the same moment (session of 2026-12-01 16:14: "9 told / 12 started")
        let npc: ref<NPCPuppet> = owner as NPCPuppet;
        let sys: ref<LFBreach> = LFBreach.Get(owner.GetGame());
        if IsDefined(sys) && IsDefined(npc) {
            let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(owner.GetGame()));
            if now - npc.m_lfTopUpAt > 2.0 || now < npc.m_lfTopUpAt {
                npc.m_lfTopUpAt = now;
                sys.CountTopUpDone();
            }
        }
    }
}

@addField(NPCPuppet)
public let m_lfTopUpAt: Float;

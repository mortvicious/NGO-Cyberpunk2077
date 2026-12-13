// Smart-gun evasion for V (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: Immersive Shooting AI decides that an enemy smart weapon ALWAYS hits when the shooter can see any part of V
// (its 25 % "Smart Weapons Miss Chance" only applies while V is behind cover), and HARDCORE 22 makes those rounds
// hit hard - so V's movement did nothing against smart guns.
// What: the game's own smart rounds (sampleSmartBullet) read the target's SmartTargetingDisruptionProbability as
// they close in; on a successful roll they veer off or pass through. While V dodges, air-dashes or slides she gets
// that stat for Window() seconds: time the dodge as the rounds arrive and most of them miss. Ordinary guns are not
// affected, and nothing changes while V stands or walks. The modifier is added and removed the way the game's own
// dodge adds its IsDodging flag (RPGManager.CreateStatModifier + StatsSystem.AddModifier / RemoveModifier).
// Tuning: Chance() and Window() below (a change needs dev_tools\deploy_reds_checked.py and a game restart).

public abstract class LFSmartEvade {
    // share of arriving smart rounds that lose V during the window (0..1; the game clamps the stat to 0..1)
    public static func Chance() -> Float {
        return 0.85;
    }

    // seconds from the start of a dodge, air dash or slide
    public static func Window() -> Float {
        return 1.0;
    }

    public static func Start(owner: ref<GameObject>) -> Void {
        let player: ref<PlayerPuppet> = owner as PlayerPuppet;
        if !IsDefined(player) {
            return;
        }
        if !IsDefined(player.m_lfSmartEvadeMod) {
            player.m_lfSmartEvadeMod = RPGManager.CreateStatModifier(gamedataStatType.SmartTargetingDisruptionProbability, gameStatModifierType.Additive, LFSmartEvade.Chance());
            GameInstance.GetStatsSystem(player.GetGame()).AddModifier(Cast<StatsObjectID>(player.GetEntityID()), player.m_lfSmartEvadeMod);
        }
        // a new dodge inside the window extends it; only the newest timer ends it
        player.m_lfSmartEvadeGen += 1;
        let done: ref<LFSmartEvadeEnd> = new LFSmartEvadeEnd();
        done.player = player;
        done.gen = player.m_lfSmartEvadeGen;
        GameInstance.GetDelaySystem(player.GetGame()).DelayCallback(done, LFSmartEvade.Window(), false);
    }

    public static func End(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) || !IsDefined(player.m_lfSmartEvadeMod) {
            return;
        }
        GameInstance.GetStatsSystem(player.GetGame()).RemoveModifier(Cast<StatsObjectID>(player.GetEntityID()), player.m_lfSmartEvadeMod);
        player.m_lfSmartEvadeMod = null;
    }
}

@addField(PlayerPuppet)
public let m_lfSmartEvadeMod: ref<gameStatModifierData>;

@addField(PlayerPuppet)
public let m_lfSmartEvadeGen: Int32;

public class LFSmartEvadeEnd extends DelayCallback {
    public let player: wref<PlayerPuppet>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.player) && this.player.m_lfSmartEvadeGen == this.gen {
            LFSmartEvade.End(this.player);
        }
    }
}

@wrapMethod(DodgeEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    LFSmartEvade.Start(scriptInterface.executionOwner);
}

@wrapMethod(DodgeAirEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    LFSmartEvade.Start(scriptInterface.executionOwner);
}

@wrapMethod(SlideEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    LFSmartEvade.Start(scriptInterface.executionOwner);
}

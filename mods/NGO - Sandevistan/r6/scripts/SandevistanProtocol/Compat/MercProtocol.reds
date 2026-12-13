// Compatibility: Merc Protocol and DeadShot (2026-12-09).
//
// Merc Protocol's Evasion Streak slows the world (x0.3) and V (x0.7) under its own reason "EvasionStreak"; its end
// call unsets a reason named "Linear" on V instead (a slip in its script, perk_reflexes_part2.reds:91), so V's x0.7
// can stay behind. Overdrive owns V's time: the streak is cleared when Overdrive starts, and V's leftover is cleared
// when Overdrive ends if the streak's world slow is gone. Its Emergency Override (refills the game's Sandevistan
// charge) becomes an Overdrive refill: the core asks OverrideActive. Its Phantom Slash teleport is left alone for now
// (open: it may meet one of our teleports - wrapping another mod's methods does not compile here).
//
// DeadShot's White Feather slows the world and V under "DeadShotWhiteFeather"; cleared when Overdrive starts.
module SandevistanProtocol

@if(ModuleExists("MercProtocol"))
public abstract class SPCompatMercProtocol {
    public static func Present() -> Bool {
        return true;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(player.GetGame());
        ts.UnsetTimeDilation(n"EvasionStreak");
        ts.UnsetTimeDilationOnLocalPlayerZero(n"EvasionStreak");
    }
    public static func AfterEnd(player: ref<PlayerPuppet>) -> Void {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(player.GetGame());
        if !ts.IsTimeDilationActive(n"EvasionStreak") {
            ts.UnsetTimeDilationOnLocalPlayerZero(n"EvasionStreak");
        }
    }
    public static func OverrideActive(player: ref<PlayerPuppet>) -> Bool {
        return StatusEffectSystem.ObjectHasStatusEffect(player, t"MercProtocol.EmergencyOverrideActive");
    }
}

@if(!ModuleExists("MercProtocol"))
public abstract class SPCompatMercProtocol {
    public static func Present() -> Bool {
        return false;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {}
    public static func AfterEnd(player: ref<PlayerPuppet>) -> Void {}
    public static func OverrideActive(player: ref<PlayerPuppet>) -> Bool {
        return false;
    }
}

@if(ModuleExists("DeadShot"))
public abstract class SPCompatDeadShot {
    public static func Present() -> Bool {
        return true;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {
        let ts: ref<TimeSystem> = GameInstance.GetTimeSystem(player.GetGame());
        ts.UnsetTimeDilation(n"DeadShotWhiteFeather");
        ts.UnsetTimeDilationOnLocalPlayerZero(n"DeadShotWhiteFeather");
    }
}

@if(!ModuleExists("DeadShot"))
public abstract class SPCompatDeadShot {
    public static func Present() -> Bool {
        return false;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {}
}

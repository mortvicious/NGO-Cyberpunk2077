// EONC death hack -> FenixRebirth (Phoenix mode) bridge
// Part of "Local Fixes - Game 2.5 compatibility".
//
// Enemies of Night City reflects System Reset / Suicide quickhacks back at V with a ForceKill clone
// (DeathQuickhackEffect). ForceKill bypasses damage, so FenixRebirth can't catch it and the vanilla
// death screen appears. The EONC loader (Enemies of NC\init.lua) points EONC's death-hack actions at a
// harmless marker effect, EONC_PhoenixDeathMarker. This script turns that marker into a normal
// FenixRebirth rebirth - or applies EONC's original kill when FenixRebirth can't help (disabled,
// blocked by a quest/scene, district switched off), so EONC's punishment is never lost.
// Without FenixRebirth installed, only the fallback below is compiled.

@wrapMethod(PlayerPuppet)
protected cb func OnStatusEffectApplied(evt: ref<ApplyStatusEffectEvent>) -> Bool {
    let result: Bool = wrappedMethod(evt);
    if IsDefined(evt.staticData) && evt.staticData.GetID() == t"EONC_PhoenixDeathMarker" {
        this.EoncPhoenixOnDeathHack();
    }
    return result;
}

@if(ModuleExists("FenixRebirth.Settings"))
@addMethod(PlayerPuppet)
private final func EoncPhoenixOnDeathHack() -> Void {
    let game: GameInstance = this.GetGame();
    StatusEffectHelper.RemoveStatusEffect(this, t"EONC_PhoenixDeathMarker");
    if this.IsDead() {
        return;
    }
    // Already being reborn: V is protected, nothing to do.
    let runtime: ref<FenixRebirthRuntime> = FenixRebirthRuntime.Get(game);
    if IsDefined(runtime) && runtime.IsRebirthPending() {
        return;
    }
    if !this.EoncPhoenixCanRebirth() {
        StatusEffectHelper.ApplyStatusEffect(this, t"DeathQuickhackEffect");
        return;
    }
    // Same steps FenixRebirth takes for a lethal hit (5 = hack death).
    GameInstance.GetQuestsSystem(game).SetFact(n"fenix_death_reason", 5);
    this.FenixRebirthEscapeBridge();
    GameObject.PlaySound(this, n"heavy_slow_rumble");
    GameInstance.GetDamageSystem(game).EoncPhoenixExecuteRebirth(this);
}

@if(ModuleExists("FenixRebirth.Settings"))
@addMethod(PlayerPuppet)
private final func EoncPhoenixCanRebirth() -> Bool {
    let cfg: ref<FenixRebirthConfig> = FenixRebirthConfig.Get(this.GetGame());
    if !IsDefined(cfg) || !cfg.isEnabled {
        return false;
    }
    let prevention: ref<PreventionSystem> = this.GetPreventionSystem();
    if IsDefined(prevention) && IsDefined(prevention.m_districtManager) {
        let current: ref<District> = prevention.m_districtManager.GetCurrentDistrict();
        if IsDefined(current) && IsDefined(current.GetDistrictRecord()) {
            if !this.FenixRebirthIsDistrictAllowed(current.GetDistrictRecord().Type()) {
                return false;
            }
        }
    }
    return StrLen(this.FenixRebirthBlockedBy()) == 0;
}

@if(ModuleExists("FenixRebirth.Settings"))
@addMethod(DamageSystem)
public final func EoncPhoenixExecuteRebirth(owner: ref<PlayerPuppet>) -> Void {
    this.ExecuteFenixRebirth(owner, false);
}

// FenixRebirth not installed: behave exactly like EONC (the death hack kills).
@if(!ModuleExists("FenixRebirth.Settings"))
@addMethod(PlayerPuppet)
private final func EoncPhoenixOnDeathHack() -> Void {
    StatusEffectHelper.RemoveStatusEffect(this, t"EONC_PhoenixDeathMarker");
    if !this.IsDead() {
        StatusEffectHelper.ApplyStatusEffect(this, t"DeathQuickhackEffect");
    }
}

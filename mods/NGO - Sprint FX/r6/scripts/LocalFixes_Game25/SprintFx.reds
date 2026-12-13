// Sprint FX (2026-12-04). Part of "Local Fixes - Game 2.5 compatibility". The script half of the CET mod SprintFX.
//
// The player: "I have burst mode on double shift tap - I want strong blur around with some dynamic effect on sprint and
// on burst I want it stronger with color change - all my view goes into warmer colors, and from the beginning of burst
// screen goes dark starting with light vignette, also camera shaking should increase with it".
//
// Whose burst: Chrome Stride's (Nexus 40023), built on Running Man's double sprint (Nexus 26611). While the double sprint
// runs, Running Man keeps the status effect BaseStatusEffect.DoubleSprint (tag "DoubleSprint") on V, and Chrome Stride
// ends the double sprint when its burst ends. So the burst is read from outside: neither mod's file is touched. With
// Chrome Stride's "Burst on double tap" off, Running Man's plain double sprint counts as a burst here.
//
// Only numbers and strings go to Lua, never game objects (AGENTS.md):
//   State()         -1 no player, 0 not sprinting, 1 sprinting, 2 burst
//   Shake(s)        the game's own camera shake: a gameCameraShakeEvent on V, the kick vanilla gives V for a boss's heavy
//                   footstep (player.cameraShake.footstepSprint* 0.15 / 0.25 / 0.44) or a hit (0.03 - 0.34)
//   Start / Release / Stop(name)   a screen effect on V by its name in V's effect list (StartEffectEvent with
//                   "start only if not started", so asking again never stacks a second copy; BreakEffectLoopEvent lets a
//                   looping effect fade out; StopEffectEvent cuts it)
//   Register()      adds a few vanilla full-screen effect files to V's list under names of our own (lf_sfx_*), the way
//                   Restricted Hardware and Kiroshi Night Vision add theirs. Needs Codeware (the component's list).
//   EffectNames()   the effect names V carries, for the log (so the next round can pick from what is really there)

public class LFSprintFx extends ScriptableSystem {
  private func Player() -> ref<PlayerPuppet> {
    let p: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
    if !IsDefined(p) || !p.IsAttached() {
      return null;
    }
    return p;
  }

  public func State() -> Int32 {
    let player: ref<PlayerPuppet> = this.Player();
    if !IsDefined(player) {
      return -1;
    }
    if VehicleComponent.IsMountedToVehicle(this.GetGameInstance(), player) {
      return 0;
    }
    let bb: ref<IBlackboard> = player.GetPlayerStateMachineBlackboard();
    if !IsDefined(bb) {
      return 0;
    }
    if bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Locomotion) != EnumInt(gamePSMLocomotionStates.Sprint) {
      return 0;
    }
    if StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"DoubleSprint") {
      return 2;
    }
    return 1;
  }

  // V's speed on the ground in m/s (log only)
  public func Speed() -> Float {
    let player: ref<PlayerPuppet> = this.Player();
    if !IsDefined(player) {
      return 0.0;
    }
    return Vector4.Length2D(player.GetVelocity());
  }

  public func Shake(strength: Float) -> Void {
    let player: ref<PlayerPuppet> = this.Player();
    if !IsDefined(player) || strength <= 0.0 {
      return;
    }
    let evt: ref<gameCameraShakeEvent> = new gameCameraShakeEvent();
    evt.shakeStrength = MinF(strength, 2.0);
    player.QueueEvent(evt);
  }

  public func Start(name: String) -> Void {
    let player: ref<PlayerPuppet> = this.Player();
    if IsDefined(player) && StrLen(name) > 0 {
      GameObjectEffectHelper.StartEffectEvent(player, StringToName(name), false, null, true);
    }
  }

  public func Release(name: String) -> Void {
    let player: ref<PlayerPuppet> = this.Player();
    if IsDefined(player) && StrLen(name) > 0 {
      GameObjectEffectHelper.BreakEffectLoopEvent(player, StringToName(name));
    }
  }

  public func Stop(name: String) -> Void {
    let player: ref<PlayerPuppet> = this.Player();
    if IsDefined(player) && StrLen(name) > 0 {
      GameObjectEffectHelper.StopEffectEvent(player, StringToName(name));
    }
  }

  // Number of our effect names on V after the call (0 without Codeware or without a player). Adds only what is missing.
  public func Register() -> Int32 {
    let player: ref<PlayerPuppet> = this.Player();
    if !IsDefined(player) {
      return 0;
    }
    return this.RegisterOn(player);
  }

  public func Hooked() -> Bool {
    return true;
  }

  @if(ModuleExists("Codeware"))
  private func FxList(player: ref<PlayerPuppet>) -> ref<entEffectSpawnerComponent> {
    for comp in player.GetComponents() {
      let spawner: ref<entEffectSpawnerComponent> = comp as entEffectSpawnerComponent;
      if IsDefined(spawner) && Equals(comp.GetName(), n"fx_status_effects") {
        return spawner;
      }
    }
    return null;
  }

  @if(ModuleExists("Codeware"))
  private static func Add(list: script_ref<array<ref<entEffectDesc>>>, name: CName, path: ResRef) -> Bool {
    for desc in Deref(list) {
      if Equals(desc.effectName, name) {
        return false;
      }
    }
    let desc: ref<entEffectDesc> = new entEffectDesc();
    desc.effectName = name;
    desc.effect *= path;
    ArrayPush(Deref(list), desc);
    return true;
  }

  @if(ModuleExists("Codeware"))
  private func RegisterOn(player: ref<PlayerPuppet>) -> Int32 {
    let spawner: ref<entEffectSpawnerComponent> = this.FxList(player);
    if !IsDefined(spawner) {
      return 0;
    }
    // (asked every few seconds: a loaded save brings a new player object with the vanilla list again)
    let list: array<ref<entEffectDesc>> = spawner.effectDescs;
    let added: Int32 = 0;
    // full-screen vanilla effects (paths as other installed mods use them): blurred, darkened sight (a quest's
    // anesthesia), Berserk's distortion, Overclock's screen, the time bank's screen
    if LFSprintFx.Add(list, n"lf_sfx_anesthesia_light", r"base\\fx\\quest\\q201\\anesthesia\\anesthesia_light.effect") { added += 1; }
    if LFSprintFx.Add(list, n"lf_sfx_anesthesia_medium", r"base\\fx\\quest\\q201\\anesthesia\\anesthesia_medium.effect") { added += 1; }
    if LFSprintFx.Add(list, n"lf_sfx_berserk", r"base\\fx\\player\\cyberware\\berserk\\p_berserk.effect") { added += 1; }
    if LFSprintFx.Add(list, n"lf_sfx_overclock", r"base\\fx\\gameplay\\perks\\overclock\\perk_overclock.effect") { added += 1; }
    if LFSprintFx.Add(list, n"lf_sfx_time_bank", r"base\\fx\\player\\cyberware\\time_bank\\p_time_bank.effect") { added += 1; }
    if added > 0 {
      spawner.effectDescs = list;
    }
    let ours: Int32 = 0;
    for desc in spawner.effectDescs {
      if StrBeginsWith(NameToString(desc.effectName), "lf_sfx_") {
        ours += 1;
      }
    }
    return ours;
  }

  @if(!ModuleExists("Codeware"))
  private func RegisterOn(player: ref<PlayerPuppet>) -> Int32 {
    return 0;
  }

  // "fx_status_effects: dash falling ... | fx_...: ..." (names only; log)
  public func EffectNames() -> String {
    let player: ref<PlayerPuppet> = this.Player();
    if !IsDefined(player) {
      return "";
    }
    return this.NamesOf(player);
  }

  @if(ModuleExists("Codeware"))
  private func NamesOf(player: ref<PlayerPuppet>) -> String {
    let out: String = "";
    for comp in player.GetComponents() {
      let spawner: ref<entEffectSpawnerComponent> = comp as entEffectSpawnerComponent;
      if IsDefined(spawner) {
        let names: String = "";
        for desc in spawner.effectDescs {
          names += " " + NameToString(desc.effectName);
        }
        out += (StrLen(out) > 0 ? " | " : "") + NameToString(comp.GetName()) + ":" + names;
      }
    }
    return out;
  }

  @if(!ModuleExists("Codeware"))
  private func NamesOf(player: ref<PlayerPuppet>) -> String {
    return "(Codeware not installed: effect list not readable)";
  }
}

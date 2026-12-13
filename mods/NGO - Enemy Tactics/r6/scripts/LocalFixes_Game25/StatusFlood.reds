// Local Fixes - freeze guard for status-effect floods on V (2026-12-05).
//
// Two freezes (2026-12-04 19:27, 2026-12-05 01:55, live dumps of both) had one shape: inside one frame, status
// effects on V were added and removed tens of thousands of times, and every change refreshed the HUD - the game's
// hotkey widgets through their status-effect listener (`OnRestrictionUpdate` -> `ResolveState`, which Restricted
// Hardware and Limited HUD extend) and Limited HUD's own `Refresh` event. The frame never ended and the game's
// 120 s watchdog closed it. Which mod made the flood is not known yet.
//
// 1. Guard: within one frame (the sim clock does not move inside a frame) each hotkey widget re-reads its state for
//    the first 8 status-effect changes only. A frame with more changes than that is a flood; the widgets read the
//    state again with the next change in a later frame. The look in normal play is the same (a frame normally has
//    0-3 changes). This is the path both freezes were stuck in. Limited HUD's own Refresh event (queued, handled
//    later, cheap since its fade fix) cannot be thinned from here: its sender is a method Limited HUD adds, and the
//    compiler does not allow wrapping an added method.
// 2. Counter: a listener on V counts every change per frame by record. When one record passes 50, 500, 5000 and
//    50000 changes in one frame it writes a line - written at once from inside the stuck frame, so it is there even
//    when the game then freezes. File: <game>\r6\storages\LocalFixes\status_flood.log (needs RedFileSystem; without
//    it nothing is written and the guard still works). Read only: it changes no status effect.

@if(ModuleExists("RedFileSystem"))
import RedFileSystem.*

public abstract class LFFlood {
  public static func PerFrame() -> Int32 { return 8; }

  public static func Now() -> Float {
    return EngineTime.ToFloat(GameInstance.GetSimTime(GetGameInstance()));
  }
}

// ---- 1. the guard on the game's hotkey widgets ----
@addField(GenericHotkeyController) private let lf_floodAt: Float;
@addField(GenericHotkeyController) private let lf_floodCount: Int32;

@wrapMethod(GenericHotkeyController)
public func OnRestrictionUpdate(statusEffect: wref<StatusEffect_Record>, effectApplied: Bool) -> Void {
  let now: Float = LFFlood.Now();
  if now != this.lf_floodAt {
    this.lf_floodAt = now;
    this.lf_floodCount = 0;
  }
  this.lf_floodCount += 1;
  if this.lf_floodCount <= LFFlood.PerFrame() {
    wrappedMethod(statusEffect, effectApplied);
    return;
  }
  // a flood: skip the re-read; the one input-hint rule the game ties to a single record still runs
  if IsDefined(statusEffect) && statusEffect.GetID() == t"GameplayRestriction.BlockAllInputHintKey" {
    wrappedMethod(statusEffect, effectApplied);
  }
}

// ---- 2. the counter (a listener on V, fixed-size lists: it may be called from a job thread, so nothing resizes) ----
public class LFFloodListener extends ScriptStatusEffectListener {
  public let owner: wref<LFFloodSystem>;

  public func OnStatusEffectApplied(statusEffect: wref<StatusEffect_Record>) -> Void {
    let s: ref<LFFloodSystem> = this.owner;
    if IsDefined(s) { s.Count(statusEffect, true); }
  }

  public func OnStatusEffectRemoved(statusEffect: wref<StatusEffect_Record>) -> Void {
    let s: ref<LFFloodSystem> = this.owner;
    if IsDefined(s) { s.Count(statusEffect, false); }
  }
}

public class LFFloodSystem extends ScriptableSystem {
  private let listener: ref<LFFloodListener>;
  private let frameAt: Float;
  private let total: Int32;
  private let ids: array<TweakDBID>;
  private let added: array<Int32>;
  private let removed: array<Int32>;
  private let used: Int32;
  private let worst: Int32;          // most changes of one record in one frame since the load

  private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    let player: ref<GameObject> = request.owner as GameObject;
    if !IsDefined(player) || !player.IsPlayer() { return; }
    if ArraySize(this.ids) == 0 {
      ArrayResize(this.ids, 16);
      ArrayResize(this.added, 16);
      ArrayResize(this.removed, 16);
    }
    this.used = 0;
    this.total = 0;
    this.worst = 0;
    this.listener = new LFFloodListener();
    this.listener.owner = this;
    GameInstance.GetStatusEffectSystem(this.GetGameInstance()).RegisterListener(player.GetEntityID(), this.listener);
  }

  private final func OnPlayerDetach(player: ref<PlayerPuppet>) -> Void {
    if IsDefined(this.listener) { this.listener.owner = null; }
    this.listener = null;
  }

  public func Worst() -> Int32 { return this.worst; }

  public func Count(rec: wref<StatusEffect_Record>, applied: Bool) -> Void {
    if !IsDefined(rec) || ArraySize(this.ids) < 16 { return; }
    let id: TweakDBID = rec.GetID();
    let now: Float = LFFlood.Now();
    if now != this.frameAt {
      this.frameAt = now;
      this.used = 0;
      this.total = 0;
    }
    this.total += 1;
    let i: Int32 = 0;
    while i < this.used && this.ids[i] != id {
      i += 1;
    }
    if i == this.used {
      if this.used >= 16 { return; }
      this.ids[i] = id;
      this.added[i] = 0;
      this.removed[i] = 0;
      this.used += 1;
    }
    if applied { this.added[i] += 1; } else { this.removed[i] += 1; }
    let n: Int32 = this.added[i] + this.removed[i];
    if n > this.worst { this.worst = n; }
    if n == 50 || n == 500 || n == 5000 || n == 50000 {
      this.Report(i, n);
    }
  }

  private func Report(i: Int32, n: Int32) -> Void {
    let line: String = "frame at sim time " + FloatToStringPrec(this.frameAt, 2) + " s: " + TDBID.ToStringDEBUG(this.ids[i])
      + " changed " + IntToString(n) + " times on V (added " + IntToString(this.added[i]) + ", removed "
      + IntToString(this.removed[i]) + "); " + IntToString(this.total) + " changes of " + IntToString(this.used)
      + " records in this frame. Others this frame:";
    let k: Int32 = 0;
    while k < this.used {
      if k != i {
        line += " " + TDBID.ToStringDEBUG(this.ids[k]) + " +" + IntToString(this.added[k]) + "/-" + IntToString(this.removed[k]);
      }
      k += 1;
    }
    LFFloodWrite(line);
  }
}

// (2026-12-07) through the one storage of Storage.reds: asking RedFileSystem on every line revoked the storage for the run
@if(ModuleExists("RedFileSystem") && ModuleExists("Codeware"))
public func LFFloodWrite(line: String) -> Void {
  let f: ref<File> = LFStorage.Open("status_flood.log");
  if IsDefined(f) {
    let stamp: Float = GameInstance.GetTimeSystem(GetGameInstance()).GetGameTimeStamp();
    f.WriteText("[game clock " + FloatToStringPrec(stamp, 0) + " s] " + line + "\n", FileSystemWriteMode.Append);
  }
}

@if(!ModuleExists("RedFileSystem") || !ModuleExists("Codeware"))
public func LFFloodWrite(line: String) -> Void {}

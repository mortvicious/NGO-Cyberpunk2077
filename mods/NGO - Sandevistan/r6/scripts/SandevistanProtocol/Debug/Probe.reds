// Sandevistan Protocol - the in-game probe (2026-12-09). Debug only.
//
// Answers what phase 1 is built on, in one short session. Armed with RUN PROBE in the tree's debug strip; it starts
// 5 s after the menus close (it waits while the game is paused). Every step says on screen what to watch and writes a
// line "[SandevistanProtocol] probe ..." into bin\x64\plugins\cyber_engine_tweaks\gamelog.log (where ModLog lands here).
// PROBE: BLINK in the strip runs step 5 alone (seen 12-09 21:44: steps 1-4 and 6 worked, 5 found nobody).
//   1  V's own time x1.6 for 5 s (the player-only slot)             - does V move faster than normal?
//   2  V's individual time x1.6 for 5 s (the slot enemies use)      - the same, by the other route
//   3  world x0.3, V ignores it and runs x1.4, 5 s                 - V faster AND the world slower at once?
//   4  V turned 90 deg to the right by a teleport in place          - can a script turn the view (Angle Lock)?
//   5  blink 1.6 m behind the enemy under the crosshair (else the one nearest it, within 30 m), facing it, and knock
//      it down (Shadow Step)
//   6  the game's low-health hearing muffle for 5 s                  - can Phase take V's high frequencies?
// Everything is put back at the end of each step.
module SandevistanProtocol

public class SPProbeStep extends DelayCallback {
    public let player: wref<PlayerPuppet>;
    public let step: Int32;

    public func Call() -> Void {
        SPProbe.Run(this.player, this.step);
    }
}

public abstract class SPProbe {
    public static func Arm(player: ref<PlayerPuppet>) -> Void {
        SPProbe.Log("armed");
        SPProbe.Next(player, 0, 1.0);
    }

    public static func ArmBlink(player: ref<PlayerPuppet>) -> Void {
        SPProbe.Log("blink armed");
        SPProbe.Next(player, 90, 1.0);
    }

    // the enemy under the crosshair, else the one nearest the crosshair within 30 m
    private static func Target(player: wref<PlayerPuppet>) -> ref<NPCPuppet> {
        let ts = GameInstance.GetTargetingSystem(player.GetGame());
        let t = ts.GetLookAtObject(player, true, false) as NPCPuppet;
        if IsDefined(t) && !t.IsDead() {
            return t;
        }
        let ang: EulerAngles;
        t = ts.GetObjectClosestToCrosshair(player, ang, TSQ_EnemyNPC()) as NPCPuppet;
        if !IsDefined(t) || t.IsDead() {
            t = ts.GetObjectClosestToCrosshair(player, ang, TSQ_NPC()) as NPCPuppet;
        }
        if IsDefined(t) && !t.IsDead() && Vector4.Distance(t.GetWorldPosition(), player.GetWorldPosition()) <= 30.0 {
            return t;
        }
        return null;
    }

    private static func Blink(player: wref<PlayerPuppet>) -> Void {
        let t = SPProbe.Target(player);
        if !IsDefined(t) {
            SPProbe.Say(player, "5/6  NO ENEMY WITHIN 30 M - SKIPPED", 3.0);
            SPProbe.Log("5 skipped: no NPC under or near the crosshair within 30 m");
            return;
        }
        let back = t.GetWorldPosition() - t.GetWorldForward() * 1.6;
        let face = Vector4.ToRotation(t.GetWorldPosition() - back);
        GameInstance.GetTeleportationFacility(player.GetGame()).Teleport(player, back, face);
        StatusEffectHelper.ApplyStatusEffect(t, t"BaseStatusEffect.Knockdown");
        SPProbe.Say(player, "5/6  BLINKED BEHIND IT, KNOCKED DOWN - FACING IT? DID IT FALL?", 3.5);
        SPProbe.Log("5 blink behind " + TDBID.ToStringDEBUG(t.GetRecordID()) + " at " +
            FloatToString(Vector4.Distance(back, t.GetWorldPosition())) + " m");
    }

    private static func Next(player: wref<PlayerPuppet>, step: Int32, seconds: Float) -> Void {
        if !IsDefined(player) {
            return;
        }
        let cb = new SPProbeStep();
        cb.player = player;
        cb.step = step;
        GameInstance.GetDelaySystem(player.GetGame()).DelayCallback(cb, seconds, false);
    }

    public static func Log(text: String) -> Void {
        ModLog(n"SandevistanProtocol", "probe " + text);
    }

    private static func Say(player: wref<PlayerPuppet>, text: String, seconds: Float) -> Void {
        let msg: SimpleScreenMessage;
        msg.isShown = true;
        msg.duration = seconds;
        msg.message = text;
        let bb = GameInstance.GetBlackboardSystem(player.GetGame()).Get(GetAllBlackboardDefs().UI_Notifications);
        bb.SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
    }

    public static func Run(player: wref<PlayerPuppet>, step: Int32) -> Void {
        if !IsDefined(player) || !player.IsAttached() {
            return;
        }
        let game = player.GetGame();
        let ts = GameInstance.GetTimeSystem(game);
        switch step {
            case 0:
                // wait until the menus are closed
                if ts.IsPausedState() {
                    SPProbe.Next(player, 0, 1.0);
                    return;
                }
                SPProbe.Say(player, "SANDEVISTAN PROBE IN 5 S - STAND IN THE OPEN, AN ENEMY IN SIGHT HELPS", 4.5);
                SPProbe.Next(player, 1, 5.0);
                break;
            case 1:
                ts.SetTimeDilationOnLocalPlayerZero(n"sp_probe", 1.6);
                SPProbe.Say(player, "1/6  V'S OWN TIME x1.6 - RUN AND JUMP: FASTER THAN NORMAL?", 4.8);
                SPProbe.Log("1 player-zero x1.6 set; active " + FloatToString(ts.GetActiveTimeDilation(n"sp_probe")) +
                    ", any active " + BoolToString(ts.IsTimeDilationActive()));
                SPProbe.Next(player, 10, 5.0);
                break;
            case 10:
                ts.UnsetTimeDilationOnLocalPlayerZero(n"sp_probe");
                SPProbe.Next(player, 2, 1.5);
                break;
            case 2:
                player.SetIndividualTimeDilation(n"sp_probe", 1.6, 5.0, n"", n"", true, true);
                SPProbe.Say(player, "2/6  V'S INDIVIDUAL TIME x1.6 - RUN AND JUMP: FASTER THAN NORMAL?", 4.8);
                SPProbe.Log("2 individual x1.6 set; has it " + BoolToString(player.HasIndividualTimeDilation(n"sp_probe")));
                SPProbe.Next(player, 20, 5.0);
                break;
            case 20:
                player.UnsetIndividualTimeDilation(n"");
                SPProbe.Next(player, 3, 1.5);
                break;
            case 3:
                ts.SetTimeDilation(n"sp_probe", 0.3);
                ts.SetIgnoreTimeDilationOnLocalPlayerZero(true);
                ts.SetTimeDilationOnLocalPlayerZero(n"sp_probe", 1.4);
                SPProbe.Say(player, "3/6  WORLD x0.3, V x1.4 - IS V FAST WHILE THE WORLD CRAWLS?", 4.8);
                SPProbe.Log("3 world " + FloatToString(ts.GetActiveTimeDilation(n"sp_probe")) + ", V x1.4 on top");
                SPProbe.Next(player, 30, 5.0);
                break;
            case 30:
                ts.UnsetTimeDilationOnLocalPlayerZero(n"sp_probe");
                ts.RestorePreviousIgnoreTimeDilationOnLocalPlayerZero();
                ts.UnsetTimeDilation(n"sp_probe");
                SPProbe.Next(player, 4, 1.5);
                break;
            case 4:
                let a = player.GetWorldOrientation().ToEulerAngles();
                a.Yaw -= 90.0;
                a.Roll = 0.0;
                a.Pitch = 0.0;
                GameInstance.GetTeleportationFacility(game).Teleport(player, player.GetWorldPosition(), a);
                SPProbe.Say(player, "4/6  TURNED 90 DEG RIGHT BY SCRIPT - DID THE VIEW TURN?", 3.0);
                SPProbe.Log("4 turn: yaw now " + FloatToString(player.GetWorldYaw()));
                SPProbe.Next(player, 5, 3.0);
                break;
            case 5:
                SPProbe.Say(player, "5/6  PUT AN ENEMY UNDER THE CROSSHAIR - BLINK IN 3 S", 3.0);
                SPProbe.Next(player, 50, 3.0);
                break;
            case 50:
                SPProbe.Blink(player);
                SPProbe.Next(player, 6, 3.5);
                break;
            case 90:
                // blink only: wait for the menus to close, then aim, then blink
                if ts.IsPausedState() {
                    SPProbe.Next(player, 90, 1.0);
                    return;
                }
                SPProbe.Say(player, "BLINK PROBE: AIM AT OR NEAR AN ENEMY (30 M) - BLINK IN 5 S", 4.5);
                SPProbe.Next(player, 91, 5.0);
                break;
            case 91:
                SPProbe.Blink(player);
                SPProbe.Log("blink done");
                break;
            case 6:
                GameInstance.GetAudioSystem(game).GlobalParameter(n"g_player_health", 5.0);
                GameObject.PlaySoundEvent(player, n"ST_Health_Status_Low_Set_State");
                SPProbe.Say(player, "6/6  HEARING MUFFLED (THE GAME'S LOW-HEALTH SOUND) - HEAR IT?", 4.8);
                SPProbe.Log("6 hearing muffle set");
                SPProbe.Next(player, 60, 5.0);
                break;
            case 60:
                GameInstance.GetAudioSystem(game).GlobalParameter(n"g_player_health", 100.0);
                GameObject.PlaySoundEvent(player, n"ST_Health_Status_Hi_Set_State");
                SPProbe.Say(player, "PROBE DONE - TELL CLAUDE WHAT YOU SAW AT EACH STEP", 5.0);
                SPProbe.Log("done");
                break;
        }
    }
}

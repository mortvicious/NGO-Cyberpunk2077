// Sandevistan Protocol - compatibility hub (2026-12-09).
//
// THE RULE THAT CARRIES MOST OF IT: Overdrive rides the game's own Sandevistan state (the player state machine's
// Sandevistan state, the `sandevistan` time-dilation reason, the SandevistanPlayerBuff tag on V) and only sets its
// numbers every tick. So every mod that reads that state keeps working with no patch: Sandevistan Addons' ghosts and
// music, Chrome Stride, Running Man, Much Better AI, Cyber Enemies, Cyberbane, TF Yggdrasil, Blackwall Suite,
// ChipwareExpansion, Fenix Mantis Blade, Sprint Door Hack, the Gemini HUD. And every mod that overwrites V's time
// while the Sandevistan runs (CyberwareEx's scan exit, Restricted Hardware's Deadeye end, kinetic, CyberGhost's
// Phantom Protocol) is overwritten back on the next tick.
//
// What needs code is in Compat\*.reds: one class per mod, always defined - one half compiled when the mod is there
// (@if(ModuleExists(...)), or a Codeware class lookup for mods with no module), one when it is not. The core calls
// only this hub: OnStart when V's Overdrive begins, OnTick while it runs, OnEnd when it ends.
// Offline check, both halves: dev_tools\check_sandevistan_protocol.py (with every installed mod / with none).
module SandevistanProtocol

public abstract class SPCompat {
    // Overdrive took V's time: every other slow-motion of V's steps aside first
    public static func OnStart(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        SPCompatNightjar.StandDown(player);
        SPCompatRMGemini2.StandDown(player);
        SPCompatMercProtocol.StandDown(player);
        SPCompatDeadShot.StandDown(player);
    }

    // every tick while Overdrive runs
    public static func OnTick(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        SPCompatShrike.Hold(player);
    }

    public static func OnEnd(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        SPCompatMercProtocol.AfterEnd(player);
    }

    // one log line: which of the known mods are here
    public static func Report() -> String {
        let names: array<String> = ["Gemini III Shrike", "Gemini III Nightjar", "RM Gemini II", "Merc Protocol", "DeadShot",
            "CyberwareEx", "Restricted Hardware", "ChipwareExpansion", "CyberGhost", "Sandevistan Addons", "Running Man",
            "Auto Lower Stances", "Takedown System", "Expanded Dual Wielding", "Perk Addition Framework", "Custom Perk Framework"];
        let on: array<Bool> = [SPCompatShrike.Present(), SPCompatNightjar.Present(), SPCompatRMGemini2.Present(),
            SPCompatMercProtocol.Present(), SPCompatDeadShot.Present(), SPCompatCyberwareEx.Present(),
            SPCompatRestrictedHardware.Present(), SPCompatChipware.Present(), SPCompatCyberGhost.Present(),
            SPCompatSandevistanAddons.Present(), SPCompatRunningMan.Present(), SPCompatAutoLower.Present(),
            SPCompatTakedowns.Present(), SPCompatDualWield.Present(), SPCompatPerkAddition.Present(), SPCompatCustomPerks.Present()];
        let here: array<String>;
        let gone: array<String>;
        let i: Int32 = 0;
        while i < ArraySize(names) {
            if on[i] {
                ArrayPush(here, names[i]);
            } else {
                ArrayPush(gone, names[i]);
            }
            i += 1;
        }
        return "compat: installed " + SPCompat.Join(here) + "; not installed " + SPCompat.Join(gone);
    }

    private static func Join(names: array<String>) -> String {
        if ArraySize(names) == 0 {
            return "none";
        }
        let out: String = "";
        for n in names {
            out += (StrLen(out) > 0 ? ", " : "") + n;
        }
        return out;
    }
}

// Codeware reflection for mods that declare no module (ModuleExists cannot see them). A function another mod declares
// may not be found by its short name (learnt in Local Fixes' Look.reds, 2026-12-06), so the list is searched too.
public abstract class SPReflect {
    public static func HasClass(name: CName) -> Bool {
        return IsDefined(Reflection.GetClass(name));
    }

    public static func CallStatic(cls: CName, fn: CName, args: array<Variant>) -> Bool {
        let c = Reflection.GetClass(cls);
        if !IsDefined(c) {
            return false;
        }
        let f = c.GetStaticFunction(fn);
        if !IsDefined(f) {
            for g in c.GetStaticFunctions() {
                if !IsDefined(f) && Equals(g.GetName(), fn) {
                    f = g;
                }
            }
        }
        if !IsDefined(f) {
            return false;
        }
        let ok: Bool = false;
        f.Call(args, ok);
        return ok;
    }
}

// Compatibility: saltypigloaf's Gemini III (Shrike, Nightjar) and RM Gemini II (2026-12-09).
//
// Shrike runs a passive world slow-down in combat (reason gemini3_shrike) and steps aside only for the game's own
// time-dilation calls. While Overdrive runs we ask it to yield every tick (its own GeminiShrike.Yield: 0.2 s each).
// Nightjar (Rotational Dynamics, Pistol Drills) and RM Gemini II (Kenjutsu) start aim-time slows only when nothing
// else slows time, and stop on the game's Sandevistan entry; we stop them ourselves when Overdrive starts, in case it
// begins on a path they do not watch. RM Gemini II declares no module: found through Codeware.
module SandevistanProtocol

@if(ModuleExists("Gemini.Shrike"))
public abstract class SPCompatShrike {
    public static func Present() -> Bool {
        return true;
    }
    public static func Hold(player: ref<PlayerPuppet>) -> Void {
        GeminiShrike.Yield(player);
    }
}

@if(!ModuleExists("Gemini.Shrike"))
public abstract class SPCompatShrike {
    public static func Present() -> Bool {
        return false;
    }
    public static func Hold(player: ref<PlayerPuppet>) -> Void {}
}

@if(ModuleExists("Gemini.Nightjar"))
public abstract class SPCompatNightjar {
    public static func Present() -> Bool {
        return true;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {
        GeminiRotationalDynamics.Stop(player);
        GeminiPistolDrills.Stop(player);
    }
}

@if(!ModuleExists("Gemini.Nightjar"))
public abstract class SPCompatNightjar {
    public static func Present() -> Bool {
        return false;
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {}
}

public abstract class SPCompatRMGemini2 {
    public static func Present() -> Bool {
        return SPReflect.HasClass(n"RG2IKenjutsuSlow");
    }
    public static func StandDown(player: ref<PlayerPuppet>) -> Void {
        if !SPCompatRMGemini2.Present() {
            return;
        }
        let who: ref<GameObject> = player;
        let args: array<Variant>;
        ArrayPush(args, ToVariant(who));
        SPReflect.CallStatic(n"RG2IKenjutsuSlow", n"Stop", args);
    }
}

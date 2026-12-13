// NGO - Night Vision: settings (Settings -> Mods -> NGO - Night Vision), 2026-12-13.
// Without Mod Settings the defaults below hold. Field names are the saved keys (ngoNV*): do not rename them.
// Enum values must stay contiguous from 0 (Mod Settings stores the list position).
module NGONightVision

public enum NGONVDesign {
    Reaper = 0,
    Classic = 1,
    FollowHud = 2
}

public enum NGONVPalette {
    Reaper = 0,
    NightCity = 1,
    FollowHud = 2,
    Custom = 3
}

public enum NGONVScan {
    Off = 0,
    Fine = 1,
    Heavy = 2
}

public enum NGONVMarks {
    None = 0,
    Aware = 1,
    All = 2
}

public enum NGONVHeatColours {
    ByHeat = 0,
    AllWhite = 1,
    ByStance = 2
}

public enum NGONVGlitch {
    None = 0,
    Light = 1,
    Hack = 2
}

public enum NGONVModifier {
    None = 0,
    Shift = 1,
    Ctrl = 2,
    Alt = 3
}

public enum NGONVBlip {
    None = 0,
    Step = 1,
    Zap = 2,
    Malfunction = 3
}

public enum NGONVProjection {
    GameCamera = 0,
    OwnMath = 1
}

public class NGONVSettings extends ScriptableService {
    // ------------------------------------------------------------------------------------------------ key and cycle
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Vision key")
    @runtimeProperty("ModSettings.description", "Each press steps to the next vision mode: normal, night, thermal, normal (modes left out below are skipped).")
    public let ngoNVKey: EInputKey = EInputKey.IK_F4;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Modifier")
    @runtimeProperty("ModSettings.description", "Held with the key. None = the key alone.")
    @runtimeProperty("ModSettings.displayValues.None", "None")
    @runtimeProperty("ModSettings.displayValues.Shift", "Shift")
    @runtimeProperty("ModSettings.displayValues.Ctrl", "Ctrl")
    @runtimeProperty("ModSettings.displayValues.Alt", "Alt")
    public let ngoNVKeyMod: NGONVModifier = NGONVModifier.None;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Hold for normal vision")
    @runtimeProperty("ModSettings.description", "Holding the key goes straight back to normal vision from any mode.")
    public let ngoNVHoldOff: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Hold time (seconds)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.3")
    @runtimeProperty("ModSettings.max", "1.5")
    public let ngoNVHoldTime: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Night vision in the cycle")
    public let ngoNVCycleNight: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Thermal in the cycle")
    public let ngoNVCycleThermal: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Fusion in the cycle")
    @runtimeProperty("ModSettings.description", "Night amplification with heat outlines on top.")
    public let ngoNVCycleFusion: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Chrome scan in the cycle")
    @runtimeProperty("ModSettings.description", "Implant signatures through walls at short range.")
    public let ngoNVCycleChrome: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Net view in the cycle")
    @runtimeProperty("ModSettings.description", "Cameras, turrets, access points and their links; netrunners and their traces into V.")
    public let ngoNVCycleNet: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Echo in the cycle")
    @runtimeProperty("ModSettings.description", "Sound sources through walls: shots, steps, alarms, voices.")
    public let ngoNVCycleEcho: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Deep scan in the cycle")
    @runtimeProperty("ModSettings.description", "Floating data windows on the few things that matter most near V.")
    public let ngoNVCycleDeep: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Switch sound")
    @runtimeProperty("ModSettings.description", "The blip on every switch.")
    @runtimeProperty("ModSettings.displayValues.None", "None")
    @runtimeProperty("ModSettings.displayValues.Step", "Optics click")
    @runtimeProperty("ModSettings.displayValues.Zap", "Electric zap")
    @runtimeProperty("ModSettings.displayValues.Malfunction", "Cyberware stutter")
    public let ngoNVSwitchSound: NGONVBlip = NGONVBlip.Step;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Switch glitch")
    @runtimeProperty("ModSettings.description", "A short glitch and an electrical blip on every switch between modes.")
    public let ngoNVSwitchGlitch: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Key and cycle")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Switch time (seconds)")
    @runtimeProperty("ModSettings.description", "How long the switch between two modes lasts (the glitch, then the new picture rises).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.15")
    @runtimeProperty("ModSettings.max", "0.6")
    public let ngoNVSwitchTime: Float = 0.3;

    // ------------------------------------------------------------------------------------------------ power
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Power system")
    @runtimeProperty("ModSettings.description", "The optics run on a charge (0-100): every mode drains it, it refills while the optics rest. At 0 the optics drop to normal sight; below the threshold they refuse to start.")
    public let ngoNVPowerOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Night (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainNight: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Thermal (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainThermal: Float = 0.7;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Fusion (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainFusion: Float = 0.9;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Echo (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainEcho: Float = 1.3;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Chrome scan (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainChrome: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Net view (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainNet: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Drain: Deep scan (per second)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVDrainDeep: Float = 2.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Switch cost")
    @runtimeProperty("ModSettings.description", "Charge taken by each switch into a mode.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "20.0")
    public let ngoNVSwitchCost: Float = 3.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Refill (per second)")
    @runtimeProperty("ModSettings.description", "How fast the charge comes back while the optics rest.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "20.0")
    public let ngoNVRegen: Float = 3.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Refill delay (seconds)")
    @runtimeProperty("ModSettings.description", "Rest needed after use before the charge starts to come back.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVRegenDelay: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Refill while on (per second)")
    @runtimeProperty("ModSettings.description", "Charge that still comes back while a mode runs (it is taken from the drain).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "5.0")
    public let ngoNVRegenOn: Float = 0.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Needed to start")
    @runtimeProperty("ModSettings.description", "Below this the key only glitches: the optics will not start.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let ngoNVPowerMin: Float = 15.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Power")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Low warning below")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "5.0")
    @runtimeProperty("ModSettings.max", "80.0")
    public let ngoNVPowerLow: Float = 25.0;

    // ------------------------------------------------------------------------------------------------ general
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Night Vision on")
    @runtimeProperty("ModSettings.description", "Off: the keys do nothing and anything running is switched off.")
    public let ngoNVOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Sounds")
    @runtimeProperty("ModSettings.description", "The optics' own sounds when they boot, shut down and change mode (the game's Kiroshi zoom sounds).")
    public let ngoNVSounds: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Boot glitch")
    @runtimeProperty("ModSettings.description", "A short screen glitch of the game's own as the optics boot.")
    @runtimeProperty("ModSettings.displayValues.None", "None")
    @runtimeProperty("ModSettings.displayValues.Light", "Light")
    @runtimeProperty("ModSettings.displayValues.Hack", "Hack interference")
    public let ngoNVGlitch: NGONVGlitch = NGONVGlitch.Light;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Stop clashing screen effects")
    @runtimeProperty("ModSettings.description", "As the optics start, stop the game's sunglasses tint and fire overlays on V, which fight the picture.")
    public let ngoNVStopFx: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Pause in menus and photo mode")
    @runtimeProperty("ModSettings.description", "The picture goes off while a menu or photo mode is open and comes back after.")
    public let ngoNVPauseMenus: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Pause in scenes")
    @runtimeProperty("ModSettings.description", "The picture goes off in cinematic scenes and braindances and comes back after.")
    public let ngoNVPauseScenes: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "General")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Log")
    @runtimeProperty("ModSettings.description", "Short lines in CET's log (mode changes, the light reading every few seconds).")
    public let ngoNVLog: Bool = true;

    // ------------------------------------------------------------------------------------------------ gain
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Amplification (ceiling)")
    @runtimeProperty("ModSettings.description", "The most the optics amplify, in deep dark. With adaptive gain off this is the amplification.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "8.0")
    public let ngoNVAmpMax: Float = 4.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Amplification (floor)")
    @runtimeProperty("ModSettings.description", "The least the optics amplify, in bright light.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "3.0")
    public let ngoNVAmpMin: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Adaptive gain")
    @runtimeProperty("ModSettings.description", "Amplification follows the light around V: down fast when it gets brighter, back up slowly in the dark.")
    public let ngoNVAdaptive: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Gain down (seconds)")
    @runtimeProperty("ModSettings.description", "How fast the gain drops when it gets brighter (time to most of the way).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.05")
    @runtimeProperty("ModSettings.max", "1.5")
    public let ngoNVAdaptDown: Float = 0.2;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Gain up (seconds)")
    @runtimeProperty("ModSettings.description", "How slowly the gain comes back when it gets darker.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.3")
    @runtimeProperty("ModSettings.max", "6.0")
    public let ngoNVAdaptUp: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Gain curve")
    @runtimeProperty("ModSettings.description", "How the gain follows the darkness: 1 straight, above 1 the gain stays low until it is really dark.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "3.0")
    public let ngoNVGainCurve: Float = 1.4;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Read nearby lights")
    @runtimeProperty("ModSettings.description", "Lamps, light devices and vehicle lights near V count toward the light reading (only lights that belong to an entity; most fixed street and room lights cannot be read by a script).")
    public let ngoNVProbe: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Light reading radius (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "4.0")
    @runtimeProperty("ModSettings.max", "30.0")
    public let ngoNVProbeRadius: Float = 14.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Light sensitivity")
    @runtimeProperty("ModSettings.description", "How strongly nearby lights pull the gain down.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let ngoNVProbeGain: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Indoors counts as lit")
    @runtimeProperty("ModSettings.description", "How bright an interior is assumed to be (0 dark, 1 daylight).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVIndoorLight: Float = 0.45;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: gain")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Clamp on muzzle flash")
    @runtimeProperty("ModSettings.description", "V's own shots drop the gain at once for a moment.")
    public let ngoNVFlashClamp: Bool = true;

    // ------------------------------------------------------------------------------------------------ night look
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Colour")
    @runtimeProperty("ModSettings.description", "Reaper: bone and crimson. Night City: the game HUD's cyan and red. Follow HUD: what System Reaper uses. Custom: the sliders below.")
    @runtimeProperty("ModSettings.displayValues.Reaper", "Reaper")
    @runtimeProperty("ModSettings.displayValues.NightCity", "Night City")
    @runtimeProperty("ModSettings.displayValues.FollowHud", "Follow System Reaper HUD")
    @runtimeProperty("ModSettings.displayValues.Custom", "Custom")
    public let ngoNVPalette: NGONVPalette = NGONVPalette.Reaper;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Tint strength")
    @runtimeProperty("ModSettings.description", "How strongly the colour washes the picture.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2.5")
    public let ngoNVTint: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Colour drained")
    @runtimeProperty("ModSettings.description", "How much of the world's own colour is taken out before the tint (1 = the palette's own).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.2")
    public let ngoNVDesat: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Contrast")
    @runtimeProperty("ModSettings.description", "Added to the palette's own contrast.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "-0.30")
    @runtimeProperty("ModSettings.max", "0.60")
    public let ngoNVContrast: Float = 0.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Gamma")
    @runtimeProperty("ModSettings.description", "1 = unchanged. The mid-tones.")
    @runtimeProperty("ModSettings.step", "0.02")
    @runtimeProperty("ModSettings.min", "0.60")
    @runtimeProperty("ModSettings.max", "1.60")
    public let ngoNVGamma: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Glow (bloom)")
    @runtimeProperty("ModSettings.description", "How much lights bloom at full gain. It scales down with the gain, so bright places do not flare.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "4.0")
    public let ngoNVGlow: Float = 1.6;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Scene gain")
    @runtimeProperty("ModSettings.description", "A second brightness lever (the bloom pass's scene colour) at full gain; it scales with the gain too.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.8")
    @runtimeProperty("ModSettings.max", "3.0")
    public let ngoNVScene: Float = 1.15;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Tube vignette")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let ngoNVVignette: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Lens fringe")
    @runtimeProperty("ModSettings.description", "Colour fringing at the edges while on (the boot and shutdown bursts stay).")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "4.0")
    public let ngoNVFringe: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: highlights red")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVHiR: Float = 0.75;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: highlights green")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVHiG: Float = 0.95;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: highlights blue")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVHiB: Float = 0.60;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: shadows red")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVShR: Float = 0.50;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: shadows green")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVShG: Float = 0.60;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Night vision: look")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Custom: shadows blue")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVShB: Float = 0.50;

    // ------------------------------------------------------------------------------------------------ thermal
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "World brightness")
    @runtimeProperty("ModSettings.description", "How bright the cold world stays (below 1 darker, so warm bodies stand out).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.3")
    @runtimeProperty("ModSettings.max", "2.0")
    public let ngoNVThBright: Float = 0.85;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Contrast")
    @runtimeProperty("ModSettings.step", "0.02")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.9")
    public let ngoNVThContrast: Float = 0.40;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Gamma")
    @runtimeProperty("ModSettings.step", "0.02")
    @runtimeProperty("ModSettings.min", "0.60")
    @runtimeProperty("ModSettings.max", "1.60")
    public let ngoNVThGamma: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Glow (bloom)")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "4.0")
    public let ngoNVThGlow: Float = 2.2;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Custom tint")
    @runtimeProperty("ModSettings.description", "Off: the palette decides the warm tint of hot areas. On: the three sliders below.")
    public let ngoNVThCustom: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Custom tint red")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVThR: Float = 0.55;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Custom tint green")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVThG: Float = 0.50;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Custom tint blue")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVThB: Float = 0.50;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Heat outlines")
    @runtimeProperty("ModSettings.description", "Warm bodies in sight get the game's own outline.")
    public let ngoNVThOutlines: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Outline colours")
    @runtimeProperty("ModSettings.description", "By heat: white, then yellow (cyberware, a hot gun), then red (burning, a running Sandevistan). By stance: red hostile, white the rest.")
    @runtimeProperty("ModSettings.displayValues.ByHeat", "By heat")
    @runtimeProperty("ModSettings.displayValues.AllWhite", "All white")
    @runtimeProperty("ModSettings.displayValues.ByStance", "By stance")
    public let ngoNVThColours: NGONVHeatColours = NGONVHeatColours.ByHeat;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Hot from")
    @runtimeProperty("ModSettings.description", "Heat (0-1) from which an outline turns yellow.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.3")
    @runtimeProperty("ModSettings.max", "0.95")
    public let ngoNVHeatHot: Float = 0.6;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Burning from")
    @runtimeProperty("ModSettings.description", "Heat (0-1) from which an outline turns red.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVHeatBurn: Float = 0.85;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Machines too")
    @runtimeProperty("ModSettings.description", "Drones, mechs, turrets and cameras in sight are outlined and listed as well.")
    public let ngoNVThMachines: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Thermal range (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let ngoNVThRange: Float = 30.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Most outlined at once")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "4")
    @runtimeProperty("ModSettings.max", "60")
    public let ngoNVThMax: Int32 = 30;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Thermal")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Gun stays hot (seconds)")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "15.0")
    public let ngoNVGunHot: Float = 5.0;

    // ------------------------------------------------------------------------------------------------ sensing
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Sensing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Night vision range (m)")
    @runtimeProperty("ModSettings.description", "How far the optics mark what they see in night vision.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "80.0")
    public let ngoNVNightRange: Float = 40.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Sensing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Outline hostiles in night vision")
    public let ngoNVNightOutline: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Sensing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Shots heard within (m)")
    @runtimeProperty("ModSettings.description", "Hostiles firing within this range are reported with their bearing, seen or not. 0 = off.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "100.0")
    public let ngoNVHearing: Float = 50.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Sensing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Rangefinder reach (m)")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "300.0")
    public let ngoNVAimReach: Float = 150.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Sensing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Screen projection")
    @runtimeProperty("ModSettings.description", "How marks are placed on screen: the game camera's own projection, or the optics' own maths from the camera's angle of view. Try the other if marks sit off their targets.")
    @runtimeProperty("ModSettings.displayValues.GameCamera", "Game camera")
    @runtimeProperty("ModSettings.displayValues.OwnMath", "Own maths")
    public let ngoNVProjection: NGONVProjection = NGONVProjection.GameCamera;

    // ------------------------------------------------------------------------------------------------ modes 3-7
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Fusion: heat outlines")
    @runtimeProperty("ModSettings.description", "Warm bodies get the thermal outline on top of the night picture.")
    public let ngoNVFusionOutlines: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Chrome scan: range (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "5.0")
    @runtimeProperty("ModSettings.max", "50.0")
    public let ngoNVChromeRange: Float = 22.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Chrome scan: through walls")
    @runtimeProperty("ModSettings.description", "Implant signatures are read through walls (an EM sense, not sight).")
    public let ngoNVChromeWalls: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Chrome scan: outlines")
    @runtimeProperty("ModSettings.description", "Chromed bodies get the game's outline (yellow; red while an implant runs).")
    public let ngoNVChromeOutlines: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Net view: range (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let ngoNVNetRange: Float = 30.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Net view: links")
    @runtimeProperty("ModSettings.description", "Report which devices hang off which access point, and netrunner traces into V.")
    public let ngoNVNetLinks: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Net view: outlines")
    @runtimeProperty("ModSettings.description", "Cameras, turrets and netrunners get the game's outline.")
    public let ngoNVNetOutlines: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Echo: range (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "80.0")
    public let ngoNVEchoRange: Float = 35.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Echo: steps")
    @runtimeProperty("ModSettings.description", "People moving near V make step echoes (worked out from how fast they move: the game does not report their footsteps).")
    public let ngoNVEchoSteps: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Echo: how long a sound stays (seconds)")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let ngoNVEchoKeep: Float = 3.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Deep scan: range (m)")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "80.0")
    public let ngoNVDeepRange: Float = 35.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Deep scan: windows")
    @runtimeProperty("ModSettings.description", "How many data windows at most (nearest, looked at, most dangerous, then by priority).")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "1")
    @runtimeProperty("ModSettings.max", "6")
    public let ngoNVDeepWindows: Int32 = 3;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Modes")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Deep scan: through walls")
    public let ngoNVDeepWalls: Bool = false;

    // ------------------------------------------------------------------------------------------------ overlay
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Overlay")
    @runtimeProperty("ModSettings.description", "The optics' readouts drawn over the picture.")
    public let ngoNVOverlay: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Design")
    @runtimeProperty("ModSettings.displayValues.Reaper", "Reaper")
    @runtimeProperty("ModSettings.displayValues.Classic", "Classic")
    @runtimeProperty("ModSettings.displayValues.FollowHud", "Follow System Reaper HUD")
    public let ngoNVDesign: NGONVDesign = NGONVDesign.Reaper;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Opacity")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVOpacity: Float = 0.85;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Scan lines")
    @runtimeProperty("ModSettings.displayValues.Off", "Off")
    @runtimeProperty("ModSettings.displayValues.Fine", "Fine")
    @runtimeProperty("ModSettings.displayValues.Heavy", "Heavy")
    public let ngoNVScan: NGONVScan = NGONVScan.Fine;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Grain")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVGrain: Float = 0.35;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Readouts")
    @runtimeProperty("ModSettings.description", "Text readouts (gain, light, range, mode).")
    public let ngoNVReadouts: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Text size")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.6")
    @runtimeProperty("ModSettings.max", "1.8")
    public let ngoNVTextScale: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Target marks")
    @runtimeProperty("ModSettings.displayValues.None", "None")
    @runtimeProperty("ModSettings.displayValues.Aware", "Hostiles that know of V")
    @runtimeProperty("ModSettings.displayValues.All", "All hostiles")
    public let ngoNVMarks: NGONVMarks = NGONVMarks.All;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Mark size")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "2.0")
    public let ngoNVMarkSize: Float = 1.0;

    // ------------------------------------------------------------------------------------------------ overlay elements
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Marks")
    @runtimeProperty("ModSettings.description", "Target marks.")
    public let ngoNVE_marks: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Behind you")
    @runtimeProperty("ModSettings.description", "Edge warning: someone off screen has a line on V.")
    public let ngoNVE_behind: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Count")
    @runtimeProperty("ModSettings.description", "How many the optics see.")
    public let ngoNVE_count: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Seen by")
    @runtimeProperty("ModSettings.description", "Who has seen V.")
    public let ngoNVE_seen: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Chrome")
    @runtimeProperty("ModSettings.description", "Implant letters on marks.")
    public let ngoNVE_chrome: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Heat")
    @runtimeProperty("ModSettings.description", "Heat readings.")
    public let ngoNVE_heat: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Camo")
    @runtimeProperty("ModSettings.description", "Cloaked bodies seen by heat.")
    public let ngoNVE_camo: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Fired")
    @runtimeProperty("ModSettings.description", "Hot guns.")
    public let ngoNVE_fired: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Bleeding")
    @runtimeProperty("ModSettings.description", "Wounded marks.")
    public let ngoNVE_bleed: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Shots")
    @runtimeProperty("ModSettings.description", "Shots and hits on the compass.")
    public let ngoNVE_shots: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Rangefinder")
    public let ngoNVE_range: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Mode name")
    public let ngoNVE_mode: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Gain gauge")
    public let ngoNVE_gain: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Boot sequence")
    public let ngoNVE_boot: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Switch glitch (overlay)")
    @runtimeProperty("ModSettings.description", "The overlay's own tear on a switch.")
    public let ngoNVE_glitch: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Fusion: heat edges")
    public let ngoNVE_edges: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Chrome scan: implant list")
    public let ngoNVE_implants: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Net view: links")
    public let ngoNVE_links: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Net view: traces")
    public let ngoNVE_trace: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Echo: ripples")
    public let ngoNVE_ripples: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Echo: compass")
    public let ngoNVE_compass: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Deep scan: windows")
    public let ngoNVE_windows: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: elements")
    @runtimeProperty("ModSettings.category.order", "8")
    @runtimeProperty("ModSettings.displayName", "Deep scan: tags")
    public let ngoNVE_tags: Bool = true;

    // ------------------------------------------------------------------------------------------------ overlay colours
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Main colour (hue)")
    @runtimeProperty("ModSettings.description", "The overlay's main ink. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCMain: Float = 40.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Dim colour (hue)")
    @runtimeProperty("ModSettings.description", "Secondary ink. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCDim: Float = 40.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Threat colour (hue)")
    @runtimeProperty("ModSettings.description", "Hostiles, warnings of fire. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCThreat: Float = 355.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Heat colour (hue)")
    @runtimeProperty("ModSettings.description", "Heat readings. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCHeat: Float = 20.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Warning colour (hue)")
    @runtimeProperty("ModSettings.description", "Low charge and cautions. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCWarn: Float = 48.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Cold colour (hue)")
    @runtimeProperty("ModSettings.description", "Cold, calm readings. Used with the Custom colour. 0 = the palette's own.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCCold: Float = 190.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Accent colour (hue)")
    @runtimeProperty("ModSettings.description", "Overrides the current mode's own colour (0 = the mode's own). Any palette.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "360.0")
    public let ngoNVCAccent: Float = 0.0;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Colour strength")
    @runtimeProperty("ModSettings.description", "Saturation of the custom colours.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVCSat: Float = 0.75;

    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Overlay: custom colours")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Colour brightness")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.2")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ngoNVCVal: Float = 0.95;

    // ------------------------------------------------------------------------------------------------ lore
    @runtimeProperty("ModSettings.mod", "NGO - Night Vision")
    @runtimeProperty("ModSettings.category", "Lore")
    @runtimeProperty("ModSettings.category.order", "9")
    @runtimeProperty("ModSettings.displayName", "Needs Kiroshi optics")
    @runtimeProperty("ModSettings.description", "The modes only work with cyber-eyes installed (the game's own cyber-eye flag on V).")
    public let ngoNVNeedEyes: Bool = false;

    private cb func OnLoad() {
        NGONVListen(this);
    }

    private cb func OnReload() {
        NGONVListen(this);
    }

    public static func Get() -> ref<NGONVSettings> {
        return GameInstance.GetScriptableServiceContainer().GetService(n"NGONightVision.NGONVSettings") as NGONVSettings;
    }

    // the live settings, or their defaults while the service is not there
    public static func Now() -> ref<NGONVSettings> {
        let s: ref<NGONVSettings> = NGONVSettings.Get();
        return IsDefined(s) ? s : new NGONVSettings();
    }

    // one string that changes whenever a value the effect files are tuned from changes (they are reloaded then)
    public func LookKey() -> String {
        return FloatToStringPrec(this.ngoNVAmpMax, 2) + "/" + FloatToStringPrec(this.ngoNVAmpMin, 2) + "/" + IntToString(EnumInt(this.ngoNVPalette))
            + "/" + FloatToStringPrec(this.ngoNVTint, 2) + "/" + FloatToStringPrec(this.ngoNVDesat, 2) + "/" + FloatToStringPrec(this.ngoNVContrast, 2)
            + "/" + FloatToStringPrec(this.ngoNVGamma, 2) + "/" + FloatToStringPrec(this.ngoNVGlow, 2) + "/" + FloatToStringPrec(this.ngoNVScene, 2)
            + "/" + FloatToStringPrec(this.ngoNVVignette, 2) + "/" + FloatToStringPrec(this.ngoNVFringe, 2)
            + "/" + FloatToStringPrec(this.ngoNVHiR, 2) + FloatToStringPrec(this.ngoNVHiG, 2) + FloatToStringPrec(this.ngoNVHiB, 2)
            + "/" + FloatToStringPrec(this.ngoNVShR, 2) + FloatToStringPrec(this.ngoNVShG, 2) + FloatToStringPrec(this.ngoNVShB, 2)
            + "/" + FloatToStringPrec(this.ngoNVThBright, 2) + "/" + FloatToStringPrec(this.ngoNVThContrast, 2) + "/" + FloatToStringPrec(this.ngoNVThGamma, 2)
            + "/" + FloatToStringPrec(this.ngoNVThGlow, 2) + "/" + (this.ngoNVThCustom ? "c" : "p")
            + FloatToStringPrec(this.ngoNVThR, 2) + FloatToStringPrec(this.ngoNVThG, 2) + FloatToStringPrec(this.ngoNVThB, 2);
    }
}

@if(ModuleExists("ModSettingsModule"))
public func NGONVListen(l: ref<IScriptable>) -> Void {
    ModSettings.RegisterListenerToClass(l);
}

@if(!ModuleExists("ModSettingsModule"))
public func NGONVListen(l: ref<IScriptable>) -> Void {}

// Sandevistan Protocol - settings (Settings -> Mods -> NGO - Sandevistan), 2026-12-09.
// (2026-12-13, settings declutter) A short main page; every number behind "Show advanced settings" (ModSettings.dependency on
// each Advanced and Debug row; the Advanced categories come last by category.order either way). The tree's debug switches
// and the technique test mode are off by default (a public install must not unlock every perk). Settings that no longer
// matter at the defaults are kept under "Archived - ..." (after Debug) as a fallback, never removed.
// Without Mod Settings the defaults below hold. The tree's own debug strip flips the same fields.
module SandevistanProtocol

public class SPSettings extends ScriptableService {
    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Sandevistan")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Overdrive drives the Sandevistan")
    @runtimeProperty("ModSettings.description", "On: no charge and no cooldown; the slow deepens the longer it runs. Off: the game's own Sandevistan.")
    public let odOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Sandevistan")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "V's own time")
    @runtimeProperty("ModSettings.description", "How fast V herself moves while any Sandevistan runs (1.00 = normal). The world's slow comes from the implant.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "2.0")
    public let vBase: Float = 1.2;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Sandevistan")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Show advanced settings")
    @runtimeProperty("ModSettings.description", "Shows the Advanced categories (every number of every part: Overdrive, speed, the perks' tuning, Phase and Distortion, Insight, the body, HUD position) and Debug (the tree's debug switches, logs) at the end of this page. Off hides them; the values stay as they are.")
    public let showAdvanced: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Dash")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Longer dash")
    @runtimeProperty("ModSettings.description", "V's standard dodge and dash go farther and leave the Sandevistan trail, whenever a Sandevistan is installed.")
    public let dashOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Dash")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Dash push")
    @runtimeProperty("ModSettings.description", "Multiplies the dodge's push (1 = the game's).")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "4.0")
    public let dashPush: Float = 1.35;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Dash")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Endless dashes (lifts Gemini III's count)")
    @runtimeProperty("ModSettings.description", "No limit on dashes on the ground or in the air (the one-air-dash rule, Gemini III's count and stamina are lifted), only the short gap below. Each dash still costs Overdrive. Air dashes still need the game's air-dash perk.")
    public let dashEndless: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Phase builds up")
    @runtimeProperty("ModSettings.description", "On: time deep in the Sandevistan wears V (Phase) and the dives past Fluctuation Points leave Distortion. Off: neither changes.")
    public let phOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "The body pays")
    @runtimeProperty("ModSettings.description", "Phase I: tremor and coughing. Phase II: the Sandevistan glitches, sometimes fails to start, stray slow pulses.")
    public let bodyOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Health floor")
    @runtimeProperty("ModSettings.description", "A come-down never takes V below this percent of health: the Sandevistan does not kill.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "90.0")
    public let healthFloor: Float = 25.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Stutters")
    @runtimeProperty("ModSettings.description", "Under strain the implant stutters: for a moment (0.1-0.3 s) time snaps back to normal, then the slow catches again. More often and longer the deeper you are; Phase II and worse adds stray ones at any depth. Grit makes them 30 % rarer.")
    public let stOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Control at depth")
    @runtimeProperty("ModSettings.description", "Deep in the Sandevistan the hands lose their hold: your gun's aim sway (seen while aiming down sights) grows and quickens, and fast turns smear the screen. Input is never delayed. Steady Hands halves the sway.")
    public let csOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Wear")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Point I opens")
    @runtimeProperty("ModSettings.description", "Past Point I (with the perk Let Go): V's sprint becomes a blur and enemies' aim slips while she moves fast.")
    public let p1On: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Kerenzikov")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Kerenzikov as a short Sandevistan")
    @runtimeProperty("ModSettings.description", "V's Kerenzikov is a flick of the same craft: it lasts at most the time below, has no cooldown, and every use adds Overdrive and Distortion.")
    public let krOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Camera and screen feel")
    @runtimeProperty("ModSettings.description", "How V feels the implant: the camera sways and shakes, the screen swims when she is unwell. Off: none of it (the meters and rules stay).")
    public let feelOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Unwell: sway strength")
    @runtimeProperty("ModSettings.description", "How hard the camera sways (slow, sick) when V is fully unwell. Every tremor, coughing fit, glitch, stutter and come-down makes her more unwell; it eases back down by itself.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2.0")
    public let feelSway: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Unwell: drunk screen")
    @runtimeProperty("ModSettings.description", "The game's drunk screen in three steps as V gets more unwell (from 0.3, 0.65 and 1.05 on the unwell scale).")
    public let feelScreen: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Short circuit")
    @runtimeProperty("ModSettings.description", "A tiny electrical zap, a spark on screen and a small jolt each time the Sandevistan refuses to start, cuts out by itself, or a dash has no room.")
    public let scOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Glitch on a stutter")
    @runtimeProperty("ModSettings.description", "A glitch on the screen and a small jolt of the camera with each stutter.")
    public let stFx: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Smear on fast turns")
    @runtimeProperty("ModSettings.description", "A fast turn of the camera smears the screen for a moment; at depth smaller turns are enough.")
    public let smOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Feel (camera and screen)")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Blur on screen")
    @runtimeProperty("ModSettings.description", "A blur over the screen while V sprints past Point I.")
    public let p1Blur: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Screens and HUD")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Meters on the HUD")
    @runtimeProperty("ModSettings.description", "Overdrive, Phase and Distortion as three bars on the HUD, while any of them is above zero.")
    public let hudOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Screens and HUD")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Background opacity")
    @runtimeProperty("ModSettings.description", "How dark the tree screen's background is over the game. Lower = more of the blurred game shows through.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.30")
    @runtimeProperty("ModSettings.max", "1.00")
    public let screenOpacity: Float = 0.72;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Controls")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Technique key")
    @runtimeProperty("ModSettings.description", "Inside the Sandevistan: tap = the technique of the weapon in hand (blade / fists: Shadow Step tags, gun: Angle Lock); hold 0.5 s past a Fluctuation Point = that branch's edge technique. Default T: the phone key, kept from the phone while the Sandevistan runs (switch below). Outside the Sandevistan the key does nothing of ours.")
    public let spTechKeyT: EInputKey = EInputKey.IK_T;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Controls")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "No phone while it runs")
    @runtimeProperty("ModSettings.description", "While the Sandevistan runs, the phone key (T) does not open the phone or answer a call - so T can be the Technique key. Outside the Sandevistan the phone works as always.")
    public let phoneBlock: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Overdrive")
    @runtimeProperty("ModSettings.category.order", "10")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Rise per second")
    @runtimeProperty("ModSettings.description", "How fast Overdrive climbs while the Sandevistan runs (at 0).")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "20.0")
    public let odRise: Float = 4.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Overdrive")
    @runtimeProperty("ModSettings.category.order", "10")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Rise doubles at")
    @runtimeProperty("ModSettings.description", "The Overdrive at which it climbs twice as fast: the deeper, the faster it pulls.")
    @runtimeProperty("ModSettings.step", "10.0")
    @runtimeProperty("ModSettings.min", "30.0")
    @runtimeProperty("ModSettings.max", "600.0")
    public let odRiseGrowth: Float = 150.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Overdrive")
    @runtimeProperty("ModSettings.category.order", "10")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Fall per second (share)")
    @runtimeProperty("ModSettings.description", "After it ends Overdrive falls by this share of itself each second.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.02")
    @runtimeProperty("ModSettings.max", "0.60")
    public let odFallShare: Float = 0.08;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Overdrive")
    @runtimeProperty("ModSettings.category.order", "10")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Fall per second (least)")
    @runtimeProperty("ModSettings.description", "Overdrive falls at least this much a second.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "20.0")
    public let odFallMin: Float = 2.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Speed")
    @runtimeProperty("ModSettings.category.order", "11")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Overclock: world per point")
    @runtimeProperty("ModSettings.description", "Past each Fluctuation Point the world's slow is multiplied by this once more (0.85 = 15 % deeper a point).")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "1.0")
    public let ocWorld: Float = 0.85;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Speed")
    @runtimeProperty("ModSettings.category.order", "11")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Overclock: V per point")
    @runtimeProperty("ModSettings.description", "Past each Fluctuation Point V's own time is multiplied by this once more.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "1.5")
    public let ocV: Float = 1.1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Speed")
    @runtimeProperty("ModSettings.category.order", "11")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Ease (seconds)")
    @runtimeProperty("ModSettings.description", "How long a change of speed (passing a point, the implant's own value changing) takes to settle.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2.0")
    public let spdEase: Float = 0.4;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Dash hold")
    @runtimeProperty("ModSettings.description", "Seconds the dodge keeps going (the game's is 0.2).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.2")
    @runtimeProperty("ModSettings.max", "1.0")
    public let dashHold: Float = 0.35;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Dash effect")
    @runtimeProperty("ModSettings.description", "Plays the game's dash effect on every dodge, not only with the Dash perk.")
    public let dashFx: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Overdrive per dash")
    @runtimeProperty("ModSettings.description", "Overdrive every dash adds, also outside the Sandevistan: a dash is a short Sandevistan.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "20.0")
    public let dashOverdrive: Float = 8.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Dash needs room in Overdrive")
    @runtimeProperty("ModSettings.description", "A dash costs Overdrive. With no room left under the cap it comes out short and the implant sparks; with part of the room, part of the way.")
    public let dashRoomOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Dash with no room")
    @runtimeProperty("ModSettings.description", "How far a dash with no room left goes, against the game's own dodge (1 = the game's).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "1.0")
    public let dashNoRoom: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Dash")
    @runtimeProperty("ModSettings.category.order", "12")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Gap between dashes (seconds)")
    @runtimeProperty("ModSettings.description", "Real time before the next dash can start. The game's own is 0.4.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.4")
    public let dashGap: Float = 0.1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "From Overdrive")
    @runtimeProperty("ModSettings.description", "Stutters start above this Overdrive.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "20.0")
    @runtimeProperty("ModSettings.max", "200.0")
    public let stAbove: Float = 80.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "How often (per second, 80 above the start)")
    @runtimeProperty("ModSettings.description", "Chance per second of a stutter when Overdrive is 80 above the start (160 by default); grows in a straight line from the start.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let stRate: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Shortest (seconds)")
    @runtimeProperty("ModSettings.description", "A stutter lasts at least this long.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.05")
    @runtimeProperty("ModSettings.max", "1.0")
    public let stMin: Float = 0.1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Longest (seconds)")
    @runtimeProperty("ModSettings.description", "A deep stutter lasts up to this long.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.05")
    @runtimeProperty("ModSettings.max", "2.0")
    public let stMax: Float = 0.3;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Phase stutters (per second, per degree above I)")
    @runtimeProperty("ModSettings.description", "Stray stutters from wear: Phase II adds this chance per second at any depth, Phase III twice, and so on.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let stPhase: Float = 0.05;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "From Overdrive")
    @runtimeProperty("ModSettings.description", "Sway and smear start above this Overdrive and grow over the next 100.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "200.0")
    public let csAbove: Float = 60.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Aim sway (extra at full depth)")
    @runtimeProperty("ModSettings.description", "How much wider the gun's sway gets 100 above the start: 3.0 = four times its own.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let swAmp: Float = 3.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Sway speed-up")
    @runtimeProperty("ModSettings.description", "How much quicker the sway pattern runs at full depth (0.5 = in half the time).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.9")
    public let swFast: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Smear: turn speed (deg/s)")
    @runtimeProperty("ModSettings.description", "How fast a turn must be at the start of the range; 60 % of it at full depth.")
    @runtimeProperty("ModSettings.step", "10.0")
    @runtimeProperty("ModSettings.min", "60.0")
    @runtimeProperty("ModSettings.max", "900.0")
    public let smTurn: Float = 240.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Stutters and control")
    @runtimeProperty("ModSettings.category.order", "13")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Smear: hold (seconds)")
    @runtimeProperty("ModSettings.description", "How long a smear stays after the turn.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.05")
    @runtimeProperty("ModSettings.max", "1.5")
    public let smHold: Float = 0.25;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim")
    @runtimeProperty("ModSettings.description", "With the perk: starting the Sandevistan with a gun out turns your aim onto the nearest head (a quick eased turn). Level 2: every kill inside it turns onto the next.")
    public let paOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim: start angle (deg)")
    @runtimeProperty("ModSettings.description", "The head must be within this many degrees of your crosshair when the Sandevistan starts.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "45.0")
    public let paAngle: Float = 10.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim: next after a kill (deg)")
    @runtimeProperty("ModSettings.description", "Level 2: after a kill, the next head within this many degrees.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "90.0")
    public let paNext: Float = 30.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim: turn time (seconds)")
    @runtimeProperty("ModSettings.description", "How long the eased turn takes.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.03")
    @runtimeProperty("ModSettings.max", "0.6")
    public let paSecs: Float = 0.15;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim: reach (m)")
    @runtimeProperty("ModSettings.description", "Heads farther than this are left alone.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "5.0")
    @runtimeProperty("ModSettings.max", "150.0")
    public let paRange: Float = 50.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Pre-aim: Overdrive a turn")
    @runtimeProperty("ModSettings.description", "Each turn adds this much Overdrive.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "20.0")
    public let paOverdrive: Float = 4.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance")
    @runtimeProperty("ModSettings.description", "With the perk: quick melee lunges to the enemy under the crosshair from far away (the game's own lunge, longer), facing it on the way. Works outside the Sandevistan too, for more Overdrive.")
    public let clOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance: reach (m)")
    @runtimeProperty("ModSettings.description", "Level 1 reach.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "3.0")
    @runtimeProperty("ModSettings.max", "40.0")
    public let clRange: Float = 12.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance level 2: reach (m)")
    @runtimeProperty("ModSettings.description", "Level 2 reach.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "3.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let clRange2: Float = 20.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance: lunge speed (m/s)")
    @runtimeProperty("ModSettings.description", "How fast the lunge travels (the time is the distance over this, at most 0.6 s).")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "150.0")
    public let clSpeed: Float = 45.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance: Overdrive inside")
    @runtimeProperty("ModSettings.description", "A long lunge inside the Sandevistan adds this.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "30.0")
    public let clOverdrive: Float = 8.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Closing Distance: Overdrive outside")
    @runtimeProperty("ModSettings.description", "A long lunge outside the Sandevistan adds this.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "40.0")
    public let clOutside: Float = 16.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slide Burst")
    @runtimeProperty("ModSettings.description", "With the perk: a slide started inside the Sandevistan holds the implant steady (no stutter, no aim sway) and slows less.")
    public let sbOn: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slide Burst: steady (seconds)")
    @runtimeProperty("ModSettings.description", "How long the implant holds steady after the slide starts.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "3.0")
    public let sbSteady: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slide Burst: slowing down")
    @runtimeProperty("ModSettings.description", "The slide's slowing down is multiplied by this (0.5 = it carries twice as long).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.05")
    @runtimeProperty("ModSettings.max", "1.0")
    public let sbDecel: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slide Burst: Overdrive")
    @runtimeProperty("ModSettings.description", "A Slide Burst adds this.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "20.0")
    public let sbOverdrive: Float = 6.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Afterstep: farther a level")
    @runtimeProperty("ModSettings.description", "Inside the Sandevistan each Afterstep level pushes a dash this much farther (0.25 = 25 % a level).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let asPush: Float = 0.25;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Afterstep level 2: held longer")
    @runtimeProperty("ModSettings.description", "Level 2 holds the dash this many times longer, so it carries on; it also costs half the Overdrive.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let asHold2: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slipstream: most evasion (%)")
    @runtimeProperty("ModSettings.description", "Inside the Sandevistan, moving sideways across your view makes this share of hits miss at full speed.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "90.0")
    public let slMax: Float = 40.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slipstream: from (m/s sideways)")
    @runtimeProperty("ModSettings.description", "No evasion below this sideways speed.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "15.0")
    public let slFrom: Float = 3.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Perk tuning")
    @runtimeProperty("ModSettings.category.order", "14")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slipstream: full at (m/s sideways)")
    @runtimeProperty("ModSettings.description", "The most evasion at this sideways speed.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "30.0")
    public let slFull: Float = 10.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Phase per second above 80")
    @runtimeProperty("ModSettings.description", "Phase added each second the Sandevistan runs with Overdrive above 80. Phase I at 1.0, II at 2.0.")
    @runtimeProperty("ModSettings.step", "0.005")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.2")
    public let phAbove: Float = 0.02;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Phase per second past a point")
    @runtimeProperty("ModSettings.description", "Phase added each second past a Fluctuation Point, times the point (II counts double).")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.5")
    public let phPast: Float = 0.05;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Phase per come-down")
    @runtimeProperty("ModSettings.description", "Phase added by every come-down.")
    @runtimeProperty("ModSettings.step", "0.02")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let phComedown: Float = 0.10;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Healing out of combat")
    @runtimeProperty("ModSettings.description", "Phase healed per in-game hour out of combat (sleeping or waiting counts).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let phHealOut: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Healing in combat")
    @runtimeProperty("ModSettings.description", "Phase healed per in-game hour during a fight.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let phHealIn: Float = 0.1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Phase pulls deeper")
    @runtimeProperty("ModSettings.description", "High Phase makes Overdrive rise faster and fall slower: x(1 + this x Phase).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let phFeed: Float = 0.15;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Distortion per second past a point")
    @runtimeProperty("ModSettings.description", "Distortion added each second past a Fluctuation Point, times the point. Distortion II opens Point II.")
    @runtimeProperty("ModSettings.step", "0.005")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.3")
    public let dsPast: Float = 0.03;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Distortion slows healing")
    @runtimeProperty("ModSettings.description", "Phase heals / (1 + this x Distortion).")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3.0")
    public let dsSlow: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Distortion from slowed time")
    @runtimeProperty("ModSettings.description", "Every slowing of time on V is a small Sandevistan: each second of it adds this much Distortion at full strength, less for a lighter slow (the Sandevistan at world x0.30 adds 70 %). Kerenzikov, Deadeye, other mods' slow motion and the Sandevistan itself all count. Menus, the weapon wheel and photo mode do not.")
    @runtimeProperty("ModSettings.step", "0.001")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.05")
    public let dsDilation: Float = 0.005;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Scanner slow counts")
    @runtimeProperty("ModSettings.description", "The scanner's slowed time also adds Distortion.")
    public let dsScanner: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Phase and Distortion")
    @runtimeProperty("ModSettings.category.order", "15")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Days to cure Distortion")
    @runtimeProperty("ModSettings.description", "In-game days without any Sandevistan installed that take all Distortion away.")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let dsCureDays: Float = 10.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Insight")
    @runtimeProperty("ModSettings.category.order", "16")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Insight for a new depth")
    @runtimeProperty("ModSettings.description", "Insight the first time Overdrive ever reaches 40, 60 and 80 (each once).")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "10")
    public let inDepth: Int32 = 1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Insight")
    @runtimeProperty("ModSettings.category.order", "16")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Insight for a new point")
    @runtimeProperty("ModSettings.description", "Insight the first time V touches a Fluctuation Point, times the point (I = 1x, II = 2x).")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "20")
    public let inPoint: Int32 = 3;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Insight")
    @runtimeProperty("ModSettings.category.order", "16")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Seconds past a point for 1 Insight")
    @runtimeProperty("ModSettings.description", "Every this many seconds past a Fluctuation Point gives 1 Insight.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "5.0")
    @runtimeProperty("ModSettings.max", "120.0")
    public let inPastSecs: Float = 20.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Insight")
    @runtimeProperty("ModSettings.category.order", "16")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Insight for a hard come-down")
    @runtimeProperty("ModSettings.description", "Insight for a come-down V lives through while Phase is at the degree below or worse.")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "10")
    public let inComedown: Int32 = 1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Insight")
    @runtimeProperty("ModSettings.category.order", "16")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Hard come-down from Phase")
    @runtimeProperty("ModSettings.description", "The Phase degree from which a come-down earns Insight.")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "1")
    @runtimeProperty("ModSettings.max", "4")
    public let inComedownDegree: Int32 = 2;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Come-down above")
    @runtimeProperty("ModSettings.description", "Ending the Sandevistan above this Overdrive brings a come-down.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "20.0")
    @runtimeProperty("ModSettings.max", "200.0")
    public let cdAbove: Float = 80.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Come-down length")
    @runtimeProperty("ModSettings.description", "Seconds of come-down at the threshold.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "10.0")
    public let cdBase: Float = 1.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Come-down per 10 above")
    @runtimeProperty("ModSettings.description", "Seconds added for every 10 Overdrive above the threshold.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "5.0")
    public let cdPer10: Float = 0.6;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Come-down longest")
    @runtimeProperty("ModSettings.description", "The longest a come-down lasts.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "20.0")
    public let cdMax: Float = 6.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "V's speed in a come-down")
    @runtimeProperty("ModSettings.description", "V's own time during a come-down (1 = normal).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.30")
    @runtimeProperty("ModSettings.max", "1.00")
    public let cdSpeed: Float = 0.75;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Come-down")
    @runtimeProperty("ModSettings.category.order", "17")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Health per 10 above")
    @runtimeProperty("ModSettings.description", "Percent of health a come-down takes for every 10 Overdrive above the threshold.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "20.0")
    public let cdHealth: Float = 4.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Point I")
    @runtimeProperty("ModSettings.category.order", "18")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Shots that slip")
    @runtimeProperty("ModSettings.description", "Percent of hits on V that miss while she is past Point I and moving fast.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "90.0")
    public let p1Evasion: Float = 35.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Point I")
    @runtimeProperty("ModSettings.category.order", "18")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Fast from")
    @runtimeProperty("ModSettings.description", "Metres a second V must move for shots to slip.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "1.0")
    @runtimeProperty("ModSettings.max", "15.0")
    public let p1Speed: Float = 5.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Point I")
    @runtimeProperty("ModSettings.category.order", "18")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Sprint blur speed")
    @runtimeProperty("ModSettings.description", "V's own time is this much faster while she sprints past Point I (0.25 = +25 %).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.0")
    public let p1Sprint: Float = 0.25;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Tremor every")
    @runtimeProperty("ModSettings.description", "Seconds between tremors at Phase I (shorter each degree).")
    @runtimeProperty("ModSettings.step", "1.0")
    @runtimeProperty("ModSettings.min", "2.0")
    @runtimeProperty("ModSettings.max", "60.0")
    public let trGap: Float = 9.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Cough every")
    @runtimeProperty("ModSettings.description", "Seconds between coughing fits out of the Sandevistan at Phase I and worse.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "300.0")
    public let coughGap: Float = 60.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Glitch every")
    @runtimeProperty("ModSettings.description", "Seconds between Sandevistan glitches (screen flicker) at Phase II and worse.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "5.0")
    @runtimeProperty("ModSettings.max", "300.0")
    public let glGap: Float = 40.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Failed starts")
    @runtimeProperty("ModSettings.description", "Percent of Sandevistan starts that fail at Phase II and worse. Pressing again within 1.5 s always works.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "90.0")
    public let glFail: Float = 25.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slow pulse every")
    @runtimeProperty("ModSettings.description", "Seconds between stray slow pulses (time stutters for a moment) at Phase II and worse, out of the Sandevistan.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "600.0")
    public let pulseGap: Float = 75.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slow pulse depth")
    @runtimeProperty("ModSettings.description", "World speed during a stray pulse.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "0.9")
    public let pulseWorld: Float = 0.45;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - The body")
    @runtimeProperty("ModSettings.category.order", "19")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Slow pulse length")
    @runtimeProperty("ModSettings.description", "Seconds a stray pulse lasts.")
    @runtimeProperty("ModSettings.step", "0.1")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "2.0")
    public let pulseSecs: Float = 0.4;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Unwell: recovery per second")
    @runtimeProperty("ModSettings.description", "How fast the unwell level falls back (to the floor Phase gives). 0.12 = a full sickness fades in about 8 s.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.01")
    @runtimeProperty("ModSettings.max", "1.0")
    public let feelFade: Float = 0.12;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Unwell: floor per Phase degree")
    @runtimeProperty("ModSettings.description", "Phase keeps V this unwell all the time, per felt degree (Grit makes it one degree milder). 0.15: Phase I barely, Phase II the first drunk step stays.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.5")
    public let feelBase: Float = 0.15;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Tremor shake")
    @runtimeProperty("ModSettings.description", "Strength of the tremor's camera shake at Phase I (stronger each degree; the game's drilling shake, 1 = its own strength). Steady Hands takes it away at I-II.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2.0")
    public let trWeight: Float = 0.8;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Coughing fit sickness")
    @runtimeProperty("ModSettings.description", "How much more unwell a coughing fit makes V (it also heaves the breath and shakes the camera).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.5")
    public let coughFeel: Float = 0.6;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Come-down sickness")
    @runtimeProperty("ModSettings.description", "How much more unwell a come-down makes V (10 % more per second of come-down).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.5")
    public let cdFeel: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Camera swim inside the Sandevistan")
    @runtimeProperty("ModSettings.description", "Inside the Sandevistan: the camera swims more the deeper V runs (from the control range's start; this is its weight 100 above it).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2.0")
    public let csCam: Float = 0.8;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Short circuit: sound")
    @runtimeProperty("ModSettings.description", "0 none, 1 the Short Circuit quickhack's zap, 2 cyberware malfunction, 3 electrocuted.")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "3")
    public let scSound: Int32 = 1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Short circuit: screen")
    @runtimeProperty("ModSettings.description", "0 none, 1 electric spark (electrocuted), 2 hack glitch, 3 both.")
    @runtimeProperty("ModSettings.step", "1")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "3")
    public let scScreen: Int32 = 1;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Feel")
    @runtimeProperty("ModSettings.category.order", "20")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Short circuit: length")
    @runtimeProperty("ModSettings.description", "Seconds the screen part lasts.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.1")
    @runtimeProperty("ModSettings.max", "1.0")
    public let scSecs: Float = 0.3;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - HUD")
    @runtimeProperty("ModSettings.category.order", "21")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Always shown")
    @runtimeProperty("ModSettings.description", "Show the bars also when all three are at zero.")
    public let hudAlways: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - HUD")
    @runtimeProperty("ModSettings.category.order", "21")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Step aside for System Reaper HUD")
    @runtimeProperty("ModSettings.description", "When NGO - System Reaper HUD draws the three meters itself, these bars are hidden.")
    public let hudReaperHides: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - HUD")
    @runtimeProperty("ModSettings.category.order", "21")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Left")
    @runtimeProperty("ModSettings.description", "Distance of the bars from the left edge (screen 3840 wide).")
    @runtimeProperty("ModSettings.step", "10.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "3600.0")
    public let hudX: Float = 90.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - HUD")
    @runtimeProperty("ModSettings.category.order", "21")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Top")
    @runtimeProperty("ModSettings.description", "Distance of the bars from the top edge (screen 2160 high).")
    @runtimeProperty("ModSettings.step", "10.0")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "2100.0")
    public let hudY: Float = 1560.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - HUD")
    @runtimeProperty("ModSettings.category.order", "21")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Size")
    @runtimeProperty("ModSettings.description", "Size of the bars.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.5")
    @runtimeProperty("ModSettings.max", "2.0")
    public let hudScale: Float = 1.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Kerenzikov")
    @runtimeProperty("ModSettings.category.order", "22")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Lasts (seconds, real time)")
    @runtimeProperty("ModSettings.description", "The slow ends after this, or sooner if the implant's own time is shorter.")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.2")
    @runtimeProperty("ModSettings.max", "3.0")
    public let krSecs: Float = 0.5;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Kerenzikov")
    @runtimeProperty("ModSettings.category.order", "22")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "No cooldown")
    @runtimeProperty("ModSettings.description", "The Kerenzikov can start again at once.")
    public let krNoCooldown: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Kerenzikov")
    @runtimeProperty("ModSettings.category.order", "22")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Overdrive per use")
    @runtimeProperty("ModSettings.description", "Each Kerenzikov adds this much Overdrive, like a short Sandevistan.")
    @runtimeProperty("ModSettings.step", "0.5")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "30.0")
    public let krOverdrive: Float = 4.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Advanced - Kerenzikov")
    @runtimeProperty("ModSettings.category.order", "22")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Distortion per use")
    @runtimeProperty("ModSettings.description", "Each Kerenzikov adds this much Distortion on top of its slowed time.")
    @runtimeProperty("ModSettings.step", "0.001")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "0.2")
    public let krDistortion: Float = 0.01;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Reveal all perks")
    @runtimeProperty("ModSettings.description", "Show every perk in the tree, also the ones that stay unread until V has been deep enough. Off by default.")
    public let debugReveal: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Unlock all perks")
    @runtimeProperty("ModSettings.description", "Learn any perk without Reflexes, Fluctuation Points, the perks before it or Insight. Off by default.")
    public let debugUnlock: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Debug strip in the tree")
    @runtimeProperty("ModSettings.description", "Buttons in the tree screen: reveal / unlock all, +5 Insight, forget all, and the meters set by hand to see how the screen answers them.")
    public let debugStrip: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Show what a press would do")
    @runtimeProperty("ModSettings.description", "Test mode while the techniques are not built: each press of the Technique key (and a hold of the Sandevistan key) says on screen what it would do - weapon, target, depth.")
    public let techTest: Bool = false;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Log dash distances")
    @runtimeProperty("ModSettings.description", "Writes each dash's length into the log (also with the longer dash off, to compare).")
    public let dashLog: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Debug")
    @runtimeProperty("ModSettings.category.order", "30")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Insight is earned")
    @runtimeProperty("ModSettings.description", "On: V earns Insight by going deeper. Off: only the debug strip gives it.")
    public let inOn: Bool = true;

    // (2026-12-13) Archived (the player: archive, never remove): the old speed curve. On by default the implant's fixed
    // speed is the rule; switch "Speed is the implant's" off to fall back to the curve the four numbers below shape.

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Archived - old speed curve")
    @runtimeProperty("ModSettings.category.order", "40")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Speed is the implant's")
    @runtimeProperty("ModSettings.description", "On: the world's slow is your Sandevistan's own, the same from the first second to the last; Overdrive does not change it. Only past a Fluctuation Point does the implant overclock beyond it. Off: the old curve (world and V speed grow with Overdrive, the four Overdrive settings below).")
    public let spdFixed: Bool = true;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Archived - old speed curve")
    @runtimeProperty("ModSettings.category.order", "40")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "World speed at the start")
    @runtimeProperty("ModSettings.description", "World time at Overdrive 0 (1 = normal speed).")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.30")
    @runtimeProperty("ModSettings.max", "1.00")
    public let worldStart: Float = 0.80;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Archived - old speed curve")
    @runtimeProperty("ModSettings.category.order", "40")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "World speed at the bottom")
    @runtimeProperty("ModSettings.description", "World time the slow tends to as Overdrive grows without end.")
    @runtimeProperty("ModSettings.step", "0.01")
    @runtimeProperty("ModSettings.min", "0.01")
    @runtimeProperty("ModSettings.max", "0.50")
    public let worldDeep: Float = 0.04;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Archived - old speed curve")
    @runtimeProperty("ModSettings.category.order", "40")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "Depth scale")
    @runtimeProperty("ModSettings.description", "Overdrive at which the slow has gone about two thirds of the way down.")
    @runtimeProperty("ModSettings.step", "5.0")
    @runtimeProperty("ModSettings.min", "10.0")
    @runtimeProperty("ModSettings.max", "300.0")
    public let depthScale: Float = 60.0;

    @runtimeProperty("ModSettings.mod", "NGO - Sandevistan")
    @runtimeProperty("ModSettings.category", "Archived - old speed curve")
    @runtimeProperty("ModSettings.category.order", "40")
    @runtimeProperty("ModSettings.dependency", "showAdvanced")
    @runtimeProperty("ModSettings.displayName", "V's extra speed")
    @runtimeProperty("ModSettings.description", "How much faster than normal V gets at full depth (0.5 = 1.5 times).")
    @runtimeProperty("ModSettings.step", "0.05")
    @runtimeProperty("ModSettings.min", "0.0")
    @runtimeProperty("ModSettings.max", "1.50")
    public let vExtra: Float = 0.50;

    private cb func OnLoad() {
        SPSettingsListen(this);
    }

    private cb func OnReload() {
        SPSettingsListen(this);
    }

    public static func Get() -> ref<SPSettings> {
        return GameInstance.GetScriptableServiceContainer().GetService(n"SandevistanProtocol.SPSettings") as SPSettings;
    }

    // the live settings, or their defaults when the service is not there yet
    public static func Now() -> ref<SPSettings> {
        let s = SPSettings.Get();
        return IsDefined(s) ? s : new SPSettings();
    }

    public static func Opacity() -> Float {
        let s = SPSettings.Get();
        return IsDefined(s) ? ClampF(s.screenOpacity, 0.3, 1.0) : 0.72;
    }

    public static func Reveal() -> Bool {
        let s = SPSettings.Get();
        return IsDefined(s) ? s.debugReveal : false;
    }

    public static func Unlock() -> Bool {
        let s = SPSettings.Get();
        return IsDefined(s) ? s.debugUnlock : false;
    }

    public static func Strip() -> Bool {
        let s = SPSettings.Get();
        return IsDefined(s) ? s.debugStrip : false;
    }

    public static func SetReveal(on: Bool) -> Void {
        let s = SPSettings.Get();
        if IsDefined(s) {
            s.debugReveal = on;
        }
    }

    public static func SetUnlock(on: Bool) -> Void {
        let s = SPSettings.Get();
        if IsDefined(s) {
            s.debugUnlock = on;
        }
    }
}

@if(ModuleExists("ModSettingsModule"))
public func SPSettingsListen(l: ref<IScriptable>) -> Void {
    ModSettings.RegisterListenerToClass(l);
}

@if(!ModuleExists("ModSettingsModule"))
public func SPSettingsListen(l: ref<IScriptable>) -> Void {}

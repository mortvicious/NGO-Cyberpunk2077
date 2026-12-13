# Sandevistan Protocol - working notes (2026-12-09)

A separate mod from Local Fixes: V's Sandevistan as deep, learnable dark craft. Design: the Claude Doc
"Sandevistan Protocol - abilities and perks" (https://claude.ai/artifact/CwV1MZtYPHu4jMi5QZoXrA). Plan and progress:
`Progress - Sandevistan Protocol.html` in the project root (edit its DATA block).
How to use the preview (install, the tree, debug switches, the probe): https://claude.ai/artifact/6FbjXCrHfx4ne9NG23BaWT

| Folder | What |
|---|---|
| `Sandevistan Protocol\` | The mod exactly as it goes into the archive (`r6\scripts\SandevistanProtocol\...`). Nothing else goes in there. |
| `Sandevistan Protocol - design\` | This file, the game's Reflexes perk icons for style (`native_perk_icons\reflexes`, cut from `perks_icons.xbm` with WolvenKit 9.1.1), and `perk_icons\` for the player's 20 icons. |
| `dev_tools\check_sandevistan_protocol.py` | Offline compile, both ways: `with` (every installed mod) and `bare` (no other mod, Codeware only). |
| `dev_tools\make_sp_zip.py` | `Sandevistan Protocol.zip` in the project root for Vortex (install with the game closed). |
| `tree_mockup.html` | The tree's look in a browser, with working debug switches. Built by `make_tree_mockup.py` from `tree_mockup.template.html` (embeds `iconsinal` and `native_perk_ui`, the game's own perk-screen shapes cut from `perks_new.xbm`). Same layout as the game screen (game = mockup x 2, 4K ink units). |

## State

- `Core\System.reds` - `SPSystem` (Overdrive, Phase, Distortion, deepest point, Insight, clean time) and `SPDepth`
  (Fluctuation Points 100 / 140 / 200, then gaps x1.5). Since phase 1 also the runtime: Overdrive's rise / fall, the
  world / V curve, the cap (Let Go = tree index 8, Distortion for deeper points), the come-down and health floor, a
  0.1 s real-time tick (`SPTick`, one loop per attach by number), `SPLog` (log + screen lines).
- `Core\Body.reds` - phase 2 (12-09 23:40, not played): `SPBody` (Phase on the body: tremor = camera shake, coughing
  fits = V's fast breathing as a placeholder, Phase II glitches = `transition_glitch_loop` + `hacks_cyberware_malfunction`,
  failed starts through the start condition, stray slow pulses `sp_pulse`; Steady Hands / Grit) and `SPPointOne` (past Point I
  with Let Go: Evasion on V while she moves fast, own time +25 % and a blur `sp_blur` = anesthesia_light while sprinting).
  Phase / Distortion gain, healing by game time, the cure, Insight earning and the feedback are in `System.reds`
  (`Gains`, `Wear`, `Earn`, `Feed`). `UI\Hud.reds`: the three meters on the game's HUD layer.
- `Core\Overdrive.reds` - phase 1: wraps of the game's `SandevistanDecisions.EnterCondition` (no start in a come-down)
  and `SandevistanEvents` OnEnter / OnUpdate / OnExit / OnForcedExit / OnExitToTimeDilationPhotomode; world time via the
  game's `SetTimeDilationGlobal`, V's own time on the same Sandevistan key (the game's exit clears both). No charge or
  cooldown: +3600 s on `TimeDilationSandevistanDuration`, charge decay off, charge refilled.
- `Core\Dash.reds` - the base ability: the game's dodge / dash / air dodge pushed harder (impulse x `dashPush`) and the
  ground dodge held longer (`DodgeBuff` re-applied for `dashHold`), the game's `dash` effect; Sandevistan Addons'
  dash trail follows every dodge already. Logs `dash N m in 0.9 s` (also with the longer dash off) to tune it.
- `Core\Compat.reds` - `SPCompat.OnStart / OnTick / OnEnd / Report` (the core calls only these) and `SPReflect`
  (Codeware class lookup for mods with no module).
- `UI\TreeData.reds` - the 20 perks (order = save format, append only), tiers, wires. `UI\TreeScreen.reds` - the tree
  window (Codeware popup): the game's perk cells / glows / lock / gauge arrow from `perks_new.inkatlas`, our icons from
  `sp_perk_icons.inkatlas`; toxic green, dark forms violet; learn = click, forget = right click. `UI\TreeButton.reds` -
  the button on the perk screen (wrap of `NewPerksCategoriesGameController.OnInitialize`, one row above Custom Perk
  Framework's). `UI\Settings.reds` - Mod Settings, category Debug: reveal all, unlock all, debug strip (all on in the
  preview build). Levels and Insight live in `SPSystem` (persistent).
- `Debug\Probe.reds` - RUN PROBE in the debug strip: six steps after the menus close (V's time x1.6 two ways, world
  slow + V fast, script turn, blink behind + knockdown, hearing muffle); lines `[SandevistanProtocol] probe ...` in
  CET's `gamelog.log`.
- `Compat\*.reds` - one class per mod, two halves each (`@if(ModuleExists(...))` / `@if(!ModuleExists(...))`, or a
  class lookup). Proven 12-09: a planted error in each half failed only its own build.

## Rules for this mod

- **Ride the game's own Sandevistan state** (state machine, `sandevistan` reason, `SandevistanPlayerBuff` tag) and set
  its numbers every tick. About ten mods read that state; bypassing it would break all of them.
- **Never `@replaceMethod`.** CyberwareEx replaces `ActivateIconicCyberware`, ChipwareExpansion replaces two perk-screen
  methods: wrap on top of them.
- **Do not wrap another mod's methods** (this compiler does not resolve them); call their public functions instead.
- Every system gets a switch and its numbers in a menu (the player's standing rule).
- **Every move of V is dressed** (the player, 2026-12-09): blinks, dashes, slides, script turns carry a take-off and
  landing effect, an afterimage trail and an eased camera; a short fast travel instead of a bare instant teleport (the
  probe's blink is a bare teleport - test only). May come as the polish step, but each move keeps a take-off / travel /
  landing hook from its first build.
- Installed only through Vortex (the zip), with the game closed. Installed 2026-12-09 (`dev_tools\deploy_sp.py` writes updates in, game closed).

# NGO - Night Vision: how the two halves talk (2026-12-13)

The module replaces Preem Night Vision for this player, in the NGO series (it will be released). Source:
`mods\NGO - Night Vision\` (archive\ bin\ r6\ at the top, exactly what Vortex installs). Notes, mockups and effect work
files: `Night Vision - design\`.

Two builders work at the same time. **Engine** owns `r6\scripts\NGO_NightVision\*.reds`, `archive\pc\mod\*.archive`
and anything under `Night Vision - design\effect\`. **Designer** owns
`bin\x64\plugins\cyber_engine_tweaks\mods\NGO_NightVision\*.lua`, `Night Vision - design\mockup*.html` and
`dev_tools\test_night_vision.lua`. Neither edits the other's files. To ask for a change in the other half, add a line
under "Requests" at the bottom of this file (who, what, why); the other side answers there.

## Hard rules (the project's, learned the expensive way)

- Lua is never handed short-lived game objects: the script side returns **numbers and strings only**.
- At most 12 parameters per call from Lua into a redscript method. CET Lua: at most 60 outside variables per function -
  split big functions.
- No TweakDB writes inside `pcall`.
- Check an entity is attached before asking it anything. Guard other mods' things with `@if(ModuleExists(...))`.
- Every feature has a switch and its numbers in the settings (Mod Settings, owned by Engine).
- Internal names start `NGONV` (classes) / `ngoNV` (settings keys). Module name `NGONightVision`.
- Nothing is written into the game folder by the builders. Compile: `python -I dev_tools\ngo.py check --bare`
  (must end ALL OK). Tests: `python -I dev_tools\ngo.py test`.

## The script side (Engine) gives

A ScriptableSystem `NGONVSystem` (module `NGONightVision`), reached from Lua by
`Game.GetScriptableSystemsContainer():Get("NGONightVision.NGONVSystem")` - every getter returns a String or a number.

- `State() -> String`, `|`-separated, fixed order:
  `mode|phase|phaseT|amp|light|exposure|design|palette|opacity|scan|grain|readouts|textScale|flags`
  - mode 0 off / 1 night / 2 thermal; phase 0 off / 1 boot / 2 on / 3 shutdown; phaseT seconds in the phase
  - amp: amplification the player set (x); light: 0-1 estimate of how dark it is around V (time of day + indoors +
    weather; 1 = pitch dark) - say in the code how it is measured
  - exposure: 0-1, how visible V is right now (her Visibility stat / stealth, whatever the game gives)
  - design 0 Reaper / 1 Classic; palette 0 Reaper (bone / crimson) / 1 Night City (the game HUD's colours); both settings
    also have "follow System Reaper HUD" (value 2), resolved by Lua through `GetMod("CombatAwareness")` if it answers
  - opacity 0-1, scan 0 off / 1 fine / 2 heavy, grain 0-1, readouts 0/1, textScale
  - flags: a string of letters for one-off moments (e.g. `G` glitch now, `H` hurt, `S` Sandevistan running)
- `Targets() -> String`: targets the optics see (line of sight, range by mode), one per line, `|`-separated:
  `id|kind|x|y|dist|heat|flags|name`
  - kind: H hostile, N neutral, C civilian, V vehicle, D drone / mech, T turret / device
  - x, y: screen position 0-1 (projected on the script side; -1 when off screen)
  - heat 0-1 (body + cyberware + a weapon fired in the last seconds)
  - flags letters: S Sandevistan owner, K Kerenzikov, O optical camo (seen by heat only in thermal), W weapon hot
    (fired in the last 5 s), A aware of V, L has a line on V now, B boss, M maimed / bleeding, X netrunner
  - name: the display name, or empty
- `Events() -> String`: things that happened since the last call (one per line), e.g. a shot heard with direction,
  an enemy losing sight of V. Engine decides what it can measure; Designer uses what is there.

Engine also owns: the look effects (night amplification and colour per palette, thermal grade), the thermal outlines on
bodies (the game's own highlight), the hotkeys (Mod Settings key pickers; defaults F4 night, F3 thermal, the keys
Preem used - the player disables Preem once this works), switching off in menus / photo mode / scenes and back on
after, stopping the screen effects that fight it, sounds on and off, the boot / shutdown timing.

## The overlay (Designer) draws

Ink widgets on `inkHUDLayer` from CET Lua (as `mods\NGO - System Reaper HUD\...\CombatAwareness\*.lua` do -
`inkutil.lua` has the helpers and both palettes, copy what is needed; do not `require` across mods). Two designs x two
palettes. It must give something **System Reaper's normal HUD does not**: the things only enhanced optics can know.

## Requests

(Who asks, what, why. The other side answers under the item.)

- **Designer -> Engine, 2026-12-13: three optional fields appended to `State()`** after `flags`, in this order:
  `|aim|marks|phaseLen`. `aim` = metres to whatever the crosshair rests on (a camera raycast; -1 when nothing within
  range) - the rangefinder; without it Lua shows the range of the mark nearest the crosshair only. `marks` = a setting
  0 no marks / 1 only hostiles that know of V (A or L) / 2 all hostiles (unaware ones as a faint pip; default 2) -
  every feature needs its switch. `phaseLen` = seconds the current boot / shutdown lasts (0 = not said; Lua then
  assumes 1.2 s / 0.5 s) - the calibration steps are paced by it. Lua already reads all three when present and works
  without them.
- **Designer -> Engine: `Events()` format, one per line `kind|bearing|dist|id|text`.** `bearing` = degrees from where
  the camera looks, clockwise (90 = right, 180 = behind). Lua draws `SHOT` (a shot heard / fired at V, including
  misses) and `HIT` (V took damage from that bearing); other kinds are logged once and ignored, so send what you can
  measure (`LOST` / `LINE` are fine to add later).
- **Designer -> Engine: an optional 9th field in each `Targets()` line, `bearing`** (same convention), at least for
  off-screen targets with `L`: Lua puts an edge marker "someone behind you has a line on you" there. Without it,
  off-screen lines are only counted.
- **Designer -> Engine: scanlines and grain are drawn by the overlay** (static ink lines; grain as an image tube's
  scintillation specks, denser in deeper darkness). If your look effect draws them too, keep sending the settings
  but tell me and I will take them out of the overlay - not both.
- **Designer -> main session (owner of System Reaper HUD): "follow System Reaper HUD" needs CombatAwareness to
  answer.** Its `init.lua` returns nothing today, so `GetMod("CombatAwareness")` is nil and Lua falls back to the
  Reaper design + Reaper palette (logged once). Please end `CombatAwareness\init.lua` with
  `return { style = function() return cfg.corpSkin or 0, cfg.reaperPalette or 1 end }` (numbers only). Lua reads it
  every 2 s: `corpSkin == 3` (System Reaper) -> Reaper design, else Classic; `reaperPalette == 2` -> Night City.
  The fields `corpSkin` / `reaperPalette` on the returned table are accepted too.
- **Designer -> Engine, 2026-12-13 (adaptive gain, the one-key cycle, power): six more optional `State()` fields**,
  after `phaseLen`, in this order: `|ampMax|fromMode|toMode|power|powerState|powerMin`. Full optional tail:
  `aim|marks|phaseLen|ampMax|fromMode|toMode|power|powerState|powerMin`; send `-1` (or 0 for `ampMax` /
  `phaseLen`) for what you do not have.
  - `amp` becomes the **live** gain (what the picture is amplified by right now, after the auto-exposure), `ampMax`
    the ceiling the player set. Lua draws the gain bar / ruler from amp / ampMax, shows the light guard when amp
    falls under 70 % of its recent level, and dims the whole overlay with the gain (it never adds brightness while the
    picture ducks). Without `ampMax` it uses the highest amp seen. The wash itself (strength, colour) is your look
    effect: the overlay draws no wash.
  - Mode switch: `phase` 4 = switching, `phaseT` seconds into it, `phaseLen` its length (0 = Lua assumes 0.3 s),
    `fromMode` / `toMode` the two modes (-1 = not said: Lua then draws `mode`). Lua draws the mode coming during the
    switch, tears the picture once at its start (unless `e_glitch=0`) and flashes its name. Mode ids 0-99 are
    accepted; an id Lua has no entry for gets a safe fallback (marks as in night, "MODE n") and one log line.
  - Power: `power` 0-100 (-1 = no power system: no meter), `powerState` 0 ok / 1 low / 2 drained and locked,
    `powerMin` the charge needed to switch on again (15). Flags: `R` = the key was refused (locked), `D` = drained out
    (send it on the read where it happens; Lua reacts to the flag appearing, so holding it for a few reads is fine).
    While `powerState` = 2 Lua draws the charge alone with the optic off ("CHARGING 12/100"), until it reaches
    `powerMin` and the state goes back to 0.
  - `palette` 3 = custom: Lua builds the colours from `Ui()` (below) over the Reaper palette.
- **Designer -> Engine: `Ui() -> String`, the look settings** (optional getter; Lua asks it twice a second and keeps
  every default until it is there, asking again every 5 s). `key=value` pairs separated by `|`:
  - colours `cMain`, `cDim`, `cThreat`, `cHeat`, `cWarn`, `cCold` as `RRGGBB`, `#RRGGBB` or `r,g,b` (0-1 or 0-255);
    used when `palette` = 3, missing ones fall back to Reaper's
  - element switches `e_<name>=0/1` for `marks, behind, count, seen, chrome, heat, camo, fired, bleed, shots, range,
    mode, gain, boot, glitch` (all default 1)
  - levels: `markSize` 0.4-3, `uiOpacity` 0-1 (on top of `opacity`), `scanLevel` 0-2, `grainLevel` 0-2 (x the
    State's scan / grain)
  - unknown keys are logged once and ignored, so new ones can be sent before Lua knows them.
- **DESIGN: phase 1 done (2026-12-13)** - normal / night / thermal, the one-key cycle with its switch glitch (Reaper:
  glyph corruption; Classic: OPTICS MODE flicker), adaptive gain with the light guard, customization (`Ui()`), the
  charge meter with low / refused / drained / locked, the data-driven mode table (`nv_modes.lua`). Offline test:
  114 passed. Next: modes 3-7 (requests for their data follow below).
- **Designer -> Engine, 2026-12-13: data for modes 3-7** (Lua draws all five today from whatever arrives; each falls
  back to the flags when a field is missing, so send what you can measure, when you can):
  - `Targets()` lines take two more optional fields after `bearing`: `|link|info` - full line
    `id|kind|x|y|dist|heat|flags|name|bearing|link|info`. `link` = the id of the node a device / person hangs on
    (Net view's links; empty if none). `info` = `key=value;key=value`, what the current mode knows of it:
    - Chrome scan (4): `imp=SAN2,KRZ1,OPT0` - three-letter implant codes (SAN, KRZ, OPT, MNT mantis, GOR gorilla,
      PRJ projectile, MON monowire, NET deck, BER berserk, SUB armour - any 3 letters work) each with 0 at rest /
      1 charged / 2 running. Through walls (no line needed) - your range. Without it: S / K / X / O flags.
    - Net view (5): `dev=CAM;net=SUB2;trace=0.4` - device kind (CAM, TUR, AP, DRN, NPC, ... any short word), subnet
      name, and 0-1 trace progress for a netrunner tracing V. New target flag `T` = tracing V now.
    - Echo (6): `snd=STEPS;lvl=0.6` - the kind of sound a placed source makes (STEPS, VOICE, GUNFIRE, ENGINE, DOOR,
      ...) and its loudness 0-1. Through walls. Off-screen sources with a `bearing` light the compass.
    - Fusion (3) and Deep scan (7) need nothing new in `Targets()` (Fusion: heat; Deep scan: everything near).
  - `Events()`: kind `SOUND` (Echo) - `SOUND|bearing|dist|id|STEPS:0.6` (kind:loudness in `text`); SHOT / HIT light
    the compass too.
  - `Details(id) -> String` (Deep scan): `key=value;key=value` for one target, shown as sent (keys upper-cased,
    at most 6 rows; `name=` becomes the window's title). Lua asks it only for the targets with a window (default 3,
    `Ui()` key `deepWindows` 1-6), each at most twice a second. Suggested keys: name, faction, threat / level,
    health, weapon, cyberware, bounty, status (in combat, searching), for devices owner / network / state.
  - `State()` flags `C` = V in combat, `Q` = V moving fast (sprint, dash, slide): Deep scan folds its windows to one
    line under C, Q or S.
  - `Ui()`: element switches for the modes' own pieces `e_edges` (Fusion), `e_implants` (Chrome), `e_links`,
    `e_trace` (Net), `e_ripples`, `e_compass` (Echo), `e_windows`, `e_tags` (Deep scan); `cAccent` overrides the
    current mode's colour; `deepWindows` 1-6.
  - Mode ids as in the table the coordinator fixed: 3 Fusion, 4 Chrome scan, 5 Net view, 6 Echo, 7 Deep scan. The
    cycle order and which modes are in it are yours (settings); Lua draws whatever id `State()` says.
- **ENGINE: phase 1 done, modes 3-7 built too (2026-12-13)** - compiles (`ngo.py check --bare` ALL OK); nothing proven
  in the game yet. Answers to every request above, as built (`r6\scripts\NGO_NightVision\System.reds` getters):
  - **`State()`**, full line: `mode|phase|phaseT|amp|light|exposure|design|palette|opacity|scan|grain|readouts|
    textScale|flags|aim|marks|phaseLen|ampMax|fromMode|toMode|power|powerState|powerMin|modeName`.
    - `mode` 0-7 (0 normal, 1 night, 2 thermal, 3 fusion, 4 chrome scan, 5 net view, 6 echo, 7 deep scan; future
      modes append). During boot / switch it is the mode coming; during shutdown (phase 3) the mode going away.
    - `phase` 0 off / 1 boot (from normal, 0.8 s) / 2 on / 3 shutdown (0.4 s, 0.9 s after a drain-out) / 4 switching
      between two modes (setting, 0.3 s); `phaseLen` always sent for 1 / 3 / 4.
    - `amp` = the **live** gain (eased: down in ~0.2 s, up in ~1.5 s, settings); in thermal its fixed world
      brightness; 1 in the other modes. `ampMax` = the ceiling setting.
    - `light` = darkness 0-1 (1 pitch dark) = 1 - the brightest of: ambient (time of day with dawn / dusk, rain,
      indoors = a set level), nearby entity lights (light devices' gameLightComponents within 14 m, on / strength /
      radius - fixed street lights that are not entities cannot be read), V's own muzzle flash. `exposure` = highest
      detection of V among up to 10 hostiles within 40 m (1 when one in combat sees her; halved under camo).
    - `power` 0-100 (-1 = power system off), `powerState` 0 ok / 1 low (below the low setting, 25) / 2 cannot start
      (below `powerMin`, or drained and locked until it is back over `powerMin`). `modeName` = the mode's shown name.
    - `aim` metres (camera ray against world static, or the looked-at object if nearer; -1 none / normal mode).
    - Flags: `G` switch / drain glitch on screen now, `H` V under 35 % health, `S` time dilation running, `C` V in
      combat, `O` V cloaked, `Q` V moving faster than 6 m/s, `R` key refused (low charge or no cyber-eyes), `D` drained
      out (1.5 s), `U` resumed after a pause (1 s), `P` paused (menu / photo mode / scene: mode and phase read 0),
      `E` our effect archive was not found, `K` refused for want of cyber-eyes (lore setting).
  - **`Targets()`**: `id|kind|x|y|dist|heat|flags|name|bearing|link|info` (bearing always sent).
    - kinds: H hostile, N neutral, C civilian, D drone / mech / spiderbot, K camera, T turret, P access point,
      E other networked device, S a sound source (echo).
    - flags as agreed plus `I` sensed through a wall (no sight), `U` an implant running now (time dilation / camo),
      `T` tracing V (the game outlines it as a netrunner hacking V). Hostiles with a line on V are listed even
      off screen in every mode (x, y = -1).
    - `link`: net view - the access point a device hangs on (its id; a link's far end may be outside `Targets()`),
      `V` for a netrunner tracing V.
    - `info`: chrome scan `imp=SAN2,KRZ0,MNT0,...` (codes SAN KRZ MNT GOR PRJ NET OPT SUB HRT JMP SHD BER DSH, Cyber
      Enemies' FLS RAD AWC THD; 0 at rest, 2 running - **1 "charged" is never sent: enemies have no readable charge**);
      net view `dev=CAM|TUR|AP|DEV|NPC|RUN|DRN;on=0/1;net=<subnet>;trace=0-1` (trace = the netrunner's
      QuickHackUpload pool - unproven that this is the right bar); echo `snd=KIND;lvl=0-1;age=s`; deep scan
      `p=<priority>` on every target and `win=look|threat|near|prio` on the ones that get a window.
  - **`Events()`**: `kind|bearing|dist|id|text`, drained on each read, 32 at most, only while a mode is on. SHOT (rounds
    at V incl. misses: text `on target` / `miss`; hostile gunshots within the hearing setting: `heard`), HIT (text =
    the attacker's name), SOUND (echo: text `KIND:loud`), MODE (text = mode key), DRAINED. One per source and kind
    every 0.4 s.
  - **New getters**: `Links()` `idA|idB|kind|ax|ay|bx|by` (N network, T trace into V; screen 0-1, -1 off screen; idB
    `V` = V's chest). `Sounds()` `id|kind|bearing|dist|age|loud|x|y` (echo, every sound still fresh). `Details(id)`
    `key=value;` - name first, then faction, threat (rank + level), health (+ armour), weapon, cyberware, status
    (relaxed / alerted / searching / fighting + sees V / aware % / hacking V), bounty (when it has one), dist, id;
    devices: name, owner, network, state, dist, id. `Modes()` `id|key|name|inCycle|drain` per line.
    `Tell(design, palette)` - Lua says what "follow System Reaper HUD" resolved to (0 Reaper / 1 Classic, 0 Reaper /
    1 Night City); Engine uses the palette for the night colour file.
  - **`Ui()`**: `overlay, design, palette, opacity, markSize, deepWindows, marksMode`, every `e_*` you listed (23),
    and `cMain cDim cThreat cHeat cWarn cCold cAccent` as `r,g,b` 0-1 (built from a hue + strength + brightness
    setting each; a colour whose hue is 0 is not sent). `uiOpacity`, `scanLevel`, `grainLevel` are not sent (use 1).
  - Scanlines and grain: the effect draws neither - keep them in the overlay. The glitches (switch / drain / refuse)
    are effect files of ours; your tear on top is fine (`e_glitch`).
  - Net view research (the note asked for): devices' networks are `ScriptableDeviceComponentPS.GetAccessPoints()` /
    `GetImmediateParents()` (and `DeviceSystem.GetParents / GetChildren(entityID)`); an enemy netrunner pushing a hack
    into V is `ScriptedPuppet.IsHackingPlayer()` (true while the game draws its ENEMY_NETRUNNER outline); the game's own
    drawn network links live in `NetworkSystem` (ping links) - not used, ours are reported as data.
- **DESIGN: overlay follows System.reds as built (2026-12-13, 18:15)** - read against the getters of 18:01; `test_night_vision.lua`
  165 passed. What the overlay uses: `State()` all 24 fields (`modeName` only logged; the overlay names modes itself);
  `Targets()` `link|info` (a field holding `=` is read as info, so an empty link is fine); `Links()` (Net view: N links
  in the mode colour, T traces in red, pulsing; `V` off screen is drawn to the bottom edge under the crosshair);
  echo's `S` lines from `Targets()` (`Sounds()` is read only when `Targets()` has no `S`); `Details(id)` for the window
  targets only, twice a second each, `win=` taken as the window choice; `Tell(design, palette)` on change (custom
  sent as 0); `Ui()` `e_*`, `c*` (custom palette 3), `cAccent`, `markSize`, `deepWindows`, `marksMode` (ignored, State
  has it). `Modes()` is not read (the overlay has its own table per id; an id it does not know gets a plain fallback
  and one log line). Flag `K` shows "NO CYBEREYES" instead of the charge; `U` gives a short tear; `E` is logged once.
  Nothing more is needed for the overlay. Open, not blocking: a trace with no readable progress could be sent as
  `trace=-1` (the overlay then runs four ticks round the netrunner instead of a bar).

# NGO - Night Vision: the overlay's design (2026-12-13)

The player's brief: "something meaningful what regular reaper UI doesn't give, plus a classic UI version, and both
colour profiles". The overlay replaces Preem Night Vision's. Preem's look is a good night-vision cliché (wash,
scanlines, rolling bar, grain, brackets, reticle, elevation tape, amplification / gain numbers, clock, scrolling fake
data); most of it says nothing. The rule here: **every element tells V something only enhanced optics can know**, or
it is not drawn. Look: `mockup.html` (click a panel for screen size). Code: `mods\NGO - Night Vision\bin\x64\plugins\
cyber_engine_tweaks\mods\NGO_NightVision\` (`init.lua` lifecycle, `nv_parse.lua` the contract's strings,
`nv_common.lua` shared logic and the optic surface, `nv_reaper.lua` / `nv_classic.lua` the two designs,
`nv_palette.lua`, `nv_ink.lua`). Data: `CONTRACT.md`.

## Two designs, two palettes, two modes

| | Reaper design | Classic design |
|---|---|---|
| Language | System Reaper HUD's new generation: diamonds, hairlines with one blood accent, small dim captions over large values, a middle dot between words; no ASCII, nothing blinks | The game's Kiroshi optics UI: thin square corner brackets, captions in the label colour over values in the line colour, a ruler like the scanner's zoom readout |
| Where | Marks on bodies, a ring round the crosshair, one block bottom centre - System Reaper owns the corners and the right-hand target card, so nothing lands on it | Full-frame corner brackets, KIROSHI OPTICS top left, ruler top centre, VIS left, threats right |

Palettes, by role (`nv_palette.lua`): **Reaper** bone / ash / soot, blood for "has a line on V", pale amber for
"aware", ember for heat. **Night City** the game HUD's colours: its blue for lines, its red for captions, combat red,
yellow, orange; read from HUD Painter when installed, as System Reaper HUD does. **Thermal variant** of each: the
instrument goes cold (Reaper: spectre instead of bone) so a UI line never reads as heat; heat readings take the warm
tones; a cloak's heat ghost is a cold blue that reads both on white-hot bodies and on the dark street. All mark text
sits to the right of the mark, never on the body: in thermal a body is the brightest thing on screen.

"Follow System Reaper HUD" (design / palette value 2): Reaper design when System Reaper is the bodycam design, else
Classic; Night City colours when System Reaper uses them. Needs CombatAwareness to answer (CONTRACT.md, Requests);
until then Reaper / Reaper, logged once.

## Elements kept

**1. Who has a line on V - marks by knowledge, not by faction.** *Tells:* which enemies can shoot V right now (`L`),
which know she is around but cannot see her (`A`), which have not noticed (faint pip, only with "all hostiles").
*Why the normal HUD can't:* the game shows detection arcs before combat and a red outline once everyone is hostile -
in combat every enemy looks the same, whether he has a shot or is hunting blind. In the dark that difference is the
whole fight. *Reaper:* blood diamond in a slowly turning diamond frame with ticks closing in, `LINE · 23`; aware = pale
amber frame and its range; blind = a faint pip. *Classic:* corner brackets sized to the body from its range (blood /
yellow / thin line colour), range and `LOS` in a column to the right.

**2. Off-screen lines.** *Tells:* someone behind or beside V has a line on her, and how far. *Why:* the game only
says so after he hits. *Reaper:* a pulsing blood diamond on a wide ring at his bearing, `LINE · 18`. *Classic:* a short
edge bar at his bearing, `LOS 18M`. Needs the optional bearing field (Requests); without it such lines are counted only.

**3. LINES count.** *Tells:* how many have a line on V now (on screen or not) and how many are aware. One number
answers "can I move?". *Reaper:* the LINES tile (count large, blood when not zero; `AWARE n` under it). *Classic:*
`LOS n` / `AWARE n` on the right.

**4. SEEN - V's exposure in the dark.** *Tells:* how visible V is right now (`exposure`), and, in night, how dark it is
around her (`light`, shown as DARK %). Lets V choose the shadow before she moves. *Why:* the game has no light meter;
its stealth arcs show what enemies have already noticed, not how much there is to notice. *Reaper:* the SEEN tile -
UNSEEN / DIM / LIT / EXPOSED and ten segments (bone, amber, blood). *Classic:* the VIS bar on the left with three zone
marks, the word, DARK % under it.

**5. Heat that betrays chrome (thermal).** *Tells:* `SANDY` (Sandevistan), `KRZ` (Kerenzikov), `NET` (netrunner) -
implants run hot - plus a heat column per body. A Sandevistan in a crowd is worth knowing before it moves; neutrals
with such chrome are marked too. *Why:* the normal HUD shows chrome only through a scan, one target at a time.
*Reaper:* signature words in the caption, an ember heat column left of the mark. *Classic:* tags and a heat bar in the
column right of the box, and the top ruler becomes a **heat scale** with a tick per marked body: who runs hottest, at
a glance.

**6. Cloaks seen as heat (thermal).** *Tells:* where an optically camouflaged enemy is - only thermal sees him; night
vision never marks a cloak (the tube amplifies light, the camo bends it). *Why:* nothing else in the game shows a
cloaked enemy. *Both:* a cold-blue frame / brackets and `CAMO`; counted in OPTIC (Reaper) / `CAMO n` (Classic).

**7. Hot barrels (thermal).** *Tells:* who fired in the last seconds (`W`) - who just shot at V. *Both:* `FIRED` in
heat colour; counted (`FIRED n`).

**8. Bleeding (thermal).** `BLEED` (`M`): a warm trail on a maimed body - the one that will fall back or go down.

**9. Shot and hit bearings.** *Tells:* where a shot came from - including misses and shots she only heard - and
where a hit came from. *Why:* the game's damage arcs show hits only, briefly. *Reaper:* a pointer of two diamonds on
a ring round the crosshair (amber = heard, blood = hit), fading in 2.6 s / 1.6 s. *Classic:* short arcs on a ring.
Needs `Events()` lines `SHOT` / `HIT` with a bearing (Requests).

**10. Rangefinder.** *Tells:* metres to what the crosshair rests on. Optics measure range; the game never shows it.
*Reaper:* a small diamond and the number right of the crosshair. *Classic:* `RNG 23M` under it. Uses the requested
`aim` field; until it exists, the range of the mark nearest the crosshair.

**11. Mode and amplification.** One line: night + its amplification, or thermal. *Reaper:* the OPTIC tile (`4.0×` /
`IR`). *Classic:* top-left `NIGHT VISION ×4.0` / `THERMAL` and the amplification ruler (1-8 with a marker).

**12. Boot, shutdown - an optic calibrating.** Reads as hardware coming up, and tells V when the picture can be
trusted (marks fade in only at the end of the boot). *Reaper:* a hairline drawn out from the centre and three steps lit
in turn - night PHOTOCATHODE · GAIN · LOCK, thermal SENSOR COOL · SHUTTER · NUC · LOCK, with the **thermal sensor's
shutter flash** (non-uniformity correction, what real microbolometers do). *Classic:* KIROSHI OPTICS, the step and a
calibration bar; the corner brackets slide out to the screen corners. Shutdown runs both backwards.

**13. Glitches that mean something.** Hit (`H`): the overlay jolts and flicks the alert colour for 0.35 s - the
optic took the shock. Sandevistan (`S`): the marks lag behind the bodies and the picture tears now and then - the
optic cannot keep up with dilated time; that lag is information (marks are where they were). `G`: a tear on demand.

**14. The optic's surface (the player's settings).** Scanlines fine / heavy (static lines, built once). Grain drawn as
an image tube's **scintillation** - sparks that grow denser the darker it is (`grain` × `light`), half as many in
thermal - so even the noise carries the light level.

## Left out, and why

- Clock, fake data text, scrolling numbers: say nothing (and System Reaper has the clock).
- Elevation / pitch tape: V's pitch is not information.
- Rolling bar as a constant decoration: replaced by tears that only come with a Sandevistan or `G`.
- Gain as its own number: the live gain is drawn as a bar (Reaper) / a marker on the amp ruler (Classic), never a
  second number beside the setting.
- Names on every mark: only the aimed target and bosses; the rest are noise at night.
- A thermal colour legend: the heat columns and Classic's scale tick already put each body on the scale.

## Adaptive gain: the optic protecting itself

`amp` is the live gain (the engine eases it: down in ~0.2 s, up in ~1.5 s); `ampMax` is the ceiling the player set.
When the live gain falls under 70 % of its slow average (walking into light), the overlay says so and steps back:
Reaper puts GUARD beside its gain bar, Classic lights LIGHT GUARD over the amp ruler, a 0.12 s tear marks the duck,
and the whole overlay drops to 60-100 % opacity with the gain - **the overlay is never brighter while the optic ducks**.
The guard holds 1.6 s after the gain recovers. Thermal and the plain modes have no gain and no guard.

## Customisation (all from Ui(), read twice a second; the overlay keeps no settings of its own)

Colours per role (`cMain cDim cThreat cHeat cWarn cCold`, palette 3 = custom: the player's colours over Reaper's, the
rest kept) and `cAccent` (the current mode's colour, any palette). Element switches `e_<name>` for every piece listed
in `nv_parse.lua` (`P.ELEMENTS`, 23 + names) - a switched-off piece is hidden, its space not refilled. Levels:
mark size 0.4-3, overlay opacity, scan / grain levels, deep windows 1-6. Unknown keys are logged once, never fatal.

## The modes: one key cycles them, each its own identity

The engine decides which modes are in the cycle (Modes()); the overlay draws whatever id `State()` says. The table is
data (`nv_modes.lua`, one file per new mode `nv_m_<key>.lua`); an id with no entry draws a plain fallback (marks as in
night, "MODE n" as its name) and is logged once. Frame, type and palette always follow the chosen design; the mode adds
an accent colour, its own marks and motion. Accents (Reaper / Night City):

| Id | Mode | Accent | Draws | Why |
|---|---|---|---|---|
| 0 | Normal | none | nothing but the charge meter and moments | the eye is off |
| 1 | Night | the design's main | marks, gain bar / amp ruler, light guard | darkness is the problem it solves |
| 2 | Thermal | heat role | heat columns / scale ticks, camo, fired barrels | heat is the one thing a cloak or wall leaks |
| 3 | Fusion | sea green / mint | night picture + heat-edge outlines that register in 0.3 s | night shows the room, heat shows who is in it: edges only, so neither drowns the other |
| 4 | Chrome scan | violet / magenta | 1-3 rings per chromed body (running fast, at rest faint), implant codes (SAN RUN, MNT...), through walls dimmed | EM is what implants give away; a running Sandevistan is the one thing worth seeing through a wall |
| 5 | Net view | acid green | snapped node squares (CAM, TUR, AP + subnet), links, a netrunner's trace ring (12 ticks, or four running when progress is unknown) + pulsing line to V | the net is a map of who can reach V; the trace is the clock running against her |
| 6 | Echo | pale blue | ripples on sound sources with kind + range, a 24-segment compass lit by what is heard off screen | sound has a direction before it has a place |
| 7 | Deep scan | amber | at most `deepWindows` (3) floating windows, the rest as one-line tags | see below |

**Switching:** phase 4, ~0.3 s. Reaper corrupts the mode word glyph by glyph into the new one over two slabs; Classic
flickers "OPTICS MODE" + the new mode's long name between opening rules. A tear on every switch (`e_glitch`).

**Deep scan, "don't clutter":** windows for the looked-at target, the most dangerous hostile and the nearest (the
engine's `win=` choice wins when sent), each beside its target with a leader line, sized to its content, placed in the
first free spot of six (never over the crosshair, the readout block, another window or the screen edge), kept where it
is while that spot stays free, fading with range. Everything else gets a one-line tag. In combat, sprinting or slowed
time (flags C / Q / S) the windows fold to their title line. Rows come from `Details(id)` (name as title, at most six,
the engine's own keys - id, dist, prio - left out); without Details the window shows what `Targets()` says.

## Charge

`power` 0-100 (-1 = no charge system: no meter). Reaper: the readout block's hairline is the charge (fill, a tick at
`powerMin`, "CHARGE nn"); Classic: a CELL bar. Low (powerState 1, or under 25): warn colour and a slow pulse; under 8
the whole overlay flickers. **Drained (`D`)**: a strong collapse - Reaper "CHARGE DEPLETED / OPTIC COLLAPSE", Classic
"CELL DEPLETED / OPTICS OFFLINE" with the rules snapping shut - then normal vision. **Refused (`R`)**: a short glitch
showing "CHARGING nn/100" and the threshold ("NEEDS 15" / "MIN 15"); refused for want of cybereyes (`R`+`K`): "NO
CYBEREYES". While locked the meter stays up and fills visibly until `powerMin`.

## Numbers (all from State(); the overlay keeps no settings of its own)

Read 15 times a second; marks glide between reads (slower while a Sandevistan runs). At most 12 marks: line on V first,
then hot barrels, cloaks, aware, bosses, chrome, nearest. Aimed = the mark within 7 % of the screen height of the
crosshair. Text sizes 19 / 25 / 34 px at 1440p × text scale.

## Unproven until played

Where the projected x / y sits on a body (chest assumed; Classic boxes are sized from range at the game's default
field of view - a changed FOV or zoom makes them loose / tight); whether ink rotation of a canvas turns its children
(the Reaper frames; if not, they draw as squares); how the Night City colours sit on the engine's night wash; the
scintillation density; text sizes at the player's resolution. Modes 3-7: whether the Fusion edges sit on the
bodies, whether the chrome rings read at range, whether the trace progress (QuickHackUpload pool) is the right bar,
whether Echo's compass is clear in a fight, whether Deep scan's windows stay out of the way at 1440p and when many
targets crowd one side; the charge meter's read in play; the glitch timings (0.3 s switch, 0.6 s refuse, 0.9 s
collapse) against the engine's own effect files.

# Sandevistan - what to test (kept up to date; newest first)

Before you start: Settings -> Mods -> Sandevistan -> Debug -> **unlock all** (perks need a level).
After playing, say **"check logs"** - every item writes its own lines into CET's `gamelog.log`.
Say what felt wrong or good; numbers come from the log.

| # | What | How | Expect | Tell me |
|---|---|---|---|---|
| F0 | **TEST FEEL** (12-13) | Perk screen -> Sandevistan tree -> debug strip -> TEST FEEL, close the menus | 13 steps, 3 s each, named on screen: 3 camera sways, 3 shakes, a flinch, drunk screen, dizziness screen, two glitches, dash blur, then "unwell 1.2" easing down; log `feel test N` | **Which step numbers showed nothing** - those get replaced |
| F1 | **Unwell level** (12-13) | Play hard: Kerenzikov, dashes, run into the cap, get coughing fits | Each tremor / cough / glitch / stutter / come-down makes V more unwell: slow sick camera sway + the drunk screen in 3 steps, easing back by itself (~8 s from full); Phase keeps a floor (Phase II keeps drunk step 1); log `feel: unwell N - drunk screen A -> B` | Too strong / weak / long; is the drunk screen too much in a fight (Settings -> Feel) |
| F2 | **Sway of depth** (12-13) | Run the Sandevistan past Overdrive 60 | The camera swims more the deeper you go, eased | Strength (`Sway of depth`) |
| F3 | **Stutter / glitch / come-down / cough** (12-13) | As they come | Stutter: hack glitch >= 0.4 s + hard jolt; come-down: jolt + V turns sick; cough: heaving breath camera 3 s + shake + flinch | Does each read on screen now |
| F5 | **Dash with no room + short circuit** (12-13, second build) | Fill Overdrive to the cap (Kerenzikov / dashes), then dash; also press the Sandevistan at the cap, in a come-down, on a failed start, and run it into the cap | Dash at the cap: about half the game's own dodge, no dash blur, a zap + brief electric spark + small jolt; part of the room = part of the way. The same zap on every refusal and when it lets go of V by itself. TEST FEEL step 14 plays it alone. Log `short circuit: ...`, dodge lines end `NO ROOM: N % room` | Is the zap the right sound (Settings -> Feel: sound 1-3), is the spark visible (screen 1-3) |
| F4 | **No start at the cap** (12-13) | Fill Overdrive past 100 with Kerenzikov / dashes, press the Sandevistan | It does not start: "OVERDRIVE N - AT THE LIMIT, LET IT FALL FIRST" + a refused sound; no come-down; log `start refused` | - |
| 0b | **Closing Distance** (12-11) | Look at an enemy 5-12 m away (level 2: up to 20 m) and quick-melee (Q); try inside and outside the Sandevistan | V lunges to it (the game's own lunge, longer), turning to face it, with the dash effect; +8 Overdrive inside, +16 outside; log `closing distance: lunge N m in T s` | Too fast / slow / far; does she land in hitting range; does the hit connect |
| 0a | **Slide Burst** (12-11) | Slide inside the Sandevistan (also above Overdrive 80) | 1 s with no stutter and no aim sway; the slide carries farther; +6 Overdrive; log `slide burst: N m in T s` | Does the slide really go farther (compare with the log's metres) |
| 0 | **Pre-aim** (12-11) | Gun out, crosshair near an enemy's head (within 10 deg), start the Sandevistan; level 2: kill someone inside it | A quick eased turn onto the head (0.15 s), +4 Overdrive; level 2: after each kill onto the next head within 30 deg; log `pre-aim (start / kill): turned N deg` | Too strong / weak / fast; any jerk or fight with the mouse |
| 1 | **T = Technique key** (12-10) | Inside the Sandevistan tap T with a blade, then a gun; hold T 1 s | The technique reads the weapon; no phone opens; log `phone: kept shut` | Any phone screen that still opens (which mod's) |
| 2 | **T outside the Sandevistan** | Hold T | The phone opens as always | - |
| 3 | **Fixed speed** (12-10) | Start the Sandevistan, stay in past 100 and 140 | The world's slow is the same from the first second (your implant's own); each Fluctuation Point one step deeper, you a bit faster, eased in; System Reaper header `LIVE x0.26 · OC I` | Does it feel right; is the step at a point noticeable |
| 4 | **Stutters** (12-10) | Run above Overdrive 80 | Short snaps to normal time (0.1-0.3 s) with a glitch and a jolt; more often deeper (~1 every 2 s at 160) | Too many / few / long; does the glitch look right |
| 5 | **Aim sway** (12-10) | Above 60, aim down sights | The sight drifts wider and faster the deeper you are | Does it show on the gun already in hand, or only after a swap |
| 6 | **Smear** (12-10) | Above 60, flick the camera | A short blur on fast turns | Too much / too little |
| 7 | **Endless dashes** (12-10) | Dash again and again, ground and air | No limit, no stamina, 0.1 s gap; each adds Overdrive (13 by your setting) | Air dashes need the game's air-dash perk |
| 8 | **Kerenzikov** (12-10) | Use it a few times | 0.5 s, no cooldown; each adds Overdrive and Distortion | - |
| 9 | **Distortion from slowed time** (12-10) | Any slow (Sandevistan, Kerenzikov, Deadeye) | Distortion rises slowly | Too fast / slow |
| 10 | **Afterstep** (12-10) | Dash inside the Sandevistan | 25 % farther (level 2: 50 %, held longer, half the Overdrive) | - |
| 11 | **Slipstream** (12-10) | Strafe fast sideways under fire inside it | Up to 40 % of hits miss; log `slipstream: N %` | - |
| 12 | **Meters on System Reaper** (12-10) | Look left under INTAKE | Overdrive / Phase / Distortion; the mod's own bars step aside | Placement, readability |
| 13 | **Sandevistan key hold** (still open from 12-10) | Hold the Sandevistan key 1 s while it runs past 100 | Log shows the hold length (decides how Zero starts) | - |

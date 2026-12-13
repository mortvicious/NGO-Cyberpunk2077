# NGO - Boss Fights 0.5.0

![version](https://img.shields.io/badge/version-0.5.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Bosses do not use the ordinary enemy AI. Each one has a fight written for it, paced by timers, so squad tactics
cannot make it better - only its own data can. Boss Fights sharpens those fights boss by boss. The first is Sandayu
Oda: he uses his kit far more often and lasts longer, while keeping his own fight. It also fixes the opposite problem:
ordinary soldiers that some mod promoted to boss rank, who soaked 30 hits like a real boss. They stay tough but die
like soldiers.

---

## What it does

### Sharper Oda (Play It Safe)

Oda's rests between moves are multiplied on top of whatever the other mods left them at (Enemies of Night City slows
some of them down). His own records are used by nobody else.

| Setting | Default | His rests it changes |
|---|---|---|
| Dodges and escapes | x0.5 | dodge (5 s), dash back (1.5 s), his two escapes (5 / 10 s) |
| Dash, charge and leap attacks | x0.6 | dash and ambush dash attacks, charges, leaps (7.5-15 s), melee and turn attacks (3 s) |
| Kerenzikov bursts | x0.5 | his short time bursts (15 s) |
| Camo vanish | x0.6 | optical camo vanishes (15 s) |
| Loop switches | x0.6 | how long he stays in one loop - mantis blades, SMG or roaming (25-60 s) |
| Health | x2.0 | his health, on top of what the mods give him |

He keeps everything that is his: three loops, camo, Sandevistan, smoke, heals and the mask. A value of 1 leaves a
timer as the mods set it. The original values are kept in `timers_original.json` and `health_original.json`, so
*Reload all mods* does not multiply twice. *Health x* writes the same value as Enemies of Night City's *Oda Health
Multiplier* and multiplies it - the two stack, so use one of them. It applies to an Oda spawned after the change.

The per-hit damage cap on bosses is Enemies of Night City's own setting (*Boss Settings -> Boss Max Damage Cap*). Boss
Fights does not add a second one.

### Small bosses

Some mods put ordinary faction soldiers (Arasaka's mantis-blade elites, for one) at boss rank. On a setup with
HARDCORE22 and Enemies of Night City that gives them 950 health and a boss cap of 5 % per hit - at least 20 hits,
however hard each one is. Boss Fights finds them as they fight and gives them:

- **450 health** (slider 150-950), set so a fresh one stays at 100 %;
- **no per-hit cap** (switch under Advanced), so a headshot counts in full.

Who counts as a small boss: an enemy fighting V at rank Boss that is a person, is not a boss in the game's own data
or a cyberpsycho (a generated list), and is a generic faction soldier by its record name. Real bosses are never
touched: Oda, Smasher and every boss with its own fight, every boss in the game's data, cyberpsychos, named and quest
characters. Each decision is written to `boss_log.txt` ("small boss: ..." / "boss kept: ... (why)").

### Fight log

`boss_log.txt` gets a line at the start of each boss fight, every 20 s and at the end: camo, Sandevistan, bursts,
heals, loop changes (mantis / SMG / roaming), when the mask broke, health, max health and cap per hit. Boss decoys
(Cyber Enemies' Oda holograms) are kept out of it.

### Bosses and NGO - Enemy Tactics

Enemy Tactics keeps all its orders off bosses that have their own fight (no duel, rush, blink, breach or sidestep
order), and since 2026-12-07 its in-place avoid gate leaves their own bullet dodges alone. What a boss does is decided
here.

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| **NGO - Enemy Tactics** | Boss Fights' scripts (`Bosses.reds`, `SmallBoss.reds`, `SmallBossList.reds`) ship there | [this repo](../enemy-tactics/README.md) |
| Cyber Engine Tweaks 1.38.1 or newer | this is a CET mod | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| Native Settings UI | the menu (without it, edit `config.json`) | [Nexus 3518](https://www.nexusmods.com/cyberpunk2077/mods/3518) |

Works with, not required: **Enemies of Night City** ([Nexus 8467](https://www.nexusmods.com/cyberpunk2077/mods/8467))
- its Oda rework and its boss cap; **HARDCORE22** ([Nexus 12569](https://www.nexusmods.com/cyberpunk2077/mods/12569))
- the boss health the small-boss rule brings down. For quick boss tests, ChromePit's quick start (round 30 = Oda) was
used ([Nexus 39569](https://www.nexusmods.com/cyberpunk2077/mods/39569)).

## Install with Vortex

1. Install *NGO - Enemy Tactics* first.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin`). Until a release exists,
   make the zip from the contents of `mods/NGO - Boss Fights/`.
3. No file of another mod is replaced, so no load-order rule is needed. Oda's timers are written on the first frame,
   after every mod has loaded.
4. `boss_log.txt` should start with "fight log loaded (Bosses.reds)". "NOT loaded" means Enemy Tactics is missing.

## Settings

*Settings -> Mods -> Boss Fights*, saved in `BossFights/config.json`. A change applies at once.

| Where | Settings |
|---|---|
| Sandayu Oda (Play It Safe) | Sharper Oda, dodges and escapes x, dash / charge / leap attacks x, **Show advanced settings** |
| Small bosses | Small bosses: soldiers at boss rank, their health |
| Advanced - Sandayu Oda | Kerenzikov bursts x, camo vanish x, loop switches x, health x |
| Advanced - Small bosses | No cap on damage per hit |
| Debug | Write `boss_log.txt` |

## Compatibility and known conflicts

- **Enemies of Night City:** its *Oda Health Multiplier* and Boss Fights' *Health x* stack. Its per-hit cap applies to
  Oda unchanged.
- **Enemy Tactics' fade slider** reaches bosses too: the game's boss tracking points at the same fade record. Kept on
  purpose (a short fade gives stealth a chance against Oda).
- **Cyberbane's** Rivals and apex squads keep their own health and hit cap; they are judged like any enemy only if
  they are at rank Boss.
- Which mod raises Arasaka's mantis elites to boss rank was not found. The rule works on the live rank, so it does not
  depend on it.

## Limits and what is unproven in play

- **Oda:** timers were seen written (21 of 21) and his health multiplied, and he was beaten in play. How much more
  often he really acts is hard to read from the log (one 20 s sample showed 1 Sandevistan and 1 burst).
  Whether a timer change reaches a fight already running is not proven; a new fight has it.
- **Small bosses:** the rule fired in play. Not proven: that every small boss is caught by the record-name rule.
  Read the "boss kept" lines.
- **Small bosses without this menu:** the script half in Enemy Tactics applies its defaults (450 health, no cap)
  even when Boss Fights is not installed. To be changed before release.
- **Only Oda so far.** Smasher, Royce, Sasquatch and others have no tuning yet.
- **Freezes** were seen in the Play It Safe mission (the Oda fight and after it). They were traced to the engine's
  status-effect tick; nothing ties them to this module, and they are not explained.
- The log is on by default; it will be off by default before release.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\BossFights\boss_log.txt` - what was applied, each boss fight, each
  small-boss decision.
- `bin\x64\plugins\cyber_engine_tweaks\mods\BossFights\BossFights.log` - CET's log for this mod.
- `bin\x64\plugins\cyber_engine_tweaks\mods\BossFights\config.json`, `timers_original.json`, `health_original.json`.

## Credits and permissions

All code here is NGO's own; no file of another mod is shipped. It adjusts Oda's own game records
(`OdaBoss.*Cooldown`, `Character.Main_boss_oda_stats`) after **Enemies of Night City** (viperc48) has written them.
The small-boss list is generated from the game's boss records and the boss / cyberpsycho records of installed mods
(record names only).

## Source layout

| File | What it does |
|---|---|
| `mods/NGO - Boss Fights/bin/x64/plugins/cyber_engine_tweaks/mods/BossFights/init.lua` | The menu, Oda's timers and health (TweakDB writes on the first frame, never inside `pcall`), hands the small-boss settings to the script every 2 s, writes `boss_log.txt` |
| `.../BossFights/NGO - credits.txt` | Credits shipped in the zip |

In *NGO - Enemy Tactics* (`r6/scripts/LocalFixes_Game25/`):

| File | What it does |
|---|---|
| `Bosses.reds` | Reads the boss fighting V and returns log lines (read only) |
| `SmallBoss.reds` | The small-boss rule: once a second over the enemies fighting V |
| `SmallBossList.reds` | Generated list of real boss and cyberpsycho records (`dev_tools/make_small_boss_list.py`; rerun after a game update or a mod that adds bosses) |
| `Orders.reds` | The rule that keeps Enemy Tactics' orders off bosses with their own fight and their decoys |

Offline test: `dev_tools/test_boss_fights.lua`.

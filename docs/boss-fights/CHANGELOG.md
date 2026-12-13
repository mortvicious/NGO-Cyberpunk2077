# NGO - Boss Fights - changelog

Newest first.

## 0.5.1 - 2026-12-13

- Small bosses: quest copies of generic soldiers count as small bosses now (the rule lives in NGO - Enemy Tactics' SmallBoss.reds), so only real bosses keep the per-hit cap. Not yet proven in play.
- Settings tab renamed to *NGO - Boss Fights*, the same name as the mod in Vortex. Saved settings are kept.

## 0.5.0 - 2026-12-13 - first public source

- First version under the NGO name, in its own source folder (`mods/NGO - Boss Fights/`).
- Menu decluttered: Oda's main switch, dodges and attacks, and the small-boss switch and health on the main page;
  the rest behind *Show advanced settings*; the log under *Debug*.
- Boss decoys (Cyber Enemies' Oda holograms) kept out of the fight log and the boss bar. Not yet proven in play.

## History before versioning

Boss Fights grew inside a private package ("Local Fixes - Game 2.5 compatibility").

- **2026-12-03** - First boss, Oda: five multipliers on his own timers (defaults x0.5-0.6), the fight log. Bosses with
  their own fight left out of Enemy Tactics' orders. First Oda test (ChromePit, round 30): timers applied.
- **2026-12-03** - *Health x* for Oda (default 2.0), safe on *Reload all mods*. The fight log's start line shows max
  health and the cap per hit. (A boss bar for the System Reaper HUD was built the same night; it ships with the HUD.)
- **2026-12-04** - **Small bosses:** soldiers at boss rank brought to 450 health with no per-hit cap, after one took
  30+ hits in play. Real bosses kept by a generated list.
- **2026-12-07** - Oda check in two fights: timers written 21 of 21; every Enemy Tactics order skips him. Bosses with
  their own fight now skip Enemy Tactics' in-place avoid gate.

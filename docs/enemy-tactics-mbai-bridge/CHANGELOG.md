# NGO - Enemy Tactics MBAI bridge - changelog

Newest first.

## 0.9.1 - 2026-12-13

- Settings tab renamed to *NGO - Enemy Tactics MBAI bridge*, the same name as the mod in Vortex. Saved settings are kept.

## 0.9.0 - 2026-12-13 - first public source

- First version under the NGO name, in its own source folder (`mods/NGO - Enemy Tactics MBAI bridge/`), with Strafe
  Tuning inside it.
- Strafe Tuning's menu decluttered: dodge and dash cooldowns and dodgers at once on the main page; the rest behind
  *Show advanced settings*; the strafe cooldowns and the stand-still dodge rest under *Archived* (other mods decide
  them now). Every value is still written as before.

## History before versioning

The bridge and Strafe Tuning grew inside a private package ("Local Fixes - Game 2.5 compatibility").

- **2026-11-28** - Strafe Tuning: in-game sliders for strafe and evade cooldowns, then an enemy dodging section with
  a middle ground between vanilla and Combat Revolution.
- **2026-11-30** - The bridge: Much Better AI's footwork switched on next to Enemies of Night City, chasing on
  knowledge instead of sight, a wider sidestep cone, V diagnostics. Second round: Much Better AI's sight follows the
  game's side vision, temperaments restored, entries (chase tickets, push out of cover, grenades for gunners), the
  breach hook.
- **2026-12-01** - Reload-discipline and kill-zone hooks; 5 melee enemies close at once; ordered grenades allowed in
  the open (3 of 4 had failed on a street). Livelier dodges and *Kerenzikov: move first* in Strafe Tuning.
  **Perception:** live detection speeds into Much Better AI's presets (confirmed: an enemy in combat had 400, now
  1800), side rate, detection range, squad join, first round.
- **2026-12-02** - Sprint to cover from 7 m and shorter push cooldowns ("sprint more"). Cover held instead of dropped
  ("use cover more"). First round 0.1 s, arms 360 degrees a second. Cross-check fixes: netrunners hack from cover
  again; sight never written below Much Better AI's own shapes; cover given up after 2 hits.
- **2026-12-05** - Melee approach rule checked against the new brawler rush in Enemy Tactics.

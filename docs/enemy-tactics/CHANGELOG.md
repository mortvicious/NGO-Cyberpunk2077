# NGO - Enemy Tactics - changelog

Newest first.

## 0.9.1 - 2026-12-13

- Small bosses: a quest copy of a generic soldier (Play It Safe's Arasaka flashlight officer) is now judged like that soldier, so it no longer keeps the boss per-hit cap and boss health when a mod raises it to rank Boss. Real bosses (Oda, Smasher, the game's bosses, cyberpsychos) are kept as before. Not yet proven in play.
- Settings tab renamed to *NGO - Enemy Tactics*, the same name as the mod in Vortex. Saved settings are kept.

## 0.9.0 - 2026-12-13 - first public source

- First version under the NGO name, in its own source folder (`mods/NGO - Enemy Tactics/`).
- Settings decluttered: a short main page with each module's switch; every number behind *Show advanced settings*;
  logs and the effects test under *Debug*. No setting was removed and saved values carry over.
- Duel defaults made faster for everyone: fire before the next dodge waits at most 0.6 s (was 1.5 s), stand 0.3 s
  (was 0.8 s). Saved values equal to the old defaults take the new ones.
- Boss decoys (Cyber Enemies' Oda holograms) count as part of the boss's fight: no duels, blinks or orders on them.
  Not yet proven in play.

## History before versioning

The module grew inside a private package ("Local Fixes - Game 2.5 compatibility") before it had a version.

- **2026-11-30** - First modules: breach, gait mix, faction temperaments; then officers, faction doctrine, punish
  pushes and kill-zone memory as separate modules with their own switches and the `tactics_log.txt` status line.
- **2026-12-01** - The maimed and rescuers left out; breach grenade, flank breaches, reload discipline, missing
  check-ins; melee sprint and evasive approach (16 modules). Temperaments rewritten on status effects after a crash
  (the crash itself turned out to be another mod). Street gang members finally counted as fighters (the character
  search fix). Standing enemies dodge when aimed at; Sandevistan users avoid shots in place.
- **2026-12-02** - Techniques: behind V, hit and run, no open ground under fire, dash and fire, micro-strafing, four
  peek variants. The 40 % squad share on orders. Fade-in-fights slider. A cross-check of the whole setup fixed 12
  bugs.
- **2026-12-03** - Bosses with their own fight left out of every order; other mods' squads and enemies not fighting V
  handled; the squad look narrowed for crowded streets.
- **2026-12-04** - One gate for every in-place avoid (1.5 s per enemy, 50 % per shot). Small bosses (script half).
- **2026-12-05** - Freeze guard for hotkey widgets. Micro-strafing off by default. **Duel mode**, then its second
  build (strafe legs, snap dodges, one log line per duel). **Brawler rush**. Fight scorecard.
- **2026-12-06** - Deadeye freeze guard. Duel commit-rush, two on one, wider duel reach. **Pursuit:** keep the duel,
  fire at the mover, tail, cut-off, then the **blink** and blink chains. Cyber Enemies' chrome; teleports only inside
  V's view. Look of teleports and fast enemies, with Sandevistan Addons' ghosts.
- **2026-12-07** - Teleports within 20 degrees of V's view; trail on every fast move of a Sandevistan owner; move up
  and landing push; landed enemies turned to face V; freeze guard for status-effect loops on any character.

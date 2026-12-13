# NGO - Enemy Arsenal - changelog

Newest first.

## 0.6.1 - 2026-12-13

- Settings tab renamed to *NGO - Enemy Arsenal*, the same name as the mod in Vortex. Saved settings are kept.

## 0.6.0 - 2026-12-13 - first public source

- First version under the NGO name, in its own source folder (`mods/NGO - Enemy Arsenal/`).
- Menu decluttered: the main switch and the share on the main page, *Copied enemies follow their original* under
  *Compatibility*, the rest behind *Show advanced settings*, the log under *Debug*.

## History before versioning

Enemy Arsenal grew inside a private package ("Local Fixes - Game 2.5 compatibility").

- **2026-12-03** - Created after 13 weapon mods were installed: modded guns appended to the loadouts enemies really
  use, Enemies of Night City's included; plain (non-iconic) copies; 62 weapons from `scan_modded_weapons.py`. The same
  night: the Give 'Em Guns fix (its pool setup ran inside a `pcall` and handed out nothing).
- **2026-12-04** - Bug: the game names item types `ItemType.Wea_Handgun`, so every weapon had been judged "not a
  weapon" and no enemy got one. Fixed; first time it really armed enemies (864 loadouts seen in play).
- **2026-12-05** - Weapon list rescanned (62 guns, no change).
- **2026-12-06** - **Copied enemies follow their original:** 585 enemies from Reinforcements, Law Enforcement Overhaul
  and Cyber Enemies take Enemies of Night City's tiers, brains, abilities and loadouts from the enemy they copy.

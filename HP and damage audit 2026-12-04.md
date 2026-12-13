# HP and damage audit - 2026-12-04 (read only, nothing written to the game)

Full working notes (every table, file and line): `C:\Users\user\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_bb43b7d4-2b64-46e4-9c11-1516a828fde0\`
(`hc22_audit.md`, `hp_mods_audit.md`, `vanilla_damage_model.md`, `proposal.txt`).

## 1. How the game turns a gun into damage (game 2.5, verified in its own data)

- **Damage per bullet = DPS x (magazine x time between shots + reload) / magazine / pellets.**
  So at the same DPS, a gun that fires faster hits softer per bullet.
- The tier multiplies DPS: vanilla 1.0 / 1.3 / 1.85 / 2.57 / 3.4. **HC22 cuts that to 1.0 / 1.1 / 1.15 / 1.2 / 1.25.**
- Headshot = x(1 + V's headshot stat + the weapon's). Machines (drones, mechs, androids) are immune to headshots.
- Armor: damage x 1 / (1 + armor x 0.01) (factor inferred). **Only Rare-and-up enemies have armor**: the game zeroes
  armor on Normal, Weak and Trash, whoever adds it.
- **An enemy holding a gun uses the gun's enemy damage numbers**, not V's. Nothing in this audit changes what enemies deal.

## 2. What each HP / damage mod does here

| Mod | What it changes | Lands? |
|---|---|---|
| **HARDCORE22 V2** (installed: yaml from "Local Fixes - Combat and HARDCORE22", archive from the original) | **Enemies:** base health a flat **100 at every level**; rarity spread almost gone (elite x1.2, rare x1.0); bosses and MaxTac 950. Machines get flat pools: turret ~500, android 550, Arasaka mech ~2,600. Drones untouched (50 / 90). **V:** 100 HP for good, armor weak from level 1. **Guns:** big DPS raises on most vanilla guns, pistols fire faster (Unity 0.3 -> 0.1 s), headshots raised (pistols 3.5, SMG 2.8, AR 2.5), damage holds out to 24-40 m, tier scaling flattened. Melee: blades strong, knives and fists weak. Frag grenades ~2,250. | Yes. The health curves are in the hard-difficulty set: lands if the game's Very Hard uses them (most likely, not proven). **Misfires on 2.5:** androids lose their dash (an index now points at CanDash); the EMP grenade deals physical damage instead of electric; the cyberpsycho-boss level lookup is dropped (the archive replaces a whole file); suppressors lose their stealth bonus too (README says the opposite). Untouched guns (Lexington, Igla, Sidewinder, Yukimura, ...) only lose tier scaling. |
| **Damage Scaling** (your settings, saved today 04:05) | **V deals x2** to people at every level. **V's headshot multiplier x8.8** on top of HC22's (a pistol headshot is ~31 body hits). **V vs machines x6.45.** Damage V takes x1. | Yes (its script wraps exist in 2.5). |
| **Enemies of NC** | Tier / elite / boss health and damage all x1 here. Reworks subdermal armor (+25 armor on medium / high, the health link removed). **Boss per-hit cap 5 %** (AGENTS.md said 0 = off: wrong), Oda 3 %, Smasher ~2 %. | Yes. |
| **Combat Revolution** (+ Enemy Cyberware Tweaks) | **~27 ordinary archetypes regenerate 1 % HP/s up to 80 %** in fights. More armor on some archetypes (counts only on Rare+). | Yes. |
| **Cyber Enemies** | Its damage-reducing abilities are all off. 29 outpost crime bosses x2 health (no switch). Oda's mask 0.15 -> 0.5 of his health. | Yes. |
| **Boss Fights** (ours) | Oda's health x2 on top of ENC's x3 = x6. | Yes. |
| **Relentless** | A limb shot that would kill leaves the enemy at ~15 % (maimed). | Yes. |
| Cyberbane, Night City Nemesis, MaxTacMerc, BlackLedger, Gang v Gang | Health only on their own spawns (up to x3 / x9.4 / x1.5 ...). | Yes, own spawns only. |
| Immersive Shooting AI, MBAI berserk, Living Streets stalkers, True Cyberpsychosis, Cyberpsycho Outbreak | x1 / off at your settings. | No effect now. |

**What an enemy has today (most likely):** an ordinary human ~100 HP (+1 %/s regen for many), no armor; an elite ~120 HP;
Rare+ heavies the game armors: armor 75-175 (x0.57 to x0.36 damage). **Heavy vs light is nearly flat** - HC22 removed the
rarity spread and the game never armors Normal-rarity heavies.

## 3. Why modded guns feel weak - found

The pistol mods cut the time between shots from vanilla's 0.3 s (e.g. -0.15 s). HC22 had already set it to 0.1 s.
Both apply to the same shared record, so it lands at 0 or below, and the game's floor (0.01 s) takes over.
Damage per bullet comes from that time, so **25 of the 33 modded pistols hit for 45-85 % of the vanilla HC22 pistol they are
built on** (MR6, FiveSeven, Glock, Walther, Beretta 92x, CZ 75, Staccatos: about half). Rifles, SMGs, revolvers and the
.50s are fine or stronger (they don't touch the fire rate, or HC22 doesn't touch their base).

## 4. Proposal A - "Weapon Balance" (V's modded guns; own switch, numbers in a menu)

Per modded gun, from its vanilla base gun as it is now (HC22 included):

1. **Fire rate:** time between shots = the mod author's own value, or HC22's if that is faster; never below 0.05 s.
2. **Damage per bullet:** at least the HC22 base gun x the author's own character (how much harder or softer the author made
   it than its vanilla base), held to 0.9-1.35x. **Raise only** - nothing gets weaker by default. Marksman rifles, snipers and
   the Kolac/Rasetsu-class guns are left as they are.
3. Menu: master switch, the fire-rate fix, one damage slider per class (pistol, revolver, SMG, rifle, shotgun), the band, an
   optional "trim the outliers" switch (off).

| Class | Change | Examples (damage per bullet, tier 1, now -> proposed) |
|---|---|---|
| Pistols | 29 of 33 raised, +9 to +144 % | MR6 10.7 -> 21.2, FiveSeven 11.0 -> 24.5, Staccato Mach5 13.1 -> 31.8, Walther 12.5 -> 24.1, P320 24.1 -> 37.7, Desert Eagle CTRLZ 31.6 -> 36.8 (Monochromatic 42.2, unchanged) |
| Revolvers | +22 % | GoodCop/BadCop, Mozu 121.7 -> 148.4 (one-shot a light enemy, as HC22's Overture does) |
| SMGs | 5 of 8 raised, +4 to +19 % | MP5 28.5 -> 33.8; BRENs 34.8 unchanged |
| Rifles | 5 of 7 raised, +7 to +15 % | ACR 32.2 -> 34.4, MCX Spear 30.0 -> 34.4; G3s 38-42 unchanged |
| Shotguns (per pellet) | AK Prototype +46 %, Vepr +9 % | Citori unchanged |
| Marksman / sniper / .50 | unchanged | SR25 / SVCh 76, Barrett M82 536, XPR-50 586, M107 Titan 289 |

With Damage Scaling x2 and a tier-5 gun, a light 100-HP enemy then takes **2 body hits from almost every modded pistol**
(today 3-4), matching HC22's own pistols. Full 62-row table: `proposal.txt` in the notes folder.

## 5. Proposal B - "Armor classes" (heavies take clearly more; own switch, numbers in a menu)

Damage V deals to a person is scaled by the target's class (machines are left to HC22's pools):

| Class | Who | Body | Head | Light pistol body hits (2 today) |
|---|---|---|---|---|
| Light | netrunners, Trash / Weak, street gangers without armor | x1.0 | x1.0 | 2 |
| Medium | Normal / Officer of corp, military and police factions (Arasaka, Militech, Kang Tao, NCPD, Barghest, ...) | x0.7 | x0.9 | 3 |
| Heavy | heavy archetypes (big guys, HMG gunners, heavy melee), Elite | x0.4 | x0.7 | 5-6 |

- Enemies the game already armors (Rare+) keep their armor and only get our factor down to the class value (no double
  stacking).
- A gun's own armor-piercing stat (several modded pistols and the XPR-50 carry 0.75-1.0) cuts the reduction by that share.
- Explosives and melee: same factors (or exempt - your call).

## 6. Decisions for you

1. **Proposal A:** go with the numbers above? (raise only, band 0.9-1.35x, fire-rate fix on)
2. **Proposal B:** the three classes and factors above?
3. **Damage Scaling** (your own settings, changed in its menu): with HC22, **headshot x8.8 makes every headshot kill anything
   human** and **machines x6.45 undoes HC22's machine health** (a turret dies in 2 pistol shots). HC22-style would be headshot
   x1.0 (HC22 already raised headshots) and machines x1.0; keep V's x2. Keep or change?
4. Not in this round, possible small fix later: HC22's three misfires (android dash, EMP damage type, cyberpsycho boss level).

**Not proven:** everything here is read from files. Which difficulty uses HC22's health curves, the armor factor 0.01 and the
pellet rule are inferred; the real feel is only provable in play.

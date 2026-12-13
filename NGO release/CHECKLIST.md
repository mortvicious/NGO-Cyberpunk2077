# NGO release - checklist

State of 2026-12-13. Plan: the audit "NGO - permissions and upload audit" (tiers A-D, section 5). The build is
`python -I dev_tools\make_ngo_release.py`; it copies files unchanged (the player: the mods are still being built).
**Route:** Enemies of NC + Combat Revolution + Much Better AI. The Combat Evolved branch is dropped (the player: it
did not work out).

## Done

- [x] Release folder `NGO release\` with one zip per module: 8 own packages + 5 credited fixes in `upload\`,
      the HUD Painter preset in `held - ask the author first\` (list in `MANIFEST.txt`).
- [x] Build script `dev_tools\make_ngo_release.py`: every source file placed in exactly one package or the build
      stops; zips verified against their folders; Vortex layout (archive / bin / r6 at the top) checked; no file of
      an incompatible mod, of Preem Cyberdeck or of the Combat Evolved branch in any zip.
- [x] Offline compile in the build: Enemy Tactics, Sprint FX and Sandevistan each alone (game + frameworks only),
      and all upload packages together - all OK on 2026-12-13.
- [x] `INCOMPATIBLE.md`: Combat Evolved, Shoot with Human Shields, Streets of Night City, Sandevistan Dodge,
      Preem Cyberdeck, Limited HUD, NightCorp, Sprint Door Hack - why, and the simple user fix where there is one.
- [x] psiberx's MIT licence next to both `GameUI.lua` (HUD, Sprint FX) and next to Give 'Em Guns' `init.lua` (Cron.lua).
- [x] Lorc / game-icons.net CC BY 3.0 credit, SVG Repo and CDPR icon notes in the HUD zip; master list
      `credits\CREDITS.md`.
- [x] Every credited author named with their Nexus link and permissions in the zip's `NGO - credits.txt`.
- [x] AI disclosure for the Sandevistan perk icons in its zip; `Sandevistan Protocol - design\NEXUS PAGE.md`:
      "Hand-made icons" replaced, an AI DISCLOSURE section and the mandatory AI tag note added.
- [x] Left out: Crosstalk (CDPR voice audio; lives elsewhere), `dev_tools\kiroshinav_reaper_colours.py`.

## Needs an author's written permission

- [ ] HUD Painter preset "System Reaper" - DJ_Kovrik (the player asks). Fill in HUD Painter's Nexus link in the
      build script's credit text.
- [ ] Courtesy messages (not required, cheap insurance): ABCdb111 (CR, MFCE), viperc48 (EONC), 0nlyQ (MBAI),
      Immersive Shooting AI's author - Nexus says mods that mainly work with other uploads need all parties' approval.
- [ ] Confirm nothing in the Combat Revolution fix came from linus04's 29147 (all rights reserved).
- [ ] Optional: send our fixes to the authors in `INCOMPATIBLE.md` (they can ship them; then the entry goes away).

## Needs a rework before the real upload (in the SOURCE folders - the build copies them as they are)

Sandevistan:
- [ ] `UI\Settings.reds`: `debugReveal`, `debugUnlock`, `debugStrip` default `true` (also the `: true` fallbacks in
      `Reveal()` / `Unlock()` / `Strip()`) - set off or remove the Debug category.
- [ ] `Debug\Probe.reds` (bare teleport test) - remove, together with RUN PROBE / PROBE: BLINK in `TreeScreen.reds`
      (it calls `SPProbe`, so both go at once).
- [ ] `dashLog` and `techTest` default `true`; `SPLog.Line` writes every event to CET's log.

Enemy Tactics and the rest:
- [ ] Log switches default on: `log` in BossFights, EnemyArsenal, SprintFX, WeaponBalance, EnemyTactics (+ `logStatus`).
- [ ] Logs with no switch: `combat_awareness.log` (`trace` in CombatAwareness), `vcheck.txt` (MBAIBridge, 3 places),
      `last_apply.txt` (StrafeTuning), `status_flood.log` (StatusFlood via `LFStorage`), tactics "setting" lines
      written even with the log off (EnemyTactics, 2 places).
- [ ] "Test the effects" button in the Enemy Tactics menu (Look test) - a dev tool.
- [ ] Combat Evolved leftovers in the core, inert without the CE patch: `CeHooks.reds` (answers "no"), the CE profile
      code in `EnemyTactics\init.lua`, the `LFCe` calls in Duel / Score. Remove when convenient.
- [ ] `SandyDodge.reds` is only used by our Sandevistan Dodge fix, which is no longer shipped - harmless; remove later.
- [ ] Generated from this install: `WeaponBalance\balance.json` (without it Weapon Balance only applies the HARDCORE22
      fixes - needs an in-game or generic list), `EnemyArsenal\copies.json` (copies of other mods' enemies),
      `EnemyArsenal\weapons.json` (the audit calls it fine as data; still this install's weapon list).
- [ ] `SmallBoss.reds` buffs small bosses (450 health, cap off) by default even without the Boss Fights CET half -
      make it default off until Boss Fights configures it, or say Boss Fights is part of Enemy Tactics.
- [ ] The script core runs Enemy Tactics with its own defaults even without the menu - fine while the menu ships in
      the same zip; keep it that way.
- [ ] Defaults are the player's hardcore values tuned for a ~280-mod list: say so on the page, or offer presets.
- [ ] Human spine glyph: open its SVG Repo page and record the licence, or swap it for a game-icons.net glyph.
- [ ] FOMOD installer (one main file with module choices) - not built: the player asked for separate packages for
      now. The package list in the build script is the module list for it.
- [ ] Crosstalk: rebuild as extract-on-install (no CDPR voice files) before it can go anywhere.

## The player decides

- [ ] **Donation Points**: on or off, per page. Only after the icon question below and once every included
      third-party asset allows it (CR, EONC, MFCE do).
- [ ] **Sandevistan icon licence**: keep FLUX.2 klein 9B icons (Non-Commercial licence: Donation Points off for that
      mod) or regenerate with klein 4B (Apache 2.0).
- [ ] **AI-assisted code**: whether Nexus' AI disclosure covers code written with an AI assistant - check the current
      rules and tick the tag if it does.
- [ ] **Final names**: zips are named "NGO - <name>" already. Not renamed yet (save / Vortex relevant - ask first):
      script folder `LocalFixes_Game25` and class names, CET folder names (`CombatAwareness`, `EnemyTactics`...),
      Mod Settings tabs, the `LocalFixes` storage, `SandevistanProtocol` names. Search Nexus for "NGO" /
      "Next Generation Overhaul" before settling.
- [ ] **Page layout**: one NGO page with these zips as main / optional files, or Sandevistan on its own page.
- [ ] **Opt-in logs**: keep a switch (default off) for bug reports, or remove logging altogether.
- [ ] **Version numbers** for each file on Nexus.

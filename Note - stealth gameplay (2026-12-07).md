# Note - stealth gameplay (2026-12-07)

The player (2026-12-07, after the Oda fights): **"we will work around stealth gameplay too with some integration with
StealthRunner and probably new stealth capabilities."**

Status: **research only.** A separate session ("stealth research") researches, proposes and asks questions; it does not
change the package. Its report goes to `Stealth - research and proposals (2026-12-07).md` in this folder.

What is already decided around it:

- **The fight-memory fade stays at 5 s for everyone, Oda included** (the player, 16:15: "return 5 seconds"). A boss-only
  copy at the mods' values (30 s hold + 30 s fade) was written and withdrawn before it reached the game. Reason: a short
  fade lets V break contact and re-hide - stealth playability against Oda.
- What "lost" means on this mod list: the fade (Enemy Tactics' *Fade in fights*, `TargetTracking.DefaultPreset_inline0`,
  shared by bosses) only ends an enemy's knowledge of where V is; then the "V lost" rules push / chase / clear her spot.
  Threat memory (Enhanced Detection Memory: 30 s after the fade, +10 s per hit, max 60 s; bosses 60 s) decides when they give
  up the fight and search - we leave it alone.
- Stealth pieces on this install today: Much Better AI's whole stealth stage (`StealthDetectionStrength` 2.4,
  `StealthAlertedMult` 2.5), the bridge's sight work (side vision, detection speeds, squad join), `CheckIn.reds` (a guard
  taken down quietly is missed - never tested in play), Enemy Vision, Enhanced Detection Memory, Silent Silencers (CE
  profile patch), StealthRunner (Much Better AI already asks `ModuleExists("StealthRunner")`).
- Standing rules apply: tune harder, never easier; every module switchable with numbers in a menu; lore-accurate.

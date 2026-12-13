# NGO - incompatible mods

For the Nexus page. NGO ships no fixed copies of these mods' files (their authors' permissions do not allow it).
Each mod below misbehaves on game 2.5 or next to NGO; where a user can fix it in a minute, the fix is given.

## Combat Evolved (29125) - DigitalVixen
**Why:** it runs its own enemy AI and replaces what Enemies of NC, Combat Revolution and Much Better AI do. NGO is
built on those three. Use one or the other, not both.

## Shoot with Human Shields (40094) - PunishedMobius
**Why:** on game 2.5 one of its overrides has the old parameter list. It fails every frame, floods CET's log
(~40 errors a second) and causes stutter.
**Fix (simple):** open `bin\x64\plugins\cyber_engine_tweaks\mods\HumanShield\init.lua`, find
`Override("DefaultTransition", "ShouldEnterSafe", function(self, stateContext, scriptInterface, wrapped)` and replace
that line and the next one with:
```lua
    Override("DefaultTransition", "ShouldEnterSafe", function(self, ...)
      local n = select("#", ...)
      local wrapped = select(n, ...)
      local args = { ... }
      local r = wrapped(table.unpack(args, 1, n - 1))
```
(A mod update overwrites the edit.)

## Streets of Night City (25578) - Slim420
**Why:** its citizen-reactions system crashes the game about 2 minutes after a load.
**Fix (simple):** in `r6\scripts\STREETS OF NIGHT CITY\SONC_CitizenReactions.reds`, line 19, change
`SONC_CitReact_Enabled() -> Bool { return true; }` to `{ return false; }`. Citizen reactions stop; the rest of the
mod keeps working.

## Sandevistan Dodge (37696) - lubiancaaa
**Why:** its hold key did not start the Sandevistan on game 2.5 with CET 1.38.1.
**Fix (simple, part 1):** install **Input Loader** - the mod's key file (`r6\input`) does nothing without it.
**Part 2 (author-side):** on CET 1.38.1 its Lua read of V's equipment can come back empty, so the hold still does not
start the Sandevistan. Its rewrite of game data on every key press is also a freeze suspect. No simple user fix.

## Preem Cyberdeck (40411) - thepopehimself
**Why:** a save made with the deck open keeps the deck's movement locks: after loading, V cannot slide.
**Fix (simple):** close the deck before you save. There is no simple user fix for a save that already has the locks.

## Limited HUD (2592) - DJ_Kovrik
**Why:** its fade helper starts a new fade on every call. When many status effects change on V at once, fades pile
up (150,000 on one widget seen) and the game freezes.
**Lower the risk:** NGO - Enemy Tactics' freeze guard caps how often the hotkey widgets refresh, which is what
triggers it. A full fix needs a change in its script (author-side).

## NightCorp BlackOps Cyberware (38635) - VIXMysticXIV
**Why:** the Eye of Ra scanner crashes the game when an enemy it reveals leaves the world (a body cleared away,
police pulled back - big fights).
**Workaround:** keep Eye of Ra off in big fights. A full fix is author-side.

## Sprint Door Hack (39805) - Pronetheus
**Why:** it adds doors to one shared list from several threads while a save loads; this can crash right after a load.
**Workaround:** none simple - disable the mod until the author fixes it.

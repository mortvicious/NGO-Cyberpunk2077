# NGO - fix for Give Em Guns - changelog

Newest first.

## 1.0.0 - 2026-12-13 - first public source

- First version under the NGO name, in its own source folder (`mods/NGO - fix for Give Em Guns/`), with a credits file
  for the original author.

## History before versioning

- **2026-12-03** - Found while building Enemy Arsenal: Give 'Em Guns handed out nothing on CET 1.38.1 because its
  weapon-cloning step ran inside a `pcall`. The step is now called directly; `make_giveemguns_fix.py` remakes the file
  from the mod's own after an update.

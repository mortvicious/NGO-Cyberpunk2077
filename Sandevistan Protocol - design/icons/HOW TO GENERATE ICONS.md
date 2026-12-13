# How to generate the Sandevistan Protocol perk icons

Everything here runs on this PC, offline, with ComfyUI and the FLUX.2 klein 9B model. You make raw pictures,
then a script turns them into finished icons in the game's format.

How the look is made:
1. **The style example**: every request shows the model all 17 of the game's Reflexes icons tiled in one picture
   (`refs_prepared\collage_*.png`). One single game icon as example made the model copy that icon's pose; the
   tiled picture gives the ink style without one pose to copy.
2. **Two heroes**, both with a smooth black head - no eyes, no face:
   - **commando**: big, bald, heavy armour plates. Guns (Dead Angle) and the body (part of Descent).
   - **ninja**: thin, agile, tight bodysuit, hood, long scarf. Movement and blades (Flicker, Flow State, Let Go,
     Second Breath, Momentum Tap).

   Each icon names its `hero` in `prompts.json`. A hero is described in words (`heroes` -> `figure`). Each also
   has a picture (`character\commando.png`, `character\ninja.png`, made with `make_character.py`) that can be
   sent along: then he looks the same in every icon, but he tends to copy its standing stance, so it is off by
   default (see step 4).
3. **The text**: the shared style words plus one scene per icon (`prompts.json`).

## What is where

| What | Where |
|---|---|
| ComfyUI (the program) | `C:\AI\ComfyUI\ComfyUI_windows_portable\` |
| Its Python (use it for the scripts below) | `C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe` |
| Models | `...\ComfyUI\models\diffusion_models\flux-2-klein-9b-fp8.safetensors` (9.4 GB), `...\models\text_encoders\qwen_3_8b_fp8mixed.safetensors` (8.7 GB), `...\models\vae\flux2-vae.safetensors` (0.3 GB) |
| This folder | `Sandevistan Protocol - design\icons\` |
| Prompts, one per icon | `prompts.json` |
| Batch generator | `generate.py` |
| The heroes' pictures / their maker | `character\commando.png`, `character\ninja.png` / `make_character.py` (candidates in `character\candidates\`) |
| Finisher (raw picture -> game icon) | `postprocess.py` |
| Which version of each icon you chose | `picks.json` (you write it; optional) |
| Workflow to open in ComfyUI by hand | `workflow.json` |
| Raw pictures | `raw\<Icon_Name>\<Icon_Name>_<seed>.png` |
| Finished icons | `final\<Icon_Name>.png` (the chosen version), `final\variants\` (all versions) |
| Packer (final\ -> game archive + icon records) | `pack_icons.py` -> `pack\` and the mod (step 7) |
| Comparison sheets | `contact_sheet.png` (yours beside the game's), `variants_sheet.png` (every version with its seed) |
| Pick sheets (one row per icon: seed, idea, hero; your pick framed yellow) | `pick_milestones.png`, `pick_perks.png`, `pick_masters.png`, `pick_dark.png` - made by `pick_sheets.py` |
| The game's icons used as the style example | `..\native_perk_icons\reflexes\` |

Finished sizes (2x the game's 4K sheet; the game scales them down):

| Kind | Size | Icons |
|---|---|---|
| Milestone | 354 x 354 | Afterstep, Closing Distance, Shadow Step, Breath Control, Let Go, Flow State, Pre-aim, Angle Lock, Crossfire Step (+ the 3 dark forms) |
| Perk | 250 x 232 | Slipstream, Slide Burst, Steady Hands, Grit, Second Breath, Danger Sense, Momentum Tap, Killing Rhythm |
| Master | 486 x 486 | Hundred Steps, Zero, Thousand Angles (these get radial burst lines) |

## 1. Start ComfyUI

1. **Close the game.** It takes almost all of the graphics card's memory; ComfyUI needs about 12 GB of it.
2. Double-click `C:\AI\ComfyUI\ComfyUI_windows_portable\run_nvidia_gpu.bat`. A black window opens; wait for the
   line `To see the GUI go to: http://127.0.0.1:8188` (about 30 s). Your browser opens the page by itself.
3. Keep the black window open while you work. Close it to stop ComfyUI.

The first picture after a start takes longer (the model is loaded, about 1 minute); after that each picture
takes about 10-20 s.

## 2. Make the raw pictures (the batch way)

Open PowerShell in this folder (in Explorer: click the address bar of `icons`, type `powershell`, Enter) and run:

```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I generate.py
```

That makes every icon in `prompts.json`, 4 versions each (4 seeds). Useful variants:

```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I generate.py Afterstep "Closing Distance"
```
```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I generate.py Zero --variants 8 --seed 7000
```
```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I generate.py --kind master
```

- A picture that already exists is skipped. To redo one, delete it from `raw\<Icon_Name>\`, or ask for other seeds.
- Other switches: `--steps 8` (more detail, slower; default 4), `--ref-mp 1.0` (style example at higher
  resolution), `--character` / `--no-character` (send the hero picture or not), `--char-mp 0.2` (its size).
- The exact request last sent to ComfyUI is saved as `workflow_api_last.json`.

## 3. Finish the icons

```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I postprocess.py
```

(or with icon names after it, to do only those). It:

- turns each raw picture into **white ink on a transparent background**: brightness becomes transparency,
  with a threshold so there is no grey haze; dark-on-light pictures are turned round automatically;
- removes frame lines near the edges, trims the drawing, scales it so its longer side fills **90 %** of the
  icon (measured on the game's own icons: 83-97 %), and centres it;
- saves the chosen version as `final\<Icon_Name>.png` and every version in `final\variants\`;
- writes `contact_sheet.png` and `variants_sheet.png`.

Make the pick sheets and open them:

```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I pick_sheets.py
```

Choose the best version of each icon and write its seed into `picks.json`:

```json
{
  "Afterstep": 1003,
  "Closing Distance": 1101,
  "Zero": "ninja_3102"
}
```

(the label under each picture on the sheet is what goes there). Run `postprocess.py` again: `final\` and
`contact_sheet.png` now use your picks. Without a pick, the first picture is used.

Tuning (top of `postprocess.py`): `FILL` (how much of the square the drawing fills), `THRESHOLD` (higher = thinner
ink, less haze), `SOFTNESS` (smaller = harder edges), `DESPECKLE` (removes single dots).

## 4. Change a prompt, a pose, the hero or a seed

- **What is drawn:** in `prompts.json`, edit the icon's `scene`. `FIGURE` is replaced by the `figure` words of the
  icon's `hero`.
- **Which hero:** change `"hero": "ninja"` / `"commando"` on the icon. To try the other hero without editing,
  add `--hero ninja --tag ninja` to a run: the pictures are named `<Icon>_ninja_<seed>.png`, so they sit beside
  the others and can be picked in `picks.json` as `"Zero": "ninja_3101"`.
- **A new hero:** add an entry under `heroes` (a name, `figure` words, a `picture` path), then use its name.
- **The hero's picture:** `"use_character": true` in `prompts.json` sends the hero's picture with every icon;
  `"character": true` / `false` on one icon overrides that; `--character` / `--no-character` on the command line
  overrides both. `character_mp` (0.2) is its size - smaller copies his stance less.
- **A new hero picture:** from his words alone, or redrawn from any picture (a generated one, a screenshot):

  ```powershell
  & "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I make_character.py --hero ninja
  ```
  ```powershell
  & "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I make_character.py --hero commando raw\Zero\Zero_3101.png
  ```

  look at `character\candidates\`, copy the best over the hero's picture. The request text is at the top of
  `make_character.py` (`--text "..."` to give another).
- **The look of all icons:** `style_prefix`, `style_suffix`, `master_suffix` (burst lines), `dark_suffix`
  (dark forms).
- **The style examples:** `refs` lists what is shown to the model as style, per kind (or per icon with a
  `refs` of its own): `COLLAGE` (the default, all game icons tiled), `COLLAGE:a.png,b.png` (only those tiled),
  or a single file name from `..\native_perk_icons\reflexes\` (that one copies its pose - avoid). On the
  command line: `--ref COLLAGE`, `--ref Reflexes_Master_Perk_3.png`.
- **A pose:** take a Photo Mode screenshot of someone in the pose you want, crop it so the body fills most of it,
  save it as e.g. `poses\afterstep.png` in this folder, and add `"pose": "poses/afterstep.png"` to that icon in
  `prompts.json`. The picture is given to the model as the last reference, and the prompt asks for that pose.
- **Another look (style):** `styles` in `prompts.json` holds other looks. `stencil` = the bold spray-paint stencil
  (mostly black mass, chunky white highlights; shows your liked picture `liked\Hundred_Steps_3006.png` as an
  extra style example). Run it for chosen seeds, then compare with your picks:

  ```powershell
  & "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I generate.py Zero --style stencil --seeds 3101,3104,3107
  ```
  ```powershell
  & "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I compare_style.py stencil
  ```

  The pictures are named `<Icon>_stencil_<seed>.png`; pick one in `picks.json` as `"Zero": "stencil_3104"`.
  Pictures you like go into `liked\`. Do not send one as a separate style picture (`refs`): the model copies its
  pose and weapon, even very small. Put it into the tiled sheet instead (`base_refs`:
  `COLLAGE+liked/<file>.png`) - that is style `stencil_mix`. For master icons use `stencil_plain` (text only): a
  liked master picture still gets copied by masters. Compare several styles at once:
  `compare_style.py stencil_mix stencil_plain`.
- **More ideas per icon:** `alts` on an icon lists more scenes (each may name its own `hero`). The versions cycle
  through them: first seed = the icon's own `scene` (idea A), next = `alts[0]` (idea B), next = `alts[1]` (idea C),
  then A again. Most icons have 3 ideas and 9 versions.
- **Seeds:** `seed` is the first seed, `variants` how many in a row. The same seed + the same prompt gives the
  same picture again.

After any change: delete the icon's old raw pictures (or use new seeds), then steps 2 and 3 again.

## 5. Working by hand in ComfyUI (optional)

Drag `workflow.json` onto the ComfyUI page (it is set up for Afterstep). You see the whole chain:

- three **Load Image** rows: **STYLE** (the tiled game icons, on), **HERO** (the commando's picture, off; load `character\ninja.png` for the ninja) and **POSE**
  (off). Switched-off nodes look faded. To switch a row on: drag a box around its 5 nodes and press Ctrl+B
  (again to switch off). In POSE, click the picture box to load your screenshot first.
- the **Prompt** box: the full text, as `generate.py` builds it (copy another icon's text from
  `workflow_api_last.json` after a batch run, or write your own),
- **Seed** (kept fixed; change the number for another version), **Steps** (4), **Picture size** (1024),
- **Save** -> pictures land in `C:\AI\ComfyUI\ComfyUI_windows_portable\ComfyUI\output\sandevistan_icons\`.

Press **Run**. To finish such a picture, copy it into `raw\<Icon_Name>\` named `<Icon_Name>_<any number>.png` and
run `postprocess.py`. (Pictures made by `generate.py` are not kept in ComfyUI's output folder - only in `raw\`.)

## 6. If something goes wrong

| Problem | What to do |
|---|---|
| `ComfyUI is not answering` | Start `run_nvidia_gpu.bat` first (step 1). |
| Out of memory / very slow | Close the game and other GPU-heavy programs. |
| Grey, washed-out icon | Raise `THRESHOLD` in `postprocess.py` (e.g. 0.55). |
| Ink too thin / broken | Lower `THRESHOLD` (e.g. 0.35). |
| A copy of a game figure's pose appears | Keep `refs` on `COLLAGE`; a single game icon gets copied. |
| The hero stands like in his picture | Leave the picture off (`--no-character`), or a smaller `--char-mp 0.1`; describe the pose more strongly. |
| The hero looks different in each icon | Send his picture (`--character`), or describe him more exactly in `figure`. |
| Picture has a frame or text | Generate other seeds; the finisher removes only frames near the edges. |

## 7. Into the game (pack the icons)

After any change in `final\` (a new pick, the bold variant, a redrawn icon), one command:

```powershell
& "C:\AI\ComfyUI\ComfyUI_windows_portable\python_embeded\python.exe" -I pack_icons.py
```

About a minute. It must end with `OK`. It takes every PNG in `final\` (not `variants\`), and writes:

| What | Where |
|---|---|
| The game archive (atlas + 3 textures) | `pack\SandevistanProtocol_PerkIcons.archive`, copied to `Sandevistan Protocol\archive\pc\mod\` |
| One icon record per icon (TweakXL) | `pack\perk_icons.yaml`, copied to `Sandevistan Protocol\r6\tweaks\SandevistanProtocol\` |
| The sheets as pictures / the part list | `pack\textures\*.png` / `pack\sp_perk_icons.parts.json` |
| Check picture | `pack\preview.png` - every icon cut out of the packed texture again, the game's own icons in gold at the end |

Switches: `--no-mod` (build in `pack\` only), `--src <folder>` (pack another folder of finished icons, e.g. the
bold variants). It uses WolvenKit 9.1.1 CLI (`C:\Users\user\Mods\Crosstalk\tools\ext\wolvenkit\`), reads the game's
own perk atlas once (kept in `pack\_game\`) and writes nothing into the game folder.

How it matches the game: the game's perk atlas `perks_icons.inkatlas` has three sheets - 4K, 1080p, 720p - and the
screen picks the one for its resolution. Ours has the same three, with every icon at the size the game's own
milestone / perk / master icon has on that sheet (4K: 177, 125 x 116, 243 px - half of our PNGs), the same texture
settings (BC7, UI, no mip chain) and colour multiplied by alpha, as the game's (our PNGs are plain white, so
without that the edges would glow).

Names, for the perk records: atlas `sandevistanprotocol\gui\perks\sp_perk_icons.inkatlas`; part = the file name,
`-` as `_` (`Afterstep`, `Pre_aim`, `Shadow_Step_dark`); icon record = `UIIcon.SandevistanProtocol_<part>`. A perk
record (game type `NewPerk`) shows it with `perkIcon: UIIcon.SandevistanProtocol_Afterstep`. A new icon file gets its
part and record on the next run; a renamed file changes its names.

**Proven on this PC (offline):** the archive opens again and holds exactly the atlas and its 3 textures; each texture
read back matches its sheet (alpha within 1 of 255); colour is multiplied by alpha; the atlas read back has all
parts in all 3 sheets; `preview.png` shows every part cut where the atlas says. **Only the game can show:** that the
perk screen draws them (it needs perk records that point to the icon records, and TweakXL for the yaml), at the
right size, at 1080p and 4K, and how they look beside the game's icons on its background.

**How to check it in the game** (only while the game is closed: copy the mod's two new files into the game or install
the mod in Vortex; then start the game):
1. Quick check without perk records: in the CET console,
   `print(TweakDB:GetRecord("UIIcon.SandevistanProtocol_Afterstep") ~= nil)` must print `true` (the yaml
   loaded). WolvenKit's Asset Browser on the game with the mod installed shows the atlas and its parts too.
2. Once the mod's perk records exist: open the perk screen, find the tree, look at each icon at 1080p and at the
   resolution you play (the game switches sheets with the resolution).
3. A missing icon (empty square): the record name in `perkIcon` or the part name is wrong - compare with
   `pack\sp_perk_icons.parts.json`. A pale box around icons: the texture lost its alpha multiply - rerun the packer.

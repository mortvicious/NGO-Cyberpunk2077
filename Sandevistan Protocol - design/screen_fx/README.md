# Sandevistan Protocol - our own screen effects (research, 2026-12-10)

Goal: a Sandevistan look of our own - spiral, fisheye, a pull toward the centre at extreme speed, fades, colour, glitch,
ghosting - whose **strength follows a live value** (Overdrive depth, fed ~10 times a second) and eases smoothly.

Everything below was read from the game's own files, the installed mods and the game's script / tweak sources. Nothing
was written into the game or the mod. Where a claim is proven offline it says so; everything else is in
"In-game tests" at the end.

## The short answer

**Yes - with the game's own effect system, and the strength can be live.** Three findings make it work:

1. **The engine already has a live strength channel for screen effects.** An effect file can declare input names
   (`worldEffect.inputParameterNames`) and any parameter can follow one (`inputParameterOverride`, optionally as a
   multiplier: `inputParameterIsPostMultiplier`). Script starts the effect with a `worldEffectBlackboard` and keeps
   calling `SetValue(name, x)`. The game does exactly this itself: V's low-health screen is bound to `health_state`
   and updated on every health change without a restart (`player.script`, `m_healthVfxBlackboard`); the Kiroshi zoom
   screen is bound to `zoomLevel`. Proven offline by opening both vanilla files (names table: `inputParameterNames`,
   `zoomLevel`, `inputParameterOverride`).
2. **The engine has native post-process tracks for almost every wanted look**: FOV, chromatic aberration (its
   exponent bends the lens: negative = barrel / fisheye), vignette, colour grade (LUT blend and lift/gamma/gain),
   exposure (fade to black), motion blur, **DataMosh** (+ pixel-sort), film grain, bloom, tonemapping - plus
   full-screen particles that run the game's screen shaders (radial blur, zoom-warp, spherical distortion, glitch).
3. **Codeware exposes all of it to redscript**: `worldEffect`, every track class and the binding fields
   (`Codeware.Global.reds`). Two installed mods already rewrite effect tracks from script at load: PreemNightVision
   (colour grade + bloom) and PreemBodycam (lens exponent "negative = barrel / fisheye", colour, motion blur, grain).

So the top route is: **our own copies of vanilla screen effects, rewired by script to one input `sp_depth`, started on
V with a kept blackboard, fed every tick.** No HLSL, no native plugin. WolvenKit is only needed for things the game
has no file for (a true spiral texture, our own LUT) - or if ArchiveXL's `copy` turns out not to work.

The only thing this route cannot do is a **mathematically true procedural spiral / frame feedback** - that needs a
native render pass (REDGraph client, C++ + HLSL); see route 7.

## Routes

| # | Route | Can do | Live strength from script | Needs | Cost / risk | Working example |
|---|---|---|---|---|---|---|
| **1** | **Our own `.effect` (copy of a vanilla one), parameters bound to `sp_depth`, blackboard fed per tick** | FOV pull, fisheye / barrel (CA exponent), CA fringes, vignette, fade to black (exposure), LUT colour blend, motion-blur smear, DataMosh + pixel-sort, film grain, bloom; full-screen particles: radial blur, zoom-warp, spherical distortion, glitch | **Yes**, smooth (engine reads the value each frame; vanilla `health_state` precedent) | ArchiveXL (`resource: copy`, or WolvenKit to make the files), Codeware (Resource/Load callback + track fields), redscript | Medium work, low risk (vanilla machinery, nothing native). Copy syntax unproven; binding from script unproven in game | Vanilla low-health / Kiroshi zoom (binding); PreemNightVision, PreemBodycam, Restricted Hardware (own `.effect` files on V) |
| 2 | Vanilla effects on V by name (`GameObjectEffectHelper.StartEffectEvent`) | ~250 named looks already on V (catalogue below) or added like `SprintFx.reds` | On / off / let the loop fade (`BreakEffectLoopEvent`) only. Exception: `zoom` (input `zoomLevel`) and `fx_health_low` (`health_state`) take our blackboard value | Nothing (Codeware only to add new names) | Very cheap, proven in this project (Sprint FX, Point I blur) | Local Fixes `SprintFx.reds`, `Body.reds`, Restricted Hardware, Raito Labs, CyberGhost |
| 3 | Camera FOV from script (`GetFPPCameraComponent().SetFOV`) | Pull toward / away from the centre (zoom) | Yes, any rate | Nothing | Cheap; must restore the old FOV and fights the game's ADS / Kiroshi zoom | Cyber Enemies' Gorgon (`tickSystem.reds`: FOV x1.2 / 1.4 / 1.6) |
| 4 | Ink overlay on the HUD layer (Codeware `inkHUDLayer`, as `UI\Hud.reds`) | Tint, colour fades, vignette / scanline / noise textures, flashes | Yes (opacity, colour per tick) | Codeware; textures via an `.inkatlas` (WolvenKit) or plain rectangles / gradients | Cheap. Cannot warp, blur or read the frame | Sandevistan Protocol's own HUD, Blackwall Suite overlay |
| 5 | Status-effect record with `VFX` (TweakXL) | Plays a named effect while the status runs | No (on / off with the status) | TweakXL | Cheap; only useful to tie a look to a game status | Vanilla Sandevistan buff: `VFX = [{name = "eye_glow_gold"}]` |
| 6 | Global switches: time-dilation camera curve, LUT, weather, photo-mode filters | Stock Sandevistan look (`SetCameraTimeDilationCurve('Sandevistan')`), whole-world LUT swap, weather states | Curve: names only (`Sandevistan`, `Kerenzikov`, ...). LUT: discrete swaps. Photo-mode filters: photo mode only | PSM context; LUT Switcher's service | Not a strength channel. Useful only to **switch the stock look off** | LUT Switcher (installed) |
| 7 | Native render pass (REDGraph client) or ReShade | Anything a shader can do: true swirl, pinch, frame feedback / ghosting | Yes, through script natives a plugin registers | C++ RED4ext plugin + HLSL; REDGraph client API (headers not in the install) or ReShade with add-on support (not installed) | High work, GPU-crash risk (REDGraph logs DRED for that) | CazanuBloodPools (REDGraph client, 2 render nodes inserted); ReshadeBridge (Nexus 31007) only toggles techniques - no uniform values |

Notes on 6: the vanilla Sandevistan screen look is **not an `.effect`**. `SandevistanEvents.OnEnter` calls
`SetCameraTimeDilationCurve('Sandevistan')` and sets time dilation with the reason `sandevistan`; the engine draws the
rest. `Core\Overdrive.reds` wraps that state, so the stock look still plays under ours. Whether it can be switched off
is test T7.

Notes on 7: REDGraph 0.7.1 (installed, MIT, "REDGraph contributors") hosts render nodes inserted after an anchor
group, captured engine constant blocks and script natives (`RG_Get` / `RG_Set` ...). A client of our own could add a
full-screen pass after tonemapping. No SDK / headers ship with it, so this means finding its source first. Keep it as
phase 2, only if the particle spiral (below) is not good enough.

## What an effect can contain (the menu)

Engine track types (from the game exe; fields from Codeware's declarations). Every `effectEffectParameterEvaluator*`
field can be bound to our input.

| Track | Fields | Use for |
|---|---|---|
| `effectTrackItemFOV` | `FOV` | pull toward the centre (Rip and Tear's FOV punch uses it) |
| `effectTrackItemChromaticAberration` | `chromaticAberrationOffset`, `chromaticAberrationExp` | colour fringes; exponent bends the lens (PreemBodycam: negative = barrel / fisheye) |
| `effectTrackItemVignette` | `vignetteRadius`, `vignetteExp`, `color`, `overrideRadiusAndExp`, `overrideColor` | dark or coloured edges closing in |
| `effectTrackItemExposureScale` | `scale` (+ radius / angle fades) | fade to black / flash |
| `effectTrackItemColorGrade` | `contrast`, `saturate`, `brightness`, `lutWeight` + a LUT texture | blend into a LUT (anesthesia uses the game's `synelight` LUTs) |
| `effectTrackItemColorGradeV2` | `contrast`, `contrastPivot`, `saturation`, `hue`, `brightness`, `lowRange`, `highRange`, `lift`, `gamma`, `gain`, `offset`, `shadow`, `midtone`, `highlight` | tint (toxic green, violet), desaturate, crush |
| `effectTrackItemDataMosh` | `intensity`, `useGlitch`, `glitchColor`, `usePixelsort`, `pixelsortIntensity`, ... | datamosh / pixel-sort (cyberspace teleport) |
| `effectTrackItemMotionBlurScale` | `scale` | smear at speed |
| `effectTrackItemFilmGrain` | `strength`, `luminanceBias` | grain |
| `effectTrackItemBloom` | `sceneColorScale`, `bloomColorScale` | glow / brightness |
| `effectTrackItemTonemapping` | `maxStops*`, `midGrayScale*` | harsh contrast |
| `effectTrackItemWeaponPlaneBlur` | `farPlaneMultiplier` | blur near V's hands / gun |
| `effectTrackItemHudParameter` | `glitchParameter`, `blackwallParameter` (+ scales) | glitch the HUD itself |
| `effectTrackItemParticles` | `particleSystem`, `alpha`, `size`, `velocity`, `emissionScale` | full-screen shader particles (below); `alpha` = their strength |

Full-screen shader materials used by vanilla screen particles (`CParticleDrawerScreen`), with their parameters:

| Material | Parameters | Vanilla users | Look |
|---|---|---|---|
| `base\fx\shaders\zoom.mt` | `ZoomMultiplier`, `MaxDistortMulitiplier`, `MinDistortMulitiplier`, `RelativeFStop`, `GlobalTint` | Berserk, braindance sound vision, Blackwall "calling Krausser" | zoom-warp of the whole frame - the closest stock "suck into the centre" |
| `base\fx\shaders\radial_blur.mt` | `BlurAmount`, `AberationAmount`, `LightupAmount`, `BlurMask`, `RedLine1/2`, `ChromaticOffsetSpeed` | Overclock; CyberGhost's synaptic freeze | true radial (zoom) blur toward the centre |
| `ep1\fx\shaders\blackwall_onscreen.mt` | `SphericalDistortionPower`, `SceneBlurIntensity`, `MotionJitterIntensity`, `MotionSpeed`, `GridRandomIntensity`, `SceneMoireColorIntensity`, `GradientMaskIntensity` | every Phantom Liberty Blackwall screen | spherical (fisheye) distortion + blur + moire |
| `base\fx\shaders\screen_glitch.mt` | `GlitchSpeed`, `ArtifactIntensity`, `ArtifactSpeed`, `ErrorIntensity`, `BlurredIntensity` | hacking glitches, time bank, reboot, Cerberus | block glitch, scan errors |
| `base\fx\shaders\reflex_buster.mt` | - | Berserk, Restricted Hardware pulses | colour pulse layer beside zoom.mt |
| `base\fx\_shaders\simple_refraction_mask.mt` | `Refraction` (normal texture), `RefractionStrength`, `RefractionTextureSpeed/Offset/Scale`, `AlphaMask` | CyberGhost | refraction by a normal map - **the spiral route** with a swirl normal texture |
| `base\fx\shaders\zoom` effect `zoom.particle` (Kiroshi) | `Progress`, `MinRange`, `MaxRange`, `MotionIntensity`, `OutlineColor`, `UseBrokenSobelPixels` | Kiroshi zoom (bound to `zoomLevel`) | edge outline + motion |

Particle material parameters live in the `.particle` files the effect points at (shared vanilla files) - our script only
binds the effect-level `alpha`, never edits a shared particle.

## Vanilla effect catalogue

### Names V already carries (start / stop by name, no setup)

Read from V's live effect lists in `SprintFX\sprintfx_log.txt` (2026-12-09 23:48). Paths in brackets where known;
"contains" from opening the file offline. **Looks are from the file contents and names - not seen on screen by me.**

| Component | Name | Path / contents | Full-screen | Look (expected) |
|---|---|---|---|---|
| fx_player | `fish_eye` | (path not recoverable - V's entity stores hashes) | yes | security-camera / drone takeover lens (vanilla: `surveillanceCamera.script`, remote car HUD) |
| fx_player | `zoom` / `zoom_end` | Kiroshi zoom, input **`zoomLevel`**; zoom.particle (Progress, Min/MaxRange, outline) | yes | Kiroshi zoom edges; **our blackboard can drive it** |
| fx_player | `eyes_closing*`, `eyes_opening*`, `eyes_closed_loop`, `blink_fast/slow`, `eyes_blinking*` | - | yes | eyelid fades to / from black (0.5 s, 3 s, 30 s, instant) |
| fx_player | `waking_up`, `landing_death`, `johnny_sickness_lvl1-3`, `johnny_sickness_blackout*`, `johnny_sickness_teleport` | - | yes | Relic malfunction: pull, CA, blackouts |
| fx_player | `braindance_entering`, `braindance_fpp`, `braindance_scrolling`, `braindance_sound_vision_mode` | `p_braindance_entering` = CA + exposure + postprocess particle; sound vision = zoom.mt + reflex_buster.mt | yes | braindance transitions; sound vision = zoom-warp |
| fx_player | `transition_glitch_loop`, `transition_glitch_loop_braindance` | - | yes | scene fast-forward glitch (vanilla starts it with an empty blackboard) |
| fx_player | `locomotion_sprint`, `locomotion_slide_screen`, `landing_hard/very_hard`, `falling`, `stagger_effect`, `long_stagger_effect` | - | yes | movement screen kicks |
| fx_player | `screen_scanning*`, `quick_scan`, `stealth_mode`, `camera_mask`, `blood_onscreen`, `water_onscreen`, `reflex_buster`, `charged_jump`, `skif_buff`, `splinter_buff`, `cloud_day/night`, `breath_cold` | `stealth_mode` path `p_stealth_mode.effect` = vignette + exposure | mostly yes | misc. |
| FX_Glitches | `hacking_glitch_low/medium/heavy`, `hacking_interference_shot(_heavy)`, `reboot_glitch`, `burnout_glitch`, `personal_link_glitch`, `disabling_connectivity_glitch(_red)`, `rezoagwe_connection_glitch` | `p_hacking_glitch_*` = screen_glitch.mt + HUD glitch + sound; `p_reboot_glitch` = screen glitch + CA | yes | netrunner-hack glitches |
| FX_Glitches | `time_skip_glitch(_long)`, `fast_travel_glitch(_long)`, `afterimage_glitch`, `digital_sickness`, `dying`, `blackout`, `blackout_organic`, `soulkiller`, `johnny_took_control`, `johnny_gave_back_control` | - | yes | **afterimage** and **time skip** are the obvious Sandevistan candidates - look unknown |
| FX_Glitches | `cyberspace_teleport`, `warp_into_cyberspace`, `dash` | an ep1 effect with DataMosh + pixel-sort carries the sound `vfx_fullscreen_cyberspace_teleport` (most likely this one); `dash` = dash particle + motion blur | yes | datamosh / pixel-sort burst; dash smear |
| fx_status_effects | `status_drunk_level_1/2/3`, `status_drunk_cs_short`, `status_drugged_low/medium/heavy`, `status_dizziness(_light)`, `status_tired`, `status_pain(_long)`, `status_stunned`, `status_blinded`, `status_electrocuted`, `status_poisoned`, `status_burning`, `status_bleeding`, `status_emp_cyberware_disabled`, `status_knockdowned`, `status_doused_with_acid` | drunk = CA + motion blur + `p_drunk_effect_level_0x.particle` (double vision); `status_tired` reads input `alpha` | yes | intoxication / pain / blind / EMP screens |
| fx_cyberware | `berserk`, `perk_overclock`, `time_bank`, `optical_camo`, `memory_boost`, `perk_edgerunner(_player)`, `perk_rip_and_tear`, `cool_perk_focused_state_fullscreen`, `noctovision_mode`, `blood_pump`, `second_heart`, `focus_mode`, ... | berserk = zoom.mt warp + motion blur + grade + exposure; overclock = radial blur + glitch + vignette + grade + exposure; time bank = screen glitch; rip and tear = FOV + bloom; camo / memory = ColorGradeV2 + CA | yes | cyberware activations |
| fx_damage | `fx_health_low` (input **`health_state`**), `fx_damage_*`, `fx_damage_*_nano` | low health = red pattern vignette particle + exposure + CA + HUD | yes | damage direction / low health |
| QuestCustomEffects(_ep1) | `q116_rift_around_camera`, `q116_cover_rift`, `q101_johnny_sickness_*`, `q301_holocall_blackwall`, `q305_cerberus_*` (glitch weak / medium / heavy, fullscreen buildup 01-03, killroom), `q305_blackwall_emp`, `ar_game_screen_fx`, `cybermask` | Cerberus = screen glitch + CA | yes | quest screens; the rift is a heavy warp |
| EffectSpawner_ep1 | `blackwall_screen`, `blackwall_use_force`, `somi_hacking_onscreen_v2`, `RelicTree_Meleeware_PowerUp` | use_force = blackwall_onscreen.mt (spherical distortion, scene blur) | yes | Blackwall |

Added by mods (same list): Raito Labs `blawa_*` / `uberclock` / `brsrk` / `stealth` / `anestesia` / `quantum` /
`augmented` (paths in `r6\scripts\RaitoLabs\raitoScripts\raito_labs.reds`), Restricted Hardware `bcw_*` (own effects:
ColorGradeV2 + Bloom grades, zoom.mt pulses), Local Fixes `lf_sfx_*`, PreemNightVision, CyberGhost `phantomProtocolTravelFX250_*`.

### Vanilla files opened offline (known paths - candidates to copy)

| Path | Tracks / shaders | Fit |
|---|---|---|
| `base\fx\player\cyberware\berserk\p_berserk.effect` | particles (zoom.mt + reflex_buster.mt), motion blur, colour grade, exposure | **pull toward the centre** |
| `base\fx\gameplay\perks\overclock\perk_overclock.effect` | particles (radial_blur.mt, screen_glitch.mt), vignette, colour grade, exposure | **radial blur + glitch** |
| `base\fx\camera\braindance_sound_vision_mode\p_braindance_sound_vision_mode.effect` | particles (zoom.mt + reflex_buster.mt), looping | zoom-warp alone |
| `base\fx\camera\cyberware\p_optical_camo_activate.effect` | ColorGradeV2 + CA | **colour + lens** |
| `base\fx\camera\cyberware\p_memory_replinishment_activate.effect` | ColorGradeV2 + CA | same, one-shot |
| `base\fx\quest\q201\anesthesia\anesthesia_light.effect` / `_medium` | ColorGrade with the game's synelight LUTs | LUT blend (Point I blur uses it) |
| `base\fx\player\p_stealth_mode\p_stealth_mode.effect` | vignette + exposure | vignette / fade |
| `base\fx\player\cyberware\time_bank\p_time_bank.effect` | particles (screen_glitch.mt, screen_fast_travel_glitch.mt) | glitch |
| `base\fx\player\p_hacking_glitch\p_hacking_glitch_low/heavy.effect` | screen_glitch.mt + HUD glitch + sound | glitch |
| `base\fx\player\p_reboot_glitch\p_reboot_glitch.effect` | screen_glitch.mt + CA + sound | glitch |
| `base\fx\player\p_braindance_entering\p_braindance_entering.effect` | postprocess particle + CA + exposure + sound | transition |
| `base\fx\camera\inventory_screen\camera_inventory_screen_switch_glitch.effect` | screen glitch | short glitch |
| `base\fx\characters\main_npc\johnny_silverhand\johnny_teleport_start.effect` | glitch billboard | needs Johnny's body (no use on V) |
| `ep1\fx\blackwall\particle_systems\blackwall_onscreen_subtle_fullscreen.effect` | blackwall_onscreen.mt (spherical distortion, blur, moire) | **fisheye + dark craft** |
| `ep1\fx\quest\q301\border\q301_blackwall_onscreen_analog_sick*.effect` | blackwall_onscreen.mt (+ code-text pattern) | deep-depth sickness |
| `ep1\fx\quest\q301\border\trailer2023\q301_blackwall_onscreen_lab_callingkrausser_trailer2023.effect` / `extreme_short_trailer2023.effect` | blackwall_onscreen.mt + zoom.mt + screen_glitch.mt | **strongest combined warp** |
| `ep1\fx\quest\q303\voodoo_boys\blackwall\onscreen\q303_blackwall_onscreen_flash_recurrent(_slomo).effect` | blackwall_onscreen.mt | recurring flash; a "slomo" variant exists |
| `ep1\fx\quest\q305\blackwall_fullscreen_storngest.effect`, `q305\cerberus\q305_cerberus_fullscreen_weak/strong.effect` | screen_glitch.mt + CA (+ sound) | glitch ladder weak to strong |
| `ep1\fx\quest\q306\other\blackwall_force\blackwall_use_force.effect` | blackwall_onscreen.mt | Blackwall force |
| `ep1\fx\quest\q302\blackwall_corruption\q302_corruption.effect` | mesh particles (lightning) | world mesh - not a screen effect |
| `base\fx\camera\cyberghost\p_fish_eye_strong.effect` (CyberGhost's own) | CA track only (offset + exponent curves) | **proof that a CA-only effect makes a fisheye** |

Not found by path offline: the effects behind `fish_eye`, `afterimage_glitch`, `time_skip_glitch`, `perk_rip_and_tear`
(FOV + bloom) and the DataMosh one - V's entity keeps only hashes. They still start by name; for a copy, WolvenKit can
find their paths.

## Recommended route per wanted effect

| Wanted | Recommended | Fallback / cheap now |
|---|---|---|
| **Pull into the centre at extreme speed** (the player, 2026-12-10) | Route 1, one effect on `sp_depth`: Berserk's zoom.mt warp (particle `alpha`) + Overclock's radial blur (particle `alpha`) + an FOV track + vignette closing + CA. All rise with depth; eased in script | Route 3 (FOV narrowed with depth) + vanilla `braindance_sound_vision_mode` or `berserk` on / off; vanilla `zoom` driven with our `zoomLevel` (test T3) |
| Fisheye / barrel | Route 1: CA exponent bound (negative = barrel, CyberGhost / PreemBodycam precedent) or Blackwall's `SphericalDistortionPower` particle | vanilla `fish_eye` on / off |
| Spiral / swirl | Route 1 + WolvenKit: a screen particle with `simple_refraction_mask.mt` and **our own swirl normal-map texture**, rotating (particle rotation rate), strength = `alpha` | Approximation with the game's `fx_circular_distortion_02_noise_n.xbm`; a true procedural swirl only by route 7 |
| Fade to / from black or a colour | Route 1: exposure `scale` (black), vignette `color` + radius (colour) | Route 4: a full-screen ink rectangle, opacity per tick (exact, cheapest); vanilla `eyes_closing*` / `eyes_opening*` for hard cuts |
| Colour (toxic green / violet, desaturate, contrast) | Route 1: ColorGrade `lutWeight` blending into a LUT (game LUTs now, our own LUT later via WolvenKit); ColorGradeV2 via the curve mode (see below) | Route 4 tint; Restricted Hardware shows ColorGradeV2 + Bloom grades work on V |
| Chromatic aberration | Route 1: CA `chromaticAberrationOffset` bound | vanilla `optical_camo` / `memory_boost` flashes |
| Vignette | Route 1: vignette radius / colour | vanilla `stealth_mode`; route 4 texture |
| Glitch / scanlines / datamosh | Route 1: DataMosh `intensity` + `pixelsortIntensity`; screen_glitch particle `alpha`; HUD glitch parameter | vanilla `hacking_glitch_low/medium/heavy`, `q305_cerberus_*`, `cyberspace_teleport` as bursts at Fluctuation Points; route 4 scanline texture |
| Ghosting / afterimage of the frame | Route 1: motion-blur `scale` + DataMosh; the drunk double-vision particle | vanilla `afterimage_glitch` (look unknown - test T1); Sandevistan Addons' ghosts on V's body (installed); true frame feedback only by route 7 |
| Time-ramped (deepens with Overdrive) | Route 1 blackboard, 10 Hz `SetValue` with easing in script (vanilla `health_state` precedent) | Route 2 staged: swap effects at thresholds (100 / 140 / 200) |

**Curve mode** (for parameters whose neutral value is not 0 - saturation, contrast, gain): bind with
`inputParameterIsPostMultiplier = false`; the input then picks the position on the parameter's curve (the Kiroshi zoom
reads `zoomLevel` this way). The curve must go from neutral at 0 to the target at 1 - authored in WolvenKit, or
written from script if Codeware's curve helpers allow it (PreemNightVision writes a curve point with
`CurveDataVector4.SetPointValue`). The proposal snippet uses only multiplier mode, on parameters neutral at 0.

## Proposed build (top route) - files in `proposal\`

- `proposal\sp_screen_fx.xl` - ArchiveXL copies of three vanilla effects to `sandevistan_protocol\fx\sp_pull / sp_grade /
  sp_glitch.effect` (Berserk, optical camo, Overclock). The `copy` syntax is unproven (see the file's header).
- `proposal\SPScreenFx.reds` - `SPScreenFxLoader` (Codeware ScriptableService: on Resource/Load of our copies, adds
  `sp_depth` to `inputParameterNames` and binds FOV / CA / vignette / exposure / motion blur / DataMosh / LUT weight /
  particle alpha as multipliers) and `SPScreenFx` (registers the names on V like `SprintFx.reds`; `Drive(player, depth)`
  eases and feeds the kept blackboard, starts at > 0.01, releases the loops at 0; `Fov()` = route-3 fallback).
  **Compiled offline** against the game's scripts + Codeware (2026-12-10 00:03, `scc.exe` from `dev_tools\redscheck`,
  scratch cache; a broken control file failed as it should). Never run in the game.

Wiring it into the mod later: `SPSystem`'s tick calls `Drive(player, depth)`; `Register` after each load (as
`SPPointOne.Register` does). Guard with `@if(ModuleExists("Codeware"))` like the rest of the mod.

## In-game tests still needed

CET console lines (game running; each line alone). Effects are started by name on V; nothing is installed.

| # | Question | Exact test | Read |
|---|---|---|---|
| T1 | What do the candidate vanilla names look like? | `GameObjectEffectHelper.StartEffectEvent(GetPlayer(), CName.new("afterimage_glitch"))` then `GameObjectEffectHelper.StopEffectEvent(GetPlayer(), CName.new("afterimage_glitch"))`. Repeat with: `fish_eye`, `time_skip_glitch`, `cyberspace_teleport`, `warp_into_cyberspace`, `digital_sickness`, `braindance_sound_vision_mode`, `berserk`, `perk_overclock`, `perk_rip_and_tear`, `q116_rift_around_camera`, `blawa_subtle`, `blawa_red`, `q305_cerberus_blackwall_glitch_low`, `status_drunk_level_3`, `reflex_buster`, `johnny_sickness_lvl3` | screenshots; which ones fit "dark craft" |
| T2 | Does a looping one fade out on release? | start `perk_overclock`, then `GameObjectEffectHelper.BreakEffectLoopEvent(GetPlayer(), CName.new("perk_overclock"))` | fades vs cuts |
| T3 | **Does our blackboard drive a vanilla effect live?** (core of route 1) | `bb = worldEffectBlackboard.new(); bb:SetValue("zoomLevel", 0.1); GameObjectEffectHelper.StartEffectEvent(GetPlayer(), CName.new("zoom"), false, bb)` then `bb:SetValue("zoomLevel", 1.0)` a few times with different values; end with `GameObjectEffectHelper.StopEffectEvent(GetPlayer(), CName.new("zoom"))` and `bb = nil` | the screen changes with each SetValue, without a restart. (Lua holds `bb` - our own object, not a game status effect; set it to nil after.) |
| T4 | Camera FOV fallback | `cam = GetPlayer():GetFPPCameraComponent(); f = cam:GetFOV(); print(f); cam:SetFOV(f * 0.8)` then `cam:SetFOV(f)`; `cam = nil` | the pull feel; whether ADS / Kiroshi zoom resets it |
| T5 | ArchiveXL `copy` | install only `sp_screen_fx.xl` (game closed), start, read `red4ext\plugins\ArchiveXL\ArchiveXL-*.log`, then `print(Game.GetResourceDepot():ResourceExists("sandevistan_protocol\\fx\\sp_pull.effect"))` | `true` and no error line |
| T6 | Script rewiring of our copy works | with T5 done and `SPScreenFx.reds` installed: drive depth 0 -> 1 -> 0 over 3 s from the probe strip | smooth rise and fall, no restart flicker; the Berserk / Overclock cyberware still look stock (proves the copy is separate) |
| T7 | Can the stock Sandevistan look be switched off? | Question first: during the probe's "world slow + V fast" (reason `sp_probe`, played 2026-12-09) - was the screen plain, without the stock green / colour shift? If plain, the stock look belongs to the `sandevistan` reason + camera curve; then a probe step that calls `SetCameraTimeDilationCurve(n"")` in the Overdrive enter wrap | stock look gone, our look alone |
| T8 | A screen effect on V under world slow | run T3 during the Sandevistan | the effect keeps real-time speed (or slows with the world) |
| T9 | Can script add a track the copied file lacks? | probe: in the Resource/Load callback `ArrayPush(fx.events, new effectTrackItemFOV())` with `FOV` bound, `timeDuration` = the effect's length | FOV follows depth; if not, add the FOV track in WolvenKit |

## Offline proof and how to redo it

- `tools\rdar_get.py <oo2ext dll> <out> <paths.txt> <archives...>` extracts named files from the game's archives (reads
  the index, seeks, decompresses with the game's own `bin\x64\oo2ext_7_win64.dll`; read-only). `tools\vanilla_paths_*.txt`
  are the lists used. `tools\rdar_scan.py` streams whole archives for effects matching a regex (found the `health_state`
  and `zoomLevel` bindings: basegame_1_engine, ~10 s). `tools\rdar.py` lists a mod archive's effects. `tools\cnames.py`
  prints a CR2W file's names table. Run with `python -I`.
- Engine track types: the game exe's class names (`effectTrackItem*`). Fields: Codeware `Codeware.Global.reds`.
- Script facts: `tools\redmod\scripts` (`player.script` health blackboard, `staminaTransitions.script` `alpha`,
  `zoomTransitions.script` `zoomLevel`, `timeDilationTransitions.script` camera curve).

## Sources (web)

- [RED Modding wiki - ArchiveXL resource linking](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators-theory/core-mods-explained/archivexl/archivexl-resource-linking) (link: key = shipped file, list = new paths; since 1.14)
- [RED Modding wiki - creating custom fx](https://wiki.redmodding.org/cyberpunk-2077-modding/modding-guides/everything-else/effects-modding/creating-custom-fx)
- [ReshadeBridge source](https://github.com/SkyrimLL/Cyberpunk2077) (8 natives, technique toggles only) / [Nexus 31007](https://www.nexusmods.com/cyberpunk2077/mods/31007)

## Summary for the player

You can have your own Sandevistan screen look, and its strength can follow Overdrive smoothly. The game already has
the parts: a zoom-warp and a radial blur that pull the picture into the centre, a fisheye bend, colour fringes, edge
darkening, fade to black, colour shifts, datamosh and glitch. The game also lets a script turn those up and down
while they run - it does this itself for the low-health screen. Our plan: copy three of the game's screen effects
under our own names, have the mod tie their strength to one number (your depth), and feed that number ten times a
second. No shader programming. A true spinning spiral needs one custom texture made in WolvenKit; a perfect
mathematical swirl would need a native plugin, which is much bigger work. The code is written and compiles, but
nothing has been tried in the game - the tests above (start with T1 and T3) decide it.

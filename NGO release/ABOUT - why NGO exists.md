# NGO - Next Generation Overhaul: why it exists

*Draft for the Nexus page, in the author's voice. Edit freely.*

---

## Why I made this

I have spent hundreds of hours in Night City. I know the streets, the gigs and the quests by heart, and at some point
the game stopped surprising me. Fights played out the same way, enemies walked into my crosshair one by one, and my
Sandevistan was a button with a cooldown.

I wanted something new and fresh, with a lot of content - at least in the game's mechanics. I can't rewrite the quests,
but I can change what happens between them: how enemies think, how a fight unfolds, how V's chrome feels in her hands.
If the story can't be new, every fight can be.

NGO is the result. It is not one big change but a growing set of modules. Each one adds something the game did not
have, built to feel like it was always there.

## The philosophy

- **Native-like, quality first.** Everything should look and play as if CD PROJEKT RED shipped it. NGO uses the game's own
  systems, animations, effects and screens, not overlays bolted on top. When the Sandevistan runs, it is the game's own
  Sandevistan state, so every other mod that reads it keeps working.
- **Enemies with a purpose.** The goal is enemies that are challenging, aware and true to the lore - fighters who
  decide like a good player would: move fast, use cover and each other, punish your mistakes. Nobody should stand in
  the open waiting for a headshot.
- **Harder, but fair.** Challenge comes from smarter decisions, not from bullet sponges. Where stacked mods made enemies
  soak 30 hits, NGO brought that down; where enemies "dodged" bullets without moving, NGO made them actually move.
- **Depth you can learn.** New systems have rules you can read, master and exploit - not random numbers.
- **You stay in control.** Every module has its own switch, and every number that matters has a slider.
- **Built on the best, not against it.** NGO is made to work with the big enemy AI mods - Enemies of Night City,
  Combat Revolution and Much Better AI. It repairs what broke in them on game 2.5, stops them overwriting each other, and
  adds the squad-level thinking none of them has.

## What NGO adds

**Enemy Tactics** - squads that think together:
- They push your corner together when you camp it, led by officers, often opening with a grenade, sometimes through a
  second door - and they avoid the doorway where two of them just died.
- They rush you when you reload, heal or hack; go all in when you are badly hurt; fall back when they are nearly wiped.
- Each faction has its own temperament: Maelstrom and the Animals come hot, Arasaka and Militech hold and grind,
  the Voodoo Boys stay careful.
- In the open they fight like players: hit and run from cover, feints, flashes before a peek, dashes, sprinting off open
  ground while you aim at them.
- Up close, duels: Oda-style footwork, dodges timed to your shots, brawlers rushing you.
- Chase you when you run: chromed enemies follow a fleeing V, Sandevistan users blinking after her with visible trails.

**Boss Fights** - bosses that fight like bosses: Oda first, who uses his abilities far more often and lasts longer.
Ordinary soldiers promoted to boss rank stay tough without becoming bullet sponges.

**Enemy Arsenal** - enemies carry the guns that weapon mods add, not only the vanilla ones.

**Weapon Balance** - modded guns brought back in line with the guns they are built on, so stacked mods don't
quietly make them weak.

**Sprint FX** - your sprint and burst felt on screen: speed streaks, camera shake, effects that grow with the stride.

**NGO - Sandevistan** - see below.

## NGO - Sandevistan

The Sandevistan is the heart of the Cyberpunk fantasy, and in the base game it is a timer. NGO turns it into a deep,
dark craft you learn:

- **No cooldown - Overdrive is the limit.** The longer and deeper you run it, the more you pay: come-downs,
  Phase on your body (tremors, coughing fits, glitches), Distortion in your perception.
- **Fluctuation Points** - thresholds where the implant fights back. Learn to let go past them, or be thrown out.
- **A 20-perk tree with its own points.** Insight is earned only by going deeper, never from your normal perks.
  Three branches: movement, depth and the body, and guns.
- **Longer dashes, a Technique key and edge techniques** that stay hidden until you have seen how deep it goes.
- Every move of V is dressed: trails, afterimages, an eased camera. No bare teleports.

## What comes next: NGO - Lifepaths

The lifepath you pick at the start fades after the prologue. NGO - Lifepaths (planned, not built yet) gives each
lifepath its own perk tree, earned in its own way, so a Corpo plays differently from a Nomad or a Street Kid long
after the intro. Corpo comes first.

NGO will keep growing like this: one module at a time, each one new mechanics that feel native.

## About System Reaper HUD

I built the System Reaper HUD for myself. Once I could put more on the screen - enemy sight cones on the minimap,
a boss bar, the Sandevistan meters, a cleaner bodycam look - I didn't want to play without it. So it is here as an
optional module for anyone who wants the same.

## Built on others' work

NGO stands on the shoulders of other modders: Much Better AI (0nlyQ), Enemies of Night City (viperc48), Combat
Revolution (ABCdb111), Immersive Shooting AI, Cyber Enemies, and the frameworks that make all of it possible -
redscript, RED4ext, Cyber Engine Tweaks, Codeware, TweakXL, ArchiveXL, Mod Settings, Input Loader. Full credits are on
the files.

## How NGO was balanced, how I see it, and how it is meant to be played - for hardcore lovers only

### Where it all started

The core of NGO was one idea: really smart enemies. I tried the AI mods one by one, and each of them was great at
something. Combat Revolution made enemies aggressive. Enemies of Night City made them effective, with real chrome and
real tactics. Much Better AI gave them game sense: footwork, flanks, squad roles, a proper stealth game.

But I felt the combination would be even better than any one of them. So I made them work together - and on game 2.5
that meant repairing half of them first. Then, playing that combination, I found what was still missing: **enemies
should feel like real people.** Real people don't wait their turn to be shot. They push when you reload, they flank
while a friend keeps your head down, they hesitate when their officer drops, they avoid the doorway where two of their
friends just died, and they come after you when you run. That missing layer is Enemy Tactics, and everything else in
NGO grew around it.

### How I see it

- **Lethal both ways.** I play on Very Hard with HARDCORE22 v2: enemies hit as hard as you do, and a shotgun blast at
  full health can end you. Your guns hit back just as hard: damage x2 (Damage Scaling), headshots x3. Fights are over
  in seconds. Position, timing and the first clean shot decide them - not who has more health.
- **People, not health bars.** Ordinary enemies have flat health (HARDCORE22: 100 / 120 / 950 by tier), so a soldier
  dies like a soldier. A grunt promoted to boss rank by some mod gets 450 health and no per-hit cap, never 30 hits.
  Real bosses are the exception: long, hard fights (Enemies of NC caps damage per hit at 5 % for bosses and MaxTac,
  Oda has 1.5x health and uses his kit far more often).
- **They see you.** Wide side vision by day (225° to 30 m, 135° to 100 m), narrower at night. Detection speeds of
  800 relaxed / 1300 alerted / 1800 in combat. They remember where you were for 30 s after losing you.
- **They move like players.** Strafing every 3 s, again 0.2 s after a hit, a dodge 0.1 s after your crosshair lands
  on them. Their dodges move them for real. The "bullet missed although I aimed at his head" trick is only for
  Kerenzikov owners and running Sandevistans - half the time, at most once every 1.5 s.
- **They fight as a squad.** Much Better AI's fireteams flank (x1.5), suppress, protect and throw grenades. Enemy
  Tactics adds the rest: hold one spot for 6 s and 3-4 of them push you together, often behind a flash; reload, heal or
  hack within 30 m of them and they rush you; drop to 25 % health and they commit. At most 40 % of a squad is on a
  special order at any moment, so the others keep shooting.
- **Chrome matters.** Officers and elites carry Sandevistans (1.5x-3x speed), Kerenzikovs, Berserk, optical camo,
  radar, drones. The Voodoo Boys, Arasaka, MaxTac and NUSA resist your quickhacks the most. A chromed
  elite will duel you up close, and blink after you when you run.
- **The street remembers.** Cyberbane rivals and apex squads, They Will Remember, reinforcements, Law Enforcement
  Overhaul and MaxTac keep the city's answer growing.

### How it is meant to be played

- **Never camp.** Six seconds in one spot is an invitation.
- **Never reload, heal or hack in their sight.** They wait for exactly that.
- **Kill the officer first.** A squad that loses its officer is shaken and slower for half a minute.
- **Move, and use your chrome.** A dodge or slide throws off smart rounds. Your Sandevistan is your edge, but going
  deep costs you.
- **Learn the factions.** Maelstrom comes at you; Arasaka holds and grinds; the Voodoo Boys wait for you to make a
  mistake.
- **Expect to die, learn, and win.** Every fight is a puzzle with a time limit.

If you want a power fantasy, NGO is not for you - or turn modules down until it is. Every one of them has a switch
and sliders.

### My own setup

Very Hard, about 290 mods. My full mod list and every settings file I play with are published as a reference
(`author setup\MOD LIST.md` and `author setup\configs\`), so you can see exactly what NGO was balanced against.

## The state of things

NGO is in active development. Many parts are played and working; some are new and still being tuned. Its defaults
are hard - they come from my own playthrough with a large mod list. Every module can be switched off or tuned
down in the settings.

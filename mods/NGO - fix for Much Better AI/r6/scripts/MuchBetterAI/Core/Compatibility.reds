module MuchBetterAI.Core

// LOCAL FIX (2026-11-30), part of "Local Fixes - Game 2.5 compatibility": this file replaces Much Better AI 3.2's
// r6\scripts\MuchBetterAI\Core\Compatibility.reds (original in Documents\CP2077_mod_backups). One change:
// MBAI_ISAIInstalled() answers false although Immersive Shooting AI is installed.
//
// Why: with Immersive Shooting AI present, Much Better AI switches off everything that needs its own line-of-fire
// test (Core\ShotOpportunity.reds:39) - flanks (Fireteam\NativePlays.reds:703), suppressors
// (Fireteam\Suppressor.reds:133), protector moves (Fireteam\ProtectorPositions.reds:48), and with them the flash
// thrown ahead of a flanker and the smoke for an advancing ally. Its menu still shows them as on.
// What else the answer decides: Much Better AI's own accuracy and firing cadence (Marksmanship\HitModel.reds,
// Cadence.reds). Those run only with its "Marksmanship" setting on, which is OFF in this setup - so Immersive
// Shooting AI keeps deciding who hits. KEEP MBAI'S MARKSMANSHIP OFF while this file is in: with it on, both mods
// would decide accuracy. MBAIBridge\bridge_report.txt warns when that happens.
// To undo: delete this file from the package and let Vortex put Much Better AI's own file back.

public static func MBAI_ISAIInstalled() -> Bool {
  return false;
}

@if(ModuleExists("GangBattlePower"))
public static func MBAI_CombatEvolvedInstalled() -> Bool {
  return true;
}

@if(!ModuleExists("GangBattlePower"))
public static func MBAI_CombatEvolvedInstalled() -> Bool {
  return false;
}

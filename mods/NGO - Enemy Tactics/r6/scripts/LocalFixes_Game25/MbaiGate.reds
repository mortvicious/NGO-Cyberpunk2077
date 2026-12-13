// MBAI bridge: does Much Better AI still step aside for Immersive Shooting AI? (2026-11-30)
// Part of "Local Fixes - Game 2.5 compatibility". Read by MBAIBridge\init.lua for its report, through
// LFMBAIBridge.FlanksUnblocked() in MbaiBridge.reds. See r6\scripts\MuchBetterAI\Core\Compatibility.reds in this
// package for the patch itself. Without Much Better AI installed this compiles to "it steps aside".

@if(ModuleExists("MuchBetterAI.Core"))
import MuchBetterAI.Core.*

@if(ModuleExists("MuchBetterAI.Core"))
public static func LFMbaiStepsAsideForIsai() -> Bool {
    return MBAI_ISAIInstalled();
}

@if(!ModuleExists("MuchBetterAI.Core"))
public static func LFMbaiStepsAsideForIsai() -> Bool {
    return true;
}

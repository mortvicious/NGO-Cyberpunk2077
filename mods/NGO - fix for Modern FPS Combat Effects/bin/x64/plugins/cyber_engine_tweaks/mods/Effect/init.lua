-- Modern FPS Combat Effects - init.lua
-- LOCAL FIX for game 2.5: after the original module, run HurtFeedbackFix.lua in the same onInit, so the
-- fix always runs after the mod's records exist (CET's callback order between mods is not reliable).
-- Original (3 lines: dofile of "Immersive Effect.lua") backed up in Documents\CP2077_mod_backups.

registerForEvent("onInit", function()

	dofile("modules/Immersive Effect.lua")

	local applyFix = dofile("modules/HurtFeedbackFix.lua")
	applyFix()

end)

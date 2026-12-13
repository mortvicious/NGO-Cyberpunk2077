-- (Local Fixes - Game 2.5 compatibility) A copy of Give 'Em Guns' own loader with one change: the step that
-- writes to TweakDB is called outside pcall. See the comment at Pools.initialize() below. Nothing else differs.
-- Needs a Vortex rule: "Local Fixes - Game 2.5 compatibility" loads AFTER "Give Em Guns".
-- Remake this file from the mod's own after a Give 'Em Guns update (dev_tools\make_giveemguns_fix.py).

-- # Give 'Em Guns!
--
-- Mod initializer.
--
-- This code is provided **AS IS**. Feel free to use it—no attribution necessary.
--
-- Charred Dusk

local cal = require("Utils/CallAndLog")
local Dog = require("Utils/DumbLog")
local Menu = require("Configuration/Menu")
local MenuMgr = require("Utils/MenuConfigurator")
local Pools = require("PoolController")
local Red = require("RedConnector")
local Settings = require("Configuration/Settings")

local geg = {
    mod_name = "Give Em Guns",
    settings_file = "Configuration/Settings.json",
    initialized = false,
}

registerForEvent('onInit', function ()
    Dog.name = geg.mod_name
    Settings.mod_name = geg.mod_name
    Settings.settings_file = geg.settings_file
    cal(function () Settings.load() end)
    -- (Local Fixes, 2026-12-03) NOT inside cal(): cal is a pcall, and CET 1.38.1 drops every TweakDB write made
    -- inside a pcall without an error (CET issue #1081). Pools.initialize() is the one step here that writes -
    -- it clones each modded weapon into a version an enemy may carry (PoolController.de_iconify_weapon) - so
    -- inside the pcall it logged "Failed to clone ..." for every weapon and the mod handed out nothing. Called
    -- straight, the clones are made. Everything else is left exactly as Charred Dusk wrote it.
    Pools.initialize()
    cal(function () Menu.check_if_empty() end)
    cal(function () MenuMgr.configure() end)
    cal(function () Menu.update_elements() end)

    ObserveBefore("GiveEmGuns.SettingsSystem", "OnAttach", function (self)
        cal(function () Red.update_settings() end)
    end)

    Override("GiveEmGuns.ModdedWeaponHelper", "GetModdedWeaponsForEquipmentRecord;TweakDBID", function (equipmentRecordID)
        local entries = {}
        if Pools.pools[equipmentRecordID.value] == nil then
            return entries
        end
        for weapon, multiplier in pairs(Pools.pools[equipmentRecordID.value]) do
            table.insert(entries, GiveEmGuns_ModdedWeaponEntry.Create(TDBID.Create(weapon), multiplier))
        end
        return entries
    end)

    Override("GiveEmGuns.ModdedWeaponHelper", "GetModdedWeaponsForDistrictRecord;TweakDBID", function (districtRecordID)
        local entries = {}
        if Pools.district_pools[districtRecordID.value] == nil then
            return entries
        end
        for weapon, multiplier in pairs(Pools.district_pools[districtRecordID.value]) do
            table.insert(entries, GiveEmGuns_ModdedWeaponEntry.Create(TDBID.Create(weapon), multiplier))
        end
        return entries
    end)

    geg.initialized = true
    Dog.info("Initialized!")
    Settings.save()
end)
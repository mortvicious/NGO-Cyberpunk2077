-- HurtFeedbackFix.lua - companion fix for "Modern FPS Combat Effects - Immersive hurt feedback"
-- (CET mod folder "Effect"). Loaded by the patched Effect\init.lua right after "Immersive Effect.lua".
--
-- Found on game 2.5 (3.0.88):
--   * light melee feedback never applied: the mod targets NPCAttacks.ComboAttack*, which no longer
--     exist; 2.5 enemy light attacks are NPCAttacks.QuickAttack / QuickMelee / ...;
--   * bullet feedback applied but was nearly invisible (camera shake 0.15, knockback 0.05).
--
-- Tune feel here. cameraShake = screen shake strength, impulse = how far the hit pushes the view/body.
-- Values are absolute (re-applying is safe). Remove a line to keep the original mod's value.
local STRENGTH = {
    --                         original values in comments
    SmallCaliberStun   = { cameraShake = 0.45, impulse = 0.10 },  -- 0.15 / 0.05  pistols, SMGs, rifles
    MediumCaliberStun  = { cameraShake = 0.60, impulse = 0.15 },  -- 0.20 / 0.08  explosive rounds
    StrongCaliberStun  = { cameraShake = 0.90, impulse = 0.20 },  -- 0.60 / 0.15
    HMGStun            = { cameraShake = 1.00, impulse = 0.50 },  -- 0.80 / 0.50  boss / mech guns
    SmallMeleeStun     = { cameraShake = 0.60, impulse = 0.25 },  -- 0.30 / 0.20  light melee
    -- heavy melee, explosions, grenades, snipers keep the original mod's values
}

-- 2.5 enemy light-melee attacks that should carry the light-melee hurt effect
local LIGHT_MELEE_ATTACKS = {
    "NPCAttacks.QuickAttack",
    "NPCAttacks.QuickMelee",
    "NPCAttacks.QuickAttackStagger",
    "NPCAttacks.QuickAttackBleeding",
    "NPCAttacks.QuickMeleeWithKnockdown",
    "NPCAttacks.NPCMeleeAttack",
    "NPCAttacks.SasquatchLightAttackFists",
}

local T = "[HurtFeedbackFix] "

-- No pcall around TweakDB writes on purpose: CET 1.38.1 breaks writes inside pcall (issue #1081).
local function appendOnce(listFlat, recordName)
    local list = TweakDB:GetFlat(listFlat)
    if list == nil then return "missing" end
    local want = tostring(TweakDBID.new(recordName))
    for _, v in ipairs(list) do
        if tostring(v) == want then return "present" end
    end
    table.insert(list, recordName)
    return TweakDB:SetFlat(listFlat, list) and "added" or "failed"
end

local applied = false

local function apply()
    applied = true
    if TweakDB:GetRecord("SmallMeleeStun") == nil then
        print(T .. "original 'Effect' mod not loaded - nothing to fix")
        return
    end

    local added, present, missing, failed = 0, 0, 0, 0
    for _, atk in ipairs(LIGHT_MELEE_ATTACKS) do
        local r = appendOnce(atk .. ".statusEffects", "SmallMeleeStun")
        if r == "added" then added = added + 1
        elseif r == "present" then present = present + 1
        elseif r == "failed" then failed = failed + 1
        else missing = missing + 1 end
    end

    local tuned, writeFails = 0, 0
    for effect, v in pairs(STRENGTH) do
        local pd = effect .. "StatusEffectplayerData"
        if TweakDB:GetRecord(pd) ~= nil then
            if v.cameraShake and not TweakDB:SetFlat(pd .. ".cameraShakeStrength", v.cameraShake) then writeFails = writeFails + 1 end
            if v.impulse and not TweakDB:SetFlat(pd .. ".impulseDistance", v.impulse) then writeFails = writeFails + 1 end
            tuned = tuned + 1
        end
    end

    print(string.format("%slight melee: %d added, %d already had it, %d missing, %d write-failed | strength tuned for %d effects, %d write-failed (bullet shake now %s)",
        T, added, present, missing, failed, tuned, writeFails, tostring(TweakDB:GetFlat("SmallCaliberStunStatusEffectplayerData.cameraShakeStrength"))))
end

return apply

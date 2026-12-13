-- Offline test for the Enemies of NC loader (Enemies of NC\init.lua of the package): Cyber Enemies' abilities
-- across CET's "Reload all mods". No game needed. The loader is run the way CET runs it (file, then onInit)
-- against a small stand-in TweakDB and stand-in EONC modules that rewrite ability lists as the real Base.lua does.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_enc_loader.lua   -> PASS/FAIL lines, exits 1 on a failure
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local LOADER = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\Enemies of NC\init.lua]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; print("PASS  " .. name)
    else failures = failures + 1; print("FAIL  " .. name .. (detail and ("  -- " .. detail) or "")) end
end

-- stand-in EONC modules: what the real ones do to the lists this test looks at
os.execute('mkdir modules >nul 2>nul')
local function module(name, body) local f = assert(io.open("modules/" .. name, "w")); f:write(body); f:close() end
module("Native Settings.lua", "EnableMod = true\n")
module("Base.lua", [[
TweakDB:SetFlat("Character.tyger_inline4.abilityGroups", {"T3FastMeleeAbilityGrp", "KerezAbilityGrp"})
TweakDB:SetFlat("Character.maelstrom_inline6.abilityGroups", {"T2TechieAbilityGrp"})
TweakDB:SetFlat("Character.q003_royce_boss.abilities", {"Ability.HasChargeJump", "Ability.CanSprint"})
TweakDB:SetFlat("T2TechieAbilityGrp.abilities", {"Ability.CanUseGrenades", "Ability.CanUseIncendiaryGrenades"})
function addToList(list, addition)
    templist = TweakDB:GetFlat(list)
    table.insert(templist, addition)
    TweakDB:SetFlat(list, templist)
end
addToList("Items.Base_Nova_inline9.statModifiers", "x")
]])
for _, n in ipairs({ "EnemyVariety.lua", "BreachProtocol.lua", "reloadable_config.lua", "Detection.lua", "StatusEffects.lua", "SmartWeapon.lua", "TimeDilation.lua" }) do
    module(n, "")
end

-- stand-in for CET
local flats, records = {}, { ["Condition.NotCloaked"] = true, ["AIQuickHackStatusEffect.BaseBuffQuickhack"] = true }
local idMeta = { __tostring = function(t) return "ToTweakDBID{ " .. t.value .. " }" end }
TweakDBID = { new = function(name) return setmetatable({ value = name }, idMeta) end }
local function toIds(list)   -- the game stores ids; strings and ids may be mixed in what a mod writes
    local o = {}
    for i, v in ipairs(list) do o[i] = type(v) == "string" and TweakDBID.new(v) or TweakDBID.new(v.value) end
    return o
end
TweakDB = {
    GetRecord = function(_, name) return records[type(name) == "table" and name.value or name] and {} or nil end,
    GetFlat = function(_, name) local v = flats[name]; if type(v) == "table" then return toIds(v) end return v end,
    SetFlat = function(_, name, value) flats[name] = type(value) == "table" and toIds(value) or value; return true end,
    CloneRecord = function(_, name, base) if not records[base] or records[name] then return false end records[name] = true; return true end,
}
loadstring = loadstring or load
GetMod = function() return nil end
local events, printed = {}, {}
registerForEvent = function(n, f) events[n] = f end
local realPrint = print
print = function(s) printed[#printed + 1] = tostring(s) end
local function names(flat) local o = {} for i, r in ipairs(flats[flat] or {}) do o[i] = r.value end return o end
local function count(list, x) local c = 0 for _, v in ipairs(list) do if v == x then c = c + 1 end end return c end
local function anyLine(pat) for _, l in ipairs(printed) do if l:find(pat, 1, true) then return true end end return false end
local luaDofile = dofile   -- the loader replaces the global dofile with its own (for EONC's modules)
local function startLoader() events = {}; luaDofile(LOADER); events.onInit() end

-- 1. the game starts: EONC runs, nothing to keep
startLoader()
print = realPrint
print("--- 1. game start ---")
check("EONC's lists written as it wants them", table.concat(names("Character.tyger_inline4.abilityGroups"), ",") == "T3FastMeleeAbilityGrp,KerezAbilityGrp")
check("says it is a game start and that a reload will keep Cyber Enemies", anyLine("game start: Cyber Enemies adds its abilities when a save loads"))
check("the 2.5 fix still works (a missing list is skipped, not a crash)", anyLine("skipped 1 missing lists"))

-- 2. a save loads: Cyber Enemies appends (TweakLoader.reds), and some other mod adds an ability of its own
local function append(flat, name) local l = flats[flat]; l[#l + 1] = TweakDBID.new(name) end
append("Character.tyger_inline4.abilityGroups", "CEMedusaAbilityGroup")
append("Character.tyger_inline4.abilityGroups", "CE_HasFlashStepAbilityGroup")
append("Character.maelstrom_inline6.abilityGroups", "CE_HasAegisAbilityGroup")
append("Character.q003_royce_boss.abilities", "Ability.CE_BossHPScaling")
append("Character.q003_royce_boss.abilities", "Ability.CanUseOpticalCamo")
append("Character.q003_royce_boss.abilities", "Ability.SomeOtherModsAbility")

-- 3. "Reload all mods": EONC rewrites the lists
printed = {}
print = function(s) printed[#printed + 1] = tostring(s) end
startLoader()
print = realPrint
print("--- 2. reload after a save was loaded ---")
local tyger, mael, royce = names("Character.tyger_inline4.abilityGroups"), names("Character.maelstrom_inline6.abilityGroups"), names("Character.q003_royce_boss.abilities")
check("Cyber Enemies' ability groups kept, behind EONC's own", table.concat(tyger, ",") == "T3FastMeleeAbilityGrp,KerezAbilityGrp,CEMedusaAbilityGroup,CE_HasFlashStepAbilityGroup",
    table.concat(tyger, ","))
check("on every list it had added to", table.concat(mael, ",") == "T2TechieAbilityGrp,CE_HasAegisAbilityGroup")
check("abilities on a boss kept too, also the game's own ones Cyber Enemies hands out", count(royce, "Ability.CE_BossHPScaling") == 1 and count(royce, "Ability.CanUseOpticalCamo") == 1)
check("what is not Cyber Enemies' is not kept (EONC decides)", count(royce, "Ability.SomeOtherModsAbility") == 0)
check("a list EONC writes with the same ability already in it gets no second copy", count(names("T2TechieAbilityGrp.abilities"), "Ability.CanUseIncendiaryGrenades") == 1)
check("report counts them", anyLine("reload: kept 5 Cyber Enemies entries on 3 ability lists"))

-- 4. a second reload: still once each
printed = {}
print = function(s) printed[#printed + 1] = tostring(s) end
startLoader()
print = realPrint
print("--- 3. a second reload ---")
check("still once each", count(names("Character.tyger_inline4.abilityGroups"), "CEMedusaAbilityGroup") == 1
    and #names("Character.tyger_inline4.abilityGroups") == 4 and #names("Character.q003_royce_boss.abilities") == 4)

print(string.format("\n%d passed, %d failed", passes, failures))
if failures > 0 then error("test failures: " .. failures) end

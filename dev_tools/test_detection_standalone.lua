local MOD = (os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]) .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\EONC_DetectionStandalone\init.lua]]
local fails = 0
local function check(n, c, d) print((c and "PASS  " or "FAIL  ") .. n .. (c and "" or ("  -- " .. tostring(d)))); if not c then fails = fails + 1 end end
local function fresh()
  return { ["Senses.Combat.detectionFactor"] = 400, ["Senses.Relaxed.detectionFactor"] = 400, ["Senses.Alerted.detectionFactor"] = 400,
    ["Senses.PeripheralClose.detectionMultiplier"] = 0.4, ["Senses.PeripheralMedium.detectionMultiplier"] = 0.4,
    ["Senses.PeripheralClose.angle"] = 200, ["Senses.PeripheralMedium.angle"] = 85,
    ["AIGeneralSettings.avoidCombatBuffer"] = 1.5, ["AIGeneralSettings.callingAlliesToCombatDelay"] = 2.5,
    ["ShootActions.DefaultSubActionShootWithWeapon.delay"] = 0.35, ["ShootActions.SimpleSubActionShootWithWeapon.delay"] = 0.0,
    ["LookatPreset.Corpo_Rifle_Arms_LootAt.transitionSpeed"] = 150, ["LookatPreset.Gang_HMG_Arms_LootAt.transitionSpeed"] = 500,
    ["Senses.DefaultDetectionCurve.maxDistance"] = 30, ["Senses.SniperRelaxed100m.curves"] = {}, ["Senses.SniperRelaxed100m.materialCurves"] = {}, ["Senses.SniperRelaxed100m.shapes"] = {} }
end
local flats, writes
TweakDB = { GetFlat = function(_, k) return flats[k] end, SetFlat = function(_, k, v) writes = writes + 1; flats[k] = v; return true end }
local ev = {}
registerForEvent = function(n, f) ev[n] = f end
local realPrint = print
-- 1. Enemies of NC loaded: nothing at all
flats, writes = fresh(), 0
GetMod = function(n) if n == "Enemies of NC" then return {} end return nil end
print = function() end
dofile(MOD); ev.onInit(); ev.onUpdate(10)
print = realPrint
check("with Enemies of NC: no write", writes == 0, writes)
-- 2. without: speeds, perception, floors
flats, writes = fresh(), 0
GetMod = function() return nil end
print = function() end
dofile(MOD); ev.onInit()
print = realPrint
check("speeds 800 / 1300 / 1800", flats["Senses.Relaxed.detectionFactor"] == 800 and flats["Senses.Alerted.detectionFactor"] == 1300 and flats["Senses.Combat.detectionFactor"] == 1800)
check("curve 60 m", flats["Senses.DefaultDetectionCurve.maxDistance"] == 60)
check("side rate 0.6", flats["Senses.PeripheralClose.detectionMultiplier"] == 0.6 and flats["Senses.PeripheralMedium.detectionMultiplier"] == 0.6)
check("squad join 0.8 / second call 1.3", flats["AIGeneralSettings.avoidCombatBuffer"] == 0.8 and flats["AIGeneralSettings.callingAlliesToCombatDelay"] == 1.3)
check("first round 0.1, a faster one kept (0.0)", flats["ShootActions.DefaultSubActionShootWithWeapon.delay"] == 0.1 and flats["ShootActions.SimpleSubActionShootWithWeapon.delay"] == 0.0)
check("arm 360, a faster one kept (500)", flats["LookatPreset.Corpo_Rifle_Arms_LootAt.transitionSpeed"] == 360 and flats["LookatPreset.Gang_HMG_Arms_LootAt.transitionSpeed"] == 500)
check("side angle floor 100, wider kept (200)", flats["Senses.PeripheralMedium.angle"] == 100 and flats["Senses.PeripheralClose.angle"] == 200)
-- Enemy Vision narrows again at night: back to the floor within 5 s
flats["Senses.PeripheralMedium.angle"] = 85
ev.onUpdate(2); local early = flats["Senses.PeripheralMedium.angle"]
ev.onUpdate(3.5)
check("floor re-applied after Enemy Vision's change (not before 5 s)", early == 85 and flats["Senses.PeripheralMedium.angle"] == 100, tostring(early) .. " -> " .. tostring(flats["Senses.PeripheralMedium.angle"]))
print(fails == 0 and "ALL PASSED" or ("FAILURES " .. fails))
if fails > 0 then error("fail") end

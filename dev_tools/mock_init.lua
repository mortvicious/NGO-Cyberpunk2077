-- init.lua part of the mock test: the mod's entry file is loaded and driven like CET would.
return function(T)
    T.check("init.lua: loads, builds the settings menu, runs 60 updates with System Reaper on, shuts down", function()
        local events = {}
        registerForEvent = function(n, f) events[n] = f end
        registerHotkey = function() end
        Observe = function() end
        -- config.json: System Reaper on, hunting Scavengers (+ anyone hostile)
        local f = io.open("config.json", "w"); f:write("{}"); f:close()
        json = {
            decode = function() return { corpSkin = 3, markMode = 2, reaperFactions = { Scavengers = true, Hostile = true } } end,
            encode = function() return "{}" end,
        }
        local menu, toggle, removed = {}, nil, {}
        local NS = setmetatable({ pathExists = function() return false end }, { __index = function(_, k)
            return function(path, label, ...)
                menu[#menu + 1] = k .. " " .. tostring(path) .. " :: " .. tostring(label)
                if k == "removeSubcategory" then removed[#removed + 1] = path end
                if k == "addSwitch" and label == "Show advanced settings" then toggle = select(4, ...) end
            end
        end })
        local PB = { active = true }   -- Preem Bodycam, as it answers GetMod: overlay up
        GetMod = function(n)
            if n == "nativeSettings" then return NS end
            if n == "PreemBodycam" then return PB end
            if n == "NightCityNemesis" then return {} end
            return nil
        end
        local hooks = {}
        ObserveAfter = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
        local no = function() return false end
        package.loaded["GameUI"] = { Listen = function() end, OnSessionEnd = function() end, IsDetached = no, IsLoading = no,
            IsMenu = no, IsScene = no, IsPhoto = no, IsBraindance = no, IsScanner = no }
        LFCombatAwareness = { Scan = function() return {} end, Objective = function() return nil end,
            PlayerVehicle = function() return nil end, CancelCombat = function() return 0 end }
        local track = {}
        for i = 1, 4 do
            for _, v in ipairs({ 10 + i * 5, 22 + i * 4, 3, i % 3, 0, 0.2 * i, 30 * i, i, i % 3, 0, 20 + i }) do track[#track + 1] = v end
        end
        T.SYSTEMS["LFCorpIntel"] = {
            Track = function() return track end, Harvest = function() return 2 end,
            LastTarget = function() return { "Scav", "Scavengers", "1", "20", "0.5", "30", "2", "0", "9", "2", "1", "2", "3", "1" } end,
            Situation = function() return { "onv|Scavengers||2|" } end,
        }
        -- the minimap's sight shapes: the script half (VisionCones.reds) as CET sees it
        local coneArgs, coneCalls = nil, 0
        T.SYSTEMS["LFVisionCones"] = {
            Configure = function(_, ...) coneArgs = { ... }; coneCalls = coneCalls + 1 end,
            Diag = function() return "scale 3.1 px/m (measured 3.1 from 40 readings, by hand 0) | a marker 22 m from V" end,
        }
        dofile(T.MOD_DIR .. "\\init.lua")
        assert(events.onInit and events.onUpdate and events.onShutdown, "events not registered")
        events.onInit()
        -- (2026-12-13, settings declutter) the main page first; Advanced, Debug and Archived only behind "Show advanced settings"
        local function rows(pat, kind)
            local n = 0
            for _, m in ipairs(menu) do
                if m:find(pat, 1, true) and not m:find("^addSubcategory") and not m:find("^addTab") and not m:find("^removeSubcategory")
                    and (kind == nil or m:find("^" .. kind)) then n = n + 1 end
            end
            return n
        end
        local mainRows = rows("/combatawareness/")
        for _, m in ipairs(menu) do
            assert(not m:find("/combatawareness/adv", 1, true) and not m:find("/combatawareness/debug", 1, true)
                and not m:find("/combatawareness/archived", 1, true), "advanced shown with the switch off: " .. m)
        end
        assert(rows("/combatawareness/marks :: Night Vision on: hide the panel") == 1, "night vision switch not on the main page")
        assert(rows("/combatawareness/general :: Design") == 1 and rows("/combatawareness/marks :: Anyone hostile to V") == 1, "main page entries")
        assert(toggle, "no 'Show advanced settings' switch")
        local before = #menu
        toggle(true)
        local allRows = rows("/combatawareness/")
        local coneRows = rows("/combatawareness/pieces :: Real sight shapes") + rows("/combatawareness/pieces :: Hide the game's own cone")
            + rows("/combatawareness/advcones") + rows("/combatawareness/debug :: Sight shapes")
        assert(coneRows == 9, "enemy sight on the minimap: 9 settings expected, got " .. coneRows)
        local fitRows = rows("/combatawareness/advfit", "addSelectorString")
        assert(fitRows == #T.hudfit.parts(), "one selector per part expected")
        assert(rows("/combatawareness/advmarks", "addSwitch") == 19, "outline blink + 18 factions expected")
        assert(rows("/combatawareness/advtools", "addButton") == 3 and rows("/combatawareness/debug", "addButton") == 1, "tools / debug buttons")
        assert(rows("/combatawareness/archived :: System Reaper: generation") == 1 and rows("/combatawareness/archived") == 3, "archived: generation, shade, panel switch")
        local subs = 0
        for i = before + 1, #menu do if menu[i]:find("^addSubcategory") then subs = subs + 1 end end
        T.say("   settings entries: main page", mainRows, "| with advanced", allRows, "| advanced subcategories:", subs, "| 'other HUD parts' selectors:", fitRows)
        toggle(true)   -- a second "on" adds nothing
        assert(rows("/combatawareness/") == allRows, "advanced added twice")
        toggle(false)
        assert(#removed == subs, "every advanced subcategory taken away (" .. #removed .. " of " .. subs .. ")")
        assert(removed[1]:find("/archived", 1, true) and removed[#removed]:find("/advwhole", 1, true), "taken away last first")
        for _ = 1, 60 do events.onUpdate(0.1) end
        -- 6 s: the cone settings were handed to the script at once and then every 2 s (it forgets them with each loaded save)
        assert(coneArgs, "cone settings never reached the script")
        assert(coneArgs[1] == 1 and coneArgs[2] == true and coneArgs[3] == 45 and coneArgs[4] == 0 and coneArgs[5] == 0
            and coneArgs[6] == false and coneArgs[8] == 0, "cone defaults: as the game shows its cone, game's cone hidden, 45 m, measured scale, no turn, bone")
        assert(coneCalls >= 3 and coneCalls <= 4, "cone settings: every 2 s, not every frame (" .. coneCalls .. " calls in 6 s)")
        T.say("   minimap sight shapes: settings handed over", coneCalls, "times in 6 s; mode", coneArgs[1], "max range", coneArgs[3])
        local function last(name) local r; for _, w in ipairs(T.ALL) do if w.name == name then r = w end end; return r end
        -- (System Reaper's new generation is the default since 2026-12-02: its KILLS tile)
        local slain, foot = last("lfn_tvk"), last("lfn_tfk")
        assert(slain and slain.text and slain.text ~= "----", "KILLS not filled: " .. tostring(slain and slain.text))
        T.say("   KILLS on screen:", slain.text, "|", foot.text)
        assert(foot.text:find("SCAVS", 1, true), "single hunted faction not shown")
        -- a Stay Dead card arrives: init.lua hands it to System Reaper as WIRE lines
        local popHook = hooks["NightCityNemesis.NcnPopup.Show"]
        assert(popHook, "wire.lua not installed by init.lua")
        popHook({}, { kind = "new_nemesis", name = "Jin Tanaka", story = "He is coming.", meta = "TYGER CLAWS / CAPTAIN  //  REBUILT: 01", header = "" }, 1.0)
        for _ = 1, 10 do events.onUpdate(0.1) end
        local wh, wn = last("lfn_wih"), last("lfn_win")
        T.say("   WIRE on screen:", wh and wh.text, "|", wn and wn.text)
        assert(wh and wh.text == "WIRE  \194\183  NEW NEMESIS" and wn.text == "Jin Tanaka", "WIRE card not drawn through init.lua")
        -- third-person view: Preem Bodycam steps aside (not active, but it says it is third person): our design stays
        local design = last("lfCorpCam")
        PB.active, PB.thirdPerson = false, true
        for _ = 1, 10 do events.onUpdate(0.1) end
        assert(design.vis == true, "third person: the design must stay on screen")
        -- the bodycam really off (or held by a menu): the design goes with it, and after 5 s the log says why
        PB.thirdPerson = false
        for _ = 1, 70 do events.onUpdate(0.1) end
        assert(design.vis == false, "bodycam off: the design must go")
        PB.active = true
        for _ = 1, 5 do events.onUpdate(0.1) end
        assert(design.vis == true, "bodycam back: the design must come back")
        events.onShutdown()
        local down, back = false, false
        local lg = io.open("combat_awareness.log", "r")
        if lg then
            for line in lg:lines() do
                if line:find("design: not drawn for 5 s - Preem Bodycam is not active", 1, true) then down = true end
                if line:find("design: drawn again", 1, true) then back = true end
            end
            lg:close()
        end
        T.say("   bodycam off for 7 s: the log says why:", down, "| and that it came back:", back)
        assert(down and back, "a design that stays off the screen must say why in the log, and when it is back")
        local lf = io.open("combat_awareness.log", "r")
        if lf then
            for line in lf:lines() do
                if line:find("error") then T.say("   mod log:", line:sub(1, 240)) end
                assert(not line:find("hud error"), "hud error in the mod's log")
            end
            lf:close()
        end
    end)
end

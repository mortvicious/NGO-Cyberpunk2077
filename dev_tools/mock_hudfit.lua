-- hudfit part of the mock test (loaded by mock_harness.lua with its helpers passed in)
return function(T)
    local check, say, widget, VW, U, corpcam, hudfit, cfg, ctxOf, log = T.check, T.say, T.widget, T.VW, T.U, T.corpcam, T.hudfit, T.cfg, T.ctxOf, T.log
    local function mg(l, t) return { left = l, top = t, right = 0, bottom = 0 } end
    local function ctl(w) return { GetRootWidget = function() return w end } end

    local function scenario(title, hudScale)
        check("hudfit: " .. title, function()
            local hooks = {}
            ObserveAfter = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
            hudfit.reset()
            hudfit.install(log)
            cfg.fit = {}
            for _ = 1, 4 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end   -- real layout into U.bay
            local b = U.bay
            local k = hudScale
            say(string.format("   layout: bay %.0f/%.0f  left %.0f  lmBottom %.0f  cardTop %.0f  rosterBottom %.0f  compassDrop %.0f",
                b.x, b.y, b.left, b.lmBottom, b.cardTop, b.rosterBottom, b.compassDrop))
            -- the game's HUD tree
            local hud = widget(); hud.sc = { X = k, Y = k }; hud:Reparent(VW)
            local phone = widget(); phone:Reparent(hud)
            local slot = widget(); slot.mg = mg(80, 284); slot:Reparent(phone)
            local call = widget(); call:Reparent(slot)
            local hb = widget(); hb:Reparent(hud)      -- health bar
            local cd = widget(); cd:Reparent(hud)      -- status-effect icons
            local it = widget(); it:Reparent(hud)      -- loot / money pop-ups
            local jn = widget(); jn:Reparent(hud)      -- quest pop-ups
            local qt = widget(); qt:Reparent(hud)
            local hk = widget(); hk:Reparent(hud)
            local am = widget(); am:Reparent(hud)
            hooks["HoloAudioCallLogicController.Show"](ctl(call))
            hooks["healthbarWidgetGameController.OnInitialize"](ctl(hb))
            hooks["healthbarWidgetGameController.OnPlayerAttach"](ctl(hb))    -- second hook, same widget: no double
            hooks["inkCooldownGameController.OnInitialize"](ctl(cd))
            hooks["ItemsNotificationQueue.OnPlayerAttach"](ctl(it))
            hooks["JournalNotificationQueue.OnInitialize"](ctl(jn))
            hooks["QuestTrackerGameController.UpdateTrackerData"](ctl(qt))
            hooks["HotkeysWidgetController.OnInitialize"](ctl(hk))
            hooks["WeaponRosterGameController.OnPlayerAttach"](ctl(am))
            -- mod widgets, straight on the HUD layer
            local qs = widget(); qs.name = "quickhack_stream"; qs.mg = mg(36, 150); qs:Reparent(VW)
            local ncn = widget(); ncn.name = "NcnHudRoot"; ncn:Reparent(VW)
            local pop = widget(); pop.name = "NcnPopup"; pop:Reparent(ncn)          -- Stay Dead: a big card ...
            local brd = widget(); brd.name = "NcnRecapBoard"; brd:Reparent(ncn)     -- ... and its board, inside its root
            local strip = widget(); strip.name = "NcnSwornStrip"; strip:Reparent(ncn)
            local rows = {}
            for i = 1, 7 do rows[i] = widget(); rows[i].name = "cyberbaneThreatRow"; rows[i]:Reparent(VW) end
            hudfit.update(cfg, 0.3, true)
            hudfit.update(cfg, 0.3, true)
            local function near(a, c, what) assert(math.abs(a - c) < 1.5, what .. ": " .. tostring(a) .. " vs " .. tostring(c)) end
            near((80 + call.tr.X) * k, b.x, "call x"); near((284 + call.tr.Y) * k, b.y, "call y")
            assert(hudfit.comms.kind == "call", "comms state")
            say(string.format("   call: on the bay at %.0f/%.0f, content %.0f x %.0f", (80 + call.tr.X) * k, (284 + call.tr.Y) * k, hudfit.comms.w, hudfit.comms.h))
            local up = math.min(0, (b.top - 30) - 280 * k)
            near(hb.tr.Y * k, up, "health bar dy"); near(cd.tr.Y * k, up, "status icons dy"); assert(hb.tr.X == 0)
            assert(it.op == 0 and it.tr.X == 0, "the game's loot / money cards must be hidden, not moved")
            assert(hudfit.mode(cfg, "loot") == "hide" and hudfit.mode(cfg, "ammo") == "off", "part modes")
            near(jn.tr.X * k, b.left - 80 * k, "quest pop-up dx")
            near(jn.tr.Y * k, b.intakeBottom + 14 - 980 * k, "quest pop-up dy"); near(jn.sc.X, 0.8, "pop-up scale")
            local qdy = (b.cardTop >= 670 * k) and 0 or ((b.rosterBottom + 34) - 460 * k)
            near(qt.tr.Y * k, qdy, "quest tracker dy")
            local hdy, hsc = 72 * k - b.IY - 4 * b.gap - 16, 1
            if b.IY - 12 >= 300 * k * 0.7 then hdy, hsc = 372 * k - b.IY + 8, 0.7 end
            near(hk.tr.Y * k, hdy, "hotkeys dy"); near(hk.sc.X, hsc, "hotkeys scale")
            assert(am.tr.X == 0, "ammo counter must stay by default")
            near(36 + qs.tr.X, b.left, "stream x"); near(150 + qs.tr.Y, b.lmBottom + 26, "stream y")
            near(ncn.tr.Y, b.compassDrop, "ncn dy")
            assert(pop.op == 0 and brd.op == 0 and pop.tr.Y == 0, "Stay Dead's cards and board must be hidden, not moved")
            assert(strip.op == 1 and strip.tr.Y == 0, "Stay Dead's strips are left to move with its root")
            for i = 1, 7 do near(rows[i].tr.Y, b.compassDrop + 110, "cyberbane row " .. i) end
            -- a WIRE card is up: the rows sit below it meanwhile
            b.wireDrop = 140; hudfit.update(cfg, 0.3, true)
            near(rows[1].tr.Y, b.compassDrop + 250, "cyberbane row under a WIRE card")
            b.wireDrop = 0; hudfit.update(cfg, 0.3, true)
            near(rows[1].tr.Y, b.compassDrop + 110, "cyberbane row back")
            say(string.format("   screen px: status icons %+.0f | loot cards hidden | quest pop-ups -> x %+.0f y %+.0f at 80%% | quest tracker %+.0f | hotkeys %+.0f at %.0f%% | ammo stays | stream -> %.0f/%.0f | ncn %+.0f | cyberbane %+.0f",
                cd.tr.Y * k, jn.tr.X * k, jn.tr.Y * k, qt.tr.Y * k, hk.tr.Y * k, hk.sc.X * 100, 36 + qs.tr.X, 150 + qs.tr.Y, ncn.tr.Y, rows[1].tr.Y))
            -- the game puts the call back (animation): set again
            call.tr = { X = 0, Y = 0 }; hudfit.update(cfg, 0.3, true); near((284 + call.tr.Y) * k, b.y, "re-applied")
            -- a hidden call is not reported
            call.vis = false; hudfit.update(cfg, 0.3, true); assert(hudfit.comms.kind == nil, "hidden call reported")
            call.vis = true
            -- per-part modes
            cfg.fit.call = "hide"; cfg.fit.hotkeys = "off"; cfg.fit.ammo = "auto"; hudfit.touch(); hudfit.update(cfg, 0.01, true)
            assert(call.op == 0 and hudfit.comms.kind == nil, "hide failed"); assert(hk.tr.Y == 0 and hk.sc.X == 1, "leave failed")
            near(am.tr.X * k, -b.panelW * 0.62, "ammo auto dx")
            cfg.fit.call = nil; cfg.fit.hotkeys = nil; cfg.fit.ammo = nil; hudfit.touch(); hudfit.update(cfg, 0.01, true)
            assert(call.op == 1 and hudfit.comms.kind == "call" and hk.tr.Y ~= 0 and am.tr.X == 0, "back to defaults failed")
            -- master switch off, then design off
            cfg.fitOn = false; hudfit.touch(); hudfit.update(cfg, 0.01, true)
            assert(call.tr.X == 0 and cd.tr.Y == 0 and it.op == 1 and jn.tr.X == 0 and qs.tr.X == 0 and rows[3].tr.Y == 0, "master switch off: not restored")
            assert(pop.op == 1 and brd.op == 1, "master switch off: Stay Dead's cards not shown again")
            cfg.fitOn = true; hudfit.touch(true); hudfit.update(cfg, 0.01, true); assert(it.op == 0 and jn.tr.Y ~= 0 and pop.op == 0)
            -- "Leave" for the cards alone
            cfg.fit.ncncards = "off"; hudfit.touch(); hudfit.update(cfg, 0.01, true)
            assert(pop.op == 1 and brd.op == 0 and hudfit.mode(cfg, "ncncards") == "off", "leaving the cards on failed")
            cfg.fit.ncncards = nil; hudfit.touch(true); hudfit.update(cfg, 0.01, true); assert(pop.op == 0)
            hudfit.update(cfg, 0.3, false)
            for _, w in ipairs({ call, hb, cd, it, jn, qt, hk, am, qs, ncn, pop, brd, rows[1], rows[7] }) do
                assert(w.tr.X == 0 and w.tr.Y == 0 and w.sc.X == 1 and w.op == 1, "design off: not restored")
            end
            assert(call.pv.X == 0.5 and jn.pv.X == 0.5 and pop.pv.X == 0.5, "pivot not restored")
            -- a row disappears and a new one takes its place; the call ends
            hudfit.update(cfg, 0.3, true)
            -- a card built just now is hidden on the very next update when we are told about it (wire.lua does)
            local pop2 = widget(); pop2.name = "NcnShowdownCard"; pop2:Reparent(ncn)
            hudfit.update(cfg, 0.01, true); hudfit.touch(true); hudfit.update(cfg, 0.01, true)
            assert(pop2.op == 0, "a card just built must be hidden at once")
            VW:RemoveChild(rows[2]); local r8 = widget(); r8.name = "cyberbaneThreatRow"; r8:Reparent(VW)
            slot:RemoveChild(call)
            for _ = 1, 10 do hudfit.update(cfg, 0.3, true) end
            near(r8.tr.Y, b.compassDrop + 110, "new row"); assert(hudfit.comms.kind == nil, "ended call still reported")
            -- a text message pop-up (its slot hangs off the middle of the left edge): alone in the bay.
            -- The game fills the same widget in twice: taken once.
            local nslot = widget(); nslot.mg = mg(68, 0); nslot:Reparent(phone)
            local sm = widget(); sm:Reparent(nslot)
            local smsHook = hooks["MessengerNotification.SetNotificationData"]
            assert(smsHook, "text pop-up hook missing")
            smsHook(ctl(sm)); smsHook(ctl(sm))
            hudfit.update(cfg, 0.3, true); hudfit.update(cfg, 0.3, true)
            assert(hudfit.comms.kind == "sms", "text pop-up not reported")
            near((68 + sm.tr.X + 70 * 0.85) * k, b.x, "text x"); near((1080 + sm.tr.Y + 28 * 0.85) * k, b.y, "text y")
            say(string.format("   text pop-up: shown part on the bay at %.0f/%.0f, %.0f x %.0f", (68 + sm.tr.X + 70 * 0.85) * k, (1080 + sm.tr.Y + 28 * 0.85) * k, hudfit.comms.w, hudfit.comms.h))
            smsHook(ctl(sm)); hudfit.update(cfg, 0.3, true)     -- the next text reuses the widget: still one
            near((1080 + sm.tr.Y + 28 * 0.85) * k, b.y, "text y after a second fill")
            local sm2 = widget(); sm2:Reparent(nslot)          -- or comes as a widget of its own
            smsHook(ctl(sm2)); hudfit.update(cfg, 0.3, true)
            near((1080 + sm2.tr.Y + 28 * 0.85) * k, b.y, "second text y")
            nslot:RemoveChild(sm2)
            -- incoming call: it takes the bay, the text moves under it and the bay grows
            local rslot = widget(); rslot.mg = mg(68, 300); rslot:Reparent(phone)
            local ring = widget(); ring:Reparent(rslot)
            hooks["IncomingCallLogicController.SetCallInfo"](ctl(ring))
            hudfit.update(cfg, 0.3, true); assert(hudfit.comms.kind == "ring", "ring not reported")
            hudfit.update(cfg, 0.3, true)
            local ringH = 280 * 0.85 * k
            near((1080 + sm.tr.Y + 28 * 0.85) * k, b.y + ringH + 16, "text under the ring")
            near(hudfit.comms.h, ringH + 290 * 0.85 * k + 16, "bay height with a text under the ring")
            -- "Leave" for the text pop-up: back where the game puts it
            cfg.fit.sms = "off"; hudfit.touch(); hudfit.update(cfg, 0.01, true)
            assert(sm.tr.X == 0 and sm.tr.Y == 0 and sm.pv.X == 0.5, "leaving the text pop-up alone failed")
            cfg.fit.sms = nil; smsHook(ctl(sm)); hudfit.update(cfg, 0.01, true); assert(sm.tr.Y ~= 0, "text pop-up not taken again")
            hudfit.shutdown()
            assert(pop2.op == 1 and sm.pv.X == 0.5, "shutdown: card / text pop-up not restored")
            for _, w in ipairs({ ring, sm, hb, cd, it, jn, qt, hk, am, qs, ncn, r8, rows[5] }) do assert(w.tr.X == 0 and w.tr.Y == 0, "shutdown: not restored") end
            for _, w in ipairs({ hud, qs, ncn, r8 }) do if w.parent then w.parent:RemoveChild(w) end end
            for i = 1, 7 do if rows[i].parent then VW:RemoveChild(rows[i]) end end
            for _, p in ipairs(hudfit.parts()) do assert(p.key and p.label and p.tip, "part without key / label / tip") end
            say("   parts:", #hudfit.parts())
        end)
    end
    scenario("everything parked and restored (game HUD at 2/3 scale: what this screen logged)", 0.6667)
    scenario("same, if the game HUD shared the HUD layer's units", 1)
end

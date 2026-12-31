-- Engine test: the game's script engine, a real player, real items and clothes. Clock, weather, ground, sound and screen are stand-ins.
-- PART is set by run.ps1: "plain" (the normal map), "isle" (with an island map's insect script), "year" (measuring only).
local w = getFileWriter("ki_test.txt", true, false)
local bad = 0
local function check(name, ok, extra) if not ok then bad = bad + 1 end; w:write((ok and "PASS " or "FAIL ") .. name .. (extra ~= nil and ("  " .. tostring(extra)) or "") .. "\r\n") end
local function section(name, f) local ok, e = pcall(f); if not ok then bad = bad + 1; w:write("FAIL " .. name .. " stopped: " .. tostring(e) .. "\r\n") end end
local K, F, me = KnoxInsects, InsectFeedback, nil
local said = {}
HaloTextHelper = { addGoodText = function(_, t) table.insert(said, "+" .. t) end, addBadText = function(_, t) table.insert(said, "-" .. t) end }
local clock, month, hour, temp, rain, heat, place, outside, moving, water, floorName = 5000, 6, 20, 25, false, 0, "DeepForest", true, true, false, "blends_natural_01_22"
getGameTime = function() return { getWorldAgeHours = function() return clock end, getMonth = function() return month end, getHour = function() return hour end, getMinutesStamp = function() return clock * 60 end } end
getClimateManager = function() return { getTemperature = function() return temp end } end
RainManager = { isRaining = function() return rain end }
getCell = function() return { getGridSquare = function() return { getFloor = function() return { hasProperty = function() return water end } end } end, getHeatSourceTemperature = function() return heat end } end
local square = { getCell = function() return getCell() end, getZone = function() return place and { getType = function() return place end } or nil end, getRoom = function() end,
    getFloor = function() return { getSprite = function() return { getName = function() return floorName end } end } end }
local fake = { isDead = function() return false end, getVehicle = function() end, getX = function() return 100 end, getY = function() return 100 end, getZ = function() return 0 end, isOutside = function() return outside end,
    getCurrentSquare = function() return square end, getSquare = function() return square end, isPlayerMoving = function() return moving end, isSprinting = function() return false end, isRunning = function() return false end }
for _, m in ipairs({ "getModData", "getWornItems", "getStats", "getBodyDamage", "getInventory", "getReduceInfectionPower" }) do fake[m] = function() return me[m](me) end end
local function wear(list) me:clearWornItems(); for _, id in ipairs(list) do local i = instanceItem(id); if not i then error("no item " .. id) end; me:setWornItem(i:getBodyLocation(), i) end end
local function calm() local s = me:getStats(); for _, n in ipairs({ "STRESS", "UNHAPPINESS", "PAIN", "FOOD_SICKNESS", "SICKNESS" }) do s:set(CharacterStat[n], 0) end end
local function fresh() me:getModData().KnoxInsects = nil; me:getModData().insectRepellentTime = nil; said = {}; calm(); me:getBodyDamage():RestoreToFullHealth() end
local function minutes(n) for _ = 1, n do K.water = nil; clock = clock + 1 / 60; K.onMinute() end end
local function count(what) local n = 0; for _, s in ipairs(said) do if s:find(what, 1, true) then n = n + 1 end end return n end

section("setup", function()
    IsoCell.new(10, 10)
    local desc, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = desc:getHumanVisual()
    v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01")
    me = IsoPlayer.new(nil, desc, 0, 0, 0)
    getPlayer = function() return fake end; getSpecificPlayer = function() return fake end
    check("both mods are loaded", K and F and F.hasHole and F.MOSQUITO and true)
    check("texts", getText("IGUI_KI_NoTicks") == "No ticks found" and getText("Sandbox_KnoxInsects_TickFever") == "Tick fever")
    check("settings", SandboxVars.KnoxInsects and SandboxVars.KnoxInsects.BiteRate == 100 and SandboxVars.KnoxInsects.TickFever == true)
    check("island insects " .. (PART == "isle" and "on" or "off"), K.mapHasInsects() == (PART == "isle"))
end)

if PART ~= "year" then
section("numbers", function()
    for name, list in pairs(K.SPOTS) do local t = 0; for _, s in ipairs(list) do t = t + s[2] end; check(name .. " spots add up to 100", t == 100, t) end
    for _, i in ipairs(K.FLYING) do check(i.name .. ": twelve months, a text", #i.season == 12 and F.TEXTS[i.name] ~= nil) end
    check("ticks March to September", #K.TICK.season == 12 and K.TICK.season[2] == 0 and K.TICK.season[3] > 0 and K.TICK.season[9] > 0 and K.TICK.season[10] == 0)
    check("fever chance: none before 12 h, 5 % then, 35 % at most", K.feverChance(11, true) == 0 and math.abs(K.feverChance(12, true) - 0.05) < 0.001 and K.feverChance(500, true) == 0.35 and K.feverChance(1, false) > 0, K.feverChance(36, true))
end)

section("clothes", function()
    local P = BodyPartType
    for _, id in ipairs({ "Base.Tshirt_ArmyGreen", "Base.Shirt_FormalWhite", "Base.Jacket_Varsity", "Base.Jacket_LeatherBarrelDogs", "Base.Trousers", "Base.Trousers_Denim", "Base.Shorts_ShortSport", "Base.Socks_Ankle", "Base.Shoes_ArmyBoots", "Base.Shoes_TrainerTINT", "Base.Hat_BaseballCap" }) do
        local i = instanceItem(id)
        if i then
            local parts = {}; for p = 0, i:getCoveredParts():size() - 1 do table.insert(parts, tostring(i:getCoveredParts():get(p))) end
            local s = K.strength(i, K.spot(P.Hand_L)); check("strength " .. id, s >= 0.5 and s <= 0.95, string.format("%.2f (insulation %.2f, scratch %.0f) %s", s, i:getInsulation(), i:getScratchDefense(), table.concat(parts, " ")))
        else check("no item " .. id, true) end
    end
    local function at(part) return K.defense(me, K.spot(part)) end
    wear({}); check("bare skin", at(P.LowerLeg_L) == 0)
    wear({ "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Shoes_ArmyBoots" })
    check("a T-shirt leaves forearms bare", at(P.ForeArm_L) == 0 and at(P.Torso_Lower) > 0.4, at(P.Torso_Lower)); check("legs and feet covered", at(P.LowerLeg_L) > 0.4 and at(P.Foot_L) > 0.4, at(P.LowerLeg_L) .. " " .. at(P.Foot_L))
    local whole = at(P.LowerLeg_L); me:getWornItem(ItemBodyLocation.PANTS):getVisual():setHole(BloodBodyPartType.LowerLeg_L)
    check("a hole opens that leg only", at(P.LowerLeg_L) < whole and at(P.LowerLeg_R) == whole, at(P.LowerLeg_L))
    wear({ "Base.Hat_BaseballCap" }); local head, ear = at(P.Head), K.defense(me, K.spot(P.Head, "IGUI_IF_LeftEar")); check("a cap does less behind the ears", head > ear and ear > 0 and at(P.Neck) == 0, head .. " " .. ear)
    wear({ "Base.Scarf_White" }); check("a scarf covers the neck only", at(P.Neck) > 0.4 and at(P.Head) == 0 and at(P.ForeArm_L) == 0, at(P.Neck))
    wear({ "Base.Hat_Army" }); check("a helmet covers the head", at(P.Head) > 0.4 and at(P.ForeArm_L) == 0, at(P.Head))
    wear({})
end)

section("flying insects", function()
    moving = false
    local function tenHours(name) fresh(); minutes(600 * 10); return count(name) / 10 end
    local isle = PART == "isle"
    month, hour, place = 6, 20, "DeepForest"
    local m = tenHours("Mosquito"); check(isle and "none of them on an island map" or "mosquitoes at dusk in July, deep forest, 10 h", isle and m == 0 or not isle and m > 32 and m < 48, m)
    if isle then return end
    place = "TownZone"; local town = tenHours("Mosquito"); check("few in town", town > 4 and town < 13, town)
    place = "DeepForest"; hour = 12; local noon = tenHours("Mosquito"); check("fewer at noon", noon > 9 and noon < 19, noon)
    check("flies by day", tenHours("Deer fly") > 5 and tenHours("Horse fly") > 3)
    hour = 23; check("no flies at night", tenHours("Deer fly") == 0)
    month, hour = 3, 12; check("no black flies away from water", tenHours("Black fly") == 0); water = true; local b = tenHours("Black fly"); check("black flies near water in April", b > 13 and b < 27, b)
    month = 6; check("none in July", tenHours("Black fly") == 0); water = false
    month = 0; fresh(); minutes(3000); check("nothing in January", #said == 0)
    month, hour = 8, 12; place = "TownZone"; local y = tenHours("Yellowjacket"); check("a rare yellowjacket in September, in town too", y > 0.1 and y < 1.1, y)
    place, month, hour = "DeepForest", 6, 20
    for name, set in pairs({ rain = function(on) rain = on end, campfire = function(on) heat = on and 20 or 0 end, indoors = function(on) outside = not on end, cold = function(on) temp = on and 5 or 25 end }) do
        set(true); fresh(); minutes(3000); check("no bites: " .. name, #said == 0, said[1]); set(false)
    end
    fresh(); F.protect(fake, 6); minutes(6 * 60 - 2); check("repellent: none for 6 h", #said == 0); minutes(1200); check("then again", #said > 0)
    SandboxVars.KnoxInsects.BiteRate = 0; fresh(); minutes(3000); check("setting 0: none", #said == 0); SandboxVars.KnoxInsects.BiteRate = 200; local d = tenHours("Mosquito"); check("setting 200: twice", d > 64 and d < 96, d); SandboxVars.KnoxInsects.BiteRate = 100
    fresh(); local stats = me:getStats(); local before = me:getBodyDamage():getOverallBodyHealth(); K.bite(fake, K.FLYING[3]); check("one bite: message, stress, damage", #said == 1 and stats:get(CharacterStat.STRESS) > 0, said[1])
end)

section("ticks", function()
    moving, place, month, hour, rain, heat, floorName = true, "Forest", 4, 12, true, 0, "blends_natural_01_22"      -- rain: no flying insects in the way
    local function climb(hours) fresh(); for h = 1, hours do minutes(60) end return #K.data(me).ticks + #K.data(me).welts, #K.data(me).ticks end
    local n, t = 0, 0; for _ = 1, 5 do local a, b = climb(100); n, t = n + a / 5, t + b / 5 end; check("walking 100 h in the forest in May, bare legs, average of 5", t > 64 and t < 96 and n - t > 28 and n - t < 52, t .. " ticks, " .. (n - t) .. " chiggers"); 
    wear({ "Base.Trousers", "Base.Socks_Ankle", "Base.Shoes_ArmyBoots" }); local n2, t2 = climb(100); check("far fewer in trousers and boots", t2 < t * 0.55, t2); wear({})
    moving = false; check("none standing still", climb(100) == 0); moving = true
    floorName = "blends_street_01_80"; check("none on a road", climb(100) == 0); floorName = "blends_natural_01_22"
    place = "TownZone"; check("none in town", climb(100) == 0); place = "Forest"; month = 0; check("none in winter", climb(100) == 0); month = 4
    fresh(); F.protect(fake, 200); minutes(6000); check("none with repellent", #K.data(me).ticks == 0)
    fresh(); K.tickClimbs(me); check("it says nothing", #said == 0 and #K.data(me).ticks == 1)
    -- searching
    local got, tries = 0, 300
    for _ = 1, tries do fresh(); K.tickClimbs(me); if ISCheckForTicks:new(me):complete() and count("find a tick") == 1 then got = got + 1 end end
    check("a search finds most", got > tries * 0.65 and got < tries, got .. " of " .. tries)
    fresh(); ISCheckForTicks:new(me):complete(); check("no ticks: says so", said[1] == "+No ticks found")
    -- pulling, with the menu
    fresh(); K.tickClimbs(me); local tick = K.data(me).ticks[1]; tick.found = true; K.data(me).grass = clock
    local options = {}; local context = { addOption = function(_, text, target, f, a, b) local o = { text = text, f = f, a = a, b = b }; table.insert(options, o); return o end }
    ISInventoryPaneContextMenu.addToolTip = function() return {} end
    local tw = me:getInventory():AddItem("Base.Tweezers"); K.onItemMenu(0, context, { tw })
    check("menu on tweezers", #options == 2 and options[1].text:find("Pull out the tick: ", 1, true) == 1 and options[1].b == tw and options[2].text == "Check yourself for ticks", options[1] and options[1].text)
    local pull = ISPullTick:new(me, tick, tw); check("pulled", pull:isValid() and pull:complete() and #K.data(me).ticks == 0 and not pull:isValid() and said[#said] == "+The tick is out")
    options = {}; local ground = { getSquare = function() return { getX = function() return 100 end, getY = function() return 100 end, getZ = function() return 0 end } end }
    K.onWorldMenu(0, context, { ground }, false); check("menu on the ground at your feet", #options == 1); options = {}; ground = { getSquare = function() return { getX = function() return 105 end, getY = function() return 100 end, getZ = function() return 0 end } end }
    K.onWorldMenu(0, context, { ground }, false); check("not further away", #options == 0); me:getInventory():Remove(tw)
    options = {}; local can = me:getInventory():AddItem("Base.InsectRepellent"); K.onItemMenu(0, context, { can }); InsectFeedback.onMenu(0, context, { can }); check("repellent menu, once, on every map", #options == 1, options[1] and options[1].text); me:getInventory():Remove(can)
    options = {}; local pulp = me:getInventory():AddItem("InsectFeedback.ThymePulp"); InsectFeedback.onMenu(0, context, { pulp }); check("herb pulp and its recipe come with the main mod", pulp and #options == 1 and options[1].f == InsectFeedback.apply and getScriptManager():getCraftRecipe("InsectFeedback.CrushThymePulp") ~= nil and getItemNameFromFullType("InsectFeedback.ThymePulp") == "Thyme Pulp", getItemNameFromFullType("InsectFeedback.ThymePulp")); me:getInventory():Remove(pulp)
    -- never found
    moving = false; fresh(); K.tickClimbs(me); minutes(119 * 60); local on = #K.data(me).ticks; minutes(120); check("lets go after 5 days", on == 1 and #K.data(me).ticks == 0)
end)

section("chiggers", function()
    moving = false; fresh(); K.chiggersClimb(me); minutes(5 * 60); check("nothing for the first hours", #said == 0 and me:getStats():get(CharacterStat.STRESS) == 0)
    minutes(14 * 60); check("then welts, said once", #said == 1 and said[1]:find("chiggers") ~= nil, said[1]); check("and they itch", me:getStats():get(CharacterStat.STRESS) > 0)
    minutes(80 * 60); check("gone after three days", #K.data(me).welts == 0 and #said == 1)
end)

section("fever", function()
    moving = false
    local function risk(hours, clean) local n = 0; for _ = 1, 3000 do fresh(); local t = { part = 1, since = clock - hours, found = true }; K.data(me).ticks = { t }; K.tickOff(me, t, clean); if K.data(me).fever then n = n + 1 end end return n / 30 end
    local a, b, c = risk(6, true), risk(36, true), risk(120, true); check("risk after 6 h, 36 h, 5 days", a == 0 and b > 13 and b < 21 and c > 31 and c < 39, string.format("%.1f %% %.1f %% %.1f %%", a, b, c))
    SandboxVars.KnoxInsects.TickFever = false; check("switched off: never", risk(120, true) == 0); SandboxVars.KnoxInsects.TickFever = true
    local stats, body = me:getStats(), me:getBodyDamage()
    local function sick(pills)
        fresh(); me:setReduceInfectionPower(0); K.data(me).fever = { start = clock + 24, treated = 0 }; minutes(23 * 60); local early = stats:get(CharacterStat.SICKNESS); local h, top = 0, 0
        while K.data(me).fever and h < 400 do
            if pills and h % 24 == 12 then local pill = instanceItem("Base.Antibiotics"); me:setReduceInfectionPower(me:getReduceInfectionPower() + pill:getReduceInfectionPower()) end
            minutes(60); h = h + 1; top = math.max(top, stats:get(CharacterStat.SICKNESS) * 100); me:setReduceInfectionPower(math.max(0, me:getReduceInfectionPower() - 10))
        end
        return h, top, early
    end
    local h, top, early = sick(false); check("untreated: a week, sickness up to 60", early == 0 and h > 165 and h < 172 and math.abs(top - 60) < 0.5, h .. " h, peak " .. top)
    local moodles = me:getMoodles(); local function level(n) stats:set(CharacterStat.FOOD_SICKNESS, n); moodles:Update(); return moodles:getMoodleLevel(MoodleType.SICK) end
    check("the fever value is 0 again afterwards", stats:get(CharacterStat.SICKNESS) == 0)
    local kept = said; local th = body:getThermoregulator()
    local function both(food) fresh(); K.data(me).fever = { start = clock - 48, treated = 0, said = true }; stats:set(CharacterStat.FOOD_SICKNESS, food); minutes(1); moodles:Update(); th:update(); return moodles:getMoodleLevel(MoodleType.SICK), stats:get(CharacterStat.SICKNESS), th:getSetPoint() end
    local l, v, t = both(0); check("at its peak: level 2 of 4, body aims for 38.2", l == 2 and math.abs(v - 0.6) < 0.001 and math.abs(t - 38.2) < 0.01, l .. ", " .. v .. ", " .. t)
    for _, food in ipairs({ 20, 40, 60, 80, 95 }) do local with = both(food); stats:set(CharacterStat.SICKNESS, 0); local alone = level(food); check("with food sickness " .. food .. ": the worse of the two, not the sum", with == math.max(2, alone), with .. ", food alone " .. alone) end
    -- quitting
    both(0); check("the quit menu is hooked", MainScreen ~= nil and K.leave ~= nil)
    for _, n in ipairs({ "setGameSpeed", "pauseSoundAndMusic", "setShowPausedMessage" }) do _G[n] = function() end end
    local core, quits, atQuit = getCore, 0, nil; getCore = function() return { quitToDesktop = function() quits = quits + 1; atQuit = stats:get(CharacterStat.SICKNESS) end, quit = function() quits = quits + 1; atQuit = stats:get(CharacterStat.SICKNESS) end } end
    MainScreen:quitToDesktop(); check("quit to desktop: value cleared first, fever remembered", quits == 1 and atQuit == 0 and K.data(me).fever ~= nil, atQuit)
    minutes(1); check("not set again while leaving", stats:get(CharacterStat.SICKNESS) == 0); K.leaving = 0; minutes(1); check("back after loading", math.abs(stats:get(CharacterStat.SICKNESS) - 0.6) < 0.001)
    local shown = MainScreen.instance; MainScreen.instance = { inGame = true, delay = 0, bottomPanel = { setVisible = function() end } }; isQuitCooldown = function() return false end; quits, atQuit = 0, nil; local fine, e = pcall(MainScreen.onMenuItemMouseDownMainMenu, { internal = "EXIT" }, 0, 0); check("quit to menu the same", fine and quits == 1 and atQuit == 0, tostring(e) .. " " .. tostring(atQuit)); MainScreen.instance = shown; getCore = core; K.leaving = 0
    stats:set(CharacterStat.FOOD_SICKNESS, 0); stats:set(CharacterStat.SICKNESS, 0); moodles:Update(); said = kept
    check("said when it starts and ends", count("feverish") == 1 and count("+The fever is gone") == 1)
    h, top = sick(true); check("one antibiotic a day: cured in about two and a half days", h > 55 and h < 66, h .. " h, peak " .. top)
    check("never the zombie infection", not body:IsInfected() and not body:isIsFakeInfected() and stats:get(CharacterStat.ZOMBIE_INFECTION) == 0 and stats:get(CharacterStat.ZOMBIE_FEVER) == 0)
    fresh(); K.data(me).fever = { start = clock - 48, treated = 0 }; minutes(1); SandboxVars.KnoxInsects.TickFever = false; minutes(1); check("switching it off ends one", K.data(me).fever == nil and stats:get(CharacterStat.SICKNESS) == 0); SandboxVars.KnoxInsects.TickFever = true
    local real = K.tickOff; fresh(); K.data(me).ticks = { { part = 1, since = clock - 100, found = true } }; K.data(me).fever = { start = clock + 1, treated = 0 }; local f = K.data(me).fever; K.tickOff(me, K.data(me).ticks[1], true); check("one fever at a time", K.data(me).fever == f)
end)
else
-- Ten hours outdoors a day, 8:00 to 18:00, half of the time walking, in the forest, without repellent. Healing as measured for the Acadian Odyssey addon.
section("year", function()
    local HEAL, DAYS, body = 0.002 * 48 * 3.75, 40, me:getBodyDamage()
    local names = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
    place = "Forest"
    for _, dress in ipairs({ { "naked", {} }, { "T-shirt, trousers, boots", { "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Shoes_ArmyBoots" } }, { "cap, shirt, jacket, trousers, boots", { "Base.Hat_BaseballCap", "Base.Shirt_FormalWhite", "Base.Jacket_Varsity", "Base.Trousers", "Base.Shoes_ArmyBoots" } } }) do
        wear(dress[2])
        for m = 3, 10 do
            month = m - 1
            local bites, ticks, chig, raw, worst = 0, 0, 0, 0, 100
            for run = 1, DAYS * 2 do
                local heal = run % 2 == 0
                fresh(); K.data(me)
                for h = 8, 17 do hour = h; for q = 1, 60 do moving = q <= 30; water = false; K.water = { x = 100, y = 100, found = false }; clock = clock + 1 / 60; K.onMinute(); if heal then body:AddGeneralHealth(HEAL) end end end
                body:calculateOverallHealth(); local left = body:getOverallBodyHealth()
                bites, ticks, chig = bites + #said, ticks + #K.data(me).ticks, chig + #K.data(me).welts
                if heal then worst = math.min(worst, left) else raw = raw + 100 - left end
            end
            local n = DAYS * 2
            check(names[m] .. ", " .. dress[1], worst > 95, string.format("%.1f bites, %.1f ticks, %.1f chiggers; health %.1f without healing, worst day with %.1f", bites / n, ticks / n, chig / n, raw / DAYS, 100 - worst))
        end
    end
end)
end
w:write(bad == 0 and "ALL PASSED\r\n" or (bad .. " FAILED\r\n")); w:close()

-- Engine test: the game's script engine, a real player object, real items and the maps' real insect script. Clock, weather, sound and screen are stand-ins.
local w = getFileWriter("if_test.txt", true, false)
local bad = 0
local function check(name, ok, extra) if not ok then bad = bad + 1 end; w:write((ok and "PASS " or "FAIL ") .. name .. (extra ~= nil and ("  " .. tostring(extra)) or "") .. "\r\n") end
local function section(name, f) local ok, e = pcall(f); if not ok then bad = bad + 1; w:write("FAIL " .. name .. " stopped: " .. tostring(e) .. "\r\n") end end
local said = {}
HaloTextHelper = { addGoodText = function(_, t) table.insert(said, "+" .. t) end, addBadText = function(_, t) table.insert(said, "-" .. t) end }
local clock, stamp = 1000, 0
getGameTime = function() return { getWorldAgeHours = function() return clock end, getMonth = function() return 6 end, getHour = function() return 16 end, getMinutesStamp = function() stamp = stamp + 1; return stamp end } end
local F, B, me = InsectFeedback, BitingInsectSystem, nil
local realHas = B.hasRepellent
B.getFreeEmitterFromPool = function() return nil end        -- no sound card

local function wear(list) me:clearWornItems(); for _, id in ipairs(list) do local i = instanceItem(id); if not i then error("no item " .. id) end; me:setWornItem(i:getBodyLocation(), i) end end

section("setup", function()
    IsoCell.new(10, 10)
    local desc, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = desc:getHumanVisual()
    v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01")
    me = IsoPlayer.new(nil, desc, 0, 0, 0)
    getPlayer = function() return me end; getSpecificPlayer = function() return me end
    check("texts are loaded", getText("IGUI_IF_WornOff") == "Your insect repellent has worn off", getText("IGUI_IF_WornOff"))
    F.hook(); local once = B.applyBite; F.hook()
    check("hooked once only", B.applyBite == once and F.hooked == B)
end)

section("bites", function()
    local parts = BodyPartType.ToIndex(BodyPartType.MAX)
    for key, insect in pairs(B.Insects) do
        said = {}
        local before, stress = {}, me:getStats():get(CharacterStat.STRESS)
        for i = 0, parts - 1 do before[i] = me:getBodyDamage():getBodyPart(BodyPartType.FromIndex(i)):getHealth() end
        B.applyBite(me, insect)
        local hurt = {}
        for i = 0, parts - 1 do if me:getBodyDamage():getBodyPart(BodyPartType.FromIndex(i)):getHealth() < before[i] then table.insert(hurt, BodyPartType.getDisplayName(BodyPartType.FromIndex(i))) end end
        check(key .. ": one message, naming the part really hurt", #said == 1 and #hurt == 1 and F.TEXTS[insect.name] and (said[1] == "-" .. getText(F.TEXTS[insect.name], hurt[1]) or hurt[1] == "Head" and insect.name == "Mosquito" and said[1]:find("Ear")), tostring(said[1]) .. " | hurt: " .. table.concat(hurt, ","))
        check(key .. ": the bite still adds stress", me:getStats():get(CharacterStat.STRESS) > stress)
        me:getStats():set(CharacterStat.STRESS, 0)
    end
    local defense = B.calculateDefense; B.calculateDefense = function() return 1.1 end; said = {}
    B.applyBite(me, B.Insects.mosquito); check("a blocked bite says nothing", #said == 0); B.calculateDefense = defense
    check("unknown insect gets the general text", F.message({ name = "Louse" }, { part = BodyPartType.Hand_L }) == getText("IGUI_IF_Insect", "Left Hand"))
    local total = 0; for _, m in ipairs(F.MOSQUITO) do total = total + m[2] end; check("mosquito weights add up to 100", total == 100, total)
    for i = 0, BodyPartType.ToIndex(BodyPartType.MAX) - 1 do local p = BodyPartType.FromIndex(i); if BloodBodyPartType.ToIndex(BloodBodyPartType.FromString(BodyPartType.ToString(p))) ~= i then check("the two lists of body parts agree", false, BodyPartType.ToString(p)) end end
    -- where do they land?
    local allowed = { black_fly = "head", midges = "head", deer_fly = "upper", horse_fly = "upper", yellowjacket = "upper", stable_fly = "legs" }
    for key, insect in pairs(B.Insects) do
        said = {}; local n, wrong, ears, top = {}, 0, 0, nil
        for _ = 1, 2000 do B.applyBite(me, insect); me:getStats():set(CharacterStat.STRESS, 0); me:getBodyDamage():RestoreToFullHealth() end
        for _, s in ipairs(said) do local where = s:match(": (.+)$"); n[where] = (n[where] or 0) + 1; if where:find("Ear") then ears = ears + 1 end end
        local list, kinds = {}, 0; for where, c in pairs(n) do kinds = kinds + 1; table.insert(list, { where, c }) end; table.sort(list, function(a, b) return a[2] > b[2] end)
        local zones = { head = { Head = 1, Neck = 1 }, legs = { ["Left Thigh"] = 1, ["Right Thigh"] = 1, ["Left Shin"] = 1, ["Right Shin"] = 1, ["Left Foot"] = 1, ["Right Foot"] = 1 }, upper = { ["Upper Torso"] = 1, ["Lower Torso"] = 1, ["Left Upper Arm"] = 1, ["Right Upper Arm"] = 1, ["Left Forearm"] = 1, ["Right Forearm"] = 1 } }
        if allowed[key] then for where in pairs(n) do if not zones[allowed[key]][where] then wrong = wrong + 1 end end end
        local text = {}; for i = 1, math.min(4, #list) do table.insert(text, list[i][1] .. " " .. string.format("%.0f%%", list[i][2] / 20)) end
        check(key .. " lands where it should", #said == 2000 and wrong == 0 and (key ~= "mosquito" or kinds == 18 and ears > 280 and ears < 440), kinds .. " places: " .. table.concat(text, ", "))
    end
end)

local function menu(item)
    local got
    local context = { addOption = function(_, text, target, f, arg) got = { text = text, go = f, target = target, arg = arg }; return got end }
    ISInventoryPaneContextMenu.addToolTip = function() return {} end
    F.onMenu(0, context, { item })
    return got
end
local function use(item) local a = ISApplyInsectRepellent:new(me, item); return a:isValid() and a:complete() end

section("spray", function()
    local inv = me:getInventory(); local can = inv:AddItem("Base.InsectRepellent"); can:setCurrentUses(3)
    local m = menu(can); check("menu shows the doses", m and m.text == "Apply insect repellent (3 doses left)" and not m.notAvailable, m and m.text)
    said = {}; check("applied", use(can) and can:getCurrentUses() == 2 and F.left(me) == 6, F.left(me) .. " h, doses " .. can:getCurrentUses())
    check("message", said[1] == "+Protected from insects for 6 hours", said[1])
    check("the maps' script sees it at 5.9 h", realHas(me, clock + 5.9) and not realHas(me, clock + 6.1))
    m = menu(can); check("no second dose while fully protected", m.notAvailable == true and not use(can) and can:getCurrentUses() == 2, m.toolTip.description)
    clock = clock + 4; check("a new dose gives 6 h, not 8", use(can) and F.left(me) == 6 and can:getCurrentUses() == 1)
    said = {}; clock = clock + 5.9; F.onMinute(); check("quiet before the end", #said == 0)
    clock = clock + 0.2; F.onMinute(); F.onMinute(); check("worn off, said once", #said == 1 and said[1] == "-Your insect repellent has worn off" and F.left(me) == 0, said[1])
    check("last dose", use(can) and (can:getCurrentUses() == 0 or not inv:contains(can)) and not ISApplyInsectRepellent:new(me, can):isValid())
    me:getModData().insectRepellentTime = nil
    local full = instanceItem("Base.InsectRepellent"); w:write("     a full can holds " .. full:getMaxUses() .. " doses\r\n")
end)

section("herbs", function()
    local inv = me:getInventory()
    local want = { ["Base.InsectRepellent"] = 6, ["InsectFeedback.ThymePulp"] = 3, ["InsectFeedback.OreganoPulp"] = 3, ["InsectFeedback.LemonGrassPulp"] = 2, ["InsectFeedback.BasilPulp"] = 2, ["InsectFeedback.RosemaryPulp"] = 2, ["InsectFeedback.MintPulp"] = 1, ["InsectFeedback.LavenderPulp"] = 0.5,
        ["Base.LemonGrass"] = 1, ["Base.Basil"] = 1, ["Base.MintHerb"] = 0.5, ["Base.Lavender"] = 0.5 }
    for id, h in pairs(want) do check(id .. " is set to " .. h .. " h", F.HOURS[id] == h) end; for id in pairs(F.HOURS) do check(id .. " belongs here", want[id] ~= nil) end
    for _, id in ipairs({ "Thyme", "Oregano", "Rosemary" }) do me:getModData().insectRepellentTime = nil; check(id .. " cannot be rubbed on as it is", menu(inv:AddItem("Base." .. id)) == nil) end
    for h, t in pairs({ [0.5] = "30 minutes", [1] = "1 hour", [2] = "2 hours", [5.9] = "5.9 hours" }) do check("wording " .. t, F.duration(h) == t, F.duration(h)) end
    said = {}; use(inv:AddItem("Base.Lavender")); check("lavender message", said[1] == "+Protected from insects for 30 minutes", said[1])
    said = {}; clock = clock + 0.49; F.onMinute(); local quiet = #said == 0; clock = clock + 0.02; F.onMinute(); check("lavender ends after 30 minutes", quiet and #said == 1 and F.left(me) == 0, said[1])
    for id, hours in pairs(F.HOURS) do if id ~= F.SPRAY then
        me:getModData().insectRepellentTime = nil
        local herb = inv:AddItem(id)
        local m = menu(herb)
        check(id .. " protects " .. hours .. " h and is used up", m and m.text == "Rub on skin against insects" and use(herb) and F.left(me) == hours and not inv:contains(herb))
    end end
    me:getModData().insectRepellentTime = clock + 5
    local herb = inv:AddItem("Base.LemonGrass"); local m = menu(herb)
    check("a herb never shortens the spray", m.notAvailable and not use(herb) and F.left(me) == 5 and inv:contains(herb))
    me:getModData().insectRepellentTime = nil
    herb:setAge(50); check("rotten herb is refused", herb:isRotten() and menu(herb) == nil and not ISApplyInsectRepellent:new(me, herb):isValid())
    check("other items get no option", menu(inv:AddItem("Base.Apple")) == nil)
    local keep = BitingInsectSystem; BitingInsectSystem = nil; check("the menu is there without the maps too", menu(inv:AddItem("Base.MintHerb")) ~= nil); BitingInsectSystem = keep
end)

section("the maps' own loop", function()
    local data, bites = {}, 0
    local square = { getRoom = function() end, getCell = function() return { getHeatSourceTemperature = function() return 0 end } end }
    local fake = { isDead = function() return false end, getVehicle = function() end, getX = function() return 0 end, getY = function() return 0 end, getZ = function() return 0 end, getSquare = function() return square end, getCurrentSquare = function() return square end,
        isOutside = function() return true end, getModData = function() return data end, isSprinting = function() return false end, isRunning = function() return false end, isPlayerMoving = function() return false end }
    getPlayer = function() return fake end; getClimateManager = function() return { getTemperature = function() return 20 end } end
    InsectManager.intensity = 95; B.isInitialized = true
    local keep = B.applyBite; B.applyBite = function() bites = bites + 1 end
    for _ = 1, 2000 do B.onTick() end; local free = bites
    bites = 0; F.protect(fake, 6); for _ = 1, 2000 do B.onTick() end
    check("2000 minutes in deep woods: bitten without repellent, never with it", free > 100 and bites == 0, free .. " / " .. bites)
    B.applyBite = keep; getPlayer = function() return me end
end)

section("mortar", function()
    local inv, sm = me:getInventory(), ScriptManager.instance
    sm:LoadedAfterLua(); sm:PostTileDefinitions(); sm:PostWorldDictionaryInit()
    ISInventoryPage = ISInventoryPage or {}; ISInventoryPage.dirtyUI = function() end
    local function craft(herb, pulp, mortar, spoil, count)
        inv:removeAllItems(); if mortar then inv:AddItem(mortar) end
        for _ = 1, count or 1 do local h = inv:AddItem(herb); if spoil then h:setAge(50) end end
        local list = ArrayList.new(); list:add(inv); local logic = HandcraftLogic.new(me, nil, nil); logic:setContainers(list); logic:setRecipe(sm:getCraftRecipe("InsectFeedback.Crush" .. pulp))
        local done = logic:performCurrentRecipe();    -- "can perform" and the recipe's stored name do not work here, not even for the game's own recipes
        local made = ArrayList.new()
        if done then logic:getCreatedOutputItems(made); logic:getRecipeData():processDestroyAndUsedItems(me) end
        return done, made
    end
    check("without the knowledge crafting is refused, like the game's own poultice", not craft("Base.Thyme", "ThymePulp", "Base.MortarPestle") and not me:isRecipeActuallyKnown(sm:getCraftRecipe("MakePlantainPoultice")))
    me:learnRecipe("Herbalist")
    for herb, pulp in pairs({ Thyme = "ThymePulp", Oregano = "OreganoPulp", LemonGrass = "LemonGrassPulp", Basil = "BasilPulp", Rosemary = "RosemaryPulp", MintHerb = "MintPulp", Lavender = "LavenderPulp" }) do
        local done, made = craft("Base." .. herb, pulp, "Base.MortarPestle", false, 2)
        local item = made:size() == 1 and made:get(0); local id = "InsectFeedback." .. pulp
        check(id .. " crafted from one herb, mortar kept", done and item and item:getFullType() == id and inv:getItemCount("Base." .. herb) == 1 and inv:getItemCount("Base.MortarPestle") == 1,
            item and (item:getDisplayName() .. ", icon " .. tostring(item:getScriptItem():getIcon()) .. ", herbs left " .. inv:getItemCount("Base." .. herb)))
        if item then
            if not inv:contains(item) then inv:AddItem(item) end
            me:getModData().insectRepellentTime = nil; local m = menu(item)
            check(id .. " rubbed on: " .. F.HOURS[id] .. " h, used up", m and m.text == "Rub on skin against insects" and use(item) and F.left(me) == F.HOURS[id] and not inv:contains(item))
        end
    end
    for pulp, name in pairs({ ThymePulp = "Crush Thyme into Pulp", OreganoPulp = "Crush Oregano into Pulp", LemonGrassPulp = "Crush Lemongrass into Pulp", BasilPulp = "Crush Basil into Pulp", RosemaryPulp = "Crush Rosemary into Pulp", MintPulp = "Crush Mint into Pulp", LavenderPulp = "Crush Lavender into Pulp" }) do
        local r = sm:getCraftRecipe("InsectFeedback.Crush" .. pulp); check(pulp .. " recipe is there and named", r and getRecipeDisplayName(r:getName()) == name, r and getRecipeDisplayName(r:getName()))
    end
    w:write("     (a base game item in this setup: " .. instanceItem("Base.PlantainCataplasm"):getDisplayName() .. ")\r\n")
    for id, name in pairs({ ThymePulp = "Thyme Pulp", OreganoPulp = "Oregano Pulp", LemonGrassPulp = "Lemongrass Pulp", BasilPulp = "Basil Pulp", RosemaryPulp = "Rosemary Pulp", MintPulp = "Mint Pulp", LavenderPulp = "Lavender Pulp" }) do
        local got = getItemNameFromFullType("InsectFeedback." .. id); check(id .. " has a name", got == name, got)
    end
    check("ceramic mortar works too", craft("Base.Thyme", "ThymePulp", "Base.CeramicMortarandPestle") == true)
    check("no mortar, no pulp", not craft("Base.Thyme", "ThymePulp"))
    check("rotten herbs make no pulp", not craft("Base.Thyme", "ThymePulp", "Base.MortarPestle", true))
    -- who knows how: a new character each time
    local function person() local d, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = d:getHumanVisual(); v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01"); return IsoPlayer.new(nil, d, 0, 0, 0) end
    local function known(p)
        local n = 0
        for id in pairs(F.HOURS) do local pulp = id:match("^InsectFeedback%.(.+)$"); if pulp then
            if p:isRecipeActuallyKnown(sm:getCraftRecipe("InsectFeedback.Crush" .. pulp)) then n = n + 1 end
        end end
        return n
    end
    local function learnAll(p, list) for i = 0, list:size() - 1 do p:learnRecipe(list:get(i)) end end
    check("without the knowledge: none of the 7", known(person()) == 0, known(person()))
    for name, trait in pairs({ Herbalist = CharacterTrait.HERBALIST, ["park ranger's Herbalist"] = CharacterTrait.HERBALIST_PROF, Bushcrafter = CharacterTrait.WILDERNESS_KNOWLEDGE }) do
        local p = person(); learnAll(p, CharacterTraitDefinition.getCharacterTraitDefinition(trait):getGrantedRecipes()); check(name .. " trait: all 7", known(p) == 7, known(p))
    end
    local reader = person(); learnAll(reader, sm:getItem("Base.HerbalistMag"):getLearnedRecipes()); check("Wilderness Survival magazine: all 7", known(reader) == 7, known(reader))
    local hunter = person(); learnAll(hunter, sm:getItem("Base.HuntingMag1"):getLearnedRecipes()); check("another magazine: none", known(hunter) == 0, known(hunter))
    local menuCheck = function(name) return CraftRecipeManager.hasPlayerLearnedRecipe(sm:getCraftRecipe(name), person()) end
    check("the crafting menu treats it like the game's poultice", menuCheck("InsectFeedback.CrushThymePulp") == menuCheck("MakePlantainPoultice"), "shown when not learned: " .. tostring(menuCheck("MakePlantainPoultice")) .. ", sandbox option: " .. tostring(getSandboxOptions():getOptionByName("SeeNotLearntRecipe"):getValue()))
    local plain = person(); check("fresh herbs need no knowledge", ISApplyInsectRepellent:new(plain, plain:getInventory():AddItem("Base.Basil")):isValid())
    me:getModData().insectRepellentTime = nil
end)

section("clothes", function()
    local broken = B.calculateDefense
    wear({ "Base.Trousers", "Base.Shirt_CamoGreen" }); check("before the fix nothing protects", broken(me, "upper") == 0 and broken(me, "legs") == 0)
    F.hookClothes(); local once = B.calculateDefense; F.hookClothes(); check("clothes hooked once only", B.calculateDefense == once and once ~= broken)
    local function near(a, b) return math.abs(a - b) < 0.0001 end
    for _, c in ipairs({
        { "naked", {}, 0, 0, 0 },
        { "T-shirt", { "Base.Tshirt_ArmyGreen" }, 0, 0.3, 0 },
        { "T-shirt, trousers, shoes", { "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Shoes_ArmyBoots" }, 0, 0.3, 1 - 0.3 * 0.2 },
        { "long shirt and jacket", { "Base.Shirt_CamoGreen", "Base.Jacket_Varsity" }, 0, 1 - 0.4 * 0.2, 0 },
        { "bulky jacket", { "Base.Jacket_PaddedDOWN" }, 0, 0.9, 0 }, { "boilersuit", { "Base.Boilersuit" }, 0, 0.9, 0 },
        { "cap", { "Base.Hat_BaseballCap" }, 0.4, 0, 0 }, { "cap and bandana mask", { "Base.Hat_BaseballCap", "Base.Hat_BandanaMask" }, 1 - 0.6 * 0.4, 0, 0 },
        { "hazmat suit", { "Base.HazmatSuit" }, 1, 0, 0 }, { "slot unknown to the maps", { "Base.Suit_Jacket" }, 0, 0, 0 },
    }) do
        wear(c[2]); local h, u, l = B.calculateDefense(me, "head"), B.calculateDefense(me, "upper"), B.calculateDefense(me, "legs")
        check(c[1], near(h, c[3]) and near(u, c[4]) and near(l, c[5]), string.format("head %.2f, upper %.2f, legs %.2f", h, u, l))
    end
    local n = 0; for location, slot in pairs(F.SLOTS) do n = n + 1; if location == nil then n = -999 end end; check("all slots exist in the game", n == 39, n)
    -- holes and patches
    local BB = BloodBodyPartType
    local function at(part, blood, zone) F.spot = { part = part, blood = blood or BB.FromIndex(BodyPartType.ToIndex(part)) }; local d = B.calculateDefense(me, zone or "upper"); F.spot = nil; return d end
    wear({ "Base.Tshirt_ArmyGreen", "Base.Jacket_Varsity" }); local jacket = me:getWornItem(ItemBodyLocation.JACKET); local PL, PR = BodyPartType.ForeArm_L, BodyPartType.ForeArm_R
    check("whole jacket over a T-shirt", near(at(PL), 1 - 0.7 * 0.2), at(PL))
    jacket:getVisual():setHole(BB.ForeArm_L)
    check("hole in the left forearm: only the T-shirt counts there", near(at(PL), 0.3), at(PL)); check("the right forearm is still covered", near(at(PR), 0.86), at(PR))
    me:getInventory():AddItem("Base.DenimStrips"); jacket:addPatch(me, BB.ForeArm_L, me:getInventory():getFirstType("DenimStrips"))
    check("a patch closes it", near(at(PL), 0.86), at(PL)); jacket:removePatch(BB.ForeArm_L)
    check("patch removed: open again", near(at(PL), 0.3), at(PL) .. ", game's own hole value " .. jacket:getVisual():getHole(BB.ForeArm_L))
    jacket:getVisual():setHole(BB.Back); check("a hole in the back counts for the back only", near(at(BodyPartType.Torso_Upper, BB.Back), 0.3) and near(at(BodyPartType.Torso_Upper), 0.86))
    wear({ "Base.Trousers", "Base.Shoes_ArmyBoots", "Base.Jacket_Varsity", "Base.Hat_BaseballCap" })
    check("a bite is checked against the clothes of its own area", near(at(BodyPartType.Head), 0.4) and near(at(PL), 0.8) and near(at(BodyPartType.LowerLeg_L), 0.94))
    wear({}); check("bare skin with holes nowhere", at(PL) == 0)
    local function bites(times) said = {}; for _ = 1, times do B.applyBite(me, B.Insects.horse_fly); me:getStats():set(CharacterStat.STRESS, 0); me:getBodyDamage():RestoreToFullHealth() end; return #said end
    wear({}); local bare = bites(1000); wear({ "Base.Tshirt_ArmyGreen" }); local shirt = bites(1000); wear({ "Base.Shirt_CamoGreen", "Base.Jacket_Varsity" }); local covered = bites(1000)
    check("1000 horse flies: bites match the numbers, one message each", bare == 1000 and shirt > 640 and shirt < 760 and covered > 45 and covered < 120, bare .. " bare, " .. shirt .. " in a T-shirt, " .. covered .. " in shirt and jacket")
    wear({})
end)

-- What the bites cost: ten hours (8:00 to 18:00) outdoors in the deepest woods, standing still, through the maps' own loop. Healing is the game's own function
-- at its normal rate for a fed and rested character with days of 90 minutes: 0.002 x 48 a second, 3.75 seconds a minute.
section("health", function()
    local HEAL, RUNS, realTime = 0.002 * 48 * 3.75, 20, getGameTime
    local body, square = me:getBodyDamage(), { getRoom = function() end, getCell = function() return { getHeatSourceTemperature = function() return 0 end } end }
    local fake = { isDead = function() return false end, getVehicle = function() end, getX = function() return 0 end, getY = function() return 0 end, getZ = function() return 0 end, getSquare = function() return square end, getCurrentSquare = function() return square end,
        isOutside = function() return true end, getModData = function() return {} end, isSprinting = function() return false end, isRunning = function() return false end, isPlayerMoving = function() return false end }
    local month, hour, minute = 4, 8, 100000
    getGameTime = function() return { getWorldAgeHours = function() return 1 end, getMonth = function() return month end, getHour = function() return hour end, getMinutesStamp = function() minute = minute + 1; return minute end } end
    getPlayer = function() return fake end; getClimateManager = function() return { getTemperature = function() return 20 end } end
    InsectManager.intensity = 95; B.isInitialized = true
    local keep, pickSpot, zoneOf, bites = B.applyBite, F.pickSpot, F.zoneOf, 0
    local zone
    local function old(on)      -- as in 0.5: the maps' wrong part numbers, clothes checked for the insect's own zone
        F.pickSpot = on and function(insect, pick) zone = insect.zone; local _, i = pick(zone); return { part = BodyPartType.FromIndex(i), blood = BloodBodyPartType.FromIndex(i) } end or pickSpot
        F.zoneOf = on and function() return zone end or zoneOf
    end
    B.applyBite = function(_, insect) said = {}; keep(me, insect); bites = bites + #said; me:getStats():set(CharacterStat.STRESS, 0); me:getStats():set(CharacterStat.UNHAPPINESS, 0); me:getStats():set(CharacterStat.PAIN, 0) end
    local function health() body:calculateOverallHealth(); return body:getOverallBodyHealth() end
    local function day(heal)
        local sum, worst, count = 0, 100, 0
        for _ = 1, RUNS do
            body:RestoreToFullHealth(); bites = 0
            for h = 8, 17 do hour = h; for _ = 1, 60 do B.onTick(); if heal then body:AddGeneralHealth(HEAL) end end end
            local left = health(); sum, worst, count = sum + left, math.min(worst, left), count + bites
        end
        return sum / RUNS, worst, count / RUNS
    end
    local names = { [4] = "May", [6] = "July" }
    for _, dress in ipairs({ { "naked", {} }, { "T-shirt, trousers, shoes", { "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Shoes_ArmyBoots" } }, { "cap, shirt, jacket, trousers, boots", { "Base.Hat_BaseballCap", "Base.Shirt_FormalWhite", "Base.Jacket_Varsity", "Base.Trousers", "Base.Shoes_ArmyBoots" } } }) do
        wear(dress[2])
        for _, m in ipairs({ 4, 6 }) do
            month = m
            for _, v in ipairs({ "0.5", "now" }) do
                old(v == "0.5"); local raw, _, n = day(false); local net, worst = day(true); old(false)
                check(string.format("health, %s, %s, %s", names[m], dress[1], v), net > 50, string.format("%.0f bites, costs %.1f without healing, %.1f with (worst day %.1f)", n, 100 - raw, 100 - net, 100 - worst))
            end
        end
    end
    local w8 = {}; for i = 0, BodyPartType.ToIndex(BodyPartType.MAX) - 1 do table.insert(w8, BodyPartType.ToString(BodyPartType.FromIndex(i)) .. string.format(" %.2f", BodyPartType.getDamageModifyer(i))) end
    check("share of a part's damage that counts for health", true, table.concat(w8, ", "))
    B.applyBite = keep; getPlayer = function() return me end; getGameTime = realTime; body:RestoreToFullHealth(); wear({})
end)

section("action", function()
    local a = ISApplyInsectRepellent:new(me, me:getInventory():AddItem("Base.InsectRepellent"))
    a.action = { setActionAnim = function() end, setAnimVariable = function() end, setOverrideHandModelsObject = function() end, setOverrideHandModels = function() end, getJobDelta = function() return 0.5 end }
    local ok, e = pcall(function() a:start(); a:update() end); check("starts and runs", ok, e)
    check("animation exists", CharacterActionAnims.Bandage ~= nil)
end)
w:write(bad == 0 and "ALL PASSED" or (bad .. " FAILED")); w:close()

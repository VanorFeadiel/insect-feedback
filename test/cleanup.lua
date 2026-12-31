-- The cleanup mod, with the main mod gone (PART "cleanup") and, against the mod list, still on ("both").
local w = getFileWriter("ki_test.txt", true, false)
local bad = 0
local function check(name, ok, extra) if not ok then bad = bad + 1 end; w:write((ok and "PASS " or "FAIL ") .. name .. (extra ~= nil and ("  " .. tostring(extra)) or "") .. "\r\n") end
local ok, err = pcall(function()
    IsoCell.new(10, 10)
    local desc, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = desc:getHumanVisual()
    v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01")
    local me = IsoPlayer.new(nil, desc, 0, 0, 0); getPlayer = function() return me end
    local C, stats, th, moodles = KnoxInsectsCleanup, me:getStats(), me:getBodyDamage():getThermoregulator(), me:getMoodles()
    check("main mod " .. (PART == "both" and "on" or "gone"), (KnoxInsects ~= nil) == (PART == "both"))
    local shown, removed, realTell, realBox = {}, 0, C.tell, ISModalDialog
    local events = Events; Events = setmetatable({ EveryOneMinute = { Remove = function(f) if f == C.once then removed = removed + 1 end end } }, { __index = events })
    -- the real box function, with a stand-in for the window
    local box = { initialise = function() end, addToUIManager = function() end, getWidth = function() return 400 end, getHeight = function() return 150 end, setX = function(_, x) check("box in the middle", x == 760) end, setY = function() end }; ISModalDialog = { new = function(_, x, y, wide, high, text) table.insert(shown, text); return box end }
    getCore = function() return { getScreenWidth = function() return 1920 end, getScreenHeight = function() return 1080 end } end
    local function ill() me:getModData().KnoxInsects = { ticks = { { part = 1, since = 0 } }, welts = {}, grass = 5, fever = { start = 0, treated = 0, said = true } }; me:getModData().insectRepellentTime = 77; me:getModData().Other = "x"; stats:set(CharacterStat.SICKNESS, 0.6) end
    for _, key in ipairs({ "IGUI_KIC_Done", "IGUI_KIC_Nothing" }) do local longest, text = 0, getText(key):gsub("\\n", "\n") .. "\n"; for line in text:gmatch("([^\n]*)\n") do longest = math.max(longest, #line) end; check(key .. ": lines of at most 90 letters", longest > 20 and longest <= 90, longest) end
    if PART == "cleanup" then
    ill(); th:update(); moodles:Update(); check("before: stuck fever", moodles:getMoodleLevel(MoodleType.SICK) == 2 and th:getSetPoint() > 38, th:getSetPoint())
    C.once(); th:update(); moodles:Update(); check("after: no fever, normal temperature aimed for", stats:get(CharacterStat.SICKNESS) == 0 and moodles:getMoodleLevel(MoodleType.SICK) == 0 and th:getSetPoint() == 37, th:getSetPoint())
    check("its data is gone, that of others is not", me:getModData().KnoxInsects == nil and me:getModData().insectRepellentTime == 77 and me:getModData().Other == "x")
    check("said once, and it stops itself", #shown == 1 and removed == 1 and shown[1] == getText("IGUI_KIC_Done") and shown[1]:find("free of Knox") ~= nil, shown[1])
    stats:set(CharacterStat.SICKNESS, 0.3); C.once(); check("nothing to clean: says so, leaves another mod's value alone", shown[2] == getText("IGUI_KIC_Nothing") and math.abs(stats:get(CharacterStat.SICKNESS) - 0.3) < 0.001, shown[2])
    me:getModData().KnoxInsects = { ticks = {}, welts = {} }; C.once(); check("data without a fever: the value is not touched either", me:getModData().KnoxInsects == nil and math.abs(stats:get(CharacterStat.SICKNESS) - 0.3) < 0.001)
    stats:set(CharacterStat.SICKNESS, 0)
    else
        ill(); C.once(); check("main mod still on: cures nothing, says nothing, stops itself", stats:get(CharacterStat.SICKNESS) > 0.59 and me:getModData().KnoxInsects.fever ~= nil and #me:getModData().KnoxInsects.ticks == 1 and #shown == 0 and removed == 1)
    end
    Events = events
end)
if not ok then bad = bad + 1; w:write("FAIL stopped: " .. tostring(err) .. "\r\n") end
w:write(bad == 0 and "ALL PASSED\r\n" or (bad .. " FAILED\r\n")); w:close()

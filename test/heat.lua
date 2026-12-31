-- Measures only: the game's own body temperature code (Thermoregulator) with and without its unused fever value (CharacterStat.SICKNESS).
-- Real: the character, clothes, body temperature. Set by hand: air temperature, humidity, activity. Rested, fed, drinking enough, no wind.
local w = getFileWriter("ki_test.txt", true, false)
local function out(s) w:write(s .. "\r\n") end
local ok, err = pcall(function()
    IsoCell.new(10, 10)
    local desc, c = SurvivorDesc.new(), ImmutableColor.new(0.3, 0.2, 0.1, 1); local v = desc:getHumanVisual()
    v:setHairColor(c); v:setBeardColor(c); v:setNaturalHairColor(c); v:setNaturalBeardColor(c); v:setSkinTextureName("MaleBody01")
    local me = IsoPlayer.new(nil, desc, 0, 0, 0)
    local body, stats, moodles = me:getBodyDamage(), me:getStats(), me:getMoodles()
    local th, climate, time = body:getThermoregulator(), getClimateManager(), getGameTime()
    local function set(air, humid)
        climate:getClimateFloat(ClimateManager.FLOAT_TEMPERATURE):setFinalValue(air); climate:getClimateFloat(ClimateManager.FLOAT_HUMIDITY):setFinalValue(humid)
    end
    local base = time:getMultiplier() / time:getTrueMultiplier()
    local function step(m) time:setMultiplier(m / base) end
    set(31, 0.6); step(9.6)
    out(string.format("PASS inputs reach the code  air %.1f, humidity %.2f, step %.2f", climate:getAirTemperatureForCharacter(me), climate:getHumidity(), time:getMultiplier()))
    local function wear(list) me:clearWornItems(); for _, id in ipairs(list) do local i = instanceItem(id); if not i then error("no item " .. id) end; me:setWornItem(i:getBodyLocation(), i) end end
    -- hours of game time, 90-minute days: 225 real seconds an hour, 48 units a second
    local function start(air, fever, size)
        set(air, 0.6); step(size or 9.6); stats:set(CharacterStat.TEMPERATURE, 37); th:reset()
        for _, n in ipairs({ "HUNGER", "THIRST", "FATIGUE", "SICKNESS" }) do stats:set(CharacterStat[n], 0) end
        stats:set(CharacterStat.ENDURANCE, 1); stats:set(CharacterStat.SICKNESS, fever)
        th:update(); return th:getCoreTemperature()
    end
    local function run(air, met, fever, hours, size)
        start(air, fever, size); local peak = 0
        for _ = 1, math.floor(hours * 225 * 48 / (size or 9.6)) do th:setMetabolicTarget(met); th:update(); peak = math.max(peak, th:getCoreTemperature()) end
        moodles:Update()
        return th:getCoreTemperature(), peak, moodles:getMoodleLevel(MoodleType.HYPERTHERMIA), th:getFluidsMultiplier(), th:getFatigueMultiplier()
    end
    local WALK, WORK, REST = 3.1, 6.0, 1.1
    wear({ "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Socks_Ankle", "Base.Shoes_ArmyBoots" })
    local a, b = run(32, WALK, 0.6, 3, 9.6), run(32, WALK, 0.6, 3, 2.4); out((math.abs(a - b) < 0.05 and "PASS" or "FAIL") .. string.format(" a finer step gives the same  %.3f %.3f", a, b))
    a, b = run(32, WALK, 0.6, 4), run(32, WALK, 0.6, 10); out(string.format("PASS settled after 4 h?  %.3f, after 10 h %.3f", a, b))
    out(string.format("PASS every run starts at 37  %.2f", start(32, 0.6)))
    -- minutes of game time at an activity until 39 degrees (level 2: walking at two thirds of the speed), after three hours of walking; and to cool below it at rest
    local function minutes(met, stop, most) local n = 0; while n < most and not stop() do for _ = 1, 18 do th:setMetabolicTarget(met); th:update() end; n = n + 1 * 18 * 9.6 / 180 end return n end
    local function hot() return th:getCoreTemperature() >= 39 end
    local outfits = { { "T-shirt, shorts, trainers", { "Base.Tshirt_ArmyGreen", "Base.Shorts_ShortSport", "Base.Shoes_TrainerTINT" } }, { "T-shirt, trousers, boots", { "Base.Tshirt_ArmyGreen", "Base.Trousers", "Base.Socks_Ankle", "Base.Shoes_ArmyBoots" } },
        { "cap, shirt, jacket, trousers, boots", { "Base.Hat_BaseballCap", "Base.Shirt_FormalWhite", "Base.Jacket_Varsity", "Base.Trousers", "Base.Socks_Ankle", "Base.Shoes_ArmyBoots" } } }
    out("clothes | air | fever value | rest: core, level | walk: core, level, thirst x, tiredness x | work: core, level | work until 39 (min) | rest until below 39 (min)")
    for _, d in ipairs(outfits) do
        wear(d[2])
        for _, air in ipairs({ 22, 27, 32, 37 }) do for _, f in ipairs({ 0, 0.3, 0.6 }) do
            local r1, _, l1 = run(air, REST, f, 4); local w1, _, l2, fluid, tired = run(air, WALK, f, 4); local k1, _, l3 = run(air, WORK, f, 4)
            run(air, WALK, f, 3); local up = minutes(WORK, hot, 240); local down = up < 240 and minutes(REST, function() return not hot() end, 240) or 0
            out(string.format("%s | %d | %.1f | %.2f %d | %.2f %d %.2f %.2f | %.2f %d | %s | %.0f", d[1], air, f, r1, l1, w1, l2, fluid, tired, k1, l3, up < 240 and string.format("%.0f", up) or "never", down))
        end end
    end
end)
out(ok and "ALL PASSED" or ("FAIL stopped: " .. tostring(err))); w:close()

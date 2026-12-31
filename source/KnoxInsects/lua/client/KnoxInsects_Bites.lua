-- The loop: once a minute of game time it looks at the season, the hour, the weather and the place, and lets things bite.
require "KnoxInsects/KnoxInsects_Core"
local K = KnoxInsects

-- One of the three Acadian Odyssey maps is on: it has flying insects of its own, and only ticks and chiggers are added.
function K.mapHasInsects() return BitingInsectSystem ~= nil end

-- How much of the bites a garment stops, between thin cloth and thick leather.
function K.strength(item, spot)
    local s = math.min(0.95, 0.5 + 0.5 * item:getInsulation() + item:getScratchDefense() / 100)
    if spot.text and item:getBodyLocation() == ItemBodyLocation.HAT then s = s / 3 end      -- a cap does little behind the ears
    return s
end

-- Hats and scarves often have no covered parts in the game's lists: then the place they are worn counts.
local WORN_ON = {
    [ItemBodyLocation.HAT] = BloodBodyPartType.Head, [ItemBodyLocation.FULL_HAT] = BloodBodyPartType.Head, [ItemBodyLocation.MASK_FULL] = BloodBodyPartType.Head,
    [ItemBodyLocation.SCARF] = BloodBodyPartType.Neck,
}
function K.covers(item, blood)
    local parts = item:getCoveredParts()
    if parts and not parts:isEmpty() then return parts:contains(blood) end
    return WORN_ON[item:getBodyLocation()] == blood
end

-- Chance that clothes stop a bite at a spot: only garments that cover it, and have no open hole there.
function K.defense(player, spot)
    local worn, pass = player:getWornItems(), 1
    for i = 0, worn and worn:size() - 1 or -1 do
        local item = worn:get(i):getItem()
        if instanceof(item, "Clothing") and K.covers(item, spot.blood) and not InsectFeedback.hasHole(item, spot.blood) then
            pass = pass * (1 - K.strength(item, spot))
        end
    end
    return 1 - pass
end

function K.stopped(player, spot) return ZombRandFloat(0, 1) < K.defense(player, spot) end

local function isWater(x, y)
    local square = getCell():getGridSquare(x, y, 0)
    local floor = square and square:getFloor()
    return floor ~= nil and floor:hasProperty(IsoFlagType.water)
end

-- Water within 20 squares, looked for again only after 8 squares.
function K.nearWater(player)
    local x, y, last = math.floor(player:getX()), math.floor(player:getY()), K.water
    if last and math.abs(x - last.x) < 8 and math.abs(y - last.y) < 8 then return last.found end
    K.water = { x = x, y = y, found = false }
    for dx = -20, 20, 5 do
        for dy = -20, 20, 5 do
            if isWater(x + dx, y + dy) then K.water.found = true return true end
        end
    end
    return false
end

-- Grass, earth and brush, as against roads and floors.
function K.onGrass(square)
    local floor = square:getFloor()
    local sprite = floor and floor:getSprite()
    local name = sprite and sprite:getName()
    return name ~= nil and name:find("blends_natural", 1, true) == 1
end

function K.byFire(player, square)
    return square:getCell():getHeatSourceTemperature(math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())) > 5
end

function K.bite(player, insect)
    local F = InsectFeedback
    local spot = K.pick(K.SPOTS[insect.name] or F.MOSQUITO)
    if K.stopped(player, spot) then return end
    local stats = player:getStats()
    stats:add(CharacterStat.STRESS, insect.stress)
    stats:add(CharacterStat.UNHAPPINESS, 0.2)
    player:getBodyDamage():applyDamageFromWeapon(BodyPartType.ToIndex(spot.part), insect.damage, 0, insect.pain)
    HaloTextHelper.addBadText(player, F.message(insect, spot))
end

-- bites an hour, before clothes; 0 when this insect does not fly now
function K.flyingRate(insect, month, hour, place, water, moving)
    if insect.onlyWater and not water then return 0 end
    return insect.rate * insect.season[month] * K.hourShare(insect.time, hour) * (insect.anywhere and 1 or K.PLACES[place] or K.ELSEWHERE)
        * (water and insect.water or 1) * (moving and insect.moving or 1)
end

local function happens(perHour) return perHour > 0 and ZombRandFloat(0, 1) < perHour * K.rate() / 60 end

function K.onMinute()
    local player = getPlayer()
    if not player or player:isDead() then return end
    K.body(player)              -- what is on or in the body goes on everywhere (KnoxInsects_Ticks.lua)
    local square = player:getCurrentSquare()
    if not square or player:getVehicle() or not player:isOutside() or getClimateManager():getTemperature() < 10 then return end
    local zone = square:getZone()
    local place, moving, time = zone and zone:getType(), player:isPlayerMoving(), getGameTime()
    local month, hour = time:getMonth() + 1, time:getHour()
    local grass = moving and K.GRASS[place] and K.onGrass(square) and K.GRASS[place] or 0
    if grass > 0 then K.data(player).grass = K.now() end
    if InsectFeedback.left(player) > 0 then return end      -- repellent works against all of them
    if happens(K.TICK.rate * K.TICK.season[month] * grass) then K.tickClimbs(player) end
    if happens(K.CHIGGER.rate * K.CHIGGER.season[month] * grass) then K.chiggersClimb(player) end
    if K.mapHasInsects() or RainManager.isRaining() or K.byFire(player, square) then return end
    local water = K.nearWater(player)
    for _, insect in ipairs(K.FLYING) do
        if happens(K.flyingRate(insect, month, hour, place, water, moving)) then K.bite(player, insect) return end
    end
end

Events.EveryOneMinute.Add(K.onMinute)

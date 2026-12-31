-- Ticks, chiggers and the fever: what they do once they are on you.
require "KnoxInsects/KnoxInsects_Core"
local K = KnoxInsects

local function between(range) return range[1] + ZombRandFloat(0, 1) * (range[2] - range[1]) end
local function say(player, text) HaloTextHelper.addBadText(player, text) end

-- Both climb on at the shoes and lower legs: clothes count there.
local function climbs(player)
    local parts = { BodyPartType.LowerLeg_L, BodyPartType.LowerLeg_R, BodyPartType.Foot_L, BodyPartType.Foot_R }
    return not K.stopped(player, K.spot(parts[ZombRand(4) + 1]))
end

-- says nothing: you have to look
function K.tickClimbs(player)
    if not climbs(player) then return false end
    local spot = K.pick(K.SPOTS.Tick)
    table.insert(K.data(player).ticks, { part = BodyPartType.ToIndex(spot.part), text = spot.text, back = spot.blood == BloodBodyPartType.Back, since = K.now(), found = false })
    return true
end

function K.chiggersClimb(player)
    if not climbs(player) then return false end
    local spot, itch = K.pick(K.SPOTS.Chigger), K.now() + between(K.ITCH_AFTER)
    table.insert(K.data(player).welts, { part = BodyPartType.ToIndex(spot.part), itch = itch, stop = itch + K.ITCH_LASTS, said = false })
    return true
end

-- A tick has let go or was pulled out: is there a fever to come?
function K.tickOff(player, tick, clean)
    local data = K.data(player)
    for i, t in ipairs(data.ticks) do if t == tick then table.remove(data.ticks, i) break end end
    if data.fever or not K.feverOn() then return end
    if ZombRandFloat(0, 1) < K.feverChance(K.now() - tick.since, clean) then
        data.fever = { start = math.max(K.now() + 12, tick.since + between(K.FEVER_AFTER)), treated = 0 }
    end
end

-- Looking yourself over. The places you cannot see are easy to miss. Returns the ticks that were not known before.
function K.search(player)
    local new = {}
    for _, tick in ipairs(K.data(player).ticks) do
        local hidden = tick.text or tick.back
        if not tick.found and ZombRandFloat(0, 1) < (hidden and 0.6 or 0.95) then
            tick.found = true
            table.insert(new, tick)
        end
    end
    return new
end

local function ticks(player, now)
    local gone = {}
    for _, tick in ipairs(K.data(player).ticks) do
        local hours = now - tick.since
        if hours >= K.TICK_DROPS then
            table.insert(gone, tick)
        elseif not tick.found and hours > 24 and ZombRandFloat(0, 1) < 0.02 / 60 then       -- fat enough to be felt
            tick.found = true
            say(player, getText("IGUI_KI_TickFelt", K.where(tick.part, tick.text)))
        end
    end
    for _, tick in ipairs(gone) do K.tickOff(player, tick, true) end
end

local function welts(player, now)
    local list, itching = K.data(player).welts, false
    for i = #list, 1, -1 do
        local w = list[i]
        if now >= w.stop then
            table.remove(list, i)
        elseif now >= w.itch then
            itching = true
            if not w.said then w.said = true say(player, getText("IGUI_KI_Chiggers", K.where(w.part))) end
        end
    end
    if itching then player:getStats():add(CharacterStat.STRESS, 0.04 / 60) end      -- however many: an itch is an itch
end

-- The fever is the game's own, which nothing in the base game uses: CharacterStat.SICKNESS, 0 to 1. It raises the temperature the body aims for by
-- up to 2 degrees and shows as sickness. It is not the zombie infection, which has values of its own.
function K.feverLevel(fever, now)
    local hours = now - fever.start
    if hours < 0 then return 0 end
    local level = math.min(1, hours / 24, (K.FEVER_LASTS - hours) / 24)
    return math.max(0, K.FEVER_PEAK * math.min(level, 1 - fever.treated / K.FEVER_CURE))
end

-- Other sickness (bad food, corpses) counts on the same scale and the game adds the two up: only what is missing to the fever's level is set.
local function setFever(player, level)
    player:getStats():set(CharacterStat.SICKNESS, math.max(0, level - player:getBodyDamage():getApparentInfectionLevel()) / 100)
end

local function endFever(player)
    K.data(player).fever = nil
    player:getStats():set(CharacterStat.SICKNESS, 0)        -- the game never lowers it by itself
end

local function fever(player, now)
    local data = K.data(player)
    local f = data.fever
    if not f then return end
    if not K.feverOn() then endFever(player) return end
    -- the game counts down how long an antibiotic works; when that jumps up, one was taken
    local power = player:getReduceInfectionPower()
    if power > (f.power or 0) and now >= f.start then f.pill = now + K.FEVER_PILL end
    f.power = power
    if now < f.start then return end
    if not f.said then f.said = true say(player, getText("IGUI_KI_Fever")) end
    if f.pill and now < f.pill then f.treated = f.treated + 1 / 60 end
    if f.treated >= K.FEVER_CURE or now >= f.start + K.FEVER_LASTS then
        endFever(player)
        HaloTextHelper.addGoodText(player, getText("IGUI_KI_FeverGone"))
        return
    end
    if getTimestampMs() < (K.leaving or 0) then return end
    setFever(player, K.feverLevel(f, now))
end

-- The game saves that value with the character, and would keep it for ever if the mod were taken out during a fever. So it is cleared when you
-- quit; the fever itself is in the mod's own data and is back a minute of game time after loading.
function K.leave()
    local player = getSpecificPlayer(0)
    if not player or not K.data(player).fever then return end
    K.leaving = getTimestampMs() + 5000
    player:getStats():set(CharacterStat.SICKNESS, 0)
end

if MainScreen and MainScreen.quitToDesktop and MainScreen.onMenuItemMouseDownMainMenu then
    local quit, click = MainScreen.quitToDesktop, MainScreen.onMenuItemMouseDownMainMenu
    function MainScreen:quitToDesktop() K.leave() return quit(self) end
    MainScreen.onMenuItemMouseDownMainMenu = function(item, ...)
        if item.internal == "EXIT" and MainScreen.instance and MainScreen.instance.inGame then K.leave() end
        return click(item, ...)
    end
end

function K.body(player)
    local now = K.now()
    ticks(player, now)
    welts(player, now)
    fever(player, now)
end

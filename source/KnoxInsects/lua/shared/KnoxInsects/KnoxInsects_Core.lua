-- Who bites when and where. All the numbers of the mod are here.
KnoxInsects = KnoxInsects or {}
local K = KnoxInsects
local P = BodyPartType

-- rate: bites an hour on bare skin at the best time in the best place. season: share of that for each month, January first.
-- damage: to the part that is bitten, out of 100.
K.FLYING = {
    { name = "Mosquito",     rate = 4.0,  season = { 0, 0, 0, 0.2, 0.5, 0.8, 1, 1, 0.6, 0.2, 0, 0 }, time = "dusk", water = 1.6, moving = 0.6, damage = 0.2, pain = 2, stress = 0.02 },
    { name = "Deer Fly",     rate = 1.0,  season = { 0, 0, 0, 0, 0.3, 1, 0.8, 0.4, 0, 0, 0, 0 },     time = "day",  water = 1.5, moving = 1.3, damage = 0.8, pain = 12, stress = 0.04 },
    { name = "Horse Fly",    rate = 0.5,  season = { 0, 0, 0, 0, 0.2, 0.6, 1, 0.8, 0.2, 0, 0, 0 },   time = "day",  water = 1.5, moving = 1.3, damage = 1.2, pain = 20, stress = 0.05 },
    { name = "Black Fly",    rate = 2.0,  season = { 0, 0, 0, 1, 0.6, 0, 0, 0, 0, 0, 0, 0 },         time = "day",  onlyWater = true, moving = 0.8, damage = 0.5, pain = 6, stress = 0.03 },
    { name = "Yellowjacket", rate = 0.05, season = { 0, 0, 0, 0, 0, 0.2, 0.4, 0.8, 1, 0.6, 0, 0 },   time = "day",  anywhere = true, moving = 1, damage = 3, pain = 45, stress = 0.1 },
}
-- only while walking through grass and brush
K.TICK    = { rate = 0.8, season = { 0, 0, 0.4, 0.8, 1, 1, 0.8, 0.6, 0.4, 0, 0, 0 } }
K.CHIGGER = { rate = 0.4, season = { 0, 0, 0, 0.3, 1, 0.7, 0.7, 1, 0.9, 0.2, 0, 0 } }

-- the game's own names of places ("Vegitation" is how it spells it)
K.PLACES = { DeepForest = 1, Forest = 0.8, Vegitation = 0.5, FarmLand = 0.4, Farm = 0.4, Ranch = 0.4, TrailerPark = 0.3, TownZone = 0.2 }
K.GRASS  = { DeepForest = 1, Forest = 1, Vegitation = 0.8, FarmLand = 0.4, Farm = 0.3, Ranch = 0.4 }
K.ELSEWHERE = 0.3

-- share of the rate for an hour of the day
function K.hourShare(time, hour)
    if time == "day" then return hour >= 8 and hour < 19 and 1 or 0 end
    if hour >= 19 and hour < 23 or hour >= 5 and hour < 7 then return 1 end     -- dusk and dawn
    return (hour >= 23 or hour < 5) and 0.5 or 0.35
end

-- where they bite: part, weight (each list adds up to 100), own text. Mosquitoes use F.MOSQUITO (InsectFeedback_Common.lua).
local upper = { { P.Head, 25 }, { P.Neck, 20 }, { P.Torso_Upper, 15 }, { P.UpperArm_L, 5 }, { P.UpperArm_R, 5 }, { P.ForeArm_L, 10 }, { P.ForeArm_R, 10 }, { P.Hand_L, 5 }, { P.Hand_R, 5 } }
K.SPOTS = {
    ["Deer Fly"] = upper, ["Horse Fly"] = upper,
    ["Black Fly"] = { { P.Head, 50 }, { P.Neck, 36 }, { P.ForeArm_L, 7 }, { P.ForeArm_R, 7 } },
    ["Yellowjacket"] = { { P.Hand_L, 15 }, { P.Hand_R, 15 }, { P.ForeArm_L, 15 }, { P.ForeArm_R, 15 }, { P.Neck, 10 }, { P.Head, 10 }, { P.Torso_Upper, 10 }, { P.LowerLeg_L, 5 }, { P.LowerLeg_R, 5 } },
    -- a tick climbs on at the lower leg and looks for a warm, hidden place
    Tick = { { P.Head, 8, "IGUI_IF_LeftEar" }, { P.Head, 8, "IGUI_IF_RightEar" }, { P.Head, 6 }, { P.Neck, 10 }, { P.UpperArm_L, 7 }, { P.UpperArm_R, 7 }, { P.Torso_Upper, 10 }, { P.Torso_Lower, 12 },
        { P.Groin, 14 }, { P.UpperLeg_L, 5 }, { P.UpperLeg_R, 5 }, { P.LowerLeg_L, 4 }, { P.LowerLeg_R, 4 } },
    -- chiggers stop where clothes are tight: ankles and waist
    Chigger = { { P.Foot_L, 20 }, { P.Foot_R, 20 }, { P.LowerLeg_L, 13 }, { P.LowerLeg_R, 13 }, { P.Torso_Lower, 18 }, { P.Groin, 16 } },
}

-- hours
K.TICK_DROPS = 120          -- a tick that was never found lets go by itself
K.ITCH_AFTER = { 6, 18 }    -- chiggers: from the walk to the welts
K.ITCH_LASTS = 72
K.FEVER_AFTER = { 72, 144 } -- from the bite to the fever
K.FEVER_LASTS = 168         -- without treatment
K.FEVER_CURE = 48           -- of treatment; one antibiotic treats for 24
K.FEVER_PILL = 24
K.FEVER_PEAK = 60           -- of 100 on the game's own sickness scale, which only costs health near the top; also 1.2 degrees of fever

-- chance of a fever from a tick that stayed on for so many hours
function K.feverChance(hours, clean)
    local chance = hours < 12 and 0 or math.min(0.35, 0.05 + 0.30 * (hours - 12) / 60)
    return clean and chance or chance + 0.03
end

function K.rate() return (SandboxVars.KnoxInsects and SandboxVars.KnoxInsects.BiteRate or 100) / 100 end
function K.feverOn() return not SandboxVars.KnoxInsects or SandboxVars.KnoxInsects.TickFever ~= false end

function K.now() return getGameTime():getWorldAgeHours() end

-- saved with the character
function K.data(player)
    local all = player:getModData()
    all.KnoxInsects = all.KnoxInsects or { ticks = {}, welts = {} }
    return all.KnoxInsects
end

-- { part, blood = the same place in the game's list for clothes, text }
function K.pick(list)
    local roll = ZombRand(100)
    for _, s in ipairs(list) do
        roll = roll - s[2]
        if roll < 0 then return K.spot(s[1], s[3]) end
    end
    return K.spot(list[1][1], list[1][3])
end

function K.spot(part, text)
    local blood = BloodBodyPartType.FromIndex(P.ToIndex(part))
    if part == P.Torso_Upper and ZombRand(2) == 0 then blood = BloodBodyPartType.Back end
    return { part = part, blood = blood, text = text }
end

function K.where(index, text) return text and getText(text) or P.getDisplayName(P.FromIndex(index)) end

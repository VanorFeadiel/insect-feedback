-- Where the bites of the maps' insects land, and their messages. The maps' own functions still decide when an insect bites and what a bite does.
-- Texts, repellent, herbs and holes in clothes are in Knox Country Annoying Insects, which this add-on needs.
require "InsectFeedback/InsectFeedback_Core"
local F = InsectFeedback
local P = BodyPartType

-- The maps pick a part by name, with their own weights, but number the parts differently from the game (their 0 is "Head", the game's 0
-- is the left hand), so bites landed in the wrong place. The name is what they meant.
F.PARTS = {
    Head = { P.Head }, Neck = { P.Neck }, Torso_Upper = { P.Torso_Upper }, Torso_Lower = { P.Torso_Lower },
    LeftArm = { P.UpperArm_L, P.ForeArm_L }, RightArm = { P.UpperArm_R, P.ForeArm_R },
    LeftLeg = { P.UpperLeg_L, P.LowerLeg_L }, RightLeg = { P.UpperLeg_R, P.LowerLeg_R }, LeftFoot = { P.Foot_L }, RightFoot = { P.Foot_R },
}

-- the maps' protection table whose clothes cover a part
function F.zoneOf(part)
    if part == P.Head or part == P.Neck then return "head" end
    return P.ToIndex(part) >= P.ToIndex(P.Groin) and "legs" or "upper"
end

-- { part = BodyPartType, blood = the same place in the game's list for clothes and their holes, text = own text or nil }
local function spot(part, text)
    local blood = BloodBodyPartType.FromIndex(P.ToIndex(part))
    if part == P.Torso_Upper and ZombRand(2) == 0 then blood = BloodBodyPartType.Back end      -- half of the bites on the upper body
    return { part = part, blood = blood, text = text }
end

function F.pickSpot(insect, pickPart)
    if insect.name == "Mosquito" then
        local roll = ZombRand(100)
        for _, m in ipairs(F.MOSQUITO) do
            roll = roll - m[2]
            if roll < 0 then return spot(m[1], m[3]) end
        end
    end
    local name, index = pickPart(insect.zone)
    local parts = F.PARTS[name]
    return spot(parts and parts[ZombRand(#parts) + 1] or P.FromIndex(index))
end

function F.hook()
    local B = BitingInsectSystem
    if not B or F.hooked == B or not B.applyBite or not B.getRandomBodyPartForZone then return end
    F.hooked = B
    local applyBite, pickPart, hit = B.applyBite, B.getRandomBodyPartForZone, nil
    -- asked for only when a bite gets through
    B.getRandomBodyPartForZone = function(zone)
        local name, index = pickPart(zone)
        if not F.spot then return name, index end
        hit = F.spot
        return name, P.ToIndex(hit.part)
    end
    -- the spot is chosen before the clothes are looked at (InsectFeedback_Clothes.lua)
    B.applyBite = function(player, insect)
        hit, F.spot = nil, F.pickSpot(insect, pickPart)
        applyBite(player, insect)
        F.spot = nil
        if hit then HaloTextHelper.addBadText(player, F.message(insect, hit)) end
    end
end

Events.OnGameStart.Add(F.hook)

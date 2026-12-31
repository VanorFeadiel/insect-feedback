-- Where bites land, and messages for bites, stings and the end of the protection. The maps' own functions still decide when an insect
-- bites and what a bite does.
require "InsectFeedback/InsectFeedback_Core"
local F = InsectFeedback
local P = BodyPartType

-- name in the maps' script = text key
F.TEXTS = {
    ["Mosquito"] = "IGUI_IF_Mosquito", ["Black Fly"] = "IGUI_IF_BlackFly", ["Deer Fly"] = "IGUI_IF_DeerFly", ["Horse Fly"] = "IGUI_IF_HorseFly",
    ["Stable Fly"] = "IGUI_IF_StableFly", ["Midge"] = "IGUI_IF_Midge", ["Yellowjacket"] = "IGUI_IF_Yellowjacket",
}

-- The maps pick a part by name, with their own weights, but number the parts differently from the game (their 0 is "Head", the game's 0
-- is the left hand), so bites landed in the wrong place. The name is what they meant.
F.PARTS = {
    Head = { P.Head }, Neck = { P.Neck }, Torso_Upper = { P.Torso_Upper }, Torso_Lower = { P.Torso_Lower },
    LeftArm = { P.UpperArm_L, P.ForeArm_L }, RightArm = { P.UpperArm_R, P.ForeArm_R },
    LeftLeg = { P.UpperLeg_L, P.LowerLeg_L }, RightLeg = { P.UpperLeg_R, P.LowerLeg_R }, LeftFoot = { P.Foot_L }, RightFoot = { P.Foot_R },
}

-- Mosquitoes bite anywhere, most of all behind the ears (the game has no ears: it is a bite on the head with its own text). Adds up to 100.
F.MOSQUITO = {
    { P.Head, 9, "IGUI_IF_LeftEar" }, { P.Head, 9, "IGUI_IF_RightEar" }, { P.Head, 7 }, { P.Neck, 15 },
    { P.Hand_L, 6 }, { P.Hand_R, 6 }, { P.ForeArm_L, 7 }, { P.ForeArm_R, 7 }, { P.UpperArm_L, 4 }, { P.UpperArm_R, 4 }, { P.Torso_Upper, 5 }, { P.Torso_Lower, 3 },
    { P.UpperLeg_L, 3 }, { P.UpperLeg_R, 3 }, { P.LowerLeg_L, 4 }, { P.LowerLeg_R, 4 }, { P.Foot_L, 2 }, { P.Foot_R, 2 },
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

function F.message(insect, where)
    return getText(F.TEXTS[insect.name] or "IGUI_IF_Insect", where.text and getText(where.text) or P.getDisplayName(where.part))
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

function F.onMinute()
    local player = getPlayer()
    if not player or player:isDead() then return end
    local data = player:getModData()
    if data.insectRepellentTime and data.insectRepellentTime <= F.now() then
        data.insectRepellentTime = nil
        HaloTextHelper.addBadText(player, getText("IGUI_IF_WornOff"))
    end
end

Events.OnGameStart.Add(F.hook)
Events.EveryOneMinute.Add(F.onMinute)

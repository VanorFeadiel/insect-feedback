-- Messages for bites, stings and the end of the protection. The maps' own functions keep doing all the work: they are only listened to.
require "InsectFeedback/InsectFeedback_Core"
local F = InsectFeedback

-- name in the maps' script = text key
F.TEXTS = {
    ["Mosquito"] = "IGUI_IF_Mosquito", ["Black Fly"] = "IGUI_IF_BlackFly", ["Deer Fly"] = "IGUI_IF_DeerFly", ["Horse Fly"] = "IGUI_IF_HorseFly",
    ["Stable Fly"] = "IGUI_IF_StableFly", ["Midge"] = "IGUI_IF_Midge", ["Yellowjacket"] = "IGUI_IF_Yellowjacket",
}

function F.message(insect, partIndex)
    local part = BodyPartType.getDisplayName(BodyPartType.FromIndex(partIndex))
    return getText(F.TEXTS[insect.name] or "IGUI_IF_Insect", part)
end

function F.hook()
    local B = BitingInsectSystem
    if not B or F.hooked == B or not B.applyBite or not B.getRandomBodyPartForZone then return end
    F.hooked = B
    local applyBite, pickPart, hit = B.applyBite, B.getRandomBodyPartForZone, nil
    -- A part is picked only when a bite gets through. The number is what the game injures; the name beside it is wrong in the
    -- maps' script (their 0 is "Head", the game's 0 is the left hand), so the message uses the number.
    B.getRandomBodyPartForZone = function(zone)
        local name, index = pickPart(zone)
        hit = index
        return name, index
    end
    B.applyBite = function(player, insect)
        hit = nil
        applyBite(player, insect)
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

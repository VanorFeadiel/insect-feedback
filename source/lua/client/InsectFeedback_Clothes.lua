-- Clothes against bites. The maps' script has a protection table, but looks worn items up by the slot's old text name ("Tshirt"), and the
-- game now gives an ItemBodyLocation instead, so nothing was ever found. Its own function still does the sum, with its own numbers:
-- it is only handed the worn items with the text names it expects. Slots its table does not have still protect against nothing.
require "InsectFeedback/InsectFeedback_Core"
local F = InsectFeedback
local L = ItemBodyLocation

F.SLOTS = {
    [L.FULL_HAT] = "FullHat", [L.HAT] = "Hat", [L.MASK] = "Mask", [L.MASK_EYES] = "MaskEyes", [L.MASK_FULL] = "MaskFull", [L.FULL_SUIT_HEAD] = "FullSuitHead",
    [L.SCARF] = "Scarf", [L.NECK] = "Neck", [L.GORGET] = "Gorget", [L.SCBA] = "Scba", [L.JACKET_HAT] = "JacketHat", [L.SWEATER_HAT] = "SweaterHat",
    [L.JACKET] = "Jacket", [L.JACKET_BULKY] = "JacketBulky", [L.SHIRT] = "Shirt", [L.SHORT_SLEEVE_SHIRT] = "ShortSleeveShirt", [L.TSHIRT] = "Tshirt",
    [L.TANK_TOP] = "TankTop", [L.SWEATER] = "Sweater", [L.BOILERSUIT] = "Boilersuit", [L.FULL_SUIT] = "FullSuit", [L.HANDS] = "Hands",
    [L.LEFT_ARM] = "LeftArm", [L.RIGHT_ARM] = "RightArm", [L.TORSO_EXTRA_VEST] = "TorsoExtraVest", [L.BANDAGE] = "Bandage",
    [L.PANTS] = "Pants", [L.SHORT_PANTS] = "ShortPants", [L.SKIRT] = "Skirt", [L.LONG_SKIRT] = "LongSkirt", [L.SOCKS] = "Socks", [L.SHOES] = "Shoes",
    [L.GAITER_LEFT] = "GaiterLeft", [L.GAITER_RIGHT] = "GaiterRight", [L.THIGH_LEFT] = "ThighLeft", [L.THIGH_RIGHT] = "ThighRight",
    [L.KNEE_LEFT] = "KneeLeft", [L.KNEE_RIGHT] = "KneeRight", [L.UNDERWEAR] = "Underwear",
}

-- an open hole at the place that is bitten: the garment is no help there. A patch closes it.
function F.hasHole(item, blood)
    if not instanceof(item, "Clothing") then return false end
    local visual = item:getVisual()
    return visual ~= nil and visual:getHole(blood) > 0 and item:getPatchType(blood) == nil
end

-- What the maps' function asks of a player: the worn items, without those that have a hole where the insect bites. Slots are given as
-- the text names it expects, or as they are.
local function covered(player, asText)
    local worn, list = player:getWornItems(), {}
    for i = 0, worn and worn:size() - 1 or -1 do
        local w = worn:get(i)
        local slot = w:getLocation()
        if asText then slot = F.SLOTS[slot] end
        if slot and not (F.spot and F.hasHole(w:getItem(), F.spot.blood)) then table.insert(list, { getLocation = function() return slot end }) end
    end
    local items = { isEmpty = function() return #list == 0 end, size = function() return #list end, get = function(_, i) return list[i + 1] end }
    return { getWornItems = function() return items end }
end

function F.hookClothes()
    local B = BitingInsectSystem
    if not B or F.hookedClothes == B or not B.calculateDefense then return end
    F.hookedClothes = B
    local defense = B.calculateDefense
    -- The larger of the two, so that nothing breaks or counts twice if the maps are repaired one day.
    B.calculateDefense = function(player, zone)
        if F.spot then zone = F.zoneOf(F.spot.part) end
        return math.max(defense(covered(player, true), zone), defense(covered(player, false), zone))
    end
end

Events.OnGameStart.Add(F.hookClothes)

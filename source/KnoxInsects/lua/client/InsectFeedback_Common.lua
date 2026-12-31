-- What the insects of the normal map and those of the Acadian Odyssey maps (the add-on InsectFeedback) have in common: messages, where
-- mosquitoes bite, holes in clothes, the end of the protection. The name InsectFeedback stays from before the two mods were split this way.
require "InsectFeedback/InsectFeedback_Core"
local F = InsectFeedback
local P = BodyPartType

-- name of the insect = text key
F.TEXTS = {
    ["Mosquito"] = "IGUI_IF_Mosquito", ["Black Fly"] = "IGUI_IF_BlackFly", ["Deer Fly"] = "IGUI_IF_DeerFly", ["Horse Fly"] = "IGUI_IF_HorseFly",
    ["Stable Fly"] = "IGUI_IF_StableFly", ["Midge"] = "IGUI_IF_Midge", ["Yellowjacket"] = "IGUI_IF_Yellowjacket",
}

-- Mosquitoes bite anywhere, most of all behind the ears (the game has no ears: it is a bite on the head with its own text). Adds up to 100.
F.MOSQUITO = {
    { P.Head, 9, "IGUI_IF_LeftEar" }, { P.Head, 9, "IGUI_IF_RightEar" }, { P.Head, 7 }, { P.Neck, 15 },
    { P.Hand_L, 6 }, { P.Hand_R, 6 }, { P.ForeArm_L, 7 }, { P.ForeArm_R, 7 }, { P.UpperArm_L, 4 }, { P.UpperArm_R, 4 }, { P.Torso_Upper, 5 }, { P.Torso_Lower, 3 },
    { P.UpperLeg_L, 3 }, { P.UpperLeg_R, 3 }, { P.LowerLeg_L, 4 }, { P.LowerLeg_R, 4 }, { P.Foot_L, 2 }, { P.Foot_R, 2 },
}

function F.message(insect, where)
    return getText(F.TEXTS[insect.name] or "IGUI_IF_Insect", where.text and getText(where.text) or P.getDisplayName(where.part))
end

-- an open hole at the place that is bitten: the garment is no help there. A patch closes it.
function F.hasHole(item, blood)
    if not instanceof(item, "Clothing") then return false end
    local visual = item:getVisual()
    return visual ~= nil and visual:getHole(blood) > 0 and item:getPatchType(blood) == nil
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

Events.EveryOneMinute.Add(F.onMinute)

-- Protection is stored where the maps' own insect script already looks for it: modData.insectRepellentTime, in world age hours.
InsectFeedback = InsectFeedback or {}
local F = InsectFeedback

F.SPRAY = "Base.InsectRepellent"
-- Hours of protection for one use. Crushed in a mortar a herb gives its full time. Rubbed on as it is, lemongrass, basil and mint give half
-- and lavender the same; thyme, oregano and rosemary only work as pulp.
F.HOURS = {
    ["Base.InsectRepellent"] = 6,
    ["InsectFeedback.ThymePulp"] = 3,
    ["InsectFeedback.OreganoPulp"] = 3,
    ["InsectFeedback.LemonGrassPulp"] = 2,
    ["InsectFeedback.BasilPulp"] = 2,
    ["InsectFeedback.RosemaryPulp"] = 2,
    ["InsectFeedback.MintPulp"] = 1,
    ["InsectFeedback.LavenderPulp"] = 0.5,
    ["Base.LemonGrass"] = 1,
    ["Base.Basil"] = 1,
    ["Base.MintHerb"] = 0.5,
    ["Base.Lavender"] = 0.5,
}

-- "30 minutes", "1 hour", "2 hours", "5.9 hours"
function F.duration(hours)
    if hours < 1 then return getText("IGUI_IF_Minutes", string.format("%d", math.ceil(hours * 60 - 0.001))) end
    if hours == 1 then return getText("IGUI_IF_Hour") end
    return getText("IGUI_IF_Hours", string.format(hours == math.floor(hours) and "%d" or "%.1f", hours))
end

function F.now() return getGameTime():getWorldAgeHours() end

-- hours of protection left, 0 when there is none
function F.left(player)
    local stop = player:getModData().insectRepellentTime
    return stop and math.max(0, stop - F.now()) or 0
end

-- doses do not add up: a new one only replaces what is left when it lasts longer
function F.protect(player, hours)
    if hours <= F.left(player) then return false end
    player:getModData().insectRepellentTime = F.now() + hours
    return true
end

function F.usable(item)
    if not F.HOURS[item:getFullType()] then return false end
    if item:getFullType() == F.SPRAY then return item:getCurrentUses() > 0 end
    return not (instanceof(item, "Food") and (item:isRotten() or item:isBurnt() or item:isCooked()))
end

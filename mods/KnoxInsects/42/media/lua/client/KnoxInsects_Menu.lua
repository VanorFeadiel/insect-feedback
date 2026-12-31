require "KnoxInsects/KnoxInsects_Core"
require "KnoxInsects/KnoxInsects_Actions"
local K = KnoxInsects

function K.tweezers(player) return player:getInventory():getFirstTagRecurse(ItemTag.TWEEZERS) end

function K.pull(player, tick, tweezers)
    if tweezers then ISInventoryPaneContextMenu.transferIfNeeded(player, tweezers) end
    ISTimedActionQueue.add(ISPullTick:new(player, tick, tweezers))
end

function K.checkSelf(player) ISTimedActionQueue.add(ISCheckForTicks:new(player)) end

local function tip(option, text)
    option.toolTip = ISInventoryPaneContextMenu.addToolTip()
    option.toolTip.description = text
end

function K.addOptions(context, player)
    local data, tweezers = K.data(player), K.tweezers(player)
    for _, tick in ipairs(data.ticks) do
        if tick.found then
            tip(context:addOption(getText("IGUI_KI_Pull", K.where(tick.part, tick.text)), player, K.pull, tick, tweezers), getText(tweezers and "IGUI_KI_PullTweezers" or "IGUI_KI_PullFingers"))
        end
    end
    -- not in the way of those who never walk in grass
    if data.grass and K.now() - data.grass < K.TICK_DROPS then tip(context:addOption(getText("IGUI_KI_Check"), player, K.checkSelf), getText("IGUI_KI_CheckTip")) end
end

-- right-click on the ground at your feet
function K.onWorldMenu(playerNum, context, objects, test)
    if test then return end
    local player, square = getSpecificPlayer(playerNum), objects[1] and objects[1]:getSquare()
    if not player or not square or player:getVehicle() then return end
    if math.abs(square:getX() + 0.5 - player:getX()) > 1.5 or math.abs(square:getY() + 0.5 - player:getY()) > 1.5 or square:getZ() ~= math.floor(player:getZ()) then return end
    K.addOptions(context, player)
end

-- right-click on tweezers
function K.onItemMenu(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if item:hasTag(ItemTag.TWEEZERS) then K.addOptions(context, player) return end
    end
end

Events.OnFillWorldObjectContextMenu.Add(K.onWorldMenu)
Events.OnFillInventoryObjectContextMenu.Add(K.onItemMenu)

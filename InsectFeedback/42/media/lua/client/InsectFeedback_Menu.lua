require "InsectFeedback/InsectFeedback_Core"
require "InsectFeedback/InsectFeedback_Action"
local F = InsectFeedback

function F.apply(player, item)
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
    ISTimedActionQueue.add(ISApplyInsectRepellent:new(player, item))
    if item:getFullType() == F.SPRAY then ISCraftingUI.ReturnItemToOriginalContainer(player, item) end
end

function F.onMenu(playerNum, context, items)
    if not (BitingInsectSystem and BitingInsectSystem.hasRepellent) then return end     -- none of the three maps is on
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if F.usable(item) then
            local spray = item:getFullType() == F.SPRAY
            local hours, left = F.HOURS[item:getFullType()], F.left(player)
            local text = spray and getText("IGUI_IF_Spray", tostring(item:getCurrentUses())) or getText("IGUI_IF_Rub")
            local option = context:addOption(text, player, F.apply, item)
            local tip = ISInventoryPaneContextMenu.addToolTip()
            tip.description = getText("IGUI_IF_Tip", F.duration(hours))
            if left > 0 then tip.description = tip.description .. " <LINE> " .. getText("IGUI_IF_Left", F.duration(left)) end
            option.toolTip = tip
            option.notAvailable = hours <= left
            return
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(F.onMenu)

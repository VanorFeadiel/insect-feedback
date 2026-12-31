require "TimedActions/ISBaseTimedAction"
require "InsectFeedback/InsectFeedback_Core"

ISApplyInsectRepellent = ISBaseTimedAction:derive("ISApplyInsectRepellent")
local F = InsectFeedback

function ISApplyInsectRepellent:isValid()
    return self.character:getInventory():contains(self.item) and F.usable(self.item)
end

function ISApplyInsectRepellent:start()
    self.item:setJobType(getText("IGUI_IF_Applying"))
    self.item:setJobDelta(0.0)
    self:setActionAnim(CharacterActionAnims.Bandage)
    self:setAnimVariable("BandageType", "LeftArm")
    self:setOverrideHandModels(nil, nil)
end

function ISApplyInsectRepellent:update() self.item:setJobDelta(self:getJobDelta()) end

function ISApplyInsectRepellent:stop()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ISApplyInsectRepellent:perform()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function ISApplyInsectRepellent:complete()
    local hours = F.HOURS[self.item:getFullType()]
    if not F.protect(self.character, hours) then return false end       -- nothing gained: nothing used up
    if self.item:getFullType() == F.SPRAY then
        self.item:UseAndSync()
    else
        local inventory = self.character:getInventory()
        inventory:Remove(self.item)
        sendRemoveItemFromContainer(inventory, self.item)
    end
    HaloTextHelper.addGoodText(self.character, getText("IGUI_IF_Protected", F.duration(hours)))
    return true
end

function ISApplyInsectRepellent:getDuration()
    return self.character:isTimedActionInstant() and 1 or 120
end

function ISApplyInsectRepellent:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.stopOnWalk = false
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end

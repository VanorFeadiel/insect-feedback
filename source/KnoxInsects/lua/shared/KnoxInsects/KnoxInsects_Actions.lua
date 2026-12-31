require "TimedActions/ISBaseTimedAction"
require "KnoxInsects/KnoxInsects_Core"
local K = KnoxInsects

ISCheckForTicks = ISBaseTimedAction:derive("ISCheckForTicks")
ISPullTick = ISBaseTimedAction:derive("ISPullTick")

local function start(self)
    self:setActionAnim(CharacterActionAnims.Bandage)
    self:setAnimVariable("BandageType", "LeftArm")
    self:setOverrideHandModels(nil, nil)
end

local function new(class, character, time)
    local o = ISBaseTimedAction.new(class, character)
    o.stopOnWalk, o.stopOnRun = true, true
    o.maxTime = character:isTimedActionInstant() and 1 or time
    return o
end

ISCheckForTicks.start, ISPullTick.start = start, start
function ISCheckForTicks:isValid() return true end
function ISCheckForTicks:new(character) return new(self, character, 300) end

function ISCheckForTicks:complete()
    local found = K.search(self.character)
    for _, tick in ipairs(found) do HaloTextHelper.addBadText(self.character, getText("IGUI_KI_TickFound", K.where(tick.part, tick.text))) end
    if #found == 0 then HaloTextHelper.addGoodText(self.character, getText("IGUI_KI_NoTicks")) end
    return true
end

-- tweezers: the item, or nil for bare fingers
function ISPullTick:new(character, tick, tweezers)
    local o = new(self, character, tweezers and 120 or 200)
    o.tick, o.tweezers = tick, tweezers
    return o
end

function ISPullTick:isValid()
    if self.tweezers and not self.character:getInventory():contains(self.tweezers) then return false end
    for _, t in ipairs(K.data(self.character).ticks) do if t == self.tick then return true end end
    return false
end

function ISPullTick:complete()
    K.tickOff(self.character, self.tick, self.tweezers ~= nil)
    HaloTextHelper.addGoodText(self.character, getText("IGUI_KI_TickOut"))
    return true
end

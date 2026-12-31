-- Turned on in place of Knox Country Annoying Insects: removes what that mod left with the character.
KnoxInsectsCleanup = {}
local C = KnoxInsectsCleanup

-- true when there was something to remove
function C.clean(player)
    local all = player:getModData()
    local data = all.KnoxInsects
    if not data then return false end
    -- The game saves the fever value and never lowers it. Without a fever of ours it would belong to another mod: left alone.
    if data.fever then player:getStats():set(CharacterStat.SICKNESS, 0) end
    all.KnoxInsects = nil
    return true
end

function C.tell(text)
    local box = ISModalDialog:new(0, 0, 350, 150, text, false, nil, nil)       -- it grows with its text
    box:setX((getCore():getScreenWidth() - box:getWidth()) / 2)
    box:setY((getCore():getScreenHeight() - box:getHeight()) / 2)
    box:initialise()
    box:addToUIManager()
end

-- once, in the first minute of game time after loading
function C.once()
    local player = getPlayer()
    if not player or player:isDead() then return end
    if KnoxInsects then Events.EveryOneMinute.Remove(C.once) return end      -- still on: nothing to clean up yet (the mod list does not allow both)
    Events.EveryOneMinute.Remove(C.once)
    C.tell(getText(C.clean(player) and "IGUI_KIC_Done" or "IGUI_KIC_Nothing"))
end

Events.EveryOneMinute.Add(C.once)

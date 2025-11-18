-- Addon internal name
local ADDON_NAME = "AutoSheathe"

-- Simple logger to in-game chat
local function log(msg)
    d(string.format("[%s] %s", ADDON_NAME, msg))
end

-- Base delay after combat ends before trying to sheath (milliseconds)
local BASE_DELAY_MS = 2000  -- tweak this if needed

-- Internal function that actually does the toggle and optional retry
local function DoSheatheAttempt(allowRetry)
    local inCombat = IsUnitInCombat("player")
    local sheathed = ArePlayerWeaponsSheathed()

    --log(string.format("DoSheatheAttempt: inCombat=%s, sheathed=%s", tostring(inCombat), tostring(sheathed)))

    -- If somehow we are back in combat, abort
    if inCombat then
        return
    end

    -- If already sheathed, nothing to do
    if sheathed then
        return
    end

    -- First toggle attempt
    TogglePlayerWield()
    --log("TogglePlayerWield() called.")

    -- Check shortly after whether it actually sheathed, tweak if BASE_DELAY_MS fails
    if allowRetry then
        zo_callLater(function()
            local inCombat2 = IsUnitInCombat("player")
            local sheathed2 = ArePlayerWeaponsSheathed()
            --log(string.format("Post-toggle check: inCombat=%s, sheathed=%s", tostring(inCombat2), tostring(sheathed2)))

            if (not inCombat2) and (not sheathed2) then
                --log("First attempt failed, retrying once.")
                -- Second attempt, without further retries to avoid loops
                DoSheatheAttempt(false)
            end
        end, 800)
    end
end

-- Wrapper called when we want to sheath after combat
local function TrySheathe()
    zo_callLater(function()
        DoSheatheAttempt(true)
    end, BASE_DELAY_MS)
end

-- Fires whenever the player's combat state changes
local function OnCombatStateChange(_, inCombat)
    -- inCombat = true when entering combat, false when leaving
    if inCombat == false then
        --log("Combat ended, scheduling sheath.")
        TrySheathe()
    end
end

-- Slash command for manual testing
local function SlashTest(_, arg)
    -- /autosheath         -> use the same delayed auto logic
    -- /autosheath toggle  -> immediate toggle, no delay, no retry
    if arg == "toggle" then
        TogglePlayerWield()
        --log("Manual toggle executed.")
    else
        --log("Manual auto-sheath requested.")
        TrySheathe()
    end
end

-- Initialize when the addon is loaded
privateLoaded = false

local function OnAddOnLoaded(_, addonName)
    if addonName ~= ADDON_NAME then return end
    if privateLoaded then return end
    privateLoaded = true

    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED)

    -- Register combat-state listener
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_COMBAT_STATE, OnCombatStateChange)

    -- Register chat command
    SLASH_COMMANDS["/autosheath"] = SlashTest

   --log("Loaded. Use /autosheath or /autosheath toggle to test.")
end

-- Entry point: wait for addon load event
EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, OnAddOnLoaded)

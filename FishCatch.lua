-- FishCatch
-- Plays Clicker.mp3 when fishing loot is detected.
-- Place Clicker.mp3 in Interface\AddOns\FishCatch\

local ADDON_NAME = "FishCatch"
local SOUND_PATH = "Interface\\AddOns\\FishCatch\\Clicker.mp3"

local FISHING_IDS = {
    [7620] = true,
    [7731] = true,
    [7732] = true,
    [18248] = true,
    [33095] = true,
    [51294] = true,
    [131474] = true,
    [131490] = true,
}

local state = {
    casting = false,
    channeling = false,
    stopTime = 0,
    outcome = nil,
}

local debugMode = true

local function Print(message)
    print("|cff33ccffFishCatch:|r " .. tostring(message))
end

local function IsFishing(spellID)
    if not spellID then
        return false
    end

    if issecretvalue and issecretvalue(spellID) then
        return false
    end

    return FISHING_IDS[spellID] == true
end

local function PlayCatchSound()
    if not PlaySoundFile then
        Print("PlaySoundFile API is unavailable.")
        return
    end

    local played = PlaySoundFile(SOUND_PATH, "Master")
    if debugMode then
        Print("Fish catch detected; sound playback requested: " .. tostring(played))
    end
end

local function FinishCatch()
    -- LOOT_READY and LOOT_OPENED can both fire for one catch.
    if state.outcome == "caught" then
        return
    end

    state.outcome = "caught"
    PlayCatchSound()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("UNIT_SPELLCAST_SENT")
frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
frame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
frame:RegisterEvent("UNIT_SPELLCAST_FAILED")
frame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
frame:RegisterEvent("LOOT_READY")
frame:RegisterEvent("LOOT_OPENED")

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "UNIT_SPELLCAST_SENT" then
        local unit, _, _, spellID = ...
        if unit == "player" and IsFishing(spellID) then
            state.casting = true
            state.channeling = false
            state.outcome = nil
            state.stopTime = 0
            if debugMode then Print("Fishing cast started.") end
        end

    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        local unit, _, spellID = ...
        if unit == "player" and IsFishing(spellID) then
            state.casting = false
            state.channeling = true
            state.outcome = nil
            if debugMode then Print("Fishing channel started.") end
        end

    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local unit, _, spellID = ...
        if unit == "player" and IsFishing(spellID) then
            state.channeling = false
            state.stopTime = GetTime()
            if debugMode then Print("Fishing channel stopped; waiting for loot.") end
        end

    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
        local unit, _, spellID = ...
        if unit == "player" and IsFishing(spellID) then
            state.casting = false
            state.channeling = false
            if debugMode then Print("Fishing cast failed or was interrupted.") end
        end

    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        -- Match Jukebobber's approach: prefer the fishing-loot API when
        -- available, with a short post-channel time window as a fallback.
        local fishingLoot = IsFishingLoot and IsFishingLoot()
        local recentFishing = state.channeling
            or (state.stopTime > 0 and (GetTime() - state.stopTime) < 1.5)

        if debugMode then
            Print(event .. " received; fishingLoot=" .. tostring(fishingLoot)
                .. ", recentFishing=" .. tostring(recentFishing))
        end

        if fishingLoot or recentFishing then
            FinishCatch()
        end
    end
end)

SLASH_FISHCATCH1 = "/fishcatch"
SlashCmdList["FISHCATCH"] = function(message)
    message = (message or ""):lower():match("^%s*(.-)%s*$")

    if message == "test" then
        PlayCatchSound()
    elseif message == "debug on" then
        debugMode = true
        Print("Debug messages enabled.")
    elseif message == "debug off" then
        debugMode = false
        Print("Debug messages disabled.")
    else
        Print("Commands: /fishcatch test | debug on | debug off")
    end
end

Print("Loaded. Use /fishcatch test to test Clicker.mp3.")

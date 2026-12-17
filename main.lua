-- Anime Pixel Legends — Auto Farm v52
-- Delta Executor | Luau
-- Clean build: cuma Story farm + WindUI. No AFK, no reconnect, no teleport.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local WindUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
))()

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StoryRemote = Remotes:WaitForChild("Story")
local SettingRemote = Remotes:WaitForChild("Setting")
local SpeedRemote = Remotes:WaitForChild("Speed")

-- ===== DATA =====
local CHAPTERS = {
    "WISTERIA SHRINE", "DUNGEON GATE", "LEAF VILLAGE", "DEVIL CITY",
    "SOL CATHEDRAL", "MARINE FORTRESS", "HOLLOW DESERT", "DEATH CITY",
    "GREEN PLANET",
}
local DIFF_IDS = { Normal = 1, Hard = 2, Nightmare = 3, Abyss = 4 }
local DIFFS = { "Normal", "Hard", "Nightmare", "Abyss" }

local STAGE_LABELS = { "1", "2", "3", "4", "5 - BOSS" }
local STAGE_TO_NUM = {
    ["1"] = 1, ["2"] = 2, ["3"] = 3, ["4"] = 4, ["5 - BOSS"] = 5,
}

local chapter_names = {}
for i, name in ipairs(CHAPTERS) do
    chapter_names[i] = i .. ". " .. name
end

-- ===== STATE =====
local config = {
    chapter = nil,
    sub = nil,
    difficulty = nil,
    auto_mode = nil,
}
local state = {
    enabled = false,
    started = false,
    lock_until = 0,
}
local STAGE_LOCK = 15

-- ===== CORE =====
local function now() return os.clock() end

local function global_stage()
    if config.chapter and config.sub then
        return (config.chapter - 1) * 5 + config.sub
    end
end

local function diff_digit()
    return config.difficulty and DIFF_IDS[config.difficulty]
end

local function start_stage()
    if now() < state.lock_until then return end
    local gs, dd = global_stage(), diff_digit()
    if not gs or not dd then
        warn("[APL] pilih Chapter/Stage/Difficulty dulu")
        return
    end
    state.lock_until = now() + STAGE_LOCK
    pcall(function()
        StoryRemote:InvokeServer("start", gs, dd)
    end)
end

local function set_auto_mode(mode)
    pcall(function()
        if mode == "Next" then
            SettingRemote:FireServer("storyAuto", true)
        elseif mode == "Repeat" then
            SettingRemote:FireServer("storyAuto", "repeat")
        else
            SettingRemote:FireServer("storyAuto", false)
        end
    end)
end

local function apply_stage_change()
    if not (state.started and state.enabled) then return end
    state.lock_until = 0
    local gs, dd = global_stage(), diff_digit()
    if gs and dd then
        local id = "ch" .. gs .. "_" .. dd
        pcall(function() SpeedRemote:InvokeServer("wr", id) end)
    end
    start_stage()
end

-- ===== UI =====
local Window = WindUI:CreateWindow({
    Title = "Native — Anime Pixel Legends",
    Folder = "APLFarm",
    Icon = "swords",
    Author = "SMITH",
    Size = UDim2.fromOffset(560, 420),
    ToggleKeybind = Enum.KeyCode.RightControl,
})

local story_tab = Window:CreateTab({ Title = "Story", Icon = "book-open" })

-- helper buat elemen WindUI lintas versi
local function add_toggle(parent, title, desc, default, cb)
    local ok = pcall(function()
        parent:Toggle({ Title = title, Desc = desc, Default = default, Callback = cb })
    end)
    if not ok then
        pcall(function()
            parent:CreateToggle({ Title = title, Description = desc, Default = default, Callback = cb })
        end)
    end
end

local function add_dropdown(parent, title, values, cb)
    local ok, obj = pcall(function()
        return parent:Dropdown({ Title = title, Values = values, Default = nil, Callback = cb })
    end)
    if not ok then
        pcall(function()
            obj = parent:CreateDropdown({ Title = title, Options = values, Default = nil, Callback = cb })
        end)
    end
    return obj
end

local function add_button(parent, title, desc, cb)
    local ok = pcall(function()
        parent:Button({ Title = title, Desc = desc, Callback = cb })
    end)
    if not ok then
        pcall(function()
            parent:CreateButton({ Title = title, Description = desc, Callback = cb })
        end)
    end
end

local function clear_dropdown(obj)
    if not obj then return end
    pcall(function() if obj.Clear then obj:Clear() end end)
    pcall(function() if obj.Set then obj:Set("") end end)
    pcall(function() if obj.SetValue then obj:SetValue("") end end)
end

-- ===== STORY TAB =====
add_toggle(story_tab, "Start Farm", "ON = jalan | OFF = stop", false, function(v)
    state.enabled = v
    if v then
        if not state.started then
            state.started = true
            state.lock_until = 0
            set_auto_mode(config.auto_mode)
            apply_stage_change()
        else
            set_auto_mode(config.auto_mode)
        end
    else
        state.started = false
        set_auto_mode("Off")
    end
end)

local diff_dropdown = add_dropdown(story_tab, "Difficulty", DIFFS, function(v)
    if v == "" or v == nil then config.difficulty = nil; return end
    config.difficulty = v
    apply_stage_change()
end)

add_button(story_tab, "Clear Difficulty", "Kosongin pilihan difficulty", function()
    config.difficulty = nil
    clear_dropdown(diff_dropdown)
end)

local mode_dropdown = add_dropdown(story_tab, "Story Mode",
    { "Next uncleared", "Repeat stage" }, function(v)
        if v == "" or v == nil then
            config.auto_mode = nil
            set_auto_mode("Off")
            return
        end
        config.auto_mode = (v == "Next uncleared") and "Next" or "Repeat"
        if state.started and state.enabled then
            set_auto_mode(config.auto_mode)
        end
    end)

add_button(story_tab, "Clear Story Mode", "Kosongin pilihan story mode", function()
    config.auto_mode = nil
    set_auto_mode("Off")
    clear_dropdown(mode_dropdown)
end)

add_dropdown(story_tab, "Repeat Map / Chapter", chapter_names, function(v)
    if v == "" or v == nil then config.chapter = nil; return end
    local num = tonumber(tostring(v):match("^(%d+)"))
    if num then
        config.chapter = num
        apply_stage_change()
    end
end)

add_dropdown(story_tab, "Repeat Stage", STAGE_LABELS, function(v)
    if v == "" or v == nil then config.sub = nil; return end
    local n = STAGE_TO_NUM[v] or tonumber(v)
    if n then
        config.sub = n
        apply_stage_change()
    end
end)

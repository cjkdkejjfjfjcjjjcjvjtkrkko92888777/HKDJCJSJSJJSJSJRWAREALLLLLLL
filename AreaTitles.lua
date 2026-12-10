-- ======================================================================
-- AREA TITLES (standalone)
-- Tách từ hardcore_commented.lua (hàm message2 + handler LatestRoom.Changed).
-- Hiện title khu vực khi người chơi tới phòng tương ứng:
--   49  The Library
--   53  The Dark Depths
--   65-79 (phòng có Bed_Infirmary)           The Infirmary
--   81-98 (phòng có Garden_LanternUnique)    The CourtYard
--   90  The Lonely Garden
--   100 The Abandoned Power Station
-- Cần executor có: writefile, getcustomasset, game:HttpGet (cho 2 nhạc custom).
-- Không gồm: ChangeStyle, entity, logger, v.v.
-- ======================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local mainUI = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainUI")
local initiator = mainUI:WaitForChild("Initiator")

local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")
local sounds = ReplicatedStorage:WaitForChild("Sounds")

-- Module game có hàm titlelocation (Main_Game trong game, Main_Lobby ở sảnh)
local mainModuleInstance = initiator:FindFirstChild("Main_Game") or initiator:FindFirstChild("Main_Lobby")
assert(mainModuleInstance, "Không tìm thấy Main_Game / Main_Lobby")
local mainModule = require(mainModuleInstance)

-- ===================== ÂM THANH CUSTOM =====================
local function getGitSoundId(url, name)
    local fileName = "customObject_Sound_" .. tostring(name) .. ".mp3"
    writefile(fileName, game:HttpGet(url))
    local getAsset = getcustomasset or getsynasset
    return getAsset(fileName)
end

local function tryGetGitSoundId(url, name)
    local ok, result = pcall(getGitSoundId, url, name)
    if ok then
        return result
    end
    warn("[AreaTitles] Không tải được nhạc '" .. name .. "':", result)
    return nil
end

local infirmarySound = tryGetGitSoundId(
    "https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Ambience_Infirmary_Entrence.mp3?raw=true",
    "infermy"
)
local darkDepthsSound = tryGetGitSoundId(
    "https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Dark-Depths_Entrencebetter.mp3?raw=true",
    "dork"
)

-- ===================== HIỆN TITLE =====================
-- Game đọc Sound tên "LA_<tên khu vực>" trong ReplicatedStorage.Sounds,
-- nên cần tạo Sound đó (clone từ "LA_The Garden") trước khi gọi titlelocation.
local templateSound = sounds:FindFirstChild("LA_The Garden")

local function preloadSound(title, soundId)
    if sounds:FindFirstChild("LA_" .. title) then
        return
    end
    if not templateSound then
        warn("[AreaTitles] Không có sound mẫu 'LA_The Garden'")
        return
    end
    local clone = templateSound:Clone()
    if soundId then
        clone.SoundId = soundId
    end
    clone.Name = "LA_" .. title
    clone.Parent = sounds
end

local function showTitle(title, soundId)
    preloadSound(title, soundId)

    local reminder = mainModuleInstance:FindFirstChild("Reminder")
    if reminder then
        reminder.Enabled = true
    end

    local ok, err = pcall(mainModule.titlelocation, title)
    if not ok then
        warn("[AreaTitles] titlelocation lỗi:", err)
    end
end

-- ===================== THEO DÕI PHÒNG =====================
local function roomHasAsset(roomNumber, assetName)
    local room = workspace.CurrentRooms:WaitForChild(tostring(roomNumber), 10)
    local assets = room and room:FindFirstChild("Assets")
    return assets ~= nil and assets:FindFirstChild(assetName) ~= nil
end

latestRoom.Changed:Connect(function(value)
    if value == 49 then
        showTitle("The Library", "rbxassetid://1835274270")
    end

    if value == 53 then
        showTitle("The Dark Depths", darkDepthsSound)
    end

    if value > 64 and value < 80 and roomHasAsset(value, "Bed_Infirmary") then
        showTitle("The Infirmary", infirmarySound)
    end

    if value > 80 and value < 99 and roomHasAsset(value, "Garden_LanternUnique") then
        showTitle("The CourtYard", "rbxassetid://7132953277")
    end

    if value == 90 then
        showTitle("The Lonely Garden", "rbxassetid://1847269119")
    end

    if value == 100 then
        showTitle("The Abandoned Power Station", "rbxassetid://1837449237")
    end
end)

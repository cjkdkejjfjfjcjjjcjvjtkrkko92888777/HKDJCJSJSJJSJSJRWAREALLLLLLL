-- ======================================================================
-- FIGURE SOUNDS (standalone)
-- Tách từ hardcore_commented.lua. Đổi nhạc của Figure (phòng 50, Library)
-- sang bản custom: Ambience, AmbienceStart, AmbienceEnd trong "FigureSetup".
-- Cần executor có: writefile, getcustomasset, game:HttpGet.
-- ======================================================================

local BASE = "https://github.com/Sosnen/Ping-s-Dumbass-projects-/"

local SOUND_URLS = {
    Ambience      = {url = BASE .. "raw/main/Figure%20Ambience.mp3?raw=true",      name = "NewFigure"},
    AmbienceEnd   = {url = BASE .. "blob/main/Figure%20End.mp3?raw=true",          name = "NewFigureEnd"},
    AmbienceStart = {url = BASE .. "blob/main/Figure%20Start.mp3?raw=true",        name = "NewFigureStart"},
}

local function getGitSoundId(url, name)
    local fileName = "customObject_Sound_" .. name .. ".mp3"
    writefile(fileName, game:HttpGet(url))
    local getAsset = getcustomasset or getsynasset
    return getAsset(fileName)
end

-- Tải 3 file nhạc (lỗi file nào thì giữ nhạc gốc của file đó)
local soundIds = {}
for soundName, info in pairs(SOUND_URLS) do
    local ok, result = pcall(getGitSoundId, info.url, info.name)
    if ok then
        soundIds[soundName] = result
    else
        warn("[Figure] Không tải được '" .. info.name .. "':", result)
    end
end

local function applyFigureSound(descendant)
    if descendant:IsA("Sound")
        and descendant.Parent
        and descendant.Parent.Name == "FigureSetup" then
        local id = soundIds[descendant.Name]
        if id then
            descendant.SoundId = id
        end
    end
end

-- Âm thanh mới xuất hiện (Figure spawn khi vào phòng 50)
workspace.DescendantAdded:Connect(function(descendant)
    if descendant ~= nil and descendant.Parent ~= nil then
        applyFigureSound(descendant)
    end
end)

-- Nếu FigureSetup đã có sẵn lúc chạy script
local rooms = workspace:FindFirstChild("CurrentRooms")
if rooms then
    for _, d in ipairs(rooms:GetDescendants()) do
        applyFigureSound(d)
    end
end

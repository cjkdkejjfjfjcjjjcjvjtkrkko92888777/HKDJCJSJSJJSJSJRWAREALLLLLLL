-- ======================================================================
-- DEER GOD - BẢN CHẠY NGAY (tách từ script DOORS "Hardcore")
-- Nhập script là Deer God spawn luôn, không đợi 385 giây như bản gốc.
-- Nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi hết rồi mới spawn.
-- Muốn chạy lại thì execute lại.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- START_DELAY: số giây đợi trước khi spawn (0 = spawn ngay, bản gốc là 385)
-- ======================================================================
local START_DELAY = 0

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

-- ======================================================================
-- PHẦN: HÀM TẢI ÂM THANH TỪ GITHUB
-- tải mp3 -> writefile -> getcustomasset -> trả về Sound.
-- ======================================================================
local function downloadSound(assetUrl, fileName)
    writefile(fileName .. ".mp3", game:HttpGet(assetUrl))
    local sound = Instance.new("Sound")
    local getasset = getcustomasset or getsynasset
    sound.SoundId = getasset(fileName .. ".mp3")
    return sound
end

-- ======================================================================
-- PHẦN: TẢI ÂM THANH NỀN CỦA DEER GOD
-- (bản gốc dùng âm "Followed" làm nhạc nền khi Deer God xuất hiện)
-- ======================================================================
local AmbientSound = downloadSound("https://github.com/thelostw3r/ScriptsForMyModes/raw/refs/heads/main/Followed.mp3?raw=true", "followed")

-- ======================================================================
-- PHẦN: DEER GOD (CHẠY NGAY)
-- ======================================================================
local function runDeerGod()
    local function seekOrFinal()
        return workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50")
    end

    if START_DELAY > 0 then
        wait(START_DELAY)
    end

    -- bản gốc: nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi, hết mới spawn
    repeat
        wait()
    until not seekOrFinal()

    local died = false   -- đã chết vì Deer God chưa (để quyết định có trao thành tựu không)

    -- ------------------------------------------------------------------
    -- Tải thư viện entity (Vynixu) và tạo entity Deer God
    -- ------------------------------------------------------------------
    local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/BackupSource.lua"))()

    local entity = library.createEntity({
        Model = "12805777462",
        Speed = 25,
        DelayTime = 0,
        HeightOffset = 4.5,
        CanKill = false,
        BreakLights = true,
        FlickerLights = {true, 80},
        Cycles = {Min = 1, Max = 1, WaitTime = 0.1},
        CamShake = {false, {5, 15, 0.1, 1}, 10},
        Jumpscare = {true, {
            Image1 = "rbxassetid://11394027278",
            Image2 = "rbxassetid://11395249153",
            Shake = true,
            Sound1 = {10483790459, {Volume = 0.5}},
            Sound2 = {10483837590, {Volume = 0.5}},
            Flashing = {true, Color3.fromRGB(48, 25, 52)},
            Tease = {Min = 1, Max = 1, false},
        }},
        CustomDialog = {
            "You died to whom you call The Deer God",
            "Closets Wont work! So try running",
            "Its form is incomprehensible to a human upclose...",
            "..-so avoid Eye Contact",
        },
    })

    -- ------------------------------------------------------------------
    -- Nhạc nền + rung camera liên tục khi Deer God ở trên map
    -- ------------------------------------------------------------------
    local ambient = AmbientSound:Clone()
    ambient.Parent = workspace
    ambient.Volume = 0

    local CameraShaker = require(ReplicatedStorage.CameraShaker)
    local camera = workspace.CurrentCamera
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    -- ------------------------------------------------------------------
    -- Khi Deer God xuất hiện: bật nhạc, nhạc to dần + rung kiểu động đất
    -- ------------------------------------------------------------------
    entity.Debug.OnEntitySpawned = function()
        ambient:Play()
        TweenService:Create(ambient, TweenInfo.new(5), {Volume = 0.7}):Play()
        shaker:ShakeSustain(CameraShaker.Presets.Earthquake)
    end

    -- ------------------------------------------------------------------
    -- Khi Deer God biến mất: tắt rung, nhạc nhỏ dần.
    -- Nếu không chết -> trao thành tựu "Last Chance To Look Away"
    -- ------------------------------------------------------------------
    entity.Debug.OnEntityDespawned = function()
        shaker:StopSustained(5)
        TweenService:Create(ambient, TweenInfo.new(10), {Volume = 0, Pitch = 0}):Play()

        if not died then
            pcall(function()

                local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
        DoorsNotify({
            Style = "UNLOCKED ACHIEVEMENT",
            Title = "Last Chance To Look Away",
            Description = "Why are you running?",
            Reason = "Survive the rare Entity called Dear God",
            Image = "rbxassetid://110905380148094",
            Time = 5
        })
            end)
        end
    end

    entity.Debug.OnEntityStartMoving = function() end
    entity.Debug.OnEntityFinishedRebound = function() end

    entity.Debug.OnDeath = function()
        died = true
        
        local function DeathHint(lines, color, deathCause)
    spawn(function()
        for _ = 1, 50 do
            wait()
            pcall(function()
                ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = deathCause
                firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, lines, color)
            end)
        end
    end)
end

DeathHint({
                            "You died to whom you call The Deer God",
                            "Closets Wont work! So try running",
                            "Its form is incomprehensible to a human upclose...",
                            "..-so avoid Eye Contact", 
                        }, "Blue", "Deer God")
    end

    -- chạy entity
    library.runEntity(entity)
end

task.spawn(runDeerGod)

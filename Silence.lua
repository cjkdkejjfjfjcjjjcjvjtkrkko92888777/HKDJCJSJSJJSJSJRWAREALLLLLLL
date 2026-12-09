-- ======================================================================
-- SILENCE - BẢN CHẠY NGAY (tách từ script DOORS "Hardcore")
-- Nhập script là Silence spawn luôn, không đợi 560 giây như bản gốc.
-- Nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi hết rồi mới spawn.
-- Chỉ spawn 1 lần. Muốn chạy lại thì execute lại.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- START_DELAY: số giây đợi trước khi spawn (0 = spawn ngay, bản gốc là 560)
-- ======================================================================
local START_DELAY = 0

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

-- ======================================================================
-- PHẦN: SILENCE (CHẠY NGAY)
-- ======================================================================
local function runSilence()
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

    local died = false   -- đã chết vì Silence chưa (để quyết định có trao thành tựu không)

    -- ------------------------------------------------------------------
    -- Tải thư viện entity (Vynixu) và tạo entity Silence
    -- ------------------------------------------------------------------
    local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/BackupSource.lua"))()

    local entity = library.createEntity({
        Model = "12797525404",
        Speed = 40,
        DelayTime = 0,
        HeightOffset = 0,
        CanKill = true,
        BreakLights = true,
        FlickerLights = {false, 80},
        Cycles = {Min = 1, Max = 1, WaitTime = 0.1},
        CamShake = {true, {5, 15, 0.1, 1}, 10},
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
            "You died to who you call Silence",
            "Stay as silent as possible when you suspect its coming, so you know when to hide!",
            "Its slow, but hard to hear",
            "so hide!",
        },
    })

    entity.Debug.OnEntitySpawned = function() end

    -- ------------------------------------------------------------------
    -- Khi Silence biến mất: nếu không chết -> trao thành tựu
    -- "Eyes Closed Ears open"
    -- ------------------------------------------------------------------
    entity.Debug.OnEntityDespawned = function()
        if not died then
            pcall(function()

                local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
        DoorsNotify({
            Style = "UNLOCKED ACHIEVEMENT",
            Title = "Eyes Closed Ears Open",
            Description = "Stay silent and i wont be heard",
            Reason = "Encounter Silence",
            Image = "rbxassetid://2129524598" ,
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
                            "You died to who you call Silence",
                            "Stay as silent as possible when you suspect its coming, so you know when to hide!",
                            "Its slow, but hard to hear",
                            "so hide! ", 
                        }, "Blue", "Silence")
    end

    -- chạy entity
    library.runEntity(entity)
end

task.spawn(runSilence)

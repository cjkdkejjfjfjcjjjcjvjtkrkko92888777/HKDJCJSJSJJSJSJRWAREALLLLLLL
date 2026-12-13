game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

-- ======================================================================
-- REBOUND - BẢN CHẠY NGAY (tách từ script DOORS "Hardcore")
-- Nhập script là Rebound spawn luôn, không đợi 264 giây, không đợi qua
-- phòng mới để xuất hiện lần đầu. Sau lần đầu, Rebound vẫn quay lại thêm
-- tối đa 3 lần mỗi khi bạn qua phòng mới (giống bản gốc).
-- Muốn chạy lại thì execute lại.
-- ======================================================================

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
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
-- PHẦN: TẢI MODEL + ÂM THANH REBOUND
-- Model gốc (rbxassetid://12254145022) chứa part "Rebound".
-- ======================================================================
local ReboundModel = game:GetObjects("rbxassetid://12254145022")[1]
local MovingSound = downloadSound("https://github.com/Isth4t/ReboundMain/raw/refs/heads/main/ReboundMoving.mp3?raw=true", "ReboundMoving")
local KillSound = downloadSound("https://github.com/Isth4t/ReboundMain/raw/refs/heads/main/KILL.mp3?raw=true", "ReboundMurder")
local WarnSound = downloadSound("https://github.com/Isth4t/ReboundMain/raw/refs/heads/main/ReboundWarning.mp3?raw=true", "ReboundWarning")

-- ======================================================================
-- PHẦN: HÀM HIỂN THỊ HINT KHI CHẾT
-- Ghi DeathCause + firesignal DeathHint (50 frame) giống DEATHMESSAGE gốc.
-- ======================================================================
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

-- ======================================================================
-- PHẦN: REBOUND (CHẠY NGAY)
-- ======================================================================
local function runRebound()
    local function seekOrFinal()
        return workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50")
    end

    -- bản gốc: nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi, hết mới spawn
    repeat
        wait()
    until not seekOrFinal()

    local caught = false             -- đã bắt được người chơi (dùng chung cho mọi lần Rebound xuất hiện)
    local shakeRange = 80            -- khoảng cách bắt đầu rung camera
    local lift = Vector3.new(0, 0.6, 0)
    local stepTime = 2               -- thời gian mỗi bước lùi về phòng trước

    -- Camera shaker
    local CameraShaker = require(ReplicatedStorage.CameraShaker)
    local camera = workspace.CurrentCamera
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    -- phòng kế tiếp (nơi Rebound xuất hiện); nếu chưa có thì dùng phòng hiện tại
    local function getNextRoom()
        local latest = ReplicatedStorage.GameData.LatestRoom.Value
        local rooms = workspace.CurrentRooms
        return rooms:FindFirstChild(tostring(latest + 1)) or rooms:FindFirstChild(tostring(latest))
    end

    -- ------------------------------------------------------------------
    -- Jumpscare: màn nhiễu + mặt Rebound phóng to rồi chết
    -- ------------------------------------------------------------------
    local function jumpscare(movingTrack)
        movingTrack:Stop()

        local gui = Instance.new("ScreenGui")
        gui.Name = "ReboundJs"
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

        local static = Instance.new("ImageLabel")
        static.Name = "Static"
        static.Parent = gui
        static.BackgroundColor3 = Color3.fromRGB(0, 63, 139)
        static.BackgroundTransparency = 1
        static.BorderColor3 = Color3.fromRGB(27, 42, 53)
        static.BorderSizePixel = 0
        static.Size = UDim2.new(1, 0, 1, 0)
        static.Image = "rbxassetid://236543215"
        static.ImageColor3 = Color3.fromRGB(0, 255, 255)
        static.ImageTransparency = 1

        local face = Instance.new("ImageLabel")
        face.Name = "Rebound"
        face.Parent = gui
        face.BackgroundColor3 = Color3.fromRGB(0, 63, 139)
        face.BackgroundTransparency = 1
        face.BorderSizePixel = 0
        face.Position = UDim2.new(0.486631036, 0, 0.479363143, 0)
        face.Size = UDim2.new(0.0267379656, 0, 0.0387096703, 0)
        face.Image = "rbxassetid://10914800940"

        local jsSize = Instance.new("ImageLabel")
        jsSize.Name = "JSSIZE"
        jsSize.Parent = gui
        jsSize.BackgroundColor3 = Color3.fromRGB(0, 63, 139)
        jsSize.BackgroundTransparency = 1
        jsSize.BorderSizePixel = 0
        jsSize.Position = UDim2.new(-0.586452842, 0, -1.25140607, 0)
        jsSize.Size = UDim2.new(2.12834215, 0, 3.08128953, 0)
        jsSize.Visible = false
        jsSize.Image = "rbxassetid://10914800940"

        -- nhiễu nhấp nháy
        coroutine.wrap(function()
            while static.Parent do
                static.Image = "rbxassetid://236543215"
                wait(0.002)
                static.Rotation = 0
                wait(0.002)
                static.Rotation = 180
                wait(0.002)
                static.Image = "rbxassetid://236777652"
                wait(0.002)
                static.Rotation = 0
                wait(0.002)
                static.Rotation = 180
                wait(0.002)
            end
        end)()

        coroutine.wrap(function()
            local killTrack = KillSound:Clone()
            killTrack.Parent = workspace
            killTrack.Volume = 2

            TweenService:Create(static, TweenInfo.new(0.5), {BackgroundTransparency = 0, ImageTransparency = 0.8}):Play()
            TweenService:Create(face, TweenInfo.new(0.5), {Size = jsSize.Size, Position = jsSize.Position}):Play()
            killTrack:Play()

            spawn(function()
                wait(0.3)
                LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid"):TakeDamage(100)
                DeathHint({
                    "You died to who you call Rebound...",
                    "He makes his presence known and keeps coming back...",
                    "Hide when this happens!",
                }, "Blue", "Rebound")
            end)

            wait(0.5)
            TweenService:Create(static, TweenInfo.new(1), {BackgroundTransparency = 1, ImageTransparency = 1}):Play()
            TweenService:Create(face, TweenInfo.new(0.3), {ImageTransparency = 1}):Play()
            wait(1)
            killTrack:Destroy()
            gui:Destroy()
        end)()
    end

    -- ------------------------------------------------------------------
    -- 1 lần Rebound xuất hiện: spawn ở RoomExit phòng kế, lùi dần về các phòng trước
    -- ------------------------------------------------------------------
    local function spawnRebound()
        local model = ReboundModel:Clone()
        model.Parent = workspace
        local rebound = model.Rebound
        rebound.CanCollide = false

        task.wait(4)
        if seekOrFinal() then
            model:Destroy()
            return
        end

        local rooms = workspace.CurrentRooms

        local movingTrack = MovingSound:Clone()
        movingTrack.Parent = rebound
        movingTrack:Play()
        movingTrack.Volume = 9

        local startRoom = getNextRoom()
        local startExit = startRoom and startRoom:FindFirstChild("RoomExit")
        if startExit then
            rebound.CFrame = startExit.CFrame
        end

        wait(1)

        -- kiểm tra tầm nhìn: tia từ Rebound tới người chơi có trúng nhân vật không
        local function canSeePlayer(character, range)
            if caught == true then
                return
            end
            if seekOrFinal() then
                return
            end
            local hit = workspace:FindPartOnRay(
                Ray.new(rebound.Position, (character.HumanoidRootPart.Position - rebound.Position).unit * range),
                rebound
            )
            if hit and hit:IsDescendantOf(character) then
                caught = true
                return true
            end
            return false
        end

        -- vòng theo dõi: jumpscare nếu thấy người chơi (không trốn) + rung camera khi ở gần
        spawn(function()
            while rebound.Parent do
                wait(0.5)
                local plr = LocalPlayer
                local character = plr.Character

                if character ~= nil then
                    if not character:GetAttribute("Hiding") then
                        if canSeePlayer(character, 50) then
                            jumpscare(movingTrack)
                        end
                    end
                end

                if character ~= nil and character:FindFirstChild("HumanoidRootPart") then
                    if (rebound.Position - character:FindFirstChild("HumanoidRootPart").Position).magnitude <= shakeRange then
                        shaker:ShakeOnce(9, 8, 0.1, 2, 1, 6)
                    end
                end
            end
        end)

        -- lùi dần từ phòng kế tiếp về phòng 0 (tới RoomEntrance từng phòng)
                -- lùi dần từ phòng kế tiếp về phòng 0 (tới RoomEntrance từng phòng)
        rebound.Anchored = true      -- giữ part đứng im trong không khí, chỉ di chuyển bằng tween
        for i = ReplicatedStorage.GameData.LatestRoom.Value + 1, 0, -1 do
            if seekOrFinal() then
                break
            end
            local room = rooms:FindFirstChild(tostring(i))
            if room then
                local entrance = room:FindFirstChild("RoomEntrance")
                if entrance then
                    TweenService:Create(rebound, TweenInfo.new(stepTime), {CFrame = entrance.CFrame + lift}):Play()
                    wait(stepTime)
                end
            end
        end

        rebound.Anchored = false
        rebound.CanCollide = false
        Debris:AddItem(model, 5)
    end

    -- ------------------------------------------------------------------
    -- Cảnh báo: âm thanh + màu xanh lạnh rồi trả về bình thường sau 15 giây
    -- ------------------------------------------------------------------
    pcall(function()
        local warn = WarnSound:Clone()
        warn.Parent = workspace
        warn.Volume = 7
        warn:Play()
        Debris:AddItem(warn, 24)

        local cc = Instance.new("ColorCorrectionEffect", Lighting)
        Debris:AddItem(cc, 24)
        cc.Name = "Warn"
        cc.TintColor = Color3.fromRGB(65, 138, 255)
        cc.Saturation = -0.7
        cc.Contrast = 0.2
        TweenService:Create(cc, TweenInfo.new(15), {
            TintColor = Color3.fromRGB(255, 255, 255),
            Saturation = 0,
            Contrast = 0,
        }):Play()

        shaker:ShakeOnce(10, 3, 0.1, 6, 2, 0.5)
    end)

    -- lần xuất hiện đầu tiên
    spawnRebound()

    -- quay lại thêm tối đa 3 lần, mỗi lần khi qua phòng mới
    local remaining = 3
    while remaining > 0 do
        if seekOrFinal() then
            break
        end
        ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
        remaining = remaining - 1
        wait(2)
        spawnRebound()
    end

    -- thành tựu "Out Of Many Rebounds"
    local image = "rbxassetid://12231244908"
    pcall(function()
        local iconId = game:GetService("BadgeService"):GetBadgeInfoAsync(2129254734).IconImageId
        image = "rbxassetid://" .. tostring(iconId)
    end)

    pcall(function()
        local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
        DoorsNotify({
            Style = "UNLOCKED ACHIEVEMENT",
            Title = "Out Of Many Rebounds",
            Description = "Back for more!",
            Reason = "Encounter Rebound.",
            Image = image,
            Time = 5
        })
    end)
end

task.spawn(runRebound)

-- ======================================================================
-- SHOCKER - BẢN CHẠY 1 LẦN (tách từ script DOORS "Hardcore")
-- Nhập script là Shocker xuất hiện luôn đúng 1 lần, không lặp lại.
-- Muốn chạy lại thì execute lại.
--
-- Cách hoạt động: Shocker hiện ra trước mặt bạn. Nếu bạn nhìn nó quá
-- 2 giây thì bị choáng (đứng im), nó lao vào bạn và gây 30 sát thương.
-- Nếu bạn quay đi kịp thì nó biến mất.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- START_DELAY: số giây đợi trước khi Shocker xuất hiện (0 = ngay lập tức)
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
-- PHẦN: TẢI MODEL SHOCKER
-- ======================================================================
local ShockerModel = game:GetObjects("rbxassetid://11547803978")[1]

-- ======================================================================
-- PHẦN: HÀM HIỂN THỊ HINT KHI CHẾT
-- Ghi DeathCause + firesignal DeathHint (50 frame) giống DEATHMESSAGE gốc.
-- ======================================================================
local function DeathHint(lines, deathCause)
    spawn(function()
        for _ = 1, 50 do
            wait()
            pcall(function()
                ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = deathCause
                firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, lines, "Blue")
            end)
        end
    end)
end

-- ======================================================================
-- PHẦN: CAMERA SHAKER
-- ======================================================================
local CameraShaker = require(ReplicatedStorage.CameraShaker)
local camera = workspace.CurrentCamera
local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
    camera.CFrame = camera.CFrame * cf
end)
shaker:Start()

-- ======================================================================
-- PHẦN: THÀNH TỰU "Shocking Experience"
-- ======================================================================
local function giveAchievement()
    pcall(function()
        
        
        local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
        DoorsNotify({
            Style = "UNLOCKED ACHIEVEMENT",
            Title = "Shocking Experience",
            Description = "Look at me.",
            Reason = "Encounter Shocker.",
            Image = "rbxassetid://17857830685",
            Time = 5
        })
    end)
end

-- ======================================================================
-- PHẦN: SHOCKER XUẤT HIỆN (CHỈ 1 LẦN)
-- ======================================================================
local function spawnShocker()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    -- tạo Shocker, đặt cách người chơi 5-20 stud ở phía trước
    local model = ShockerModel:Clone()
    model.Parent = workspace
    local part = model:FindFirstChildWhichIsA("BasePart")
    part.CFrame = root.CFrame * CFrame.new(0, 0, -math.random(5, 20))
    part.PlaySound:Play()

    -- Shocker có đang nằm trong màn hình không
    local function isOnScreen()
        local _, onScreen = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
        return onScreen
    end

    -- nhìn liên tục 2 giây thì tính là "đã nhìn vào Shocker"
    local looked = false
    spawn(function()
        wait(2)
        if isOnScreen() then
            looked = true
        end
    end)

    -- đợi tới khi đã nhìn đủ 2 giây, hoặc quay đi (Shocker rời màn hình)
    repeat
        wait()
        if looked then
            break
        end
    until not isOnScreen()

    if looked then
        -- --------------------------------------------------------------
        -- Bị choáng: đứng im, Shocker hét rồi lao vào người chơi
        -- --------------------------------------------------------------
        spawn(function()
            while looked do
                wait()
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
                if hum then
                    hum.WalkSpeed = 0
                end
            end
        end)

        part["HORROR SCREAM 15"]:Play()

        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = LocalPlayer.Character.HumanoidRootPart.CFrame}
        ):Play()
        wait(0.4)

        local hum = LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
        hum:TakeDamage(30)
        shaker:Shake(CameraShaker.Presets.Explosion)
        DeathHint({
            "You died to who you call Shocker..",
            "Dont look at it or it stuns you!",
        }, "Shocker")

        -- chìm xuống đất, tắt tiếng rồi xoá
        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -10, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        wait(1)
        model:Destroy()
        wait(2)
        looked = false   -- hết choáng

        giveAchievement()
    else
        -- --------------------------------------------------------------
        -- Quay đi kịp: Shocker chìm xuống đất rồi biến mất
        -- --------------------------------------------------------------
        giveAchievement()

        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -20, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        wait(1)
        model:Destroy()
    end
end

-- ======================================================================
-- PHẦN: CHẠY 1 LẦN
-- ======================================================================
task.spawn(function()
    if START_DELAY > 0 then
        wait(START_DELAY)
    end
    pcall(spawnShocker)
end)

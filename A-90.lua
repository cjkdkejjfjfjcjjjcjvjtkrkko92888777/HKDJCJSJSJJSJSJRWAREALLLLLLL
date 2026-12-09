-- ======================================================================
-- A-90 STANDALONE
-- Chạy 1 lần duy nhất, ngay lập tức. Không cooldown, không loop spawn,
-- không lệnh chat. (Tách từ hardcore_commented.lua, hàm a90())
-- ======================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mainUI = localPlayer.PlayerGui:WaitForChild("MainUI")

-- Camera shaker
local CameraShaker = require(ReplicatedStorage:WaitForChild("CameraShaker"))
local cameraShaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCFrame)
    camera.CFrame = camera.CFrame * shakeCFrame
end)
cameraShaker:Start()

-- UI / module của game
local jumpscare = mainUI.Jumpscare.Jumpscare_A90
local a90Sounds = mainUI.Initiator.Main_Game.RemoteListener.Modules.A90
local gameModule = require(mainUI.Initiator.Main_Game) -- có .cam và .hum

local mainSound = SoundService.Main

-- Trạng thái
local running = true          -- vòng lặp static lúc đầu
local playerMoved = false     -- true nếu người chơi di chuyển / xoay camera (= vi phạm "đừng nhìn")
local staticLoopActive = false -- vòng lặp static sau khi bị hit
local startLook = gameModule.cam.CFrame.LookVector
local intensity = 0

-- Chuẩn bị âm thanh / hình ảnh
mainSound.Volume = 0

jumpscare.Face.Image = "http://www.roblox.com/asset/?id=12635832722"
jumpscare.FaceAngry.Image = "http://www.roblox.com/asset/?id=12635955412"

a90Sounds.Spawn.SoundGroup = nil
a90Sounds.Hit.SoundGroup = nil
a90Sounds.Spawn:Play()

jumpscare.BackgroundTransparency = 1
jumpscare.Face.Visible = true
jumpscare.FaceAngry.Visible = false
jumpscare.Static.Visible = true
jumpscare.Static2.Visible = true
jumpscare.Static.ImageTransparency = 1
jumpscare.Static2.ImageTransparency = 1
jumpscare.Face.ImageColor3 = Color3.new(0, 0, 0)
jumpscare.Face.Rotation = Random.new():NextNumber(-5, 5)
jumpscare.Face.Position = UDim2.new(
    Random.new():NextNumber(10, 90) / 100, 0,
    Random.new():NextNumber(10, 90) / 100, 0
)
jumpscare.Visible = true

task.wait(0.03)
jumpscare.Face.ImageColor3 = Color3.new(1, 1, 1)

task.wait(0.28)
jumpscare.BackgroundTransparency = 0
jumpscare.Face.Rotation = 0
jumpscare.Face.Position = UDim2.new(0.5, 0, 0.49, 0)

task.wait(0.03)
jumpscare.StopIcon.Visible = true
jumpscare.BackgroundColor3 = Color3.new(0, 0, 0)
jumpscare.BackgroundTransparency = 1
jumpscare.Static.ImageTransparency = 0.8
jumpscare.Static2.ImageTransparency = 0.8

-- Sau 0.2s: ẩn StopIcon và bắt đầu rung static + kiểm tra người chơi có cử động không
task.delay(0.2, function()
    jumpscare.StopIcon.Visible = false
    while running do
        local flicker = math.random(0, 1)
        local range = 100 + intensity * 0.5
        intensity = intensity + 15
        task.wait(0.03)

        jumpscare.Static.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(0, 100) / 100, 0)
        jumpscare.Static.Rotation = math.random(0, 1) * 180
        jumpscare.Static2.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(0, 100) / 100, 0)
        jumpscare.Static2.Rotation = math.random(0, 1) * 180
        jumpscare.Face.Position = UDim2.new(0.5, 0, 0.49, math.random(-1, 1))

        jumpscare.FaceAngry.Position = UDim2.new(
            0.5 + Random.new():NextNumber(-range, range) / 50000, 0,
            0.49 + Random.new():NextNumber(-range, range) / 30000, math.random(-1, 1)
        )
        jumpscare.FaceAngry.Rotation = Random.new():NextNumber(-1, 1) * (intensity * 0.0015)
        jumpscare.FaceAngry.ImageColor3 = Color3.new(1, flicker, flicker)

        if not playerMoved then
            if (startLook - gameModule.cam.CFrame.LookVector).Magnitude > 0.4 then
                playerMoved = true
            elseif gameModule.hum.MoveDirection.Magnitude > 0.4 then
                playerMoved = true
            end
        end
    end
end)

task.wait(0.3)
jumpscare.BackgroundColor3 = Color3.new(0, 0, 0)
jumpscare.BackgroundTransparency = 0
jumpscare.Static.ImageTransparency = 0
jumpscare.Static2.ImageTransparency = 0.5

task.wait(0.03)
jumpscare.Face.ImageColor3 = Color3.new(1, 0, 0)

task.wait(0.03)
jumpscare.Visible = false

task.wait(0.08)

if playerMoved then
    -- ============ BỊ HIT ============
    staticLoopActive = true
    jumpscare.Visible = true
    a90Sounds.Hit:Play()

    task.wait(0.03)
    jumpscare.Face.ImageColor3 = Color3.new(1, 1, 1)

    task.wait(0.03)
    jumpscare.BackgroundTransparency = 0
    jumpscare.Static.ImageTransparency = 0
    jumpscare.Static2.ImageTransparency = 0.5

    task.wait(0.067)
    jumpscare.FaceAngry.Size = UDim2.new(0.8, 0, 0.8, 0)
    jumpscare.FaceAngry.Rotation = 0
    jumpscare.FaceAngry.ImageTransparency = 0
    jumpscare.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
    jumpscare.FaceAngry.Visible = true

    task.wait(0.067)
    jumpscare.FaceAngry.ImageColor3 = Color3.new(1, 1, 1)
    jumpscare.Face.Visible = false

    task.wait(0.75)
    local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.Health = humanoid.Health - 70
    end

    firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, {
        "You died to an entity called Cower...",
        "Its the same as A-90...",
        "React Fast and Dont Move a Muscle!",
    }, "Blue")

    task.wait(0.1)
    jumpscare.FaceAngry.Visible = false
    jumpscare.BackgroundColor3 = Color3.new(1, 1, 1)
    jumpscare.Static.ImageTransparency = 1
    jumpscare.Static2.ImageTransparency = 1

    task.wait(0.067)
    jumpscare.BackgroundColor3 = Color3.new(1, 0, 0)

    task.wait(0.067)
    jumpscare.BackgroundColor3 = Color3.new(0, 0, 0)

    task.wait(0.067)
    cameraShaker:ShakeOnce(25, 8, 0, 4)
    running = false

    task.wait(0.03)
    a90Sounds.Spawn:Stop()

    jumpscare.BackgroundTransparency = 1
    jumpscare.Static.ImageTransparency = 0.5
    jumpscare.Static2.ImageTransparency = 0.5
    TweenService:Create(jumpscare.Static, TweenInfo.new(20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency = 1}):Play()
    TweenService:Create(jumpscare.Static2, TweenInfo.new(5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency = 1}):Play()

    local scale = Random.new():NextNumber(2, 3)
    jumpscare.FaceAngry.Rotation = Random.new():NextNumber(-3, 3)
    jumpscare.FaceAngry.Visible = true
    jumpscare.FaceAngry.ImageColor3 = Color3.new(1, 0, 0)
    jumpscare.FaceAngry.Size = UDim2.new(scale, 0, scale, 0)
    TweenService:Create(jumpscare.FaceAngry, TweenInfo.new(5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency = 1}):Play()

    mainSound.Volume = 0
    mainSound.EqualizerSoundEffect.Enabled = true
    mainSound.EqualizerSoundEffect.HighGain = -50
    mainSound.EqualizerSoundEffect.LowGain = 10
    mainSound.EqualizerSoundEffect.MidGain = -50
    TweenService:Create(
        mainSound.EqualizerSoundEffect,
        TweenInfo.new(15, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut),
        {LowGain = 0, HighGain = 0, MidGain = 0}
    ):Play()
    TweenService:Create(
        mainSound,
        TweenInfo.new(5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        {Volume = 1}
    ):Play()

    -- Static nhiễu trong 20 giây sau khi hit
    task.spawn(function()
        while staticLoopActive do
            local range = 100.1
            task.wait()
            jumpscare.Static.Position = UDim2.new(Random.new():NextNumber(0, range) / 100, 0, Random.new():NextNumber(0, range) / 100, 0)
            jumpscare.Static.Rotation = math.random(0, 1) * 180
            jumpscare.Static2.Position = UDim2.new(Random.new():NextNumber(0, range) / 100, 0, Random.new():NextNumber(0, range) / 100, 0)
            jumpscare.Static2.Rotation = math.random(0, 1) * 180
        end
    end)

    task.delay(20, function()
        staticLoopActive = false
        jumpscare.Visible = false
        jumpscare.BackgroundTransparency = 0
        jumpscare.Static.ImageTransparency = 1
        jumpscare.Static2.ImageTransparency = 1
    end)
else
    -- ============ NÉ THÀNH CÔNG ============
    a90Sounds.Spawn:Stop()
    jumpscare.BackgroundTransparency = 1
    jumpscare.Visible = false
    cameraShaker:ShakeOnce(5, 10, 0.1, 1)
    running = false
    mainSound.Volume = 1
end

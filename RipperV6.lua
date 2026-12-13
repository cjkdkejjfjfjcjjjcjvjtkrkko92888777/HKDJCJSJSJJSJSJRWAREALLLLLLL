game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

-- ======================================================================
-- RIPPER - BẢN CHẠY NGAY 1 LẦN (tách từ script DOORS "Hardcore")
-- Nhập script là Ripper spawn luôn, chạy đúng 1 lần, không có interval,
-- không đợi qua phòng mới. Muốn chạy lại thì execute lại.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- SCARE_SOUND_URL: bản gốc dùng 1 Sound RỖNG (không có SoundId) cho track3,
-- nên mặc định im lặng. Nếu muốn có tiếng hét, điền link mp3 vào đây.
-- ======================================================================
local SCARE_SOUND_URL = nil         -- vd: "https://.../death.mp3?raw=true"

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local LocalPlayer = Players.LocalPlayer

-- ======================================================================
-- PHẦN: TẢI MODEL RIPPER
-- Model gốc (rbxassetid://12272798431) chứa "Ripe" (có Ambush, Spawn, ripe.ParticleEmitter...)
-- ======================================================================

local RipperModel = game:GetObjects("rbxassetid://12797541507")[1]

-- ======================================================================
-- PHẦN: SOUND CHO JUMPSCARE (track3 trong bản gốc)
-- ======================================================================
local ScareSound = Instance.new("Sound")
if SCARE_SOUND_URL then
    local ok, id = pcall(function()
        writefile("ripper_scare.mp3", game:HttpGet(SCARE_SOUND_URL))
        return (getcustomasset or getsynasset)("ripper_scare.mp3")
    end)
    if ok then
        ScareSound.SoundId = id
    end
end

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
-- PHẦN: RIPPER (CHẠY NGAY)
-- ======================================================================
local function runRipper()
    local caught = false             -- đã bắt được người chơi (dùng chung với canSeePlayer)
    local shakeRange = 80            -- khoảng cách bắt đầu rung camera

    -- Camera shaker
    local CameraShaker = require(ReplicatedStorage.CameraShaker)
    local camera = workspace.CurrentCamera
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    local firstSpeed = 1000         -- tốc độ tween đầu tiên (gần như dịch chuyển tức thì)
    local chaseSpeed = 100           -- tốc độ đuổi sau đó
    local lift = Vector3.new(0, 5, 0)
    local hitFlag = false            -- đã bắt được người chơi -> dừng vòng theo dõi
    local lightTween = TweenInfo.new(3)
    local redLight = {Color = Color3.new(1, 0, 0.133333)}

    shaker:Shake(CameraShaker.Presets.Earthquake)

    -- đèn đỏ toàn bộ phòng
    for _, inst in pairs(workspace.CurrentRooms:GetDescendants()) do
        if inst:IsA("Light") then
            TweenService:Create(inst, lightTween, redLight):Play()
            if inst.Parent.Name == "LightFixture" then
                TweenService:Create(inst.Parent, lightTween, redLight):Play()
            end
        end
    end

    -- spawn model Ripper
    local ripperClone = RipperModel:Clone()
    ripperClone.Parent = workspace
    local ripe = ripperClone.Ripe
    ripe.Ambush.Volume = 0
    local spawnSound = ripe.Spawn:Clone()
    spawnSound.Parent = workspace
    spawnSound.TimePosition = 0
    spawnSound:Play()
    spawnSound.Volume = 6

    -- kiểm tra tầm nhìn: tia từ Ripper tới người chơi có trúng nhân vật không
    local function canSeePlayer(character, range)
        if caught == true then
            return
        end
        if workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50") then
            return false
        end
        local hit = workspace:FindPartOnRay(
            Ray.new(ripe.Position, (character.HumanoidRootPart.Position - ripe.Position).unit * range),
            ripe
        )
        if hit then
            if hit:IsDescendantOf(character) then
                caught = true
                return true
            end
            return nil
        end
        return false
    end

    -- vòng theo dõi: jumpscare nếu thấy người chơi (không trốn) + rung camera khi ở gần
    spawn(function()
        repeat
            if ripe == nil then
                break
            end
            wait(0.2)
            local plr = LocalPlayer

            if plr.Character ~= nil then
                if not plr.Character:GetAttribute("Hiding") then
                    if canSeePlayer(plr.Character, 50) then
                        hitFlag = true

                        local gui = Instance.new("ScreenGui")
                        local img = Instance.new("ImageLabel")
                        gui.Name = "Noise"
                        gui.Parent = plr:WaitForChild("PlayerGui")
                        gui.IgnoreGuiInset = true
                        img.Parent = gui
                        img.BackgroundTransparency = 1
                        img.Size = UDim2.new(1, 0, 1, 0)
                        img.Image = "rbxassetid://236542974"
                        img.ImageTransparency = 1

                        coroutine.wrap(function()
                            local char = LocalPlayer.Character
                            local deathRipe = workspace.Death.Ripe
                            local clone = deathRipe:Clone()
                            clone.Parent = workspace
                            clone.Position = deathRipe.Position
                            for _, obj in ipairs(clone.ripe:GetDescendants()) do
    if obj:IsA("ParticleEmitter") then
        obj.Texture = "rbxassetid://11816152645"
    end
end

                            for _, d in pairs(clone:GetDescendants()) do
                                if d:IsA("ParticleEmitter") then
                                    spawn(function()
                                        d.Rate = 9999
                                        wait(0.25)
                                        d.TimeScale = 0
                                    end)
                                elseif d:IsA("Sound") then
                                    d.Volume = 0
                                end
                            end
                            deathRipe:Destroy()

                            local sound = Instance.new("Sound", workspace)
                            sound.SoundId = "rbxassetid://372770465"
                            sound.Volume = 10
                            sound.Pitch = 0.7

                            local track3 = ScareSound:Clone()
                            track3.Parent = workspace
                            track3.Volume = 3
                            track3.Pitch = 1

                            local camPart = Instance.new("Part", workspace)
                            camPart.Transparency = 1
                            camPart.CanCollide = false
                            camPart.CanTouch = false
                            camPart.Anchored = true
                            camPart.Name = "pants pooper"
                            char:FindFirstChild("HumanoidRootPart").Anchored = true
                            camPart.CFrame = workspace.Camera.CFrame

                            track3:Play()
                            workspace.Camera.CameraType = Enum.CameraType.Scriptable

                            local scareActive = true
                            local noiseImages = {8482795900, 236542974, 184251462, 236777652}
                            spawn(function()
                                while true do
                                    if not RunService.RenderStepped:Wait() then
                                        break
                                    end
                                    if not scareActive then
                                        break
                                    end
                                    workspace.Camera.CFrame = camPart.CFrame
                                    gui.ImageLabel.Image = "rbxassetid://" .. noiseImages[math.random(1, #noiseImages)]
                                end
                            end)

                            local lookTween = TweenService:Create(
                                camPart,
                                TweenInfo.new(0.3, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
                                {CFrame = CFrame.lookAt(camPart.Position, clone.Position)}
                            )
                            lookTween:Play()
                            lookTween.Completed:Wait()
                            wait(1)

                            TweenService:Create(gui.ImageLabel, TweenInfo.new(2), {ImageTransparency = 0}):Play()
                            sound:Play()
                            sound.Volume = 0
                            TweenService:Create(sound, TweenInfo.new(2), {Volume = 10}):Play()
                            wait(2)

                            scareActive = false
                            TweenService:Create(gui.ImageLabel, TweenInfo.new(1), {ImageTransparency = 1}):Play()
                            TweenService:Create(sound, TweenInfo.new(1), {Volume = 0}):Play()
                            clone.Anchored = false
                            clone.CanCollide = false
                            char:FindFirstChild("HumanoidRootPart").Anchored = false

                            LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid"):TakeDamage(100)
                            DeathHint({
                                "You died to who you call Ripper...",
                                "You can tell his presence by the lights and his scream.",
                                "Hide when he does this!",
                            }, "Blue", "Ripper")
                            ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = "Ripper"
                        end)()
                    end
                end
            end

            -- rung camera khi Ripper ở gần
            if plr.Character ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") then
                if (ripe.Position - plr.Character:FindFirstChild("HumanoidRootPart").Position).magnitude < shakeRange then
                    shaker:ShakeOnce(15, 25, 0, 2, 1, 6)
                end
            end
        until hitFlag
    end)

    -- âm thanh Ambush của Ripper
    Debris:AddItem(spawnSound, 10)
    ripe.Ambush:Stop()
    local ambush = ripe.Ambush
    ambush.SoundId = "rbxassetid://6963538865"
    ambush.Volume = 10
    ambush.RollOffMinDistance = 5
    ambush.PlaybackSpeed = 0.37
    ambush.TimePosition = 0
    ambush.Volume = 10
    wait(8)
    ripe.Ambush:Play()
    TweenService:Create(ripe.Ambush, TweenInfo.new(6), {Volume = 0.8}):Play()

    -- đuổi theo qua các phòng (node pathfind hoặc RoomExit)
    local rooms = workspace.CurrentRooms
    local speed = firstSpeed
    for i = 1, 100 do
        local room = rooms:FindFirstChild(tostring(i))
        if room then
            local nodes = room:FindFirstChild("PathfindNodes")
            if nodes then
                for n = 1, #nodes:GetChildren() do
                    local node = nodes:FindFirstChild(tostring(n))
                    if node then
                        local tween = TweenService:Create(
                            ripe,
                            TweenInfo.new((ripe.Position - node.Position).Magnitude / speed, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                            {CFrame = node.CFrame + lift}
                        )
                        tween:Play()
                        tween.Completed:Wait()
                    end
                end
            else
                local tween = TweenService:Create(
                    ripe,
                    TweenInfo.new((ripe.Position - room.RoomExit.Position).Magnitude / speed, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                    {CFrame = room.RoomExit.CFrame + lift}
                )
                tween:Play()
                tween.Completed:Wait()
            end
            speed = chaseSpeed
        end
    end

    -- mở cửa phòng hiện tại, nổ + biến mất
    local latest = ReplicatedStorage.GameData.LatestRoom.Value
    local currentRoom = workspace.CurrentRooms[tostring(latest)]
    currentRoom:WaitForChild("Door").ClientOpen:FireServer()

    local boom = Instance.new("Sound", ripe)
    boom.Volume = 10
    boom.SoundId = "rbxassetid://1837829565"
    boom:Play()
    shaker:Shake(CameraShaker.Presets.Explosion)
    wait(1)
    ripe.Anchored = false
    ripe.CanCollide = false
    Debris:AddItem(ripperClone, 5)

    -- thành tựu "Torn Apart"

    
    local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()

DoorsNotify({
    Style = "UNLOCKED ACHIEVEMENT",
    Title = "Torn Apart",
    Description = "Dont leave to early..",
    Reason = "Encounter Ripper.",
    Image = "rbxassetid://12231244908",
    Time = 5
})

   
    spawn(function()
        unlock(nil, "Join")
    end)
end

task.spawn(runRipper)

-- ======================================================================
-- A-60 - BẢN CHẠY NGAY (tách từ script DOORS "Hardcore")
-- Nhập script là A-60 xuất hiện luôn, không đợi 680 giây.
-- Sau đó vẫn lặp lại mỗi 680 giây như bản gốc (bỏ qua lượt nếu Seek đang chạy).
-- Execute lại sẽ dừng vòng lặp cũ, không bị chồng 2 vòng.
-- ======================================================================
local screamm
-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local LocalPlayer = Players.LocalPlayer

local CameraShaker = require(ReplicatedStorage.CameraShaker)
local LIBRARY_URL = "https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/BackupSource.lua"
local LOOP_DELAY = 800 -- giây giữa 2 lần A-60 xuất hiện (giống bản gốc)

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

-- Âm thanh jumpscare của A-60 (cùng file với bản gốc)
local A60Sound = downloadSound(
    "https://github.com/thelostw3r/ScriptsForMyModes/raw/refs/heads/main/asixtyScareOmg.mp3?raw=true",
    "asixtyScareOmg"
)

-- ======================================================================
-- PHẦN: HÀM HIỂN THỊ HINT KHI CHẾT
-- Ghi DeathCause + firesignal DeathHint (50 frame) giống DEATHMESSAGE gốc.
-- ======================================================================
local function DeathHint(lines, color, deathCause)
    task.spawn(function()
        for _ = 1, 50 do
            task.wait()
            pcall(function()
                ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = deathCause
                firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, lines, color)
            end)
        end
    end)
end

-- ======================================================================
-- PHẦN: CẢNH CHẾT (KHI A-60 BẮT ĐƯỢC NGƯỜI CHƠI)
-- Bản sao RushNew bay vào camera, camera rung, màn hình đỏ tối dần,
-- người chơi bị trừ 100 máu rồi hiện hint chết.
-- ======================================================================
local function deathScene(rushPart)
    
end

-- ======================================================================
-- PHẦN: SPAWN A-60 (MỘT LẦN)
-- Tạo entity qua thư viện (createEntity), gắn hook cho lúc xuất hiện / biến mất.
-- Thư viện được tải lại mỗi lần spawn, giống bản gốc.
-- ======================================================================
local function spawnA60()
    local library = loadstring(game:HttpGet(LIBRARY_URL))()
    local entity = library.createEntity({
        Model = "12913032622",
        Speed = 400,
        DelayTime = 8,
        HeightOffset = 0.5,
        CanKill = false,
        FlickerLights = {false, 4},
        Cycles = {Min = 6, Max = 6, WaitTime = 0.05},
        CamShake = {true, {30, 30, 0.1, 1}, 50},
        Jumpscare = {false, {
            Image1 = "rbxassetid://11394048190",
            Image2 = "rbxassetid://11395251069",
            Shake = true,
            Sound1 = {10483790459, {Volume = 0.5}},
            Sound2 = {10483837590, {Volume = 0.5}},
            Flashing = {true, Color3.fromRGB(255, 0, 0)},
            Tease = {Min = 1, Max = 3, true},
        }},
        CustomDialog = {
            "You died to an enitity designated as B-60",
        "Its as same as A-60 but much more aggressive ",
        "Learn to survive against it like how you do with A-60",
        },
    })

    local alive = true -- A-60 còn tồn tại; false thì các vòng lặp của lần này dừng

    -- ------------------------------------------------------------------
    -- Khi A-60 xuất hiện: bật nhạc tĩnh, vòng kiểm tra tầm nhìn, đổi mặt
    -- ------------------------------------------------------------------
    entity.Debug.OnEntitySpawned = function()
    local spawns = Instance.new("Sound") 
    spawns.Parent = workspace 
    spawns.Volume = 0.5
    spawns.PlaybackSpeed = 1.2
    spawns.SoundId = "rbxassetid://9125712561" 
    spawns:Play() 
    
    task.spawn(function() 
    task.wait(5)
    screamm = Instance.new("Sound") 
    screamm.Parent = workspace 
    screamm.Volume = 1
    screamm.PlaybackSpeed = 0.9
    screamm.Looped = true
    screamm.SoundId = "rbxassetid://9125713633" 
    screamm:Play() 
    end)
        local model = workspace:FindFirstChild("B-60")
        local rushPart = model and model:FindFirstChild("RushNew")
        if not rushPart then
            return
        end

        local caught = false -- đã bắt được người chơi (mỗi lần xuất hiện chỉ jumpscare 1 lần)

        -- tia từ A-60 tới người chơi có trúng nhân vật không
        local function canSeePlayer(character, range)
            if caught or workspace:FindFirstChild("SeekMovingNewClone") then
                return false
            end
            local root = character:FindFirstChild("HumanoidRootPart")
            if not root then
                return false
            end
            local direction = (root.Position - rushPart.Position).Unit * range
            local hit = workspace:FindPartOnRay(Ray.new(rushPart.Position, direction), rushPart)
            if hit and hit:IsDescendantOf(character) then
                caught = true
                -- tắt âm thanh của A-60 rồi chạy cảnh chết
                for _, sound in ipairs(rushPart:GetDescendants()) do
                    if sound:IsA("Sound") then
                        sound:Destroy()
                    end
                end
                task.spawn(function() 
                local camera = workspace.CurrentCamera
    local character = game.Players.LocalPlayer.Character

    -- GUI: JumpscareEnd (khuôn mặt đang phóng to) và Full (khung đích)
    local gui = Instance.new("ScreenGui")
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local jumpscareEnd = Instance.new("ImageLabel")
    jumpscareEnd.Name = "JumpscareEnd"
    jumpscareEnd.Parent = gui
    jumpscareEnd.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    jumpscareEnd.BackgroundTransparency = 1
    jumpscareEnd.Position = UDim2.new(0.468161434, 0, 0.455128193, 0)
    jumpscareEnd.Size = UDim2.new(0.0636771321, 0, 0.0884615406, 0)
    jumpscareEnd.Image = "rbxassetid://0"
    jumpscareEnd.ImageColor3 = Color3.fromRGB(255, 0, 4)

    local full = Instance.new("ImageLabel")
    full.Name = "Full"
    full.Parent = gui
    full.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    full.BackgroundTransparency = 1
    full.Position = UDim2.new(-0.0609865487, 0, -0.224358946, 0)
    full.Size = UDim2.new(1.12197304, 0, 1.44743586, 0)
    full.Image = "http://www.roblox.com/asset/?id=11151804223"
    full.ImageTransparency = 1

    -- RushNew: bản sao của A-60 gắn vào camera
    local rushClone = rushPart:Clone()
    rushClone.Name = "A-60_SCARE"
    rushClone.Parent = camera
    
    print("Original:", rushPart:FindFirstChild("IMAGEIDS", true))
print("Clone:", rushClone:FindFirstChild("IMAGEIDS", true))

    -- đổi texture mặt liên tục (chạy tới khi bản sao bị hủy)
    task.spawn(function()
        while rushClone.Parent do
            RunService.Heartbeat:Wait()
            local faces = rushPart:FindFirstChild("IMAGEIDS", true):GetChildren()
            rushClone:FindFirstChild("Main", true):FindFirstChild("Face", true).Texture = faces[math.random(1, #faces)].Image
            task.wait(Random.new():NextNumber(0, 0.016))
        end
    end)

    -- tắt âm thanh của bản sao (chỉ giữ hình)
    for _, sound in ipairs(rushClone:GetDescendants()) do
        if sound:IsA("Sound") then
            sound:Destroy()
        end
    end

    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    -- âm thanh scare + rung camera mạnh
    local scareSound = A60Sound:Clone()
    scareSound.Parent = workspace
    scareSound.Volume = 6
    scareSound.PlaybackSpeed = 1.2
    scareSound:Play()
    shaker:ShakeOnce(25, 25, 0, 4, 90, 60)

    -- màn hình đỏ sáng lên
    local colorCorrection = Instance.new("ColorCorrectionEffect", Lighting)
    TweenService:Create(colorCorrection, TweenInfo.new(0.5), {
        Brightness = 0.2,
        Contrast = 0.2,
        Saturation = -0.2,
        TintColor = Color3.fromRGB(0, 0, 255),
    }):Play()

    -- bản sao bám theo camera trong 0.5 giây, sau đó bay lùi ra xa
    local following = true
    local offset = Vector3.new(0, -1.2, -5)
    task.spawn(function()
        while following do
            RunService.RenderStepped:Wait()
            rushClone.CFrame = rushClone.CFrame:Lerp(camera.CFrame * CFrame.new(offset), 0.8)
        end
        TweenService:Create(rushClone, TweenInfo.new(1), {
            CFrame = camera.CFrame * CFrame.new(Vector3.new(0, -1.2, 45)),
        }):Play()
    end)

    task.wait(0.5)
    following = false

    -- khuôn mặt phóng to lên màn hình
    jumpscareEnd.Image = rushClone:FindFirstChild("Main"):FindFirstChild("Face").Texture
    TweenService:Create(jumpscareEnd, TweenInfo.new(0.5), {
        Size = full.Size,
        Position = full.Position,
        Rotation = math.random(-20, 20),
    }):Play()
    TweenService:Create(colorCorrection, TweenInfo.new(10), {
        Brightness = 0,
        Contrast = 0,
        Saturation = 0,
        TintColor = Color3.fromRGB(255, 255, 255),
    }):Play()

    -- trừ máu + hint chết
    local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
    if humanoid then
        humanoid:TakeDamage(100)
    end
    DeathHint({
        "You died to an enitity designated as B-60",
        "Its as same as A-60 but much more aggressive ",
        "Learn to survive against it like how you do with A-60",
    }, "Blue", "B-60")

    task.wait(0.5)
    TweenService:Create(jumpscareEnd, TweenInfo.new(0.5), {ImageTransparency = 1}):Play()
    Debris:AddItem(rushClone, 1)
    Debris:AddItem(gui, 2)
    Debris:AddItem(colorCorrection, 13)
    end) 
                return true
            end
            return false
        end

        -- mỗi 0.5 giây: người chơi không trốn mà nằm trong tầm nhìn thì bị bắt
        task.spawn(function()
            while alive do
                task.wait(0.5)
                local character = LocalPlayer.Character
                if character and not character:GetAttribute("Hiding") then
                    canSeePlayer(character, 50)
                end
            end
        end)

        -- nhạc tĩnh + khuôn mặt A-60 đổi liên tục trên RushNew
        rushPart.Static:Play()
        rushPart.Static.Pitch = 1.6
        task.spawn(function()
            while alive do
                RunService.Heartbeat:Wait()
                local faces = rushPart.IMAGEIDS:GetChildren()
                rushPart.Main.Face.Texture = faces[math.random(1, #faces)].Image
                task.wait(Random.new():NextNumber(0, 0.07))
            end
        end)
    end

    -- ------------------------------------------------------------------
    -- Khi A-60 biến mất: âm thanh rời đi, màn hình đỏ tối dần, rung camera,
    -- và thành tựu (nếu đủ điều kiện)
    -- ------------------------------------------------------------------
    entity.Debug.OnEntityDespawned = function()
        alive = false
screamm:Destroy()
        -- âm thanh rời đi: tự tắt nếu người chơi đã chết
        local leaveSound = Instance.new("Sound")
        leaveSound.SoundId = "rbxassetid://7757472223"
        leaveSound.Volume = 10
        leaveSound.Pitch = 0.1
        leaveSound.Parent = workspace
        leaveSound:Play()
        Debris:AddItem(leaveSound, 25)
        task.spawn(function()
            while leaveSound.Playing do
                task.wait(0.5)
                local character = LocalPlayer.Character
                local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
                if humanoid and humanoid.Health == 0 then
                    leaveSound:Destroy()
                end
            end
        end)
        TweenService:Create(leaveSound, TweenInfo.new(23), {Volume = 0}):Play()

        -- màn hình đỏ tối dần rồi trở lại bình thường trong 15 giây
        local despawnEffect = Instance.new("ColorCorrectionEffect")
        despawnEffect.Name = "Despawn"
        despawnEffect.TintColor = Color3.fromRGB(0, 0, 255)
        despawnEffect.Saturation = -0.7
        despawnEffect.Contrast = 0.2
        despawnEffect.Parent = Lighting
        Debris:AddItem(despawnEffect, 40)
        TweenService:Create(despawnEffect, TweenInfo.new(15), {
            TintColor = Color3.fromRGB(255, 255, 255),
            Saturation = 0,
            Contrast = 0,
        }):Play()

        -- rung camera lần cuối
        local camera = workspace.CurrentCamera
        local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
            camera.CFrame = camera.CFrame * cf
        end)
        shaker:Start()
        shaker:ShakeOnce(5, 45, 0.1, 20, 2, 20)

        -- Thành tựu "A nostalgic fright...": bản gốc chỉ mở khi getgenv().death == true.
        -- Cờ này do callback OnDeath của entity khác đặt; script này không có entity đó
        -- nên nhánh này thường không chạy. Giữ lại để giống bản gốc.
        if getgenv().death == true then
           
            local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
            DoorsNotify({
                Style = "UNLOCKED ACHIEVEMENT",
                Title = "A aggressive fright... ",
                Description = "I will do what i has told... ",
                Reason = "Encounter and survive the rare Entity called B-60",
                Image = "rbxassetid://138084439666778",
                Time = 5
            })
        end
    end

    entity.Debug.OnEntityStartMoving = function() end
    library.runEntity(entity)
end

-- ======================================================================
-- PHẦN: VÒNG LẶP A-60 (CHẠY NGAY)
-- Lần đầu spawn luôn, sau đó cứ 680 giây spawn lại.
-- Lượt nào có SeekMovingNewClone đang chạy thì bỏ qua (giống bản gốc).
-- Execute lại: runId mới được đặt, vòng lặp cũ thấy khác và tự dừng.
-- ======================================================================
local runId = {}
getgenv().A60RunId = runId
getgenv().death = false

task.spawn(function()
    while getgenv().A60RunId == runId do
        if workspace:FindFirstChild("SeekMovingNewClone") then
            getgenv().death = false -- như bản gốc: lượt bị bỏ qua thì reset cờ
        else
            local ok, err = pcall(spawnA60)
            if not ok then
                warn("[A-60] lỗi khi spawn: " .. tostring(err))
            end
        end
        task.wait(LOOP_DELAY)
    end
end)

-- ======================================================================
-- RIPPER - CHẠY 1 LẦN, DAO ĐỘNG GIỮA NODE THẤP NHẤT VÀ CAO NHẤT
-- Chu trình: spawn ở node thấp nhất
--   -> đi xuôi 10s -> teleport lên node cao nhất
--   -> đi ngược 10s -> teleport về node thấp nhất
--   -> đi xuôi 10s -> ... (lặp lại)
--   -> đủ 5 lần teleport thì despawn
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- ======================================================================
local SCARE_SOUND_URL = nil     -- vd: "https://.../death.mp3?raw=true"
local CHASE_SPEED     = 15     -- tốc độ di chuyển (studs/giây)
local LEG_TIME        = 15     -- mỗi chặng (xuôi/ngược) đi tối đa bao nhiêu giây rồi teleport
local TELEPORT_LIMIT  = 5       -- teleport đủ số lần này thì despawn
local AMBUSH_DELAY    = 0      -- chờ sau khi spawn trước khi bắt đầu di chuyển (như bản gốc, đặt 0 để bỏ)
local LIFT            = Vector3.new(0, 2, 0)
local SEE_RANGE       = 20      -- tầm tia nhìn bắt người chơi
local SHAKE_RANGE     = 50      -- khoảng cách bắt đầu rung camera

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
-- ======================================================================
local RipperModel = game:GetObjects("rbxassetid://12929265018")[1]

-- ======================================================================
-- PHẦN: SOUND CHO JUMPSCARE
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
-- PHẦN: HÀM HỖ TRỢ
-- ======================================================================

-- Hiển thị hint khi chết (giống DEATHMESSAGE gốc)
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

-- Lấy đường đi theo thứ tự: node thấp nhất (đầu) -> node cao nhất (cuối)
local function getPath()
    local rooms = {}
    for _, room in ipairs(workspace.CurrentRooms:GetChildren()) do
        local num = tonumber(room.Name)
        if num then
            table.insert(rooms, {num = num, room = room})
        end
    end
    table.sort(rooms, function(a, b)
        return a.num < b.num
    end)

    local points = {}
    for _, entry in ipairs(rooms) do
        local room = entry.room
        local nodesFolder = room:FindFirstChild("PathfindNodes")
        if nodesFolder then
            local nodes = nodesFolder:GetChildren()
            table.sort(nodes, function(a, b)
                return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
            end)
            for _, node in ipairs(nodes) do
                if node:IsA("BasePart") then
                    table.insert(points, node.Position + LIFT)
                end
            end
        else
            local exit = room:FindFirstChild("RoomExit")
            if exit then
                table.insert(points, exit.Position + LIFT)
            end
        end
    end
    return points
end

-- Đảo ngược danh sách điểm (dùng cho chặng đi ngược)
local function reverseList(list)
    local out = {}
    for i = #list, 1, -1 do
        table.insert(out, list[i])
    end
    return out
end

-- Đặt vị trí part (giữ nguyên hướng quay hiện tại)
local function setPosition(part, pos)
    part.CFrame = CFrame.new(pos) * part.CFrame.Rotation
end

-- ======================================================================
-- PHẦN: RIPPER (CHẠY NGAY)
-- ======================================================================
local function runRipper()
    local caught = false        -- đã bắt được người chơi (dùng chung với canSeePlayer)
    local hitFlag = false       -- đã bắt được người chơi -> dừng di chuyển & theo dõi
    local despawned = false     -- entity đã biến mất -> dừng vòng theo dõi

    -- Lấy đường đi; không có phòng nào thì thoát
    local path = getPath()
    if #path == 0 then
        return
    end

    -- Camera shaker
 local CameraShaker = require(ReplicatedStorage.CameraShaker)
    local camera = workspace.CurrentCamera
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()
    shaker:Shake(CameraShaker.Presets.Earthquake)


    -- Đèn đỏ toàn bộ phòng

    -- Spawn model Ripper ở node thấp nhất
    local ripperClone = RipperModel:Clone()
    ripperClone.Parent = workspace
    local ripe = ripperClone:FindFirstChildWhichIsA("BasePart") 
    ripe.Anchored = true
    setPosition(ripe, path[1])

    
 

    -- Kiểm tra tầm nhìn: tia từ Ripper tới người chơi có trúng nhân vật không
    local function canSeePlayer(character, range)
        if caught then
            return
        end
        if workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50") then
            return false
        end
        local hit = workspace:FindPartOnRay(
            Ray.new(ripe.Position, (character.HumanoidRootPart.Position - ripe.Position).Unit * range),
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

    -- Jumpscare (chuyển từ bản gốc)
    local function playJumpscare(gui)
        local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
        gui.Name = "ReboundJs"
        gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")

        local static = Instance.new("ImageLabel")
        static.Name = "Static"
        static.Parent = gui
        static.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        static.BackgroundTransparency = 1
        static.BorderColor3 = Color3.fromRGB(27, 42, 53)
        static.BorderSizePixel = 0
        static.Size = UDim2.new(1, 0, 1, 0)
        static.Image = "rbxassetid://236542975"
        static.ImageColor3 = Color3.fromRGB(255, 205, 5)
        static.ImageTransparency = 1

        local face = Instance.new("ImageLabel")
        face.Name = "Rebound"
        face.Parent = gui
        face.BackgroundColor3 = Color3.fromRGB(0, 63, 139)
        face.BackgroundTransparency = 1
        face.BorderSizePixel = 0
        face.Position = UDim2.new(0.486631036, 0, 0.479363143, 0)
        face.Size = UDim2.new(0.0267379656, 0, 0.0387096703, 0)
        face.Image = "rbxassetid://12928877963"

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

local jukp = Instance.new("Sound") 
jukp.Parent = workspace 
jukp.Volume = 1
jukp.SoundId = "rbxassetid://119580828045347" 
jukp:Play() 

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
       
       TweenService:Create(static, TweenInfo.new(0.5), {BackgroundTransparency = 0, ImageTransparency = 0.8}):Play()
            TweenService:Create(face, TweenInfo.new(0.7), {Size = jsSize.Size, Position = jsSize.Position, Rotation = 60}):Play()
            task.wait(0.6)
            TweenService:Create(static, TweenInfo.new(0.5), {BackgroundTransparency = 1, ImageTransparency = 1}):Play()
            TweenService:Create(face, TweenInfo.new(2), {ImageTransparency = 1}):Play()
            game.Players.LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid"):TakeDamage(100)
                            DeathHint({
                                "You died to who you call A-150...",
                                "You can notice when an scary background sounds start playing",
                                "A-150 will try to catch you by teleporting itself to different locations. ",
                                "watch out on its way" 
                            }, "Blue", "A-150")
                            game.ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = "A-150"
    end

    -- Vòng theo dõi: bắt người chơi nếu thấy (không trốn) + rung camera khi ở gần
    task.spawn(function()
        while not hitFlag and not despawned do
            task.wait(0.2)
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if char and hrp and not char:GetAttribute("Hiding") then
                if canSeePlayer(char, SEE_RANGE) then
                    hitFlag = true

                    local gui = Instance.new("ScreenGui")
                    gui.Name = "Noise"
                    gui.IgnoreGuiInset = true
                    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

                    local img = Instance.new("ImageLabel")
                    img.BackgroundTransparency = 1
                    img.Size = UDim2.new(1, 0, 1, 0)
                    img.Image = "rbxassetid://236542974"
                    img.ImageTransparency = 1
                    img.Parent = gui

                    task.spawn(playJumpscare, gui)
                end
            end

            if hrp and (ripe.Position - hrp.Position).Magnitude < SHAKE_RANGE then
                shaker:ShakeOnce(1, 10, 0.001, 0.03, 1, 6)
            end
        end
    end)

    -- Âm thanh Ambush, chờ rồi mới bắt đầu di chuyển
    

    -- Di chuyển dọc đường đi trong `duration` giây
    -- (đi hết đường thì đứng chờ nốt thời gian; bị bắt thì dừng ngay)
    local function walk(points, duration)
        local elapsed, i = 0, 1
        while elapsed < duration and not hitFlag do
            local dt = RunService.Heartbeat:Wait()
            elapsed += dt

            if i <= #points then
                local current = ripe.Position
                local diff = points[i] - current
                local step = CHASE_SPEED * dt

                if diff.Magnitude <= step then
                    setPosition(ripe, points[i])
                    i += 1
                else
                    local newPos = current + diff.Unit * step
                    local flat = Vector3.new(diff.X, 0, diff.Z)
                    if flat.Magnitude > 0.01 then
                        ripe.CFrame = CFrame.lookAt(newPos, newPos + flat)
                    else
                        setPosition(ripe, newPos)
                    end
                end
            end
        end
    end

    -- Chuỗi chính: xuôi -> teleport lên cao nhất -> ngược -> teleport về thấp nhất -> ...
    local forward = true
    local teleports = 0
    while teleports < TELEPORT_LIMIT and not hitFlag do
        path = getPath()
        if #path == 0 then
            break
        end
        local lowest, highest = path[1], path[#path]

        if forward then
            setPosition(ripe, lowest)
            walk(path, LEG_TIME)
            if hitFlag then break end
            setPosition(ripe, highest)          -- teleport lên node cao nhất
        else
            setPosition(ripe, highest)
            walk(reverseList(path), LEG_TIME)
            if hitFlag then break end
            setPosition(ripe, lowest)           -- teleport về node thấp nhất
        end

        teleports += 1
        forward = not forward
    end

    -- Đủ số lần teleport (hoặc đã bắt được người chơi): despawn
    despawned = true
    ripperClone:Destroy()

    -- Thành tựu "Torn Apart"
    task.spawn(function()
        pcall(function()
            local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
            DoorsNotify({
                Style = "UNLOCKED ACHIEVEMENT",
                Title = "Through Each Turn",
                Description = "Playing with deaths",
                Reason = "Encounter A-150.",
                Image = "rbxassetid://12928877963",
                Time = 5
            })
        end)
        if unlock then
            unlock(nil, "Join")
        end
    end)
end

task.spawn(runRipper)

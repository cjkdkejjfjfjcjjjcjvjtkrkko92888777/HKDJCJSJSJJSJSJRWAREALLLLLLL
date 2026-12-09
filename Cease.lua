-- ======================================================================
-- CEASE - BẢN CHẠY NGAY 1 LẦN (tách từ script DOORS "Hardcore")
-- Nhập script là Cease spawn luôn, chạy đúng 1 lần, không đợi Rush,
-- không có interval. Muốn chạy lại thì execute lại.
-- ======================================================================

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

-- ======================================================================
-- PHẦN: TẢI MODEL CEASE
-- Model gốc (rbxassetid://12262854624) có part chứa sound "Rush" và "Silence".
-- ======================================================================
local CeaseModel = game:GetObjects("rbxassetid://12262854624")[1]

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
-- PHẦN: CEASE (CHẠY NGAY)
-- ======================================================================
local function runCease()
    -- bản gốc: nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi, hết mới spawn
    repeat
        wait()
    until not (workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50"))

    local caught = false             -- đã bắt được người chơi (dùng chung với canSeePlayer)
    local shakeRange = 80            -- khoảng cách bắt đầu rung camera

    -- Camera shaker
    local CameraShaker = require(ReplicatedStorage.CameraShaker)
    local camera = workspace.CurrentCamera
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    local firstSpeed = 999999         -- tốc độ tween đầu tiên (gần như dịch chuyển tức thì)
    local chaseSpeed = 40            -- tốc độ đuổi sau đó
    local lift = Vector3.new(0, 3, 0)
    local lightTween = TweenInfo.new(0.5)
    local blueLight = {Color = Color3.new(0.454902, 0.529412, 1)}

    -- hàm trả màu đèn về như cũ sau 5 giây
    local function restoreColor(inst)
        spawn(function()
            local color = inst.Color
            task.wait(5)
            TweenService:Create(inst, TweenInfo.new(0.5), {Color = color}):Play()
        end)
    end

    shaker:Shake(CameraShaker.Presets.Earthquake)

    -- đèn xanh toàn bộ phòng (rồi trả lại màu cũ sau 5 giây)
    for _, inst in pairs(workspace.CurrentRooms:GetDescendants()) do
        if inst:IsA("Light") then
            pcall(restoreColor, inst)
            TweenService:Create(inst, lightTween, blueLight):Play()
            if inst.Parent.Name == "LightFixture" then
                local neon = inst.Parent:FindFirstChild("Neon")
                pcall(restoreColor, neon)
                pcall(function()
                    TweenService:Create(neon, lightTween, blueLight):Play()
                end)
            end
        end
    end

    -- tạo "Nodes" cho các phòng đã có (bản gốc làm việc này mỗi khi qua phòng mới)
    for _, room in pairs(workspace.CurrentRooms:GetChildren()) do
        local pathfind = room:FindFirstChild("PathfindNodes")
        if pathfind and not room:FindFirstChild("Nodes") then
            local nodesClone = pathfind:Clone()
            nodesClone.Name = "Nodes"
            nodesClone.Parent = room
        end
    end

    -- spawn model Cease
    local ceaseClone = CeaseModel:Clone()
    ceaseClone.Parent = workspace
    local cease = ceaseClone:FindFirstChildWhichIsA("BasePart")
    cease.Rush.Volume = 10
    cease.Rush.RollOffMinDistance = 2
    cease.Rush.RollOffMaxDistance = 150
    cease.Silence:Play()

    -- kiểm tra tầm nhìn: tia từ Cease tới người chơi có trúng nhân vật không
    local function canSeePlayer(character, range)
        if caught == true then
            return
        end
        local hit = workspace:FindPartOnRay(
            Ray.new(cease.Position, (character.HumanoidRootPart.Position - cease.Position).unit * range),
            cease
        )
        if hit then
            if hit:IsDescendantOf(character) then
                caught = true
                return true
            end
        end
        return false
    end

    -- vòng theo dõi: chết nếu đang di chuyển mà trốn tủ hoặc bị nhìn thấy + rung camera khi ở gần
    spawn(function()
        wait(3)
        while true do
            if cease == nil then
                break
            end
            wait(0.2)
            local plr = LocalPlayer
            local character = plr.Character

            if character ~= nil then
                local humanoid = character:FindFirstChildWhichIsA("Humanoid")
                if humanoid and humanoid.MoveDirection ~= Vector3.new(0, 0, 0) then
                    if character:GetAttribute("Hiding") or canSeePlayer(character, 50) then
                        cease.Rush:Stop()
                        DeathHint({
                            "You died to who you call Cease...",
                            "Its tactic is appearing after rush...",
                            "It sees through movement and can see anyone in wardrobes.",
                        }, "Blue", "Cease")
                        humanoid:TakeDamage(100)
                    end
                end
            end

            -- rung camera khi Cease ở gần
            if plr.Character ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") then
                if (cease.Position - plr.Character:FindFirstChild("HumanoidRootPart").Position).magnitude < shakeRange then
                    shaker:ShakeOnce(6, 66, 0, 2, 1, 6)
                end
            end
        end
    end)

    -- âm thanh Rush của Cease
    cease.Rush:Play()
    cease.Rush.Pitch = 0.1
    TweenService:Create(cease.Rush, TweenInfo.new(6), {Volume = 0.8}):Play()

    -- đuổi theo qua các phòng (theo node pathfind)
    local rooms = workspace.CurrentRooms
    local speed = firstSpeed
    for i = 1, ReplicatedStorage.GameData.LatestRoom.Value do
        local room = rooms:FindFirstChild(tostring(i))
        if room then
            local nodes = room:FindFirstChild("Nodes")
            if nodes then
                for n = 1, #nodes:GetChildren() do
                    local node = nodes:FindFirstChild(tostring(n))
                    if node then
                        local tween = TweenService:Create(
                            cease,
                            TweenInfo.new((cease.Position - node.Position).Magnitude / speed, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                            {CFrame = node.CFrame + lift}
                        )
                        tween:Play()
                        tween.Completed:Wait()
                        speed = chaseSpeed
                        -- mở cửa nếu đang ở phòng mới nhất
                        if room.Name == tostring(ReplicatedStorage.GameData.LatestRoom.Value) then
                            room:WaitForChild("Door").ClientOpen:FireServer()
                        end
                    end
                end
            end
        end
    end

    -- mở cửa phòng hiện tại, rồi biến mất
    workspace.CurrentRooms[tostring(ReplicatedStorage.GameData.LatestRoom.Value)]:WaitForChild("Door").ClientOpen:FireServer()
    cease.Anchored = false
    cease.CanCollide = false
    wait(2)
    ceaseClone:Destroy()
end

task.spawn(runCease)

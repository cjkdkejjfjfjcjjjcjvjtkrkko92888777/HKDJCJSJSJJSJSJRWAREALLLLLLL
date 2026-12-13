game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()

-- ======================================================================
-- FROSTBITE - BẢN CHẠY NGAY (tách từ script DOORS "Hardcore")
-- Nhập script là Frostbite xuất hiện luôn ở giữa phòng hiện tại, không
-- đợi 275 giây, không đợi qua phòng mới. Nó đóng băng căn phòng: bạn mất
-- máu theo thời gian trừ khi cầm thứ có lửa (Lighter đang bật).
-- Khi bạn qua phòng tiếp theo thì Frostbite biến mất.
-- Chỉ chạy 1 lần. Muốn chạy lại thì execute lại.
-- ======================================================================

local function GetGitSound(GithubSnd, SoundName)
	if not (writefile and isfile and getcustomasset and game.HttpGet) then return nil end
	if not isfile(SoundName .. ".mp3") then
		local success, content = pcall(function() return game:HttpGet(GithubSnd) end)
		if success and content then
			writefile(SoundName .. ".mp3", content)
		else
			return nil
		end
	end
	local sound = Instance.new("Sound")
	local getasset = getcustomasset or getsynasset
	if getasset then
		sound.SoundId = getasset(SoundName .. ".mp3")
	end
	return sound
end

local nearrrr = GetGitSound("https://github.com/thelostw3r/ScriptsForMyModes/raw/refs/heads/main/AmbienceNear.mp3?raw=true", "jcjfjjjdjcjc")
local farrrrrf = GetGitSound("https://github.com/thelostw3r/ScriptsForMyModes/raw/refs/heads/main/AmbienceFar.mp3?raw=true", "llckdnxbbcbsnsn")
-- ======================================================================
-- PHẦN: CẤU HÌNH
-- START_DELAY: số giây đợi trước khi spawn (0 = ngay, bản gốc là 275)
-- WAIT_NEW_ROOM: true = đợi qua phòng mới rồi mới spawn (như bản gốc)
-- COLD_DAMAGE: máu mất mỗi giây khi bị lạnh
-- ======================================================================
local START_DELAY = 0
local WAIT_NEW_ROOM = false
local COLD_DAMAGE = 5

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
-- PHẦN: TẢI MODEL FROSTBITE
-- ======================================================================
local FrostbiteModel = game:GetObjects("rbxassetid://12797521669")[1]

-- ======================================================================
-- PHẦN: HÀM HIỂN THỊ HINT KHI CHẾT
-- Ghi DeathCause + firesignal DeathHint (50 frame).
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
-- PHẦN: FROSTBITE (CHẠY NGAY)
-- ======================================================================
local function runFrostbite()
    local latestRoom = ReplicatedStorage.GameData.LatestRoom

    local function seekOrFinal()
        return workspace:FindFirstChild("SeekMovingNewClone") or workspace.CurrentRooms:FindFirstChild("50")
    end

    if START_DELAY > 0 then
        wait(START_DELAY)
    end

    if WAIT_NEW_ROOM then
        latestRoom:GetPropertyChangedSignal("Value"):Wait()
    end

    -- bản gốc: nếu Seek đang chạy hoặc đã tới phòng 50 thì đợi, hết mới spawn
    repeat
        wait()
    until not seekOrFinal()

    local camera = workspace.CurrentCamera
    if not LocalPlayer.Character then
        LocalPlayer.CharacterAdded:Wait()
    end

    -- ------------------------------------------------------------------
    -- Camera shaker
    -- ------------------------------------------------------------------
    local CameraShaker = require(ReplicatedStorage:WaitForChild("CameraShaker"))
    local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
        camera.CFrame = camera.CFrame * cf
    end)
    shaker:Start()

    -- ------------------------------------------------------------------
    -- Tạo Frostbite, đặt ở giữa phòng hiện tại (cao hơn mặt đất 11 stud)
    -- ------------------------------------------------------------------
    local clone = FrostbiteModel:Clone()
    local frosty = clone.FrostyNew
    local attachment = frosty.Attachment
    clone.Parent = workspace

    local room = workspace.CurrentRooms[tostring(latestRoom.Value)]
    local nodes = room:FindFirstChild("Nodes")
    local middle = math.floor((nodes and #nodes:GetChildren() or 0) / 2)
    local target = nodes and nodes:FindFirstChild(tostring(middle))
    if not target then
        -- phòng không có Nodes ở giữa: dùng LightBase hoặc part bất kỳ của phòng
        target = room:FindFirstChild("LightBase") or room:FindFirstChildWhichIsA("BasePart", true)
    end
    frosty.CFrame = target.CFrame + Vector3.new(0, 11, 0)

    -- hiệu ứng màu lạnh (chưa bật)
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Parent = Lighting
    cc.TintColor = Color3.new(1, 1, 1)
    cc.Enabled = false

    -- bật/tắt các hạt trên Frostbite
    local function setParticles(face, smoke, mainEmitter)
        attachment.face.Enabled = face
        attachment.BlackTrail.Enabled = face
        attachment.Heylois.Enabled = face
        attachment.smoke.Enabled = smoke
        attachment.BlackTrai3l.Enabled = smoke
        attachment.BlackTrai2l.Enabled = smoke
        frosty.Part.ParticleEmitter.Enabled = mainEmitter
    end

    -- ------------------------------------------------------------------
    -- Giai đoạn 1: xuất hiện (khói + tiếng nhiễu, rung camera)
    -- ------------------------------------------------------------------
    local shake1 = shaker:StartShake(3.6, 55, 5)
    setParticles(false, true, false)

    frosty["Static Effect"]:Play()
    wait(5)
    frosty["Static Effect"]:Play()
    TweenService:Create(frosty["Static Effect"], TweenInfo.new(2), {Pitch = 0}):Play()
    shake1:StartFadeOut(2.5)
    wait(2)

    -- ------------------------------------------------------------------
    -- Giai đoạn 2: đóng băng căn phòng (màn hình xanh lạnh + rung mạnh)
    -- ------------------------------------------------------------------
    local shake2 = shaker:StartShake(2, 55, 25, nil, Vector3.new(5, 5, 5))
    TweenService:Create(cc, TweenInfo.new(7), {TintColor = Color3.new(0.00784314, 0.188235, 1)}):Play()

    -- vòng gây lạnh: mất máu mỗi giây trừ khi Lighter đang bật
    local freezing = true
    local hinted = false
    spawn(function()
        while freezing do
            wait(1)
            if not freezing then
                break
            end

            local character = LocalPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                local lighter = character:FindFirstChild("Lighter")
local hasLight = false

if lighter then
    for _, v in ipairs(lighter:GetDescendants()) do
        if v:IsA("PointLight") and v.Enabled then
            hasLight = true
            break
        end
    end
end

if not hasLight then
    humanoid:TakeDamage(COLD_DAMAGE)
end

                if humanoid.Health < 10 then
                    if not hinted then
                        hinted = true
                        DeathHint({
                            "You died to who you call Frostbite...",
                            "He will spawn in the middle and start freezing the room.",
                            "Find something that has heat to keep you warm!",
                        }, "Blue", "FrostBite")
                    end
                else
                    hinted = false
                end
            end
        end
    end)

    cc.Enabled = true
    setParticles(true, true, true)
    frosty.Ambience.SoundId = nearrrr.SoundId
    frosty.AmbienceFar.SoundId = farrrrrf.SoundId
    frosty.Ambience:Play()
    frosty.AmbienceFar:Play()

    -- ------------------------------------------------------------------
    -- Qua phòng tiếp theo: Frostbite kết thúc
    -- ------------------------------------------------------------------
    latestRoom:GetPropertyChangedSignal("Value"):Wait()
    freezing = false
    shake2:StartFadeOut(15)
    shake1:StartFadeOut(1)
    frosty["Static Effect"]:Stop()
    frosty.Ambience:Stop()
    frosty.AmbienceFar:Stop()

    -- tiếng rên kéo dài (pitch thấp + flange + distortion)
    local sound = Instance.new("Sound", frosty)
    sound.Name = "ahhhhhh"
    sound.MaxDistance = 500
    sound.Pitch = 0.24
    sound.PlaybackSpeed = 0.24
    sound.RollOffMode = Enum.RollOffMode.InverseTapered
    sound.SoundId = "rbxassetid://6305809364"

    local flange1 = Instance.new("FlangeSoundEffect")
    flange1.Parent = sound
    flange1.Rate = 0.75
    flange1.Depth = 1
    flange1.Mix = 0.73

    local distortion = Instance.new("DistortionSoundEffect")
    distortion.Parent = sound
    distortion.Level = 0.98

    local flange2 = Instance.new("FlangeSoundEffect")
    flange2.Parent = sound
    flange2.Rate = 0.25
    flange2.Depth = 1
    flange2.Mix = 1

    sound:Play()
    setParticles(false, true, false)
    sound.Ended:Wait()

    -- dọn dẹp: tắt khói, xoá model, trả màu về bình thường
    attachment.BlackTrai3l.Enabled = false
    attachment.BlackTrai2l.Enabled = false
    attachment.smoke.Enabled = false
    wait(2)
    clone:Destroy()

    TweenService:Create(cc, TweenInfo.new(7), {TintColor = Color3.new(1, 1, 1)}):Play()
    Debris:AddItem(cc, 8)
end

task.spawn(runFrostbite)

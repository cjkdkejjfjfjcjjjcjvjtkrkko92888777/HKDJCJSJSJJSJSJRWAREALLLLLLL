
-- ======================================================================
-- SEEK (standalone)
-- Tách từ hardcore_commented.lua. Script không tự spawn Seek: nó chỉnh
-- Seek có sẵn của DOORS ("SeekMovingNewClone") mỗi khi Seek xuất hiện:
--   1) Đổi nhạc SeekMusic sang bản "NewSeek" (tải từ GitHub)
--   2) Ẩn thân Seek gốc (bỏ Eye/Black, Transparency = 1) và thay bằng
--      model Seek mới "seek2" bám theo Root của Seek gốc
--   3) Khi bắt đầu chase: phát tiếng bước chân/nước sau 7s,
--      chạy animation AnimRaise rồi AnimRun
-- Cần executor có: writefile, getcustomasset, game:HttpGet, game:GetObjects.
-- Không gồm: Vynixu Functions loadstring, entity khác, logger.
-- ======================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Module Main_Game của DOORS (có .chase)
local gameModule = require(playerGui:WaitForChild("MainUI").Initiator.Main_Game)
local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

-- ===================== CẤU HÌNH =====================
local SEEK_MODEL_ID = "rbxassetid://11664451634"
local SEEK_MUSIC_URL = "https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Here%20i%20come%20but%20WHAT%20THE%20FUCK.mp3?raw=true"
local SEEK_MUSIC_NAME = "NewSeek"
local SEEK_MUSIC_VOLUME = 2.2
local SETUP_DELAY = 3.5      -- giây chờ sau khi sang phòng mới trước khi kiểm tra Seek
local FOOTSTEP_DELAY = 7     -- giây sau khi bắt đầu chase thì phát tiếng bước chân

-- ===================== NHẠC SEEK MỚI =====================
local seekMusicId
do
    local ok, result = pcall(function()
        local fileName = "customObject_Sound_" .. SEEK_MUSIC_NAME .. ".mp3"
        writefile(fileName, game:HttpGet(SEEK_MUSIC_URL))
        local getAsset = getcustomasset or getsynasset
        return getAsset(fileName)
    end)
    if ok then
        seekMusicId = result
    else
        warn("[Seek] Không tải được nhạc, giữ nhạc gốc:", result)
    end
end

local function applySeekMusic(sound)
    if seekMusicId
        and sound:IsA("Sound")
        and sound.Name == "SeekMusic"
        and sound.Parent
        and sound.Parent.Name == "SeekMovingNewClone" then
        sound.Volume = SEEK_MUSIC_VOLUME
        sound.SoundId = seekMusicId
    end
end

workspace.DescendantAdded:Connect(function(descendant)
    if descendant ~= nil and descendant.Parent ~= nil then
        applySeekMusic(descendant)
    end
end)

-- ===================== SEEK CLONE =====================
local handled = setmetatable({}, {__mode = "k"}) -- mỗi Seek chỉ setup 1 lần

local function setupSeek(seekModel)
    if handled[seekModel] then return end
    handled[seekModel] = true

    local seekRig = seekModel:FindFirstChild("SeekRig")
    if not seekRig then return end

    -- Tải model Seek mới
    local ok, objects = pcall(game.GetObjects, game, SEEK_MODEL_ID)
    local clone = ok and objects and objects[1]
    if not clone then
        warn("[Seek] Không tải được model Seek:", objects)
        return
    end
    clone.Name = "seek2"

    -- Tắt sẵn mọi âm thanh trong Figure của clone
    for _, sound in ipairs(clone.Figure:GetChildren()) do
        if sound:IsA("Sound") then
            sound:Stop()
        end
    end

    -- Bỏ mắt và phần đen của Seek gốc
    local head = seekRig:FindFirstChild("Head")
    if head then
        local eye = head:FindFirstChild("Eye")
        local black = head:FindFirstChild("Black")
        if eye then eye:Destroy() end
        if black then black:Destroy() end
    end

    clone.Parent = workspace
    

-- Đặt trước mặt người chơi, quay mặt về phía người c

-- Tìm AnimationController


    local cloneRig = clone:FindFirstChild("SeekRig")
    local cloneRoot = cloneRig:FindFirstChild("Root")
    cloneRoot.Anchored = true
    
    local ANIMATION_ID = "rbxassetid://9896641335"
    
    local controller = clone:FindFirstChildWhichIsA("AnimationController", true)
assert(controller, "Không tìm thấy AnimationController trong model")

local animator = controller:FindFirstChildOfClass("Animator")
if not animator then
    animator = Instance.new("Animator")
    animator.Parent = controller
end

-- Play animation
local animation = Instance.new("Animation")
animation.AnimationId = ANIMATION_ID

local loaded, track = pcall(function()
    return animator:LoadAnimation(animation)
end)

if not loaded or not track then
    warn("[Seek] Không load được animation " .. ANIMATION_ID .. ":", track)
    return
end

track.Looped = false
track:Play()

    -- Dọn dẹp khi Seek gốc biến mất
    local alive = true
    local heartbeat
    local function cleanup()
        if not alive then return end
        alive = false
        if heartbeat then heartbeat:Disconnect() end
        clone:Destroy()
    end
    seekModel.AncestryChanged:Connect(function()
        if not seekModel:IsDescendantOf(workspace) then
            cleanup()
        end
    end)

    -- Mỗi frame: clone bám theo Seek gốc, tắt tiếng bước chân gốc, ẩn thân gốc
    heartbeat = RunService.Heartbeat:Connect(function()
        local seekRoot = seekRig:FindFirstChild("Root")
        if seekRoot then
            cloneRoot.CFrame = seekRoot.CFrame
        end

        local figure = seekModel:FindFirstChild("Figure")
        if figure then
            local footsteps = figure:FindFirstChild("Footsteps")
            local footstepsFar = figure:FindFirstChild("FootstepsFar")
            if footsteps then footsteps:Stop() end
            if footstepsFar then footstepsFar:Stop() end
        end

        for _, part in ipairs(seekRig:GetChildren()) do
            if part:IsA("BasePart") then
                part.Transparency = 1
            end
        end
    end)

    -- Đợi chase bắt đầu rồi chạy hiệu ứng / animation
    task.spawn(function()
        repeat
            task.wait()
        until gameModule.chase or not alive
        if not alive then return end

        task.delay(FOOTSTEP_DELAY, function()
            if not alive then return end
            local figure = clone:FindFirstChild("Figure")
            if figure then
                figure.FootstepsFar:Play()
                figure.Footsteps:Play()
                figure.Splashing:Play()
                figure["Splashing Far"]:Play()
            end
        end)

        local controller = cloneRig.AnimationController
        local raise = controller:LoadAnimation(cloneRig.AnimRaise)
        raise:Play()
        raise.Stopped:Wait()
        if not alive then return end
        controller:LoadAnimation(cloneRig.AnimRun):Play()
    end)
end

local function checkSeek(waitTime)
    if waitTime then
        task.wait(waitTime)
    end
    local seekModel = workspace:FindFirstChild("SeekMovingNewClone")
    if seekModel then
        setupSeek(seekModel)
    end
end

-- Mỗi khi sang phòng mới (giống bản gốc)
latestRoom.Changed:Connect(function()
    checkSeek(SETUP_DELAY)
end)

-- Nếu Seek đã có sẵn lúc chạy script
task.spawn(function()
    local seekModel = workspace:FindFirstChild("SeekMovingNewClone")
    if seekModel then
        for _, d in ipairs(seekModel:GetDescendants()) do
            applySeekMusic(d)
        end
        setupSeek(seekModel)
    end
end)

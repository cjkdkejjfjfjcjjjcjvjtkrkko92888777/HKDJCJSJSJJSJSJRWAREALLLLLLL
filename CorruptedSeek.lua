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

    local seekRig = seekModel:WaitForChild("SeekRig", 3)
    if not seekRig then
        handled[seekModel] = nil
        return
    end

    local ok, objects = pcall(game.GetObjects, game, SEEK_MODEL_ID)
    local clone = ok and objects and objects[1]
    if not clone then
        warn("[Seek] Không tải được model Seek:", objects)
        handled[seekModel] = nil
        return
    end
    clone.Name = "seek2"

    local parts, reason = findCloneParts(clone)
    if not parts then
        warn("[Seek] Bỏ qua Seek này:", reason)
        clone:Destroy()
        return
    end

    for _, sound in ipairs(parts.figure:GetChildren()) do
        if sound:IsA("Sound") then
            sound:Stop()
        end
    end

    local head = seekRig:FindFirstChild("Head")
    if head then
        local eye = head:FindFirstChild("Eye")
        local black = head:FindFirstChild("Black")
        if eye then eye:Destroy() end
        if black then black:Destroy() end
    end

    local cloneRoot = parts.root
    cloneRoot.Anchored = true

    local alive = true
    local heartbeat
    local idleTrack
    local function cleanup()
        if not alive then return end
        alive = false
        activeClones[clone] = nil
        if heartbeat then heartbeat:Disconnect() end
        if idleTrack then idleTrack:Stop(0) end
        clone:Destroy()
    end
    activeClones[clone] = cleanup

    track(seekModel.AncestryChanged:Connect(function()
        if not seekModel:IsDescendantOf(workspace) then
            cleanup()
        end
    end))

    clone.Parent = workspace

    local animator = parts.controller:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = parts.controller
    end

    -- Idle: giữ lại track để dừng đúng lúc chase
    local idleAnim = Instance.new("Animation")
    idleAnim.AnimationId = IDLE_ANIMATION_ID
    local okIdle, loadedIdle = pcall(animator.LoadAnimation, animator, idleAnim)
    if okIdle and loadedIdle then
        idleTrack = loadedIdle
        idleTrack.Looped = false
        idleTrack:Play()
    else
        warn("[Seek] Không load được animation idle:", loadedIdle)
    end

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

        -- Dừng idle trước khi raise, để raise bắt đầu từ frame đầu
        if idleTrack then
            idleTrack:Stop(0)
            idleTrack = nil
        end

        task.delay(FOOTSTEP_DELAY, function()
            if not alive then return end
            for _, name in ipairs({"FootstepsFar", "Footsteps", "Splashing", "Splashing Far"}) do
                local sound = parts.figure:FindFirstChild(name)
                if sound then
                    sound:Play()
                end
            end
        end)

        local okRaise, raise = pcall(animator.LoadAnimation, animator, parts.raise)
        if okRaise and raise then
            -- Đợi raise nạp xong. Play khi Length còn 0 thì track có thể dừng ngay,
            -- và AnimRun sẽ đè lên.
            local loadStart = os.clock()
            repeat
                task.wait()
            until raise.Length > 0 or not alive or os.clock() - loadStart > RAISE_TIMEOUT
            if not alive then return end

            if raise.Length > 0 then
                local raiseDone = false
                local stoppedConn = raise.Stopped:Connect(function()
                    raiseDone = true
                end)

                raise:Play(0) -- fade 0: bắt đầu thẳng từ frame đầu, không blend với idle

                local playStart = os.clock()
                local limit = raise.Length + 1
                repeat
                    task.wait()
                until raiseDone or not alive or os.clock() - playStart > limit
                stoppedConn:Disconnect()
                if not alive then return end
            else
                warn("[Seek] AnimRaise không nạp được, bỏ qua raise")
            end
        else
            warn("[Seek] Không load được AnimRaise:", raise)
        end

        local okRun, runTrack = pcall(animator.LoadAnimation, animator, parts.run)
        if okRun and runTrack then
            runTrack:Play()
        else
            warn("[Seek] Không load được AnimRun:", runTrack)
        end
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

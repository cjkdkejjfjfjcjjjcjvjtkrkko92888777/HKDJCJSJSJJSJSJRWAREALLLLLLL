-- ======================================================================
-- SPRINT SYSTEM (standalone)
-- Tách từ hardcore_commented.lua. Gồm:
--   * Thanh stamina (StaminaGui: Sprint > Bar > Fill)
--   * Chạy: giữ Q (PC) hoặc bấm nút "Sprint" (mobile, toggle)
--   * Hết stamina -> "You're exhausted.", vignette đen, hồi từ từ
--   * Hook WalkSpeed để tốc độ đi / chạy / cúi / bị rượt đúng như bản gốc
-- Cần executor có: hookmetamethod, newcclosure.
-- Không gồm: Vitamins, logger, entity, ...
-- ======================================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

-- Module Main_Game của DOORS (có .crouching, .chase, .caption)
local gameModule = require(playerGui:WaitForChild("MainUI").Initiator.Main_Game)

-- ===================== CẤU HÌNH =====================
local MAX_STAMINA = 100
local TICK = 6                 -- 1 tick = TICK/100 giây (drain), TICK/50 (hồi, PC)
local SPEED_WALK = 12          -- tốc độ nền
local SPEED_SPRINT = 21        -- tốc độ khi đang giữ chạy (trước khi hook chỉnh)
local KEY_SPRINT = Enum.KeyCode.Q

-- ===================== TRẠNG THÁI =====================
local stamina = MAX_STAMINA
local isSprinting = false
local exhausted = false        -- đang hồi sau khi hết stamina (không chạy được)
local isTouch = UserInputService.TouchEnabled

-- ===================== GIAO DIỆN STAMINA =====================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StaminaGui"
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "Sprint"
frame.AnchorPoint = Vector2.new(0, 1)
frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
frame.BackgroundTransparency = 1
frame.Position = UDim2.new(0.931555569, 0, 0.987179458, 0)
frame.Size = UDim2.new(0.0556001104, 0, 0.0756410286, 0)
frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
frame.ZIndex = 1005
frame.Parent = screenGui

local padding = Instance.new("UIPadding")
padding.PaddingBottom = UDim.new(0.3, -5)
padding.PaddingLeft = UDim.new(0.02, 0)
padding.PaddingRight = UDim.new(0.05, -15)
padding.PaddingTop = UDim.new(0.3, -5)
padding.Parent = frame

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0, 0.5)
bar.BackgroundColor3 = Color3.fromRGB(56, 46, 39)
bar.BackgroundTransparency = 0.7
bar.Position = UDim2.new(-2.72600269, 0, 0.499999672, 0)
bar.Size = UDim2.new(3.60599804, 0, 0.600000083, 0)
bar.ZIndex = 0
bar.Parent = frame

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0.25, 0)
barCorner.Parent = bar

local barPadding = Instance.new("UIPadding")
barPadding.PaddingBottom = UDim.new(0, 4)
barPadding.PaddingLeft = UDim.new(0, 4)
barPadding.PaddingRight = UDim.new(0, 4)
barPadding.PaddingTop = UDim.new(0, 4)
barPadding.Parent = bar

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.AnchorPoint = Vector2.new(0, 0.5)
fill.BackgroundColor3 = Color3.fromRGB(213, 185, 158)
fill.Position = UDim2.new(0, 0, 0.5, 0)
fill.Size = UDim2.new(1, 0, 1, 0)
fill.ZIndex = 2
fill.Parent = bar

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0.25, 0)
fillCorner.Parent = fill

-- Vignette đen toàn màn hình (tối dần khi chạy, tối hẳn khi kiệt sức)
local vignetteGui = Instance.new("ScreenGui")
vignetteGui.Name = "erm"
vignetteGui.IgnoreGuiInset = true
vignetteGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
vignetteGui.Parent = playerGui

local vignette = Instance.new("ImageLabel")
vignette.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
vignette.BackgroundTransparency = 1
vignette.Size = UDim2.new(1, 0, 0.998717964, 0)
vignette.Image = "rbxassetid://190596490"
vignette.ImageColor3 = Color3.fromRGB(0, 0, 0)
vignette.ImageTransparency = 1
vignette.Parent = vignetteGui

-- Tween vignette tối dần trong 12s khi đang chạy (Play khi chạy, Pause khi dừng)
local darkenTween = TweenService:Create(vignette, TweenInfo.new(12), {ImageTransparency = 0})

local function fadeVignette(duration, target)
    TweenService:Create(vignette, TweenInfo.new(duration), {ImageTransparency = target}):Play()
end

local function updateFill()
    fill.Size = UDim2.new(1 / MAX_STAMINA * stamina, 1, 1, 0)
end

-- ===================== HOOK WALKSPEED =====================
-- Quy tắc tốc độ (như bản gốc):
--   bị rượt:  cúi = 15,  đứng = 27
--   cúi:      chạy = 12, đi = 10
--   thường:   chạy = 20, đi = 13
local oldNewIndex
oldNewIndex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
    if self == humanoid and key == "WalkSpeed" then
        if gameModule.chase then
            value = gameModule.crouching and 15 or 27
        elseif gameModule.crouching then
            value = isSprinting and 12 or 10
        else
            value = isSprinting and 20 or 13
        end
    end
    return oldNewIndex(self, key, value)
end))

-- ===================== KIỆT SỨC =====================
local function onExhausted(regenDelay)
    humanoid:SetAttribute("SpeedBoost", 0)
    gameModule.caption("You're exhausted.", true, 4)

    local sound = Instance.new("Sound", workspace)
    sound.SoundId = "rbxassetid://8258601891"
    sound.Volume = 0.8
    sound.PlayOnRemove = true
    sound:Destroy()

    exhausted = true
    fadeVignette(0.3, 0)
    task.wait(0.3)
    fadeVignette(10, 1)

    for i = 1, MAX_STAMINA do
        stamina = i
        updateFill()
        humanoid.WalkSpeed = SPEED_WALK
        task.wait(regenDelay)
    end
    exhausted = false
end

-- ===================== PC: GIỮ Q =====================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or input.KeyCode ~= KEY_SPRINT then return end
    if exhausted or gameModule.crouching then return end

    isSprinting = true
    humanoid:SetAttribute("SpeedBoost", 4)
    darkenTween:Play()

    while UserInputService:IsKeyDown(KEY_SPRINT) and stamina > 0 do
        stamina = math.max(stamina - 1, 0)
        humanoid.WalkSpeed = SPEED_SPRINT
        updateFill()
        task.wait(TICK / 100)
    end

    darkenTween:Pause()
    isSprinting = false
    humanoid:SetAttribute("SpeedBoost", 0)
    fadeVignette(1, 1)
    humanoid.WalkSpeed = SPEED_WALK

    if stamina == 0 then
        onExhausted(TICK / 50)
    else
        exhausted = false
        -- Hồi stamina cho tới khi giữ Q lần nữa
        while not UserInputService:IsKeyDown(KEY_SPRINT) do
            stamina = math.min(stamina + 1, MAX_STAMINA)
            updateFill()
            humanoid.WalkSpeed = SPEED_WALK
            task.wait(TICK / 50)
        end
    end
end)

-- ===================== MOBILE: NÚT SPRINT (TOGGLE) =====================
-- Nút Sprint lấy từ file model trên GitHub (getcustomasset), gắn vào MobileButtons.
local SPRINT_BUTTON_URL = "https://raw.githubusercontent.com/lynguyen26031993-design/-u/refs/heads/main/Place_131351567799504_ImageButton_SprintButton_1785380149%20(1).txt"
local SPRINT_BUTTON_FILE = "SprintButton_custom.rbxm"

-- Dựng lại nút từ thuộc tính trong file (dùng khi tải / getcustomasset thất bại)
local function buildFallbackButton()
    local btn = Instance.new("ImageButton")
    btn.Name = "SprintButton"
    btn.Image = "rbxassetid://17674431834"
    btn.ImageColor3 = Color3.new(1, 0.8705882430076599, 0.7411764860153198)
    btn.ScaleType = Enum.ScaleType.Fit -- token 4
    btn.AutoButtonColor = false
    btn.AnchorPoint = Vector2.new(1, 1)
    btn.BackgroundColor3 = Color3.new(0, 0, 0)
    btn.BackgroundTransparency = 0.35
    btn.Position = UDim2.new(0.776, 0, 0, 0)
    btn.Size = UDim2.new(0.3237841725349426, 0, 0.3237841725349426, 0)
    btn.SizeConstraint = Enum.SizeConstraint.RelativeYY -- token 2

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.5, 0)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- token 1
    stroke.Color = Color3.new(1, 0.8705882430076599, 0.7411764860153198)
    stroke.Thickness = 3
    stroke.Parent = btn

    return btn
end

local function loadSprintButton()
    local ok, result = pcall(function()
        writefile(SPRINT_BUTTON_FILE, game:HttpGet(SPRINT_BUTTON_URL))
        local objects = game:GetObjects(getcustomasset(SPRINT_BUTTON_FILE))
        for _, obj in ipairs(objects) do
            if obj:IsA("GuiButton") then
                -- Chỉ lấy GUI: xóa mọi script lọt vào model (README, v.v.)
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("LuaSourceContainer") then
                        d:Destroy()
                    end
                end
                return obj
            end
        end
        error("không tìm thấy nút trong file")
    end)

    if ok and result then
        return result
    end
    warn("[Sprint] Không tải được nút từ GitHub, dùng bản dựng sẵn:", result)
    return buildFallbackButton()
end

if isTouch then
    local mobileButtons = playerGui:WaitForChild("MainUI"):WaitForChild("MainFrame"):WaitForChild("MobileButtons")

    local button = loadSprintButton()
    button.Name = "SprintButton"
    button.Position = UDim2.new(0.400000006, 0, 0.949999988, 0)
    button.Active = true -- file gốc để Active=false, bật lại để MouseButton1Click nhận bấm
    button.Parent = mobileButtons

    button.MouseButton1Click:Connect(function()
        if exhausted or gameModule.crouching or character:GetAttribute("Hiding") then return end

        if isSprinting then
            -- Bấm lần nữa -> dừng chạy
            isSprinting = false
            darkenTween:Pause()
            humanoid:SetAttribute("SpeedBoost", 0)
            fadeVignette(1, 1)
            return
        end

        isSprinting = true
        humanoid:SetAttribute("SpeedBoost", 4)
        darkenTween:Play()

        while isTouch and stamina > 0 and isSprinting do
            stamina = math.max(stamina - 1, 0)
            humanoid.WalkSpeed = SPEED_SPRINT
            updateFill()
            task.wait(TICK / 100)
        end

        if stamina == 0 then
            isSprinting = false
            onExhausted(TICK / 80)
        else
            humanoid:SetAttribute("SpeedBoost", 0)
            fadeVignette(1, 1)
            -- Hồi stamina cho tới khi bấm chạy lần nữa
            while not isSprinting do
                humanoid.WalkSpeed = SPEED_WALK
                stamina = math.min(stamina + 1, MAX_STAMINA)
                updateFill()
                task.wait(TICK / 100)
            end
        end
    end)
end

-- ===================== KHỞI TẠO =====================
humanoid:SetAttribute("SpeedBoost", 0)
humanoid.WalkSpeed = SPEED_WALK
updateFill()

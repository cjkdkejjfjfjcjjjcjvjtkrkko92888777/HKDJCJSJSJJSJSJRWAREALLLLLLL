
-- ======================================================================
-- HARDCORE (bản đã fix) - DOORS
-- Chạy ở cửa 0. Các entity / hệ thống được nạp bằng loadstring từ GitHub,
-- đúng thời điểm như script gốc. Thứ tự các phần giữ theo script gốc.
-- Đã bỏ: logger / HWID ban (thu thập IP, HWID).
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- ======================================================================
local BASE = "https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/"
local LIBRARY_URL = BASE .. "BackupSource.lua"
-- true: chỉ lệnh chat do CHÍNH BẠN gõ mới chạy.
-- false: giống bản gốc, ai trong server gõ /kp, /60... cũng tác động lên máy bạn.
local ONLY_SELF_COMMANDS = true

local MODULES = {
    "DeathOst.lua", "AreaTitles.lua", "LightChanges.lua", "RemovesLightfor53",
    "SprintSystem.lua", "CorruptedSeek.lua", "FigureStuff.lua", "DeerGod.lua",
    "A-60.lua", "Rebound.lua", "Ripper.lua", "Shocker.lua", "Cease.lua",
    "Silence.lua", "Frostbite.lua", "A-90.lua", "Dread.lua",
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local LocalPlayer = Players.LocalPlayer
workspace.DescendantAdded:Connect(function(obj)
    if obj:IsA("Sound") and obj.Name == "BulbZap" then
        obj.SoundId = "rbxassetid://4398878054"
    end
end)

-- ======================================================================
-- PHẦN: CHỐNG CHẠY 2 LẦN
-- ======================================================================
if workspace:FindFirstChild("hardcoreInit") then
    return
end

-- ======================================================================
-- PHẦN: THANH TIẾN TRÌNH LOADING + TẢI MODULE
-- ======================================================================
local startTime = tick()
local hint = Instance.new("Hint", workspace)
hint.Text = "Started Loading Hardcore"

local sources = {}

local function fetch(name)
    if not sources[name] then
        local ok, result = pcall(function()
            return game:HttpGet(BASE .. name)
        end)
        if ok then
            sources[name] = result
        else
            warn("[Hardcore] không tải được " .. name .. ": " .. tostring(result))
        end
    end
    return sources[name]
end

-- loadstring + chạy 1 module. patch (tùy chọn) sửa source trước khi chạy.
local function run(name, patch)
    local source = fetch(name)
    if not source then
        return false
    end
    if patch then
        source = patch(source)
    end
    local chunk, compileError = loadstring(source, "=" .. name)
    if not chunk then
        warn("[Hardcore] lỗi cú pháp " .. name .. ": " .. tostring(compileError))
        return false
    end
    local ok, runError = pcall(chunk)
    if not ok then
        warn("[Hardcore] lỗi khi chạy " .. name .. ": " .. tostring(runError))
    end
    return ok
end

for index, name in ipairs(MODULES) do
    fetch(name)
    hint.Text = string.format("Loading Hardcore... %d / %d", index, #MODULES)
end

hint.Text = "Done! Took: " .. tostring(tick() - startTime)
Debris:AddItem(hint, 3)

-- ======================================================================
-- PHẦN: LẤY MODULE GAME & DỌN DẸP
-- ======================================================================
local mainUI = LocalPlayer.PlayerGui:WaitForChild("MainUI")
local MainGame = require(mainUI.Initiator.Main_Game)
local latestRoom = ReplicatedStorage.GameData.LatestRoom

local function caption(text)
    MainGame.caption(text, true, 4)
end

local function seekOrFinal()
    return workspace:FindFirstChild("SeekMovingNewClone") ~= nil
        or workspace.CurrentRooms:FindFirstChild("50") ~= nil
end

-- Nhạc Guiding Light ở màn hình chết
run("DeathOst.lua")

Lighting.FogColor = Color3.fromRGB(0, 0, 0)
Lighting.FogStart = 5
Lighting.FogEnd = 800
ReplicatedStorage.Sounds.BulbZap.SoundId = "rbxassetid://5837227586"

-- ======================================================================
-- PHẦN: TITLE KHU VỰC + ĐỔI MODEL ĐÈN + MẮT (EYES)
-- ======================================================================
run("AreaTitles.lua")
run("LightChanges.lua")

for _, model in ipairs(ReplicatedStorage.Misc.Eyes:GetDescendants()) do
    if model.Name == "Eye" and model:IsA("Model") then
        local part = model:FindFirstChild("Part")
        if part and part:FindFirstChild("Decal") then
            part.Decal.Texture = "rbxassetid://1882220622"
        end
    end
end

task.spawn(function()
    latestRoom.Changed:Wait()
    print("Something much more deeper has begun.")
end)

-- ======================================================================
-- PHẦN: KHI QUA PHÒNG MỚI (Dark Depths)
-- ======================================================================
local darkDepths = latestRoom.Value >= 53 -- cờ cho phép A-90 / Dread tự spawn
latestRoom.Changed:Connect(function(value)
    if value == 53 then
        darkDepths = true
        run("RemovesLightfor53")
    end
end)


-- ======================================================================
-- PHẦN: STAMINA / SPRINT
-- Chèn thêm 1 hàm hồi stamina vào module để Vitamins dùng được như bản gốc.
-- ======================================================================
run("SprintSystem.lua", function(source)
    return (source:gsub(
        "local exhausted = false",
        "local exhausted = false getgenv().HardcoreRefillStamina = function() stamina = MAX_STAMINA end",
        1
    ))
end)

-- ======================================================================
-- PHẦN: XỬ LÝ VẬT PHẨM VITAMINS
-- ======================================================================
local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local vitaminCooldown = false
local vitaminConnection

character.ChildAdded:Connect(function(tool)
    if tool.Name ~= "Vitamins" then
        return
    end
    if vitaminConnection then
        vitaminConnection:Disconnect()
    end
    vitaminConnection = tool.Activated:Connect(function()
        if vitaminCooldown then
            return
        end
        vitaminCooldown = true
        local humanoid = character:FindFirstChildWhichIsA("Humanoid")
        if humanoid then
            humanoid.Health = humanoid.Health + 30
        end
        if getgenv().HardcoreRefillStamina then
            getgenv().HardcoreRefillStamina()
        end
        task.delay(10, function()
            vitaminCooldown = false
        end)
    end)
    tool.Unequipped:Once(function()
        if vitaminConnection then
            vitaminConnection:Disconnect()
            vitaminConnection = nil
        end
    end)
end)

-- ======================================================================
-- PHẦN: HÀM DEATHMESSAGE + KIỂM TRA CỬA 0
-- ======================================================================
local function DEATHMESSAGE(hintLines, deathCause)
    task.spawn(function()
        for _ = 1, 50 do
            task.wait()
            pcall(function()
                ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = deathCause
                firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, hintLines, "Blue")
            end)
        end
    end)
end

if latestRoom.Value > 1 then
    DEATHMESSAGE({"You need to execute the script at door 0!", "Remember this!"}, "Error")
    local humanoid = character:FindFirstChildWhichIsA("Humanoid")
    if humanoid then
        humanoid:TakeDamage(100)
    end
    return
end

-- ======================================================================
-- PHẦN: PATHFIND NODES
-- ======================================================================
latestRoom.Changed:Connect(function(value)
    local room = workspace.CurrentRooms:WaitForChild(tostring(value), 10)
    local pathfind = room and room:FindFirstChild("PathfindNodes")
    if pathfind and not room:FindFirstChild("Nodes") then
        local nodes = pathfind:Clone()
        nodes.Name = "Nodes"
        nodes.Parent = room
    end
end)

-- ======================================================================
-- PHẦN: THÀNH TỰU TÙY CHỈNH
-- ======================================================================
task.spawn(function()
    mainUI:WaitForChild("AchievementsHolder").ChildAdded:Connect(function(child)
        local badgeId = getgenv().BadgeId
        if child.Name ~= "LiveAchievement" or not badgeId then
            return
        end
        local ok, icon = pcall(function()
            return game:GetService("BadgeService"):GetBadgeInfoAsync(badgeId).IconImageId
        end)
        if ok then
            child.Frame.ImageLabel.Image = "rbxassetid://" .. tostring(icon)
        end
    end)
end)

-- ======================================================================
-- PHẦN: NHẠC / MODEL SEEK + NHẠC FIGURE
-- ======================================================================
task.spawn(function() 
loadstring(game:HttpGet("https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/CorruptedSeek.lua"))() 
end) 
task.spawn(function() 
loadstring(game:HttpGet("https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/FigureStuff.lua"))() 
end) 
task.spawn(function() 
local blaaaa = workspace:WaitForChild("seek2") 
if blaaaa then
local ANIMATION_ID = "rbxassetid://9896641335"
    
    local controller = blaaaa:FindFirstChildWhichIsA("AnimationController", true)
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
end
end) 
-- ======================================================================
-- PHẦN: ĐÁNH DẤU ĐÃ KHỞI ĐỘNG, ĐỢI MỞ CỬA ĐẦU TIÊN
-- ======================================================================
Instance.new("BoolValue", workspace).Name = "hardcoreInit"
getgenv().death = false

latestRoom:GetPropertyChangedSignal("Value"):Wait()



-- ======================================================================
-- PHẦN: LỜI NHẮN KHI VÀO GAME
-- ======================================================================
task.spawn(function()
    local messages = {
        "Have fun! (you wont)",
        "Good luck!",
        "Do Not.",
        "Fuck L_0 All my homies hate L_0",
        "Holy ####... Lois",
        "who tf is joe????",
        "not edible tho.", 
        "voorpr0 not gud gud", 
        "restisminismpeacism_silencism." 
    }
    caption("Hardcore Initiated")
    task.wait(2)
    caption("Made by noonie#0001 (Scripter) and Ping#1841 (Music composer and Modeler)")
    task.wait(4)
    caption("Fixed version by guestly aka outernal")
    task.wait(2)
    caption(messages[math.random(1, #messages)])
end)



-- ======================================================================
-- PHẦN: FAKE INTERACT (TRANH GIẢ)
-- ======================================================================
local paintings = {
    {"rbxassetid://11881132074", "Despair"},
    {"rbxassetid://11881132745", "Odd feline Specimen"},
    {"rbxassetid://11881654771", "A tryhard..."},
    {"rbxassetid://7084794697", "him."},
}

latestRoom.Changed:Connect(function(value)
    local room = workspace.CurrentRooms:WaitForChild(tostring(value), 10)
    local assets = room and room:FindFirstChild("Assets")
    if not assets then
        return
    end
    local list = {}
    for _, obj in ipairs(assets:GetChildren()) do
        if obj.Name:find("Painting") then
            table.insert(list, obj)
        end
    end
    local painting = list[#list]
    local canvas = painting and painting:FindFirstChild("Canvas")
    if not canvas then
        return
    end
    local pick = paintings[math.random(1, #paintings)]
    local prompt = painting:FindFirstChild("InteractPrompt")
    if prompt then
        local fake = prompt:Clone()
        fake.Name = "fakeInteract"
        fake.Parent = painting
        prompt:Destroy()
        fake.Triggered:Connect(function()
            caption('This painting is titled "' .. pick[2] .. '"')
        end)
    end
    local gui = canvas:FindFirstChildOfClass("SurfaceGui")
    local image = gui and gui:FindFirstChildOfClass("ImageLabel")
    if image then
        image.Image = pick[1]
    end
end)

-- ======================================================================
-- PHẦN: VÒNG LẶP SPAWN ENTITY
-- ======================================================================
-- Cứ interval giây (số hoặc hàm) thì spawn 1 module.
-- newRoom: đợi qua phòng mới. skipSeek: bỏ lượt nếu Seek / phòng 50.
local function spawnLoop(interval, name, newRoom, skipSeek)
    task.spawn(function()
        while true do
            task.wait(type(interval) == "function" and interval() or interval)
            if newRoom then
                latestRoom:GetPropertyChangedSignal("Value"):Wait()
            end
            if not (skipSeek and seekOrFinal()) then
                task.spawn(run, name)
            end
        end
    end)
end

-- Deer God: 385 giây
spawnLoop(385, "DeerGod.lua", false, true)

-- A-60: lần đầu sau 680 giây, module tự lặp lại
local a60Loaded = false
local function startA60()
    a60Loaded = true
    run("A-60.lua")
end
task.delay(680, function()
    if not a60Loaded then
        startA60()
    end
end)

-- Rebound: 264 giây
spawnLoop(264, "Rebound.lua", true, true)

-- Ripper: 179 giây
spawnLoop(179, "Ripper.lua", true, true)

-- Shocker: ngẫu nhiên 6 - 100 giây
spawnLoop(function()
    return math.random(6, 100)
end, "Shocker.lua", false, false)

-- Cease: xuất hiện sau Rush theo mẫu của bản gốc
local ceasePattern = {false, true, false, true, false, false, true, false, false, true}
local rushCount = 0
workspace.DescendantRemoving:Connect(function(descendant)
    if descendant.Name ~= "RushMoving" then
        return
    end
    rushCount = rushCount + 1
    if rushCount == #ceasePattern then
        rushCount = 1
    end
    if ceasePattern[rushCount] then
        task.delay(10, function()
            if not seekOrFinal() then
                run("Cease.lua")
            end
        end)
    end
end)

-- Silence: 560 giây
spawnLoop(560, "Silence.lua", false, true)

-- ======================================================================
-- PHẦN: ENTITY MONSTER2 (500 giây, hoặc lệnh /200)
-- ======================================================================
local function loadLibrary()
    return loadstring(game:HttpGet(LIBRARY_URL))()
end

local jumpscareData = {
    true,
    {
        Image1 = "rbxassetid://10483855823",
        Image2 = "rbxassetid://10483999903",
        Shake = true,
        Sound1 = {10483790459, {Volume = 0.5}},
        Sound2 = {10483837590, {Volume = 0.5}},
        Flashing = {true, Color3.fromRGB(255, 255, 255)},
        Tease = {Min = 1, Max = 3, true},
    },
}

local function spawnMonster(canKill, delayTime)
    local library = loadLibrary()
    local entity = library.createEntity({
        CustomName = "monster2",
        Model = "11914816436",
        Speed = 1500,
        DelayTime = delayTime,
        HeightOffset = 0.1,
        CanKill = canKill,
        KillRange = 50,
        BackwardsMovement = true,
        BreakLights = false,
        FlickerLights = {true, 0.5},
        Cycles = {Min = 5, Max = 5, WaitTime = 0.4},
        CamShake = {true, {3.5, 35, 0.1, 1.5}, 100},
        Jumpscare = jumpscareData,
        CustomDialog = {"You can", "put your", "custom death", "message here."},
    })
    local alive = false

    entity.Debug.OnEntitySpawned = function()
        alive = true
        task.spawn(function()
            local children = workspace.monster2.monster2.BillboardGui:GetChildren()
            while alive do
                task.wait(0.5)
                for _, child in ipairs(children) do
                    child.Visible = false
                end
                children[math.random(1, #children)].Visible = true
            end
        end)
    end
    entity.Debug.OnEntityDespawned = function()
        alive = false
    end
    entity.Debug.OnEntityStartMoving = function()
        task.spawn(function()
            while alive do
                task.wait(math.random(1, 5))
                local model = workspace:FindFirstChild("monster2")
                local part = model and model:FindFirstChild("monster2")
                local sound = part and part:FindFirstChild("windy" .. math.random(1, 4))
                if sound then
                    sound.RollOffMinDistance = 10
                    sound.RollOffMaxDistance = 500
                    sound:Play()
                end
            end
        end)
    end
    entity.Debug.OnDeath = function()
        warn("Player has died.")
    end
    library.runEntity(entity)
end

task.spawn(function()
    while true do
        task.wait(500)
        local ok, err = pcall(spawnMonster, false, 15)
        if not ok then
            warn("[monster2] " .. tostring(err))
        end
    end
end)

-- Frostbite: 275 giây
spawnLoop(275, "Frostbite.lua", true, true)

-- ======================================================================
-- PHẦN: LỆNH CHAT
-- ======================================================================
local dreadLoaded = false
local function startDread()
    dreadLoaded = true
    run("Dread.lua")
end

local function spawnTrollface()
    local library = loadLibrary()
    library.runEntity(library.createEntity({
        CustomName = "Trollface",
        Model = "rbxassetid://12442908280",
        Speed = 150,
        DelayTime = 2,
        HeightOffset = 0,
        CanKill = false,
        KillRange = 50,
        BackwardsMovement = false,
        BreakLights = false,
        FlickerLights = {true, 1},
        Cycles = {Min = 1, Max = 4, WaitTime = 2},
        CamShake = {true, {3.5, 20, 0.1, 1}, 100},
        Jumpscare = jumpscareData,
        CustomDialog = {"Trolled!!!!!!!", "Balls"},
    }))
end

local commands = {}

commands["/die"] = function()
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://8509804480"
    sound.Volume = 10
    sound.PlayOnRemove = true
    sound.Parent = workspace
    sound:Destroy()
end
commands["/60"] = startA60
commands["/a-60"] = startA60
commands["/dread"] = startDread
commands["/ks"] = function(sender)
    local humanoid = sender.Character and sender.Character:FindFirstChildWhichIsA("Humanoid")
    if humanoid then
        humanoid.Health = 0
    end
end
commands["/killyourself"] = commands["/ks"]
commands["/kp"] = function(sender)
    DEATHMESSAGE({"You died to " .. sender.DisplayName}, sender.DisplayName)
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
    if humanoid then
        humanoid.Health = 0
    end
end
commands["/killplayers"] = commands["/kp"]
commands["/90"] = function()
    run("A-90.lua")
end
commands["/a-90"] = commands["/90"]
commands["/200"] = function()
    spawnMonster(true, 1)
end
commands["/a-200"] = commands["/200"]
commands["/a200"] = commands["/200"]
commands["/troll"] = spawnTrollface
commands["/trollface"] = spawnTrollface
commands["/sil"] = function()
    run("Silence.lua")
end
commands["/silence"] = commands["/sil"]

local function tag(color, name, color2, title)
    return "<font color='" .. color .. "'>" .. name .. "</font> <font color='" .. color2 .. "'>" .. title .. "</font> "
end

local tags = {
    [11356857407] = tag("#9E4242", "[Guestly]", "#BDE4FF", "[The Developer]"),
}

local ownMessageCount = 0

TextChatService.OnIncomingMessage = function(message)
    local source = message.TextSource
    if not source then
        return nil
    end

    local text = string.lower(message.Text)
    local userId = source.UserId
    local properties = Instance.new("TextChatMessageProperties")
    local prefix = tags[userId] or "<font color='#FFFFFF'>[Player]</font> "
    if userId == 2300945089 and (text == "/sub" or text == "/subscribe") then
        prefix = "<font color='#b71109'>https://www.youtube.com/@kardinhong</font>; "
    end
    properties.PrefixText = prefix .. message.PrefixText

    local sender = Players:GetPlayerByUserId(userId)
    if not sender then
        return properties
    end

    -- tin nhắn của chính mình đến 2 lần: chỉ xử lý lệnh ở lần đầu
    if sender == LocalPlayer then
        ownMessageCount = ownMessageCount + 1
        if ownMessageCount == 2 then
            ownMessageCount = 0
            return properties
        end
    elseif ONLY_SELF_COMMANDS then
        return properties
    end

    local command = commands[text]
    if command then
        task.spawn(command, sender) -- callback này không được yield
    end
    return properties
end

-- ======================================================================
-- PHẦN: VÒNG LẶP NỀN: A-90 (90 - 125 giây, từ Dark Depths)
-- ======================================================================
task.spawn(function()
    while true do
        task.wait(math.random(90, 125))
        if darkDepths and not seekOrFinal() then
            task.spawn(run, "A-90.lua")
        end
    end
end)

-- ======================================================================
-- PHẦN: VÒNG LẶP NỀN: DREAD (185 giây, module tự lặp sau lần đầu)
-- ======================================================================
task.spawn(function()
    while not dreadLoaded do
        task.wait(185)
        if not dreadLoaded and darkDepths and not seekOrFinal() then
            startDread()
        end
    end
end)

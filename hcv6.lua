
-- ======================================================================
-- HARDCORE (bản đã fix) - DOORS
-- Chạy ở cửa 0. Các entity / hệ thống được nạp bằng loadstring từ GitHub,
-- đúng thời điểm như script gốc. Thứ tự các phần giữ theo script gốc.
-- Đã bỏ: logger / HWID ban (thu thập IP, HWID).
-- Thêm: đồng bộ thời điểm spawn entity giữa các client trong cùng server.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- ======================================================================
local BASE = "https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/"
local LIBRARY_URL = BASE .. "BackupSource.lua"
-- true: chỉ lệnh chat do CHÍNH BẠN gõ mới chạy.
-- false: giống bản gốc, ai trong server gõ /kp, /60... cũng tác động lên máy bạn.
local ONLY_SELF_COMMANDS = true
-- Đồng bộ spawn: mọi máy phải dùng cùng SYNC_SALT để có cùng lịch.
local SYNC_SALT = "hardcore-sync-v1"
local DEBUG_SYNC = true -- in mốc spawn ra console (F9) để so sánh giữa các máy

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

-- ======================================================================
-- PHẦN: ĐÁNH DẤU ĐÃ KHỞI ĐỘNG, ĐỢI MỞ CỬA ĐẦU TIÊN
-- Mọi lịch spawn bắt đầu từ thời điểm cửa này mở (giống bản gốc).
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
        "restisminismpeacism_silencism.",
    }
    caption("Hardcore Initiated")
    task.wait(2)
    caption("Made by noonie#0001 (Scripter) and Ping#1841 (Music composer and Modeler)")
    task.wait(2)
    caption("Fixed version by guestly aka outernal")
    task.wait(2)
    caption("Credit to Voxy356 for helping finding the hc source. ")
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
-- PHẦN: ĐỒNG BỘ THỜI GIAN SPAWN GIỮA CÁC CLIENT
-- Mọi máy trong cùng server dùng chung:
--   - seed RNG: game.JobId + SYNC_SALT + tên entity => cùng dãy số ngẫu nhiên
--   - đồng hồ: workspace.DistributedGameTime (giây kể từ khi server chạy)
-- ======================================================================
local SCHEDULE_START -- gán ở phần LỊCH SPAWN, = lúc cửa đầu tiên mở

local function hashString(s)
    local h = 5381
    for i = 1, #s do
        h = (h * 33 + string.byte(s, i)) % 2147483647
    end
    return h
end

local function syncedRandom(channel)
    return Random.new(hashString(game.JobId .. SYNC_SALT .. channel))
end

local function syncedClock()
    return workspace.DistributedGameTime
end

-- Chờ đến khi đồng hồ chung đạt mốc t (trả về ngay nếu đã qua mốc)
local function waitUntil(t)
    local remaining = t - syncedClock()
    while remaining > 0 do
        task.wait(math.min(remaining, 1))
        remaining = t - syncedClock()
    end
end

-- Chạy 1 lịch spawn đồng bộ. Các khóa trong cfg:
--   interval: số giây, hoặc hàm(rng) -> số giây (ngẫu nhiên nhưng giống nhau trên mọi máy)
--   name:     tên module (cũng là seed RNG); mặc định chạy module này khi tới mốc
--   waitDoor: true = giống bản gốc, tới mốc phải chờ cửa kế tiếp mở rồi mới spawn
--   skipSeek: true = bỏ lượt nếu đang Seek / phòng 50 (giống bản gốc)
--   canSpawn: (tuỳ chọn) hàm() -> bool, false thì bỏ lượt, lịch vẫn chạy tiếp
--   action:   (tuỳ chọn) việc làm thay cho chạy module
--   stop:     (tuỳ chọn) hàm() -> bool, true thì dừng vòng lặp
local function spawnLoop(cfg)
    local action = cfg.action or function()
        run(cfg.name)
    end
    task.spawn(function()
        local rng = syncedRandom(cfg.name)
        local clock = SCHEDULE_START
        while true do
            local interval = cfg.interval
            if type(interval) == "function" then
                interval = interval(rng)
            end
            clock = clock + interval
            waitUntil(clock)

            if cfg.stop and cfg.stop() then
                return
            end
            if cfg.waitDoor then
                latestRoom:GetPropertyChangedSignal("Value"):Wait()
                -- giống bản gốc: chu kỳ kế tiếp đếm lại từ lúc cửa mở
                clock = syncedClock()
            end
            if not (cfg.skipSeek and seekOrFinal()) and (not cfg.canSpawn or cfg.canSpawn()) then
                if DEBUG_SYNC then
                    print("[sync]", cfg.name, string.format("%.2f", clock))
                end
                task.spawn(action)
            end
        end
    end)
end

-- Chạy đúng 1 lần tại mốc t
local function scheduleAt(t, action)
    task.spawn(function()
        waitUntil(t)
        action()
    end)
end

-- ======================================================================
-- PHẦN: ENTITY MONSTER2 + HÀM SPAWN CÁC ENTITY
-- ======================================================================
local cachedLibrary
local function loadLibrary()
    if not cachedLibrary then
        cachedLibrary = loadstring(game:HttpGet(LIBRARY_URL))()
    end
    return cachedLibrary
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

local a60Loaded = false
local function startA60()
    a60Loaded = true
    run("A-60.lua")
end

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

-- ======================================================================
-- PHẦN: LỊCH SPAWN ENTITY (đồng bộ giữa các client)
-- Chu kỳ, điều kiện và chờ cửa giống bản gốc. Chỉ thay đồng hồ và RNG.
-- ======================================================================
-- Mốc 0 của mọi lịch = lúc cửa đầu tiên mở (đã chờ ở trên)
SCHEDULE_START = syncedClock()
task.spawn(function()
    pcall(loadLibrary) -- nạp sẵn thư viện monster2 để lúc spawn không phải chờ tải mạng
end)

-- Deer God: 385 giây
spawnLoop({
interval = function(rng)
        return rng:NextInteger(280, 385)
    end,
name = "DeerGod.lua", 
skipSeek = true, 
})

-- A-60: lần đầu sau 680 giây, module tự lặp lại (cũng gọi được bằng /60)
scheduleAt(SCHEDULE_START + 680, function()
    if not a60Loaded then
        startA60()
    end
end)

-- Rebound: 264 giây, chờ cửa kế tiếp
spawnLoop({
interval = function(rng)
        return rng:NextInteger(264, 300)
    end,
name = "Rebound.lua", 
waitDoor = true, 
skipSeek = true, 
})

-- Ripper: 179 giây, chờ cửa kế tiếp
spawnLoop({
interval = function(rng)
        return rng:NextInteger(120, 179)
    end,
name = "Ripper.lua", 
waitDoor = true, 
skipSeek = true, 
})

-- Shocker: ngẫu nhiên 6 - 100 giây
spawnLoop({
    interval = function(rng)
        return rng:NextInteger(6, 100)
    end,
    name = "Shocker.lua",
})

-- Silence: 560 giây
spawnLoop({
interval = function(rng)
        return rng:NextInteger(380, 560)
    end,
 name = "Silence.lua", 
skipSeek = true, 
})

-- Monster2: 500 giây (lệnh /200 vẫn gọi spawnMonster riêng)
spawnLoop({
    interval = 500,
    name = "monster2",
    action = function()
        local ok, err = pcall(spawnMonster, false, 15)
        if not ok then
            warn("[monster2] " .. tostring(err))
        end
    end,
})

-- Frostbite: 275 giây, chờ cửa kế tiếp
spawnLoop({
interval = function(rng)
        return rng:NextInteger(210, 500)
    end,
name = "Frostbite.lua", 
waitDoor = true, 
skipSeek = true, 
})

-- A-90: 90 - 125 giây, chỉ sau khi vào Dark Depths
spawnLoop({
    interval = function(rng)
        return rng:NextInteger(90, 125)
    end,
    name = "A-90.lua",
    skipSeek = true,
    canSpawn = function()
        return darkDepths
    end,
})

-- Dread: 185 giây, chỉ sau khi vào Dark Depths, dừng khi đã nạp
spawnLoop({
    interval = function(rng)
        return rng:NextInteger(140, 185)
    end,
    name = "Dread.lua",
    skipSeek = true,
    canSpawn = function()
        return darkDepths
    end,
    action = startDread,
    stop = function()
        return dreadLoaded
    end,
})

-- Cease: xuất hiện sau Rush theo mẫu của bản gốc (dựa trên sự kiện RushMoving)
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

-- ======================================================================
-- PHẦN: LỆNH CHAT
-- ======================================================================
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
-- PHẦN: NHẬN LỆNH TỪ WEBSITE (dán vào CUỐI script Hardcore)
-- ======================================================================
local WEB_URL = "https://hc-sync.onrender.com"
local VERSION = "v6" -- phiên bản script, đừng đổi
local HttpService = game:GetService("HttpService")

local function runner(file)
    return function()
        run(file)
    end
end

local webActions = {
    deergod = runner("DG6.lua"),
    rebound = runner("Rebound.lua"),
    ripper = runner("RipperV6.lua"),
    shocker = runner("Shocker.lua"),
    silence = runner("Silence.lua"),
    frostbite = runner("FrostbiteV6.lua"),
    a90 = runner("A-90.lua"),
    cease = runner("CeaseV6.lua"),
    a60 = startA60,
    b60 = startB60,
    a150 = runner("A-150.lua"),
    dread = startDread,
    trollface = spawnTrollface,
    monster2 = function()
        spawnMonster(false, 15)
    end,
}

local displayNames = {
    deergod = "Deer God", rebound = "Rebound", ripper = "Ripper", shocker = "Shocker",
    silence = "Silence", frostbite = "Frostbite", a90 = "A-90", cease = "Cease",
    a60 = "A-60", b60 = "B-60", a150 = "A-150", dread = "Dread", trollface = "Trollface", monster2 = "Monster2",
}

print("[web] JobId:", game.JobId)
if setclipboard then
    setclipboard(game.JobId)
end

local SHARE_STATUS = true -- false: không hiện tên bạn trên web
if SHARE_STATUS then
    caption("Admin web can see your name, door, HP and server ID.")
end

task.spawn(function()
    local lastId = 0
    while true do
        local ok, list = pcall(function()
            local url = WEB_URL .. "/events?room=" .. game.JobId
                .. "&after=" .. string.format("%.0f", lastId)
                .. "&ver=" .. VERSION
            if SHARE_STATUS then
                url = url .. "&user=" .. game:GetService("Players").LocalPlayer.Name
                    .. "&door=" .. latestRoom.Value
                local char = game:GetService("Players").LocalPlayer.Character
                local hum = char and char:FindFirstChildWhichIsA("Humanoid")
                if hum then
                    url = url .. "&hp=" .. math.ceil(hum.Health)
                end
            end
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if ok then
            for _, event in ipairs(list) do
                lastId = math.max(lastId, event.id)
                local action = webActions[event.name]
                local delayTime = event.at - workspace:GetServerTimeNow()
                if event.name == "caption" and delayTime > -5 then
                    task.delay(math.max(0, delayTime), function()
                        caption(event.text)
                    end)
                elseif action and delayTime > -5 then -- bỏ lệnh quá cũ
                    task.delay(math.max(0, delayTime), function()
                        caption("Outernal has spawned " .. (displayNames[event.name] or event.name))
                        math.randomseed(event.id % 2147483647)
                        action()
                    end)
                end
            end
        else
            warn("[web] không kết nối được: " .. tostring(list))
        end
        task.wait(2)
    end
end)

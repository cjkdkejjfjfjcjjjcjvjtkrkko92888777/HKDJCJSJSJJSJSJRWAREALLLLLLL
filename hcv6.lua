
-- ======================================================================
-- HARDCORE (V6, bản đã fix) - DOORS
-- Chạy ở cửa 0. Các entity / hệ thống được nạp bằng loadstring từ GitHub,
-- đúng thời điểm như script gốc. Thứ tự các phần giữ theo script gốc.
-- Đã bỏ: logger / HWID ban (thu thập IP, HWID).
-- Lịch spawn entity giờ do web (Render) điều khiển, không còn tính cục bộ.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- ======================================================================
local BASE = "https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HKDJCJSJSJJSJSJRWAREALLLLLLL/refs/heads/main/"
local HC2_BASE = "https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/HAXRHCHHCHCHJSJSLKKKJDPQOIJXHBS/refs/heads/main/"
local RUPTURE_URL = HC2_BASE .. "Rupture.lua"
local TORMENT_URL = HC2_BASE .. "Torment.lua"
local LIBRARY_URL = BASE .. "BackupSource.lua"
-- true: chỉ lệnh chat do CHÍNH BẠN gõ mới chạy.
-- false: giống bản gốc, ai trong server gõ /kp, /60... cũng tác động lên máy bạn.
local ONLY_SELF_COMMANDS = true

local MODULES = {
    "DeathOst.lua", "AreaTitles.lua", "LightChanges.lua", "RemovesLightfor53",
    "SprintSystem.lua", "CorruptedSeek.lua", "FigureStuff.lua", "DG6.lua",
    "A-60V6.lua", "Rebound.lua", "RipperV6.lua", "Shocker.lua", "CeaseV6.lua",
    "Silence.lua", "FrostbiteV6.lua", "A-90.lua", "DreadV6.lua",
    "B-60.lua", "A-150.lua",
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

local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

-- ======================================================================
-- PHẦN: THANH TIẾN TRÌNH LOADING + TẢI MODULE
-- ======================================================================
local startTime = tick()
local hint = Instance.new("Hint", workspace)
hint.Text = "Started Loading Hardcore (V6) "

local sources = {}

local function fetch(name)
    if not sources[name] then
        local ok, result = pcall(function()
            -- name có thể là tên file trong BASE hoặc link đầy đủ
            return game:HttpGet(name:match("^https://") and name or BASE .. name)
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
        "did you know that this is a simulated version of og hc v6???"
    }
    caption("Hardcore (V6) Initiated")
    task.wait(2)
    caption("Made by noonie#0001 (Scripter) and Ping#1841 (Music composer and Modeler)")
    task.wait(2)
    caption("Fixed version by guestly aka outernal")
    task.wait(2)
    caption("Credit to Voxy356 for helping finding the hc source. ")
    task.wait(2)

    -- băm JobId thành 1 số, mọi client trong cùng server ra cùng kết quả
    local h = 5381
    for i = 1, #game.JobId do
        h = (h * 33 + string.byte(game.JobId, i)) % 2147483647
    end
    caption(messages[(h % #messages) + 1])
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

local function syncedPick(list, channel)
    local h = 5381
    local key = game.JobId .. channel
    for i = 1, #key do
        h = (h * 33 + string.byte(key, i)) % 2147483647
    end
    return list[(h % #list) + 1]
end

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
    local pick = syncedPick(paintings, "painting:" .. tostring(value))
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
-- PHẦN: THƯ VIỆN MONSTER2 + HÀM SPAWN CÁC ENTITY
-- (Lịch gọi các hàm này giờ do web điều khiển, xem phần cuối file)
-- ======================================================================
local librarySource
local function getLibrarySource()
    if not librarySource then
        librarySource = game:HttpGet(LIBRARY_URL)
    end
    return librarySource
end

local function loadLibrary()
    return loadstring(getLibrarySource())()
end
task.spawn(function()
    pcall(getLibrarySource) -- tải sẵn source monster2 để lúc spawn không phải chờ mạng
end)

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
    run("A-60V6.lua")
end

local b60Loaded = false
local function startB60()
    b60Loaded = true
    run("B-60.lua")
end

local dreadLoaded = false
local function startDread()
    dreadLoaded = true
    run("DreadV6.lua")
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

local function startA150()
    run("A-150.lua")
end

-- ======================================================================
-- PHẦN: CEASE (xuất hiện sau Rush, theo mẫu bản gốc - không thuộc lịch web)
-- ======================================================================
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
                run("CeaseV6.lua")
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
-- PHẦN: NHẬN LỆNH TỪ WEBSITE (web điều khiển toàn bộ lịch spawn)
-- ======================================================================
local WEB_URL = "https://hc-sync.onrender.com"
local VERSION = "v6" -- phiên bản script, đừng đổi
local HttpService = game:GetService("HttpService")

local function runner(file)
    return function()
        run(file)
    end
end

-- ======================================================================
-- PHẦN: RUPTURE + TORMENT (chỉ gọi bằng nút trên web, spawn ở mọi phòng)
-- ======================================================================
local function startRupture()
    run(RUPTURE_URL)
end

local function patchTorment(source)
    -- mỗi lần bấm nút chỉ spawn 1 lần, không tự lặp
    source = source:gsub("Loop = true,", "Loop = false,", 1)
    -- nếu không tìm được điểm spawn gốc thì dùng cửa vào của phòng khác / sau lưng người chơi
    return (source:gsub("local function findSpawn%(%)", function()
        return [[
local findSpawnOriginal
local function findSpawn()
    local cf = findSpawnOriginal()
    if cf then return cf end
    local char = game:GetService("Players").LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local best, bestDist
    for _, room in ipairs(workspace.CurrentRooms:GetChildren()) do
        local entrance = room:FindFirstChild("RoomEntrance", true)
        if entrance and entrance:IsA("BasePart") then
            local dist = (entrance.Position - root.Position).Magnitude
            if dist >= 15 and (not bestDist or dist < bestDist) then
                best, bestDist = entrance.CFrame, dist
            end
        end
    end
    return best or root.CFrame * CFrame.new(0, 0, 20)
end
function findSpawnOriginal()]]
    end, 1))
end

local function startTorment()
    run(TORMENT_URL, patchTorment)
end

local webActions = {
    rupture = startRupture,
    torment = startTorment,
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
    a150 = startA150,
    dread = startDread,
    trollface = spawnTrollface,
    monster2 = function()
        spawnMonster(false, 15)
    end,
}

-- Những entity này hết cooldown thì phải CHỜ cửa kế tiếp mở (local
-- LatestRoom.Changed:Wait()) rồi mới thực sự chạy, giống bản gốc. Server chỉ
-- lo phần cooldown, không đoán hộ lúc nào cửa mở.
local waitDoorEntities = {
    rebound = true, ripper = true, frostbite = true, a150 = true,
}

local displayNames = {
    rupture = "Rupture", torment = "Torment",
    deergod = "Deer God", rebound = "Rebound", ripper = "Ripper", shocker = "Shocker",
    silence = "Silence", frostbite = "Frostbite", a90 = "A-90", cease = "Cease",
    a60 = "A-60", b60 = "B-60", a150 = "A-150", dread = "Dread",
    trollface = "Trollface", monster2 = "Monster2",
}

print("[web] JobId:", game.JobId)

local SHARE_STATUS = true -- false: không hiện tên bạn trên web
if SHARE_STATUS then
    caption("Admin web can see your name, door, HP and server ID.")
end

local function round(n)
    return math.floor(n * 10 + 0.5) / 10
end

-- ESP: cache Wardrobe / RoomEntrance / RoomExit của từng phòng
local espCache = setmetatable({}, {__mode = "k"}) -- [room] = {w = {{x,z}...}, i = {x,z}, o = {x,z}}
local espBusy = setmetatable({}, {__mode = "k"})

local function r0(n)
    return math.floor(n + 0.5)
end

local function scanRoom(room)
    local esp = {w = {}}
    for _, obj in ipairs(room:GetDescendants()) do
        local name = obj.Name
        if name == "Wardrobe" and obj:IsA("Model") then
            if #esp.w < 8 then
                local p = obj:GetPivot().Position
                table.insert(esp.w, {r0(p.X), r0(p.Z)})
            end
        elseif name == "RoomEntrance" and obj:IsA("BasePart") then
            esp.i = {r0(obj.Position.X), r0(obj.Position.Z)}
        elseif name == "RoomExit" and obj:IsA("BasePart") then
            esp.o = {r0(obj.Position.X), r0(obj.Position.Z)}
        end
    end
    return esp
end

-- chờ phòng load đầy đủ (số descendant không đổi ~1s) rồi mới quét
local function watchRoom(room)
    if espBusy[room] then
        return
    end
    espBusy[room] = true
    task.spawn(function()
        local lastCount, stable, esp = -1, 0, nil
        for _ = 1, 40 do -- tối đa ~20s
            task.wait(0.5)
            if not room.Parent then
                return
            end
            local count = #room:GetDescendants()
            stable = (count == lastCount) and stable + 1 or 0
            lastCount = count
            if stable >= 2 then
                esp = scanRoom(room)
                if esp.i and esp.o then
                    break
                end
            end
        end
        espCache[room] = esp or scanRoom(room)
    end)
end

-- dữ liệu cho bản đồ: phòng, vị trí + hướng nhìn, các model đang di chuyển ngoài phòng
local function mapData()
    local players = game:GetService("Players")
    local char = players.LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then
        return nil
    end
    local look = workspace.CurrentCamera.CFrame.LookVector
    local data = {
        p = {round(root.Position.X), round(root.Position.Z), round(look.X), round(look.Z)},
        r = {},
        e = {},
    }
        for _, room in ipairs(workspace.CurrentRooms:GetChildren()) do
        if room:IsA("Model") and #data.r < 6 then
            local cf, size = room:GetBoundingBox()
            local _, yaw = cf:ToEulerAnglesYXZ()
            local entry = {round(cf.X), round(cf.Z), round(size.X), round(size.Z), round(yaw)}
            local esp = espCache[room]
            if esp then
                entry[6] = esp
            else
                watchRoom(room)
            end
            table.insert(data.r, entry)
        end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") and not players:GetPlayerFromCharacter(obj) and #data.e < 10 then
            local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
            if part and (part.Position - root.Position).Magnitude < 500 then
                table.insert(data.e, {obj.Name:sub(1, 20), round(part.Position.X), round(part.Position.Z)})
            end
        end
    end
    return data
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
                        if event.manual then
                            -- chỉ hiện caption khi admin bấm nút trên web, không hiện khi
                            -- entity tự xuất hiện theo lịch tự động / chờ cửa / Dark Depths
                            
                        end
                        if waitDoorEntities[event.name] and not event.manual then
                            -- hết cooldown rồi, nhưng chờ đúng lúc cửa kế tiếp mở trên MÁY NÀY
                            latestRoom.Changed:Wait()
                        end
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

-- vòng gửi vị trí: nhanh khi admin đang xem bạn, chậm khi không ai xem
task.spawn(function()
    while SHARE_STATUS do
        local watching = false
        local ok, data = pcall(mapData)
        if ok and data then
            pcall(function()
                local url = WEB_URL .. "/pos?room=" .. game.JobId
                    .. "&user=" .. game:GetService("Players").LocalPlayer.Name
                    .. "&map=" .. HttpService:UrlEncode(HttpService:JSONEncode(data))
                watching = game:HttpGet(url) == "1"
            end)
        end
                task.wait(watching and 0.1 or 0.75)
    end
end)

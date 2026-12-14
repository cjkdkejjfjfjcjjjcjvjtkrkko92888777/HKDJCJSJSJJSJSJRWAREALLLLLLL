-- ======================================================================
-- SHOCKER - BẢN CHẠY 1 LẦN (tách từ script DOORS "Hardcore")
-- Nhập script là Shocker xuất hiện luôn đúng 1 lần, không lặp lại.
-- Muốn chạy lại thì execute lại.
--
-- Cách hoạt động với LOCAL PLAYER (y hệt bản gốc): Shocker hiện ra trước
-- mặt bạn. Nếu bạn nhìn nó quá 2 giây thì bị choáng (đứng im), nó lao vào
-- bạn và gây 30 sát thương. Nếu bạn quay đi kịp thì nó biến mất.
--
-- Với NGƯỜI CHƠI KHÁC đang chạy cùng mode (xác nhận qua web Render): máy
-- bạn tự spawn một bản sao Shocker HÌNH ẢNH cạnh họ, đồng bộ thời điểm với
-- bản thật trên máy họ. Khi họ nhìn quá lâu (bị choáng) trên máy của chính
-- họ, máy họ báo kết quả lên web, và bản sao trên máy bạn sẽ lao vào họ y
-- hệt - nhưng CHỈ MANG TÍNH HÌNH ẢNH: không gây sát thương, không rung
-- camera, không DeathHint, vì những hiệu ứng đó chỉ áp dụng thật trên máy
-- của chính người đang bị Shocker đó nhắm tới.
-- ======================================================================

-- ======================================================================
-- PHẦN: CẤU HÌNH
-- START_DELAY: số giây đợi trước khi Shocker xuất hiện (0 = ngay lập tức)
-- WEB_URL: link Render dùng để biết ai khác đang chạy mode + báo/nhận kết quả
-- ======================================================================
local START_DELAY = 0
local WEB_URL = "https://hc-sync.onrender.com" -- phải trùng link web sync bạn đang dùng

-- ======================================================================
-- PHẦN: DỊCH VỤ / BIẾN CHUNG
-- ======================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

-- ======================================================================
-- PHẦN: TẢI MODEL SHOCKER
-- ======================================================================
local ShockerModel = game:GetObjects("rbxassetid://11547803978")[1]

-- ======================================================================
-- PHẦN: HÀM HIỂN THỊ HINT KHI CHẾT (chỉ dùng cho LocalPlayer, hiệu ứng thật)
-- Ghi DeathCause + firesignal DeathHint (50 frame) giống DEATHMESSAGE gốc.
-- ======================================================================
local function DeathHint(lines, deathCause)
    spawn(function()
        for _ = 1, 50 do
            wait()
            pcall(function()
                ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = deathCause
                firesignal(ReplicatedStorage.RemotesFolder.DeathHint.OnClientEvent, lines, "Blue")
            end)
        end
    end)
end

-- ======================================================================
-- PHẦN: CAMERA SHAKER (chỉ dùng cho LocalPlayer, hiệu ứng thật)
-- ======================================================================
local CameraShaker = require(ReplicatedStorage.CameraShaker)
local camera = workspace.CurrentCamera
local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
    camera.CFrame = camera.CFrame * cf
end)
shaker:Start()

-- ======================================================================
-- PHẦN: THÀNH TỰU "Shocking Experience" (chỉ dùng cho LocalPlayer)
-- ======================================================================
local function giveAchievement()
    pcall(function()
        local DoorsNotify = loadstring(game:HttpGet("https://raw.githubusercontent.com/Guestly-Alt/Scripts/refs/heads/main/AchievementHolder.lua"))()
        DoorsNotify({
            Style = "UNLOCKED ACHIEVEMENT",
            Title = "Shocking Experience",
            Description = "Look at me.",
            Reason = "Encounter Shocker.",
            Image = "rbxassetid://17857830685",
            Time = 5
        })
    end)
end

-- ======================================================================
-- PHẦN: BÁO / NHẬN KẾT QUẢ ENCOUNTER QUA WEB
-- ======================================================================
-- LocalPlayer tự báo kết quả của chính mình lên web (fire-and-forget, không
-- chặn script nếu mạng lỗi).
local function postShockResult(result)
    task.spawn(function()
        pcall(function()
            game:HttpGet(WEB_URL .. "/shock-result") -- warm-up, bỏ qua nếu lỗi
        end)
        pcall(function()
            local HttpRequest = (syn and syn.request) or (http and http.request) or request
            if HttpRequest then
                HttpRequest({
                    Url = WEB_URL .. "/shock-result",
                    Method = "POST",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = HttpService:JSONEncode({room = game.JobId, user = LocalPlayer.Name, result = result}),
                })
            end
        end)
    end)
end

-- Hỏi web xem người chơi `name` đã có kết quả encounter mới chưa.
-- Trả về "charge" / "escape" / nil (chưa có hoặc lỗi mạng).
local function getShockResult(name)
    local ok, data = pcall(function()
        local url = WEB_URL .. "/shock-result?room=" .. game.JobId .. "&user=" .. HttpService:UrlEncode(name)
        return HttpService:JSONDecode(game:HttpGet(url))
    end)
    if ok and data and data.result then
        return data.result
    end
    return nil
end

-- Lấy danh sách Player khác (không phải LocalPlayer) đang được web xác nhận
-- là mode player (v5/v6) trong cùng JobId.
local function getModePlayers()
    local ok, names = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(WEB_URL .. "/roster?room=" .. game.JobId))
    end)
    if not ok then
        return {}
    end
    local players = {}
    for _, name in ipairs(names) do
        if name ~= LocalPlayer.Name then
            local player = Players:FindFirstChild(name)
            if player then
                table.insert(players, player)
            end
        end
    end
    return players
end

-- ======================================================================
-- PHẦN: SHOCKER XUẤT HIỆN CHO LOCALPLAYER (CHỈ 1 LẦN, hiệu ứng thật)
-- ======================================================================
local function spawnShocker()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    -- tạo Shocker, đặt cách người chơi 5-20 stud ở phía trước
    local model = ShockerModel:Clone()
    model.Parent = workspace
    local part = model:FindFirstChildWhichIsA("BasePart")
    part.CFrame = root.CFrame * CFrame.new(0, 0, -math.random(5, 20))
    part.PlaySound:Play()

    -- Shocker có đang nằm trong màn hình không
    local function isOnScreen()
        local _, onScreen = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
        return onScreen
    end

    -- nhìn liên tục 2 giây thì tính là "đã nhìn vào Shocker"
    local looked = false
    spawn(function()
        wait(2)
        if isOnScreen() then
            looked = true
        end
    end)

    -- đợi tới khi đã nhìn đủ 2 giây, hoặc quay đi (Shocker rời màn hình)
    repeat
        wait()
        if looked then
            break
        end
    until not isOnScreen()

    if looked then
        -- --------------------------------------------------------------
        -- Bị choáng: đứng im, Shocker hét rồi lao vào người chơi
        -- --------------------------------------------------------------
        postShockResult("charge") -- báo lên web để máy khác mirror cho đúng

        spawn(function()
            while looked do
                wait()
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
                if hum then
                    hum.WalkSpeed = 0
                end
            end
        end)

        part["HORROR SCREAM 15"]:Play()

        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = LocalPlayer.Character.HumanoidRootPart.CFrame}
        ):Play()
        wait(0.4)

        local hum = LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
        hum:TakeDamage(30)
        shaker:Shake(CameraShaker.Presets.Explosion)
        DeathHint({
            "You died to who you call Shocker..",
            "Dont look at it or it stuns you!",
        }, "Shocker")

        -- chìm xuống đất, tắt tiếng rồi xoá
        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -10, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        wait(1)
        model:Destroy()
        wait(2)
        looked = false   -- hết choáng

        giveAchievement()
    else
        -- --------------------------------------------------------------
        -- Quay đi kịp: Shocker chìm xuống đất rồi biến mất
        -- --------------------------------------------------------------
        postShockResult("escape") -- báo lên web để máy khác mirror cho đúng
        giveAchievement()

        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -20, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        wait(1)
        model:Destroy()
    end
end

-- ======================================================================
-- PHẦN: BẢN SAO HÌNH ẢNH CHO NGƯỜI CHƠI KHÁC (không sát thương, không rung
-- camera, không DeathHint, không thành tựu - chỉ để local player THẤY đồng
-- bộ với những gì đang thật sự xảy ra trên máy người kia)
-- ======================================================================
local COSMETIC_TIMEOUT = 20 -- giây, không nhận được kết quả thì tự coi là escape

local function spawnShockerCosmetic(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    local model = ShockerModel:Clone()
    model.Parent = workspace
    local part = model:FindFirstChildWhichIsA("BasePart")
    part.CFrame = root.CFrame * CFrame.new(0, 0, -math.random(5, 20))
    part.PlaySound:Play()

    -- chờ máy của người đó báo kết quả thật (charge / escape), tối đa
    -- COSMETIC_TIMEOUT giây; không có thì tự coi như họ đã thoát kịp.
    local result
    local waited = 0
    while waited < COSMETIC_TIMEOUT and model.Parent do
        result = getShockResult(player.Name)
        if result then
            break
        end
        task.wait(0.3)
        waited = waited + 0.3
    end

    if not model.Parent then
        return -- model đã bị dọn vì lý do khác (ví dụ player rời server)
    end

    if result == "charge" then
        -- --------------------------------------------------------------
        -- Mirror cảnh "lao vào": chỉ hình ảnh, KHÔNG sát thương/rung camera
        -- --------------------------------------------------------------
        part["HORROR SCREAM 15"]:Play()

        local targetRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = targetRoot and targetRoot.CFrame or part.CFrame}
        ):Play()
        task.wait(0.4)

        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -10, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        task.wait(1)
        model:Destroy()
    else
        -- --------------------------------------------------------------
        -- Mirror cảnh "thoát kịp" (hoặc hết giờ không rõ kết quả)
        -- --------------------------------------------------------------
        TweenService:Create(
            part,
            TweenInfo.new(0.4, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {CFrame = part.CFrame + Vector3.new(0, -20, 0)}
        ):Play()
        TweenService:Create(
            part.PlaySound,
            TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.In),
            {Volume = 0}
        ):Play()
        task.wait(1)
        model:Destroy()
    end
end

-- ======================================================================
-- PHẦN: CHẠY 1 LẦN
-- ======================================================================
task.spawn(function()
    if START_DELAY > 0 then
        wait(START_DELAY)
    end
    pcall(spawnShocker)
end)

task.spawn(function()
    if START_DELAY > 0 then
        task.wait(START_DELAY)
    end
    for _, player in ipairs(getModePlayers()) do
        task.spawn(function()
            pcall(spawnShockerCosmetic, player)
        end)
    end
end)

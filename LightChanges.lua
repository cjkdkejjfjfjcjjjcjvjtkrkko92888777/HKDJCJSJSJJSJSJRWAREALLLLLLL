-- ======================================================================
-- CHANGE LIGHT MODEL (standalone)
-- Tách từ hardcore_commented.lua (hàm ChangeStyle, phần LightStand).
-- Thay model đèn "LightStand" mặc định bằng model đèn custom ở mỗi phòng.
-- Không có logger, không có entity, không có phần khác của script gốc.
-- ======================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Asset id của model đèn custom (lấy từ script gốc)
local LIGHT_MODEL_ID = "rbxassetid://12543866876"

-- Phòng < giá trị này: thay bằng model custom. Phòng >= giá trị này: xóa đèn luôn.
-- (script gốc: if LatestRoom.Value < 51 then thay else xóa)
local REPLACE_BELOW_ROOM = 51

-- Tải model đèn 1 lần
local lightModel = game:GetObjects(LIGHT_MODEL_ID)[1]
assert(lightModel, "Không tải được model đèn: " .. LIGHT_MODEL_ID)

local latestRoom = ReplicatedStorage.GameData.LatestRoom

-- Đổi đèn trong 1 phòng
local function changeLightModel(room)
    task.wait()

    local assets = room:WaitForChild("Assets", 5)
    local fixtures = assets and assets:FindFirstChild("Light_Fixtures")
    if not fixtures then
        return
    end

    for _, obj in ipairs(fixtures:GetDescendants()) do
        if obj.Name == "LightStand" then
            if latestRoom.Value < REPLACE_BELOW_ROOM then
                local newLight = lightModel:Clone()
                newLight.Parent = fixtures

                -- Bật/tắt hiệu ứng theo PointLight (đèn nhấp nháy / vỡ)
                local fixture = newLight.LightFixture
                fixture.PointLight.Changed:Connect(function()
                    local enabled = fixture.PointLight.Enabled
                    fixture.Neon.atachm["Ok you cannot tell me this isnt good"].Enabled = enabled
                    fixture.Neon["Bright sh idfk"].ParticleEmitter.Enabled = enabled
                    fixture:WaitForChild("Dust").ParticleEmitter.Enabled = enabled
                end)

                newLight:PivotTo(obj:GetPivot())
                obj:Destroy()
            else
                obj:Destroy()
            end
        end
    end
end

-- Phòng hiện tại
local currentRoom = workspace.CurrentRooms:FindFirstChild(tostring(latestRoom.Value))
if currentRoom then
    task.spawn(changeLightModel, currentRoom)
end

-- Mỗi khi sang phòng mới
latestRoom.Changed:Connect(function(value)
    local room = workspace.CurrentRooms:WaitForChild(tostring(value), 10)
    if room then
        changeLightModel(room)
    end
end)

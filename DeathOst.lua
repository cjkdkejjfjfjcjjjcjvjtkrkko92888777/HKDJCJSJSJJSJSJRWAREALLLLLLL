-- ======================================================================
-- GUIDING LIGHT DEATH HINT (standalone)
-- Tách từ hardcore_commented.lua:
--   * Đổi nhạc Blue (Guiding Light) ở màn hình chết
--   * Hàm DEATHMESSAGE(hintLines, deathCause): ghi DeathCause và bắn
--     DeathHint (màu "Blue") để hiện hint Guiding Light tùy chỉnh
--
-- Cách dùng (gọi trước/ngay khi người chơi chết):
--   DEATHMESSAGE({
--       "You died to who you call Ripper...",
--       "You can tell his presence by the lights and his scream.",
--       "Hide when he does this!",
--   }, "Ripper")
--
-- Cần executor có: firesignal (hoặc getconnections + debug.setupvalue).
-- ======================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local mainGame = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainUI").Initiator.Main_Game

-- ===================== NHẠC BLUE (GUIDING LIGHT) =====================
local blueMusic = mainGame.Health.Music.Blue
blueMusic.SoundId = "rbxassetid://10472612727"
blueMusic.Pitch = 0.55

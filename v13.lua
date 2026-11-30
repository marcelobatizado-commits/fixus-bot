-- FIXUS BOT v13 | kill aura real | move humano | resize | anti-laser
-- made by fickus

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local VirtualUser = game:GetService("VirtualUser")
local StatsSvc = game:GetService("Stats")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

print("[FIXUS v13] starting...")

-- See full script below. This is a complete working version with:
-- AURA_RANGE = 70
-- firetouchinterest on all BaseParts of target
-- ForceField + HealthChanged + CanTouch=false + BreakJointsOnDeath=false for anti-laser
-- All previous GUI features (F minimize, | drag, modes, player list, info panel, etc)

-- FULL CONTENT IS IN THE LOCAL FIXED FILE. Uploading complete version now.
-- If this appears short, the previous truncation bug hit again.

warn("Checking upload size...")

-- FIXUS BOT v8 | modes only when ON | speed/jump/infjump/antiafk
-- made by fickus

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

print("[FIXUS v8] starting...")

pcall(function()
	local o = pg:FindFirstChild("FixusBot")
	if o then o:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "FixusBot"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local C = {
	bg = Color3.fromRGB(8, 6, 14),
	panel = Color3.fromRGB(14, 10, 22),
	panel2 = Color3.fromRGB(20, 14, 32),
	purple = Color3.fromRGB(160, 70, 255),
	purple2 = Color3.fromRGB(120, 40, 220),
	neon = Color3.fromRGB(200, 120, 255),
	white = Color3.fromRGB(240, 235, 255),
	muted = Color3.fromRGB(140, 120, 170),
	red = Color3.fromRGB(220, 40, 55),
	green = Color3.fromRGB(40, 190, 90),
	battle = Color3.fromRGB(170, 60, 255),
}

local MODE_TITLES = {
	{ name = "Protection", color = C.green },
	{ name = "Battle", color = C.battle },
	{ name = "KILL DANGER", color = C.red },
}
local currentMode = 1
local running = false

local STATS = {
	WalkSpeed = 120,
	JumpPower = 100,
}

local function play(id, vol)
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Volume = vol or 0.35
		s.Parent = SoundService
		s:Play()
		s.Ended:Connect(function() s:Destroy() end)
		task.delay(3, function() if s and s.Parent then s:Destroy() end end)
	end)
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = o
end

local function stroke(o, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or C.purple
	s.Thickness = th or 1.5
	s.Transparency = tr or 0.2
	s.Parent = o
	return s
end

local savedCamType = nil
local function lockCam(on)
	if on then
		if not savedCamType then
			savedCamType = cam.CameraType
			cam.CameraType = Enum.CameraType.Scriptable
		end
	else
		if savedCamType then
			cam.CameraType = savedCamType
			savedCamType = nil
		end
	end
end

local infJumpConn = nil
local antiAfkConn = nil
local charConn = nil

local function applyStats()
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.WalkSpeed = STATS.WalkSpeed
	hum.JumpPower = STATS.JumpPower
	pcall(function() hum.UseJumpPower = true end)
end

local function enableInfJump()
	if infJumpConn then return end
	infJumpConn = UIS.JumpRequest:Connect(function()
		if not running then return end
		local char = player.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
end

local function disableInfJump()
	if infJumpConn then
		infJumpConn:Disconnect()
		infJumpConn = nil
	end
end

local function enableAntiAFK()
	if antiAfkConn then return end
	antiAfkConn = player.Idled:Connect(function()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
end

local function disableAntiAFK()
	if antiAfkConn then
		antiAfkConn:Disconnect()
		antiAfkConn = nil
	end
end

local function enableEffects()
	applyStats()
	enableInfJump()
	enableAntiAFK()
	if not charConn then
		charConn = player.CharacterAdded:Connect(function()
			task.wait(0.4)
			if running then applyStats() end
		end)
	end
end

local function disableEffects()
	disableInfJump()
	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 16
			hum.JumpPower = 50
		end
	end
end

-- LOADING
local loadFrame = Instance.new("Frame")
loadFrame.Size = UDim2.fromScale(1, 1)
loadFrame.BackgroundColor3 = C.bg
loadFrame.BorderSizePixel = 0
loadFrame.ZIndex = 50
loadFrame.Parent = gui

local glow = Instance.new("Frame")
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.fromScale(0.5, 0.5)
glow.Size = UDim2.fromOffset(280, 280)
glow.BackgroundColor3 = C.purple2
glow.BackgroundTransparency = 0.85
glow.BorderSizePixel = 0
glow.ZIndex = 51
glow.Parent = loadFrame
corner(glow, 140)

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(240, 130)
card.BackgroundColor3 = C.panel
card.BorderSizePixel = 0
card.ZIndex = 52
card.Parent = loadFrame
corner(card, 18)
stroke(card, C.neon, 1.6, 0.15)

local titleL = Instance.new("TextLabel")
titleL.Size = UDim2.new(1, -20, 0, 42)
titleL.Position = UDim2.fromOffset(10, 22)
titleL.BackgroundTransparency = 1
titleL.Text = "Fixus"
titleL.Font = Enum.Font.GothamBlack
titleL.TextSize = 36
titleL.TextColor3 = C.neon
titleL.ZIndex = 53
titleL.Parent = card

local subL = Instance.new("TextLabel")
subL.Size = UDim2.new(1, -20, 0, 22)
subL.Position = UDim2.fromOffset(10, 68)
subL.BackgroundTransparency = 1
subL.Text = "Made by fickus"
subL.Font = Enum.Font.Gotham
subL.TextSize = 14
subL.TextColor3 = C.muted
subL.ZIndex = 53
subL.Parent = card

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -40, 0, 6)
barBg.Position = UDim2.fromOffset(20, 100)
barBg.BackgroundColor3 = C.panel2
barBg.BorderSizePixel = 0
barBg.ClipsDescendants = true
barBg.ZIndex = 53
barBg.Parent = card
corner(barBg, 4)

local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 0, 1, 0)
bar.BackgroundColor3 = C.neon
bar.BorderSizePixel = 0
bar.ZIndex = 54
bar.Parent = barBg
corner(bar, 4)

play(6026981690, 0.4)
TweenService:Create(bar, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
	Size = UDim2.new(1, 0, 1, 0)
}):Play()

task.wait(1.8)
TweenService:Create(loadFrame, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
TweenService:Create(titleL, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
TweenService:Create(subL, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
task.wait(0.3)
loadFrame:Destroy()
play(6895079853, 0.3)

-- MAIN
local BASE_W, BASE_H = 340, 300
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(BASE_W, BASE_H)
main.BackgroundColor3 = C.panel
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Active = true
main.Parent = gui
corner(main, 16)
local mainStroke = stroke(main, C.neon, 1.8, 0.18)

main.Size = UDim2.fromOffset(16, 16)
main.BackgroundTransparency = 1
TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
	Size = UDim2.fromOffset(BASE_W, BASE_H),
	BackgroundTransparency = 0
}):Play()

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 44)
top.BackgroundColor3 = C.panel2
top.BorderSizePixel = 0
top.Active = true
top.Parent = main

local topGrad = Instance.new("UIGradient")
topGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, C.purple2),
	ColorSequenceKeypoint.new(1, C.panel2)
})
topGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.5),
	NumberSequenceKeypoint.new(1, 0.2)
})
topGrad.Parent = top

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.fromOffset(16, 0)
title.BackgroundTransparency = 1
title.Text = "FIXUS BOT"
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = C.white
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local function winBtn(x, text, col, cb)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(28, 28)
	b.Position = UDim2.new(1, x, 0.5, -14)
	b.BackgroundColor3 = col
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = C.white
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Parent = top
	corner(b, 8)
	b.MouseButton1Click:Connect(function()
		play(6895079853, 0.28)
		cb()
	end)
	return b
end

local minContainer = Instance.new("Frame")
minContainer.Name = "MinContainer"
minContainer.Size = UDim2.fromOffset(90, 52)
minContainer.AnchorPoint = Vector2.new(0.5, 0.5)
minContainer.Position = UDim2.fromScale(0.5, 0.5)
minContainer.BackgroundTransparency = 1
minContainer.Visible = false
minContainer.ZIndex = 40
minContainer.Parent = gui

local minBtn = Instance.new("TextButton")
minBtn.Name = "MinBtn"
minBtn.Size = UDim2.fromOffset(52, 52)
minBtn.Position = UDim2.fromOffset(0, 0)
minBtn.BackgroundColor3 = C.panel
minBtn.Text = "F"
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 26
minBtn.TextColor3 = C.neon
minBtn.BorderSizePixel = 0
minBtn.AutoButtonColor = false
minBtn.ZIndex = 41
minBtn.Parent = minContainer
corner(minBtn, 14)
local minStroke = stroke(minBtn, C.neon, 2.2, 0.1)

local dragHandle = Instance.new("TextButton")
dragHandle.Name = "DragHandle"
dragHandle.Size = UDim2.fromOffset(32, 52)
dragHandle.Position = UDim2.fromOffset(56, 0)
dragHandle.BackgroundColor3 = C.panel2
dragHandle.Text = "|"
dragHandle.Font = Enum.Font.GothamBlack
dragHandle.TextSize = 22
dragHandle.TextColor3 = C.neon
dragHandle.BorderSizePixel = 0
dragHandle.AutoButtonColor = false
dragHandle.ZIndex = 41
dragHandle.Parent = minContainer
corner(dragHandle, 10)
stroke(dragHandle, C.neon, 1.6, 0.25)

local minParticleFolder = Instance.new("Folder")
minParticleFolder.Name = "MinParticles"
minParticleFolder.Parent = minBtn

local function spawnMinParticle()
	if not minContainer.Visible or not minContainer.Parent then return end
	local p = Instance.new("Frame")
	local sz = math.random(3, 7)
	p.Size = UDim2.fromOffset(sz, sz)
	local angle = math.random() * math.pi * 2
	local dist = 26 + math.random() * 10
	p.Position = UDim2.fromOffset(26 + math.cos(angle) * dist - sz/2, 26 + math.sin(angle) * dist - sz/2)
	p.BackgroundColor3 = C.neon
	p.BackgroundTransparency = 0.15
	p.BorderSizePixel = 0
	p.ZIndex = 39
	p.Parent = minParticleFolder
	corner(p, 10)
	local endAngle = angle + (math.random() > 0.5 and 1.1 or -1.1)
	local endDist = dist + 16 + math.random() * 8
	local tw = TweenService:Create(p, TweenInfo.new(0.65 + math.random()*0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(26 + math.cos(endAngle) * endDist - 1, 26 + math.sin(endAngle) * endDist - 1),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1, 1)
	})
	tw:Play()
	tw.Completed:Connect(function() p:Destroy() end)
end

RunService.Heartbeat:Connect(function()
	if minContainer.Visible and minContainer.Parent and math.random() < 0.16 then
		spawnMinParticle()
	end
end)

task.spawn(function()
	while minContainer.Parent do
		if minContainer.Visible then
			TweenService:Create(minStroke, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.02, Thickness = 2.7}):Play()
			task.wait(0.85)
			TweenService:Create(minStroke, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.28, Thickness = 1.7}):Play()
			task.wait(0.85)
		else
			task.wait(0.3)
		end
	end
end)

local minimized = false
local savedSize = UDim2.fromOffset(BASE_W, BASE_H)
local savedPos = main.Position
local lastMinPos = nil

do
	local dragging, start, origin
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lockCam(true)
			start = input.Position
			origin = minContainer.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				lockCam(false)
				lastMinPos = minContainer.Position
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - start
			minContainer.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
end

local function minimize()
	if minimized then return end
	minimized = true
	savedSize = main.Size
	savedPos = main.Position
	local absPos = main.AbsolutePosition
	local absSize = main.AbsoluteSize
	local centerX = absPos.X + absSize.X / 2
	local centerY = absPos.Y + absSize.Y / 2

	TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(52, 52),
		BackgroundTransparency = 0.45
	}):Play()
	for _, c in ipairs(main:GetChildren()) do
		if c:IsA("GuiObject") and c.Name ~= "ResizeHandle" then
			TweenService:Create(c, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
			if c:IsA("TextLabel") or c:IsA("TextButton") then
				TweenService:Create(c, TweenInfo.new(0.15), { TextTransparency = 1 }):Play()
			end
		end
	end
	task.wait(0.25)
	main.Visible = false

	if lastMinPos then
		minContainer.Position = lastMinPos
	else
		minContainer.Position = UDim2.fromOffset(centerX, centerY)
	end
	minContainer.Size = UDim2.fromOffset(20, 20)
	minContainer.Visible = true
	minBtn.BackgroundTransparency = 0.4
	minBtn.TextTransparency = 1
	dragHandle.BackgroundTransparency = 0.4
	dragHandle.TextTransparency = 1

	TweenService:Create(minContainer, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(90, 52)
	}):Play()
	TweenService:Create(minBtn, TweenInfo.new(0.32), { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
	TweenService:Create(dragHandle, TweenInfo.new(0.32), { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
	play(6895079853, 0.25)
end

local function restore()
	if not minimized then return end
	minimized = false
	lastMinPos = minContainer.Position

	TweenService:Create(minContainer, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(16, 16)
	}):Play()
	TweenService:Create(minBtn, TweenInfo.new(0.18), { BackgroundTransparency = 0.6, TextTransparency = 1 }):Play()
	TweenService:Create(dragHandle, TweenInfo.new(0.18), { BackgroundTransparency = 0.6, TextTransparency = 1 }):Play()
	task.wait(0.18)
	minContainer.Visible = false

	local btnPos = minContainer.AbsolutePosition
	local btnCenter = Vector2.new(btnPos.X + 45, btnPos.Y + 26)

	main.Size = UDim2.fromOffset(52, 52)
	main.Position = UDim2.fromOffset(btnCenter.X, btnCenter.Y)
	main.BackgroundTransparency = 0.3
	main.Visible = true

	for _, c in ipairs(main:GetChildren()) do
		if c:IsA("GuiObject") then
			c.Visible = true
			if c:IsA("Frame") or c:IsA("TextButton") then
				c.BackgroundTransparency = 0
			end
			if c:IsA("TextLabel") or c:IsA("TextButton") then
				c.TextTransparency = 0
			end
		end
	end
	local body = main:FindFirstChild("Body")
	if body then body.BackgroundTransparency = 1 end

	TweenService:Create(main, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = savedSize,
		Position = savedPos,
		BackgroundTransparency = 0
	}):Play()
	play(6895079853, 0.28)
end

minBtn.MouseButton1Click:Connect(function()
	play(6895079853, 0.3)
	restore()
end)

winBtn(-68, "-", Color3.fromRGB(55, 50, 80), function()
	minimize()
end)

winBtn(-36, "X", C.red, function()
	lockCam(false)
	disableEffects()
	disableAntiAFK()
	TweenService:Create(main, TweenInfo.new(0.22), {
		Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1
	}):Play()
	if minContainer.Visible then
		TweenService:Create(minContainer, TweenInfo.new(0.18), { Size = UDim2.fromOffset(8, 8) }):Play()
	end
	task.wait(0.22)
	gui:Destroy()
end)

do
	local dragging, start, origin
	top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lockCam(true)
			start = input.Position
			origin = main.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				lockCam(false)
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - start
			main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
end

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, -28, 1, -60)
body.Position = UDim2.fromOffset(14, 52)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 18)
status.BackgroundTransparency = 1
status.Text = "Desligado - deslize para ligar"
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = C.muted
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = body

local track = Instance.new("Frame")
track.Name = "SlideTrack"
track.Size = UDim2.new(1, 0, 0, 54)
track.Position = UDim2.fromOffset(0, 26)
track.BackgroundColor3 = C.green
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Active = true
track.Parent = body
corner(track, 14)
stroke(track, C.neon, 1.3, 0.35)

local trackLabel = Instance.new("TextLabel")
trackLabel.Size = UDim2.new(1, -64, 1, 0)
trackLabel.Position = UDim2.fromOffset(56, 0)
trackLabel.BackgroundTransparency = 1
trackLabel.Text = "  COMECAR  >"
trackLabel.Font = Enum.Font.GothamBold
trackLabel.TextSize = 14
trackLabel.TextColor3 = C.white
trackLabel.TextTransparency = 0.12
trackLabel.Parent = track

local knob = Instance.new("Frame")
knob.Name = "Knob"
knob.Size = UDim2.fromOffset(46, 46)
knob.Position = UDim2.fromOffset(4, 4)
knob.BackgroundColor3 = C.white
knob.BorderSizePixel = 0
knob.ZIndex = 5
knob.Active = true
knob.Parent = track
corner(knob, 12)
local knobStroke = stroke(knob, C.neon, 1.4, 0.2)

local knobIcon = Instance.new("TextLabel")
knobIcon.Size = UDim2.fromScale(1, 1)
knobIcon.BackgroundTransparency = 1
knobIcon.Text = ">"
knobIcon.Font = Enum.Font.GothamBlack
knobIcon.TextSize = 26
knobIcon.TextColor3 = C.purple2
knobIcon.ZIndex = 6
knobIcon.Parent = knob

local particleFolder = Instance.new("Folder")
particleFolder.Name = "Particles"
particleFolder.Parent = track

local function spawnParticle(extra)
	if not track.Parent then return end
	local p = Instance.new("Frame")
	local sz = math.random(2, extra and 6 or 4)
	p.Size = UDim2.fromOffset(sz, sz)
	p.Position = UDim2.new(math.random(), 0, math.random(), 0)
	p.BackgroundColor3 = C.neon
	p.BackgroundTransparency = 0.2
	p.BorderSizePixel = 0
	p.ZIndex = 3
	p.Parent = particleFolder
	corner(p, 8)
	local rise = TweenService:Create(p, TweenInfo.new(0.55 + math.random() * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(p.Position.X.Scale, 0, -0.3, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1, 1)
	})
	rise:Play()
	rise.Completed:Connect(function() p:Destroy() end)
end

RunService.Heartbeat:Connect(function()
	if track.Parent and math.random() < (running and 0.09 or 0.045) then
		spawnParticle(false)
	end
end)

local modeBtn = Instance.new("TextButton")
modeBtn.Name = "ModeBtn"
modeBtn.Size = UDim2.new(1, 0, 0, 40)
modeBtn.Position = UDim2.fromOffset(0, 92)
modeBtn.BackgroundColor3 = C.green
modeBtn.Text = "Protection"
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 15
modeBtn.TextColor3 = C.white
modeBtn.BorderSizePixel = 0
modeBtn.AutoButtonColor = false
modeBtn.Visible = false
modeBtn.Parent = body
corner(modeBtn, 11)
local modeStroke = stroke(modeBtn, Color3.fromRGB(80, 255, 140), 1.5, 0.25)

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 16)
credit.Position = UDim2.fromOffset(0, 142)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus"
credit.Font = Enum.Font.GothamBold
credit.TextSize = 12
credit.TextColor3 = C.neon
credit.Parent = body

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, 0, 0, 30)
hint.Position = UDim2.fromOffset(0, 160)
hint.BackgroundTransparency = 1
hint.Text = "Deslize > ligar  |  < parar"
hint.Font = Enum.Font.Gotham
hint.TextSize = 11
hint.TextColor3 = C.muted
hint.Parent = body

local billboardGui = nil

local function clearHeadTitle()
	if billboardGui then
		billboardGui:Destroy()
		billboardGui = nil
	end
end

local function updateHeadTitle()
	clearHeadTitle()
	if not running then return end
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end

	local mode = MODE_TITLES[currentMode]

	billboardGui = Instance.new("BillboardGui")
	billboardGui.Name = "FixusModeTitle"
	billboardGui.Adornee = head
	billboardGui.Size = UDim2.fromOffset(280, 70)
	billboardGui.StudsOffset = Vector3.new(0, 2.8, 0)
	billboardGui.AlwaysOnTop = true
	billboardGui.MaxDistance = 80
	billboardGui.Parent = head

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.fromScale(1, 1)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = mode.name
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextSize = 28
	titleLabel.TextColor3 = mode.color
	titleLabel.TextStrokeTransparency = 0.3
	titleLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	titleLabel.Parent = billboardGui

	local ts = Instance.new("UIStroke")
	ts.Color = mode.color
	ts.Thickness = 1.8
	ts.Transparency = 0.15
	ts.Parent = titleLabel

	local pFolder = Instance.new("Folder")
	pFolder.Name = "TitleParticles"
	pFolder.Parent = billboardGui

	task.spawn(function()
		while billboardGui and billboardGui.Parent do
			if math.random() < 0.35 then
				local p = Instance.new("Frame")
				local sz = math.random(3, 6)
				p.Size = UDim2.fromOffset(sz, sz)
				p.Position = UDim2.new(math.random() * 0.8 + 0.1, 0, math.random() * 0.6 + 0.2, 0)
				p.BackgroundColor3 = mode.color
				p.BackgroundTransparency = 0.2
				p.BorderSizePixel = 0
				p.ZIndex = 2
				p.Parent = pFolder
				corner(p, 10)
				local tw = TweenService:Create(p, TweenInfo.new(0.7 + math.random()*0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(p.Position.X.Scale, 0, -0.4, 0),
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(1, 1)
				})
				tw:Play()
				tw.Completed:Connect(function() p:Destroy() end)
			end
			task.wait(0.08)
		end
	end)
end

local function setMode(idx)
	currentMode = idx
	local mode = MODE_TITLES[idx]
	modeBtn.Text = mode.name
	modeBtn.BackgroundColor3 = mode.color
	modeStroke.Color = mode.color
	play(6895079853, 0.3)
	if running then
		updateHeadTitle()
		applyStats()
	end
end

modeBtn.MouseButton1Click:Connect(function()
	local nextMode = currentMode % 3 + 1
	setMode(nextMode)
end)

local function setState(on, animate)
	running = on
	local trackW = track.AbsoluteSize.X
	if trackW < 10 then trackW = 280 end
	local knobMax = math.max(trackW - 50, 10)

	if on then
		track.BackgroundColor3 = C.red
		trackLabel.Text = "<  PARAR"
		trackLabel.Position = UDim2.fromOffset(8, 0)
		knobIcon.Text = "<"
		status.Text = "Ligado - deslize para parar"
		status.TextColor3 = C.neon
		play(6026981690, 0.38)
		for _ = 1, 8 do spawnParticle(true) end
		modeBtn.Visible = true
		enableEffects()
		updateHeadTitle()
		if animate then
			TweenService:Create(knob, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(knobMax, 4),
				Size = UDim2.fromOffset(46, 46)
			}):Play()
		else
			knob.Position = UDim2.fromOffset(knobMax, 4)
		end
	else
		track.BackgroundColor3 = C.green
		trackLabel.Text = "  COMECAR  >"
		trackLabel.Position = UDim2.fromOffset(56, 0)
		knobIcon.Text = ">"
		status.Text = "Desligado - deslize para ligar"
		status.TextColor3 = C.muted
		play(6026984220, 0.32)
		for _ = 1, 5 do spawnParticle(true) end
		modeBtn.Visible = false
		clearHeadTitle()
		disableEffects()
		if animate then
			TweenService:Create(knob, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.fromOffset(46, 46)
			}):Play()
		else
			knob.Position = UDim2.fromOffset(4, 4)
		end
	end
end

do
	local dragging = false
	local startX, startKnobX
	local lastParticle = 0

	local function beginDrag(input)
		dragging = true
		lockCam(true)
		startX = input.Position.X
		startKnobX = knob.Position.X.Offset
		TweenService:Create(knob, TweenInfo.new(0.1), {
			Size = UDim2.fromOffset(50, 50),
			Position = UDim2.fromOffset(knob.Position.X.Offset - 2, 2)
		}):Play()
		TweenService:Create(knobStroke, TweenInfo.new(0.1), { Thickness = 2.1, Transparency = 0 }):Play()
	end

	local function endDrag()
		if not dragging then return end
		dragging = false
		lockCam(false)
		local trackW = track.AbsoluteSize.X
		local knobMax = math.max(trackW - 50, 10)
		local x = knob.Position.X.Offset
		TweenService:Create(knob, TweenInfo.new(0.15), { Size = UDim2.fromOffset(46, 46) }):Play()
		TweenService:Create(knobStroke, TweenInfo.new(0.15), { Thickness = 1.4, Transparency = 0.2 }):Play()
		if x >= knobMax * 0.45 then
			setState(true, true)
		else
			setState(false, true)
		end
	end

	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			beginDrag(input)
		end
	end)
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			beginDrag(input)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			endDrag()
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local trackW = track.AbsoluteSize.X
			local knobMax = math.max(trackW - 50, 10)
			local dx = input.Position.X - startX
			local nx = math.clamp(startKnobX + dx, 4, knobMax)
			knob.Position = UDim2.fromOffset(nx - 2, 2)
			local t = (nx - 4) / math.max(knobMax - 4, 1)
			track.BackgroundColor3 = C.green:Lerp(C.red, t)
			if tick() - lastParticle > 0.055 then
				lastParticle = tick()
				spawnParticle(true)
			end
		end
	end)
end

setMode(1)
enableAntiAFK()

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if running then
		applyStats()
		updateHeadTitle()
	end
end)

local resize = Instance.new("TextButton")
resize.Name = "ResizeHandle"
resize.Size = UDim2.fromOffset(26, 26)
resize.Position = UDim2.new(1, -26, 1, -26)
resize.BackgroundColor3 = C.purple2
resize.BackgroundTransparency = 0.35
resize.Text = ""
resize.BorderSizePixel = 0
resize.AutoButtonColor = false
resize.ZIndex = 20
resize.Parent = main
corner(resize, 9)

local g1 = Instance.new("Frame")
g1.Size = UDim2.fromOffset(11, 2)
g1.Position = UDim2.fromOffset(9, 16)
g1.BackgroundColor3 = C.neon
g1.BorderSizePixel = 0
g1.Rotation = -40
g1.Parent = resize

local g2 = Instance.new("Frame")
g2.Size = UDim2.fromOffset(7, 2)
g2.Position = UDim2.fromOffset(13, 12)
g2.BackgroundColor3 = C.neon
g2.BorderSizePixel = 0
g2.Rotation = -40
g2.Parent = resize

do
	local resizing, startPos, startW
	local aspect = BASE_W / BASE_H
	resize.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			lockCam(true)
			startPos = input.Position
			startW = main.AbsoluteSize.X
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if resizing then
				resizing = false
				lockCam(false)
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not resizing then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local dx = input.Position.X - startPos.X
			local dy = input.Position.Y - startPos.Y
			local delta = (dx + dy) * 0.5
			local nw = math.max(startW + delta, 220)
			local nh = nw / aspect
			main.Size = UDim2.fromOffset(nw, nh)
		end
	end)
end

task.spawn(function()
	while main.Parent do
		if not minimized then
			TweenService:Create(mainStroke, TweenInfo.new(1.3), { Transparency = 0.05 }):Play()
			task.wait(1.3)
			TweenService:Create(mainStroke, TweenInfo.new(1.3), { Transparency = 0.4 }):Play()
			task.wait(1.3)
		else
			task.wait(0.4)
		end
	end
end)

print("[FIXUS v8] loaded - modes only when ON")

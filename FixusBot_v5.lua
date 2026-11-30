-- FIXUS BOT v5 | minimize pro "F" + slide gostoso + sem limite resize
-- made by fickus | fixed by Grok

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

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
	red = Color3.fromRGB(210, 50, 70),
	green = Color3.fromRGB(45, 175, 100),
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

-- trava camera no mobile enquanto arrasta UI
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

-- ===================== LOADING =====================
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

local led = Instance.new("Frame")
led.Size = UDim2.fromOffset(28, 6)
led.Position = UDim2.fromOffset(-28, 0)
led.BackgroundColor3 = C.neon
led.BackgroundTransparency = 0.15
led.BorderSizePixel = 0
led.ZIndex = 55
led.Parent = barBg
corner(led, 3)

play(6026981690, 0.4)

TweenService:Create(bar, TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
	Size = UDim2.new(1, 0, 1, 0)
}):Play()
TweenService:Create(led, TweenInfo.new(2.6, Enum.EasingStyle.Linear), {
	Position = UDim2.new(1, -28, 0, 0)
}):Play()

task.spawn(function()
	for _ = 1, 6 do
		if not loadFrame.Parent then break end
		TweenService:Create(titleL, TweenInfo.new(0.25), { TextTransparency = 0.25 }):Play()
		task.wait(0.25)
		TweenService:Create(titleL, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
		task.wait(0.25)
	end
end)

task.wait(2.85)
TweenService:Create(loadFrame, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
TweenService:Create(card, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
TweenService:Create(titleL, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
TweenService:Create(subL, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
task.wait(0.4)
loadFrame:Destroy()
play(6895079853, 0.3)

-- ===================== MAIN =====================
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
TweenService:Create(main, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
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

-- ===================== FLOATING "F" (minimizado) =====================
local minBtn = Instance.new("TextButton")
minBtn.Name = "MinBtn"
minBtn.Size = UDim2.fromOffset(52, 52)
minBtn.AnchorPoint = Vector2.new(0.5, 0.5)
minBtn.Position = UDim2.fromScale(0.5, 0.5)
minBtn.BackgroundColor3 = C.panel
minBtn.Text = "F"
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 26
minBtn.TextColor3 = C.neon
minBtn.BorderSizePixel = 0
minBtn.AutoButtonColor = false
minBtn.Visible = false
minBtn.ZIndex = 40
minBtn.Parent = gui
corner(minBtn, 14)
local minStroke = stroke(minBtn, C.neon, 2.2, 0.1)

local minParticleFolder = Instance.new("Folder")
minParticleFolder.Name = "MinParticles"
minParticleFolder.Parent = minBtn

local function spawnMinParticle()
	if not minBtn.Visible or not minBtn.Parent then return end
	local p = Instance.new("Frame")
	local sz = math.random(3, 7)
	p.Size = UDim2.fromOffset(sz, sz)
	local angle = math.random() * math.pi * 2
	local dist = 28 + math.random() * 12
	p.Position = UDim2.fromOffset(
		26 + math.cos(angle) * dist - sz/2,
		26 + math.sin(angle) * dist - sz/2
	)
	p.BackgroundColor3 = C.neon
	p.BackgroundTransparency = 0.15
	p.BorderSizePixel = 0
	p.ZIndex = 39
	p.Parent = minParticleFolder
	corner(p, 10)

	local endAngle = angle + (math.random() > 0.5 and 1.2 or -1.2)
	local endDist = dist + 18 + math.random() * 10
	local endX = 26 + math.cos(endAngle) * endDist - 1
	local endY = 26 + math.sin(endAngle) * endDist - 1

	local tw = TweenService:Create(p, TweenInfo.new(0.7 + math.random()*0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(endX, endY),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1, 1)
	})
	tw:Play()
	tw.Completed:Connect(function() p:Destroy() end)
end

local minParticleConn
minParticleConn = RunService.Heartbeat:Connect(function()
	if minBtn.Visible and minBtn.Parent and math.random() < 0.18 then
		spawnMinParticle()
	end
end)

task.spawn(function()
	while minBtn.Parent do
		if minBtn.Visible then
			TweenService:Create(minStroke, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0.02, Thickness = 2.8
			}):Play()
			task.wait(0.9)
			TweenService:Create(minStroke, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0.25, Thickness = 1.8
			}):Play()
			task.wait(0.9)
		else
			task.wait(0.3)
		end
	end
end)

local minimized = false
local savedSize = UDim2.fromOffset(BASE_W, BASE_H)
local savedPos = main.Position

do
	local dragging, start, origin
	minBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lockCam(true)
			start = input.Position
			origin = minBtn.Position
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
			minBtn.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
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

	local shrinkInfo = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	TweenService:Create(main, shrinkInfo, {
		Size = UDim2.fromOffset(52, 52),
		BackgroundTransparency = 0.4
	}):Play()

	for _, c in ipairs(main:GetChildren()) do
		if c:IsA("GuiObject") and c.Name ~= "ResizeHandle" then
			TweenService:Create(c, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
			if c:IsA("TextLabel") or c:IsA("TextButton") then
				TweenService:Create(c, TweenInfo.new(0.18), { TextTransparency = 1 }):Play()
			end
		end
	end

	task.wait(0.28)
	main.Visible = false

	minBtn.Position = UDim2.fromOffset(centerX, centerY)
	minBtn.Size = UDim2.fromOffset(20, 20)
	minBtn.BackgroundTransparency = 0.5
	minBtn.TextTransparency = 1
	minBtn.Visible = true

	TweenService:Create(minBtn, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(52, 52),
		BackgroundTransparency = 0,
		TextTransparency = 0
	}):Play()
	play(6895079853, 0.25)
end

local function restore()
	if not minimized then return end
	minimized = false

	local btnPos = minBtn.AbsolutePosition
	local btnCenter = Vector2.new(btnPos.X + 26, btnPos.Y + 26)

	TweenService:Create(minBtn, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 0.6,
		TextTransparency = 1
	}):Play()
	task.wait(0.2)
	minBtn.Visible = false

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

	TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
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

winBtn(-68, "—", Color3.fromRGB(55, 50, 80), function()
	minimize()
end)

winBtn(-36, "X", C.red, function()
	lockCam(false)
	TweenService:Create(main, TweenInfo.new(0.22), {
		Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1
	}):Play()
	if minBtn.Visible then
		TweenService:Create(minBtn, TweenInfo.new(0.2), {
			Size = UDim2.fromOffset(8, 8),
			BackgroundTransparency = 1,
			TextTransparency = 1
		}):Play()
	end
	task.wait(0.25)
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
body.Size = UDim2.new(1, -28, 1, -70)
body.Position = UDim2.fromOffset(14, 52)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 20)
status.BackgroundTransparency = 1
status.Text = "Desligado · deslize para ligar"
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = C.muted
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = body

local running = false

local track = Instance.new("Frame")
track.Name = "SlideTrack"
track.Size = UDim2.new(1, 0, 0, 58)
track.Position = UDim2.fromOffset(0, 36)
track.BackgroundColor3 = C.green
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Active = true
track.Parent = body
corner(track, 16)
local trackStroke = stroke(track, C.neon, 1.4, 0.3)

local trackLabel = Instance.new("TextLabel")
trackLabel.Size = UDim2.new(1, -70, 1, 0)
trackLabel.Position = UDim2.fromOffset(60, 0)
trackLabel.BackgroundTransparency = 1
trackLabel.Text = "  COMEÇAR  →"
trackLabel.Font = Enum.Font.GothamBold
trackLabel.TextSize = 15
trackLabel.TextColor3 = C.white
trackLabel.TextTransparency = 0.15
trackLabel.Parent = track

local knob = Instance.new("Frame")
knob.Name = "Knob"
knob.Size = UDim2.fromOffset(50, 50)
knob.Position = UDim2.fromOffset(4, 4)
knob.BackgroundColor3 = C.white
knob.BorderSizePixel = 0
knob.ZIndex = 5
knob.Active = true
knob.Parent = track
corner(knob, 14)
local knobStroke = stroke(knob, C.neon, 1.5, 0.2)

local knobIcon = Instance.new("TextLabel")
knobIcon.Size = UDim2.fromScale(1, 1)
knobIcon.BackgroundTransparency = 1
knobIcon.Text = "›"
knobIcon.Font = Enum.Font.GothamBlack
knobIcon.TextSize = 28
knobIcon.TextColor3 = C.purple2
knobIcon.ZIndex = 6
knobIcon.Parent = knob

local particleFolder = Instance.new("Folder")
particleFolder.Name = "Particles"
particleFolder.Parent = track

local function spawnParticle(extra)
	if not track.Parent then return end
	local p = Instance.new("Frame")
	local sz = math.random(3, extra and 8 or 6)
	p.Size = UDim2.fromOffset(sz, sz)
	p.Position = UDim2.new(math.random(), 0, math.random(), 0)
	p.BackgroundColor3 = C.neon
	p.BackgroundTransparency = 0.15
	p.BorderSizePixel = 0
	p.ZIndex = 3
	p.Parent = particleFolder
	corner(p, 10)
	local rise = TweenService:Create(p, TweenInfo.new(0.7 + math.random() * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(p.Position.X.Scale, 0, -0.25, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1, 1)
	})
	rise:Play()
	rise.Completed:Connect(function() p:Destroy() end)
end

local particleConn
particleConn = RunService.Heartbeat:Connect(function()
	if track.Parent and math.random() < (running and 0.14 or 0.07) then
		spawnParticle(false)
	end
end)

local function setState(on, animate)
	running = on
	local trackW = track.AbsoluteSize.X
	if trackW < 10 then trackW = 300 end
	local knobMax = math.max(trackW - 54, 10)

	if on then
		track.BackgroundColor3 = C.red
		trackLabel.Text = "←  PARAR"
		trackLabel.Position = UDim2.fromOffset(8, 0)
		knobIcon.Text = "‹"
		status.Text = "Ligado · deslize para parar"
		status.TextColor3 = C.neon
		play(6026981690, 0.4)
		for _ = 1, 12 do spawnParticle(true) end
		if animate then
			TweenService:Create(knob, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(knobMax, 4),
				Size = UDim2.fromOffset(50, 50)
			}):Play()
			TweenService:Create(knobStroke, TweenInfo.new(0.25), { Thickness = 2.2, Transparency = 0.05 }):Play()
		else
			knob.Position = UDim2.fromOffset(knobMax, 4)
		end
	else
		track.BackgroundColor3 = C.green
		trackLabel.Text = "  COMEÇAR  →"
		trackLabel.Position = UDim2.fromOffset(60, 0)
		knobIcon.Text = "›"
		status.Text = "Desligado · deslize para ligar"
		status.TextColor3 = C.muted
		play(6026984220, 0.35)
		for _ = 1, 8 do spawnParticle(true) end
		if animate then
			TweenService:Create(knob, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.fromOffset(50, 50)
			}):Play()
			TweenService:Create(knobStroke, TweenInfo.new(0.25), { Thickness = 1.5, Transparency = 0.2 }):Play()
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
		TweenService:Create(knob, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			Size = UDim2.fromOffset(54, 54),
			Position = UDim2.fromOffset(knob.Position.X.Offset - 2, 2)
		}):Play()
		TweenService:Create(knobStroke, TweenInfo.new(0.12), { Thickness = 2.4, Transparency = 0 }):Play()
		play(6895079853, 0.2)
	end

	local function endDrag()
		if not dragging then return end
		dragging = false
		lockCam(false)

		local trackW = track.AbsoluteSize.X
		local knobMax = math.max(trackW - 54, 10)
		local x = knob.Position.X.Offset

		TweenService:Create(knob, TweenInfo.new(0.18), {
			Size = UDim2.fromOffset(50, 50)
		}):Play()

		if x >= knobMax * 0.48 then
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
			local knobMax = math.max(trackW - 54, 10)
			local dx = input.Position.X - startX
			local nx = math.clamp(startKnobX + dx, 4, knobMax)
			knob.Position = UDim2.fromOffset(nx - 2, 2)

			local t = (nx - 4) / math.max(knobMax - 4, 1)
			track.BackgroundColor3 = C.green:Lerp(C.red, t)

			if tick() - lastParticle > 0.04 then
				lastParticle = tick()
				spawnParticle(true)
				if math.random() < 0.4 then spawnParticle(true) end
			end
		end
	end)
end

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 22)
credit.Position = UDim2.fromOffset(0, 108)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus"
credit.Font = Enum.Font.GothamBold
credit.TextSize = 14
credit.TextColor3 = C.neon
credit.Parent = body

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, 0, 0, 50)
hint.Position = UDim2.fromOffset(0, 138)
hint.BackgroundTransparency = 1
hint.Text = "Deslize → ligar   |   ← parar\n(logica do bot em breve)"
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.TextColor3 = C.muted
hint.TextYAlignment = Enum.TextYAlignment.Top
hint.Parent = body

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

print("[FIXUS v5] minimize F + slide gostoso + resize sem limite")

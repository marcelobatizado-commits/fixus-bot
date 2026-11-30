-- FIXUS BOT v10 | hitbox | noclip | multi-select | info GUI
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

print("[FIXUS v10] starting...")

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
	{ name = "Battle", color = C.battle },
	{ name = "KILL DANGER", color = C.red },
}
local currentMode = 1
local running = false
local selectedTargets = {}
local killLoop = nil
local HIT_RANGE = 18
local STATS = { WalkSpeed = 120, JumpPower = 100 }
local currentKillTarget, nextKillTarget = nil, nil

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

local infJumpConn, antiAfkConn, speedLoop, voidConn, noclipConn
local lastSafePos, hitboxPart = nil, nil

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
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
end

local function disableInfJump()
	if infJumpConn then infJumpConn:Disconnect() infJumpConn = nil end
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

local function startSpeedLoop()
	if speedLoop then return end
	speedLoop = task.spawn(function()
		while running do applyStats() task.wait(0.35) end
		speedLoop = nil
	end)
end

local function enableAntiVoid()
	if voidConn then return end
	voidConn = RunService.Heartbeat:Connect(function()
		local char = player.Character
		if not char then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if root.Position.Y > -50 then lastSafePos = root.CFrame
		elseif lastSafePos and root.Position.Y < -100 then
			root.CFrame = lastSafePos + Vector3.new(0, 5, 0)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = hum.MaxHealth end
		end
	end)
end

local function setNoclip(on)
	local char = player.Character
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = not on end
	end
end

local function enableNoclip()
	if noclipConn then return end
	setNoclip(true)
	noclipConn = RunService.Stepped:Connect(function()
		if running then setNoclip(true) end
	end)
end

local function disableNoclip()
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
	setNoclip(false)
end

local function removeHitbox()
	if hitboxPart then hitboxPart:Destroy() hitboxPart = nil end
	local char = player.Character
	if char then local old = char:FindFirstChild("FixusHitbox") if old then old:Destroy() end end
end

local function createHitbox()
	removeHitbox()
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	hitboxPart = Instance.new("Part")
	hitboxPart.Name = "FixusHitbox"
	hitboxPart.Size = Vector3.new(14, 12, 14)
	hitboxPart.Transparency = 1
	hitboxPart.CanCollide = false
	hitboxPart.Massless = true
	hitboxPart.Anchored = false
	hitboxPart.CFrame = root.CFrame
	hitboxPart.Parent = char
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = hitboxPart
	weld.Parent = hitboxPart
end

local function enableEffects()
	applyStats() enableInfJump() enableAntiAFK() startSpeedLoop()
	enableAntiVoid() enableNoclip() createHitbox()
end

local function disableEffects()
	disableInfJump() running = false disableNoclip() removeHitbox()
	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 end
	end
end

local function equipKatana()
	local char = player.Character
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local tool = char:FindFirstChild("KatanaGroup") or player.Backpack:FindFirstChild("KatanaGroup")
		or player.Backpack:FindFirstChild("Katana") or char:FindFirstChild("Katana")
	if tool and tool:IsA("Tool") then hum:EquipTool(tool) return true end
	return false
end

local function stopKill()
	if killLoop then task.cancel(killLoop) killLoop = nil end
end

local function getValidTargets()
	local list = {}
	for _, plr in ipairs(selectedTargets) do
		if plr and plr.Parent and plr ~= player then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if hum and root and hum.Health > 0 then table.insert(list, plr) end
		end
	end
	return list
end

local function startKill()
	stopKill()
	killLoop = task.spawn(function()
		local attackTick = 0
		while running do
			local targets = getValidTargets()
			if #targets == 0 then
				currentKillTarget, nextKillTarget = nil, nil
				task.wait(0.3)
			else
				local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if myRoot then
					table.sort(targets, function(a, b)
						local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
						local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
						if not ra then return false end
						if not rb then return true end
						return (ra.Position - myRoot.Position).Magnitude < (rb.Position - myRoot.Position).Magnitude
					end)
				end
				currentKillTarget = targets[1]
				nextKillTarget = targets[2]
				local myChar = player.Character
				local targetChar = currentKillTarget and currentKillTarget.Character
				if myChar and targetChar then
					local myR = myChar:FindFirstChild("HumanoidRootPart")
					local tR = targetChar:FindFirstChild("HumanoidRootPart")
					local myHum = myChar:FindFirstChildOfClass("Humanoid")
					if myR and tR and myHum then
						equipKatana()
						local dist = (tR.Position - myR.Position).Magnitude
						myHum.WalkSpeed = 140
						myHum:MoveTo(tR.Position)
						myR.CFrame = CFrame.new(myR.Position, Vector3.new(tR.Position.X, myR.Position.Y, tR.Position.Z))
						if dist <= HIT_RANGE then
							local tool = myChar:FindFirstChildOfClass("Tool")
							if tool then pcall(function() tool:Activate() end) end
							if tick() - attackTick > 0.2 then
								attackTick = tick()
								pcall(function()
									VirtualUser:CaptureController()
									VirtualUser:ClickButton1(Vector2.new())
								end)
							end
						end
					end
				end
				task.wait(0.07)
			end
		end
		killLoop = nil
		currentKillTarget, nextKillTarget = nil, nil
	end)
end

local listGui = nil
local function closePlayerList()
	if listGui then listGui:Destroy() listGui = nil end
end

local function openPlayerList()
	closePlayerList()
	play(6895079853, 0.3)
	listGui = Instance.new("Frame")
	listGui.Name = "PlayerList"
	listGui.Size = UDim2.fromOffset(270, 360)
	listGui.Position = UDim2.new(0, 16, 0.5, -180)
	listGui.BackgroundColor3 = C.panel
	listGui.BorderSizePixel = 0
	listGui.Active = true
	listGui.ZIndex = 30
	listGui.Parent = gui
	corner(listGui, 14)
	stroke(listGui, C.neon, 1.8, 0.12)

	local pf = Instance.new("Folder") pf.Parent = listGui
	task.spawn(function()
		while listGui and listGui.Parent do
			if math.random() < 0.25 then
				local p = Instance.new("Frame")
				local sz = math.random(2, 5)
				p.Size = UDim2.fromOffset(sz, sz)
				p.Position = UDim2.new(math.random(), 0, 1, 0)
				p.BackgroundColor3 = C.neon
				p.BackgroundTransparency = 0.3
				p.BorderSizePixel = 0
				p.ZIndex = 29
				p.Parent = pf
				corner(p, 8)
				local tw = TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(p.Position.X.Scale, 0, -0.1, 0), BackgroundTransparency = 1
				})
				tw:Play() tw.Completed:Connect(function() p:Destroy() end)
			end
			task.wait(0.1)
		end
	end)

	local listTop = Instance.new("Frame")
	listTop.Size = UDim2.new(1, 0, 0, 40)
	listTop.BackgroundColor3 = C.panel2
	listTop.BorderSizePixel = 0
	listTop.Active = true
	listTop.ZIndex = 31
	listTop.Parent = listGui

	local listTitle = Instance.new("TextLabel")
	listTitle.Size = UDim2.new(1, -40, 1, 0)
	listTitle.Position = UDim2.fromOffset(12, 0)
	listTitle.BackgroundTransparency = 1
	listTitle.Text = "Alvos (multi)"
	listTitle.Font = Enum.Font.GothamBold
	listTitle.TextSize = 14
	listTitle.TextColor3 = C.neon
	listTitle.TextXAlignment = Enum.TextXAlignment.Left
	listTitle.ZIndex = 32
	listTitle.Parent = listTop

	local closeList = Instance.new("TextButton")
	closeList.Size = UDim2.fromOffset(28, 28)
	closeList.Position = UDim2.new(1, -34, 0.5, -14)
	closeList.BackgroundColor3 = C.red
	closeList.Text = "X"
	closeList.Font = Enum.Font.GothamBold
	closeList.TextSize = 13
	closeList.TextColor3 = C.white
	closeList.BorderSizePixel = 0
	closeList.ZIndex = 32
	closeList.Parent = listTop
	corner(closeList, 8)
	closeList.MouseButton1Click:Connect(function() play(6895079853, 0.25) closePlayerList() end)

	do
		local dragging, start, origin
		listTop.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true start = input.Position origin = listGui.Position
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - start
				listGui.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
			end
		end)
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -130)
	scroll.Position = UDim2.fromOffset(8, 48)
	scroll.BackgroundColor3 = C.panel2
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = C.neon
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ZIndex = 31
	scroll.Parent = listGui
	corner(scroll, 10)

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 5)
	listLayout.SortOrder = Enum.SortOrder.Name
	listLayout.Parent = scroll
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = scroll

	local tempSelected = {}
	for _, p in ipairs(selectedTargets) do tempSelected[p] = true end

	local function refreshList()
		for _, c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local allBtn = Instance.new("TextButton")
		allBtn.Size = UDim2.new(1, -4, 0, 32)
		allBtn.BackgroundColor3 = C.purple2
		allBtn.Text = "SELECIONAR TODOS"
		allBtn.Font = Enum.Font.GothamBold
		allBtn.TextSize = 12
		allBtn.TextColor3 = C.white
		allBtn.BorderSizePixel = 0
		allBtn.ZIndex = 32
		allBtn.Parent = scroll
		corner(allBtn, 8)
		allBtn.MouseButton1Click:Connect(function()
			play(6895079853, 0.22)
			local allOn = true
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and not tempSelected[plr] then allOn = false break end
			end
			if allOn then tempSelected = {} else
				for _, plr in ipairs(Players:GetPlayers()) do if plr ~= player then tempSelected[plr] = true end end
			end
			refreshList()
		end)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local sel = tempSelected[plr] == true
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, -4, 0, 34)
				btn.BackgroundColor3 = sel and Color3.fromRGB(60, 30, 110) or C.panel
				btn.Text = (sel and "[x] " or "[ ] ") .. plr.Name
				btn.Font = Enum.Font.Gotham
				btn.TextSize = 13
				btn.TextColor3 = C.white
				btn.BorderSizePixel = 0
				btn.ZIndex = 32
				btn.Parent = scroll
				corner(btn, 8)
				local bs = stroke(btn, sel and C.neon or C.purple2, 1, sel and 0.1 or 0.5)
				btn.MouseButton1Click:Connect(function()
					play(6895079853, 0.2)
					if tempSelected[plr] then tempSelected[plr] = nil else tempSelected[plr] = true end
					refreshList()
				end)
			end
		end
	end
	refreshList()

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(0.48, -6, 0, 38)
	confirmBtn.Position = UDim2.new(0, 8, 1, -48)
	confirmBtn.BackgroundColor3 = C.green
	confirmBtn.Text = "CONFIRMAR"
	confirmBtn.Font = Enum.Font.GothamBold
	confirmBtn.TextSize = 13
	confirmBtn.TextColor3 = C.white
	confirmBtn.BorderSizePixel = 0
	confirmBtn.ZIndex = 32
	confirmBtn.Parent = listGui
	corner(confirmBtn, 10)
	stroke(confirmBtn, Color3.fromRGB(80, 255, 140), 1.4, 0.3)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.48, -6, 0, 38)
	cancelBtn.Position = UDim2.new(0.52, 0, 1, -48)
	cancelBtn.BackgroundColor3 = C.red
	cancelBtn.Text = "CANCELAR"
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 13
	cancelBtn.TextColor3 = C.white
	cancelBtn.BorderSizePixel = 0
	cancelBtn.ZIndex = 32
	cancelBtn.Parent = listGui
	corner(cancelBtn, 10)
	stroke(cancelBtn, Color3.fromRGB(255, 80, 100), 1.4, 0.3)

	confirmBtn.MouseButton1Click:Connect(function()
		selectedTargets = {}
		for plr, _ in pairs(tempSelected) do table.insert(selectedTargets, plr) end
		if #selectedTargets == 0 then play(6026984220, 0.3) return end
		play(6026981690, 0.4)
		closePlayerList()
		if running then startKill() end
	end)
	cancelBtn.MouseButton1Click:Connect(function()
		play(6895079853, 0.25) closePlayerList()
	end)

	local joinConn = Players.PlayerAdded:Connect(function() if listGui and listGui.Parent then refreshList() end end)
	local leaveConn = Players.PlayerRemoving:Connect(function() if listGui and listGui.Parent then refreshList() end end)
	listGui.Destroying:Connect(function()
		if joinConn then joinConn:Disconnect() end
		if leaveConn then leaveConn:Disconnect() end
	end)
end

local infoGui, infoLabels = nil, {}
local function closeInfoGui()
	if infoGui then infoGui:Destroy() infoGui = nil infoLabels = {} end
end

local function openInfoGui()
	closeInfoGui()
	infoGui = Instance.new("Frame")
	infoGui.Name = "InfoPanel"
	infoGui.Size = UDim2.fromOffset(200, 150)
	infoGui.Position = UDim2.new(1, -210, 0, 80)
	infoGui.BackgroundColor3 = C.panel
	infoGui.BackgroundTransparency = 0.15
	infoGui.BorderSizePixel = 0
	infoGui.ZIndex = 25
	infoGui.Parent = gui
	corner(infoGui, 12)
	stroke(infoGui, C.neon, 1.3, 0.25)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -8, 0, 22)
	title.Position = UDim2.fromOffset(6, 4)
	title.BackgroundTransparency = 1
	title.Text = "INFO"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextColor3 = C.neon
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 26
	title.Parent = infoGui
	for i, k in ipairs({"fps", "ping", "pos", "target", "next", "dist"}) do
		local lb = Instance.new("TextLabel")
		lb.Size = UDim2.new(1, -12, 0, 18)
		lb.Position = UDim2.fromOffset(6, 24 + (i-1)*20)
		lb.BackgroundTransparency = 1
		lb.Text = k
		lb.Font = Enum.Font.Gotham
		lb.TextSize = 11
		lb.TextColor3 = C.white
		lb.TextXAlignment = Enum.TextXAlignment.Left
		lb.TextTruncate = Enum.TextTruncate.AtEnd
		lb.ZIndex = 26
		lb.Parent = infoGui
		infoLabels[k] = lb
	end
end

local fpsCounter, fpsLast, fpsFrames = 60, tick(), 0
RunService.RenderStepped:Connect(function()
	fpsFrames = fpsFrames + 1
	if tick() - fpsLast >= 1 then
		fpsCounter = fpsFrames fpsFrames = 0 fpsLast = tick()
	end
end)

local function updateInfo()
	if not infoGui or not infoLabels.fps then return end
	infoLabels.fps.Text = "FPS: " .. tostring(fpsCounter)
	local ping = 0
	pcall(function() ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
	infoLabels.ping.Text = "Ping: " .. tostring(ping) .. " ms"
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root.Position
		infoLabels.pos.Text = string.format("XYZ: %.0f, %.0f, %.0f", p.X, p.Y, p.Z)
	else infoLabels.pos.Text = "XYZ: -" end
	infoLabels.target.Text = "Alvo: " .. (currentKillTarget and currentKillTarget.Name or "-")
	infoLabels.next.Text = "Prox: " .. (nextKillTarget and nextKillTarget.Name or "-")
	local dist = "-"
	if currentKillTarget and root then
		local tr = currentKillTarget.Character and currentKillTarget.Character:FindFirstChild("HumanoidRootPart")
		if tr then dist = string.format("%.1f", (tr.Position - root.Position).Magnitude) end
	end
	infoLabels.dist.Text = "Dist: " .. dist
end

-- LOADING
local loadFrame = Instance.new("Frame")
loadFrame.Size = UDim2.fromScale(1, 1)
loadFrame.BackgroundColor3 = C.bg
loadFrame.BorderSizePixel = 0
loadFrame.ZIndex = 50
loadFrame.Parent = gui
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(230, 100)
card.BackgroundColor3 = C.panel
card.BorderSizePixel = 0
card.ZIndex = 52
card.Parent = loadFrame
corner(card, 16)
stroke(card, C.neon, 1.5, 0.15)
local titleL = Instance.new("TextLabel")
titleL.Size = UDim2.new(1, -16, 0, 36)
titleL.Position = UDim2.fromOffset(8, 14)
titleL.BackgroundTransparency = 1
titleL.Text = "Fixus"
titleL.Font = Enum.Font.GothamBlack
titleL.TextSize = 32
titleL.TextColor3 = C.neon
titleL.ZIndex = 53
titleL.Parent = card
local subL = Instance.new("TextLabel")
subL.Size = UDim2.new(1, -16, 0, 18)
subL.Position = UDim2.fromOffset(8, 54)
subL.BackgroundTransparency = 1
subL.Text = "Made by fickus"
subL.Font = Enum.Font.Gotham
subL.TextSize = 12
subL.TextColor3 = C.muted
subL.ZIndex = 53
subL.Parent = card
local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -32, 0, 5)
barBg.Position = UDim2.fromOffset(16, 80)
barBg.BackgroundColor3 = C.panel2
barBg.BorderSizePixel = 0
barBg.ClipsDescendants = true
barBg.ZIndex = 53
barBg.Parent = card
corner(barBg, 3)
local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 0, 1, 0)
bar.BackgroundColor3 = C.neon
bar.BorderSizePixel = 0
bar.ZIndex = 54
bar.Parent = barBg
corner(bar, 3)
play(6026981690, 0.3)
TweenService:Create(bar, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 1, 0) }):Play()
task.wait(1.25)
TweenService:Create(loadFrame, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
task.wait(0.2)
loadFrame:Destroy()

-- MAIN
local BASE_W, BASE_H = 310, 310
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
corner(main, 14)
stroke(main, C.neon, 1.6, 0.18)
main.Size = UDim2.fromOffset(12, 12)
main.BackgroundTransparency = 1
TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
	Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundTransparency = 0
}):Play()

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 38)
top.BackgroundColor3 = C.panel2
top.BorderSizePixel = 0
top.Active = true
top.Parent = main
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "FIXUS BOT"
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = C.white
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local function winBtn(x, text, col, cb)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(24, 24)
	b.Position = UDim2.new(1, x, 0.5, -12)
	b.BackgroundColor3 = col
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = C.white
	b.BorderSizePixel = 0
	b.Parent = top
	corner(b, 6)
	b.MouseButton1Click:Connect(function() play(6895079853, 0.25) cb() end)
	return b
end

local minContainer = Instance.new("Frame")
minContainer.Size = UDim2.fromOffset(84, 46)
minContainer.AnchorPoint = Vector2.new(0.5, 0.5)
minContainer.Position = UDim2.fromScale(0.5, 0.5)
minContainer.BackgroundTransparency = 1
minContainer.Visible = false
minContainer.ZIndex = 40
minContainer.Parent = gui
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(46, 46)
minBtn.BackgroundColor3 = C.panel
minBtn.Text = "F"
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 22
minBtn.TextColor3 = C.neon
minBtn.BorderSizePixel = 0
minBtn.ZIndex = 41
minBtn.Parent = minContainer
corner(minBtn, 11)
stroke(minBtn, C.neon, 2, 0.1)
local dragHandle = Instance.new("TextButton")
dragHandle.Size = UDim2.fromOffset(28, 46)
dragHandle.Position = UDim2.fromOffset(52, 0)
dragHandle.BackgroundColor3 = C.panel2
dragHandle.Text = "|"
dragHandle.Font = Enum.Font.GothamBlack
dragHandle.TextSize = 18
dragHandle.TextColor3 = C.neon
dragHandle.BorderSizePixel = 0
dragHandle.ZIndex = 41
dragHandle.Parent = minContainer
corner(dragHandle, 8)

local minimized, savedSize, savedPos, lastMinPos = false, UDim2.fromOffset(BASE_W, BASE_H), main.Position, nil
do
	local dragging, start, origin
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true start = input.Position origin = minContainer.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then dragging = false lastMinPos = minContainer.Position end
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
	minimized = true savedSize = main.Size savedPos = main.Position
	local ap, asz = main.AbsolutePosition, main.AbsoluteSize
	TweenService:Create(main, TweenInfo.new(0.2), { Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 0.5 }):Play()
	task.wait(0.18) main.Visible = false
	minContainer.Position = lastMinPos or UDim2.fromOffset(ap.X + asz.X/2, ap.Y + asz.Y/2)
	minContainer.Visible = true minContainer.Size = UDim2.fromOffset(14, 14)
	TweenService:Create(minContainer, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(84, 46) }):Play()
end
local function restore()
	if not minimized then return end
	minimized = false lastMinPos = minContainer.Position
	TweenService:Create(minContainer, TweenInfo.new(0.14), { Size = UDim2.fromOffset(12, 12) }):Play()
	task.wait(0.12) minContainer.Visible = false
	local bp = minContainer.AbsolutePosition
	main.Size = UDim2.fromOffset(46, 46)
	main.Position = UDim2.fromOffset(bp.X + 42, bp.Y + 23)
	main.Visible = true
	TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = savedSize, Position = savedPos, BackgroundTransparency = 0
	}):Play()
end
minBtn.MouseButton1Click:Connect(restore)
winBtn(-58, "-", Color3.fromRGB(55, 50, 80), minimize)
winBtn(-30, "X", C.red, function()
	stopKill() disableEffects() closePlayerList() closeInfoGui() gui:Destroy()
end)

do
	local dragging, start, origin
	top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true start = input.Position origin = main.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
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
body.Size = UDim2.new(1, -18, 1, -48)
body.Position = UDim2.fromOffset(9, 42)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 14)
status.BackgroundTransparency = 1
status.Text = "Desligado - deslize para ligar"
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = C.muted
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = body

local track = Instance.new("Frame")
track.Size = UDim2.new(1, 0, 0, 46)
track.Position = UDim2.fromOffset(0, 18)
track.BackgroundColor3 = C.green
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Active = true
track.Parent = body
corner(track, 11)
stroke(track, C.neon, 1.1, 0.35)
local trackLabel = Instance.new("TextLabel")
trackLabel.Size = UDim2.new(1, -54, 1, 0)
trackLabel.Position = UDim2.fromOffset(48, 0)
trackLabel.BackgroundTransparency = 1
trackLabel.Text = "  COMECAR  >"
trackLabel.Font = Enum.Font.GothamBold
trackLabel.TextSize = 12
trackLabel.TextColor3 = C.white
trackLabel.Parent = track
local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(38, 38)
knob.Position = UDim2.fromOffset(4, 4)
knob.BackgroundColor3 = C.white
knob.BorderSizePixel = 0
knob.ZIndex = 5
knob.Active = true
knob.Parent = track
corner(knob, 9)
stroke(knob, C.neon, 1.2, 0.2)
local knobIcon = Instance.new("TextLabel")
knobIcon.Size = UDim2.fromScale(1, 1)
knobIcon.BackgroundTransparency = 1
knobIcon.Text = ">"
knobIcon.Font = Enum.Font.GothamBlack
knobIcon.TextSize = 18
knobIcon.TextColor3 = C.purple2
knobIcon.ZIndex = 6
knobIcon.Parent = knob

local modeBtn = Instance.new("TextButton")
modeBtn.Size = UDim2.new(1, 0, 0, 34)
modeBtn.Position = UDim2.fromOffset(0, 74)
modeBtn.BackgroundColor3 = C.battle
modeBtn.Text = "Battle"
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 13
modeBtn.TextColor3 = C.white
modeBtn.BorderSizePixel = 0
modeBtn.Visible = false
modeBtn.Parent = body
corner(modeBtn, 9)
local modeStroke = stroke(modeBtn, C.neon, 1.2, 0.25)

local selectBtn = Instance.new("TextButton")
selectBtn.Size = UDim2.new(1, 0, 0, 34)
selectBtn.Position = UDim2.fromOffset(0, 114)
selectBtn.BackgroundColor3 = C.purple2
selectBtn.Text = "Selecionar Jogadores"
selectBtn.Font = Enum.Font.GothamBold
selectBtn.TextSize = 12
selectBtn.TextColor3 = C.white
selectBtn.BorderSizePixel = 0
selectBtn.Visible = false
selectBtn.Parent = body
corner(selectBtn, 9)
stroke(selectBtn, C.neon, 1.2, 0.3)
selectBtn.MouseButton1Click:Connect(function() play(6895079853, 0.28) openPlayerList() end)

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 14)
credit.Position = UDim2.fromOffset(0, 156)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus"
credit.Font = Enum.Font.GothamBold
credit.TextSize = 11
credit.TextColor3 = C.neon
credit.Parent = body

local billboardGui = nil
local function clearHeadTitle()
	if billboardGui then billboardGui:Destroy() billboardGui = nil end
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
	billboardGui.Size = UDim2.fromOffset(240, 50)
	billboardGui.StudsOffset = Vector3.new(0, 2.5, 0)
	billboardGui.AlwaysOnTop = true
	billboardGui.MaxDistance = 80
	billboardGui.Parent = head
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = mode.name
	tl.Font = Enum.Font.GothamBlack
	tl.TextSize = 22
	tl.TextColor3 = mode.color
	tl.TextStrokeTransparency = 0.35
	tl.Parent = billboardGui
	local ts = Instance.new("UIStroke")
	ts.Color = mode.color ts.Thickness = 1.4 ts.Transparency = 0.2 ts.Parent = tl
end

local function setMode(idx)
	currentMode = idx
	local mode = MODE_TITLES[idx]
	modeBtn.Text = mode.name
	modeBtn.BackgroundColor3 = mode.color
	modeStroke.Color = mode.color
	play(6895079853, 0.25)
	if running then updateHeadTitle() applyStats() end
end
modeBtn.MouseButton1Click:Connect(function() setMode(currentMode % #MODE_TITLES + 1) end)

local function setState(on, animate)
	running = on
	local trackW = track.AbsoluteSize.X
	if trackW < 10 then trackW = 240 end
	local knobMax = math.max(trackW - 42, 10)
	if on then
		track.BackgroundColor3 = C.red
		trackLabel.Text = "<  PARAR"
		trackLabel.Position = UDim2.fromOffset(6, 0)
		knobIcon.Text = "<"
		status.Text = "Ligado"
		status.TextColor3 = C.neon
		play(6026981690, 0.35)
		modeBtn.Visible = true
		selectBtn.Visible = true
		enableEffects()
		updateHeadTitle()
		openInfoGui()
		openPlayerList()
		if animate then TweenService:Create(knob, TweenInfo.new(0.22), { Position = UDim2.fromOffset(knobMax, 4) }):Play()
		else knob.Position = UDim2.fromOffset(knobMax, 4) end
	else
		track.BackgroundColor3 = C.green
		trackLabel.Text = "  COMECAR  >"
		trackLabel.Position = UDim2.fromOffset(48, 0)
		knobIcon.Text = ">"
		status.Text = "Desligado - deslize para ligar"
		status.TextColor3 = C.muted
		play(6026984220, 0.28)
		modeBtn.Visible = false
		selectBtn.Visible = false
		clearHeadTitle()
		stopKill()
		closePlayerList()
		closeInfoGui()
		disableEffects()
		selectedTargets = {}
		if animate then TweenService:Create(knob, TweenInfo.new(0.22), { Position = UDim2.fromOffset(4, 4) }):Play()
		else knob.Position = UDim2.fromOffset(4, 4) end
	end
end

do
	local dragging, startX, startKnobX = false, 0, 0
	local function beginDrag(input)
		dragging = true startX = input.Position.X startKnobX = knob.Position.X.Offset
	end
	local function endDrag()
		if not dragging then return end
		dragging = false
		local trackW = track.AbsoluteSize.X
		local knobMax = math.max(trackW - 42, 10)
		if knob.Position.X.Offset >= knobMax * 0.45 then setState(true, true) else setState(false, true) end
	end
	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginDrag(input) end
	end)
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginDrag(input) end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then endDrag() end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local trackW = track.AbsoluteSize.X
			local knobMax = math.max(trackW - 42, 10)
			local nx = math.clamp(startKnobX + (input.Position.X - startX), 4, knobMax)
			knob.Position = UDim2.fromOffset(nx, 4)
			track.BackgroundColor3 = C.green:Lerp(C.red, (nx - 4) / math.max(knobMax - 4, 1))
		end
	end)
end

setMode(1)
enableAntiAFK()
enableAntiVoid()

task.spawn(function()
	while gui.Parent do
		if running then updateInfo() end
		task.wait(0.25)
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if running then applyStats() updateHeadTitle() enableNoclip() createHitbox() end
end)

print("[FIXUS v10] ready")

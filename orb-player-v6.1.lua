--[[ Orb Player Only v6.1 | made by fickus
  Fluxo: carrega -> lanca -> voa ate torso -> WELD + CFrame todo frame DENTRO do HRP
  - sem voar no Y: velocidade vertical = do alvo; chase puxa Y pro torso
  - MAX_STUCK 100 orbes organizados dentro do torso
  - ciclo ~0.85s, so bolas pretas, AntiLag
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
if not player then
	warn("[OrbPlayer] no LocalPlayer")
	return
end

local COUNT = 400
local CHARGE_BATCH = 100
local CHARGE_YIELD = 0.03
local SIZE = Vector3.new(0.8, 0.8, 0.8)
local MAX_STUCK = 100
local STICK_TIME = 0.85
local CHASE_SPEED = 700
local ARRIVE_TIME = 0.5
local HARD_SNAP_INTERVAL = 0.0

local orbes = {}
local orbSet = {}
local orbWelds = {}
local stickConn = nil
local addedConn = nil
local sizeConn = nil
local sweepConn = nil
local loopAtivo = false
local wasRunning = false
local alvo = nil
local dragging = false
local dragStart = nil
local startPos = nil
local listDragging = false
local listDragStart = nil
local listStartPos = nil

local function applyAntiLag()
	local function lockQ()
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		pcall(function()
			settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04
		end)
		pcall(function()
			local ug = UserSettings():GetService("UserGameSettings")
			ug.SavedQualityLevel = Enum.SavedQualityLevel.QualityLevel1
		end)
	end
	lockQ()
	pcall(function()
		local ug = UserSettings():GetService("UserGameSettings")
		ug:GetPropertyChangedSignal("SavedQualityLevel"):Connect(lockQ)
	end)
	pcall(function()
		settings().Rendering:GetPropertyChangedSignal("QualityLevel"):Connect(lockQ)
	end)
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Brightness = 2
		pcall(function()
			Lighting.Technology = Enum.Technology.Compatibility
		end)
		if Lighting.Technology ~= Enum.Technology.Compatibility then
			pcall(function()
				Lighting.Technology = Enum.Technology.Voxel
			end)
		end
	end)
	pcall(function()
		for _, fx in ipairs(Lighting:GetChildren()) do
			if fx:IsA("PostEffect") or fx:IsA("BloomEffect") or fx:IsA("BlurEffect")
				or fx:IsA("SunRaysEffect") or fx:IsA("ColorCorrectionEffect")
				or fx:IsA("DepthOfFieldEffect") or fx:IsA("Atmosphere") then
				fx.Enabled = false
			end
		end
	end)
	pcall(function()
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			terrain.Decoration = false
			pcall(function()
				terrain.WaterWaveSize = 0
				terrain.WaterWaveSpeed = 0
				terrain.WaterReflectance = 0
				terrain.WaterTransparency = 1
			end)
		end
	end)
	local function stripFx(v)
		local p = v
		for _ = 1, 8 do
			if not p then break end
			if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then
				return
			end
			p = p.Parent
		end
		if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke")
			or v:IsA("Fire") or v:IsA("Sparkles") or v:IsA("Beam") then
			pcall(function()
				v.Enabled = false
			end)
		elseif v:IsA("BasePart") then
			pcall(function()
				v.CastShadow = false
			end)
		end
	end
	task.spawn(function()
		for _, v in ipairs(workspace:GetDescendants()) do stripFx(v) end
	end)
	workspace.DescendantAdded:Connect(function(v) task.defer(stripFx, v) end)
	pcall(function() if setfpscap then setfpscap(240) end end)
	pcall(function()
		if setfflag then
			setfflag("FFlagDebugSkyGray", "True")
			setfflag("FIntRenderShadowIntensity", "0")
			setfflag("FFlagDisablePostFx", "True")
			setfflag("FIntFRMMaxGrassDistance", "0")
			setfflag("FIntFRMMinGrassDistance", "0")
		end
	end)
end

applyAntiLag()

local function sound(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.4
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 2)
end

local function getTool()
	local function check(container)
		if not container then return nil end
		for _, v in ipairs(container:GetChildren()) do
			if v:IsA("Tool") and v:FindFirstChild("StartCharge") then return v end
		end
		return nil
	end
	return check(player.Character) or check(player.Backpack)
end

local function equipTool()
	local tool = getTool()
	if not tool then return nil end
	for _ = 1, 5 do
		if tool and tool.Parent == player.Backpack then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				pcall(function() hum:EquipTool(tool) end)
				task.wait(0.12)
			end
		end
		tool = getTool()
		if tool and tool.Parent ~= player.Backpack then return tool end
		task.wait(0.08)
	end
	return getTool()
end

local function waitReady(timeout)
	local t0 = os.clock()
	timeout = timeout or 10
	while os.clock() - t0 < timeout do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if char and hum and hum.Health > 0 and getTool() then return true end
		task.wait(0.15)
	end
	return false
end

local function getTorso(plr)
	if not plr then return nil end
	local char = plr.Character
	if not char then return nil end
	return char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("LowerTorso")
end

local function clearTrack()
	if addedConn then addedConn:Disconnect() addedConn = nil end
	if sizeConn then sizeConn:Disconnect() sizeConn = nil end
	if sweepConn then sweepConn:Disconnect() sweepConn = nil end
end

local function stopStick()
	if stickConn then stickConn:Disconnect() stickConn = nil end
end

local function clearWelds()
	for o, w in pairs(orbWelds) do
		pcall(function() if w and w.Parent then w:Destroy() end end)
	end
	orbWelds = {}
end

local function isCharacterPart(obj)
	if not obj then return false end
	local p = obj
	for _ = 1, 14 do
		if not p then break end
		if p:IsA("Model") then
			if p:FindFirstChildOfClass("Humanoid") then return true end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character == p then return true end
			end
		end
		p = p.Parent
	end
	return false
end

local function isOrbPart(obj)
	if not obj or not obj:IsA("BasePart") then return false end
	if isCharacterPart(obj) then return false end
	local par = obj.Parent
	if par and (par:IsA("Tool") or par:IsA("Accessory") or par:IsA("Hat") or par:IsA("Backpack")) then
		return false
	end
	if obj.Anchored then return false end
	if obj.Shape ~= Enum.PartType.Ball then return false end
	local c = obj.Color
	if c.R >= 0.3 or c.G >= 0.3 or c.B >= 0.3 then return false end
	return true
end

local function claimOrb(obj)
	if not obj or not obj.Parent then return end
	if isCharacterPart(obj) then return end
	if orbSet[obj] then
		pcall(function()
			obj.Size = SIZE
			obj.CanCollide = false
			obj.Massless = true
		end)
		return
	end
	if #orbes >= MAX_STUCK then return end
	orbSet[obj] = true
	table.insert(orbes, obj)
	pcall(function()
		obj.Size = SIZE
		obj.CanCollide = false
		obj.Massless = true
		obj.Anchored = false
		obj.AssemblyAngularVelocity = Vector3.zero
	end)
	pcall(function() obj:SetNetworkOwner(player) end)
	pcall(function()
		if sethiddenproperty then sethiddenproperty(obj, "NetworkIsSleeping", false) end
	end)
end

local function sweepAllOrbs()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if isOrbPart(obj) then claimOrb(obj) end
	end
	for i = #orbes, 1, -1 do
		local o = orbes[i]
		if not o or not o.Parent or isCharacterPart(o) then
			if o then
				local w = orbWelds[o]
				if w then pcall(function() w:Destroy() end) orbWelds[o] = nil end
				orbSet[o] = nil
			end
			table.remove(orbes, i)
		end
	end
end

local function startTrack()
	clearTrack()
	addedConn = workspace.DescendantAdded:Connect(function(obj)
		if isOrbPart(obj) then task.defer(claimOrb, obj) end
	end)
	sizeConn = RunService.Heartbeat:Connect(function()
		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if o and o.Parent and not isCharacterPart(o) then
				pcall(function()
					if o.Size ~= SIZE then o.Size = SIZE end
					o.CanCollide = false
					o.Massless = true
				end)
			else
				if o then
					local w = orbWelds[o]
					if w then pcall(function() w:Destroy() end) orbWelds[o] = nil end
					orbSet[o] = nil
				end
				table.remove(orbes, i)
			end
		end
	end)
	local lastSweep = 0
	sweepConn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastSweep < 0.5 then return end
		lastSweep = now
		sweepAllOrbs()
	end)
end

local function autoRelease(tool)
	if not tool then return end
	for _ = 1, 4 do
		pcall(function() tool:Activate() end)
		task.wait(0.04)
	end
	pcall(function() tool:Deactivate() end)
	task.wait(0.03)
	pcall(function() tool:Activate() end)
	pcall(function()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(500, 500)
		local x, y = vp.X / 2, vp.Y / 2
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
		task.wait(0.04)
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
	pcall(function()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(500, 500)
		local x, y = vp.X / 2, vp.Y / 2
		VirtualInputManager:SendTouchEvent(0, true, x, y, game)
		task.wait(0.04)
		VirtualInputManager:SendTouchEvent(0, false, x, y, game)
	end)
end

local function startStick(target)
	stopStick()
	stickConn = RunService.Heartbeat:Connect(function()
		if not loopAtivo then return end
		if not target or not target.Parent then return end
		local torso = getTorso(target)
		if not torso then return end

		local pos = torso.Position
		local tCFrame = torso.CFrame
		local tVel = Vector3.zero
		pcall(function()
			tVel = torso.AssemblyLinearVelocity
		end)
		local matchVel = tVel

		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if not o or not o.Parent or isCharacterPart(o) then
				if o then
					local w = orbWelds[o]
					if w then pcall(function() w:Destroy() end) orbWelds[o] = nil end
					orbSet[o] = nil
				end
				table.remove(orbes, i)
			end
		end
		while #orbes > MAX_STUCK do
			local o = table.remove(orbes, 1)
			if o then
				local w = orbWelds[o]
				if w then pcall(function() w:Destroy() end) orbWelds[o] = nil end
				orbSet[o] = nil
				pcall(function() o:Destroy() end)
			end
		end

		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if not (o and o.Parent) then
				if o then orbSet[o] = nil end
				table.remove(orbes, i)
			else
				pcall(function() o:SetNetworkOwner(player) end)
				pcall(function()
					o.Anchored = false
					o.CanCollide = false
					o.Massless = true
					if o.Size ~= SIZE then o.Size = SIZE end

					local op = o.Position
					local dist = (pos - op).Magnitude

					local slot = ((i - 1) % 8)
					local ox = ((slot % 3) - 1) * 0.08
					local oy = (math.floor(slot / 3) - 0.5) * 0.06
					local oz = ((i % 2) * 2 - 1) * 0.05
					local goalCF = tCFrame * CFrame.new(ox, oy, oz)
					local goal = goalCF.Position

					if dist <= 10 or (orbWelds[o] and orbWelds[o].Parent) then
						o.CFrame = goalCF
						o.AssemblyLinearVelocity = matchVel
						o.AssemblyAngularVelocity = Vector3.zero

						if not orbWelds[o] or not orbWelds[o].Parent then
							pcall(function()
								local oldW = o:FindFirstChild("OrbWeld")
								if oldW then oldW:Destroy() end
								local w = Instance.new("WeldConstraint")
								w.Name = "OrbWeld"
								w.Part0 = torso
								w.Part1 = o
								w.Parent = o
								orbWelds[o] = w
							end)
						end
					elseif dist > 20 then
						local need = dist / ARRIVE_TIME
						local speed = math.clamp(need, CHASE_SPEED, 4000)
						local lead = matchVel * math.clamp(dist / speed, 0, 0.2)
						local dir = (goal + lead) - op
						if dir.Magnitude > 0.01 then
							o.AssemblyLinearVelocity = dir.Unit * speed
						end
						if math.abs(op.Y - pos.Y) > 8 then
							o.CFrame = CFrame.new(op.X, op.Y + (pos.Y - op.Y) * 0.35, op.Z)
						end
					else
						o.CFrame = CFrame.new(op:Lerp(goal, 0.55))
						local delta = goal - o.Position
						if delta.Magnitude > 0.01 then
							o.AssemblyLinearVelocity = delta.Unit * math.min(CHASE_SPEED * 2.2, dist * 90) + matchVel
						else
							o.AssemblyLinearVelocity = matchVel
						end
						o.AssemblyAngularVelocity = Vector3.zero
					end
				end)
			end
		end
	end)
end

local old = player.PlayerGui:FindFirstChild("OrbPlayerOnly")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "OrbPlayerOnly"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 999
sg.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.new(0, 260, 0, 200)
frame.Position = UDim2.new(0.5, -130, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 12, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = sg

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(90, 40, 140)
stroke.Thickness = 1.5

local bar = Instance.new("Frame")
bar.Name = "TitleBar"
bar.Size = UDim2.new(1, 0, 0, 36)
bar.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
bar.BorderSizePixel = 0
bar.Parent = frame
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 14)
local barFix = Instance.new("Frame", bar)
barFix.Size = UDim2.new(1, 0, 0, 12)
barFix.Position = UDim2.new(0, 0, 1, -12)
barFix.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
barFix.BorderSizePixel = 0

local title = Instance.new("TextLabel", bar)
title.Size = UDim2.new(1, -44, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Orb Player v6.1"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left

local btnClose = Instance.new("TextButton", bar)
btnClose.Size = UDim2.new(0, 28, 0, 28)
btnClose.Position = UDim2.new(1, -32, 0.5, -14)
btnClose.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
btnClose.Text = "X"
btnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
btnClose.Font = Enum.Font.GothamBold
btnClose.TextSize = 13
Instance.new("UICorner", btnClose).CornerRadius = UDim.new(0, 7)

local status = Instance.new("TextLabel", frame)
status.Name = "Status"
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 0, 44)
status.BackgroundTransparency = 1
status.Text = "Select a player"
status.TextColor3 = Color3.fromRGB(160, 160, 175)
status.Font = Enum.Font.Gotham
status.TextSize = 13

local btnPick = Instance.new("TextButton", frame)
btnPick.Name = "BtnPick"
btnPick.Size = UDim2.new(0.9, 0, 0, 36)
btnPick.Position = UDim2.new(0.05, 0, 0, 72)
btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
btnPick.Text = "Choose Player"
btnPick.TextColor3 = Color3.fromRGB(255, 255, 255)
btnPick.Font = Enum.Font.GothamBold
btnPick.TextSize = 14
Instance.new("UICorner", btnPick).CornerRadius = UDim.new(0, 9)

local btnStart = Instance.new("TextButton", frame)
btnStart.Name = "BtnStart"
btnStart.Size = UDim2.new(0.9, 0, 0, 40)
btnStart.Position = UDim2.new(0.05, 0, 0, 118)
btnStart.BackgroundColor3 = Color3.fromRGB(143, 43, 238)
btnStart.Text = "Start"
btnStart.TextColor3 = Color3.fromRGB(255, 255, 255)
btnStart.Font = Enum.Font.GothamBold
btnStart.TextSize = 15
Instance.new("UICorner", btnStart).CornerRadius = UDim.new(0, 9)

local credit = Instance.new("TextLabel", frame)
credit.Size = UDim2.new(1, 0, 0, 16)
credit.Position = UDim2.new(0, 0, 1, -20)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus | v6.1 organized torso lock"
credit.TextColor3 = Color3.fromRGB(90, 90, 110)
credit.Font = Enum.Font.Gotham
credit.TextSize = 11

local listF = Instance.new("Frame", sg)
listF.Name = "PlayerList"
listF.Size = UDim2.new(0, 0, 0, 0)
listF.Position = UDim2.new(0.5, 0, 0.5, 0)
listF.AnchorPoint = Vector2.new(0.5, 0.5)
listF.BackgroundColor3 = Color3.fromRGB(28, 16, 40)
listF.BorderSizePixel = 0
listF.Visible = false
listF.Active = true
Instance.new("UICorner", listF).CornerRadius = UDim.new(0, 14)
local listStroke = Instance.new("UIStroke", listF)
listStroke.Color = Color3.fromRGB(110, 50, 170)
listStroke.Thickness = 1.5

local listBar = Instance.new("Frame", listF)
listBar.Name = "ListTitleBar"
listBar.Size = UDim2.new(1, 0, 0, 36)
listBar.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
listBar.BorderSizePixel = 0
Instance.new("UICorner", listBar).CornerRadius = UDim.new(0, 14)
local listBarFix = Instance.new("Frame", listBar)
listBarFix.Size = UDim2.new(1, 0, 0, 12)
listBarFix.Position = UDim2.new(0, 0, 1, -12)
listBarFix.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
listBarFix.BorderSizePixel = 0

local listTitle = Instance.new("TextLabel", listBar)
listTitle.Size = UDim2.new(1, -16, 1, 0)
listTitle.Position = UDim2.new(0, 8, 0, 0)
listTitle.BackgroundTransparency = 1
listTitle.Text = "Select Player  (drag)"
listTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
listTitle.Font = Enum.Font.GothamBold
listTitle.TextSize = 15
listTitle.TextXAlignment = Enum.TextXAlignment.Left

local scroll = Instance.new("ScrollingFrame", listF)
scroll.Size = UDim2.new(1, -16, 0, 220)
scroll.Position = UDim2.new(0, 8, 0, 44)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
local layout = Instance.new("UIListLayout", scroll)
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local btnConfirm = Instance.new("TextButton", listF)
btnConfirm.Size = UDim2.new(0.42, 0, 0, 32)
btnConfirm.Position = UDim2.new(0.05, 0, 1, -42)
btnConfirm.BackgroundColor3 = Color3.fromRGB(40, 180, 90)
btnConfirm.Text = "Confirm"
btnConfirm.TextColor3 = Color3.fromRGB(255, 255, 255)
btnConfirm.Font = Enum.Font.GothamBold
btnConfirm.TextSize = 13
Instance.new("UICorner", btnConfirm).CornerRadius = UDim.new(0, 8)

local btnCancel = Instance.new("TextButton", listF)
btnCancel.Size = UDim2.new(0.42, 0, 0, 32)
btnCancel.Position = UDim2.new(0.53, 0, 1, -42)
btnCancel.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
btnCancel.Text = "Cancel"
btnCancel.TextColor3 = Color3.fromRGB(255, 255, 255)
btnCancel.Font = Enum.Font.GothamBold
btnCancel.TextSize = 13
Instance.new("UICorner", btnCancel).CornerRadius = UDim.new(0, 8)

local tempPick = nil

local function rebuildList()
	for _, ch in ipairs(scroll:GetChildren()) do
		if ch:IsA("TextButton") then ch:Destroy() end
	end
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
	local n = 0
	for i, plr in ipairs(list) do
		if plr ~= player then
			n = n + 1
			local b = Instance.new("TextButton", scroll)
			b.Size = UDim2.new(1, -6, 0, 34)
			b.BackgroundColor3 = (tempPick == plr) and Color3.fromRGB(120, 50, 200) or Color3.fromRGB(55, 30, 80)
			b.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.LayoutOrder = i
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
			b.MouseButton1Click:Connect(function()
				tempPick = plr
				for _, x in ipairs(scroll:GetChildren()) do
					if x:IsA("TextButton") then x.BackgroundColor3 = Color3.fromRGB(55, 30, 80) end
				end
				b.BackgroundColor3 = Color3.fromRGB(120, 50, 200)
			end)
		end
	end
	scroll.CanvasSize = UDim2.new(0, 0, 0, n * 39)
end

local function openList()
	tempPick = alvo
	rebuildList()
	listF.Visible = true
	listF.Size = UDim2.new(0, 0, 0, 0)
	TweenService:Create(listF, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = UDim2.new(0, 260, 0, 320) }):Play()
	task.spawn(function()
		while listF.Visible do
			task.wait(1)
			if listF.Visible then rebuildList() end
		end
	end)
end

local function closeList()
	local t = TweenService:Create(listF, TweenInfo.new(0.15), { Size = UDim2.new(0, 0, 0, 0) })
	t:Play()
	t.Completed:Connect(function() listF.Visible = false end)
end

local function oneWave(target)
	local tool = equipTool()
	if not tool then
		status.Text = "Tool not found!"
		status.TextColor3 = Color3.fromRGB(255, 70, 70)
		return false
	end
	local sc = tool:FindFirstChild("StartCharge")
	if not sc then
		status.Text = "StartCharge missing"
		status.TextColor3 = Color3.fromRGB(255, 70, 70)
		return false
	end

	startTrack()
	startStick(target)
	sweepAllOrbs()

	status.Text = "Charging " .. tostring(COUNT) .. "..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)

	local i = 0
	while i < COUNT do
		if not loopAtivo then return false end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then
			status.Text = "Died - waiting respawn..."
			status.TextColor3 = Color3.fromRGB(255, 160, 50)
			if not waitReady(10) then
				status.Text = "Respawn timeout"
				status.TextColor3 = Color3.fromRGB(255, 70, 70)
				return false
			end
			tool = equipTool()
			if not tool then
				status.Text = "Tool not found after respawn"
				status.TextColor3 = Color3.fromRGB(255, 70, 70)
				return false
			end
			sc = tool:FindFirstChild("StartCharge")
			if not sc then
				status.Text = "StartCharge missing after respawn"
				status.TextColor3 = Color3.fromRGB(255, 70, 70)
				return false
			end
			status.Text = "Charging " .. tostring(i) .. "/" .. tostring(COUNT)
			status.TextColor3 = Color3.fromRGB(255, 200, 60)
		end
		pcall(function() sc:FireServer() end)
		i = i + 1
		if i % CHARGE_BATCH == 0 then
			status.Text = "Charging " .. tostring(i) .. "/" .. tostring(COUNT)
			task.wait(CHARGE_YIELD)
		end
	end

	if not loopAtivo then return false end

	if not player.Character or not player.Character:FindFirstChildOfClass("Humanoid") or player.Character:FindFirstChildOfClass("Humanoid").Health <= 0 then
		status.Text = "Died before release - waiting..."
		status.TextColor3 = Color3.fromRGB(255, 160, 50)
		if not waitReady(10) then return false end
		tool = equipTool()
		if not tool then return false end
	else
		tool = equipTool() or tool
	end

	status.Text = "Releasing..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)
	task.wait(0.08)
	autoRelease(tool)
	task.wait(0.2)
	sweepAllOrbs()
	task.wait(0.1)
	sweepAllOrbs()
	if not loopAtivo then return false end

	status.Text = "Locked on " .. (target.DisplayName or target.Name)
	status.TextColor3 = Color3.fromRGB(200, 120, 255)
	startStick(target)

	local hold = 0
	while loopAtivo and hold < STICK_TIME do
		task.wait(0.1)
		hold = hold + 0.1
	end
	return true
end

local function stopLoop()
	loopAtivo = false
	wasRunning = false
	stopStick()
	clearTrack()
	clearWelds()
	orbes = {}
	orbSet = {}
	status.Text = "Stopped by user"
	status.TextColor3 = Color3.fromRGB(255, 160, 50)
	btnStart.Text = "Start"
	btnPick.Text = "Choose Player"
	btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
end

local function startLoop()
	if not alvo or not alvo.Parent then
		status.Text = "Select a player first"
		status.TextColor3 = Color3.fromRGB(255, 160, 50)
		return
	end
	if loopAtivo then return end
	loopAtivo = true
	wasRunning = true
	btnStart.Text = "Running..."
	btnPick.Text = "Stop"
	btnPick.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
	startTrack()
	startStick(alvo)
	task.spawn(function()
		while loopAtivo do
			if not alvo or not alvo.Parent then
				status.Text = "Target left"
				status.TextColor3 = Color3.fromRGB(255, 70, 70)
				break
			end
			if not oneWave(alvo) or not loopAtivo then break end
			status.Text = "Next wave..."
			status.TextColor3 = Color3.fromRGB(160, 160, 175)
			task.wait(0.05)
		end
		loopAtivo = false
		stopStick()
		clearTrack()
		btnStart.Text = "Start"
		btnPick.Text = "Choose Player"
		btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
		if not string.find(tostring(status.Text), "Target left") and not string.find(tostring(status.Text), "Stopped") then
			status.Text = "Stopped"
			status.TextColor3 = Color3.fromRGB(255, 160, 50)
		end
	end)
end

player.CharacterAdded:Connect(function(char)
	task.spawn(function()
		if not wasRunning and not loopAtivo then return end
		task.wait(0.4)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		local t0 = os.clock()
		while os.clock() - t0 < 6 do
			if getTool() then break end
			task.wait(0.2)
		end
		if wasRunning or loopAtivo then
			status.Text = "Respawned - re-equip orb..."
			status.TextColor3 = Color3.fromRGB(200, 140, 255)
			local tool = equipTool()
			if tool then
				status.Text = "Orb equipped - continuing"
				status.TextColor3 = Color3.fromRGB(120, 220, 140)
			else
				status.Text = "Waiting for orb tool..."
				status.TextColor3 = Color3.fromRGB(255, 160, 50)
			end
			if wasRunning and not loopAtivo then
				task.wait(0.3)
				startLoop()
			end
		end
	end)
end)

btnPick.MouseButton1Click:Connect(function()
	sound(6895079853, 0.35)
	if loopAtivo then stopLoop() else openList() end
end)

btnStart.MouseButton1Click:Connect(function()
	sound(6895079853, 0.35)
	if loopAtivo then return end
	startLoop()
end)

btnConfirm.MouseButton1Click:Connect(function()
	if not tempPick then return end
	alvo = tempPick
	closeList()
	status.Text = "Target: " .. (alvo.DisplayName or alvo.Name)
	status.TextColor3 = Color3.fromRGB(200, 140, 255)
	sound(6026984224, 0.4)
end)

btnCancel.MouseButton1Click:Connect(function()
	sound(6895079853, 0.3)
	closeList()
end)

btnClose.MouseButton1Click:Connect(function()
	stopLoop()
	sg:Destroy()
end)

bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
	end
end)
bar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
listBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		listDragging = true
		listDragStart = input.Position
		listStartPos = listF.Position
	end
end)
listBar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		listDragging = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
	if listDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - listDragStart
		listF.Position = UDim2.new(listStartPos.X.Scale, listStartPos.X.Offset + d.X, listStartPos.Y.Scale, listStartPos.Y.Offset + d.Y)
	end
end)

print("[Orb Player Only v6.1] loaded | organized torso lock | made by fickus")

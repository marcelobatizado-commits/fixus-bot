--[[ Orb Player Only v5.1 | made by fickus
  - based on v5
  - 1000 orbs, max charge speed
  - chase works at extreme distance / void (Y very low/high)
  - NO mouse click (mobile safe) — only tool:Activate
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then
	warn("[OrbPlayer] no LocalPlayer")
	return
end

local COUNT = 1000
local DELAY = 0
local SIZE = Vector3.new(0.85, 0.85, 0.85)
local STICK_TIME = 3.0
local CHASE_SPEED = 520

local orbes = {}
local stickConn = nil
local addedConn = nil
local sizeConn = nil
local loopAtivo = false
local alvo = nil
local dragging = false
local dragStart = nil
local startPos = nil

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
			if v:IsA("Tool") and v:FindFirstChild("StartCharge") then
				return v
			end
		end
		return nil
	end
	return check(player.Character) or check(player.Backpack)
end

local function equipTool()
	local tool = getTool()
	if not tool then return nil end
	for _ = 1, 3 do
		if tool and tool.Parent == player.Backpack then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				pcall(function()
					hum:EquipTool(tool)
				end)
				task.wait(0.2)
			end
		end
		tool = getTool()
		if tool and tool.Parent ~= player.Backpack then
			return tool
		end
	end
	return getTool()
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
	if addedConn then
		addedConn:Disconnect()
		addedConn = nil
	end
	if sizeConn then
		sizeConn:Disconnect()
		sizeConn = nil
	end
end

local function stopStick()
	if stickConn then
		stickConn:Disconnect()
		stickConn = nil
	end
end

local function claimOrb(obj)
	pcall(function()
		obj.Size = SIZE
		obj.CanCollide = true
		obj.Massless = true
		obj.Anchored = false
	end)
	pcall(function()
		obj:SetNetworkOwner(player)
	end)
	table.insert(orbes, obj)
end

local function startTrack()
	clearTrack()
	orbes = {}
	addedConn = workspace.DescendantAdded:Connect(function(obj)
		if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
			local c = obj.Color
			if c.R < 0.25 and c.G < 0.25 and c.B < 0.25 then
				claimOrb(obj)
			end
		end
	end)
	task.spawn(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
				local c = obj.Color
				if c.R < 0.25 and c.G < 0.25 and c.B < 0.25 then
					local already = false
					for _, e in ipairs(orbes) do
						if e == obj then already = true break end
					end
					if not already then claimOrb(obj) end
				end
			end
		end
	end)
	sizeConn = RunService.Heartbeat:Connect(function()
		for _, o in ipairs(orbes) do
			if o and o.Parent then
				if o.Size ~= SIZE then
					pcall(function()
						o.Size = SIZE
					end)
				end
			end
		end
	end)
end

local function autoRelease(tool)
	if not tool then return end
	for _ = 1, 4 do
		pcall(function()
			tool:Activate()
		end)
		task.wait(0.04)
	end
	pcall(function()
		tool:Deactivate()
	end)
	task.wait(0.03)
	pcall(function()
		tool:Activate()
	end)
end

local function startStick(target)
	stopStick()
	stickConn = RunService.Heartbeat:Connect(function(dt)
		if not target or not target.Parent then
			return
		end
		local torso = getTorso(target)
		if not torso then
			return
		end
		local pos = torso.Position
		local tVel = Vector3.zero
		pcall(function()
			tVel = torso.AssemblyLinearVelocity
		end)
		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if o and o.Parent then
				pcall(function()
					o:SetNetworkOwner(player)
				end)
				pcall(function()
					o.Anchored = false
					o.CanCollide = true
					o.Massless = true
					local op = o.Position
					local delta = pos - op
					local dist = delta.Magnitude
					local ox = (math.random() - 0.5) * 0.6
					local oy = (math.random() - 0.5) * 0.5
					local oz = (math.random() - 0.5) * 0.6
					local goal = pos + Vector3.new(ox, oy, oz)
					-- void / extreme distance: hard CFrame snap so orbs never drop out
					if dist > 40 then
						o.CFrame = CFrame.new(goal)
						o.AssemblyLinearVelocity = tVel
						o.AssemblyAngularVelocity = Vector3.zero
					elseif dist > 8 then
						local lead = tVel * math.clamp(dist / CHASE_SPEED, 0, 0.35)
						local dir = (goal + lead - op)
						if dir.Magnitude > 0.01 then
							o.AssemblyLinearVelocity = dir.Unit * CHASE_SPEED + tVel
						end
						o.CFrame = CFrame.new(op:Lerp(goal, 0.25))
					elseif dist > 1.5 then
						o.AssemblyLinearVelocity = delta.Unit * (CHASE_SPEED * 1.2) + tVel
						o.CFrame = CFrame.new(op:Lerp(goal, 0.45))
					else
						o.CFrame = CFrame.new(goal)
						o.AssemblyLinearVelocity = tVel
						o.AssemblyAngularVelocity = Vector3.zero
					end
				end)
			else
				table.remove(orbes, i)
			end
		end
	end)
end

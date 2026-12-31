-- Blox Fruits - Complete Hub
-- Designed for Real Executor (live-reload safe with STATE cleanup)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF_ = Remotes:WaitForChild("CommF_")
local CommE = Remotes:FindFirstChild("CommE")
local Net = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Net"))
local Global = require(ReplicatedStorage:WaitForChild("Global"))
local Flags = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Flags"))
local Quests = require(ReplicatedStorage:WaitForChild("Quests"))
local GuideModule = require(ReplicatedStorage:WaitForChild("GuideModule"))

local RegisterAttack = Net:RemoteEvent("RegisterAttack")
local RegisterHit = Net:RemoteEvent("RegisterHit")

-- Cleanup helpers
local function addCleanup(fn)
	if STATE and STATE.onCleanup then
		STATE.onCleanup(fn)
	end
end

local function connect(signal, fn)
	if STATE and STATE.connect then
		return STATE.connect(signal, fn)
	else
		return signal:Connect(fn)
	end
end

local function isAlive()
	if STATE and STATE.alive then
		return STATE.alive()
	end
	return true
end

-- Load WindUI
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

-- Custom Theme (Obsidian Neon)
pcall(function()
	WindUI:AddTheme({
		Name = "ObsidianHub",
		Accent = Color3.fromHex("#7C8CFF"),
		Dialog = Color3.fromHex("#0F111A"),
		Outline = Color3.fromHex("#3B4268"),
		Text = Color3.fromHex("#F2F4FF"),
		Placeholder = Color3.fromHex("#8B92B8"),
		Background = Color3.fromHex("#0B0D14"),
		Button = Color3.fromHex("#1E2235"),
		Icon = Color3.fromHex("#9AA6FF"),
	})
end)

local Window = WindUI:CreateWindow({
	Title = "Blox Fruits Hub",
	Author = "Perfect Edition",
	Icon = "rbxassetid://71748758025315",
	Folder = "BloxFruitsHub",
	Size = UDim2.fromOffset(660, 520),
	MinSize = Vector2.new(540, 380),
	MaxSize = Vector2.new(900, 660),
	Theme = "ObsidianHub",
	Transparent = true,
	NewElements = true,
	Background = "rbxassetid://124047180756348",
	BackgroundImageTransparency = 0.35,
	Resizable = true,
	ScrollBarEnabled = false,
})

pcall(function()
	Window:SetBackgroundImage("rbxassetid://124047180756348")
	Window:SetBackgroundImageTransparency(0.35)
end)

local function styleScrollFrame(d)
	if d:IsA("ScrollingFrame") then
		d.ScrollBarThickness = 8
		d.ScrollBarImageTransparency = 0
		d.ScrollBarImageColor3 = Color3.fromHex("#7C8CFF")
		d.ScrollingEnabled = true
		d.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	end
end

local function applyScrollbars()
	local roots = {}
	if gethui then pcall(function() table.insert(roots, gethui()) end) end
	table.insert(roots, game:GetService("CoreGui"))
	for _, root in ipairs(roots) do
		local w = root:FindFirstChild(".WindUI") or root:FindFirstChild("WindUI")
		if w then
			for _, d in ipairs(w:GetDescendants()) do
				styleScrollFrame(d)
			end
			connect(w.DescendantAdded, styleScrollFrame)
			break
		end
	end
end

task.delay(0.4, applyScrollbars)
pcall(function()
	Window:OnOpen(function()
		task.defer(applyScrollbars)
	end)
end)

pcall(function()
	Window:SetToggleKey(Enum.KeyCode.RightShift)
end)

addCleanup(function()
	pcall(function() Window:Destroy() end)
end)

-- Config
local Config = {
	-- Farm
	AutoFarmLevel = false,
	AutoFarmNearest = false,
	AutoFarmBoss = false,
	SelectedBoss = "Any Spawned Boss",
	AutoFarmChest = false,
	AutoGrabFruit = false,
	FastAttack = true,
	BringMobs = true,
	WeaponType = "Melee",
	TweenSpeed = 175,
	FarmHeight = 14,

	-- Stats & Shop
	AutoStats = false,
	StatTarget = "Melee",
	AutoBuso = true,
	AutoKen = false,
	AutoStoreFruit = false,
	AutoRandomFruit = false,

	-- PvP
	PlayerKillAura = false,
	Aimbot = false,
	AimbotFOV = 180,

	-- Third Sea & Sea Events
	AutoSeaEvent = false,
	AutoSeaBeast = false,
	AutoLeviathan = false,
	AutoSailDanger = false,
	TargetDangerLevel = 6,
	BoatSpeed = 220,
	BoatFly = true,
	SelectedBoatLabel = "",
	AutoBlueEmber = false,
	AutoDragonEgg = false,
	AutoMirageGear = false,

	-- Race V4 & Draco
	AutoRaceV4 = false,
	AutoCompleteTrial = false,
	AutoDracoQuest = false,
	AutoDragonHunter = false,

	-- Third Sea & Raids
	AutoEliteHunter = false,
	AutoCakePrince = false,
	AutoBoneFarm = false,
	AutoRaid = false,
	SelectedRaid = "Flame",
	AutoKen = false,

	-- ESP
	PlayerESP = true,
	FruitESP = true,
	ChestESP = false,
	IslandESP = false,
	EnemyESP = false,
	SeaEventESP = true,
	Tracers = false,
	Fullbright = false,

	-- Movement
	WalkSpeedEnabled = false,
	WalkSpeed = 50,
	JumpPowerEnabled = false,
	JumpPower = 80,
	Noclip = false,
	Fly = false,
	FlySpeed = 80,
	WaterWalk = false,
	FreeMouse = false,
}

-- Helpers
local function getChar()
	local char = LocalPlayer.Character
	if not char then return nil end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local activeTween = nil
local tweenTarget = nil

local function setAntiGravity(enabled)
	local _, hrp, hum = getChar()
	if not hrp then return end
	local bv = hrp:FindFirstChild("_BFNoGrav")
	if enabled then
		if not bv then
			bv = Instance.new("BodyVelocity")
			bv.Name = "_BFNoGrav"
			bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
			bv.Velocity = Vector3.zero
			bv.Parent = hrp
		end
		if hum then hum.PlatformStand = true end
	else
		if bv then bv:Destroy() end
		if hum and not Config.Fly then hum.PlatformStand = false end
	end
end

local function stopTween()
	if activeTween then
		pcall(function() activeTween:Cancel() end)
		activeTween = nil
	end
	tweenTarget = nil
	setAntiGravity(false)
end

addCleanup(stopTween)

local function tweenTo(targetCF)
	local _, hrp = getChar()
	if not hrp then return end
	local curPos = hrp.Position
	local destPos = targetCF.Position
	local dist = (destPos - curPos).Magnitude
	if dist < 10 then
		hrp.CFrame = targetCF
		hrp.AssemblyLinearVelocity = Vector3.zero
		return
	end

	-- Safe Sky-Tween: never dip through the ocean on long horizontal trips
	local horizDist = Vector3.new(destPos.X - curPos.X, 0, destPos.Z - curPos.Z).Magnitude
	local waypointCF = targetCF
	if destPos.Y > -500 and horizDist > 220 then
		local safeY = math.max(destPos.Y, 260)
		if curPos.Y < safeY - 30 then
			waypointCF = CFrame.new(curPos.X, safeY, curPos.Z)
		else
			waypointCF = CFrame.new(destPos.X, safeY, destPos.Z)
		end
	end

	-- Do not restart tween if we are already tweening close to the same waypoint
	if activeTween and activeTween.PlaybackState == Enum.PlaybackState.Playing and tweenTarget then
		if (tweenTarget.Position - waypointCF.Position).Magnitude < 20 then
			return activeTween
		end
	end
	if activeTween then
		pcall(function() activeTween:Cancel() end)
		activeTween = nil
	end
	setAntiGravity(true)
	tweenTarget = waypointCF
	local wpDist = (waypointCF.Position - curPos).Magnitude
	local duration = math.clamp(wpDist / Config.TweenSpeed, 0.08, 45)
	local tw = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = waypointCF })
	activeTween = tw
	tw.Completed:Connect(function()
		if activeTween == tw then
			activeTween = nil
			tweenTarget = nil
		end
	end)
	tw:Play()
	return tw
end

local function equipWeapon()
	local char, _, hum = getChar()
	if not char or not hum then return end
	local current = char:FindFirstChildOfClass("Tool")
	if current and (current.ToolTip == Config.WeaponType or current:GetAttribute("WeaponType") == Config.WeaponType) then
		return current
	end
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if not bp then return end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == Config.WeaponType or t:GetAttribute("WeaponType") == Config.WeaponType) then
			hum:EquipTool(t)
			return t
		end
	end
	-- Fallback: any Melee or Sword
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") and (t.ToolTip == "Melee" or t.ToolTip == "Sword") then
			hum:EquipTool(t)
			return t
		end
	end
	return current
end

local function enableBuso()
	if not Config.AutoBuso then return end
	local char = LocalPlayer.Character
	if char and not char:FindFirstChild("HasBuso") then
		pcall(function() CommF_:InvokeServer("Buso") end)
	end
end

local function doFastAttack(includePlayers)
	local char, hrp, hum = getChar()
	if not char or not hrp or not hum or hum.Health <= 0 then return end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then return end

	local targets = {}
	local firstPart = nil

	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		for _, mob in ipairs(enemies:GetChildren()) do
			local mHum = mob:FindFirstChildOfClass("Humanoid")
			local mHrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("UpperTorso")
			if mHum and mHum.Health > 0 and mHrp and (mHrp.Position - hrp.Position).Magnitude <= 65 then
				if not firstPart then firstPart = mHrp end
				table.insert(targets, { mob, mHrp })
			end
		end
	end

	if includePlayers then
		local chars = workspace:FindFirstChild("Characters")
		if chars then
			for _, c in ipairs(chars:GetChildren()) do
				if c ~= char then
					local pHum = c:FindFirstChildOfClass("Humanoid")
					local pHrp = c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("UpperTorso")
					if pHum and pHum.Health > 0 and pHrp and (pHrp.Position - hrp.Position).Magnitude <= 65 then
						if not firstPart then firstPart = pHrp end
						table.insert(targets, { c, pHrp })
					end
				end
			end
		end
	end

	if firstPart and #targets > 0 then
		pcall(function()
			RegisterAttack:FireServer(0)
			if Global and Global.SendHitsToServer then
				Global.SendHitsToServer(firstPart, targets)
			else
				RegisterHit:FireServer(firstPart, targets)
			end
		end)
	end
end

-- Dynamic Quest Resolver (works for Sea 1, 2, 3; skips underwater SubmergedQuest while above sea)
local function getBestQuest()
	local data = LocalPlayer:FindFirstChild("Data")
	local myLvl = data and data:FindFirstChild("Level") and data.Level.Value or 1
	local npcList = GuideModule and GuideModule.Data and GuideModule.Data.NPCList
	if not npcList then return nil end

	local _, hrp = getChar()
	local inSubmerged = hrp ~= nil and hrp.Position.Y < -500

	local best = nil
	local bestReq = -1

	for questKey, stages in pairs(Quests) do
		for idx, q in ipairs(stages) do
			local req = q.LevelReq or 0
			if req >= 0 and req <= myLvl and req >= bestReq then
				local taskCount = 0
				if q.Task then
					for _, c in pairs(q.Task) do taskCount = c break end
				end
				if taskCount > 1 then
					for _, npc in pairs(npcList) do
						local npcPos = npc.Position
						local isUnderwater = npcPos and npcPos.Y < -500
						if npc.Levels and table.find(npc.Levels, req) and (inSubmerged or not isUnderwater) then
							bestReq = req
							best = {
								questKey = questKey,
								idx = idx,
								enemyName = q.Name,
								levelReq = req,
								npcName = npc.NPCName,
								npcPos = npcPos,
							}
						end
					end
				end
			end
		end
	end
	return best
end

local function isQuestActive()
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pgui then return false end
	-- Modern HUDRoot QuestWindow (works in any language)
	local hudRoot = pgui:FindFirstChild("HUDRoot")
	if hudRoot then
		local qw = hudRoot:FindFirstChild("QuestWindow", true)
		if qw and qw:IsA("GuiObject") then
			return qw.Visible
		end
	end
	-- Legacy fallback
	local main = pgui:FindFirstChild("Main")
	local quest = main and main:FindFirstChild("Quest")
	return quest ~= nil and quest.Visible == true
end

local function findEnemy(nameFilter)
	local _, hrp = getChar()
	if not hrp then return nil end
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then return nil end

	local best, bestDist = nil, math.huge
	for _, mob in ipairs(enemies:GetChildren()) do
		if not nameFilter or mob.Name == nameFilter or mob.Name:find(nameFilter, 1, true) then
			local mHum = mob:FindFirstChildOfClass("Humanoid")
			local mHrp = mob:FindFirstChild("HumanoidRootPart")
			if mHum and mHum.Health > 0 and mHrp then
				local d = (mHrp.Position - hrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					best = mob
				end
			end
		end
	end
	return best
end

local function findEnemySpawn(enemyName)
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local spawns = wo and wo:FindFirstChild("EnemySpawns")
	if not spawns then return nil end
	for _, sp in ipairs(spawns:GetChildren()) do
		if sp.Name:find(enemyName, 1, true) then
			return sp:IsA("BasePart") and sp.CFrame or sp:GetPivot()
		end
	end
	return nil
end

local function bringMatchingMobs(anchorPos, nameFilter)
	if not Config.BringMobs then return end
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then return end
	for _, mob in ipairs(enemies:GetChildren()) do
		if not nameFilter or mob.Name == nameFilter or mob.Name:find(nameFilter, 1, true) then
			local mHum = mob:FindFirstChildOfClass("Humanoid")
			local mHrp = mob:FindFirstChild("HumanoidRootPart")
			if mHum and mHum.Health > 0 and mHrp and (mHrp.Position - anchorPos).Magnitude <= 250 then
				mHrp.CFrame = CFrame.new(anchorPos)
				mHrp.CanCollide = false
				mHum.WalkSpeed = 0
				mHum.JumpPower = 0
				pcall(function()
					if sethiddenproperty then
						sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
					end
				end)
			end
		end
	end
end

-- ==========================================
-- TABS
-- ==========================================
local TabFarm = Window:Tab({ Title = "Auto Farm", Icon = "sword" })
local TabSea = Window:Tab({ Title = "Sea & Leviathan", Icon = "anchor" })
local TabRace = Window:Tab({ Title = "Race V4 & Draco", Icon = "flame" })
local TabSea3 = Window:Tab({ Title = "Third Sea & Raids", Icon = "crown" })
local TabStats = Window:Tab({ Title = "Stats & Shop", Icon = "shopping-bag" })
local TabPvP = Window:Tab({ Title = "Combat / PvP", Icon = "crosshair" })
local TabESP = Window:Tab({ Title = "ESP & Visuals", Icon = "eye" })
local TabTP = Window:Tab({ Title = "Teleports", Icon = "map-pin" })
local TabMove = Window:Tab({ Title = "Movement", Icon = "wind" })

-- ==========================================
-- TAB 1: AUTO FARM
-- ==========================================
TabFarm:Toggle({
	Title = "Auto Farm Level",
	Desc = "Auto accepts best mob quest, brings mobs, and fast-attacks",
	Icon = "sparkles",
	Value = Config.AutoFarmLevel,
	Callback = function(v)
		Config.AutoFarmLevel = v
		if v then
			Config.AutoFarmNearest = false
			Config.AutoFarmBoss = false
		else
			stopTween()
		end
	end,
})

local function getBossList()
	local list = { "Any Spawned Boss" }
	local seen = {}
	for _, container in ipairs({ workspace:FindFirstChild("Enemies"), ReplicatedStorage }) do
		if container then
			for _, m in ipairs(container:GetChildren()) do
				if m:IsA("Model") and not seen[m.Name] then
					local hum = m:FindFirstChildOfClass("Humanoid")
					if hum and (hum.MaxHealth >= 5000 or m.Name:find("Boss") or m.Name:find("Admiral") or m.Name:find("King") or m.Name:find("Captain") or m.Name:find("Queen") or m.Name:find("Elephant") or m.Name:find("Longma") or m.Name:find("Saber") or m.Name:find("Yeti") or m.Name:find("Bobby") or m.Name:find("Warden") or m.Name:find("Swan") or m.Name:find("Lord") or m.Name:find("Wysper") or m.Name:find("Cyborg") or m.Name:find("Saw")) then
						seen[m.Name] = true
						table.insert(list, m.Name)
					end
				end
			end
		end
	end
	return list
end

local function findSpawnedBoss()
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then return nil end
	local _, hrp = getChar()
	if not hrp then return nil end

	local best, bestDist = nil, math.huge
	for _, mob in ipairs(enemies:GetChildren()) do
		local hum = mob:FindFirstChildOfClass("Humanoid")
		local mHrp = mob:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and mHrp then
			local isMatch = false
			if Config.SelectedBoss ~= "Any Spawned Boss" and Config.SelectedBoss ~= "" then
				isMatch = (mob.Name == Config.SelectedBoss or mob.Name:find(Config.SelectedBoss, 1, true) ~= nil)
			else
				isMatch = hum.MaxHealth >= 5000 or mob.Name:find("Boss") or mob.Name:find("Admiral") or mob.Name:find("King") or mob.Name:find("Captain") or mob.Name:find("Queen") or mob.Name:find("Elephant") or mob.Name:find("Longma") or mob.Name:find("Saber") or mob.Name:find("Yeti") or mob.Name:find("Bobby") or mob.Name:find("Warden") or mob.Name:find("Swan") or mob.Name:find("Lord") or mob.Name:find("Wysper") or mob.Name:find("Cyborg") or mob.Name:find("Saw")
			end
			if isMatch then
				local d = (mHrp.Position - hrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					best = mob
				end
			end
		end
	end
	return best
end

TabFarm:Toggle({
	Title = "Auto Farm Nearest Mobs",
	Desc = "Farms closest fast-spawning enemies without quests",
	Icon = "zap",
	Value = Config.AutoFarmNearest,
	Callback = function(v)
		Config.AutoFarmNearest = v
		if v then
			Config.AutoFarmLevel = false
			Config.AutoFarmBoss = false
		else
			stopTween()
		end
	end,
})

TabFarm:Toggle({
	Title = "Auto Farm Boss (Fallback to Mobs)",
	Desc = "Hunts Boss if spawned; otherwise farms nearest fast-spawning mobs",
	Icon = "skull",
	Value = Config.AutoFarmBoss,
	Callback = function(v)
		Config.AutoFarmBoss = v
		if v then
			Config.AutoFarmLevel = false
			Config.AutoFarmNearest = false
		else
			stopTween()
		end
	end,
})

TabFarm:Dropdown({
	Title = "Boss Target",
	Values = getBossList(),
	Value = Config.SelectedBoss,
	Callback = function(v)
		Config.SelectedBoss = v
	end,
})

TabFarm:Dropdown({
	Title = "Weapon Type",
	Values = { "Melee", "Sword", "Blox Fruit", "Gun" },
	Value = Config.WeaponType,
	Callback = function(v)
		Config.WeaponType = (v == "Blox Fruit") and "Demon Fruit" or v
	end,
})

TabFarm:Toggle({
	Title = "Fast Attack (Kill Aura)",
	Desc = "Uses native RegisterAttack + SendHitsToServer",
	Icon = "sword",
	Value = Config.FastAttack,
	Callback = function(v)
		Config.FastAttack = v
	end,
})

TabFarm:Toggle({
	Title = "Bring Mobs",
	Desc = "Groups nearby quest mobs together",
	Icon = "magnet",
	Value = Config.BringMobs,
	Callback = function(v)
		Config.BringMobs = v
	end,
})

TabFarm:Slider({
	Title = "Tween Speed (Safe: 180-220)",
	Value = { Min = 100, Max = 300, Default = Config.TweenSpeed },
	Step = 10,
	Callback = function(v)
		Config.TweenSpeed = v
	end,
})

TabFarm:Toggle({
	Title = "Auto Farm Chests",
	Desc = "Teleports/tweens to chests across the map",
	Icon = "archive",
	Value = Config.AutoFarmChest,
	Callback = function(v)
		Config.AutoFarmChest = v
		if not v then stopTween() end
	end,
})

TabFarm:Toggle({
	Title = "Auto Grab Dropped Fruits",
	Desc = "Automatically collects spawned Devil Fruits in workspace",
	Icon = "apple",
	Value = Config.AutoGrabFruit,
	Callback = function(v)
		Config.AutoGrabFruit = v
	end,
})

-- ==========================================
-- TAB: SEA EVENTS & LEVIATHAN
-- ==========================================
-- Boat Scanner & Driver (defined before any caller!)
local ServerSeatUtil = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("ServerSeatUtil"))
local VirtualInputManager = game:GetService("VirtualInputManager")

local function getBoatSeat(boat)
	if not boat then return nil end
	local vs = boat:FindFirstChild("VehicleSeat", true)
	if vs and vs:IsA("BasePart") then return vs end
	for _, d in ipairs(boat:GetDescendants()) do
		if d:IsA("BasePart") and ServerSeatUtil.isSeatPart(d) then
			return d
		end
	end
	return boat.PrimaryPart
end

local function isSeatedInBoat(seat)
	if not seat then return false end
	if ServerSeatUtil.getOccupantUserId(seat) == LocalPlayer.UserId then
		return true
	end
	local _, _, hum = getChar()
	return hum and hum.SeatPart == seat or false
end

local isHoldingW = false
local function setHoldW(hold)
	if isHoldingW == hold then return end
	isHoldingW = hold
	pcall(function()
		VirtualInputManager:SendKeyEvent(hold, Enum.KeyCode.W, false, game)
	end)
end

addCleanup(function()
	setHoldW(false)
end)

local boatMap = {}
local function getBoatOwnerName(boat)
	local attr = boat:GetAttribute("Owner") or boat:GetAttribute("OwnerName")
	if attr and tostring(attr) ~= "" then return tostring(attr) end
	local ownerVal = boat:FindFirstChild("Owner")
	if ownerVal then
		if ownerVal:IsA("StringValue") and ownerVal.Value ~= "" then
			return ownerVal.Value
		elseif ownerVal:IsA("ObjectValue") and ownerVal.Value then
			return ownerVal.Value.Name
		end
	end
	local seat = getBoatSeat(boat)
	if seat then
		local occ = ServerSeatUtil.getOccupantUserId(seat)
		if occ then
			local plr = Players:GetPlayerByUserId(occ)
			if plr then return plr.Name end
		end
		if seat:IsA("VehicleSeat") and seat.Occupant and seat.Occupant.Parent then
			return seat.Occupant.Parent.Name
		end
	end
	return "Unknown"
end

local function isEnemyShip(boat)
	local n = boat.Name
	return n:find("PirateBrigade") ~= nil
		or n:find("PirateGrandBrigade") ~= nil
		or n:find("MarineBrigade") ~= nil
		or n:find("MarineGrandBrigade") ~= nil
		or n:find("GhostShip") ~= nil
		or n:find("HauntedShip") ~= nil
end

local function scanBoats()
	table.clear(boatMap)
	local labels = {}
	local bf = workspace:FindFirstChild("Boats")
	if bf then
		for idx, b in ipairs(bf:GetChildren()) do
			if b:IsA("Model") and not isEnemyShip(b) then
				local owner = getBoatOwnerName(b)
				local label = string.format("%s [%s] #%d", b.Name, owner, idx)
				boatMap[label] = b
				table.insert(labels, label)
			end
		end
	end
	if #labels == 0 then
		table.insert(labels, "No Boats Found")
	end
	return labels
end

local function getTargetBoat()
	if Config.SelectedBoatLabel ~= "" and boatMap[Config.SelectedBoatLabel] and boatMap[Config.SelectedBoatLabel].Parent then
		if not isEnemyShip(boatMap[Config.SelectedBoatLabel]) then
			return boatMap[Config.SelectedBoatLabel]
		end
	end
	local bf = workspace:FindFirstChild("Boats")
	if not bf then return nil end
	for _, b in ipairs(bf:GetChildren()) do
		if b:IsA("Model") and not isEnemyShip(b) and getBoatOwnerName(b) == LocalPlayer.Name then
			return b
		end
	end
	for _, b in ipairs(bf:GetChildren()) do
		if b:IsA("Model") and not isEnemyShip(b) then
			return b
		end
	end
	return nil
end

local function boardBoat(boat)
	local seat = getBoatSeat(boat)
	if not seat then return false end
	local _, hrp, hum = getChar()
	if not hrp or not hum then return false end
	if isSeatedInBoat(seat) then return true end
	if (seat.Position - hrp.Position).Magnitude > 14 then
		tweenTo(seat.CFrame + Vector3.new(0, 3, 0))
		return false
	end
	stopTween()
	hrp.CFrame = seat.CFrame + Vector3.new(0, 1.5, 0)
	if firetouchinterest then
		pcall(firetouchinterest, hrp, seat, 0)
		task.wait(0.05)
		pcall(firetouchinterest, hrp, seat, 1)
	end
	pcall(function()
		local sr = Net:RemoteEvent("ServerSeat")
		if sr then sr:FireServer(seat) end
	end)
	return isSeatedInBoat(seat)
end

local BoatDropdown = TabSea:Dropdown({
	Title = "Select Boat (Owner)",
	Values = scanBoats(),
	Value = "No Boats Found",
	Callback = function(v)
		Config.SelectedBoatLabel = v
	end,
})

TabSea:Button({
	Title = "Refresh Boats",
	Desc = "Lists all boats in server with owner username",
	Icon = "refresh-cw",
	Callback = function()
		local list = scanBoats()
		pcall(function() BoatDropdown:Refresh(list) end)
		if list[1] ~= "No Boats Found" then
			Config.SelectedBoatLabel = list[1]
		end
		WindUI:Notify({
			Title = "Boats Refreshed",
			Content = (list[1] == "No Boats Found") and "0 boats in server" or (#list .. " boat(s) found"),
			Duration = 3,
		})
	end,
})

TabSea:Button({
	Title = "Board / Drive Selected Boat",
	Icon = "navigation",
	Callback = function()
		local b = getTargetBoat()
		if b then
			boardBoat(b)
			WindUI:Notify({ Title = "Boat", Content = "Boarding " .. b.Name .. " [" .. getBoatOwnerName(b) .. "]", Duration = 3 })
		else
			WindUI:Notify({ Title = "Boat", Content = "No boat available. Buy one at a Boat Dealer!", Duration = 3 })
		end
	end,
})

TabSea:Button({
	Title = "Buy Boat (Beast Hunter / Grand Brigade)",
	Icon = "shopping-bag",
	Callback = function()
		local ok = pcall(function() CommF_:InvokeServer("BuyBoat", "Beast Hunter") end)
		if not ok then pcall(function() CommF_:InvokeServer("BuyBoat", "GrandBrigade") end) end
		task.delay(0.5, function()
			local list = scanBoats()
			pcall(function() BoatDropdown:Refresh(list) end)
		end)
		WindUI:Notify({ Title = "Boat Dealer", Content = "Attempted to buy boat.", Duration = 3 })
	end,
})

TabSea:Toggle({
	Title = "Boat Fly (Fast Sail)",
	Desc = "Flies your boat smoothly above water at Boat Speed",
	Icon = "plane",
	Value = Config.BoatFly,
	Callback = function(v)
		Config.BoatFly = v
		if not v then
			local b = getTargetBoat()
			local s = getBoatSeat(b)
			if s and s:FindFirstChild("_BFBoatFlyBV") then
				s._BFBoatFlyBV:Destroy()
			end
		end
	end,
})

TabSea:Slider({
	Title = "Boat Sail Speed",
	Value = { Min = 50, Max = 350, Default = Config.BoatSpeed },
	Step = 10,
	Callback = function(v)
		Config.BoatSpeed = v
	end,
})

TabSea:Toggle({
	Title = "Auto Sea Events (All)",
	Desc = "Boards boat, sails to Sea Danger Zone & farms Sea Events",
	Icon = "waves",
	Value = Config.AutoSeaEvent,
	Callback = function(v)
		Config.AutoSeaEvent = v
		if not v then
			setHoldW(false)
			stopTween()
		end
	end,
})

TabSea:Toggle({
	Title = "Auto Sea Beast",
	Desc = "Hovers above Sea Beasts and attacks with skills + Fast Attack",
	Icon = "fish",
	Value = Config.AutoSeaBeast,
	Callback = function(v)
		Config.AutoSeaBeast = v
		if not v then stopTween() end
	end,
})

TabSea:Toggle({
	Title = "Auto Leviathan",
	Desc = "Targets Leviathan & Frozen Dimension segments automatically",
	Icon = "skull",
	Value = Config.AutoLeviathan,
	Callback = function(v)
		Config.AutoLeviathan = v
		if not v then stopTween() end
	end,
})

TabSea:Toggle({
	Title = "Auto Sail to Danger Zone",
	Desc = "Sails your seated boat into Sea Danger Zones",
	Icon = "compass",
	Value = Config.AutoSailDanger,
	Callback = function(v)
		Config.AutoSailDanger = v
	end,
})

TabSea:Slider({
	Title = "Target Danger Level (1-6)",
	Value = { Min = 1, Max = 6, Default = Config.TargetDangerLevel },
	Step = 1,
	Callback = function(v)
		Config.TargetDangerLevel = v
	end,
})

TabSea:Toggle({
	Title = "Auto Collect Blue Embers (Kitsune)",
	Desc = "Collects Azure/Blue Embers on Kitsune Island",
	Icon = "sparkles",
	Value = Config.AutoBlueEmber,
	Callback = function(v)
		Config.AutoBlueEmber = v
	end,
})

TabSea:Toggle({
	Title = "Auto Collect Dragon Eggs (Prehistoric)",
	Desc = "Collects Dragon Eggs during Prehistoric Island event",
	Icon = "egg",
	Value = Config.AutoDragonEgg,
	Callback = function(v)
		Config.AutoDragonEgg = v
	end,
})

TabSea:Button({
	Title = "TP to Mirage Island (if spawned)",
	Icon = "map-pin",
	Callback = function()
		local m = workspace.Map:FindFirstChild("MirageIsland") or workspace._WorldOrigin.Locations:FindFirstChild("MirageIsland")
		if m then
			tweenTo(CFrame.new((m:IsA("Model") and m:GetPivot().Position or m.Position) + Vector3.new(0, 120, 0)))
			WindUI:Notify({ Title = "Mirage", Content = "Tweening to Mirage Island!", Duration = 3 })
		else
			WindUI:Notify({ Title = "Mirage", Content = "Mirage Island not spawned.", Duration = 3 })
		end
	end,
})

TabSea:Button({
	Title = "TP to Frozen / Kitsune / Prehistoric",
	Icon = "snowflake",
	Callback = function()
		for _, name in ipairs({ "FrozenDimension", "KitsuneIsland", "Prehistoric Island" }) do
			local obj = workspace.Map:FindFirstChild(name) or workspace._WorldOrigin.Locations:FindFirstChild(name)
			if obj then
				local pos = obj:IsA("Model") and obj:GetPivot().Position or obj.Position
				tweenTo(CFrame.new(pos + Vector3.new(0, 60, 0)))
				WindUI:Notify({ Title = "Sea Event", Content = "Tweening to " .. name, Duration = 3 })
				return
			end
		end
		WindUI:Notify({ Title = "Sea Event", Content = "No special sea island spawned.", Duration = 3 })
	end,
})

TabSea:Button({
	Title = "Pray to Kitsune Statue",
	Icon = "flame",
	Callback = function()
		local ok, res = pcall(function() return Net:RemoteFunction("KitsuneStatuePray"):InvokeServer() end)
		WindUI:Notify({ Title = "Kitsune", Content = ok and tostring(res) or "Not near statue", Duration = 3 })
	end,
})

-- ==========================================
-- TAB: RACE V4 & DRACO
-- ==========================================
TabRace:Toggle({
	Title = "Auto Activate Race V4",
	Desc = "Automatically activates Awakening when Race Energy is full",
	Icon = "zap",
	Value = Config.AutoRaceV4,
	Callback = function(v)
		Config.AutoRaceV4 = v
	end,
})

TabRace:Toggle({
	Title = "Auto Complete Race Trial",
	Desc = "Kills trial mobs & tweens to trial exit/finish automatically",
	Icon = "check",
	Value = Config.AutoCompleteTrial,
	Callback = function(v)
		Config.AutoCompleteTrial = v
		if not v then stopTween() end
	end,
})

TabRace:Button({
	Title = "Teleport to Temple of Time",
	Icon = "compass",
	Callback = function()
		local ok = pcall(function() CommF_:InvokeServer("RaceV4Progress", "Teleport") end)
		if not ok then
			tweenTo(CFrame.new(29000, 15020, -1))
		end
	end,
})

TabRace:Button({
	Title = "Teleport to Ancient Clock (Awaken Gear)",
	Icon = "clock",
	Callback = function()
		tweenTo(CFrame.new(29523, 15098, -88))
	end,
})

TabRace:Button({
	Title = "Check / Upgrade Race V4",
	Icon = "arrow-up",
	Callback = function()
		pcall(function() CommF_:InvokeServer("RaceV4Progress", "Check") end)
		pcall(function() CommF_:InvokeServer("RaceV4Progress", "Continue") end)
		pcall(function() CommF_:InvokeServer("UpgradeRace", "Buy", 1) end)
		WindUI:Notify({ Title = "Race V4", Content = "Checked & attempted Race V4 upgrade.", Duration = 3 })
	end,
})

TabRace:Button({
	Title = "TP to Current Race Trial Door",
	Icon = "door-open",
	Callback = function()
		local race = LocalPlayer:FindFirstChild("Data") and LocalPlayer.Data:FindFirstChild("Race") and LocalPlayer.Data.Race.Value or ""
		local doors = {
			Ghoul = Vector3.new(-12000, 10110, 0),
			Mink = Vector3.new(3333, 11015, 16000),
			Rabbit = Vector3.new(3333, 11015, 16000),
			Fishman = Vector3.new(24984, 195, 12502),
			Shark = Vector3.new(24984, 195, 12502),
			Human = Vector3.new(10052, 10110, 41),
			Skypiea = Vector3.new(12000, 17015, 5555),
			Angel = Vector3.new(12000, 17015, 5555),
			Cyborg = Vector3.new(-20011, 10025, -26),
			Draco = Vector3.new(-40053, 10110, 23341),
		}
		local pos = doors[race] or Vector3.new(29000, 15020, -1)
		tweenTo(CFrame.new(pos))
		WindUI:Notify({ Title = "Trial", Content = "Tweening to " .. race .. " Trial", Duration = 3 })
	end,
})

TabRace:Toggle({
	Title = "Auto Draco Dojo Trainer Quests",
	Desc = "Auto requests & claims Dojo Belt quests",
	Icon = "flame",
	Value = Config.AutoDracoQuest,
	Callback = function(v)
		Config.AutoDracoQuest = v
	end,
})

TabRace:Toggle({
	Title = "Auto Dragon Hunter Quests",
	Desc = "Auto requests Dragon Hunter quests at Dragon Dojo",
	Icon = "sword",
	Value = Config.AutoDragonHunter,
	Callback = function(v)
		Config.AutoDragonHunter = v
	end,
})

TabRace:Button({
	Title = "TP to Dragon Dojo",
	Icon = "navigation",
	Callback = function()
		tweenTo(CFrame.new(5704, 1205, 937))
	end,
})

TabRace:Button({
	Title = "Start Draco Trial (Trial of Flames)",
	Icon = "flame",
	Callback = function()
		pcall(function()
			local dt = Remotes:FindFirstChild("DracoTrial")
			if dt then dt:InvokeServer() end
		end)
		tweenTo(CFrame.new(-40053, 10110, 23341))
	end,
})

TabRace:Button({
	Title = "Upgrade Draco V4 (Red Essence)",
	Icon = "sparkles",
	Callback = function()
		local ok, res = pcall(function() return CommF_:InvokeServer("UpgradeRace", "Buy", 2) end)
		WindUI:Notify({ Title = "Draco V4", Content = ok and tostring(res) or "Need more training / fragments", Duration = 3 })
	end,
})

-- ==========================================
-- TAB: THIRD SEA & RAIDS
-- ==========================================
TabSea3:Toggle({
	Title = "Auto Elite Hunter",
	Desc = "Auto accepts Elite Hunter quest & hunts Diablo/Deandre/Urban",
	Icon = "skull",
	Value = Config.AutoEliteHunter,
	Callback = function(v)
		Config.AutoEliteHunter = v
		if not v then stopTween() end
	end,
})

TabSea3:Toggle({
	Title = "Auto Bone Farm (Haunted Castle)",
	Desc = "Farms Haunted Castle mobs for Bones",
	Icon = "archive",
	Value = Config.AutoBoneFarm,
	Callback = function(v)
		Config.AutoBoneFarm = v
		if not v then stopTween() end
	end,
})

TabSea3:Toggle({
	Title = "Auto Cake Prince / Dough",
	Desc = "Farms Cake Land mobs and Cake Prince",
	Icon = "cake",
	Value = Config.AutoCakePrince,
	Callback = function(v)
		Config.AutoCakePrince = v
		if not v then stopTween() end
	end,
})

TabSea3:Toggle({
	Title = "Auto Raid (Dungeon)",
	Desc = "Auto teleports to Raid Islands & clears all raid mobs",
	Icon = "zap",
	Value = Config.AutoRaid,
	Callback = function(v)
		Config.AutoRaid = v
		if not v then stopTween() end
	end,
})

TabSea3:Dropdown({
	Title = "Raid Chip",
	Values = { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" },
	Value = Config.SelectedRaid,
	Callback = function(v)
		Config.SelectedRaid = v
	end,
})

TabSea3:Button({
	Title = "Buy Raid Chip & Start",
	Icon = "play",
	Callback = function()
		pcall(function() CommF_:InvokeServer("RaidsNpc", "Select", Config.SelectedRaid) end)
		WindUI:Notify({ Title = "Raid", Content = "Selected " .. Config.SelectedRaid .. " chip", Duration = 3 })
	end,
})

TabSea3:Button({
	Title = "Roll Bones (Death King)",
	Icon = "gift",
	Callback = function()
		pcall(function() CommF_:InvokeServer("Bones", "Buy", 1, 1) end)
		WindUI:Notify({ Title = "Bones", Content = "Rolled Death King!", Duration = 2 })
	end,
})

TabSea3:Toggle({
	Title = "Auto Observation (Ken) Haki",
	Desc = "Keeps Instinct / Ken Haki active",
	Icon = "eye",
	Value = Config.AutoKen,
	Callback = function(v)
		Config.AutoKen = v
	end,
})

-- ==========================================
-- TAB 2: STATS & SHOP
-- ==========================================
TabStats:Toggle({
	Title = "Auto Stats",
	Desc = "Automatically invests available stat points",
	Icon = "trending-up",
	Value = Config.AutoStats,
	Callback = function(v)
		Config.AutoStats = v
	end,
})

TabStats:Dropdown({
	Title = "Target Stat",
	Values = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" },
	Value = Config.StatTarget,
	Callback = function(v)
		Config.StatTarget = v
	end,
})

TabStats:Toggle({
	Title = "Auto Buso Haki",
	Desc = "Keeps Aura (Buso) active",
	Icon = "shield",
	Value = Config.AutoBuso,
	Callback = function(v)
		Config.AutoBuso = v
	end,
})

TabStats:Toggle({
	Title = "Auto Store Fruits",
	Desc = "Automatically stores Devil Fruits from your Backpack",
	Icon = "box",
	Value = Config.AutoStoreFruit,
	Callback = function(v)
		Config.AutoStoreFruit = v
	end,
})

TabStats:Button({
	Title = "Buy Random Fruit (Gacha)",
	Icon = "gift",
	Callback = function()
		local ok, res = pcall(function() return CommF_:InvokeServer("Cousin", "Buy") end)
		WindUI:Notify({ Title = "Random Fruit", Content = ok and tostring(res) or "Failed", Duration = 3 })
	end,
})

TabStats:Button({
	Title = "Store All Fruits Now",
	Icon = "archive",
	Callback = function()
		local stored = 0
		for _, container in ipairs({ LocalPlayer.Backpack, LocalPlayer.Character }) do
			if container then
				for _, t in ipairs(container:GetChildren()) do
					if t:IsA("Tool") and t:GetAttribute("OriginalName") then
						pcall(function() CommF_:InvokeServer("StoreFruit", t:GetAttribute("OriginalName"), t) end)
						stored += 1
					end
				end
			end
		end
		WindUI:Notify({ Title = "Store Fruits", Content = "Attempted to store " .. stored .. " fruit(s).", Duration = 3 })
	end,
})

TabStats:Button({
	Title = "Redeem All Codes",
	Icon = "ticket",
	Callback = function()
		local codes = {
			"SUB2GAMERROBOT_EXP1", "SUB2GAMERROBOT_RESET1", "Sub2OfficialNoobie",
			"Axiore", "BigNews", "BLUXXY", "CHANDLER", "ENYU_IS_PRO",
			"FUDD10", "FUDD10_V2", "JCWK", "KITT_RESET", "KITTGAMING",
			"MAGICBUS", "STARCODEHEO", "STRAWHATMAINE", "SUB2CAPTAINMAUI",
			"SUB2DAIGROCK", "SUB2FER999", "SUB2NOOBMASTER123", "SUB2UNCLEKIZARU",
			"TANTAIGAMING", "THEGREATACE", "EARN_FRUITS", "FIGHT4FRUIT",
		}
		local redeem = Remotes:FindFirstChild("Redeem")
		if redeem then
			task.spawn(function()
				for _, c in ipairs(codes) do
					pcall(function() redeem:InvokeServer(c) end)
					task.wait(0.1)
				end
				WindUI:Notify({ Title = "Codes", Content = "Finished redeeming code list.", Duration = 3 })
			end)
		end
	end,
})

-- ==========================================
-- TAB 3: COMBAT / PVP
-- ==========================================
TabPvP:Toggle({
	Title = "Player Kill Aura",
	Desc = "Fast-attacks nearby enemy players",
	Icon = "skull",
	Value = Config.PlayerKillAura,
	Callback = function(v)
		Config.PlayerKillAura = v
	end,
})

TabPvP:Toggle({
	Title = "Aimbot (Hold Right Click)",
	Desc = "Locks camera onto closest player in FOV",
	Icon = "crosshair",
	Value = Config.Aimbot,
	Callback = function(v)
		Config.Aimbot = v
	end,
})

TabPvP:Slider({
	Title = "Aimbot FOV",
	Value = { Min = 40, Max = 500, Default = Config.AimbotFOV },
	Step = 10,
	Callback = function(v)
		Config.AimbotFOV = v
	end,
})

-- ==========================================
-- TAB 4: ESP & VISUALS
-- ==========================================
TabESP:Toggle({
	Title = "Player ESP",
	Icon = "user",
	Value = Config.PlayerESP,
	Callback = function(v) Config.PlayerESP = v end,
})

TabESP:Toggle({
	Title = "Devil Fruit ESP",
	Icon = "apple",
	Value = Config.FruitESP,
	Callback = function(v) Config.FruitESP = v end,
})

TabESP:Toggle({
	Title = "Chest ESP",
	Icon = "archive",
	Value = Config.ChestESP,
	Callback = function(v) Config.ChestESP = v end,
})

TabESP:Toggle({
	Title = "Island ESP",
	Icon = "compass",
	Value = Config.IslandESP,
	Callback = function(v) Config.IslandESP = v end,
})

TabESP:Toggle({
	Title = "Sea Event & Island ESP",
	Desc = "Shows Mirage, Kitsune, Frozen Dimension, Prehistoric & Sea Beasts",
	Icon = "waves",
	Value = Config.SeaEventESP,
	Callback = function(v) Config.SeaEventESP = v end,
})

TabESP:Toggle({
	Title = "Enemy ESP",
	Icon = "skull",
	Value = Config.EnemyESP,
	Callback = function(v) Config.EnemyESP = v end,
})

TabESP:Toggle({
	Title = "Player Tracers",
	Icon = "navigation",
	Value = Config.Tracers,
	Callback = function(v) Config.Tracers = v end,
})

local origLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}
addCleanup(function()
	pcall(function()
		Lighting.Brightness = origLighting.Brightness
		Lighting.ClockTime = origLighting.ClockTime
		Lighting.FogEnd = origLighting.FogEnd
		Lighting.GlobalShadows = origLighting.GlobalShadows
	end)
end)

TabESP:Toggle({
	Title = "Fullbright",
	Icon = "sun",
	Value = Config.Fullbright,
	Callback = function(v)
		Config.Fullbright = v
		if v then
			Lighting.Brightness = 2.5
			Lighting.ClockTime = 14
			Lighting.FogEnd = 100000
			Lighting.GlobalShadows = false
		else
			Lighting.Brightness = origLighting.Brightness
			Lighting.ClockTime = origLighting.ClockTime
			Lighting.FogEnd = origLighting.FogEnd
			Lighting.GlobalShadows = origLighting.GlobalShadows
		end
	end,
})

-- ==========================================
-- TAB 5: TELEPORTS & SEAS
-- ==========================================
TabTP:Button({
	Title = "Travel to First Sea",
	Icon = "compass",
	Callback = function() pcall(function() CommF_:InvokeServer("TravelMain") end) end,
})

TabTP:Button({
	Title = "Travel to Second Sea",
	Icon = "compass",
	Callback = function() pcall(function() CommF_:InvokeServer("TravelDressrosa") end) end,
})

TabTP:Button({
	Title = "Travel to Third Sea",
	Icon = "compass",
	Callback = function() pcall(function() CommF_:InvokeServer("TravelZou") end) end,
})

local islandNames = {}
local islandCFrames = {}
local locFolder = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
if locFolder then
	local seen = {}
	for _, c in ipairs(locFolder:GetChildren()) do
		if c:IsA("BasePart") and not seen[c.Name] and not c.Name:find("Festive") then
			seen[c.Name] = true
			table.insert(islandNames, c.Name)
			islandCFrames[c.Name] = c.CFrame + Vector3.new(0, 15, 0)
		end
	end
	table.sort(islandNames)
end

local selectedIsland = islandNames[1] or ""
if #islandNames > 0 then
	TabTP:Dropdown({
		Title = "Select Island",
		Values = islandNames,
		Value = selectedIsland,
		Callback = function(v)
			selectedIsland = v
		end,
	})
	TabTP:Button({
		Title = "Tween to Selected Island",
		Icon = "navigation",
		Callback = function()
			local cf = islandCFrames[selectedIsland]
			if cf then
				tweenTo(cf)
				WindUI:Notify({ Title = "Teleport", Content = "Tweening to " .. selectedIsland, Duration = 2 })
			end
		end,
	})
end

TabTP:Button({
	Title = "Rejoin Server",
	Icon = "refresh-cw",
	Callback = function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end,
})

-- ==========================================
-- TAB 6: MOVEMENT
-- ==========================================
TabMove:Toggle({
	Title = "Custom WalkSpeed",
	Icon = "gauge",
	Value = Config.WalkSpeedEnabled,
	Callback = function(v) Config.WalkSpeedEnabled = v end,
})

TabMove:Slider({
	Title = "WalkSpeed",
	Value = { Min = 16, Max = 250, Default = Config.WalkSpeed },
	Step = 2,
	Callback = function(v) Config.WalkSpeed = v end,
})

TabMove:Toggle({
	Title = "Custom JumpPower",
	Icon = "arrow-up",
	Value = Config.JumpPowerEnabled,
	Callback = function(v) Config.JumpPowerEnabled = v end,
})

TabMove:Slider({
	Title = "JumpPower",
	Value = { Min = 50, Max = 300, Default = Config.JumpPower },
	Step = 5,
	Callback = function(v) Config.JumpPower = v end,
})

TabMove:Toggle({
	Title = "Walk on Water",
	Desc = "Creates an invisible floor so you can walk across the ocean",
	Icon = "waves",
	Value = Config.WaterWalk,
	Callback = function(v)
		Config.WaterWalk = v
		local plat = workspace:FindFirstChild("_BFWaterWalkPlat")
		if not v and plat then
			plat:Destroy()
		end
	end,
})

TabMove:Toggle({
	Title = "Noclip",
	Icon = "ghost",
	Value = Config.Noclip,
	Callback = function(v) Config.Noclip = v end,
})

TabMove:Toggle({
	Title = "Fly",
	Icon = "plane",
	Value = Config.Fly,
	Callback = function(v)
		Config.Fly = v
		local _, hrp, hum = getChar()
		if not v and hrp then
			local bv = hrp:FindFirstChild("_BFHubBV")
			local bg = hrp:FindFirstChild("_BFHubBG")
			if bv then bv:Destroy() end
			if bg then bg:Destroy() end
			if hum then hum.PlatformStand = false end
		end
	end,
})

TabMove:Slider({
	Title = "Fly Speed",
	Value = { Min = 20, Max = 300, Default = Config.FlySpeed },
	Step = 5,
	Callback = function(v) Config.FlySpeed = v end,
})

-- Mouse unlock for µ / F2 (does not block Right-Click camera rotation)
local FreeMouseToggle = TabMove:Toggle({
	Title = "Free Mouse (Key: µ / F2)",
	Icon = "mouse-pointer",
	Value = Config.FreeMouse,
	Callback = function(v) Config.FreeMouse = v end,
})

RunService:BindToRenderStep("_BFMouseUnlock", Enum.RenderPriority.Last.Value, function()
	if Config.FreeMouse and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end)

addCleanup(function()
	pcall(function() RunService:UnbindFromRenderStep("_BFMouseUnlock") end)
end)

-- Floating Custom Emblem Toggle Button (Content ID: 71748758025315)
local toggleBtnGui = Instance.new("ScreenGui")
toggleBtnGui.Name = "_BFHubToggleButton"
toggleBtnGui.ResetOnSpawn = false
toggleBtnGui.IgnoreGuiInset = true
toggleBtnGui.DisplayOrder = 100
toggleBtnGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local toggleBtn = Instance.new("ImageButton")
toggleBtn.Name = "LogoButton"
toggleBtn.Size = UDim2.fromOffset(50, 50)
toggleBtn.Position = UDim2.new(0, 18, 0.5, -25)
toggleBtn.BackgroundColor3 = Color3.fromHex("#0F111A")
toggleBtn.BackgroundTransparency = 0.15
toggleBtn.Image = "rbxassetid://71748758025315"
toggleBtn.ScaleType = Enum.ScaleType.Crop
toggleBtn.AutoButtonColor = true
toggleBtn.Active = true
toggleBtn.Draggable = true
toggleBtn.Parent = toggleBtnGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 14)
btnCorner.Parent = toggleBtn

local btnStroke = Instance.new("UIStroke")
btnStroke.Color = Color3.fromHex("#7C8CFF")
btnStroke.Thickness = 2
btnStroke.Transparency = 0.15
btnStroke.Parent = toggleBtn

local badge = Instance.new("TextLabel")
badge.Size = UDim2.fromOffset(22, 18)
badge.Position = UDim2.new(1, -18, 1, -15)
badge.BackgroundColor3 = Color3.fromHex("#7C8CFF")
badge.Text = "IH"
badge.Font = Enum.Font.GothamBold
badge.TextSize = 11
badge.TextColor3 = Color3.new(1, 1, 1)
badge.BorderSizePixel = 0
badge.Parent = toggleBtn

local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(1, 0)
badgeCorner.Parent = badge

toggleBtn.MouseButton1Click:Connect(function()
	pcall(function()
		Window:Toggle()
	end)
end)

addCleanup(function()
	pcall(function() toggleBtnGui:Destroy() end)
end)

connect(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed then return end
	local keyStr = ""
	pcall(function() keyStr = UserInputService:GetStringForKeyCode(input.KeyCode) end)
	if input.KeyCode == Enum.KeyCode.BackSlash
		or input.KeyCode == Enum.KeyCode.Pipe
		or input.KeyCode == Enum.KeyCode.F2
		or keyStr == "µ"
		or keyStr == "*" then
		Config.FreeMouse = not Config.FreeMouse
		pcall(function() FreeMouseToggle:Set(Config.FreeMouse) end)
	end
end)

-- ==========================================
-- BACKGROUND FARM & UTILITY LOOPS
-- ==========================================

-- Auto Farm Level / Nearest Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.1)
		if not Config.AutoFarmLevel and not Config.AutoFarmNearest and not Config.AutoFarmBoss then continue end
		local char, hrp, hum = getChar()
		if not char or not hrp or not hum or hum.Health <= 0 then continue end

		enableBuso()
		equipWeapon()

		if Config.AutoFarmBoss then
			local boss = findSpawnedBoss()
			local targetMob = boss or findEnemy(nil)
			if targetMob then
				local mHrp = targetMob:FindFirstChild("HumanoidRootPart")
				if mHrp then
					local hoverCF = CFrame.new(mHrp.Position + Vector3.new(0, Config.FarmHeight, 0))
					local distToHover = (hoverCF.Position - hrp.Position).Magnitude
					if distToHover > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						if not boss then
							bringMatchingMobs(mHrp.Position, nil)
						end
						if Config.FastAttack then
							doFastAttack(false)
						end
					end
				end
			end
		elseif Config.AutoFarmLevel then
			local q = getBestQuest()
			if not q then continue end

			if not isQuestActive() then
				local distToNpc = (q.npcPos - hrp.Position).Magnitude
				if distToNpc > 12 then
					tweenTo(CFrame.new(q.npcPos + Vector3.new(0, 3, 0)))
					continue
				end
				stopTween()
				pcall(function() CommF_:InvokeServer("StartQuest", q.questKey, q.idx) end)
				task.wait(0.4)
				continue
			end

			local mob = findEnemy(q.enemyName)
			if mob then
				local mHrp = mob:FindFirstChild("HumanoidRootPart")
				if mHrp then
					local hoverCF = CFrame.new(mHrp.Position + Vector3.new(0, Config.FarmHeight, 0))
					local distToHover = (hoverCF.Position - hrp.Position).Magnitude
					if distToHover > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						bringMatchingMobs(mHrp.Position, q.enemyName)
						if Config.FastAttack then
							doFastAttack(false)
						end
					end
				end
			else
				local spCF = findEnemySpawn(q.enemyName)
				if spCF then
					tweenTo(spCF + Vector3.new(0, Config.FarmHeight, 0))
				end
			end
		elseif Config.AutoFarmNearest then
			local mob = findEnemy(nil)
			if mob then
				local mHrp = mob:FindFirstChild("HumanoidRootPart")
				if mHrp then
					local hoverCF = CFrame.new(mHrp.Position + Vector3.new(0, Config.FarmHeight, 0))
					local distToHover = (hoverCF.Position - hrp.Position).Magnitude
					if distToHover > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						bringMatchingMobs(mHrp.Position, nil)
						if Config.FastAttack then
							doFastAttack(false)
						end
					end
				end
			end
		end
	end
end)

-- Fast Attack / Player Kill Aura Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.08)
		if (Config.FastAttack and (Config.AutoFarmLevel or Config.AutoFarmNearest or Config.AutoFarmBoss)) or Config.PlayerKillAura then
			if Config.PlayerKillAura then
				enableBuso()
				equipWeapon()
				doFastAttack(true)
			end
		end
	end
end)

-- Auto Chest Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.25)
		if not Config.AutoFarmChest then continue end
		local _, hrp = getChar()
		if not hrp then continue end
		local chests = workspace:FindFirstChild("ChestModels")
		if not chests then continue end

		local bestChest, bestDist = nil, math.huge
		for _, c in ipairs(chests:GetChildren()) do
			local pos = c:IsA("Model") and c:GetPivot().Position or (c:IsA("BasePart") and c.Position)
			if pos and not c:GetAttribute("IsDisabled") then
				local d = (pos - hrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					bestChest = pos
				end
			end
		end
		if bestChest then
			tweenTo(CFrame.new(bestChest + Vector3.new(0, 2, 0)))
		end
	end
end)

-- Auto Grab Fruit & Auto Store & Auto Stats Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.5)
		if Config.AutoGrabFruit then
			local _, hrp = getChar()
			if hrp then
				for _, c in ipairs(workspace:GetChildren()) do
					if c:IsA("Tool") and c.Name:find("Fruit") and c:FindFirstChild("Handle") then
						tweenTo(c.Handle.CFrame)
						task.wait(0.3)
						break
					end
				end
			end
		end

		if Config.AutoStoreFruit then
			for _, container in ipairs({ LocalPlayer.Backpack, LocalPlayer.Character }) do
				if container then
					for _, t in ipairs(container:GetChildren()) do
						if t:IsA("Tool") and t:GetAttribute("OriginalName") then
							pcall(function() CommF_:InvokeServer("StoreFruit", t:GetAttribute("OriginalName"), t) end)
						end
					end
				end
			end
		end

		if Config.AutoStats then
			local data = LocalPlayer:FindFirstChild("Data")
			local pts = data and data:FindFirstChild("Points")
			if pts and pts.Value > 0 then
				pcall(function() CommF_:InvokeServer("AddPoint", Config.StatTarget, math.min(pts.Value, 10)) end)
			end
		end
	end
end)

-- Movement & Aimbot Loop
addCleanup(function()
	local plat = workspace:FindFirstChild("_BFWaterWalkPlat")
	if plat then plat:Destroy() end
end)

connect(RunService.Heartbeat, function(dt)
	local char, hrp, hum = getChar()
	if not char or not hrp or not hum then return end

	if Config.WalkSpeedEnabled then
		hum.WalkSpeed = Config.WalkSpeed
		if hum.MoveDirection.Magnitude > 0 and not activeTween then
			local extraSpeed = math.max(0, Config.WalkSpeed - 16)
			hrp.CFrame = hrp.CFrame + (hum.MoveDirection * (extraSpeed * math.min(dt, 0.1)))
		end
	end

	if Config.WaterWalk then
		local plat = workspace:FindFirstChild("_BFWaterWalkPlat")
		if not plat then
			plat = Instance.new("Part")
			plat.Name = "_BFWaterWalkPlat"
			plat.Anchored = true
			plat.CanCollide = true
			plat.Transparency = 1
			plat.Size = Vector3.new(45, 1, 45)
			plat.Parent = workspace
		end
		plat.CFrame = CFrame.new(hrp.Position.X, -3.5, hrp.Position.Z)
	end
	if Config.JumpPowerEnabled then
		hum.UseJumpPower = true
		hum.JumpPower = Config.JumpPower
	end
	if Config.Fly then
		local bv = hrp:FindFirstChild("_BFHubBV") or Instance.new("BodyVelocity")
		bv.Name = "_BFHubBV"
		bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
		bv.Parent = hrp

		local bg = hrp:FindFirstChild("_BFHubBG") or Instance.new("BodyGyro")
		bg.Name = "_BFHubBG"
		bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		bg.P = 9e4
		bg.CFrame = Camera.CFrame
		bg.Parent = hrp

		hum.PlatformStand = true
		local move = Vector3.zero
		local camCF = Camera.CFrame
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
		bv.Velocity = (move.Magnitude > 0 and move.Unit or Vector3.zero) * Config.FlySpeed
	end
end)

connect(RunService.Stepped, function()
	if not Config.Noclip
		and not Config.AutoFarmLevel
		and not Config.AutoFarmNearest
		and not Config.AutoFarmBoss
		and not Config.AutoFarmChest
		and not Config.AutoSeaEvent
		and not Config.AutoSeaBeast
		and not Config.AutoLeviathan
		and not Config.AutoCompleteTrial
		and not Config.AutoEliteHunter
		and not Config.AutoBoneFarm
		and not Config.AutoCakePrince
		and not Config.AutoRaid then
		return
	end
	local char = LocalPlayer.Character
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then
			p.CanCollide = false
		end
	end
end)

-- ==========================================
-- THIRD SEA, SEA EVENTS, LEVIATHAN, RACE V4 & DRACO LOOPS
-- ==========================================

local function stopBoatFly(seat)
	if seat and seat:FindFirstChild("_BFBoatFlyBV") then
		seat._BFBoatFlyBV:Destroy()
	end
end

local lastBoatStep = os.clock()
local function driveBoatFly(boat)
	local seat = getBoatSeat(boat)
	if not seat then return end
	setHoldW(true)
	if Config.BoatFly then
		local now = os.clock()
		local dt = math.clamp(now - lastBoatStep, 0.01, 0.1)
		lastBoatStep = now
		local dir = Vector3.new(-1, 0, -1).Unit
		local targetY = 45
		local newY = seat.Position.Y + (targetY - seat.Position.Y) * math.min(1, dt * 6)
		local nextPos = Vector3.new(
			seat.Position.X + dir.X * Config.BoatSpeed * dt,
			newY,
			seat.Position.Z + dir.Z * Config.BoatSpeed * dt
		)
		local nextCF = CFrame.lookAt(nextPos, nextPos + dir)
		seat.AssemblyLinearVelocity = Vector3.zero
		seat.AssemblyAngularVelocity = Vector3.zero
		seat.CFrame = nextCF
		local _, hrp = getChar()
		if hrp and isSeatedInBoat(seat) then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	else
		stopBoatFly(seat)
	end
end

-- Sea Events / Sea Beast / Leviathan Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.03)
		if not Config.AutoSeaEvent and not Config.AutoSeaBeast and not Config.AutoLeviathan then continue end
		local char, hrp, hum = getChar()
		if not char or not hrp or not hum or hum.Health <= 0 then continue end

		enableBuso()
		equipWeapon()

		-- 1. Leviathan
		if Config.AutoLeviathan then
			local leviTarget = nil
			local sbFolder = workspace:FindFirstChild("SeaBeasts")
			if sbFolder then
				for _, sb in ipairs(sbFolder:GetChildren()) do
					if sb.Name:find("Leviathan") then
						local part = sb:FindFirstChild("HumanoidRootPart") or sb:FindFirstChildWhichIsA("BasePart")
						if part then leviTarget = part break end
					end
				end
			end
			if not leviTarget then
				local enemies = workspace:FindFirstChild("Enemies")
				if enemies then
					for _, e in ipairs(enemies:GetChildren()) do
						if e.Name:find("Leviathan") then
							local part = e:FindFirstChild("HumanoidRootPart") or e:FindFirstChildWhichIsA("BasePart")
							if part then leviTarget = part break end
						end
					end
				end
			end
			if leviTarget then
				local hoverCF = CFrame.new(leviTarget.Position + Vector3.new(0, 35, 0))
				if (hoverCF.Position - hrp.Position).Magnitude > 25 then
					tweenTo(hoverCF)
				else
					setAntiGravity(true)
					hrp.CFrame = hoverCF
					hrp.AssemblyLinearVelocity = Vector3.zero
					doFastAttack(false)
				end
				continue
			end
		end

		-- 2. Sea Beasts
		if Config.AutoSeaBeast or Config.AutoSeaEvent then
			local sbFolder = workspace:FindFirstChild("SeaBeasts")
			local sb = sbFolder and sbFolder:GetChildren()[1]
			if sb then
				local sbPart = sb:FindFirstChild("HumanoidRootPart") or sb:FindFirstChildWhichIsA("BasePart")
				local sbHum = sb:FindFirstChildOfClass("Humanoid")
				if sbPart and (not sbHum or sbHum.Health > 0) then
					local hoverCF = CFrame.new(sbPart.Position + Vector3.new(0, 40, 0))
					if (hoverCF.Position - hrp.Position).Magnitude > 25 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						pcall(function()
							RegisterAttack:FireServer(0)
							RegisterHit:FireServer(sbPart, { { sb, sbPart } })
						end)
					end
					continue
				end
			end
		end

		-- 3. Sea Event Enemies (STRICTLY Sea Event mobs, never Beautiful Pirate)
		if Config.AutoSeaEvent then
			local seaMob = nil
			local enemies = workspace:FindFirstChild("Enemies")
			if enemies then
				for _, m in ipairs(enemies:GetChildren()) do
					local n = m.Name
					local isSeaMob = n:find("Terrorshark")
						or n:find("Piranha")
						or n == "Shark"
						or n:find("SeaBeast")
						or n:find("Brigade")
						or n:find("Haunted Ship")
						or n:find("Ghost Ship")
					if isSeaMob then
						local mH = m:FindFirstChildOfClass("Humanoid")
						local mR = m:FindFirstChild("HumanoidRootPart")
						if mH and mH.Health > 0 and mR then
							seaMob = m
							break
						end
					end
				end
			end
			if seaMob then
				setHoldW(false)
				stopBoatFly(getBoatSeat(getTargetBoat()))
				if hum.Sit then hum.Sit = false end
				local mR = seaMob:FindFirstChild("HumanoidRootPart")
				local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 18, 0))
				if (hoverCF.Position - hrp.Position).Magnitude > 20 then
					tweenTo(hoverCF)
				else
					setAntiGravity(true)
					hrp.CFrame = hoverCF
					hrp.AssemblyLinearVelocity = Vector3.zero
					doFastAttack(false)
				end
			else
				-- No Sea Event active: board selected boat and fly/drive into Sea Danger Zone
				local boat = getTargetBoat()
				if boat and boardBoat(boat) then
					driveBoatFly(boat)
				else
					setHoldW(false)
				end
			end
		end
	end
end)

-- Auto Sail into Sea Danger Zone
task.spawn(function()
	while isAlive() do
		task.wait(0.03)
		if not Config.AutoSailDanger then
			if not Config.AutoSeaEvent then
				setHoldW(false)
				stopBoatFly(getBoatSeat(getTargetBoat()))
			end
			continue
		end
		local _, hrp, hum = getChar()
		if not hrp or not hum then continue end
		local boat = getTargetBoat()
		if boat and boardBoat(boat) then
			driveBoatFly(boat)
		else
			setHoldW(false)
		end
	end
end)

-- Auto Collect Blue Embers & Dragon Eggs
task.spawn(function()
	while isAlive() do
		task.wait(0.35)
		if not Config.AutoBlueEmber and not Config.AutoDragonEgg then continue end
		local _, hrp = getChar()
		if not hrp then continue end

		for _, d in ipairs(workspace:GetDescendants()) do
			if Config.AutoBlueEmber and d.Name:find("BlueEmber") and d:IsA("BasePart") then
				tweenTo(d.CFrame)
				pcall(function() Net:RemoteEvent("CollectBlueEmber"):FireServer(d) end)
				break
			elseif Config.AutoDragonEgg and (d.Name:find("DragonEgg") or d.Name:find("Egg")) and d:IsA("BasePart") then
				tweenTo(d.CFrame)
				pcall(function() Net:RemoteEvent("CollectedDragonEgg"):FireServer(d) end)
				break
			end
		end
	end
end)

-- Race V4, Draco Quests & Trial Completion Loop
task.spawn(function()
	while isAlive() do
		task.wait(0.3)
		if Config.AutoRaceV4 then
			local char = LocalPlayer.Character
			local re = char and char:FindFirstChild("RaceEnergy")
			if re and re:IsA("NumberValue") and re.Value >= 1 and not char:FindFirstChild("RaceTransformed") then
				pcall(function()
					local ev = ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("ActivateRaceV4")
					if ev then ev:Fire() end
				end)
			end
		end

		if Config.AutoDracoQuest then
			pcall(function()
				local rf = Net:RemoteFunction("InteractDragonQuest")
				local res = rf:InvokeServer({ NPC = "Dojo Trainer", Command = "RequestQuest" })
				if res and res.Quest and res.Quest.Progress >= res.Quest.Goal then
					rf:InvokeServer({ NPC = "Dojo Trainer", Command = "ClaimQuest" })
				end
			end)
		end

		if Config.AutoDragonHunter then
			pcall(function()
				Net:RemoteFunction("DragonHunter"):InvokeServer({ Context = "RequestQuest" })
			end)
		end

		if Config.AutoCompleteTrial then
			local char, hrp, hum = getChar()
			if char and hrp and hum and hum.Health > 0 then
				enableBuso()
				equipWeapon()
				local mob = findEnemy(nil)
				if mob then
					local mR = mob:FindFirstChild("HumanoidRootPart")
					if mR then
						local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 14, 0))
						if (hoverCF.Position - hrp.Position).Magnitude > 16 then
							tweenTo(hoverCF)
						else
							setAntiGravity(true)
							hrp.CFrame = hoverCF
							hrp.AssemblyLinearVelocity = Vector3.zero
							doFastAttack(false)
						end
					end
				end
			end
		end
	end
end)

-- Third Sea: Elite Hunter, Bone Farm, Cake Prince, Raid & Ken Haki
task.spawn(function()
	while isAlive() do
		task.wait(0.15)
		if Config.AutoKen then
			pcall(function()
				if CommE then CommE:FireServer("Ken", true) end
			end)
		end

		if not Config.AutoEliteHunter and not Config.AutoBoneFarm and not Config.AutoCakePrince and not Config.AutoRaid then
			continue
		end
		local char, hrp, hum = getChar()
		if not char or not hrp or not hum or hum.Health <= 0 then continue end

		enableBuso()
		equipWeapon()

		if Config.AutoEliteHunter then
			if not isQuestActive() then
				pcall(function() CommF_:InvokeServer("EliteHunter") end)
			end
			local elite = findEnemy("Diablo") or findEnemy("Deandre") or findEnemy("Urban")
			if elite then
				local mR = elite:FindFirstChild("HumanoidRootPart")
				if mR then
					local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 16, 0))
					if (hoverCF.Position - hrp.Position).Magnitude > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						doFastAttack(false)
					end
				end
			end
		elseif Config.AutoBoneFarm then
			local mob = findEnemy("Reborn Skeleton") or findEnemy("Living Zombie") or findEnemy("Demonic Soul") or findEnemy("Posessed Mummy")
			if mob then
				local mR = mob:FindFirstChild("HumanoidRootPart")
				if mR then
					local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 14, 0))
					if (hoverCF.Position - hrp.Position).Magnitude > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						bringMatchingMobs(mR.Position, mob.Name)
						doFastAttack(false)
					end
				end
			else
				tweenTo(CFrame.new(-9531, 175, 5763))
			end
		elseif Config.AutoCakePrince then
			local mob = findEnemy("Cake Prince") or findEnemy("Dough King") or findEnemy("Cookie Crafter") or findEnemy("Cake Guard") or findEnemy("Baking Staff") or findEnemy("Head Baker")
			if mob then
				local mR = mob:FindFirstChild("HumanoidRootPart")
				if mR then
					local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 16, 0))
					if (hoverCF.Position - hrp.Position).Magnitude > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						bringMatchingMobs(mR.Position, mob.Name)
						doFastAttack(false)
					end
				end
			else
				tweenTo(CFrame.new(-2038, 70, -12551))
			end
		elseif Config.AutoRaid then
			local function getActiveRaidIsland()
				local locs = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
				local raidMap = workspace.Map:FindFirstChild("RaidMap")
				for i = 5, 1, -1 do
					local name = "Island " .. i
					local isl = (locs and locs:FindFirstChild(name)) or (raidMap and raidMap:FindFirstChild(name))
					if isl then
						local pos = isl:IsA("BasePart") and isl.Position or isl:GetPivot().Position
						return isl, pos, i
					end
				end
				return nil, nil, 0
			end

			local isl, islPos = getActiveRaidIsland()
			if not isl or not islPos then
				-- No raid island spawned yet: wait safely without flying away
				continue
			end

			-- Only target alive mobs on THIS raid island (within 450 studs)
			local raidMob = nil
			local bestDist = math.huge
			local enemies = workspace:FindFirstChild("Enemies")
			if enemies then
				for _, m in ipairs(enemies:GetChildren()) do
					local mH = m:FindFirstChildOfClass("Humanoid")
					local mR = m:FindFirstChild("HumanoidRootPart")
					if mH and mH.Health > 0 and mR and (mR.Position - islPos).Magnitude <= 450 then
						local d = (mR.Position - hrp.Position).Magnitude
						if d < bestDist then
							bestDist = d
							raidMob = m
						end
					end
				end
			end

			if raidMob then
				local mR = raidMob:FindFirstChild("HumanoidRootPart")
				if mR then
					local hoverCF = CFrame.new(mR.Position + Vector3.new(0, 16, 0))
					if (hoverCF.Position - hrp.Position).Magnitude > 16 then
						tweenTo(hoverCF)
					else
						setAntiGravity(true)
						hrp.CFrame = hoverCF
						hrp.AssemblyLinearVelocity = Vector3.zero
						bringMatchingMobs(mR.Position, nil)
						doFastAttack(false)
					end
				end
			else
				-- No mobs alive yet on this raid island: hover safely above center and wait for spawn
				local waitCF = CFrame.new(islPos + Vector3.new(0, 60, 0))
				if (waitCF.Position - hrp.Position).Magnitude > 20 then
					tweenTo(waitCF)
				else
					setAntiGravity(true)
					hrp.CFrame = waitCF
					hrp.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
	end
end)

-- ==========================================
-- DRAWING ESP + AIMBOT
-- ==========================================
local drawingPool = {}
local function makeDrawing(kind, props)
	local obj = Drawing.new(kind)
	for k, v in pairs(props) do obj[k] = v end
	table.insert(drawingPool, obj)
	return obj
end

addCleanup(function()
	for _, d in ipairs(drawingPool) do
		pcall(function() d:Remove() end)
	end
	table.clear(drawingPool)
end)

local slots = {}
local function getSlot(idx)
	local s = slots[idx]
	if not s then
		s = {
			box = makeDrawing("Square", { Thickness = 1.8, Filled = false, Visible = false }),
			text = makeDrawing("Text", { Size = 14, Center = true, Outline = true, Visible = false }),
			tracer = makeDrawing("Line", { Thickness = 1.2, Visible = false }),
		}
		slots[idx] = s
	end
	return s
end

connect(RunService.RenderStepped, function()
	-- Aimbot
	if Config.Aimbot and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local vpCenter = Camera.ViewportSize / 2
		local bestPos, bestFov = nil, Config.AimbotFOV
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character then
				local pHum = p.Character:FindFirstChildOfClass("Humanoid")
				local pHrp = p.Character:FindFirstChild("HumanoidRootPart")
				if pHum and pHum.Health > 0 and pHrp then
					local sp, onScreen = Camera:WorldToViewportPoint(pHrp.Position)
					if onScreen and sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
						if d < bestFov then
							bestFov = d
							bestPos = pHrp.Position
						end
					end
				end
			end
		end
		if bestPos then
			Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, bestPos)
		end
	end

	for _, s in pairs(slots) do
		s.box.Visible = false
		s.text.Visible = false
		s.tracer.Visible = false
	end

	local _, myHrp = getChar()
	local myPos = myHrp and myHrp.Position or Camera.CFrame.Position
	local vpSize = Camera.ViewportSize
	local idx = 0

	if Config.PlayerESP then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character then
				local pHrp = p.Character:FindFirstChild("HumanoidRootPart")
				local pHum = p.Character:FindFirstChildOfClass("Humanoid")
				if pHrp and pHum and pHum.Health > 0 then
					local sp, onScreen = Camera:WorldToViewportPoint(pHrp.Position)
					if onScreen and sp.Z > 0 then
						idx += 1
						local s = getSlot(idx)
						local dist = (pHrp.Position - myPos).Magnitude
						local top = Camera:WorldToViewportPoint(pHrp.Position + Vector3.new(0, 3, 0))
						local bot = Camera:WorldToViewportPoint(pHrp.Position - Vector3.new(0, 3, 0))
						local h = math.max(18, math.abs(bot.Y - top.Y))
						local w = h * 0.6
						local color = Color3.fromRGB(255, 75, 75)

						s.box.Color = color
						s.box.Size = Vector2.new(w, h)
						s.box.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2)
						s.box.Visible = true

						local lvl = p:FindFirstChild("Data") and p.Data:FindFirstChild("Level") and p.Data.Level.Value or "?"
						s.text.Color = color
						s.text.Text = string.format("%s [Lv.%s] %dm", p.DisplayName, tostring(lvl), math.floor(dist))
						s.text.Position = Vector2.new(sp.X, sp.Y - h / 2 - 16)
						s.text.Visible = true

						if Config.Tracers then
							s.tracer.Color = color
							s.tracer.From = Vector2.new(vpSize.X / 2, vpSize.Y)
							s.tracer.To = Vector2.new(sp.X, sp.Y)
							s.tracer.Visible = true
						end
					end
				end
			end
		end
	end

	if Config.FruitESP then
		for _, c in ipairs(workspace:GetChildren()) do
			if c:IsA("Tool") and c.Name:find("Fruit") then
				local handle = c:FindFirstChild("Handle")
				if handle then
					local sp, onScreen = Camera:WorldToViewportPoint(handle.Position)
					if onScreen and sp.Z > 0 then
						idx += 1
						local s = getSlot(idx)
						local dist = (handle.Position - myPos).Magnitude
						s.text.Color = Color3.fromRGB(255, 220, 60)
						s.text.Text = string.format("[FRUIT] %s (%dm)", c.Name, math.floor(dist))
						s.text.Position = Vector2.new(sp.X, sp.Y)
						s.text.Visible = true
					end
				end
			end
		end
	end

	if Config.ChestESP then
		local chests = workspace:FindFirstChild("ChestModels")
		if chests then
			for _, c in ipairs(chests:GetChildren()) do
				if not c:GetAttribute("IsDisabled") then
					local pos = c:IsA("Model") and c:GetPivot().Position or (c:IsA("BasePart") and c.Position)
					if pos then
						local sp, onScreen = Camera:WorldToViewportPoint(pos)
						if onScreen and sp.Z > 0 then
							idx += 1
							local s = getSlot(idx)
							local dist = (pos - myPos).Magnitude
							s.text.Color = Color3.fromRGB(100, 235, 255)
							s.text.Text = string.format("[CHEST] %dm", math.floor(dist))
							s.text.Position = Vector2.new(sp.X, sp.Y)
							s.text.Visible = true
						end
					end
				end
			end
		end
	end

	if Config.IslandESP and locFolder then
		for _, c in ipairs(locFolder:GetChildren()) do
			if c:IsA("BasePart") and not c.Name:find("Festive") then
				local sp, onScreen = Camera:WorldToViewportPoint(c.Position)
				if onScreen and sp.Z > 0 then
					idx += 1
					local s = getSlot(idx)
					local dist = (c.Position - myPos).Magnitude
					s.text.Color = Color3.fromRGB(140, 255, 160)
					s.text.Text = string.format("%s (%dm)", c.Name, math.floor(dist))
					s.text.Position = Vector2.new(sp.X, sp.Y)
					s.text.Visible = true
				end
			end
		end
	end

	if Config.SeaEventESP then
		for _, name in ipairs({ "MirageIsland", "KitsuneIsland", "FrozenDimension", "Prehistoric Island" }) do
			local obj = workspace.Map:FindFirstChild(name) or (locFolder and locFolder:FindFirstChild(name))
			if obj then
				local pos = obj:IsA("Model") and obj:GetPivot().Position or obj.Position
				local sp, onScreen = Camera:WorldToViewportPoint(pos)
				if onScreen and sp.Z > 0 then
					idx += 1
					local s = getSlot(idx)
					local dist = (pos - myPos).Magnitude
					s.text.Color = Color3.fromRGB(0, 255, 255)
					s.text.Text = string.format("[EVENT] %s (%dm)", name, math.floor(dist))
					s.text.Position = Vector2.new(sp.X, sp.Y)
					s.text.Visible = true
				end
			end
		end
		local sbFolder = workspace:FindFirstChild("SeaBeasts")
		if sbFolder then
			for _, sb in ipairs(sbFolder:GetChildren()) do
				local pos = sb:IsA("Model") and sb:GetPivot().Position or nil
				if pos then
					local sp, onScreen = Camera:WorldToViewportPoint(pos)
					if onScreen and sp.Z > 0 then
						idx += 1
						local s = getSlot(idx)
						local dist = (pos - myPos).Magnitude
						s.text.Color = Color3.fromRGB(255, 80, 200)
						s.text.Text = string.format("[SEA BEAST] %s (%dm)", sb.Name, math.floor(dist))
						s.text.Position = Vector2.new(sp.X, sp.Y)
						s.text.Visible = true
					end
				end
			end
		end
	end

	if Config.EnemyESP then
		local enemies = workspace:FindFirstChild("Enemies")
		if enemies then
			for _, mob in ipairs(enemies:GetChildren()) do
				local mHrp = mob:FindFirstChild("HumanoidRootPart")
				local mHum = mob:FindFirstChildOfClass("Humanoid")
				if mHrp and mHum and mHum.Health > 0 then
					local sp, onScreen = Camera:WorldToViewportPoint(mHrp.Position)
					if onScreen and sp.Z > 0 then
						idx += 1
						local s = getSlot(idx)
						local dist = (mHrp.Position - myPos).Magnitude
						s.text.Color = Color3.fromRGB(255, 165, 80)
						s.text.Text = string.format("%s (%dm)", mob.Name, math.floor(dist))
						s.text.Position = Vector2.new(sp.X, sp.Y)
						s.text.Visible = true
					end
				end
			end
		end
	end
end)

WindUI:Notify({
	Title = "Blox Fruits Hub Loaded",
	Content = "RightShift: Menu | µ / F2: Free Mouse",
	Duration = 4,
	Icon = "check",
})

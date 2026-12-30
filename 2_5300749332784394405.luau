local getgenv = getgenv or function()
	return _G
end
local StarterGui = game:GetService("StarterGui")

local function safeNotifyCore(title, text, duration)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 5
		})
	end)
end

local function safeHttpGet(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(res) == "string" and res ~= "" then
		return res
	end
	local req = request or http_request or (syn and syn.request) or (http and http.request)
	if req then
		local ok2, resp = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(resp) == "table" and type(resp.Body) == "string" and resp.Body ~= "" then
			return resp.Body
		end
	end
	return nil
end

local function safeLoadUrl(url, label)
	local body = safeHttpGet(url)
	if not body then
		warn("[RuHub] Failed to fetch " .. (label or url))
		return nil
	end
	local fn, err = loadstring(body)
	if not fn then
		warn("[RuHub] Failed to compile " .. (label or url) .. ": " .. tostring(err))
		return nil
	end
	local ok, ret = pcall(fn)
	if not ok then
		warn("[RuHub] Runtime error in " .. (label or url) .. ": " .. tostring(ret))
		return nil
	end
	return ret
end

local function safeCopyClipboard(text)
	local clipFn = setclipboard or toclipboard or set_clipboard or writeclipboard
	if clipFn then
		local ok = pcall(clipFn, text)
		if ok then
			return true
		end
	end
	return false
end

local function findChildPath(root, ...)
	local cur = root
	local parts = { ... }
	for i = 1, #parts do
		if not cur then
			return nil
		end
		cur = cur:FindFirstChild(parts[i])
	end
	return cur
end

local function disableTweenAlign(objName)
	local follow = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", objName, "Object", "FollowThisPart")
	if not follow then
		return
	end
	local alignPos = follow:FindFirstChild("AlignPosition")
	local alignOri = follow:FindFirstChild("AlignOrientation")
	if alignPos then
		alignPos.Enabled = false
	end
	if alignOri then
		alignOri.Enabled = false
	end
end

local function waitChildPath(root, timeout, ...)
	local cur = root
	local parts = { ... }
	for i = 1, #parts do
		if not cur then
			return nil
		end
		cur = cur:FindFirstChild(parts[i]) or cur:WaitForChild(parts[i], timeout or 10)
	end
	return cur
end

if getgenv().RUHUB_RUNNING then
	safeNotifyCore("Error!", "RuHub is already running!", 5)
	return
end
if game.PlaceId ~= 6961824067 then
	safeNotifyCore("Wrong Game!", "This Script is meant for the game Ftap", 5)
	return
end

getgenv().RUHUB_RUNNING = true

local env = getgenv()
local existingSettings = type(env.RuHubSettings) == "table" and env.RuHubSettings or {}
env.RuHubSettings = {
	UnlockMouse = existingSettings.UnlockMouse == true,
	LoadLastConfig = existingSettings.LoadLastConfig == true,
	RemoveEndGrabEarly = existingSettings.RemoveEndGrabEarly == true
}

Players = game:GetService("Players")
ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedFirst = game:GetService("ReplicatedFirst")
UserInputService = game:GetService("UserInputService")
Debris = game:GetService("Debris")
RunService = game:GetService("RunService")
WorkspaceService = game:GetService("Workspace")
Lighting = game:GetService("Lighting")
Terrain = workspace:FindFirstChildOfClass("Terrain")
Stats = game:GetService("Stats")
TweenService = game:GetService("TweenService")

Rayfield = safeLoadUrl("https://gitlab.com/cooldawg123moo/rufield/-/raw/main/FixedRayfield.lua", "FixedRayfield")
if not Rayfield then
	getgenv().RUHUB_RUNNING = nil
	safeNotifyCore("RuHub Error", "Failed to load UI library (FixedRayfield).", 6)
	return
end

LocalPlayer = Players.LocalPlayer
ExtendType = "Computer"
ExtendEnabled = true
ExtendSpeed = 10
LineDistance = 30
ThrowPower = 500
KillGrab = false
GrabParts = WorkspaceService:FindFirstChild("GrabParts")
InvisLine = false
SetNetworkOwner = waitChildPath(ReplicatedStorage, 15, "GrabEvents", "SetNetworkOwner")
DestroyGrabLine = waitChildPath(ReplicatedStorage, 15, "GrabEvents", "DestroyGrabLine")
RagdollRemote = waitChildPath(ReplicatedStorage, 15, "CharacterEvents", "RagdollRemote")
SendToPrisonGrab = false
LGPlayer = nil
NoclipGrab = false
ESP = false
ESPType = { "Highlight" }
CurrentCamera = workspace.CurrentCamera
Camera = WorkspaceService.CurrentCamera
SpawnedInToys = WorkspaceService:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 15)
Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
Humanoid = Character:WaitForChild("Humanoid")
HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
ExtinguishPart = findChildPath(WorkspaceService, "Map", "FactoryIsland", "PoisonContainer", "ExtinguishPart")
AntiBurn = nil
SpawnToy = waitChildPath(ReplicatedStorage, 15, "MenuToys", "SpawnToyRemoteFunction")
DestroyToy = waitChildPath(ReplicatedStorage, 15, "MenuToys", "DestroyToy")
ANO = false
ANOConn = nil
ESPConn = {}
AntiLoop = false
FreeFF = false
TPPlayer = nil
LoopTPConn = nil
PerGrabConn = nil
ActiveGM = nil
CameraPart = nil
PerspectiveGrab = false
PerspectiveSpeed = 1
UnescGrab = false
UnEscTracked = {}
SelectedPTC = "Pink House"
AutoClaimPlot = false
ClaimingPlot = false
RefreshingPlot = false
LastClaimed = 0
RealisticFirstPerson = false
RFPSave = {}
AntiSnowBallConn = nil

if getgenv().RuHubSettings.RemoveEndGrabEarly then
	EndGrabEarly = ReplicatedStorage:WaitForChild("GrabEvents"):FindFirstChild("EndGrabEarly")

	if EndGrabEarly then
		do
			local clonedPart = EndGrabEarly:Clone()

			EndGrabEarly:Destroy()
			clonedPart.Parent = ReplicatedStorage:WaitForChild("GrabEvents")
		end

	end
end
if getgenv().RuHubSettings.UnlockMouse then
	Rayfield:Notify({
		Title = "Welcome to RuHub!",
		Content = "Your mouse is currently unlocked, press M to close UI/relock it!",
		Duration = 15
	})
else
	Rayfield:Notify({
		Title = "Welcome to RuHub!",
		Content = "Have fun using the script :D",
		Duration = 15
	})
end
LocalPlayer.CharacterAdded:Connect(function(character)
	Character = character
	HumanoidRootPart = character:WaitForChild("HumanoidRootPart")
	Humanoid = character:WaitForChild("Humanoid")
end)
SetNetworkOwnerF = function(part)
	if part and part.Parent and SetNetworkOwner then
		SetNetworkOwner:FireServer(part, part.CFrame)
	end
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = WorkspaceService.CurrentCamera
end)
GetPlayerInPlot = function()
	local PlotItems = workspace:FindFirstChild("PlotItems")

	if not PlotItems then
		return false
	end

	local PlayersInPlots = PlotItems:FindFirstChild("PlayersInPlots")

	if PlayersInPlots then
		return PlayersInPlots:FindFirstChild(LocalPlayer.Name) ~= nil
	end

	return false
end
RunService.Heartbeat:Connect(function()
	if not SpawnedInToys then
		return
	end
	for _, descendant in ipairs(SpawnedInToys:GetDescendants()) do
		if descendant.Name == "ESP_Sticky" and descendant.Parent and descendant.Parent.Name == "AntiKickShuriken" then
			descendant:Destroy()
		end
	end
end)
workspace.ChildAdded:Connect(function(addedChild)
	if not addedChild or addedChild.Name ~= "GrabParts" then
		return
	end
	local foundGrabParts = {}

	for _, child in ipairs(workspace:GetChildren()) do
		if child.Name == "GrabParts" then
			foundGrabParts[#foundGrabParts + 1] = child
		end
	end

	if #foundGrabParts > 1 then
		for _, v in ipairs(foundGrabParts) do
			v:Destroy()
		end
	end
end)
AntiWeirdPhysicIG = function(obj)
	local LeftDetector = obj:FindFirstChild("LeftDetector")

	if not LeftDetector then
		return
	end

	local LeftAlignOrientation = LeftDetector:FindFirstChild("LeftAlignOrientation")

	if not LeftAlignOrientation then
		return
	end

	task.defer(function()
		pcall(function()
			LeftAlignOrientation.RigidityEnabled = false
			LeftAlignOrientation.MaxTorque = 1
		end)
	end)
end
game:GetService("Workspace").DescendantAdded:Connect(function(descendant)
	if descendant.Name == "CreatureBlobman" then
		AntiWeirdPhysicIG(descendant)
	end

	if descendant.Name == "LeftAlignOrientation" and descendant.Parent and descendant.Parent.Name == "LeftDetector" and descendant.Parent.Parent and descendant.Parent.Parent.Name == "CreatureBlobman" then
		task.defer(function()
			pcall(function()
				descendant.RigidityEnabled = false
				descendant.MaxTorque = 1
			end)
		end)
	end
end)
for _, item in ipairs(WorkspaceService:GetDescendants()) do
	if item.Name == "CreatureBlobman" then
		AntiWeirdPhysicIG(item)
	end
end
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)
Admins = {}

local function fetchAdminsList()
	local result = safeHttpGet("https://gitlab.com/test7192010/rutestfinal/-/raw/main/RayfieldIcons.txt")
	local ok = result ~= nil

	if not ok or not result then
		return
	end

	Admins = {}

	for match in string.gmatch(result, "[^\r\n]+") do
		local trimmedStr = match:gsub("^%s+", ""):gsub("%s+$", "")

		if trimmedStr ~= "" then
			Admins[string.lower(trimmedStr)] = true
		end
	end
end

fetchAdminsList()

local function isListedAdmin(param)
	return param and Admins[string.lower(param.Name)] == true
end

SuperAdmins = {}

local function fetchSuperAdminsList()
	local result = safeHttpGet("https://gitlab.com/test7192010/rutestfinal/-/raw/main/RayfieldAnalytics.txt")
	local ok = result ~= nil

	if not ok or not result then
		return
	end

	SuperAdmins = {}

	for match in string.gmatch(result, "[^\r\n]+") do
		local trimmedStr = match:gsub("^%s+", ""):gsub("%s+$", "")

		if trimmedStr ~= "" then
			SuperAdmins[string.lower(trimmedStr)] = true
		end
	end
end

fetchSuperAdminsList()

local isAdminCached = isListedAdmin

do
	IsSuperAdmin = function(param)
		return param and SuperAdmins[string.lower(param.Name)] == true
	end
	isRegularAdmin = function(param)
		if IsSuperAdmin(param) then
			return false
		end

		return isAdminCached(param)
	end
end

CheckForAdminsInServer = function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer then
			continue
		end

		if IsSuperAdmin(player) then
			return "superadmin", player
		end

		if isRegularAdmin(player) then
			return "admin", player
		end
	end

	return nil, nil
end
CanRunDestructiveFeatures = function()
	if IsSuperAdmin(LocalPlayer) then
		return true, nil
	end

	local adminFound, item = CheckForAdminsInServer()

	if isRegularAdmin(LocalPlayer) then
		if adminFound == "superadmin" then
			return false, item
		end

		return true, nil
	end

	if adminFound then
		return false, item
	end

	return true, nil
end
FormatPlayerDisplay = function(targetPlayer)
	return targetPlayer.DisplayName .. " (" .. targetPlayer.Name .. ")"
end

do
	local function parseTargetPlayer(param)
		return isRegularAdmin(param) or IsSuperAdmin(param)
	end

	GetNonAdminOptions = function()
		local list = {}

		for _, player in pairs(Players:GetPlayers()) do
			if not (player == LocalPlayer or parseTargetPlayer(player)) then
				table.insert(list, FormatPlayerDisplay(player))
			end
		end

		return list
	end
end

ExtractUsername = function(enabled)
	if enabled then
		return enabled:match("%((.-)%)")
	end

	return nil
end
NotifiedAdmins = {}
AdminSignalUsers = {}
AdminSelectedUsers = {}
OtherAdminSignal = {}
AdminDD = nil

local activeSignalAnims = {}

local function playSignalAnimation(param)
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local Animator = humanoid and humanoid:FindFirstChildOfClass("Animator")

	if not Animator then
		return
	end

	local item = activeSignalAnims[param]

	if item then
		pcall(function()
			item:Stop(0)
			item:Destroy()
		end)
		activeSignalAnims[param] = nil
	end

	local Animation = Instance.new("Animation")

	Animation.AnimationId = "rbxassetid://" .. param
	pcall(function()
		local animTrack = Animator:LoadAnimation(Animation)

		activeSignalAnims[param] = animTrack
		animTrack.Priority = Enum.AnimationPriority.Core
		animTrack:Play(0, 0.001, 1)
		task.delay(1.5, function()
			if animTrack then
				pcall(function()
					animTrack:Stop(0)
					animTrack:Destroy()
				end)

				if activeSignalAnims[param] == animTrack then
					activeSignalAnims[param] = nil
				end
			end
		end)
	end)
	Animation:Destroy()
end

do
	SendRuHubSignal = function()
		playSignalAnimation("999999999999999999999999999999999999999999999" .. tostring(LocalPlayer.UserId))
	end
	SendAdminSignal = function()
		playSignalAnimation("111111111111111111111111111111111111111111" .. tostring(LocalPlayer.UserId))
	end
	GetAdminSignalUsers = function()
		local adminDisplayList = {}

		for k in pairs(AdminSignalUsers) do
			if k and k.Parent and not (k == LocalPlayer or IsSuperAdmin(k)) then
				table.insert(adminDisplayList, FormatPlayerDisplay(k))
			end
		end

		return adminDisplayList
	end
	GetSuperAdminUsers = function()
		local superAdminList = {}
		local seenAdminNames = {}

		for k in pairs(AdminSignalUsers) do
			if not k or not k.Parent then
				AdminSignalUsers[k] = nil
			end
		end

		for k in pairs(OtherAdminSignal) do
			if not k or not k.Parent then
				OtherAdminSignal[k] = nil
			end
		end

		for k in pairs(AdminSignalUsers) do
			if k and k.Parent and k ~= LocalPlayer and not IsSuperAdmin(k) and not seenAdminNames[k.Name] then
				seenAdminNames[k.Name] = true
				table.insert(superAdminList, FormatPlayerDisplay(k))
			end
		end

		for k in pairs(OtherAdminSignal) do
			if k and k.Parent and k ~= LocalPlayer and not IsSuperAdmin(k) and not seenAdminNames[k.Name] then
				seenAdminNames[k.Name] = true
				table.insert(superAdminList, FormatPlayerDisplay(k))
			end
		end

		return superAdminList
	end
	RefreshAdminDD = function()
		if AdminDD then
			if IsSuperAdmin(LocalPlayer) then
				AdminDD:Refresh(GetSuperAdminUsers(), true)
			else
				AdminDD:Refresh(GetAdminSignalUsers(), true)
			end
		end
	end
	PlayAdminCommand = function(param, targetPlayer)
		if not targetPlayer then
			return
		end

		playSignalAnimation(param .. tostring(targetPlayer.UserId))
	end
end

do
	local function isNonSuperAdmin(param)
		return param and not IsSuperAdmin(param)
	end

	SetupAdminMonitor = function(param)
		if param == LocalPlayer then
			return
		end

		if isRegularAdmin(param) and not NotifiedAdmins[param.Name] then
			NotifiedAdmins[param.Name] = true
			Rayfield:Notify({
				Title = "RuHub Admin",
				Content = param.Name .. " is in your server.",
				Duration = 8
			})
		elseif IsSuperAdmin(param) then
			NotifiedAdmins[param.Name] = true
			Rayfield:Notify({
				Title = "RuHub Owner",
				Content = param.Name .. " is in your server.",
				Duration = 8
			})
		end

		local function watchAdminAnimations(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			local Animator = humanoid and humanoid:WaitForChild("Animator", 10)

			if not Animator then
				return
			end

			Animator.AnimationPlayed:Connect(function(animTrack)
				local match = (animTrack.Animation and animTrack.Animation.AnimationId or ""):match("%d+")

				if not match then
					return
				end

				if isRegularAdmin(param) and not isRegularAdmin(LocalPlayer) and not IsSuperAdmin(LocalPlayer) then
					if match:sub(1, 45) == "777777777777777777777777777777777777777777778" and match:sub(46) == tostring(LocalPlayer.UserId) then
						Rayfield:Notify({
							Title = "Admin Command",
							Content = param.Name .. " brought you.",
							Duration = 10
						})

						local localChar = LocalPlayer.Character
						local targetChar = param.Character

						if localChar and targetChar and localChar:FindFirstChild("HumanoidRootPart") and targetChar:FindFirstChild("HumanoidRootPart") then
							localChar.HumanoidRootPart.CFrame = targetChar.HumanoidRootPart.CFrame
						end
					elseif match:sub(1, 43) == "8888888888888888888888888888888888888888888" and match:sub(44) == tostring(LocalPlayer.UserId) then
						Rayfield:Notify({
							Title = "Admin Command",
							Content = param.Name .. " kicked you.",
							Duration = 10
						})
						if LocalPlayer.Character then
							LocalPlayer.Character:Destroy()
						end
						task.wait(3)
						if not pcall(function()
							game:Shutdown()
						end) then
							LocalPlayer:Kick("Kicked by RuHub Admin")
						end
					end
				end

				if IsSuperAdmin(param) and match:sub(1, 38) == "68686868686868686868686868686868686868" and match:sub(39) == tostring(LocalPlayer.UserId) and isNonSuperAdmin(LocalPlayer) then
					Rayfield:Notify({
						Title = "Super Admin",
						Content = param.Name .. " brought you.",
						Duration = 10
					})

					local localChar = LocalPlayer.Character
					local targetChar = param.Character

					if localChar and targetChar and localChar:FindFirstChild("HumanoidRootPart") and targetChar:FindFirstChild("HumanoidRootPart") then
						localChar.HumanoidRootPart.CFrame = targetChar.HumanoidRootPart.CFrame
					end
				end

				if IsSuperAdmin(param) and match:sub(1, 36) == "676767676767676767676767676767676767" and match:sub(37) == tostring(LocalPlayer.UserId) and isNonSuperAdmin(LocalPlayer) then
					Rayfield:Notify({
						Title = "Super Admin",
						Content = param.Name .. " kicked you",
						Duration = 10
					})
					if LocalPlayer.Character then
						LocalPlayer.Character:Destroy()
					end
					task.wait(3)
					if not pcall(function()
						game:Shutdown()
					end) then
						LocalPlayer:Kick("Kicked by RuHub Super Admin")
					end
				end

				if match:sub(1, 45) == "999999999999999999999999999999999999999999999" then
					AdminSignalUsers[param] = true
					RefreshAdminDD()

					if param ~= LocalPlayer and not NotifiedAdmins[param.Name .. "_RuHub"] and (not isRegularAdmin(LocalPlayer) and not IsSuperAdmin(LocalPlayer) and not isRegularAdmin(param) and not IsSuperAdmin(param) or isRegularAdmin(LocalPlayer) and not isRegularAdmin(param) and not IsSuperAdmin(param) or IsSuperAdmin(LocalPlayer) and not IsSuperAdmin(param)) then
						NotifiedAdmins[param.Name .. "_RuHub"] = true
						Rayfield:Notify({
							Title = "RuHub User",
							Content = param.Name .. " is using RuHub.",
							Duration = 8
						})
					end
				end

				if match:sub(1, 42) == "111111111111111111111111111111111111111111" then
					OtherAdminSignal[param] = true
					RefreshAdminDD()

					if param ~= LocalPlayer and not NotifiedAdmins[param.Name .. "_RuHub"] and (not isRegularAdmin(LocalPlayer) and not IsSuperAdmin(LocalPlayer) and not isRegularAdmin(param) and not IsSuperAdmin(param) or isRegularAdmin(LocalPlayer) and not isRegularAdmin(param) and not IsSuperAdmin(param) or IsSuperAdmin(LocalPlayer) and not IsSuperAdmin(param)) then
						NotifiedAdmins[param.Name .. "_RuHub"] = true
						Rayfield:Notify({
							Title = "RuHub User",
							Content = param.Name .. " is using RuHub.",
							Duration = 8
						})
					end
				end
			end)
		end

		if param.Character then
			task.spawn(watchAdminAnimations, param.Character)
		end

		param.CharacterAdded:Connect(watchAdminAnimations)
	end
end

for _, item in ipairs(Players:GetPlayers()) do
	SetupAdminMonitor(item)
end
Players.PlayerAdded:Connect(SetupAdminMonitor)
Players.PlayerRemoving:Connect(function(player)
	NotifiedAdmins[player.Name] = nil
	NotifiedAdmins[player.Name .. "_RuHub"] = nil
	AdminSignalUsers[player] = nil
	OtherAdminSignal[player] = nil

	for i = #AdminSelectedUsers, 1, -1 do
		if AdminSelectedUsers[i] == player then
			table.remove(AdminSelectedUsers, i)
		end
	end

	RefreshAdminDD()
end)
task.spawn(function()
	while task.wait(5) do
		if IsSuperAdmin(LocalPlayer) or isRegularAdmin(LocalPlayer) then
			SendAdminSignal()
		else
			SendRuHubSignal()
		end
	end
end)
MasslessGrabSave = {}

if WorkspaceService:FindFirstChild("GrabParts") then
	if WorkspaceService.GrabParts:FindFirstChild("DragPart") then
		if WorkspaceService.GrabParts.DragPart:FindFirstChild("AlignPosition") then
			MasslessGrabSave.MaxForce = WorkspaceService.GrabParts.DragPart.AlignPosition.MaxForce
			MasslessGrabSave.MaxVelocity = WorkspaceService.GrabParts.DragPart.AlignPosition.MaxVelocity
			MasslessGrabSave.Responsiveness = WorkspaceService.GrabParts.DragPart.AlignPosition.Responsiveness
		end
		if WorkspaceService.GrabParts.DragPart:FindFirstChild("AlignOrientation") then
			MasslessGrabSave.MaxTorque = WorkspaceService.GrabParts.DragPart.AlignOrientation.MaxTorque
			MasslessGrabSave.MaxAngularVelocity = WorkspaceService.GrabParts.DragPart.AlignOrientation.MaxAngularVelocity
			MasslessGrabSave.OriResponsiveness = WorkspaceService.GrabParts.DragPart.AlignOrientation.Responsiveness
		end
	end
end
local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
if playerGui then
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Parent = playerGui
	task.wait(0.5)

	local ImageLabel = Instance.new("ImageLabel")
	ImageLabel.Parent = ScreenGui
	ImageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	ImageLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
	ImageLabel.Size = UDim2.new(0, 600, 0, 350)
	ImageLabel.BackgroundTransparency = 1
	ImageLabel.Image = "rbxassetid://129134144644880"
	task.wait(2.5)
	ScreenGui:Destroy()
end

Window = Rayfield:CreateWindow({
	Name = "RuHub FTAP [CRACKED]",
	Icon = 0,
	LoadingTitle = "RuHub",
	LoadingSubtitle = "by rurur123 on discord!",
	ShowText = "RuHub",
	Theme = "Tatsumaki",
	ToggleUIKeybind = "M",
	ConfigurationSaving = {
		Enabled = true,
		FolderName = "RuHubConfig",
		FileName = "Saved"
	},
	Discord = {
		Enabled = false,
		Invite = "T9baH5j9NU",
		RememberJoins = false
	},
	KeySystem = false,
	KeySettings = {
		Title = "Untitled",
		Subtitle = "Key System",
		Note = "No method of obtaining the key is provided",
		FileName = "Key",
		SaveKey = true,
		GrabKeyFromSite = false,
		Key = { "Hello" }
	}
})
ResetGLine = function()
	if inpconncfr then
		inpconncfr:Disconnect()
		inpconncfr = nil
	end

	if cachconnfr then
		cachconnfr:Disconnect()
		cachconnfr = nil
	end

	if extcon then
		extcon:Disconnect()
		extcon = nil
	end

	if retcon then
		retcon:Disconnect()
		retcon = nil
	end

	if GrabParts then
		local DragPart1 = GrabParts:FindFirstChild("DragPart1")

		if DragPart1 then
			DragPart1:Destroy()
		end

		local DragPart = GrabParts:FindFirstChild("DragPart")

		if DragPart then
			DragPart.AlignPosition.Enabled = true
		end
	end

	LineDistance = 11

	if extendbuttongui then
		extendbuttongui:Destroy()
		extendbuttongui = nil
	end
end
CreateGLine = function()
	if not LocalPlayer.Character then
		return
	end

	LocalPlayer.Character:WaitForChild("HumanoidRootPart")
	UserInputService:GetLastInputType()

	if LocalPlayer.PlayerGui:FindFirstChild("ContextActionGui") then
		ExtendType = "Mobile"
	else
		ExtendType = "Computer"
	end

	if ExtendType == "Computer" then
		inpconncfr = UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseWheel and ExtendEnabled then
				local grabParts = workspace:FindFirstChild("GrabParts")

				if not grabParts or not grabParts:FindFirstChild("GrabPart") then
					return
				end

				LineDistance = math.max(3, LineDistance + input.Position.Z * (ExtendSpeed / 5))
			end
		end)
	elseif ExtendType == "Mobile" then
		extendbuttongui = Instance.new("ScreenGui", LocalPlayer.PlayerGui)
		extendbuttongui.ResetOnSpawn = false
		extbut = Instance.new("TextButton", extendbuttongui)
		extbut.Size = UDim2.new(0, 70, 0, 70)
		extbut.Position = UDim2.new(0.05, 0, 0.3, 0)
		extbut.Text = "↑"
		extbut.BackgroundColor3 = Color3.fromRGB(70, 100, 150)
		extbut.TextColor3 = Color3.fromRGB(255, 255, 255)
		extbut.Font = Enum.Font.GothamBold
		extbut.TextSize = 28
		Instance.new("UICorner", extbut).CornerRadius = UDim.new(1, 0)

		local UIStroke = Instance.new("UIStroke", extbut)

		UIStroke.Color = Color3.fromRGB(30, 60, 100)
		UIStroke.Thickness = 3
		Instance.new("UIGradient", extbut).Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 120, 170)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 80, 130))
		})

		local UIStroke2 = Instance.new("UIStroke", extbut)

		UIStroke2.Color = Color3.fromRGB(0, 0, 0)
		UIStroke2.Thickness = 2
		UIStroke2.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		retbut = Instance.new("TextButton", extendbuttongui)
		retbut.Size = UDim2.new(0, 70, 0, 70)
		retbut.Position = UDim2.new(0.05, 0, 0.45, 0)
		retbut.Text = "↓"
		retbut.BackgroundColor3 = Color3.fromRGB(70, 100, 150)
		retbut.TextColor3 = Color3.fromRGB(255, 255, 255)
		retbut.Font = Enum.Font.GothamBold
		retbut.TextSize = 28
		Instance.new("UICorner", retbut).CornerRadius = UDim.new(1, 0)

		local UIStroke3 = Instance.new("UIStroke", retbut)

		UIStroke3.Color = Color3.fromRGB(30, 60, 100)
		UIStroke3.Thickness = 3
		Instance.new("UIGradient", retbut).Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 120, 170)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 80, 130))
		})

		local UIStroke4 = Instance.new("UIStroke", retbut)

		UIStroke4.Color = Color3.fromRGB(0, 0, 0)
		UIStroke4.Thickness = 2
		UIStroke4.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		extbut.MouseButton1Down:Connect(function()
			local grabParts = workspace:FindFirstChild("GrabParts")

			if not grabParts or not grabParts:FindFirstChild("GrabPart") then
				return
			end

			if ExtendEnabled and not extcon then
				extcon = RunService.Heartbeat:Connect(function()
					LineDistance = math.max(3, LineDistance + ExtendSpeed)
				end)
			end
		end)
		extbut.MouseButton1Up:Connect(function()
			if extcon then
				extcon:Disconnect()
				extcon = nil
			end
		end)
		retbut.MouseButton1Down:Connect(function()
			local grabParts = workspace:FindFirstChild("GrabParts")

			if not grabParts or not grabParts:FindFirstChild("GrabPart") then
				return
			end

			if ExtendEnabled and not retcon then
				retcon = RunService.Heartbeat:Connect(function()
					LineDistance = math.max(3, LineDistance - ExtendSpeed)
				end)
			end
		end)
		retbut.MouseButton1Up:Connect(function()
			if retcon then
				retcon:Disconnect()
				retcon = nil
			end
		end)
	end

	cachconnfr = WorkspaceService.ChildAdded:Connect(function(child)
		if child.Name == "GrabParts" and child:IsA("Model") and ExtendEnabled then
			local item = child

			item:WaitForChild("GrabPart")
			item:WaitForChild("DragPart")
			LineDistance = math.max(3, (item.DragPart.Position - WorkspaceService.CurrentCamera.CFrame.Position).Magnitude)

			local clonedPart = item.DragPart:Clone()

			clonedPart.Name = "DragPart1"
			clonedPart.AlignPosition.Attachment1 = clonedPart.DragAttach
			clonedPart.Parent = item
			clonedPart.AlignOrientation.Enabled = false
			item.DragPart.AlignPosition.Enabled = false
			task.spawn(function()
				while item.Parent and ExtendEnabled do
					clonedPart.Position = WorkspaceService.CurrentCamera.CFrame.Position + WorkspaceService.CurrentCamera.CFrame.LookVector * LineDistance
					task.wait()
				end

				if clonedPart and clonedPart.Parent then
					clonedPart:Destroy()
				end
			end)
		end
	end)
end
EnableMasslessGrab = function()
	MasslessGrab = RunService.Heartbeat:Connect(function()
		local grabParts = WorkspaceService:FindFirstChild("GrabParts")

		if grabParts and grabParts:FindFirstChild("DragPart") then
			if grabParts.DragPart:FindFirstChild("AlignPosition") then
				grabParts.DragPart.AlignPosition.MaxForce = math.huge
				grabParts.DragPart.AlignPosition.MaxVelocity = math.huge
				grabParts.DragPart.AlignPosition.Responsiveness = 200
			end

			if grabParts.DragPart:FindFirstChild("AlignOrientation") then
				grabParts.DragPart.AlignOrientation.MaxTorque = math.huge
				grabParts.DragPart.AlignOrientation.MaxAngularVelocity = math.huge
				grabParts.DragPart.AlignOrientation.Responsiveness = 200
			end
		end
	end)
end
DisableMasslessGrab = function()
	if MasslessGrab then
		MasslessGrab:Disconnect()
		MasslessGrab = nil
	end

	local grabParts = WorkspaceService:FindFirstChild("GrabParts")

	if grabParts and grabParts:FindFirstChild("DragPart") then
		if grabParts.DragPart:FindFirstChild("AlignPosition") then
			grabParts.DragPart.AlignPosition.MaxForce = MasslessGrabSave.MaxForce
			grabParts.DragPart.AlignPosition.MaxVelocity = MasslessGrabSave.MaxVelocity
			grabParts.DragPart.AlignPosition.Responsiveness = MasslessGrabSave.Responsiveness
		end

		if grabParts.DragPart:FindFirstChild("AlignOrientation") then
			grabParts.DragPart.AlignOrientation.MaxTorque = MasslessGrabSave.MaxTorque
			grabParts.DragPart.AlignOrientation.MaxAngularVelocity = MasslessGrabSave.MaxAngularVelocity
			grabParts.DragPart.AlignOrientation.Responsiveness = MasslessGrabSave.OriResponsiveness
		end
	end
end
RunService.Heartbeat:Connect(function()
	if not SendToPrisonGrab then
		LGPlayer = nil

		return
	end

	local GrabPart = workspace:FindFirstChild("GrabParts") and workspace.GrabParts:FindFirstChild("GrabPart")
	local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
	local Parent = WeldConstraint and WeldConstraint.Part1 and WeldConstraint.Part1.Parent
	local playerFromCharacter = Parent and game:GetService("Players"):GetPlayerFromCharacter(Parent)
	local ok = not playerFromCharacter

	if not ok then
		ok = playerFromCharacter == game:GetService("Players").LocalPlayer or playerFromCharacter == LGPlayer
	end

	if ok then
		if not playerFromCharacter then
			LGPlayer = nil
		end
	else
		LGPlayer = playerFromCharacter

		if Parent:FindFirstChild("HumanoidRootPart") then
			task.wait(0.2)

			local targetHrp = Parent.HumanoidRootPart

			game:GetService("ReplicatedStorage"):WaitForChild("GrabEvents"):WaitForChild("SetNetworkOwner"):FireServer(targetHrp, targetHrp.CFrame)
			task.wait(0.3)

			for _, child in pairs(Parent:GetChildren()) do
				if child:IsA("BasePart") then
					child.CanCollide = false
				end
			end

			targetHrp.Velocity = Vector3.new(0, 0, 0)
			targetHrp.CFrame = CFrame.new(189, -7, -565)
			task.wait(0.2)

			for _, child in pairs(Parent:GetChildren()) do
				if child:IsA("BasePart") then
					child.CanCollide = true
				end
			end

			DestroyGrabLine:FireServer(targetHrp)
		end
	end
end)
CrazyGrab = function()
	local GrabPart = workspace:FindFirstChild("GrabParts") and workspace.GrabParts:FindFirstChild("GrabPart")
	local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
	local Parent = WeldConstraint and WeldConstraint.Part1 and WeldConstraint.Part1.Parent
	local playerFromCharacter = Parent and game:GetService("Players"):GetPlayerFromCharacter(Parent)

	if playerFromCharacter then
		if playerFromCharacter ~= game:GetService("Players").LocalPlayer then
			if not Parent:FindFirstChild("HumanoidRootPart") then
				return
			end

			Parent.HumanoidRootPart.CFrame = CFrame.new(math.random(-1000, 1000), 250, math.random(-1000, 1000))
			Parent.HumanoidRootPart.Velocity = Vector3.new(0, 0, 0)

			return
		end
	end
end
NoclipGrabConn = nil
SavedNCGCollide = {}
RunService.Heartbeat:Connect(function()
	if NoclipGrab then
		if NoclipGrabConn then
			return
		end

		NoclipGrabConn = RunService.Heartbeat:Connect(function()
			local _ = pcall(function()
				local GrabPart = workspace:FindFirstChild("GrabParts") and workspace.GrabParts:FindFirstChild("GrabPart")
				local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
				local Parent = WeldConstraint and WeldConstraint.Part1 and WeldConstraint.Part1.Parent

				if not Parent then
					for k, v in pairs(SavedNCGCollide) do
						if k and k.Parent then
							k.CanCollide = v
						end
					end

					SavedNCGCollide = {}

					return
				end

				if game:GetService("Players"):GetPlayerFromCharacter(Parent) then
					return
				end

				if not Parent:FindFirstChild("SoundPart") then
					return
				end

				for _, child in pairs(Parent:GetChildren()) do
					if child:IsA("BasePart") then
						if SavedNCGCollide[child] == nil then
							SavedNCGCollide[child] = child.CanCollide
						end

						child.CanCollide = false
					end
				end
			end)
		end)

		return
	end

	if NoclipGrabConn then
		NoclipGrabConn:Disconnect()
		NoclipGrabConn = nil

		for k, v in pairs(SavedNCGCollide) do
			if k and k.Parent then
				k.CanCollide = v
			end
		end

		SavedNCGCollide = {}
	end
end)

do
	FreeGPGucci = false
	local gamepassEvents = findChildPath(ReplicatedStorage, "GamepassEvents")
	local menuToys = findChildPath(ReplicatedStorage, "MenuToys")
	FurtherReachBoughtNotifier = gamepassEvents and gamepassEvents:FindFirstChild("FurtherReachBoughtNotifier")
	LimitedTimeToyEvent = menuToys and menuToys:FindFirstChild("LimitedTimeToyEvent")
	FreeGP = function()
		FreeGPGucci = true

		local FartherReach = LocalPlayer:FindFirstChild("FartherReach")

		if FartherReach and not FartherReach:GetAttribute("FakeFR") then
			return
		end

		if FartherReach and FartherReach:GetAttribute("FakeFR") then
			FartherReach:Destroy()
		end

		local BoolValue = Instance.new("BoolValue")
		BoolValue.Name = "FartherReach"
		BoolValue.Value = true
		BoolValue:SetAttribute("FakeFR", true)
		BoolValue.Parent = LocalPlayer

		if FurtherReachBoughtNotifier then
			FurtherReachBoughtNotifier.Parent = ReplicatedFirst
		end
		if LimitedTimeToyEvent and gamepassEvents then
			LimitedTimeToyEvent.Parent = gamepassEvents
			LimitedTimeToyEvent.Name = "FurtherReachBoughtNotifier"
		end

		local grabParts = workspace:FindFirstChild("GrabParts")
		if grabParts then
			grabParts:Destroy()
		end

		local grabbingScript = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("GrabbingScript")
		if grabbingScript then
			grabbingScript.Enabled = false
			grabbingScript.Enabled = true
		end

		if LimitedTimeToyEvent then
			task.delay(0.1, function()
				pcall(function()
					LimitedTimeToyEvent:FireServer()
				end)
			end)
		end
	end
	NoGP = function()
		FreeGPGucci = false

		local FartherReach = LocalPlayer:FindFirstChild("FartherReach")

		if FartherReach and FartherReach:GetAttribute("FakeFR") then
			FartherReach:Destroy()
		end

		if FurtherReachBoughtNotifier and gamepassEvents then
			FurtherReachBoughtNotifier.Parent = gamepassEvents
		end
		if LimitedTimeToyEvent and menuToys then
			LimitedTimeToyEvent.Name = "LimitedTimeToyEvent"
			LimitedTimeToyEvent.Parent = menuToys
		end

		local grabParts = workspace:FindFirstChild("GrabParts")
		if grabParts then
			grabParts:Destroy()
		end

		local grabbingScript = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("GrabbingScript")
		if grabbingScript then
			grabbingScript.Enabled = false
			grabbingScript.Enabled = true
		end
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	if FreeFF then
		task.wait(0.5)
		FreeGP()
	end
end)
GGPart = function(obj)
	local grabPart = obj and obj:FindFirstChild("GrabPart")
	local weld = grabPart and grabPart:FindFirstChild("WeldConstraint")
	return weld and weld.Part1 or nil
end
ResetCamera = function()
	if PerGrabConn then
		PerGrabConn:Disconnect()
		PerGrabConn = nil
	end

	if Humanoid then
		Camera.CameraSubject = Humanoid
		Camera.CameraType = Enum.CameraType.Custom
	end

	if HumanoidRootPart then
		HumanoidRootPart.CFrame = Camera.CFrame
	end

	if CameraPart then
		CameraPart:Destroy()
		CameraPart = nil
	end

	ActiveGM = nil
end
StartGrab = function(param)
	if ActiveGM then
		return
	end

	ActiveGM = param
	task.spawn(function()
		if not Character or not Humanoid or not HumanoidRootPart then
			return
		end

		CameraPart = Instance.new("Part")
		CameraPart.Anchored = true
		CameraPart.CanCollide = false
		CameraPart.Transparency = 1
		CameraPart.CanQuery = false
		CameraPart.Size = Vector3.zero
		CameraPart.CFrame = Camera.CFrame
		CameraPart.Parent = workspace
		Camera.CameraType = Enum.CameraType.Follow
		Camera.CameraSubject = CameraPart
		ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("CreateGrabLine"):FireServer()
		PerGrabConn = RunService.Heartbeat:Connect(function(dt)
			if ActiveGM ~= param or not param.Parent then
				return
			end

			if not PerspectiveGrab then
				return
			end

			local Position = CameraPart.CFrame:ToObjectSpace(Camera.CFrame).Position
			local val = Camera.CFrame * CFrame.new(-Position.X, -Position.Y, -Position.Z + 1)

			CameraPart.CFrame = CFrame.new(CameraPart.Position) * (val - val.Position) * CFrame.new(CFrame.new(val.Position, Vector3.new(CameraPart.Position.X, val.Position.Y, CameraPart.Position.Z)):VectorToObjectSpace((Humanoid.MoveDirection.Magnitude > 0 and Humanoid.MoveDirection.Unit or Vector3.zero) * (50 + (PerspectiveSpeed - 1) * 37.5) * dt))
			HumanoidRootPart.CFrame = CFrame.new(-586, 52, 93)
		end)

		while ActiveGM == param and param.Parent and PerspectiveGrab do
			task.wait()
		end

		ResetCamera()
	end)
end
workspace.ChildAdded:Connect(function(child)
	if not PerspectiveGrab or child.Name ~= "GrabParts" then
		return
	end

	local grabbedPart = GGPart(child)

	if grabbedPart and not grabbedPart.Anchored then
		StartGrab(child)
	end
end)
workspace.ChildRemoved:Connect(function(child)
	if child == ActiveGM then
		ResetCamera()
	end
end)
UnescHead = function()
	return LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
end
UnescBP = function(obj, param, param2)
	local childObj = obj:FindFirstChild(param)

	if childObj then
		return childObj
	end

	local BodyPosition = Instance.new("BodyPosition")

	BodyPosition.Name = param
	BodyPosition.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	BodyPosition.D = 105
	BodyPosition.P = 8000
	BodyPosition.Position = param2
	BodyPosition.Parent = obj

	return BodyPosition
end
UnescFire = function(part)
	if part then
		SetNetworkOwner:FireServer(part, part.CFrame)
	end
end
UnescAddC = function(charModel)
	if not charModel or charModel == LocalPlayer.Character or UnEscTracked[charModel] then
		return
	end

	if not Players:GetPlayerFromCharacter(charModel) then
		return
	end

	local targetHrp = charModel:FindFirstChild("HumanoidRootPart") or charModel:WaitForChild("HumanoidRootPart", 10)

	if not targetHrp then
		return
	end

	local UnescPart = targetHrp:FindFirstChild("UnescPart")

	if not UnescPart then
		UnescPart = Instance.new("Part")
		UnescPart.Name = "UnescPart"
		UnescPart.Size = Vector3.new(4, 6, 4)
		UnescPart.Transparency = 1
		UnescPart.CanCollide = false
		UnescPart.CanTouch = false
		UnescPart.CanQuery = true
		UnescPart.Anchored = true
		UnescPart.Massless = true
		UnescPart.Parent = targetHrp
	end

	UnEscTracked[charModel] = {
		Part = UnescPart,
		HRP = targetHrp
	}
	task.spawn(function()
		while UnescGrab and UnEscTracked[charModel] and charModel.Parent and targetHrp.Parent and UnescPart.Parent do
			local grabParts = WorkspaceService:FindFirstChild("GrabParts")
			local flag7 = false

			if grabParts then
				local GrabPart = grabParts:FindFirstChild("GrabPart")
				local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")

				if WeldConstraint and WeldConstraint.Part1 == UnescPart then
					flag7 = true
				end
			end

			if not flag7 then
				UnescPart.Position = targetHrp.Position
			end

			task.wait()
		end
	end)
end
DestroyUnesc = function()
	for k in pairs(UnEscTracked) do
		UnEscTracked[k] = nil
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			local targetHrp = player.Character:FindFirstChild("HumanoidRootPart")

			if targetHrp then
				local UnescPart = targetHrp:FindFirstChild("UnescPart")

				if UnescPart then
					UnescPart:Destroy()
				end

				local UnEscpBodyP = targetHrp:FindFirstChild("UnEscpBodyP")

				if UnEscpBodyP then
					UnEscpBodyP:Destroy()
				end
			end
		end
	end
end
StartUnesc = function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			UnescAddC(player.Character)
		end
	end
end
Players.PlayerAdded:Connect(function(player)
	if player == LocalPlayer then
		return
	end

	player.CharacterAdded:Connect(function(character)
		if UnescGrab then
			task.defer(UnescAddC, character)
		end
	end)
end)
for _, item in ipairs(Players:GetPlayers()) do
	if not (item == LocalPlayer) then
		item.CharacterAdded:Connect(function(character)
			if UnescGrab then
				task.defer(UnescAddC, character)
			end
		end)
	end
end
do
	local flag7 = false

	HandleUnescGrab = function(charModel)
		if flag7 or not UnescGrab or not charModel or not charModel.Parent then
			return
		end

		local GrabPart = charModel:FindFirstChild("GrabPart") or charModel:WaitForChild("GrabPart", 2)

		if not GrabPart then
			return
		end

		local WeldConstraint = GrabPart:FindFirstChild("WeldConstraint") or GrabPart:WaitForChild("WeldConstraint", 2)

		if not WeldConstraint then
			return
		end

		local Part1 = WeldConstraint.Part1

		if not Part1 or Part1.Name ~= "UnescPart" or not UnescGrab then
			return
		end

		local Parent = Part1.Parent

		if not Parent or Parent.Name ~= "HumanoidRootPart" then
			return
		end

		local Parent2 = Parent.Parent
		local Head = Parent2 and Parent2:FindFirstChild("Head")

		if not Head then
			return
		end

		flag7 = true

		local bodyPos = UnescBP(Parent, "UnEscpBodyP", Part1.Position)

		Part1.CanQuery = false
		task.wait(0.3)

		while UnescGrab and UserInputService:GetLastInputType() ~= Enum.UserInputType.MouseButton1 and Part1.Parent and Parent.Parent do
			if UnescHead() then
				bodyPos.Position = CurrentCamera.CFrame.Position + CurrentCamera.CFrame.LookVector * 24

				for i = 1, 3 do
					UnescFire(Head)
				end
			end

			task.wait()
		end

		if Part1.Parent then
			Part1.CanQuery = true
		end

		if bodyPos and bodyPos.Parent then
			bodyPos:Destroy()
		end

		flag7 = false
	end
end

WorkspaceService.ChildAdded:Connect(function(child)
	if child.Name == "GrabParts" then
		task.spawn(HandleUnescGrab, child)
	end
end)
InitialGrabParts = WorkspaceService:FindFirstChild("GrabParts")

if InitialGrabParts then
	task.spawn(HandleUnescGrab, InitialGrabParts)
end
ElGraboDeTexture = nil
ChangeGrabBeam = function(charModel)
	local BeamPart = charModel:FindFirstChild("BeamPart") or charModel:WaitForChild("BeamPart", 2)
	local GrabBeam = BeamPart and (BeamPart:FindFirstChild("GrabBeam") or BeamPart:WaitForChild("GrabBeam", 2))

	if not GrabBeam then
		return
	end

	if ElGraboDeTexture == "Gamepass" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://8933355899"
		GrabBeam.TextureSpeed = 6
		GrabBeam.Width0 = 0.375
		GrabBeam.Width1 = 0.375
	elseif ElGraboDeTexture == "Chain" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://9298954372"
		GrabBeam.TextureSpeed = 1.5
		GrabBeam.Width0 = 0.5
		GrabBeam.Width1 = 0.5
	elseif ElGraboDeTexture == "Arrows" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://81647861217812"
		GrabBeam.TextureSpeed = 3
		GrabBeam.Width0 = 0.375
		GrabBeam.Width1 = 0.375
	elseif ElGraboDeTexture == "Bubbles" then
		GrabBeam.Enabled = true
		GrabBeam.TextureLength = 20
		GrabBeam.Texture = "rbxassetid://5367817750"
		GrabBeam.TextureSpeed = 5.5
		GrabBeam.Width0 = 0.375
		GrabBeam.Width1 = 0.375
	elseif ElGraboDeTexture == "Solid" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "0"
		GrabBeam.TextureSpeed = 3
		GrabBeam.Width0 = 0.375
		GrabBeam.Width1 = 0.375
	elseif ElGraboDeTexture == "Squiggle" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://7226453660"
		GrabBeam.TextureSpeed = 1.5
		GrabBeam.TextureLength = 4
		GrabBeam.Width0 = 3
		GrabBeam.Width1 = 3
	elseif ElGraboDeTexture == "Vibrating" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://7226453660"
		GrabBeam.TextureSpeed = 4
		GrabBeam.TextureLength = 0.1
		GrabBeam.Width0 = 3
		GrabBeam.Width1 = 3
	elseif ElGraboDeTexture == "Silly String" then
		GrabBeam.Enabled = true
		GrabBeam.Texture = "rbxassetid://7226453660"
		GrabBeam.TextureSpeed = 3
		GrabBeam.Width0 = 0.375
		GrabBeam.Width1 = 0.375
	else
		if ElGraboDeTexture ~= "Invisible" then
			return
		end

		GrabBeam.Enabled = false
	end
end
workspace.ChildAdded:Connect(function(child)
	if child.Name == "GrabParts" then
		ChangeGrabBeam(child)
	end
end)
AutoRemoveLimbs = false
SelectedRemoveLimbs = {}
RemoveLimbsLGT = nil
RemovedThisGrab = false
RemoveLimbOptions = {
	"Left Leg",
	"Right Leg",
	"Left Arm",
	"Right Arm"
}
SelectedRemoveLimbsDD = function()
	return SelectedRemoveLimbs and #SelectedRemoveLimbs > 0
end
IsSelected = function(param)
	for _, v in ipairs(SelectedRemoveLimbs) do
		if v == param then
			return true
		end
	end

	return false
end
RemoveLimbsGetGrab = function()
	local grabParts = WorkspaceService:FindFirstChild("GrabParts")
	local GrabPart = grabParts and grabParts:FindFirstChild("GrabPart")
	local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
	local Part1 = WeldConstraint and WeldConstraint.Part1
	local Parent = Part1 and Part1.Parent

	if Parent and Parent:FindFirstChild("Humanoid") and Parent:FindFirstChild("Torso") then
		return Parent
	end

	return nil
end
RemoveSelectedLimbs = function(obj)
	if not SelectedRemoveLimbsDD() then
		return
	end

	if not obj or not obj.Parent then
		return
	end

	local Torso = obj:FindFirstChild("Torso")

	if not Torso then
		return
	end

	local savedCFrame = Torso.CFrame
	local prevDestroyHeight = WorkspaceService.FallenPartsDestroyHeight
	pcall(function()
		WorkspaceService.FallenPartsDestroyHeight = -100

		for _, v in ipairs(RemoveLimbOptions) do
			if IsSelected(v) then
				local limb = obj:FindFirstChild(v)

				if limb and limb:IsA("BasePart") then
					limb.CFrame = CFrame.new(0, -1000, 0)
					task.wait(0.08)
				end
			end
		end

		Torso.CFrame = CFrame.new(0, -950, 0)
		task.wait()
		Torso.CFrame = savedCFrame
		task.wait(0.1)
	end)
	WorkspaceService.FallenPartsDestroyHeight = prevDestroyHeight
end
Line = Window:CreateTab("Grab/Line", "hand")
Line:CreateSection("Line Mods")
Line:CreateSlider({
	Name = "Extend Speed",
	Range = {
		10,
		30
	},
	Increment = 1,
	Suffix = "",
	CurrentValue = 10,
	Flag = "ExtendSpeedSlider",
	Callback = function(sliderVal)
		ExtendSpeed = sliderVal
	end
})
Line:CreateToggle({
	Name = "Infinite Line Extend",
	CurrentValue = false,
	Flag = "ExtendToggle",
	Callback = function(enabled)
		ExtendEnabled = enabled

		if enabled then
			if workspace:FindFirstChild("GrabParts") then
				workspace:FindFirstChild("GrabParts"):Destroy()
			end

			task.wait(0.2)
			CreateGLine()
		else
			ResetGLine()
		end
	end
})
Line:CreateToggle({
	Name = "Free Farther Reach Gamepass",
	CurrentValue = false,
	Flag = "FreeGamepass",
	Callback = function(enabled)
		FreeFF = enabled

		if enabled then
			FreeGP()
		else
			NoGP()
		end
	end
})
Line:CreateDivider()
Line:CreateSlider({
	Name = "Throw Power",
	Range = {
		100,
		10000
	},
	Increment = 1,
	Suffix = "",
	CurrentValue = 500,
	Flag = "Throws",
	Callback = function(sliderVal)
		ThrowPower = sliderVal
	end
})
Line:CreateToggle({
	Name = "Throw Power",
	CurrentValue = false,
	Flag = "Throwflag",
	Callback = function(enabled)
		if enabled then
			if ThrowStrength then
				ThrowStrength:Disconnect()
				ThrowStrength = nil
			end

			ThrowStrength = workspace.ChildAdded:Connect(function(child)
				if child.Name == "GrabParts" then
					local GrabPart = child:WaitForChild("GrabPart", 2)
					local WeldConstraint = GrabPart and GrabPart:WaitForChild("WeldConstraint", 2)
					local Part1 = WeldConstraint and WeldConstraint.Part1

					if Part1 then
						local BodyVelocity = Instance.new("BodyVelocity", Part1)

						BodyVelocity.MaxForce = Vector3.new(0, 0, 0)
						BodyVelocity.Velocity = Vector3.new(0, 0, 0)

						local connection
						local activeConn5
						local ScreenGui

						local function launchThrownObject()
							if not BodyVelocity or not BodyVelocity.Parent then
								return
							end

							BodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
							local cam = workspace.CurrentCamera
							BodyVelocity.Velocity = cam and (cam.CFrame.LookVector * ThrowPower) or Vector3.zero
							Debris:AddItem(BodyVelocity, 1)
							task.wait(0.2)

							if workspace:FindFirstChild("GrabParts") then
								workspace:FindFirstChild("GrabParts"):Destroy()
							end

							DestroyGrabLine:FireServer(Part1)
						end

						task.spawn(function()
							if not LocalPlayer.PlayerGui:FindFirstChild("ContextActionGui") then
								return
							end

							if LocalPlayer.PlayerGui:FindFirstChild("MobileThrowPowerGui") then
								LocalPlayer.PlayerGui.MobileThrowPowerGui:Destroy()
							end

							ScreenGui = Instance.new("ScreenGui")
							ScreenGui.Name = "MobileThrowPowerGui"
							ScreenGui.ResetOnSpawn = false
							ScreenGui.DisplayOrder = 999
							ScreenGui.Parent = LocalPlayer.PlayerGui

							local TextButton = Instance.new("TextButton")

							TextButton.Name = "MobileThrowPowerButton"
							TextButton.Size = UDim2.new(0, 70, 0, 70)
							TextButton.Position = UDim2.new(0.05, 0, 0.22, 0)
							TextButton.Text = "Throw\nWith\nPower"
							TextButton.BackgroundColor3 = Color3.fromRGB(180, 40, 20)
							TextButton.TextColor3 = Color3.fromRGB(255, 255, 255)
							TextButton.Font = Enum.Font.GothamBold
							TextButton.TextSize = 13
							TextButton.TextWrapped = true
							TextButton.ZIndex = 999
							TextButton.Parent = ScreenGui

							local UICorner = Instance.new("UICorner")

							UICorner.CornerRadius = UDim.new(1, 0)
							UICorner.Parent = TextButton

							local UIStroke = Instance.new("UIStroke")

							UIStroke.Color = Color3.fromRGB(120, 20, 10)
							UIStroke.Thickness = 3
							UIStroke.Parent = TextButton

							local UIGradient = Instance.new("UIGradient")

							UIGradient.Color = ColorSequence.new({
								ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 35)),
								ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 20, 20))
							})
							UIGradient.Parent = TextButton
							connection = TextButton.MouseButton1Down:Connect(launchThrownObject)
						end)
						activeConn5 = child:GetPropertyChangedSignal("Parent"):Connect(function()
							if not child.Parent then
								if UserInputService:GetLastInputType() == Enum.UserInputType.MouseButton2 then
									launchThrownObject()
								elseif BodyVelocity.Parent then
									BodyVelocity:Destroy()
								end

								if connection then
									connection:Disconnect()
									connection = nil
								end

								if ScreenGui then
									ScreenGui:Destroy()
									ScreenGui = nil
								end

								if LocalPlayer.PlayerGui:FindFirstChild("MobileThrowPowerGui") then
									LocalPlayer.PlayerGui.MobileThrowPowerGui:Destroy()
								end

								if activeConn5 then
									activeConn5:Disconnect()
									activeConn5 = nil
								end
							end
						end)
					end
				end
			end)
		elseif ThrowStrength then
			ThrowStrength:Disconnect()
			ThrowStrength = nil

			if LocalPlayer.PlayerGui:FindFirstChild("MobileThrowPowerGui") then
				LocalPlayer.PlayerGui.MobileThrowPowerGui:Destroy()
			end
		end
	end
})
Line:CreateSection("Grab Mods")
Line:CreateToggle({
	Name = "Void Grab",
	CurrentValue = false,
	Flag = "voidthrow",
	Callback = function(enabled)
		KillGrab = enabled

		if KillGrab then
			spawn(function()
				while KillGrab do
					local GrabPart = workspace:FindFirstChild("GrabParts") and workspace.GrabParts:FindFirstChild("GrabPart")
					local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
					local Parent = WeldConstraint and WeldConstraint.Part1 and WeldConstraint.Part1.Parent
					local playerFromCharacter = Parent and game:GetService("Players"):GetPlayerFromCharacter(Parent)

					if playerFromCharacter then
						if playerFromCharacter ~= game:GetService("Players").LocalPlayer and Parent:FindFirstChild("HumanoidRootPart") then
							Parent.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(110000, -100, 0)
						end
					end

					RunService.Heartbeat:Wait()
				end
			end)
		end
	end
})
Line:CreateToggle({
	Name = "Send to Prison Grab",
	CurrentValue = false,
	Flag = "STPG",
	Callback = function(enabled)
		SendToPrisonGrab = enabled
	end
})
Line:CreateButton({
	Name = "Go To Prison",
	Callback = function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(189, -7, -565)
		end
	end
})
Line:CreateToggle({
	Name = "Crazy Grab",
	CurrentValue = false,
	Flag = "CrazyGrab",
	Callback = function(enabled)
		GrazyGrabVal = enabled

		if GrazyGrabVal then
			spawn(function()
				while GrazyGrabVal do
					CrazyGrab()
					RunService.Heartbeat:Wait()
				end
			end)
		end
	end
})
Line:CreateToggle({
	Name = "Massless Grab",
	CurrentValue = false,
	Flag = "MasslessGrabToggle",
	Callback = function(enabled)
		if enabled then
			EnableMasslessGrab()
		else
			DisableMasslessGrab()
		end
	end
})
Line:CreateToggle({
	Name = "Unescapable Grab",
	CurrentValue = false,
	Flag = "UnescapableGrab",
	Callback = function(enabled)
		UnescGrab = enabled

		if enabled then
			StartUnesc()
		else
			DestroyUnesc()
		end
	end
})
Line:CreateToggle({
	Name = "Noclip Grab",
	CurrentValue = false,
	Flag = "NoclipG",
	Callback = function(enabled)
		NoclipGrab = enabled
	end
})
Line:CreateToggle({
	Name = "Perspective Grab",
	CurrentValue = PerspectiveGrab,
	Flag = "PerspectiveG",
	Callback = function(enabled)
		PerspectiveGrab = enabled
	end
})
Line:CreateSlider({
	Name = "Perspective Grab Speed",
	Range = {
		1,
		5
	},
	Increment = 1,
	CurrentValue = PerspectiveSpeed,
	Flag = "PerspectiveS",
	Callback = function(sliderVal)
		PerspectiveSpeed = sliderVal
	end
})
Line:CreateDivider()
Line:CreateDropdown({
	Name = "Limbs To Remove",
	Options = RemoveLimbOptions,
	CurrentOption = {},
	MultipleOptions = true,
	Flag = "SelectedLimbsDD",
	Callback = function(selectedOpts)
		SelectedRemoveLimbs = selectedOpts or {}
	end
})
Line:CreateToggle({
	Name = "Remove Limbs On Ragdoll Grab",
	CurrentValue = false,
	Flag = "AutoRemoveLimbsT",
	Callback = function(enabled)
		AutoRemoveLimbs = enabled
		RemoveLimbsLGT = nil
		RemovedThisGrab = false
	end
})
RunService.Heartbeat:Connect(function()
	if not AutoRemoveLimbs then
		return
	end

	local grabbedModel = RemoveLimbsGetGrab()

	if grabbedModel ~= RemoveLimbsLGT then
		RemoveLimbsLGT = grabbedModel
		RemovedThisGrab = false
	end

	if not grabbedModel then
		RemoveLimbsLGT = nil
		RemovedThisGrab = false

		return
	end

	if not SelectedRemoveLimbsDD() then
		return
	end

	local humanoid = grabbedModel:FindFirstChild("Humanoid")
	local Ragdolled = humanoid and humanoid:FindFirstChild("Ragdolled")

	if Ragdolled and Ragdolled.Value and not RemovedThisGrab then
		RemovedThisGrab = true
		task.delay(0.5, function()
			if AutoRemoveLimbs and grabbedModel.Parent and grabbedModel == RemoveLimbsLGT and SelectedRemoveLimbsDD() then
				RemoveSelectedLimbs(grabbedModel)
			end
		end)
	end
end)
Line:CreateSection("Fun")
Line:CreateDropdown({
	Name = "Grab Beam Texture",
	Options = {
		"Normal",
		"Chain",
		"Arrows",
		"Bubbles",
		"Squiggle",
		"Vibrating",
		"Silly String",
		"Solid",
		"Invisible"
	},
	CurrentOption = { "Normal" },
	MultipleOptions = false,
	Flag = "GrabBeamTextureDD",
	Callback = function(selectedOpts)
		ElGraboDeTexture = selectedOpts[1]

		for _, child in ipairs(workspace:GetChildren()) do
			if child.Name == "GrabParts" then
				ChangeGrabBeam(child)
			end
		end
	end
})
Line:CreateButton({
	Name = "Rainbow Line",
	Callback = function()
		ReplicatedStorage:WaitForChild("DataEvents"):WaitForChild("UpdateLineColorsEvent"):FireServer(ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
			ColorSequenceKeypoint.new(0.16666666666666666, Color3.fromHSV(0.16666666666666666, 1, 1)),
			ColorSequenceKeypoint.new(0.33333333333333331, Color3.fromHSV(0.33333333333333331, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
			ColorSequenceKeypoint.new(0.66666666666666663, Color3.fromHSV(0.66666666666666663, 1, 1)),
			ColorSequenceKeypoint.new(0.83333333333333337, Color3.fromHSV(0.83333333333333337, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1))
		}), Color3.fromHSV(0, 1, 1), Color3.fromHSV(0.125, 1, 1), Color3.fromHSV(0.25, 1, 1), Color3.fromHSV(0.375, 1, 1), Color3.fromHSV(0.5, 1, 1), Color3.fromHSV(0.625, 1, 1), Color3.fromHSV(0.75, 1, 1), Color3.fromHSV(0.875, 1, 1), Color3.fromHSV(1, 1, 1))
	end
})
Line:CreateToggle({
	Name = "Invisible Line",
	CurrentValue = false,
	Flag = "InvisLineT",
	Callback = function(enabled)
		InvisLine = enabled

		if enabled then
			RunService.Heartbeat:Connect(function()
				if not InvisLine then
					return
				end

				ReplicatedStorage.GrabEvents.CreateGrabLine:FireServer()
			end)
		end
	end
})

do
	local flag7 = false

	Line:CreateToggle({
		Name = "Crazy Line",
		CurrentValue = false,
		Flag = "CrazyLineIG",
		Callback = function(enabled)
			flag7 = enabled

			while flag7 do
				for _, player in ipairs(Players:GetPlayers()) do
					if not flag7 then
						break
					end

					if player ~= LocalPlayer and player.Character then
						if player.Character:FindFirstChild("Head") then
							pcall(function()
								ReplicatedStorage.GrabEvents.CreateGrabLine:FireServer(player.Character.Head, player.Character.Head.CFrame)
							end)
							task.wait(0.1)
						end
					end
				end

				task.wait()
			end
		end
	})
end

Line:CreateDivider()
LineColors = {}
for idx = 1, 7 do
	LineColors[idx] = Color3.fromRGB(255, 255, 255)
end
additionalColors = {}
for idx = 1, 9 do
	pickedColor = additionalColors[idx]

	if not (pickedColor) then
		pickedColor = Color3.fromRGB(255, 255, 255)
	end
	additionalColors[idx] = pickedColor
end
Line:CreateButton({
	Name = "Set Grab Line Colors",
	Callback = function()
		local rainbowPresets = {
			ColorSequenceKeypoint.new(0, LineColors[1]),
			ColorSequenceKeypoint.new(0.16666666666666666, LineColors[2]),
			ColorSequenceKeypoint.new(0.33333333333333331, LineColors[3]),
			ColorSequenceKeypoint.new(0.5, LineColors[4]),
			ColorSequenceKeypoint.new(0.66666666666666663, LineColors[5]),
			ColorSequenceKeypoint.new(0.83333333333333337, LineColors[6]),
			ColorSequenceKeypoint.new(1, LineColors[7])
		}

		table.sort(rainbowPresets, function(param, param2)
			return param.Time < param2.Time
		end)

		local colorSequence = ColorSequence.new(rainbowPresets)

		ReplicatedStorage:WaitForChild("DataEvents"):WaitForChild("UpdateLineColorsEvent"):FireServer(colorSequence, additionalColors[1], additionalColors[2], additionalColors[3], additionalColors[4], additionalColors[5], additionalColors[6], additionalColors[7], additionalColors[8], additionalColors[9])
	end
})
Line:CreateColorPicker({
	Name = "Color 1",
	Color = LineColors[1],
	Flag = "Color1",
	Callback = function(pickedColor2)
		LineColors[1] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 2",
	Color = LineColors[2],
	Flag = "Color2",
	Callback = function(pickedColor2)
		LineColors[2] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 3",
	Color = LineColors[3],
	Flag = "Color3",
	Callback = function(pickedColor2)
		LineColors[3] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 4",
	Color = LineColors[4],
	Flag = "Color4",
	Callback = function(pickedColor2)
		LineColors[4] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 5",
	Color = LineColors[5],
	Flag = "Color5",
	Callback = function(pickedColor2)
		LineColors[5] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 6",
	Color = LineColors[6],
	Flag = "Color6",
	Callback = function(pickedColor2)
		LineColors[6] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 7",
	Color = LineColors[7],
	Flag = "Color7",
	Callback = function(pickedColor2)
		LineColors[7] = pickedColor2
	end
})
Line:CreateColorPicker({
	Name = "Color 8",
	Color = additionalColors[1],
	Flag = "Color8",
	Callback = function(pickedColor2)
		for i = 1, 9 do
			additionalColors[i] = pickedColor2
		end
	end
})
ESPOff = function()
	for _, v in pairs(ESPConn) do
		if v then
			v:Disconnect()
		end
	end

	ESPConn = {}

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			for _, v in ipairs({
				"ESP_Highlight",
				"ESP_Labels"
			}) do
				local childObj = player.Character:FindFirstChild(v)

				if childObj then
					childObj:Destroy()
				end
			end
		end
	end

	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant.Name == "PlayerCharacterLocationDetector" then
			local ESP_PCLD = descendant:FindFirstChild("ESP_PCLD")

			if ESP_PCLD then
				ESP_PCLD:Destroy()
			end

			descendant.Transparency = 1
		end
	end
end
ApplyPCLDToOne = function(inst)
	if inst.Name ~= "PlayerCharacterLocationDetector" or not inst:IsA("BasePart") then
		return
	end

	if inst:FindFirstChild("ESP_PCLD") then
		inst.ESP_PCLD:Destroy()
	end

	inst.Material = Enum.Material.SmoothPlastic
	inst.Transparency = 1
	inst.Reflectance = 0
	inst.CastShadow = false

	local BoxHandleAdornment = Instance.new("BoxHandleAdornment")

	BoxHandleAdornment.Name = "ESP_PCLD"
	BoxHandleAdornment.Adornee = inst
	BoxHandleAdornment.Size = inst.Size
	BoxHandleAdornment.Color3 = Color3.fromRGB(0, 0, 255)
	BoxHandleAdornment.Transparency = 0.7
	BoxHandleAdornment.AlwaysOnTop = true
	BoxHandleAdornment.ZIndex = 10
	BoxHandleAdornment.Parent = inst
end
ApplyPCLD = function()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		ApplyPCLDToOne(descendant)
	end
end

do
	local connection

	StartPCLDList = function()
		if connection then
			return
		end

		connection = workspace.DescendantAdded:Connect(function(descendant)
			if table.find(ESPType, "PCLD") then
				ApplyPCLDToOne(descendant)
			end
		end)
	end
	StopPCLDList = function()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
end

AntiKickESPConn = nil
HighlightStickyPart = function(inst)
	if not inst:IsA("BasePart") or inst.Name ~= "StickyPart" or (inst.Parent and inst.Parent.Name == "AntiKickShuriken") then
		return
	end

	local Model = inst:FindFirstAncestorOfClass("Model")

	if Model and not Model:FindFirstChild("ESP_Sticky") then
		local Folder = Instance.new("Folder")

		Folder.Name = "ESP_Sticky"
		Folder.Parent = Model

		for _, descendant in ipairs(Model:GetDescendants()) do
			if descendant:IsA("BasePart") or descendant:IsA("MeshPart") and descendant.Transparency < 1 then
				local BoxHandleAdornment = Instance.new("BoxHandleAdornment")

				BoxHandleAdornment.Name = "ESP_Sticky"
				BoxHandleAdornment.Color3 = Color3.fromRGB(255, 0, 255)
				BoxHandleAdornment.Transparency = 0.35
				BoxHandleAdornment.AlwaysOnTop = true
				BoxHandleAdornment.ZIndex = 10
				BoxHandleAdornment.Adornee = descendant
				BoxHandleAdornment.Size = descendant.Size + Vector3.new(0.1, 0.1, 0.1)
				BoxHandleAdornment.Parent = Folder
			end
		end
	end
end
AddAntiKickHighlight = function()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		HighlightStickyPart(descendant)
	end
end
RemoveAntiKickHighlight = function()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant.Name == "ESP_Sticky" and descendant:IsA("Highlight") then
			descendant:Destroy()
		end
	end
end
StartAKESPL = function()
	if AntiKickESPConn then
		return
	end

	AntiKickESPConn = workspace.DescendantAdded:Connect(function(descendant)
		if table.find(ESPType, "Anti Kick") then
			HighlightStickyPart(descendant)
		end
	end)
end
StopAKESPL = function()
	if AntiKickESPConn then
		AntiKickESPConn:Disconnect()
		AntiKickESPConn = nil
	end

	RemoveAntiKickHighlight()
end
tag = function(param, obj)
	if not ESP then
		return
	end

	if param == LocalPlayer then
		return
	end

	if obj:FindFirstChild("ESP_Highlight") then
		obj.ESP_Highlight:Destroy()
	end

	if obj:FindFirstChild("ESP_Labels") then
		obj.ESP_Labels:Destroy()
	end

	if table.find(ESPType, "Highlight") then
		local Highlight = Instance.new("Highlight")

		Highlight.Name = "ESP_Highlight"
		Highlight.FillTransparency = 0.7
		Highlight.OutlineTransparency = 0
		Highlight.FillColor = Color3.fromRGB(255, 0, 0)
		Highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
		Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		Highlight.Adornee = obj
		Highlight.Parent = obj
	end

	if table.find(ESPType, "Labels") then
		local Head = obj:WaitForChild("Head", 5)
		local targetHrp = obj:WaitForChild("HumanoidRootPart", 5)

		if not Head or not targetHrp then
			return
		end

		local BillboardGui = Instance.new("BillboardGui")

		BillboardGui.Name = "ESP_Labels"
		BillboardGui.Adornee = Head
		BillboardGui.AlwaysOnTop = true
		BillboardGui.Size = UDim2.new(0, 60, 0, 80)
		BillboardGui.StudsOffset = Vector3.new(0, 2.5, 0)

		local ImageLabel = Instance.new("ImageLabel")

		ImageLabel.Size = UDim2.new(1, 0, 0.75, 0)
		ImageLabel.BackgroundTransparency = 1
		ImageLabel.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. param.UserId .. "&width=420&height=420&format=png"
		ImageLabel.Parent = BillboardGui

		local TextLabel = Instance.new("TextLabel")

		TextLabel.Size = UDim2.new(1.6, 0, 0.3, 0)
		TextLabel.Position = UDim2.new(-0.3, 0, 0.72, 0)
		TextLabel.BackgroundTransparency = 1
		TextLabel.Text = param.DisplayName .. " (" .. param.Name .. ")"
		TextLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
		TextLabel.TextStrokeTransparency = 0
		TextLabel.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
		TextLabel.Font = Enum.Font.SourceSansBold
		TextLabel.TextScaled = false
		TextLabel.Parent = BillboardGui
		BillboardGui.Parent = obj

		local connection

		connection = RunService.Heartbeat:Connect(function()
			if not BillboardGui.Parent then
				connection:Disconnect()

				return
			end

			if not LocalPlayer.Character then
				return
			end

			local otherHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

			if not otherHrp then
				return
			end

			local Magnitude = (otherHrp.Position - targetHrp.Position).Magnitude

			if Magnitude < 8 then
				BillboardGui.Enabled = false
			else
				BillboardGui.Enabled = true

				local clampedVal = math.clamp(120 / Magnitude, 0.4, 1.3)

				BillboardGui.Size = UDim2.new(0, 60 * clampedVal, 0, 80 * clampedVal)
				TextLabel.TextSize = math.clamp(22 * clampedVal, 10, 22)
			end
		end)
	end
end
CreateH = function(targetPlayer)
	targetPlayer.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 5)
		tag(targetPlayer, character)
	end)

	if targetPlayer.Character then
		local localChar = targetPlayer.Character

		localChar:WaitForChild("HumanoidRootPart", 5)
		tag(targetPlayer, localChar)
	end
end

if table.find(ESPType, "PCLD") then
	ApplyPCLD()
	StartPCLDList()
end
origCrosshairColors = {}
do
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local crosshairs = playerGui and playerGui:FindFirstChild("Crosshairs")
	local crosshairsFrame = crosshairs and crosshairs:FindFirstChild("CrosshairsFrame")
	local dot = crosshairs and crosshairs:FindFirstChild("Dot")
	if crosshairsFrame then
		for _, item in pairs(crosshairsFrame:GetChildren()) do
			if item:IsA("Frame") then
				origCrosshairColors[item] = item.BackgroundColor3
			end
		end
	end
	if dot then
		for _, item in pairs(dot:GetChildren()) do
			if item:IsA("Frame") then
				origCrosshairColors[item] = item.BackgroundColor3
			end
		end
	end
end
silentAimBodyParts = {
	"Head",
	"Torso",
	"Left Leg",
	"Right Leg"
}
silentAimDistance = 30
silentAimEnabled = false
playerMarkersEnabled = false
silentAimMode = "Raycast"

do
	local playerMarkers = {}

	clone = nil
	cameraSwapped = false
	trackedHRP = nil
	CreatePlayerMarker = function(targetPlayer, param)
		if targetPlayer ~= LocalPlayer and targetPlayer.Character then
			if targetPlayer.Character:FindFirstChild("HumanoidRootPart") and not playerMarkers[targetPlayer] then
				local BillboardGui = Instance.new("BillboardGui")

				BillboardGui.Size = UDim2.new(0, 60, 0, 60)
				BillboardGui.StudsOffset = Vector3.new(0, 5, 0)
				BillboardGui.AlwaysOnTop = true
				BillboardGui.Adornee = targetPlayer.Character.HumanoidRootPart
				BillboardGui.Parent = targetPlayer.Character.HumanoidRootPart

				local TextLabel = Instance.new("TextLabel")

				TextLabel.Size = UDim2.new(1, 0, 1, 0)
				TextLabel.BackgroundTransparency = 1
				TextLabel.Text = "▼"
				TextLabel.TextColor3 = param
				TextLabel.TextScaled = true
				TextLabel.Parent = BillboardGui
				playerMarkers[targetPlayer] = BillboardGui
			end
		end
	end
	DestroyPM = function(param)
		if playerMarkers[param] then
			playerMarkers[param]:Destroy()
			playerMarkers[param] = nil
		end
	end
	DestroyAllPM = function()
		for k in pairs(playerMarkers) do
			DestroyPM(k)
		end
	end
end

UpdateChar = function(charModel)
	if not charModel then
		return
	end

	trackedHRP = charModel:WaitForChild("HumanoidRootPart")
end

if LocalPlayer.Character then
	UpdateChar(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(UpdateChar)
FindTarget = function()
	if not silentAimEnabled or not trackedHRP or not trackedHRP.Parent or not CurrentCamera then
		return nil, nil, nil
	end

	if not silentAimBodyParts or #silentAimBodyParts == 0 then
		return nil, nil, nil
	end

	local item
	local huge = math.huge

	for _, player in pairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			local targetHrp = player.Character:FindFirstChild("HumanoidRootPart")
			local targetHum = player.Character:FindFirstChildOfClass("Humanoid")
			if targetHrp and targetHum and targetHum.Health > 0 then
				local _, item2 = CurrentCamera:WorldToScreenPoint(targetHrp.Position)
				local Magnitude = (trackedHRP.Position - targetHrp.Position).Magnitude

				if item2 and Magnitude < huge then
					item = player
					huge = Magnitude
				end
			end
		end
	end

	if item and huge <= silentAimDistance and item.Character then
		local isReady = item.Character:FindFirstChild(silentAimBodyParts[math.random(1, #silentAimBodyParts)]) or item.Character:FindFirstChild("HumanoidRootPart")

		if isReady then
			return isReady, item, huge
		end
	end

	return nil, nil, nil
end

local connection

pcall(function()
	if not getgc or not hookfunction then
		return
	end

	if connection then
		connection:Disconnect()
		connection = nil
	end

	local state8
	local huge = math.huge

	connection = RunService.RenderStepped:Connect(function()
		local item3
		local bestDist = math.huge

		if not workspace.CurrentCamera then
			return
		end

		for _, player in pairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character then
				if player.Character:FindFirstChild("HumanoidRootPart") then
					if player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
						local targetHrp = player.Character.HumanoidRootPart
						local _, item4 = workspace.CurrentCamera:WorldToScreenPoint(targetHrp.Position)
						local localChar = LocalPlayer.Character
						local otherHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")
						local Magnitude = otherHrp and (otherHrp.Position - targetHrp.Position).Magnitude or math.huge

						if item4 and Magnitude < bestDist then
							item3 = player
							bestDist = Magnitude
						end
					end
				end
			end
		end

		state8 = item3
		huge = bestDist
	end)

	local item

	for _, v in pairs(getgc(true)) do
		if type(v) == "table" and type(rawget(v, "RaycastFromCam")) == "function" then
			item = v

			break
		end
	end

	if not item then
		return
	end

	if rawget(item, "IsRaped") then
		return
	end

	if not (table.isfrozen and table.isfrozen(item)) then
		item.IsRaped = true
	end

	local wrapC = newcclosure or function(f)
		return f
	end
	local item2
	local origRaycast = item.RaycastFromCam

	item2 = hookfunction(origRaycast, wrapC(function(param, param2)
		local origCall = typeof(item2) == "function" and item2 or origRaycast
		if not silentAimEnabled or silentAimMode ~= "Raycast" then
			return origCall(param, param2)
		end

		if not state8 or silentAimDistance < huge or not state8.Character then
			return origCall(param, param2)
		end

		if not silentAimBodyParts or #silentAimBodyParts <= 0 then
			return origCall(param, param2)
		end

		local targetHrp = state8.Character:FindFirstChild(silentAimBodyParts[math.random(1, #silentAimBodyParts)]) or state8.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return origCall(param, param2)
		end

		if not workspace.CurrentCamera then
			return origCall(param, param2)
		end

		local Position = workspace.CurrentCamera.CFrame.Position

		return {
			Instance = targetHrp,
			Position = targetHrp.Position,
			Normal = Vector3.new(0, 1, 0),
			Material = targetHrp.Material,
			Distance = (targetHrp.Position - Position).Magnitude
		}, (targetHrp.CFrame:ToObjectSpace(CFrame.new(targetHrp.Position)))
	end))
end)
UhhSwapCameraIG = false
RunService.RenderStepped:Connect(function()
	if not clone then
		return
	end

	local savedCFrame = clone.CFrame

	DestroyAllPM()

	if silentAimEnabled then
		if not workspace:FindFirstChild("GrabParts") then
			if silentAimMode == "Raycast" then
				local item
				local huge = math.huge

				for _, player in pairs(Players:GetPlayers()) do
					if player ~= LocalPlayer and player.Character then
						if player.Character:FindFirstChild("HumanoidRootPart") then
							if player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
								local targetHrp = player.Character.HumanoidRootPart
								local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
								local _, item2 = CurrentCamera:WorldToScreenPoint(targetHrp.Position)
								local Magnitude = myHRP and (myHRP.Position - targetHrp.Position).Magnitude or math.huge

								if item2 and Magnitude < huge then
									item = player
									huge = Magnitude
								end
							end
						end
					end
				end

				if item and huge <= silentAimDistance and playerMarkersEnabled then
					CreatePlayerMarker(item, Color3.fromRGB(255, 0, 0))
				end
			else
				local item, item2, item3 = FindTarget()

				if playerMarkersEnabled and item2 and item3 and item3 <= silentAimDistance then
					CreatePlayerMarker(item2, Color3.fromRGB(0, 170, 255))
				end

				if item and item ~= trackedHRP then
					local _, item4 = CurrentCamera:WorldToScreenPoint(item.Position)

					if item4 then
						if savedCFrame.LookVector:Dot((item.Position - savedCFrame.Position).Unit) > 0 then
							savedCFrame = CFrame.new(savedCFrame.Position, item.Position)
						end
					end
				end
			end
		end
	end

	CurrentCamera.CFrame = savedCFrame
end)
Players.PlayerRemoving:Connect(function(player)
	DestroyPM(player)
end)

local str = "Nothing"
local activeConn

AntiGrabF = function()
	if activeConn then
		activeConn:Disconnect()
	end

	activeConn = RunService.Heartbeat:Connect(function()
		if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head") then
			if LocalPlayer.Character.Head:FindFirstChild("PartOwner") then
				local targetHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				local humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")

				if targetHrp and humanoid then
					local savedCFrame = targetHrp.CFrame

					ReplicatedStorage.CharacterEvents.Struggle:FireServer()
					ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(targetHrp, 0)
					task.delay(1, function()
						ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(targetHrp, 0)
					end)

					if str == "Fling" then
						local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
						local partOwner = head and head:FindFirstChild("PartOwner")
						local isReady = partOwner and Players:FindFirstChild(partOwner.Value)

						if isReady and isReady.Character then
							local otherHrp = isReady.Character:FindFirstChild("HumanoidRootPart")

							if otherHrp then
								ReplicatedStorage.GrabEvents.SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
								ReplicatedStorage.GrabEvents.DestroyGrabLine:FireServer(otherHrp)

								local BodyVelocity = Instance.new("BodyVelocity")

								BodyVelocity.Parent = otherHrp
								BodyVelocity.Velocity = Vector3.new(-25, 25, 0)
								BodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
								Debris:AddItem(BodyVelocity, 0.5)
							end
						end
					elseif str == "Kill" then
						local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
						local partOwner = head and head:FindFirstChild("PartOwner")
						local isReady = partOwner and Players:FindFirstChild(partOwner.Value)

						if isReady and isReady.Character then
							local targetPart = isReady.Character:FindFirstChild("Head") or isReady.Character:FindFirstChild("Torso")
							local targetHRP = isReady.Character:FindFirstChild("HumanoidRootPart")
							if targetPart and targetHRP and SetNetworkOwner then
								SetNetworkOwner:FireServer(targetPart, targetHRP.CFrame)
							end
							task.wait(0.1)

							local Torso = isReady.Character:FindFirstChild("Torso")

							if Torso then
								local BodyVelocity = Instance.new("BodyVelocity")

								BodyVelocity.Parent = Torso
								BodyVelocity.Velocity = Vector3.new(11000, 0, 0)
								BodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
								Debris:AddItem(BodyVelocity, 0.5)
							end
						end
					end

					while LocalPlayer.IsHeld.Value and humanoid.Sit and task.wait() do
						humanoid.Sit = false
					end

					targetHrp.CFrame = savedCFrame
				end
			end
		end
	end)
end
UnAntiGrabF = function()
	if activeConn then
		activeConn:Disconnect()
		activeConn = nil
	end
end

local flag2 = false
local state, state2, state3

do
	local thread

	AntiBlobPause = false
	AntiBlobDrop = function()
		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		for _, child in pairs(workspace.PlotItems:GetChildren()) do
			if child.Name ~= "PlayersInPlots" then
				for _, subChild in pairs(child:GetChildren()) do
					if subChild.Name == "CreatureBlobman" and subChild:FindFirstChild("BlobmanSeatAndOwnerScript") and subChild:FindFirstChild("RightDetector") then
						if subChild.BlobmanSeatAndOwnerScript:FindFirstChild("CreatureDrop") then
							if subChild.RightDetector:FindFirstChild("RightWeld") then
								subChild.BlobmanSeatAndOwnerScript.CreatureDrop:FireServer(subChild.RightDetector.RightWeld, targetHrp)
								game:GetService("ReplicatedStorage").CharacterEvents.Struggle:FireServer(LocalPlayer)
							end
						end
					end
				end
			end
		end

		for _, child in pairs(game.Players:GetChildren()) do
			local childObj = workspace:FindFirstChild(child.Name .. "SpawnedInToys")

			if childObj then
				for _, subChild in pairs(childObj:GetChildren()) do
					if subChild.Name == "CreatureBlobman" and subChild:FindFirstChild("BlobmanSeatAndOwnerScript") and subChild:FindFirstChild("RightDetector") then
						if subChild.BlobmanSeatAndOwnerScript:FindFirstChild("CreatureDrop") then
							if subChild.RightDetector:FindFirstChild("RightWeld") then
								subChild.BlobmanSeatAndOwnerScript.CreatureDrop:FireServer(subChild.RightDetector.RightWeld, targetHrp)
								game:GetService("ReplicatedStorage").CharacterEvents.Struggle:FireServer(LocalPlayer)
							end
						end
					end
				end
			end
		end
	end
	AntiBlobFunc = function()
		flag2 = true

		if thread then
			task.cancel(thread)
			thread = nil
		end

		thread = task.spawn(function()
			while flag2 do
				if LocalPlayer.Character then
					if not LocalPlayer.Character:FindFirstChild("TruePositionPart") then
						local Part = Instance.new("Part")

						Part.Parent = LocalPlayer.Character
						Part.Name = "TruePositionPart"
						Part.Anchored = true
						Part.CFrame = CFrame.new(0, -100, 0)
					end

					if AntiBlobPause then
						local localChar = LocalPlayer.Character
						local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")
						local TruePositionPart = localChar and localChar:FindFirstChild("TruePositionPart")

						if targetHrp and TruePositionPart and TruePositionPart:FindFirstChild("RootAttachment") then
							TruePositionPart.RootAttachment.Parent = targetHrp
						end

						task.wait()

						continue
					end

					for _, child in pairs(LocalPlayer.Character:GetChildren()) do
						if child:IsA("BasePart") and child.Massless then
							child.Massless = false
							AntiBlobDrop()
						end

						if child.Name == "HumanoidRootPart" then
							if LocalPlayer.Character.HumanoidRootPart:FindFirstChild("RootAttachment") then
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()
								task.wait()

								if LocalPlayer.Character then
									if LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
										if LocalPlayer.Character.HumanoidRootPart:FindFirstChild("RootAttachment") then
											if LocalPlayer.Character:FindFirstChild("TruePositionPart") then
												LocalPlayer.Character.HumanoidRootPart.RootAttachment.Parent = LocalPlayer.Character.TruePositionPart
											end
										end
									end
								end
							end
						end
					end
				end

				task.wait()
			end
		end)
	end
	UnAntiBlobFunc = function()
		flag2 = false

		if thread then
			task.cancel(thread)
			thread = nil
		end

		if LocalPlayer.Character then
			if LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
				if LocalPlayer.Character:FindFirstChild("TruePositionPart") then
					if LocalPlayer.Character.TruePositionPart:FindFirstChild("RootAttachment") then
						LocalPlayer.Character.TruePositionPart.RootAttachment.Parent = LocalPlayer.Character.HumanoidRootPart
					end
				end
			end
		end
	end
	SitUnsit = function()
		Humanoid.Sit = true
		task.wait(0.1)
		Humanoid.Sit = false
	end
	gucciEnabled = false
	gucciBlobModel = false
	gucciPending = nil
	gucciLastFailTime = 0

	local workerThread

	GucciFunc = function()
		YesGucci = function(obj)
			return obj and obj.Parent and obj:IsDescendantOf(workspace) and obj:FindFirstChild("Gucci")
		end
		DestroyGucci = function()
			if workerThread then
				task.cancel(workerThread)
				workerThread = nil
			end

			if gucciBlobModel and gucciBlobModel.Parent and gucciBlobModel:FindFirstChild("Gucci") then
				DestroyToy:FireServer(gucciBlobModel)
			end

			gucciBlobModel = nil
		end
		WaitForStable = function()
			local item2 = #SpawnedInToys:GetChildren()
			local startTime = tick()

			repeat
				task.wait(0.1)

				local item3 = #SpawnedInToys:GetChildren()

				if item3 ~= item2 then
					item2 = item3
					startTime = tick()
				end
			until tick() - startTime > 0.3
		end
		ExistingBlobsIG = function()
			for _, child in ipairs(SpawnedInToys:GetChildren()) do
				if child.Name == "CreatureBlobman" and not child:FindFirstChild("Gucci") and not child:FindFirstChild("NoGucci") then
					local BoolValue = Instance.new("BoolValue")

					BoolValue.Name = "NoGucci"
					BoolValue.Parent = child
				end
			end
		end
		GucciHeadFunc = function(obj)
			if workerThread then
				task.cancel(workerThread)
				workerThread = nil
			end

			workerThread = task.spawn(function()
				while gucciEnabled and YesGucci(obj) do
					local Head = obj:FindFirstChild("Head")

					if Head then
						Head.CFrame = CFrame.new(Head.Position.X, 1e12, Head.Position.Z)
					end

					task.wait(0.01)
				end
			end)
		end
		RunOldGucci = function(param)
			if not YesGucci(param) then
				return
			end

			if not LocalPlayer.Character then
				return
			end

			local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid") or LocalPlayer.Character:WaitForChild("Humanoid", 5)
			local targetHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or LocalPlayer.Character:WaitForChild("HumanoidRootPart", 5)

			if not humanoid or not targetHrp or humanoid.Health <= 0 then
				return
			end

			local isReady = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) <= 150 and 0.2 or 0.45

			AntiBlobPause = true

			local TruePositionPart = LocalPlayer.Character:FindFirstChild("TruePositionPart")

			if TruePositionPart and TruePositionPart:FindFirstChild("RootAttachment") then
				TruePositionPart.RootAttachment.Parent = targetHrp
			end

			local savedCFrame = targetHrp.CFrame
			local VehicleSeat = param:FindFirstChild("VehicleSeat") or param:WaitForChild("VehicleSeat", 3)
			local Head = param:FindFirstChild("Head") or param:WaitForChild("Head", 3)
			local GrabbableHitbox = param:FindFirstChild("GrabbableHitbox") or param:WaitForChild("GrabbableHitbox", 3)
			local flag7 = true
			local flag8 = true

			task.spawn(function()
				local startTime = tick()

				while GrabbableHitbox and Head and tick() - startTime < 0.3 and (not Head:FindFirstChild("PartOwner") or Head.PartOwner.Value ~= LocalPlayer.Name) do
					pcall(function()
						SetNetworkOwner:FireServer(GrabbableHitbox, GrabbableHitbox.CFrame)
					end)
					task.wait()
				end
			end)
			task.spawn(function()
				local startTime = tick()

				while tick() - startTime < 0.3 do
					for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
						if child:IsA("BasePart") then
							child.Velocity = Vector3.zero
							child.RotVelocity = Vector3.zero
						end
					end

					task.wait()
				end
			end)
			task.spawn(function()
				while flag8 do
					if humanoid.SeatPart == VehicleSeat then
						while true do
							task.wait()

							if humanoid.SeatPart ~= VehicleSeat then
								break
							elseif not flag8 then
								break
							end
						end

						if flag8 then
							flag8 = false

							if targetHrp and targetHrp.Parent then
								targetHrp.CFrame = savedCFrame
								targetHrp.AssemblyLinearVelocity = Vector3.zero
								targetHrp.AssemblyAngularVelocity = Vector3.zero
							end

							humanoid.Sit = false
							humanoid.PlatformStand = false
							humanoid:ChangeState(Enum.HumanoidStateType.Running)
						end

						return
					else
						task.wait()
					end
				end
			end)
			task.defer(function()
				local startTime = tick()

				while flag7 and tick() - startTime < isReady do
					if VehicleSeat and VehicleSeat.Parent and VehicleSeat.Occupant ~= humanoid then
						VehicleSeat:Sit(humanoid)
					end

					task.wait(0.01)
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					task.wait(0.01)
				end

				flag7 = false
			end)
			task.defer(function()
				while flag7 do
					pcall(function()
						ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(targetHrp, 0.095)
					end)
					task.wait(0.01)
				end
			end)
			task.wait()
			humanoid.Sit = false
			humanoid:ChangeState(Enum.HumanoidStateType.Running)

			if targetHrp.Parent then
				targetHrp.CFrame = savedCFrame
				task.spawn(function()
					for i = 1, 5 do
						for _, descendant in ipairs(LocalPlayer.Character:GetDescendants()) do
							if descendant:IsA("BasePart") then
								descendant.Velocity = Vector3.zero
								descendant.RotVelocity = Vector3.zero
								descendant.AssemblyLinearVelocity = Vector3.zero
								descendant.AssemblyAngularVelocity = Vector3.zero
							end
						end

						task.wait()
					end
				end)
			end

			for _, descendant in ipairs(param:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.CanCollide = false
					descendant.CanTouch = false
					descendant.CanQuery = false
				end
			end

			local HumanoidCreature = param:FindFirstChild("HumanoidCreature")

			if HumanoidCreature then
				HumanoidCreature:Destroy()
			end

			if workspace:FindFirstChild("GrabParts") then
				workspace:FindFirstChild("GrabParts"):Destroy()
			end

			local GrabbingScript = LocalPlayer.Character:FindFirstChild("GrabbingScript")

			if GrabbingScript then
				GrabbingScript.Enabled = false
				task.wait()
				GrabbingScript.Enabled = true

				if flag2 then
					local otherHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
					local TruePositionPart2 = LocalPlayer.Character:FindFirstChild("TruePositionPart")

					if otherHrp and TruePositionPart2 then
						local RootAttachment = TruePositionPart2:FindFirstChild("RootAttachment")

						if RootAttachment then
							RootAttachment.Parent = otherHrp
						end
					end
				end

				if FreeGPGucci then
					if FurtherReachBoughtNotifier then
						FurtherReachBoughtNotifier.Parent = ReplicatedFirst
					end
					local gamepassEvents = findChildPath(ReplicatedStorage, "GamepassEvents")
					if LimitedTimeToyEvent and gamepassEvents then
						LimitedTimeToyEvent.Parent = gamepassEvents
						LimitedTimeToyEvent.Name = "FurtherReachBoughtNotifier"
						task.delay(0.1, function()
							pcall(function()
								LimitedTimeToyEvent:FireServer()
							end)
						end)
					end
				end
			end

			task.delay(0.5, function()
				local targetHumanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

				if targetHumanoid then
					targetHumanoid.Sit = false
					targetHumanoid.PlatformStand = false
					targetHumanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
					targetHumanoid:ChangeState(Enum.HumanoidStateType.Running)
				end
			end)
			GucciHeadFunc(param)
			task.delay(1, function()
				AntiBlobPause = false
			end)
		end
		WaitOutPlotGucci = function()
			local InPlot = LocalPlayer:FindFirstChild("InPlot")

			while gucciEnabled and InPlot and InPlot.Value do
				InPlot.Changed:Wait()
			end

			return gucciEnabled
		end
		StartGucci = function(param)
			if gucciPending then
				return
			end

			gucciPending = true

			if not WaitOutPlotGucci() then
				gucciPending = false

				return
			end


			if param and YesGucci(gucciBlobModel) then
				SitUnsit()
				RunOldGucci(gucciBlobModel)
				gucciLastFailTime = tick()
				task.delay(0.3, function()
				end)
				gucciPending = false

				return
			end

			WaitForStable()
			SitUnsit()
			ExistingBlobsIG()

			local item2
			local val = tick() + 6

			repeat
				ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("CreatureBlobman", HumanoidRootPart.CFrame * CFrame.new(0, 1e9, 0), Vector3.new(0, -15.716, 0))

				local val2 = tick() + 0.1

				repeat
					for _, child in ipairs(SpawnedInToys:GetChildren()) do
						if child.Name == "CreatureBlobman" and not child:FindFirstChild("Gucci") and not child:FindFirstChild("NoGucci") then
							item2 = child

							break
						end
					end

					task.wait()
				until item2 or val2 < tick()
			until item2 or val < tick()

			if not item2 then
				gucciLastFailTime = tick()
				task.delay(0.3, function()
				end)
				gucciPending = false

				return
			end

			local BoolValue = Instance.new("BoolValue")

			BoolValue.Name = "Gucci"
			BoolValue.Parent = item2
			gucciBlobModel = item2
			gucciLastFailTime = tick()
			RunOldGucci(item2)
			task.delay(0.3, function()
			end)
			gucciPending = false
		end
		task.spawn(function()
			while true do
				if gucciEnabled then
					if not YesGucci(gucciBlobModel) then
						gucciBlobModel = nil
						if tick() - gucciLastFailTime > 0.1 then
							StartGucci()
						end
					end

					if YesGucci(gucciBlobModel) and not gucciPending then
						local VehicleSeat = gucciBlobModel:FindFirstChild("VehicleSeat")
						if VehicleSeat and VehicleSeat:IsA("VehicleSeat") and VehicleSeat.Occupant and VehicleSeat.Occupant ~= Humanoid then
							local occupantPlayer = Players:GetPlayerFromCharacter(VehicleSeat.Occupant.Parent)
							local offenderName = occupantPlayer and occupantPlayer.Name or "Someone"
							Rayfield:Notify({
								Title = "ReEnabling Gucci",
								Content = offenderName .. " tried to remove your gucci!",
								Duration = 5
							})
							DestroyGucci()
							gucciLastFailTime = 0
							SitUnsit()
							ExistingBlobsIG()
							StartGucci()
						end
					end
				end

				task.wait()
			end
		end)
		SpawnedInToys.ChildRemoved:Connect(function(child)
			if gucciEnabled and child == gucciBlobModel then
				gucciBlobModel = nil
				gucciLastFailTime = 0
				SitUnsit()
				ExistingBlobsIG()
				StartGucci()
			end
		end)
		LocalPlayer.CharacterAdded:Connect(function()
			if gucciEnabled then
				task.wait(0.5)
				DestroyGucci()
				gucciLastFailTime = 0
				ExistingBlobsIG()
				StartGucci()
			end
		end)

		return StartGucci, DestroyGucci, SitUnsit
	end

	local item

	do
		do
			startGucci, destroyGucci, item = GucciFunc()
			tractorInvisEnabled = false
			tractorInvisModel = false
			tractorInvisPending = nil
			invisLastFailTime = 0

			do
				local flag7 = false

				TFInvis = function()
					YesInvis = function(obj)
						return obj and obj.Parent and obj:IsDescendantOf(workspace) and obj:FindFirstChild("Invis")
					end
					DestroyTractor = function()
						if tractorInvisModel and tractorInvisModel.Parent and tractorInvisModel:FindFirstChild("Invis") then
							DestroyToy:FireServer(tractorInvisModel)
						end

						tractorInvisModel = nil
					end
					WaitForStableInvis = function()
						local item2 = #SpawnedInToys:GetChildren()
						local startTime = tick()

						repeat
							task.wait(0.1)

							local item3 = #SpawnedInToys:GetChildren()

							if item3 ~= item2 then
								item2 = item3
								startTime = tick()
							end
						until tick() - startTime > 0.3
					end
					ExistingTractorsIG = function()
						for _, child in ipairs(SpawnedInToys:GetChildren()) do
							if (child.Name == "TractorGreen" or child.Name == "TractorGreen1") and not child:FindFirstChild("Invis") and not child:FindFirstChild("NoInvis") then
								local BoolValue = Instance.new("BoolValue")

								BoolValue.Name = "NoInvis"
								BoolValue.Parent = child
							end
						end
					end
					RunOldInvis = function(param)
						if not YesInvis(param) then
							return
						end

						if not LocalPlayer.Character then
							return
						end

						local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid") or LocalPlayer.Character:WaitForChild("Humanoid", 5)
						local targetHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or LocalPlayer.Character:WaitForChild("HumanoidRootPart", 5)

						if not humanoid or not targetHrp or humanoid.Health <= 0 then
							return
						end

						local isReady = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) <= 150 and 0.3 or 0.55

						AntiBlobPause = true

						local TruePositionPart = LocalPlayer.Character:FindFirstChild("TruePositionPart")

						if TruePositionPart and TruePositionPart:FindFirstChild("RootAttachment") then
							TruePositionPart.RootAttachment.Parent = targetHrp
						end

						local savedCFrame = targetHrp.CFrame
						local VehicleSeat = param:FindFirstChildWhichIsA("VehicleSeat", true)
						local flag8 = true
						local flag9 = true

						if not VehicleSeat then
							AntiBlobPause = false

							return
						end

						task.spawn(function()
							local startTime = tick()

							while tick() - startTime < 0.3 do
								for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
									if child:IsA("BasePart") then
										child.Velocity = Vector3.zero
										child.RotVelocity = Vector3.zero
									end
								end

								task.wait()
							end
						end)
						task.spawn(function()
							while flag9 do
								if humanoid.SeatPart == VehicleSeat then
									while true do
										task.wait()

										if humanoid.SeatPart ~= VehicleSeat then
											break
										elseif not flag9 then
											break
										end
									end

									if flag9 then
										flag9 = false

										if targetHrp and targetHrp.Parent then
											targetHrp.CFrame = savedCFrame
											targetHrp.AssemblyLinearVelocity = Vector3.zero
											targetHrp.AssemblyAngularVelocity = Vector3.zero
										end

										humanoid.Sit = false
										humanoid.PlatformStand = false
										humanoid:ChangeState(Enum.HumanoidStateType.Running)
									end

									return
								else
									task.wait()
								end
							end
						end)
						task.defer(function()
							local startTime = tick()

							while flag8 and tick() - startTime < isReady do
								if VehicleSeat and VehicleSeat.Parent and VehicleSeat.Occupant ~= humanoid then
									VehicleSeat:Sit(humanoid)
								end

								task.wait(0.01)
								humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
								task.wait(0.01)
							end

							flag8 = false
						end)
						task.defer(function()
							while flag8 do
								pcall(function()
									RagdollRemote:FireServer(targetHrp, 0)
								end)
								task.wait(0.01)
							end
						end)
						task.wait()
						humanoid.Sit = false
						humanoid:ChangeState(Enum.HumanoidStateType.Running)

						if targetHrp.Parent then
							targetHrp.CFrame = savedCFrame
							task.spawn(function()
								for i = 1, 5 do
									for _, descendant in ipairs(LocalPlayer.Character:GetDescendants()) do
										if descendant:IsA("BasePart") then
											descendant.Velocity = Vector3.zero
											descendant.RotVelocity = Vector3.zero
											descendant.AssemblyLinearVelocity = Vector3.zero
											descendant.AssemblyAngularVelocity = Vector3.zero
										end
									end

									task.wait()
								end
							end)
						end

						for _, descendant in ipairs(param:GetDescendants()) do
							if descendant:IsA("BasePart") then
								descendant.CanCollide = false
								descendant.CanTouch = false
								descendant.CanQuery = false
							end
						end

						task.delay(0.5, function()
							local targetHumanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

							if targetHumanoid then
								targetHumanoid.Sit = false
								targetHumanoid.PlatformStand = false
								targetHumanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
								targetHumanoid:ChangeState(Enum.HumanoidStateType.Running)
							end

							if flag2 and LocalPlayer.Character then
								local otherHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
								local TruePositionPart2 = LocalPlayer.Character:FindFirstChild("TruePositionPart")

								if otherHrp and TruePositionPart2 then
									local RootAttachment = TruePositionPart2:FindFirstChild("RootAttachment")

									if RootAttachment then
										RootAttachment.Parent = otherHrp
									end
								end
							end
						end)
					end
					task.delay(1, function()
						AntiBlobPause = false
					end)
					WaitOutPlotInvis = function()
						local InPlot = LocalPlayer:FindFirstChild("InPlot")

						if not InPlot or not InPlot.Value then
							return true
						end

						if flag7 then
							return false
						end

						flag7 = true

						while tractorInvisEnabled and InPlot.Value do
							InPlot.Changed:Wait()
						end

						flag7 = false

						return tractorInvisEnabled
					end
					StartTInvis = function(param)
						if tractorInvisPending then
							return
						end

						tractorInvisPending = true

						if not WaitOutPlotInvis() then
							tractorInvisPending = false

							return
						end


						if param and YesInvis(tractorInvisModel) then
							item()
							RunOldInvis(tractorInvisModel)
							invisLastFailTime = tick()
							task.delay(0.3, function()
							end)
							tractorInvisPending = false

							return
						end

						WaitForStableInvis()
						item()
						ExistingTractorsIG()

						local item2
						local val = tick() + 6

						repeat
							SpawnToy:InvokeServer("TractorGreen", HumanoidRootPart.CFrame * CFrame.new(0, 1e9, 0), Vector3.new(0, 59.667, 0))

							local val2 = tick() + 0.1

							repeat
								for _, child in ipairs(SpawnedInToys:GetChildren()) do
									if (child.Name == "TractorGreen" or child.Name == "TractorGreen1") and not child:FindFirstChild("Invis") and not child:FindFirstChild("NoInvis") then
										item2 = child

										break
									end
								end

								task.wait()
							until item2 or val2 < tick()
						until item2 or val < tick()

						if not item2 then
							invisLastFailTime = tick()
							task.delay(0.3, function()
							end)
							tractorInvisPending = false

							return
						end

						local BoolValue = Instance.new("BoolValue")

						BoolValue.Name = "Invis"
						BoolValue.Parent = item2
						tractorInvisModel = item2
						invisLastFailTime = tick()
						RunOldInvis(item2)
						task.delay(0.3, function()
						end)
						tractorInvisPending = false
					end
					task.spawn(function()
						while true do
							if tractorInvisEnabled then
								if not YesInvis(tractorInvisModel) then
									tractorInvisModel = nil
									if tick() - invisLastFailTime > 0.1 then
										StartTInvis()
									end
								end

								if YesInvis(tractorInvisModel) and not tractorInvisPending then
									local VehicleSeat = tractorInvisModel:FindFirstChildWhichIsA("VehicleSeat", true)
									if VehicleSeat and VehicleSeat:IsA("VehicleSeat") and VehicleSeat.Occupant and VehicleSeat.Occupant ~= Humanoid then
										local occupantPlayer = Players:GetPlayerFromCharacter(VehicleSeat.Occupant.Parent)
										local offenderName = occupantPlayer and occupantPlayer.Name or "Someone"
										Rayfield:Notify({
											Title = "ReEnabling Invis",
											Content = offenderName .. " tried to remove your invis!",
											Duration = 5
										})
										DestroyTractor()
										invisLastFailTime = 0
										item()
										ExistingTractorsIG()
										StartTInvis()
									end
								end
							end

							task.wait()
						end
					end)
					SpawnedInToys.ChildRemoved:Connect(function(child)
						if tractorInvisEnabled and child == tractorInvisModel then
							tractorInvisModel = nil
							invisLastFailTime = 0
							item()
							ExistingTractorsIG()
							StartTInvis()
						end
					end)
					LocalPlayer.CharacterAdded:Connect(function()
						if tractorInvisEnabled then
							task.wait(0.5)
							DestroyTractor()
							invisLastFailTime = 0
							ExistingTractorsIG()

							if not flag7 then
								StartTInvis()
							end
						end
					end)

					return StartTInvis, DestroyTractor, item
				end
			end
		end
	end

	startTractorInvis, destroyTractorInvis, triggerGucciOnInvis = TFInvis()
	SpawnAK = function(param, param2)
		if not LocalPlayer.CanSpawnToy.Value then
			LocalPlayer.CanSpawnToy.Changed:Wait()
		end

		local state8
		local activeConn5

		activeConn5 = SpawnedInToys.ChildAdded:Connect(function(child)
			if child.Name == param or child.Name == "AntiKickShuriken" then
				state8 = child
				activeConn5:Disconnect()
			end
		end)
		task.spawn(function()
			SpawnToy:InvokeServer(param, param2, Vector3.new())
		end)

		local val = tick() + 1

		while true do
			task.wait()

			if state8 then
				break
			elseif val < tick() then
				break
			end
		end

		if activeConn5 and activeConn5.Connected then
			activeConn5:Disconnect()
		end

		return state8
	end
	state = nil

	do
		local state8
		local flag7 = false

		state2 = false
		state3 = false

		local antiKickShurikens = {
			"Isn't RuHub so cool?",
			"Hmph! >_<",
			"My psychic abilities are why you arent kicked!",
			"Screw you...",
			"Youre such a noob.",
			"Are you ignoring me? >:(",
			"RuHub is the best FTAP script ever. Disagree and I'll throw you into a wall :)",
			"I was the one who destroyed the monster association, did you know that?",
			"The grab physics in this game remind me of my own psychic abilities...",
			"FTAP clans are pretty annoying, dont ya think?",
			"Do you think I'm annoying....?",
			"I would let rurur123 crack me...."
		}

		do
			TatsumakiAK = function(charModel)
				local targetHrp = charModel:WaitForChild("HumanoidRootPart")

				if state then
					state:Destroy()
				end

				local Part = Instance.new("Part")

				Part.Size = Vector3.new(1, 1, 1)
				Part.Transparency = 1
				Part.Anchored = true
				Part.CanCollide = false
				Part.CanQuery = false
				Part.CanTouch = false
				Part.Parent = WorkspaceService
				state = Part

				local BillboardGui = Instance.new("BillboardGui")

				BillboardGui.Size = UDim2.new(0, 260, 0, 260)
				BillboardGui.AlwaysOnTop = true
				BillboardGui.LightInfluence = 0
				BillboardGui.MaxDistance = 50
				BillboardGui.Parent = Part
				BillboardGui.Adornee = Part

				local ImageLabel = Instance.new("ImageLabel")

				ImageLabel.Size = UDim2.new(1, 0, 1, 0)
				ImageLabel.BackgroundTransparency = 1
				ImageLabel.Image = "rbxassetid://90395142339029"
				ImageLabel.Parent = BillboardGui

				local TextLabel = Instance.new("TextLabel")

				TextLabel.Size = UDim2.new(0.9, 0, 0.4, 0)
				TextLabel.Position = UDim2.new(0.05, 0, 0.55, 0)
				TextLabel.BackgroundTransparency = 1
				TextLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
				TextLabel.Font = Enum.Font.Arcade
				TextLabel.TextWrapped = true
				TextLabel.TextScaled = true
				TextLabel.TextStrokeTransparency = 0
				TextLabel.Parent = ImageLabel

				local UITextSizeConstraint = Instance.new("UITextSizeConstraint")

				UITextSizeConstraint.MinTextSize = 8
				UITextSizeConstraint.MaxTextSize = 22
				UITextSizeConstraint.Parent = TextLabel
				RunService.RenderStepped:Connect(function()
					if not Part or not Part.Parent then
						return
					end

					Part.Position = targetHrp.CFrame:PointToWorldSpace(Vector3.new(0, 0, 0))

					if LocalPlayer.CameraMode == Enum.CameraMode.Classic and (CurrentCamera.CFrame.Position - targetHrp.Position).Magnitude > 6 then
						BillboardGui.Enabled = false
					else
						BillboardGui.Enabled = true
					end
				end)
				TatsSpeaking = function(param)
					TextLabel.Text = ""

					for i = 1, #param do
						TextLabel.Text = param:sub(1, i)
						task.wait(0.04)
					end
				end
				NextLine = function()
					local savedNoCollideProps = {}

					for _, v in ipairs(antiKickShurikens) do
						if v ~= state8 then
							table.insert(savedNoCollideProps, v)
						end
					end

					local item2 = savedNoCollideProps[math.random(1, #savedNoCollideProps)]

					state8 = item2

					return item2
				end
				task.spawn(function()
					if not flag7 then
						flag7 = true
						TatsSpeaking("I was sent here so you don't get kicked...what a waste of my time")
						task.wait(3)
						TextLabel.Text = ""
						task.wait(10)
					end

					while Part and Part.Parent do
						TatsSpeaking(NextLine())
						task.wait(3)
						TextLabel.Text = ""
						task.wait(10)
					end
				end)
			end
		end
	end

	GetBurger = function()
		local item2

		if GetPlayerInPlot and GetPlayerInPlot() and GetOwnedPlotFolder then
			item2 = GetOwnedPlotFolder()
		end

		if item2 and item2.Parent then
			local FoodHamburger = item2:FindFirstChild("FoodHamburger")

			if FoodHamburger then
				return FoodHamburger
			end
		end

		if not SpawnedInToys or not SpawnedInToys.Parent then
			SpawnedInToys = WorkspaceService:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
		end

		if SpawnedInToys then
			return SpawnedInToys:FindFirstChild("FoodHamburger")
		end

		return nil
	end
	BurgerANO = function()
		local state8
		local Heartbeat = RunService.Heartbeat
		local offsetVec = Vector3.new(0, -10, 0)

		Vector3.new(0, 500, 0)

		local num3 = 0
		local num4 = 0

		ANOConn = Heartbeat:Connect(function()
			if not ANO then
				return
			end

			if not Character then
				return
			end

			local humanoid = Character:FindFirstChild("Humanoid")

			if not humanoid or not (humanoid.Health > 0) then
				return
			end

			local targetHrp = Character:FindFirstChild("HumanoidRootPart")

			if not targetHrp then
				return
			end

			local LeftGripAttachment = Character:FindFirstChild("LeftGripAttachment", true)
			local cFrame = CFrame.new(targetHrp.Position.X, targetHrp.Position.Y + 500, targetHrp.Position.Z)
			local val = cFrame * CFrame.new(0, 0, -1)

			if not state8 or not state8.Parent then
				state8 = nil
				num3 = 0

				repeat
					state8 = GetBurger()

					if state8 and state8.Parent then
						break
					end

					if LocalPlayer.CanSpawnToy.Value then
						pcall(function()
							SpawnToy:InvokeServer("FoodHamburger", cFrame, Vector3.new(0, -35, 0))
						end)
					end

					Heartbeat:Wait()
				until not ANO or state8 and state8.Parent
			end

			if not state8 or not state8.Parent then
				state8 = nil
				num3 = 0

				return
			end

			local HoldPart = state8:FindFirstChild("HoldPart")

			if not HoldPart then
				state8 = nil
				num3 = 0

				return
			end

			local RigidConstraint = HoldPart:FindFirstChild("RigidConstraint")

			if RigidConstraint and RigidConstraint.Attachment1 and LeftGripAttachment and RigidConstraint.Attachment1 ~= LeftGripAttachment and RigidConstraint.Attachment1.Name ~= "LeftGripAttachment" then
				pcall(function()
					HoldPart.DropItemRemoteFunction:InvokeServer(state8, val, offsetVec)
				end)
				state8 = nil
				num3 = 0

				if LocalPlayer.CanSpawnToy.Value then
					pcall(function()
						SpawnToy:InvokeServer("FoodHamburger", cFrame, Vector3.new(0, -35, 0))
					end)
				end

				return
			end

			local HoldingPlayer = HoldPart:FindFirstChild("HoldingPlayer")

			if HoldingPlayer and HoldingPlayer.Value and HoldingPlayer.Value ~= LocalPlayer then
				pcall(function()
					HoldPart.DropItemRemoteFunction:InvokeServer(state8, val, offsetVec)
				end)
				state8 = nil
				num3 = 0

				if LocalPlayer.CanSpawnToy.Value then
					pcall(function()
						SpawnToy:InvokeServer("FoodHamburger", cFrame, Vector3.new(0, -35, 0))
					end)
				end

				return
			end

			if num3 >= 10 then
				return
			end

			if os.clock() - num4 < 0.03 then
				return
			end

			num4 = os.clock()
			num3 += 1

			local item2 = state8
			local holdPart = HoldPart

			task.delay(0.35, function()
				num3 = math.max(0, num3 - 1)
			end)
			task.spawn(function()
				pcall(function()
					holdPart.HoldItemRemoteFunction:InvokeServer(item2, Character)
				end)
				pcall(function()
					holdPart.DropItemRemoteFunction:InvokeServer(item2, val, offsetVec)
				end)
			end)
		end)
	end
	BreakPCLDOn = false
	BreakPCLDToken = 0
	BreakPCLDConn = nil
	IgnoreNextReset = 0
	BreakPCLDRNR = false
	ResetCharAK = function(enabled)
		if Humanoid and Humanoid.Health > 0 then
			if enabled then
				Rayfield:Notify({
					Title = "Anti Kick",
					Content = "Breaking PCLD...",
					Duration = 3
				})
			end

			IgnoreNextReset += 1
			Humanoid.Health = 0
		end
	end
	HookCharFuncAK = function(charModel, param)
		if BreakPCLDConn then
			BreakPCLDConn:Disconnect()
		end

		if not charModel:WaitForChild("Humanoid", 5) or not BreakPCLDOn or param ~= BreakPCLDToken then
			return
		end

		BreakPCLDConn = Humanoid.Died:Connect(function()
			if IgnoreNextReset > 0 then
				IgnoreNextReset -= 1
			else
				BreakPCLDRNR = true
			end
		end)

		if BreakPCLDRNR then
			BreakPCLDRNR = false
			task.delay(0.2, function()
				if BreakPCLDOn and param == BreakPCLDToken then
					ResetCharAK(true)
				end
			end)
		end
	end
	LocalPlayer.CharacterAdded:Connect(function(character)
		HookCharFuncAK(character, BreakPCLDToken)
	end)
	antiLagEnabled = false
	autoAntiLagTriggered = false
	AntiLagFunc = function(enabled)
		antiLagEnabled = enabled
		local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
		local charBeamMove = playerScripts and playerScripts:FindFirstChild("CharacterAndBeamMove")
		if charBeamMove then
			charBeamMove.Enabled = not enabled
		end
	end

	do
		local Combat = Window:CreateTab("Combat", "swords")

		Combat:CreateSection("Silent Aim")
		Combat:CreateDropdown({
			Name = "Silent Aim Type",
			Options = {
				"Raycast (recommended!)",
				"CameraClone (Lower level executors)"
			},
			CurrentOption = { "Raycast (recommended!)" },
			MultipleOptions = false,
			Callback = function(selectedOpts)
				local item2 = selectedOpts[1]

				if item2 == "Raycast (recommended!)" then
					silentAimMode = "Raycast"
				elseif item2 == "CameraClone (Lower level executors)" then
					silentAimMode = "CameraClone"
				end

				DestroyAllPM()
			end
		})
		Combat:CreateSlider({
			Name = "Silent Aim Distance",
			Range = {
				30,
				50
			},
			Increment = 1,
			CurrentValue = 30,
			Callback = function(sliderVal)
				silentAimDistance = sliderVal
			end
		})
		Combat:CreateToggle({
			Name = "Silent Aim",
			CurrentValue = false,
			Flag = "SilentA",
			Callback = function(enabled)
				SilentAimWanted = enabled
				silentAimEnabled = enabled

				if not enabled then
					DestroyAllPM()
				end
			end
		})
		RunService.RenderStepped:Connect(function()
			local Head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
			local isReady = Head and workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.Position - Head.Position).Magnitude < 2

			if SilentAimWanted and silentAimMode == "Raycast" then
				if isReady then
					silentAimEnabled = true
				else
					if silentAimEnabled then
						DestroyAllPM()
					end

					silentAimEnabled = false
				end
			elseif SilentAimWanted then
				silentAimEnabled = true
			else
				silentAimEnabled = false
			end
		end)
		Combat:CreateToggle({
			Name = "Player Markers",
			CurrentValue = false,
			Flag = "PlayerM",
			Callback = function(enabled)
				playerMarkersEnabled = enabled

				if not enabled then
					DestroyAllPM()
				end
			end
		})
		Combat:CreateSection("Visual/Other")
		Combat:CreateDropdown({
			Name = "ESP Type",
			Options = {
				"Highlight",
				"Labels",
				"PCLD",
				"Anti Kick"
			},
			CurrentOption = { "Highlight" },
			MultipleOptions = true,
			Flag = "ESPTYPE",
			Callback = function(selectedOpts)
				ESPType = selectedOpts

				if not ESP then
					return
				end

				ESPOff()

				if table.find(ESPType, "PCLD") then
					ApplyPCLD()
					StartPCLDList()
				else
					StopPCLDList()
				end

				if table.find(ESPType, "Anti Kick") then
					AddAntiKickHighlight()
					StartAKESPL()
				else
					StopAKESPL()
				end

				for _, player in ipairs(Players:GetPlayers()) do
					CreateH(player)
				end
			end
		})
		Combat:CreateToggle({
			Name = "ESP",
			CurrentValue = false,
			Flag = "ESPT",
			Callback = function(enabled)
				ESP = enabled

				if enabled then
					if table.find(ESPType, "PCLD") then
						ApplyPCLD()
						StartPCLDList()
					end

					if table.find(ESPType, "Anti Kick") then
						AddAntiKickHighlight()
						StartAKESPL()
					end

					for _, player in ipairs(Players:GetPlayers()) do
						CreateH(player)
					end
				else
					StopPCLDList()
					StopAKESPL()
					ESPOff()
				end
			end
		})
		InstaEscap = false
		Combat:CreateToggle({
			Name = "Instant Escape Keybind (Space)",
			CurrentValue = false,
			Flag = "IEK",
			Callback = function(enabled)
				InstaEscap = enabled
			end
		})
		InstaEscapeFunc = function(param, param2)
			if param2 ~= Enum.UserInputState.Begin or not InstaEscap or not LocalPlayer.IsHeld.Value then
				return Enum.ContextActionResult.Pass
			end

			ReplicatedStorage.CharacterEvents.Struggle:FireServer()
			task.wait()
			ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(HumanoidRootPart, 0)

			return Enum.ContextActionResult.Sink
		end
		game:GetService("ContextActionService"):BindActionAtPriority("InstantEscape", InstaEscapeFunc, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space)
		Combat:CreateSlider({
			Name = "FOV",
			Range = {
				70,
				120
			},
			Increment = 1,
			Suffix = "",
			CurrentValue = 70,
			Flag = "FOV",
			Callback = function(sliderVal)
				workspace.CurrentCamera.FieldOfView = sliderVal
			end
		})
		PerformanceUIGui = nil
		PerformanceUIFpsConn = nil
		PerformanceUIEnabled = false
		Combat:CreateToggle({
			Name = "Performance Bar",
			CurrentValue = false,
			Flag = "PerformanceUI",
			Callback = function(enabled)
				PerformanceUIEnabled = enabled

				if not enabled then
					if PerformanceUIFpsConn then
						PerformanceUIFpsConn:Disconnect()
						PerformanceUIFpsConn = nil
					end

					if PerformanceUIGui then
						PerformanceUIGui:Destroy()
						PerformanceUIGui = nil
					end

					return
				end

				if PerformanceUIGui then
					PerformanceUIGui:Destroy()
					PerformanceUIGui = nil
				end

				local ScreenGui = Instance.new("ScreenGui")

				ScreenGui.Name = "PerformanceUI"
				ScreenGui.IgnoreGuiInset = true
				ScreenGui.ResetOnSpawn = false
				ScreenGui.DisplayOrder = 999999
				ScreenGui.Parent = game:GetService("CoreGui")
				PerformanceUIGui = ScreenGui

				local Frame = Instance.new("Frame")

				Frame.Parent = ScreenGui
				Frame.AnchorPoint = Vector2.new(0.5, 0)
				Frame.Size = UDim2.fromOffset(265, 32)
				Frame.BackgroundColor3 = Color3.fromRGB(28, 44, 36)
				Frame.BackgroundTransparency = 0.35
				Frame.BorderSizePixel = 0

				local UICorner = Instance.new("UICorner")

				UICorner.CornerRadius = UDim.new(0, 8)
				UICorner.Parent = Frame

				local UIStroke = Instance.new("UIStroke")

				UIStroke.Parent = Frame
				UIStroke.Color = Color3.fromRGB(55, 80, 68)
				UIStroke.Thickness = 1.2

				local TextLabel = Instance.new("TextLabel")

				TextLabel.Parent = Frame
				TextLabel.BackgroundTransparency = 1
				TextLabel.Position = UDim2.fromOffset(21, 0)
				TextLabel.Size = UDim2.fromOffset(56, 32)
				TextLabel.Font = Enum.Font.GothamSemibold
				TextLabel.TextSize = 14
				TextLabel.RichText = true
				TextLabel.TextColor3 = Color3.fromRGB(225, 240, 232)
				TextLabel.TextXAlignment = Enum.TextXAlignment.Left
				TextLabel.Text = "<font color='#5FAF87'>RuHub</font>"

				local Frame2 = Instance.new("Frame")

				Frame2.Parent = Frame
				Frame2.AnchorPoint = Vector2.new(0.5, 0)
				Frame2.Position = UDim2.fromOffset(84, 0)
				Frame2.Size = UDim2.new(0, 1, 1, 0)
				Frame2.BackgroundColor3 = Color3.fromRGB(225, 240, 232)
				Frame2.BackgroundTransparency = 0.45
				Frame2.BorderSizePixel = 0

				local TextLabel2 = Instance.new("TextLabel")

				TextLabel2.Parent = Frame
				TextLabel2.BackgroundTransparency = 1
				TextLabel2.Position = UDim2.fromOffset(96, 0)
				TextLabel2.Size = UDim2.fromOffset(68, 32)
				TextLabel2.Font = Enum.Font.GothamSemibold
				TextLabel2.TextSize = 14
				TextLabel2.TextColor3 = Color3.fromRGB(225, 240, 232)
				TextLabel2.TextXAlignment = Enum.TextXAlignment.Center
				TextLabel2.Text = "0 ms"

				local Frame3 = Instance.new("Frame")

				Frame3.Parent = Frame
				Frame3.AnchorPoint = Vector2.new(0.5, 0)
				Frame3.Position = UDim2.fromOffset(174, 0)
				Frame3.Size = UDim2.new(0, 1, 1, 0)
				Frame3.BackgroundColor3 = Color3.fromRGB(225, 240, 232)
				Frame3.BackgroundTransparency = 0.45
				Frame3.BorderSizePixel = 0

				local TextLabel3 = Instance.new("TextLabel")

				TextLabel3.Parent = Frame
				TextLabel3.BackgroundTransparency = 1
				TextLabel3.Position = UDim2.fromOffset(184, 0)
				TextLabel3.Size = UDim2.fromOffset(64, 32)
				TextLabel3.Font = Enum.Font.GothamSemibold
				TextLabel3.TextSize = 14
				TextLabel3.TextColor3 = Color3.fromRGB(225, 240, 232)
				TextLabel3.TextXAlignment = Enum.TextXAlignment.Center
				TextLabel3.Text = "0 FPS"

				local function getMenuTopOffset()
					local MenuGui = LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("MenuGui")
					local TopRight = MenuGui and MenuGui:FindFirstChild("TopRight", true)

					if TopRight then
						return TopRight.AbsolutePosition.Y + TopRight.AbsoluteSize.Y + 38
					end

					return 92
				end
				local function updatePerfOverlayPos()
					Frame.Position = UDim2.new(0.5, 0, 0, getMenuTopOffset())
				end

				updatePerfOverlayPos()
				task.spawn(function()
					while PerformanceUIEnabled and ScreenGui.Parent do
						updatePerfOverlayPos()
						task.wait(1)
					end
				end)

				local num3 = 0

				PerformanceUIFpsConn = RunService.RenderStepped:Connect(function(dt)
					if dt > 0 then
						num3 = math.floor(1 / dt)
					end
				end)
				task.spawn(function()
					while PerformanceUIEnabled and ScreenGui.Parent do
						local num4 = 0

						pcall(function()
							num4 = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
						end)
						TextLabel2.Text = string.format("%d ms", num4)
						TextLabel3.Text = string.format("%d FPS", num3)
						task.wait(0.2)
					end
				end)
				Frame.BackgroundTransparency = 1
				TextLabel.TextTransparency = 1
				TextLabel2.TextTransparency = 1
				TextLabel3.TextTransparency = 1
				Frame2.BackgroundTransparency = 1
				Frame3.BackgroundTransparency = 1
				UIStroke.Transparency = 1
				TweenService:Create(Frame, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					BackgroundTransparency = 0.35
				}):Play()
				TweenService:Create(TextLabel, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					TextTransparency = 0
				}):Play()
				TweenService:Create(TextLabel2, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					TextTransparency = 0
				}):Play()
				TweenService:Create(TextLabel3, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					TextTransparency = 0
				}):Play()
				TweenService:Create(Frame2, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					BackgroundTransparency = 0.45
				}):Play()
				TweenService:Create(Frame3, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					BackgroundTransparency = 0.45
				}):Play()
				TweenService:Create(UIStroke, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {
					Transparency = 0
				}):Play()
			end
		})
		Combat:CreateToggle({
			Name = "RGB Crosshair",
			CurrentValue = false,
			Flag = "rgbcrosshairthing",
			Callback = function(enabled)
				if enabled then
					RGBCrosshair = RunService.Heartbeat:Connect(function()
						local pickedColor2 = Color3.fromRGB(math.sin(tick() * 2) * 127 + 128, math.sin(tick() * 2 + 2) * 127 + 128, math.sin(tick() * 2 + 4) * 127 + 128)

						local crosshairs = findChildPath(LocalPlayer, "PlayerGui", "Crosshairs")
						local crosshairsFrame = crosshairs and crosshairs:FindFirstChild("CrosshairsFrame")
						local dot = crosshairs and crosshairs:FindFirstChild("Dot")
						if crosshairsFrame then
							for _, child in pairs(crosshairsFrame:GetChildren()) do
								if child:IsA("Frame") then
									child.BackgroundColor3 = pickedColor2
								end
							end
						end
						if dot then
							for _, child in pairs(dot:GetChildren()) do
								if child:IsA("Frame") then
									child.BackgroundColor3 = pickedColor2
								end
							end
						end
					end)
				else
					if RGBCrosshair then
						RGBCrosshair:Disconnect()
						RGBCrosshair = nil
					end

					for k, v in pairs(origCrosshairColors) do
						if k and k.Parent then
							k.BackgroundColor3 = v
						end
					end
				end
			end
		})
		Combat:CreateToggle({
			Name = "Walk On Water",
			CurrentValue = false,
			Flag = "WalkOnWater",
			Callback = function(enabled)
				local oceanModel = findChildPath(workspace, "Map", "AlwaysHereTweenedObjects", "Ocean", "Object", "ObjectModel")
				for _, child in pairs(oceanModel and oceanModel:GetChildren() or {}) do
					if child:IsA("Part") and child.Name == "Ocean" then
						child.CanCollide = enabled
					end
				end
			end
		})
	end
end

local Protection = Window:CreateTab("Protection", "shield")

Protection:CreateSection("Anti Grab")
Protection:CreateDropdown({
	Name = "Anti Grab Counter",
	Options = {
		"Nothing",
		"Fling",
		"Kill"
	},
	CurrentOption = { "Nothing" },
	MultipleOptions = false,
	Callback = function(selectedOpts)
		str = selectedOpts[1]
	end
})
Protection:CreateToggle({
	Name = "Anti Grab",
	CurrentValue = false,
	Flag = "AntiG",
	Callback = function(enabled)

		if enabled then
			AntiGrabF()
		else
			UnAntiGrabF()
		end
	end
})

local activeConn2
local activeConn3
local flag3 = false

do
	local activeConn5
	local activeConn6
	local flag7 = false

	Protection:CreateToggle({
		Name = "Gucci Anti Grab (BLOBMAN)",
		CurrentValue = false,
		Flag = "AutoFOIDcci",
		Callback = function(enabled)
			if activeConn2 then
				activeConn2:Disconnect()
				activeConn2 = nil
			end

			if activeConn3 then
				activeConn3:Disconnect()
				activeConn3 = nil
			end

			gucciEnabled = false
			task.delay(0.3, function()
			end)
			gucciPending = false
			gucciLastFailTime = 0
			destroyGucci()
			triggerGucciOnInvis()
			gucciBlobModel = nil
			flag3 = false

			if enabled then
				local blobmanOwned = findChildPath(LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5), "MenuGui", "Menu", "TabContents", "Toys", "Contents", "CreatureBlobman")
				if not blobmanOwned then
					Rayfield:Notify({
						Title = "You dont own blobman!",
						Content = "Buy in shop for 750 coins to use this!",
						Duration = 5
					})

					return
				end

				gucciEnabled = true
				flag3 = true
				startGucci()
				activeConn2 = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					if Humanoid.SeatPart and Humanoid.SeatPart:IsA("VehicleSeat") and gucciEnabled then
						if flag3 then
							flag3 = false

							return
						end

						Rayfield:Notify({
							Title = "Warning",
							Content = "Sitting on a seat will disable gucci.",
							Duration = 5
						})
					end
				end)
				activeConn3 = LocalPlayer.CharacterAdded:Connect(function(character)
					Humanoid = character:WaitForChild("Humanoid")

					if activeConn2 then
						activeConn2:Disconnect()
						activeConn2 = nil
					end

					flag3 = true
					activeConn2 = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
						if Humanoid.SeatPart and Humanoid.SeatPart:IsA("VehicleSeat") and gucciEnabled then
							if flag3 then
								flag3 = false

								return
							end

							Rayfield:Notify({
								Title = "Warning",
								Content = "Sitting on a seat will disable gucci.",
								Duration = 5
							})
						end
					end)
				end)
			end
		end
	})
	Protection:CreateToggle({
		Name = "Invisibility (TRACTOR GUCCI)",
		CurrentValue = false,
		Flag = "InviFOID",
		Callback = function(enabled)
			if activeConn5 then
				activeConn5:Disconnect()
				activeConn5 = nil
			end

			if activeConn6 then
				activeConn6:Disconnect()
				activeConn6 = nil
			end

			tractorInvisEnabled = false
			task.delay(0.3, function()
			end)
			tractorInvisPending = false
			invisLastFailTime = 0
			destroyTractorInvis()
			triggerGucciOnInvis()
			tractorInvisModel = nil
			flag7 = false

			if enabled then
				tractorInvisEnabled = true
				flag7 = false
				startTractorInvis()
				activeConn5 = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					if Humanoid.SeatPart and Humanoid.SeatPart:IsA("VehicleSeat") and tractorInvisEnabled then
						if flag7 then
							flag7 = false

							return
						end

						Rayfield:Notify({
							Title = "Warning",
							Content = "Sitting on a seat will disable invisibility.",
							Duration = 5
						})
					end
				end)
				activeConn6 = LocalPlayer.CharacterAdded:Connect(function(character)
					Humanoid = character:WaitForChild("Humanoid")

					if activeConn5 then
						activeConn5:Disconnect()
						activeConn5 = nil
					end

					flag7 = false
					activeConn5 = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
						if Humanoid.SeatPart and Humanoid.SeatPart:IsA("VehicleSeat") and tractorInvisEnabled then
							if flag7 then
								flag7 = false

								return
							end

							Rayfield:Notify({
								Title = "Warning",
								Content = "Sitting on a seat will disable invisibility.",
								Duration = 5
							})
						end
					end)
				end)
			end
		end
	})
end

Protection:CreateSection("Other")
Protection:CreateToggle({
	Name = "Anti Burn",
	CurrentValue = false,
	Flag = "AntiB",
	Callback = function(enabled)
		if enabled then
			AntiBurn = RunService.Heartbeat:Connect(function()
				ExtinguishPart.Size = Vector3.new(0.1, 0.1, 0.1)

				if Character and HumanoidRootPart then
					local FirePlayerPart = HumanoidRootPart:FindFirstChild("FirePlayerPart")

					if FirePlayerPart and FirePlayerPart:FindFirstChild("CanBurn") and FirePlayerPart.CanBurn.Value then
						ExtinguishPart.Position = HumanoidRootPart.Position
					else
						ExtinguishPart.Position = Vector3.new(1000, 1000000, 1000)
					end
				end
			end)
		else
			if AntiBurn then
				AntiBurn:Disconnect()
				AntiBurn = nil
			end

			ExtinguishPart.Position = Vector3.new(1000, 1000000, 1000)
		end
	end
})

local activeConn4

do
	Protection:CreateToggle({
		Name = "Anti Explosion",
		CurrentValue = false,
		Flag = "AntiE",
		Callback = function(enabled)
			if enabled then
				activeConn4 = WorkspaceService.ChildAdded:Connect(function(child)
					if child.Name == "Part" and (child.Position - HumanoidRootPart.Position).Magnitude < 40 and Humanoid.Ragdolled.Value == true then
						HumanoidRootPart.Anchored = true
						task.wait(0.01)
						HumanoidRootPart.Anchored = false
						HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
						HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
						Humanoid:ChangeState(Enum.HumanoidStateType.Running)
					end
				end)
			elseif activeConn4 then
				activeConn4:Disconnect()
				activeConn4 = nil
			end
		end
	})
end

Protection:CreateToggle({
	Name = "Anti Snowball",
	CurrentValue = false,
	Flag = "AntiSnowBall",
	Callback = function(enabled)
		if AntiSnowBallConn then
			AntiSnowBallConn:Disconnect()
			AntiSnowBallConn = nil
		end

		if enabled then
			for _, descendant in ipairs(game.Workspace:GetDescendants()) do
				if descendant.Name == "BallSnowball" and descendant:IsA("Model") then
					local SnowRagdollPart = descendant:FindFirstChild("SnowRagdollPart")

					if SnowRagdollPart and SnowRagdollPart.CanTouch then
						SnowRagdollPart.CanTouch = false
					end
				end
			end

			AntiSnowBallConn = game.Workspace.DescendantAdded:Connect(function(descendant)
				if descendant.Name == "SnowRagdollPart" and descendant.Parent and descendant.Parent.Name == "BallSnowball" then
					descendant.CanTouch = false
				end
			end)
		end
	end
})

local flag4 = false
local antiBananaParts = {}

do
	Protection:CreateToggle({
		Name = "Anti Poison",
		CurrentValue = false,
		Flag = "AntiFOIDon",
		Callback = function(enabled)
			flag4 = enabled

			for _, descendant in ipairs(workspace:GetDescendants()) do
				if descendant:IsA("BasePart") and descendant.Name == "PoisonHurtPart" then
					if flag4 then
						if not antiBananaParts[descendant] then
							antiBananaParts[descendant] = descendant.Position
						end

						descendant.Position = Vector3.new(10000000, 10000000, 10000000)
					elseif antiBananaParts[descendant] then
						descendant.Position = antiBananaParts[descendant]
					end
				end
			end
		end
	})
end

AKStickPending = false
AKStickCooldown = 0
Protection:CreateToggle({
	Name = "Anti Blobman",
	CurrentValue = false,
	Flag = "AntiBlobby",
	Callback = function(enabled)
		if enabled then
			AntiBlobFunc()
		else
			UnAntiBlobFunc()
		end
	end
})
Protection:CreateToggle({
	Name = "Anti Kick V1 (Shuriken)",
	CurrentValue = false,
	Flag = "TatsumakiOwO",
	Callback = function(enabled)
		state2 = enabled

		if enabled then
			task.spawn(function()
				repeat
					task.wait()
				until LocalPlayer.CanSpawnToy.Value

				local NinjaShuriken
				local StickyPart

				while state2 and task.wait() do
					pcall(function()
						local ok = not NinjaShuriken

						if not ok then
							ok = not SpawnedInToys:FindFirstChild("AntiKickShuriken")
						end

						if ok then
							if not LocalPlayer:FindFirstChild("InPlot") or not LocalPlayer.InPlot.Value then
								NinjaShuriken = SpawnAK("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(5, 10, 20))

								if NinjaShuriken then
									NinjaShuriken.Name = "AntiKickShuriken"
									StickyPart = NinjaShuriken:WaitForChild("StickyPart", 0.3)

									if StickyPart then
										SetNetworkOwnerF(StickyPart)
									end

									state3 = false
									AKStickPending = false
									AKStickCooldown = 0
								end
							end
						end

						if NinjaShuriken and StickyPart and StickyPart:FindFirstChild("PartOwner") and StickyPart.PartOwner.Value ~= LocalPlayer.Name then
							SetNetworkOwnerF(StickyPart)
						end

						if StickyPart and StickyPart:FindFirstChild("StickyWeld") then
							if Character:FindFirstChild("HumanoidRootPart") then
								if Character.HumanoidRootPart:FindFirstChild("FirePlayerPart") then
									if StickyPart.StickyWeld.Part1 == Character.HumanoidRootPart.FirePlayerPart then
										AKStickPending = false

										if not state3 then
											state3 = true

											for _, descendant in ipairs(NinjaShuriken:GetDescendants()) do
												pcall(function()
													if descendant:IsA("BasePart") or descendant:IsA("Decal") or descendant:IsA("Texture") then
														descendant.Transparency = 1
													end

													if descendant:IsA("BasePart") then
														descendant.CanQuery = false
													end
												end)
											end

											TatsumakiAK(Character)
										end
									elseif not AKStickPending and AKStickCooldown < tick() then
										AKStickPending = true
										AKStickCooldown = tick() + 1
										SetNetworkOwnerF(StickyPart)
										ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, Character.HumanoidRootPart.FirePlayerPart, CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
										task.delay(0.75, function()
											AKStickPending = false
										end)
									end
								end
							end
						end

						task.wait(0.2)

						if NinjaShuriken and StickyPart and (StickyPart.Position - HumanoidRootPart.Position).Magnitude > 30 then
							if SpawnedInToys:FindFirstChild("AntiKickShuriken") then
								DestroyToy:FireServer(SpawnedInToys.AntiKickShuriken)
							end

							NinjaShuriken = nil
							StickyPart = nil
							state3 = false
							AKStickPending = false
							AKStickCooldown = 0
						end
					end)
				end
			end)
		else
			AKStickPending = false
			AKStickCooldown = 0

			if SpawnedInToys:FindFirstChild("AntiKickShuriken") then
				DestroyToy:FireServer(SpawnedInToys.AntiKickShuriken)
			end

			if state then
				state:Destroy()
			end
		end
	end
})
Protection:CreateToggle({
	Name = "Anti Kick V2 (Break PCLD)",
	CurrentValue = false,
	Flag = "BreakPCLD",
	Callback = function(enabled)
		BreakPCLDOn = enabled
		BreakPCLDToken += 1
		IgnoreNextReset = 0
		BreakPCLDRNR = false

		if not enabled then
			if BreakPCLDConn then
				BreakPCLDConn:Disconnect()
				BreakPCLDConn = nil
			end

			return
		end

		local breakPCLDTokenRef = BreakPCLDToken

		if LocalPlayer.Character then
			HookCharFuncAK(LocalPlayer.Character, breakPCLDTokenRef)
		end

		task.spawn(function()
			ResetCharAK(false)
			LocalPlayer.CharacterAdded:Wait()

			if not BreakPCLDOn or breakPCLDTokenRef ~= BreakPCLDToken then
				return
			end

			task.wait(0.2)
			ResetCharAK(true)
		end)
	end
})
Protection:CreateButton({
	Name = "Anti Banana (Remove Legs)",
	Callback = function()
		Character = game.Players.LocalPlayer.Character or game.Players.LocalPlayer.CharacterAdded:Wait()

		if not Character:FindFirstChild("Left Leg") then
			if not Character:FindFirstChild("Right Leg") then
				return
			end
		end

		local item = gucciEnabled
		local item2 = tractorInvisEnabled

		if item or item2 then
			triggerGucciOnInvis()
			task.wait(0.1)

			if item then
				gucciEnabled = false
				task.delay(0.3, function()
				end)
				gucciPending = false
				destroyGucci()
				gucciBlobModel = nil
			end

			if item2 then
				tractorInvisEnabled = false
				task.delay(0.3, function()
				end)
				tractorInvisPending = false
				destroyTractorInvis()
				tractorInvisModel = nil
			end

			task.wait(0.2)
		end

		if HipHeightConn then
			HipHeightConn:Disconnect()
			HipHeightConn = nil
		end

		if AntiBanRespawnConn then
			AntiBanRespawnConn:Disconnect()
			AntiBanRespawnConn = nil
		end

		HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

		local humanoid = Character:WaitForChild("Humanoid")

		if Character then
			if Character:FindFirstChild("Left Leg") then
				if Character:FindFirstChild("Right Leg") then
					if Character:FindFirstChild("Torso") and HumanoidRootPart and humanoid then
						local savedCFrame = Character.Torso.CFrame

						RagdollRemote:FireServer(HumanoidRootPart, 1.5)
						task.wait(0.4)
						Character["Left Leg"].CFrame = CFrame.new(0, workspace.FallenPartsDestroyHeight - 100, 0)
						Character["Right Leg"].CFrame = CFrame.new(0, workspace.FallenPartsDestroyHeight - 100, 0)
						task.wait(0.3)
						Character.Torso.CFrame = CFrame.new(0, workspace.FallenPartsDestroyHeight - 50, 0)
						task.wait(0.1)
						Character.Torso.CFrame = savedCFrame
						humanoid.HipHeight = 2
						HipHeightConn = humanoid:GetPropertyChangedSignal("HipHeight"):Connect(function()
							if humanoid and humanoid.Parent and humanoid.HipHeight ~= 2 then
								humanoid.HipHeight = 2
							end
						end)
						AntiBanRespawnConn = LocalPlayer.CharacterAdded:Connect(function()
							if HipHeightConn then
								HipHeightConn:Disconnect()
								HipHeightConn = nil
							end

							if AntiBanRespawnConn then
								AntiBanRespawnConn:Disconnect()
								AntiBanRespawnConn = nil
							end
						end)
						task.delay(3, function()
							if item then
								gucciEnabled = true
								gucciLastFailTime = 0
								ExistingBlobsIG()
								startGucci()
							end

							if item2 then
								tractorInvisEnabled = true
								invisLastFailTime = 0
								ExistingTractorsIG()
								startTractorInvis()
							end
						end)
					end
				end
			end
		end
	end
})
AntiLoopSavedCF = nil
Protection:CreateToggle({
	Name = "Anti Loop",
	CurrentValue = false,
	Flag = "AntiLoop",
	Callback = function(enabled)
		AntiLoop = enabled

		if enabled then
			AntiLoopSavedCF = HumanoidRootPart.CFrame
			task.spawn(function()
				while AntiLoop do
					if HumanoidRootPart and HumanoidRootPart.Parent then
						HumanoidRootPart.CFrame = CFrame.new(math.random(-650, 650), math.random(60, 180), math.random(-650, 650))
					end

					task.wait()
				end
			end)
		else
			if AntiLoopSavedCF and HumanoidRootPart and HumanoidRootPart.Parent then
				HumanoidRootPart.CFrame = AntiLoopSavedCF
			end

			AntiLoopSavedCF = nil
		end
	end
})
Protection:CreateToggle({
	Name = "Anti Input",
	CurrentValue = false,
	Flag = "ANOThing",
	Callback = function(enabled)
		ANO = enabled

		if enabled then
			if not ANOConn then
				BurgerANO()
			end
		else
			if ANOConn then
				ANOConn:Disconnect()
				ANOConn = nil
			end

			if SpawnedInToys then
				if SpawnedInToys:FindFirstChild("FoodHamburger") then
					ReplicatedStorage.MenuToys.DestroyToy:FireServer(SpawnedInToys.FoodHamburger)
				end
			end
		end
	end
})
antiLagToggle = Protection:CreateToggle({
	Name = "Anti Lag",
	CurrentValue = false,
	Flag = "AntiLagAUTO",
	Callback = function(enabled)
		AntiLagFunc(enabled)
	end
})
SoundPartNoCollideSave = {}
SoundPartNoCollideConn = nil
Protection:CreateToggle({
	Name = "Anti Toy Fling",
	CurrentValue = false,
	Flag = "AntiToyFLing",
	Callback = function(enabled)
		if SoundPartNoCollideConn then
			SoundPartNoCollideConn:Disconnect()
			SoundPartNoCollideConn = nil
		end

		for k, v in pairs(SoundPartNoCollideSave) do
			if k and k.Parent then
				k.CanCollide = v
			end
		end

		SoundPartNoCollideSave = {}

		if not enabled then
			return
		end

		local visitedSoundModels = {}

		local function isLocalSpawnedToy(param)
			return SpawnedInToys and param:IsDescendantOf(SpawnedInToys)
		end
		local function disableToyPartCollision(inst)
			if inst:IsA("BasePart") and not isLocalSpawnedToy(inst) and inst.CanCollide then
				SoundPartNoCollideSave[inst] = inst.CanCollide
				inst.CanCollide = false
			end
		end
		local function disableToyModelCollision(obj)
			if not obj or visitedSoundModels[obj] or isLocalSpawnedToy(obj) then
				return
			end

			visitedSoundModels[obj] = true

			for _, descendant in ipairs(obj:GetDescendants()) do
				disableToyPartCollision(descendant)
			end
		end
		local function findSoundToyModel(inst)
			while inst and inst ~= WorkspaceService do
				if inst:IsA("Model") and not isLocalSpawnedToy(inst) and inst:FindFirstChild("SoundPart", true) then
					return inst
				end

				inst = inst.Parent
			end
		end

		for _, descendant in ipairs(WorkspaceService:GetDescendants()) do
			if descendant.Name == "SoundPart" then
				disableToyModelCollision(descendant:FindFirstAncestorOfClass("Model"))
			end
		end

		SoundPartNoCollideConn = WorkspaceService.DescendantAdded:Connect(function(descendant)
			task.defer(function()
				if not enabled or not descendant or not descendant.Parent then
					return
				end

				if descendant.Name == "SoundPart" then
					disableToyModelCollision(descendant:FindFirstAncestorOfClass("Model"))
				elseif descendant:IsA("Model") and descendant:FindFirstChild("SoundPart", true) then
					disableToyModelCollision(descendant)
				elseif descendant:IsA("BasePart") and findSoundToyModel(descendant) then
					disableToyPartCollision(descendant)
				end
			end)
		end)
	end
})
Protection:CreateToggle({
	Name = "Anti Void",
	CurrentValue = false,
	Flag = "AntiVoid",
	Callback = function(enabled)
		game.Workspace.FallenPartsDestroyHeight = enabled and -math.huge or -100
	end
})
Protection:CreateToggle({
	Name = "Anti Weapon Stick",
	CurrentValue = false,
	Flag = "AntiWeaponStick",
	Callback = function(enabled)
		local touchDetect = findChildPath(LocalPlayer, "PlayerScripts", "StickyPartsTouchDetection")
		if touchDetect then
			touchDetect.Enabled = not enabled
		end
	end
})

do
	local flag7 = false
	local antiAfkConn = nil

	Protection:CreateToggle({
		Name = "Anti AFK",
		CurrentValue = false,
		Flag = "AntiAFK",
		Callback = function(enabled)
			flag7 = enabled
			if antiAfkConn then
				antiAfkConn:Disconnect()
				antiAfkConn = nil
			end
			if flag7 then
				antiAfkConn = LocalPlayer.Idled:Connect(function()
					if flag7 then
						local cam = workspace.CurrentCamera
						local cf = cam and cam.CFrame or CFrame.new()
						local vu = game:GetService("VirtualUser")
						vu:Button2Down(Vector2.new(0, 0), cf)
						task.wait(1)
						vu:Button2Up(Vector2.new(0, 0), cam and cam.CFrame or cf)
					end
				end)
			end
		end
	})
end

BlobKickOn = false
BlobKickTSelected = nil
BlobKickRespawnConn = nil
BlobKickSeatConn = nil
PlayerOnBlobby = function()
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

	if not humanoid then
		return nil
	end

	local SeatPart = humanoid.SeatPart

	if SeatPart and SeatPart.Parent and SeatPart.Parent.Name == "CreatureBlobman" then
		return SeatPart.Parent
	end

	return nil
end
BlobKickSetNet = function(part)
	pcall(function()
		ReplicatedStorage.GrabEvents.SetNetworkOwner:FireServer(part, part.CFrame)
	end)
end
BlobKickDestroyLine = function(param)
	pcall(function()
		ReplicatedStorage.GrabEvents.DestroyGrabLine:FireServer(param)
	end)
end
BlobmanGrabKick = function(obj, param, param2)
	local childObj = obj:FindFirstChild(param2 .. "Detector")

	if not childObj then
		return
	end

	local childObj2 = childObj:FindFirstChild(param2 .. "Weld")

	if not childObj2 then
		return
	end

	local BlobmanSeatAndOwnerScript = obj:FindFirstChild("BlobmanSeatAndOwnerScript", true)

	if not BlobmanSeatAndOwnerScript then
		return
	end

	local CreatureGrab = BlobmanSeatAndOwnerScript:FindFirstChild("CreatureGrab")

	if CreatureGrab then
		pcall(function()
			CreatureGrab:FireServer(childObj, param, childObj2)
		end)
	end
end
BlobmanDropKick = function(obj, param, param2)
	local childObj = obj:FindFirstChild(param2 .. "Detector")

	if not childObj then
		return
	end

	local BlobmanSeatAndOwnerScript = obj:FindFirstChild("BlobmanSeatAndOwnerScript", true)

	if not BlobmanSeatAndOwnerScript then
		return
	end

	local CreatureDrop = BlobmanSeatAndOwnerScript:FindFirstChild("CreatureDrop")

	if CreatureDrop then
		pcall(function()
			CreatureDrop:FireServer(childObj, param)
		end)
	end
end
BlobmanKickFunc = function(param, part, param2)
	if not HumanoidRootPart or not Humanoid then
		return
	end

	HumanoidRootPart.CFrame = part.CFrame
	task.wait(0.07)
	BlobmanGrabKick(param, HumanoidRootPart, param2)
	task.wait(0.08)
	BlobKickSetNet(part)
	task.wait(0.08)
	part.CFrame += Vector3.new(0, 16, 0)
	task.wait(0.08)
	BlobKickDestroyLine(part)
	task.wait(0.08)
	BlobmanGrabKick(param, part, param2)
	task.wait(0.08)
	BlobmanDropKick(param, part, param2)
	task.wait(0.08)
	BlobKickDestroyLine(part)
	task.wait(0.18)
	HumanoidRootPart.CFrame = HumanoidRootPart.CFrame

	if Humanoid.SeatPart and Humanoid.SeatPart.Parent and (Humanoid.SeatPart:IsA("Seat") or Humanoid.SeatPart:IsA("VehicleSeat")) then
		pcall(function()
			Humanoid.SeatPart:Sit(Humanoid)
		end)
	end
end
RandomAhhBlobKick = function(targetPlayer)
	if not targetPlayer then
		return
	end

	local item = PlayerOnBlobby()

	if not item then
		return
	end

	local localChar = targetPlayer.Character

	if not localChar then
		return
	end

	local targetHrp = localChar:FindFirstChild("HumanoidRootPart")

	if not targetHrp then
		return
	end

	BlobmanKickFunc(item, targetHrp, "Left")
end
NoBlockKickHook = function()
	if BlobKickRespawnConn then
		BlobKickRespawnConn:Disconnect()
		BlobKickRespawnConn = nil
	end

	if BlobKickSeatConn then
		BlobKickSeatConn:Disconnect()
		BlobKickSeatConn = nil
	end
end
HookTargetResBK = function(targetPlayer)
	if BlobKickRespawnConn then
		BlobKickRespawnConn:Disconnect()
		BlobKickRespawnConn = nil
	end

	if not targetPlayer then
		return
	end

	BlobKickRespawnConn = targetPlayer.CharacterAdded:Connect(function()
		if not BlobKickOn then
			return
		end

		if BlobKickTSelected ~= targetPlayer then
			return
		end

		task.wait(0.5)

		if BlobKickOn and BlobKickTSelected == targetPlayer then
			RandomAhhBlobKick(targetPlayer)
		end
	end)
end
BlobKickSeatChange = function()
	if BlobKickSeatConn then
		BlobKickSeatConn:Disconnect()
		BlobKickSeatConn = nil
	end

	BlobKickSeatConn = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		if not BlobKickOn then
			return
		end

		if not BlobKickTSelected then
			return
		end

		if Humanoid.SeatPart and Humanoid.SeatPart.Parent and Humanoid.SeatPart.Parent.Name == "CreatureBlobman" then
			task.wait(0.3)

			if BlobKickOn and BlobKickTSelected then
				RandomAhhBlobKick(BlobKickTSelected)
			end
		end
	end)
end
StartKickThingBlobby = function()
	if not BlobKickOn then
		return
	end

	if not BlobKickTSelected then
		return
	end

	HookTargetResBK(BlobKickTSelected)
	BlobKickSeatChange()

	if PlayerOnBlobby() then
		RandomAhhBlobKick(BlobKickTSelected)
	end
end
RestartBlobKickThingIG = function()
	NoBlockKickHook()

	if not BlobKickOn then
		return
	end

	if not BlobKickTSelected then
		return
	end

	StartKickThingBlobby()
end
BlobbyStopKicking = function()
	BlobKickOn = false
	NoBlockKickHook()
end
LocalPlayer.CharacterAdded:Connect(function(character)
	Character = character
	Humanoid = character:WaitForChild("Humanoid")
	HumanoidRootPart = character:WaitForChild("HumanoidRootPart")

	if BlobKickOn then
		task.wait(0.5)

		if BlobKickTSelected then
			StartKickThingBlobby()
		end
	end
end)
BlobServDestroyOn = false
ServDestroyWL = false
BlobDestroyLoopID = 0
BlobDestroySeatConn = nil
BlobDestroyCharConn = nil
BlobDestroyRunning = false
IsFriendsWithCheck = function(param)
	if ServDestroyWL then
		return param:IsFriendsWith(LocalPlayer.UserId)
	end

	return false
end
CanBlobDestroyKickPlr = function(param)
	if param == LocalPlayer then
		return false
	end

	if IsFriendsWithCheck(param) then
		return false
	end

	if isRegularAdmin(param) then
		return false
	end

	if IsSuperAdmin(param) then
		return false
	end

	return true
end
BlobDestroyCleanup = function()
	BlobDestroyLoopID += 1
	BlobDestroyRunning = false
end
BlobDestroyIsNetOwner = function(obj)
	local PartOwner = obj and obj:FindFirstChild("PartOwner")

	return PartOwner and PartOwner.Value == LocalPlayer.Name
end
BlobDestroySafeFire = function(param, ...)
	pcall(function(...)
		param:FireServer(...)
	end, ...)
end
BlobDestroProcessPlr = function()
	if BlobDestroyRunning then
		return
	end

	BlobDestroyRunning = true
	task.spawn(function()
		while BlobServDestroyOn and BlobDestroyLoopID == BlobDestroyLoopID do
			local item = PlayerOnBlobby()

			if item then
				local localChar = LocalPlayer.Character
				local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

				if targetHrp then
					local X = targetHrp.Position.X
					local Y = targetHrp.Position.Y
					local Z = targetHrp.Position.Z
					local otherHrp = item:FindFirstChild("HumanoidRootPart")
					local BlobmanSeatAndOwnerScript = item:FindFirstChild("BlobmanSeatAndOwnerScript", true)
					local LeftDetector = item:FindFirstChild("LeftDetector")
					local LeftWeld = LeftDetector and LeftDetector:FindFirstChild("LeftWeld")

					if not otherHrp or not BlobmanSeatAndOwnerScript or not LeftDetector or not LeftWeld then
						task.wait(0.5)

						continue
					end

					local CreatureDrop = BlobmanSeatAndOwnerScript:FindFirstChild("CreatureDrop")
					local CreatureRelease = BlobmanSeatAndOwnerScript:FindFirstChild("CreatureRelease")
					local CreatureGrab = BlobmanSeatAndOwnerScript:FindFirstChild("CreatureGrab")

					if not CreatureDrop or not CreatureRelease or not CreatureGrab then
						task.wait(0.5)

						continue
					end

					local blobDestroyTargets = {}

					for _, player in ipairs(Players:GetPlayers()) do
						if player ~= LocalPlayer and CanBlobDestroyKickPlr(player) and player.Character then
							if player.Character:FindFirstChild("HumanoidRootPart") then
								table.insert(blobDestroyTargets, player)
							end
						end
					end

					if #blobDestroyTargets == 0 then
						task.wait(15)

						continue
					end

					for _, v in ipairs(blobDestroyTargets) do
						if not BlobServDestroyOn or BlobDestroyLoopID ~= BlobDestroyLoopID or PlayerOnBlobby() ~= item then
							break
						end

						pcall(function()
							local charHrp = v.Character and v.Character:FindFirstChild("HumanoidRootPart")

							if not charHrp then
								return
							end

							otherHrp.CFrame = charHrp.CFrame
							task.wait(0.02)

							for i = 1, 20 do
								otherHrp.AssemblyLinearVelocity = Vector3.zero
								otherHrp.AssemblyAngularVelocity = Vector3.zero
								charHrp.AssemblyLinearVelocity = Vector3.zero
								charHrp.AssemblyAngularVelocity = Vector3.zero
								task.wait()
							end

							CreatureGrab:FireServer(nil, charHrp, LeftWeld)
							CreatureRelease:FireServer(LeftWeld)
						end)
						task.wait(0.01)
					end

					if not BlobServDestroyOn or BlobDestroyLoopID ~= BlobDestroyLoopID or PlayerOnBlobby() ~= item then
						break
					end

					otherHrp.CFrame = CFrame.new(X, Y, Z)
					task.wait(0.1)
					otherHrp.Anchored = true

					local item2 = #blobDestroyTargets
					local item3 = math.max(item2 * 1.1, 10)
					local val = 6.2831853071795862 / item2
					local X2 = otherHrp.Position.X
					local Y2 = otherHrp.Position.Y
					local Z2 = otherHrp.Position.Z
					local num3 = 0

					for i, v in ipairs(blobDestroyTargets) do
						task.spawn(function()
							pcall(function()
								local charHrp = v.Character and v.Character:FindFirstChild("HumanoidRootPart")

								if not charHrp then
									return
								end

								BlobDestroySafeFire(SetNetworkOwner, charHrp, charHrp.CFrame)
								BlobDestroySafeFire(DestroyGrabLine, charHrp)
								task.wait(0.1)

								if not BlobDestroyIsNetOwner(charHrp) then
									BlobDestroySafeFire(SetNetworkOwner, charHrp, charHrp.CFrame)
									task.wait(0.1)
								end

								local val2 = val * (i - 1)
								local val3 = math.cos(val2) * item3
								local val4 = math.sin(val2) * item3
								local BlobSkuGyro = charHrp:FindFirstChild("BlobSkuGyro")

								if BlobSkuGyro then
									BlobSkuGyro:Destroy()
								end

								local BodyGyro = Instance.new("BodyGyro")

								BodyGyro.Name = "BlobSkuGyro"
								BodyGyro.CFrame = CFrame.new(60, 65, 65)
								BodyGyro.Parent = charHrp
								otherHrp.AssemblyLinearVelocity = Vector3.zero
								otherHrp.AssemblyAngularVelocity = Vector3.zero
								charHrp.AssemblyLinearVelocity = Vector3.zero
								charHrp.AssemblyAngularVelocity = Vector3.zero
								charHrp.CFrame = CFrame.new(X2 + val3, Y2 + 20, Z2 + val4)

								local num4 = 0

								while num4 < 0.6 do
									charHrp.AssemblyLinearVelocity = Vector3.zero
									charHrp.AssemblyAngularVelocity = Vector3.zero
									num4 += task.wait()
								end

								BlobDestroySafeFire(SetNetworkOwner, charHrp, charHrp.CFrame)
								BlobDestroySafeFire(DestroyGrabLine, charHrp)
								task.wait()
								CreatureGrab:FireServer(nil, charHrp, LeftWeld)
							end)
							num3 += 1
						end)
					end

					while true do
						task.wait()

						if num3 >= #blobDestroyTargets then
							break
						elseif not BlobServDestroyOn or BlobDestroyLoopID ~= BlobDestroyLoopID or PlayerOnBlobby() ~= item then
							break
						end
					end

					task.wait(0.5)

					if otherHrp.Parent then
						otherHrp.Anchored = false
					end

					task.wait(15)

					continue
				end
			end

			break
		end

		if BlobDestroyLoopID == BlobDestroyLoopID then
			BlobDestroyRunning = false
		end
	end)
end
BlobDestroyStartFunc = function()
	if BlobDestroySeatConn then
		BlobDestroySeatConn:Disconnect()
		BlobDestroySeatConn = nil
	end

	if BlobDestroyCharConn then
		BlobDestroyCharConn:Disconnect()
		BlobDestroyCharConn = nil
	end

	BlobDestroyCleanup()

	local function hookBlobDestroySeat()
		if BlobDestroySeatConn then
			BlobDestroySeatConn:Disconnect()
			BlobDestroySeatConn = nil
		end

		if not Humanoid then
			return
		end

		BlobDestroySeatConn = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if not BlobServDestroyOn then
				return
			end

			local item = PlayerOnBlobby()

			BlobDestroyCleanup()

			if item then
				task.wait(0.3)

				if BlobServDestroyOn and PlayerOnBlobby() then
					BlobDestroProcessPlr()
				end
			end
		end)
	end

	hookBlobDestroySeat()
	BlobDestroyCharConn = LocalPlayer.CharacterAdded:Connect(function(character)
		Character = character
		Humanoid = character:WaitForChild("Humanoid")
		HumanoidRootPart = character:WaitForChild("HumanoidRootPart")
		BlobDestroyCleanup()
		hookBlobDestroySeat()
	end)

	if PlayerOnBlobby() then
		BlobDestroProcessPlr()
	end
end
BlobDestroyStopFunc = function()
	if BlobDestroySeatConn then
		BlobDestroySeatConn:Disconnect()
		BlobDestroySeatConn = nil
	end

	if BlobDestroyCharConn then
		BlobDestroyCharConn:Disconnect()
		BlobDestroyCharConn = nil
	end

	BlobDestroyCleanup()
end
BlobDestroyRefreshWL = function()
	if not BlobServDestroyOn then
		return
	end

	BlobDestroyCleanup()

	if PlayerOnBlobby() then
		BlobDestroProcessPlr()
	end
end
BlobRGBOn = false
BlobRGBConn = nil
BlobRGBScanConn = nil
BlobTrackedCubes = {}
SpawnAndRideBlobman = function()
	if not LocalPlayer.Character then
		LocalPlayer.CharacterAdded:Wait()
	end

	local blobmanOwned = findChildPath(LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5), "MenuGui", "Menu", "TabContents", "Toys", "Contents", "CreatureBlobman")
	if not blobmanOwned then
		Rayfield:Notify({
			Title = "You dont own blobman!",
			Content = "Buy in shop for 750 coins to use this!",
			Duration = 5
		})

		return
	end

	SpawnAndRideVal = SpawnedInToys:GetChildren()
	ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(unpack({
		"CreatureBlobman",
		HumanoidRootPart.CFrame * CFrame.new(0, 0, -1),
		Vector3.new(0, 0, 0)
	}))
	task.wait(0.1)
	SpawnAndRideOn = nil

	for _, child in ipairs(SpawnedInToys:GetChildren()) do
		if not (child.Name ~= "CreatureBlobman" or table.find(SpawnAndRideVal, child)) then
			SpawnAndRideOn = child

			break
		end
	end

	SpawnAndRideOn = SpawnAndRideOn or SpawnedInToys:FindFirstChild("CreatureBlobman")

	if SpawnAndRideOn then
		if SpawnAndRideOn:WaitForChild("VehicleSeat") then
			SpawnAndRideOn.VehicleSeat:Sit(LocalPlayer.Character.Humanoid)
		end
	end
end
TargetAutoSitBlob = nil
SeatedOnBlobbyConn = nil
AutoSitBlobRemovedConn = nil
AutoSitBlobOn = false
BlobmanAutoSitValid = function(obj)
	return obj and obj.Parent and obj.Name == "CreatureBlobman" and obj:FindFirstChild("VehicleSeat")
end
ClearAutoSitTarget = function()
	TargetAutoSitBlob = nil

	if AutoSitBlobRemovedConn then
		AutoSitBlobRemovedConn:Disconnect()
		AutoSitBlobRemovedConn = nil
	end
end
SetAutoSitTarget = function(param)
	if TargetAutoSitBlob == param then
		return
	end

	ClearAutoSitTarget()
	TargetAutoSitBlob = param
	AutoSitBlobRemovedConn = param.AncestryChanged:Connect(function(child, parent)
		if not parent then
			ClearAutoSitTarget()
		end
	end)
end
AutoSitCharSetup = function(charModel)
	local humanoid = charModel:WaitForChild("Humanoid")

	if SeatedOnBlobbyConn then
		SeatedOnBlobbyConn:Disconnect()
		SeatedOnBlobbyConn = nil
	end

	SeatedOnBlobbyConn = humanoid.Seated:Connect(function(param, obj)
		if not AutoSitEnabled then
			return
		end

		if param and obj and obj.Parent and obj.Parent.Name == "CreatureBlobman" then
			SetAutoSitTarget(obj.Parent)
		end
	end)
end

if LocalPlayer.Character then
	AutoSitCharSetup(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(AutoSitCharSetup)
task.spawn(function()
	while task.wait(0.25) do
		if AutoSitEnabled then
			local localChar = LocalPlayer.Character

			if localChar then
				local humanoid = localChar:FindFirstChildOfClass("Humanoid")
				local targetHrp = localChar:FindFirstChild("HumanoidRootPart")

				if humanoid and targetHrp then
					if not BlobmanAutoSitValid(TargetAutoSitBlob) then
						ClearAutoSitTarget()
						AutoSitBlobOn = false
					elseif humanoid.SeatPart and humanoid.SeatPart.Parent == TargetAutoSitBlob then
						AutoSitBlobOn = false
					elseif not AutoSitBlobOn then
						AutoSitBlobOn = true

						local VehicleSeat = TargetAutoSitBlob:FindFirstChild("VehicleSeat")

						if VehicleSeat and not VehicleSeat.Occupant then
							local ProximityPrompt = VehicleSeat:FindFirstChildOfClass("ProximityPrompt")

							if ProximityPrompt then
								targetHrp.CFrame = VehicleSeat.CFrame + Vector3.new(0, 2, 0)
								task.spawn(function()
									while AutoSitBlobOn and humanoid and humanoid.Parent and (not humanoid.SeatPart or humanoid.SeatPart.Parent ~= TargetAutoSitBlob) do
										local activeCam = workspace.CurrentCamera

										if activeCam then
											activeCam.CFrame = CFrame.new(activeCam.CFrame.Position, activeCam.CFrame.Position - Vector3.new(0, 100, 0))
										end

										task.wait()
									end
								end)
								task.wait(0.1)

								if TargetAutoSitBlob and TargetAutoSitBlob.Parent and ProximityPrompt.Parent then
									ProximityPrompt:InputHoldBegin()
									task.wait(ProximityPrompt.HoldDuration)
									ProximityPrompt:InputHoldEnd()
								end
							end
						end

						AutoSitBlobOn = false
					end
				end
			end
		else
			AutoSitBlobOn = false
		end
	end
end)

local Blobman = Window:CreateTab("Blobman", "ghost")

Blobman:CreateSection("Main Functions")
BlobKickDD = Blobman:CreateDropdown({
	Name = "Select Player",
	Options = GetNonAdminOptions(),
	CurrentOption = {},
	MultipleOptions = false,
	Callback = function(selectedOpts)
		local blobKickTSelectedRef = BlobKickTSelected

		BlobKickTSelected = nil

		if selectedOpts and #selectedOpts > 0 then
			local username = ExtractUsername(selectedOpts[1])

			if username then
				BlobKickTSelected = Players:FindFirstChild(username)
			end
		end

		if BlobKickOn and BlobKickTSelected ~= blobKickTSelectedRef then
			if BlobKickTSelected then
				RestartBlobKickThingIG()
			else
				NoBlockKickHook()
			end
		end
	end
})
Blobman:CreateToggle({
	Name = "Kick Player (Desync)",
	CurrentValue = false,
	Flag = "BlobKickTStooksolong",
	Callback = function(enabled)
		if enabled then
			BlobKickOn = true

			if not PlayerOnBlobby() then
				Rayfield:Notify({
					Title = "Sit on a blobman!",
					Content = "Please sit on a Blobman to start the kick!",
					Duration = 5
				})
			end

			if BlobKickTSelected then
				StartKickThingBlobby()
			end
		else
			BlobbyStopKicking()
		end
	end
})
Players.PlayerAdded:Connect(function()
	task.wait(0.5)
	BlobKickDD:Refresh(GetNonAdminOptions(), true)
end)
Players.PlayerRemoving:Connect(function(player)
	if BlobKickTSelected == player then
		BlobKickTSelected = nil
		NoBlockKickHook()
		BlobKickDD:Refresh(GetNonAdminOptions(), true)
	else
		task.wait()
		BlobKickDD:Refresh(GetNonAdminOptions(), true)
	end
end)
SpamBlobGrabOn = false
SpamBlobGrabThread = nil
Blobman:CreateToggle({
	Name = "Kick Player (Spam Grab)",
	CurrentValue = false,
	Flag = "SpamBlobGrabPlayer",
	Callback = function(enabled)
		SpamBlobGrabOn = enabled

		if SpamBlobGrabThread then
			task.cancel(SpamBlobGrabThread)
			SpamBlobGrabThread = nil
		end

		if enabled then
			if not PlayerOnBlobby() then
				Rayfield:Notify({
					Title = "Sit on a blobman!",
					Content = "Please sit on a blobman to start the kick!",
					Duration = 5
				})
			end

			SpamBlobGrabThread = task.spawn(function()
				local BodyPosition
				local BodyGyro
				local customKickHeight = 15
				local cFrame = CFrame.new(0, customKickHeight, 0)

				while SpamBlobGrabOn do
					if not RunService.RenderStepped:Wait() then
						break
					end

					local item = PlayerOnBlobby()
					local blobKickTSelectedRef = BlobKickTSelected
					local localChar = LocalPlayer.Character
					local targetHrp2 = localChar and localChar:FindFirstChild("HumanoidRootPart")
					local humanoid = localChar and localChar:FindFirstChildOfClass("Humanoid")

					if item then
						local targetChar = blobKickTSelectedRef and blobKickTSelectedRef.Character
						local otherHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
						local targetHumanoid = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

						if blobKickTSelectedRef and targetHrp2 and humanoid and otherHrp and targetHumanoid and not (targetHumanoid.Health <= 0) then
							local LeftDetector = item:FindFirstChild("LeftDetector")
							local LeftWeld = LeftDetector and LeftDetector:FindFirstChild("LeftWeld")
							local BlobmanSeatAndOwnerScript = item:FindFirstChild("BlobmanSeatAndOwnerScript", true)
							local CreatureGrab = BlobmanSeatAndOwnerScript and BlobmanSeatAndOwnerScript:FindFirstChild("CreatureGrab")
							local CreatureRelease = BlobmanSeatAndOwnerScript and BlobmanSeatAndOwnerScript:FindFirstChild("CreatureRelease")

							if LeftDetector and LeftWeld and CreatureGrab then
								local savedCFrame = targetHrp2.CFrame

								pcall(function()
									DestroyGrabLine:FireServer(otherHrp)
									RunService.RenderStepped:Wait()
									SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
									DestroyGrabLine:FireServer(otherHrp)
									RunService.RenderStepped:Wait()
									SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
									DestroyGrabLine:FireServer(otherHrp)

									if (otherHrp.Position - targetHrp2.Position).Magnitude >= 29 and targetChar.Parent == workspace then
										task.wait(0.1)
										targetHrp2.CFrame = otherHrp.CFrame
										task.wait(0.2)
										BlobKickSetNet(otherHrp)
										task.wait()
										targetHrp2.CFrame = savedCFrame
										task.wait(0.2)

										for _, child in pairs(targetChar:GetChildren()) do
											if child:IsA("BasePart") then
												child.CFrame = savedCFrame * cFrame
											end
										end
									end

									CreatureGrab:FireServer(LeftDetector, otherHrp, LeftWeld)

									if CreatureRelease then
										CreatureRelease:FireServer(LeftWeld)
									end

									if not BodyPosition or BodyPosition.Parent ~= otherHrp then
										if otherHrp:FindFirstChild("SpamBlobBP") then
											otherHrp.SpamBlobBP:Destroy()
										end

										BodyPosition = Instance.new("BodyPosition")
										BodyPosition.Name = "SpamBlobBP"
										BodyPosition.Parent = otherHrp
										BodyPosition.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
										BodyPosition.D = 200
										BodyPosition.P = 75000
									end

									if not BodyGyro or BodyGyro.Parent ~= otherHrp then
										if otherHrp:FindFirstChild("SpamBlobBG") then
											otherHrp.SpamBlobBG:Destroy()
										end

										BodyGyro = Instance.new("BodyGyro")
										BodyGyro.Name = "SpamBlobBG"
										BodyGyro.Parent = otherHrp
										BodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
										BodyGyro.D = 100
										BodyGyro.CFrame = CFrame.new()
									end

									for _, child in pairs(targetChar:GetChildren()) do
										if child:IsA("BasePart") then
											child.CanCollide = false
											child.AssemblyLinearVelocity = Vector3.zero
											child.AssemblyAngularVelocity = Vector3.zero
											child.Velocity = Vector3.zero
										end
									end

									BodyPosition.Position = targetHrp2.Position + Vector3.new(0, 15, 0)
								end)
							end
						end
					else
						task.wait(0.25)
					end
				end
			end)

			return
		end

		local targetHrp = BlobKickTSelected and BlobKickTSelected.Character and BlobKickTSelected.Character:FindFirstChild("HumanoidRootPart")

		if targetHrp then
			local SpamBlobBP = targetHrp:FindFirstChild("SpamBlobBP")
			local SpamBlobBG = targetHrp:FindFirstChild("SpamBlobBG")

			if SpamBlobBP then
				SpamBlobBP:Destroy()
			end

			if SpamBlobBG then
				SpamBlobBG:Destroy()
			end
		end
	end
})
Blobman:CreateButton({
	Name = "Bring Player",
	Callback = function()
		if not BlobKickTSelected then
			return
		end

		local item = PlayerOnBlobby()

		if not item then
			Rayfield:Notify({
				Title = "Sit on a blobman!",
				Content = "Please sit on a Blobman to bring!",
				Duration = 5
			})

			return
		end

		if not BlobKickTSelected.Character then
			return
		end

		local targetHrp = BlobKickTSelected.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		HumanoidRootPart.CFrame = targetHrp.CFrame
		task.wait(0.07)
		BlobmanGrabKick(item, HumanoidRootPart, "Left")
		task.wait(0.08)
		BlobKickSetNet(targetHrp)
		task.wait(0.08)
		BlobmanGrabKick(item, targetHrp, "Left")
		task.wait(0.08)
		BlobmanDropKick(item, targetHrp, "Left")
		task.wait(0.18)
		HumanoidRootPart.CFrame = HumanoidRootPart.CFrame

		if Humanoid.SeatPart and Humanoid.SeatPart.Parent and (Humanoid.SeatPart:IsA("Seat") or Humanoid.SeatPart:IsA("VehicleSeat")) then
			pcall(function()
				Humanoid.SeatPart:Sit(Humanoid)
			end)
		end
	end
})
Blobman:CreateDivider()
Blobman:CreateToggle({
	Name = "Blobman Destroy Server",
	CurrentValue = false,
	Flag = "BlobDestroyServer",
	Callback = function(enabled)
		BlobServDestroyOn = enabled

		if enabled then
			if not PlayerOnBlobby() then
				Rayfield:Notify({
					Title = "Warning!",
					Content = "Please sit on a blobman first!",
					Duration = 5
				})
			end

			Rayfield:Notify({
				Title = "TIP",
				Content = "Break plot barriers in OP tab to grab people in plots too ;)",
				Duration = 5
			})
			task.wait(0.2)
			BlobDestroyStartFunc()
		else
			BlobDestroyStopFunc()
		end
	end
})
Blobman:CreateToggle({
	Name = "Whitelist Friends",
	CurrentValue = false,
	Flag = "WLFriendsToggle",
	Callback = function(enabled)
		ServDestroyWL = enabled
		BlobDestroyRefreshWL()
	end
})
Blobman:CreateSection("Other Functions")
Blobman:CreateKeybind({
	Name = "Spawn and Ride Blobman",
	CurrentKeybind = "P",
	Flag = "BlobmanKeybind",
	Callback = function()
		if CanSpawnAndRide then
			SpawnAndRideBlobman()
		end
	end
})
Blobman:CreateToggle({
	Name = "Enable Spawn and Ride Blobman Keybind",
	CurrentValue = false,
	Flag = "BlobKeyToggle",
	Callback = function(enabled)
		CanSpawnAndRide = enabled
	end
})
Blobman:CreateToggle({
	Name = "Auto Sit On Blobman",
	CurrentValue = false,
	Flag = "AutoSitToggle",
	Callback = function(enabled)
		AutoSitEnabled = enabled
	end
})
Blobman:CreateToggle({
	Name = "RGB Blobman",
	CurrentValue = false,
	Flag = "RGBBlobman",
	Callback = function(enabled)
		BlobRGBOn = enabled

		if enabled then
			BlobTrackedCubes = {}

			local function resetKickVisuals(charModel)
				task.spawn(function()
					local Cube004 = charModel:FindFirstChild("Cube.004", true) or charModel:WaitForChild("Cube.004", 5)

					if not Cube004 then
						return
					end

					Cube004.TextureID = ""
					Cube004.Material = Enum.Material.Neon
					BlobTrackedCubes[charModel] = Cube004
				end)
			end

			for _, descendant in ipairs(workspace:GetDescendants()) do
				if descendant.Name == "CreatureBlobman" then
					resetKickVisuals(descendant)
				end
			end

			BlobRGBScanConn = workspace.DescendantAdded:Connect(function(descendant)
				if not BlobRGBOn then
					return
				end

				if descendant.Name == "CreatureBlobman" then
					resetKickVisuals(descendant)
				end
			end)
			BlobRGBConn = RunService.Heartbeat:Connect(function()
				local pickedColor2 = Color3.fromHSV(tick() % 5 / 5, 1, 1)

				for k, v in pairs(BlobTrackedCubes) do
					if v and v.Parent then
						v.Color = pickedColor2
					else
						BlobTrackedCubes[k] = nil
					end
				end
			end)
		else
			if BlobRGBConn then
				BlobRGBConn:Disconnect()
				BlobRGBConn = nil
			end

			if BlobRGBScanConn then
				BlobRGBScanConn:Disconnect()
				BlobRGBScanConn = nil
			end

			for _, v in pairs(BlobTrackedCubes) do
				if v and v.Parent then
					v.TextureID = "rbxassetid://9228235729"
					v.Material = Enum.Material.Fabric
				end
			end

			BlobTrackedCubes = {}
		end
	end
})
Blobman:CreateButton({
	Name = "Buy Blobman (750 coins)",
	Callback = function()
		ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("CreatureBlobman")
	end
})
OSKickSelected = nil
OSKickON = false
OSKickSetNet = function(part, enabled)
	pcall(function()
		if part and part.Parent then
			SetNetworkOwner:FireServer(part, part.CFrame)

			return
		end
	end)

	if enabled then
		pcall(function()
			enabled.PlatformStand = true
			enabled.Sit = true
		end)
	end
end
OSKickCleanupV3 = function(obj)
	if not obj then
		return
	end

	local RKA = obj:FindFirstChild("RKA")
	local RKR = obj:FindFirstChild("RKR")
	local RKick1 = obj:FindFirstChild("RKick1")

	if RKA then
		if RKA.Attachment1 then
			RKA.Attachment1:Destroy()
		end

		RKA:Destroy()
	end

	if RKR then
		RKR:Destroy()
	end

	if RKick1 then
		RKick1:Destroy()
	end
end
SNBringAllOn = false
BringAllFloatConn = nil
BringAllFreezeP = nil
BringAllLoopCoon = false
BringAllDeathConn = nil
BringSaveResCF = nil
BringSaveResCamCF = nil
BringAllGetRP = function()
	return LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or LocalPlayer.Character:FindFirstChild("Torso"))
end
GetBALPCframe = function()
	local item = BringAllGetRP()

	return item and item.CFrame
end
BringAllPlotCheck = function(obj)
	return obj:FindFirstChild("InPlot") and obj.InPlot.Value
end
BringAllCheckP = function(targetPlayer)
	if targetPlayer == LocalPlayer then
		return false
	end

	if isRegularAdmin(targetPlayer) or IsSuperAdmin(targetPlayer) then
		return false
	end

	if not targetPlayer.Character then
		return false
	end

	local humanoid = targetPlayer.Character:FindFirstChildOfClass("Humanoid")

	if humanoid and not (humanoid.Health <= 0) then
		return true
	end

	return false
end
BringAllCPVel = function(targetPlayer)
	local targetHrp = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")

	return targetHrp and targetHrp.Velocity.Magnitude or 0
end
BAPlayerBringCheck = function(param)
	return BringAllCheckP(param) and not BringAllPlotCheck(param) and BringAllCPVel(param) < 20
end
BringAllFreezePart = function()
	if not BringAllFreezeP or not BringAllFreezeP.Parent then
		BringAllFreezeP = Instance.new("Part")
		BringAllFreezeP.Anchored = true
		BringAllFreezeP.CanCollide = false
		BringAllFreezeP.Transparency = 1
		BringAllFreezeP.Size = Vector3.new(1, 1, 1)
		BringAllFreezeP.Parent = WorkspaceService
	end
end
BAFreezeCam = function(param)
	BringAllFreezePart()
	BringAllFreezeP.CFrame = param
	WorkspaceService.CurrentCamera.CameraType = Enum.CameraType.Follow
	WorkspaceService.CurrentCamera.CameraSubject = BringAllFreezeP
end
BAUnfreezeCam = function()
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

	if humanoid then
		WorkspaceService.CurrentCamera.CameraSubject = humanoid
	end

	WorkspaceService.CurrentCamera.CameraType = Enum.CameraType.Custom
end
BAStartFloatIG = function()
	if BringAllFloatConn then
		return
	end

	BringAllFloatConn = RunService.Stepped:Connect(function()
		if BringAllVarThing and LocalPlayer.Character then
			for _, descendant in ipairs(LocalPlayer.Character:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.CanCollide = false
				end
			end
		end
	end)
end
BAStopFloatIG = function()
	if BringAllFloatConn then
		BringAllFloatConn:Disconnect()
		BringAllFloatConn = nil
	end
end
BASetNetOnce = function(part)
	if not part then
		return false
	end

	if part:FindFirstChild("PartOwner") and part.PartOwner.Value == LocalPlayer.Name then
		return true
	end

	local setNetworkOwnerRef = ReplicatedStorage:WaitForChild("GrabEvents"):FindFirstChild("SetNetworkOwner")
	local item = BringAllGetRP()

	if setNetworkOwnerRef and item then
		setNetworkOwnerRef:FireServer(part, CFrame.lookAt(item.Position, part.Position))
	end

	for i = 1, 5 do
		task.wait()

		if part:FindFirstChild("PartOwner") and part.PartOwner.Value == LocalPlayer.Name then
			return true
		end
	end

	return false
end
BACheckSetNet = function(targetPlayer)
	local Head = targetPlayer.Character and targetPlayer.Character:FindFirstChild("Head")

	return Head and Head:FindFirstChild("PartOwner") and Head.PartOwner.Value == LocalPlayer.Name
end
CreateBABody = function(obj, part)
	local BringBody = obj:FindFirstChild("BringBody")

	if not BringBody then
		BringBody = Instance.new("BodyPosition")
		BringBody.Name = "BringBody"
		BringBody.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		BringBody.D = 5000
		BringBody.P = 1500000
		BringBody.Parent = obj
	end

	BringBody.Position = typeof(part) == "CFrame" and part.Position or part
end
BACleanupBodies = function()
	for _, player in ipairs(Players:GetPlayers()) do
		if not isRegularAdmin(player) and not IsSuperAdmin(player) then
			local localChar = player.Character
			local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")
			local BringBody = targetHrp and targetHrp:FindFirstChild("BringBody")

			if BringBody then
				BringBody:Destroy()
			end
		end
	end
end
BringAllStart = function(param, enabled)
	if BringAllLoopCoon then
		return
	end

	BringAllLoopCoon = true

	local isReady = param or GetBALPCframe()

	if not isReady then
		BringAllLoopCoon = false

		return
	end

	local cFrame = enabled or CFrame.lookAt(WorkspaceService.CurrentCamera.CFrame.Position + Vector3.new(-15, 15, 0), isReady.Position)

	if not enabled then
		WorkspaceService.CurrentCamera.CFrame = cFrame
	end

	while BringAllVarThing do
		BAFreezeCam(cFrame)

		for _, player in ipairs(Players:GetPlayers()) do
			if BAPlayerBringCheck(player) then
				local targetHrp = player.Character:FindFirstChild("HumanoidRootPart")
				local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
				local Ragdolled = humanoid and humanoid:FindFirstChild("Ragdolled")

				if targetHrp and humanoid and Ragdolled then
					for i = 1, 50 do
						if not BringAllVarThing then
							break
						end

						BAStartFloatIG()
						BASetNetOnce(targetHrp)

						if BACheckSetNet(player) then
							if not Ragdolled.Value and player:DistanceFromCharacter(isReady.Position) > 10 then
								targetHrp.CFrame = isReady
							end

							CreateBABody(targetHrp, isReady)

							break
						end

						task.wait()

						if targetHrp.Position.Y <= -12 then
							BringAllGetRP().CFrame = CFrame.new(targetHrp.Position + Vector3.new(0, 5, -15))
						else
							BringAllGetRP().CFrame = CFrame.new(targetHrp.Position + Vector3.new(0, -10, -10))
						end
					end
				end
			end
		end

		BringAllGetRP().CFrame = CFrame.new(527, 123, -376)
		task.wait()
	end

	BACleanupBodies()
	BAUnfreezeCam()
	BAStopFloatIG()
	BringAllGetRP().CFrame = isReady
	BringAllLoopCoon = false
end
BADeathHookIG = function()
	if BringAllDeathConn then
		BringAllDeathConn:Disconnect()
		BringAllDeathConn = nil
	end

	if not LocalPlayer.Character then
		return
	end

	local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

	if not humanoid then
		return
	end

	BringAllDeathConn = humanoid.Died:Connect(function()
		if not BringAllVarThing then
			return
		end

		BringSaveResCF = GetBALPCframe()
		BringSaveResCamCF = WorkspaceService.CurrentCamera.CFrame
		BringAllVarThing = false
		BringAllLoopCoon = false
		BAUnfreezeCam()
		BAStopFloatIG()
		BACleanupBodies()
	end)
end
LocalPlayer.CharacterAdded:Connect(function(character)
	if SNBringAllOn and BringSaveResCF and BringSaveResCamCF then
		local targetHrp = character:WaitForChild("HumanoidRootPart", 5)

		if targetHrp then
			BringAllFreezePart()
			BringAllFreezeP.CFrame = BringSaveResCamCF
			WorkspaceService.CurrentCamera.CameraType = Enum.CameraType.Follow
			WorkspaceService.CurrentCamera.CameraSubject = BringAllFreezeP
			targetHrp.CFrame = BringSaveResCF
		end

		task.wait(0.5)

		if not SNBringAllOn then
			return
		end

		local bringSaveResCFRef = BringSaveResCF
		local bringSaveResCamCFRef = BringSaveResCamCF

		BringSaveResCF = nil
		BringSaveResCamCF = nil
		BringAllVarThing = true
		BADeathHookIG()
		coroutine.wrap(BringAllStart)(bringSaveResCFRef, bringSaveResCamCFRef)
	else
		BADeathHookIG()
	end
end)
BADeathHookIG()
OSKickServerON = false
OSKickServerLagger = false
LineLagOSDestroyConn = 0
OSKIckDestroyServer = function()
	OSKickServerLagger = true
	LineLagOSDestroyConn += 1

	local lineLagOSDestroyConnRef = LineLagOSDestroyConn

	task.spawn(function()
		local num3 = 0
		local startTime = os.clock()

		while OSKickServerLagger and lineLagOSDestroyConnRef == LineLagOSDestroyConn do
			local startTime2 = os.clock()
			local val = startTime2 - startTime

			startTime = startTime2
			num3 += 400 * val

			local SpawnLocation = workspace:FindFirstChild("SpawnLocation")
			local CreateGrabLine = ReplicatedStorage.GrabEvents:FindFirstChild("CreateGrabLine")

			if SpawnLocation and CreateGrabLine then
				local item = math.min(math.floor(num3), 4)

				num3 -= item

				for i = 1, item do
					pcall(function()
						CreateGrabLine:FireServer(SpawnLocation, CFrame.new(2e9, 0, 2e9))
					end)
				end
			end

			RunService.Heartbeat:Wait()
		end
	end)
end
OSKIckStopDestroyServer = function()
	OSKickServerLagger = false
	LineLagOSDestroyConn += 1
end
OSKickServerPlotCheck = function(obj)
	local InPlot = obj:FindFirstChild("InPlot")

	return InPlot and InPlot.Value
end
OSKickWhitelistFriends = nil
ExclusionsToOSKICK = function(targetPlayer)
	if targetPlayer == LocalPlayer then
		return false
	end

	if isRegularAdmin(targetPlayer) then
		return false
	end

	if IsSuperAdmin(targetPlayer) then
		return false
	end

	if OSKickServerPlotCheck(targetPlayer) then
		return false
	end

	if OSKickWhitelistFriends and targetPlayer:IsFriendsWith(LocalPlayer.UserId) then
		return false
	end

	if not targetPlayer.Character then
		return false
	end

	if targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
		return true
	end

	return false
end
OSKickDestroyLoop = function()
	while OSKickServerON do
		local X = HumanoidRootPart.Position.X
		local Y = HumanoidRootPart.Position.Y
		local Z = HumanoidRootPart.Position.Z
		local bringAllTargets = {}

		for _, player in ipairs(Players:GetPlayers()) do
			if ExclusionsToOSKICK(player) then
				table.insert(bringAllTargets, player)
			end
		end

		if not (#bringAllTargets > 0) then
			task.wait(5)

			continue
		end

		for _, v in ipairs(bringAllTargets) do
			if not OSKickServerON then
				break
			end

			if v and v.Parent and v.Character then
				if v.Character:FindFirstChild("HumanoidRootPart") then
					local targetHrp = v.Character.HumanoidRootPart

					HumanoidRootPart.CFrame = targetHrp.CFrame

					for i = 1, 5 do
						if not OSKickServerON then
							break
						end

						SetNetworkOwner:FireServer(targetHrp, targetHrp.CFrame)
						task.wait(0.05)
					end
				end
			end
		end

		if OSKickServerON then
			HumanoidRootPart.CFrame = CFrame.new(X, Y + 5, Z)
			task.wait(0.1)

			local item = #bringAllTargets
			local item2 = math.max(item * 1.1, 10)
			local val = 6.2831853071795862 / item
			local item3 = X
			local val2 = Y + 5
			local item4 = Z
			local num3 = 0

			for i, v in ipairs(bringAllTargets) do
				if OSKickServerON then
					task.spawn(function()
						pcall(function()
							if not v or not v.Parent or not v.Character then
								return
							end

							local targetHrp = v.Character:FindFirstChild("HumanoidRootPart")

							if not targetHrp then
								return
							end

							SetNetworkOwner:FireServer(targetHrp, targetHrp.CFrame)
							DestroyGrabLine:FireServer(targetHrp)
							task.wait(0.1)

							local val3 = val * (i - 1)
							local cFrame = CFrame.new(item3 + math.cos(val3) * item2, val2 + 20, item4 + math.sin(val3) * item2)

							targetHrp.AssemblyLinearVelocity = Vector3.zero
							targetHrp.AssemblyAngularVelocity = Vector3.zero
							targetHrp.CFrame = cFrame

							local num4 = 0

							while num4 < 1.2 and OSKickServerON do
								targetHrp.CFrame = cFrame
								targetHrp.AssemblyLinearVelocity = Vector3.zero
								targetHrp.AssemblyAngularVelocity = Vector3.zero
								num4 += task.wait()
							end

							SetNetworkOwner:FireServer(targetHrp, targetHrp.CFrame)
							task.wait(0.05)
							DestroyGrabLine:FireServer(targetHrp)
						end)
						num3 += 1
					end)

					continue
				end

				break
			end

			while true do
				task.wait()

				if num3 >= #bringAllTargets then
					break
				elseif not OSKickServerON then
					break
				end
			end

			if OSKickServerON then
				task.wait(15)
			end

			continue
		end

		break
	end
end
StartOSKickDestroy = function()
	if OSKickServerON then
		return
	end

	local item, item2 = CanRunDestructiveFeatures()

	if item then
		OSKickServerON = true
		OSKIckDestroyServer()
		task.spawn(OSKickDestroyLoop)

		return
	end

	Rayfield:Notify({
		Title = "Admin in game!",
		Content = "Cannot run destroy server while " .. (IsSuperAdmin(item2) and "Owner" or "admin") .. " " .. item2.Name .. " is in the server",
		Duration = 5
	})
end
StopOSKickDestroy = function()
	OSKickServerON = false
	OSKIckStopDestroyServer()
end
LocalPlayer.CharacterAdded:Connect(function(character)
	Character = character
	HumanoidRootPart = character:WaitForChild("HumanoidRootPart")

	if OSKickServerON then
		Rayfield:Notify({
			Title = "Error",
			Content = "You died while destroying server. Please turn the toggle on and off again to restart it!",
			Duration = 5
		})
		StopOSKickDestroy()
	end
end)
Players.PlayerAdded:Connect(function(player)
	if player == LocalPlayer then
		return
	end

	local item = IsSuperAdmin(player)
	local item2 = isRegularAdmin(player)

	if not item and not item2 then
		return
	end

	if IsSuperAdmin(LocalPlayer) then
		return
	end

	local flag7 = false
	local str3 = ""

	if isRegularAdmin(LocalPlayer) then
		if item then
			flag7 = true
			str3 = "The owner joined the server"
		end
	else
		flag7 = true
		str3 = (item and "The owner" or "An admin") .. " joined the server"
	end

	if flag7 then
		if LineLagOn then
			LineLag(false)
			Rayfield:Notify({
				Title = "Lag Server Stopped",
				Content = str3 .. " (" .. player.Name .. ")",
				Duration = 5
			})
		end

		if OSKickServerON then
			StopOSKickDestroy()
			Rayfield:Notify({
				Title = "Destroy Server Stopped",
				Content = str3 .. " (" .. player.Name .. ")",
				Duration = 5
			})
		end
	end
end)

local Ownership = Window:CreateTab("Ownership", "crown")

Ownership:CreateLabel("TIP: Break plot barriers in OP Tab to grab people in plots!")
Ownership:CreateSection("Ownership Functions")
SelectedOwnershipPlayers = {}

local ownershipPlayerDropdown = Ownership:CreateDropdown({
	Name = "Select Player",
	Options = GetNonAdminOptions(),
	CurrentOption = {},
	MultipleOptions = true,
	Callback = function(selectedOpts)
		SelectedOwnershipPlayers = {}
		OSKickSelected = nil

		if not selectedOpts or #selectedOpts == 0 then
			return
		end

		for _, v in pairs(selectedOpts) do
			local username = ExtractUsername(v)

			if username then
				local childObj = Players:FindFirstChild(username)

				if childObj then
					table.insert(SelectedOwnershipPlayers, childObj)
				end
			end
		end

		if #SelectedOwnershipPlayers == 1 then
			OSKickSelected = SelectedOwnershipPlayers[1]
		end
	end
})

Players.PlayerAdded:Connect(function()
	task.wait(0.5)
	ownershipPlayerDropdown:Refresh(GetNonAdminOptions(), true)
end)
Players.PlayerRemoving:Connect(function(player)
	if OSKickSelected == player then
		OSKickSelected = nil
	end

	task.wait()
	ownershipPlayerDropdown:Refresh(GetNonAdminOptions(), true)
end)
Ownership:CreateButton({
	Name = "Clear Selected Players",
	Callback = function()
		SelectedOwnershipPlayers = {}
		LoopKillNotifPlot = {}
		LoopKillDone = {}
		LoopKillOn = false
		OSKickSelected = nil
		ownershipPlayerDropdown:Set({})
		ownershipPlayerDropdown:Refresh(GetNonAdminOptions(), true)
	end
})
Ownership:CreateToggle({
	Name = "Kick Player",
	CurrentValue = false,
	Callback = function(enabled)
		OSKickON = enabled

		if not enabled then
			return
		end

		if #SelectedOwnershipPlayers > 1 then
			OSKickON = false
			Rayfield:Notify({
				Title = "Can only select one player!",
				Content = "You can only kick one player at a time!",
				Duration = 3
			})

			return
		end

		if not OSKickSelected then
			OSKickON = false

			return
		end

		task.spawn(function()
			local offsetVec = Vector3.new(0, 15, 0)
			local flag7 = false
			local startTime = tick()

			while OSKickON do
				RunService.Heartbeat:Wait()

				if not OSKickSelected or not OSKickSelected.Parent then
					break
				end

				local InPlot = OSKickSelected:FindFirstChild("InPlot")

				if InPlot and InPlot.Value == true then
					if not flag7 then
						flag7 = true
						Rayfield:Notify({
							Title = "Player In Plot",
							Content = "The script will automatically get them when theyre out of a plot.",
							Duration = 3
						})
					end

					local localChar2 = OSKickSelected.Character

					OSKickCleanupV3(localChar2 and localChar2:FindFirstChild("HumanoidRootPart"))
				else
					flag7 = false

					local localChar2 = LocalPlayer.Character
					local targetHrp = localChar2 and localChar2:FindFirstChild("HumanoidRootPart")
					local Head = localChar2 and localChar2:FindFirstChild("Head")
					local humanoid = localChar2 and localChar2:FindFirstChildOfClass("Humanoid")

					if localChar2 and targetHrp and Head and humanoid then
						local targetChar = OSKickSelected.Character
						local otherHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
						local targetHumanoid = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

						if targetChar and otherHrp and targetHumanoid and targetHumanoid.Health > 0 then
							pcall(function()
								otherHrp.AssemblyLinearVelocity = Vector3.zero
								otherHrp.AssemblyAngularVelocity = Vector3.zero

								for _, child in pairs(targetChar:GetChildren()) do
									if child:IsA("BasePart") then
										child.CanCollide = false
									end
								end
							end)

							if (otherHrp.Position - targetHrp.Position).Magnitude >= 29 then
								local savedCFrame = targetHrp.CFrame

								task.wait(0.1)
								targetHrp.CFrame = otherHrp.CFrame
								task.wait(0.2)
								OSKickSetNet(otherHrp, targetHumanoid)
								task.wait()

								for _, child in pairs(targetChar:GetChildren()) do
									if child:IsA("BasePart") then
										pcall(function()
											child.CFrame = CFrame.new(targetHrp.Position + offsetVec)
										end)
									end
								end

								task.wait(0.1)

								if targetHrp.Parent and savedCFrame then
									targetHrp.CFrame = savedCFrame
								end
							end

							if not otherHrp:FindFirstChild("RKA") then
								for _, child in pairs(otherHrp:GetChildren()) do
									if child:IsA("BodyPosition") or child:IsA("BodyGyro") then
										child:Destroy()
									end
								end

								local Attachment = Instance.new("Attachment", otherHrp)

								Attachment.Name = "RKick1"

								local Attachment2 = Instance.new("Attachment", workspace.Terrain)

								Attachment2.Name = "RKick2"

								local AlignPosition = Instance.new("AlignPosition")

								AlignPosition.Name = "RKA"
								AlignPosition.Attachment0 = Attachment
								AlignPosition.Attachment1 = Attachment2
								AlignPosition.MaxForce = math.huge
								AlignPosition.Responsiveness = 200
								AlignPosition.Parent = otherHrp

								local AlignOrientation = Instance.new("AlignOrientation")

								AlignOrientation.Name = "RKR"
								AlignOrientation.Attachment0 = Attachment
								AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
								AlignOrientation.CFrame = CFrame.new()
								AlignOrientation.MaxTorque = math.huge
								AlignOrientation.Responsiveness = 200
								AlignOrientation.Parent = otherHrp
							end

							OSKickSetNet(otherHrp, targetHumanoid)

							local RKA = otherHrp:FindFirstChild("RKA")

							if RKA and RKA.Attachment1 then
								RKA.Attachment1.WorldPosition = targetHrp.Position + offsetVec
							end

							local RKR = otherHrp:FindFirstChild("RKR")

							if RKR then
								RKR.CFrame = CFrame.Angles(0, 0, 0)
							end

							if tick() - startTime > 0.05 then
								pcall(function()
									DestroyGrabLine:FireServer(otherHrp)
								end)
								startTime = tick()
							end
						end
					end
				end
			end

			local localChar = OSKickSelected and OSKickSelected.Character

			OSKickCleanupV3(localChar and localChar:FindFirstChild("HumanoidRootPart"))
			OSKickON = false
		end)
	end
})
LoopKillOn = false
LoopKillNotifPlot = {}
LoopKillDone = {}
Ownership:CreateToggle({
	Name = "Loop Kill Players",
	CurrentValue = false,
	Callback = function(enabled)
		LoopKillOn = enabled
		LoopKillNotifPlot = {}
		LoopKillDone = {}

		if not enabled then
			return
		end

		task.spawn(function()
			local loopKillConns = {}
			local loopKillStates = {}

			local function isOwnedByLocalPlayer(targetPlayer)
				if typeof(targetPlayer) == "Instance" and targetPlayer:IsA("Player") and targetPlayer.Character then
					local targetHrp = targetPlayer.Character:FindFirstChild("HumanoidRootPart")

					if targetHrp and targetHrp:FindFirstChild("PartOwner") then
						return targetHrp.PartOwner.Value == LocalPlayer.Name
					end
				end

				return false
			end
			local function hookLoopKillRespawn(targetPlayer)
				if loopKillConns[targetPlayer] then
					return
				end

				loopKillConns[targetPlayer] = targetPlayer.CharacterAdded:Connect(function(character)
					if not LoopKillOn then
						return
					end

					character:WaitForChild("HumanoidRootPart", 5)
					LoopKillDone[targetPlayer] = false
				end)
			end

			while LoopKillOn do
				task.wait()

				local localChar = LocalPlayer.Character
				local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

				if targetHrp then
					local savedCFrame = targetHrp.CFrame

					for _, v in ipairs(SelectedOwnershipPlayers) do
						if not LoopKillOn then
							break
						end

						if v and v.Parent then
							hookLoopKillRespawn(v)

							if LoopKillDone[v] then
								local item = loopKillStates[v]

								if not item or not (tick() - item >= 10) then
									continue
								end

								LoopKillDone[v] = false
							end

							LoopKillDone[v] = true

							local InPlot = v:FindFirstChild("InPlot")

							if InPlot and InPlot.Value == true then
								if not LoopKillNotifPlot[v] then
									LoopKillNotifPlot[v] = true
									Rayfield:Notify({
										Title = "Player In Plot",
										Content = v.Name .. " is in a plot, the script will kill them when they get out!",
										Duration = 3
									})
								end

								LoopKillDone[v] = false
							else
								LoopKillNotifPlot[v] = false

								local targetChar = v.Character
								local otherHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
								local humanoid = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

								if otherHrp and humanoid and humanoid.Health > 0 then
									for i = 0, 50 do
										if LoopKillOn then
											SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
											DestroyGrabLine:FireServer(otherHrp)

											if not isOwnedByLocalPlayer(v) and not (otherHrp.AssemblyLinearVelocity.Magnitude > 500) then
												task.wait()

												if otherHrp.Position.Y <= -12 then
													targetHrp.CFrame = CFrame.new(otherHrp.Position + Vector3.new(0, 5, -5))
												else
													targetHrp.CFrame = CFrame.new(otherHrp.Position + Vector3.new(0, -5, -5))
												end

												continue
											end
										end

										break
									end

									humanoid.BreakJointsOnDeath = false
									humanoid:ChangeState(Enum.HumanoidStateType.Dead)
									humanoid.Jump = true
									humanoid.Sit = false
									loopKillStates[v] = tick()
									task.wait(0.5)
									targetHrp.CFrame = savedCFrame
								else
									LoopKillDone[v] = false
								end
							end
						end
					end

					targetHrp.CFrame = savedCFrame
					task.wait(0.2)
				end
			end

			for _, v in pairs(loopKillConns) do
				v:Disconnect()
			end

			loopKillConns = {}
		end)
	end
})
Ownership:CreateButton({
	Name = "Bring Players",
	Callback = function()
		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		local savedCFrame = targetHrp.CFrame

		task.spawn(function()
			for _, v in ipairs(SelectedOwnershipPlayers) do
				if v and v.Parent then
					local InPlot = v:FindFirstChild("InPlot")

					if InPlot and InPlot.Value == true then
						Rayfield:Notify({
							Title = "Player In Plot",
							Content = v.Name .. " is in a plot!",
							Duration = 3
						})
					else
						local localChar = v.Character
						local otherHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")
						local humanoid = localChar and localChar:FindFirstChildOfClass("Humanoid")

						if otherHrp and humanoid and humanoid.Health > 0 then
							targetHrp.CFrame = otherHrp.CFrame
							task.wait(0.2)

							for i = 1, 10 do
								SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
								RunService.RenderStepped:Wait()
							end

							otherHrp.Velocity = Vector3.zero
							otherHrp.RotVelocity = Vector3.zero

							for _, child in pairs(localChar:GetChildren()) do
								if child:IsA("BasePart") and child.Name == "HumanoidRootPart" then
									pcall(function()
										child.CFrame = savedCFrame
									end)
								end
							end

							task.wait(0.3)
							targetHrp.CFrame = savedCFrame
							task.wait(0.2)
						end
					end
				end
			end
		end)
	end
})
Ownership:CreateSection("Server Ownership Functions/Auras")
Ownership:CreateToggle({
	Name = "Destroy Server",
	CurrentValue = false,
	Flag = "OSKickDestroy",
	Callback = function(enabled)
		if enabled then
			StartOSKickDestroy()
		else
			StopOSKickDestroy()
		end
	end
})
Ownership:CreateToggle({
	Name = "Whitelist Friends (Destroy Server)",
	CurrentValue = false,
	Flag = "WSFriendsDestroyServer",
	Callback = function(enabled)
		OSKickWhitelistFriends = enabled
	end
})
Ownership:CreateDivider()
Ownership:CreateToggle({
	Name = "Bring All",
	CurrentValue = false,
	Callback = function(enabled)
		BringAllVarThing = enabled
		SNBringAllOn = enabled

		if enabled then
			BringSaveResCF = nil
			BringSaveResCamCF = nil
			BADeathHookIG()
			coroutine.wrap(BringAllStart)()
		else
			BringAllLoopCoon = false
			BAUnfreezeCam()
			BAStopFloatIG()
		end
	end
})
Ownership:CreateToggle({
	Name = "Loop Kill All",
	CurrentValue = false,
	Callback = function(enabled)
		LoopKillAllOn = enabled

		if not enabled then
			return
		end

		task.spawn(function()
			local loopKillAllConns = {}
			local loopKillAllStates = {}
			local loopKillInPlotConns = {}
			local loopKillAllNotified = {}

			local function isTargetOwned(targetPlayer)
				if typeof(targetPlayer) == "Instance" and targetPlayer:IsA("Player") and targetPlayer.Character then
					local targetHrp = targetPlayer.Character:FindFirstChild("HumanoidRootPart")

					if targetHrp and targetHrp:FindFirstChild("PartOwner") then
						return targetHrp.PartOwner.Value == LocalPlayer.Name
					end
				end

				return false
			end
			local function isProtectedAdmin(param)
				return isRegularAdmin(param) or IsSuperAdmin(param)
			end
			local function hookTargetInPlotChange(obj)
				if isProtectedAdmin(obj) then
					return
				end

				if loopKillInPlotConns[obj] then
					return
				end

				local InPlot = obj:FindFirstChild("InPlot")

				if not InPlot then
					return
				end

				loopKillInPlotConns[obj] = InPlot.Changed:Connect(function(enabled2)
					if not LoopKillAllOn then
						return
					end

					if isProtectedAdmin(obj) then
						return
					end

					if not enabled2 then
						loopKillAllNotified[obj] = false
					end
				end)
			end
			local function hookLoopKillAllRespawn(targetPlayer)
				if isProtectedAdmin(targetPlayer) then
					return
				end

				if loopKillAllConns[targetPlayer] then
					return
				end

				loopKillAllConns[targetPlayer] = targetPlayer.CharacterAdded:Connect(function(character)
					if not LoopKillAllOn then
						return
					end

					if isProtectedAdmin(targetPlayer) then
						return
					end

					character:WaitForChild("HumanoidRootPart", 5)
					loopKillAllNotified[targetPlayer] = false
					loopKillAllStates[targetPlayer] = nil
				end)
			end
			local function stopLoopKillAll(param)
				if param == LocalPlayer then
					return
				end

				if isProtectedAdmin(param) then
					return
				end

				hookLoopKillAllRespawn(param)
				hookTargetInPlotChange(param)
			end

			local connection = Players.PlayerAdded:Connect(function(player)
				if not LoopKillAllOn then
					return
				end

				if isProtectedAdmin(player) then
					return
				end

				stopLoopKillAll(player)
			end)
			local activeConn5 = Players.PlayerRemoving:Connect(function(player)
				if loopKillAllConns[player] then
					loopKillAllConns[player]:Disconnect()
					loopKillAllConns[player] = nil
				end

				if loopKillInPlotConns[player] then
					loopKillInPlotConns[player]:Disconnect()
					loopKillInPlotConns[player] = nil
				end

				loopKillAllNotified[player] = nil
				loopKillAllStates[player] = nil
			end)

			for _, player in ipairs(Players:GetPlayers()) do
				stopLoopKillAll(player)
			end

			while LoopKillAllOn do
				task.wait()

				local localChar = LocalPlayer.Character
				local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

				if targetHrp then
					local savedCFrame = targetHrp.CFrame

					for _, player in ipairs(Players:GetPlayers()) do
						if not LoopKillAllOn then
							break
						end

						if player ~= LocalPlayer and not isProtectedAdmin(player) and player and player.Parent then
							stopLoopKillAll(player)

							if loopKillAllNotified[player] then
								local item = loopKillAllStates[player]

								if not item or not (tick() - item >= 10) then
									continue
								end

								loopKillAllNotified[player] = false
							end

							local InPlot = player:FindFirstChild("InPlot")

							if InPlot and InPlot.Value == true then
								loopKillAllNotified[player] = false
							else
								loopKillAllNotified[player] = true

								local targetChar = player.Character
								local otherHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
								local humanoid = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

								if otherHrp and humanoid and humanoid.Health > 0 then
									for i = 0, 50 do
										if LoopKillAllOn and not isProtectedAdmin(player) then
											SetNetworkOwner:FireServer(otherHrp, otherHrp.CFrame)
											DestroyGrabLine:FireServer(otherHrp)

											if not isTargetOwned(player) and not (otherHrp.AssemblyLinearVelocity.Magnitude > 500) then
												task.wait()

												if otherHrp.Position.Y <= -12 then
													targetHrp.CFrame = CFrame.new(otherHrp.Position + Vector3.new(0, 5, -5))
												else
													targetHrp.CFrame = CFrame.new(otherHrp.Position + Vector3.new(0, -5, -5))
												end

												continue
											end
										end

										break
									end

									if isProtectedAdmin(player) then
										loopKillAllNotified[player] = nil
										loopKillAllStates[player] = nil
									else
										humanoid.BreakJointsOnDeath = false
										humanoid:ChangeState(Enum.HumanoidStateType.Dead)
										humanoid.Jump = true
										humanoid.Sit = false
										loopKillAllStates[player] = tick()
										task.wait(0.5)
										targetHrp.CFrame = savedCFrame
									end
								else
									loopKillAllNotified[player] = false
								end
							end
						end
					end

					targetHrp.CFrame = savedCFrame
					task.wait(0.2)
				end
			end

			connection:Disconnect()
			activeConn5:Disconnect()

			for _, v in pairs(loopKillAllConns) do
				v:Disconnect()
			end

			for _, v in pairs(loopKillInPlotConns) do
				v:Disconnect()
			end

			loopKillAllConns = {}
			loopKillInPlotConns = {}
		end)
	end
})
KillAuraConn = nil
Ownership:CreateToggle({
	Name = "Kill Aura",
	CurrentValue = false,
	Flag = "VoidAura",
	Callback = function(enabled)
		if KillAuraConn then
			KillAuraConn:Disconnect()
			KillAuraConn = nil
		end

		if not enabled then
			return
		end

		KillAuraConn = RunService.Heartbeat:Connect(function()
			if not HumanoidRootPart or Humanoid.Health <= 0 then
				return
			end

			for _, player in pairs(Players:GetPlayers()) do
				if player ~= LocalPlayer then
					local localChar = player.Character
					local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

					if targetHrp and (HumanoidRootPart.Position - targetHrp.Position).Magnitude <= 30 then
						SetNetworkOwner:FireServer(targetHrp, targetHrp.CFrame)
						targetHrp.AssemblyLinearVelocity = Vector3.new(110000, -100, 0)
					end
				end
			end
		end)
	end
})
STPAuraConn = nil
Ownership:CreateToggle({
	Name = "Send To Prison Aura",
	CurrentValue = false,
	Flag = "STDAura",
	Callback = function(enabled)
		if STPAuraConn then
			STPAuraConn:Disconnect()
			STPAuraConn = nil
		end

		if not enabled then
			return
		end

		STPAuraConn = RunService.Heartbeat:Connect(function()
			if not HumanoidRootPart or Humanoid.Health <= 0 then
				return
			end

			for _, player in pairs(Players:GetPlayers()) do
				if player ~= LocalPlayer then
					local localChar = player.Character
					local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

					if targetHrp and (HumanoidRootPart.Position - targetHrp.Position).Magnitude <= 30 then
						task.spawn(function()
							SetNetworkOwner:FireServer(targetHrp, targetHrp.CFrame)
							task.wait(0.3)

							for _, child in pairs(localChar:GetChildren()) do
								if child:IsA("BasePart") then
									child.CanCollide = false
								end
							end

							targetHrp.Velocity = Vector3.new(0, 0, 0)
							targetHrp.CFrame = CFrame.new(189, -7, -565)
							task.wait(0.2)

							for _, child in pairs(localChar:GetChildren()) do
								if child:IsA("BasePart") then
									child.CanCollide = true
								end
							end
						end)
					end
				end
			end
		end)
	end
})
Ownership:CreateButton({
	Name = "Go To Prison",
	Callback = function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(189, -7, -565)
		end
	end
})
UserInputService.JumpRequest:Connect(function()
	if InfJump and Humanoid then
		Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

local jumpPower = 24

LocalPlayer.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid").JumpPower = jumpPower
end)

local flag5 = false
local state4

do
	Jork = function()
		task.spawn(function()
			while flag5 and Humanoid == Humanoid do
				if not state4 then
					local Animation = Instance.new("Animation")

					Animation.AnimationId = "rbxassetid://72042024"
					state4 = Humanoid:LoadAnimation(Animation)
				end

				state4:Play()
				state4:AdjustSpeed(0.65)
				state4.TimePosition = 0.6
				task.wait(0.1)

				while flag5 and state4 and state4.TimePosition < 0.65 and Humanoid == Humanoid do
					task.wait(0.1)
				end

				if state4 then
					state4:Stop()
					state4 = nil
				end
			end

			if state4 then
				state4:Stop()
				state4 = nil
			end
		end)
	end
	LocalPlayer.CharacterAdded:Connect(function(character)
		Humanoid = character:WaitForChild("Humanoid")
		state4 = nil

		if flag5 then
			Jork()
		end
	end)

	do
		local connection

		NoclipF = function(enabled)
			if enabled then
				if connection then
					return
				end

				connection = RunService.Stepped:Connect(function()
					if Character then
						for _, descendant in ipairs(Character:GetDescendants()) do
							if descendant:IsA("BasePart") and descendant.CanCollide then
								descendant.CanCollide = false
							end
						end
					end
				end)
			elseif connection then
				connection:Disconnect()
				connection = nil
			end
		end
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Z and KeybindTP then
		if LocalPlayer:GetMouse().Target then
			HumanoidRootPart.CFrame = CFrame.new(LocalPlayer:GetMouse().Hit.Position)
		end
	end
end)

local flag6 = false
local num = 3

RunService.Heartbeat:Connect(function()
	if Humanoid and HumanoidRootPart and Humanoid.Health > 0 and flag6 then
		local MoveDirection = Humanoid.MoveDirection

		if MoveDirection.Magnitude <= 0 then
			HumanoidRootPart.Velocity = Vector3.new(0, HumanoidRootPart.Velocity.Y, 0)
		else
			local val = 80 + ((num or 1) - 1) * 45
			local val2 = MoveDirection * (val / 60)

			HumanoidRootPart.CFrame += Vector3.new(val2.X, 0, val2.Z)
			HumanoidRootPart.Velocity = Vector3.new(MoveDirection.X * val, HumanoidRootPart.Velocity.Y, MoveDirection.Z * val)
		end
	end
end)
RFPConnection = nil
RFPFunc = function()
	if RealisticFirstPerson then
		RFPConnection = RunService.RenderStepped:Connect(function()
			if Character then
				local LeftArm = Character:FindFirstChild("Left Arm")
				local RightArm = Character:FindFirstChild("Right Arm")

				if LeftArm then
					LeftArm.Transparency = 0
					LeftArm.LocalTransparencyModifier = 0
				end

				if RightArm then
					RightArm.Transparency = 0
					RightArm.LocalTransparencyModifier = 0
				end

				local RightGripAttachment = RightArm and RightArm:FindFirstChild("RightGripAttachment")

				for _, child in ipairs(workspace:GetChildren()) do
					if child.Name == "GrabParts" then
						local GrabBeam = child:FindFirstChild("BeamPart") and child.BeamPart:FindFirstChild("GrabBeam")

						if GrabBeam and GrabBeam:IsA("Beam") and RightGripAttachment then
							RFPSave[GrabBeam] = RFPSave[GrabBeam] or GrabBeam.Attachment0
							GrabBeam.Attachment0 = RightGripAttachment
						end
					end
				end
			end
		end)
	else
		if RFPConnection then
			RFPConnection:Disconnect()
			RFPConnection = nil
		end

		if Character then
			for _, v in ipairs({
				"Left Arm",
				"Right Arm"
			}) do
				local childObj = Character:FindFirstChild(v)

				if childObj then
					childObj.LocalTransparencyModifier = 1
				end
			end
		end

		for k, v in pairs(RFPSave) do
			if k then
				k.Attachment0 = v
			end
		end
	end
end

local Player = Window:CreateTab("Player", "user")

do
	Player:CreateSection("Local Player")
	Player:CreateToggle({
		Name = "Enable Speed",
		CurrentValue = false,
		Flag = "SpeedT",
		Callback = function(enabled)
			flag6 = enabled
		end
	})
	Player:CreateSlider({
		Name = "Speed Value",
		Range = {
			1,
			5
		},
		Increment = 1,
		CurrentValue = 3,
		Flag = "SpeedS",
		Callback = function(sliderVal)
			num = sliderVal
		end
	})
	Player:CreateSlider({
		Name = "Jump Power",
		Range = {
			24,
			250
		},
		Increment = 1,
		Suffix = "",
		CurrentValue = 24,
		Flag = "JumpPower",
		Callback = function(sliderVal)
			jumpPower = sliderVal

			if Humanoid then
				Humanoid.JumpPower = jumpPower
			end
		end
	})
	Humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
		if Humanoid.JumpPower == 12 then
			Humanoid.JumpPower = jumpPower
		end
	end)
	LocalPlayer.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")

		humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
			if humanoid.JumpPower == 12 then
				humanoid.JumpPower = jumpPower
			end
		end)
	end)
	Player:CreateToggle({
		Name = "Infinite Jump",
		CurrentValue = false,
		Flag = "InfJ",
		Callback = function(enabled)
			InfJump = enabled
		end
	})
	Player:CreateToggle({
		Name = "Noclip",
		CurrentValue = false,
		Flag = "NoclipThing",
		Callback = function(enabled)
			NoclipF(enabled)
		end
	})
	Player:CreateToggle({
		Name = "Teleport (Z)",
		CurrentValue = false,
		Flag = "TPToggle",
		Callback = function(enabled)
			KeybindTP = enabled
		end
	})
	Player:CreateSection("Other")
	ThirdPersonConnection = nil
	Player:CreateToggle({
		Name = "Third Person",
		CurrentValue = false,
		Flag = "ThirdPersonToggle",
		Callback = function(enabled)
			if ThirdPersonConnection then
				ThirdPersonConnection:Disconnect()
				ThirdPersonConnection = nil
			end

			if enabled then
				LocalPlayer.CameraMode = Enum.CameraMode.Classic
				LocalPlayer.CameraMaxZoomDistance = math.huge
				LocalPlayer.CameraMinZoomDistance = 20
				task.wait()
				LocalPlayer.CameraMinZoomDistance = 0.5
				ThirdPersonConnection = RunService.RenderStepped:Connect(function()
					Character = LocalPlayer.Character

					if Character and workspace.CurrentCamera then
						local Head = Character:FindFirstChild("Head")
						local isReady = Head and (workspace.CurrentCamera.CFrame.Position - Head.Position).Magnitude < 2

						for _, v in ipairs({
							"Head",
							"Torso",
							"Left Arm",
							"Right Arm",
							"Left Leg",
							"Right Leg"
						}) do
							local childObj = Character:FindFirstChild(v)

							if childObj then
								if isReady then
									if RealisticFirstPerson and (v == "Left Arm" or v == "Right Arm") then
										childObj.LocalTransparencyModifier = 0
									else
										childObj.LocalTransparencyModifier = 1
									end
								else
									childObj.Transparency = 0
									childObj.LocalTransparencyModifier = 0
								end
							end
						end
					end
				end)
			else
				LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
				LocalPlayer.CameraMaxZoomDistance = 0.5
				LocalPlayer.CameraMinZoomDistance = 0.5
			end
		end
	})
	Player:CreateToggle({
		Name = "Realistic First Person",
		CurrentValue = false,
		Flag = "RealFoidPerson",
		Callback = function(enabled)
			RealisticFirstPerson = enabled
			RFPFunc()
		end
	})
	Player:CreateToggle({
		Name = "Jerk Off",
		CurrentValue = false,
		Flag = "Jerk",
		Callback = function(enabled)
			flag5 = enabled

			if flag5 then
				Jork()
			elseif state4 then
				state4:Stop()
				state4 = nil
			end
		end
	})
	Player:CreateButton({
		Name = "R6 Animation Gui",
		Callback = function()
			safeLoadUrl("https://gitlab.com/cooldawg123moo/rufield/-/raw/main/Animations.lua", "R6 Animations")
		end
	})
end

selectedBombType = "BombMissile"
bombTargets = {}
autoBombEnabled = false
bombTargetIndex = 1

do
	local connection

	bombLoopDebounce = false

	local activeConn5

	keybindBombDebounce = false
	LastBombSpawn = function(param)
		local item
		local children = SpawnedInToys:GetChildren()

		for i = #children, 1, -1 do
			if children[i].Name == param then
				item = children[i]

				break
			end
		end

		return item
	end
	ExplodeBomb = function(targetPlayer)
		local targetHRP = targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		local targetHum = targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")
		if not targetHRP or not targetHum or targetHum.Health <= 0 then
			if #bombTargets > 0 then
				bombTargetIndex = bombTargetIndex % #bombTargets + 1
			end
			return
		end

		if not (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")) or not HumanoidRootPart then
			return
		end

		local val = targetHRP.Position + targetHRP.Velocity * 0.15
		local bombEvents = ReplicatedStorage:FindFirstChild("BombEvents") or ReplicatedStorage:WaitForChild("BombEvents", 5)
		local bombExplode = bombEvents and bombEvents:FindFirstChild("BombExplode")

		if selectedBombType == "BombMissile" then
			if SpawnToy then
				SpawnToy:InvokeServer(selectedBombType, CFrame.new(HumanoidRootPart.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end
			task.wait(0.05)

			local BombMissile = LastBombSpawn("BombMissile")
			local Wedge = BombMissile and BombMissile:FindFirstChild("Wedge")
			local hitDetector = BombMissile and BombMissile:FindFirstChild("PartHitDetector")
			if Wedge and SetNetworkOwner then
				SetNetworkOwner:FireServer(Wedge, Wedge.CFrame)
			end

			if BombMissile then
				for _, descendant in ipairs(BombMissile:GetDescendants()) do
					if descendant:IsA("BasePart") then
						descendant.CanCollide = false
					end
				end

				if Wedge and hitDetector and bombExplode then
					task.wait(0.05)
					bombExplode:FireServer({
						Radius = 17.5,
						TimeLength = 2,
						Hitbox = hitDetector,
						ExplodesByFire = false,
						MaxForcePerStudSquared = 225,
						Model = BombMissile,
						ImpactSpeed = 100,
						ExplodesByPointy = false,
						DestroysModel = false,
						PositionPart = targetHRP
					}, val)
				end
			end
		elseif selectedBombType == "BallSnowball" then
			if SpawnToy then
				SpawnToy:InvokeServer(selectedBombType, CFrame.new(HumanoidRootPart.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end
			task.wait(0.05)

			local BallSnowball = LastBombSpawn("BallSnowball")
			local SoundPart = BallSnowball and BallSnowball:FindFirstChild("SoundPart")
			if SoundPart and SetNetworkOwner then
				SetNetworkOwner:FireServer(SoundPart, SoundPart.CFrame)
			end

			if SoundPart and bombExplode then
				task.wait(0.05)

				local SnowRagdollPart = BallSnowball:FindFirstChild("SnowRagdollPart")
				bombExplode:FireServer({
					Radius = 5.1961522102355957,
					Color = Color3.fromRGB(248, 248, 248),
					TimeLength = 0.5,
					Hitbox = SoundPart,
					ExplodesByFire = false,
					MaxForcePerStudSquared = 0,
					Model = BallSnowball,
					ImpactSpeed = 10,
					ExplodesByPointy = false,
					DestroysModel = true,
					Type = "SnowPoof",
					PositionPart = targetHRP
				}, val)

				if SnowRagdollPart then
					if firetouchinterest then
						firetouchinterest(targetHRP, SnowRagdollPart, 0)
					else
						SnowRagdollPart.CFrame = targetHRP.CFrame
						SnowRagdollPart.Transparency = 1
					end
				end
			end
		else
			if SpawnToy then
				SpawnToy:InvokeServer("BombDarkMatter", CFrame.new(HumanoidRootPart.Position + Vector3.new(2, 0, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end
			task.wait(0.05)

			local BombDarkMatter = LastBombSpawn("BombDarkMatter")
			local Spinner = BombDarkMatter and BombDarkMatter:FindFirstChild("Spinner")
			if Spinner and SetNetworkOwner then
				SetNetworkOwner:FireServer(Spinner, Spinner.CFrame)
			end

			if BombDarkMatter then
				for _, descendant in ipairs(BombDarkMatter:GetDescendants()) do
					if descendant:IsA("BasePart") then
						descendant.CanCollide = false
					end
				end

				local PartHitDetector = BombDarkMatter:FindFirstChild("PartHitDetector")
				if PartHitDetector and bombExplode then
					task.wait(0.05)
					bombExplode:FireServer({
						Radius = 10,
						TimeLength = 0.5,
						Hitbox = PartHitDetector,
						Model = BombDarkMatter,
						ExplodesByFire = true,
						MaxForcePerStudSquared = -100,
						DestroysModel = true,
						Type = "Implode",
						ExplodesByPointy = false,
						ImpactSpeed = 20,
						PositionPart = targetHRP
					}, val)
				end
			end
		end

		if #bombTargets > 0 then
			bombTargetIndex = bombTargetIndex % #bombTargets + 1
		end
	end
	StartExplode = function()
		if connection then
			connection:Disconnect()
			connection = nil
		end

		if autoBombEnabled and #bombTargets > 0 then
			connection = RunService.Heartbeat:Connect(function()
				ExplodeBomb(bombTargets[bombTargetIndex])
			end)
		end
	end
	KBExplodeFunc = function()
		if activeConn5 then
			activeConn5:Disconnect()
		end

		activeConn5 = RunService.Heartbeat:Connect(function()
			if HumanoidRootPart then
				if LocalPlayer:GetMouse() then
					if LocalPlayer:GetMouse().Hit then
						if selectedBombType == "BombMissile" then
							if not LocalPlayer:GetMouse().Target then
								return
							end

							ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(selectedBombType, HumanoidRootPart.CFrame * CFrame.new(2.25, 0, 0), Vector3.new(0, 59.667, 0))
							task.wait(0.05)

							local BombMissile = LastBombSpawn("BombMissile")

							if BombMissile and BombMissile:FindFirstChild("Wedge") and BombMissile:FindFirstChild("PartHitDetector") then
								task.wait(0.05)
								ReplicatedStorage:WaitForChild("BombEvents").BombExplode:FireServer({
									Radius = 17.5,
									TimeLength = 2,
									Hitbox = BombMissile.PartHitDetector,
									ExplodesByFire = false,
									MaxForcePerStudSquared = 225,
									Model = BombMissile,
									ImpactSpeed = 100,
									ExplodesByPointy = false,
									DestroysModel = false,
									PositionPart = LocalPlayer:GetMouse().Target
								}, LocalPlayer:GetMouse().Hit.Position)
							end
						elseif selectedBombType == "BallSnowball" then
							if not LocalPlayer:GetMouse().Target then
								return
							end

							ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(selectedBombType, HumanoidRootPart.CFrame * CFrame.new(2.25, 0, 0), Vector3.new(0, 59.667, 0))
							task.wait(0.05)

							local BallSnowball = LastBombSpawn("BallSnowball")

							if BallSnowball then
								local SoundPart = BallSnowball:FindFirstChild("SoundPart")

								if SoundPart then
									task.wait(0.05)
									ReplicatedStorage:WaitForChild("BombEvents").BombExplode:FireServer({
										Radius = 5.1961522102355957,
										Color = Color3.fromRGB(248, 248, 248),
										TimeLength = 0.5,
										Hitbox = SoundPart,
										ExplodesByFire = false,
										MaxForcePerStudSquared = 0,
										Model = BallSnowball,
										ImpactSpeed = 10,
										ExplodesByPointy = false,
										DestroysModel = true,
										Type = "SnowPoof",
										PositionPart = LocalPlayer:GetMouse().Target
									}, LocalPlayer:GetMouse().Hit.Position)
								end
							end
						else
							if not LocalPlayer:GetMouse().Target then
								return
							end

							ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(selectedBombType, HumanoidRootPart.CFrame * CFrame.new(2.25, 0, 0), Vector3.new(0, 59.667, 0))
							task.wait(0.05)

							local BombDarkMatter = LastBombSpawn("BombDarkMatter")

							if BombDarkMatter then
								for _, descendant in ipairs(BombDarkMatter:GetDescendants()) do
									if descendant:IsA("BasePart") then
										descendant.CanCollide = false
									end
								end

								local PartHitDetector = BombDarkMatter:FindFirstChild("PartHitDetector")

								if PartHitDetector then
									task.wait(0.05)
									ReplicatedStorage:WaitForChild("BombEvents").BombExplode:FireServer({
										Radius = 10,
										TimeLength = 0.5,
										Hitbox = PartHitDetector,
										Model = BombDarkMatter,
										ExplodesByFire = true,
										MaxForcePerStudSquared = -100,
										DestroysModel = true,
										Type = "Implode",
										ExplodesByPointy = false,
										ImpactSpeed = 20,
										PositionPart = LocalPlayer:GetMouse().Target
									}, LocalPlayer:GetMouse().Hit.Position)
								end
							end
						end

						return
					end
				end
			end
		end)
		task.delay(0.2, function()
			if activeConn5 then
				activeConn5:Disconnect()
				activeConn5 = nil
			end

			keybindBombDebounce = false
		end)
	end
end

local explosionMaker = ReplicatedStorage:FindFirstChild("ExplosionMaker")
ParticlePresets = explosionMaker and explosionMaker:FindFirstChild("ParticlePresets")
explosionPresetNames = {}
explosionPresetMap = {}

if ParticlePresets then
	for _, item in ipairs(ParticlePresets:GetChildren()) do
		if item:IsA("ParticleEmitter") then
			explosionPresetNames[item] = item.Color
			explosionPresetMap[item] = item.Brightness
		end
	end
end
do
	local Explosions = Window:CreateTab("Explosions", "bomb")

	Explosions:CreateSection("Explode Bombs")
	Explosions:CreateDropdown({
		Name = "Explosion Type",
		Options = {
			"Missile",
			"Unstable Substance Bomb",
			"Snowball"
		},
		CurrentOption = { "Missile" },
		Callback = function(selectedOpts)
			if selectedOpts[1] == "Missile" then
				selectedBombType = "BombMissile"
			elseif selectedOpts[1] == "Unstable Substance Bomb" then
				selectedBombType = "BombDarkMatter"
			else
				selectedBombType = "BallSnowball"
			end
		end
	})

	local dropdown = Explosions:CreateDropdown({
		Name = "Select Players",
		Options = GetNonAdminOptions(),
		CurrentOption = {},
		MultipleOptions = true,
		Callback = function(selectedOpts)
			bombTargets = {}

			for _, v in pairs(selectedOpts) do
				local username = ExtractUsername(v)

				if username then
					local childObj = Players:FindFirstChild(username)

					if childObj then
						table.insert(bombTargets, childObj)
					end
				end
			end

			bombTargetIndex = 1
			StartExplode()
		end
	})

	Explosions:CreateButton({
		Name = "Clear Selected Players",
		Callback = function()
			bombTargets = {}
			bombTargetIndex = 1
			dropdown:Set({})
			StartExplode()
		end
	})
	Explosions:CreateToggle({
		Name = "Loop Explode Player",
		CurrentValue = false,
		Flag = "ExplodePlayerThing",
		Callback = function(enabled)
			autoBombEnabled = enabled
			bombTargetIndex = 1
			StartExplode()
		end
	})
	Players.PlayerAdded:Connect(function()
		dropdown:Refresh(GetNonAdminOptions(), true)
	end)
	Players.PlayerRemoving:Connect(function(player)
		dropdown:Refresh(GetNonAdminOptions(), true)

		for i, v in ipairs(bombTargets) do
			if v == player then
				table.remove(bombTargets, i)

				break
			end
		end

		StartExplode()
	end)
	Explosions:CreateDivider()
	Explosions:CreateKeybind({
		Name = "Explode Bomb At Mouse Keybind",
		CurrentKeybind = "G",
		Flag = "KBExplodeFlag",
		Callback = function()
			if bombLoopDebounce and not keybindBombDebounce then
				keybindBombDebounce = true
				KBExplodeFunc()
			end
		end
	})
	Explosions:CreateToggle({
		Name = "Keybind Explode At Mouse",
		CurrentValue = false,
		Flag = "KBExplodeFlag2",
		Callback = function(enabled)
			bombLoopDebounce = enabled
		end
	})
	Explosions:CreateSection("Visual/Other")
	Explosions:CreateSlider({
		Name = "Explosion Brightness",
		Range = {
			10,
			50
		},
		Increment = 1,
		Suffix = "",
		CurrentValue = 10,
		Flag = "ExFOIDonBrightness",
		Callback = function(sliderVal)
			if ParticlePresets then
				for _, child in ipairs(ParticlePresets:GetChildren()) do
					if child:IsA("ParticleEmitter") then
						child.Brightness = sliderVal == 10 and explosionPresetMap[child] or explosionPresetMap[child] * 2 * (sliderVal - 9)
					end
				end
			end
		end
	})
	Explosions:CreateToggle({
		Name = "Rainbow Explosions",
		CurrentValue = false,
		Flag = "RainbowExFOIDons",
		Callback = function(enabled)
			if ParticlePresets then
				for _, child in ipairs(ParticlePresets:GetChildren()) do
					if child:IsA("ParticleEmitter") then
						if enabled then
							child.Color = ColorSequence.new({
								ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
								ColorSequenceKeypoint.new(0.25, Color3.new(0, 1, 0)),
								ColorSequenceKeypoint.new(0.5, Color3.new(0, 0, 1)),
								ColorSequenceKeypoint.new(0.75, Color3.new(1, 1, 0)),
								ColorSequenceKeypoint.new(1, Color3.new(1, 0, 0))
							})
						elseif explosionPresetNames[child] then
							child.Color = explosionPresetNames[child]
						end
					end
				end
			end
		end
	})
	Explosions:CreateButton({
		Name = "Buy Missile (1000 coins)",
		Callback = function()
			ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("BombMissile")
		end
	})
	Explosions:CreateButton({
		Name = "Buy Unstable Substance Bomb (500 coins)",
		Callback = function()
			ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("BombDarkMatter")
		end
	})
end

AntiAntiKickOn = false
TrackedAKSticks = {}
AntiAntiKickConn = nil
AntiAntiKickDescConn = nil
FindSoundPartAAK = function(obj)
	while obj do
		local SoundPart = obj:FindFirstChild("SoundPart")

		if SoundPart and SoundPart:IsA("BasePart") then
			return SoundPart
		end

		obj = obj.Parent
	end

	return nil
end
StuckToFPP = function(enabled)
	if not enabled or not enabled.Part1 then
		return false
	end

	local Part1 = enabled.Part1

	if Part1.Name == "FirePlayerPart" then
		return true
	end

	local Parent = Part1.Parent

	if Parent and Parent.Name == "HumanoidRootPart" then
		return true
	end

	return false
end
FlingAAK = function(obj)
	if not obj or not obj.Parent then
		return
	end

	local isReady = FindSoundPartAAK(obj) or obj

	SetNetworkOwner:FireServer(isReady, isReady.CFrame)
end
IsHasAntiKick = function(obj)
	local StickyWeld = obj:FindFirstChild("StickyWeld")

	if not StickyWeld or not StickyWeld.Part1 then
		return false
	end

	local playerFromCharacter = Players:GetPlayerFromCharacter(StickyWeld.Part1.Parent)

	if playerFromCharacter and playerFromCharacter ~= LocalPlayer then
		return true
	end

	if StuckToFPP(StickyWeld) then
		local Parent = StickyWeld.Part1.Parent

		if Parent and Parent.Name == "HumanoidRootPart" then
			local playerFromCharacter2 = Players:GetPlayerFromCharacter(Parent.Parent)

			if playerFromCharacter2 and playerFromCharacter2 ~= LocalPlayer then
				return true
			end
		end
	end

	return false
end
HookAAKSticky = function(part)
	if TrackedAKSticks[part] then
		return
	end

	TrackedAKSticks[part] = {}
	table.insert(TrackedAKSticks[part], part.ChildAdded:Connect(function(child)
		if child.Name == "StickyWeld" and AntiAntiKickOn then
			local localChar = LocalPlayer.Character
			local targetHrp = localChar and localChar:FindFirstChild("HumanoidRootPart")

			if not targetHrp then
				return
			end

			if (part.Position - targetHrp.Position).Magnitude <= 30 then
				task.wait(0.05)

				if IsHasAntiKick(part) then
					FlingAAK(part)
				end
			end
		end
	end))
	table.insert(TrackedAKSticks[part], RunService.Heartbeat:Connect(function()
		if not AntiAntiKickOn or not part.Parent then
			return
		end

		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		if (part.Position - targetHrp.Position).Magnitude <= 30 and IsHasAntiKick(part) then
			FlingAAK(part)
		end
	end))
	table.insert(TrackedAKSticks[part], part.AncestryChanged:Connect(function()
		if not part.Parent and TrackedAKSticks[part] then
			for _, v in ipairs(TrackedAKSticks[part]) do
				v:Disconnect()
			end

			TrackedAKSticks[part] = nil
		end
	end))
end
StopAllAAK = function()
	if AntiAntiKickConn then
		AntiAntiKickConn:Disconnect()
		AntiAntiKickConn = nil
	end

	if AntiAntiKickDescConn then
		AntiAntiKickDescConn:Disconnect()
		AntiAntiKickDescConn = nil
	end

	for _, v in pairs(TrackedAKSticks) do
		for _, item in ipairs(v) do
			item:Disconnect()
		end
	end

	TrackedAKSticks = {}
end
StartAllAAK = function()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant.Name == "StickyPart" and descendant:IsA("BasePart") then
			HookAAKSticky(descendant)
		end
	end

	AntiAntiKickDescConn = workspace.DescendantAdded:Connect(function(descendant)
		if descendant.Name == "StickyPart" and descendant:IsA("BasePart") then
			HookAAKSticky(descendant)
		end
	end)
end
antiAntiLeftArm = Character

if antiAntiLeftArm then
	antiAntiLeftArm = Character:FindFirstChild("Left Arm")
end
AANOLA = antiAntiLeftArm
antiAntiGripAttach = AANOLA

if antiAntiGripAttach then
	antiAntiGripAttach = AANOLA:FindFirstChild("LeftGripAttachment")
end
AANOLeftGrip = antiAntiGripAttach
UsedToys = {}
AntiAntiNetConn = nil
CanGrabToy = function(obj)
	local humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

	if not humanoid or humanoid.Health <= 0 then
		return false
	end

	if SpawnedInToys and obj:IsDescendantOf(SpawnedInToys) then
		return false
	end

	local HoldPart = obj:FindFirstChild("HoldPart")

	if not HoldPart then
		return false
	end

	local RigidConstraint = HoldPart:FindFirstChild("RigidConstraint")

	if RigidConstraint and RigidConstraint.Attachment1 and (RigidConstraint.Attachment1 == AANOLeftGrip or RigidConstraint.Attachment1.Name == "LeftGripAttachment") then
		return false
	end

	return HoldPart:FindFirstChild("HoldItemRemoteFunction") and HoldPart:FindFirstChild("DropItemRemoteFunction")
end
MakeToyUnusable = function(obj)
	if UsedToys[obj] then
		return
	end

	if not obj or not obj.Parent then
		return
	end

	if not CanGrabToy(obj) then
		return
	end

	UsedToys[obj] = true

	local HoldPart = obj:FindFirstChild("HoldPart")

	if not HoldPart then
		return
	end

	local HoldItemRemoteFunction = HoldPart:FindFirstChild("HoldItemRemoteFunction")
	local DropItemRemoteFunction = HoldPart:FindFirstChild("DropItemRemoteFunction")

	if not HoldItemRemoteFunction or not DropItemRemoteFunction then
		return
	end

	pcall(function()
		HoldItemRemoteFunction:InvokeServer(obj, Character)
	end)
	pcall(function()
		DropItemRemoteFunction:InvokeServer(obj, CFrame.new(HoldPart.Position.X, workspace.FallenPartsDestroyHeight - 100, HoldPart.Position.Z), Vector3.zero)
	end)
end
RemoveGucciTarget = nil
RemoveGucciOn = false
RemoveGucciConn = {}
RemoveGucciTable = {}
RemoveGucciBusy = false
RemoveGucciQueue = {}
RemoveGucciDraining = false
UnRemoveGucci = function()
	for _, v in ipairs(RemoveGucciConn) do
		pcall(function()
			v:Disconnect()
		end)
	end

	RemoveGucciConn = {}
	RemoveGucciTable = {}
	RemoveGucciQueue = {}
	RemoveGucciBusy = false
	RemoveGucciDraining = false
end
RemoveGucciOwnOff = function()
	local item = gucciEnabled
	local item2 = tractorInvisEnabled

	if item then
		gucciEnabled = false
		gucciPending = false
		destroyGucci()
		gucciBlobModel = nil
	end

	if item2 then
		tractorInvisEnabled = false
		tractorInvisPending = false
		destroyTractorInvis()
		tractorInvisModel = nil
	end

	return item, item2
end
RemoveGucciOwnBack = function(enabled, enabled2)
	if enabled then
		gucciEnabled = true
		gucciPending = false
		gucciLastFailTime = 0
		ExistingBlobsIG()
		task.spawn(startGucci)
	end

	if enabled2 then
		tractorInvisEnabled = true
		tractorInvisPending = false
		invisLastFailTime = 0
		ExistingTractorsIG()
		task.spawn(startTractorInvis)
	end
end
RemoveGucciQueueSeat = function(obj)
	if not obj or not obj.Parent then
		return
	end

	for _, v in ipairs(RemoveGucciQueue) do
		if v == obj then
			return
		end
	end

	table.insert(RemoveGucciQueue, obj)
end
RemoveGucciDrainQueue = function()
	if RemoveGucciDraining then
		return
	end

	RemoveGucciDraining = true
	task.spawn(function()
		while RemoveGucciOn and not (#RemoveGucciQueue <= 0) do
			if RemoveGucciBusy or gucciPending or tractorInvisPending then
				task.wait()
			else
				local item = table.remove(RemoveGucciQueue, 1)

				if item and item.Parent then
					RemoveGucciFunc(item)
				end
			end

			task.wait()
		end

		RemoveGucciDraining = false
	end)
end
RemoveGucciSitSeat = function(part)
	if not part or not part.Parent then
		return false
	end

	if not Humanoid or not HumanoidRootPart then
		return false
	end

	Humanoid.Sit = false
	Humanoid.Jump = true
	task.wait(0.05)
	HumanoidRootPart.CFrame = part.CFrame + Vector3.new(0, 3, 0)
	HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
	task.wait(0.08)

	for i = 1, 25 do
		if not part.Parent then
			return false
		end

		part:Sit(Humanoid)
		task.wait(0.03)

		if Humanoid.SeatPart ~= part then
			continue
		end

		task.wait(0.2)

		return true
	end

	return false
end
RemoveGucciFinish = function(param)
	if HumanoidRootPart and HumanoidRootPart.Parent and param then
		HumanoidRootPart.CFrame = param
		HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
	end

	if Humanoid then
		Humanoid.Sit = false
		Humanoid.Jump = true
		task.wait(0.05)
		Humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
end
RemoveGucciFunc = function(obj)
	if not RemoveGucciOn or not obj or not obj.Parent then
		return
	end

	if RemoveGucciBusy or gucciPending or tractorInvisPending then
		RemoveGucciQueueSeat(obj)
		RemoveGucciDrainQueue()

		return
	end

	RemoveGucciBusy = true

	local savedCFrame = HumanoidRootPart and HumanoidRootPart.CFrame
	local item, item2 = RemoveGucciOwnOff()

	triggerGucciOnInvis()
	task.wait(0.08)
	RemoveGucciSitSeat(obj)
	RemoveGucciFinish(savedCFrame)
	RemoveGucciOwnBack(item, item2)

	while true do
		task.wait()

		if gucciPending then
			continue
		end

		if not tractorInvisPending then
			break
		end
	end

	RemoveGucciBusy = false
	RemoveGucciDrainQueue()
end
RemoveGucciRunSeats = function(enabled)
	if not RemoveGucciOn or not enabled or #enabled <= 0 then
		return
	end

	if RemoveGucciBusy or gucciPending or tractorInvisPending then
		for _, v in ipairs(enabled) do
			RemoveGucciQueueSeat(v)
		end

		RemoveGucciDrainQueue()

		return
	end

	RemoveGucciBusy = true

	local savedCFrame = HumanoidRootPart and HumanoidRootPart.CFrame
	local item, item2 = RemoveGucciOwnOff()

	triggerGucciOnInvis()
	task.wait(0.08)

	for _, v in ipairs(enabled) do
		if RemoveGucciOn and v and v.Parent then
			RemoveGucciSitSeat(v)
			task.wait(0.05)
		end
	end

	RemoveGucciFinish(savedCFrame)
	RemoveGucciOwnBack(item, item2)

	while true do
		task.wait()

		if gucciPending then
			continue
		end

		if not tractorInvisPending then
			break
		end
	end

	RemoveGucciBusy = false
	RemoveGucciDrainQueue()
end
TrackRemoveGucciSeat = function(inst, targetPlayer)
	if not inst or RemoveGucciTable[inst] then
		return
	end

	if not inst:IsA("VehicleSeat") and not inst:IsA("Seat") then
		return
	end

	RemoveGucciTable[inst] = true

	local flag7 = false

	table.insert(RemoveGucciConn, inst:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not RemoveGucciOn then
			return
		end

		local Occupant = inst.Occupant

		if Occupant and targetPlayer.Character and Occupant.Parent == targetPlayer.Character then
			flag7 = true

			return
		end

		if flag7 and not Occupant then
			flag7 = false
			RemoveGucciQueueSeat(inst)
			RemoveGucciDrainQueue()
		end
	end))
	table.insert(RemoveGucciConn, inst.AncestryChanged:Connect(function(child, parent)
		if not parent then
			RemoveGucciTable[inst] = nil
		end
	end))
end
TrackRemoveGucciTable = function(obj, param)
	if not obj or RemoveGucciTable[obj] then
		return
	end

	if obj.Name ~= "CreatureBlobman" and obj.Name ~= "TractorGreen" and obj.Name ~= "TractorGreen1" and obj.Name ~= "TractorRed" and obj.Name ~= "TractorOrange" then
		return
	end

	RemoveGucciTable[obj] = true

	for _, descendant in ipairs(obj:GetDescendants()) do
		if descendant:IsA("VehicleSeat") or descendant:IsA("Seat") then
			TrackRemoveGucciSeat(descendant, param)
		end
	end

	table.insert(RemoveGucciConn, obj.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("VehicleSeat") or descendant:IsA("Seat") then
			TrackRemoveGucciSeat(descendant, param)
		end
	end))
	table.insert(RemoveGucciConn, obj.AncestryChanged:Connect(function(child, parent)
		if not parent then
			RemoveGucciTable[obj] = nil
		end
	end))
end
TrackRemoveGucciTrain = function(param)
	local ObjectModel = WorkspaceService:WaitForChild("Map"):WaitForChild("AlwaysHereTweenedObjects"):WaitForChild("Train"):WaitForChild("Object"):WaitForChild("ObjectModel")

	for _, descendant in ipairs(ObjectModel:GetDescendants()) do
		if descendant:IsA("VehicleSeat") or descendant:IsA("Seat") then
			TrackRemoveGucciSeat(descendant, param)
		end
	end

	table.insert(RemoveGucciConn, ObjectModel.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("VehicleSeat") or descendant:IsA("Seat") then
			TrackRemoveGucciSeat(descendant, param)
		end
	end))
end
RemoveAllCurrent = function(enabled)
	if not RemoveGucciOn or not enabled then
		return
	end

	local antiAntiTargets = {}

	for _, child in ipairs(enabled:GetChildren()) do
		if child.Name == "CreatureBlobman" or child.Name == "TractorGreen" or child.Name == "TractorGreen1" or child.Name == "TractorRed" or child.Name == "TractorOrange" then
			for _, descendant in ipairs(child:GetDescendants()) do
				if descendant:IsA("VehicleSeat") or descendant:IsA("Seat") then
					table.insert(antiAntiTargets, descendant)
				end
			end
		end
	end

	if #antiAntiTargets > 0 then
		RemoveGucciRunSeats(antiAntiTargets)
	end
end
StartRemoveGucci = function()
	UnRemoveGucci()
	RemoveGucciQueue = {}

	if not RemoveGucciOn or not RemoveGucciTarget then
		return
	end

	local childObj = Players:FindFirstChild(RemoveGucciTarget)

	if not childObj then
		return
	end

	local childObj2 = WorkspaceService:FindFirstChild(childObj.Name .. "SpawnedInToys")

	if childObj2 then
		for _, child in ipairs(childObj2:GetChildren()) do
			task.spawn(TrackRemoveGucciTable, child, childObj)
		end

		task.spawn(RemoveAllCurrent, childObj2)
		table.insert(RemoveGucciConn, childObj2.ChildAdded:Connect(function(child)
			task.spawn(TrackRemoveGucciTable, child, childObj)
		end))
	end

	task.spawn(TrackRemoveGucciTrain, childObj)
end
PacketLagNotifyActive = false
ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("ExtendGrabLine").OnClientEvent:Connect(function(param, param2)
	if PacketLagNotifyActive then
		return
	end

	if typeof(param2) ~= "string" then
		return
	end

	local item = string.len(param2)

	if item <= 300 then
		return
	end

	PacketLagNotifyActive = true

	local isReady = typeof(param) == "Instance" and param or nil

	Rayfield:Notify({
		Title = "Packet Lag Detected",
		Content = (isReady and isReady.DisplayName or tostring(param)) .. " (" .. (isReady and isReady.Name or tostring(param)) .. ") is packet lagging\nstring length: " .. item .. "\npacket size: " .. math.round(item / 1048576 * 1000) / 1000 .. " mb",
		Duration = 6
	})
	task.delay(8, function()
		PacketLagNotifyActive = false
	end)
end)

local Offense = Window:CreateTab("Offense", "shield-off")

Offense:CreateSection("Remove Other's Gucci/Invis")

local removeGucciPlayerDropdown = Offense:CreateDropdown({
	Name = "Select Player",
	Options = GetNonAdminOptions(),
	CurrentOption = {},
	MultipleOptions = false,
	Callback = function(selectedOpts)
		RemoveGucciTarget = nil

		if selectedOpts and #selectedOpts > 0 then
			RemoveGucciTarget = ExtractUsername(selectedOpts[1])
		end

		if RemoveGucciOn then
			StartRemoveGucci()
		end
	end
})

Players.PlayerAdded:Connect(function()
	task.wait(0.5)
	removeGucciPlayerDropdown:Refresh(GetNonAdminOptions(), true)
end)
Players.PlayerRemoving:Connect(function(player)
	if RemoveGucciTarget == player.Name then
		RemoveGucciTarget = nil
		UnRemoveGucci()
	end

	task.wait()
	removeGucciPlayerDropdown:Refresh(GetNonAdminOptions(), true)
end)
Offense:CreateToggle({
	Name = "Auto Remove Player's Gucci/Invis",
	CurrentValue = false,
	Flag = "RemoveGucciThing",
	Callback = function(enabled)
		RemoveGucciOn = enabled

		if enabled then
			StartRemoveGucci()
		else
			UnRemoveGucci()
		end
	end
})
Offense:CreateSection("Remove Other Protections")
Offense:CreateToggle({
	Name = "Auto Remove Anti Input (Hold And Destroy Items)",
	CurrentValue = false,
	Flag = "AntiAntiNet",
	Callback = function(enabled)
		if enabled then
			local num3 = 0

			AntiAntiNetConn = RunService.Heartbeat:Connect(function(dt)
				num3 += dt

				if num3 < 0.1 then
					return
				end

				num3 = 0

				for _, descendant in ipairs(workspace:GetDescendants()) do
					if descendant:IsA("Model") and not UsedToys[descendant] and CanGrabToy(descendant) then
						task.spawn(MakeToyUnusable, descendant)
					end
				end
			end)
		else
			if AntiAntiNetConn then
				AntiAntiNetConn:Disconnect()
				AntiAntiNetConn = nil
			end

			UsedToys = {}
		end
	end
})
Offense:CreateToggle({
	Name = "Remove Anti Kick Aura",
	CurrentValue = false,
	Flag = "AntiAntiKick",
	Callback = function(enabled)
		AntiAntiKickOn = enabled

		if enabled then
			StartAllAAK()
		else
			StopAllAAK()
		end
	end
})
Offense:CreateButton({
	Name = "Uninvisible all (sync all)",
	Callback = function()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character then
				local targetHrp = player.Character:FindFirstChild("HumanoidRootPart")

				if targetHrp then
					targetHrp.CFrame = CFrame.new(1e99, 1e99, 1e99)
				end
			end
		end
	end
})
Offense:CreateSection("Auto Reset (Prevents Kicks!)")
AutoResetType = "Reset"
AutoResetOn = false
Offense:CreateDropdown({
	Name = "Auto Reset Type",
	Options = {
		"Reset",
		"Leave Game"
	},
	CurrentOption = { "Reset" },
	MultipleOptions = false,
	Flag = "AutoResetTypeT",
	Callback = function(selectedOpts)
		AutoResetType = selectedOpts[1]
	end
})
Offense:CreateToggle({
	Name = "Auto Reset On Kick Frame",
	CurrentValue = false,
	Flag = "AutoResetOnT",
	Callback = function(enabled)
		AutoResetOn = enabled
	end
})
ReplicatedStorage:WaitForChild("GameCorrectionEvents"):WaitForChild("GameCorrectionsNotify").OnClientEvent:Connect(function(param)
	if not AutoResetOn or param ~= "Flying" then
		return
	end

	if AutoResetType == "Reset" then
		if Humanoid then
			Humanoid.Health = 0
		end

		Rayfield:Notify({
			Title = "Kick Frame Detected!",
			Content = "RuHub has automatically reset you.",
			Duration = 5
		})
	elseif AutoResetType == "Leave Game" then
		game:Shutdown()
	end
end)

local tpModeOptions = {
	"Pink House",
	"Green House",
	"Haunted House",
	"Japanese House",
	"Blue House",
	"Unprotected Green House",
	"Barn",
	"Factory",
	"Slot Machine",
	"Train Tunnel",
	"Mines",
	"Cave 1",
	"Cave 2",
	"Poison Holes",
	"Snowy Mountain"
}
local handlers = {
	["Pink House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(-499.16, -6.95, -157.59)
	end,
	["Green House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(-551.63, -6.85, 80.18)
	end,
	["Haunted House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(280.44, -4.48, 464.98)
	end,
	["Japanese House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(550.02, 123.84, -93.15)
	end,
	["Blue House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(503.99, 83.44, -354.63)
	end,
	["Unprotected Green House"] = function()
		HumanoidRootPart.CFrame = CFrame.new(-285.52, 81.35, 315.27)
	end,
	Barn = function()
		HumanoidRootPart.CFrame = CFrame.new(-197.77, 59.91, -286.08)
	end,
	Factory = function()
		HumanoidRootPart.CFrame = CFrame.new(175.48, 346.19, 354.3)
	end,
	["Train Tunnel"] = function()
		HumanoidRootPart.CFrame = CFrame.new(538.54, 76.6, 79.07)
	end,
	Mines = function()
		HumanoidRootPart.CFrame = CFrame.new(-253.56, -7.35, 528.9)
	end,
	["Cave 1"] = function()
		HumanoidRootPart.CFrame = CFrame.new(-60.44, -1.38, -319.56)
	end,
	["Cave 2"] = function()
		HumanoidRootPart.CFrame = CFrame.new(79.06, -7.35, 700.76)
	end,
	["Slot Machine"] = function()
		HumanoidRootPart.CFrame = CFrame.new(172.89, -7.35, 511.13)
	end,
	["Poison Holes"] = function()
		HumanoidRootPart.CFrame = CFrame.new(123.82, -7.35, 325.53)
	end,
	["Snowy Mountain"] = function()
		HumanoidRootPart.CFrame = CFrame.new(-433.77, 230.65, 522.93)
	end
}
local str2 = "Teleport Behind"
local state5
local num2 = 0

do
	TPOnce = function(targetPlayer)
		local localChar = targetPlayer and targetPlayer.Character

		if Character and localChar and localChar:FindFirstChild("HumanoidRootPart") then
			if Character:FindFirstChild("HumanoidRootPart") then
				Character.HumanoidRootPart.CFrame = localChar.HumanoidRootPart.CFrame
			end
		end
	end
	StopDiddling = function()
		local humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

		if humanoid then
			for _, v in pairs(humanoid:GetPlayingAnimationTracks()) do
				pcall(function()
					v:Stop()
				end)
			end
		end

		state5 = nil
	end
	LoopTP = function(targetPlayer)
		local localChar = targetPlayer and targetPlayer.Character

		if Character and localChar and localChar:FindFirstChild("HumanoidRootPart") then
			if Character:FindFirstChild("HumanoidRootPart") then
				local targetHrp = localChar.HumanoidRootPart

				if str2 == "Teleport Behind" then
					StopDiddling()
					Character.HumanoidRootPart.CFrame = CFrame.new(targetHrp.Position + targetHrp.CFrame.LookVector * -3, targetHrp.Position)
				elseif str2 == "Orbit" then
					StopDiddling()
					num2 = (num2 or 0) + 0.1
					Character.HumanoidRootPart.CFrame = CFrame.new(targetHrp.Position + Vector3.new(math.cos(num2) * 5, 0, math.sin(num2) * 5), targetHrp.Position)
				elseif str2 == "Rape" then
					Character.HumanoidRootPart.CFrame = CFrame.new((targetHrp.CFrame * CFrame.new(0, 0, 1.1)).Position, targetHrp.Position)

					local humanoid = Character:FindFirstChildOfClass("Humanoid")

					if humanoid and not state5 then
						local Animation = Instance.new("Animation")

						Animation.AnimationId = "rbxassetid://148840371"
						state5 = humanoid:LoadAnimation(Animation)
						state5:Play()
						state5.TimePosition = 0.1
						state5:AdjustSpeed(3)
					end
				end
			end
		end
	end
	LocalPlayer.CharacterAdded:Connect(function()
		state5 = nil
		Humanoid.Died:Connect(function()
			StopDiddling()
		end)
	end)
end

local Teleports = Window:CreateTab("Teleports", "rocket")

Teleports:CreateSection("Locations")

local state6 = tpModeOptions[1]

do
	Teleports:CreateDropdown({
		Name = "Select Location",
		Options = tpModeOptions,
		CurrentOption = { state6 },
		MultipleOptions = false,
		Flag = "HouseDropdown",
		Callback = function(selectedOpts)
			state6 = selectedOpts[1]
		end
	})
	Teleports:CreateButton({
		Name = "Teleport To Location",
		Callback = function()
			if handlers[state6] then
				handlers[state6]()
			end
		end
	})
end

Teleports:CreateSection("Players")

do
	local dropdown = Teleports:CreateDropdown({
		Name = "Select Player",
		Options = GetNonAdminOptions(),
		CurrentOption = {},
		MultipleOptions = false,
		Callback = function(selectedOpts)
			TPPlayer = ExtractUsername(selectedOpts[1])
		end
	})

	Players.PlayerAdded:Connect(function()
		dropdown:Refresh(GetNonAdminOptions(), true)
	end)
	Players.PlayerRemoving:Connect(function()
		dropdown:Refresh(GetNonAdminOptions(), true)
	end)
end

Teleports:CreateButton({
	Name = "Teleport to Player",
	Callback = function()
		local tPPlayerRef = TPPlayer and Players:FindFirstChild(TPPlayer)

		if tPPlayerRef then
			TPOnce(tPPlayerRef)
		end
	end
})
Teleports:CreateDropdown({
	Name = "Loop Teleport Type",
	Options = {
		"Teleport Behind",
		"Orbit",
		"Rape"
	},
	CurrentOption = { "Teleport Behind" },
	MultipleOptions = false,
	Callback = function(selectedOpts)
		str2 = selectedOpts[1]
	end
})
Teleports:CreateToggle({
	Name = "Loop teleport to player",
	CurrentValue = false,
	Callback = function(enabled)
		if LoopTPConn then
			LoopTPConn:Disconnect()
			LoopTPConn = nil
		end

		if not enabled then
			StopDiddling()
			num2 = 0

			return
		end

		LoopTPConn = RunService.Heartbeat:Connect(function()
			local tPPlayerRef = TPPlayer and Players:FindFirstChild(TPPlayer)

			if tPPlayerRef then
				LoopTP(tPPlayerRef)
			end
		end)
	end
})
selectedBuildItem = "Pallet"
autoBuildEnabled = false
GetOwnedPlotFolder = function()
	local Plots = workspace:FindFirstChild("Plots")

	if not Plots then
		return nil
	end

	for _, child in ipairs(Plots:GetChildren()) do
		local PlotSign = child:FindFirstChild("PlotSign")

		if PlotSign then
			local ThisPlotsOwners = PlotSign:FindFirstChild("ThisPlotsOwners")

			if not ThisPlotsOwners then
				continue
			end

			for _, subChild in ipairs(ThisPlotsOwners:GetChildren()) do
				if subChild.Name ~= "Value" or tostring(subChild.Value) ~= LocalPlayer.Name then
					continue
				end

				local PlotItems = workspace:FindFirstChild("PlotItems")

				if PlotItems then
					local ChildName = PlotItems:FindFirstChild(child.Name)

					if ChildName then
						return ChildName
					end
				end
			end
		end
	end

	return nil
end
IsInOwnedPlot = function()
	local InPlot = LocalPlayer:FindFirstChild("InPlot")

	if InPlot and not InPlot.Value then
		return false
	end

	if GetPlayerInPlot and not GetPlayerInPlot() then
		return false
	end

	return GetOwnedPlotFolder() ~= nil
end
HardDropWingModel = function(obj)
	if not obj or not obj.Parent then
		return
	end

	for _, descendant in ipairs(obj:GetDescendants()) do
		pcall(function()
			if descendant:IsA("BodyPosition") or descendant:IsA("BodyGyro") or descendant:IsA("BodyVelocity") or descendant:IsA("AlignPosition") or descendant:IsA("AlignOrientation") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
				descendant.Anchored = false
				descendant.Massless = false
				descendant.AssemblyLinearVelocity = Vector3.new(0, -120, 0)
				descendant.AssemblyAngularVelocity = Vector3.new()
			end
		end)
	end
end
DestroyWings = function()
	local wingStateGVRef = WingStateGV

	if not wingStateGVRef then
		return
	end

	wingStateGVRef.Running = false

	local Connections = wingStateGVRef.Connections or {}

	for _, Connection in ipairs(Connections) do
		pcall(function()
			Connection:Disconnect()
		end)
	end

	local Anchors = wingStateGVRef.Anchors or {}

	for _, Anchor in ipairs(Anchors) do
		pcall(function()
			if Anchor and Anchor.Parent then
				Anchor:Destroy()
			end
		end)
	end

	local Owned = wingStateGVRef.Owned or {}

	for k in pairs(Owned) do
		pcall(function()
			if k and k.Parent then
				ReplicatedStorage.MenuToys.DestroyToy:FireServer(k)
			end
		end)
		pcall(function()
			HardDropWingModel(k)
		end)
	end

	WingStateGV = nil
end
BuildPalletWings = function(param, param2)
	local wingStateGVRef = WingStateGV

	if wingStateGVRef then
		wingStateGVRef.Running = false

		local Connections = wingStateGVRef.Connections or {}

		for _, Connection in ipairs(Connections) do
			pcall(function()
				Connection:Disconnect()
			end)
		end

		local Anchors = wingStateGVRef.Anchors or {}

		for _, Anchor in ipairs(Anchors) do
			pcall(function()
				if Anchor and Anchor.Parent then
					Anchor:Destroy()
				end
			end)
		end

		local Owned = wingStateGVRef.Owned or {}

		for k in pairs(Owned) do
			if not wingStateGVRef.PlotOwned or not wingStateGVRef.PlotOwned[k] then
				pcall(function()
					HardDropWingModel(k)
				end)
				pcall(function()
					if k and k.Parent then
						ReplicatedStorage.MenuToys.DestroyToy:FireServer(k)
					end
				end)
			end
		end
	end

	local wingPresetConfigs = {
		Connections = {},
		Anchors = {},
		Owned = {},
		PlotOwned = {},
		Running = true,
		PlotMode = param
	}

	WingStateGV = wingPresetConfigs
	R = function(param3)
		table.insert(wingPresetConfigs.Connections, param3)

		return param3
	end
	newAnchor = function(param3)
		local Part = Instance.new("Part")

		Part.Name = param3 or "WA"
		Part.Anchored = true
		Part.CanCollide = false
		Part.CanTouch = false
		Part.CanQuery = false
		Part.Transparency = 1
		Part.Size = Vector3.new(1, 1, 1)
		Part.Parent = workspace
		table.insert(wingPresetConfigs.Anchors, Part)

		return Part
	end
	flag = function(obj)
		if not obj or not obj.Parent then
			return
		end

		obj.CanCollide = false
		obj.CanTouch = false
		obj.CanQuery = false
	end
	physics = function(charModel)
		local BodyPosition = charModel:FindFirstChildOfClass("BodyPosition") or Instance.new("BodyPosition")
		local BodyGyro = charModel:FindFirstChildOfClass("BodyGyro") or Instance.new("BodyGyro")

		BodyPosition.P = 15000
		BodyPosition.D = 200
		BodyPosition.MaxForce = Vector3.new(1, 1, 1) * 1e10
		BodyGyro.P = 15000
		BodyGyro.D = 200
		BodyGyro.MaxTorque = Vector3.new(1, 1, 1) * 1e10
		BodyPosition.Parent = charModel
		BodyGyro.Parent = charModel
		BodyPosition.Position = charModel.Position
		BodyGyro.CFrame = charModel.CFrame

		return BodyGyro, BodyPosition
	end

	local isReady = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 10)

	if not isReady then
		return
	end

	refreshSpawnedInToys = function()
		if isReady and isReady.Parent then
			return isReady
		end

		isReady = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 10)

		return isReady
	end

	local wingPoolEntries = {}

	for i = 1, 2 do
		local wingActiveConns = {}

		for i2 = 1, 5 do
			wingActiveConns[i2] = {
				Part = newAnchor(("W%dS%d"):format(i, i2))
			}
		end

		wingPoolEntries[i] = {
			Handle = newAnchor(("W%dH"):format(i)),
			Segments = wingActiveConns,
			Sync = {},
			Reserved = nil
		}
	end

	local wingSlots = {}
	local list = {}
	local list2 = {}
	local list3 = {}
	local num3 = 0
	local list4 = {}
	local num4 = 0
	local list5 = {}
	local list6 = {}
	local num5 = 0
	local state8
	local state9
	local state10
	local state11

	if param and param2 then
		for _, child in ipairs(param2:GetChildren()) do
			if child:IsA("Model") then
				list5[child] = true
			end
		end
	end

	for _, child in ipairs(isReady:GetChildren()) do
		if child:IsA("Model") then
			list3[child] = true
		end
	end

	purgeSpawnTickets = function()
		local startTime = tick()

		for k, v in pairs(list6) do
			if v <= startTime then
				list6[k] = nil
			end
		end
	end
	addSpawnTicket = function()
		purgeSpawnTickets()
		num5 += 1
		list6[num5] = tick() + 0.75

		return num5
	end
	removeSpawnTicket = function(enabled)
		if enabled then
			list6[enabled] = nil
		end
	end
	consumeSpawnTicket = function()
		purgeSpawnTickets()

		local item2
		local item3

		for k, v in pairs(list6) do
			if not item3 or v < item3 then
				item2 = k
				item3 = v
			end
		end

		if item2 then
			list6[item2] = nil

			return true
		end

		return false
	end
	plotStillValid = function()
		local InPlot = LocalPlayer:FindFirstChild("InPlot")

		if InPlot and InPlot.Value ~= true then
			return false
		end

		if GetPlayerInPlot and not GetPlayerInPlot() then
			return false
		end

		return GetOwnedPlotFolder() ~= nil
	end
	currentSource = function()
		if plotStillValid() then
			local ownedPlot = GetOwnedPlotFolder()

			if ownedPlot then
				if ownedPlot ~= param2 then
					param2 = ownedPlot
					list5 = {}

					for _, child in ipairs(param2:GetChildren()) do
						if child:IsA("Model") and not list2[child] then
							list5[child] = true
						end
					end
				end

				param = true
				wingPresetConfigs.PlotMode = true

				return param2, list5
			end
		end

		param = false
		wingPresetConfigs.PlotMode = false

		return refreshSpawnedInToys(), list3
	end
	deadSlot = function()
		for i = 1, num3 do
			if wingSlots[i] and wingSlots[i].dead then
				return i
			end
		end
	end
	killSlot = function(param3)
		local item2 = wingSlots[param3]

		if not item2 or item2.dead then
			return
		end

		if item2.model then
			list[item2.model] = nil
			list2[item2.model] = nil
			wingPresetConfigs.Owned[item2.model] = nil
			wingPresetConfigs.PlotOwned[item2.model] = nil
		end

		item2.dead = true
		item2.model = nil
		item2.soundPart = nil
		item2.bg = nil
		item2.bp = nil
		item2.toyData = nil

		if item2.isReserved then
			wingPoolEntries[item2.wingIndex].Reserved = nil
		else
			wingPoolEntries[item2.wingIndex].Sync[item2.syncIndex] = nil
		end
	end
	grabDetected = function(obj, param3)
		if param then
			return
		end

		if list4[obj] then
			return
		end

		list4[obj] = true
		killSlot(param3)
		task.spawn(function()
			if obj and obj.Parent then
				pcall(function()
					ReplicatedStorage.MenuToys.DestroyToy:FireServer(obj)
				end)
			end

			list4[obj] = nil
		end)
	end
	claim = function(obj, param3)
		local _, item2 = currentSource()

		if item2[obj] or list2[obj] or not obj or not obj.Parent then
			return false
		end

		local SoundPart = obj:FindFirstChild("SoundPart") or obj:FindFirstChild("SoundPart", true)

		if not SoundPart or not SoundPart:IsA("BasePart") then
			return false
		end

		list2[obj] = true
		wingPresetConfigs.Owned[obj] = true

		if param then
			wingPresetConfigs.PlotOwned[obj] = true
		end

		list[obj] = param3
		flag(SoundPart)

		for i = 1, 10 do
			ReplicatedStorage.GrabEvents.SetNetworkOwner:FireServer(SoundPart, SoundPart.CFrame)
		end

		local item3, item4 = physics(SoundPart)

		flag(SoundPart)

		local item5 = wingSlots[param3]

		item5.model = obj
		item5.soundPart = SoundPart
		item5.bg = item3
		item5.bp = item4
		item5.dead = false
		item5.fromPlot = param
		item5.toyData = {
			BG = item3,
			BP = item4,
			Pallet = SoundPart
		}

		if item5.isReserved then
			wingPoolEntries[item5.wingIndex].Reserved = item5.toyData
		else
			wingPoolEntries[item5.wingIndex].Sync[item5.syncIndex] = item5.toyData
		end

		if not param then
			watchPO = function(param4)
				param4.ChildAdded:Connect(function(child)
					if not wingPresetConfigs.Running then
						return
					end

					if child.Name == "PartOwner" and child.Value ~= LocalPlayer.Name then
						grabDetected(obj, param3)
					end
				end)
			end
			watchPO(SoundPart)

			for _, descendant in ipairs(obj:GetDescendants()) do
				if descendant:IsA("BasePart") and descendant ~= SoundPart then
					watchPO(descendant)
				end
			end
		end

		return true
	end
	buildSlot = function(param3, param4)
		local isReady2 = param3 <= 6 and 1 or 2
		local item2 = wingPoolEntries[isReady2]
		local isReady3 = item2.Reserved == nil
		local isReady4 = not isReady3 and #item2.Sync + 1 or nil

		if not isReady3 then
			item2.Sync[isReady4] = nil
		end

		wingSlots[param3] = {
			wingIndex = isReady2,
			isReserved = isReady3,
			syncIndex = isReady4,
			model = nil,
			soundPart = nil,
			bg = nil,
			bp = nil,
			toyData = nil,
			dead = true
		}

		return claim(param4, param3)
	end
	attachModelToSlot = function(param3)
		local item2 = deadSlot()

		if item2 then
			return claim(param3, item2)
		end

		if not (num3 < 12) then
			return false
		end

		num3 += 1

		return buildSlot(num3, param3)
	end
	claimAddedModel = function(obj)
		task.spawn(function()
			for i = 1, 25 do
				if not wingPresetConfigs.Running or not obj or not obj.Parent then
					return
				end

				if attachModelToSlot(obj) then
					return
				end

				task.wait(0.02)
			end
		end)
	end
	scanUnclaimed = function()
		local item2, item3 = currentSource()

		if not param or not item2 then
			return nil
		end

		for _, child in ipairs(item2:GetChildren()) do
			if child:IsA("Model") and child.Name == "PalletLightBrown" and not item3[child] and not list2[child] then
				return child
			end
		end
	end
	reconnectSourceListeners = function()
		local item2 = currentSource()

		if item2 == state8 and param == state9 then
			return
		end

		if state10 then
			state10:Disconnect()
			state10 = nil
		end

		if state11 then
			state11:Disconnect()
			state11 = nil
		end

		state8 = item2
		state9 = param

		if not item2 then
			return
		end

		state10 = R(item2.ChildAdded:Connect(function(child)
			if not wingPresetConfigs.Running or not child:IsA("Model") or child.Name ~= "PalletLightBrown" or list2[child] then
				return
			end

			local _, item3 = currentSource()

			if item3 and item3[child] then
				return
			end

			if not param and not consumeSpawnTicket() then
				list3[child] = true

				return
			end

			claimAddedModel(child)
		end))
		state11 = R(item2.ChildRemoved:Connect(function(child)
			if not wingPresetConfigs.Running then
				return
			end

			list4[child] = nil

			local item3 = list[child]

			if item3 then
				killSlot(item3)

				local item4 = scanUnclaimed()

				if item4 then
					claim(item4, item3)
				end
			end
		end))
	end
	doSpawn = function()
		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local isReady2 = targetHrp and CFrame.new(targetHrp.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173) or CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173)
		local item2

		if not param then
			item2 = addSpawnTicket()
		end

		if not pcall(function()
			ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("PalletLightBrown", isReady2, Vector3.new(0, 59.667, 0))
		end) then
			removeSpawnTicket(item2)
		end
	end
	R(RunService.Heartbeat:Connect(function(dt)
		if not wingPresetConfigs.Running then
			return
		end

		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		reconnectSourceListeners()

		for i = 1, num3 do
			local item3 = wingSlots[i]

			if item3 and not item3.dead then
				if item3.model and item3.model.Parent and (not item3.soundPart or item3.soundPart.Parent) then
					if not item3.fromPlot and item3.soundPart and item3.soundPart.Parent then
						local PartOwner = item3.soundPart:FindFirstChild("PartOwner")

						if PartOwner and PartOwner.Value ~= LocalPlayer.Name then
							grabDetected(item3.model, i)
						end
					end
				else
					killSlot(i)
				end
			end
		end

		local item2 = scanUnclaimed()

		if item2 then
			local item3 = deadSlot()

			if item3 then
				claim(item2, item3)
			elseif num3 < 12 then
				num3 += 1
				buildSlot(num3, item2)
			end
		end

		if (num3 < 12 or deadSlot()) and targetHrp then
			num4 -= dt

			if num4 <= 0 then
				doSpawn()
				num4 = param and 0.05 or 0.01
			end
		end
	end))
	reconnectSourceListeners()
	R(LocalPlayer.CharacterAdded:Connect(function()
		refreshSpawnedInToys()

		if isReady then
			for _, child in ipairs(isReady:GetChildren()) do
				if child:IsA("Model") and not list2[child] then
					list3[child] = true
				end
			end
		end
	end))
	updateSlot = function(part, param3, param4, param5)
		part.CFrame = part.CFrame:Lerp(param4, param5)

		if param3 and param3.Pallet and param3.Pallet.Parent then
			flag(param3.Pallet)
			param3.BP.Position = part.Position
			param3.BG.CFrame = part.CFrame
		end
	end

	local num6 = 0
	local item

	item = R(RunService.RenderStepped:Connect(function(dt)
		if not wingPresetConfigs.Running then
			item:Disconnect()

			return
		end

		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local Torso = LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("Torso") or LocalPlayer.Character:FindFirstChild("UpperTorso"))

		if not targetHrp or not Torso then
			return
		end

		local Velocity = targetHrp.Velocity
		local Magnitude = Velocity.Magnitude
		local clampedVal = math.clamp(Magnitude / 36, 0, 1)
		local offsetVec = Magnitude > 0.001 and Torso.CFrame:VectorToObjectSpace(Velocity.Unit) or Vector3.new()
		local X = offsetVec.X
		local item2 = -offsetVec.Z

		num6 = (num6 + dt * (0.82 + Magnitude / 65)) % 1

		local item3, item4, item5, item6, item7

		if num6 < 0.42 then
			local val2 = 0.5 - 0.5 * math.cos(math.pi * (num6 / 0.42))

			item3 = 1 - 2 * val2
			item4 = 1 - 0.35 * val2
			item5 = 0.12 - 0.24 * val2
			item6 = -0.08 + 0.18 * val2
			item7 = -0.04 + 0.1 * val2
		else
			local val2 = 0.5 - 0.5 * math.cos(math.pi * ((num6 - 0.42) / 0.58))

			item3 = -1 + 2 * val2
			item4 = 0.65 + 0.35 * val2
			item5 = -0.12 + 0.24 * val2
			item6 = 0.1 - 0.18 * val2
			item7 = 0.06 - 0.1 * val2
		end

		local item8 = math.max(0, item3)
		local item9 = math.max(0, -item3)
		local val = num6 * math.pi * 2
		local clampedVal2 = math.clamp(dt * 7.5, 0.09, 0.22)

		for i, v in ipairs(wingPoolEntries) do
			local isReady2 = i == 1 and -1 or 1
			local val2 = Torso.CFrame * CFrame.new(isReady2 * 7.15, 0.18 + 0.2 * item5 + 0.03 * clampedVal, 5.6 + 0.18 * item6 - 0.05 * item9) * CFrame.Angles(math.rad(-3 - 3 * item9 + 3 * item8 + 1.5 * item2), math.rad(isReady2 * (-10 - 4 * item6 + 2.5 * X)), isReady2 * math.rad(3 + (21 + 6 * clampedVal) * item3)) * CFrame.Angles(math.rad(-1.6 - 1.3 * item9 + 2 * item8), math.rad(isReady2 * (-7 - 2 * (1 - item4) + 1.2 * X)), isReady2 * math.rad(0.7 + 1.3 * item7))

			updateSlot(v.Handle, v.Reserved, val2 * CFrame.new(isReady2 * 6, 0.015 + 0.045 * item8, -0.18 - 0.08 * item6), clampedVal2)

			local val3 = val2 * CFrame.new(isReady2 * 12, 0, -0.18)

			for i2, segment in ipairs(v.Segments) do
				local val4 = i2 / 5
				local offset = math.sin(val - 0.22 * i2)
				local offset2 = math.sin(val * 0.75 - 0.18 * i2)
				local val5 = val3 * CFrame.Angles(math.rad(-0.8 - 1.1 * val4 - 0.9 * item9 * val4 + 1.1 * item8 * val4 + 1.1 * item7 * val4 + 0.18 * offset * val4), math.rad(isReady2 * (-2.8 - 2.2 * val4 - 1.8 * item6 * val4 + 0.75 * X * (1 - val4) + 0.15 * offset2 * val4)), isReady2 * math.rad(0.45 + 0.85 * val4 + 1.2 * (1 - item4) * val4 * val4 - 0.8 * item9 * (1 - val4) + 0.22 * offset * val4))

				updateSlot(segment.Part, v.Sync[i2], val5 * CFrame.new(isReady2 * 6, -0.12 * val4 + 0.035 * item8 * val4, -0.28 - 0.222 * i2 - 0.08 * item6 * val4), clampedVal2)
				val3 = val5 * CFrame.new(isReady2 * 12, -0.03 * i2 + 0.025 * item8 * val4, -0.582 - 0.08 * item6 * val4)
			end
		end
	end))
end
BuildTetracubeWings = function(param, param2)
	local wingStateGVRef = WingStateGV

	if wingStateGVRef then
		wingStateGVRef.Running = false

		local Connections = wingStateGVRef.Connections or {}

		for _, Connection in ipairs(Connections) do
			pcall(function()
				Connection:Disconnect()
			end)
		end

		local Anchors = wingStateGVRef.Anchors or {}

		for _, Anchor in ipairs(Anchors) do
			pcall(function()
				if Anchor and Anchor.Parent then
					Anchor:Destroy()
				end
			end)
		end

		local Owned = wingStateGVRef.Owned or {}

		for k in pairs(Owned) do
			if not wingStateGVRef.PlotOwned or not wingStateGVRef.PlotOwned[k] then
				pcall(function()
					HardDropWingModel(k)
				end)
				pcall(function()
					if k and k.Parent then
						ReplicatedStorage.MenuToys.DestroyToy:FireServer(k)
					end
				end)
			end
		end
	end

	local wing2PresetConfigs = {
		Connections = {},
		Anchors = {},
		Owned = {},
		PlotOwned = {},
		Running = true,
		PlotMode = param
	}

	WingStateGV = wing2PresetConfigs
	R = function(param3)
		table.insert(wing2PresetConfigs.Connections, param3)

		return param3
	end

	local wing2TargetPlayers = {
		CFrame.new(-4.1250085830688477, 0, 1),
		CFrame.new(4.1250085830688477, 0, 1)
	}

	flagPart = function(inst)
		if not inst or not inst.Parent or not inst:IsA("BasePart") then
			return
		end

		inst.CanCollide = false
		inst.CanTouch = false
		inst.CanQuery = false
		inst.Massless = true
	end
	hardClaimPart = function(part)
		flagPart(part)

		for i = 1, 10 do
			pcall(function()
				ReplicatedStorage.GrabEvents.SetNetworkOwner:FireServer(part, part.CFrame)
			end)
		end

		flagPart(part)
	end
	newAnchor = function()
		local Part = Instance.new("Part")

		Part.Anchored = true
		Part.CanCollide = false
		Part.CanTouch = false
		Part.CanQuery = false
		Part.Transparency = 1
		Part.Size = Vector3.new(4, 1, 4)
		Part.Parent = workspace
		table.insert(wing2PresetConfigs.Anchors, Part)

		return Part
	end
	physics = function(charModel)
		local BodyPosition = charModel:FindFirstChildOfClass("BodyPosition") or Instance.new("BodyPosition")
		local BodyGyro = charModel:FindFirstChildOfClass("BodyGyro") or Instance.new("BodyGyro")

		BodyPosition.P = 15000
		BodyPosition.D = 200
		BodyPosition.MaxForce = Vector3.new(1, 1, 1) * 1e10
		BodyGyro.P = 15000
		BodyGyro.D = 200
		BodyGyro.MaxTorque = Vector3.new(1, 1, 1) * 1e10
		BodyPosition.Parent = charModel
		BodyGyro.Parent = charModel
		BodyPosition.Position = charModel.Position
		BodyGyro.CFrame = charModel.CFrame

		return BodyGyro, BodyPosition
	end

	local wing2PoolEntries = {}

	for i = 1, 2 do
		local wing2ActiveConns = {}

		for i2 = 1, 5 do
			wing2ActiveConns[#wing2ActiveConns + 1] = {
				Part = newAnchor()
			}
		end

		wing2PoolEntries[#wing2PoolEntries + 1] = {
			Handle = newAnchor(),
			Segments = wing2ActiveConns,
			Sync = {},
			Reserved = nil
		}
	end

	local isReady = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 10)

	if not isReady then
		return
	end

	refreshSpawnedInToys = function()
		if isReady and isReady.Parent then
			return isReady
		end

		isReady = workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 10)

		return isReady
	end

	local wing2Slots = {}
	local list = {}
	local list2 = {}
	local list3 = {}
	local num3 = 0
	local list4 = {}
	local num4 = 0
	local list5 = {}
	local list6 = {}
	local num5 = 0
	local state8
	local state9
	local state10
	local state11

	if param and param2 then
		for _, child in ipairs(param2:GetChildren()) do
			if child:IsA("Model") then
				list5[child] = true
			end
		end
	end

	for _, child in ipairs(isReady:GetChildren()) do
		if child:IsA("Model") then
			list3[child] = true
		end
	end

	purgeSpawnTickets = function()
		local startTime = tick()

		for k, v in pairs(list6) do
			if v <= startTime then
				list6[k] = nil
			end
		end
	end
	addSpawnTicket = function()
		purgeSpawnTickets()
		num5 += 1
		list6[num5] = tick() + 0.75

		return num5
	end
	removeSpawnTicket = function(enabled)
		if enabled then
			list6[enabled] = nil
		end
	end
	consumeSpawnTicket = function()
		purgeSpawnTickets()

		local item2
		local item3

		for k, v in pairs(list6) do
			if not item3 or v < item3 then
				item2 = k
				item3 = v
			end
		end

		if item2 then
			list6[item2] = nil

			return true
		end

		return false
	end
	plotStillValid = function()
		local InPlot = LocalPlayer:FindFirstChild("InPlot")

		if InPlot and not InPlot.Value then
			return false
		end

		if GetPlayerInPlot and not GetPlayerInPlot() then
			return false
		end

		return GetOwnedPlotFolder() ~= nil
	end
	currentSource = function()
		local ownedPlot = GetOwnedPlotFolder()

		if not plotStillValid() or not ownedPlot then
			param = false
			wing2PresetConfigs.PlotMode = false

			return refreshSpawnedInToys(), list3
		end

		if ownedPlot ~= param2 then
			param2 = ownedPlot
			list5 = {}

			for _, child in ipairs(param2:GetChildren()) do
				if child:IsA("Model") and not list2[child] then
					list5[child] = true
				end
			end
		end

		param = true
		wing2PresetConfigs.PlotMode = true

		return ownedPlot, list5
	end
	deadSlot = function()
		for i = 1, num3 do
			if wing2Slots[i] and wing2Slots[i].dead then
				return i
			end
		end
	end
	killSlot = function(param3)
		local item2 = wing2Slots[param3]

		if not item2 or item2.dead then
			return
		end

		if item2.model then
			list[item2.model] = nil
			list2[item2.model] = nil
			wing2PresetConfigs.Owned[item2.model] = nil
			wing2PresetConfigs.PlotOwned[item2.model] = nil
		end

		item2.dead = true
		item2.model = nil
		item2.soundPart = nil
		item2.bg = nil
		item2.bp = nil
		item2.toyData = nil
		item2.parts = nil

		if item2.isReserved then
			wing2PoolEntries[item2.wingIndex].Reserved = nil
		else
			wing2PoolEntries[item2.wingIndex].Sync[item2.syncIndex] = nil
		end
	end
	grabDetected = function(obj, param3)
		if param then
			return
		end

		if not obj or list4[obj] then
			return
		end

		list4[obj] = true
		killSlot(param3)
		task.spawn(function()
			if obj and obj.Parent then
				pcall(function()
					ReplicatedStorage.MenuToys.DestroyToy:FireServer(obj)
				end)
			end

			list4[obj] = nil
		end)
	end
	isGrabbedByOther = function(obj)
		if not obj or not obj.Parent then
			return false
		end

		local PartOwner = obj:FindFirstChild("PartOwner")

		return PartOwner and PartOwner.Value ~= LocalPlayer.Name
	end
	claimTetracube = function(obj, param3)
		local _, item2 = currentSource()

		if item2[obj] or list2[obj] or not obj or not obj.Parent then
			return false
		end

		local SoundPart = obj:FindFirstChild("SoundPart") or obj:FindFirstChild("SoundPart", true)

		if not SoundPart or not SoundPart:IsA("BasePart") then
			return false
		end

		list2[obj] = true
		wing2PresetConfigs.Owned[obj] = true

		if param then
			wing2PresetConfigs.PlotOwned[obj] = true
		end

		list[obj] = param3

		local parts = {}

		registerPart = function(inst)
			if not inst or not inst:IsA("BasePart") then
				return
			end

			flagPart(inst)
			table.insert(parts, inst)

			if not param then
				R(inst.ChildAdded:Connect(function(child)
					if not wing2PresetConfigs.Running then
						return
					end

					if child.Name == "PartOwner" and child.Value ~= LocalPlayer.Name then
						grabDetected(obj, param3)
					end
				end))
			end

			hardClaimPart(inst)
		end

		for _, descendant in ipairs(obj:GetDescendants()) do
			if descendant:IsA("BasePart") then
				registerPart(descendant)
			end
		end

		R(obj.DescendantAdded:Connect(function(descendant)
			if not wing2PresetConfigs.Running then
				return
			end

			if descendant:IsA("BasePart") then
				registerPart(descendant)
			end
		end))

		local item3, item4 = physics(SoundPart)

		flagPart(SoundPart)

		local item5 = wing2Slots[param3]

		item5.model = obj
		item5.soundPart = SoundPart
		item5.bg = item3
		item5.bp = item4
		item5.dead = false
		item5.parts = parts
		item5.fromPlot = param
		item5.toyData = {
			BG = item3,
			BP = item4,
			Pallet = SoundPart
		}

		if item5.isReserved then
			wing2PoolEntries[item5.wingIndex].Reserved = item5.toyData
		else
			wing2PoolEntries[item5.wingIndex].Sync[item5.syncIndex] = item5.toyData
		end

		return true
	end
	buildSlot = function(param3, param4)
		local isReady2 = param3 <= 6 and 1 or 2
		local item2 = wing2PoolEntries[isReady2]
		local isReady3 = item2.Reserved == nil

		wing2Slots[param3] = {
			wingIndex = isReady2,
			isReserved = isReady3,
			syncIndex = not isReady3 and #item2.Sync + 1 or nil,
			model = nil,
			soundPart = nil,
			bg = nil,
			bp = nil,
			toyData = nil,
			parts = nil,
			dead = true
		}

		return claimTetracube(param4, param3)
	end
	attachTetracubeToSlot = function(param3)
		local item2 = deadSlot()

		if item2 then
			return claimTetracube(param3, item2)
		end

		if not (num3 < 12) then
			return false
		end

		num3 += 1

		return buildSlot(num3, param3)
	end
	claimAddedTetracube = function(obj)
		task.spawn(function()
			for i = 1, 25 do
				if not wing2PresetConfigs.Running or not obj or not obj.Parent then
					return
				end

				if attachTetracubeToSlot(obj) then
					return
				end

				task.wait(0.02)
			end
		end)
	end
	scanUnclaimed = function()
		local item2, item3 = currentSource()

		if not param or not item2 then
			return nil
		end

		for _, child in ipairs(item2:GetChildren()) do
			if child:IsA("Model") and child.Name == "TetracubeI" and not item3[child] and not list2[child] then
				return child
			end
		end
	end
	reconnectSourceListeners = function()
		local item2 = currentSource()

		if item2 == state8 and param == state9 then
			return
		end

		if state10 then
			state10:Disconnect()
			state10 = nil
		end

		if state11 then
			state11:Disconnect()
			state11 = nil
		end

		state8 = item2
		state9 = param

		if not item2 then
			return
		end

		state10 = R(item2.ChildAdded:Connect(function(child)
			if not wing2PresetConfigs.Running or not child:IsA("Model") or child.Name ~= "TetracubeI" or list2[child] then
				return
			end

			local _, item3 = currentSource()

			if item3 and item3[child] then
				return
			end

			if not param and not consumeSpawnTicket() then
				list3[child] = true

				return
			end

			claimAddedTetracube(child)
		end))
		state11 = R(item2.ChildRemoved:Connect(function(child)
			if not wing2PresetConfigs.Running then
				return
			end

			list4[child] = nil

			local item3 = list[child]

			if item3 then
				killSlot(item3)

				local item4 = scanUnclaimed()

				if item4 then
					claimTetracube(item4, item3)
				end
			end
		end))
	end
	doSpawn = function()
		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		local val = CFrame.new(targetHrp.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173)
		local item2

		if not param then
			item2 = addSpawnTicket()
		end

		if not pcall(function()
			ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("TetracubeI", val, Vector3.new(0, 59.667, 0))
		end) then
			removeSpawnTicket(item2)
		end
	end
	R(RunService.Heartbeat:Connect(function(dt)
		if not wing2PresetConfigs.Running then
			return
		end

		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		reconnectSourceListeners()

		for i = 1, num3 do
			local item3 = wing2Slots[i]

			if item3 and not item3.dead then
				if item3.model and item3.model.Parent and item3.soundPart and item3.soundPart.Parent then
					local flag7 = false
					local parts = item3.parts or {}

					for _, part in ipairs(parts) do
						if part and part.Parent then
							flagPart(part)

							if not item3.fromPlot and isGrabbedByOther(part) then
								flag7 = true

								break
							end
						end
					end

					if not flag7 and not item3.fromPlot and isGrabbedByOther(item3.soundPart) then
						flag7 = true
					end

					if flag7 then
						grabDetected(item3.model, i)
					end
				else
					killSlot(i)
				end
			end
		end

		local item2 = scanUnclaimed()

		if item2 then
			local item3 = deadSlot()

			if item3 then
				claimTetracube(item2, item3)
			elseif num3 < 12 then
				num3 += 1
				buildSlot(num3, item2)
			end
		end

		if (num3 < 12 or deadSlot()) and targetHrp then
			num4 -= dt

			if num4 <= 0 then
				doSpawn()
				num4 = param and 0.08 or 0.01
			end
		end
	end))
	reconnectSourceListeners()
	R(LocalPlayer.CharacterAdded:Connect(function()
		refreshSpawnedInToys()

		if isReady then
			for _, child in ipairs(isReady:GetChildren()) do
				if child:IsA("Model") and not list2[child] then
					list3[child] = true
				end
			end
		end
	end))

	local num6 = 0
	local item

	item = R(RunService.RenderStepped:Connect(function(dt)
		if not wing2PresetConfigs.Running then
			item:Disconnect()

			return
		end

		local targetHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local Torso = LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("Torso") or LocalPlayer.Character:FindFirstChild("UpperTorso"))

		if not targetHrp or not Torso then
			return
		end

		num6 += dt * (2 + targetHrp.Velocity.Magnitude / 40)

		for i, v in ipairs(wing2PoolEntries) do
			local isReady2 = i == 1 and 1 or -1

			v.Handle.CFrame = Torso.CFrame * wing2TargetPlayers[i] * CFrame.Angles(0, 0, math.sin(num6) * math.rad(30 + targetHrp.Velocity.Magnitude / 4) * isReady2)

			if v.Reserved and v.Reserved.Pallet and v.Reserved.Pallet.Parent then
				flagPart(v.Reserved.Pallet)
				v.Reserved.BP.Position = v.Handle.Position
				v.Reserved.BG.CFrame = v.Handle.CFrame * CFrame.Angles(math.rad(90), 0, math.rad(90))
			end

			for i2, segment in ipairs(v.Segments) do
				segment.Part.CFrame = segment.Part.CFrame:Lerp((i2 == 1 and v.Handle.CFrame or v.Segments[i2 - 1].Part.CFrame) * wing2TargetPlayers[i], 0.5)

				local item2 = v.Sync[i2]

				if item2 and item2.Pallet and item2.Pallet.Parent then
					flagPart(item2.Pallet)
					item2.BP.Position = segment.Part.Position
					item2.BG.CFrame = segment.Part.CFrame * CFrame.Angles(math.rad(90), 0, math.rad(90))
				end
			end
		end
	end))
end
BuildWings = function()
	local item = IsInOwnedPlot()
	local isReady = item and GetOwnedPlotFolder() or nil

	if selectedBuildItem == "Pallet" then
		BuildPalletWings(item, isReady)
	else
		BuildTetracubeWings(item, isReady)
	end
end
ToysActiveTK = {}
ToysEffectConn = nil
AutoAddConn = nil
TelekinesisOn = false
ExcludeOwnToysTK = false
AddToysType = "Grab"
TKModeIG = "Tornado (Around Map)"
TornadoCenter = Vector3.new(0, 0, 0)
TKWayPoint = {}
CurrentWPID = 1
AutoAddToyFunc = function(obj)
	if ToysActiveTK[obj] then
		return
	end

	local SoundPart = obj:FindFirstChild("SoundPart")

	if not SoundPart then
		return
	end

	if ExcludeOwnToysTK and obj.Parent and obj.Parent.Name == LocalPlayer.Name .. "SpawnedInToys" then
		return
	end

	for i = 1, 5 do
		ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("SetNetworkOwner"):FireServer(SoundPart, SoundPart.CFrame)
	end

	ToysActiveTK[obj] = {
		angle = math.random() * math.pi * 2,
		layer = math.random(1, 16)
	}

	for _, descendant in pairs(obj:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
		end
	end
end
BuildTOWP = function()
	TKWayPoint = {}

	for i = 1, 12 do
		local item = math.rad((i - 1) * 360 / 12)

		table.insert(TKWayPoint, Vector3.new(math.cos(item) * 150 + math.random(-5, 5), 0, math.sin(item) * 120 + math.random(-5, 5)))
	end
end
AutoScanToysTK = function()
	if AutoAddConn then
		AutoAddConn:Disconnect()
	end

	local num3 = 0

	AutoAddConn = RunService.Heartbeat:Connect(function(dt)
		num3 += dt

		if num3 < 0.1 then
			return
		end

		num3 = 0

		local targetHrp = Character and Character:FindFirstChild("HumanoidRootPart")

		if not targetHrp then
			return
		end

		local Position = targetHrp.Position

		for _, descendant in pairs(workspace:GetDescendants()) do
			if descendant:IsA("Model") and not ToysActiveTK[descendant] and (not descendant:IsDescendantOf(SpawnedInToys) or not descendant:FindFirstChild("StickyPart")) then
				local SoundPart = descendant:FindFirstChild("SoundPart")

				if SoundPart and (SoundPart.Position - Position).Magnitude < 35 then
					task.spawn(AutoAddToyFunc, descendant)
				end
			end
		end
	end)
end
NoAutoScanToysTK = function()
	if AutoAddConn then
		AutoAddConn:Disconnect()
		AutoAddConn = nil
	end
end
RunService.Heartbeat:Connect(function()
	if not TelekinesisOn or AddToysType ~= "Grab" then
		return
	end

	local grabParts = workspace:FindFirstChild("GrabParts")

	if not grabParts then
		return
	end

	local GrabPart = grabParts:FindFirstChild("GrabPart")

	if not GrabPart then
		return
	end

	local WeldConstraint = GrabPart:FindFirstChild("WeldConstraint")

	if not WeldConstraint or not WeldConstraint.Part1 then
		return
	end

	local Model = WeldConstraint.Part1:FindFirstAncestorOfClass("Model")

	if Model then
		AutoAddToyFunc(Model)
	end
end)
StartTKEffect = function()
	if ToysEffectConn then
		ToysEffectConn:Disconnect()
	end

	BuildTOWP()
	CurrentWPID = 1
	TKPathProg = 0

	local tornadoCenterRef = TornadoCenter
	local num3 = 0
	local tornadoParts = {}

	ToysEffectConn = RunService.Heartbeat:Connect(function(dt)
		local targetHrp = Character and Character:FindFirstChild("HumanoidRootPart")

		if TKModeIG == "Tornado (Around Map)" then
			local item = TKWayPoint[CurrentWPID]
			local item2 = TKWayPoint[CurrentWPID % #TKWayPoint + 1]
			local Magnitude = (item2 - item).Magnitude

			TornadoCenter = item:Lerp(item2, TKPathProg / Magnitude)
			TKPathProg += 24 * dt

			if Magnitude <= TKPathProg then
				TKPathProg -= Magnitude
				CurrentWPID = CurrentWPID % #TKWayPoint + 1
			end

			for k, v in pairs(ToysActiveTK) do
				local SoundPart = k:FindFirstChild("SoundPart")

				if SoundPart and k.Parent then
					local val = (v.layer - 1) / 15
					local val2 = 10 + val ^ 1.6 * 55
					local val3 = 3 + val * 72

					v.angle = (v.angle or 0) + dt * (6 - val * 2)

					local val4 = TornadoCenter + Vector3.new(math.cos(v.angle) * val2, val3, math.sin(v.angle) * val2) - SoundPart.Position

					SoundPart.Velocity = val4.Unit * math.min(val4.Magnitude * 12, 500)
				else
					ToysActiveTK[k] = nil
				end
			end
		elseif TKModeIG == "Tornado (Follow Player)" then
			if targetHrp then
				tornadoCenterRef = tornadoCenterRef:Lerp(targetHrp.Position + Vector3.new(0, 10, 0), 1 - 0.6 ^ (dt * 60))
				TornadoCenter = tornadoCenterRef
			end

			for k, v in pairs(ToysActiveTK) do
				local SoundPart = k:FindFirstChild("SoundPart")

				if SoundPart and k.Parent then
					local val = (v.layer - 1) / 15
					local val2 = 10 + val ^ 1.6 * 55
					local val3 = 3 + val * 72

					v.angle = (v.angle or 0) + dt * (6 - val * 2)

					local val4 = TornadoCenter + Vector3.new(math.cos(v.angle) * val2, val3, math.sin(v.angle) * val2) - SoundPart.Position

					SoundPart.Velocity = val4.Unit * math.min(val4.Magnitude * 12, 500)
				else
					ToysActiveTK[k] = nil
				end
			end
		elseif TKModeIG == "Blackhole" then
			if targetHrp then
				tornadoCenterRef = tornadoCenterRef:Lerp(targetHrp.Position + Vector3.new(0, 35, 0), 1 - 0.6 ^ (dt * 60))
				TornadoCenter = tornadoCenterRef
			end

			local num4 = 0
			local num5 = 0

			for _ in pairs(ToysActiveTK) do
				num5 += 1
			end

			for k in pairs(ToysActiveTK) do
				local SoundPart = k:FindFirstChild("SoundPart")

				if SoundPart and k.Parent then
					local item = math.acos(1 - 2 * (num4 + 0.5) / math.max(num5, 1))
					local val = 10.166407384630519 * num4
					local val2 = TornadoCenter + Vector3.new(math.sin(item) * math.cos(val + tick() * 0.5) * 12, math.cos(item) * 12, math.sin(item) * math.sin(val + tick() * 0.5) * 12) - SoundPart.Position

					SoundPart.Velocity = val2.Unit * math.min(val2.Magnitude * 14, 500)
					num4 += 1
				else
					ToysActiveTK[k] = nil
				end
			end
		elseif TKModeIG == "Wheel" then
			if targetHrp then
				tornadoCenterRef = tornadoCenterRef:Lerp(targetHrp.Position + Vector3.new(0, 20, 0), 1 - 0.6 ^ (dt * 60))
				TornadoCenter = tornadoCenterRef
			end

			num3 += dt * 12
			tornadoParts = {}

			for k in pairs(ToysActiveTK) do
				table.insert(tornadoParts, k)
			end

			local item = #tornadoParts

			for i, v in ipairs(tornadoParts) do
				local SoundPart = v:FindFirstChild("SoundPart")

				if SoundPart and v.Parent then
					local val = num3 + (i - 1) * (6.2831853071795862 / math.max(item, 1))
					local val2 = TornadoCenter + Vector3.new(math.cos(val) * 30, 0, math.sin(val) * 30) - SoundPart.Position

					SoundPart.Velocity = val2.Unit * math.min(val2.Magnitude * 14, 600)
				else
					ToysActiveTK[v] = nil
				end
			end
		end
	end)
end
hollowBlueColor = Color3.fromRGB(0, 45, 255)
hollowRedColor = Color3.fromRGB(255, 0, 0)
hollowPurpleColor = Color3.fromRGB(170, 0, 255)
hollowPurpleCooldown = false
aimableHollowPurple = false
local function isLocalInPlot()
	local InPlot = LocalPlayer:FindFirstChild("InPlot")

	if InPlot and InPlot.Value == true then
		return true
	end

	return false
end
local function getSpawnedToysFolder()
	return WorkspaceService:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") or WorkspaceService:WaitForChild(LocalPlayer.Name .. "SpawnedInToys")
end

local state7

do
	local state8

	GetBeforeLineColor = function()
		local beamColor = LocalPlayer:FindFirstChild("BeamColor")
		local holder = beamColor and beamColor:FindFirstChild("ColorSequenceHolder")
		return holder and holder.Color or nil
	end
	GetBeforeBallColor = function()
		local beamColor = LocalPlayer:FindFirstChild("BeamColor")
		local holder = beamColor and beamColor:FindFirstChild("BallColorHolder")
		return holder and holder.Value or nil
	end
	HollowPurpleResetLineColor = function()
		if state7 and state8 then
			ReplicatedStorage.DataEvents.UpdateLineColorsEvent:FireServer(state7, state8, state8, state8, state8, state8, state8, state8, state8, state8)
		end
	end
	HollowPurpleLineChange = function(param)
		ReplicatedStorage.DataEvents.UpdateLineColorsEvent:FireServer(ColorSequence.new(param), param, param, param, param, param, param, param, param, param)
	end
	HollowPurpleSetNet = function(part)
		for i = 1, 4 do
			SetNetworkOwner:FireServer(part, part.CFrame)
		end
	end

	local function castHollowPurple()
		if hollowPurpleCooldown then
			Rayfield:Notify({
				Title = "Please Wait!",
				Content = "You can't spam hollow purples, can you?",
				Duration = 5
			})

			return
		end

		if isLocalInPlot() then
			Rayfield:Notify({
				Title = "Get Out Of A Plot",
				Content = "Get out of a plot to use hollow purple!",
				Duration = 5
			})

			return
		end

		hollowPurpleCooldown = true
		state7 = GetBeforeLineColor()
		state8 = GetBeforeBallColor()

		local item = aimableHollowPurple
		local purpleDiceList = {}
		local purpleBlueQueue = {}
		local purpleRedQueue = {}
		local purpleConns = {}
		local str3 = "spawn"
		local startTime = os.clock()
		local startTime2 = os.clock()
		local startTime3 = os.clock()
		local state9
		local flag7 = false
		local state10
		local item2 = getSpawnedToysFolder()

		local function getPurpleOriginCFrame()
			local activeCam = WorkspaceService.CurrentCamera
			local savedCFrame = activeCam and activeCam.CFrame or HumanoidRootPart.CFrame

			if item then
				return CFrame.lookAt(HumanoidRootPart.Position, HumanoidRootPart.Position + savedCFrame.LookVector, savedCFrame.UpVector)
			end

			return HumanoidRootPart.CFrame
		end
		local function trackPurpleConnection(enabled)
			if enabled then
				purpleConns[#purpleConns + 1] = enabled
			end

			return enabled
		end
		local function cleanupHollowPurple()
			if flag7 then
				return
			end

			if str3 == "travel" then
				return
			end

			flag7 = true

			if state10 then
				pcall(function()
					state10:Disconnect()
				end)
				state10 = nil
			end

			for _, v in ipairs(purpleDiceList) do
				if v.Model and v.Model.Parent then
					if v.Model:FindFirstChild("HollowPurpleF") then
						pcall(function()
							DestroyToy:FireServer(v.Model)
						end)
					end
				end
			end

			for _, v in ipairs(purpleConns) do
				pcall(function()
					v:Disconnect()
				end)
			end

			purpleConns = {}
			purpleDiceList = {}
			purpleBlueQueue = {}
			purpleRedQueue = {}
		end
		local function syncAllPurpleNetOwner()
			for _, v in ipairs(purpleDiceList) do
				if v.SoundPart and v.SoundPart.Parent then
					HollowPurpleSetNet(v.SoundPart)
				end
			end
		end
		local function syncGroupPurpleNetOwner(param, param2)
			HollowPurpleLineChange(param2)
			task.wait()

			for _, v in ipairs(purpleDiceList) do
				if v.Group == param and v.SoundPart and v.SoundPart.Parent then
					HollowPurpleSetNet(v.SoundPart)
				end
			end
		end
		local function computePurpleDiceCFrame(param)
			local startTime4 = os.clock()
			local val = (startTime4 - startTime2) * 17
			local isReady = param.Group == "LapseBlue" and 1 or -1
			local item3

			if str3 == "spawn" or str3 == "merge" or str3 == "aim" then
				item3 = getPurpleOriginCFrame()
			else
				item3 = state9 or getPurpleOriginCFrame()
			end

			local Position = item3.Position
			local LookVector = item3.LookVector
			local RightVector = item3.RightVector
			local UpVector = item3.UpVector
			local item4 = -LookVector
			local offsetVec = UpVector:Cross(item4)

			if offsetVec.Magnitude < 0.001 then
				offsetVec = Vector3.new(1, 0, 0)
			end

			local Unit = offsetVec.Unit
			local item5 = item4:Cross(Unit)

			if item5.Magnitude < 0.001 then
				item5 = UpVector
			end

			local Unit2 = item5.Unit
			local item6, item7, item8

			if str3 == "spawn" or str3 == "hold" then
				item6 = Position + LookVector * 14 + RightVector * isReady * 8 + UpVector * 2.7

				if param.Index <= 2 then
					local val3 = (param.Index - 1) / 2 * math.pi * 2 + val * 0.75

					item7 = math.cos(val3) * 1.12
					item8 = math.sin(val3) * 1.12
				else
					local val3 = (param.Index - 3) / 5 * math.pi * 2 + val

					item7 = math.cos(val3) * 3.52
					item8 = math.sin(val3) * 3.52
				end
			elseif str3 == "merge" then
				local clampedVal = math.clamp((startTime4 - startTime) / 0.75, 0, 1)
				local val3 = clampedVal * clampedVal * (3 - 2 * clampedVal)
				local Index = param.Group == "LapseBlue" and param.Index or param.Index + 7

				item6 = (Position + LookVector * 14 + RightVector * isReady * 8 + UpVector * 2.7):Lerp(Position + LookVector * 17 + UpVector * 2.7, val3)

				local item9, item10

				if param.Index <= 2 then
					local val4 = (param.Index - 1) / 2 * math.pi * 2 + val * 0.75

					item9 = math.cos(val4) * 1.12
					item10 = math.sin(val4) * 1.12
				else
					local val4 = (param.Index - 3) / 5 * math.pi * 2 + val

					item9 = math.cos(val4) * 3.52
					item10 = math.sin(val4) * 3.52
				end

				local item11, item12

				if Index <= 4 then
					local val4 = (Index - 1) / 4 * math.pi * 2 + val * 0.75

					item11 = math.cos(val4) * 1.52
					item12 = math.sin(val4) * 1.52
				else
					local val4 = (Index - 5) / 10 * math.pi * 2 + val

					item11 = math.cos(val4) * 4.48
					item12 = math.sin(val4) * 4.48
				end

				item7 = item9 + (item11 - item9) * val3
				item8 = item10 + (item12 - item10) * val3
			else
				local Index = param.Group == "LapseBlue" and param.Index or param.Index + 7

				item6 = Position + LookVector * (17 + (str3 == "travel" and (startTime4 - startTime3) * 75 or 0)) + UpVector * 2.7

				if Index <= 4 then
					local val3 = (Index - 1) / 4 * math.pi * 2 + val * 0.75

					item7 = math.cos(val3) * 1.52
					item8 = math.sin(val3) * 1.52
				else
					local val3 = (Index - 5) / 10 * math.pi * 2 + val

					item7 = math.cos(val3) * 4.48
					item8 = math.sin(val3) * 4.48
				end
			end

			local val2 = item6 + Unit * item7 + Unit2 * item8

			return CFrame.lookAt(val2, val2 + item4, UpVector)
		end
		local function registerPurpleDice(obj, param)
			local SoundPart = obj:FindFirstChild("SoundPart") or obj:FindFirstChild("SoundPart", true)

			if not SoundPart or not SoundPart:IsA("BasePart") then
				return
			end

			local BoolValue = Instance.new("BoolValue")

			BoolValue.Name = "HollowPurpleF"
			BoolValue.Value = true
			BoolValue.Parent = obj

			for _, descendant in ipairs(obj:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.CanCollide = false
					descendant.CanTouch = false
					descendant.CanQuery = false
					descendant.Anchored = false
					descendant.Massless = true
				end
			end

			HollowPurpleSetNet(SoundPart)

			local Attachment = Instance.new("Attachment")

			Attachment.Name = "PurpleDiceAttachment"
			Attachment.Parent = SoundPart

			local AlignPosition = Instance.new("AlignPosition")

			AlignPosition.Name = "PurpleDiceAP"
			AlignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
			AlignPosition.Attachment0 = Attachment
			AlignPosition.MaxForce = 1e10
			AlignPosition.MaxVelocity = math.huge
			AlignPosition.Responsiveness = 200
			AlignPosition.RigidityEnabled = false
			AlignPosition.ApplyAtCenterOfMass = true
			AlignPosition.Position = SoundPart.Position
			AlignPosition.Parent = SoundPart

			local AlignOrientation = Instance.new("AlignOrientation")

			AlignOrientation.Name = "PurpleDiceAO"
			AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
			AlignOrientation.Attachment0 = Attachment
			AlignOrientation.MaxTorque = 1e10
			AlignOrientation.MaxAngularVelocity = math.huge
			AlignOrientation.Responsiveness = 200
			AlignOrientation.RigidityEnabled = false
			AlignOrientation.CFrame = SoundPart.CFrame
			AlignOrientation.Parent = SoundPart
			param.Model = obj
			param.SoundPart = SoundPart
			param.Attachment = Attachment
			param.AP = AlignPosition
			param.AO = AlignOrientation
			purpleDiceList[#purpleDiceList + 1] = param
			purpleBlueQueue[obj] = true

			return true
		end

		for _, child in ipairs(item2:GetChildren()) do
			if child:IsA("Model") then
				purpleRedQueue[child] = true
			end
		end

		trackPurpleConnection(Humanoid.Died:Connect(function()
			cleanupHollowPurple()
		end))
		trackPurpleConnection(LocalPlayer.CharacterAdded:Connect(function(character)
			Character = character
			Humanoid = character:WaitForChild("Humanoid")
			HumanoidRootPart = character:WaitForChild("HumanoidRootPart")
			cleanupHollowPurple()
		end))
		trackPurpleConnection(RunService.RenderStepped:Connect(function()
			if flag7 then
				return
			end

			if str3 == "aim" then
				state9 = getPurpleOriginCFrame()
			end

			for _, v in ipairs(purpleDiceList) do
				if v.Model and v.Model.Parent and v.SoundPart and v.SoundPart.Parent and v.AP and v.AO then
					local item3 = computePurpleDiceCFrame(v)

					v.AP.Position = item3.Position
					v.AO.CFrame = item3
				end
			end
		end))

		local plotPlayersList = {}

		for i = 1, 7 do
			plotPlayersList[#plotPlayersList + 1] = {
				Group = "LapseBlue",
				Index = i,
				Color = hollowBlueColor
			}
		end

		for i = 1, 7 do
			plotPlayersList[#plotPlayersList + 1] = {
				Group = "ReversalRed",
				Index = i,
				Color = hollowRedColor
			}
		end

		local num3 = 0
		local Color

		state10 = trackPurpleConnection(RunService.Heartbeat:Connect(function()
			if flag7 or num3 >= #plotPlayersList then
				if state10 then
					state10:Disconnect()
					state10 = nil
				end

				return
			end

			local item3 = plotPlayersList[num3 + 1]

			if Color ~= item3.Color then
				HollowPurpleLineChange(item3.Color)
				Color = item3.Color
				task.wait(0.2)
			end

			pcall(function()
				SpawnToy:InvokeServer("DiceBig", CFrame.new(HumanoidRootPart.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)
			task.defer(function()
				for i = 1, 2 do
					if flag7 then
						return
					end

					for _, child in ipairs(item2:GetChildren()) do
						if child.Name ~= "DiceBig" or not child:IsA("Model") or purpleRedQueue[child] or purpleBlueQueue[child] then
							continue
						end

						if registerPurpleDice(child, item3) then
							num3 += 1
						end

						return
					end

					task.wait()
				end
			end)
		end))

		while true do
			task.wait()

			if num3 >= #plotPlayersList then
				break
			elseif flag7 then
				break
			end
		end

		if flag7 then
			hollowPurpleCooldown = false

			return
		end

		state9 = getPurpleOriginCFrame()
		str3 = "hold"
		task.wait(0.15)
		syncGroupPurpleNetOwner("LapseBlue", hollowBlueColor)
		syncGroupPurpleNetOwner("ReversalRed", hollowRedColor)
		str3 = "merge"
		startTime = os.clock()
		task.wait(0.75)
		HollowPurpleLineChange(hollowPurpleColor)
		task.wait()
		syncAllPurpleNetOwner()
		str3 = "aim"
		HollowPurpleResetLineColor()

		local Sound = Instance.new("Sound")

		Sound.SoundId = "rbxassetid://117373029557153"
		Sound.Volume = 3
		Sound.Parent = game:GetService("SoundService")
		Sound:Play()
		task.wait(2)
		state9 = getPurpleOriginCFrame()
		str3 = "travel"
		startTime3 = os.clock()
		hollowPurpleCooldown = false
		task.delay(10, function()
			if flag7 then
				return
			end

			flag7 = true

			if state10 then
				pcall(function()
					state10:Disconnect()
				end)
				state10 = nil
			end

			for _, v in ipairs(purpleDiceList) do
				if v.Model and v.Model.Parent then
					if v.Model:FindFirstChild("HollowPurpleF") then
						pcall(function()
							DestroyToy:FireServer(v.Model)
						end)
					end
				end
			end

			for _, v in ipairs(purpleConns) do
				pcall(function()
					v:Disconnect()
				end)
			end

			purpleConns = {}
			purpleDiceList = {}
			purpleBlueQueue = {}
			purpleRedQueue = {}
		end)
	end

	do
		local Toys = Window:CreateTab("Toys", "shapes")

		do
			Toys:CreateSection("Telekinesis")
			Toys:CreateDropdown({
				Name = "Telekinesis Type",
				Options = {
					"Tornado (Around Map)",
					"Tornado (Follow Player)",
					"Blackhole",
					"Wheel"
				},
				CurrentOption = { "Tornado (Around Map)" },
				MultipleOptions = false,
				Flag = "TelekinesisDD",
				Callback = function(selectedOpts)
					TKModeIG = selectedOpts[1]

					if ToysEffectConn then
						StartTKEffect()
					end
				end
			})
			Toys:CreateDropdown({
				Name = "Add Toys By",
				Options = {
					"Grab",
					"Auto"
				},
				CurrentOption = { "Grab" },
				MultipleOptions = false,
				Flag = "AddToysDD",
				Callback = function(selectedOpts)
					AddToysType = selectedOpts[1]

					if AddToysType == "Auto" and TelekinesisOn then
						AutoScanToysTK()
					else
						NoAutoScanToysTK()
					end
				end
			})
			Toys:CreateToggle({
				Name = "Start Telekinesis",
				CurrentValue = false,
				Flag = "TKToggleF",
				Callback = function(enabled)
					TelekinesisOn = enabled

					if enabled then
						StartTKEffect()

						if AddToysType == "Auto" then
							AutoScanToysTK()
						end
					else
						NoAutoScanToysTK()
					end
				end
			})
			Toys:CreateToggle({
				Name = "Exclude Spawned In Toys",
				CurrentValue = false,
				Flag = "ExcludeSIDTK",
				Callback = function(enabled)
					ExcludeOwnToysTK = enabled
				end
			})
			Toys:CreateButton({
				Name = "Disconnect Toys From Telekinesis",
				Callback = function()
					for k in pairs(ToysActiveTK) do
						local SoundPart = k:FindFirstChild("SoundPart")

						if SoundPart then
							SoundPart.Velocity = Vector3.zero
						end

						for _, descendant in pairs(k:GetDescendants()) do
							if descendant:IsA("BasePart") then
								descendant.CanCollide = true
							end
						end
					end

					ToysActiveTK = {}
				end
			})
			Toys:CreateSection("Wing Builder")
			Toys:CreateLabel("TIP: Break plot barriers, go into a plot you own and build wings inside it")
			Toys:CreateDropdown({
				Name = "Wings Type",
				Options = {
					"Pallet",
					"Tetracube"
				},
				CurrentOption = { "Pallet" },
				MultipleOptions = false,
				Flag = "WingTypeDD",
				Callback = function(selectedOpts)
					selectedBuildItem = selectedOpts[1]

					if autoBuildEnabled then
						DestroyWings()
						BuildWings()
					end
				end
			})
			Toys:CreateToggle({
				Name = "Build Wings",
				CurrentValue = false,
				Flag = "WingsToggle",
				Callback = function(enabled)
					autoBuildEnabled = enabled

					if enabled then
						BuildWings()
					else
						DestroyWings()
					end
				end
			})
			Toys:CreateSection("Satoru Gojo")
			Toys:CreateButton({
				Name = "Hollow Purple (BIG DICE)",
				Callback = function()
					local diceOwned = findChildPath(LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5), "MenuGui", "Menu", "TabContents", "Toys", "Contents", "DiceBig")
					if not diceOwned then
						Rayfield:Notify({
							Title = "Big Dice Required!",
							Content = "Buy In Shop For 100 Coins!",
							Duration = 5
						})

						return
					end

					task.spawn(castHollowPurple)
				end
			})
			Toys:CreateToggle({
				Name = "Move Hollow Purple With Camera",
				CurrentValue = false,
				Flag = "HPAimable",
				Callback = function(enabled)
					aimableHollowPurple = enabled
				end
			})
			Toys:CreateSection("Useful Functions")
			Toys:CreateToggle({
				Name = "Noclip Plot Barriers",
				CurrentValue = false,
				Flag = "NoclipFOID",
				Callback = function(enabled)
					for _, child in ipairs(workspace.Plots:GetChildren()) do
						local Barrier = child:FindFirstChild("Barrier")

						if Barrier then
							for _, descendant in ipairs(Barrier:GetDescendants()) do
								if descendant:IsA("BasePart") then
									descendant.CanCollide = not enabled
								end
							end
						end
					end
				end
			})
			Toys:CreateButton({
				Name = "Break Plot Barriers",
				Callback = function()
					local ownersFolder = findChildPath(workspace, "Plots", "Plot3", "PlotSign", "ThisPlotsOwners")
					local Value = ownersFolder and ownersFolder:FindFirstChild("Value")
					local isReady = Value and tostring(Value.Value) == LocalPlayer.Name
					local cFrame = isReady and CFrame.new(514, 123, -108) or CFrame.new(251, -7, 372)
					local targetCF = isReady and CFrame.new(592, 164, -100) or CFrame.new(304.06, 25.77, 488.54)
					local targetCF2 = isReady and CFrame.new(595, 164, -102) or CFrame.new(305, 25.77, 490)
					local flag7 = false

					while true do
						local breakPlotParts = {}
						local breakPlotTargets = {}

						for _, child in ipairs(SpawnedInToys:GetChildren()) do
							if child.Name == "BedBlanketBlue" then
								breakPlotParts[child] = true

								if not child:FindFirstChild("Idunno") then
									local BoolValue = Instance.new("BoolValue")

									BoolValue.Name = "Idunno"
									BoolValue.Parent = child
								end
							elseif child.Name == "FoodHamburger" then
								breakPlotTargets[child] = true

								if not child:FindFirstChild("Idunno2") then
									local BoolValue = Instance.new("BoolValue")

									BoolValue.Name = "Idunno2"
									BoolValue.Parent = child
								end
							end
						end

						local savedCFrame = HumanoidRootPart.CFrame
						local state9
						local connection = SpawnedInToys.ChildAdded:Connect(function(child)
							if not (child.Name ~= "FoodHamburger" or breakPlotTargets[child]) then
								state9 = child
							end
						end)

						task.spawn(function()
							pcall(function()
								SpawnToy:InvokeServer("FoodHamburger", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0), Vector3.new(0, 34, 0))
							end)
						end)

						local startTime = os.clock()

						while true do
							task.wait()

							if state9 then
								break
							elseif os.clock() - startTime > 3 then
								break
							end
						end

						if connection then
							connection:Disconnect()
						end

						if not state9 then
							return
						end

						local BoolValue = Instance.new("BoolValue")

						BoolValue.Name = "BreakPlotBurger"
						BoolValue.Parent = state9
						task.wait(0.1)
						local holdPart = state9:FindFirstChild("HoldPart")
						local holdFn = holdPart and holdPart:FindFirstChild("HoldItemRemoteFunction")
						if holdFn and LocalPlayer.Character then
							holdFn:InvokeServer(state9, LocalPlayer.Character)
						end
						task.wait(0.3)
						HumanoidRootPart.CFrame = cFrame
						task.wait(0.2)
						HumanoidRootPart.CFrame = targetCF
						task.wait(0.15)
						DestroyToy:FireServer(state9)
						task.wait(0.15)
						HumanoidRootPart.CFrame = savedCFrame
						task.wait(0.15)

						local state10
						local flag8 = false
						local activeConn5
						local activeConn6 = SpawnedInToys.ChildAdded:Connect(function(child)
							if not (child.Name ~= "BedBlanketBlue" or breakPlotParts[child]) then
								state10 = child
								flag8 = false

								local BoolValue2 = Instance.new("BoolValue")

								BoolValue2.Name = "BreakPlot"
								BoolValue2.Parent = child

								if activeConn5 then
									activeConn5:Disconnect()
									activeConn5 = nil
								end

								activeConn5 = child:GetPropertyChangedSignal("Parent"):Connect(function()
									if child.Parent ~= SpawnedInToys then
										flag8 = true
									end
								end)
							end
						end)

						task.spawn(function()
							pcall(function()
								SpawnToy:InvokeServer("BedBlanketBlue", targetCF2, Vector3.new(0, 34, 0))
							end)
						end)

						local startTime2 = os.clock()

						while true do
							task.wait()

							if state10 then
								break
							elseif os.clock() - startTime2 > 2 then
								break
							end
						end

						task.wait(1)

						if state10 and not (state10.Parent ~= SpawnedInToys or flag8) then
							flag7 = true
							DestroyToy:FireServer(state10)
						end

						if activeConn6 then
							activeConn6:Disconnect()
						end

						if activeConn5 then
							activeConn5:Disconnect()
						end

						task.wait()

						if flag7 then
							break
						end
					end

					Rayfield:Notify({
						Title = "Plot Barriers Broken",
						Content = "You can now bring toys in and out of plots.",
						Duration = 5
					})
				end
			})
			Toys:CreateButton({
				Name = "Despawn All Spawned In Toys",
				Callback = function()
					for _, child in pairs(SpawnedInToys:GetChildren()) do
						if child:IsA("Model") then
							DestroyToy:FireServer(child)
						end
					end
				end
			})
			Toys:CreateButton({
				Name = "Buy Big Dice (100 Coins)",
				Callback = function()
					ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("DiceBig")
				end
			})
			Toys:CreateButton({
				Name = "Buy Tetracube (20 coins)",
				Callback = function()
					ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("TetracubeI")
				end
			})
		end
	end

	ActionEventF = function()
		return LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ControlsGui"):WaitForChild("ActionEvent")
	end
	autoSpinSlotsEnabled = false

	do
		local state9 = ActionEventF()

		LocalPlayer.CharacterAdded:Connect(function()
			state9 = ActionEventF()
		end)

		local slotMachineColors = {
			Vector3.new(558, 83, -223),
			Vector3.new(163, -7, 515),
			Vector3.new(68, -7, -119),
			Vector3.new(-227, 84, 423),
			Vector3.new(-536, -7, -53)
		}

		task.spawn(function()
			while true do
				task.wait(0.1)

				if autoSpinSlotsEnabled and HumanoidRootPart then
					if not state9 or not state9.Parent then
						state9 = ActionEventF()
					end

					local item
					local huge = math.huge
					local Slots = workspace:WaitForChild("Slots")

					for _, descendant in ipairs(Slots:GetDescendants()) do
						local shine = descendant:IsA("BasePart") and descendant.Name == "LightBall" and descendant:FindFirstChild("Shine")
						if shine and shine.Enabled then
							local Magnitude = (HumanoidRootPart.Position - descendant.Position).Magnitude

							if not (Magnitude < huge) then
								continue
							end

							huge = Magnitude
							item = descendant
						end
					end

					if not item then
						continue
					end

					local savedCFrame = HumanoidRootPart.CFrame

					for i = 1, #slotMachineColors do
						if not autoSpinSlotsEnabled or not HumanoidRootPart then
							break
						end

						HumanoidRootPart.CFrame = CFrame.new(slotMachineColors[i])
						task.wait(0.05)

						local item2
						local bestDist = math.huge
						local Slots2 = workspace:WaitForChild("Slots")

						for _, descendant in ipairs(Slots2:GetDescendants()) do
							if descendant:IsA("BasePart") and descendant.Name == "Handle" then
								local Magnitude = (HumanoidRootPart.Position - descendant.Position).Magnitude

								if not (Magnitude < bestDist) then
									continue
								end

								bestDist = Magnitude
								item2 = descendant
							end
						end

						if not item2 then
							continue
						end

						HumanoidRootPart.CFrame = item2.CFrame
						HumanoidRootPart.Anchored = true

						local startTime = tick()

						while autoSpinSlotsEnabled and item.Parent and item:FindFirstChild("Shine") and item:FindFirstChild("Shine").Enabled and tick() - startTime < 0.9 and HumanoidRootPart and HumanoidRootPart.Parent do
							if not state9 or not state9.Parent then
								state9 = ActionEventF()
							end

							if not HumanoidRootPart.Anchored then
								HumanoidRootPart.CFrame = item2.CFrame
								HumanoidRootPart.Anchored = true
							end

							state9:Fire("GrabControls", true)
							SetNetworkOwner:FireServer(item2, item2.CFrame)
							task.wait(0.2)
						end

						if not item:FindFirstChild("Shine") or not item:FindFirstChild("Shine").Enabled then
							break
						end

						HumanoidRootPart.Anchored = false
					end

					if not HumanoidRootPart then
						continue
					end

					HumanoidRootPart.Anchored = false
					HumanoidRootPart.CFrame = savedCFrame
				end
			end
		end)
	end
end

PlotsTable = {
	["Green House"] = "Plot1",
	["Pink House"] = "Plot2",
	["Haunted House"] = "Plot3",
	["Blue House"] = "Plot4",
	["Japanese House"] = "Plot5"
}
RefreshTP = {
	["Pink House"] = CFrame.new(-499.16, -6.95, -157.59),
	["Green House"] = CFrame.new(-551.63, -6.85, 80.18),
	["Haunted House"] = CFrame.new(280.44, -4.48, 464.98),
	["Japanese House"] = CFrame.new(550.02, 123.84, -93.15),
	["Blue House"] = CFrame.new(503.99, 83.44, -354.63)
}
GetSelectedPlot = function()
	local Plots = workspace:FindFirstChild("Plots")

	if Plots then
		return Plots:FindFirstChild(PlotsTable[SelectedPTC])
	end

	return nil
end
FindPlotOwner = function()
	local item = GetSelectedPlot()

	if not item then
		return nil
	end

	local PlotSign = item:FindFirstChild("PlotSign")

	if PlotSign then
		return PlotSign:FindFirstChild("ThisPlotsOwners")
	end

	return nil
end
GLOWV = function()
	local item = FindPlotOwner()

	if not item then
		return nil
	end

	for _, child in ipairs(item:GetChildren()) do
		if child.Name == "Value" and tostring(child.Value) == LocalPlayer.Name then
			return child
		end
	end

	return nil
end
CheckPlotTaken = function()
	local item = FindPlotOwner()

	if not item then
		return false
	end

	for _, child in ipairs(item:GetChildren()) do
		if child.Name == "Value" then
			return true
		end
	end

	return false
end
GetPlotStatus = function()
	if CheckPlotTaken() then
		return "Plot Already Taken."
	end

	return "Plot Available!"
end
FindPGP = function()
	local item = GetSelectedPlot()

	if not item then
		return nil
	end

	local PlotSign = item:FindFirstChild("PlotSign")

	if not PlotSign then
		return nil
	end

	for _, descendant in ipairs(PlotSign:GetDescendants()) do
		if descendant.Name ~= "Sign" then
			continue
		end

		local Plus = descendant:FindFirstChild("Plus")

		if Plus then
			local PlusGrabPart = Plus:FindFirstChild("PlusGrabPart")

			if PlusGrabPart and PlusGrabPart:IsA("BasePart") then
				return PlusGrabPart
			end
		end
	end

	return nil
end
ClaimSelectedPlot = function()
	if ClaimingPlot or not AutoClaimPlot or CheckPlotTaken() or not HumanoidRootPart then
		return
	end

	local item = FindPGP()

	if not item then
		return
	end

	ClaimingPlot = true

	local startTime = tick()

	while AutoClaimPlot and tick() - startTime < 5 do
		if GLOWV() then
			HumanoidRootPart.CFrame = HumanoidRootPart.CFrame
			Rayfield:Notify({
				Title = "Plot Successfully Claimed!",
				Content = "RuHub has got you covered ;)",
				Duration = 5
			})
			ClaimingPlot = false

			return
		end

		if HumanoidRootPart and item.Parent then
			HumanoidRootPart.CFrame = item.CFrame + Vector3.new(0, 3, 0)
		end

		pcall(function()
			SetNetworkOwner:FireServer(item, item.CFrame)
		end)
		RunService.Heartbeat:Wait()
	end

	if HumanoidRootPart then
		HumanoidRootPart.CFrame = HumanoidRootPart.CFrame
	end

	ClaimingPlot = false
end
RefreshPlotTime = function(obj)
	if RefreshingPlot or not AutoClaimPlot or tick() - LastClaimed < 1 then
		return
	end

	if not obj or tostring(obj.Value) ~= LocalPlayer.Name then
		return
	end

	local TimeRemainingNum = obj:FindFirstChild("TimeRemainingNum")

	if not TimeRemainingNum then
		return
	end

	if tonumber(TimeRemainingNum.Value) and tonumber(TimeRemainingNum.Value) <= 4 then
		RefreshingPlot = true
		LastClaimed = tick()

		local savedCFrame = HumanoidRootPart.CFrame
		local item = RefreshTP[SelectedPTC]

		if item and HumanoidRootPart then
			HumanoidRootPart.CFrame = item
			task.wait(0.3)
			HumanoidRootPart.CFrame = savedCFrame
			Rayfield:Notify({
				Title = "Plot Time Refreshed!",
				Content = "RuHub has got you covered ;)",
				Duration = 5
			})
		end

		RefreshingPlot = false
	end
end
AnchorObjectsTable = {}
CompiledGroupsTable = {}

local buildSaveDropdown

SelectedCompileGroup = nil

local NumberValue = Instance.new("NumberValue")
local NumberValue2 = Instance.new("NumberValue")
local Color3Value = Instance.new("Color3Value")

do
	local Color3Value2 = Instance.new("Color3Value")
	local Color3Value3 = Instance.new("Color3Value")
	local Color3Value4 = Instance.new("Color3Value")
	local Color3Value5 = Instance.new("Color3Value")
	local Color3Value6 = Instance.new("Color3Value")

	NumberValue.Value = 0
	NumberValue2.Value = 0.75
	Color3Value.Value = Color3.fromRGB(0, 255, 0)
	Color3Value2.Value = Color3.fromRGB(0, 170, 0)
	Color3Value3.Value = Color3.fromRGB(255, 220, 0)
	Color3Value4.Value = Color3.fromRGB(170, 140, 0)
	Color3Value5.Value = Color3.fromRGB(0, 100, 0)
	Color3Value6.Value = Color3.fromRGB(0, 60, 0)
	ChangeSBStateBuild = function(inst, param)
		if typeof(inst) == "Instance" and inst:IsA("SelectionBox") then
			inst:SetAttribute("SB_State", param)

			if param == "Anchored" then
				inst.Color3 = Color3Value.Value
				inst.SurfaceColor3 = Color3Value2.Value
			elseif param == "Glue" then
				inst.Color3 = Color3Value3.Value
				inst.SurfaceColor3 = Color3Value4.Value
			elseif param == "GluePrimary" then
				inst.Color3 = Color3Value5.Value
				inst.SurfaceColor3 = Color3Value6.Value
			else
				inst.Color3 = Color3.fromRGB(255, 0, 0)
				inst.SurfaceColor3 = Color3.fromRGB(180, 0, 0)
			end
		end
	end
	GetCompiledGroupFromModel = function(param)
		for _, v in ipairs(CompiledGroupsTable) do
			for _, item in pairs(v.group) do
				if item.model == param then
					return v
				end
			end
		end
	end
	IsInCompileGroup = function(param)
		return GetCompiledGroupFromModel(param) ~= nil
	end
	DisconnectObjectBuild = function(param)
		if typeof(param) == "Instance" and AnchorObjectsTable[param] then
			local item = AnchorObjectsTable[param]

			item.BodyPosition.Parent = param
			item.BodyGyro.Parent = param
			item.PartAnchored = nil
			item.SB.Visible = false

			for _, connection in pairs(item.Connections) do
				connection:Disconnect()
			end

			param:SetAttribute("IsAnchored", nil)
			param:SetAttribute("AnchorOwnership", nil)
			param:SetAttribute("Glue", nil)
			param:SetAttribute("GluePrimary", nil)
			AnchorObjectsTable[param] = nil
		end
	end
	UnAnchorObjectBuild = function(obj)
		if typeof(obj) == "Instance" and obj.Parent then
			local ok = obj.Parent:IsA("Model")

			if not ok then
				ok = not not obj.Parent:IsA("Folder")
			end

			if ok then
				local Parent = obj.Parent
				local attribute = Parent:GetAttribute("IsAnchored")
				local attribute2 = Parent:GetAttribute("GluePrimary")

				if not Parent:IsA("Folder") and Parent ~= WorkspaceService then
					obj = Parent
				end

				if GetCompiledGroupFromModel(obj) then
					Rayfield:Notify({
						Title = "Anchor",
						Content = "Delete this compiled group before anchoring/unanchoring it.",
						Duration = 5
					})

					return
				end

				if AnchorObjectsTable[obj] and attribute then
					local item = AnchorObjectsTable[obj]

					item.BodyPosition.Parent = obj
					item.BodyGyro.Parent = obj
					item.PartAnchored = nil

					if attribute2 then
						ChangeSBStateBuild(item.SB, "GluePrimary")
					else
						item.SB.Visible = false
					end

					for _, connection in pairs(item.Connections) do
						connection:Disconnect()
					end

					obj:SetAttribute("IsAnchored", false)
					obj:SetAttribute("AnchorOwnership", false)

					if not attribute2 then
						AnchorObjectsTable[obj] = nil
					end
				end
			end
		end
	end
	SetAObjBuild = function(obj)
		if typeof(obj) == "Instance" and obj.Parent then
			local ok = obj.Parent:IsA("Model")

			if not ok then
				ok = not not obj.Parent:IsA("Folder")
			end

			if ok then
				local Parent = obj.Parent

				if Parent:IsA("Folder") or Parent == WorkspaceService then
					Parent = obj
				end

				if GetCompiledGroupFromModel(Parent) then
					Rayfield:Notify({
						Title = "Error",
						Content = "Delete this compiled group before anchoring/unanchoring it.",
						Duration = 5
					})

					return
				end

				if Parent:GetAttribute("IsAnchored") or Parent:GetAttribute("Glue") then
					UnAnchorObjectBuild(obj)

					return
				end

				local AnchorPositionBody = Parent:FindFirstChild("AnchorPositionBody") or obj:FindFirstChild("AnchorPositionBody") or Instance.new("BodyPosition")
				local AnchorGyroBody = Parent:FindFirstChild("AnchorGyroBody") or obj:FindFirstChild("AnchorGyroBody") or Instance.new("BodyGyro")
				local ObjectState = Parent:FindFirstChild("ObjectState") or Instance.new("SelectionBox")
				local offsetVec = Vector3.new(math.huge, math.huge, math.huge)
				local offsetVec2 = Vector3.new(0, 0, 0)
				local Position = obj.Position
				local flag7 = false
				local flag8 = false

				if obj.Parent:FindFirstChild("Head") then
					if obj.Parent:FindFirstChildOfClass("Humanoid") then
						if Players:GetPlayerFromCharacter(obj.Parent) then
							flag8 = true
						else
							flag7 = true
						end
					end
				end

				AnchorPositionBody.Name = "AnchorPositionBody"
				AnchorPositionBody.Position = obj.Position
				AnchorPositionBody.Parent = obj
				AnchorPositionBody.P = 40000
				AnchorPositionBody.D = 950
				AnchorGyroBody.Name = "AnchorGyroBody"
				AnchorGyroBody.Parent = obj
				AnchorGyroBody.CFrame = obj.CFrame
				AnchorGyroBody.D = 950
				AnchorGyroBody.P = 40000
				ObjectState.Name = "ObjectState"
				ObjectState.LineThickness = 0.025
				ObjectState.SurfaceTransparency = NumberValue2.Value
				ObjectState.Transparency = NumberValue.Value
				ObjectState.Visible = true
				ObjectState.Parent = Parent
				ObjectState.Adornee = Parent

				local parent = Parent

				local function applyAnchorVisual()
					if Parent:GetAttribute("IsAnchored") or Parent:GetAttribute("Glue") then
						AnchorGyroBody.MaxTorque = offsetVec
						AnchorPositionBody.MaxForce = offsetVec
					end

					if Parent:GetAttribute("GluePrimary") and not Parent:GetAttribute("IsAnchored") then
						ChangeSBStateBuild(ObjectState, "GluePrimary")
					elseif Parent:GetAttribute("Glue") and not Parent:GetAttribute("IsAnchored") then
						ChangeSBStateBuild(ObjectState, "Glue")
					else
						ChangeSBStateBuild(ObjectState, "Anchored")
					end
				end
				local function clearAnchorVisual()
					AnchorGyroBody.MaxTorque = Vector3.new()
					AnchorPositionBody.MaxForce = Vector3.new()
					ChangeSBStateBuild(ObjectState)
					Parent:SetAttribute("AnchorOwnership", false)
				end
				local function refreshAnchorVisual()
					ChangeSBStateBuild(ObjectState, ObjectState:GetAttribute("SB_State"))
				end
				local function isDescendantOfBuildItem(param)
					return param:IsDescendantOf(parent)
				end

				local buildAnchorConns = {
					Parent.DescendantAdded:Connect(function(descendant)
						if descendant.Name == "PartOwner" then
							if not isDescendantOfBuildItem(descendant) then
								return
							end

							if descendant.Value == LocalPlayer.Name then
								applyAnchorVisual()
							else
								clearAnchorVisual()
							end
						end
					end),
					Parent.DescendantRemoving:Connect(function(descendant)
						if descendant.Name == "PartOwner" and descendant.Value == LocalPlayer.Name then
							if not isDescendantOfBuildItem(descendant) then
								return
							end

							if descendant.Value == LocalPlayer.Name and flag7 then
								applyAnchorVisual()
							elseif descendant.Value == LocalPlayer.Name and flag8 then
								clearAnchorVisual()
							end
						end
					end)
				}

				table.insert(buildAnchorConns, NumberValue.Changed:Connect(function(param)
					ObjectState.Transparency = param
				end))
				table.insert(buildAnchorConns, NumberValue2.Changed:Connect(function(param)
					ObjectState.SurfaceTransparency = param
				end))

				for _, v in ipairs({
					Color3Value,
					Color3Value2,
					Color3Value3,
					Color3Value4,
					Color3Value5,
					Color3Value6
				}) do
					table.insert(buildAnchorConns, v.Changed:Connect(refreshAnchorVisual))
				end

				task.spawn(function()
					while AnchorPositionBody.Parent and not Parent:GetAttribute("Glue") do
						if Parent:GetAttribute("IsAnchored") then
							AnchorGyroBody.MaxTorque = offsetVec
							AnchorPositionBody.MaxForce = offsetVec
						else
							AnchorGyroBody.MaxTorque = offsetVec2
							AnchorPositionBody.MaxForce = offsetVec2
						end

						AnchorPositionBody.Position = Position + Vector3.new(0, 0.001, 0)
						task.wait()
						AnchorPositionBody.Position = Position
					end
				end)
				AnchorObjectsTable[Parent] = {
					BodyPosition = AnchorPositionBody,
					BodyGyro = AnchorGyroBody,
					PartAnchored = obj,
					SB = ObjectState,
					Connections = buildAnchorConns,
					Model = Parent
				}
				Parent:SetAttribute("IsAnchored", true)
				applyAnchorVisual()
			end
		end
	end
end

AnchorObjFuncBuildIG = function()
	local grabParts = WorkspaceService:FindFirstChild("GrabParts")

	isGrabbablePart = function(enabled)
		local item = enabled

		if item then
			item = not (WorkspaceService:FindFirstChild("Map") and enabled:IsDescendantOf(WorkspaceService.Map))
		end

		return item and not enabled.Anchored
	end

	if grabParts then
		local GrabPart = grabParts:FindFirstChild("GrabPart")
		local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
		local Part1 = WeldConstraint and WeldConstraint.Part1

		if isGrabbablePart(Part1) then
			SetAObjBuild(Part1)
		end
	end
end
AnchorObjectFunc2 = function(param, param2)
	if param == "AnchorK" and param2 == Enum.UserInputState.Begin then
		AnchorObjFuncBuildIG()
	end
end
CheckPrimPartOnCG = function(param)
	for _, v in ipairs(CompiledGroupsTable) do
		if v.primaryPart and v.primaryPart == param then
			if v.primaryPart:GetAttribute("IsAnchored") then
				return true
			end
		end
	end

	return false
end
IsHoldingAnchoredPart = function()
	local grabParts = WorkspaceService:FindFirstChild("GrabParts")

	if grabParts then
		local GrabPart = grabParts:FindFirstChild("GrabPart")
		local WeldConstraint = GrabPart and GrabPart:FindFirstChild("WeldConstraint")
		local Part1 = WeldConstraint and WeldConstraint.Part1

		if Part1 then
			for k, v in pairs(AnchorObjectsTable) do
				if Part1:IsDescendantOf(k) then
					return v.Model
				end
			end
		end
	end
end
UpdAnchoredGroup = function(charModel)
	for _, v in ipairs(CompiledGroupsTable) do
		if v.primaryPart and v.primaryPart == charModel then
			for _, item in ipairs(v.group) do
				if item.model ~= charModel then
					local bodypos = item.bodypos
					local bodygyro = item.bodygyro
					local PrimaryPart = charModel.PrimaryPart or charModel:FindFirstChildOfClass("BasePart")

					if PrimaryPart then
						if bodypos then
							bodypos.P = 40000
							bodypos.D = 200
							bodypos.Position = (PrimaryPart.CFrame * item.offset).Position
							task.wait()
							bodypos.Position += Vector3.new(0, 0.002, 0)
						end

						if bodygyro then
							bodygyro.P = 40000
							bodygyro.D = 200
							bodygyro.CFrame = PrimaryPart.CFrame * item.offset
						end
					end
				end
			end
		end
	end
end
CreateNoCollisionConstraintsCompile = function(param)
	for _, v in ipairs(CompiledGroupsTable) do
		if v.primaryPart and v.primaryPart == param then
			for _, item in pairs(v.group) do
				local model = item.model

				if model == param then
					for _, child in ipairs(model:GetChildren()) do
						if child:IsA("BasePart") then
							for _, item2 in pairs(v.group) do
								for _, subChild in ipairs(item2.model:GetChildren()) do
									if subChild:IsA("BasePart") then
										local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

										NoCollisionConstraint.Part0 = child
										NoCollisionConstraint.Part1 = subChild
										NoCollisionConstraint.Enabled = true
										NoCollisionConstraint.Parent = child
										table.insert(v.Nc_Group, NoCollisionConstraint)
									end
								end
							end
						end
					end
				end
			end
		end
	end
end
OBJStateBBGui = function(obj, param)
	local ObjectText = obj:FindFirstChild("ObjectText")

	if not ObjectText then
		ObjectText = Instance.new("BillboardGui")

		local TextLabel = Instance.new("TextLabel")
		local UITextSizeConstraint = Instance.new("UITextSizeConstraint")
		local UIAspectRatioConstraint = Instance.new("UIAspectRatioConstraint")
		local UIGradient = Instance.new("UIGradient")

		ObjectText.Name = "ObjectText"
		ObjectText.Parent = obj
		ObjectText.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		ObjectText.Active = true
		ObjectText.Adornee = obj
		ObjectText.AlwaysOnTop = true
		ObjectText.Size = UDim2.new(3, 0, 3, 0)
		ObjectText.Enabled = false
		TextLabel.Name = "State"
		TextLabel.Parent = ObjectText
		TextLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		TextLabel.BackgroundTransparency = 1
		TextLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
		TextLabel.Size = UDim2.new(1, 5, 0.34, 5)
		TextLabel.Font = Enum.Font.GothamBlack
		TextLabel.Text = ""
		TextLabel.TextColor3 = Color3.fromRGB(120, 255, 170)
		TextLabel.TextScaled = true
		TextLabel.TextSize = 28
		TextLabel.TextStrokeColor3 = Color3.fromRGB(10, 45, 20)
		TextLabel.TextStrokeTransparency = 0.25
		TextLabel.TextWrapped = true
		UIGradient.Parent = TextLabel
		UIGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 255, 210)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(110, 255, 170)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 170, 90))
		})
		UIGradient.Rotation = 90
		UITextSizeConstraint.Parent = TextLabel
		UITextSizeConstraint.MaxTextSize = 28
		UITextSizeConstraint.MinTextSize = 15
		UIAspectRatioConstraint.Parent = ObjectText
		UIAspectRatioConstraint.AspectRatio = 1.043
	end

	if typeof(param) == "string" then
		ObjectText.State.Text = param
		ObjectText.Enabled = true
	else
		ObjectText.Enabled = false
	end
end
RemoveCompileGroup = function(param)
	for i, v in ipairs(CompiledGroupsTable) do
		if v.primaryPart and v.primaryPart == param then
			for _, item in pairs(v.Nc_Group) do
				item:Destroy()
			end

			OBJStateBBGui(param)

			for _, item in pairs(v.gC) do
				item:Disconnect()
			end

			for _, item in pairs(v.group) do
				local model = item.model

				model:SetAttribute("Glue", false)
				model:SetAttribute("GluePrimary", false)
				model:SetAttribute("IsAnchored", false)
			end

			table.remove(CompiledGroupsTable, i)

			return
		end
	end
end
RemoveGroupCompName = function(enabled)
	if not enabled or enabled == "" then
		return false
	end

	for _, v in ipairs(CompiledGroupsTable) do
		if v.gN ~= enabled then
			continue
		end

		local primaryPart = v.primaryPart

		for _, item in pairs(v.group) do
			DisconnectObjectBuild(item.model)
		end

		RemoveCompileGroup(primaryPart)

		return true
	end

	return false
end
UpdCompileDD = function()
	if not buildSaveDropdown then
		return
	end

	local packetLagObjects = {}

	for _, v in ipairs(CompiledGroupsTable) do
		table.insert(packetLagObjects, v.gN)
	end

	buildSaveDropdown:Refresh(packetLagObjects, true)

	if not SelectedCompileGroup or not table.find(packetLagObjects, SelectedCompileGroup) then
		SelectedCompileGroup = nil
	end
end
CheckAnchPartsBuild = function()
	local num3 = 0
	local lineLagTargets = {}

	for k in pairs(AnchorObjectsTable) do
		if not IsInCompileGroup(k) then
			num3 += 1
		end
	end

	if num3 == 0 then
		return
	end

	if num3 == 1 then
		Rayfield:Notify({
			Title = "Error",
			Content = "Needs at least 2 anchored objects",
			Duration = 5
		})

		return
	end

	local item = IsHoldingAnchoredPart()

	if not item then
		Rayfield:Notify({
			Title = "Error",
			Content = "Hold one of your anchored objects",
			Duration = 5
		})

		return
	end

	for k in pairs(AnchorObjectsTable) do
		if not IsInCompileGroup(k) and CheckPrimPartOnCG(k) then
			RemoveCompileGroup(k)
		end
	end

	local text = "Group " .. tostring(#CompiledGroupsTable + 1)
	local lineLagLines = {}

	for _, v in pairs(AnchorObjectsTable) do
		local Model = v.Model
		local BodyPosition = v.BodyPosition
		local BodyGyro = v.BodyGyro
		local SB = v.SB

		if not IsInCompileGroup(Model) then
			local PartAnchored = v.PartAnchored
			local PrimaryPart = item.PrimaryPart or item:FindFirstChildOfClass("BasePart")

			if PrimaryPart and PartAnchored then
				local item2 = PrimaryPart.CFrame:ToObjectSpace(PartAnchored.CFrame)

				Model:SetAttribute("IsAnchored", false)

				if Model == item then
					BodyGyro.MaxTorque = Vector3.new()
					BodyPosition.MaxForce = Vector3.new()
					Model:SetAttribute("GluePrimary", true)
					ChangeSBStateBuild(SB, "GluePrimary")
				else
					ChangeSBStateBuild(SB, "Glue")
					Model:SetAttribute("Glue", true)
				end

				table.insert(lineLagLines, {
					model = Model,
					part = PartAnchored,
					offset = item2,
					bodypos = BodyPosition,
					bodygyro = BodyGyro
				})
			end
		end
	end

	table.insert(CompiledGroupsTable, {
		primaryPart = item,
		group = lineLagLines,
		Nc_Group = {},
		gC = lineLagTargets,
		gN = text
	})
	CreateNoCollisionConstraintsCompile(item)
	OBJStateBBGui(item, text)

	local connection = RunService.Heartbeat:Connect(function()
		UpdAnchoredGroup(item)
	end)

	table.insert(lineLagTargets, connection)
	UpdCompileDD()
end
UnanchAllBuild = function()
	for _, v in pairs(AnchorObjectsTable) do
		if not (typeof(v.PartAnchored) ~= "Instance" or IsInCompileGroup(v.Model)) then
			UnAnchorObjectBuild(v.PartAnchored)
		end
	end
end

local Build = Window:CreateTab("Build", "blocks")

do
	Build:CreateSection("Anchor/Compile Parts")
	Build:CreateToggle({
		Name = "Anchor Object (K)",
		CurrentValue = false,
		Flag = "AnchorKeybind",
		Callback = function(enabled)
			if enabled then
				game:GetService("ContextActionService"):BindAction("AnchorK", AnchorObjectFunc2, false, Enum.KeyCode.K)
			else
				game:GetService("ContextActionService"):UnbindAction("AnchorK")
			end
		end
	})
	Build:CreateButton({
		Name = "Anchor Object",
		Callback = AnchorObjFuncBuildIG
	})
	Build:CreateButton({
		Name = "Unanchor All",
		Callback = UnanchAllBuild
	})
	Build:CreateDivider()
	Build:CreateParagraph({
		Title = "Important!",
		Content = "When compiling a group, make sure the object you grab to compile it is ALWAYS at the lowest point the structure or else objects can clip through eachother!"
	})
	Build:CreateButton({
		Name = "Compile New Group",
		Callback = CheckAnchPartsBuild
	})
	buildSaveDropdown = Build:CreateDropdown({
		Name = "Compiled Groups",
		Options = {},
		CurrentOption = {},
		MultipleOptions = false,
		Callback = function(selectedOpts)
			if selectedOpts and selectedOpts[1] and selectedOpts[1] ~= "" then
				SelectedCompileGroup = selectedOpts[1]
			else
				SelectedCompileGroup = nil
			end
		end
	})
	Build:CreateButton({
		Name = "Delete Selected Group",
		Callback = function()
			if not SelectedCompileGroup or SelectedCompileGroup == "" then
				return
			end

			if RemoveGroupCompName(SelectedCompileGroup) then
				SelectedCompileGroup = nil
				UpdCompileDD()
			else
				SelectedCompileGroup = nil
				UpdCompileDD()
			end
		end
	})
end

Auto = Window:CreateTab("Auto", "bot")
Auto:CreateSection("Slot Machine")

do
	local label = Auto:CreateLabel("Slot Machine Time Remaining: ...")
	task.spawn(function()
		local timeText = waitChildPath(WorkspaceService, 15, "Slots", "Slots", "Screen", "SlotGui", "TimeLeftFrame", "TimeText")
		if timeText then
			label:Set("Slot Machine Time Remaining: " .. timeText.Text)
			timeText:GetPropertyChangedSignal("Text"):Connect(function()
				label:Set("Slot Machine Time Remaining: " .. timeText.Text)
			end)
		end
	end)
end

coinsMadeLabel = Auto:CreateLabel("Coins Made: 0")
lastKnownCoins = 0
local coinsMade = 0
task.spawn(function()
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)
	local coinsLabel = waitChildPath(playerGui, 15, "MenuGui", "TopRight", "CoinsFrame", "CoinsDisplay", "Coins")
	if not coinsLabel then
		return
	end
	lastKnownCoins = tonumber(coinsLabel.Text) or 0
	coinsLabel:GetPropertyChangedSignal("Text"):Connect(function()
		local newCoins = tonumber(coinsLabel.Text) or 0
		if lastKnownCoins < newCoins then
			coinsMade += newCoins - lastKnownCoins
			lastKnownCoins = newCoins
			coinsMadeLabel:Set("Coins Made: " .. coinsMade)
		end
	end)
end)

Auto:CreateToggle({
	Name = "Auto Spin Slot Machine",
	CurrentValue = false,
	Flag = "AutoSpin",
	Callback = function(enabled)
		autoSpinSlotsEnabled = enabled
	end
})

local connection

do
	Auto:CreateToggle({
		Name = "Notify When Ready",
		CurrentValue = false,
		Flag = "NotifySlot",
		Callback = function(enabled)
			if connection then
				connection:Disconnect()
				connection = nil
			end

			if enabled then
				local flag7 = false

				connection = RunService.Heartbeat:Connect(function()
					local flag8 = false

					if workspace:FindFirstChild("Slots") then
						for _, descendant in ipairs(workspace.Slots:GetDescendants()) do
							local shine = descendant:IsA("BasePart") and descendant.Name == "LightBall" and descendant:FindFirstChild("Shine")
							if shine and shine.Enabled then
								flag8 = true

								break
							end
						end
					end

					if flag8 and not flag7 then
						Rayfield:Notify({
							Title = "Slot Machine Ready",
							Content = "Go claim those coins bud",
							Duration = 5
						})
					end

					flag7 = flag8
				end)
			end
		end
	})
end

Auto:CreateSection("Plots")

do
	local Uhhhh = Auto:CreateLabel("Uhhhh")

	UpdatePlotLabel = function()
		Uhhhh:Set(GetPlotStatus())
	end
end

Auto:CreateDropdown({
	Name = "Select Plot",
	Options = {
		"Pink House",
		"Green House",
		"Haunted House",
		"Japanese House",
		"Blue House"
	},
	CurrentOption = { "Pink House" },
	MultipleOptions = false,
	Flag = "PlotClaimFL",
	Callback = function(selectedOpts)
		SelectedPTC = selectedOpts[1]
		UpdatePlotLabel()
	end
})
Auto:CreateToggle({
	Name = "Auto Claim Plot",
	CurrentValue = false,
	Flag = "AutoClaimPlot",
	Callback = function(enabled)
		AutoClaimPlot = enabled
	end
})
RunService.Heartbeat:Connect(function()
	UpdatePlotLabel()

	if not AutoClaimPlot then
		return
	end

	local item = GLOWV()

	if item then
		RefreshPlotTime(item)
	elseif not CheckPlotTaken() then
		ClaimSelectedPlot()
	end
end)
UpdatePlotLabel()
MapDestroyShurk = function()
	local item

	for _, child in ipairs(SpawnedInToys:GetChildren()) do
		if child.Name == "NinjaShuriken" then
			item = child
		end
	end

	return item
end
UnanchorVar = "RapeUFO1"
UnanchorFunc = function()
	if UnanchorVar == "RapeUFO1" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Body = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "OuterUFO", "Object", "ObjectModel", "Body")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Body.CFrame
			SetNetworkOwner:FireServer(Body, Body.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("OuterUFO")
		disableTweenAlign("InnerUFO")

		local item

		for i = 1, 12 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "OuterUFO", "Object", "ObjectModel", "Body"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Body.CFrame
	elseif UnanchorVar == "RapeUFO2" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Body = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "InnerUFO", "Object", "ObjectModel", "Body")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Body.CFrame
			SetNetworkOwner:FireServer(Body, Body.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("InnerUFO")
		disableTweenAlign("OuterUFO")

		local item

		for i = 1, 12 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "InnerUFO", "Object", "ObjectModel", "Body"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Body.CFrame
	elseif UnanchorVar == "RapeRock1" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Rock = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "LrgDebris", "Object", "ObjectModel", "Rock")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Rock.CFrame
			SetNetworkOwner:FireServer(Rock, Rock.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("LrgDebris")

		local item

		for i = 1, 12 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "LrgDebris", "Object", "ObjectModel", "Rock"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Rock.CFrame
	elseif UnanchorVar == "RapeRock2" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Rock = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "LrgDebris2", "Object", "ObjectModel", "Rock")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Rock.CFrame
			SetNetworkOwner:FireServer(Rock, Rock.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("LrgDebris2")

		local item

		for i = 1, 12 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "LrgDebris2", "Object", "ObjectModel", "Rock"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Rock.CFrame
	elseif UnanchorVar == "RapeCart" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Part = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "CaveCart", "Object", "ObjectModel", "Part")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Part.CFrame
			SetNetworkOwner:FireServer(Part, Part.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("CaveCart")

		local item

		for i = 1, 15 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "CaveCart", "Object", "ObjectModel", "Part"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Part.CFrame
	elseif UnanchorVar == "RapeTrain" then
		local savedCFrame = HumanoidRootPart.CFrame
		local Part = findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "Train", "Object", "ObjectModel", "Part")
		local startTime = tick()

		while tick() - startTime < 1 do
			HumanoidRootPart.CFrame = Part.CFrame
			SetNetworkOwner:FireServer(Part, Part.CFrame)
			task.wait()
		end

		HumanoidRootPart.CFrame = savedCFrame
		disableTweenAlign("Train")

		local item

		for i = 1, 12 do
			repeat
				task.wait()
			until LocalPlayer.CanSpawnToy.Value

			local shuriken = MapDestroyShurk()

			task.spawn(function()
				SpawnToy:InvokeServer("NinjaShuriken", HumanoidRootPart.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(-0.7351, 0.9028, 0.6173), Vector3.new(0, 59.667, 0))
			end)

			local spawnDeadline = os.clock() + 3
			while os.clock() < spawnDeadline do
				item = MapDestroyShurk()
				task.wait()
				if item and item ~= shuriken then
					break
				end
			end
			if not item or item == shuriken then
				continue
			end

			item.Name = "NinjaShuriken" .. i

			local StickyPart = item:WaitForChild("StickyPart")

			SetNetworkOwner:FireServer(StickyPart, StickyPart.CFrame)
			ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(StickyPart, findChildPath(WorkspaceService, "Map", "AlwaysHereTweenedObjects", "Train", "Object", "ObjectModel", "Part"), CFrame.new(0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 1, 0))
		end

		task.wait(4)
		Rayfield:Notify({
			Title = "Object Unanchored!",
			Content = "If not, please rerun this function!",
			Duration = 7
		})
		HumanoidRootPart.CFrame = Part.CFrame
	end
end
ControlTrainFunc = function()
	ControlTSpeed = ControlTSpeed or 200
	ControlTrainSeat = nil

	local ObjectModel = workspace:WaitForChild("Map"):WaitForChild("AlwaysHereTweenedObjects"):WaitForChild("Train"):WaitForChild("Object"):WaitForChild("ObjectModel")

	for _, descendant in ipairs(ObjectModel:GetDescendants()) do
		if descendant:IsA("Seat") and not descendant.Occupant then
			ControlTrainSeat = descendant

			break
		end
	end

	if not ControlTrainSeat then
		Rayfield:Notify({
			Title = "Error",
			Content = "Train was deleted, or all seats are taken!",
			Duration = 5
		})

		return
	end

	HumanoidRootPart.CFrame = ControlTrainSeat.CFrame + Vector3.new(0, 2, 0)
	ControlTrainSeat:Sit(Humanoid)

	local sitDeadline = os.clock() + 5
	repeat
		task.wait()
	until Humanoid.Sit or os.clock() >= sitDeadline
	if not Humanoid.Sit then
		return
	end

	local state8
	local activeConn5 = SpawnedInToys.ChildAdded:Connect(function(child)
		if not state8 and child:IsA("Model") and child.Name == "FoodHamburger" then
			state8 = child
		end
	end)

	ReplicatedStorage:WaitForChild("MenuToys"):WaitForChild("SpawnToyRemoteFunction"):InvokeServer("FoodHamburger", HumanoidRootPart.CFrame * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0, -40, 0))

	local burgerDeadline = os.clock() + 5
	repeat
		task.wait()
	until state8 or os.clock() >= burgerDeadline
	if not state8 then
		if activeConn5 then
			activeConn5:Disconnect()
		end
		return
	end

	if activeConn5 then
		activeConn5:Disconnect()
	end

	state8.Name = "ControlBurger"
	task.wait(0.3)
	HamburgControlT = {}

	if state8:IsA("Model") and state8.Name == "ControlBurger" and state8:FindFirstChild("HoldPart") then
		if state8.HoldPart:FindFirstChild("HoldItemRemoteFunction") then
			for _, descendant in ipairs(state8:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.Transparency = 1
				end
			end

			table.insert(HamburgControlT, state8)
		end
	end

	if #HamburgControlT > 0 then
		state8.HoldPart.HoldItemRemoteFunction:InvokeServer(state8, Character)
	end

	task.wait(1)

	local BodyVelocity = Instance.new("BodyVelocity")

	BodyVelocity.Name = 32
	BodyVelocity.Parent = HumanoidRootPart
	BodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)

	local BodyGyro = Instance.new("BodyGyro")

	BodyGyro.Name = 64
	BodyGyro.Parent = HumanoidRootPart
	BodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	BodyGyro.P = 1000
	BodyGyro.D = 50

	local ControlModule

	if LocalPlayer.PlayerGui:FindFirstChild("ContextActionGui") then
		ControlModule = require(LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
	end

	local activeConn6
	local activeConn7

	activeConn6 = RunService.RenderStepped:Connect(function()
		if Character and Humanoid.SeatPart then
			local activeCam = workspace.CurrentCamera
			local offsetVec = Vector3.new()

			BodyGyro.CFrame = activeCam.CFrame

			if ControlModule then
				local moveVector = ControlModule:GetMoveVector()

				offsetVec = offsetVec + activeCam.CFrame.RightVector * (moveVector.X * ControlTSpeed) - activeCam.CFrame.LookVector * (moveVector.Z * ControlTSpeed)
			else
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then
					offsetVec += activeCam.CFrame.LookVector * ControlTSpeed
				end

				if UserInputService:IsKeyDown(Enum.KeyCode.S) then
					offsetVec -= activeCam.CFrame.LookVector * ControlTSpeed
				end

				if UserInputService:IsKeyDown(Enum.KeyCode.D) then
					offsetVec += activeCam.CFrame.RightVector * ControlTSpeed
				end

				if UserInputService:IsKeyDown(Enum.KeyCode.A) then
					offsetVec -= activeCam.CFrame.RightVector * ControlTSpeed
				end
			end

			BodyVelocity.Velocity = offsetVec
		else
			BodyVelocity:Destroy()
			BodyGyro:Destroy()
			activeConn6:Disconnect()

			if activeConn7 then
				activeConn7:Disconnect()
			end
		end
	end)
	activeConn7 = Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		if not Humanoid.SeatPart then
			BodyVelocity:Destroy()
			BodyGyro:Destroy()
			activeConn6:Disconnect()
			activeConn7:Disconnect()
		end
	end)
end
LineLagOn = false
LagLines = 200
LineLagRunConn = 0
LineLag = function(enabled)
	if enabled then
		local item, item2 = CanRunDestructiveFeatures()

		if not item then
			Rayfield:Notify({
				Title = "Admin in game!",
				Content = "Cannot run lag server while " .. (IsSuperAdmin(item2) and "Owner" or "admin") .. " " .. item2.Name .. " is in the server",
				Duration = 5
			})

			return
		end
	end

	LineLagOn = enabled
	LineLagRunConn += 1

	if not enabled then
		return
	end

	local lineLagRunConnRef = LineLagRunConn

	task.spawn(function()
		local num3 = 0
		local startTime = os.clock()

		while LineLagOn and lineLagRunConnRef == LineLagRunConn do
			if OSKickServerON then
				RunService.Heartbeat:Wait()
			else
				local startTime2 = os.clock()
				local val = startTime2 - startTime

				startTime = startTime2
				num3 += math.max(1, LagLines or 180) * val

				local SpawnLocation = workspace:FindFirstChild("SpawnLocation")
				local CreateGrabLine = ReplicatedStorage.GrabEvents:FindFirstChild("CreateGrabLine")

				if SpawnLocation and CreateGrabLine then
					local item = math.min(math.floor(num3), 4)

					num3 -= item

					for i = 1, item do
						pcall(function()
							CreateGrabLine:FireServer(SpawnLocation, CFrame.new(2e9, 0, 2e9))
						end)
					end
				end

				RunService.Heartbeat:Wait()
			end
		end
	end)
end
PacketLagOn = false
PacketLagID = 0
PacketAmounts = 100
PacketLagFirer = function(param, param2)
	pcall(function()
		param:FireServer(param2)
	end)
end
StartDaPacketsboi = function(enabled)
	PacketLagOn = enabled
	PacketLagID += 1

	local packetLagIDRef = PacketLagID

	if not enabled then
		return
	end

	local ExtendGrabLine = ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("ExtendGrabLine")
	local item = string.rep("abcdefghijklmnopqrstuvwxyz1234567890rep👩‍👩‍👧‍👦🏳️‍⚧️🏳️‍🌈🧕🏿", 180 * PacketAmounts)

	task.spawn(function()
		local num3 = 0

		while PacketLagOn and packetLagIDRef == PacketLagID do
			local startTime = os.clock()

			if startTime - num3 >= 0.45 then
				num3 = startTime
				PacketLagFirer(ExtendGrabLine, item)
			end

			RunService.Heartbeat:Wait()
		end
	end)
end
PencilStick = false
PencilStickPending = false
PencilStickCooldown = 0
PencilStickToy = nil
PencilStickyPart = nil
PencilSoundPart = nil
MakePenis = function()
	if not Character or not HumanoidRootPart then
		return
	end

	local Torso = Character:FindFirstChild("Torso")

	if not Torso then
		return
	end

	if not LocalPlayer.CanSpawnToy.Value then
		LocalPlayer.CanSpawnToy.Changed:Wait()
	end

	PencilStickToy = nil
	PencilStickyPart = nil
	PencilSoundPart = nil
	SpawnToy:InvokeServer("ToolPencil", CFrame.new(HumanoidRootPart.Position) + Vector3.new(0, 0, 15), Vector3.new(0, 0, 0))

	local val = os.clock() + 1

	while true do
		PencilStickToy = SpawnedInToys:FindFirstChild("ToolPencil")
		PencilStickyPart = PencilStickToy and PencilStickToy:FindFirstChild("StickyPart")
		PencilSoundPart = PencilStickToy and PencilStickToy:FindFirstChild("SoundPart", true)

		if not PencilStickyPart or not PencilSoundPart then
			RunService.Heartbeat:Wait()

			if not (val < os.clock()) then
				continue
			end
		end

		break
	end

	if not PencilStickToy or not PencilStickyPart or not PencilSoundPart then
		return
	end

	SetNetworkOwnerF(PencilSoundPart)
	ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(PencilStickyPart, Torso, CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0))

	for _, child in ipairs(PencilStickToy:GetChildren()) do
		if child:IsA("Part") then
			child.CanQuery = false
		end
	end
end
HoldItems = {}
HoldItemsVarIG = "HoldAndDrop"
HoldItemsFunc = function()
	HoldItems = {}

	if HoldItemsVarIG == "HoldAndDrop" then
		for _, descendant in ipairs(workspace:GetDescendants()) do
			local HoldPart = descendant:FindFirstChild("HoldPart")

			if HoldPart then
				local HoldItemRemoteFunction = HoldPart:FindFirstChild("HoldItemRemoteFunction")
				local DropItemRemoteFunction = HoldPart:FindFirstChild("DropItemRemoteFunction")

				if HoldItemRemoteFunction and DropItemRemoteFunction then
					table.insert(HoldItems, {
						item = descendant,
						hold = HoldItemRemoteFunction,
						drop = DropItemRemoteFunction
					})
				end
			end
		end

		for _, v in ipairs(HoldItems) do
			v.hold:InvokeServer(v.item, Character)
			task.wait()
			v.drop:InvokeServer(v.item, HumanoidRootPart.CFrame, Vector3.new())
			task.wait()
		end
	elseif HoldItemsVarIG == "HoldAndUse" then
		local Use = game:GetService("ReplicatedStorage"):WaitForChild("HoldEvents"):WaitForChild("Use")

		for _, descendant in ipairs(workspace:GetDescendants()) do
			local HoldPart = descendant:FindFirstChild("HoldPart")

			if HoldPart then
				local HoldItemRemoteFunction = HoldPart:FindFirstChild("HoldItemRemoteFunction")

				if HoldItemRemoteFunction then
					table.insert(HoldItems, {
						item = descendant,
						hold = HoldItemRemoteFunction
					})
				end
			end
		end

		for _, v in ipairs(HoldItems) do
			v.hold:InvokeServer(v.item, Character)
			task.wait()
			Use:FireServer(v.item)
			task.wait()
		end
	end
end
OSPlotToBreak = { "Plot2" }
ActivePlotsToBreak = {}
TrackedOSPlotBreak = {}
PlotBreakAccountForPing = function()
	local num3 = 80

	pcall(function()
		num3 = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)

	return math.clamp(num3 / 1000 + 0.2, 0.28, 1)
end
RetryPlotBreakDelay = function(param)
	local item = TrackedOSPlotBreak[param]
	local Fails = item and item.Fails or 0

	return math.clamp(PlotBreakAccountForPing() + Fails * 0.35, 0.45, 2.5)
end
OSPlotBreakInPlot = function()
	local oSPlotBreakInPlotRef = LocalPlayer:FindFirstChild("OSPlotBreakInPlot")

	return oSPlotBreakInPlotRef and oSPlotBreakInPlotRef.Value
end
ShurikenPlotBreakOffset = function(param)
	return param == "Plot5" and CFrame.new(-1e12, -1e12, -1e12) or CFrame.new(1e12, 1e12, 1e12)
end
for idx = 1, 5 do
	do
		local childObj = WorkspaceService:WaitForChild("Plots"):WaitForChild("Plot" .. idx)
		local PlotArea = childObj:WaitForChild("PlotArea")
		local Barrier = childObj:WaitForChild("Barrier")

		PlotArea:SetAttribute("PlotBarrierMain", true)
		PlotArea.Name = "PlotBarrier"
		PlotArea.Parent = Barrier
	end

end
PlotToOSBreak = function(param)
	local Barrier = WorkspaceService:WaitForChild("Plots"):WaitForChild(param):WaitForChild("Barrier")

	for _, child in ipairs(Barrier:GetChildren()) do
		if child:GetAttribute("PlotBarrierMain") then
			return child
		end
	end

	return Barrier:WaitForChild("PlotBarrier")
end
AntiSkidding = function()
	local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui")
	local MenuGui = PlayerGui and PlayerGui:FindFirstChild("MenuGui")
	local Menu = MenuGui and MenuGui:FindFirstChild("Menu")
	local TabContents = Menu and Menu:FindFirstChild("TabContents")
	local ToyDestroy = TabContents and TabContents:FindFirstChild("ToyDestroy")

	return ToyDestroy and ToyDestroy:FindFirstChild("Contents")
end
DestroyShurikenFrames = function(param)
	local val = tick() + (param or 2)

	repeat
		local item = AntiSkidding()

		if item then
			for _, child in ipairs(item:GetChildren()) do
				if child.Name == "NinjaShuriken" then
					child:Destroy()
				end
			end
		end

		task.wait()
	until val < tick()
end
SpawnShurkForPlotBreak = function(param)
	if not LocalPlayer.CanSpawnToy.Value then
		LocalPlayer.CanSpawnToy.Changed:Wait()
	end

	local state8
	local connection

	connection = SpawnedInToys.ChildAdded:Connect(function(child)
		if child.Name == "NinjaShuriken" then
			state8 = child
			connection:Disconnect()
		end
	end)
	task.spawn(DestroyShurikenFrames, math.max(2, PlotBreakAccountForPing() * 5))
	task.spawn(function()
		SpawnToy:InvokeServer("NinjaShuriken", param, Vector3.new())
	end)

	local val = tick() + math.max(1.2, PlotBreakAccountForPing() * 4)

	while true do
		task.wait()

		if state8 then
			break
		elseif val < tick() then
			break
		end
	end

	if connection and connection.Connected then
		connection:Disconnect()
	end

	task.spawn(DestroyShurikenFrames, math.max(2, PlotBreakAccountForPing() * 5))

	return state8
end
AntiPlotBreakRemove = function(enabled)
	if not enabled or not enabled.Sticky or not enabled.Sticky.Parent or not enabled.PlotToOSBreak then
		return false
	end

	local StickyWeld = enabled.Sticky:FindFirstChild("StickyWeld")

	if StickyWeld then
		return StickyWeld.Part0 == enabled.PlotToOSBreak or StickyWeld.Part1 == enabled.PlotToOSBreak
	end

	return false
end
TrackedPlotBreakFunc = function(param)
	local item = TrackedOSPlotBreak[param]

	if item and item.Toy and item.Toy.Parent then
		pcall(function()
			DestroyToy:FireServer(item.Toy)
		end)
	end

	TrackedOSPlotBreak[param] = {
		Fails = item and item.Fails or 0,
		NextTry = tick() + RetryPlotBreakDelay(param),
		Busy = false
	}
end
StickExistingOSPlotBreak = function(param)
	local item = TrackedOSPlotBreak[param]

	if not item or not item.Sticky or not item.Sticky.Parent or not item.PlotToOSBreak then
		return false
	end

	SetNetworkOwner:FireServer(item.Sticky, item.Sticky.CFrame)
	ReplicatedStorage:WaitForChild("PlayerEvents"):WaitForChild("StickyPartEvent"):FireServer(item.Sticky, item.PlotToOSBreak, ShurikenPlotBreakOffset(param))
	item.LastStick = tick()
	task.wait(PlotBreakAccountForPing())

	return AntiPlotBreakRemove(item)
end
SpawnShurkAndStickPlot = function(param)
	if OSPlotBreakInPlot() then
		return
	end

	local isReady = TrackedOSPlotBreak[param] or {}

	if isReady.Busy then
		return
	end

	if isReady.NextTry and tick() < isReady.NextTry then
		return
	end

	isReady.Busy = true
	TrackedOSPlotBreak[param] = isReady

	local item = SpawnShurkForPlotBreak(HumanoidRootPart.CFrame * CFrame.new(5, 10, 20))

	if not item then
		isReady.Fails = (isReady.Fails or 0) + 1
		isReady.Busy = false
		isReady.NextTry = tick() + RetryPlotBreakDelay(param)

		return
	end

	item.Name = ""
	item:SetAttribute("PlotTag", param)

	local StickyPart = item:WaitForChild("StickyPart", PlotBreakAccountForPing() * 4)

	if not StickyPart then
		pcall(function()
			DestroyToy:FireServer(item)
		end)
		isReady.Fails = (isReady.Fails or 0) + 1
		isReady.Busy = false
		isReady.NextTry = tick() + RetryPlotBreakDelay(param)

		return
	end

	TrackedOSPlotBreak[param] = {
		Toy = item,
		Sticky = StickyPart,
		PlotToOSBreak = PlotToOSBreak(param),
		LastStick = 0,
		LastCheck = 0,
		Misses = 0,
		Fails = isReady.Fails or 0,
		Busy = true,
		SpawnedAt = tick()
	}

	local item2 = StickExistingOSPlotBreak(param)

	if TrackedOSPlotBreak[param] then
		TrackedOSPlotBreak[param].Busy = false
		TrackedOSPlotBreak[param].Misses = item2 and 0 or 1

		local item3 = TrackedOSPlotBreak[param]
		local fails = item2 and 0

		if not fails then
			fails = (TrackedOSPlotBreak[param].Fails or 0) + 1
		end

		item3.Fails = fails

		local item4 = TrackedOSPlotBreak[param]

		if item2 then
		end

		item4.NextTry = tick() + RetryPlotBreakDelay(param)
	end
end
PlotNeedsToBeBroken = function(param)
	local item = TrackedOSPlotBreak[param]

	if not item then
		return true
	end

	if item.Busy then
		return false
	end

	if item.NextTry and tick() < item.NextTry then
		return false
	end

	if item.Toy == nil and item.Sticky == nil then
		return true
	end

	if not item.Toy or not item.Toy.Parent then
		return true
	end

	if item.Sticky and item.Sticky.Parent then
		return false
	end

	return true
end
HandlePlot = function(param)
	if OSPlotBreakInPlot() then
		return
	end

	local item = TrackedOSPlotBreak[param]

	if PlotNeedsToBeBroken(param) then
		SpawnShurkAndStickPlot(param)

		return
	end

	if not item or item.Busy then
		return
	end

	if tick() - (item.LastCheck or 0) < math.max(PlotBreakAccountForPing(), 0.65) then
		return
	end

	item.LastCheck = tick()

	if AntiPlotBreakRemove(item) then
		item.Misses = 0
		item.Fails = 0

		local PartOwner = item.Sticky:FindFirstChild("PartOwner")

		if PartOwner and PartOwner.Value ~= LocalPlayer.Name then
			SetNetworkOwner:FireServer(item.Sticky, item.Sticky.CFrame)
		end

		return
	end

	item.Misses = (item.Misses or 0) + 1

	if not (item.Misses <= 4) then
		item.Fails = (item.Fails or 0) + 1
		TrackedPlotBreakFunc(param)

		return
	end

	local startTime = tick()
	local LastStick = item.LastStick or 0

	if math.max(PlotBreakAccountForPing(), 0.65) < startTime - LastStick then
		StickExistingOSPlotBreak(param)
	end
end
RunService.Heartbeat:Connect(function()
	if OSPlotBreakInPlot() then
		return
	end

	for k in pairs(ActivePlotsToBreak) do
		HandlePlot(k)
	end
end)

do
	local op = Window:CreateTab("OP", "infinity")

	op:CreateSection("Server Lag")
	op:CreateLabel("These functions can spike ping heavily! (mainly only on packet lag)")
	op:CreateSlider({
		Name = "Number Of Lines",
		Range = {
			100,
			600
		},
		Increment = 1,
		CurrentValue = 200,
		Flag = "ServLagSlider",
		Callback = function(sliderVal)
			LagLines = sliderVal
		end
	})
	op:CreateToggle({
		Name = "Line Lag Server",
		CurrentValue = false,
		Flag = "ServLagToggle",
		Callback = function(enabled)
			LineLag(enabled)
		end
	})
	op:CreateSlider({
		Name = "Packet Amount",
		Range = {
			100,
			1000
		},
		Increment = 1,
		CurrentValue = 100,
		Flag = "PacketAmountSlid",
		Callback = function(sliderVal)
			PacketAmounts = sliderVal
		end
	})
	op:CreateToggle({
		Name = "Packet Lag Server",
		CurrentValue = false,
		Flag = "PacketLagT",
		Callback = function(enabled)
			StartDaPacketsboi(enabled)
		end
	})
	op:CreateSection("Break Plot Barriers V2 (grab people in plots)")

	local buildCategoryMap = {
		["Pink House"] = "Plot2",
		["Green House"] = "Plot1",
		["Haunted House"] = "Plot3",
		["Japanese House"] = "Plot5",
		["Blue House"] = "Plot4"
	}
	local buildColorList = {
		Plot1 = "Green House",
		Plot2 = "Pink House",
		Plot3 = "Haunted House",
		Plot4 = "Blue House",
		Plot5 = "Japanese House"
	}

	OSPlotNamesText = function(param)
		local buildItemEntries = {}

		for _, v in ipairs(param) do
			table.insert(buildItemEntries, buildColorList[v] or v)
		end

		if #buildItemEntries == 0 then
			return ""
		end

		if #buildItemEntries == 1 then
			return buildItemEntries[1]
		end

		if #buildItemEntries == 2 then
			return buildItemEntries[1] .. " and " .. buildItemEntries[2]
		end

		return table.concat(buildItemEntries, ", ", 1, #buildItemEntries - 1) .. ", and " .. buildItemEntries[#buildItemEntries]
	end
	op:CreateDropdown({
		Name = "Select Plots",
		Options = {
			"Pink House",
			"Green House",
			"Haunted House",
			"Japanese House",
			"Blue House"
		},
		CurrentOption = { "Pink House" },
		MultipleOptions = true,
		Callback = function(selectedOpts)
			OSPlotToBreak = {}

			local buildUndoStack = {}
			local isReady = selectedOpts or {}

			for _, v in ipairs(isReady) do
				local item = buildCategoryMap[v]

				if item and not buildUndoStack[item] then
					buildUndoStack[item] = true
					table.insert(OSPlotToBreak, item)
				end
			end
		end
	})
	op:CreateButton({
		Name = "Break Plot Barrier",
		Callback = function()
			local buildSpawnQueue = {}

			for _, v in ipairs(OSPlotToBreak) do
				ActivePlotsToBreak[v] = true
				table.insert(buildSpawnQueue, v)

				local item = TrackedOSPlotBreak[v]

				if item and item.Toy and item.Toy.Parent and item.Sticky and item.Sticky.Parent then
					if not AntiPlotBreakRemove(item) then
						StickExistingOSPlotBreak(v)
					end
				else
					SpawnShurkAndStickPlot(v)
				end
			end

			if #buildSpawnQueue > 0 then
				Rayfield:Notify({
					Title = "Success",
					Content = "Broke " .. OSPlotNamesText(buildSpawnQueue),
					Duration = 4
				})
			end
		end
	})
	op:CreateButton({
		Name = "Fix Plot Barrier",
		Callback = function()
			local buildTrackedParts = {}

			for _, v in ipairs(OSPlotToBreak) do
				ActivePlotsToBreak[v] = nil
				table.insert(buildTrackedParts, v)

				local item = TrackedOSPlotBreak[v]

				if item and item.Toy and item.Toy.Parent then
					pcall(function()
						DestroyToy:FireServer(item.Toy)
					end)
				end

				TrackedOSPlotBreak[v] = nil
			end

			if #buildTrackedParts > 0 then
				Rayfield:Notify({
					Title = "Success",
					Content = "Fixed " .. OSPlotNamesText(buildTrackedParts),
					Duration = 4
				})
			end
		end
	})
	op:CreateSection("Control Objects")
	op:CreateLabel("TIP: use massless grab to grab unanchored objects!")
	op:CreateDropdown({
		Name = "Object To Unanchor",
		Options = {
			"Outer UFO",
			"Inner UFO",
			"Train",
			"Large Rock 1",
			"Large Rock 2",
			"Cave Cart"
		},
		CurrentOption = { "Outer UFO" },
		MultipleOptions = false,
		Flag = "ObjectUnanchorDD",
		Callback = function(selectedOpts)
			UnanchorVar = ({
				["Outer UFO"] = "RapeUFO1",
				["Inner UFO"] = "RapeUFO2",
				["Large Rock 1"] = "RapeRock1",
				["Large Rock 2"] = "RapeRock2",
				["Cave Cart"] = "RapeCart",
				Train = "RapeTrain"
			})[selectedOpts[1]]
		end
	})
	op:CreateButton({
		Name = "Unanchor Object",
		Callback = function()
			UnanchorFunc()
		end
	})
	op:CreateSlider({
		Name = "Control Train Speed",
		Range = {
			100,
			1000
		},
		Increment = 1,
		Suffix = "",
		CurrentValue = 200,
		Flag = "ControlTrainSpeed",
		Callback = function(sliderVal)
			ControlTSpeed = sliderVal
		end
	})
	op:CreateButton({
		Name = "Control Train",
		Callback = function()
			Humanoid.Sit = true
			task.wait(0.1)
			Humanoid.Sit = false
			task.wait(0.2)
			Rayfield:Notify({
				Title = "Important!",
				Content = "Make sure nobody is sitting on the train, or this will NOT work",
				Duration = 7
			})
			ControlTrainFunc()
		end
	})
	op:CreateSection("Fun")
	op:CreateLabel("NOTE: Spamming sounds will make you unable to see chat logs!")
	ChatSpamOn = false
	SelectedSpamSound = "oof"
	SpamChatConn = nil
	op:CreateDropdown({
		Name = "Sound To Send",
		Options = {
			"oof",
			"kick",
			"cry",
			"Haha",
			"Whistle",
			"Dad",
			"Mom",
			"oi",
			"yey",
			"monkey",
			"pew",
			"grr",
			"one",
			"two",
			"three",
			"four",
			"five",
			"blablabla",
			"ew",
			"pizza",
			"num",
			"lick",
			"sing",
			"yeehaw",
			"elite",
			"sick",
			"Hehe",
			"caw",
			"ahh",
			"sh",
			"ree",
			"oo"
		},
		CurrentOption = { "oof" },
		MultipleOptions = false,
		Callback = function(selectedOpts)
			SelectedSpamSound = typeof(selectedOpts) == "table" and selectedOpts[1] or selectedOpts
		end
	})
	op:CreateToggle({
		Name = "Send Chat Sound",
		CurrentValue = false,
		Callback = function(enabled)
			ChatSpamOn = enabled

			if SpamChatConn then
				SpamChatConn:Disconnect()
				SpamChatConn = nil
			end

			if ChatSpamOn then
				local num3 = 0

				SpamChatConn = RunService.Heartbeat:Connect(function(dt)
					if not ChatSpamOn then
						return
					end

					num3 += dt

					if num3 >= 0.1 then
						num3 = 0

						local rbxGeneral = findChildPath(game:GetService("TextChatService"), "TextChannels", "RBXGeneral")
						if rbxGeneral then
							pcall(function()
								rbxGeneral:SendAsync("/clear " .. tostring(SelectedSpamSound))
							end)
						end
					end
				end)
			end
		end
	})
	op:CreateDropdown({
		Name = "Do with hold items:",
		Options = {
			"Hold And Drop",
			"Hold And Use"
		},
		CurrentOption = { "Hold And Drop" },
		MultipleOptions = false,
		Flag = "HoldItemsActionDD",
		Callback = function(selectedOpts)
			HoldItemsVarIG = ({
				["Hold And Drop"] = "HoldAndDrop",
				["Hold And Use"] = "HoldAndUse"
			})[selectedOpts[1]]
		end
	})
	op:CreateButton({
		Name = "Hold All Items",
		Callback = function()
			HoldItemsFunc()
		end
	})
	op:CreateDivider()
	op:CreateToggle({
		Name = "Pencil Penis",
		CurrentValue = false,
		Flag = "PencilPP",
		Callback = function(enabled)
			PencilStick = enabled

			if enabled then
				task.spawn(function()
					while PencilStick and task.wait() do
						pcall(function()
							if not Character or not HumanoidRootPart then
								return
							end

							local Torso = Character:FindFirstChild("Torso")

							if not Torso then
								return
							end

							if not PencilStickToy or not PencilStickToy.Parent or not PencilStickyPart or not PencilStickyPart.Parent or not PencilSoundPart or not PencilSoundPart.Parent then
								MakePenis()

								return
							end

							if PencilSoundPart:FindFirstChild("PartOwner") and PencilSoundPart.PartOwner.Value ~= LocalPlayer.Name then
								SetNetworkOwnerF(PencilSoundPart)
							end

							if PencilStickyPart:FindFirstChild("StickyWeld") then
								if PencilStickyPart.StickyWeld.Part1 == Torso then
									PencilStickPending = false
								elseif not PencilStickPending and PencilStickCooldown < tick() then
									PencilStickPending = true
									PencilStickCooldown = tick() + 1
									SetNetworkOwnerF(PencilSoundPart)
									ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(PencilStickyPart, Torso, CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0))
									task.delay(0.75, function()
										PencilStickPending = false
									end)
								end
							elseif not PencilStickPending and PencilStickCooldown < tick() then
								PencilStickPending = true
								PencilStickCooldown = tick() + 1
								SetNetworkOwnerF(PencilSoundPart)
								ReplicatedStorage.PlayerEvents.StickyPartEvent:FireServer(PencilStickyPart, Torso, CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0))
								task.delay(0.75, function()
									PencilStickPending = false
								end)
							end

							task.wait(0.2)

							if PencilSoundPart and HumanoidRootPart and (PencilSoundPart.Position - HumanoidRootPart.Position).Magnitude > 30 then
								if PencilStickToy and PencilStickToy.Parent then
									DestroyToy:FireServer(PencilStickToy)
								end

								PencilStickToy = nil
								PencilStickyPart = nil
								PencilSoundPart = nil
								PencilStickPending = false
								PencilStickCooldown = 0
							end
						end)
					end
				end)
			else
				PencilStickPending = false
				PencilStickCooldown = 0

				if PencilStickToy and PencilStickToy.Parent then
					DestroyToy:FireServer(PencilStickToy)
				end

				PencilStickToy = nil
				PencilStickyPart = nil
				PencilSoundPart = nil
			end
		end
	})
	op:CreateButton({
		Name = "Buy Pencil (50 coins)",
		Callback = function()
			ReplicatedStorage.MenuToys.BuyToyRemoteFunction:InvokeServer("ToolPencil")
		end
	})
end

CustomBlackHoles = {}
BlackHoleSkin = "Normal"
BlackHoleTextures = {
	Nebula = "rbxassetid://132191783686300",
	["Blue Rim"] = "rbxassetid://17066801130",
	["Hollow Purple"] = "rbxassetid://16114428882",
	Fireball = "rbxassetid://73893646048142",
	["Infinite Void"] = "rbxassetid://18296126559",
	Particle = "rbxassetid://18352762091"
}
DeleteOrigBlackHole = function()
	for k, v in pairs(CustomBlackHoles) do
		if v then
			v:Destroy()
		end

		local Hole = k and k:FindFirstChild("Hole", 2)
		local BillboardGui = Hole and Hole:FindFirstChild("BillboardGui", 2)
		local Large = BillboardGui and BillboardGui:FindFirstChild("Large", 2)
		local Small = BillboardGui and BillboardGui:FindFirstChild("Small", 2)

		if Hole then
			Hole.Transparency = 0
		end

		if Large then
			Large.ImageTransparency = 0
		end

		if Small then
			Small.ImageTransparency = 0
		end

		CustomBlackHoles[k] = nil
	end
end
NewBlackHole = function(obj)
	if BlackHoleSkin == "Normal" or CustomBlackHoles[obj] then
		return
	end

	local Hole = obj:FindFirstChild("Hole", true)

	if not Hole or not Hole:IsA("BasePart") then
		return
	end

	local BillboardGui = Hole:FindFirstChild("BillboardGui")
	local Large = BillboardGui and BillboardGui:FindFirstChild("Large")
	local Small = BillboardGui and BillboardGui:FindFirstChild("Small")

	if not BillboardGui or not Large then
		return
	end

	Hole.Transparency = 1
	Large.ImageTransparency = 1

	if Small then
		Small.ImageTransparency = 1
	end

	local Model = Instance.new("Model")

	Model.Name = "CustomBlackHole"
	Model.Parent = WorkspaceService

	local Part = Instance.new("Part")

	Part.Name = "Hole"
	Part.Anchored = true
	Part.CanCollide = false
	Part.CanTouch = false
	Part.CanQuery = false
	Part.Transparency = 1
	Part.Size = Hole.Size
	Part.CFrame = Hole.CFrame
	Part.Parent = Model

	local BillboardGui2 = Instance.new("BillboardGui")

	BillboardGui2.Name = "BillboardGui"
	BillboardGui2.Adornee = Part
	BillboardGui2.Parent = Part

	local ImageLabel = Instance.new("ImageLabel")

	ImageLabel.Name = "Large"
	ImageLabel.BackgroundTransparency = 1
	ImageLabel.Image = BlackHoleTextures[BlackHoleSkin]
	ImageLabel.Parent = BillboardGui2
	CustomBlackHoles[obj] = Model
	task.spawn(function()
		while BlackHoleSkin ~= "Normal" and obj.Parent and Hole.Parent and Model.Parent and Part.Parent do
			Hole.Transparency = 1
			Large.ImageTransparency = 1

			if Small then
				Small.ImageTransparency = 1
			end

			Part.CFrame = Hole.CFrame
			Part.Size = Hole.Size
			BillboardGui2.Size = BillboardGui.Size
			BillboardGui2.StudsOffset = BillboardGui.StudsOffset
			BillboardGui2.AlwaysOnTop = BillboardGui.AlwaysOnTop
			BillboardGui2.LightInfluence = BillboardGui.LightInfluence
			BillboardGui2.MaxDistance = BillboardGui.MaxDistance
			BillboardGui2.Enabled = BillboardGui.Enabled
			ImageLabel.Image = BlackHoleTextures[BlackHoleSkin]
			ImageLabel.Size = Large.Size
			ImageLabel.Position = Large.Position
			ImageLabel.AnchorPoint = Large.AnchorPoint
			ImageLabel.Rotation = Large.Rotation
			ImageLabel.ImageTransparency = 0
			ImageLabel.ScaleType = Large.ScaleType
			ImageLabel.ZIndex = Large.ZIndex
			task.wait()
		end

		if Model.Parent then
			Model:Destroy()
		end

		CustomBlackHoles[obj] = nil
	end)
end
ChangeCurrentBH = function()
	DeleteOrigBlackHole()

	if BlackHoleSkin == "Normal" then
		return
	end

	for _, descendant in ipairs(WorkspaceService:GetDescendants()) do
		if descendant.Name == "BlackHoleKick" then
			NewBlackHole(descendant)
		end
	end
end
WorkspaceService.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "BlackHoleKick" then
		task.wait()
		NewBlackHole(descendant)
	end
end)
MapChangeSave = {}
SaveMapTextures = function(param, param2)
	MapChangeSave[param] = MapChangeSave[param] or {}

	if MapChangeSave[param][param2] == nil then
		MapChangeSave[param][param2] = param[param2]
	end
end
SoundVolumeValue = 4
SoundVolumeTracked = {}
BoomboxVolumeFind = function()
	return math.clamp(SoundVolumeValue * 0.0375, 0, 4)
end
JukeboxVolumeFind = function()
	return math.clamp(SoundVolumeValue * 0.0625, 0, 4)
end
ChangeLeVolume = function(inst)
	if not inst:IsA("Sound") then
		return
	end

	local Speaker = inst:FindFirstAncestor("Speaker")

	if not Speaker then
		return
	end

	if Speaker:FindFirstAncestor("Boombox") then
		inst.Volume = BoomboxVolumeFind()
	elseif Speaker:FindFirstAncestor("Jukebox") then
		inst.Volume = JukeboxVolumeFind()
	end
end
SpeakersForVolume = function(obj)
	for _, descendant in ipairs(obj:GetDescendants()) do
		ChangeLeVolume(descendant)
	end

	obj.DescendantAdded:Connect(ChangeLeVolume)
end
BoomboxTrack = function(charModel)
	if SoundVolumeTracked[charModel] then
		return
	end

	SoundVolumeTracked[charModel] = true
	task.spawn(function()
		local Speaker = charModel:FindFirstChild("Speaker", true) or charModel:WaitForChild("Speaker", 10)

		if Speaker then
			SpeakersForVolume(Speaker)
		end
	end)
end
JukeboxTrack = function(charModel)
	if SoundVolumeTracked[charModel] then
		return
	end

	SoundVolumeTracked[charModel] = true
	task.spawn(function()
		local SpeakerPart = charModel:FindFirstChild("SpeakerPart", true) or charModel:WaitForChild("SpeakerPart", 10)
		local Speaker = SpeakerPart and (SpeakerPart:FindFirstChild("Speaker", true) or SpeakerPart:WaitForChild("Speaker", 10))

		if Speaker then
			SpeakersForVolume(Speaker)
		end
	end)
end
GiveNewVolumes = function()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("Sound") then
			ChangeLeVolume(descendant)
		end
	end
end
for _, item in ipairs(workspace:GetDescendants()) do
	if item.Name == "Boombox" then
		BoomboxTrack(item)
	else
		if item.Name == "Jukebox" then
			JukeboxTrack(item)
		end
	end
end
workspace.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "Boombox" then
		BoomboxTrack(descendant)
	elseif descendant.Name == "Jukebox" then
		JukeboxTrack(descendant)
	elseif descendant.Name ~= "Speaker" then
		if descendant:IsA("Sound") then
			ChangeLeVolume(descendant)
		end
	elseif descendant:FindFirstAncestor("Boombox") or descendant:FindFirstAncestor("Jukebox") then
		SpeakersForVolume(descendant)
	end
end)
Effects = Window:CreateTab("Effects", "eye")
SmoothPCLDConn = nil
AddedPCLD = nil
SmoothPCLDPropConns = {}
SmoothPCLDS = {}
Effects:CreateSection("Visual Effects")
Effects:CreateDropdown({
	Name = "Custom Kick Blackhole",
	Options = {
		"Normal",
		"Nebula",
		"Hollow Purple",
		"Fireball",
		"Blue Rim",
		"Infinite Void",
		"Particle"
	},
	CurrentOption = { "Normal" },
	MultipleOptions = false,
	Flag = "BlackHoleSkinT",
	Callback = function(selectedOpts)
		BlackHoleSkin = selectedOpts[1]
		ChangeCurrentBH()
	end
})
Effects:CreateToggle({
	Name = "Smooth PCLDs (use with PCLD ESP!)",
	CurrentValue = false,
	Flag = "SmoothPCLDST",
	Callback = function(enabled)
		if SmoothPCLDConn then
			SmoothPCLDConn:Disconnect()
			SmoothPCLDConn = nil
		end

		if AddedPCLD then
			AddedPCLD:Disconnect()
			AddedPCLD = nil
		end

		for _, c in ipairs(SmoothPCLDPropConns) do
			c:Disconnect()
		end
		SmoothPCLDPropConns = {}
		SmoothPCLDS = {}

		if not enabled then
			return
		end

		local function trackSmoothPCLD(descendant)
			if descendant.Name ~= "PlayerCharacterLocationDetector" or SmoothPCLDS[descendant] then
				return
			end

			SmoothPCLDS[descendant] = {
				Render = descendant.CFrame,
				Target = descendant.CFrame,
				Velocity = Vector3.zero,
				Applying = false,
				LastUpdate = tick()
			}
			table.insert(SmoothPCLDPropConns, descendant:GetPropertyChangedSignal("CFrame"):Connect(function()
				local item = SmoothPCLDS[descendant]

				if not item or item.Applying then
					return
				end

				local savedCFrame = descendant.CFrame

				if (savedCFrame.Position - item.Target.Position).Magnitude > 12 then
					item.Render = savedCFrame
					item.Velocity = Vector3.zero
				else
					item.Velocity = item.Velocity:Lerp(savedCFrame.Position - item.Target.Position, 0.35)
				end

				item.Target = savedCFrame
				item.LastUpdate = tick()
			end))
		end

		for _, descendant in ipairs(workspace:GetDescendants()) do
			trackSmoothPCLD(descendant)
		end

		AddedPCLD = workspace.DescendantAdded:Connect(trackSmoothPCLD)
		SmoothPCLDConn = game:GetService("RunService").RenderStepped:Connect(function(dt)
			local val = 1 - math.exp(-10 * dt)

			for k, v in pairs(SmoothPCLDS) do
				if k.Parent then
					local Magnitude = (v.Render.Position - v.Target.Position).Magnitude
					local val2 = v.Target + v.Velocity * 0.11

					if Magnitude > 12 or tick() - v.LastUpdate > 0.25 then
						v.Render = v.Target
						v.Velocity = Vector3.zero
					elseif Magnitude > 8 then
						v.Render = v.Render:Lerp(v.Target, 0.65)
					else
						v.Render = v.Render:Lerp(val2, val)
					end

					v.Applying = true
					k.CFrame = v.Render
					k.AssemblyLinearVelocity = Vector3.zero
					k.AssemblyAngularVelocity = Vector3.zero
					v.Applying = false
				else
					SmoothPCLDS[k] = nil
				end
			end
		end)
	end
})
Effects:CreateSlider({
	Name = "Boombox/Jukebox Volume",
	Range = {
		0,
		100
	},
	Increment = 1,
	Suffix = "",
	CurrentValue = 4,
	Flag = "BoomJukeVol",
	Callback = function(sliderVal)
		SoundVolumeValue = sliderVal
		GiveNewVolumes()
	end
})
Effects:CreateSection("Map Effects")
Effects:CreateDropdown({
	Name = "Time Of Day",
	Options = {
		"Day Time",
		"Night Time",
		"Morning",
		"Evening"
	},
	CurrentOption = { "Day Time" },
	MultipleOptions = false,
	Flag = "TimeOfDay",
	Callback = function(selectedOpts)
		game:GetService("Lighting").ClockTime = ({
			["Day Time"] = 14,
			["Night Time"] = 0,
			Morning = 6,
			Evening = 18
		})[selectedOpts[1]]
	end
})
OrigBeforeFPSBoost = {}
FPSBoostConns = {}
Effects:CreateToggle({
	Name = "Boost FPS",
	CurrentValue = false,
	Flag = "FPSBooster",
	Callback = function(enabled)
		local function saveOrigProp(param, param2)
			OrigBeforeFPSBoost[param] = OrigBeforeFPSBoost[param] or {}

			if OrigBeforeFPSBoost[param][param2] == nil then
				local ok, result = pcall(function()
					return param[param2]
				end)

				if ok then
					OrigBeforeFPSBoost[param][param2] = result
				end
			end
		end
		local function setBoosterProp(param, param2, param3)
			saveOrigProp(param, param2)
			pcall(function()
				param[param2] = param3
			end)
		end
		local function isCharacterDescendant(charModel)
			while charModel and charModel ~= workspace do
				if charModel:IsA("Model") and charModel:FindFirstChildOfClass("Humanoid") then
					return true
				end

				charModel = charModel.Parent
			end

			return false
		end
		local function applyFpsOptimization(inst)
			if isCharacterDescendant(inst) then
				return
			end

			if inst:IsA("BasePart") then
				setBoosterProp(inst, "CastShadow", false)
				setBoosterProp(inst, "Material", Enum.Material.SmoothPlastic)
				setBoosterProp(inst, "Reflectance", 0)
				pcall(function()
					setBoosterProp(inst, "MaterialVariant", "")
				end)
			elseif inst:IsA("MeshPart") then
				pcall(function()
					setBoosterProp(inst, "TextureID", "")
				end)
			elseif inst:IsA("SpecialMesh") then
				pcall(function()
					setBoosterProp(inst, "TextureId", "")
				end)
			elseif inst:IsA("Decal") or inst:IsA("Texture") then
				setBoosterProp(inst, "Transparency", 1)
			elseif inst:IsA("SurfaceAppearance") then
				pcall(function()
					setBoosterProp(inst, "ColorMap", "")
					setBoosterProp(inst, "MetalnessMap", "")
					setBoosterProp(inst, "NormalMap", "")
					setBoosterProp(inst, "RoughnessMap", "")
				end)
			end
		end
		local function applyLightingOptimization()
			setBoosterProp(Lighting, "GlobalShadows", false)
			setBoosterProp(Lighting, "FogEnd", 100000)
			setBoosterProp(Lighting, "Brightness", 1)
			setBoosterProp(Lighting, "EnvironmentDiffuseScale", 0)
			setBoosterProp(Lighting, "EnvironmentSpecularScale", 0)

			for _, child in ipairs(Lighting:GetChildren()) do
				if child:IsA("PostEffect") then
					setBoosterProp(child, "Enabled", false)
				elseif child:IsA("Atmosphere") then
					setBoosterProp(child, "Density", 0)
					setBoosterProp(child, "Haze", 0)
					setBoosterProp(child, "Glare", 0)
				end
			end

			if Terrain then
				setBoosterProp(Terrain, "WaterWaveSize", 0)
				setBoosterProp(Terrain, "WaterWaveSpeed", 0)
				setBoosterProp(Terrain, "WaterReflectance", 0)
				setBoosterProp(Terrain, "WaterTransparency", 1)
				pcall(function()
					setBoosterProp(Terrain, "Decoration", false)
				end)
			end
		end

		if enabled then
			applyLightingOptimization()

			for _, descendant in ipairs(workspace:GetDescendants()) do
				applyFpsOptimization(descendant)
			end

			FPSBoostConns.Workspace = workspace.DescendantAdded:Connect(function(descendant)
				task.wait()
				applyFpsOptimization(descendant)
			end)
			FPSBoostConns.Lighting = Lighting.ChildAdded:Connect(function()
				task.wait()
				applyLightingOptimization()
			end)
		else
			for _, v in pairs(FPSBoostConns) do
				pcall(function()
					v:Disconnect()
				end)
			end

			for k, v in pairs(OrigBeforeFPSBoost) do
				if k and k.Parent then
					for k2, item in pairs(v) do
						pcall(function()
							k[k2] = item
						end)
					end
				end
			end

			FPSBoostConns = {}
			OrigBeforeFPSBoost = {}
		end
	end
})
RGBSKY = false
Effects:CreateToggle({
	Name = "RGB Sky",
	CurrentValue = false,
	Flag = "RGBSKYT",
	Callback = function(enabled)
		RGBSKY = enabled

		local Terrain2 = workspace:WaitForChild("Terrain")
		local Clouds = Terrain2:FindFirstChildOfClass("Clouds")

		if not Clouds then
			Clouds = Instance.new("Clouds")
			Clouds.Parent = Terrain2
		end

		Clouds.Density = 0.571
		Clouds.Cover = 0.571
		Clouds.Color = Color3.fromRGB(255, 255, 255)

		if enabled then
			Clouds.Density = 1
			Clouds.Cover = 1
			task.spawn(function()
				while RGBSKY do
					for i = 0, 1, 0.01 do
						if not RGBSKY then
							break
						end

						Clouds.Color = Color3.fromHSV(i, 1, 1)
						task.wait()
					end
				end

				Clouds.Density = 0.571
				Clouds.Cover = 0.571
				Clouds.Color = Color3.fromRGB(255, 255, 255)
			end)
		end
	end
})
RGBOceans = {}
do
	local oceanModel = findChildPath(workspace, "Map", "AlwaysHereTweenedObjects", "Ocean", "Object", "ObjectModel")
	for _, item in pairs(oceanModel and oceanModel:GetChildren() or {}) do
		if item.Name == "Ocean" and item:IsA("BasePart") then
			table.insert(RGBOceans, item)
		end
	end
end
OceanRGB = false
Effects:CreateToggle({
	Name = "RGB Ocean",
	CurrentValue = false,
	Flag = "FoidceanRGB",
	Callback = function(enabled)
		OceanRGB = enabled

		if enabled then
			task.spawn(function()
				while OceanRGB do
					for i = 0, 1, 0.01 do
						if not OceanRGB then
							break
						end

						local pickedColor2 = Color3.fromHSV(i, 1, 1)

						for _, v in pairs(RGBOceans) do
							if v and v.Parent then
								v.Color = pickedColor2
							end
						end

						task.wait()
					end
				end

				for _, v in pairs(RGBOceans) do
					if v and v.Parent then
						v.Color = Color3.fromRGB(8, 137, 207)
					end
				end
			end)
		end
	end
})
TatsmakiDecal = "rbxassetid://111588138732052"
Effects:CreateToggle({
	Name = "Best Map <3",
	CurrentValue = false,
	Flag = "TatsumakiMap",
	Callback = function(enabled)
		if enabled then
			for _, descendant in ipairs(workspace:GetDescendants()) do
				if descendant:IsA("BasePart") then
					SaveMapTextures(descendant, "Material")
					SaveMapTextures(descendant, "Color")
					descendant.Material = Enum.Material.SmoothPlastic
					descendant.Color = Color3.new(1, 1, 1)

					if not descendant:FindFirstChild("WELoveTatsumaki") then
						for _, v in ipairs(Enum.NormalId:GetEnumItems()) do
							local Decal = Instance.new("Decal")

							Decal.Name = "WELoveTatsumaki"
							Decal.Texture = TatsmakiDecal
							Decal.Face = v
							Decal.Parent = descendant
						end
					end
				elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
					SaveMapTextures(descendant, "Texture")
					descendant.Texture = TatsmakiDecal
				elseif descendant:IsA("MeshPart") then
					SaveMapTextures(descendant, "TextureID")
					descendant.TextureID = TatsmakiDecal
				elseif descendant:IsA("SpecialMesh") then
					SaveMapTextures(descendant, "TextureId")
					descendant.TextureId = TatsmakiDecal
				end
			end
		else
			for k, v in pairs(MapChangeSave) do
				if k and k.Parent then
					for k2, item in pairs(v) do
						pcall(function()
							k[k2] = item
						end)
					end
				end
			end

			for _, descendant in ipairs(workspace:GetDescendants()) do
				if descendant:IsA("Decal") and descendant.Name == "WELoveTatsumaki" then
					descendant:Destroy()
				end
			end

			MapChangeSave = {}
		end
	end
})

local Tools = Window:CreateTab("Tools", "wrench")

Tools:CreateSection("Useful")

local playerCountLabel = Tools:CreateLabel("Players in server: " .. #Players:GetPlayers())

local function updatePlayerCountLabel()
	playerCountLabel:Set("Players in server: " .. #Players:GetPlayers())
end

do
	Players.PlayerAdded:Connect(updatePlayerCountLabel)
	Players.PlayerRemoving:Connect(updatePlayerCountLabel)
	Tools:CreateDropdown({
		Name = "Set UI Theme",
		Options = {
			"Tatsumaki",
			"Ocean",
			"Default",
			"AmberGlow",
			"Light",
			"Amethyst",
			"Green",
			"Bloom",
			"DarkBlue",
			"Serenity"
		},
		CurrentOption = { "Tatsumaki" },
		MultipleOptions = false,
		Flag = "ThemeChanger",
		Callback = function(selectedOpts)
			Window.ModifyTheme(selectedOpts[1])
		end
	})
	LeaveLConn = nil
	JoinLConn = nil
	Tools:CreateToggle({
		Name = "Join/Leave Notifier",
		CurrentValue = false,
		Flag = "JoinLogger",
		Callback = function(enabled)
			if JoinLConn then
				JoinLConn:Disconnect()
				JoinLConn = nil
			end
			if LeaveLConn then
				LeaveLConn:Disconnect()
				LeaveLConn = nil
			end
			if enabled then
				JoinLConn = Players.PlayerAdded:Connect(function(player)
					Rayfield:Notify({
						Title = "🟢 Player Joined!",
						Content = player.DisplayName .. " (" .. player.Name .. ") has joined the server!",
						Duration = 3
					})
				end)
				LeaveLConn = Players.PlayerRemoving:Connect(function(player)
					Rayfield:Notify({
						Title = "🔴 Player Left!",
						Content = player.DisplayName .. " (" .. player.Name .. ") has left the server!",
						Duration = 3
					})
				end)
			end
		end
	})
	Tools:CreateInput({
		Name = "Rejoin",
		PlaceholderText = "Type \"rejoin\" to confirm",
		RemoveTextAfterFocusLost = false,
		Callback = function(inputText)
			RejoinText = inputText

			if RejoinText and string.lower(RejoinText) == "rejoin" then
				game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
			end
		end
	})
	Tools:CreateInput({
		Name = "Destroy UI",
		PlaceholderText = "Type \"destroy\" to confirm",
		RemoveTextAfterFocusLost = false,
		Callback = function(inputText)
			DestroyText = inputText

			if DestroyText and string.lower(DestroyText) == "destroy" then
				Rayfield:Destroy()
			end
		end
	})
	Tools:CreateSection("Scripts")
	Tools:CreateToggle({
		Name = "Infinite Yield",
		CurrentValue = false,
		Flag = "InfYield",
		Callback = function(enabled)
			if enabled then
				safeLoadUrl("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source", "Infinite Yield")
			end
		end
	})
	Tools:CreateToggle({
		Name = "Mobile Keyboard",
		CurrentValue = false,
		Flag = "MobKey",
		Callback = function(enabled)
			if enabled then
				safeLoadUrl("https://raw.githubusercontent.com/advxzivhsjjdhxhsidifvsh/mobkeyboard/main/main.txt", "Mobile Keyboard")
			end
		end
	})
end

do
	local Info = Window:CreateTab("Info", "star")

	Info:CreateSection("Creator of this script")
	Info:CreateButton({
		Name = "Roblox: stopbanforhydro",
		Callback = function()
			if safeCopyClipboard("stopbanforhydro") then
				Rayfield:Notify({
					Title = "Copied to clipboard!",
					Content = "stopbanforhydro",
					Duration = 3
				})
			else
				Rayfield:Notify({
					Title = "Clipboard unavailable",
					Content = "Roblox: stopbanforhydro",
					Duration = 5
				})
			end
		end
	})
	Info:CreateButton({
		Name = "Discord: rurur123",
		Callback = function()
			if safeCopyClipboard("rurur123") then
				Rayfield:Notify({
					Title = "Copied to clipboard!",
					Content = "rurur123",
					Duration = 3
				})
			else
				Rayfield:Notify({
					Title = "Clipboard unavailable",
					Content = "Discord: rurur123",
					Duration = 5
				})
			end
		end
	})
	Info:CreateSection("RuHub Admin Info")
	Info:CreateParagraph({
		Title = "What does it do?",
		Content = "RuHub Admin is a purchasable feature that gives you many special perks as a RuHub user. To put it short, you are completely immune to any other RuHub users, and you can also do things to any RuHub users. For more info, look in the discord!"
	})
	Info:CreateSection("Helpers of this script:")
	Info:CreateParagraph({
		Title = "Viktor, Roblox: SigmaAlphaMale_1122",
		Content = "He provided many of the functions you use in RuHub, such as packet lag, ownership functions, and many more! He was a huge help for this script, and an amazing person"
	})
	Info:CreateParagraph({
		Title = "Yuzupi",
		Content = "He came up with the idea for hollow purple, and made the first variant of it. I saw it, and recreated it for RuHub. The original idea of using dice to create it, was NOT mine."
	})
	Info:CreateParagraph({
		Title = "Blizt Hub",
		Content = "Inspired many of the functions in RuHub, and I will admit, I used their anchor/compile system for the one in RuHub. All credits for that tab goes to them!"
	})
end

if isRegularAdmin(LocalPlayer) then
	do
		local Admin = Window:CreateTab("Admin", "badge-check")

		Admin:CreateLabel("More Features Coming Soon!")
		AdminDD = Admin:CreateDropdown({
			Name = "Select Users",
			Options = GetAdminSignalUsers(),
			CurrentOption = {},
			MultipleOptions = true,
			Callback = function(selectedOpts)
				AdminSelectedUsers = {}

				if not selectedOpts then
					return
				end

				for _, v in ipairs(selectedOpts) do
					local username = ExtractUsername(v)
					local isReady = username and Players:FindFirstChild(username)

					if isReady and AdminSignalUsers[isReady] and not IsSuperAdmin(isReady) then
						table.insert(AdminSelectedUsers, isReady)
					end
				end
			end
		})
		Admin:CreateButton({
			Name = "Bring",
			Callback = function()
				for _, v in ipairs(AdminSelectedUsers) do
					PlayAdminCommand("777777777777777777777777777777777777777777778", v)
					task.wait(0.3)
				end
			end
		})
		Admin:CreateButton({
			Name = "Kick",
			Callback = function()
				for _, v in ipairs(AdminSelectedUsers) do
					PlayAdminCommand("8888888888888888888888888888888888888888888", v)
					task.wait(0.3)
				end
			end
		})
	end

end
if IsSuperAdmin(LocalPlayer) then
	do
		local Admin = Window:CreateTab("Admin", "badge-check")

		Admin:CreateLabel("More Features Coming Soon!")
		AdminDD = Admin:CreateDropdown({
			Name = "Select Users",
			Options = GetSuperAdminUsers(),
			CurrentOption = {},
			MultipleOptions = true,
			Callback = function(selectedOpts)
				AdminSelectedUsers = {}

				if not selectedOpts then
					return
				end

				for _, v in ipairs(selectedOpts) do
					local username = ExtractUsername(v)
					local isReady = username and Players:FindFirstChild(username)

					if isReady and isReady ~= LocalPlayer and not IsSuperAdmin(isReady) and (AdminSignalUsers[isReady] or isRegularAdmin(isReady)) then
						table.insert(AdminSelectedUsers, isReady)
					end
				end
			end
		})
		Admin:CreateButton({
			Name = "Bring",
			Callback = function()
				for _, v in ipairs(AdminSelectedUsers) do
					PlayAdminCommand("68686868686868686868686868686868686868", v)
					task.wait(0.3)
				end
			end
		})
		Admin:CreateButton({
			Name = "Kick",
			Callback = function()
				for _, v in ipairs(AdminSelectedUsers) do
					PlayAdminCommand("676767676767676767676767676767676767", v)
					task.wait(0.3)
				end
			end
		})
	end

end
if not (cameraSwapped or UhhSwapCameraIG) then
	UhhSwapCameraIG = true
	task.spawn(function()
		if workspace:FindFirstChild("GrabParts") then
			workspace.GrabParts:Destroy()
		end

		task.wait(0.2)
		local grabbingScript = Character and Character:FindFirstChild("GrabbingScript")
		if grabbingScript then
			grabbingScript.Enabled = false
		end
		if CurrentCamera then
			clone = CurrentCamera:Clone()
			clone.Parent = workspace
			clone.Name = "Camera"
			clone.CFrame = CurrentCamera.CFrame
			workspace.CurrentCamera = clone
		end
		task.wait(0.2)
		grabbingScript = Character and Character:FindFirstChild("GrabbingScript")
		if grabbingScript then
			grabbingScript.Enabled = true
		end
		task.wait()

		if workspace:FindFirstChild("GrabParts") then
			workspace.GrabParts:Destroy()
		end

		if FreeGPGucci then
			if FurtherReachBoughtNotifier then
				FurtherReachBoughtNotifier.Parent = ReplicatedFirst
			end
			local gamepassEvents = findChildPath(ReplicatedStorage, "GamepassEvents")
			if LimitedTimeToyEvent and gamepassEvents then
				LimitedTimeToyEvent.Parent = gamepassEvents
				LimitedTimeToyEvent.Name = "FurtherReachBoughtNotifier"
				task.delay(0.1, function()
					pcall(function()
						LimitedTimeToyEvent:FireServer()
					end)
				end)
			end
		end

		cameraSwapped = true
	end)
end
task.wait(2)
local camFolder = workspace:FindFirstChild("Camera")
local camBlur = camFolder and camFolder:FindFirstChild("Blur")
if camBlur then
	if camBlur.Size > 0 then
		camBlur.Size = 0
	end
	camBlur:GetPropertyChangedSignal("Size"):Connect(function()
		if camBlur.Size > 0 then
			camBlur.Size = 0
		end
	end)
end
if getgenv().RuHubSettings.LoadLastConfig then
	Rayfield:LoadConfiguration()
end
task.wait(0.2)

do
	local startTime

	task.delay(3, function()
		RunService.RenderStepped:Connect(function(dt)
			local numVal = math.round(1 / math.max(dt, 1e-4))

			if numVal < 30 then
				startTime = startTime or tick()

				if tick() - startTime >= 1 and not antiLagEnabled and not autoAntiLagTriggered then
					autoAntiLagTriggered = true
					antiLagToggle:Set(true)
					Rayfield:Notify({
						Title = "FPS went under 30",
						Content = "Anti Lag was enabled automatically. Feel free to turn it off when lagging stops.",
						Duration = 5
					})
				end
			else
				startTime = nil

				if numVal >= 35 then
					autoAntiLagTriggered = false
				end
			end
		end)
	end)
end

local byeMsg = safeHttpGet("https://pastebin.com/raw/4Vzw2C3E")
if byeMsg then
	print(byeMsg, "Ruhub crack")
end
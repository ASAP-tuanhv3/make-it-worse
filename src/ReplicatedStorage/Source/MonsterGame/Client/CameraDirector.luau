--!strict

--[[
	Scripted camera moments and spectating. Player camera control is never
	taken away during attack telegraphs — only for the short assembly reveal
	and the final result framing, per the design brief.

	  focusOnMonsterAsync -> brief dolly toward the monster (assembly reveal)
	  showResultView      -> parks the camera at the arena's result position
	  spectate            -> follows an active player (Captured state)
	  restore             -> returns to the local player's own camera
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)

local localPlayer = Players.LocalPlayer :: Player

local CameraDirector = {}
CameraDirector._scriptedToken = 0

local function getCamera(): Camera
	return Workspace.CurrentCamera :: Camera
end

local function getMonsterRoot(): BasePart?
	local model = Workspace:FindFirstChild(ArenaObjectName.MonsterModel)
	if not model then
		return nil
	end
	local root = model:FindFirstChild(ArenaObjectName.MonsterRoot)
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function getResultCameraCFrame(): CFrame?
	local labFolder = Workspace:FindFirstChild(ArenaObjectName.LabFolder)
	if not labFolder then
		return nil
	end
	local cameraPart = labFolder:FindFirstChild(ArenaObjectName.ResultCamera)
	if cameraPart and cameraPart:IsA("BasePart") then
		return cameraPart.CFrame
	end
	return nil
end

-- Short scripted dolly framing the monster (used for assembly reveals).
-- Restores player control automatically after `seconds`.
function CameraDirector.focusOnMonsterAsync(seconds: number)
	local monsterRoot = getMonsterRoot()
	if not monsterRoot then
		return
	end

	CameraDirector._scriptedToken += 1
	local token = CameraDirector._scriptedToken

	local camera = getCamera()
	camera.CameraType = Enum.CameraType.Scriptable

	local lookTarget = monsterRoot.Position + Vector3.new(0, 7, 0)
	local startPosition = monsterRoot.Position
		+ monsterRoot.CFrame.LookVector * 26
		+ Vector3.new(0, 11, 0)
	local endPosition = monsterRoot.Position
		+ monsterRoot.CFrame.LookVector * 20
		+ Vector3.new(0, 9, 0)

	camera.CFrame = CFrame.lookAt(startPosition, lookTarget)
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = CFrame.lookAt(endPosition, lookTarget) }
	)
	tween:Play()

	task.delay(seconds, function()
		-- Another scripted moment may have taken over in the meantime
		if CameraDirector._scriptedToken == token then
			CameraDirector.restore()
		end
	end)
end

-- Parks the camera at the result framing until restore() is called
function CameraDirector.showResultView()
	local resultCFrame = getResultCameraCFrame()
	if not resultCFrame then
		return
	end

	CameraDirector._scriptedToken += 1
	local camera = getCamera()
	camera.CameraType = Enum.CameraType.Scriptable
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = resultCFrame }
	)
	tween:Play()
end

-- Follows another player's character (Captured spectating)
function CameraDirector.spectate(targetPlayer: Player)
	local character = targetPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	CameraDirector._scriptedToken += 1
	local camera = getCamera()
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = humanoid
end

-- Returns the camera to the local player's own character
function CameraDirector.restore()
	CameraDirector._scriptedToken += 1
	local camera = getCamera()
	camera.CameraType = Enum.CameraType.Custom

	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

return CameraDirector

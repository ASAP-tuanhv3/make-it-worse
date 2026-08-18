--!strict

--[[
	Names of workspace instances the Test Lab arena creates at runtime.
	Shared so the client can locate arena landmarks (monster, result camera)
	without magic strings.
--]]

local ArenaObjectName = {
	LabFolder = "TestLab",
	MonsterModel = "TheMonster",
	MonsterRoot = "MonsterRoot",
	ResultCamera = "ResultCameraPosition",
	ClientVisualsFolder = "MonsterClientVisuals",
	-- Tar Glands' floor patches. Server-created and replicated, so each client
	-- can test "am I standing in tar" locally without a remote (StaminaClient).
	TarPatchFolder = "MonsterTarPatches",
	TarPatch = "TarPatch",
	-- The relay's press button. Named so the client can tell a relay prompt
	-- from a door prompt without a remote (RelayCallClient).
	ChamberRelayButton = "ChamberRelayButton",
	-- Third Eye's detached, floating eye (ThirdEyeRig).
	ThirdEyeModel = "TheThirdEye",
	ThirdEyeRoot = "ThirdEyeRoot",
}

return ArenaObjectName

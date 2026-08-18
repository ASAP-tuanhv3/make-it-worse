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
}

return ArenaObjectName

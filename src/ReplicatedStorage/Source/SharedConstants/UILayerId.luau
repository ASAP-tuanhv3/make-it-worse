--!strict

--[[
	Unique IDs for each UILayer singleton. Register a new ID here when you create
	a new UILayer, then call UIHandler.registerLayer() in the layer's setup().
--]]

export type EnumType =
	"DataErrorNotice"
	| "ExampleHud"
	| "ResetDataButton"
	| "MutationVote"
	| "SurvivalHud"
	| "RunResult"
	| "Announcement"

local UILayerId = {
	DataErrorNotice = "DataErrorNotice" :: "DataErrorNotice",
	ExampleHud = "ExampleHud" :: "ExampleHud",
	ResetDataButton = "ResetDataButton" :: "ResetDataButton",
	MutationVote = "MutationVote" :: "MutationVote",
	SurvivalHud = "SurvivalHud" :: "SurvivalHud",
	RunResult = "RunResult" :: "RunResult",
	Announcement = "Announcement" :: "Announcement",
}

return UILayerId

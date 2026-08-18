--!strict

--[[
	Menu layer for the final Result screen. A bottom sheet so the camera's
	full-monster reveal stays visible behind it. Shows: clear/fail title,
	each installed Mutation with its contributors, total Danger, last
	survivor when relevant, run duration, and a dominant
	"MAKE IT WORSE AGAIN" button. No shops, no rewards, no interruptions.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Source.Network)
local UILayerId = require(ReplicatedStorage.Source.SharedConstants.UILayerId)
local UILayerType = require(ReplicatedStorage.Source.SharedConstants.UILayerType)
local UIHandler = require(ReplicatedStorage.Source.UI.UIHandler)
local UIBuilder = require(ReplicatedStorage.Source.MonsterGame.Client.UIBuilder)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)

local LAYER_ID: UILayerId.EnumType = UILayerId.RunResult

local PANEL_COLOR = Color3.fromRGB(20, 22, 34)
local CLEAR_TITLE_COLOR = Color3.fromRGB(126, 240, 180)
local FAIL_TITLE_COLOR = Color3.fromRGB(255, 110, 90)
local DETAIL_COLOR = Color3.fromRGB(200, 210, 230)
local BUTTON_COLOR = Color3.fromRGB(90, 200, 120)

local UIRunResult = {}
UIRunResult._screenGui = nil :: ScreenGui?
UIRunResult._titleLabel = nil :: TextLabel?
UIRunResult._mutationListFrame = nil :: Frame?
UIRunResult._statsLabel = nil :: TextLabel?
UIRunResult._playAgainButton = nil :: TextButton?

function UIRunResult.setup(parent: Instance)
	local screenGui = UIBuilder.createScreenGui("RunResultGui", parent, 40)
	UIRunResult._screenGui = screenGui

	-- Bottom sheet: the monster reveal stays visible above it
	local sheet = UIBuilder.createFrame({
		name = "ResultSheet",
		parent = screenGui,
		size = UDim2.fromScale(1, 0.52),
		position = UDim2.fromScale(0.5, 1),
		anchorPoint = Vector2.new(0.5, 1),
		backgroundColor = PANEL_COLOR,
		backgroundTransparency = 0.12,
		cornerRadius = 22,
	})

	UIRunResult._titleLabel = UIBuilder.createLabel({
		name = "Title",
		parent = sheet,
		text = "",
		size = UDim2.fromScale(0.94, 0.16),
		position = UDim2.fromScale(0.5, 0.03),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = CLEAR_TITLE_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	local mutationList = UIBuilder.createFrame({
		name = "MutationList",
		parent = sheet,
		size = UDim2.fromScale(0.94, 0.34),
		position = UDim2.fromScale(0.5, 0.21),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundTransparency = 1,
	})
	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = mutationList
	UIRunResult._mutationListFrame = mutationList

	UIRunResult._statsLabel = UIBuilder.createLabel({
		name = "Stats",
		parent = sheet,
		text = "",
		size = UDim2.fromScale(0.94, 0.1),
		position = UDim2.fromScale(0.5, 0.57),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = DETAIL_COLOR,
		font = Enum.Font.GothamBold,
	})

	-- The replay button is the most prominent action on the screen
	UIRunResult._playAgainButton = UIBuilder.createButton({
		name = "PlayAgainButton",
		parent = sheet,
		text = GameString.BackToTheLobby,
		size = UDim2.fromScale(0.8, 0.22),
		position = UDim2.fromScale(0.5, 0.72),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundColor = BUTTON_COLOR,
		textColor = Color3.fromRGB(12, 20, 16),
		cornerRadius = 18,
	}, function()
		Network.fireServer(Network.RemoteEvents.RequestPlayAgain)
	end)

	local visibilityChanged = UIHandler.registerLayer(LAYER_ID, UILayerType.Menu, UIRunResult)
	visibilityChanged:Connect(function(isVisible: any)
		local gui = UIRunResult._screenGui
		if gui then
			gui.Enabled = isVisible :: boolean
		end
	end)
end

local function buildDangerStarsText(totalStars: number): string
	local text = ""
	for _ = 1, totalStars do
		text ..= GameString.DangerStar
	end
	return if text == "" then GameString.DangerStarEmpty else text
end

local function formatContributors(contributorNames: { string }): string
	if #contributorNames == 0 then
		return string.format(GameString.ContributedByFormat, GameString.TheLabMadeItWorse)
	end
	return string.format(GameString.ContributedByFormat, table.concat(contributorNames, ", "))
end

function UIRunResult.displayResult(snapshot: GameTypes.GameSnapshotType)
	local titleLabel = UIRunResult._titleLabel
	local mutationList = UIRunResult._mutationListFrame
	local statsLabel = UIRunResult._statsLabel
	if not titleLabel or not mutationList or not statsLabel then
		return
	end

	local cleared = snapshot.runCleared == true
	titleLabel.Text = if cleared then GameString.YouSurvivedYourIdea else GameString.MonsterWon
	titleLabel.TextColor3 = if cleared then CLEAR_TITLE_COLOR else FAIL_TITLE_COLOR

	-- One row per installed mutation: icon, name, danger, contributors
	for _, child in mutationList:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for _, installed in snapshot.installedMutations do
		local info = MutationInfo[installed.mutationId]
		UIBuilder.createLabel({
			name = "Row" .. installed.mutationId,
			parent = mutationList,
			text = string.format(
				"%s  %s  %s   %s",
				info.icon,
				info.displayName,
				buildDangerStarsText(info.dangerStars),
				formatContributors(installed.contributorNames)
			),
			size = UDim2.fromScale(1, 0.42),
			position = UDim2.fromScale(0, 0),
			textColor = Color3.fromRGB(240, 243, 250),
			font = Enum.Font.GothamBold,
			backgroundColor = info.color,
			backgroundTransparency = 0.82,
			cornerRadius = 10,
		})
	end

	-- Stats line: total danger, run time, last survivor when relevant
	local statsParts: { string } = {}
	if snapshot.totalDangerStars then
		table.insert(
			statsParts,
			string.format(GameString.TotalDangerFormat, buildDangerStarsText(snapshot.totalDangerStars))
		)
	end
	if snapshot.runDurationSeconds then
		local minutes = math.floor(snapshot.runDurationSeconds / 60)
		local seconds = snapshot.runDurationSeconds % 60
		table.insert(statsParts, string.format(GameString.RunDurationFormat, minutes, seconds))
	end
	if snapshot.lastSurvivorName then
		table.insert(statsParts, string.format(GameString.LastSurvivorFormat, snapshot.lastSurvivorName))
	end
	statsLabel.Text = table.concat(statsParts, "   ·   ")
end

function UIRunResult.getLayerId(): UILayerId.EnumType
	return LAYER_ID
end

return UIRunResult

--!strict

--[[
	Menu layer for the public mutation vote. Shows one large mobile-friendly
	card per option on the ballot (two or three — the server decides, see
	pickVoteOptions), laid out edge to edge with even gaps. Each card displays:
	mutation name, big silhouette
	icon, action verb, danger stars, counterplay line, and the avatar tokens
	of everyone currently voting for it. Players can change their vote until
	the vote locks; tokens visibly move between cards on re-vote.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Network = require(ReplicatedStorage.Source.Network)
local UILayerId = require(ReplicatedStorage.Source.SharedConstants.UILayerId)
local UILayerType = require(ReplicatedStorage.Source.SharedConstants.UILayerType)
local UIHandler = require(ReplicatedStorage.Source.UI.UIHandler)
local UIBuilder = require(ReplicatedStorage.Source.MonsterGame.Client.UIBuilder)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)

local LAYER_ID: UILayerId.EnumType = UILayerId.MutationVote

local BACKDROP_COLOR = Color3.fromRGB(12, 14, 24)
local CARD_COLOR = Color3.fromRGB(28, 32, 52)
local SELECTED_STROKE_COLOR = Color3.fromRGB(126, 240, 180)
local COUNTDOWN_COLOR = Color3.fromRGB(255, 235, 130)
local DANGER_COLOR = Color3.fromRGB(255, 170, 60)

local localPlayer = Players.LocalPlayer :: Player

type CardRefs = {
	frame: TextButton,
	stroke: UIStroke,
	tokenRow: Frame,
	mutationId: MutationId.EnumType,
}

local UIMutationVote = {}
UIMutationVote._screenGui = nil :: ScreenGui?
UIMutationVote._cardsContainer = nil :: Frame?
UIMutationVote._countdownBar = nil :: Frame?
UIMutationVote._cards = {} :: { CardRefs }
UIMutationVote._countdownConnection = nil :: RBXScriptConnection?
UIMutationVote._voteEndsAtServerTime = 0
UIMutationVote._voteDurationSeconds = 1

local function clearCards()
	local container = UIMutationVote._cardsContainer
	if container then
		for _, child in container:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
	end
	UIMutationVote._cards = {}
end

local function buildDangerText(stars: number): string
	local text = ""
	for index = 1, 3 do
		text ..= if index <= stars then GameString.DangerStar else GameString.DangerStarEmpty
	end
	return text
end

local CARD_GAP_SCALE = 0.03 -- gap between cards, and to either edge

-- Even columns for `cardCount` cards: same margin at both edges as between
-- cards, so two fat cards and three narrow ones both look deliberate.
local function getCardLayout(cardCount: number): (number, { number })
	local widthScale = (1 - CARD_GAP_SCALE * (cardCount + 1)) / math.max(cardCount, 1)
	local centersX: { number } = {}
	for index = 1, cardCount do
		table.insert(centersX, CARD_GAP_SCALE * index + widthScale * (index - 1) + widthScale / 2)
	end
	return widthScale, centersX
end

local function createCard(mutationId: MutationId.EnumType, positionX: number, widthScale: number): CardRefs
	local container = UIMutationVote._cardsContainer :: Frame
	local info = MutationInfo[mutationId]

	local card = Instance.new("TextButton")
	card.Name = "Card" .. mutationId
	card.Text = ""
	card.Size = UDim2.fromScale(widthScale, 1)
	card.Position = UDim2.fromScale(positionX, 0.5)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3 = CARD_COLOR
	card.BorderSizePixel = 0
	card.AutoButtonColor = true
	card.Parent = container

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = info.color
	stroke.Thickness = 3
	stroke.Transparency = 0.35
	stroke.Parent = card

	-- Big silhouette icon on a tinted plate
	local iconPlate = UIBuilder.createFrame({
		name = "IconPlate",
		parent = card,
		size = UDim2.fromScale(0.62, 0.34),
		position = UDim2.fromScale(0.5, 0.06),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundColor = info.color,
		backgroundTransparency = 0.75,
		cornerRadius = 14,
	})
	UIBuilder.createLabel({
		name = "Icon",
		parent = iconPlate,
		text = info.icon,
		size = UDim2.fromScale(0.9, 0.9),
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
	})

	UIBuilder.createLabel({
		name = "MutationName",
		parent = card,
		text = info.displayName,
		size = UDim2.fromScale(0.92, 0.12),
		position = UDim2.fromScale(0.5, 0.42),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(255, 255, 255),
		font = Enum.Font.GothamBlack,
	})

	UIBuilder.createLabel({
		name = "ActionVerb",
		parent = card,
		text = info.actionVerb,
		size = UDim2.fromScale(0.5, 0.09),
		position = UDim2.fromScale(0.5, 0.55),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(15, 17, 27),
		font = Enum.Font.GothamBlack,
		backgroundColor = info.color,
		backgroundTransparency = 0,
		cornerRadius = 8,
	})

	UIBuilder.createLabel({
		name = "DangerStars",
		parent = card,
		text = buildDangerText(info.dangerStars),
		size = UDim2.fromScale(0.5, 0.08),
		position = UDim2.fromScale(0.5, 0.66),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = DANGER_COLOR,
	})

	UIBuilder.createLabel({
		name = "Counterplay",
		parent = card,
		text = info.counterplayText,
		size = UDim2.fromScale(0.92, 0.08),
		position = UDim2.fromScale(0.5, 0.75),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(200, 210, 230),
		font = Enum.Font.Gotham,
	})

	-- Voter avatar tokens
	local tokenRow = UIBuilder.createFrame({
		name = "TokenRow",
		parent = card,
		size = UDim2.fromScale(0.92, 0.12),
		position = UDim2.fromScale(0.5, 0.86),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundTransparency = 1,
	})
	local tokenLayout = Instance.new("UIListLayout")
	tokenLayout.FillDirection = Enum.FillDirection.Horizontal
	tokenLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tokenLayout.Padding = UDim.new(0, 6)
	tokenLayout.Parent = tokenRow

	card.Activated:Connect(function()
		Network.fireServer(Network.RemoteEvents.CastMutationVote, mutationId)
		-- Immediate local highlight; the authoritative tally follows via snapshot
		for _, otherCard in UIMutationVote._cards do
			otherCard.stroke.Color = MutationInfo[otherCard.mutationId].color
			otherCard.stroke.Thickness = 3
		end
		stroke.Color = SELECTED_STROKE_COLOR
		stroke.Thickness = 6
	end)

	return {
		frame = card,
		stroke = stroke,
		tokenRow = tokenRow,
		mutationId = mutationId,
	}
end

local function updateVoterTokens(cardRefs: CardRefs, voterUserIds: { number })
	for _, child in cardRefs.tokenRow:GetChildren() do
		if child:IsA("ImageLabel") then
			child:Destroy()
		end
	end

	for _, userId in voterUserIds do
		local token = Instance.new("ImageLabel")
		token.Name = "Token" .. tostring(userId)
		token.Size = UDim2.fromScale(1, 1)
		token.SizeConstraint = Enum.SizeConstraint.RelativeYY
		token.BackgroundColor3 = Color3.fromRGB(60, 66, 96)
		token.BorderSizePixel = 0
		token.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", userId)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = token
		if userId == localPlayer.UserId then
			local stroke = Instance.new("UIStroke")
			stroke.Color = SELECTED_STROKE_COLOR
			stroke.Thickness = 2.5
			stroke.Parent = token
		end
		token.Parent = cardRefs.tokenRow
	end
end

function UIMutationVote.setup(parent: Instance)
	local screenGui = UIBuilder.createScreenGui("MutationVoteGui", parent, 40)
	UIMutationVote._screenGui = screenGui

	local backdrop = UIBuilder.createFrame({
		name = "Backdrop",
		parent = screenGui,
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0),
		backgroundColor = BACKDROP_COLOR,
		backgroundTransparency = 0.25,
	})

	UIBuilder.createLabel({
		name = "Title",
		parent = backdrop,
		text = GameString.ChooseWhatWillChaseYou,
		size = UDim2.fromScale(0.9, 0.08),
		position = UDim2.fromScale(0.5, 0.05),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(255, 235, 130),
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	UIBuilder.createLabel({
		name = "Subtitle",
		parent = backdrop,
		text = GameString.VoteSubtext,
		size = UDim2.fromScale(0.9, 0.035),
		position = UDim2.fromScale(0.5, 0.135),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(180, 190, 215),
		font = Enum.Font.Gotham,
	})

	-- Countdown bar
	local countdownTrack = UIBuilder.createFrame({
		name = "CountdownTrack",
		parent = backdrop,
		size = UDim2.fromScale(0.7, 0.02),
		position = UDim2.fromScale(0.5, 0.185),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundColor = Color3.fromRGB(40, 44, 66),
		cornerRadius = 6,
	})
	UIMutationVote._countdownBar = UIBuilder.createFrame({
		name = "CountdownFill",
		parent = countdownTrack,
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0),
		backgroundColor = COUNTDOWN_COLOR,
		cornerRadius = 6,
	})

	UIMutationVote._cardsContainer = UIBuilder.createFrame({
		name = "CardsContainer",
		parent = backdrop,
		size = UDim2.fromScale(0.92, 0.6),
		position = UDim2.fromScale(0.5, 0.24),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundTransparency = 1,
	})

	UIBuilder.createLabel({
		name = "TieRule",
		parent = backdrop,
		text = GameString.TieRule,
		size = UDim2.fromScale(0.9, 0.03),
		position = UDim2.fromScale(0.5, 0.87),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(150, 160, 185),
		font = Enum.Font.Gotham,
	})

	local visibilityChanged = UIHandler.registerLayer(LAYER_ID, UILayerType.Menu, UIMutationVote)
	visibilityChanged:Connect(function(isVisible: any)
		local gui = UIMutationVote._screenGui
		if gui then
			gui.Enabled = isVisible :: boolean
		end
		if not isVisible then
			UIMutationVote._stopCountdown()
		end
	end)
end

function UIMutationVote._stopCountdown()
	local connection = UIMutationVote._countdownConnection
	if connection then
		connection:Disconnect()
		UIMutationVote._countdownConnection = nil
	end
end

-- Called when the Vote phase begins: rebuilds one card per ballot option
function UIMutationVote.beginVote(snapshot: GameTypes.GameSnapshotType)
	clearCards()

	local voteOptions = snapshot.voteOptions
	if not voteOptions then
		return
	end

	local widthScale, centersX = getCardLayout(#voteOptions)
	for index, option in voteOptions do
		local cardRefs = createCard(option.mutationId, centersX[index] or 0.5, widthScale)
		table.insert(UIMutationVote._cards, cardRefs)
	end
	UIMutationVote.updateVotes(snapshot)

	UIMutationVote._voteEndsAtServerTime = snapshot.phaseEndsAtServerTime
	UIMutationVote._voteDurationSeconds = math.max(0.1, snapshot.phaseEndsAtServerTime - workspace:GetServerTimeNow())

	UIMutationVote._stopCountdown()
	UIMutationVote._countdownConnection = RunService.RenderStepped:Connect(function()
		local bar = UIMutationVote._countdownBar
		if not bar then
			return
		end
		local remaining = UIMutationVote._voteEndsAtServerTime - workspace:GetServerTimeNow()
		local alpha = math.clamp(remaining / UIMutationVote._voteDurationSeconds, 0, 1)
		bar.Size = UDim2.fromScale(alpha, 1)
	end)
end

-- Called on every snapshot during the Vote phase: moves avatar tokens
function UIMutationVote.updateVotes(snapshot: GameTypes.GameSnapshotType)
	local voteOptions = snapshot.voteOptions
	if not voteOptions then
		return
	end

	for _, option in voteOptions do
		for _, cardRefs in UIMutationVote._cards do
			if cardRefs.mutationId == option.mutationId then
				updateVoterTokens(cardRefs, option.voterUserIds)

				-- Authoritative selection highlight
				local isMyVote = table.find(option.voterUserIds, localPlayer.UserId) ~= nil
				if isMyVote then
					cardRefs.stroke.Color = SELECTED_STROKE_COLOR
					cardRefs.stroke.Thickness = 6
				end
			end
		end
	end
end

function UIMutationVote.getLayerId(): UILayerId.EnumType
	return LAYER_ID
end

return UIMutationVote

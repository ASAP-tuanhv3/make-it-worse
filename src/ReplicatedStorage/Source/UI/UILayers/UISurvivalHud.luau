--!strict

--[[
	HeadsUpDisplay layer for survival rounds. Shows only what the brief asks:
	  - survival timer
	  - three Integrity icons
	  - installed Mutation icons
	  - active / captured player counts
	  - short cause-of-hit text ("HIT BY LASER EYE")
	  - the sprint stamina meter (plus the touch-only hold-to-sprint button)
	  - the flashlight state (touch toggle button, or a keybind hint)
	  - off-screen monster indicator arrow
	  - "ONE SURVIVOR LEFT" callout
	  - the Captured overlay with spectate controls

	The layer is passive: MonsterGameClient feeds it snapshots and hit events.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Source.Signal)
local UILayerId = require(ReplicatedStorage.Source.SharedConstants.UILayerId)
local UILayerType = require(ReplicatedStorage.Source.SharedConstants.UILayerType)
local UIHandler = require(ReplicatedStorage.Source.UI.UIHandler)
local UIBuilder = require(ReplicatedStorage.Source.MonsterGame.Client.UIBuilder)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)

local LAYER_ID: UILayerId.EnumType = UILayerId.SurvivalHud

local PANEL_COLOR = Color3.fromRGB(20, 22, 34)
local INTEGRITY_FULL_COLOR = Color3.fromRGB(126, 240, 180)
local INTEGRITY_EMPTY_COLOR = Color3.fromRGB(60, 66, 96)
local HIT_TEXT_COLOR = Color3.fromRGB(255, 110, 90)
local TIMER_COLOR = Color3.fromRGB(255, 255, 255)
local WARNING_COLOR = Color3.fromRGB(255, 235, 130)
local STAMINA_TRACK_COLOR = Color3.fromRGB(40, 44, 66)
local STAMINA_READY_COLOR = Color3.fromRGB(120, 205, 255)
local STAMINA_SPRINT_COLOR = Color3.fromRGB(255, 235, 130)
local STAMINA_EXHAUSTED_COLOR = Color3.fromRGB(255, 110, 90)
local STAMINA_TAR_LOCKED_COLOR = Color3.fromRGB(96, 92, 112) -- tar is holding the sprint shut
local SPRINT_BUTTON_COLOR = Color3.fromRGB(60, 70, 100)
local FLASHLIGHT_ON_COLOR = Color3.fromRGB(255, 244, 214)
local FLASHLIGHT_OFF_COLOR = Color3.fromRGB(110, 116, 140)
local RELAY_CALL_COLOR = Color3.fromRGB(
	GameConfig.Relay.CallLightRGB[1],
	GameConfig.Relay.CallLightRGB[2],
	GameConfig.Relay.CallLightRGB[3]
)
local RELAY_CALL_TRACK_COLOR = Color3.fromRGB(48, 30, 24)
local RELAY_CALL_HEARD_AT = 0.3 -- fraction of the hold after which the text turns to "IT HEARD YOU"
local RELAY_CALL_LOST_SECONDS = 1.6 -- how long "YOU RANG IT FOR NOTHING" stays up
local RELAY_DIAL_HEIGHT_PIXELS = 24
local RELAY_DIAL_NEEDLE_WIDTH_PIXELS = 6
local RELAY_DIAL_CAP_WIDTH_PIXELS = 54 -- key cap sitting just off each end of the bar
local RELAY_DIAL_CAP_GAP_PIXELS = 8
-- Warm grey, not the near-black track colour: this has to be readable at a
-- glance while the player is looking at a doorway, not at the HUD.
local RELAY_DIAL_HINT_COLOR = Color3.fromRGB(198, 178, 168)
local RELAY_DIAL_BAND_COLOR = Color3.fromRGB(70, 150, 96) -- the strip that charges the relay
local RELAY_DIAL_STEADY_COLOR = Color3.fromRGB(150, 255, 180) -- needle inside the band
local RELAY_DIAL_SLIPPING_COLOR = Color3.fromRGB(255, 120, 90) -- needle outside it
local HIT_TEXT_SECONDS = 2

local localPlayer = Players.LocalPlayer :: Player

local UISurvivalHud = {}
UISurvivalHud.nextSurvivorRequested = Signal.new() :: Signal.ClassType
UISurvivalHud.sprintHoldChanged = Signal.new() :: Signal.ClassType -- (isHeld: boolean) from the touch button
UISurvivalHud.flashlightToggleRequested = Signal.new() :: Signal.ClassType -- from the touch button
UISurvivalHud.relayNudgeChanged = Signal.new() :: Signal.ClassType -- (axis: number, -1..1) from the touch nudge buttons
UISurvivalHud._screenGui = nil :: ScreenGui?
UISurvivalHud._timerLabel = nil :: TextLabel?
UISurvivalHud._integrityIcons = {} :: { Frame }
UISurvivalHud._mutationIconsRow = nil :: Frame?
UISurvivalHud._countsLabel = nil :: TextLabel?
UISurvivalHud._hitLabel = nil :: TextLabel?
UISurvivalHud._oneSurvivorLabel = nil :: TextLabel?
UISurvivalHud._capturedPanel = nil :: Frame?
UISurvivalHud._capturedTitleLabel = nil :: TextLabel?
UISurvivalHud._spectatingLabel = nil :: TextLabel?
UISurvivalHud._offscreenArrow = nil :: TextLabel?
UISurvivalHud._staminaFill = nil :: Frame?
UISurvivalHud._relayCallLabel = nil :: TextLabel?
UISurvivalHud._relayCallTrack = nil :: Frame?
UISurvivalHud._relayCallFill = nil :: Frame?
UISurvivalHud._relayCallLostToken = 0 -- invalidates a pending "rang it for nothing" hide
UISurvivalHud._relayDialTrack = nil :: Frame?
UISurvivalHud._relayDialNeedle = nil :: Frame?
UISurvivalHud._relayDialHint = nil :: TextLabel?
UISurvivalHud._relayDialCapLeft = nil :: TextLabel?
UISurvivalHud._relayDialCapRight = nil :: TextLabel?
UISurvivalHud._relayNudgeButtons = nil :: { TextButton }?
UISurvivalHud._flashlightButton = nil :: TextButton?
UISurvivalHud._flashlightHintLabel = nil :: TextLabel?
UISurvivalHud._renderConnection = nil :: RBXScriptConnection?
UISurvivalHud._timerEndsAtServerTime = 0
UISurvivalHud._hitToken = 0

function UISurvivalHud.setup(parent: Instance)
	local screenGui = UIBuilder.createScreenGui("SurvivalHudGui", parent, 20)
	UISurvivalHud._screenGui = screenGui

	-- Survival timer (top center)
	local timerPanel = UIBuilder.createFrame({
		name = "TimerPanel",
		parent = screenGui,
		size = UDim2.fromScale(0.16, 0.08),
		position = UDim2.fromScale(0.5, 0.03),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundColor = PANEL_COLOR,
		backgroundTransparency = 0.3,
		cornerRadius = 12,
	})
	UISurvivalHud._timerLabel = UIBuilder.createLabel({
		name = "TimerText",
		parent = timerPanel,
		text = "0",
		size = UDim2.fromScale(0.9, 0.85),
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
		textColor = TIMER_COLOR,
		font = Enum.Font.GothamBlack,
	})

	-- Integrity icons (top left)
	local integrityPanel = UIBuilder.createFrame({
		name = "IntegrityPanel",
		parent = screenGui,
		size = UDim2.fromScale(0.18, 0.06),
		position = UDim2.fromScale(0.03, 0.03),
		backgroundColor = PANEL_COLOR,
		backgroundTransparency = 0.3,
		cornerRadius = 12,
	})
	local integrityLayout = Instance.new("UIListLayout")
	integrityLayout.FillDirection = Enum.FillDirection.Horizontal
	integrityLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	integrityLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	integrityLayout.Padding = UDim.new(0, 8)
	integrityLayout.Parent = integrityPanel

	UISurvivalHud._integrityIcons = {}
	for index = 1, GameConfig.Player.MaxIntegrity do
		local icon = Instance.new("Frame")
		icon.Name = "Integrity" .. tostring(index)
		icon.Size = UDim2.fromScale(0.8, 0.8)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.BackgroundColor3 = INTEGRITY_FULL_COLOR
		icon.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = icon
		icon.Parent = integrityPanel
		table.insert(UISurvivalHud._integrityIcons, icon)
	end

	-- Installed mutations + counts (top right)
	local statusPanel = UIBuilder.createFrame({
		name = "StatusPanel",
		parent = screenGui,
		size = UDim2.fromScale(0.24, 0.12),
		position = UDim2.fromScale(0.97, 0.03),
		anchorPoint = Vector2.new(1, 0),
		backgroundColor = PANEL_COLOR,
		backgroundTransparency = 0.3,
		cornerRadius = 12,
	})
	UISurvivalHud._mutationIconsRow = UIBuilder.createFrame({
		name = "MutationIcons",
		parent = statusPanel,
		size = UDim2.fromScale(0.95, 0.52),
		position = UDim2.fromScale(0.5, 0.05),
		anchorPoint = Vector2.new(0.5, 0),
		backgroundTransparency = 1,
	})
	local mutationLayout = Instance.new("UIListLayout")
	mutationLayout.FillDirection = Enum.FillDirection.Horizontal
	mutationLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	mutationLayout.Padding = UDim.new(0, 6)
	mutationLayout.Parent = UISurvivalHud._mutationIconsRow

	UISurvivalHud._countsLabel = UIBuilder.createLabel({
		name = "Counts",
		parent = statusPanel,
		text = "",
		size = UDim2.fromScale(0.95, 0.32),
		position = UDim2.fromScale(0.5, 0.62),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(200, 210, 230),
		font = Enum.Font.GothamBold,
	})

	-- Cause-of-hit text (upper center, below timer)
	UISurvivalHud._hitLabel = UIBuilder.createLabel({
		name = "HitText",
		parent = screenGui,
		text = "",
		size = UDim2.fromScale(0.6, 0.05),
		position = UDim2.fromScale(0.5, 0.13),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = HIT_TEXT_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	-- ONE SURVIVOR LEFT callout
	UISurvivalHud._oneSurvivorLabel = UIBuilder.createLabel({
		name = "OneSurvivor",
		parent = screenGui,
		text = GameString.OneSurvivorLeft,
		size = UDim2.fromScale(0.5, 0.045),
		position = UDim2.fromScale(0.5, 0.19),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = WARNING_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})
	;(UISurvivalHud._oneSurvivorLabel :: TextLabel).Visible = false

	-- Off-screen monster indicator
	UISurvivalHud._offscreenArrow = UIBuilder.createLabel({
		name = "MonsterArrow",
		parent = screenGui,
		text = "▲",
		size = UDim2.fromOffset(46, 46),
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
		textColor = Color3.fromRGB(255, 110, 90),
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})
	;(UISurvivalHud._offscreenArrow :: TextLabel).Visible = false

	-- Relay hold: the loudest thing on the HUD, because holding a relay is the
	-- loudest thing you can do in the chamber.
	UISurvivalHud._relayCallLabel = UIBuilder.createLabel({
		name = "RelayCallText",
		parent = screenGui,
		text = GameString.RelayCalling,
		size = UDim2.fromScale(0.6, 0.05),
		position = UDim2.fromScale(0.5, 0.7),
		anchorPoint = Vector2.new(0.5, 0.5),
		textColor = RELAY_CALL_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})
	;(UISurvivalHud._relayCallLabel :: TextLabel).Visible = false

	UISurvivalHud._relayCallTrack = UIBuilder.createFrame({
		name = "RelayCallTrack",
		parent = screenGui,
		size = UDim2.new(0.3, 0, 0, 10),
		position = UDim2.fromScale(0.5, 0.862),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = RELAY_CALL_TRACK_COLOR,
		backgroundTransparency = 0.25,
		cornerRadius = 5,
	})
	;(UISurvivalHud._relayCallTrack :: Frame).Visible = false

	UISurvivalHud._relayCallFill = UIBuilder.createFrame({
		name = "RelayCallFill",
		parent = UISurvivalHud._relayCallTrack :: Frame,
		size = UDim2.fromScale(0, 1),
		position = UDim2.fromScale(0, 0.5),
		anchorPoint = Vector2.new(0, 0.5),
		backgroundColor = RELAY_CALL_COLOR,
		cornerRadius = 5,
	})

	-- The stabilise dial, between the shout and the charge bar: the needle you
	-- are fighting sits directly above the progress it is fighting you for.
	-- The bar spans the needle's full -1 .. 1 range, so the band's width in
	-- scale is exactly CentreHalfWidth.
	local dialTrack = UIBuilder.createFrame({
		name = "RelayDialTrack",
		parent = screenGui,
		size = UDim2.new(0.3, 0, 0, RELAY_DIAL_HEIGHT_PIXELS),
		position = UDim2.fromScale(0.5, 0.78),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = RELAY_CALL_TRACK_COLOR,
		backgroundTransparency = 0.25,
		cornerRadius = 6,
	})
	dialTrack.Visible = false
	UISurvivalHud._relayDialTrack = dialTrack

	UIBuilder.createFrame({
		name = "RelayDialBand",
		parent = dialTrack,
		size = UDim2.fromScale(GameConfig.Relay.Stabilise.CentreHalfWidth, 1),
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = RELAY_DIAL_BAND_COLOR,
		backgroundTransparency = 0.45,
		cornerRadius = 6,
	})

	UISurvivalHud._relayDialNeedle = UIBuilder.createFrame({
		name = "RelayDialNeedle",
		parent = dialTrack,
		size = UDim2.new(0, RELAY_DIAL_NEEDLE_WIDTH_PIXELS, 1, 0),
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = RELAY_DIAL_STEADY_COLOR,
		cornerRadius = 3,
		zIndex = 3,
	})

	-- Key caps, one just off each end of the bar. The control is drawn ON the
	-- thing it controls, so the mapping is spatial and there is nothing to read
	-- and remember — which is what makes it survive being glanced at while the
	-- player is actually watching a doorway. Same reason the touch pads need no
	-- hint: the arrows ARE the control.
	UISurvivalHud._relayDialCapLeft = UIBuilder.createLabel({
		name = "RelayDialCapLeft",
		parent = dialTrack,
		text = GameString.RelayStabiliseCapLeftKeyboard,
		size = UDim2.fromOffset(RELAY_DIAL_CAP_WIDTH_PIXELS, RELAY_DIAL_HEIGHT_PIXELS),
		position = UDim2.new(0, -RELAY_DIAL_CAP_GAP_PIXELS, 0.5, 0),
		anchorPoint = Vector2.new(1, 0.5),
		textColor = RELAY_DIAL_HINT_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	UISurvivalHud._relayDialCapRight = UIBuilder.createLabel({
		name = "RelayDialCapRight",
		parent = dialTrack,
		text = GameString.RelayStabiliseCapRightKeyboard,
		size = UDim2.fromOffset(RELAY_DIAL_CAP_WIDTH_PIXELS, RELAY_DIAL_HEIGHT_PIXELS),
		position = UDim2.new(1, RELAY_DIAL_CAP_GAP_PIXELS, 0.5, 0),
		anchorPoint = Vector2.new(0, 0.5),
		textColor = RELAY_DIAL_HINT_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	-- The caps carry the axis; this line only has to carry how to let go.
	UISurvivalHud._relayDialHint = UIBuilder.createLabel({
		name = "RelayDialHint",
		parent = screenGui,
		text = GameString.RelayStabiliseHintKeyboard,
		size = UDim2.new(0.4, 0, 0, 14),
		position = UDim2.fromScale(0.5, 0.825),
		anchorPoint = Vector2.new(0.5, 0.5),
		textColor = RELAY_DIAL_HINT_COLOR,
		font = Enum.Font.GothamBold,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})
	;(UISurvivalHud._relayDialHint :: TextLabel).Visible = false

	-- Touch nudge pads: only device where the dial has no analog input of its
	-- own. Shown for the length of a session and hidden the rest of the time.
	-- Kept low and at the screen edges so they clear the sprint and flashlight
	-- buttons above them and the centred dial between them — a mistimed touch
	-- landing on the wrong control is a lost relay.
	if UserInputService.TouchEnabled then
		local buttons: { TextButton } = {}
		for _, pad in { { text = "◀", axis = -1, x = 0.03 }, { text = "▶", axis = 1, x = 0.97 } } do
			local button = UIBuilder.createButton({
				name = ("RelayNudge%d"):format(pad.axis),
				parent = screenGui,
				text = pad.text,
				size = UDim2.fromOffset(120, 120),
				position = UDim2.fromScale(pad.x, 0.78),
				anchorPoint = Vector2.new(if pad.axis < 0 then 0 else 1, 0),
				backgroundColor = SPRINT_BUTTON_COLOR,
				backgroundTransparency = 0.25,
				cornerRadius = 60,
				font = Enum.Font.GothamBlack,
			}, function()
				-- Held, not tapped: InputBegan/InputEnded below own it
			end)
			button.Visible = false
			button.InputBegan:Connect(function(input: InputObject)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					UISurvivalHud.relayNudgeChanged:Fire(pad.axis)
				end
			end)
			button.InputEnded:Connect(function(input: InputObject)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					UISurvivalHud.relayNudgeChanged:Fire(0)
				end
			end)
			table.insert(buttons, button)
		end
		UISurvivalHud._relayNudgeButtons = buttons
	end

	-- Sprint stamina meter (bottom center, above the mobile controls)
	local staminaTrack = UIBuilder.createFrame({
		name = "StaminaTrack",
		parent = screenGui,
		size = UDim2.new(0.3, 0, 0, 16),
		position = UDim2.fromScale(0.5, 0.9),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = STAMINA_TRACK_COLOR,
		backgroundTransparency = 0.25,
		cornerRadius = 8,
	})
	UISurvivalHud._staminaFill = UIBuilder.createFrame({
		name = "StaminaFill",
		parent = staminaTrack,
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0.5),
		anchorPoint = Vector2.new(0, 0.5),
		backgroundColor = STAMINA_READY_COLOR,
		cornerRadius = 8,
	})

	-- Hold-to-sprint button: touch only (keyboard uses Shift, gamepad L2)
	if UserInputService.TouchEnabled then
		local sprintButton = UIBuilder.createButton({
			name = "SprintButton",
			parent = screenGui,
			text = GameString.Sprint,
			size = UDim2.fromOffset(120, 120),
			position = UDim2.fromScale(0.97, 0.62),
			anchorPoint = Vector2.new(1, 0),
			backgroundColor = SPRINT_BUTTON_COLOR,
			backgroundTransparency = 0.25,
			cornerRadius = 60,
			font = Enum.Font.GothamBlack,
		}, function()
			-- Sprint is hold-to-use; the taps are handled by InputBegan/InputEnded
		end)
		sprintButton.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				UISurvivalHud.sprintHoldChanged:Fire(true)
			end
		end)
		sprintButton.InputEnded:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				UISurvivalHud.sprintHoldChanged:Fire(false)
			end
		end)
	end

	-- Flashlight control: a toggle button on touch, a keybind hint elsewhere.
	-- Both are driven by setFlashlight() so the HUD always shows the real state.
	if UserInputService.TouchEnabled then
		UISurvivalHud._flashlightButton = UIBuilder.createButton({
			name = "FlashlightButton",
			parent = screenGui,
			text = GameString.Flashlight,
			size = UDim2.fromOffset(96, 96),
			position = UDim2.fromScale(0.97, 0.4),
			anchorPoint = Vector2.new(1, 0),
			backgroundColor = SPRINT_BUTTON_COLOR,
			backgroundTransparency = 0.25,
			cornerRadius = 48,
			font = Enum.Font.GothamBlack,
		}, function()
			UISurvivalHud.flashlightToggleRequested:Fire()
		end)
	else
		UISurvivalHud._flashlightHintLabel = UIBuilder.createLabel({
			name = "FlashlightHint",
			parent = screenGui,
			text = GameString.FlashlightOnHint,
			size = UDim2.new(0.16, 0, 0, 18),
			position = UDim2.fromScale(0.5, 0.94),
			anchorPoint = Vector2.new(0.5, 0.5),
			textColor = FLASHLIGHT_ON_COLOR,
			font = Enum.Font.GothamBold,
			strokeColor = Color3.fromRGB(10, 10, 16),
		})
	end

	-- Captured overlay (bottom): cause, return hint, spectate controls
	local capturedPanel = UIBuilder.createFrame({
		name = "CapturedPanel",
		parent = screenGui,
		size = UDim2.fromScale(0.86, 0.2),
		position = UDim2.fromScale(0.5, 0.97),
		anchorPoint = Vector2.new(0.5, 1),
		backgroundColor = PANEL_COLOR,
		backgroundTransparency = 0.2,
		cornerRadius = 16,
	})
	capturedPanel.Visible = false
	UISurvivalHud._capturedPanel = capturedPanel

	UISurvivalHud._capturedTitleLabel = UIBuilder.createLabel({
		name = "CapturedTitle",
		parent = capturedPanel,
		text = "",
		size = UDim2.fromScale(0.94, 0.3),
		position = UDim2.fromScale(0.5, 0.06),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = HIT_TEXT_COLOR,
		font = Enum.Font.GothamBlack,
	})
	UIBuilder.createLabel({
		name = "ReturnHint",
		parent = capturedPanel,
		text = GameString.SurviveTheRoundToReturn,
		size = UDim2.fromScale(0.94, 0.2),
		position = UDim2.fromScale(0.5, 0.38),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = Color3.fromRGB(200, 210, 230),
		font = Enum.Font.GothamBold,
	})
	UISurvivalHud._spectatingLabel = UIBuilder.createLabel({
		name = "Spectating",
		parent = capturedPanel,
		text = "",
		size = UDim2.fromScale(0.4, 0.28),
		position = UDim2.fromScale(0.06, 0.64),
		textColor = Color3.fromRGB(180, 190, 215),
		font = Enum.Font.Gotham,
	})
	UIBuilder.createButton({
		name = "NextSurvivorButton",
		parent = capturedPanel,
		text = GameString.NextSurvivor,
		size = UDim2.fromScale(0.42, 0.3),
		position = UDim2.fromScale(0.94, 0.62),
		anchorPoint = Vector2.new(1, 0),
		backgroundColor = Color3.fromRGB(90, 150, 255),
		cornerRadius = 12,
	}, function()
		UISurvivalHud.nextSurvivorRequested:Fire()
	end)

	local visibilityChanged = UIHandler.registerLayer(LAYER_ID, UILayerType.HeadsUpDisplay, UISurvivalHud)
	visibilityChanged:Connect(function(isVisible: any)
		local gui = UISurvivalHud._screenGui
		if gui then
			gui.Enabled = isVisible :: boolean
		end
		if isVisible then
			UISurvivalHud._startRenderLoop()
		else
			UISurvivalHud._stopRenderLoop()
		end
	end)
end

function UISurvivalHud._startRenderLoop()
	if UISurvivalHud._renderConnection then
		return
	end
	UISurvivalHud._renderConnection = RunService.RenderStepped:Connect(function()
		-- Timer countdown; untimed phases (chamber hunt) show no number
		local timerLabel = UISurvivalHud._timerLabel
		if timerLabel then
			local remaining = math.max(0, UISurvivalHud._timerEndsAtServerTime - Workspace:GetServerTimeNow())
			timerLabel.Text = if remaining > 0 then tostring(math.ceil(remaining)) else ""
		end

		UISurvivalHud._updateOffscreenArrow()
	end)
end

function UISurvivalHud._stopRenderLoop()
	local connection = UISurvivalHud._renderConnection
	if connection then
		connection:Disconnect()
		UISurvivalHud._renderConnection = nil
	end
end

function UISurvivalHud._updateOffscreenArrow()
	local arrow = UISurvivalHud._offscreenArrow
	if not arrow then
		return
	end

	local camera = Workspace.CurrentCamera
	local monsterModel = Workspace:FindFirstChild(ArenaObjectName.MonsterModel)
	local monsterRoot = monsterModel and monsterModel:FindFirstChild(ArenaObjectName.MonsterRoot)
	if not camera or not monsterRoot or not monsterRoot:IsA("BasePart") then
		arrow.Visible = false
		return
	end

	local targetPosition = monsterRoot.Position + Vector3.new(0, 8, 0)
	local screenPoint, isOnScreen = camera:WorldToViewportPoint(targetPosition)
	if isOnScreen then
		arrow.Visible = false
		return
	end

	local viewportSize = camera.ViewportSize
	local screenCenter = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
	local towardMonster = Vector2.new(screenPoint.X - screenCenter.X, screenPoint.Y - screenCenter.Y)
	if screenPoint.Z < 0 then
		towardMonster = -towardMonster -- behind the camera: flip
	end
	if towardMonster.Magnitude < 1 then
		arrow.Visible = false
		return
	end
	towardMonster = towardMonster.Unit

	local margin = 70
	local halfWidth = viewportSize.X / 2 - margin
	local halfHeight = viewportSize.Y / 2 - margin
	local scale = math.min(
		halfWidth / math.max(0.001, math.abs(towardMonster.X)),
		halfHeight / math.max(0.001, math.abs(towardMonster.Y))
	)
	local edgePosition = screenCenter + towardMonster * scale

	arrow.Visible = true
	arrow.Position = UDim2.fromOffset(math.floor(edgePosition.X), math.floor(edgePosition.Y))
	arrow.Rotation = math.deg(math.atan2(towardMonster.Y, towardMonster.X)) + 90
end

-- Called on every snapshot while the Survival phase is active
function UISurvivalHud.updateSnapshot(snapshot: GameTypes.GameSnapshotType)
	UISurvivalHud._timerEndsAtServerTime = snapshot.phaseEndsAtServerTime

	-- My integrity
	local myIntegrity = GameConfig.Player.MaxIntegrity
	local activeCount = 0
	local capturedCount = 0
	for _, playerState in snapshot.playerStates do
		if playerState.userId == localPlayer.UserId then
			myIntegrity = playerState.integrity
		end
		if playerState.isCaptured then
			capturedCount += 1
		else
			activeCount += 1
		end
	end
	for index, icon in UISurvivalHud._integrityIcons do
		icon.BackgroundColor3 = if index <= myIntegrity then INTEGRITY_FULL_COLOR else INTEGRITY_EMPTY_COLOR
	end

	local countsLabel = UISurvivalHud._countsLabel
	if countsLabel then
		countsLabel.Text = string.format(GameString.ActiveCapturedFormat, activeCount, capturedCount)
	end

	local oneSurvivorLabel = UISurvivalHud._oneSurvivorLabel
	if oneSurvivorLabel then
		oneSurvivorLabel.Visible = activeCount == 1 and capturedCount > 0
	end

	-- Installed mutation icon chips
	local iconsRow = UISurvivalHud._mutationIconsRow
	if iconsRow then
		for _, child in iconsRow:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		for _, installed in snapshot.installedMutations do
			local info = MutationInfo[installed.mutationId]
			local chip = UIBuilder.createLabel({
				name = "Chip" .. installed.mutationId,
				parent = iconsRow,
				text = info.icon,
				size = UDim2.fromScale(0.9, 0.9),
				position = UDim2.fromScale(0, 0),
				backgroundColor = info.color,
				backgroundTransparency = 0.6,
				cornerRadius = 8,
			})
			chip.SizeConstraint = Enum.SizeConstraint.RelativeYY
		end
	end
end

--[[
	Renders the sprint meter. Blue while stamina is available, yellow while
	sprinting, red once the bar has run dry and sprint is locked out, and tar
	black while Tar Glands is holding the sprint shut — the bar is still full
	in that case, so the colour is the only thing that explains the refusal.

	@param fraction -- 0..1 stamina remaining
	@param isSprinting -- sprinting right now
	@param isExhausted -- ran dry; sprint refused until the bar recovers
	@param isSprintLocked -- standing in (or just out of) tar; sprint refused
--]]
function UISurvivalHud.setStamina(
	fraction: number,
	isSprinting: boolean,
	isExhausted: boolean,
	isSprintLocked: boolean?
)
	local fill = UISurvivalHud._staminaFill
	if not fill then
		return
	end

	fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	fill.BackgroundColor3 = if isSprintLocked
		then STAMINA_TAR_LOCKED_COLOR
		elseif isExhausted then STAMINA_EXHAUSTED_COLOR
		elseif isSprinting then STAMINA_SPRINT_COLOR
		else STAMINA_READY_COLOR
end

--[[
	Renders the local player's flashlight state: the touch button lights up
	while it is on, and the keyboard hint reads back its state.

	@param isOn -- flashlight currently lit
--]]
--[[
	The local player's live relay stabilise (RelayStabiliseClient
	.sessionChanged): the needle, the band it has to sit in, and the touch pads
	that drive it.

	The charge bar and the shout banner are setRelayCall's job — this is only
	the dial. Both are driven from the same signal so they can never disagree.

	@param needle -- -1..1 position, or nil the moment the session ends
	@param isCentred -- whether the needle is currently charging the relay
]]
function UISurvivalHud.setRelayStabilise(needle: number?, isCentred: boolean?)
	local track = UISurvivalHud._relayDialTrack :: Frame?
	local dialNeedle = UISurvivalHud._relayDialNeedle :: Frame?
	local hint = UISurvivalHud._relayDialHint :: TextLabel?
	local capLeft = UISurvivalHud._relayDialCapLeft :: TextLabel?
	local capRight = UISurvivalHud._relayDialCapRight :: TextLabel?
	if not track or not dialNeedle or not hint or not capLeft or not capRight then
		return
	end

	local isLive = needle ~= nil
	track.Visible = isLive
	hint.Visible = isLive
	local buttons = UISurvivalHud._relayNudgeButtons
	if buttons then
		for _, button in buttons do
			button.Visible = isLive
		end
	end

	if not needle then
		return
	end

	-- On touch the on-screen pads ARE the control, so caps would be noise.
	local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local isGamepadOnly = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	capLeft.Visible = not isTouch
	capRight.Visible = not isTouch
	capLeft.Text = if isGamepadOnly
		then GameString.RelayStabiliseCapLeftGamepad
		else GameString.RelayStabiliseCapLeftKeyboard
	capRight.Text = if isGamepadOnly
		then GameString.RelayStabiliseCapRightGamepad
		else GameString.RelayStabiliseCapRightKeyboard
	hint.Text = if isTouch
		then GameString.RelayStabiliseHintTouch
		elseif isGamepadOnly then GameString.RelayStabiliseHintGamepad
		else GameString.RelayStabiliseHintKeyboard
	-- The needle spans -1..1 across the full width of the track.
	dialNeedle.Position = UDim2.fromScale((needle + 1) / 2, 0.5)
	dialNeedle.BackgroundColor3 = if isCentred then RELAY_DIAL_STEADY_COLOR else RELAY_DIAL_SLIPPING_COLOR
end

--[[
	The local player's relay shout and charge bar (RelayStabiliseClient
	.sessionChanged).

	@param progress -- 0..1 charge on the relay, or nil the moment it ends
	@param wasCompleted -- only meaningful when progress is nil: true if the
	       relay was actually powered, false if the session was given up on
]]
function UISurvivalHud.setRelayCall(progress: number?, wasCompleted: boolean?)
	local label = UISurvivalHud._relayCallLabel :: TextLabel?
	local track = UISurvivalHud._relayCallTrack :: Frame?
	local fill = UISurvivalHud._relayCallFill :: Frame?
	if not label or not track or not fill then
		return
	end

	UISurvivalHud._relayCallLostToken += 1

	if progress then
		label.Visible = true
		label.Text = if progress >= RELAY_CALL_HEARD_AT then GameString.RelayCallHeard else GameString.RelayCalling
		label.TextColor3 = RELAY_CALL_COLOR
		track.Visible = true
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
		return
	end

	track.Visible = false
	fill.Size = UDim2.fromScale(0, 1)

	if wasCompleted == false then
		-- Called it, got nothing: name the mistake before the banner goes away.
		local token = UISurvivalHud._relayCallLostToken
		label.Visible = true
		label.Text = GameString.RelayCallLost
		label.TextColor3 = HIT_TEXT_COLOR
		task.delay(RELAY_CALL_LOST_SECONDS, function()
			if UISurvivalHud._relayCallLostToken == token and label.Parent then
				label.Visible = false
			end
		end)
		return
	end

	label.Visible = false
end

function UISurvivalHud.setFlashlight(isOn: boolean)
	local button = UISurvivalHud._flashlightButton
	if button then
		button.TextColor3 = if isOn then FLASHLIGHT_ON_COLOR else FLASHLIGHT_OFF_COLOR
		button.BackgroundTransparency = if isOn then 0.1 else 0.5
	end

	local hintLabel = UISurvivalHud._flashlightHintLabel
	if hintLabel then
		hintLabel.Text = if isOn then GameString.FlashlightOnHint else GameString.FlashlightOffHint
		hintLabel.TextColor3 = if isOn then FLASHLIGHT_ON_COLOR else FLASHLIGHT_OFF_COLOR
	end
end

-- Short cause-of-hit feedback ("HIT BY LASER EYE")
function UISurvivalHud.showHitFeedback(text: string)
	local hitLabel = UISurvivalHud._hitLabel
	if not hitLabel then
		return
	end

	UISurvivalHud._hitToken += 1
	local token = UISurvivalHud._hitToken
	hitLabel.Text = text
	task.delay(HIT_TEXT_SECONDS, function()
		if UISurvivalHud._hitToken == token then
			hitLabel.Text = ""
		end
	end)
end

-- Captured overlay control
function UISurvivalHud.setCapturedInfo(capturedByText: string?)
	local panel = UISurvivalHud._capturedPanel
	local titleLabel = UISurvivalHud._capturedTitleLabel
	if not panel or not titleLabel then
		return
	end

	if capturedByText then
		titleLabel.Text = capturedByText
		panel.Visible = true
	else
		panel.Visible = false
	end
end

function UISurvivalHud.setSpectatingName(displayName: string?)
	local label = UISurvivalHud._spectatingLabel
	if label then
		label.Text = if displayName then string.format(GameString.SpectatingFormat, displayName) else ""
	end
end

function UISurvivalHud.getLayerId(): UILayerId.EnumType
	return LAYER_ID
end

return UISurvivalHud

--!strict

--[[
	HeadsUpDisplay layer for short full-screen banner announcements:
	  "CHOOSE WHAT WILL CHASE YOU", "LINH MADE IT WORSE: LASER EYE",
	  "YOU SURVIVED YOUR IDEA", and similar beats between phases.

	Registered as a HUD layer that is always shown; individual banners
	manage their own visibility and auto-hide.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UILayerId = require(ReplicatedStorage.Source.SharedConstants.UILayerId)
local UILayerType = require(ReplicatedStorage.Source.SharedConstants.UILayerType)
local UIHandler = require(ReplicatedStorage.Source.UI.UIHandler)
local UIBuilder = require(ReplicatedStorage.Source.MonsterGame.Client.UIBuilder)

local LAYER_ID: UILayerId.EnumType = UILayerId.Announcement
local BANNER_COLOR = Color3.fromRGB(20, 22, 34)
local TITLE_COLOR = Color3.fromRGB(255, 235, 130)
local SUBTITLE_COLOR = Color3.fromRGB(235, 238, 245)

local UIAnnouncement = {}
UIAnnouncement._screenGui = nil :: ScreenGui?
UIAnnouncement._container = nil :: Frame?
UIAnnouncement._titleLabel = nil :: TextLabel?
UIAnnouncement._subtitleLabel = nil :: TextLabel?
UIAnnouncement._bannerToken = 0

function UIAnnouncement.setup(parent: Instance)
	local screenGui = UIBuilder.createScreenGui("AnnouncementGui", parent, 30)
	UIAnnouncement._screenGui = screenGui

	local container = UIBuilder.createFrame({
		name = "BannerContainer",
		parent = screenGui,
		size = UDim2.fromScale(0.9, 0.16),
		position = UDim2.fromScale(0.5, 0.3),
		anchorPoint = Vector2.new(0.5, 0.5),
		backgroundColor = BANNER_COLOR,
		backgroundTransparency = 0.25,
		cornerRadius = 14,
	})
	container.Visible = false
	UIAnnouncement._container = container

	UIAnnouncement._titleLabel = UIBuilder.createLabel({
		name = "Title",
		parent = container,
		text = "",
		size = UDim2.fromScale(0.96, 0.55),
		position = UDim2.fromScale(0.5, 0.08),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = TITLE_COLOR,
		font = Enum.Font.GothamBlack,
		strokeColor = Color3.fromRGB(10, 10, 16),
	})

	UIAnnouncement._subtitleLabel = UIBuilder.createLabel({
		name = "Subtitle",
		parent = container,
		text = "",
		size = UDim2.fromScale(0.96, 0.3),
		position = UDim2.fromScale(0.5, 0.65),
		anchorPoint = Vector2.new(0.5, 0),
		textColor = SUBTITLE_COLOR,
		font = Enum.Font.GothamBold,
	})

	local visibilityChanged = UIHandler.registerLayer(LAYER_ID, UILayerType.HeadsUpDisplay, UIAnnouncement)
	visibilityChanged:Connect(function(isVisible: any)
		if UIAnnouncement._screenGui then
			(UIAnnouncement._screenGui :: ScreenGui).Enabled = isVisible :: boolean
		end
	end)
	UIHandler.show(LAYER_ID)
end

-- Shows a banner for `seconds`, replacing any banner currently showing
function UIAnnouncement.showBanner(titleText: string, subtitleText: string, seconds: number)
	local container = UIAnnouncement._container
	local titleLabel = UIAnnouncement._titleLabel
	local subtitleLabel = UIAnnouncement._subtitleLabel
	if not container or not titleLabel or not subtitleLabel then
		return
	end

	UIAnnouncement._bannerToken += 1
	local token = UIAnnouncement._bannerToken

	titleLabel.Text = titleText
	subtitleLabel.Text = subtitleText
	container.Visible = true

	-- Punch-in for readability without screen-filling flashes
	container.Size = UDim2.fromScale(0.8, 0.14)
	TweenService:Create(container, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(0.9, 0.16),
	}):Play()

	task.delay(seconds, function()
		if UIAnnouncement._bannerToken == token then
			container.Visible = false
		end
	end)
end

function UIAnnouncement.hideBanner()
	UIAnnouncement._bannerToken += 1
	local container = UIAnnouncement._container
	if container then
		container.Visible = false
	end
end

function UIAnnouncement.getLayerId(): UILayerId.EnumType
	return LAYER_ID
end

return UIAnnouncement

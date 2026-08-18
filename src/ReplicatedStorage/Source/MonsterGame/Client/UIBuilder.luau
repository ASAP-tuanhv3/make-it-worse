--!strict

--[[
	Tiny helpers for building the prototype's mobile-first UI in code.
	Big touch targets, TextScaled everywhere, no hover-dependent behavior.
--]]

local UIBuilder = {}

export type FrameProps = {
	name: string,
	parent: Instance,
	size: UDim2,
	position: UDim2,
	anchorPoint: Vector2?,
	backgroundColor: Color3?,
	backgroundTransparency: number?,
	cornerRadius: number?,
	zIndex: number?,
}

export type LabelProps = {
	name: string,
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	anchorPoint: Vector2?,
	textColor: Color3?,
	font: Enum.Font?,
	backgroundColor: Color3?,
	backgroundTransparency: number?,
	cornerRadius: number?,
	textWrapped: boolean?,
	zIndex: number?,
	strokeColor: Color3?,
}

function UIBuilder.createScreenGui(name: string, parent: Instance, displayOrder: number): ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = name
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = displayOrder
	screenGui.Enabled = false
	screenGui.Parent = parent
	return screenGui
end

function UIBuilder.createFrame(props: FrameProps): Frame
	local frame = Instance.new("Frame")
	frame.Name = props.name
	frame.Size = props.size
	frame.Position = props.position
	frame.AnchorPoint = props.anchorPoint or Vector2.zero
	frame.BackgroundColor3 = props.backgroundColor or Color3.fromRGB(20, 22, 34)
	frame.BackgroundTransparency = props.backgroundTransparency or 0
	frame.BorderSizePixel = 0
	frame.ZIndex = props.zIndex or 1
	if props.cornerRadius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, props.cornerRadius)
		corner.Parent = frame
	end
	frame.Parent = props.parent
	return frame
end

function UIBuilder.createLabel(props: LabelProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = props.name
	label.Text = props.text
	label.Size = props.size
	label.Position = props.position
	label.AnchorPoint = props.anchorPoint or Vector2.zero
	label.TextColor3 = props.textColor or Color3.fromRGB(255, 255, 255)
	label.Font = props.font or Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = if props.textWrapped == nil then true else props.textWrapped
	label.BackgroundColor3 = props.backgroundColor or Color3.fromRGB(0, 0, 0)
	label.BackgroundTransparency = if props.backgroundTransparency == nil then 1 else props.backgroundTransparency
	label.BorderSizePixel = 0
	label.ZIndex = props.zIndex or 1
	if props.cornerRadius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, props.cornerRadius)
		corner.Parent = label
	end
	if props.strokeColor then
		local stroke = Instance.new("UIStroke")
		stroke.Color = props.strokeColor
		stroke.Thickness = 2
		stroke.Parent = label
	end
	label.Parent = props.parent
	return label
end

function UIBuilder.createButton(props: LabelProps, onActivated: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Name = props.name
	button.Text = props.text
	button.Size = props.size
	button.Position = props.position
	button.AnchorPoint = props.anchorPoint or Vector2.zero
	button.TextColor3 = props.textColor or Color3.fromRGB(255, 255, 255)
	button.Font = props.font or Enum.Font.GothamBlack
	button.TextScaled = true
	button.TextWrapped = true
	button.BackgroundColor3 = props.backgroundColor or Color3.fromRGB(90, 200, 120)
	button.BackgroundTransparency = props.backgroundTransparency or 0
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.ZIndex = props.zIndex or 1
	if props.cornerRadius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, props.cornerRadius)
		corner.Parent = button
	end
	button.Activated:Connect(onActivated)
	button.Parent = props.parent
	return button
end

-- Adds padding inside a frame
function UIBuilder.addPadding(parent: Instance, pixels: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, pixels)
	padding.PaddingBottom = UDim.new(0, pixels)
	padding.PaddingLeft = UDim.new(0, pixels)
	padding.PaddingRight = UDim.new(0, pixels)
	padding.Parent = parent
end

return UIBuilder

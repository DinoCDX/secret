-- Material 3 inspired dark theme: tonal surfaces, a single primary accent, and pill or rounded shapes.
local Theme = {}

Theme.surface = Color3.fromRGB(20, 18, 24)
Theme.surfaceContainer = Color3.fromRGB(33, 30, 39)
Theme.surfaceContainerHigh = Color3.fromRGB(43, 40, 50)
Theme.onSurface = Color3.fromRGB(230, 225, 229)
Theme.onSurfaceVariant = Color3.fromRGB(202, 196, 208)
Theme.primary = Color3.fromRGB(208, 188, 255)
Theme.tertiary = Color3.fromRGB(239, 184, 200)
Theme.outline = Color3.fromRGB(147, 143, 153)
Theme.track = Color3.fromRGB(70, 66, 80)

Theme.font = Enum.Font.GothamMedium
Theme.fontBold = Enum.Font.GothamBold

function Theme.Round(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
	return corner
end

-- Rounded surface. Radius 999 gives a pill shape.
function Theme.Surface(name, parent, props)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = props.anchor or Vector2.new(0, 0)
	frame.Position = props.pos or UDim2.new()
	frame.Size = props.size or UDim2.new(0, 100, 0, 40)
	frame.BackgroundColor3 = props.color or Theme.surfaceContainer
	frame.BackgroundTransparency = props.transparency or 0
	frame.BorderSizePixel = 0
	frame.Visible = props.visible ~= false
	frame.Parent = parent
	Theme.Round(frame, props.radius or 999)
	return frame
end

function Theme.Text(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = props.pos or UDim2.new()
	label.Size = props.size or UDim2.new(1, 0, 0, 16)
	label.Font = props.font or Theme.font
	label.TextSize = props.textSize or 14
	label.TextColor3 = props.color or Theme.onSurface
	label.TextXAlignment = props.align or Enum.TextXAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = props.text or ""
	label.Parent = parent
	return label
end

-- Thin progress track with a rounded fill. Returns the fill frame.
function Theme.Bar(parent, pos, size, color)
	local track = Instance.new("Frame")
	track.Position = pos
	track.Size = size
	track.BackgroundColor3 = Theme.track
	track.BorderSizePixel = 0
	track.Parent = parent
	Theme.Round(track, 3)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = color or Theme.primary
	fill.BorderSizePixel = 0
	fill.Parent = track
	Theme.Round(fill, 3)

	return fill
end

return Theme

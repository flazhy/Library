local Library = ...
local Theme = Library.Theme
local Helpers = {}
local TextService = game:GetService("TextService")
local PURPLE = Theme.Themes.Purple
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
Helpers.C = C
Helpers.KeepFont = setmetatable({}, { __mode = "k" })
function Helpers.Hex(str, fallback)
    fallback = fallback or PURPLE.AccentLight
    if typeof(str) == "Color3" then return str end
    if type(str) ~= "string" then return fallback end
    str = str:gsub("#", ""):gsub("%s+", "")
    if #str == 6 then
        local r = tonumber(str:sub(1, 2), 16)
        local g = tonumber(str:sub(3, 4), 16)
        local b = tonumber(str:sub(5, 6), 16)
        if r and g and b then return C(r, g, b) end
    end
    return fallback
end
function Helpers.ToHex(color)
    return string.format("#%02X%02X%02X",
        math.clamp(math.floor(color.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(color.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(color.B * 255 + 0.5), 0, 255))
end
local GUI_BASES = {
    Frame = true, TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true,
    ScrollingFrame = true, ViewportFrame = true, CanvasGroup = true, VideoFrame = true,
}
local function SetProp(Inst, Prop, Value) Inst[Prop] = Value end
local function SetProps(Inst, Props)
    for K, V in pairs(Props) do
        if K ~= "Children" and K ~= "Parent" then Inst[K] = V end
    end
end
function Helpers.h(class, props, parent)
    local inst = Instance.new(class)
    props = props or {}
    if GUI_BASES[class] and props.BorderSizePixel == nil then inst.BorderSizePixel = 0 end
    if not pcall(SetProps, inst, props) then
        for K, V in pairs(props) do
            if K ~= "Children" and K ~= "Parent" then pcall(SetProp, inst, K, V) end
        end
    end
    if props.Children then
        for _, child in ipairs(props.Children) do
            child.Parent = inst
        end
    end
    inst.Parent = props.Parent or parent
    return inst
end
function Helpers.corner(radius, scale)
    return Helpers.h("UICorner", { CornerRadius = UDim.new(scale or 0, radius or 6) })
end
function Helpers.stroke(color, transparency, thickness)
    return Helpers.h("UIStroke", {
        Color = color or PURPLE.Accent,
        Transparency = transparency or 0.7,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end
function Helpers.gradient(colors, rotation)
    local points = {}
    for i, col in ipairs(colors) do
        points[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), col)
    end
    return Helpers.h("UIGradient", { Color = ColorSequence.new(points), Rotation = rotation or 90 })
end
function Helpers.padding(top, right, bottom, left)
    return Helpers.h("UIPadding", {
        PaddingTop = UDim.new(0, top or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        PaddingLeft = UDim.new(0, left or 0),
    })
end
function Helpers.listLayout(padding, horizontal, alignment)
    return Helpers.h("UIListLayout", {
        Padding = UDim.new(0, padding or 4),
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        HorizontalAlignment = alignment or Enum.HorizontalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
end
local LABEL_OPTS = {
    Font = true, TextSize = true, Color = true, Align = true, VAlign = true, Wrapped = true, Rich = true,
    Size = true, Position = true, Anchor = true, ZIndex = true, Truncate = true, Children = true, Parent = true,
}
function Helpers.label(text, opts)
    opts = opts or {}
    local props = {
        BackgroundTransparency = 1,
        Text = text or "",
        Font = opts.Font or Enum.Font.Gotham,
        TextSize = opts.TextSize or 13,
        TextColor3 = opts.Color or PURPLE.Text,
        TextXAlignment = opts.Align or Enum.TextXAlignment.Left,
        TextYAlignment = opts.VAlign or Enum.TextYAlignment.Center,
        TextWrapped = opts.Wrapped or false,
        RichText = opts.Rich or false,
    }
    if opts.Size then props.Size = opts.Size end
    if opts.Position then props.Position = opts.Position end
    if opts.Anchor then props.AnchorPoint = opts.Anchor end
    if opts.ZIndex then props.ZIndex = opts.ZIndex end
    if opts.Truncate then props.TextTruncate = Enum.TextTruncate.AtEnd end
    if opts.Children then props.Children = opts.Children end
    for k, v in pairs(opts) do
        if not LABEL_OPTS[k] then props[k] = v end
    end
    return Helpers.h("TextLabel", props, opts.Parent)
end
function Helpers.Trim(text)
    if type(text) ~= "string" then return "" end
    local trimmed = text:gsub("^%s+", ""):gsub("%s+$", "")
    return trimmed
end
function Helpers.TextHeight(text, font, size, width)
    if not text or text == "" then return 0 end
    font = font or Enum.Font.Gotham
    size = size or 11
    width = width or 150
    return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000)).Y
end
local alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
function Helpers.RandomName(len)
    len = len or 16
    local out = {}
    for i = 1, len do
        local r = math.random(1, #alphabet)
        out[i] = alphabet:sub(r, r)
    end
    return table.concat(out)
end
function Helpers.Protect(gui, coreGui)
    local env = (getgenv and getgenv()) or _G
    if env.HIDEUI then
        gui.Parent = env.HIDEUI
    elseif gethui then
        gui.Parent = gethui()
    elseif syn and syn.protect_gui then
        pcall(syn.protect_gui, gui)
        gui.Parent = coreGui
    else
        gui.Parent = coreGui
    end
end
function Helpers.MakeDraggable(topBar, body, UIS, bind, onMoved)
    bind = bind or function(signal, fn) return signal:Connect(fn) end
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local threshold = isMobile and 12 or 6
    local function stop()
        dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    end
    local function start(input)
        if dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not body or not body.Parent then return end
        dragging, dragInput = true, input
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        startPos = body.Position
        moved = false
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End
                or input.UserInputState == Enum.UserInputState.Cancel then
                stop()
            end
        end)
    end
    local function attach(elem)
        if not elem or not elem:IsA("GuiObject") then return end
        if elem:IsA("TextButton") or elem:IsA("ImageButton") or elem:IsA("TextBox") then return end
        elem.InputBegan:Connect(start)
    end
    if topBar then
        attach(topBar)
        for _, child in ipairs(topBar:GetChildren()) do attach(child) end
        topBar.ChildAdded:Connect(attach)
    end
    bind(UIS.InputChanged, function(input)
        if not dragging or not body or not body.Parent or not dragStart or not startPos then return end
        if dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1 then
            local ok, pressed = pcall(function() return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end)
            if ok and pressed == false then stop() return end
        end
        if input == dragInput
            or (dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseMovement)
            or input.UserInputType == Enum.UserInputType.Touch then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
            if not moved and delta.Magnitude >= threshold then moved = true end
            if moved then
                body.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                if onMoved then onMoved() end
            end
        end
    end)
    bind(UIS.InputEnded, function(input)
        if not dragging then return end
        if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            stop()
        end
    end)
end
return Helpers

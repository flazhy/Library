local Library = ...
local Helpers, Motor, Theme = Library.Helpers, Library.Motor, Library.Theme
local UIS = game:GetService("UserInputService")
local h, corner, stroke = Helpers.h, Helpers.corner, Helpers.stroke
local R, F = Theme.Radius, Theme.Fonts
local WHITE = Color3.new(1, 1, 1)
local Kit = {}
Kit.Icons = {
    home = "rbxassetid://10723407389", crown = "rbxassetid://10709818626", rocket = "rbxassetid://10734934585",
    wifi = "rbxassetid://10747382504", globe = "rbxassetid://10723404337", cpu = "rbxassetid://10709813383",
    clock = "rbxassetid://10709805144", play = "rbxassetid://10734923549", shield = "rbxassetid://10734951367",
    star = "rbxassetid://10734966248", trash = "rbxassetid://10747362241", search = "rbxassetid://10734943674",
    settings = "rbxassetid://10734950309", user = "rbxassetid://10747373176", link = "rbxassetid://10723426722",
    copy = "rbxassetid://10709812159", right = "rbxassetid://10709791437", down = "rbxassetid://10709790948",
    close = "rbxassetid://10747384394", minus = "rbxassetid://10734896206", maximize = "rbxassetid://10734886735",
    palette = "rbxassetid://10734910430", layers = "rbxassetid://10723424505", activity = "rbxassetid://10709752035",
    check = "rbxassetid://10709790644", arrow = "rbxassetid://10709768347", chat = "rbxassetid://10734888000",
    music = "rbxassetid://10734900215", users = "rbxassetid://10747373426", gauge = "rbxassetid://10723395708",
    server = "rbxassetid://10734949856", power = "rbxassetid://10734930466", sliders = "rbxassetid://10734963191",
    info = "rbxassetid://10723415903", save = "rbxassetid://10734941499", key = "rbxassetid://10723416652",
    lock = "rbxassetid://10723434711", pin = "rbxassetid://10734922324", dashboard = "rbxassetid://10723424646",
    verified = "rbxassetid://10747374131", pointer = "rbxassetid://10734898355",
    bell = "rbxassetid://10709775704", alert = "rbxassetid://10709753149", checkCircle = "rbxassetid://10709790387",
    xCircle = "rbxassetid://10747383819", list = "rbxassetid://10723433811", chevrons = "rbxassetid://10709797508",
    eye = "rbxassetid://10723346959", eyeOff = "rbxassetid://10723346871", expand = "rbxassetid://10723346553",
    grip = "rbxassetid://10723405236",
}
Kit.Brands = {
    discord = { Icon = "rbxassetid://129297846250682" },
    tiktok = { Icon = "http://www.roblox.com/asset/?id=14620084334" },
}
function Kit.brand(name)
    if type(name) ~= "string" then return nil end
    return Kit.Brands[string.lower(name)]
end
Kit.Logo = "rbxassetid://87383580130479"
Kit.Motion = { Fast = 0.12, Base = 0.2, Slow = 0.32, Ease = "Quint.Out", Pop = "Back.Out", Soft = "Sine.Out" }
function Kit.tone(inst, from, to, rotation)
    inst.BackgroundColor3 = WHITE
    return h("UIGradient", { Name = "Tone", Color = ColorSequence.new(from, to), Rotation = rotation or 90 }, inst)
end
local RIPPLE_IMAGE = "rbxassetid://266543268"
local RIPPLE_COLOR = Color3.fromRGB(240, 230, 255)
local RIPPLE_TIME = 0.38
local rippleHosts = setmetatable({}, { __mode = "k" })
local rippleZ = setmetatable({}, { __mode = "k" })
local function chainScale(inst)
    local scale = 1
    local node = inst
    while node and not node:IsA("ScreenGui") do
        local ui = node:FindFirstChildOfClass("UIScale")
        if ui and ui.Scale > 0 then scale = scale * ui.Scale end
        node = node.Parent
    end
    if scale <= 0 then return 1 end
    return scale
end
local function topZ(inst)
    local cached = rippleZ[inst]
    if cached then return cached end
    local z = 1
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("GuiObject") and d.ZIndex > z then z = d.ZIndex end
    end
    rippleZ[inst] = z
    return z
end
local function splash(button, x, y)
    if Motor.Lite or not button.Parent then return end
    local old = rippleHosts[button]
    if old and old.Parent then old:Destroy() end
    rippleHosts[button] = nil
    local gui = button:FindFirstAncestorWhichIsA("ScreenGui")
    if not gui then return end
    local target, node = button, button
    while node.Parent and not node.Parent:IsA("ScreenGui") do
        node = node.Parent
        target = node
    end
    local at, area = button.AbsolutePosition, button.AbsoluteSize
    local from = target.AbsolutePosition
    local scale = chainScale(target)
    local ratio = chainScale(button) / scale
    local width, height = area.X / scale, area.Y / scale
    if width < 2 or height < 2 then return end
    local originX, originY = width / 2, height / 2
    if x and y then
        local relX, relY = (x - at.X) / scale, (y - at.Y) / scale
        if relX >= 0 and relY >= 0 and relX <= width and relY <= height then
            originX, originY = relX, relY
        end
    end
    local host = h("Frame", {
        Name = "ClickRipple", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
        Active = false, ZIndex = topZ(target) + 1,
        Position = UDim2.fromOffset((at.X - from.X) / scale, (at.Y - from.Y) / scale),
        Size = UDim2.fromOffset(width, height),
    }, target)
    rippleHosts[button] = host
    local edge = button:FindFirstChildOfClass("UICorner")
    if edge then
        local radius = edge.CornerRadius
        h("UICorner", { CornerRadius = UDim.new(radius.Scale, radius.Offset * ratio) }, host)
    end
    local reachX = math.max(originX, width - originX)
    local reachY = math.max(originY, height - originY)
    local reach = math.sqrt(reachX * reachX + reachY * reachY)
    local diameter = math.max(reach * 2, height * 1.4)
    local circle = h("ImageLabel", {
        Name = "Circle", BackgroundTransparency = 1, Image = RIPPLE_IMAGE, ImageColor3 = RIPPLE_COLOR,
        ImageTransparency = 0.68, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
        Position = UDim2.fromOffset(originX, originY), ZIndex = topZ(target) + 2, Active = false,
    }, host)
    Motor.Tween(circle, { Size = UDim2.fromOffset(diameter, diameter), ImageTransparency = 1 }, RIPPLE_TIME, "Cubic.Out", function()
        if host.Parent then host:Destroy() end
        if rippleHosts[button] == host then rippleHosts[button] = nil end
    end)
end
function Kit.holdScroll(inst)
    local held = {}
    local node = inst.Parent
    while node do
        if node:IsA("ScrollingFrame") and node.ScrollingEnabled then
            node.ScrollingEnabled = false
            held[#held + 1] = node
        end
        node = node.Parent
    end
    return function()
        for _, frame in ipairs(held) do frame.ScrollingEnabled = true end
        held = {}
    end
end
function Kit.highlight(frame, strength)
    if not frame or frame:FindFirstChild("TopHighlight") then return end
    local inst = h("Frame", {
        Name = "TopHighlight", BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1 - (tonumber(strength) or 0.055),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = 2,
    }, frame)
    h("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.45, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, inst)
    return inst
end
function Kit.ripple(button)
    if not button or not button:IsA("GuiButton") then return end
    button.Activated:Connect(function(input)
        local at = input and input.Position
        pcall(splash, button, at and at.X, at and at.Y)
    end)
end
function Kit.card(Window, parent, o)
    o = o or {}
    local theme = Window:Theme()
    local role = o.Role or "Card"
    local line = o.Stroke and stroke(theme.Line, 0, 1) or nil
    local props = {
        Name = o.Name or "Card", BackgroundColor3 = o.Tone and WHITE or theme[role], BackgroundTransparency = o.Transparency or 0,
        BorderSizePixel = 0, Size = o.Size or UDim2.new(1, 0, 0, o.Height or 46), LayoutOrder = o.Order or 0,
        Visible = o.Visible ~= false, ZIndex = o.ZIndex or 1, ClipsDescendants = o.Clip or false,
        Children = { corner(o.Radius or R.Card), line },
    }
    if o.Auto then props.AutomaticSize = Enum.AutomaticSize.Y end
    if o.Position then props.Position = o.Position end
    if o.Anchor then props.AnchorPoint = o.Anchor end
    if o.Button then
        props.Text = ""
        props.AutoButtonColor = false
    end
    local frame = h(o.Button and "TextButton" or "Frame", props, parent)
    local card = { Frame = frame, Window = Window, Role = role, Line = line }
    if o.Tone then card.Tone = Kit.tone(frame, theme[o.Tone[1]], theme[o.Tone[2]], o.Tone[3]) end
    return frame, card
end
local STYLES = {
    Hero = { F.Hero, 34, "Text" },
    Display = { F.Hero, 26, "Text" },
    HeaderTitle = { F.Hero, 20, "Text" },
    HeaderSub = { F.Body, 14, "SubText" },
    DialogTitle = { F.Title, 18, "Text" },
    DialogSub = { F.Light, 13, "Mute" },
    Menu = { F.Title, 16, "Text" },
    Title = { F.Title, 16, "Text" },
    Head = { F.Title, 14, "Text" },
    Body = { F.Body, 14, "Text" },
    Small = { F.Body, 13, "Text" },
    Sub = { F.Light, 13, "SubText" },
    Cap = { F.Light, 12, "Mute" },
    Tag = { F.Title, 12, "SubText" },
}
Kit.Styles = STYLES
function Kit.text(Window, text, style, o)
    local st = STYLES[style or "Body"]
    local opts = { Font = st[1], TextSize = st[2], Color = Window:Theme()[st[3]] }
    if o then
        for k, v in pairs(o) do opts[k] = v end
    end
    return Window.TLabel(text, opts)
end
function Kit.plain(Window, text, style, o)
    local st = STYLES[style or "Body"]
    local opts = { Font = st[1], TextSize = st[2], Color = Window:Theme()[st[3]] }
    if o then
        for k, v in pairs(o) do opts[k] = v end
    end
    return Helpers.label(text, opts)
end
function Kit.cardText(Window, card, title, desc, o)
    o = o or {}
    local left, right, pad = o.Left or 16, o.Right or 16, o.PadY or 14
    if type(desc) ~= "string" or desc == "" then
        local only = Kit.text(Window, title, o.Style or "Head", {
            Name = "Title", Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -(left + right), 1, 0),
            Truncate = true, ZIndex = 3, Parent = card,
        })
        return only, only
    end
    local col = h("Frame", {
        Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(left, 0), ZIndex = 2,
        Size = UDim2.new(1, -(left + right), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
            h("UIPadding", { PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad) }),
        },
    }, card)
    local titleLabel = Kit.text(Window, title, o.Style or "Head", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Truncate = true, LayoutOrder = 1,
        ZIndex = 3, Parent = col,
    })
    local descLabel = Kit.text(Window, desc, "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 2, ZIndex = 3, Parent = col,
    })
    return col, titleLabel, descLabel
end
function Kit.chipBox(Window, parent, o)
    o = o or {}
    local theme = Window:Theme()
    return h("Frame", {
        Name = o.Name or "Chip", BackgroundColor3 = theme[o.Role or "Well"], BackgroundTransparency = o.Transparency or 0,
        BorderSizePixel = 0, AnchorPoint = o.Anchor, Position = o.Position, Size = o.Size or UDim2.fromOffset(80, 28),
        ZIndex = o.ZIndex or 3, Children = { corner(o.Radius or R.Chip) },
    }, parent)
end
function Kit.icon(parent, id, size, color, o)
    local props = {
        BackgroundTransparency = 1, Image = id, ImageColor3 = color or WHITE,
        Size = UDim2.fromOffset(size, size), BorderSizePixel = 0,
    }
    if o then
        for k, v in pairs(o) do props[k] = v end
    end
    return h("ImageLabel", props, parent)
end
function Kit.iconTile(Window, parent, id, size, o)
    o = o or {}
    local theme = Window:Theme()
    local natural = o.Natural == true
    local tile = h("Frame", {
        Name = "IconTile", BackgroundColor3 = o.Fill or theme[natural and "Line" or "Tile"], BorderSizePixel = 0,
        Size = UDim2.fromOffset(size, size), AnchorPoint = o.Anchor, Position = o.Position,
        Children = { corner(o.Radius or R.Tile) },
    }, parent)
    local look = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
    if natural then look.ScaleType = Enum.ScaleType.Fit end
    local ico = Kit.icon(tile, id, math.floor(size * (o.Ratio or (natural and 0.62 or 0.5))),
        natural and WHITE or (o.Color or theme.AccentLight), look)
    return tile, ico
end
function Kit.sectionTitle(Window, parent, text, order, top)
    top = top or 0
    local row = h("Frame", {
        Name = "SectionTitle", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30 + top), LayoutOrder = order or 0,
    }, parent)
    local label = Kit.text(Window, text, "Menu", {
        Position = UDim2.new(0, 4, 0, top), Size = UDim2.new(1, -8, 0, 30), Truncate = true, Parent = row,
    })
    return row, label
end
function Kit.badge(Window, parent, text, o)
    o = o or {}
    local theme = Window:Theme()
    local z = o.ZIndex or 3
    local frame = h("Frame", {
        Name = o.Name or "Badge", BackgroundColor3 = theme.Accent, BorderSizePixel = 0, Size = o.Size or UDim2.fromOffset(24, 18),
        AnchorPoint = o.Anchor, Position = o.Position, LayoutOrder = o.Order or 0, ZIndex = z, Children = { corner(0, 1) },
    }, parent)
    local label = Kit.plain(Window, text, "Tag", {
        Size = UDim2.new(1, 0, 1, 0), Color = theme.OnAccent, Align = Enum.TextXAlignment.Center, TextSize = 12,
        ZIndex = z + 1, Parent = frame,
    })
    return frame, label
end
function Kit.input(Window, parent, o)
    o = o or {}
    local theme = Window:Theme()
    local z = o.ZIndex or 3
    local rim = stroke(theme.Line, 0.5, 1)
    rim.Name = "Edge"
    local pill = h("Frame", {
        Name = o.Name or "InputPill", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = o.Anchor,
        Position = o.Position, Size = o.Size or UDim2.new(1, 0, 0, 34), LayoutOrder = o.Order or 0, ZIndex = z,
        Children = { corner(o.Radius or 12), rim },
    }, parent)
    local box = h("TextBox", {
        Name = o.BoxName or "Input", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium, TextColor3 = theme.Text,
        PlaceholderColor3 = theme.Mute, PlaceholderText = o.Placeholder or "Enter here...", TextSize = o.TextSize or 14,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = o.Text or "",
        ClearTextOnFocus = false, ZIndex = z + 1,
    }, pill)
    box.Focused:Connect(function()
        Motor.Tween(rim, { Color = Window:Theme().Accent }, 0.18, "Quad.Out")
    end)
    box.FocusLost:Connect(function()
        Motor.Tween(rim, { Color = Window:Theme().Line }, 0.22, "Quad.Out")
    end)
    return pill, box, rim
end
local SIZES = {
    Normal = { W = 50, H = 28, Knob = 20, Pad = 4, Stretch = 6 },
    Compact = { W = 40, H = 22, Knob = 16, Pad = 3, Stretch = 4 },
}
function Kit.switch(Window, parent, state, o)
    o = o or {}
    local theme = Window:Theme()
    local m = o.Compact and SIZES.Compact or SIZES.Normal
    local K = m.Knob
    local offX, onX = m.Pad, m.W - K - m.Pad
    local function rest(on) return UDim2.new(0, on and onX or offX, 0.5, 0) end
    local edge = stroke(state and theme.AccentLight or theme.Line, 0.65, 1)
    edge.Name = "Edge"
    local track = h("Frame", {
        Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(o.Inset or 16), 0.5, 0),
        Size = UDim2.fromOffset(m.W, m.H), BackgroundColor3 = state and theme.Accent or theme.Well, BorderSizePixel = 0,
        Children = { corner(0, 1), edge },
    }, parent)
    local knob = h("Frame", {
        Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = rest(state),
        Size = UDim2.fromOffset(K, K), BackgroundColor3 = state and WHITE or theme.Mute, BorderSizePixel = 0,
        Children = { corner(0, 1) },
    }, track)
    local api = { Track = track, Knob = knob, Edge = edge, State = state == true }
    function api.Press(down)
        api.Held = down == true
        if down then
            Motor.Tween(knob, {
                Size = UDim2.fromOffset(K + m.Stretch, K), Position = UDim2.new(0, api.State and onX - m.Stretch or offX, 0.5, 0),
            }, 0.08, "Quad.Out")
        else
            Motor.Tween(knob, { Size = UDim2.fromOffset(K, K), Position = rest(api.State) }, 0.12, "Quad.Out")
        end
    end
    function api.Set(on, animate)
        local th = Window:Theme()
        api.State = on == true
        api.Held = false
        local fill = api.State and th.Accent or th.Well
        local rim = api.State and th.AccentLight or th.Line
        local face = api.State and WHITE or th.Mute
        if animate == false then
            Motor.Set(knob, { Position = rest(api.State), Size = UDim2.fromOffset(K, K), BackgroundColor3 = face })
            Motor.Set(track, { BackgroundColor3 = fill })
            Motor.Set(edge, { Color = rim })
        else
            Motor.Tween(knob, { Position = rest(api.State), Size = UDim2.fromOffset(K, K) }, 0.26, "Back.Out")
            Motor.Tween(knob, { BackgroundColor3 = face }, 0.18, "Quad.Out")
            Motor.Tween(track, { BackgroundColor3 = fill }, 0.18, "Quad.Out")
            Motor.Tween(edge, { Color = rim }, 0.18, "Quad.Out")
        end
    end
    return api
end
function Kit.releaseOnLift(Window, api, input)
    local held = Window.HeldPresses
    if not held then
        held = {}
        Window.HeldPresses = held
        local function release(inputEnded)
            for pressed, startInput in pairs(held) do
                local mouseRelease = startInput and startInput.UserInputType == Enum.UserInputType.MouseButton1
                    and inputEnded.UserInputType == Enum.UserInputType.MouseButton1
                local touchRelease = startInput and startInput.UserInputType == Enum.UserInputType.Touch
                    and inputEnded.UserInputType == Enum.UserInputType.Touch
                    and inputEnded.TouchId == startInput.TouchId
                if inputEnded == startInput or mouseRelease or touchRelease then
                    held[pressed] = nil
                    if pressed.Held then pressed.Press(false) end
                end
            end
        end
        Window:Bind(UIS.InputEnded, release)
        Window:Bind(UIS.TouchEnded, release)
    end
    held[api] = input or true
end
function Kit.toggleRow(Window, parent, o)
    local desc = type(o.Description) == "string" and o.Description ~= "" and o.Description or nil
    local icon = type(o.Icon) == "string" and o.Icon ~= "" and o.Icon or nil
    local height = o.Height or (icon and 58 or 48)
    local frame, card = Kit.card(Window, parent, {
        Button = true, Name = o.Name or "Toggle", Height = height, Auto = desc ~= nil,
        Order = o.Order, Role = o.Role, Radius = o.Radius, Visible = o.Visible, Size = o.Size, Position = o.Position,
    })
    local left = 16
    if icon then
        Kit.iconTile(Window, frame, icon, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        left = 62
    end
    local _, titleLabel, descLabel = Kit.cardText(Window, frame, o.Title, desc, { Left = left, Right = o.TextRight or 84, Style = o.Style })
    local sw = Kit.switch(Window, frame, o.State == true, { Inset = o.Inset, Compact = height < 40 })
    local function paintTitle(on, animate)
        local goal = { TextColor3 = on and Window:Theme().Text or Window:Theme().SubText }
        if animate == false then Motor.Set(titleLabel, goal) else Motor.Tween(titleLabel, goal, 0.18, "Quad.Out") end
    end
    paintTitle(sw.State, false)
    local setSwitch = sw.Set
    function sw.Set(on, animate)
        setSwitch(on, animate)
        paintTitle(sw.State, animate)
    end
    Kit.ripple(frame)
    frame.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        sw.Press(true)
        Kit.releaseOnLift(Window, sw, input)
    end)
    frame.MouseLeave:Connect(function() if sw.Held then sw.Press(false) end end)
    local row = { Frame = frame, Card = card, Switch = sw, Title = titleLabel, Desc = descLabel }
    function row.SetEnabled(enabled, animate)
        local a = enabled and 0 or 0.5
        local function go(inst, goal)
            if animate == false then Motor.Set(inst, goal) else Motor.Tween(inst, goal, 0.2, "Quad.Out") end
        end
        go(titleLabel, { TextTransparency = a })
        if descLabel then go(descLabel, { TextTransparency = a }) end
        go(sw.Track, { BackgroundTransparency = a })
        go(sw.Knob, { BackgroundTransparency = a })
        go(sw.Edge, { Transparency = a })
    end
    return row
end
function Kit.slider(Window, parent, o)
    local theme = Window:Theme()
    local frame, card = Kit.card(Window, parent, { Name = o.Name or "Slider", Height = 80, Order = o.Order })
    local title = Kit.text(Window, o.Title, "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -108, 0, 24), Truncate = true, ZIndex = 3, Parent = frame,
    })
    local valueBox = h("Frame", {
        Name = "ValueBox", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(60, 28), ZIndex = 3,
        Children = { corner(9), stroke(theme.Line, 0.5, 1) },
    }, frame)
    local value = h("TextBox", {
        Name = "Value", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0),
        Font = Enum.Font.GothamBold, Text = o.Text or "", TextSize = 14, TextColor3 = theme.AccentLight,
        TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
        ClearTextOnFocus = false, TextEditable = o.Editable ~= false, ZIndex = 4,
    }, valueBox)
    local rim = stroke(theme.Line, 0.5, 1)
    rim.Name = "Edge"
    local track = h("Frame", {
        Name = "Track", BackgroundColor3 = theme.Well, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 51),
        Size = UDim2.new(1, -32, 0, 14), ZIndex = 2, Children = { corner(0, 1), rim },
    }, frame)
    local ratio = math.clamp(o.Ratio or 0, 0, 1)
    local fill = h("Frame", {
        Name = "Fill", BorderSizePixel = 0, Size = UDim2.new(ratio, 0, 1, 0), ZIndex = 3, Children = { corner(0, 1) },
    }, track)
    Kit.tone(fill, theme.AccentDark, theme.Accent, 0)
    local thumb = h("Frame", {
        Name = "Thumb", BackgroundColor3 = theme.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(ratio, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 5, Children = { corner(0, 1) },
    }, track)
    local face = h("Frame", {
        Name = "Face", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), ZIndex = 6, Children = { corner(0, 1) },
    }, thumb)
    h("Frame", {
        Name = "Dot", BackgroundColor3 = theme.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), ZIndex = 7, Children = { corner(0, 1) },
    }, face)
    local hit = h("TextButton", {
        Name = "HitArea", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 42), ZIndex = 6,
    }, frame)
    local api = { Frame = frame, Card = card, Title = title, ValueBox = valueBox, Value = value, Track = track, Fill = fill, Thumb = thumb, Hit = hit }
    local lastValuePulse, valueTiltDirection = 0, 1
    function api.SetValueText(text, animate)
        text = tostring(text or "")
        if value.Text == text then return end
        value.Text = text
        if animate then
            local now = os.clock()
            if now - lastValuePulse >= 0.075 then
                lastValuePulse = now
                Motor.CancelAll(value)
                value.TextSize = 17
                value.Rotation = valueTiltDirection * 12
                valueTiltDirection = -valueTiltDirection
                Motor.Tween(value, { TextSize = 14, Rotation = 0 }, 0.14, "Quad.Out")
            end
        end
    end
    function api.Show(r, animate)
        r = math.clamp(r, 0, 1)
        if animate then
            Motor.Tween(fill, { Size = UDim2.new(r, 0, 1, 0) }, 0.18, "Quint.Out")
            Motor.Tween(thumb, { Position = UDim2.new(r, 0, 0.5, 0) }, 0.18, "Quint.Out")
        else
            Motor.Set(fill, { Size = UDim2.new(r, 0, 1, 0) })
            Motor.Set(thumb, { Position = UDim2.new(r, 0, 0.5, 0) })
        end
    end
    function api.Press(down)
        Motor.Tween(thumb, { Size = down and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22) }, down and 0.14 or 0.18, down and "Back.Out" or "Quad.Out")
    end
    function api.RatioAt(x)
        return math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
    end
    local onInput = o.OnInput or function() end
    local activeInput, releaseScroll
    local function finish(input)
        if not activeInput then return end
        local isMouseRelease = activeInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1
        local isTouchRelease = activeInput.UserInputType == Enum.UserInputType.Touch
            and input.UserInputType == Enum.UserInputType.Touch
        if input ~= activeInput and not isMouseRelease and not isTouchRelease then return end
        activeInput = nil
        if Window.ActiveSlider == api then Window.ActiveSlider = nil end
        if releaseScroll then releaseScroll() end
        releaseScroll = nil
        api.Press(false)
        local finalX = input.Position.X
        if isMouseRelease then
            local ok, mouse = pcall(function() return UIS:GetMouseLocation() end)
            if ok and mouse then finalX = mouse.X end
        end
        onInput(api.RatioAt(finalX), true)
    end
    local function begin(input)
        if activeInput ~= nil or (Window.ActiveSlider and Window.ActiveSlider ~= api) then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        activeInput = input
        Window.ActiveSlider = api
        releaseScroll = Kit.holdScroll(hit)
        api.Press(true)
        onInput(api.RatioAt(input.Position.X), false)
    end
    hit.InputBegan:Connect(begin)
    function api.Drag(input)
        if input == activeInput or (activeInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            onInput(api.RatioAt(input.Position.X), false)
        end
    end
    api.Finish = finish
    if not Window.SliderBound then
        Window.SliderBound = true
        Window:Bind(UIS.InputChanged, function(input)
            if Window.ActiveSlider then Window.ActiveSlider.Drag(input) end
        end)
        Window:Bind(UIS.InputEnded, function(input)
            if Window.ActiveSlider then Window.ActiveSlider.Finish(input) end
        end)
    end
    return api
end
local ACTION = {
    Soft = { Fill = "Tile", Edge = "Line", Text = "AccentLight" },
    Strong = { Fill = "AccentDeep", Edge = "Accent", Text = "Text" },
}
function Kit.actionButton(Window, parent, text, o)
    o = o or {}
    local v = ACTION[o.Variant or "Soft"]
    local theme = Window:Theme()
    local edge = stroke(theme[v.Edge], 0.6, 1)
    edge.Name = "Edge"
    local pad = o.PadX or 16
    local btn = h("TextButton", {
        Name = o.Name or "Action", BackgroundColor3 = theme[v.Fill], BorderSizePixel = 0, AutoButtonColor = false, Text = text,
        Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14, TextColor3 = theme[v.Text], LayoutOrder = o.Order or 0,
        Size = UDim2.fromOffset(o.Width or 0, o.Height or 30), AutomaticSize = o.Width and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
        ZIndex = o.ZIndex or 5, Children = { corner(o.Radius or 10), edge, h("UIPadding", { PaddingLeft = UDim.new(0, pad), PaddingRight = UDim.new(0, pad) }) },
    }, parent)
    if Window.TRegister then Window.TRegister(btn, text) end
    return btn, edge
end
return Kit

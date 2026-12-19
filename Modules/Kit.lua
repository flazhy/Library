return function(Dependencies)
    local motor = Dependencies.Motor
    local Theme1 = Dependencies.Theme
    local Helpers = Dependencies.Helpers
    local uis = game:GetService("UserInputService")
    local h, Corner, Stroke = Helpers.h, Helpers.corner, Helpers.stroke
    local r1, f = Theme1.Radius, Theme1.Fonts
    local white = Color3.new(1, 1, 1)
    local kit = {}
    kit.Icons = {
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
    kit.Brands = {
        discord = { Icon = "rbxassetid://129297846250682" },
        tiktok = { Icon = "http://www.roblox.com/asset/?id=14620084334" },
    }
    function kit.brand(name)
        if type(name) ~= "string" then return nil end
        return kit.Brands[string.lower(name)]
    end
    kit.Logo = "rbxassetid://87383580130479"
    kit.Motion = { Fast = 0.12, Base = 0.2, Slow = 0.32, Ease = "Quint.Out", Pop = "Back.Out", Soft = "Sine.Out" }
    function kit.tone(inst, from, to, Rotation1)
        inst.BackgroundColor3 = white
        return h("UIGradient", { Name = "Tone", color = ColorSequence.new(from, to), Rotation = Rotation1 or 90 }, inst)
    end
    local RIPPLE_IMAGE = "rbxassetid://266543268"
    local RIPPLE_COLOR = Color3.fromRGB(240, 230, 255)
    local RIPPLE_TIME = 0.38
    local RippleHosts = setmetatable({}, { __mode = "k" })
    local RippleZ = setmetatable({}, { __mode = "k" })
    local function ChainScale(inst)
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
    local function topz(inst)
        local Cached = RippleZ[inst]
        if Cached then return Cached end
        local z = 1
        for _,d in ipairs(inst:GetDescendants()) do
            if d:IsA("GuiObject") and d.ZIndex > z then z = d.ZIndex end
        end
        RippleZ[inst] = z
        return z
    end
    local function Splash(Button1, x, y)
        if motor.Lite or not Button1.Parent then return end
        local old = RippleHosts[Button1]
        if old and old.Parent then old:Destroy() end
        RippleHosts[Button1] = nil
        local gui = Button1:FindFirstAncestorWhichIsA("ScreenGui")
        if not gui then return end
    
        local Target, node = Button1, Button1
        while node.Parent and not node.Parent:IsA("ScreenGui") do
            node = node.Parent
            Target = node
        end
        local at, area = Button1.AbsolutePosition, Button1.AbsoluteSize
        local from = Target.AbsolutePosition
        local scale = ChainScale(Target)
        local ratio = ChainScale(Button1) / scale
        local width, Height = area.X / scale, area.Y / scale
        if width < 2 or Height1 < 2 then return end
        local OriginX, OriginY = width / 2, Height1 / 2
        if x and y then
            local relx, rely = (x - at.X) / scale, (y - at.Y) / scale
            if relx >= 0 and rely >= 0 and relx <= width and rely <= Height1 then
                OriginX, OriginY = relx, rely
            end
        end
        local host = h("Frame", {
            Name = "ClickRipple", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
            Active = false, ZIndex = topz(Target) + 1,
            Position = UDim2.fromOffset((at.X - from.X) / scale, (at.Y - from.Y) / scale),
            size = UDim2.fromOffset(width, Height1),
        }, Target)
        RippleHosts[Button1] = host
        local edge = Button1:FindFirstChildOfClass("UICorner")
        if edge then
            local Radius1 = edge.CornerRadius
            h("UICorner", { CornerRadius = UDim.new(Radius1.Scale, Radius1.Offset * ratio) }, host)
        end
        local ReachX = math.max(OriginX, width - OriginX)
        local ReachY = math.max(OriginY, Height1 - OriginY)
        local reach = math.sqrt(ReachX * ReachX + ReachY * ReachY)
        local Diameter = math.max(reach * 2, Height1 * 1.4)
        local Circle = h("ImageLabel", {
            Name = "Circle", BackgroundTransparency = 1, Image = RIPPLE_IMAGE, ImageColor3 = RIPPLE_COLOR,
            ImageTransparency = 0.68, AnchorPoint = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(6, 6),
            Position = UDim2.fromOffset(OriginX, OriginY), ZIndex = topz(Target) + 2, Active = false,
        }, host)
        motor.Tween(Circle, { Size = UDim2.fromOffset(Diameter, Diameter), ImageTransparency = 1 }, RIPPLE_TIME, "Cubic.Out", function()
            if host.Parent then host:Destroy() end
            if RippleHosts[Button1] == host then RippleHosts[Button1] = nil end
        end)
    end
    function kit.holdScroll(inst)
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
            for _,f in ipairs(held) do f.ScrollingEnabled = true end
            held = {}
        end
    end
    function kit.highlight(frame, Strength)
        if not frame or frame:FindFirstChild("TopHighlight") then return end
        local inst = h("Frame", {
            Name = "TopHighlight", BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 1 - (tonumber(Strength) or 0.055),
            BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 1), ZIndex = 2,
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
    function kit.ripple(Button1)
        if not Button1 or not Button1:IsA("GuiButton") then return end
        Button1.Activated:Connect(function(input)
            local at = input and input.Position
            pcall(Splash, Button1, at and at.X, at and at.Y)
        end)
    end
    function kit.card(Window, Parent1, o)
        o = o or {}
        local theme = Window:Theme()
        local role = o.Role or "Card"
        local line = o.Stroke and Stroke1(theme.Line, 0, 1) or nil
        local props = {
            Name = o.Name or "Card", BackgroundColor3 = o.Tone and white or theme[role], BackgroundTransparency = o.Transparency or 0,
            BorderSizePixel = 0, size = o.Size or UDim2.new(1, 0, 0, o.Height or 46), LayoutOrder = o.Order or 0,
            Visible = o.Visible ~= false, ZIndex = o.ZIndex or 1, ClipsDescendants = o.Clip or false,
            Children = { Corner(o.Radius or r1.Card), line },
        }
        if o.Auto then props.AutomaticSize = Enum.AutomaticSize.Y end
        if o.Position then props.Position = o.Position end
        if o.Anchor then props.AnchorPoint = o.Anchor end
        if o.Button then
            props.Text = ""
            props.AutoButtonColor = false
        end
        local frame = h(o.Button and "TextButton" or "Frame", props, Parent1)
        local card = { Frame = frame, Window = Window, role = role, line = line }
        if o.Tone then card.Tone = kit.tone(frame, theme[o.Tone[1]], theme[o.Tone[2]], o.Tone[3]) end
        return frame, card
    end
    local STYLES = {
        Hero = { f.Hero, 34, "Text" },
        Display = { f.Hero, 26, "Text" },
        HeaderTitle = { f.Hero, 20, "Text" },
        HeaderSub = { f.Body, 14, "SubText" },
        DialogTitle = { f.Title, 18, "Text" },
        DialogSub = { f.Light, 13, "Mute" },
        Menu = { f.Title, 16, "Text" },
        Title = { f.Title, 16, "Text" },
        Head = { f.Title, 14, "Text" },
        Body = { f.Body, 14, "Text" },
        Small = { f.Body, 13, "Text" },
        Sub = { f.Light, 13, "SubText" },
        Cap = { f.Light, 12, "Mute" },
        Tag = { f.Title, 12, "SubText" },
    }
    kit.Styles = STYLES
    function kit.text(Window, text, style, o)
        local st = STYLES[style or "Body"] or STYLES.Body
        local opts = { Font = st[1], TextSize = st[2], color = Window:Theme()[st[3]] }
        if o then
            for k,v in pairs(o) do opts[k] = v end
        end
        return Window.TLabel(text, opts)
    end
    function kit.plain(Window, text, style, o)
        local st = STYLES[style or "Body"] or STYLES.Body
        local opts = { Font = st[1], TextSize = st[2], color = Window:Theme()[st[3]] }
        if o then
            for k,v in pairs(o) do opts[k] = v end
        end
        return Helpers.label(text, opts)
    end
    function kit.cardText(Window, card, title, desc, o)
        o = o or {}
        local left, right, pad = o.Left or 16, o.Right or 16, o.PadY or 14
        if type(desc) ~= "string" or desc == "" then
            local only = kit.text(Window, title, o.Style or "Head", {
                Name = "Title", Position = UDim2.fromOffset(left, 0), size = UDim2.new(1, -(left + right), 1, 0),
                Truncate = true, ZIndex = 3, Parent = card,
            })
            return only, only
        end
        local col = h("Frame", {
            Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(left, 0), ZIndex = 2,
            size = UDim2.new(1, -(left + right), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            Children = {
                h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
                h("UIPadding", { PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad) }),
            },
        }, card)
        local TitleLabel = kit.text(Window, title, o.Style or "Head", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Truncate = true, LayoutOrder = 1,
            ZIndex = 3, Parent = col,
        })
        local DescLabel = kit.text(Window, desc, "Sub", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
            VAlign = Enum.TextYAlignment.Top, LayoutOrder = 2, ZIndex = 3, Parent = col,
        })
        return col, TitleLabel, DescLabel
    end
    function kit.chipBox(Window, Parent1, o)
        o = o or {}
        local theme = Window:Theme()
        return h("Frame", {
            Name = o.Name or "Chip", BackgroundColor3 = theme[o.Role or "Well"], BackgroundTransparency = o.Transparency or 0,
            BorderSizePixel = 0, AnchorPoint = o.Anchor, Position = o.Position, size = o.Size or UDim2.fromOffset(80, 28),
            ZIndex = o.ZIndex or 3, Children = { Corner(o.Radius or r1.Chip) },
        }, Parent1)
    end
    function kit.icon(Parent1, id, size, color, o)
        local props = {
            BackgroundTransparency = 1, Image = id, ImageColor3 = color or white,
            size = UDim2.fromOffset(size, size), BorderSizePixel = 0,
        }
        if o then
            for k,v in pairs(o) do props[k] = v end
        end
        return h("ImageLabel", props, Parent1)
    end
    function kit.iconTile(Window, Parent1, id, size, o)
        o = o or {}
        local theme = Window:Theme()
        local Natural1 = o.Natural == true
        local tile = h("Frame", {
            Name = "IconTile", BackgroundColor3 = o.Fill or theme[Natural1 and "Line" or "Tile"], BorderSizePixel = 0,
            size = UDim2.fromOffset(size, size), AnchorPoint = o.Anchor, Position = o.Position,
            Children = { Corner(o.Radius or r1.Tile) },
        }, Parent1)
        local look = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
        if Natural1 then look.ScaleType = Enum.ScaleType.Fit end
        local ico = kit.icon(tile, id, math.floor(size * (o.Ratio or (Natural1 and 0.62 or 0.5))),
            Natural1 and white or (o.Color or theme.AccentLight), look)
        return tile, ico
    end
    function kit.sectionTitle(Window, Parent1, text, order, top)
        top = top or 0
        local row = h("Frame", {
            Name = "SectionTitle", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 30 + top), LayoutOrder = order or 0,
        }, Parent1)
        local label = kit.text(Window, text, "Menu", {
            Position = UDim2.new(0, 4, 0, top), size = UDim2.new(1, -8, 0, 30), Truncate = true, Parent = row,
        })
        return row, label
    end
    function kit.badge(Window, Parent1, text, o)
        o = o or {}
        local theme = Window:Theme()
        local z = o.ZIndex or 3
        local frame = h("Frame", {
            Name = o.Name or "Badge", BackgroundColor3 = theme.Accent, BorderSizePixel = 0, size = o.Size or UDim2.fromOffset(24, 18),
            AnchorPoint = o.Anchor, Position = o.Position, LayoutOrder = o.Order or 0, ZIndex = z, Children = { Corner(0, 1) },
        }, Parent1)
        local label = kit.plain(Window, text, "Tag", {
            Size = UDim2.new(1, 0, 1, 0), color = theme.OnAccent, Align = Enum.TextXAlignment.Center, TextSize = 12,
            ZIndex = z + 1, Parent = frame,
        })
        return frame, label
    end
    function kit.input(Window, Parent1, o)
        o = o or {}
        local theme = Window:Theme()
        local z = o.ZIndex or 3
        local rim = Stroke1(theme.Line, 0, 1)
        rim.Name = "Edge"
        local pill = h("Frame", {
            Name = o.Name or "InputPill", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = o.Anchor,
            Position = o.Position, size = o.Size or UDim2.new(1, 0, 0, 34), LayoutOrder = o.Order or 0, ZIndex = z,
            Children = { Corner(o.Radius or 12), rim },
        }, Parent1)
        local box = h("TextBox", {
            Name = o.BoxName or "Input", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 0),
            size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium, TextColor3 = theme.Text,
            PlaceholderColor3 = theme.Mute, PlaceholderText = o.Placeholder or "Enter here...", TextSize = o.TextSize or 14,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, text = o.Text or "",
            ClearTextOnFocus = false, ZIndex = z + 1,
        }, pill)
        box.Focused:Connect(function()
            motor.Tween(rim, { Color = Window:Theme().Accent }, 0.18, "Quad.Out")
        end)
        box.FocusLost:Connect(function()
            motor.Tween(rim, { Color = Window:Theme().Line }, 0.22, "Quad.Out")
        end)
        return pill, box, rim
    end
    local sizes = {
        Normal = { W = 50, h = 28, knob = 20, pad = 4, Stretch = 6 },
        Compact = { W = 40, h = 22, knob = 16, pad = 3, Stretch = 4 },
    }
    function kit.switch(Window, Parent1, state, o)
        o = o or {}
        local theme = Window:Theme()
        local m = o.Compact and sizes.Compact or sizes.Normal
        local k1 = m.Knob
        local offx, onx = m.Pad, m.W - k1 - m.Pad
        local function rest(on) return UDim2.new(0, on and onx or offx, 0.5, 0) end
        local edge = Stroke1(state and theme.AccentLight or theme.Line, 0, 1)
        edge.Name = "Edge"
        local track = h("Frame", {
            Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(o.Inset or 16), 0.5, 0),
            size = UDim2.fromOffset(m.W, m.H), BackgroundColor3 = state and theme.Accent or theme.Well, BorderSizePixel = 0,
            Children = { Corner(0, 1), edge },
        }, Parent1)
        local knob = h("Frame", {
            Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = rest(state),
            size = UDim2.fromOffset(k1, k1), BackgroundColor3 = state and white or theme.Mute, BorderSizePixel = 0,
            Children = { Corner(0, 1) },
        }, track)
        local api = { Track = track, knob = knob, edge = edge, state = state == true }
        function api.Press(down)
            api.Held = down == true
            if down then
                motor.Tween(knob, {
                    Size = UDim2.fromOffset(k1 + m.Stretch, k1), Position = UDim2.new(0, api.State and onx - m.Stretch or offx, 0.5, 0),
                }, 0.08, "Quad.Out")
            else
                motor.Tween(knob, { Size = UDim2.fromOffset(k1, k1), Position = rest(api.State) }, 0.12, "Quad.Out")
            end
        end
        function api.Set(on, Animate)
            local th = Window:Theme()
            api.State = on == true
            api.Held = false
            local fill = api.State and th.Accent or th.Well
            local rim = api.State and th.AccentLight or th.Line
            local face = api.State and white or th.Mute
            if Animate == false then
                motor.Set(knob, { Position = rest(api.State), size = UDim2.fromOffset(k1, k1), BackgroundColor3 = face })
                motor.Set(track, { BackgroundColor3 = fill })
                motor.Set(edge, { Color = rim })
            else
                motor.Tween(knob, { Position = rest(api.State), size = UDim2.fromOffset(k1, k1) }, 0.26, "Back.Out")
                motor.Tween(knob, { BackgroundColor3 = face }, 0.18, "Quad.Out")
                motor.Tween(track, { BackgroundColor3 = fill }, 0.18, "Quad.Out")
                motor.Tween(edge, { Color = rim }, 0.18, "Quad.Out")
            end
        end
        return api
    end
    function kit.releaseOnLift(Window, api, input)
        local held = Window.HeldPresses
        if not held then
            held = {}
            Window.HeldPresses = held
            local function Release(InputEnded)
                for p,s in pairs(held) do
                    local MouseRelease = s and s.UserInputType == Enum.UserInputType.MouseButton1 and InputEnded.UserInputType == Enum.UserInputType.MouseButton1
                    local TouchRelease = s and s.UserInputType == Enum.UserInputType.Touch and InputEnded.UserInputType == Enum.UserInputType.Touch and InputEnded.TouchId == s.TouchId
                    if InputEnded == s or MouseRelease or TouchRelease then
                        held[p] = nil
                        if p.Held then p.Press(false) end
                    end
                end
            end
            Window:Bind(uis.InputEnded, Release)
            Window:Bind(uis.TouchEnded, Release)
        end
        held[api] = input or true
    end
    function kit.toggleRow(Window, Parent1, o)
        local desc = type(o.Description) == "string" and o.Description ~= "" and o.Description or nil
        local icon = type(o.Icon) == "string" and o.Icon ~= "" and o.Icon or nil
        local Height1 = o.Height or (icon and 58 or 48)
        local frame, card = kit.card(Window, Parent1, {
            Button = true, name = o.Name or "Toggle", Height = Height1, Auto = desc ~= nil,
            order = o.Order, role = o.Role, Radius = o.Radius, Visible = o.Visible, size = o.Size, Position = o.Position,
        })
        local left = 16
        if icon then
            kit.iconTile(Window, frame, icon, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
            left = 62
        end
        local _, TitleLabel, DescLabel1 = kit.cardText(Window, frame, o.Title, desc, { Left = left, right = o.TextRight or 84, style = o.Style })
        local sw = kit.switch(Window, frame, o.State == true, { Inset = o.Inset, Compact = Height1 < 40 })
        local function PaintTitle(on, Animate)
            local goal = { TextColor3 = on and Window:Theme().Text or Window:Theme().SubText }
            if Animate == false then motor.Set(TitleLabel, goal) else motor.Tween(TitleLabel, goal, 0.18, "Quad.Out") end
        end
        PaintTitle(sw.State, false)
        local function PaintHover(Hovered)
            local CurrentTheme = Window:Theme()
            local BaseColor = CurrentTheme[card.Role] or CurrentTheme.Card
            local HoverColor = Theme1.mix(BaseColor, CurrentTheme.Accent, 0.07)
            motor.Tween(frame, { BackgroundColor3 = Hovered and HoverColor or BaseColor }, 0.14, "Quad.Out")
        end
        frame.MouseEnter:Connect(function() PaintHover(true) end)
        frame.MouseLeave:Connect(function() PaintHover(false) end)
        local SetSwitch = sw.Set
        function sw.Set(on, Animate)
            SetSwitch(on, Animate)
            PaintTitle(sw.State, Animate)
        end
        kit.ripple(frame)
        frame.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
            sw.Press(true)
            kit.releaseOnLift(Window, sw, input)
        end)
        frame.MouseLeave:Connect(function() sw.Press(false) end)
        local row = { Frame = frame, card = card, Switch = sw, title = TitleLabel, desc = DescLabel }
        function row.SetEnabled(Enabled, Animate)
            local a = Enabled and 0 or 0.5
            local function go(inst, goal)
                if Animate == false then motor.Set(inst, goal) else motor.Tween(inst, goal, 0.2, "Quad.Out") end
            end
            go(TitleLabel, { TextTransparency = a })
            if DescLabel then go(DescLabel, { TextTransparency = a }) end
            go(sw.Track, { BackgroundTransparency = a })
            go(sw.Knob, { BackgroundTransparency = a })
            go(sw.Edge, { Transparency = a })
        end
        return row
    end
    function kit.slider(Window, Parent1, o)
        local theme = Window:Theme()
        local frame, card = kit.card(Window, Parent1, { Name = o.Name or "Slider", Height = 80, order = o.Order })
        local title = kit.text(Window, o.Title, "Head", {
            Name = "Title", Position = UDim2.fromOffset(16, 12), size = UDim2.new(1, -108, 0, 24), Truncate = true, ZIndex = 3, Parent = frame,
        })
        local ValueBox1 = h("Frame", {
            Name = "ValueBox", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -16, 0, 10), size = UDim2.fromOffset(60, 28), ZIndex = 3,
            Children = { Corner(9), Stroke1(theme.Line, 0, 1) },
        }, frame)
        local value = h("TextBox", {
            Name = "Value", BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0),
            Font = Enum.Font.GothamBold, text = o.Text or "", TextSize = 14, TextColor3 = theme.AccentLight,
            TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
            ClearTextOnFocus = false, TextEditable = o.Editable ~= false, ZIndex = 4,
        }, ValueBox1)
        local rim = Stroke1(theme.Line, 0, 1)
        rim.Name = "Edge"
        local track = h("Frame", {
            Name = "Track", BackgroundColor3 = theme.Well, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 51),
            size = UDim2.new(1, -32, 0, 14), ZIndex = 2, Children = { Corner(0, 1), rim },
        }, frame)
        local ratio = math.clamp(o.Ratio or 0, 0, 1)
        local fill = h("Frame", {
            Name = "Fill", BorderSizePixel = 0, size = UDim2.new(ratio, 0, 1, 0), ZIndex = 3, Children = { Corner(0, 1) },
        }, track)
        kit.tone(fill, theme.AccentDark, theme.Accent, 0)
        local thumb = h("Frame", {
            Name = "Thumb", BackgroundColor3 = theme.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(ratio, 0, 0.5, 0), size = UDim2.fromOffset(22, 22), ZIndex = 5, Children = { Corner(0, 1) },
        }, track)
        local face = h("Frame", {
            Name = "Face", BackgroundColor3 = white, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), size = UDim2.new(1, -6, 1, -6), ZIndex = 6, Children = { Corner(0, 1) },
        }, thumb)
        h("Frame", {
            Name = "Dot", BackgroundColor3 = theme.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(7, 7), ZIndex = 7, Children = { Corner(0, 1) },
        }, face)
        local hit = h("TextButton", {
            Name = "HitArea", BackgroundTransparency = 1, text = "", AutoButtonColor = false,
            Position = UDim2.fromOffset(0, 38), size = UDim2.new(1, 0, 0, 42), ZIndex = 6,
        }, frame)
        local api = { Frame = frame, card = card, title = title, ValueBox = ValueBox1, value = value, track = track, fill = fill, thumb = thumb, hit = hit }
        local LastValuePulse, ValueTiltDirection = 0, 1
        function api.SetValueText(text, Animate)
            text = tostring(text or "")
            if value.Text == text then return end
            value.Text = text
            if Animate then
                local now = os.clock()
                if now - LastValuePulse >= 0.075 then
                    LastValuePulse = now
                    motor.CancelAll(value)
                    value.TextSize = 17
                    value.Rotation = ValueTiltDirection * 12
                    ValueTiltDirection = -ValueTiltDirection
                    motor.Tween(value, { TextSize = 14, Rotation = 0 }, 0.14, "Quad.Out")
                end
            end
        end
        function api.Show(r, Animate)
            r = math.clamp(r, 0, 1)
            if Animate then
                motor.Tween(fill, { Size = UDim2.new(r, 0, 1, 0) }, 0.18, "Quint.Out")
                motor.Tween(thumb, { Position = UDim2.new(r, 0, 0.5, 0) }, 0.18, "Quint.Out")
            else
                motor.Set(fill, { Size = UDim2.new(r, 0, 1, 0) })
                motor.Set(thumb, { Position = UDim2.new(r, 0, 0.5, 0) })
            end
        end
        function api.Press(down)
            motor.Tween(thumb, { Size = down and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22) }, down and 0.14 or 0.18, down and "Back.Out" or "Quad.Out")
        end
        function api.RatioAt(x)
            return math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        end
        local OnInput1 = o.OnInput or function() end
        local ActiveInput, ReleaseScroll
        local function Finish(input)
            if not ActiveInput then return end
            local IsMouseRelease = ActiveInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1
            local IsTouchRelease = ActiveInput.UserInputType == Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.Touch
            if input ~= ActiveInput and not IsMouseRelease and not IsTouchRelease then return end
            ActiveInput = nil
            if Window.ActiveSlider == api then Window.ActiveSlider = nil end
            if ReleaseScroll then ReleaseScroll() end
            ReleaseScroll = nil
            api.Press(false)
            local FinalX = input.Position.X
            if IsMouseRelease then
                local NoException, mouse = pcall(function() return uis:GetMouseLocation() end)
                if NoException and mouse then FinalX = mouse.X end
            end
            OnInput1(api.RatioAt(FinalX), true)
        end
        local function begin(input)
            if ActiveInput ~= nil or (Window.ActiveSlider and Window.ActiveSlider ~= api) then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
            ActiveInput = input
            Window.ActiveSlider = api
            ReleaseScroll = kit.holdScroll(hit)
            api.Press(true)
            OnInput1(api.RatioAt(input.Position.X), false)
        end
        hit.InputBegan:Connect(begin)
        Window:Bind(uis.InputChanged, function(input)
            if not ActiveInput then return end
            if input == ActiveInput or (ActiveInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
                OnInput1(api.RatioAt(input.Position.X), false)
            end
        end)
        Window:Bind(uis.InputEnded, function(input)
            if not ActiveInput then return end
            if input == ActiveInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                Finish(input)
            end
        end)
        return api
    end
    local ACTION = {
        Soft = { Fill = "Tile", edge = "Line", text = "AccentLight" },
        Strong = { Fill = "AccentDeep", edge = "Accent", text = "Text" },
    }
    function kit.actionButton(Window, Parent1, text, o)
        o = o or {}
        local v = ACTION[o.Variant or "Soft"]
        local theme = Window:Theme()
        local edge = Stroke1(theme[v.Edge], 0, 1)
        edge.Name = "Edge"
        local pad = o.PadX or 16
        local btn = h("TextButton", {
            Name = o.Name or "Action", BackgroundColor3 = theme[v.Fill], BorderSizePixel = 0, AutoButtonColor = false, text = text,
            Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14, TextColor3 = theme[v.Text], LayoutOrder = o.Order or 0,
            size = UDim2.fromOffset(o.Width or 0, o.Height or 30), AutomaticSize = o.Width and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
            ZIndex = o.ZIndex or 5, Children = { Corner(o.Radius or 10), edge, h("UIPadding", { PaddingLeft = UDim.new(0, pad), PaddingRight = UDim.new(0, pad) }) },
        }, Parent1)
        if Window.TRegister then Window.TRegister(btn, text) end
        return btn, edge
    end
    return kit
end

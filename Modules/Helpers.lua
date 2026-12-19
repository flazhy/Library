return function(Dependencies)
    local theme = Dependencies.Theme
    local Helpers = {}
    local TextService = game:GetService("TextService")
    local PURPLE = theme.Themes.Purple
    local function c(r, g, b) return Color3.fromRGB(r, g, b) end
    Helpers.C = c
    Helpers.KeepFont = setmetatable({}, { __mode = "k" })
    function Helpers.Hex(str, Fallback)
        Fallback = Fallback or PURPLE.AccentLight
        if typeof(str) == "Color3" then return str end
        if type(str) ~= "string" then return Fallback end
        str = str:gsub("#", ""):gsub("%s+", "")
        if #str == 6 then
            local r = tonumber(str:sub(1, 2), 16)
            local g = tonumber(str:sub(3, 4), 16)
            local b = tonumber(str:sub(5, 6), 16)
            if r and g and b then return c(r, g, b) end
        end
        return Fallback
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
    function Helpers.h(class, props, Parent1)
        local inst = Instance.new(class)
        props = props or {}
        if GUI_BASES[class] and props.BorderSizePixel == nil then inst.BorderSizePixel = 0 end
        for k,v in pairs(props) do
            if k ~= "Children" and k ~= "Parent" then
                pcall(function() inst[k] = v end)
            end
        end
        if props.Children then
            for _,c in ipairs(props.Children) do
                c.Parent = inst
            end
        end
        inst.Parent = props.Parent or Parent1
        return inst
    end
    function Helpers.corner(Radius, scale)
        return Helpers.h("UICorner", { CornerRadius = UDim.new(scale or 0, Radius or 6) })
    end
    function Helpers.stroke(color, Transparency1, Thickness1)
        return Helpers.h("UIStroke", {
            Color = color or PURPLE.Accent,
            Transparency = Transparency1 or 0.7,
            Thickness = Thickness1 or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        })
    end
    function Helpers.gradient(Colors, Rotation1)
        local Points = {}
        for i,c in ipairs(Colors) do
            Points[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#Colors - 1, 1), c)
        end
        return Helpers.h("UIGradient", { Color = ColorSequence.new(Points), Rotation = Rotation1 or 90 })
    end
    function Helpers.padding(top, right, Bottom, left)
        return Helpers.h("UIPadding", {
            PaddingTop = UDim.new(0, top or 0),
            PaddingRight = UDim.new(0, right or 0),
            PaddingBottom = UDim.new(0, Bottom or 0),
            PaddingLeft = UDim.new(0, left or 0),
        })
    end
    function Helpers.listLayout(Padding1, Horizontal1, Alignment)
        return Helpers.h("UIListLayout", {
            Padding = UDim.new(0, Padding1 or 4),
            FillDirection = Horizontal1 and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
            HorizontalAlignment = Alignment or Enum.HorizontalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    end
    local LABEL_OPTS = {
        Font = true, font = true, TextSize = true, Color = true, color = true, Align = true, VAlign = true, Wrapped = true, Rich = true,
        Size = true, size = true, Position = true, Anchor = true, ZIndex = true, Truncate = true, Children = true, Parent = true,
    }
    function Helpers.label(text, opts)
        opts = opts or {}
        local props = {
            BackgroundTransparency = 1,
            Text = text or "",
            Font = opts.Font or opts.font or Enum.Font.Gotham,
            TextSize = opts.TextSize or 13,
            TextColor3 = opts.Color or opts.color or PURPLE.Text,
            TextXAlignment = opts.Align or Enum.TextXAlignment.Left,
            TextYAlignment = opts.VAlign or Enum.TextYAlignment.Center,
            TextWrapped = opts.Wrapped or false,
            RichText = opts.Rich or false,
        }
        if opts.Size or opts.size then props.Size = opts.Size or opts.size end
        if opts.Position then props.Position = opts.Position end
        if opts.Anchor then props.AnchorPoint = opts.Anchor end
        if opts.ZIndex then props.ZIndex = opts.ZIndex end
        if opts.Truncate then props.TextTruncate = Enum.TextTruncate.AtEnd end
        if opts.Children then props.Children = opts.Children end
        for k,v in pairs(opts) do
            if not LABEL_OPTS[k] then props[k] = v end
        end
        return Helpers.h("TextLabel", props, opts.Parent)
    end
    function Helpers.Trim(text)
        if type(text) ~= "string" then return "" end
        local Trimmed = text:gsub("^%s+", ""):gsub("%s+$", "")
        return Trimmed
    end
    function Helpers.TextHeight(text, font, size, width)
        if not text or text == "" then return 0 end
        font = font or Enum.Font.Gotham
        size = size or 11
        width = width or 150
        return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000)).Y
    end
    local Alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    function Helpers.RandomName(len)
        len = len or 16
        local out = {}
        for i = 1, len do
            local r = math.random(1, #Alphabet)
            out[i] = Alphabet:sub(r, r)
        end
        return table.concat(out)
    end
    function Helpers.Protect(gui, CoreGui)
        local env = (getgenv and getgenv()) or _G
        if env.HIDEUI then
            gui.Parent = env.HIDEUI
        elseif gethui then
            gui.Parent = gethui()
        elseif syn and syn.protect_gui then
            pcall(syn.protect_gui, gui)
            gui.Parent = CoreGui
        else
            gui.Parent = CoreGui
        end
    end
    function Helpers.MakeDraggable(TopBar, body, uis, bind, OnMoved)
        bind = bind or function(Signal, fn) return Signal:Connect(fn) end
        local Dragging, DragInput, DragStart, StartPos, moved = false, nil, nil, nil, false
        local IsMobile = uis.TouchEnabled and not uis.KeyboardEnabled
        local Threshold = IsMobile and 12 or 6
        local function stop()
            Dragging, DragInput, DragStart, StartPos, moved = false, nil, nil, nil, false
        end
        local function start(input)
            if Dragging then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
            if not body or not body.Parent then return end
            Dragging, DragInput = true, input
            DragStart = Vector2.new(input.Position.X, input.Position.Y)
            StartPos = body.Position
            moved = false
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    stop()
                end
            end)
        end
        local function Attach(elem)
            if not elem or not elem:IsA("GuiObject") then return end
            if elem:IsA("TextButton") or elem:IsA("ImageButton") or elem:IsA("TextBox") then return end
            elem.InputBegan:Connect(start)
        end
        if TopBar then
            Attach(TopBar)
            for _,c in ipairs(TopBar:GetChildren()) do Attach(c) end
            TopBar.ChildAdded:Connect(Attach)
        end
        bind(uis.InputChanged, function(input)
            if not Dragging or not body or not body.Parent or not DragStart or not StartPos then return end
            if DragInput and DragInput.UserInputType == Enum.UserInputType.MouseButton1 then
                local NoException, Pressed = pcall(function() return uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end)
                if NoException and Pressed == false then stop() return end
            end
            if input == DragInput or (DragInput and DragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) or input.UserInputType == Enum.UserInputType.Touch then
                local delta = Vector2.new(input.Position.X, input.Position.Y) - DragStart
                if not moved and delta.Magnitude >= Threshold then moved = true end
                if moved then
                    body.Position = UDim2.new(
                        StartPos.X.Scale, StartPos.X.Offset + delta.X,
                        StartPos.Y.Scale, StartPos.Y.Offset + delta.Y)
                    if OnMoved then OnMoved() end
                end
            end
        end)
        bind(uis.InputEnded, function(input)
            if not Dragging then return end
            if input == DragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                stop()
            end
        end)
    end
    return Helpers
end

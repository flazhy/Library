local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Helpers = Library.Helpers
local Kit = Library.Kit

local New, Corner, Stroke = Helpers.New, Helpers.Corner, Helpers.Stroke
local Island = {}
Island.__index = Island
local Size = { Small = 44, Wide = 320, Tall = 152, Least = 156, Most = 284, Margin = 8 }

function Island.Create(Window: any)
    return setmetatable({
        Window = Window, Enabled = Window.Save:Get("_opt_ShowStatus", false) == true, Open = false, Shown = false, Data = nil,
        Spot = { x = 0.5, y = 0 }, Tiles = {}, Beats = {}, Loops = {},
    }, Island)
end

function Island:Scale(): number
    return math.clamp(self.Window.UIScale.Scale, 0.75, 1.25)
end

function Island:Measure(Label: TextLabel): number
    return Services.TextService:GetTextSize(Label.Text, Label.TextSize, Label.Font, Vector2.new(10000, 100)).X
end

function Island:Wanted(): (number, number)
    if self.Open then return Size.Wide, Size.Tall end
    return math.clamp(math.ceil(math.max(self:Measure(self.Title), self:Measure(self.Detail))) + 92, Size.Least, Size.Most), Size.Small
end

function Island:Place(Wide: number, Tall: number): UDim2
    local Area, Scale = self.Window:GetArea(), self:Scale()
    local Half, Height = Wide * Scale / 2 + Size.Margin, Tall * Scale + Size.Margin
    return UDim2.fromOffset(
        math.floor(math.clamp(self.Spot.x * Area.X, Half, math.max(Half, Area.X - Half))),
        math.floor(math.clamp(self.Spot.y * Area.Y, Size.Margin, math.max(Size.Margin, Area.Y - Height))))
end

function Island:Morph(Instant: boolean?)
    local Wide, Tall = self:Wanted()
    local Goal = { Size = UDim2.fromOffset(Wide, Tall), Position = self:Place(Wide, Tall) }
    if Instant then Motor.Set(self.Frame, Goal) else Motor.Spring(self.Frame, Goal, 260, 24) end
end

function Island:Covered(): boolean
    local Window = self.Window
    if self.Open or not Window.UIVisible or not Window.Body.Visible then return false end
    local Wide, Tall = self:Wanted()
    local Spot, Scale = self:Place(Wide, Tall), self:Scale()
    local From, Span = Window.Body.AbsolutePosition - Window.ScreenGui.AbsolutePosition, Window.Body.AbsoluteSize
    local Half = Wide * Scale / 2
    return Spot.X.Offset + Half > From.X and Spot.X.Offset - Half < From.X + Span.X and Spot.Y.Offset + Tall * Scale > From.Y and Spot.Y.Offset < From.Y + Span.Y
end

function Island:Animate(Enabled: boolean)
    for _, v in ipairs(self.Loops) do
        if Enabled and not Motor.Lite then v:Play() else v:Cancel() end
    end
end

function Island:Reveal(Enabled: boolean)
    if Enabled == self.Shown then return end
    self.Shown = Enabled
    Motor.CancelAll(self.Frame)
    Motor.CancelAll(self.Zoom)
    self:Animate(Enabled)
    if Enabled then
        self:Morph(true)
        self.Frame.Visible, self.Zoom.Scale = true, self:Scale() * 0.4
        Motor.Spring(self.Zoom, { Scale = self:Scale() }, 240, 18)
        return
    end
    Motor.Tween(self.Zoom, { Scale = self:Scale() * 0.4 }, 0.18, "Quad.In", function()
        if not self.Shown then self.Frame.Visible = false end
    end)
end

function Island:Expand(Enabled: boolean)
    if Enabled == self.Open then return end
    self.Open = Enabled
    self.Body.Visible, self.Stop.Visible = true, Enabled
    for _, v in ipairs(self.Beats) do v.Visible = not Enabled end
    self.Title.Size, self.Detail.Size = UDim2.new(1, Enabled and -106 or -88, 0, 16), UDim2.new(1, Enabled and -106 or -88, 0, 15)
    self:Fill()
    self:Morph()
    if Enabled then
        self.Body.Position, self.StopZoom.Scale = UDim2.fromOffset(16, 44), 0.5
        Motor.Tween(self.Body, { Position = UDim2.fromOffset(16, 60) }, 0.4, "Quint.Out")
        Motor.Tween(self.StopZoom, { Scale = 1 }, 0.3, "Back.Out")
    end
    Motor.Tween(self.Logo, { Size = UDim2.fromOffset(Enabled and 32 or 26, Enabled and 32 or 26) }, 0.25, "Back.Out")
    Motor.Tween(self.Head, { Size = UDim2.new(1, 0, 0, Enabled and 56 or Size.Small) }, 0.25, "Quint.Out", function()
        if not self.Open then self.Body.Visible = false end
    end)
end

function Island:Write(Label: TextLabel, Text: string)
    if Label.Text == Text then return end
    local Moved = Label.Text:gsub("[%d,]", "") ~= Text:gsub("[%d,]", "")
    Label.Text = Text
    if not Moved or not self.Shown then return end
    Label.TextTransparency = 1
    Motor.Tween(Label, { TextTransparency = 0 }, 0.28, "Quad.Out")
end

function Island:Fill()
    local Data = self.Data
    if not Data then return end
    self:Write(self.Title, Data.Title)
    self:Write(self.Detail, Data.Detail)
    if not self.Open then return end
    self.TargetName.Text = Data.Target or "No target right now"
    self.TargetLeft.Text = Data.Target and math.ceil(Data.Health * 100) .. "%" or ""
    Motor.Tween(self.Bar, { Size = UDim2.fromScale(Data.Target and Data.Health or 0, 1) }, 0.3, "Quint.Out")
    for k, v in ipairs(self.Tiles) do
        local Stat = Data.Stats[k]
        v.Name.Text, v.Value.Text = Stat and Stat[1] or "", Stat and Stat[2] or ""
    end
end

function Island:Push(Data: { [string]: any }?)
    self.Data = Data
    if self.Row then self.Row.Visible = true end
    if not self.Frame then
        if not Data or not self.Enabled then return end
        self:Build()
    end
    if Data then
        self:Fill()
        local Wide, Tall = self:Wanted()
        if self.Shown and not self.Dragging and (Wide ~= self.Wide or Tall ~= self.Tall) then self:Morph() end
        self.Wide, self.Tall = Wide, Tall
    end
    self:Reveal(Data ~= nil and self.Enabled and not self:Covered())
end

function Island:SetEnabled(Enabled: boolean)
    self.Enabled = Enabled
    self.Window.Save:Save("_opt_ShowStatus", Enabled)
    self:Push(self.Data)
end

function Island:Build()
    local Window = self.Window
    local Palette = Window:Theme()
    local Saved = Window.Save:Get("_opt_IslandSpot", nil)
    if type(Saved) == "table" and tonumber(Saved.x) and tonumber(Saved.y) then self.Spot = { x = tonumber(Saved.x), y = tonumber(Saved.y) } end
    local Rim = Stroke(Color3.new(1, 1, 1), 0, 1.4)
    local Glow = New("UIGradient", { Name = "Tone", Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Palette.Line), ColorSequenceKeypoint.new(0.5, Palette.AccentLight), ColorSequenceKeypoint.new(1, Palette.Line),
    }) }, Rim)
    self.Frame = New("Frame", {
        Name = "Island", BorderSizePixel = 0, Active = true, Visible = false, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 40, ClipsDescendants = true,
        Children = { Corner(Size.Small / 2), Rim },
    }, Window.ScreenGui)
    Kit.Tone(self.Frame, Palette.CardLit, Palette.Body, 90)
    self.Zoom = New("UIScale", { Scale = self:Scale() }, self.Frame)
    self.Head = New("Frame", { Name = "Head", BackgroundTransparency = 1, Active = true, Size = UDim2.new(1, 0, 0, Size.Small), ZIndex = 42 }, self.Frame)
    self.Logo = New("ImageLabel", {
        Name = "Logo", BackgroundTransparency = 1, Image = Kit.Logo, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 25, 0.5, 0),
        Size = UDim2.fromOffset(26, 26), ZIndex = 43, Children = { Corner(0, 1) },
    }, self.Head)
    self.Title = Kit.Plain(Window, "", "Head", {
        Name = "Title", TextSize = 13, Position = UDim2.new(0, 48, 0.5, -16), Size = UDim2.new(1, -88, 0, 16), Truncate = true, ZIndex = 43, Parent = self.Head,
    })
    self.Detail = Kit.Plain(Window, "", "Cap", {
        Name = "Detail", TextSize = 12, Color = Palette.AccentLight, Position = UDim2.new(0, 48, 0.5, 0), Size = UDim2.new(1, -88, 0, 15),
        Truncate = true, ZIndex = 43, Parent = self.Head,
    })
    self.Loops[1] = Services.TweenService:Create(Glow, TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
    for i = 1, 3 do
        local Beat = New("Frame", {
            Name = "Beat", BackgroundColor3 = Palette.AccentLight, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -34 + i * 6, 0.5, 0),
            Size = UDim2.fromOffset(3, 5), ZIndex = 43, Children = { Corner(0, 1) },
        }, self.Head)
        self.Beats[i] = Beat
        self.Loops[#self.Loops + 1] = Services.TweenService:Create(Beat, TweenInfo.new(0.34 + i % 2 * 0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.09), { Size = UDim2.fromOffset(3, 16) })
    end
    self:BuildBody(Palette)
    self:BuildStop(Palette)
    self:BindInput()
end

function Island:BuildBody(Palette: any)
    local Window = self.Window
    self.Body = New("Frame", { Name = "Details", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 60), Size = UDim2.fromOffset(Size.Wide - 32, 80), Visible = false, ZIndex = 41 }, self.Frame)
    self.TargetName = Kit.Plain(Window, "", "Small", { Name = "Target", Size = UDim2.new(1, -48, 0, 16), Truncate = true, ZIndex = 42, Parent = self.Body })
    self.TargetLeft = Kit.Plain(Window, "", "Tag", {
        Name = "Health", Anchor = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(44, 16), Align = Enum.TextXAlignment.Right, ZIndex = 42, Parent = self.Body,
    })
    local Track = New("Frame", {
        Name = "Track", BackgroundColor3 = Palette.Well, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 6), ZIndex = 42, Children = { Corner(0, 1) },
    }, self.Body)
    self.Bar = New("Frame", { Name = "Bar", Size = UDim2.fromScale(0, 1), ZIndex = 43, Children = { Corner(0, 1) } }, Track)
    Kit.Tone(self.Bar, Palette.Accent, Palette.AccentLight, 0)
    for i = 1, 4 do
        local Cell = New("Frame", { Name = "Stat", BackgroundTransparency = 1, Position = UDim2.new((i - 1) / 4, 0, 0, 42), Size = UDim2.new(0.25, 0, 0, 38), ZIndex = 42 }, self.Body)
        if i > 1 then New("Frame", { Name = "Divider", BackgroundColor3 = Palette.Line, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(1, 22), ZIndex = 42 }, Cell) end
        self.Tiles[i] = {
            Value = Kit.Plain(Window, "", "Head", { Name = "Value", TextSize = 13, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 0, 18), Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 43, Parent = Cell }),
            Name = Kit.Plain(Window, "", "Cap", { Name = "Name", TextSize = 11, Position = UDim2.fromOffset(4, 21), Size = UDim2.new(1, -8, 0, 14), Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 43, Parent = Cell }),
        }
    end
end

function Island:BuildStop(Palette: any)
    self.Stop = New("TextButton", {
        Name = "Stop", BackgroundColor3 = Palette.Bad, BackgroundTransparency = 0.84, Text = "", AutoButtonColor = false, Visible = false, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(34, 34), ZIndex = 44, Children = { Corner(0, 1) },
    }, self.Head)
    self.StopZoom = New("UIScale", { Scale = 0.5 }, self.Stop)
    Kit.Icon(self.Stop, Kit.Icons.power, 16, Palette.Bad, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 45 })
    self.Stop.MouseEnter:Connect(function() Motor.Tween(self.Stop, { BackgroundTransparency = 0.7 }, 0.14, "Quad.Out") end)
    self.Stop.MouseLeave:Connect(function() Motor.Tween(self.Stop, { BackgroundTransparency = 0.84 }, 0.14, "Quad.Out") end)
    self.Stop.Activated:Connect(function()
        self.Window:BumpAction()
        if self.Data and self.Data.Stop then self.Data.Stop() end
        self:Expand(false)
    end)
end

function Island:BindInput()
    local Window, Press = self.Window, nil
    Helpers.MakeDraggable(self.Head, self.Frame, Services.UserInputService, function(Signal, Callback: (...any) -> ...any) return Window:Bind(Signal, Callback) end, function()
        self.Dragging = true
        Motor.CancelAll(self.Frame)
    end)
    self.Head.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then Press = Input end
    end)
    Window:Bind(Services.UserInputService.InputEnded, function(Input: InputObject)
        if Input ~= Press then return end
        Press = nil
        if not self.Dragging then
            self:Expand(not self.Open)
            return
        end
        self.Dragging = false
        local Area, Spot = Window:GetArea(), self.Frame.Position
        self.Spot = { x = math.clamp(Spot.X.Offset / Area.X, 0, 1), y = math.clamp(Spot.Y.Offset / Area.Y, 0, 1) }
        Window.Save:Save("_opt_IslandSpot", self.Spot)
        self:Morph()
    end)
    local function Refit()
        if not self.Shown then return end
        Motor.Set(self.Zoom, { Scale = self:Scale() })
        self:Morph(true)
    end
    Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), Refit)
    Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), Refit)
    table.insert(Window.CleanupHooks, function() self:Animate(false) end)
end

return Island

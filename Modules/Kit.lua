local Library = ...
local Services = Library.Services
local Motor = Library.Motor
local Theme = Library.Theme
local Helpers = Library.Helpers

local New, Corner, Stroke = Helpers.New, Helpers.Corner, Helpers.Stroke
local Radius, Fonts = Theme.Radius, Theme.Fonts
local White = Color3.new(1, 1, 1)
local Kit = {}

Kit.Icons = {
    home = "rbxassetid://108033650541430", crown = "rbxassetid://10709818626", rocket = "rbxassetid://10734934585",
    wifi = "rbxassetid://10747382504", globe = "rbxassetid://10723404337", cpu = "rbxassetid://10709813383",
    clock = "rbxassetid://10709805144", play = "rbxassetid://10734923549", shield = "rbxassetid://10734951367",
    star = "rbxassetid://10734966248", trash = "rbxassetid://10747362241", search = "rbxassetid://10734943674",
    settings = "rbxassetid://10734950309", user = "rbxassetid://10747373176", link = "rbxassetid://10723426722",
    copy = "rbxassetid://99437323790076", right = "rbxassetid://10709791437", down = "rbxassetid://10709790948",
    close = "rbxassetid://10747384394", minus = "rbxassetid://10734896206", maximize = "rbxassetid://10734886735",
    palette = "rbxassetid://10734910430", layers = "rbxassetid://10723424505", activity = "rbxassetid://10709752035",
    check = "rbxassetid://10709790644", arrow = "rbxassetid://10709768347", chat = "rbxassetid://10734888000",
    music = "rbxassetid://10734900215", users = "rbxassetid://88339773554922", gauge = "rbxassetid://10723395708",
    server = "rbxassetid://10734949856", power = "rbxassetid://10734930466", sliders = "rbxassetid://10734963191",
    info = "rbxassetid://10723415903", save = "rbxassetid://10734941499", key = "rbxassetid://10723416652",
    lock = "rbxassetid://10723434711", pin = "rbxassetid://10734922324", dashboard = "rbxassetid://10723424646",
    verified = "rbxassetid://10747374131", pointer = "rbxassetid://10734898355",
    bell = "rbxassetid://98177644722685", alert = "rbxassetid://10709753149", checkCircle = "rbxassetid://10709790387",
    xCircle = "rbxassetid://10747383819", list = "rbxassetid://10723433811", chevrons = "rbxassetid://10709797508",
    eye = "rbxassetid://10723346959", eyeOff = "rbxassetid://10723346871", expand = "rbxassetid://10723346553",
    grip = "rbxassetid://10723405236", pick = "rbxassetid://103754352734392",
    picks = "rbxassetid://86276995307228", tick = "rbxassetid://133207535912749",
}

Kit.Notices = {
    bell = { "rbxassetid://98177644722685", "rbxassetid://99045037386234" },
    success = { "rbxassetid://94557291478145", "rbxassetid://136650924096355" },
    warning = { "rbxassetid://113527593310594", "rbxassetid://118656875240123" },
    error = { "rbxassetid://76175128931617", "rbxassetid://118847725592792" },
    info = { "rbxassetid://87583651329979", "rbxassetid://128419198533883" },
}

Kit.TabArt = {
    Sheet = "rbxassetid://118126529896358", Cell = 256, Size = 24,
    Home = { 0, 0 }, Farm = { 1, 0 }, ["Sub Farm"] = { 2, 0 }, ["Sea Event"] = { 3, 0 },
    Player = { 0, 1 }, ["Dragon Update"] = { 1, 1 }, Dungeon = { 2, 1 }, Trials = { 3, 1 },
    Travel = { 0, 2 }, ["Tiktok Shop"] = { 1, 2 }, Misc = { 2, 2 }, Webhook = { 3, 2 },
}

Kit.Brands = {
    discord = { Icon = "rbxassetid://140689167331574" },
    tiktok = { Icon = "rbxassetid://110434638061679" },
}

Kit.Credits = {
    Note = "Developed by Quantum Development",
    Team = {
        { Name = "Vin", Role = "ServerOwner", Icon = "rbxassetid://138488359966896" },
        { Name = "Flazhy", Role = "MainDeveloper", Icon = "rbxassetid://75193397254957" },
        { Name = "Kiel", Role = "WebDesigner", Icon = "rbxassetid://105180513682839" },
        { Name = "CudalPH", Role = "Tester", Icon = "rbxassetid://125042083092223" },
        { Name = "Pierce", Role = "Support", Icon = "rbxassetid://92050584042271" },
    },
    Links = {
        { Name = "Discord", Text = "Join Server", Url = "https://discord.gg/sdRy7663aA", Icon = Kit.Brands.discord.Icon },
        { Name = "TikTok", Text = "@trustmenotcondom", Url = "https://www.tiktok.com/@trustmenotcondom?_t=ZS-8syewdU3Bxq&_r=1", Icon = Kit.Brands.tiktok.Icon },
    },
}

Kit.Badges = {
    Risky = { Text = "Risky", Icon = "rbxassetid://97833773870269", Role = "Bad" },
    Fixing = { Text = "Fixing", Icon = "rbxassetid://133647789589451", Role = "Bad" },
    Beta = { Text = "Beta", Icon = "rbxassetid://74699820153285", Role = "Warn" },
    New = { Text = "New", Icon = "rbxassetid://91841929034648", Role = "Good" },
    Multi = {
        Text = "Multi", Icon = "rbxassetid://113618129965773",
        Colors = { Color3.fromRGB(84, 214, 255), Color3.fromRGB(176, 142, 255), Color3.fromRGB(255, 118, 206) },
    },
    Premium = { Text = "Premium", Icon = "rbxassetid://138711918577760", Role = "AccentLight" },
}

Kit.Logo = "rbxassetid://87383580130479"
Kit.Motion = { Fast = 0.12, Base = 0.2, Slow = 0.32, Ease = "Quint.Out", Pop = "Back.Out", Soft = "Sine.Out" }

function Kit.Tone(Object: Instance, From: any, Goal: any, Rotation: number?)
    Object.BackgroundColor3 = White
    return New("UIGradient", { Name = "Tone", Color = ColorSequence.new(From, Goal), Rotation = Rotation or 90 }, Object)
end

local Dress = {}
Kit.Toon = { Pending = {} }

local Molds = { Ink = Stroke(White, 0, 2), Card = Stroke(White, 0, 2), Outline = Stroke(White, 0, 3), Lip = {} }
Molds.Ink.Name, Molds.Card.Name, Molds.Outline.Name = "Ink", "Ink", "Ink"
Molds.Card.BorderStrokePosition = Enum.BorderStrokePosition.Inner

function Kit.Toon:Mark(Window: any, Object: Instance, Kind: string)
    Object:SetAttribute("Toon", Kind)
    local Palette = Window:Theme()
    if Palette.Toon then Dress[Kind](Object, true, Palette) end
    return Object
end

function Kit.Toon:Dress(Object: Instance)
    local Kind = Object:GetAttribute("Toon")
    if Kind then Dress[Kind](Object, self.Palette.Toon == true, self.Palette) end
end

function Kit.Toon:Finish(Page: Instance)
    local Work = self.Pending[Page]
    if not Work then return end
    self.Pending[Page] = nil
    local List = Work.List or Page:GetDescendants()
    for i = Work.At, #List do
        for _, v in ipairs(Work.Visits) do v(List[i]) end
    end
    for k in pairs(Work.After) do task.spawn(k) end
end

function Kit.Toon:Later(Object: Instance, Paint: () -> ()): boolean
    for k, v in pairs(self.Pending) do
        if Object:IsDescendantOf(k) then
            v.After[Paint] = true
            return true
        end
    end
    return false
end

function Kit.Toon:Drain()
    self.Busy = true
    task.wait()
    local Start = os.clock()
    while next(self.Pending) do
        for k in pairs(self.Pending) do
            if k.Visible then self:Finish(k) end
        end
        local Page, Work = next(self.Pending)
        if not Page then break end
        Work.List = Work.List or Page:GetDescendants()
        while self.Pending[Page] == Work and Work.At <= #Work.List do
            local Object = Work.List[Work.At]
            Work.At += 1
            for _, v in ipairs(Work.Visits) do v(Object) end
            if os.clock() - Start > 0.002 then
                task.wait()
                Start = os.clock()
            end
        end
        if self.Pending[Page] == Work then self:Finish(Page) end
    end
    self.Busy = false
end

function Kit.Toon:Sweep(Window: any, Visits: { (Instance) -> () })
    local function Visit(Object: Instance)
        for _, v in ipairs(Visits) do v(Object) end
    end
    local function Dive(Node: Instance)
        for _, v in ipairs(Node:GetChildren()) do
            if (Window.PageOwner[v] or Node == Window.Body and v:IsA("GuiObject")) and not v.Visible then
                Visit(v)
                if self.Pending[v] and self.Pending[v].List then self:Finish(v) end
                local Work = self.Pending[v] or { At = 1, Visits = {}, After = {} }
                self.Pending[v] = Work
                table.move(Visits, 1, #Visits, #Work.Visits + 1, Work.Visits)
            else
                Visit(v)
                if v == Window.Container or v:IsAncestorOf(Window.Container) then
                    Dive(v)
                else
                    for _, n in ipairs(v:GetDescendants()) do Visit(n) end
                end
            end
        end
    end
    Dive(Window.ScreenGui)
    if not self.Busy and next(self.Pending) then task.spawn(self.Drain, self) end
end

function Dress.Ink(Object: Instance, Enabled: boolean, Palette: any, Mold: string?)
    local Ink = Object:FindFirstChild("Ink")
    if Enabled and not Ink and not Object:FindFirstChildOfClass("UIStroke") then
        Ink = Molds[Mold or "Ink"]:Clone()
        Ink.Color, Ink.Parent = Palette.Line, Object
    elseif Ink and not Enabled then
        Ink:Destroy()
    end
end

function Dress.Outline(Object: Instance, Enabled: boolean, Palette: any) Dress.Ink(Object, Enabled, Palette, "Outline") end

function Dress.Edge(Object: Instance, Enabled: boolean)
    local Fade, Width = Object:GetAttribute("Fade"), Object:GetAttribute("Width")
    if Enabled and not Fade then
        Object:SetAttribute("Fade", Object.Transparency)
        Object:SetAttribute("Width", Object.Thickness)
        Object.Transparency, Object.Thickness = 0, 2
    elseif Fade and not Enabled then
        Object.Transparency, Object.Thickness = Fade, Width
        Object:SetAttribute("Fade", nil)
    end
end

function Dress.Round(Object: Instance, Enabled: boolean, Extra: number)
    local Edge = Object:FindFirstChildOfClass("UICorner")
    local Rest = Edge and Edge:GetAttribute("Rest")
    if not Edge or Edge.CornerRadius.Scale > 0 and not Rest then return end
    if Enabled and not Rest then
        Edge:SetAttribute("Rest", Edge.CornerRadius)
        Edge.CornerRadius = UDim.new(0, Edge.CornerRadius.Offset + Extra)
    elseif Rest and not Enabled then
        Edge.CornerRadius = Rest
        Edge:SetAttribute("Rest", nil)
    end
end

function Dress.Lip(Object: Instance, Enabled: boolean)
    local Lip = Object:FindFirstChild("Lip")
    if Lip and not Enabled then Lip:Destroy() end
    if Lip or not Enabled or Object:FindFirstChildOfClass("UIGradient") then return end
    local Height = Object.AutomaticSize == Enum.AutomaticSize.None and Object.Size.Y.Offset or 0
    Height = math.max(Height > 0 and Height or 66, 20)
    if not Molds.Lip[Height] then
        local Split, Shade = 1 - 4 / Height, Color3.fromRGB(150, 140, 176)
        Molds.Lip[Height] = New("UIGradient", { Name = "Lip", Rotation = 90, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, White), ColorSequenceKeypoint.new(Split, White),
            ColorSequenceKeypoint.new(Split + 0.002, Shade), ColorSequenceKeypoint.new(1, Shade),
        }) })
    end
    Molds.Lip[Height]:Clone().Parent = Object
end

function Dress.Card(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Ink(Object, Enabled, Palette, "Card")
    Dress.Round(Object, Enabled, 4)
    Dress.Lip(Object, Enabled)
end

function Dress.Tab(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Ink(Object, Enabled, Palette)
    Dress.Round(Object, Enabled, 5)
    Dress.Lip(Object, Enabled)
end

function Dress.Groove(Object: Instance, Enabled: boolean)
    Dress.Round(Object, Enabled, 8)
    Object.BackgroundTransparency = Enabled and 0 or 0.28
end

function Dress.TabGlow(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Round(Object, Enabled, 5)
    Object.Bar.Visible = not Enabled
    Object.Tone.Color = Enabled and ColorSequence.new({
        ColorSequenceKeypoint.new(0, Palette.AccentSoft), ColorSequenceKeypoint.new(0.88, Palette.AccentSoft),
        ColorSequenceKeypoint.new(0.882, Palette.AccentDeep), ColorSequenceKeypoint.new(1, Palette.AccentDeep),
    }) or ColorSequence.new(Palette.AccentSoft, Palette.AccentDeep)
end

function Dress.Bell(Object: Instance, Enabled: boolean)
    Object.Image = Kit.Notices.bell[Enabled and 2 or 1]
    Object.Size = UDim2.fromOffset(Enabled and 24 or 16, Enabled and 24 or 16)
end

function Dress.TabIcon(Object: Instance, Enabled: boolean)
    local Art, Rest = Kit.TabArt[Object:GetAttribute("Art")], Object:GetAttribute("Rest")
    if not Art or Enabled == (Rest ~= nil) then return end
    local Cell = Kit.TabArt.Cell
    Object:SetAttribute("Rest", Enabled and Object.Image or nil)
    Object.Image = Enabled and Kit.TabArt.Sheet or Rest
    Object.ImageRectOffset = Enabled and Vector2.new(Art[1] * Cell, Art[2] * Cell) or Vector2.zero
    Object.ImageRectSize = Enabled and Vector2.new(Cell, Cell) or Vector2.zero
    Object.Size = UDim2.fromOffset(Enabled and Kit.TabArt.Size or 16, Enabled and Kit.TabArt.Size or 16)
end

function Dress.Shell(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Outline(Object, Enabled, Palette)
    Dress.Round(Object, Enabled, 8)
end

function Dress.Close(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Ink(Object, Enabled, Palette)
    Dress.Round(Object, Enabled, 20)
    Object.BackgroundColor3 = Enabled and Palette.Bad or Palette.Tile
    Object.Icon.ImageColor3 = Enabled and White or Palette.SubText
end

function Dress.Switch(Object: Instance, Enabled: boolean, Palette: any)
    Dress.Edge(Object.Edge, Enabled)
    Dress.Ink(Object.Knob, Enabled, Palette)
    Object.Edge.Color = not Enabled and Object.BackgroundColor3 == Palette.Accent and Palette.AccentLight or Palette.Line
end

local RippleHosts = setmetatable({}, { __mode = "k" })
local RippleZ = setmetatable({}, { __mode = "k" })

local function ChainScale(Object: Instance)
    local Scale = 1
    local Node = Object
    while Node and not Node:IsA("ScreenGui") do
        local Interface = Node:FindFirstChildOfClass("UIScale")
        if Interface and Interface.Scale > 0 then Scale *= Interface.Scale end
        Node = Node.Parent
    end
    if Scale <= 0 then return 1 end
    return Scale
end

local function TopZ(Object: Instance)
    local Cached = RippleZ[Object]
    if Cached then return Cached end
    local Depth = 1
    for _, v in ipairs(Object:GetDescendants()) do
        if v:IsA("GuiObject") and v.ZIndex > Depth then Depth = v.ZIndex end
    end
    RippleZ[Object] = Depth
    return Depth
end

local function Splash(Button: GuiButton?, X: any, Y: any)
    if Motor.Lite or not Button.Parent then return end
    local Old = RippleHosts[Button]
    if Old and Old.Parent then Old:Destroy() end
    RippleHosts[Button] = nil
    local Gui = Button:FindFirstAncestorWhichIsA("ScreenGui")
    if not Gui then return end
    local Target, Node = Button, Button
    while Node.Parent and not Node.Parent:IsA("ScreenGui") do
        Node = Node.Parent
        Target = Node
    end
    local Point, Area = Button.AbsolutePosition, Button.AbsoluteSize
    local From = Target.AbsolutePosition
    local Scale = ChainScale(Target)
    local Ratio = ChainScale(Button) / Scale
    local Width, Height = Area.X / Scale, Area.Y / Scale
    if Width < 2 or Height < 2 then return end
    local OriginX, OriginY = Width / 2, Height / 2
    if X and Y then
        local RelativeX, RelativeY = (X - Point.X) / Scale, (Y - Point.Y) / Scale
        if RelativeX >= 0 and RelativeY >= 0 and RelativeX <= Width and RelativeY <= Height then
            OriginX, OriginY = RelativeX, RelativeY
        end
    end
    local Host = New("CanvasGroup", {
        Name = "ClickRipple", BackgroundTransparency = 1, BorderSizePixel = 0,
        Active = false, ZIndex = TopZ(Target) + 1,
        Position = UDim2.fromOffset((Point.X - From.X) / Scale, (Point.Y - From.Y) / Scale),
        Size = UDim2.fromOffset(Width, Height),
    }, Target)
    RippleHosts[Button] = Host
    local Edge = Button:FindFirstChildOfClass("UICorner")
    if Edge then
        local Rounding = Edge.CornerRadius
        New("UICorner", { CornerRadius = UDim.new(Rounding.Scale, Rounding.Offset * Ratio) }, Host)
    end
    local ReachX = math.max(OriginX, Width - OriginX)
    local ReachY = math.max(OriginY, Height - OriginY)
    local Reach = math.sqrt(ReachX * ReachX + ReachY * ReachY)
    local Palette = Library.Translate:CurrentTheme()
    local Color = Theme.Mix(Palette.AccentLight, White, 0.4)
    local Circle = New("Frame", {
        Name = "Circle", BackgroundColor3 = Color, BackgroundTransparency = Palette.Toon and 0.62 or 0.8, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(Reach * 0.5, Reach * 0.5),
        Position = UDim2.fromOffset(OriginX, OriginY), Active = false,
        Children = { Corner(0, 1), Palette.Toon and Stroke(Color, 0.15, 3) or nil },
    }, Host)
    Motor.Tween(Circle, { Size = UDim2.fromOffset(Reach * 2 + 8, Reach * 2 + 8) }, 0.42, "Quint.Out")
    Motor.Tween(Host, { GroupTransparency = 1 }, 0.42, "Quad.In", function()
        if Host.Parent then Host:Destroy() end
        if RippleHosts[Button] == Host then RippleHosts[Button] = nil end
    end)
end

function Kit.HoldScroll(Object: Instance)
    local Held = {}
    local Node = Object.Parent
    while Node do
        if Node:IsA("ScrollingFrame") and Node.ScrollingEnabled then
            Node.ScrollingEnabled = false
            Held[#Held + 1] = Node
        end
        Node = Node.Parent
    end
    return function()
        for _, v in ipairs(Held) do v.ScrollingEnabled = true end
        Held = {}
    end
end

function Kit.Highlight(Frame: GuiObject?, Strength: any)
    if not Frame or Frame:FindFirstChild("TopHighlight") then return end
    local Object = New("Frame", {
        Name = "TopHighlight", BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1 - (tonumber(Strength) or 0.055),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = 2,
    }, Frame)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.45, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Object)
    return Object
end

function Kit.Ripple(Button: GuiButton?)
    if not Button or not Button:IsA("GuiButton") then return end
    Button.Activated:Connect(function(Input: InputObject?)
        local Point = Input and Input.Position
        pcall(Splash, Button, Point and Point.X, Point and Point.Y)
    end)
end

function Kit.Card(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Role = Options.Role or "Card"
    local Line = Options.Stroke and Stroke(Palette.Line, 0, 1) or nil
    local Props = {
        Name = Options.Name or "Card", BackgroundColor3 = Options.Tone and White or Palette[Role], BackgroundTransparency = Options.Transparency or 0,
        BorderSizePixel = 0, Size = Options.Size or UDim2.new(1, 0, 0, Options.Height or 46), LayoutOrder = Options.Order or 0,
        Visible = Options.Visible ~= false, ZIndex = Options.ZIndex or 1, ClipsDescendants = Options.Clip or false,
        Children = { Corner(Options.Radius or Radius.Card), Line },
    }
    if Options.Auto then Props.AutomaticSize = Enum.AutomaticSize.Y end
    if Options.Position then Props.Position = Options.Position end
    if Options.Anchor then Props.AnchorPoint = Options.Anchor end
    if Options.Button then
        Props.Text = ""
        Props.AutoButtonColor = false
    end
    local Frame = New(Options.Button and "TextButton" or "Frame", Props, Parent)
    local Card = { Frame = Frame, Window = Window, Role = Role, Line = Line }
    if Options.Tone then Card.Tone = Kit.Tone(Frame, Palette[Options.Tone[1]], Palette[Options.Tone[2]], Options.Tone[3]) end
    if (Options.Transparency or 0) == 0 then Kit.Toon:Mark(Window, Frame, "Card") end
    return Frame, Card
end

local Styles = {
    Hero = { Fonts.Hero, 34, "Text" },
    Display = { Fonts.Hero, 26, "Text" },
    HeaderTitle = { Fonts.Hero, 20, "Text" },
    HeaderSub = { Fonts.Body, 14, "SubText" },
    DialogTitle = { Fonts.Title, 18, "Text" },
    DialogSub = { Fonts.Light, 13, "Mute" },
    Menu = { Fonts.Title, 16, "Text" },
    Title = { Fonts.Title, 16, "Text" },
    Head = { Fonts.Title, 14, "Text" },
    Body = { Fonts.Body, 14, "Text" },
    Small = { Fonts.Body, 13, "Text" },
    Sub = { Fonts.Light, 13, "SubText" },
    Cap = { Fonts.Light, 12, "Mute" },
    Tag = { Fonts.Title, 12, "SubText" },
}

Kit.Styles = Styles

function Kit.Text(Window: any, Text: string, Style: any, Options: { [string]: any }?)
    local State = Styles[Style or "Body"]
    local Settings = { Font = State[1], TextSize = State[2], Color = Window:Theme()[State[3]] }
    if Options then
        for k, v in pairs(Options) do Settings[k] = v end
    end
    return Window.TLabel(Text, Settings)
end

function Kit.Plain(Window: any, Text: string, Style: any, Options: { [string]: any }?)
    local State = Styles[Style or "Body"]
    local Settings = { Font = State[1], TextSize = State[2], Color = Window:Theme()[State[3]] }
    if Options then
        for k, v in pairs(Options) do Settings[k] = v end
    end
    return Helpers.Label(Text, Settings)
end

function Kit.BadgeRow(Window: any, Card: GuiObject, Badges: any, Title: any, Block: any, Left: number, Right: number)
    if type(Badges) == "string" then Badges = { Badges } end
    if type(Badges) ~= "table" or #Badges == 0 then return end
    local Row = New("Frame", {
        Name = "Badges", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6 - Right, 0.5, 0), ZIndex = 3,
        Children = {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            }),
        },
    }, Card)
    local Pills = {}
    for k, v in ipairs(Badges) do
        local Badge = type(v) == "table" and v or Kit.Badges[v]
        if Badge then
            local Colors = Badge.Colors
            local Color = Colors and White or Window:Theme()[Badge.Role or "AccentLight"]
            local Pill = New("Frame", {
                Name = "Badge", BackgroundColor3 = Color, BackgroundTransparency = Colors and 0.78 or 0.84, BorderSizePixel = 0, LayoutOrder = k, ZIndex = 3,
                Children = { Corner(0, 1) },
            }, Row)
            local Icon = Kit.Icon(Pill, Badge.Icon or Kit.Icons.star, 14, Color, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), ZIndex = 4 })
            Pills[#Pills + 1] = { Frame = Pill, Label = Kit.Text(Window, Badge.Text, "Tag", {
                Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -22, 1, 0), TextSize = 11, Color = Color, ZIndex = 4, Parent = Pill,
            }) }
            if Colors then
                Kit.Tone(Pill, Colors[1], Colors[3], 0)
                Kit.Tone(Icon, Colors[1], Colors[2], 0)
                Kit.Tone(Pills[#Pills].Label, Colors[2], Colors[3], 0)
            end
        end
    end
    local function Measure(Label: TextLabel) return math.ceil(Services.TextService:GetTextSize(Label.Text, Label.TextSize, Label.Font, Vector2.new(10000, 100)).X) + 1 end
    local function Fit()
        local Full = 4 * (#Pills - 1)
        for _, v in ipairs(Pills) do Full += 30 + Measure(v.Label) end
        local Room = Card.AbsoluteSize.X / ChainScale(Card) - Left - Right - 6
        local Named = Room >= Measure(Title) + Full
        local Width = Named and Full or 26 * #Pills - 4
        for _, v in ipairs(Pills) do
            v.Label.Visible = Named
            v.Frame.Size = UDim2.fromOffset(Named and 30 + Measure(v.Label) or 22, Named and 20 or 22)
        end
        Row.Size = UDim2.fromOffset(Width, 22)
        Block.Size = UDim2.new(1, -(Left + Right + Width + 6), Block.Size.Y.Scale, Block.Size.Y.Offset)
    end
    local Queued = false
    Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if Queued then return end
        Queued = true
        task.delay(0.12, function()
            Queued = false
            if Card.Parent then Fit() end
        end)
    end)
    Title:GetPropertyChangedSignal("Text"):Connect(Fit)
    Fit()
    return Row
end

function Kit.CardText(Window: any, Card: GuiObject, Title: any, Description: any, Options: { [string]: any }?)
    Options = Options or {}
    local Left, Right, Pad = Options.Left or 16, Options.Right or 16, Options.PadY or 14
    if type(Description) ~= "string" or Description == "" then
        local Only = Kit.Text(Window, Title, Options.Style or "Head", {
            Name = "Title", Position = UDim2.fromOffset(Left, 0), Size = UDim2.new(1, -(Left + Right), 1, 0),
            Truncate = true, ZIndex = 3, Parent = Card,
        })
        Kit.BadgeRow(Window, Card, Options.Badges, Only, Only, Left, Right)
        return Only, Only
    end
    local Column = New("Frame", {
        Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(Left, 0), ZIndex = 2,
        Size = UDim2.new(1, -(Left + Right), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
            New("UIPadding", { PaddingTop = UDim.new(0, Pad), PaddingBottom = UDim.new(0, Pad) }),
        },
    }, Card)
    local TitleLabel = Kit.Text(Window, Title, Options.Style or "Head", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Truncate = true, LayoutOrder = 1,
        ZIndex = 3, Parent = Column,
    })
    local DescriptionLabel = Kit.Text(Window, Description, "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 2, ZIndex = 3, Parent = Column,
    })
    Kit.BadgeRow(Window, Card, Options.Badges, TitleLabel, Column, Left, Right)
    return Column, TitleLabel, DescriptionLabel
end

function Kit.ChipBox(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    return Kit.Toon:Mark(Window, New("Frame", {
        Name = Options.Name or "Chip", BackgroundColor3 = Palette[Options.Role or "Well"], BackgroundTransparency = Options.Transparency or 0,
        BorderSizePixel = 0, AnchorPoint = Options.Anchor, Position = Options.Position, Size = Options.Size or UDim2.fromOffset(80, 28),
        ZIndex = Options.ZIndex or 3, Children = { Corner(Options.Radius or Radius.Chip) },
    }, Parent), "Ink")
end

function Kit.Icon(Parent: Instance, Id: any, Size: any, Color: Color3?, Options: { [string]: any }?)
    local Props = {
        BackgroundTransparency = 1, Image = Id, ImageColor3 = Color or White,
        Size = UDim2.fromOffset(Size, Size), BorderSizePixel = 0,
    }
    if Options then
        for k, v in pairs(Options) do Props[k] = v end
    end
    return New("ImageLabel", Props, Parent)
end

function Kit.IconTile(Window: any, Parent: Instance, Id: any, Size: any, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Natural = Options.Natural == true
    local Tile = New("Frame", {
        Name = "IconTile", BackgroundColor3 = Options.Fill or Palette.Tile, BackgroundTransparency = Natural and 1 or 0, BorderSizePixel = 0,
        Size = UDim2.fromOffset(Size, Size), AnchorPoint = Options.Anchor, Position = Options.Position,
        Children = { Corner(Options.Radius or Radius.Tile) },
    }, Parent)
    if not Natural then Kit.Toon:Mark(Window, Tile, "Ink") end
    local Look = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
    if Natural then Look.ScaleType = Enum.ScaleType.Fit end
    local Icon = Kit.Icon(Tile, Id, math.floor(Size * (Options.Ratio or (Natural and 1 or 0.5))),
        Natural and White or (Options.Color or Palette.AccentLight), Look)
    return Tile, Icon
end

function Kit.SectionTitle(Window: any, Parent: Instance, Text: string, Order: number?, Top: any)
    Top = Top or 0
    local Row = New("Frame", {
        Name = "SectionTitle", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30 + Top), LayoutOrder = Order or 0,
    }, Parent)
    local Label = Kit.Text(Window, Text, "Menu", {
        Position = UDim2.new(0, 4, 0, Top), Size = UDim2.new(1, -8, 0, 30), Truncate = true, Parent = Row,
    })
    return Row, Label
end

function Kit.Badge(Window: any, Parent: Instance, Text: string, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Depth = Options.ZIndex or 3
    local Frame = New("Frame", {
        Name = Options.Name or "Badge", BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Size = Options.Size or UDim2.fromOffset(24, 18),
        AnchorPoint = Options.Anchor, Position = Options.Position, LayoutOrder = Options.Order or 0, ZIndex = Depth, Children = { Corner(0, 1) },
    }, Parent)
    local Label = Kit.Plain(Window, Text, "Tag", {
        Size = UDim2.new(1, 0, 1, 0), Color = Palette.OnAccent, Align = Enum.TextXAlignment.Center, TextSize = 12,
        ZIndex = Depth + 1, Parent = Frame,
    })
    return Frame, Label
end

function Kit.Input(Window: any, Parent: Instance, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Depth = Options.ZIndex or 3
    local Rim = Stroke(Palette.Line, 0.5, 1)
    Rim.Name = "Edge"
    local Pill = New("Frame", {
        Name = Options.Name or "InputPill", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AnchorPoint = Options.Anchor,
        Position = Options.Position, Size = Options.Size or UDim2.new(1, 0, 0, 34), LayoutOrder = Options.Order or 0, ZIndex = Depth,
        Children = { Corner(Options.Radius or 12), Rim },
    }, Parent)
    local Box = New("TextBox", {
        Name = Options.BoxName or "Input", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium, TextColor3 = Palette.Text,
        PlaceholderColor3 = Palette.Mute, PlaceholderText = Options.Placeholder or "Enter here...", TextSize = Options.TextSize or 14,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = Options.Text or "",
        ClearTextOnFocus = false, ZIndex = Depth + 1,
    }, Pill)
    Kit.Toon:Mark(Window, Rim, "Edge")
    Box.Focused:Connect(function()
        Motor.Tween(Rim, { Color = Window:Theme().Accent }, 0.18, "Quad.Out")
    end)
    Box.FocusLost:Connect(function()
        Motor.Tween(Rim, { Color = Window:Theme().Line }, 0.22, "Quad.Out")
    end)
    return Pill, Box, Rim
end

local Sizes = {
    Normal = { W = 50, H = 28, Knob = 20, Pad = 4, Stretch = 6 },
    Compact = { W = 40, H = 22, Knob = 16, Pad = 3, Stretch = 4 },
}

function Kit.Switch(Window: any, Parent: Instance, State: any, Options: { [string]: any }?)
    Options = Options or {}
    local Palette = Window:Theme()
    local Match = Options.Compact and Sizes.Compact or Sizes.Normal
    local Key = Match.Knob
    local OffX, OnMove = Match.Pad, Match.W - Key - Match.Pad
    local function Rest(Enabled: boolean?) return UDim2.new(0, Enabled and OnMove or OffX, 0.5, 0) end
    local Edge = Stroke(State and Palette.AccentLight or Palette.Line, 0.65, 1)
    Edge.Name = "Edge"
    local Track = New("Frame", {
        Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(Options.Inset or 16), 0.5, 0),
        Size = UDim2.fromOffset(Match.W, Match.H), BackgroundColor3 = State and Palette.Accent or Palette.Well, BorderSizePixel = 0,
        Children = { Corner(0, 1), Edge },
    }, Parent)
    local Knob = New("Frame", {
        Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = Rest(State),
        Size = UDim2.fromOffset(Key, Key), BackgroundColor3 = State and White or Palette.Mute, BorderSizePixel = 0,
        Children = { Corner(0, 1) },
    }, Track)
    Kit.Toon:Mark(Window, Track, "Switch")
    local Api = { Track = Track, Knob = Knob, Edge = Edge, State = State == true }
    function Api.Press(Down: boolean?)
        Api.Held = Down == true
        if Down then
            Motor.Tween(Knob, {
                Size = UDim2.fromOffset(Key + Match.Stretch, Key), Position = UDim2.new(0, Api.State and OnMove - Match.Stretch or OffX, 0.5, 0),
            }, 0.08, "Quad.Out")
        else
            Motor.Tween(Knob, { Size = UDim2.fromOffset(Key, Key), Position = Rest(Api.State) }, 0.12, "Quad.Out")
        end
    end
    function Api.Set(Enabled: boolean, Animate: boolean)
        local Colors = Window:Theme()
        Api.State = Enabled == true
        Api.Held = false
        local Fill = Api.State and Colors.Accent or Colors.Well
        local Rim = Api.State and not Colors.Toon and Colors.AccentLight or Colors.Line
        local Face = Api.State and White or Colors.Mute
        if Animate == false then
            Motor.Set(Knob, { Position = Rest(Api.State), Size = UDim2.fromOffset(Key, Key), BackgroundColor3 = Face })
            Motor.Set(Track, { BackgroundColor3 = Fill })
            Motor.Set(Edge, { Color = Rim })
        else
            Motor.Tween(Knob, { Position = Rest(Api.State), Size = UDim2.fromOffset(Key, Key) }, 0.26, "Back.Out")
            Motor.Tween(Knob, { BackgroundColor3 = Face }, 0.18, "Quad.Out")
            Motor.Tween(Track, { BackgroundColor3 = Fill }, 0.18, "Quad.Out")
            Motor.Tween(Edge, { Color = Rim }, 0.18, "Quad.Out")
        end
    end
    return Api
end

function Kit.ReleaseOnLift(Window: any, Api: any, Input: any)
    local Held = Window.HeldPresses
    if not Held then
        Held = {}
        Window.HeldPresses = Held
        local function Release(InputEnded: boolean)
            for k, v in pairs(Held) do
                local MouseRelease = v and v.UserInputType == Enum.UserInputType.MouseButton1
                    and InputEnded.UserInputType == Enum.UserInputType.MouseButton1
                if InputEnded == v or MouseRelease then
                    Held[k] = nil
                    if k.Held then k.Press(false) end
                end
            end
        end
        Window:Bind(Services.UserInputService.InputEnded, Release)
        Window:Bind(Services.UserInputService.TouchEnded, Release)
    end
    Held[Api] = Input or true
end

function Kit.StatusLine(Window: any, Card: GuiObject, Title: TextLabel, Description: TextLabel?): { [string]: any }
    local Color = Window:Theme().AccentLight
    local Line = New("Frame", {
        Name = "Status", BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 16), ZIndex = 3,
        Children = {
            New("Frame", { Name = "Dot", BackgroundColor3 = Color, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 6), ZIndex = 3, Children = { Corner(0, 1) } }),
        },
    }, Description and Title.Parent or Card)
    if Description then
        Description.LayoutOrder = 3
    else
        local function Fit()
            Line.Position, Line.Size = UDim2.new(0, Title.Position.X.Offset, 0.5, 2), UDim2.new(Title.Size.X.Scale, Title.Size.X.Offset, 0, 16)
        end
        Title:GetPropertyChangedSignal("Size"):Connect(Fit)
        Fit()
    end
    return { Line = Line, Label = Kit.Plain(Window, "", "Cap", {
        Name = "Label", Color = Color, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 1, 0), Truncate = true, ZIndex = 3, Parent = Line,
    }) }
end

function Kit.ToggleRow(Window: any, Parent: Instance, Options: any)
    local Description = type(Options.Description) == "string" and Options.Description ~= "" and Options.Description or nil
    local Icon = type(Options.Icon) == "string" and Options.Icon ~= "" and Options.Icon or nil
    local Height = Options.Height or (Icon and 58 or 48)
    local Frame, Card = Kit.Card(Window, Parent, {
        Button = true, Name = Options.Name or "Toggle", Height = Height, Auto = Description ~= nil,
        Order = Options.Order, Role = Options.Role, Radius = Options.Radius, Visible = Options.Visible, Size = Options.Size, Position = Options.Position,
    })
    local Left = 16
    if Icon then
        Kit.IconTile(Window, Frame, Icon, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        Left = 62
    end
    local _, TitleLabel, DescriptionLabel = Kit.CardText(Window, Frame, Options.Title, Description, { Left = Left, Right = Options.TextRight or 84, Style = Options.Style, Badges = Options.Badges })
    local Sw = Kit.Switch(Window, Frame, Options.State == true, { Inset = Options.Inset, Compact = Height < 40 })
    local function PaintTitle(Enabled: boolean?, Animate: boolean)
        local Goal = { TextColor3 = Enabled and Window:Theme().Text or Window:Theme().SubText }
        if Animate == false then Motor.Set(TitleLabel, Goal) else Motor.Tween(TitleLabel, Goal, 0.18, "Quad.Out") end
    end
    PaintTitle(Sw.State, false)
    local SetSwitch = Sw.Set
    function Sw.Set(Enabled: boolean, Animate: boolean)
        SetSwitch(Enabled, Animate)
        PaintTitle(Sw.State, Animate)
    end
    Kit.Ripple(Frame)
    Frame.InputBegan:Connect(function(Input: InputObject)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        Sw.Press(true)
        Kit.ReleaseOnLift(Window, Sw, Input)
    end)
    Frame.MouseLeave:Connect(function() if Sw.Held then Sw.Press(false) end end)
    local Row = { Frame = Frame, Card = Card, Switch = Sw, Title = TitleLabel, Desc = DescriptionLabel }
    function Row.SetStatus(Text: string?)
        if Text == Row.Text then return end
        Row.Text = Text
        if Text and not Row.Status then Row.Status = Kit.StatusLine(Window, Frame, TitleLabel, DescriptionLabel) end
        if not Row.Status then return end
        Row.Status.Line.Visible, Row.Status.Label.Text = Text ~= nil, Text or Row.Status.Label.Text
        if not DescriptionLabel then Motor.Tween(TitleLabel, { Position = UDim2.fromOffset(Left, Text and -9 or 0) }, 0.2, "Quint.Out") end
    end
    function Row.SetEnabled(Enabled: any, Animate: boolean)
        local First = Enabled and 0 or 0.5
        local function Go(Object: Instance, Goal: any)
            if Animate == false then Motor.Set(Object, Goal) else Motor.Tween(Object, Goal, 0.2, "Quad.Out") end
        end
        Go(TitleLabel, { TextTransparency = First })
        if DescriptionLabel then Go(DescriptionLabel, { TextTransparency = First }) end
        Go(Sw.Track, { BackgroundTransparency = First })
        Go(Sw.Knob, { BackgroundTransparency = First })
        Go(Sw.Edge, { Transparency = First })
    end
    return Row
end

function Kit:BuildSlider(Window: any, Parent: Instance, Options: { [string]: any })
    local Palette = Window:Theme()
    local Frame, Card = Kit.Card(Window, Parent, { Name = Options.Name or "Slider", Height = 80, Order = Options.Order })
    local Title = Kit.Text(Window, Options.Title, "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -108, 0, 24), Truncate = true, ZIndex = 3, Parent = Frame,
    })
    local ValueBox = New("Frame", {
        Name = "ValueBox", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(60, 28), ZIndex = 3,
        Children = { Corner(9), Stroke(Palette.Line, 0.5, 1) },
    }, Frame)
    local Value = New("TextBox", {
        Name = "Value", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0),
        Font = Enum.Font.GothamBold, Text = Options.Text or "", TextSize = 14, TextColor3 = Palette.AccentLight,
        TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
        ClearTextOnFocus = false, TextEditable = Options.Editable ~= false, ZIndex = 4,
    }, ValueBox)
    local Rim = Stroke(Palette.Line, 0.5, 1)
    Rim.Name = "Edge"
    local Track = New("Frame", {
        Name = "Track", BackgroundColor3 = Palette.Well, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 51),
        Size = UDim2.new(1, -32, 0, 14), ZIndex = 2, Children = { Corner(0, 1), Rim },
    }, Frame)
    local Ratio = math.clamp(Options.Ratio or 0, 0, 1)
    local Fill = New("Frame", {
        Name = "Fill", BorderSizePixel = 0, Size = UDim2.new(Ratio, 0, 1, 0), ZIndex = 3, Children = { Corner(0, 1) },
    }, Track)
    Kit.Tone(Fill, Palette.AccentDark, Palette.Accent, 0)
    local Thumb = New("Frame", {
        Name = "Thumb", BackgroundColor3 = Palette.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(Ratio, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 5, Children = { Corner(0, 1) },
    }, Track)
    local Face = New("Frame", {
        Name = "Face", BackgroundColor3 = White, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), ZIndex = 6, Children = { Corner(0, 1) },
    }, Thumb)
    New("Frame", {
        Name = "Dot", BackgroundColor3 = Palette.AccentLight, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), ZIndex = 7, Children = { Corner(0, 1) },
    }, Face)
    Kit.Toon:Mark(Window, ValueBox:FindFirstChildOfClass("UIStroke"), "Edge")
    Kit.Toon:Mark(Window, Rim, "Edge")
    Kit.Toon:Mark(Window, Thumb, "Ink")
    local Hit = New("TextButton", {
        Name = "HitArea", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 42), ZIndex = 6,
    }, Frame)
    local Api = { Frame = Frame, Card = Card, Title = Title, ValueBox = ValueBox, Value = Value, Track = Track, Fill = Fill, Thumb = Thumb, Hit = Hit }
    local LastValuePulse, ValueTiltDirection = 0, 1
    function Api.SetValueText(Text: any, Animate: boolean?)
        Text = tostring(Text or "")
        if Value.Text == Text then return end
        Value.Text = Text
        if Animate then
            local Now = os.clock()
            if Now - LastValuePulse >= 0.075 then
                LastValuePulse = Now
                Motor.CancelAll(Value)
                Value.TextSize = 17
                Value.Rotation = ValueTiltDirection * 12
                ValueTiltDirection = -ValueTiltDirection
                Motor.Tween(Value, { TextSize = 14, Rotation = 0 }, 0.14, "Quad.Out")
            end
        end
    end
    function Api.Show(Red: any, Animate: boolean?)
        Red = math.clamp(Red, 0, 1)
        if Animate then
            Motor.Tween(Fill, { Size = UDim2.new(Red, 0, 1, 0) }, 0.18, "Quint.Out")
            Motor.Tween(Thumb, { Position = UDim2.new(Red, 0, 0.5, 0) }, 0.18, "Quint.Out")
        else
            Motor.Set(Fill, { Size = UDim2.new(Red, 0, 1, 0) })
            Motor.Set(Thumb, { Position = UDim2.new(Red, 0, 0.5, 0) })
        end
    end
    function Api.Press(Down: boolean?)
        Motor.Tween(Thumb, { Size = Down and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22) }, Down and 0.14 or 0.18, Down and "Back.Out" or "Quad.Out")
    end
    function Api.RatioAt(X: any)
        return math.clamp((X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
    end
    return Hit, Api
end

function Kit:BindSlider(Window: any, Options: { [string]: any }, Hit: any, Api: any)
    local OnInput = Options.OnInput or function() end
    local ActiveInput, ReleaseScroll
    local function Finish(Input: any)
        if not ActiveInput then return end
        local IsMouseRelease = ActiveInput.UserInputType == Enum.UserInputType.MouseButton1
            and Input.UserInputType == Enum.UserInputType.MouseButton1
        local IsTouchRelease = ActiveInput.UserInputType == Enum.UserInputType.Touch
            and Input.UserInputType == Enum.UserInputType.Touch
        if Input ~= ActiveInput and not IsMouseRelease and not IsTouchRelease then return end
        ActiveInput = nil
        if Window.ActiveSlider == Api then Window.ActiveSlider = nil end
        if ReleaseScroll then ReleaseScroll() end
        ReleaseScroll = nil
        Api.Press(false)
        local FinalX = Input.Position.X
        if IsMouseRelease then
            local Passed, Mouse = pcall(function() return Services.UserInputService:GetMouseLocation() end)
            if Passed and Mouse then FinalX = Mouse.X end
        end
        OnInput(Api.RatioAt(FinalX), true)
    end
    local function Begin(Input: any)
        if ActiveInput ~= nil or (Window.ActiveSlider and Window.ActiveSlider ~= Api) then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        ActiveInput = Input
        Window.ActiveSlider = Api
        ReleaseScroll = Kit.HoldScroll(Hit)
        Api.Press(true)
        OnInput(Api.RatioAt(Input.Position.X), false)
    end
    Hit.InputBegan:Connect(Begin)
    function Api.Drag(Input: any)
        if Input == ActiveInput or (ActiveInput.UserInputType == Enum.UserInputType.MouseButton1
            and Input.UserInputType == Enum.UserInputType.MouseMovement) then
            OnInput(Api.RatioAt(Input.Position.X), false)
        end
    end
    Api.Finish = Finish
    if not Window.SliderBound then
        Window.SliderBound = true
        Window:Bind(Services.UserInputService.InputChanged, function(Input: InputObject)
            if Window.ActiveSlider then Window.ActiveSlider.Drag(Input) end
        end)
        Window:Bind(Services.UserInputService.InputEnded, function(Input: InputObject)
            if Window.ActiveSlider then Window.ActiveSlider.Finish(Input) end
        end)
    end
end

function Kit.Slider(Window: any, Parent: Instance, Options: { [string]: any })
    local Hit, Api = Kit:BuildSlider(Window, Parent, Options)
    Kit:BindSlider(Window, Options, Hit, Api)
    return Api
end

local Action = {
    Soft = { Fill = "Tile", Edge = "Line", Text = "AccentLight" },
    Strong = { Fill = "AccentDeep", Edge = "Accent", Text = "Text" },
}

function Kit.ActionButton(Window: any, Parent: Instance, Text: string, Options: { [string]: any }?)
    Options = Options or {}
    local Value = Action[Options.Variant or "Soft"]
    local Palette = Window:Theme()
    local Edge = Stroke(Palette[Value.Edge], 0.6, 1)
    Edge.Name = "Edge"
    local Pad = Options.PadX or 16
    local Button = New("TextButton", {
        Name = Options.Name or "Action", BackgroundColor3 = Palette[Value.Fill], BorderSizePixel = 0, AutoButtonColor = false, Text = Text,
        Font = Enum.Font.GothamBold, TextSize = Options.TextSize or 14, TextColor3 = Palette[Value.Text], LayoutOrder = Options.Order or 0,
        Size = UDim2.fromOffset(Options.Width or 0, Options.Height or 30), AutomaticSize = Options.Width and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
        ZIndex = Options.ZIndex or 5, Children = { Corner(Options.Radius or 10), Edge, New("UIPadding", { PaddingLeft = UDim.new(0, Pad), PaddingRight = UDim.new(0, Pad) }) },
    }, Parent)
    Kit.Toon:Mark(Window, Edge, "Edge")
    if Window.TRegister then Window.TRegister(Button, Text) end
    return Button, Edge
end

return Kit

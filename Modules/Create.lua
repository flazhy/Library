local Library = ...
local ActivePanel, Helpers, Kit, Motor, Theme = Library.ActivePanel, Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local CoreGui, UIS, corner, h, stroke = Library.Shared.CoreGui, Library.Shared.UIS, Library.Shared.corner, Library.Shared.h, Library.Shared.stroke
local RegisterTranslatable, TranslatedText, setActiveTheme, tlabel = Library.Translate.RegisterTranslatable, Library.Translate.TranslatedText, Library.Translate.setActiveTheme, Library.Translate.tlabel
local QuantumOnyx, WindowMT = Library.Window.QuantumOnyx, Library.Window.WindowMT
function QuantumOnyx:CreateWindow(config)
    config = config or {}
    local Window = setmetatable({}, WindowMT)
    Window.Library = self
    Window.Save = self.Save
    Window.RootFolder = config.RootFolder or self.RootFolder or self.Save.FolderName
    Window.Config = config
    Window.Title = config.Title or "Quantum Onyx"
    Window.Subtitle = config.Subtitle or "Untitled"
    Window.Version = config.Version or "v1.0"
    Window.ThemeName = config.Theme or self.ThemeName or "Purple"
    Window.Tabs = {}
    Window.SearchRegistry = {}
    Window.StaticElements = {}
    Window.Favorites = { List = {}, Entries = {} }
    Window.FirstTab = true
    Window.LayoutRefreshRegistry = {}
    Window.ThemeHooks = {}
    Window.UIVisible = true
    Window.Connections = {}
    Window.CleanupHooks = {}
    Window.TLabel = tlabel
    Window.TRegister = RegisterTranslatable
    Window.TSet = TranslatedText
    Window.ActiveFns = {}
    Window.Stats = { actions = 0, started = os.clock() }
    Window.Perf = { fps = 0, ping = 0, frames = 0, last = os.clock(), subs = {}, count = 0, token = 0 }
    Window.DesignW, Window.DesignH, Window.MinW, Window.MinH = 900, 520, 720, 340
    Window.BaseW, Window.BaseH, Window.HeaderH, Window.Pad, Window.MiniW = 900, 520, 60, 16, 480
    Window.ResizeHooks = {}
    Window.PageOwner = setmetatable({}, { __mode = "k" })
    Window.PageBase = setmetatable({}, { __mode = "k" })
    Window.ContentW = Window.BaseW - Window.Pad * 2
    Window.ContentH = Window.BaseH - Window.HeaderH - 8 - Window.Pad
    if config.SaveFile and type(config.SaveFile) == "string" and config.SaveFile ~= "" then
        self.Save:Flush()
        self.Save._fileName = self.Save:GetFileName(config.SaveFile)
        self.Save.Settings = {}
        self.Save:Load()
    else
        self.Save:Load()
    end
    Window.Favorites.List = self.Save:Get("_favorites", {})
    local savedTheme = self.Save:Get("_activeTheme", nil)
    if type(savedTheme) == "string" and self.Themes[savedTheme] then
        Window.ThemeName = savedTheme
    end
    if self.Themes[Window.ThemeName] then
        self.ThemeName = Window.ThemeName
        setActiveTheme(Window.ThemeName)
    end
    local theme = Window:Theme()
    local R = Theme.Radius
    Window.ScreenGui = h("ScreenGui", {
        Name = Helpers.RandomName(), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, CoreGui)
    Helpers.Protect(Window.ScreenGui, CoreGui)
    Window.ScreenGui.Destroying:Connect(function() Window:Cleanup() end)
    Window.UIScaleMin = 0.75
    Window.FitScaleMin = 0.30
    Window.UIScaleMax = 1.80
    Window.UIScaleDefault = 1.0
    Window.DesignScale = tonumber(self.Save:Get("_opt_UIScale", nil)) or Window.UIScaleDefault
    Window.UIScale = h("UIScale", { Scale = 1 })
    Window.Body = h("Frame", {
        Name = "Body", BackgroundColor3 = theme.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(Window.BaseW, Window.BaseH), Active = true,
        Children = { corner(R.Window) },
    }, Window.ScreenGui)
    Kit.tone(Window.Body, theme.BodyLit, theme.Body, 90)
    Window.UIScale.Parent = Window.Body
    Window.BackgroundFolder = config.BackgroundFolder or (Window.RootFolder .. "/Backgrounds")
    Window.DefaultBackground = config.Background
    if config.Background == false then Window.DefaultBackground = "" end
    Window.DefaultBackgroundOpacity = config.BackgroundOpacity
    Window.DefaultFont = config.FontPreset or config.Font
    Window.DefaultLanguage = config.Language
    Window.BackgroundHolder = h("Frame", {
        Name = "BackgroundHolder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 0, ClipsDescendants = true, Visible = false,
        Children = { corner(R.Window) },
    }, Window.Body)
    Window.BackgroundTint = h("Frame", {
        Name = "BackgroundTint", BackgroundColor3 = theme.Body, BackgroundTransparency = 0.5,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2, Children = { corner(R.Window) },
    }, Window.BackgroundHolder)
    Window.BackgroundTexture = h("ImageLabel", {
        Name = "BackgroundTexture", BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
        Size = UDim2.fromScale(1, 1), ZIndex = 1, Image = "rbxassetid://922275274",
        ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(112, 112),
        ImageColor3 = theme.AccentLight, ImageTransparency = 0.94,
        Visible = config.BackgroundTexture ~= false, Children = { corner(R.Window) },
    }, Window.Body)
    Window.TextureEnabled = config.BackgroundTexture ~= false
    self.Notifications:Init()
    Window:UpdateAutoScale()
    Window.TopFrame = h("Frame", {
        Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Window.HeaderH), ZIndex = 5, Active = true,
    }, Window.Body)
    Window.TitleLabel = Kit.plain(Window, Window.Title, "HeaderTitle", {
        Position = UDim2.fromOffset(Window.Pad, 8), Size = UDim2.fromOffset(226, 24), Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
    Window.SubtitleLabel = Kit.plain(Window, "", "HeaderSub", {
        Position = UDim2.fromOffset(Window.Pad, 33), Size = UDim2.fromOffset(226, 17), Rich = true, Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
    Window:SetSubtitle()
    Window.TopBar = h("Frame", {
        Name = "TopBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 7,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
            }),
        },
    }, Window.TopFrame)
    Window.SaveManagerBtn = Window:MakeTopButton("SaveManagerBtn", Kit.Icons.save, 10)
    Window.CreditsBtn = Window:MakeTopButton("CreditsBtn", Kit.Icons.users, 20, false, true)
    Window.SettingsBtn = Window:MakeTopButton("SettingsBtn", Kit.Icons.settings, 30)
    Window.NoticeBtn, Window.NoticeIcon = Window:MakeTopButton("NoticeBtn", Kit.Icons.bell, 40)
    local badgePill = h("Frame", {
        Name = "NoticeBadgePill", BackgroundColor3 = Window:Theme().Bad, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, -2),
        Size = UDim2.fromOffset(16, 12), Visible = false, ZIndex = 9, Children = { corner(0, 1) },
    }, Window.NoticeBtn)
    local noticeBadge = Helpers.label("", {
        Name = "NoticeBadge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBold, TextSize = 10,
        Color = Theme.onColor(Window:Theme().Bad, Window:Theme().Text),
        Align = Enum.TextXAlignment.Center, ZIndex = 10, Parent = badgePill,
    })
    Window.NoticeBadge = noticeBadge
    Window.NoticeBadgePill = badgePill
    local function PaintNoticeBadge()
        local notifications = Window.Library.Notifications
        if not notifications:IsEnabled() then
            badgePill.Visible = false
            noticeBadge.Text = ""
            return
        end
        local unread = notifications:UnreadCount()
        badgePill.Visible = unread > 0
        noticeBadge.Visible = true
        noticeBadge.Text = unread > 9 and "9+" or tostring(unread)
        noticeBadge.TextColor3 = Theme.onColor(Window:Theme().Bad, Window:Theme().Text)
        badgePill.BackgroundColor3 = Window:Theme().Bad
        badgePill.Size = UDim2.fromOffset(unread > 9 and 20 or 16, 12)
        if Window.NoticeIcon then
            Window.NoticeIcon.ImageColor3 = unread > 0 and Window:Theme().Text or Window:Theme().SubText
        end
    end
    Window.NoticeBadgePaint = PaintNoticeBadge
    PaintNoticeBadge()
    Window.Library.Notifications:SubscribeLog(function() PaintNoticeBadge() end)
    h("Frame", { Name = "Spacer", BackgroundTransparency = 1, Size = UDim2.fromOffset(6, 1), LayoutOrder = 90 }, Window.TopBar)
    Window.MinimizeButton, Window.MinimizeIcon = Window:MakeTopButton("MinimizeButton", Kit.Icons.minus, 100, true)
    Window.CloseButton = Window:MakeTopButton("CloseButton", Kit.Icons.close, 101, true)
    Window.StatsPills = h("Frame", {
        Name = "StatsPills", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), Size = UDim2.fromOffset(146, 28), ZIndex = 5,
        Children = { Helpers.listLayout(6, true, Enum.HorizontalAlignment.Left) },
    }, Window.TopFrame)
    local function pill(name, order, text)
        local box = h("Frame", {
            Name = name, BackgroundColor3 = theme.Tile, BorderSizePixel = 0, LayoutOrder = order,
            Size = UDim2.fromOffset(60, 24), Children = { corner(R.Chip), stroke(theme.Line, 0.55, 1) },
        }, Window.StatsPills)
        local label = Helpers.label(text, {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 11, Color = theme.Mute,
            Align = Enum.TextXAlignment.Center, Parent = box,
        })
        box:SetAttribute("PillFor", name)
        return label
    end
    Window.FpsLabel = pill("FpsPill", 1, "- FPS")
    Window.PingLabel = pill("PingPill", 2, "9999 ms")
    Window.StatsPillsGap = 8
    Window.StatsPills.Size = UDim2.fromOffset(60 * 2 + 8, 24)
    Window.FpsLabel.Text = "000 FPS"
    Window.PingLabel.Text = "0000 ms"
    Window.TabContainer = h("Frame", {
        Name = "TabBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), Size = UDim2.fromOffset(380, 40), ZIndex = 5,
    }, Window.TopFrame)
    Window.TabScroll = h("ScrollingFrame", {
        Name = "TabScroll", Active = true, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 6, ClipsDescendants = true,
        Children = { Helpers.padding(0, 6, 0, 6) },
    }, Window.TabContainer)
    Window.TabLayout = h("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
    }, Window.TabScroll)
    Window.TabIndicator = h("Frame", {
        Name = "TabIndicator", BorderSizePixel = 0, ZIndex = 2, Visible = false,
        Size = UDim2.fromScale(1, 1), Children = { corner(R.Tile) },
    })
    Kit.tone(Window.TabIndicator, theme.AccentSoft, theme.AccentDeep, 0)
    Kit.tone(h("Frame", {
        Name = "Bar", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
        Size = UDim2.new(0.4, 0, 0, 2), ZIndex = 3, Children = { corner(0, 1) },
    }, Window.TabIndicator), theme.AccentLight, theme.Accent, 0)
    Window.TabScroll.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            local cur = Window.TabScroll.CanvasPosition
            Motor.Tween(Window.TabScroll, { CanvasPosition = Vector2.new(math.max(0, cur.X - input.Position.Z * 70), 0) }, 0.15, "Quad.Out")
        end
    end)
    Window.MainContainer = h("Frame", {
        Name = "Pages", BackgroundTransparency = 1, Position = UDim2.fromOffset(Window.Pad, Window.HeaderH + 8),
        Size = UDim2.fromOffset(Window.ContentW, Window.ContentH), ZIndex = 2, ClipsDescendants = true,
    }, Window.Body)
    Window.Container = h("Folder", { Name = "Container" }, Window.MainContainer)
    Window.PageCurtain = h("Frame", {
        Name = "PageCurtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false,
        Position = UDim2.fromOffset(0, Window.HeaderH + 4), Size = UDim2.new(1, 0, 1, -Window.HeaderH - 4), ZIndex = 3,
        Children = { corner(R.Window) },
    }, Window.Body)
    Kit.tone(Window.PageCurtain, Theme.mix(theme.BodyLit, theme.Body, 0.12), theme.Body, 90)
    Window.Curtain = h("Frame", {
        Name = "Curtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false, ClipsDescendants = true,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 60, Children = { corner(R.Window) },
    }, Window.Body)
    Kit.tone(Window.Curtain, theme.BodyLit, theme.Body, 90)
    Window:LayoutHeader()
    if not Window.Save:Get("_opt_WinPos", nil) then
        Motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    task.defer(function()
        if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
            Window:LayoutHeader()
        else
            task.delay(0.1, function()
                if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
                    Window:LayoutHeader()
                end
            end)
        end
    end)
    Window.ToggleClose = h("Frame", {
        Name = "ToggleClose", BackgroundColor3 = theme.Card, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0.016, 0, 0.219, 0), Size = UDim2.fromOffset(74, 74), Active = true,
        Children = { corner(0, 1) },
    }, Window.ScreenGui)
    Window.ToggleUIScale = h("UIScale", { Scale = 1 }, Window.ToggleClose)
    Window.ToggleLogo = h("ImageButton", {
        Name = "ToggleLogo", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, 0, 1, 0), AutoButtonColor = false,
        Image = Kit.Logo, Active = true, Children = { corner(0, 1) },
    }, Window.ToggleClose)
    Window.TogglePulseScale = h("UIScale", { Name = "TogglePulseScale", Scale = 1 }, Window.ToggleLogo)
    local geoms = Window.Save
    Window:Bind(Window.Body:GetPropertyChangedSignal("Position"), function()
        geoms.GeomDirty = os.clock()
        if geoms.GeomJob then return end
        geoms.GeomJob = task.delay(2, function()
            geoms.GeomJob = nil
            if Window.Minimized then return end
            local p = Window.Body.Position
            geoms:ElementSave("_opt_WinPos", { x = p.X.Scale, xo = p.X.Offset, y = p.Y.Scale, yo = p.Y.Offset })
        end)
    end)
    local savedPos = Window.Save:Get("_opt_WinPos", nil)
    local restored = false
    if type(savedPos) == "table" and (tonumber(savedPos.x) or tonumber(savedPos.y)) then
        local px = UDim2.new(tonumber(savedPos.x) or 0.5, tonumber(savedPos.xo) or 0, tonumber(savedPos.y) or 0.5, tonumber(savedPos.yo) or 0)
        Window.Body.Position = px
        Window:ClampBody()
        local after = Window.Body.Position
        local area = Window:GetArea()
        local s = math.max(Window.UIScale.Scale, 0.01)
        local hw = Window.Body.Size.X.Offset * s / 2
        local hh = Window.Body.Size.Y.Offset * s / 2
        local cx = area.X * after.X.Scale + after.X.Offset
        local cy = area.Y * after.Y.Scale + after.Y.Offset
        restored = cx > hw and cx < area.X - hw and cy > hh and cy < area.Y - hh
    end
    if not restored then
        Motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    Helpers.MakeDraggable(Window.TopFrame, Window.Body, UIS, function(signal, fn) return Window:Bind(signal, fn) end,
        function() Window:ClampBody() end)
    Window:SetupToggle()
    Window:SetupWindowButtons()
    Window:SetupSearch()
    Window.ActivePanel = ActivePanel.Create(Window)
    Window:BuildDefaultTab()
    Window:SetupOnboarding()
    Window:UpdateAutoScale()
    Window:PresentUI()
    do
        local tries = 0
        local function settle()
            if Window.Destroyed then return end
            tries = tries + 1
            local gui = Window.ScreenGui
            local size = gui and gui.AbsoluteSize or Vector2.new(0, 0)
            if size.X >= 50 and size.Y >= 50 then
                Window:UpdateAutoScale()
                if Window.LayoutHeader then Window:LayoutHeader() end
                Window:ClampBody()
                return
            end
            if tries < 40 then
                task.delay(0.1, settle)
            end
        end
        task.defer(settle)
    end
    do
        local Camera = workspace.CurrentCamera
        local refitQueued = false
        local lastArea
        local function refit()
            if Window.Destroyed then return end
            local area = Window:GetArea()
            if lastArea and math.abs(area.X - lastArea.X) < 0.5 and math.abs(area.Y - lastArea.Y) < 0.5 then return end
            lastArea = area
            local pref = Window.PreferredScale or Window:ScaleFromStored()
            Window:SetUIScalePreview(pref)
            if Window.LayoutHeader then Window:LayoutHeader() end
            Window:ClampBody()
            if Window.GetScaleReadout then
                local label = Window:GetScaleReadout()
                if label then label() end
            end
        end
        local function queueRefit()
            if refitQueued then return end
            refitQueued = true
            task.defer(function()
                refitQueued = false
                refit()
            end)
        end
        if Camera then
            Window:Bind(Camera:GetPropertyChangedSignal("ViewportSize"), queueRefit)
        end
        Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), queueRefit)
        Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
            if Window.LayoutHeader then task.defer(function() Window:LayoutHeader() end) end
        end)
    end
    table.insert(self.Windows, Window)
    return Window
end
QuantumOnyx.Motor = Motor
QuantumOnyx.DestroyGui = function(self)
    for i = #self.Windows, 1, -1 do self.Windows[i]:Destroy() end
end
return QuantumOnyx

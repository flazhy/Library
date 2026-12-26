local Library = ...
local Helpers, Kit, Motor, Notification, SaveSystem, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Notification, Library.SaveSystem, Library.Theme
local CoreGui, LoadRemoteIcons, Players, TextService, corner = Library.Shared.CoreGui, Library.Shared.LoadRemoteIcons, Library.Shared.Players, Library.Shared.TextService, Library.Shared.corner
local h = Library.Shared.h
local CurrentTheme, Themes, setActiveTheme = Library.Translate.CurrentTheme, Library.Translate.Themes, Library.Translate.setActiveTheme
local QuantumOnyx = {}
QuantumOnyx.__index = QuantumOnyx
function QuantumOnyx.new(opts)
    opts = opts or {}
    LoadRemoteIcons()
    local self = setmetatable({}, QuantumOnyx)
    local saveFolder = opts.FolderName or "Quantum Onyx Next"
    self.RootFolder = opts.RootFolder or saveFolder:match("^(.*)/[^/]+$") or saveFolder
    self.Save = SaveSystem.new(saveFolder, Players.LocalPlayer)
    self.Themes = Themes
    self.ThemeName = opts.Theme or "Purple"
    setActiveTheme(self.ThemeName)
    self.Notifications = Notification.new(CoreGui, function(name) return self:ThemeColor(name) end)
    do
        local savedList
        pcall(function() savedList = self.Save:Get("_opt_NoticeList", false) end)
        self.Notifications.Enabled = savedList == true
    end
    self.Windows = {}
    return self
end
function QuantumOnyx:ThemeColor(name)
    local theme = self.Themes[self.ThemeName] or CurrentTheme()
    return theme[name] or theme.Accent
end
function QuantumOnyx:Notify(cfg, extra)
    return self.Notifications:Notify(cfg, extra)
end
function QuantumOnyx:GetNotifications()
    return self.Notifications.Log or {}
end
function QuantumOnyx:ClearNotifications()
    self.Notifications:ClearLog()
end
local WindowMT, TabMT, SectionMT, MenuMT = {}, {}, {}, {}
WindowMT.__index = WindowMT
TabMT.__index = TabMT
SectionMT.__index = SectionMT
MenuMT.__index = MenuMT
function WindowMT:Theme()
    return self.Library.Themes[self.ThemeName] or CurrentTheme()
end
function WindowMT:ThemeColor(name)
    local theme = self:Theme()
    return theme[name] or theme.Accent
end
function WindowMT:IsDeveloperBuild()
    local v = string.lower(tostring(self.Version))
    return v == "developer" or v == "v.developer" or string.find(v, "developer", 1, true) ~= nil
end
function WindowMT:SetSubtitle()
    local th = self:Theme()
    local accent, good, mute = Helpers.ToHex(th.AccentLight), Helpers.ToHex(th.Good), Helpers.ToHex(th.Mute)
    local version = self:IsDeveloperBuild() and "v.Developer" or self.Version
    local day = os.date("%A")
    local withDay = self.SubtitleDay ~= false
    self.SubtitleFull = string.format("%s · %s · %s", self.Subtitle, version, day)
    self.SubtitleShort = string.format("%s · %s", self.Subtitle, version)
    self.SubtitlePlain = withDay and self.SubtitleFull or self.SubtitleShort
    local rich = string.format('<font color="%s">%s</font> <font color="%s">·</font> <font color="%s">%s</font>', accent, self.Subtitle, mute, good, version)
    if withDay then rich = string.format('%s <font color="%s">·</font> <font color="%s">%s</font>', rich, mute, mute, day) end
    self.SubtitleLabel.Text = rich
end
function WindowMT:ApplyTheme(name)
    local to = self.Library.Themes[name]
    if not to then return end
    local from = self:Theme()
    self.ThemeName = name
    self.Library.ThemeName = name
    setActiveTheme(name)
    self.Save:Save("_activeTheme", name)
    if from ~= to then
        Motor.Finish(self.ScreenGui)
        Theme.remap(self.ScreenGui, from, to)
        local toasts = self.Library.Notifications.GUI
        if toasts then Theme.remap(toasts, from, to) end
    end
    self.Library.Notifications:Retheme()
    if self.SubtitleLabel then self:SetSubtitle() end
    for _, fn in ipairs(self.ThemeHooks) do pcall(fn, to) end
    if from ~= to and not self.Lite and self.UIVisible and self.Curtain then
        Motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 0.4
        self.Curtain.Visible = true
        Motor.Tween(self.Curtain, { BackgroundTransparency = 1 }, 0.5, "Sine.Out", function()
            self.Curtain.Visible = false
        end)
    end
end
function WindowMT:RegisterLayoutRefresh(fn)
    table.insert(self.LayoutRefreshRegistry, fn)
end
function WindowMT:RefreshAllLayouts()
    for _, fn in ipairs(self.LayoutRefreshRegistry) do pcall(fn) end
end
function WindowMT:ScheduleRefreshAllLayouts()
    if self._layoutScheduled then return end
    self._layoutScheduled = true
    task.defer(function()
        self._layoutScheduled = false
        self:RefreshAllLayouts()
    end)
end
function WindowMT:UnscaledLayout(size)
    local scale = self.UIScale.Scale
    if scale == 0 then return size end
    return size / scale
end
function WindowMT:GetViewport()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize
    if not vp or vp.X < 50 or vp.Y < 50 then return Vector2.new(1280, 720) end
    return vp
end
function WindowMT:GetArea()
    local vp = self:GetViewport()
    local gui = self.ScreenGui
    local area = gui and gui.AbsoluteSize
    if area and area.X >= 50 and area.Y >= 50 then return area end
    return vp
end
function WindowMT:FitScale()
    local area = self:GetArea()
    return math.min((area.X - 24) / self.BaseW, (area.Y - 24) / self.BaseH)
end
function WindowMT:FitScaleFor(w, hgt)
    local area = self:GetViewport()
    local fitX = math.max(1, area.X - 48) / math.max(w, 1)
    local fitY = math.max(1, area.Y - 48) / math.max(hgt, 1)
    return math.min(fitX, fitY)
end
function WindowMT:ComputeMetrics(pref)
    local area = self:GetArea()
    pref = math.clamp(tonumber(pref) or self.PreferredScale or self.DesignScale or self.UIScaleDefault, self.FitScaleMin, self.UIScaleMax)
    local w, hgt = self.DesignW, self.DesignH
    local fit = self:FitScaleFor(w, hgt)
    local scale = math.min(pref, fit)
    self.FittedScale = fit
    self.RequestedScale = pref
    self.LimitingFit = fit
    if scale + 0.0005 < pref then
        self.ScaleClampedBy = fit
        self.ScaleWanted = pref
    else
        self.ScaleClampedBy = nil
        self.ScaleWanted = nil
    end
    return w, hgt, math.max(scale, 0.05)
end
function WindowMT:AddResizeHook(fn)
    table.insert(self.ResizeHooks, fn)
end
function WindowMT:ApplyMetrics(w, hgt, scale)
    if self.BaseW == w and self.BaseH == hgt and self.CurrentEffectiveScale == scale then return end
    self.BaseW, self.BaseH = w, hgt
    self.ContentW = w - self.Pad * 2
    self.ContentH = hgt - self.HeaderH - 8 - self.Pad
    Motor.CancelAll(self.UIScale)
    self.UIScale.Scale = scale
    self.CurrentEffectiveScale = scale
    if self.ToggleUIScale then self.ToggleUIScale.Scale = math.max(scale, 0.85) end
    local notifRoot = self.Library.Notifications.GUI and self.Library.Notifications.GUI.Parent
    if notifRoot then
        local notifScale = notifRoot:FindFirstChildOfClass("UIScale")
        if not notifScale then
            notifScale = h("UIScale", { Name = "LibraryUIScale" }, notifRoot)
        end
        notifScale.Scale = math.max(scale, 0.8)
    end
    if self.TopFrame then self:LayoutHeader() end
    if self.Body and not self.Minimized then self.Body.Size = UDim2.fromOffset(w, hgt) end
    if self.MainContainer then self.MainContainer.Size = UDim2.fromOffset(self.ContentW, self.ContentH) end
    for _, tab in ipairs(self.Tabs) do tab:LayoutAll() end
    for _, fn in ipairs(self.ResizeHooks) do pcall(fn, w, hgt) end
    self:ClampBody()
    self:SweepStaleOverlays()
    if self.ClampToggle then self.ClampToggle() end
    self:ScheduleRefreshAllLayouts()
end
function WindowMT:SetUIScalePreview(scale)
    local w, hgt, effective = self:ComputeMetrics(scale)
    self:ApplyMetrics(w, hgt, effective)
    return effective
end
function WindowMT:ScaleFromStored()
    local stored = tonumber(self.Save:Get("_opt_UIScale", nil))
    if stored then return math.clamp(stored, self.UIScaleMin, self.UIScaleMax) end
    return self.UIScaleDefault
end
function WindowMT:CommitUIScaleSoon(value)
    local wanted = math.clamp(tonumber(value) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    self.PendingScale = wanted
    if self.CommitScaleJob then return end
    self.CommitScaleJob = task.delay(0.6, function()
        self.CommitScaleJob = nil
        if self.PendingScale == nil then return end
        local v = self.PendingScale
        self.PendingScale = nil
        self:ApplyUIScale(v)
    end)
end
function WindowMT:ApplyUIScale(scale, silent)
    local wanted = math.clamp(tonumber(scale) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    local effective = self:SetUIScalePreview(wanted)
    self.DesignScale = wanted
    self.PreferredScale = wanted
    if not silent then
        self.Save:Save("_opt_UIScale", wanted)
        local wrote = self.Save:Flush()
        if not wrote then warn("[QuantumOnyx] scale could not be written: " .. tostring(self.Save.LastError)) end
    end
    return effective
end
function WindowMT:ReconcileScale()
    self.ReconcileScale = nil
end
function WindowMT:UpdateAutoScale()
    local pref = self:ScaleFromStored()
    self.DesignScale = pref
    self.PreferredScale = pref
    return self:SetUIScalePreview(pref)
end
local TOPBAR_W = 244
local TextMeasureCache, TextMeasureCount = {}, 0
local function measureText(text, size, font)
    local Key = tostring(font) .. "\0" .. tostring(size) .. "\0" .. text
    local Cached = TextMeasureCache[Key]
    if Cached then return Cached end
    local Ok, Bounds = pcall(function() return TextService:GetTextSize(text, size, font, Vector2.new(1000, size + 8)) end)
    local Width = Ok and Bounds and Bounds.X or #text * size * 0.6
    TextMeasureCount = TextMeasureCount + 1
    if TextMeasureCount > 512 then
        table.clear(TextMeasureCache)
        TextMeasureCount = 1
    end
    TextMeasureCache[Key] = Width
    return Width
end
local SUBTITLE_FLOOR = 10
local TAB_H, TAB_PAD, TAB_GAP, TAB_ICON = 34, 14, 7, 16
function WindowMT:TabsContentWidth(room)
    local total, count = 0, 0
    for _, tab in ipairs(self.Tabs or {}) do
        local label = tab.Label
        local textW = label and math.ceil(measureText(label.Text or "", label.TextSize or 15, label.Font)) or 46
        local inner = TAB_PAD * 2 + (tab.Icon and (TAB_ICON + TAB_GAP) or 0) + textW
        total = total + inner + (count > 0 and 6 or 0)
        count = count + 1
    end
    if count == 0 then return math.min(room, 240) end
    total = total + 12
    return math.clamp(total, math.min(120, room), room)
end
function WindowMT:HeaderButtonsWidth()
    local total = 0
    local count = 0
    for _, btn in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn, self.NoticeBtn, self.SearchBarFrame }) do
        if btn and btn.Visible then
            count = count + 1
            total = total + (btn.AbsoluteSize.X > 0 and btn.AbsoluteSize.X or 32)
        end
    end
    return total + math.max(0, count - 1) * 8
end
function WindowMT:LayoutHeader()
    if not (self.TabContainer and self.StatsPills) then return end
    local compact = self.BaseW < 840
    local title, sub = self.TitleLabel, self.SubtitleLabel
    local titleSize, subSize = compact and 18 or 20, compact and 13 or 14
    local lead, maxBlock = self.Pad, compact and 190 or 220
    local full, short = self.SubtitleFull or "", self.SubtitleShort or ""
    title.TextSize = titleSize
    local titleW = measureText(self.Title, titleSize, title.Font)
    local function wide(text, size) return measureText(text, size, sub.Font) end
    local function blockFor(text) return math.clamp(math.ceil(math.max(titleW, wide(text, subSize))) + 6, 120, maxBlock) end
    local block, fit, withDay = blockFor(full), subSize, true
    while fit > subSize - 2 and wide(full, fit) > block - 4 do fit = fit - (1) end
    if wide(full, fit) > block - 4 then
        withDay = false
        block, fit = blockFor(short), subSize
        while fit > SUBTITLE_FLOOR and wide(short, fit) > block - 4 do fit = fit - (1) end
    end
    if withDay ~= (self.SubtitleDay ~= false) then
        self.SubtitleDay = withDay
        self:SetSubtitle()
    end
    sub.TextSize = fit
    title.Size = UDim2.fromOffset(block, 24)
    sub.Size = UDim2.fromOffset(block, 17)
    local titleW = math.max(titleW, math.ceil(measureText(self.Title, titleSize, title.Font)))
    local hardX = lead + math.min(titleW, block) + 16
    local x = lead + block + 24
    local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
    if self.CreditsBtn then self.CreditsBtn.Visible = true end
    if self.SaveManagerBtn then self.SaveManagerBtn.Visible = true end
    local barW = self:HeaderButtonsWidth()
    if barW <= 0 then barW = TOPBAR_W end
    if self.TopBar and self.TopBar.AbsoluteSize.X > 0 then
        barW = math.max(barW, self.TopBar.AbsoluteSize.X / scale)
    end
    barW = barW + 20 + 8
    local rightEdge = self.BaseW - 12 - barW
    local need = self:TabsContentWidth(rightEdge - x)
    if need > (rightEdge - x) then
        local reclaim = math.min(need - (rightEdge - x), math.max(0, block - 168))
        x = math.max(hardX, x - reclaim)
    end
    local room = math.max(0, rightEdge - x)
    local width = math.min(need, room)
    self.TabX, self.TabW = x, width
    self.TabContainer.Position = UDim2.new(0, x, 0.5, 0)
    local goal = UDim2.fromOffset(width, 40)
    if self.TabSized and not self.Minimized and not self.Lite then
        local current = self.TabContainer.Size.X.Offset
        if math.abs(current - width) >= 2 then
            Motor.Tween(self.TabContainer, { Size = goal }, 0.22, "Quint.Out")
        elseif current ~= width then
            self.TabContainer.Size = goal
        end
    else
        Motor.CancelAll(self.TabContainer)
        self.TabContainer.Size = goal
        self.TabSized = true
    end
    self.StatsPills.Position = UDim2.new(0, x, 0.5, 0)
    self.SearchX = x
    self.SearchW = math.max(160, width)
    if self.TabScroll then
        local sc2 = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local canvas = self.TabScroll.AbsoluteCanvasSize.X / sc2
        if canvas > 0 and canvas <= self.SearchW + 1 and math.abs(self.TabScroll.CanvasPosition.X) > 0.5 then
            Motor.CancelAll(self.TabScroll)
            self.TabScroll.CanvasPosition = Vector2.new(0, 0)
        end
    end
    if self.SearchField then
        self.SearchField.Position = UDim2.new(0, self.SearchX, 0.5, 0)
        self.SearchField.Size = UDim2.fromOffset(self.SearchW, 40)
        if self.SearchBarFrame and self.StatsPills then self:RefreshHeader() end
    end
    if not self.Minimized then
        local mini = math.min(self.BaseW, math.max(420, x + 132 + 84 + 12))
        if mini ~= self.MiniW then self.MiniW = mini end
    end
end
function WindowMT:ResetPosition(silent)
    if self.Save then self.Save:Remove("_opt_WinPos") end
    if self.Body then
        pcall(Motor.CancelAll, self.Body)
        self.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    if not silent and self.Library and self.Library.Notify then
        self.Library:Notify({ Title = "Window Centred", Description = "Saved position cleared", Type = "info" }, { Time = 2 })
    end
end
function WindowMT:LayoutMinBar()
    if not (self.TopBar and self.StatsPills and self.TitleLabel) then return end
    self:RefreshHeader()
    local titleW = math.ceil(measureText(self.Title or "", self.TitleLabel.TextSize, self.TitleLabel.Font))
    if self.SubtitleLabel then
        local subW = math.ceil(measureText(self.SubtitleLabel.Text or "", self.SubtitleLabel.TextSize, self.SubtitleLabel.Font))
        titleW = math.max(titleW, subW)
    end
    titleW = math.clamp(titleW, 80, 236)
    local lead = self.Pad
    local pillsW = 132
    if self.FitPills then self.FitPills() end
    if self.StatsPills and self.StatsPills.Size.X.Offset > 0 then
        pillsW = self.StatsPills.Size.X.Offset
    end
    local visible = 0
    for _, btn in ipairs({ self.MinimizeButton, self.CloseButton }) do
        if btn and btn.Visible then visible = visible + 1 end
    end
    local barW = visible > 0 and (visible * 32 + (visible - 1) * 8 + 14) or 14
    if self.SearchBarFrame then self.SearchBarFrame.Visible = false end
    for _, btn in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn }) do
        if btn then btn.Visible = false end
    end
    if self.SubtitleLabel and self.TitleLabel then
        self.TitleLabel.Size = UDim2.fromOffset(math.min(titleW, 236), 24)
        self.SubtitleLabel.Size = UDim2.fromOffset(math.min(titleW, 236), 17)
    end
    self.StatsPills.Visible = true
    self.StatsPills.Position = UDim2.new(1, -(barW + pillsW + 14), 0, 29)
    self.MiniW = math.floor(lead + titleW + 18 + pillsW + 14 + barW + 10)
end
function WindowMT:SweepStaleOverlays()
    local body = self.Body
    if not body then return end
    for _, child in ipairs(body:GetChildren()) do
        local name = child.Name
        if name == "Curtain" or name == "PageCurtain" or name == "AvatarIntro" then
            if child.Visible and child.BackgroundTransparency >= 0.99 and name ~= "AvatarIntro" then
                child.Visible = false
            end
        end
    end
    for _, name in ipairs({ "Curtain", "PageCurtain" }) do
        local node = body:FindFirstChild(name)
        if node then node.Active = false end
    end
end
function WindowMT:ClampBody()
    local body = self.Body
    if not body or not body.Parent then return end
    local vp = self:GetViewport()
    local s = self.UIScale.Scale
    local pos = body.Position
    local hw, hh = body.Size.X.Offset * s / 2, body.Size.Y.Offset * s / 2
    local cx = vp.X * pos.X.Scale + pos.X.Offset
    local cy = vp.Y * pos.Y.Scale + pos.Y.Offset
    local LeftEdge, RightEdge = hw + 12, vp.X - hw - 12
    local nx = LeftEdge <= RightEdge and math.clamp(cx, LeftEdge, RightEdge) or vp.X / 2
    local ny = math.clamp(cy, hh, math.max(hh, vp.Y - 48 + hh))
    if nx ~= cx or ny ~= cy then
        body.Position = UDim2.new(pos.X.Scale, pos.X.Offset + (nx - cx), pos.Y.Scale, pos.Y.Offset + (ny - cy))
    end
end
function WindowMT:MakeTopButton(name, icon, order, bare, ripple)
    local theme = self:Theme()
    local btn = h("TextButton", {
        Name = name, BackgroundColor3 = theme.Tile, BackgroundTransparency = bare and 1 or 0, BorderSizePixel = 0,
        AutoButtonColor = false, Text = "", LayoutOrder = order or 0, Size = UDim2.fromOffset(32, 32),
        Children = { corner(Theme.Radius.Tile) },
    }, self.TopBar)
    local ico = Kit.icon(btn, icon, 16, theme.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    if ripple then Kit.ripple(btn) end
    return btn, ico
end
function WindowMT:MakeOverlay(titleText, iconId, dialogW, dialogH, onClose, build, subText, o)
    o = o or {}
    local theme = self:Theme()
    local HEAD = 72
    local Blocker = h("TextButton", {
        Name = "OverlayBlocker", Visible = false, Active = true, AutoButtonColor = false, Text = "", BackgroundTransparency = 0.45,
        BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 20,
        Children = { corner(Theme.Radius.Window) },
    }, self.Body)
    local function maxW()
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local viewportW = math.max(240, (self:GetViewport().X - 32) / scale)
        return math.min(dialogW, math.max(self.BaseW - 32, 280), viewportW)
    end
    local function maxH()
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local viewportH = math.max(240, (self:GetViewport().Y - 32) / scale)
        return math.min(dialogH, math.max(self.BaseH - 24, 240), viewportH)
    end
    local Dialog = h("Frame", {
        Name = "Overlay", Visible = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BorderSizePixel = 0,
        Size = UDim2.new(0, maxW(), 0, maxH()), ZIndex = 21,
        Children = { corner(Theme.Radius.Window) },
    }, self.Body)
    Kit.tone(Dialog, theme.BodyLit, theme.Body, 90)
    local Pop = h("UIScale", { Name = "Pop", Scale = 1 }, Dialog)
    Kit.iconTile(self, Dialog, iconId, 40, { Position = UDim2.fromOffset(20, 16) }).ZIndex = 22
    Kit.text(self, titleText, "DialogTitle", {
        Position = UDim2.fromOffset(72, subText and 15 or 25), Size = UDim2.new(1, -128, 0, 24), Truncate = true,
        ZIndex = 22, Parent = Dialog,
    })
    if subText then
        Kit.text(self, subText, "DialogSub", {
            Position = UDim2.fromOffset(72, 39), Size = UDim2.new(1, -128, 0, 16), Truncate = true,
            ZIndex = 22, Parent = Dialog,
        })
    end
    h("Frame", {
        Name = "Divider", BackgroundColor3 = theme.Line, BackgroundTransparency = 0.45, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 1), ZIndex = 22,
    }, Dialog)
    local Scroll = h("ScrollingFrame", {
        Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        Position = UDim2.fromOffset(0, HEAD + 1), Size = UDim2.new(1, 0, 1, -(HEAD + 1)), ZIndex = 22,
        ScrollBarThickness = o.HideScrollBar == true and 0 or 3,
        ScrollBarImageColor3 = theme.Line, ScrollBarImageTransparency = o.HideScrollBar == true and 1 or 0.2,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        Children = {
            Helpers.listLayout(10, false, Enum.HorizontalAlignment.Center),
            Helpers.padding(16, 20, 20, 20),
        },
    }, Dialog)
    local CloseBtn = h("TextButton", {
        Name = "CloseBtn", BackgroundColor3 = theme.Tile, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 21), Size = UDim2.fromOffset(30, 30), ZIndex = 23,
        Children = { corner(Theme.Radius.Chip) },
    }, Dialog)
    Kit.icon(CloseBtn, Kit.Icons.close, 14, theme.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 24,
    })
    if o.Ripple then Kit.ripple(CloseBtn) end
    local isOpen = false
    local built = build == nil
    local function startH() return math.min(o.StartH or math.huge, maxH()) end
    local goalH, fitted, FittedSize, FitQueued = startH(), false, nil, false
    local layout = Scroll:FindFirstChildOfClass("UIListLayout")
    local function contentHeight()
        local ratio = math.max(self.UIScale.Scale, 0.01)
        local abs, off = Dialog.AbsoluteSize.Y, Dialog.Size.Y.Offset
        if abs > 0 and off > 0 then ratio = abs / off end
        return layout.AbsoluteContentSize.Y / ratio
    end
    local function fit()
        local content = contentHeight()
        if content <= 0 then return end
        goalH = math.clamp(math.ceil(content) + HEAD + 1 + 16 + 20 + 2, math.min(maxH(), o.MinH or 280), maxH())
        local goal = UDim2.new(0, maxW(), 0, goalH)
        if fitted and FittedSize == goal then return end
        if fitted and isOpen then
            Motor.Tween(Dialog, { Size = goal }, 0.22, "Quint.Out")
        else
            Dialog.Size = goal
        end
        fitted = true
        FittedSize = goal
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if FitQueued then return end
        FitQueued = true
        task.defer(function()
            FitQueued = false
            if layout.Parent then fit() end
        end)
    end)
    self:AddResizeHook(function()
        Motor.CancelAll(Dialog)
        if not isOpen then
            Blocker.Visible = false
            Dialog.Visible = false
        end
        if fitted then
            fit()
        else
            goalH = startH()
            Dialog.Size = UDim2.new(0, maxW(), 0, goalH)
        end
    end)
    local function viewportDialogPosition(yOffset)
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        if o.InsideBody and self.Body then
            local bodySize = self.Body.AbsoluteSize
            local bodyWidth, bodyHeight = bodySize.X / scale, bodySize.Y / scale
            local dialogWidth, dialogHeight = Dialog.Size.X.Offset, Dialog.Size.Y.Offset
            local MinX, MaxX = math.min(dialogWidth / 2 + 12, bodyWidth / 2), math.max(bodyWidth - dialogWidth / 2 - 12, bodyWidth / 2)
            local MinY, MaxY = math.min(dialogHeight / 2 + 12, bodyHeight / 2), math.max(bodyHeight - dialogHeight / 2 - 12, bodyHeight / 2)
            return UDim2.fromOffset(
                math.clamp(bodyWidth / 2, MinX, MaxX),
                math.clamp(bodyHeight / 2 + (yOffset or 0), MinY, MaxY))
        end
        local viewport = self:GetViewport()
        local bodyPosition = self.Body and self.Body.AbsolutePosition or Vector2.new(0, 0)
        local width = Dialog.Size.X.Offset * scale
        local height = Dialog.Size.Y.Offset * scale
        local centerX = math.clamp(viewport.X / 2, math.min(width / 2 + 12, viewport.X / 2), math.max(viewport.X - width / 2 - 12, viewport.X / 2))
        local centerY = math.clamp(viewport.Y / 2, math.min(height / 2 + 12, viewport.Y / 2), math.max(viewport.Y - height / 2 - 12, viewport.Y / 2))
        return UDim2.fromOffset((centerX - bodyPosition.X) / scale, (centerY - bodyPosition.Y) / scale + (yOffset or 0))
    end
    local function Open()
        if not built then
            built = true
            build(Scroll)
        end
        isOpen = true
        if self.Body and not self.Minimized then self.Body.ClipsDescendants = false end
        Motor.CancelAll(Dialog)
        Motor.CancelAll(Pop)
        Dialog.Size = UDim2.new(0, maxW(), 0, goalH)
        Blocker.Position = UDim2.new(0, 0, 0, 0)
        Blocker.Size = UDim2.new(1, 0, 1, 0)
        Blocker.BackgroundTransparency = 1
        Blocker.Visible = true
        Dialog.Visible = true
        local targetPosition = viewportDialogPosition(0)
        Dialog.Position = viewportDialogPosition(14)
        Pop.Scale = 0.94
        Motor.Tween(Blocker, { BackgroundTransparency = 0.45 }, 0.24, "Quad.Out")
        Motor.Tween(Dialog, { Position = targetPosition }, 0.34, "Quint.Out")
        Motor.Tween(Pop, { Scale = 1 }, 0.4, "Back.Out")
    end
    local function Close()
        if not isOpen then
            if Blocker.Visible then
                Motor.CancelAll(Dialog)
                Motor.CancelAll(Pop)
                Blocker.BackgroundTransparency = 1
                Blocker.Visible = false
                Dialog.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                Pop.Scale = 1
            end
            return
        end
        isOpen = false
        Motor.CancelAll(Dialog)
        Motor.CancelAll(Pop)
        Motor.Tween(Blocker, { BackgroundTransparency = 1 }, 0.2, "Quad.In")
        Motor.Tween(Pop, { Scale = 0.96 }, 0.2, "Quad.In")
        Motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 10) }, 0.2, "Quad.In", function()
            if not isOpen then
                Dialog.Visible = false
                Blocker.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                Pop.Scale = 1
                if onClose then onClose() end
            end
        end)
    end
    local function IsOpen() return isOpen end
    CloseBtn.Activated:Connect(Close)
    Blocker.Activated:Connect(Close)
    return Dialog, Scroll, Blocker, Open, Close, IsOpen, CloseBtn
end
function WindowMT:MakeLazyOverlay(...)
    local args = table.pack(...)
    local real
    local function Open()
        if not real then real = table.pack(self:MakeOverlay(table.unpack(args, 1, args.n))) end
        real[4]()
    end
    local function Close()
        if real then real[5]() end
    end
    local function IsOpen()
        return real ~= nil and real[6]() == true
    end
    return nil, nil, nil, Open, Close, IsOpen, nil
end
function WindowMT:IsTabActive(Entry)
    return self.SearchActiveFrame ~= nil and self.PageOwner[self.SearchActiveFrame] == Entry
end
function WindowMT:PaintTab(entry, active, instant, duration)
    local th = self:Theme()
    local state = active and "active" or "idle"
    if entry.Shown == state and not instant then return end
    entry.Shown = state
    local goal = { TextColor3 = active and th.Text or th.SubText }
    local buttonGoal = {
        BackgroundColor3 = active and th.AccentSoft or th.Card,
        BackgroundTransparency = active and 0.62 or 1,
    }
    if instant then
        Motor.Set(entry.Label, goal)
        Motor.Set(entry.Button, buttonGoal)
    else
        Motor.Tween(entry.Label, goal, duration or 0.14, "Quad.Out")
        Motor.Tween(entry.Button, buttonGoal, duration or 0.14, "Quad.Out")
    end
    entry.Button.ZIndex = active and 3 or 4
end
function WindowMT:MoveIndicator(btn, instant)
    local ind = self.TabIndicator
    if not ind or not btn then return end
    local holder = btn:FindFirstChild("Rail") or btn
    local old = ind.Parent
    local oldBtn = old and old.Name == "Rail" and old.Parent or old
    local scale = math.max(self.UIScale.Scale, 0.01)
    local fromX, fromW
    if not instant and old and old ~= holder and oldBtn and oldBtn:IsA("GuiObject") then
        local src = (Motor.IsTweening(ind) and ind.AbsoluteSize.X > 1) and ind or oldBtn
        fromX = (src.AbsolutePosition.X - btn.AbsolutePosition.X) / scale
        fromW = src.AbsoluteSize.X / scale
    end
    Motor.CancelAll(ind)
    ind.Parent = holder
    ind.Visible = true
    if fromX and fromW and fromW > 0 then
        ind.Position = UDim2.new(0, fromX, 0, 0)
        ind.Size = UDim2.new(0, fromW, 1, 0)
        Motor.Tween(ind, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0) }, 0.3, "Quint.Out")
    else
        ind.Position = UDim2.new(0, 0, 0, 0)
        ind.Size = UDim2.new(1, 0, 1, 0)
    end
end
function WindowMT:RevealTab(tabButton, instant)
    local bar = self.TabScroll
    if not bar or not tabButton then return end
    pcall(function()
        local sc = math.max(self.UIScale.Scale, 0.01)
        local pad = 0
        local padding = bar:FindFirstChildOfClass("UIPadding")
        if padding then
            pad = (padding.PaddingLeft.Offset + padding.PaddingRight.Offset) * sc
        end
        local view = (bar.AbsoluteSize.X - pad) / sc
        local content = bar.AbsoluteCanvasSize.X / sc
        if content <= 0 or view <= 0 then return end
        if content <= view + 1 then
            if math.abs(bar.CanvasPosition.X) > 0.5 then
                Motor.CancelAll(bar)
                if instant then
                    bar.CanvasPosition = Vector2.new(0, 0)
                else
                    Motor.Tween(bar, { CanvasPosition = Vector2.new(0, 0) }, 0.18, "Quad.Out")
                end
            end
            return
        end
        local cur = bar.CanvasPosition.X
        local maxScroll = math.max(0, content - view)
        local left = (tabButton.AbsolutePosition.X - bar.AbsolutePosition.X) / sc + cur
        local right = left + (tabButton.AbsoluteSize.X / sc)
        local margin = math.min(10, math.max(0, (view - (right - left)) / 2))
        local start = math.clamp(left - margin, 0, maxScroll)
        local finish = math.clamp(right + margin - view, 0, maxScroll)
        if left >= cur + 1 and right <= cur + view - 1 then return end
        local target
        if right > cur + view - 1 then
            target = finish
            if start > target then target = start end
        elseif left < cur + 1 then
            target = start
            if finish < target then target = finish end
        end
        if target == nil then return end
        if math.abs(target - cur) < 0.5 then return end
        Motor.CancelAll(bar)
        if instant then
            bar.CanvasPosition = Vector2.new(target, 0)
        else
            Motor.Tween(bar, { CanvasPosition = Vector2.new(target, 0) }, 0.2, "Quad.Out")
        end
    end)
end
function WindowMT:FadePage()
    local curtain = self.PageCurtain
    if not curtain then return end
    Motor.CancelAll(curtain)
    curtain.BackgroundTransparency = 0.1
    curtain.Visible = true
    Motor.Tween(curtain, { BackgroundTransparency = 1 }, 0.24, "Sine.Out", function() curtain.Visible = false end)
end
function WindowMT:PageOrder(page)
    local owner = self.PageOwner[page]
    if not owner then return 0 end
    for i, tab in ipairs(self.Tabs) do
        if tab == owner then return i end
    end
    return 0
end
function WindowMT:HideAllPages()
    for _, tab in ipairs(self.Tabs) do tab.ScrollFrame.Visible = false end
    self.SearchActiveFrame = nil
end
function WindowMT:HideOtherPages(keep)
    for _, tab in ipairs(self.Tabs) do
        if tab.ScrollFrame ~= keep then tab.ScrollFrame.Visible = false end
    end
end
function WindowMT:ActivateScroll(page, tabButton, _, skipAnim)
    if not skipAnim and self.SearchActiveFrame == page and page.Visible then return end
    local target = self.PageOwner[page]
    if not target then
        for _, v in ipairs(self.Tabs) do
            if v.Button == tabButton then target = v break end
        end
    end
    local prevPage = self.SearchActiveFrame
    local prev = prevPage and self.PageOwner[prevPage]
    local TargetRoot, PrevRoot = target, prev
    if prevPage ~= page and self.OpenDropdown then self.OpenDropdown() end
    if prevPage and prevPage ~= page then prevPage.Visible = false end
    self:HideOtherPages(page, TargetRoot)
    if prev and prev ~= target then
        if PrevRoot ~= TargetRoot and PrevRoot then
            self:PaintTab(PrevRoot, false, skipAnim)
            if self.OnPageHidden then pcall(self.OnPageHidden, self, PrevRoot) end
        end
    end
    if TargetRoot then
        self:PaintTab(TargetRoot, true, skipAnim)
        TargetRoot.LastPage = page
    end
    self:MoveIndicator(tabButton, skipAnim)
    local base = self.PageBase[page] or 0
    Motor.CancelAll(page)
    page.Position = UDim2.new(0, 0, 0, base)
    page.Visible = true
    if not skipAnim and not self.Lite and prevPage and prevPage ~= page then
        page.Position = UDim2.new(0, self:PageOrder(page) < self:PageOrder(prevPage) and -20 or 20, 0, base)
        Motor.Tween(page, { Position = UDim2.new(0, 0, 0, base) }, 0.34, "Quint.Out")
        self:FadePage()
    end
    self:RevealTab(tabButton, skipAnim)
    self.SearchActiveFrame = page
    if self.OnPageShown and PrevRoot ~= TargetRoot then pcall(self.OnPageShown, self, TargetRoot) end
end
function WindowMT:OpenPage(page, button)
    if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
    if self.SearchMode then
        self:ActivateScroll(page, button)
        self.PreSearchFrame = page
        self:RefreshSectionVisibility()
    else
        if self.SearchBox.Text ~= "" then self.SearchBox.Text = "" end
        self:ActivateScroll(page, button)
    end
end
return {
    MenuMT = MenuMT,
    QuantumOnyx = QuantumOnyx,
    SectionMT = SectionMT,
    TAB_GAP = TAB_GAP,
    TAB_H = TAB_H,
    TAB_ICON = TAB_ICON,
    TAB_PAD = TAB_PAD,
    TabMT = TabMT,
    WindowMT = WindowMT,
    measureText = measureText,
}

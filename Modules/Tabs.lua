local Library = ...
local Helpers, Home, Kit, Motor, Theme = Library.Helpers, Library.Home, Library.Kit, Library.Motor, Library.Theme
local Dummy, IconMapping, LoadRemoteIcons, PendingSectionIcons, RemoteIconMapping = Library.Shared.Dummy, Library.Shared.IconMapping, Library.Shared.LoadRemoteIcons, Library.Shared.PendingSectionIcons, Library.Shared.RemoteIconMapping
local WHITE, checkCondition, corner, h, stroke = Library.Shared.WHITE, Library.Shared.checkCondition, Library.Shared.corner, Library.Shared.h, Library.Shared.stroke
local TranslatedText, tlabel = Library.Translate.TranslatedText, Library.Translate.tlabel
local MenuMT, SectionMT, TAB_GAP, TAB_H, TAB_ICON = Library.Window.MenuMT, Library.Window.SectionMT, Library.Window.TAB_GAP, Library.Window.TAB_H, Library.Window.TAB_ICON
local TAB_PAD, TabMT, WindowMT, measureText = Library.Window.TAB_PAD, Library.Window.TabMT, Library.Window.WindowMT, Library.Window.measureText
local dialogButton = Library.Header.dialogButton
function WindowMT:BuildDefaultTab()
    self.HomeTab = Home.Build(self)
    if self.SearchActiveFrame == self.HomeTab.ScrollFrame and self.OnPageShown then
        self:OnPageShown(self.HomeTab)
    end
end
function WindowMT:SetupOnboarding()
    local save, config = self.Save, self.Config
    local log = type(config.UpdateLog) == "table" and config.UpdateLog or nil
    local logVersion = log and tostring(log.Version or self.Version) or nil
    local notes = {}
    if log then
        if type(log.Notes) == "string" and log.Notes ~= "" then notes[1] = log.Notes
        elseif type(log.Notes) == "table" then
            for _, note in ipairs(log.Notes) do
                if type(note) == "string" and note ~= "" then notes[#notes + 1] = note end
            end
        end
    end
    local function needsLog()
        return logVersion ~= nil and #notes > 0 and save:Get("_seenUpdateVersion") ~= logVersion
    end
    local function text(scroll, message, order)
        Kit.text(self, message, "Body", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
            VAlign = Enum.TextYAlignment.Top, LayoutOrder = order, ZIndex = 23, Parent = scroll,
        })
    end
    local function button(scroll, name, caption, order, fn, quiet)
        local btn = dialogButton(self, scroll, caption, {
            Name = name, Kind = quiet and "quiet" or "primary", Size = UDim2.new(1, 0, 0, 40), Order = order,
        })
        btn.Activated:Connect(fn)
    end
    local OpenPrompt, ClosePrompt, PromptOpen
    local OpenTutorial, CloseTutorial, TutorialOpen
    local OpenLog, CloseLog, LogOpen
    local choice, flowActive, queued = nil, false, false
    local function showLogOrFinish()
        if self.Cleaned then flowActive = false; return end
        if needsLog() then OpenLog() else flowActive = false end
    end
    local function markTutorialSeen()
        if save:Get("_tutorialSeen") ~= true then
            save:Save("_tutorialSeen", true)
            save:Flush()
        end
    end
    local function buildPrompt(scroll)
        text(scroll, "Would you like a quick guide to the interface? You can skip it and start using the UI now.", 1)
        button(scroll, "StartTutorial", "Show Tutorial", 2, function()
            if not PromptOpen() then return end
            choice = "tutorial"
            markTutorialSeen()
            ClosePrompt()
        end)
        button(scroll, "SkipTutorial", "Skip", 3, function()
            if not PromptOpen() then return end
            choice = "skip"
            markTutorialSeen()
            ClosePrompt()
        end, true)
    end
    local function promptClosed()
        if self.Cleaned then flowActive = false; return end
        markTutorialSeen()
        if choice == "tutorial" then OpenTutorial() else showLogOrFinish() end
    end
    local guide, guideBlocker, guideArrow, guideMessage, guideStep, guideNext
    local guideIndex = 0
    local guideConnections = {}
    local function clearGuideConnections()
        for _, connection in ipairs(guideConnections) do connection:Disconnect() end
        guideConnections = {}
    end
    table.insert(self.CleanupHooks, clearGuideConnections)
    local steps = {
        { Target = function() return self.HomeTab.Button end, Text = "Use these tabs to switch pages. Sections are arranged side by side." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("Pinned", true) end, Text = "Pinned controls appear here. Hover to pin, or double-tap a control on touch devices." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("QuickRow", true) end, Text = "Use controls like these by tapping them. Other pages can include sliders, dropdowns and more." },
        { Target = function() return self.SettingsBtn end, Text = "Open Settings here to change the theme, language, scale and performance mode." },
        { Target = function() return self.SaveManagerBtn end, Text = "Use Save Manager to create, load and share your settings." },
    }
    local function positionGuide()
        if not guide or not guide.Visible or self.Cleaned then return end
        local target = steps[guideIndex].Target()
        local scale = math.max(self.UIScale.Scale, 0.01)
        local bw, bh = self.BaseW, self.BaseH
        local x, y = bw / 2, 48
        if target and target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0 then
            x = (target.AbsolutePosition.X - self.Body.AbsolutePosition.X + target.AbsoluteSize.X / 2) / scale
            y = (target.AbsolutePosition.Y - self.Body.AbsolutePosition.Y + target.AbsoluteSize.Y / 2) / scale
        end
        x, y = math.clamp(x, 15, bw - 15), math.clamp(y, 15, bh - 15)
        local width, height = math.min(340, bw - 24), 150
        local below = y < bh / 2
        local cardY = below and math.min(y + 42, bh - height - 10) or math.max(y - height - 42, 10)
        local cardX = math.clamp(x - width / 2, 10, bw - width - 10)
        guide.Size = UDim2.fromOffset(width, height)
        guide.Position = UDim2.fromOffset(cardX, cardY)
        guideArrow.Position = UDim2.fromOffset(x - 16, below and math.max(y + 6, cardY - 31) or math.min(y - 37, cardY + height))
        guideArrow.Text = below and "↑" or "↓"
    end
    local function closeGuide()
        clearGuideConnections()
        if guide then guide.Visible = false; guideBlocker.Visible = false; guideArrow.Visible = false end
        showLogOrFinish()
    end
    local function showStep()
        TranslatedText(guideMessage, steps[guideIndex].Text)
        TranslatedText(guideStep, "Step " .. guideIndex .. " of " .. #steps)
        clearGuideConnections()
        local function watch(object, property)
            if object then guideConnections[#guideConnections + 1] = object:GetPropertyChangedSignal(property):Connect(positionGuide) end
        end
        local target = steps[guideIndex].Target()
        watch(target, "AbsolutePosition")
        watch(target, "AbsoluteSize")
        watch(self.Body, "AbsolutePosition")
        watch(self.Body, "AbsoluteSize")
        watch(self.UIScale, "Scale")
        positionGuide()
    end
    OpenTutorial = function()
        if not guide then
            local theme = self:Theme()
            guideBlocker = h("TextButton", {
                Name = "TutorialBlocker", Visible = false, Active = true, AutoButtonColor = false,
                Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
                BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20,
                Children = { corner(Theme.Radius.Window) },
            }, self.Body)
            guideArrow = h("TextLabel", {
                Name = "TutorialArrow", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.fromOffset(32, 32), Font = Enum.Font.GothamBold, TextSize = 28,
                TextColor3 = theme.Accent, Text = "↑", ZIndex = 23,
            }, self.Body)
            guide = h("Frame", {
                Name = "TutorialDialog", Visible = false, Active = true, BorderSizePixel = 0,
                BackgroundColor3 = theme.BodyLit, Size = UDim2.fromOffset(340, 150), ZIndex = 21,
                Children = { corner(Theme.Radius.Window) },
            }, self.Body)
            guideStep = Kit.text(self, "Step 1 of 5", "DialogSub", {
                Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 18), ZIndex = 22, Parent = guide,
            })
            guideMessage = Kit.text(self, "", "Body", {
                Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 58),
                Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 22, Parent = guide,
            })
            guideNext = dialogButton(self, guide, "Understand", {
                Name = "UnderstandTutorial", Kind = "primary", Position = UDim2.new(0, 16, 1, -48),
                Size = UDim2.new(1, -32, 0, 36),
            })
            guideNext.Parent.ZIndex = 22
            guideNext.Parent.Face.ZIndex = 23
            guideNext.ZIndex = 24
            guideNext.Activated:Connect(function()
                if not guide.Visible then return end
                if guideIndex >= #steps then closeGuide() else guideIndex = guideIndex + (1); showStep() end
            end)
        end
        if not self:IsTabActive(self.HomeTab) then self:OpenPage(self.HomeTab.ScrollFrame, self.HomeTab.Button) end
        guideIndex = 1
        guideBlocker.Visible, guideArrow.Visible, guide.Visible = true, true, true
        showStep()
    end
    local function buildLog(scroll)
        text(scroll, "Version " .. logVersion, 1)
        for i, note in ipairs(notes) do text(scroll, "• " .. note, i + 1) end
        button(scroll, "CloseUpdateLog", "Got It", #notes + 2, function() CloseLog() end)
    end
    local function logClosed()
        if self.Cleaned then flowActive = false; return end
        save:Save("_seenUpdateVersion", logVersion)
        save:Flush()
        flowActive = false
    end
    local function lazyOnboarding(name, ...)
        local args = table.pack(...)
        local real
        local function open()
            if not real then
                real = table.pack(self:MakeOverlay(table.unpack(args, 1, args.n)))
                real[1].Name, real[3].Name = name, "OnboardingBlocker"
            end
            real[4]()
        end
        local function close() if real then real[5]() end end
        local function isOpen() return real ~= nil and real[6]() end
        return open, close, isOpen
    end
    OpenPrompt, ClosePrompt, PromptOpen = lazyOnboarding("TutorialPrompt",
        "Welcome", Kit.Icons.info, 460, 360, promptClosed, buildPrompt, "A quick introduction")
    OpenLog, CloseLog, LogOpen = lazyOnboarding("UpdateLogDialog",
        "Update Log", Kit.Icons.info, 500, 480, logClosed, buildLog, "What's new")
    self.OnIntroFinished = function()
        if queued or flowActive or self.Cleaned then return end
        if (config.Tutorial == false or save:Get("_tutorialSeen") == true) and not needsLog() then return end
        queued = true
        task.spawn(function()
            while not self.Cleaned do
                if self.UIVisible and not self.Minimized and not self:PanelOpen() and not self.OpenDropdown then break end
                task.wait(0.25)
            end
            queued = false
            if self.Cleaned then return end
            if (config.Tutorial == false or save:Get("_tutorialSeen") == true) and not needsLog() then return end
            flowActive = true
            choice = nil
            if config.Tutorial ~= false and save:Get("_tutorialSeen") ~= true then OpenPrompt() else showLogOrFinish() end
        end)
    end
end
function WindowMT:StopIntro()
    self.IntroToken = (self.IntroToken or 0) + 1
    if not self.Intro then return end
    for _, item in ipairs(self.IntroParts) do Motor.CancelAll(item) end
    self.Intro.Visible = false
end
function WindowMT:BuildIntro()
    local th = self:Theme()
    local intro = h("TextButton", {
        Name = "AvatarIntro", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Active = true,
        Visible = false, Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, self.Body)
    local wipe = h("UIGradient", {
        Name = "Wipe", Rotation = 24, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.36, 1), NumberSequenceKeypoint.new(0.42, 0.9),
            NumberSequenceKeypoint.new(0.47, 0.62), NumberSequenceKeypoint.new(0.496, 0.32), NumberSequenceKeypoint.new(0.53, 0.14),
            NumberSequenceKeypoint.new(0.6, 0), NumberSequenceKeypoint.new(1, 0),
        }),
    })
    h("Frame", {
        Name = "Cover", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = 2,
        Children = { corner(Theme.Radius.Window), wipe },
    }, intro)
    local shade = h("Frame", {
        Name = "Shade", BackgroundColor3 = th.Accent, Size = UDim2.fromScale(1, 1), ZIndex = 2,
        Children = { corner(Theme.Radius.Window), h("UIGradient", { Name = "Fade", Rotation = 66, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.97), NumberSequenceKeypoint.new(0.45, 0.93), NumberSequenceKeypoint.new(1, 0.72),
        }) }) },
    }, intro)
    local logo = h("ImageLabel", {
        Name = "Logo", BackgroundTransparency = 1, Image = Kit.Logo, ScaleType = Enum.ScaleType.Fit,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -22), ZIndex = 3,
    }, intro)
    local title = Kit.plain(self, self.Title, "Title", {
        Name = "IntroTitle", Align = Enum.TextXAlignment.Center, Anchor = Vector2.new(0.5, 0),
        Size = UDim2.new(1, -40, 0, 20), ZIndex = 3, Parent = intro,
    })
    local hint = Kit.text(self, "Tap to skip", "Cap", {
        Name = "IntroHint", Align = Enum.TextXAlignment.Center, Anchor = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(200, 18), ZIndex = 3, Parent = intro,
    })
    local rail = h("Frame", {
        Name = "Rail", BackgroundColor3 = th.Line, AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0.5, 66), ZIndex = 3, Children = { corner(0, 1) },
    }, intro)
    local fill = h("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), Children = { corner(0, 1) } }, rail)
    Kit.tone(fill, th.Accent, th.AccentLight, 0)
    self.Intro, self.IntroWipe, self.IntroLogo, self.IntroTitle = intro, wipe, logo, title
    self.IntroHint, self.IntroRail, self.IntroFill, self.IntroShade = hint, rail, fill, shade
    self.IntroParts = { wipe, shade, logo, title, hint, rail, fill }
    intro.Activated:Connect(function()
        self:StopIntro()
        if self.OnIntroFinished then self.OnIntroFinished() end
    end)
end
function WindowMT:PrepareIntro(offset)
    if not self.Intro then self:BuildIntro() end
    self:StopIntro()
    local th = self:Theme()
    self.IntroWipe.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, th.AccentDark), ColorSequenceKeypoint.new(0.45, th.AccentDark),
        ColorSequenceKeypoint.new(0.488, th.Accent), ColorSequenceKeypoint.new(0.496, th.AccentLight),
        ColorSequenceKeypoint.new(0.504, th.Accent), ColorSequenceKeypoint.new(0.56, Theme.mix(th.Body, th.Accent, 0.22)),
        ColorSequenceKeypoint.new(0.72, th.Body), ColorSequenceKeypoint.new(1, th.Body),
    })
    self.IntroWipe.Offset = Vector2.new(offset, 0)
    self.IntroLogo.ImageTransparency, self.IntroLogo.Size = 1, UDim2.fromOffset(80, 80)
    self.IntroTitle.TextTransparency, self.IntroTitle.Position = 1, UDim2.new(0.5, 0, 0.5, 42)
    self.IntroHint.TextTransparency, self.IntroShade.BackgroundTransparency = 1, 1
    self.IntroRail.BackgroundTransparency, self.IntroRail.Size = 1, UDim2.fromOffset(40, 2)
    self.IntroFill.BackgroundTransparency, self.IntroFill.Size = 0, UDim2.fromScale(0, 1)
    self.Intro.Visible = true
    return self.IntroToken
end
function WindowMT:SealIntro()
    if self.Lite or not self.Body then return end
    if self.Minimized or self.Minimizing then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    local token = self:PrepareIntro(1.1)
    Motor.Tween(self.IntroWipe, { Offset = Vector2.new(-1.1, 0) }, 0.22, "Sine.InOut")
    task.delay(0.26, function()
        if token == self.IntroToken and not self.UIVisible then self:StopIntro() end
    end)
end
function WindowMT:PlayIntro(quick)
    if self.Lite or not self.Body or not self.HomeTab then return end
    if self.Minimized then
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    local token = self:PrepareIntro(-1.1)
    local function stopped() return token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite end
    task.spawn(function()
        if not quick then
            Motor.Tween(self.IntroShade, { BackgroundTransparency = 0 }, 0.6, "Sine.InOut")
            Motor.Tween(self.IntroLogo, { ImageTransparency = 0 }, 0.45, "Sine.InOut")
            Motor.Tween(self.IntroLogo, { Size = UDim2.fromOffset(92, 92) }, 0.7, "Quint.Out")
            task.wait(0.14)
            if stopped() then return end
            Motor.Tween(self.IntroTitle, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 36) }, 0.5, "Quint.Out")
            Motor.Tween(self.IntroRail, { BackgroundTransparency = 0.6, Size = UDim2.fromOffset(96, 2) }, 0.5, "Quint.Out")
            Motor.Tween(self.IntroFill, { Size = UDim2.fromScale(1, 1) }, 0.9, "Quint.InOut")
            Motor.Tween(self.IntroHint, { TextTransparency = 0.55 }, 0.5, "Sine.Out")
            task.wait(0.95)
            if stopped() then return end
            Motor.Tween(self.IntroLogo, { ImageTransparency = 1, Size = UDim2.fromOffset(98, 98) }, 0.22, "Sine.In")
            Motor.Tween(self.IntroTitle, { TextTransparency = 1 }, 0.18, "Sine.In")
            Motor.Tween(self.IntroHint, { TextTransparency = 1 }, 0.18, "Sine.In")
            Motor.Tween(self.IntroShade, { BackgroundTransparency = 1 }, 0.4, "Sine.InOut")
            for _, bar in ipairs({ self.IntroRail, self.IntroFill }) do Motor.Tween(bar, { BackgroundTransparency = 1 }, 0.18, "Sine.In") end
            task.wait(0.16)
            if stopped() then return end
        end
        local duration = quick and 0.42 or 0.75
        Motor.Tween(self.IntroWipe, { Offset = Vector2.new(1.1, 0) }, duration, "Sine.InOut")
        task.wait(duration)
        if token == self.IntroToken then
            self:StopIntro()
            if self.OnIntroFinished then self.OnIntroFinished() end
        end
    end)
end
function WindowMT:Reveal(fromHidden)
    Motor.Finish(self.Body)
    Motor.CancelAll(self.Curtain)
    self.Curtain.Visible = false
    self.Body.BackgroundTransparency = self.Save:Get("_opt_UITransparency", 0)
    local pos = self.Body.Position
    self.Body.Visible = true
    if self.Lite or self.Minimized or self.Minimizing then
        Motor.CancelAll(self.Body)
        self.Body.Position = pos
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
    else
        self:PlayIntro(fromHidden)
        self.Body.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + 12)
        Motor.Tween(self.Body, { Position = pos }, 0.35, "Quint.Out")
    end
    if self.OnReveal then self:OnReveal(fromHidden) end
end
function WindowMT:PresentUI()
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    self.UIVisible = true
    self.Body.Visible = true
    self:ClampBody()
    self:Reveal(false)
    self:ScheduleRefreshAllLayouts()
end
local function resolveIcon(icon)
    if type(icon) == "number" then return "rbxassetid://" .. tostring(icon) end
    if type(icon) ~= "string" or icon == "" then return "" end
    return IconMapping[icon] or Kit.Icons[icon] or (icon:find("rbx", 1, true) and icon) or ""
end
local function newPage(Window, name)
    return h("ScrollingFrame", {
        Name = name or "TabPage", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Visible = false,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 18),
            }),
        },
    }, Window.Container)
end
local function fitTab(Tab, Content, label, hasIcon)
    local natural = math.ceil(measureText(label.Text, label.TextSize, label.Font))
    local width = TAB_PAD * 2 + (hasIcon and TAB_ICON + TAB_GAP or 0) + natural
    label.Size = UDim2.new(0, natural, 1, 0)
    Content.Size = UDim2.fromOffset(width, TAB_H)
    Tab.Size = UDim2.fromOffset(width, TAB_H)
end
function WindowMT:AddTab(title, icon, condition)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg[1] or "Tab"
        icon = cfg.Icon or cfg[2] or icon
        condition = cfg.Condition or condition
    end
    if not checkCondition(condition) then return Dummy end
    local theme = self:Theme()
    local iconId = resolveIcon(icon)
    local Tab = h("TextButton", {
        Name = "Tab", BackgroundColor3 = theme.Card, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.fromOffset(TAB_PAD * 2, TAB_H), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = #self.Tabs + 1, ZIndex = 4,
        Children = { corner(Theme.Radius.Tile) },
    })
    local Content = h("Frame", {
        Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromOffset(TAB_PAD * 2, TAB_H),
        AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, TAB_GAP),
            }),
            h("UIPadding", { PaddingLeft = UDim.new(0, TAB_PAD), PaddingRight = UDim.new(0, TAB_PAD) }),
        },
    }, Tab)
    local Rail = h("Frame", {
        Name = "Rail", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2,
    }, Tab)
    local tabIcon
    if iconId ~= "" then
        tabIcon = Kit.icon(Content, iconId, TAB_ICON, WHITE, { Name = "TabIcon", LayoutOrder = 1, ZIndex = 5, AutomaticSize = Enum.AutomaticSize.None })
    end
    local tabLabel = tlabel(title, {
        Name = "TabTitle", Font = Enum.Font.GothamBold, TextSize = 15, Color = theme.SubText,
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 2, ZIndex = 5, Parent = Content,
    })
    local function refit() fitTab(Tab, Content, tabLabel, tabIcon ~= nil) end
    refit()
    for _, prop in ipairs({ "Text", "Font", "TextSize" }) do
        tabLabel:GetPropertyChangedSignal(prop):Connect(refit)
    end
    Tab.Parent = self.TabScroll
    local Page = newPage(self)
    local TabObj = setmetatable({}, TabMT)
    TabObj.Window = self
    TabObj.Title = title
    TabObj.Button = Tab
    TabObj.Rail = Rail
    TabObj.Shown = "idle"
    TabObj.ScrollFrame = Page
    TabObj.Icon = tabIcon
    TabObj.IconId = iconId
    TabObj.Label = tabLabel
    TabObj.Sections = {}
    table.insert(self.Tabs, TabObj)
    self.PageOwner[Page] = TabObj
    local function PaintTabHover(Hovered)
        if TabObj.Shown == "active" then return end
        local CurrentTheme = self:Theme()
        Motor.Tween(Tab, {
            BackgroundColor3 = Hovered and CurrentTheme.AccentSoft or CurrentTheme.Card,
            BackgroundTransparency = Hovered and 0.82 or 1,
        }, 0.14, "Quad.Out")
    end
    Tab.MouseEnter:Connect(function() PaintTabHover(true) end)
    Tab.MouseLeave:Connect(function() PaintTabHover(false) end)
    if self.FirstTab then
        self.FirstTab = false
        self:ActivateScroll(Page, Tab, nil, true)
    end
    Tab.Activated:Connect(function()
        self:OpenPage(TabObj:DefaultPage(), Tab)
    end)
    if self.LayoutHeader then task.defer(function() self:LayoutHeader() end) end
    return TabObj
end
function WindowMT:BumpAction()
    self.Stats.actions = self.Stats.actions + 1
end
function WindowMT:TrackActive(info)
    table.insert(self.ActiveFns, info)
    self:ActiveChanged()
    return info
end
function WindowMT:ActiveChanged()
    if self.OnActiveChanged then self:OnActiveChanged() end
end
local function pluralFunctions(count)
    return count .. (count == 1 and " function" or " functions")
end
function WindowMT:IsBulkOffEligible(info)
    return info.BulkOff ~= false
end
function WindowMT:TurnAllOff()
    local running = {}
    for _, fn in ipairs(self.ActiveFns) do
        local ok, on = pcall(fn.Get)
        if ok and on and self:IsBulkOffEligible(fn) then running[#running + 1] = fn end
    end
    if #running == 0 then return 0 end
    for _, fn in ipairs(running) do pcall(fn.Set, false) end
    self.TurnedOff = running
    self.Library:Notify({
        Title = "Active Functions", Description = "Turned off " .. pluralFunctions(#running) .. ".", Icon = "power",
        Buttons = { { Text = "Undo", Callback = function() self:RestoreActive() end } },
    }, { Time = 8 })
    self:ActiveChanged()
    return #running
end
function WindowMT:RestoreActive()
    local list = self.TurnedOff
    self.TurnedOff = nil
    local restored = 0
    for _, fn in ipairs(list or {}) do
        local ok, on = pcall(fn.Get)
        if ok and not on then
            pcall(fn.Set, true)
            restored = restored + (1)
        end
    end
    if restored > 0 then
        self.Library:Notify({ Title = "Active Functions", Description = "Switched " .. pluralFunctions(restored) .. " back on.", Icon = "power" }, { Time = 2 })
    end
    self:ActiveChanged()
    return restored
end
function WindowMT:Track(connection)
    if connection then table.insert(self.Connections, connection) end
    return connection
end
function WindowMT:Bind(signal, fn)
    return self:Track(signal:Connect(fn))
end
function WindowMT:Cleanup()
    if self.Cleaned then return end
    self.Cleaned = true
    self.Destroyed = true
    self:StopIntro()
    if self.Curtain then Motor.CancelAll(self.Curtain) end
    for _, hook in ipairs(self.CleanupHooks) do pcall(hook) end
    self.CleanupHooks = {}
    for _, connection in ipairs(self.Connections) do
        pcall(connection.Disconnect, connection)
    end
    self.Connections = {}
    self.Save:Flush()
    local windows = self.Library.Windows
    for i = #windows, 1, -1 do
        if windows[i] == self then table.remove(windows, i) end
    end
    self:StopPerf()
    if self.Save and self.Save.Flush then pcall(self.Save.Flush, self.Save) end
    if self.Lite then
        local anyLite = false
        for _, other in ipairs(windows) do
            if other.Lite then anyLite = true end
        end
        Motor.Lite = anyLite
    end
end
function WindowMT:DestroyWithSticker()
    if self.DestroyingWithSticker or not self.Body or not self.Body.Parent then return end
    self.DestroyingWithSticker = true
    local sticker = h("Frame", {
        Name = "DestroyCrySticker", BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, -14),
        Size = UDim2.fromOffset(44, 44), Rotation = 14, ZIndex = 95, Active = false,
        Children = { corner(13), stroke(self:Theme().Accent, 0.2, 1.5) },
    }, self.Body)
    local stickerScale = h("UIScale", { Scale = 0.35 }, sticker)
    local cryFace = h("TextLabel", {
        Name = "CryingFace", BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), Text = "😭", Font = Enum.Font.GothamBold,
        TextSize = 28, TextTransparency = 1, TextColor3 = Color3.fromRGB(35, 30, 45),
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 96, Active = false,
    }, sticker)
    Motor.Tween(sticker, {
        Position = UDim2.new(1, -12, 0, 12), Rotation = -7, BackgroundTransparency = 0,
    }, 0.22, "Back.Out")
    Motor.Tween(stickerScale, { Scale = 1 }, 0.22, "Back.Out")
    Motor.Tween(cryFace, { TextTransparency = 0 }, 0.12, "Sine.Out")
    task.delay(0.58, function()
        if self.ScreenGui and self.ScreenGui.Parent then self:Destroy() end
    end)
end
function WindowMT:Destroy()
    if self.ScreenGui and self.ScreenGui.Parent then
        self.ScreenGui:Destroy()
    end
    self:Cleanup()
end
function TabMT:LayoutColumns()
    local Window = self.Window
    local Visible = {}
    for _,S in ipairs(self.Sections) do
        if S.Scroll.Visible then table.insert(Visible, S) end
    end
    local gap = 18
    local inset = 12
    local Available = math.max(Window.ContentW - inset * 2, 1)
    local fit = math.max(1, math.floor((Available + gap) / (270 + gap)))
    local columns = math.min(math.max(#Visible, 1), math.min(2, fit))
    local Width = math.min(math.floor((Available - gap * (columns - 1)) / columns), self.MaxColumn or 440)
    for _,S in ipairs(Visible) do
        S.Scroll.Size = UDim2.new(0, Width, 1, 0)
    end
end
function TabMT:LayoutAll()
    self:LayoutColumns()
end
function TabMT:DefaultPage()
    return self.ScrollFrame
end
function TabMT:AddSection(condition)
    if not checkCondition(condition) then return Dummy end
    self.SectionCalls = (self.SectionCalls or 0) + 1
    if #self.Sections >= 2 then return self.Sections[(self.SectionCalls - 1) % 2 + 1] end
    local Window = self.Window
    local theme = Window:Theme()
    local SectionScroll = h("ScrollingFrame", {
        Name = "SectionScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        Size = UDim2.new(0, 280, 1, 0), LayoutOrder = #self.Sections + 1, ScrollBarThickness = 0,
        ScrollBarImageColor3 = theme.Line, ScrollBarImageTransparency = 1,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, self.ScrollFrame)
    local SectionLayout = h("UIListLayout", {
        HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 18),
    }, SectionScroll)
    h("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 28) }, SectionScroll)
    local SectionObj = setmetatable({}, SectionMT)
    SectionObj.Tab = self
    SectionObj.Window = Window
    SectionObj.Scroll = SectionScroll
    SectionObj.Layout = SectionLayout
    SectionObj.MenuCount = 0
    table.insert(self.Sections, SectionObj)
    self:LayoutColumns()
    return SectionObj
end
function SectionMT:AddMenu(title, condition)
    local icon, description
    if type(title) == "table" then
        local config = title
        title = config.Title or config.Name or config.Text or "Section"
        icon = config.Icon
        description = config.Description or config.Desc
        if config.Condition ~= nil then condition = config.Condition end
    end
    if not checkCondition(condition) then return Dummy end
    local Window = self.Window
    local theme = Window:Theme()
    self.MenuCount = self.MenuCount + 1
    local sectionStroke = stroke(theme.Line, 0.6, 1)
    h("UIGradient", { Name = "Fade", Rotation = 90, Transparency = NumberSequence.new(0, 1) }, sectionStroke)
    local Section = h("Frame", {
        Name = "Section", BackgroundColor3 = theme.Well, BackgroundTransparency = 0.38,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = self.MenuCount, ClipsDescendants = false,
        Children = {
            corner(14), sectionStroke,
            h("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }),
            Helpers.padding(10, 10, 12, 10),
        },
    }, self.Scroll)
    local hasDescription = type(description) == "string" and description ~= ""
    local headerHeight = hasDescription and 54 or 38
    local header = h("Frame", {
        Name = "SectionHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, headerHeight), LayoutOrder = -1, ZIndex = 3,
    }, Section)
    local iconKey = type(icon) == "string" and string.lower(icon) or nil
    local iconId = (iconKey and RemoteIconMapping[iconKey]) or resolveIcon(icon) or Kit.Icons.sliders
    if iconId == "" then iconId = Kit.Icons.sliders end
    local iconTile, iconImage = Kit.iconTile(Window, header, iconId, 28, {
        Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Fill = theme.AccentSoft, Color = theme.AccentLight, Radius = 9, Ratio = 0.56,
    })
    local iconGradient = h("UIGradient", {
        Color = ColorSequence.new(theme.AccentSoft, theme.Accent), Rotation = 45,
    }, iconTile)
    if iconKey and not RemoteIconMapping[iconKey] and not icon:find("^rbxasset") and not icon:match("^%d+$") then
        PendingSectionIcons[#PendingSectionIcons + 1] = { Name = iconKey, Image = iconImage }
        LoadRemoteIcons()
    end
    local sectionTitle = tlabel(title or "Section", {
        Name = "SectionTitle", Font = Enum.Font.GothamBold, TextSize = 15, Color = theme.Text,
        Position = UDim2.new(0, 38, 0, hasDescription and 4 or 0),
        Size = UDim2.new(1, -42, 0, hasDescription and 21 or headerHeight - 2),
        VAlign = hasDescription and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        Truncate = true, ZIndex = 4, Parent = header,
    })
    local descriptionLabel
    if hasDescription then
        descriptionLabel = tlabel(description, {
            Name = "SectionDescription", Font = Enum.Font.Gotham, TextSize = 11, Color = theme.SubText,
            Position = UDim2.new(0, 38, 0, 25), Size = UDim2.new(1, -42, 0, 18),
            Truncate = true, ZIndex = 4, Parent = header,
        })
    end
    local underline = h("Frame", {
        Name = "AccentUnderline", BackgroundColor3 = theme.AccentLight, BackgroundTransparency = 0.48,
        BorderSizePixel = 0, Position = UDim2.new(0, 38, 1, -1), Size = UDim2.new(1, -42, 0, 1), ZIndex = 4,
        Children = { h("UIGradient", { Name = "Fade", Transparency = NumberSequence.new(0, 1) }) },
    }, header)
    table.insert(Window.ThemeHooks, function()
        if not Section.Parent then return end
        local current = Window:Theme()
        Section.BackgroundColor3 = current.Well
        sectionStroke.Color = current.Line
        iconTile.BackgroundColor3 = current.AccentSoft
        iconGradient.Color = ColorSequence.new(current.AccentSoft, current.Accent)
        iconImage.ImageColor3 = current.AccentLight
        sectionTitle.TextColor3 = current.Text
        if descriptionLabel then descriptionLabel.TextColor3 = current.SubText end
        underline.BackgroundColor3 = current.AccentLight
    end)
    local MenuObj = setmetatable({}, MenuMT)
    MenuObj.Section = self
    MenuObj.Window = Window
    MenuObj.Title = title
    MenuObj.Frame = Section
    MenuObj.InnerSection = Section
    return MenuObj
end
function SectionMT:addSubTab(name, condition)
    if type(name) == "table" then name = name.Name or name.Title or "SubTab" end
    local sec = self:AddMenu(name or "Main", condition)
    return sec
end
local function resolveSave(self, savekey)
    if not savekey then return nil end
    self.Window.Save:RegisterKey(savekey)
    return self.Window.Save:Get(savekey, nil)
end
local function registerControl(self, savekey, control)
    if savekey then self.Window.Save:RegisterControl(savekey, control) end
end
function MenuMT:addSubMenu(title, condition)
    if type(title) == "table" then
        local Config = title
        title = Config.Name or Config.Title or Config.Text or "SubMenu"
        condition = Config.Condition or condition
    end
    if not checkCondition(condition) then return Dummy end
    local State = self.SubMenuState
    if not State then
        State = { Pages = {} }
        self.SubMenuState = State
        local Window = self.Window
        local Theme = Window:Theme()
        State.BarStroke = stroke(Theme.Line, 0.58, 1)
        State.Bar = h("Frame", {
            Name = "MenuSubMenuBar", BackgroundColor3 = Theme.Well, BackgroundTransparency = 0.28,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0, ZIndex = 4,
            Children = { corner(6), State.BarStroke },
        }, self.Frame)
        State.Scroll = h("ScrollingFrame", {
            Name = "MenuSubMenuScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
            Size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
            CanvasSize = UDim2.new(), ClipsDescendants = true, ZIndex = 5,
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 5),
                }),
                Helpers.padding(3, 3, 3, 3),
            },
        }, State.Bar)
        State.LayoutTabs = function()
            local Count = #State.Pages
            if Count == 0 then return end
            local Scale = math.max(Window.UIScale.Scale, 0.01)
            local Available = State.Scroll.AbsoluteSize.X / Scale - 8 - 5 * (Count - 1)
            local Width = math.clamp(Available / Count, 104, 196)
            for _, E in ipairs(State.Pages) do E.Button.Size = UDim2.fromOffset(Width, 28) end
        end
        State.Reveal = function(Entry, Animate)
            local Scroll = State.Scroll
            local Scale = math.max(Window.UIScale.Scale, 0.01)
            local Left = (Entry.Button.AbsolutePosition.X - Scroll.AbsolutePosition.X) / Scale
            local Width = Entry.Button.AbsoluteSize.X / Scale
            local View = Scroll.AbsoluteSize.X / Scale
            local Current = Scroll.CanvasPosition.X
            local Target = Current
            if Left < 0 then Target = math.max(0, Current + Left)
            elseif Left + Width > View then Target = math.max(0, Current + Left + Width - View) end
            if math.abs(Target - Current) > 0.5 then
                Motor.CancelAll(Scroll)
                if Animate then
                    Motor.Tween(Scroll, { CanvasPosition = Vector2.new(Target, 0) }, 0.2, "Quad.Out")
                else
                    Scroll.CanvasPosition = Vector2.new(Target, 0)
                end
            end
        end
        State.Select = function(Active, Animate)
            if not Active then return end
            local Previous = State.Active
            State.Active = Active
            local CurrentTheme = Window:Theme()
            for _, E in ipairs(State.Pages) do
                local IsActive = E == Active
                E.Page.Visible = IsActive
                Motor.CancelAll(E.Scale)
                if IsActive and Animate and Previous ~= Active then
                    E.Scale.Scale = 0.975
                    Motor.Tween(E.Scale, { Scale = 1 }, Window.Lite and 0.16 or 0.24, "Quint.Out")
                else
                    E.Scale.Scale = 1
                end
                local BackgroundTransparency = IsActive and 0.08 or 1
                local BackgroundColor = IsActive and CurrentTheme.AccentSoft or CurrentTheme.Card
                local TextColor = IsActive and CurrentTheme.Text or CurrentTheme.SubText
                if Animate then
                    Motor.Tween(E.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    }, 0.18, "Quad.Out")
                else
                    Motor.Set(E.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    })
                end
            end
            State.Reveal(Active, Animate)
        end
        State.Bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            State.LayoutTabs()
            if State.Active then State.Reveal(State.Active, false) end
        end)
        table.insert(Window.ThemeHooks, function()
            if not self.Frame.Parent then return end
            local CurrentTheme = Window:Theme()
            State.Select(State.Active, false)
            State.Bar.BackgroundColor3 = CurrentTheme.Well
            State.BarStroke.Color = CurrentTheme.Line
        end)
    end
    local IsFirst = #State.Pages == 0
    local Page = h("Frame", {
        Name = "MenuSubPage", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = #State.Pages + 1, Visible = IsFirst,
        Children = { Helpers.listLayout(8, false, Enum.HorizontalAlignment.Left) },
    }, self.Frame)
    local PageScale = h("UIScale", { Scale = 1 }, Page)
    local Button = h("TextButton", {
        Name = "MenuSubTab", BackgroundColor3 = self.Window:Theme().Card, BackgroundTransparency = 1,
        BorderSizePixel = 0, AutoButtonColor = false, Text = title, TextColor3 = self.Window:Theme().SubText,
        Font = Enum.Font.GothamBold, TextSize = 12, Size = UDim2.fromOffset(120, 28),
        AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = #State.Pages + 1, ZIndex = 6,
        Children = { corner(5), Helpers.padding(8, 0, 8, 0) },
    }, State.Scroll)
    local Entry = { Page = Page, Button = Button, Title = title, Scale = PageScale }
    table.insert(State.Pages, Entry)
    State.LayoutTabs()
    Button.Activated:Connect(function() State.Select(Entry, true) end)
    Button.MouseEnter:Connect(function()
        if State.Active ~= Entry then Motor.Tween(Button, { BackgroundTransparency = 0.72 }, 0.14, "Quad.Out") end
    end)
    Button.MouseLeave:Connect(function()
        if State.Active ~= Entry then Motor.Tween(Button, { BackgroundTransparency = 1 }, 0.14, "Quad.Out") end
    end)
    if IsFirst then
        for _, C in ipairs(self.Frame:GetChildren()) do
            if C:IsA("GuiObject") and C ~= State.Bar and C ~= Page and C.Name ~= "SectionHeader" then
                C.Parent = Page
            end
        end
        State.Select(Entry, false)
        self.InnerSection = Page
        self.SubMenuSelect = function() State.Select(State.Pages[1], false) end
        for _, E in ipairs(self.Window.SearchRegistry) do
            if E.sectionFrame == self.Frame then E.SubMenuSelect = self.SubMenuSelect end
        end
    end
    local SubMenu = setmetatable({}, MenuMT)
    SubMenu.Section = self.Section
    SubMenu.Window = self.Window
    SubMenu.Title = self.Title .. " / " .. title
    SubMenu.Frame = self.Frame
    SubMenu.InnerSection = Page
    SubMenu.SubMenuSelect = function() State.Select(Entry, false) end
    return SubMenu
end
return {
    registerControl = registerControl,
    resolveIcon = resolveIcon,
    resolveSave = resolveSave,
}

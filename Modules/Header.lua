local Library = ...
local Helpers, Kit, Motor, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local C, RunService, UIS, corner, h = Library.Shared.C, Library.Shared.RunService, Library.Shared.UIS, Library.Shared.corner, Library.Shared.h
local lookupEnum, stroke = Library.Shared.lookupEnum, Library.Shared.stroke
local RegisterTranslatable, tlabel = Library.Translate.RegisterTranslatable, Library.Translate.tlabel
local WindowMT, measureText = Library.Window.WindowMT, Library.Window.measureText
function WindowMT:SetupToggle()
    local togDrag = { on = false, moved = false, start = nil, origin = nil, input = nil }
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local dragThreshold = isMobile and 16 or 8
    local function ToggleSize()
        local ui = self.ToggleUIScale
        local scale = ui and ui.Scale > 0 and ui.Scale or 1
        return self.ToggleClose.Size.X.Offset * scale
    end
    local function ClampToggle()
        if not self.ToggleClose then return end
        local pos = self.ToggleClose.Position
        if pos.X.Scale ~= 0 or pos.Y.Scale ~= 0 then return end
        local vp = self:GetViewport()
        local togSize = ToggleSize()
        local curX = pos.X.Offset
        local curY = pos.Y.Offset
        local clampedX = math.clamp(curX, 4, math.max(4, vp.X - togSize - 4))
        local clampedY = math.clamp(curY, 4, math.max(4, vp.Y - togSize - 4))
        if clampedX ~= curX or clampedY ~= curY then
            self.ToggleClose.Position = UDim2.fromOffset(clampedX, clampedY)
        end
    end
    self.ClampToggle = ClampToggle
    local function PinToggle()
        local abs = self.ToggleClose.AbsolutePosition
        self.ToggleClose.Position = UDim2.fromOffset(abs.X, abs.Y)
        ClampToggle()
    end
    local function OnDragBegin(input)
        if togDrag.on then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        togDrag.on = true
        togDrag.input = input
        togDrag.moved = false
        togDrag.start = Vector2.new(input.Position.X, input.Position.Y)
        PinToggle()
        togDrag.origin = self.ToggleClose.Position
    end
    self.ToggleLogo.InputBegan:Connect(OnDragBegin)
    self:Bind(UIS.InputChanged, function(input)
        if not togDrag.on or not togDrag.start or not togDrag.origin or not togDrag.input then return end
        if input == togDrag.input
            or (togDrag.input.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - togDrag.start
            if not togDrag.moved and delta.Magnitude > dragThreshold then togDrag.moved = true end
            if togDrag.moved then
                local vp = self:GetViewport()
                local togSize = ToggleSize()
                local newX = math.clamp(togDrag.origin.X.Offset + delta.X, 4, math.max(4, vp.X - togSize - 4))
                local newY = math.clamp(togDrag.origin.Y.Offset + delta.Y, 4, math.max(4, vp.Y - togSize - 4))
                self.ToggleClose.Position = UDim2.fromOffset(newX, newY)
            end
        end
    end)
    self:Bind(UIS.InputEnded, function(input)
        if not togDrag.on then return end
        if input == togDrag.input or input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            togDrag.on = false
            togDrag.input = nil
            togDrag.start = nil
            togDrag.origin = nil
            ClampToggle()
            task.delay(0.12, function() togDrag.moved = false end)
        end
    end)
    self.UIKeybindCode = Enum.KeyCode.RightControl
    self.UIKeybindListening = false
    self.Save:RegisterKey("_opt_UIKeybind")
    do
        local saved = self.Save:Get("_opt_UIKeybind", "RightControl")
        local code = lookupEnum(Enum.KeyCode, saved)
        if code then self.UIKeybindCode = code end
    end
    self:Bind(UIS.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        if self.UIKeybindListening then
            self.UIKeybindCode = input.KeyCode
            self.Save:Save("_opt_UIKeybind", input.KeyCode.Name)
            self.UIKeybindListening = false
            if self.KeybindValueLabel then self.KeybindValueLabel.Text = input.KeyCode.Name end
            return
        end
        if UIS:GetFocusedTextBox() then return end
        if input.KeyCode == self.UIKeybindCode then
            self:ToggleUI()
        end
    end)
    local lastTogglePressTime = 0
    local function OnToggleLogoActivated()
        if togDrag.moved then return end
        local now = tick()
        if now - lastTogglePressTime < 0.22 then return end
        lastTogglePressTime = now
        local pulse = self.TogglePulseScale
        if pulse then
            Motor.CancelAll(pulse)
            pulse.Scale = 1
            Motor.Tween(pulse, { Scale = 0.90 }, 0.10, "Quad.Out", function()
                if pulse.Parent and not self.Cleaned then Motor.Tween(pulse, { Scale = 1 }, 0.20, "Back.Out") end
            end)
        end
        self:ToggleUI()
    end
    self.ToggleLogo.Activated:Connect(OnToggleLogoActivated)
end
function WindowMT:ToggleUI(forceState)
    local wantVisible = forceState
    if wantVisible == nil then wantVisible = not self.UIVisible end
    if wantVisible == self.UIVisible then return end
    self.ToggleTransitionToken = (self.ToggleTransitionToken or 0) + 1
    local transitionToken = self.ToggleTransitionToken
    self.UIVisible = wantVisible
    if not wantVisible and self.StopIntro then self:StopIntro() end
    if not wantVisible and self.OpenDropdown then self.OpenDropdown() end
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    if wantVisible then
        if self.CloseBodyRestPosition then
            Motor.CancelAll(self.Body)
            self.Body.Position = self.CloseBodyRestPosition
            self.CloseBodyRestPosition = nil
        end
        self.Body.Visible = false
        self:ClampBody()
        self:Reveal(true)
    elseif self.Lite or self.Minimized or self.Minimizing then
        Motor.CancelAll(self.Body)
        Motor.CancelAll(self.Curtain)
        self.Curtain.Visible = false
        self.Body.Visible = false
    else
        Motor.Finish(self.Body)
        self:SealIntro()
        local restPosition = self.Body.Position
        self.CloseBodyRestPosition = restPosition
        local endPosition = UDim2.new(restPosition.X.Scale, restPosition.X.Offset,
            restPosition.Y.Scale, restPosition.Y.Offset + 16)
        Motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 1
        self.Curtain.Visible = true
        Motor.Tween(self.Body, { Position = endPosition }, 0.22, "Quint.In")
        Motor.Tween(self.Curtain, { BackgroundTransparency = 0 }, 0.22, "Sine.In", function()
            if transitionToken ~= self.ToggleTransitionToken then return end
            if not self.UIVisible then
                self.Body.Visible = false
                self.Body.Position = restPosition
            end
            self.Curtain.Visible = false
        end)
    end
end
local function readableOn(color)
    if Theme.contrast(Color3.new(1, 1, 1), color) >= 3 then return Color3.new(1, 1, 1) end
    return Color3.fromRGB(12, 12, 18)
end
local function dialogButton(Window, parent, text, o)
    o = o or {}
    local th = Window:Theme()
    local kind = o.Kind or "primary"
    local size = o.Size or UDim2.new(1, 0, 0, 44)
    local name = o.Name or "ActionButton"
    local radius = o.Radius or Theme.Radius.Tile
    if kind == "quiet" then
        local fill = o.Fill or "Tile"
        local quiet = h("TextButton", {
            Name = name, BackgroundColor3 = th[fill], BorderSizePixel = 0, Size = size, Position = o.Position,
            AnchorPoint = o.Anchor, Text = text, Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14,
            TextColor3 = th[o.TextRole or "SubText"], AutoButtonColor = false, LayoutOrder = o.Order or 0,
            Children = { corner(radius) },
        }, parent)
        RegisterTranslatable(quiet, text)
        return quiet
    end
    local slot = h("Frame", {
        Name = name .. "Slot", BackgroundTransparency = 1, BorderSizePixel = 0, Size = size, Position = o.Position,
        AnchorPoint = o.Anchor, LayoutOrder = o.Order or 0,
    }, parent)
    local face = h("Frame", {
        Name = "Face", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1,
        Children = { corner(radius) },
    }, slot)
    if kind == "danger" then
        Kit.tone(face, th.Bad, Theme.mix(th.Bad, Color3.new(0, 0, 0), 0.25), 90)
    else
        Kit.tone(face, th.Accent, th.AccentMid, 90)
    end
    local btn = h("TextButton", {
        Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Text = text,
        Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14, AutoButtonColor = false, ZIndex = 2,
        TextColor3 = kind == "danger" and th.Text or th.OnAccent, Children = { corner(radius) },
    }, slot)
    RegisterTranslatable(btn, text)
    return btn
end
local function rowButton(Window, parent, text, o)
    local th = Window:Theme()
    local ink = o.Ink or "SubText"
    local btn = h("TextButton", {
        Name = o.Name, BackgroundColor3 = th.Well, BorderSizePixel = 0, AutoButtonColor = false, Text = text,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = th[ink], LayoutOrder = o.Order or 0,
        AnchorPoint = o.Anchor, Position = o.Position, Size = UDim2.fromOffset(o.Width, 30),
        Children = { corner(Theme.Radius.Chip) },
    }, parent)
    RegisterTranslatable(btn, text)
    local ctl = { Armed = false }
    local token, label = 0, text
    local function paint(duration)
        local t = Window:Theme()
        local fill, color = t.Well, t[ink]
        if ctl.Armed then fill, color = Theme.mix(t.Bad, Color3.new(0, 0, 0), 0.25), t.Text end
        Motor.Tween(btn, { BackgroundColor3 = fill, TextColor3 = color }, duration, "Quad.Out")
    end
    function ctl.Disarm()
        if not ctl.Armed then return end
        ctl.Armed = false
        token = token + (1)
        if btn.Parent then
            btn.Text = label
            paint(0.18)
        end
    end
    btn.Activated:Connect(function()
        if o.Confirm and not ctl.Armed then
            ctl.Armed, label = true, btn.Text
            token = token + (1)
            local mine = token
            btn.Text = o.Confirm
            paint(0.12)
            task.delay(3, function()
                if ctl.Armed and token == mine then ctl.Disarm() end
            end)
            return
        end
        ctl.Disarm()
        o.OnClick()
    end)
    return btn, ctl
end
function WindowMT:SetupWindowButtons()
    local R = Theme.Radius
    local Minimized = false
    local minTween = false
    local unsubMini
    local function closeOverlays()
        if self.OpenDropdown then self.OpenDropdown() end
        if self.CloseCredits and self.CreditsOpen and self.CreditsOpen() then self.CloseCredits() end
        if self.CloseSettings and self.SettingsOpen and self.SettingsOpen() then self.CloseSettings() end
        if self.CloseSaveManager and self.SaveManagerOpen and self.SaveManagerOpen() then self.CloseSaveManager() end
        if self.CloseNoticeCenter and self.NoticeCenterOpen and self.NoticeCenterOpen() then self.CloseNoticeCenter() end
        if self.SweepStaleOverlays then self:SweepStaleOverlays() end
    end
    local function fitPills()
        local widest = 0
        for _, label in ipairs({ self.FpsLabel, self.PingLabel }) do
            if label then
                local sample = label == self.PingLabel and "9999 ms" or "999 FPS"
                local textW = math.max(
                    measureText(label.Text or "", label.TextSize or 12, label.Font),
                    measureText(sample, label.TextSize or 12, label.Font))
                widest = math.max(widest, math.ceil(textW) + 20)
            end
        end
        widest = math.clamp(widest, 52, 88)
        for _, child in ipairs(self.StatsPills:GetChildren()) do
            if child:IsA("Frame") and child:GetAttribute("PillFor") then
                child.Size = UDim2.fromOffset(widest, 24)
            end
        end
        self.StatsPills.Size = UDim2.fromOffset(widest * 2 + (self.StatsPillsGap or 8), 24)
    end
    self.FitPills = fitPills
    local function paintPills(fps, ping)
        local th = self:Theme()
        local FpsText = string.format("%d FPS", math.floor(fps + 0.5))
        local FpsColor = fps >= 50 and th.Good or (fps >= 30 and th.Warn or th.Bad)
        local PingText = string.format("%d ms", math.floor(ping + 0.5))
        local PingColor = ping <= 80 and th.Good or (ping <= 160 and th.Warn or th.Bad)
        if self.FpsLabel.Text ~= FpsText then self.FpsLabel.Text = FpsText end
        if self.FpsLabel.TextColor3 ~= FpsColor then self.FpsLabel.TextColor3 = FpsColor end
        if self.PingLabel.Text ~= PingText then self.PingLabel.Text = PingText end
        if self.PingLabel.TextColor3 ~= PingColor then self.PingLabel.TextColor3 = PingColor end
    end
    table.insert(self.ThemeHooks, function()
        if self.Minimized and self.Perf then paintPills(self.Perf.fps, self.Perf.ping) end
    end)
    local function Finish(state)
        if not minTween then return end
        minTween = false
        self.Minimizing = false
        if self.Body then self.Body.AnchorPoint, self.Body.Position = Vector2.new(0.5, 0.5), self.MiniRest end
        if state then
            self.MainContainer.Visible = false
            if self.Body then self.Body.Size = UDim2.fromOffset(self.MiniW, self.HeaderH) end
        else
            self.Body.ClipsDescendants = false
        end
    end
    local function SetMinimized(wantMin)
        if wantMin == Minimized or minTween then return end
        minTween = true
        self.Minimizing = true
        Minimized = wantMin
        self.Minimized = wantMin
        self.MinimizeIcon.Image = wantMin and Kit.Icons.maximize or Kit.Icons.minus
        if self.HideSearchPanel then self.HideSearchPanel() end
        if wantMin then
            if self.Intro and self.Intro.Visible then self:StopIntro() end
            closeOverlays()
            unsubMini = self:SubscribePerf(paintPills)
        elseif unsubMini then
            unsubMini()
            unsubMini = nil
        end
        self:RefreshHeader()
        self:SweepStaleOverlays()
        if wantMin and self.LayoutMinBar then self:LayoutMinBar() end
        local scale = math.max(self.UIScale.Scale, 0.01)
        local sign = wantMin and -1 or 1
        local dx = (self.BaseW - self.MiniW) / 2 * scale * sign
        local dy = (self.BaseH - self.HeaderH) / 2 * scale * sign
        Motor.Finish(self.Body)
        local p, size, area = self.Body.Position, self.Body.Size, self:GetArea()
        self.MiniRest = UDim2.new(p.X.Scale + dx / area.X, p.X.Offset, p.Y.Scale + dy / area.Y, p.Y.Offset)
        self.Body.ClipsDescendants = true
        self.Body.AnchorPoint = Vector2.zero
        self.Body.Position = UDim2.new(p.X.Scale - size.X.Offset * scale / 2 / area.X, p.X.Offset,
            p.Y.Scale - size.Y.Offset * scale / 2 / area.Y, p.Y.Offset)
        if not wantMin then self.MainContainer.Visible = true end
        Motor.Tween(self.Body, {
            Size = wantMin and UDim2.fromOffset(self.MiniW, self.HeaderH) or UDim2.fromOffset(self.BaseW, self.BaseH),
        }, wantMin and 0.3 or 0.34, "Quint.Out", function() Finish(wantMin) end)
        task.delay(0.45, function()
            if minTween then Finish(wantMin) end
        end)
    end
    self.SetMinimized = function(a, b)
        local want = a
        if a == self then want = b end
        if want == nil then want = not Minimized end
        SetMinimized(want == true)
    end
    self.MinimizeButton.Activated:Connect(function()
        SetMinimized(not Minimized)
    end)
    local theme = self:Theme()
    local BlurOverlay = h("Frame", {
        Name = "BlurOverlay", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), Visible = false, Active = true, ZIndex = 40,
        Children = {
            corner(R.Window),
            h("TextButton", {
                Name = "ClickBlocker", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 1, 0), Text = "", AutoButtonColor = false, Active = true, ZIndex = 40,
            }),
        },
    }, self.Body)
    local Dialog = h("Frame", {
        Name = "ConfirmDialog", BackgroundColor3 = theme.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(340, 180), Visible = false, Active = true, ZIndex = 41,
        Children = { corner(R.Window) },
    }, BlurOverlay)
    tlabel("Are you sure?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.new(1, -48, 0, 22),
        Font = Enum.Font.GothamBold, TextSize = 17, Color = theme.Text, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    tlabel("Close and destroy interface?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.new(1, -48, 0, 18),
        Font = Enum.Font.Gotham, TextSize = 13, Color = theme.SubText, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    local ConfirmBtn = dialogButton(self, Dialog, "Yes", {
        Kind = "danger", Name = "ConfirmButton", Anchor = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24),
        Size = UDim2.new(0.5, -30, 0, 40),
    })
    local CancelBtn = dialogButton(self, Dialog, "No", {
        Kind = "quiet", Name = "CancelButton", Anchor = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24),
        Size = UDim2.new(0.5, -30, 0, 40),
    })
    ConfirmBtn.Parent.ZIndex = 42
    CancelBtn.ZIndex = 42
    local function showConfirm(on)
        BlurOverlay.Visible = on
        Dialog.Visible = on
        if on then
            Motor.CancelAll(Dialog)
            Dialog.Position = UDim2.new(0.5, 0, 0.5, 16)
            Motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.26, "Quint.Out")
        end
    end
    self.CloseButton.Activated:Connect(function()
        if Minimized then SetMinimized(false) end
        closeOverlays()
        showConfirm(true)
    end)
    ConfirmBtn.Activated:Connect(function()
        showConfirm(false)
        self:DestroyWithSticker()
    end)
    CancelBtn.Activated:Connect(function() showConfirm(false) end)
    self:InitOptions()
    local _, _, _, OpenCredits, CloseCredits, IsCreditsOpen = self:MakeLazyOverlay(
        "Credits", Kit.Icons.users, 460, 440, nil, function(scroll) self:BuildCredits(scroll) end,
        "The people behind this script", { Ripple = true })
    self.OpenCredits, self.CloseCredits, self.CreditsOpen = OpenCredits, CloseCredits, IsCreditsOpen
    local _, _, _, OpenSettings, CloseSettings, IsSettingsOpen = self:MakeLazyOverlay(
        "Settings", Kit.Icons.settings, 500, 480, nil, function(scroll) self:BuildSettings(scroll) end,
        "Interface, themes and performance")
    self.OpenSettings, self.CloseSettings, self.SettingsOpen = OpenSettings, CloseSettings, IsSettingsOpen
    local _, _, _, OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen = self:MakeLazyOverlay(
        "Notifications", Kit.Icons.bell, 520, 500, nil, function(scroll) self:BuildNotificationCenter(scroll) end,
        "Everything the script has told you")
    self.OpenNoticeCenter, self.CloseNoticeCenter, self.NoticeCenterOpen = OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen
    local _, _, _, OpenSaveManager, CloseSaveManager, IsSaveManagerOpen = self:MakeLazyOverlay(
        "Save Manager", Kit.Icons.save, 540, 500, nil, function(scroll) self:BuildSaveManager(scroll) end,
        "Keep and restore your configurations")
    self.OpenSaveManager, self.CloseSaveManager, self.SaveManagerOpen = OpenSaveManager, CloseSaveManager, IsSaveManagerOpen
    local function afterExpand(fn)
        if Minimized then
            SetMinimized(false)
            task.delay(0.4, fn)
        else
            fn()
        end
    end
    local panels = {
        Credits = { OpenCredits, CloseCredits, IsCreditsOpen },
        Settings = { OpenSettings, CloseSettings, IsSettingsOpen },
        Saves = { OpenSaveManager, CloseSaveManager, IsSaveManagerOpen },
        Notices = { OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen },
    }
    local function openPanel(key)
        if self.OpenDropdown then self.OpenDropdown() end
        for name, panel in pairs(panels) do
            if name ~= key and panel[3]() then panel[2]() end
        end
        panels[key][1]()
        if key == "Notices" then
            task.delay(0.5, function()
                self.Library.Notifications:MarkAllRead()
            end)
        end
    end
    self.CreditsBtn.Activated:Connect(function()
        afterExpand(function() openPanel("Credits") end)
    end)
    self.SettingsBtn.Activated:Connect(function()
        afterExpand(function() openPanel("Settings") end)
    end)
    if self.NoticeBtn then
        self.NoticeBtn.Activated:Connect(function()
            afterExpand(function() openPanel("Notices") end)
        end)
    end
    self.SaveManagerBtn.Activated:Connect(function()
        afterExpand(function()
            openPanel("Saves")
            if self.RefreshSaveManager then self:RefreshSaveManager() end
        end)
    end)
end
function WindowMT:BuildNotificationCenter(scroll)
    local window = self
    local theme = self:Theme()
    local R = Theme.Radius
    local TextService = game:GetService("TextService")
    local order = 0
    local function nextOrder()
        order = order + 1
        return order
    end
    local Filter = "all"
    local ListOn = window.Save:Get("_opt_NoticeList", false) == true
    local paint
    local paintChips

    local bar = Kit.card(self, scroll, { Name = "NoticeBar", Height = 44, Order = nextOrder() })
    local function barButton(name, text, x, w, role, fn, fromRight)
        local btn = h("TextButton", {
            Name = name, BackgroundColor3 = role and theme.Accent or theme.Tile, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "",
            AnchorPoint = fromRight and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
            Position = fromRight and UDim2.new(1, -x, 0.5, 0) or UDim2.new(0, x, 0.5, 0),
            Size = UDim2.fromOffset(w, 30), ZIndex = 4,
            Children = { corner(R.Chip) },
        }, bar)
        Helpers.label(text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
            Color = role and theme.OnAccent or theme.SubText, Align = Enum.TextXAlignment.Center,
            Truncate = true, ZIndex = 5, Parent = btn,
        })
        Kit.ripple(btn)
        btn.Activated:Connect(fn)
        return btn
    end
    local countLabel = Helpers.label("", {
        Name = "NoticeCount", Position = UDim2.new(0, 14, 0, 0), Size = UDim2.fromOffset(220, 44),
        Font = Enum.Font.GothamMedium, TextSize = 12, Color = theme.Mute, Align = Enum.TextXAlignment.Left,
        Truncate = true, ZIndex = 4, Parent = bar,
    })
    barButton("ClearAll", "CLEAR ALL", 14, 96, false, function()
        window.Library.Notifications:ClearLog()
    end, true)

    local enableGroup = h("TextButton", {
        Name = "EnableList", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -122, 0.5, 0),
        Size = UDim2.fromOffset(84, 30), ZIndex = 5,
    }, bar)
    local toggleLabel, box, edge, check
    local function paintToggle(on, animate)
        local th = window:Theme()
        local goal = { TextColor3 = on and th.Text or th.SubText }
        if animate == false then Motor.Set(toggleLabel, goal) else Motor.Tween(toggleLabel, goal, 0.16, "Quad.Out") end
        box.BackgroundColor3 = on and th.Accent or th.Track
        check.Visible = on
        edge.Color = on and th.Accent or th.Line
        edge.Transparency = on and 0 or 0.45
    end
    box = h("Frame", {
        Name = "Box", BackgroundColor3 = ListOn and theme.Accent or theme.Track, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(18, 18),
        ZIndex = 5, Children = { corner(R.Small) },
    }, enableGroup)
    edge = stroke(ListOn and theme.Accent or theme.Line, ListOn and 0 or 0.45, 1)
    edge.Parent = box
    check = Kit.icon(box, Kit.Icons.check, 14, theme.OnAccent, {
        Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Visible = ListOn, ZIndex = 6,
    })
    toggleLabel = Helpers.label("Enable", {
        Name = "Label", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 1, 0),
        Font = Enum.Font.GothamBold, TextSize = 12, Color = theme.Text,
        Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 5, Parent = enableGroup,
    })
    paintToggle(ListOn, false)
    enableGroup.Activated:Connect(function()
        ListOn = not ListOn
        window.Save:ElementSave("_opt_NoticeList", ListOn)
        window.Library.Notifications:SetEnabled(ListOn)
        paintToggle(ListOn)
        paint()
    end)
    window.Library.Notifications.Enabled = ListOn

    local filters = { { "all", "All" }, { "success", "Success" }, { "warning", "Warning" }, { "error", "Error" }, { "info", "Info" } }
    local filterBar = Kit.card(self, scroll, { Name = "NoticeFilters", Height = 46, Order = nextOrder() })
    local chips = {}
    local gap, chipH = 6, 28
    local cursor = 12
    paintChips = function()
        for key, chip in pairs(chips) do
            local on = key == Filter
            Motor.Tween(chip.Frame, {
                BackgroundColor3 = on and theme.Accent or theme.Track,
            }, 0.18, "Quad.Out")
            Motor.Tween(chip.Label, {
                TextColor3 = on and theme.OnAccent or theme.SubText,
            }, 0.18, "Quad.Out")
        end
    end
    for index, entry in ipairs(filters) do
        local key, text = entry[1], entry[2]
        local w = math.max(52, math.floor(TextService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(400, 40)).X) + 22)
        local chip = h("TextButton", {
            Name = "Chip_" .. key, BackgroundColor3 = theme.Track, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, cursor, 0.5, 0),
            Size = UDim2.fromOffset(w, chipH), ZIndex = 4, Children = { corner(R.Small) },
        }, filterBar)
        local label = Helpers.label(text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12, Color = theme.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 5, Parent = chip,
        })
        Kit.ripple(chip)
        chip.Activated:Connect(function()
            Filter = key
            paintChips()
            paint()
        end)
        chips[key] = { Frame = chip, Label = label }
        cursor = cursor + w + gap
    end
    paintChips()

    local list = h("Frame", {
        Name = "NoticeList", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(),
        Children = { h("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) },
    }, scroll)

    local EmptyLabel = Helpers.label("", {
        Name = "Empty", Size = UDim2.new(1, 0, 0, 120), Font = Enum.Font.GothamMedium, TextSize = 13,
        Color = theme.Mute, Align = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 3,
        LayoutOrder = 1, Parent = list,
    })
    EmptyLabel.Visible = false

    local function timeAgo(at)
        local delta = os.time() - (tonumber(at) or os.time())
        if delta < 5 then return "just now" end
        if delta < 60 then return delta .. "s ago" end
        if delta < 3600 then return math.floor(delta / 60) .. "m ago" end
        if delta < 86400 then return math.floor(delta / 3600) .. "h ago" end
        return math.floor(delta / 86400) .. "d ago"
    end

    local KIND_COLOR = { success = "Good", warning = "Warn", error = "Bad", info = "Accent" }
    local KIND_TEXT = { success = "Success", warning = "Warning", error = "Error", info = "Info" }

    paint = function()
        local log = window.Library.Notifications.Log or {}
        list.Visible = ListOn
        EmptyLabel.Visible = false
        if not ListOn then
            countLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
            EmptyLabel.Text = "The list is switched off. Tick \"Enable\" in the bar above to see your history."
            EmptyLabel.Position = UDim2.new(0, 0, 0, 46)
            EmptyLabel.Visible = true
            if window.NoticeBadgePaint then pcall(window.NoticeBadgePaint) end
            return
        end
        EmptyLabel.Position = UDim2.new(0, 0, 0, 0)
        EmptyLabel.Visible = false
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiObject") and child ~= EmptyLabel then child:Destroy() end
        end
        local shown = 0
        for _, entry in ipairs(log) do
            local kind = string.lower(tostring(entry.Type or "info"))
            local pass = Filter == "all" or Filter == kind
            if pass then
                shown = shown + 1
                local row = Kit.card(window, list, { Name = "NoticeRow", Height = 62, Order = shown })
                        row.MouseEnter:Connect(function()
                    Motor.Tween(row, { BackgroundColor3 = theme.Tile }, 0.14, "Quad.Out")
                end)
                row.MouseLeave:Connect(function()
                    Motor.Tween(row, { BackgroundColor3 = theme.Card }, 0.18, "Quad.Out")
                end)
                local accent = theme[KIND_COLOR[kind] or "Accent"]
                h("Frame", {
                    Name = "Edge", BackgroundColor3 = accent, BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(3, 42),
                    ZIndex = 3, Children = { corner(0, 1) },
                }, row)
                Kit.iconTile(window, row, entry.Icon or Kit.Icons.bell, 30, {
                    Position = UDim2.fromOffset(14, 16), Fill = theme.Track, Color = accent,
                })
                Helpers.label(entry.Title or "", {
                    Name = "Title", Position = UDim2.fromOffset(56, 12), Size = UDim2.new(1, -140, 0, 18),
                    Font = Enum.Font.GothamBold, TextSize = 13, Color = theme.Text,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(entry.Description or "", {
                    Name = "Desc", Position = UDim2.fromOffset(56, 30), Size = UDim2.new(1, -140, 0, 16),
                    Font = Enum.Font.Gotham, TextSize = 12, Color = theme.Mute,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(timeAgo(entry.At), {
                    Name = "Stamp", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12),
                    Size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamMedium, TextSize = 11,
                    Color = theme.Mute, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(KIND_TEXT[kind] or "Info", {
                    Name = "KindTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 30),
                    Size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamBold, TextSize = 11,
                    Color = accent, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = row,
                })
            end
        end
        countLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
        EmptyLabel.Visible = shown == 0
        EmptyLabel.Text = #log == 0 and "Nothing here yet. Toasts you receive will stack up in this list."
            or "No notifications match this filter."
        if window.NoticeBadgePaint then pcall(window.NoticeBadgePaint) end
    end
    paint()

    if self.UnsubNoticeLog then self.UnsubNoticeLog() end
    self.UnsubNoticeLog = self.Library.Notifications:SubscribeLog(function()
        if not ListOn then
            local log = window.Library.Notifications.Log or {}
            countLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
            return
        end
        if self.NoticeCenterOpen and self.NoticeCenterOpen() then paint() end
    end)
end
function WindowMT:PanelOpen()
    if self.ActivePanel and self.ActivePanel.IsOpen and self.ActivePanel.IsOpen() then return true end
    for _, probe in ipairs({ self.CreditsOpen, self.SettingsOpen, self.SaveManagerOpen, self.NoticeCenterOpen }) do
        if type(probe) == "function" then
            local ok, open = pcall(probe)
            if ok and open then return true end
        end
    end
    return false
end
function WindowMT:RefreshHeader()
    local mini, searching = self.Minimized == true, self.SearchOpen == true
    local tabs, field = self.TabContainer, self.SearchField
    self.SearchBarFrame.Visible = not mini
    self.SettingsBtn.Visible = not mini
    if self.NoticeBtn then self.NoticeBtn.Visible = not mini end
    if not mini then
        if self.PendingHeaderReflow then
            self.PendingHeaderReflow = false
            task.defer(function() if self.LayoutHeader then self:LayoutHeader() end end)
        else
            self.CreditsBtn.Visible = true
            self.SaveManagerBtn.Visible = true
        end
    else
        self.SaveManagerBtn.Visible = false
        self.CreditsBtn.Visible = false
        if self.NoticeBtn then self.NoticeBtn.Visible = false end
        self.SettingsBtn.Visible = false
    end
    self.StatsPills.Visible = mini
    local function showTabs(on)
        if tabs.Visible == on then return end
        tabs.Visible = on
        if on then
            task.delay(0.05, function()
                local owner = self.SearchActiveFrame and self.PageOwner[self.SearchActiveFrame]
                if owner and tabs.Visible then self:RevealTab(owner.Button) end
            end)
        end
    end
    if not field then
        showTabs(not mini and not searching)
        return
    end
    local show = searching and not mini
    local x, w = self.SearchX or 252, self.SearchW or 380
    local rest, full = UDim2.new(0, x, 0.5, 0), UDim2.fromOffset(w, 40)
    Motor.CancelAll(field)
    local icon, box = self.SearchFieldIcon, self.SearchBox
    if icon then Motor.CancelAll(icon) end
    if mini or show == field.Visible then
        field.Visible = show
        field.Position, field.Size = rest, full
        showTabs(not mini and not show)
        if icon then icon.ImageTransparency = 0 end
        return
    end
    local lite = Motor.Lite == true
    local narrow = math.min(44, w)
    local tucked, pinched = UDim2.new(0, x + w - narrow, 0.5, 0), UDim2.fromOffset(narrow, 40)
    showTabs(true)
    if show then
        field.Position, field.Size, field.Visible = tucked, pinched, true
        if icon and not lite then
            icon.ImageTransparency = 1
            Motor.Tween(icon, { ImageTransparency = 0 }, 0.18, "Sine.Out")
        end
        if box and not lite then
            local th = self:Theme()
            box.PlaceholderColor3 = th.Card
            Motor.Tween(box, { PlaceholderColor3 = th.Mute }, 0.22, "Sine.Out")
        end
        Motor.Tween(field, { Position = rest, Size = full }, lite and 0.16 or 0.26, lite and "Quint.Out" or "Cubic.Out", function()
            if self.SearchOpen and not self.Minimized then showTabs(false) end
        end)
    else
        field.Position, field.Size = rest, full
        Motor.Tween(field, { Position = tucked, Size = pinched }, lite and 0.14 or 0.2, "Cubic.InOut", function()
            if not self.SearchOpen then
                field.Visible = false
                field.Position, field.Size = rest, full
            end
        end)
    end
end
local function readPing()
    local ok, value = pcall(function()
        local item = game:GetService("Stats").Network.ServerStatsItem
        local ping = item and item:FindFirstChild("Data Ping")
        return ping and ping:GetValue()
    end)
    return ok and tonumber(value) or nil
end
function WindowMT:SamplePerf()
    local perf = self.Perf
    local now = os.clock()
    local dt = now - perf.last
    if dt > 0.2 and perf.frames > 0 then perf.fps = math.clamp(perf.frames / dt, 1, 999) end
    perf.frames, perf.last = 0, now
    perf.ping = readPing() or perf.ping
    for sub in pairs(perf.subs) do pcall(sub.fn, perf.fps, perf.ping) end
end
function WindowMT:StopPerf()
    local perf = self.Perf
    if not perf then return end
    perf.token = perf.token + (1)
    if perf.beat then
        perf.beat:Disconnect()
        perf.beat = nil
    end
end
function WindowMT:SubscribePerf(fn)
    local perf = self.Perf
    local sub = { fn = fn }
    perf.subs[sub] = true
    perf.count = perf.count + (1)
    if perf.count == 1 and not self.Cleaned then
        perf.frames, perf.last = 0, os.clock()
        local function StartBeat()
            if not perf.beat and self.UIVisible then
                perf.frames, perf.last = 0, os.clock()
                perf.beat = RunService.Heartbeat:Connect(function()
                    perf.frames = perf.frames + 1
                end)
            end
        end
        StartBeat()
        perf.token = perf.token + (1)
        local token = perf.token
        task.spawn(function()
            while perf.token == token do
                task.wait(1)
                if perf.token ~= token then return end
                if self.UIVisible then
                    StartBeat()
                    self:SamplePerf()
                else
                    if perf.beat then
                        perf.beat:Disconnect()
                        perf.beat = nil
                    end
                    perf.frames, perf.last = 0, os.clock()
                end
            end
        end)
    end
    pcall(fn, perf.fps, perf.ping)
    return function()
        if not perf.subs[sub] then return end
        perf.subs[sub] = nil
        perf.count = perf.count - (1)
        if perf.count == 0 then self:StopPerf() end
    end
end
local RoleKey = { ServerOwner = "Warn", MainDeveloper = "AccentLight", Tester = "Good" }
local function roleColor(th, role)
    local key = RoleKey[role]
    if key then return th[key] end
    if role == "WebDesigner" then return C(100, 200, 255) end
    return th.AccentLight
end
function WindowMT:BuildCredits(scroll)
    local Credits = self.Config.Credits or {}
    local theme = self:Theme()
    if #Credits == 0 then
        tlabel("No credits were provided.", {
            Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamMedium, TextSize = 13, Color = theme.Mute,
            Align = Enum.TextXAlignment.Center, Parent = scroll,
        })
        return
    end
    Kit.sectionTitle(self, scroll, "Contributors", 0)
    for index, v in ipairs(Credits) do
        local role = v.Role or "Developer"
        local name = v.Name or "Unknown"
        local socialUrl = v.Url or ""
        local right = socialUrl ~= "" and 124 or 20
        local Card = Kit.card(self, scroll, { Name = "CreditCard", Height = 68, Order = index })
        local Avatar = h("Frame", {
            Name = "Avatar", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(40, 40), Children = { corner(0, 1) },
        }, Card)
        Helpers.label(string.upper(string.sub(tostring(name), 1, 1)), {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 17, Color = roleColor(theme, role),
            Align = Enum.TextXAlignment.Center, Parent = Avatar,
        })
        Helpers.label(name, {
            Position = UDim2.fromOffset(68, 14), Size = UDim2.new(1, -(68 + right), 0, 20),
            Font = Enum.Font.GothamBold, TextSize = 15, Color = theme.Text, Truncate = true, Parent = Card,
        })
        Helpers.label(role, {
            Position = UDim2.fromOffset(68, 36), Size = UDim2.new(1, -(68 + right), 0, 16),
            Font = Enum.Font.GothamMedium, TextSize = 13, Color = roleColor(theme, role), Truncate = true, Parent = Card,
        })
        if socialUrl ~= "" then
            local capturedUrl = socialUrl
            local SocialBtn = h("TextButton", {
                Name = "CopyLink", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = theme.Well, BorderSizePixel = 0,
                Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(96, 32), AutoButtonColor = false, Text = "",
                Children = { corner(Theme.Radius.Chip) },
            }, Card)
            local SocialBtnLabel = Helpers.label("COPY LINK", {
                Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 12, Color = roleColor(theme, role),
                Align = Enum.TextXAlignment.Center, Parent = SocialBtn,
            })
            Kit.ripple(SocialBtn)
            SocialBtn.Activated:Connect(function()
                pcall(function() (setclipboard or toclipboard)(capturedUrl) end)
                SocialBtnLabel.Text = "COPIED"
                SocialBtnLabel.TextColor3 = self:Theme().Good
                task.delay(1.4, function()
                    SocialBtnLabel.Text = "COPY LINK"
                    SocialBtnLabel.TextColor3 = roleColor(self:Theme(), role)
                end)
                self.Library:Notify({ Title = name, Description = "Profile link copied to clipboard!" }, { Time = 2 })
            end)
        end
    end
end
return {
    dialogButton = dialogButton,
    readableOn = readableOn,
    rowButton = rowButton,
}

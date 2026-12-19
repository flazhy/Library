return function(Dependencies)
    local motor = Dependencies.Motor
    local theme = Dependencies.Theme
    local Helpers = Dependencies.Helpers
    local kit = Dependencies.Kit
    local TextService = game:GetService("TextService")
    local h, c = Helpers.h, Helpers.C
    local Corner, Stroke = Helpers.corner, Helpers.stroke
    local white = Color3.new(1, 1, 1)
    local FULL_W, pad, icon1, gap = 288, 12, 30, 10
    local SLOT_GAP = 8
    local EXIT_SLIDE, EXIT_FOLD, EXIT_REACH = 0.3, 0.26, 72
    local chip = icon1 + pad * 2
    local TEXT_W = FULL_W - pad * 2 - icon1 - gap
    local DESC_SIZE = 13
    local kinds = {
        success = { kit.Icons.checkCircle, "Good" },
        warning = { kit.Icons.alert, "Warn" },
        error = { kit.Icons.xCircle, "Bad" },
        info = { kit.Icons.info, "Accent" },
    }
    local Notification = {}
    Notification.__index = Notification
    function Notification.new(CoreGui1, ThemeColorFn)
        local self = setmetatable({}, Notification)
        self.CoreGui = CoreGui1
        self.ThemeColor = ThemeColorFn or function() return c(150, 96, 255) end
        self.ActiveMessages = {}
        self.ActiveById = {}
        self.Live = {}
        self.Log = {}
        self.LogCap = 120
        self.LogHooks = {}
    
        self.Enabled = nil
        return self
    end
    function Notification:IsEnabled()
        if self.Enabled ~= nil then return self.Enabled end
        return true
    end
    function Notification:SetEnabled(on)
        self.Enabled = on == true
        for h in pairs(self.LogHooks) do pcall(h, nil) end
    end
    function Notification:PushLog(cfg, kind, Accent1, IconId, Buttons1)
        if not self:IsEnabled() then return nil end
        local entry = {
            Title = cfg.Title or "Notification",
            Description = cfg.Description or "",
            kind = kind,
            Type = string.lower(tostring(cfg.Type or cfg.Kind or "info")),
            Accent = Accent1,
            Icon = IconId,
            At = os.time(),
            Clock = os.clock(),
            Buttons = Buttons1,
            Read = false,
        }
        table.insert(self.Log, 1, entry)
        while #self.Log > self.LogCap do table.remove(self.Log) end
        for h in pairs(self.LogHooks) do pcall(h, entry) end
        return entry
    end
    function Notification:SubscribeLog(fn)
        if type(fn) ~= "function" then return function() end end
        self.LogHooks[fn] = true
        return function() self.LogHooks[fn] = nil end
    end
    function Notification:ClearLog()
        self.Log = {}
        for h in pairs(self.LogHooks) do pcall(h, nil) end
    end
    function Notification:UnreadCount()
        local n = 0
        for _,e in ipairs(self.Log) do
            if not e.Read then n = n + 1 end
        end
        return n
    end
    function Notification:MarkAllRead()
        for _,e in ipairs(self.Log) do e.Read = true end
        for h in pairs(self.LogHooks) do pcall(h, nil) end
    end
    function Notification:Retheme()
        for p in pairs(self.Live) do pcall(p) end
    end
    function Notification:Init()
        if self.GUI then return end
        local ScreenGui = h("ScreenGui", {
            Name = Helpers.RandomName(),
            ZIndexBehavior = Enum.ZIndexBehavior.Global,
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
        }, self.CoreGui)
        Helpers.Protect(ScreenGui, self.CoreGui)
        self.GUI = h("Frame", {
            Name = "STX_Notification",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -20, 1, -52),
            Position = UDim2.new(1, -10, 0, 10),
            AnchorPoint = Vector2.new(1, 0),
            ZIndex = 999,
            Children = {
                h("UIListLayout", {
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 0),
                }),
            },
        }, ScreenGui)
    end
    local function NormalizeButtons(cfg, extra)
        local raw = cfg.Buttons or cfg.Button or cfg.Actions or cfg.Options or (extra and (extra.Buttons or extra.Actions))
        local list = {}
        if type(raw) == "string" then
            table.insert(list, { Text = raw, Callback = cfg.Callback })
        elseif type(raw) == "table" then
            if raw.Text or raw.Name or raw.Title then
                table.insert(list, {
                    Text = raw.Text or raw.Name or raw.Title or "Okay",
                    Callback = raw.Callback or raw.OnClick or raw.Function,
                    Primary = raw.Primary or raw.IsPrimary,
                })
            elseif #raw > 0 then
                for _,b in ipairs(raw) do
                    if type(b) == "string" then
                        table.insert(list, { Text = b })
                    elseif type(b) == "table" then
                        table.insert(list, {
                            Text = b.Text or b.Name or b.Title or "Button",
                            Callback = b.Callback or b.OnClick or b.Function,
                            Primary = b.Primary or b.IsPrimary,
                        })
                    end
                end
            else
                for n,c in pairs(raw) do
                    table.insert(list, {
                        Text = tostring(n),
                        Callback = type(c) == "function" and c or (type(c) == "table" and (c.Callback or c.OnClick or c.Function)),
                        Primary = type(c) == "table" and (c.Primary or c.IsPrimary),
                    })
                end
            end
        end
        return list
    end
    local PRIMARY_WORDS = { okay = true, ["ok"] = true, yes = true, confirm = true, accept = true, apply = true }
    local function ResolveIcon(value, Fallback)
        if type(value) ~= "string" or value == "" then return Fallback end
        if kit.Icons[value] then return kit.Icons[value] end
        if value:find("^rbxassetid://") or value:find("^rbxasset://") then return value end
        if value:find("^%d+$") then return "rbxassetid://" .. value end
        return Fallback
    end
    function Notification:Notify(cfg, extra)
        if not self.GUI then self:Init() end
        cfg = cfg or {}
        extra = extra or {}
        local title = cfg.Title or "Notification"
        local Description = cfg.Description or ""
        local DisplayTime = extra.Time or 3
        if cfg.Id then
            local Existing = self.ActiveById[cfg.Id]
            if Existing and Existing.Host and Existing.Host.Parent and not Existing.isDismissed then
                if Existing.TitleLabel and Existing.TitleLabel.Parent then Existing.TitleLabel.Text = title end
                if Existing.DescLabel and Existing.DescLabel.Parent then Existing.DescLabel.Text = Description end
                if Existing.ResetTimer then Existing.ResetTimer(DisplayTime) end
                return Existing
            end
        end
        local MessageKey = title .. "||" .. Description
        if self.ActiveMessages[MessageKey] then return end
        self.ActiveMessages[MessageKey] = true
        local ButtonsList = NormalizeButtons(cfg, extra)
        local HasButtons = #ButtonsList > 0
        local pick = self.ThemeColor
        local kind = kinds[string.lower(tostring(cfg.Type or cfg.Kind or ""))]
        local Accent1 = kind and pick(kind[2]) or pick("Accent")
        local IconId = ResolveIcon(cfg.Icon, kind and kind[1] or kit.Icons.bell)
        self:PushLog(cfg, kind and (cfg.Type or cfg.Kind) or "info", Accent1, IconId, ButtonsList)
        local DescFont = Enum.Font.Gotham
        local DescHeight = 0
        if Description ~= "" then
            DescHeight = math.max(TextService:GetTextSize(Description, DESC_SIZE, DescFont, Vector2.new(TEXT_W, 10000)).Y, 14)
        end
        local HeadHeight = math.max(icon1, 16 + 2 + DescHeight)
        local TotalHeight = pad + HeadHeight + (HasButtons and (gap + 28) or 0) + gap + 3 + pad
        local host = h("Frame", {
            Name = "Toast", AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.fromOffset(FULL_W, 0), ZIndex = 1000,
        }, self.GUI)
        local CardStroke = Stroke(Accent1, 0.55, 1)
        local card = h("Frame", {
            Name = "Card", BackgroundColor3 = white, BorderSizePixel = 0, ClipsDescendants = true,
            Size = UDim2.new(1, 0, 1, -SLOT_GAP), ZIndex = 1001,
            Children = { Corner(12), CardStroke },
        }, host)
        local CardTone = kit.tone(card, Accent1, Accent1, 0)
        local body = h("Frame", {
            Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 1002,
            Children = {
                h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap) }),
                Helpers.padding(pad, pad, pad, pad),
            },
        }, card)
        local head = h("Frame", {
            Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, icon1), AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1, ZIndex = 1002,
        }, body)
        local IconTile = h("Frame", {
            Name = "IconTile", BackgroundColor3 = white, BorderSizePixel = 0, Size = UDim2.fromOffset(icon1, icon1), ZIndex = 1003,
            Children = { Corner(8) },
        }, head)
        local TileTone = kit.tone(IconTile, Accent1, Accent1, 45)
        local icon2 = kit.icon(IconTile, IconId, 16, white, {
            Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 1004,
        })
        local TextCol = h("Frame", {
            Name = "TextColumn", BackgroundTransparency = 1, Position = UDim2.fromOffset(icon1 + gap, 0),
            Size = UDim2.new(1, -(icon1 + gap), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 1003,
            Children = { h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) },
        }, head)
        local TitleRow = h("Frame", {
            Name = "TitleRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 1003,
        }, TextCol)
        local TitleLabel = Helpers.label(title, {
            Size = UDim2.new(1, -44, 1, 0), Font = Enum.Font.GothamBold, TextSize = 14, Color = pick("Text"),
            Truncate = true, TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
        })
        local CooldownLabel = Helpers.label("(" .. math.ceil(DisplayTime) .. "s)", {
            Anchor = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 40, 1, 0),
            Font = Enum.Font.GothamMedium, TextSize = 12, Color = pick("Mute"), Align = Enum.TextXAlignment.Right,
            TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
        })
        local DescLabel = Helpers.label(Description, {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = DescFont, TextSize = DESC_SIZE,
            Color = pick("SubText"), Wrapped = true, VAlign = Enum.TextYAlignment.Top, TextTransparency = 1,
            Visible = Description ~= "", LayoutOrder = 2, ZIndex = 1004, Parent = TextCol,
        })
        local CreatedButtons = {}
        if HasButtons then
            local ButtonRow = h("Frame", {
                Name = "ButtonRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2, ZIndex = 1003,
                Children = {
                    h("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 8),
                    }),
                },
            }, body)
            local count = #ButtonsList
            local width = UDim2.new(1 / count, -math.floor(8 * (count - 1) / count), 1, 0)
            for i,d in ipairs(ButtonsList) do
                local text = d.Text or "Button"
                local Primary1 = d.Primary
                if Primary1 == nil then Primary1 = count == 1 or PRIMARY_WORDS[string.lower(text)] == true end
                local fill = pick("Tile")
                local slot = h("Frame", {
                    Name = "Slot_" .. i, BackgroundTransparency = 1, Size = width, LayoutOrder = i, ZIndex = 1003,
                }, ButtonRow)
                local face
                local FaceTone
                if Primary1 then
                    face = h("Frame", {
                        Name = "Fill", BackgroundColor3 = white, BackgroundTransparency = 1,
                        Size = UDim2.fromScale(1, 1), ZIndex = 1003, Children = { Corner(8) },
                    }, slot)
                    FaceTone = kit.tone(face, Accent1, Accent1, 90)
                end
                local btn = h("TextButton", {
                    Name = "Button_" .. i, BackgroundColor3 = fill, BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1), LayoutOrder = i, ZIndex = 1004, AutoButtonColor = false, Font = Enum.Font.GothamBold,
                    text = text, TextSize = 13, TextColor3 = Primary1 and white or pick("SubText"), TextTransparency = 1,
                    Children = { Corner(8) },
                }, slot)
                table.insert(CreatedButtons, { Instance = btn, data = d, Primary = Primary1, fill = fill, face = face, FaceTone = FaceTone })
            end
        end
        local track = h("Frame", {
            Name = "ProgressBarBackground", BackgroundColor3 = pick("Track"), BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 3), LayoutOrder = 3, ZIndex = 1003, Children = { Corner(0, 1) },
        }, body)
        local fill1 = h("Frame", {
            Name = "ProgressBarFill", BackgroundColor3 = white, BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 1004, Children = { Corner(0, 1) },
        }, track)
        local FillTone = kit.tone(fill1, Accent1, Accent1, 0)
        local function paint()
            local KindColor = kind and pick(kind[2]) or pick("Accent")
            local dark = theme.mix(pick("Body"), Color3.new(0, 0, 0), 0.4)
            local on = KindColor == pick("Accent") and pick("OnAccent") or theme.onColor(KindColor, dark)
            local hi = theme.mix(KindColor, white, 0.2)
            local lo = theme.mix(KindColor, Color3.new(0, 0, 0), 0.3)
            CardTone.Color = ColorSequence.new(theme.mix(pick("Card"), KindColor, 0.34), pick("Body"))
            CardStroke.Color = KindColor
            TileTone.Color = ColorSequence.new(hi, lo)
            icon2.ImageColor3 = on
            FillTone.Color = ColorSequence.new(lo, hi)
            track.BackgroundColor3 = pick("Track")
            TitleLabel.TextColor3 = pick("Text")
            CooldownLabel.TextColor3 = pick("Mute")
            DescLabel.TextColor3 = pick("SubText")
            for _,b in ipairs(CreatedButtons) do
                if b.FaceTone then
                    b.FaceTone.Color = ColorSequence.new(hi, lo)
                    b.Instance.TextColor3 = on
                else
                    b.Instance.TextColor3 = pick("SubText")
                    b.Fill = pick("Tile")
                    b.Instance.BackgroundColor3 = b.Fill
                end
            end
        end
        paint()
        self.Live[paint] = true
        local level = 1
        local function ApplyFade(v)
            level = v
            TitleLabel.TextTransparency = v
            CooldownLabel.TextTransparency = v
            DescLabel.TextTransparency = v
            track.BackgroundTransparency = math.clamp(0.55 + v * 0.45, 0, 1)
            fill1.BackgroundTransparency = v
            for _,b in ipairs(CreatedButtons) do
                if b.Face then
                    b.Face.BackgroundTransparency = v
                else
                    b.Instance.BackgroundTransparency = math.clamp(0.1 + v * 0.9, 0, 1)
                end
                b.Instance.TextTransparency = v
            end
        end
        local fade = setmetatable({}, {
            __index = function(_, k)
                if k == "v" then return level end
                return nil
            end,
            __newindex = function(_, k, v)
                if k == "v" then ApplyFade(v) end
            end,
        })
        ApplyFade(1)
        local IsDismissed = false
        local Expanded = false
        local HandleRef
        local function CurrentHeight()
            local sizey = host.AbsoluteSize.Y
            local ui = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
            local scale = ui and ui.Scale > 0 and ui.Scale or 1
            if sizey > 0 then return math.max(sizey / scale - SLOT_GAP, 1) end
            return TotalHeight
        end
        local function refit()
            if IsDismissed or not Expanded or not host.Parent then return end
            local Needed = body.AbsoluteSize.Y
            if Needed <= 0 then return end
            local ui = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
            local scale = ui and ui.Scale > 0 and ui.Scale or 1
            Needed = Needed / scale
            if math.abs(Needed - TotalHeight) > 0.75 then
                TotalHeight = Needed
                motor.Tween(host, { Size = UDim2.fromOffset(FULL_W, Needed + SLOT_GAP) }, 0.2, "Quad.Out")
            end
        end
        local function DismissNotification()
            if IsDismissed then return end
            IsDismissed = true
            if HandleRef then HandleRef.isDismissed = true end
            motor.CancelAll(fill1)
            motor.CancelAll(host)
            motor.CancelAll(card)
            local from = CurrentHeight()
            host.Size = UDim2.fromOffset(FULL_W, from + SLOT_GAP)
            card.Size = UDim2.fromOffset(FULL_W, from)
            card.Position = UDim2.fromOffset(0, 0)
            motor.Tween(card, { Position = UDim2.fromOffset(FULL_W + EXIT_REACH, 0) }, EXIT_SLIDE, "Quad.In")
            task.wait(EXIT_SLIDE * 0.75)
            motor.Tween(host, { Size = UDim2.fromOffset(FULL_W, 0) }, EXIT_FOLD, "Quint.InOut")
            task.wait(EXIT_FOLD + 0.03)
            if host and host.Parent then host:Destroy() end
            self.ActiveMessages[MessageKey] = nil
            self.Live[paint] = nil
            if cfg.Id then self.ActiveById[cfg.Id] = nil end
        end
        for _,b in ipairs(CreatedButtons) do
            local inst, data = b.Instance, b.Data
            inst.Activated:Connect(function()
                if IsDismissed then return end
                if type(data.Callback) == "function" then
                    task.spawn(function()
                        local NoException, CallbackFailure = pcall(data.Callback)
                        if not NoException then warn("[Notification Callback Error]: " .. tostring(CallbackFailure)) end
                    end)
                end
                task.spawn(DismissNotification)
            end)
        end
        local Remaining = DisplayTime
        local function RunProgress(Seconds)
            motor.CancelAll(fill1)
            fill1.Size = UDim2.new(1, 0, 1, 0)
            motor.Tween(fill1, { Size = UDim2.new(0, 0, 1, 0) }, math.max(Seconds, 0.05), "Linear")
        end
        card.Position = UDim2.fromOffset(24, 0)
        motor.Tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.32, "Quint.Out")
        motor.Tween(host, { Size = UDim2.fromOffset(FULL_W, TotalHeight + SLOT_GAP) }, 0.32, "Quint.Out")
        task.delay(0.04, function()
            if IsDismissed then return end
            Expanded = true
            motor.Tween(fade, { v = 0 }, 0.26, "Sine.Out")
            RunProgress(DisplayTime)
        end)
        task.delay(0.6, refit)
        task.delay(1.4, refit)
        task.spawn(function()
            while Remaining > 0 and not IsDismissed do
                if CooldownLabel and CooldownLabel.Parent then
                    CooldownLabel.Text = "(" .. math.ceil(Remaining) .. "s)"
                end
                task.wait(1)
                Remaining = Remaining - (1)
            end
            if not IsDismissed then DismissNotification() end
        end)
        local Handle = {
            Host = host, TitleLabel = TitleLabel, DescLabel = DescLabel, CooldownLabel = CooldownLabel,
            ResetTimer = function(NewTime)
                Remaining = NewTime or DisplayTime
                if CooldownLabel and CooldownLabel.Parent then
                    CooldownLabel.Text = "(" .. math.ceil(Remaining) .. "s)"
                end
                if Expanded and not IsDismissed then RunProgress(Remaining) end
                task.delay(0.05, refit)
            end,
            Dismiss = function() task.spawn(DismissNotification) end,
            IsDismissed = false,
        }
        HandleRef = Handle
        if cfg.Id then self.ActiveById[cfg.Id] = Handle end
        return Handle
    end
    return Notification
end

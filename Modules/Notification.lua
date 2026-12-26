local Library = ...
local Helpers, Kit, Motor, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local TextService = game:GetService("TextService")
local h, C = Helpers.h, Helpers.C
local corner, stroke = Helpers.corner, Helpers.stroke
local WHITE = Color3.new(1, 1, 1)
local FULL_W, PAD, ICON, GAP = 288, 12, 30, 10
local SLOT_GAP = 8
local EXIT_SLIDE, EXIT_FOLD, EXIT_REACH = 0.3, 0.26, 72
local CHIP = ICON + PAD * 2
local TEXT_W = FULL_W - PAD * 2 - ICON - GAP
local DESC_SIZE = 13
local KINDS = {
    success = { Kit.Icons.checkCircle, "Good" },
    warning = { Kit.Icons.alert, "Warn" },
    error = { Kit.Icons.xCircle, "Bad" },
    info = { Kit.Icons.info, "Accent" },
}
local Notification = {}
Notification.__index = Notification
function Notification.new(coreGui, themeColorFn)
    local self = setmetatable({}, Notification)
    self.CoreGui = coreGui
    self.ThemeColor = themeColorFn or function() return C(150, 96, 255) end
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
    for hook in pairs(self.LogHooks) do pcall(hook, nil) end
end
function Notification:PushLog(cfg, kind, accent, iconId, buttons)
    if not self:IsEnabled() then return nil end
    local entry = {
        Title = cfg.Title or "Notification",
        Description = cfg.Description or "",
        Kind = kind,
        Type = string.lower(tostring(cfg.Type or cfg.Kind or "info")),
        Accent = accent,
        Icon = iconId,
        At = os.time(),
        Clock = os.clock(),
        Buttons = buttons,
        Read = false,
    }
    table.insert(self.Log, 1, entry)
    while #self.Log > self.LogCap do table.remove(self.Log) end
    for hook in pairs(self.LogHooks) do pcall(hook, entry) end
    return entry
end
function Notification:SubscribeLog(fn)
    if type(fn) ~= "function" then return function() end end
    self.LogHooks[fn] = true
    return function() self.LogHooks[fn] = nil end
end
function Notification:ClearLog()
    self.Log = {}
    for hook in pairs(self.LogHooks) do pcall(hook, nil) end
end
function Notification:UnreadCount()
    local n = 0
    for _, entry in ipairs(self.Log) do
        if not entry.Read then n = n + 1 end
    end
    return n
end
function Notification:MarkAllRead()
    for _, entry in ipairs(self.Log) do entry.Read = true end
    for hook in pairs(self.LogHooks) do pcall(hook, nil) end
end
function Notification:Retheme()
    for paint in pairs(self.Live) do pcall(paint) end
end
function Notification:Init()
    if self.GUI then return end
    local screenGui = h("ScreenGui", {
        Name = Helpers.RandomName(),
        ZIndexBehavior = Enum.ZIndexBehavior.Global,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
    }, self.CoreGui)
    Helpers.Protect(screenGui, self.CoreGui)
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
    }, screenGui)
end
local function normalizeButtons(cfg, extra)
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
            for _, btn in ipairs(raw) do
                if type(btn) == "string" then
                    table.insert(list, { Text = btn })
                elseif type(btn) == "table" then
                    table.insert(list, {
                        Text = btn.Text or btn.Name or btn.Title or "Button",
                        Callback = btn.Callback or btn.OnClick or btn.Function,
                        Primary = btn.Primary or btn.IsPrimary,
                    })
                end
            end
        else
            for name, cb in pairs(raw) do
                table.insert(list, {
                    Text = tostring(name),
                    Callback = type(cb) == "function" and cb or (type(cb) == "table" and (cb.Callback or cb.OnClick or cb.Function)),
                    Primary = type(cb) == "table" and (cb.Primary or cb.IsPrimary),
                })
            end
        end
    end
    return list
end
local PRIMARY_WORDS = { okay = true, ok = true, yes = true, confirm = true, accept = true, apply = true }
local function resolveIcon(value, fallback)
    if type(value) ~= "string" or value == "" then return fallback end
    if Kit.Icons[value] then return Kit.Icons[value] end
    if value:find("^rbxassetid://") or value:find("^rbxasset://") then return value end
    if value:find("^%d+$") then return "rbxassetid://" .. value end
    return fallback
end
function Notification:Notify(cfg, extra)
    if not self.GUI then self:Init() end
    cfg = cfg or {}
    extra = extra or {}
    local Title = cfg.Title or "Notification"
    local Description = cfg.Description or ""
    local DisplayTime = extra.Time or 3
    if cfg.Id then
        local existing = self.ActiveById[cfg.Id]
        if existing and existing.Host and existing.Host.Parent and not existing.isDismissed then
            if existing.TitleLabel and existing.TitleLabel.Parent then existing.TitleLabel.Text = Title end
            if existing.DescLabel and existing.DescLabel.Parent then existing.DescLabel.Text = Description end
            if existing.ResetTimer then existing.ResetTimer(DisplayTime) end
            return existing
        end
    end
    local MessageKey = Title .. "||" .. Description
    if self.ActiveMessages[MessageKey] then return end
    self.ActiveMessages[MessageKey] = true
    local ButtonsList = normalizeButtons(cfg, extra)
    local HasButtons = #ButtonsList > 0
    local pick = self.ThemeColor
    local kind = KINDS[string.lower(tostring(cfg.Type or cfg.Kind or ""))]
    local accent = kind and pick(kind[2]) or pick("Accent")
    local iconId = resolveIcon(cfg.Icon, kind and kind[1] or Kit.Icons.bell)
    self:PushLog(cfg, kind and (cfg.Type or cfg.Kind) or "info", accent, iconId, ButtonsList)
    local descFont = Enum.Font.Gotham
    local descHeight = 0
    if Description ~= "" then
        descHeight = math.max(TextService:GetTextSize(Description, DESC_SIZE, descFont, Vector2.new(TEXT_W, 10000)).Y, 14)
    end
    local headHeight = math.max(ICON, 16 + 2 + descHeight)
    local TotalHeight = PAD + headHeight + (HasButtons and (GAP + 28) or 0) + GAP + 3 + PAD
    local Host = h("Frame", {
        Name = "Toast", AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromOffset(FULL_W, 0), ZIndex = 1000,
    }, self.GUI)
    local cardStroke = stroke(accent, 0.55, 1)
    local Card = h("Frame", {
        Name = "Card", BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true,
        Size = UDim2.new(1, 0, 1, -SLOT_GAP), ZIndex = 1001,
        Children = { corner(12), cardStroke },
    }, Host)
    local cardTone = Kit.tone(Card, accent, accent, 0)
    local Body = h("Frame", {
        Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 1002,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }),
            Helpers.padding(PAD, PAD, PAD, PAD),
        },
    }, Card)
    local Head = h("Frame", {
        Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, ICON), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1, ZIndex = 1002,
    }, Body)
    local IconTile = h("Frame", {
        Name = "IconTile", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(ICON, ICON), ZIndex = 1003,
        Children = { corner(8) },
    }, Head)
    local tileTone = Kit.tone(IconTile, accent, accent, 45)
    local Icon = Kit.icon(IconTile, iconId, 16, WHITE, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 1004,
    })
    local TextCol = h("Frame", {
        Name = "TextColumn", BackgroundTransparency = 1, Position = UDim2.fromOffset(ICON + GAP, 0),
        Size = UDim2.new(1, -(ICON + GAP), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 1003,
        Children = { h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) },
    }, Head)
    local TitleRow = h("Frame", {
        Name = "TitleRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 1003,
    }, TextCol)
    local TitleLabel = Helpers.label(Title, {
        Size = UDim2.new(1, -44, 1, 0), Font = Enum.Font.GothamBold, TextSize = 14, Color = pick("Text"),
        Truncate = true, TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
    })
    local CooldownLabel = Helpers.label("(" .. math.ceil(DisplayTime) .. "s)", {
        Anchor = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 40, 1, 0),
        Font = Enum.Font.GothamMedium, TextSize = 12, Color = pick("Mute"), Align = Enum.TextXAlignment.Right,
        TextTransparency = 1, ZIndex = 1004, Parent = TitleRow,
    })
    local DescLabel = Helpers.label(Description, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = descFont, TextSize = DESC_SIZE,
        Color = pick("SubText"), Wrapped = true, VAlign = Enum.TextYAlignment.Top, TextTransparency = 1,
        Visible = Description ~= "", LayoutOrder = 2, ZIndex = 1004, Parent = TextCol,
    })
    local createdButtons = {}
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
        }, Body)
        local count = #ButtonsList
        local width = UDim2.new(1 / count, -math.floor(8 * (count - 1) / count), 1, 0)
        for idx, data in ipairs(ButtonsList) do
            local text = data.Text or "Button"
            local primary = data.Primary
            if primary == nil then primary = count == 1 or PRIMARY_WORDS[string.lower(text)] == true end
            local fill = pick("Tile")
            local slot = h("Frame", {
                Name = "Slot_" .. idx, BackgroundTransparency = 1, Size = width, LayoutOrder = idx, ZIndex = 1003,
            }, ButtonRow)
            local face
            local faceTone
            if primary then
                face = h("Frame", {
                    Name = "Fill", BackgroundColor3 = WHITE, BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1), ZIndex = 1003, Children = { corner(8) },
                }, slot)
                faceTone = Kit.tone(face, accent, accent, 90)
            end
            local btn = h("TextButton", {
                Name = "Button_" .. idx, BackgroundColor3 = fill, BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1), LayoutOrder = idx, ZIndex = 1004, AutoButtonColor = false, Font = Enum.Font.GothamBold,
                Text = text, TextSize = 13, TextColor3 = primary and WHITE or pick("SubText"), TextTransparency = 1,
                Children = { corner(8) },
            }, slot)
            table.insert(createdButtons, { Instance = btn, Data = data, Primary = primary, Fill = fill, Face = face, FaceTone = faceTone })
        end
    end
    local Track = h("Frame", {
        Name = "ProgressBarBackground", BackgroundColor3 = pick("Track"), BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 3), LayoutOrder = 3, ZIndex = 1003, Children = { corner(0, 1) },
    }, Body)
    local Fill = h("Frame", {
        Name = "ProgressBarFill", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 1004, Children = { corner(0, 1) },
    }, Track)
    local fillTone = Kit.tone(Fill, accent, accent, 0)
    local function paint()
        local kindColor = kind and pick(kind[2]) or pick("Accent")
        local dark = Theme.mix(pick("Body"), Color3.new(0, 0, 0), 0.4)
        local on = kindColor == pick("Accent") and pick("OnAccent") or Theme.onColor(kindColor, dark)
        local hi = Theme.mix(kindColor, WHITE, 0.2)
        local lo = Theme.mix(kindColor, Color3.new(0, 0, 0), 0.3)
        cardTone.Color = ColorSequence.new(Theme.mix(pick("Card"), kindColor, 0.34), pick("Body"))
        cardStroke.Color = kindColor
        tileTone.Color = ColorSequence.new(hi, lo)
        Icon.ImageColor3 = on
        fillTone.Color = ColorSequence.new(lo, hi)
        Track.BackgroundColor3 = pick("Track")
        TitleLabel.TextColor3 = pick("Text")
        CooldownLabel.TextColor3 = pick("Mute")
        DescLabel.TextColor3 = pick("SubText")
        for _, b in ipairs(createdButtons) do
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
    local function applyFade(v)
        level = v
        TitleLabel.TextTransparency = v
        CooldownLabel.TextTransparency = v
        DescLabel.TextTransparency = v
        Track.BackgroundTransparency = math.clamp(0.55 + v * 0.45, 0, 1)
        Fill.BackgroundTransparency = v
        for _, b in ipairs(createdButtons) do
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
            if k == "v" then applyFade(v) end
        end,
    })
    applyFade(1)
    local isDismissed = false
    local expanded = false
    local handleRef
    local function currentHeight()
        local sizeY = Host.AbsoluteSize.Y
        local ui = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
        local scale = ui and ui.Scale > 0 and ui.Scale or 1
        if sizeY > 0 then return math.max(sizeY / scale - SLOT_GAP, 1) end
        return TotalHeight
    end
    local function refit()
        if isDismissed or not expanded or not Host.Parent then return end
        local needed = Body.AbsoluteSize.Y
        if needed <= 0 then return end
        local ui = self.GUI.Parent and self.GUI.Parent:FindFirstChildOfClass("UIScale")
        local scale = ui and ui.Scale > 0 and ui.Scale or 1
        needed = needed / scale
        if math.abs(needed - TotalHeight) > 0.75 then
            TotalHeight = needed
            Motor.Tween(Host, { Size = UDim2.fromOffset(FULL_W, needed + SLOT_GAP) }, 0.2, "Quad.Out")
        end
    end
    local function DismissNotification()
        if isDismissed then return end
        isDismissed = true
        if handleRef then handleRef.isDismissed = true end
        Motor.CancelAll(Fill)
        Motor.CancelAll(Host)
        Motor.CancelAll(Card)
        local from = currentHeight()
        Host.Size = UDim2.fromOffset(FULL_W, from + SLOT_GAP)
        Card.Size = UDim2.fromOffset(FULL_W, from)
        Card.Position = UDim2.fromOffset(0, 0)
        Motor.Tween(Card, { Position = UDim2.fromOffset(FULL_W + EXIT_REACH, 0) }, EXIT_SLIDE, "Quad.In")
        task.wait(EXIT_SLIDE * 0.75)
        Motor.Tween(Host, { Size = UDim2.fromOffset(FULL_W, 0) }, EXIT_FOLD, "Quint.InOut")
        task.wait(EXIT_FOLD + 0.03)
        if Host and Host.Parent then Host:Destroy() end
        self.ActiveMessages[MessageKey] = nil
        self.Live[paint] = nil
        if cfg.Id then self.ActiveById[cfg.Id] = nil end
    end
    for _, b in ipairs(createdButtons) do
        local inst, data = b.Instance, b.Data
        inst.Activated:Connect(function()
            if isDismissed then return end
            if type(data.Callback) == "function" then
                task.spawn(function()
                    local ok, err = pcall(data.Callback)
                    if not ok then warn("[Notification Callback Error]: " .. tostring(err)) end
                end)
            end
            task.spawn(DismissNotification)
        end)
    end
    local remaining = DisplayTime
    local function runProgress(seconds)
        Motor.CancelAll(Fill)
        Fill.Size = UDim2.new(1, 0, 1, 0)
        Motor.Tween(Fill, { Size = UDim2.new(0, 0, 1, 0) }, math.max(seconds, 0.05), "Linear")
    end
    Card.Position = UDim2.fromOffset(24, 0)
    Motor.Tween(Card, { Position = UDim2.fromOffset(0, 0) }, 0.32, "Quint.Out")
    Motor.Tween(Host, { Size = UDim2.fromOffset(FULL_W, TotalHeight + SLOT_GAP) }, 0.32, "Quint.Out")
    task.delay(0.04, function()
        if isDismissed then return end
        expanded = true
        Motor.Tween(fade, { v = 0 }, 0.26, "Sine.Out")
        runProgress(DisplayTime)
    end)
    task.delay(0.6, refit)
    task.delay(1.4, refit)
    task.spawn(function()
        while remaining > 0 and not isDismissed do
            if CooldownLabel and CooldownLabel.Parent then
                CooldownLabel.Text = "(" .. math.ceil(remaining) .. "s)"
            end
            task.wait(1)
            remaining = remaining - (1)
        end
        if not isDismissed then DismissNotification() end
    end)
    local handle = {
        Host = Host, TitleLabel = TitleLabel, DescLabel = DescLabel, CooldownLabel = CooldownLabel,
        ResetTimer = function(newTime)
            remaining = newTime or DisplayTime
            if CooldownLabel and CooldownLabel.Parent then
                CooldownLabel.Text = "(" .. math.ceil(remaining) .. "s)"
            end
            if expanded and not isDismissed then runProgress(remaining) end
            task.delay(0.05, refit)
        end,
        Dismiss = function() task.spawn(DismissNotification) end,
        isDismissed = false,
    }
    handleRef = handle
    if cfg.Id then self.ActiveById[cfg.Id] = handle end
    return handle
end
return Notification

local Library = ...
local Helpers, Kit, Motor, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local C, Dummy, UIS, checkCondition, corner = Library.Shared.C, Library.Shared.Dummy, Library.Shared.UIS, Library.Shared.checkCondition, Library.Shared.corner
local h, stroke, toInput = Library.Shared.h, Library.Shared.stroke, Library.Shared.toInput
local PAL, RegisterTranslatable, TranslatedText, tlabel = Library.Translate.PAL, Library.Translate.RegisterTranslatable, Library.Translate.TranslatedText, Library.Translate.tlabel
local MenuMT = Library.Window.MenuMT
local readableOn = Library.Header.readableOn
local registerControl, resolveIcon, resolveSave = Library.Tabs.registerControl, Library.Tabs.resolveIcon, Library.Tabs.resolveSave
function MenuMT:AddServerBrowser(config)
    config = type(config) == "table" and config or {}
    local Window = self.Window
    local theme = Window:Theme()
    local columns = config.Columns or {
        { Key = "Event", Title = "Event" },
        { Key = "Item", Title = "Item" },
        { Key = "Players", Title = "Players" },
        { Key = "Seen", Title = "Seen" },
        { Key = "Job", Title = "Job" },
    }
    local count = math.max(1, #columns)
    local height = math.max(220, tonumber(config.Height) or 360)
    local frame = Kit.card(Window, self.InnerSection, { Name = "ServerBrowser", Height = height, Clip = true })
    Window:RegisterSearchable(frame, config.Title or "Server Browser", self, UDim2.fromOffset(18, 19))
    Kit.text(Window, config.Title or "Server Browser", "Head", {
        Position = UDim2.fromOffset(40, 8), Size = UDim2.new(1, -52, 0, 22), Parent = frame, ZIndex = 3,
    })
    local status = Kit.text(Window, "", "Sub", {
        Name = "ServerStatus", Position = UDim2.fromOffset(12, 33),
        Size = UDim2.new(1, -108, 0, 18), Truncate = true, Parent = frame, ZIndex = 3,
    })
    local refresh = h("TextButton", {
        Name = "Refresh", BackgroundColor3 = theme.Tile, BorderSizePixel = 0,
        Position = UDim2.new(1, -92, 0, 27), Size = UDim2.fromOffset(80, 28),
        Text = config.RefreshText or "Refresh", TextColor3 = theme.Text, Font = Enum.Font.GothamBold,
        TextSize = 12, AutoButtonColor = false, ZIndex = 3, Children = { corner(8) },
    }, frame)
    RegisterTranslatable(refresh, config.RefreshText or "Refresh")
    local search = h("TextBox", {
        Name = "ServerFilter", BackgroundColor3 = theme.Well, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 0, 36),
        Text = "", PlaceholderText = config.Placeholder or "Filter servers...", ClearTextOnFocus = false,
        Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = theme.Text, PlaceholderColor3 = theme.Mute,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
        Children = { corner(8), h("UIPadding", { PaddingLeft = UDim.new(0, 12) }) },
    }, frame)
    local header = h("Frame", {
        Name = "ServerHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 102), Size = UDim2.new(1, -24, 0, 25), ZIndex = 2,
    }, frame)
    local usable = 0.78
    for i, column in ipairs(columns) do
        Kit.text(Window, tostring(column.Title or column.Key or ""), "Cap", {
            Position = UDim2.new((i - 1) * usable / count, 8, 0, 0),
            Size = UDim2.new(usable / count, -8, 1, 0), Truncate = true, Parent = header, ZIndex = 3,
        })
    end
    local list = h("ScrollingFrame", {
        Name = "ServerRows", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 129), Size = UDim2.new(1, -24, 1, -141),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ZIndex = 2,
    }, frame)
    local empty = Kit.text(Window, "", "Sub", {
        Name = "ServerEmpty", Position = UDim2.new(0, 18, 0, 150), Size = UDim2.new(1, -36, 0, 50),
        Wrapped = true, Align = Enum.TextXAlignment.Center, Parent = frame, ZIndex = 3,
    })
    local browser = { Frame = frame, SearchBox = search, Rows = {}, OnJoin = config.OnJoin, OnRefresh = config.OnRefresh }
    local drawn = {}
    local revision, destroyed, loading, joining, refreshError, joinError = 0, false, false, nil, false, false
    local maxRows = math.max(1, math.floor(tonumber(config.MaxRows) or 100))
    local function render()
        if destroyed or not frame.Parent then return end
        for _, row in ipairs(drawn) do row:Destroy() end
        drawn = {}
        local query = string.lower(search.Text or "")
        local visible, matched = 0, 0
        for _, data in ipairs(browser.Rows) do
            if type(data) == "table" then
                local parts = {}
                for i, column in ipairs(columns) do
                    local value = data[column.Key]
                    parts[i] = value == nil and "" or tostring(value)
                end
                if query == "" or string.find(string.lower(table.concat(parts, " ")), query, 1, true) then
                    matched = matched + (1)
                    if visible < maxRows then
                        local index = visible
                        visible = visible + (1)
                        local row = h("Frame", {
                            Name = "ServerRow", BackgroundColor3 = theme.Well, BorderSizePixel = 0,
                            Position = UDim2.fromOffset(0, index * 48), Size = UDim2.new(1, -4, 0, 42), ZIndex = 2,
                            Children = { corner(8) },
                        }, list)
                        drawn[#drawn + 1] = row
                        for i, value in ipairs(parts) do
                            Kit.plain(Window, value, "Small", {
                                Position = UDim2.new((i - 1) * usable / count, 8, 0, 0),
                                Size = UDim2.new(usable / count, -8, 1, 0), Truncate = true, Parent = row, ZIndex = 3,
                            })
                        end
                        local join = h("TextButton", {
                            Name = "Join", BackgroundColor3 = theme.Accent, BorderSizePixel = 0,
                            Position = UDim2.new(usable, 2, 0, 5), Size = UDim2.new(1 - usable, -8, 0, 32),
                            Text = joining == data and "Joining..." or (config.JoinText or "Join"), TextColor3 = theme.OnAccent,
                            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 3,
                            Children = { corner(7) },
                        }, row)
                        RegisterTranslatable(join, join.Text)
                        Kit.ripple(join)
                        join.Activated:Connect(function()
                            if destroyed or joining or type(browser.OnJoin) ~= "function" then return end
                            joining, joinError = data, false
                            render()
                            task.spawn(function()
                                local ok, result = pcall(browser.OnJoin, data)
                                if not ok then warn("[Server Browser Join] " .. tostring(result)) end
                                joinError = not ok or result == false
                                joining = nil
                                if not destroyed and frame.Parent then render() end
                            end)
                        end)
                    end
                end
            end
        end
        list.CanvasSize = UDim2.fromOffset(0, visible * 48)
        local summary = loading and "Refreshing servers..." or (refreshError and "Refresh failed. Try again." or (joinError and "Join failed. Try again." or string.format("%d / %d servers", visible, #browser.Rows)))
        if not loading and not refreshError and not joinError and matched > visible then summary = string.format("%d / %d matches", visible, matched) end
        TranslatedText(status, summary)
        empty.Visible = visible == 0
        if visible == 0 then
            TranslatedText(empty, loading and "Looking for servers..." or (refreshError and "Could not refresh servers. Try again." or (query ~= "" and "No servers match your search." or "No servers available yet. Refresh to check for servers.")))
        end
        TranslatedText(refresh, loading and "Loading..." or (config.RefreshText or "Refresh"))
    end
    function browser:SetRows(rows)
        if destroyed then return end
        revision = revision + (1)
        loading, refreshError, joinError = false, false, false
        self.Rows = type(rows) == "table" and rows or {}
        render()
    end
    function browser:Refresh()
        if destroyed or type(self.OnRefresh) ~= "function" then return end
        revision = revision + (1)
        local requestRevision = revision
        loading, refreshError = true, false
        render()
        task.spawn(function()
            local ok, rows = pcall(self.OnRefresh, self)
            if destroyed or not frame.Parent or revision ~= requestRevision then return end
            loading = false
            if not ok then
                refreshError = true
                warn("[Server Browser Refresh] " .. tostring(rows))
                render()
            elseif type(rows) == "table" then self:SetRows(rows)
            else render() end
        end)
    end
    function browser:Destroy()
        if destroyed then return end
        destroyed = true
        revision = revision + (1)
        frame:Destroy()
    end
    refresh.Activated:Connect(function() browser:Refresh() end)
    search:GetPropertyChangedSignal("Text"):Connect(render)
    browser:SetRows(config.Rows)
    return browser
end
MenuMT.addServerBrowser = MenuMT.AddServerBrowser
function MenuMT:addButton(title, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Button"
        callback = cfg.Callback or cfg.Function or callback
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    if not checkCondition(opts.Condition) then return Dummy end
    local Window = self.Window
    local theme = Window:Theme()
    local iconId = resolveIcon(opts.Icon)
    local MainButton = Kit.card(Window, self.InnerSection, {
        Button = true, Name = "Button", Height = iconId ~= "" and 58 or 48, Auto = type(opts.Description or opts.Desc) == "string" and (opts.Description or opts.Desc) ~= "",
    })
    Window:RegisterSearchable(MainButton, title, self)
    local left = 16
    if iconId ~= "" then
        Kit.iconTile(Window, MainButton, iconId, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        left = 62
    end
    Kit.cardText(Window, MainButton, title, opts.Description or opts.Desc, { Left = left, Right = 52 })
    local Arrow = Kit.icon(MainButton, Kit.Icons.right, 16, theme.AccentLight, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), ZIndex = 3,
    })
    Kit.ripple(MainButton)
    MainButton.MouseEnter:Connect(function()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Quint.Out")
    end)
    MainButton.MouseLeave:Connect(function()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -16, 0.5, 0) }, 0.24, "Quint.Out")
    end)
    MainButton.Activated:Connect(function()
        Window:BumpAction()
        Motor.Tween(Arrow, { Position = UDim2.new(1, -7, 0.5, 0) }, 0.08, "Quad.Out", function()
            Motor.Tween(Arrow, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Back.Out")
        end)
        pcall(callback)
    end)
    return MainButton
end
function MenuMT:addToggle(title, default, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Toggle"
        default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
        callback = cfg.Callback or cfg.Function or callback
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    default = default or false
    if not checkCondition(opts.Condition) then return Dummy end
    local Window = self.Window
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = resolveSave(self, savekey)
    if saved ~= nil then default = saved end
    local ToggleState = default
    local description = opts.Description or opts.Desc
    local iconId = resolveIcon(opts.Icon)
    local row = Kit.toggleRow(Window, self.InnerSection, {
        Name = "Toggle", Title = title, Description = description, Icon = iconId ~= "" and iconId or nil, State = ToggleState,
    })
    local ToggleFrame, Switch = row.Frame, row.Switch
    local entry = Window:RegisterSearchable(ToggleFrame, title, self)
    local SubFrames = {}
    local function UpdateSubVisibility()
        for _, subData in ipairs(SubFrames) do
            if subData.Optional then subData.Frame.Visible = ToggleState end
            if subData.SetInteractable then subData.SetInteractable(ToggleState) end
        end
    end
    local function UpdateToggle(fireCallback, Animate)
        Switch.Set(ToggleState, Animate)
        if savekey then Window.Save:ElementSave(savekey, ToggleState) end
        if fireCallback ~= false then pcall(callback, ToggleState) end
        UpdateSubVisibility()
        Window:ActiveChanged()
    end
    registerControl(self, savekey, {
        Type = "Toggle", Default = default,
        Set = function(state, fireCb)
            ToggleState = state == true
            UpdateToggle(fireCb)
        end,
        Get = function() return ToggleState end,
    })
    local subList = opts.SubToggles or opts.subtoggles
    local subCount = (type(subList) == "table") and #subList or 0
    Window:TrackActive({
        Title = title, Entry = entry, BulkOff = opts.BulkOff ~= false,
        Multi = subCount > 0, SubCount = subCount,
        Get = function() return ToggleState end,
        Set = function(on)
            ToggleState = on == true
            UpdateToggle()
        end,
    })
    UpdateToggle(nil, false)
    ToggleFrame.Activated:Connect(function()
        Window:BumpAction()
        ToggleState = not ToggleState
        UpdateToggle()
    end)
    local subtoggles = opts.SubToggles or opts.subtoggles
    if type(subtoggles) == "table" then
        local OriginName = savekey or title:lower():gsub("%s+", "")
        for I, S in ipairs(subtoggles) do
            local SubTitle = S.Title or S[1] or "Sub Toggle"
            local SubDefault = S.Default or S[2] or false
            local SubCallback = S.Callback or S[3] or function() end
            local SubSaveKey = S.Flag or S.SaveKey or S.savekey or (OriginName .. "_sub" .. I)
            local IsOptional = S.Optional == true
            local SubSaved = resolveSave(self, SubSaveKey)
            if SubSaved ~= nil then SubDefault = SubSaved end
            local Holder = h("Frame", {
                Name = "SubToggleHolder", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Visible = not IsOptional or ToggleState,
                Children = { Helpers.padding(0, 0, 4, 16) },
            }, self.InnerSection)
            local SubRow = Kit.toggleRow(Window, Holder, {
                Name = "SubToggle", Title = SubTitle, State = SubDefault, Visible = not IsOptional or ToggleState, Height = 48,
            })
            local SubFrame, SubSwitch = SubRow.Frame, SubRow.Switch
            SubFrame:GetPropertyChangedSignal("Visible"):Connect(function() Holder.Visible = SubFrame.Visible end)
            SubFrame.Active = ToggleState
            Window:RegisterSearchable(SubFrame, SubTitle .. " (" .. title .. ")", self)
            local SubState = SubDefault
            local function UpdateSub(FireCallback, Animate)
                SubSwitch.Set(SubState, Animate)
                Window.Save:ElementSave(SubSaveKey, SubState)
                if FireCallback ~= false then pcall(SubCallback, SubState) end
            end
            registerControl(self, SubSaveKey, {
                Type = "SubToggle", Default = S.Default or S[2] or false,
                Set = function(State, FireCb)
                    SubState = State == true
                    UpdateSub(FireCb)
                end,
                Get = function() return SubState end,
            })
            local function SetInteractable(Enabled, Animate)
                SubFrame.Active = Enabled
                SubRow.SetEnabled(Enabled, Animate)
            end
            SubFrame.Activated:Connect(function()
                if not ToggleState then return end
                Window:BumpAction()
                SubState = not SubState
                UpdateSub()
            end)
            UpdateSub(nil, false)
            SetInteractable(ToggleState, false)
            table.insert(SubFrames, { Frame = SubFrame, Optional = IsOptional, SetInteractable = SetInteractable })
        end
    end
    return {
        Update = function(state) ToggleState = state UpdateToggle() end,
        Get = function() return ToggleState end,
        Frame = ToggleFrame,
    }
end
function MenuMT:addSlider(title, min, max, default, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Slider"
        min = cfg.Min or cfg.Minimum or min
        max = cfg.Max or cfg.Maximum or max
        default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
        callback = cfg.Callback or cfg.Function or callback
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    min = min or 0
    max = max or 100
    local step = opts.Step or opts.Increment or opts.Precise or 1
    if not checkCondition(opts.Condition) then return Dummy end
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = resolveSave(self, savekey)
    if saved ~= nil then default = saved end
    default = math.clamp(default or min, min, max)
    local stepStr = tostring(step)
    local decimal = select(2, stepStr:find("%.")) and #stepStr - stepStr:find("%.") or 0
    local formatString = "%." .. decimal .. "f"
    local span = math.max(max - min, 1e-9)
    local function round(val) return math.floor(val / step + 0.5) * step end
    local Window = self.Window
    local ui, Shown
    ui = Kit.slider(Window, self.InnerSection, {
        Name = "Slider", Title = title, Text = string.format(formatString, default), Ratio = (default - min) / span,
        OnInput = function(ratio, final)
            local Value = round(min + (max - min) * ratio)
            if not final and Value ~= Shown then ui.Set(Value, false) end
        end,
    })
    local SliderFrame, ValueCount = ui.Frame, ui.Value
    Window:RegisterSearchable(SliderFrame, title, self)
    local function SetSlider(value, animate, fireCallback)
        Shown = value
        ui.Show((value - min) / span, animate)
        ui.SetValueText(string.format(formatString, value), true)
        if savekey then Window.Save:ElementSave(savekey, value) end
        if fireCallback ~= false then pcall(callback, value) end
    end
    ui.Set = SetSlider
    SetSlider(default, false)
    ValueCount.FocusLost:Connect(function()
        local val = tonumber(ValueCount.Text)
        if val then SetSlider(round(math.clamp(val, min, max)), true)
        else SetSlider(default, true) end
    end)
    registerControl(self, savekey, {
        Type = "Slider", Default = default,
        Set = function(val, fireCb)
            val = tonumber(val) or default
            val = math.clamp(val, min, max)
            SetSlider(val, true, fireCb)
        end,
        Get = function() return tonumber(ValueCount.Text) or default end,
    })
    return {
        Set = function(v) SetSlider(round(math.clamp(v, min, max)), true) end,
        Get = function() return tonumber(ValueCount.Text) or default end,
        Frame = SliderFrame,
    }
end
function MenuMT:addDropdown(title, default, options, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Dropdown"
        default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
        options = cfg.Options or cfg.Values or options
        callback = cfg.Callback or cfg.Function or callback
        opts = cfg
    end
    opts = opts or {}
    default = default or 1
    options = options or {}
    callback = callback or function() end
    local OptionIndex = {}
    local function RebuildOptionIndex()
        table.clear(OptionIndex)
        for Index, Value in ipairs(options) do
            local ValueType = type(Value)
            if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and Value == Value) then
                if OptionIndex[Value] == nil then OptionIndex[Value] = Index end
            end
        end
    end
    local function FindOption(Value)
        local ValueType = type(Value)
        if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and Value == Value) then
            local Indexed = OptionIndex[Value]
            if Indexed and options[Indexed] == Value then return Indexed end
        end
        local Found = table.find(options, Value)
        if Found then RebuildOptionIndex() end
        return Found
    end
    RebuildOptionIndex()
    local multimode = opts.Multi or opts.Multimode or opts.multimode or false
    if not checkCondition(opts.Condition) then return Dummy end
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = resolveSave(self, savekey)
    if saved ~= nil then default = saved end
    local SelectedIndices, SelectedIndexSet = {}, {}
    local function AddIndex(i)
        if not SelectedIndexSet[i] then
            SelectedIndexSet[i] = true
            table.insert(SelectedIndices, i)
        end
    end
    local function RemoveIndex(i)
        if not SelectedIndexSet[i] then return end
        SelectedIndexSet[i] = nil
        for k, v in ipairs(SelectedIndices) do
            if v == i then table.remove(SelectedIndices, k) return end
        end
    end
    local function ClearSelection()
        table.clear(SelectedIndices)
        table.clear(SelectedIndexSet)
    end
    local function SelectedValues()
        local t = {}
        for _, i in ipairs(SelectedIndices) do t[#t + 1] = options[i] end
        return t
    end
    local function FormatSelection(selected, limit)
        limit = limit or 2
        if #selected == 0 then return "None"
        elseif #selected <= limit then return table.concat(selected, ", ")
        else
            local shown = {}
            for i = 1, limit do shown[i] = selected[i] end
            return table.concat(shown, ", ") .. "  +" .. (#selected - limit)
        end
    end
    local function SetAdd(val)
        if #options < 1 then return end
        local idx = type(val) == "number" and math.clamp(val, 1, #options)
            or type(val) == "string" and FindOption(val)
        if idx then AddIndex(idx) end
    end
    local function InitializeSelection()
        if multimode then
            if typeof(default) == "table" then
                for _, v in ipairs(default) do SetAdd(v) end
            else
                SetAdd(default)
            end
        else
            SetAdd(default)
        end
        if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
    end
    InitializeSelection()
    local Window = self.Window
    local theme = Window:Theme()
    local HEAD, ROW, GAP, DIALOG_W, DIALOG_H = 50, 38, 2, 380, 460
    local DropdownFrame = Kit.card(Window, self.InnerSection, { Name = "DropdownCard", Height = HEAD })
    local Header = h("TextButton", {
        Name = "Dropdown", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Size = UDim2.new(1, 0, 0, HEAD), ZIndex = 2, Children = { corner(Theme.Radius.Card) },
    }, DropdownFrame)
    Window:RegisterSearchable(DropdownFrame, title, self)
    local function summary()
        if multimode then return FormatSelection(SelectedValues(), 2) end
        return options[SelectedIndices[1]] or "None"
    end
    Kit.text(Window, title, "Head", {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -206, 1, 0), Truncate = true, ZIndex = 3, Parent = Header,
    })
    local SelectedBox = Kit.chipBox(Window, Header, {
        Name = "SelectedBox", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(158, 30),
    })
    local SelectedText = Helpers.label(summary(), {
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -38, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 13, Color = theme.AccentLight, Truncate = true, ZIndex = 4, Parent = SelectedBox,
    })
    Kit.icon(SelectedBox, Kit.Icons.chevrons, 14, theme.SubText, {
        Name = "Chevron", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 4,
    })
    local searchable = opts.Search == true or (opts.Search ~= false and #options > 7)
    local rows, rowsDirty = {}, true
    local SearchBox, List, Empty
    local filterText = ""
    local OpenDlg, CloseDlg, IsDlgOpen
    local closeFn = function() end
    local function selected(i) return SelectedIndexSet[i] == true end
    local function listMax()
        local avail = math.min(DIALOG_H, math.max(Window.BaseH - 24, 240))
        return math.max(ROW * 3, avail - 111 - (searchable and 46 or 0) - (multimode and 42 or 0))
    end
    local function paintRow(row, animate)
        local th = Window:Theme()
        local sel = selected(row.Index)
        local fill = {
            BackgroundColor3 = sel and th.AccentSoft or th.Tile,
            BackgroundTransparency = sel and (multimode and 0.5 or 0.68) or 1,
        }
        local text = { TextColor3 = sel and th.Text or th.SubText }
        local checkBadge = row.CheckBadge and {
            BackgroundColor3 = th.AccentSoft,
            BackgroundTransparency = sel and 0.55 or 1,
        }
        local checkBadgeStroke = row.CheckBadgeStroke and {
            Color = th.AccentLight,
            Transparency = sel and 0.6 or 1,
        }
        row.Label.Font = sel and Enum.Font.GothamBold or Enum.Font.GothamMedium
        local boxFill = row.BoxFill and {
            BackgroundColor3 = sel and th.Accent or th.Well,
            BackgroundTransparency = sel and 0 or 1,
        }
        local boxStroke = row.BoxStroke and {
            Color = sel and th.AccentLight or th.Line,
            Transparency = sel and 0.08 or 0.24,
        }
        if animate == false then
            Motor.Set(row.Item, fill)
            Motor.Set(row.Label, text)
            if boxFill then Motor.Set(row.BoxFill, boxFill) end
            if boxStroke then Motor.Set(row.BoxStroke, boxStroke) end
            if checkBadge then Motor.Set(row.CheckBadge, checkBadge) end
            if checkBadgeStroke then Motor.Set(row.CheckBadgeStroke, checkBadgeStroke) end
        else
            Motor.Tween(row.Item, fill, 0.14, "Quad.Out")
            Motor.Tween(row.Label, text, 0.14, "Quad.Out")
            if boxFill then Motor.Tween(row.BoxFill, boxFill, 0.14, "Quad.Out") end
            if boxStroke then Motor.Tween(row.BoxStroke, boxStroke, 0.14, "Quad.Out") end
            if checkBadge then Motor.Tween(row.CheckBadge, checkBadge, 0.14, "Quad.Out") end
            if checkBadgeStroke then Motor.Tween(row.CheckBadgeStroke, checkBadgeStroke, 0.14, "Quad.Out") end
        end
        if row.CheckBadge then row.CheckBadge.Visible = sel end
        if row.BoxFill then row.BoxFill.Visible = true end
        if row.Box then row.Check.ImageColor3 = th.OnAccent end
        if row.Check.Visible ~= sel then
            row.Check.Visible = sel
            if sel and animate ~= false then
                local full = row.Check.Size
                row.Check.Size = UDim2.fromOffset(6, 6)
                Motor.Tween(row.Check, { Size = full }, 0.22, "Back.Out")
            end
        end
    end
    local function paintAll(animate)
        for _, row in ipairs(rows) do paintRow(row, animate) end
    end
    local function applyFilter()
        if not List then return end
        local query = string.lower(filterText)
        local shown = 0
        for _, row in ipairs(rows) do
            local match = query == "" or string.find(row.Key, query, 1, true) ~= nil
            row.Item.Visible = match
            if match then shown = shown + (1) end
        end
        Empty.Visible = shown == 0
        Empty.Text = #options == 0 and "No options" or "No matches"
        local total = shown == 0 and 44 or shown * (ROW + GAP) - GAP
        List.CanvasSize = UDim2.fromOffset(0, total)
        List.Size = UDim2.new(1, 0, 0, math.min(total, listMax()))
    end
    local function persistAndTell(value)
        if savekey then Window.Save:ElementSave(savekey, value) end
        pcall(callback, value)
    end
    local function buildRow(i, val)
        local th = Window:Theme()
        local sel0 = selected(i)
        local itemChildren = { corner(10) }
        local Item = h("TextButton", {
            Name = "Item_" .. i, BackgroundColor3 = sel0 and th.AccentSoft or th.Tile,
            BackgroundTransparency = sel0 and (multimode and 0.5 or 0.68) or 1,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "", Size = UDim2.new(1, -12, 0, ROW), LayoutOrder = i, ZIndex = 4,
            Children = itemChildren,
        }, List)
        local labelX = multimode and 44 or 16
        local base = UDim2.new(0, labelX, 0, 0)
        local ItemLabel = Helpers.label(tostring(val), {
            Name = "Label", Position = base, Size = UDim2.new(1, -(labelX + 44), 1, 0),
            Font = sel0 and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 14,
            Color = sel0 and th.Text or th.SubText, Truncate = true, ZIndex = 5, Parent = Item,
        })
        local row = {
            Index = i, Item = Item, Label = ItemLabel, Base = base, Key = string.lower(tostring(val)),
        }
        if multimode then
            row.BoxStroke = stroke(sel0 and th.AccentLight or th.Line, sel0 and 0.08 or 0.24, 1.25)
            row.Box = h("Frame", {
                Name = "Box", BackgroundTransparency = 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(20, 20),
                ZIndex = 5, Children = { corner(6), row.BoxStroke },
            }, Item)
            row.BoxFill = h("Frame", {
                Name = "Fill", BackgroundColor3 = sel0 and th.Accent or th.Well,
                BackgroundTransparency = sel0 and 0 or 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6),
                Visible = true, ZIndex = 6, Children = { corner(3) },
            }, row.Box)
            row.Check = Kit.icon(row.Box, Kit.Icons.check, 11, th.OnAccent, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = sel0, ZIndex = 7,
            })
        else
            row.CheckBadgeStroke = stroke(th.AccentLight, sel0 and 0.6 or 1, 1)
            row.CheckBadge = h("Frame", {
                Name = "CheckBadge", BackgroundColor3 = th.AccentSoft,
                BackgroundTransparency = sel0 and 0.55 or 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
                Size = UDim2.fromOffset(20, 20), Visible = sel0, ZIndex = 5,
                Children = { corner(7), row.CheckBadgeStroke },
            }, Item)
            row.Check = Kit.icon(row.CheckBadge, Kit.Icons.check, 12, th.AccentLight, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = true, ZIndex = 6,
            })
        end
        Item.Activated:Connect(function()
            local Index = row.Index
            if multimode then
                if selected(Index) then RemoveIndex(Index) else AddIndex(Index) end
                paintRow(row)
                SelectedText.Text = summary()
                persistAndTell(SelectedValues())
            else
                ClearSelection()
                AddIndex(Index)
                SelectedText.Text = options[Index]
                paintAll(true)
                persistAndTell(options[Index])
                closeFn()
            end
        end)
        return row
    end
    local function rebuildRows()
        for i, val in ipairs(options) do
            local row = rows[i]
            if not row then
                row = buildRow(i, val)
                rows[i] = row
            else
                row.Index = i
                row.Key = string.lower(tostring(val))
                row.Item.LayoutOrder = i
                row.Label.Text = tostring(val)
                paintRow(row, false)
            end
        end
        for i = #rows, #options + 1, -1 do
            rows[i].Item:Destroy()
            rows[i] = nil
        end
        rowsDirty = false
    end
    local function renderRows()
        if List then
            rebuildRows()
        else
            rowsDirty = true
        end
    end
    local function syncRows()
        if not List then return end
        if rowsDirty then rebuildRows() end
        paintAll(false)
        applyFilter()
    end
    local function revealRows()
        local n = 0
        for _, row in ipairs(rows) do
            if row.Item.Visible then
                n = n + (1)
                if n > 9 then break end
                Motor.CancelAll(row.Label)
                row.Label.Position = UDim2.new(0, row.Base.X.Offset + 10, 0, 0)
                row.Label.TextTransparency = 1
                task.delay(0.05 + n * 0.022, function()
                    if row.Item.Parent then
                        Motor.Tween(row.Label, { Position = row.Base, TextTransparency = 0 }, 0.26, "Quint.Out")
                    end
                end)
            end
        end
    end
    local function scrollToSelected()
        local idx = SelectedIndices[1]
        if not idx or not rows[idx] then return end
        if idx == 1 then
            List.CanvasPosition = Vector2.new(0, 0)
            task.defer(function()
                if List and List.Parent and IsDlgOpen() and SelectedIndices[1] == 1 then
                    List.CanvasPosition = Vector2.new(0, 0)
                end
            end)
            return
        end
        local before = 0
        for i = 1, idx - 1 do
            if rows[i].Item.Visible then before = before + (1) end
        end
        local view = List.Size.Y.Offset
        local furthest = math.max(0, List.CanvasSize.Y.Offset - view)
        List.CanvasPosition = Vector2.new(0, math.clamp(before * (ROW + GAP) - (view - ROW) / 2, 0, furthest))
    end
    local function setOpen(want)
        if want == (IsDlgOpen() == true) then return end
        if want then
            if Window.Minimized or Window:PanelOpen() then return end
            if Window.OpenDropdown and Window.OpenDropdown ~= closeFn then Window.OpenDropdown() end
            Window.OpenDropdown = closeFn
            OpenDlg()
            filterText = ""
            if SearchBox and SearchBox.Text ~= "" then SearchBox.Text = "" end
            syncRows()
            scrollToSelected()
            if not Motor.Lite then revealRows() end
        else
            if Window.OpenDropdown == closeFn then Window.OpenDropdown = nil end
            CloseDlg()
        end
    end
    closeFn = function() setOpen(false) end
    local function build(scroll)
        local th = Window:Theme()
        if searchable then
            local ring = stroke(th.Accent, 1, 1)
            ring.Name = "Edge"
            local wrap = h("Frame", {
                Name = "SearchWrap", BackgroundColor3 = th.Tile, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36),
                LayoutOrder = 1, ZIndex = 3, Children = { corner(10), ring },
            }, scroll)
            Kit.icon(wrap, Kit.Icons.search, 14, th.Mute, {
                Name = "Glass", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 0), ZIndex = 4,
            })
            SearchBox = h("TextBox", {
                Name = "DropdownSearch", Text = "", PlaceholderText = "Search options...", PlaceholderColor3 = th.Mute,
                Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 14, Font = Enum.Font.GothamMedium,
                TextColor3 = th.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
                BorderSizePixel = 0, ClearTextOnFocus = false, ZIndex = 4,
            }, wrap)
            SearchBox.Focused:Connect(function() Motor.Tween(ring, { Transparency = 0.3 }, 0.18, "Quad.Out") end)
            SearchBox.FocusLost:Connect(function() Motor.Tween(ring, { Transparency = 1 }, 0.22, "Quad.Out") end)
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                filterText = SearchBox.Text
                applyFilter()
            end)
        end
        List = h("ScrollingFrame", {
            Name = "Options", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 3,
            Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2, CanvasSize = UDim2.new(), ScrollBarThickness = 3,
            ScrollBarImageColor3 = th.Line, ScrollBarImageTransparency = 0.2, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            Children = { Helpers.listLayout(GAP, false, Enum.HorizontalAlignment.Center) },
        }, scroll)
        Empty = Kit.text(Window, "No options", "Cap", {
            Name = "EmptyOptions", Size = UDim2.new(1, 0, 0, 44), Align = Enum.TextXAlignment.Center, Visible = false,
            LayoutOrder = 0, ZIndex = 4, Parent = List,
        })
        if multimode then
            local footer = h("Frame", {
                Name = "Footer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, ZIndex = 3,
                Children = {
                    h("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                    }),
                },
            }, scroll)
            local clearBtn = Kit.actionButton(Window, footer, "Clear", { Name = "ClearAll", Variant = "Soft", Order = 1, Height = 30, TextSize = 13 })
            local doneBtn = Kit.actionButton(Window, footer, "Done", { Name = "Done", Variant = "Strong", Order = 2, Height = 30, TextSize = 13 })
            clearBtn.Activated:Connect(function()
                ClearSelection()
                paintAll(true)
                SelectedText.Text = summary()
                persistAndTell({})
            end)
            doneBtn.Activated:Connect(closeFn)
        end
    end
    local estimate = 111 + (searchable and 46 or 0) + (multimode and 42 or 0) + math.min(math.max(#options, 1) * (ROW + GAP), listMax())
    local overlay = table.pack(Window:MakeLazyOverlay(
        title, Kit.Icons.list, DIALOG_W, DIALOG_H,
        function() if Window.OpenDropdown == closeFn then Window.OpenDropdown = nil end end,
        build, multimode and "Choose any number of options" or "Choose one option",
        { MinH = 150, StartH = estimate, InsideBody = true }))
    OpenDlg, CloseDlg, IsDlgOpen = overlay[4], overlay[5], overlay[6]
    Header.Activated:Connect(function() setOpen(not IsDlgOpen()) end)
    pcall(callback, multimode and SelectedValues() or options[SelectedIndices[1]] or "None")
    local function Persist()
        if not savekey then return end
        self.Window.Save:ElementSave(savekey, multimode and SelectedValues() or options[SelectedIndices[1]])
    end
    local DropdownControl = {
        Type = "Dropdown", Default = default,
        Set = function(val, fireCb)
            if multimode then
                ClearSelection()
                if type(val) == "table" then
                    for _, item in ipairs(val) do
                        local idx = FindOption(item)
                        if idx then AddIndex(idx) end
                    end
                end
                SelectedText.Text = summary()
                Persist()
                if fireCb ~= false then pcall(callback, SelectedValues()) end
            else
                local idx = (type(val) == "string" and FindOption(val))
                    or (type(val) == "number" and val)
                if idx and options[idx] then
                    ClearSelection()
                    AddIndex(idx)
                    SelectedText.Text = options[idx]
                    Persist()
                    if fireCb ~= false then pcall(callback, options[idx]) end
                end
            end
            if IsDlgOpen() then syncRows() end
        end,
        Get = function() return multimode and SelectedValues() or (options[SelectedIndices[1]] or "None") end,
    }
    registerControl(self, savekey, DropdownControl)
    local DropdownObj
    DropdownObj = {
        Frame = DropdownFrame,
        Open = function() setOpen(true) end,
        Close = function() setOpen(false) end,
        IsOpen = function() return IsDlgOpen() == true end,
        Set = function(a, b, c)
            if a == DropdownObj then DropdownControl.Set(b, c) else DropdownControl.Set(a, b) end
        end,
        Get = function() return DropdownControl.Get() end,
        Clear = function()
            ClearSelection()
            SelectedText.Text = "None"
            if IsDlgOpen() then syncRows() end
            pcall(callback, multimode and {} or "None")
        end,
        Refresh = function(a, b)
            local NewOptions = a
            if a == DropdownObj then NewOptions = b end
            local prev = SelectedValues()
            options = type(NewOptions) == "table" and NewOptions or {}
            RebuildOptionIndex()
            ClearSelection()
            local function ReAdd(val)
                if val then
                    local idx = FindOption(val)
                    if idx then AddIndex(idx) end
                end
            end
            if multimode then
                for _, v in ipairs(prev) do ReAdd(v) end
            else
                ReAdd(prev[1])
            end
            if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
            SelectedText.Text = summary()
            renderRows()
            if IsDlgOpen() then syncRows() end
        end,
        Rename = function(find, repl)
            if type(find) ~= "string" or type(repl) ~= "string" then return false end
            local changed = false
            local wanted = {}
            for i, value in ipairs(options) do
                local text = tostring(value)
                if string.find(text, find, 1, true) then
                    local updated = string.gsub(text, find, repl)
                    if updated ~= text then
                        options[i] = updated
                        changed = true
                        if selected(i) then wanted[#wanted + 1] = updated end
                    end
                end
            end
            if not changed then return false end
            RebuildOptionIndex()
            SelectedText.Text = summary()
            renderRows()
            if IsDlgOpen() then syncRows() end
            if #wanted > 0 then pcall(callback, multimode and SelectedValues() or wanted[1]) end
            return true
        end,
    }
    return DropdownObj
end
function MenuMT:addMultiDropdown(title, default, options, callback, opts)
    if type(title) == "table" then
        title.Multi = true
        title.Multimode = true
        title.multimode = true
        return self:addDropdown(title)
    end
    opts = opts or {}
    opts.Multi = true
    opts.Multimode = true
    return self:addDropdown(title, default, options, callback, opts)
end
function MenuMT:addTextbox(title, callback, confirmText, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Textbox"
        callback = cfg.Callback or cfg.Function or callback
        confirmText = cfg.Adjustable or cfg.AdjustableTitle or confirmText
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    if not checkCondition(opts.Condition) then return Dummy end
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    if savekey then self.Window.Save:RegisterKey(savekey) end
    local savedText = savekey and self.Window.Save:Get(savekey, "") or ""
    local Window = self.Window
    local theme = Window:Theme()
    local TextBoxFrame = Kit.card(Window, self.InnerSection, { Name = "Textbox", Height = 128 })
    Window:RegisterSearchable(TextBoxFrame, title or "Textbox", self)
    Kit.text(Window, title or "Textbox", "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 11), Size = UDim2.new(1, -32, 0, 22), Truncate = true, ZIndex = 3,
        Parent = TextBoxFrame,
    })
    h("Frame", {
        Name = "Divider", BackgroundColor3 = theme.Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -32, 0, 1), ZIndex = 3,
    }, TextBoxFrame)
    local _, TextBox = Kit.input(Window, TextBoxFrame, {
        Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 34), Placeholder = title or "Enter here...",
        Text = savedText,
    })
    local ButtonHolder = h("Frame", {
        Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 90),
        Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        },
    }, TextBoxFrame)
    local ClearBtn = Kit.actionButton(Window, ButtonHolder, "Clear", { Name = "Clear", Variant = "Soft", Order = 1, Height = 28, TextSize = 13 })
    local JoinBtn = Kit.actionButton(Window, ButtonHolder, confirmText or "Confirm", { Name = "Join", Variant = "Strong", Order = 2, Height = 28, TextSize = 13 })
    ClearBtn.Activated:Connect(function()
        TextBox.Text = ""
        if savekey then self.Window.Save:ElementSave(savekey, "") end
        TextBox:CaptureFocus()
    end)
    JoinBtn.Activated:Connect(function()
        Window:BumpAction()
        if TextBox.Text ~= "" then
            if savekey then self.Window.Save:ElementSave(savekey, TextBox.Text) end
            pcall(callback, TextBox.Text)
        end
    end)
    TextBox.FocusLost:Connect(function(enterPressed)
        if enterPressed and TextBox.Text ~= "" then
            if savekey then self.Window.Save:ElementSave(savekey, TextBox.Text) end
            pcall(callback, TextBox.Text)
        end
    end)
    if savedText ~= "" then
        task.defer(function() pcall(callback, savedText) end)
    end
    registerControl(self, savekey, {
        Type = "Textbox", Default = "",
        Set = function(text, fireCb)
            text = tostring(text or "")
            TextBox.Text = text
            if fireCb ~= false then pcall(callback, text) end
        end,
        Get = function() return TextBox.Text end,
    })
    return {
        TextBox = TextBox, Clear = ClearBtn, Join = JoinBtn, Frame = TextBoxFrame,
        SetText = function(_, text) TextBox.Text = text or "" end,
        GetText = function() return TextBox.Text end,
    }
end
function MenuMT:addLabel(title, description, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Label"
        description = cfg.Description or cfg.Desc or cfg.Content or description
        opts = cfg
    end
    opts = opts or {}
    if not checkCondition(opts.Condition) then return Dummy end
    local Window = self.Window
    local theme = Window:Theme()
    local LabelFrame = Kit.card(Window, self.InnerSection, { Name = "Label", Height = 44, Auto = true })
    Window:RegisterStatic(LabelFrame)
    local TextHost = h("Frame", {
        Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.padding(14, 16, 14, 16),
        },
    }, LabelFrame)
    local Title = tlabel(title or "Default Title", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, Color = theme.Text,
        Wrapped = true, Rich = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    local hasDesc = description and description ~= ""
    local DescriptionLabel = tlabel(description or "", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        Font = Enum.Font.Gotham, TextSize = 13, Color = theme.SubText, Wrapped = true, Rich = true,
        VAlign = Enum.TextYAlignment.Top, Visible = hasDesc and true or false, ZIndex = 3, Parent = TextHost,
    })
    local LabelFunc = {}
    function LabelFunc:RefreshTitle(NewTitle)
        TranslatedText(Title, NewTitle or "")
    end
    function LabelFunc:RefreshDesc(NewDesc)
        TranslatedText(DescriptionLabel, NewDesc or "")
        DescriptionLabel.Visible = NewDesc and NewDesc ~= "" and true or false
    end
    return LabelFunc
end
function MenuMT:addParagraph(title, content)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Title or cfg.Name or "Paragraph"
        content = cfg.Content or cfg.Text or cfg.Description or ""
    end
    title = title or "Paragraph"
    content = content or ""
    local Window = self.Window
    local theme = Window:Theme()
    local ParaFrame = Kit.card(Window, self.InnerSection, { Name = "Paragraph", Height = 44, Auto = true })
    Window:RegisterStatic(ParaFrame)
    local TextHost = h("Frame", {
        Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.padding(14, 16, 14, 16),
        },
    }, ParaFrame)
    local TitleLabel = tlabel(title, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Wrapped = true,
        Font = Enum.Font.GothamBold, TextSize = 14, Color = theme.Text, VAlign = Enum.TextYAlignment.Top,
        ZIndex = 3, Parent = TextHost,
    })
    local ContentLabel = tlabel(content, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Font = Enum.Font.Gotham,
        TextSize = 13, Color = theme.SubText, Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    return {
        SetTitle = function(_, t)
            t = tostring(t or "")
            TranslatedText(TitleLabel, t)
        end,
        SetContent = function(_, c)
            c = tostring(c or "")
            TranslatedText(ContentLabel, c)
        end,
        Instance = ParaFrame,
    }
end
function MenuMT:addLine()
    return self.Window:RegisterStatic(h("Frame", {
        Name = "Line", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 12),
        Children = {
            h("Frame", {
                BackgroundColor3 = self.Window:Theme().Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -8, 0, 1),
            }),
        },
    }, self.InnerSection))
end
function MenuMT:addButtonGrid(title, buttons)
    buttons = buttons or {}
    local Window = self.Window
    local theme = Window:Theme()
    local rows = math.ceil(#buttons / 3)
    local hasTitle = title and title ~= ""
    local headH = hasTitle and 44 or 14
    local totalH = headH + rows * 38 + math.max(rows - 1, 0) * 8 + 14
    local GridFrame = Kit.card(Window, self.InnerSection, { Name = "ButtonGrid", Height = totalH })
    Window:RegisterSearchable(GridFrame, title or "ButtonGrid", self)
    if hasTitle then
        tlabel(title, {
            Position = UDim2.fromOffset(16, 13), Size = UDim2.new(1, -32, 0, 18), Font = Enum.Font.GothamBold,
            TextSize = 14, Color = theme.Text, Truncate = true, ZIndex = 3, Parent = GridFrame,
        })
    end
    for idx, btnData in ipairs(buttons) do
        local col = (idx - 1) % 3
        local row = math.floor((idx - 1) / 3)
        local isLocked = btnData.Locked == true
        local Btn = Kit.card(Window, GridFrame, {
            Button = true, Name = "GridButton", Radius = Theme.Radius.Chip, Role = "Tile",
            Position = UDim2.new(col / 3, 16 - 8 * col, 0, headH + row * 46), Size = UDim2.new(1 / 3, -16, 0, 38),
            ZIndex = 3,
        })
        tlabel(btnData.Label or ("Button " .. idx), {
            Size = UDim2.new(1, isLocked and -24 or -8, 1, 0), Position = UDim2.fromOffset(4, 0),
            Font = Enum.Font.GothamBold, TextSize = 13, Color = isLocked and theme.Mute or theme.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = Btn,
        })
        if isLocked then
            Kit.icon(Btn, Kit.Icons.lock, 12, theme.Mute, {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ImageTransparency = 0.2, ZIndex = 5,
            })
            Kit.ripple(Btn)
            Btn.Activated:Connect(function()
                if typeof(btnData.LockedCallback) == "function" then
                    btnData.LockedCallback()
                else
                    Window.Library:Notify({
                        Title = "Locked",
                        Description = (btnData.Label or "This button") .. " is currently locked.",
                    }, { Time = 2 })
                end
            end)
        else
            Kit.ripple(Btn)
            Btn.Activated:Connect(function()
                Window:BumpAction()
                if typeof(btnData.Callback) == "function" then btnData.Callback() end
            end)
        end
    end
    return GridFrame
end
function MenuMT:addKeybind(title, default, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Keybind"
        default = cfg.Default or cfg.Key or Enum.KeyCode.RightControl
        callback = cfg.Callback or cfg.Function or function() end
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    default = default or Enum.KeyCode.RightControl
    if typeof(default) == "string" then
        default = toInput(default) or Enum.KeyCode.RightControl
    end
    if not checkCondition(opts.Condition) then return Dummy end
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    local CurrentKey = default
    if savekey then
        self.Window.Save:RegisterKey(savekey)
        CurrentKey = toInput(self.Window.Save:Get(savekey, nil)) or CurrentKey
    end
    local listening = false
    local Window = self.Window
    local theme = Window:Theme()
    local KeybindFrame = Kit.card(Window, self.InnerSection, { Name = "Keybind", Height = 50 })
    Window:RegisterSearchable(KeybindFrame, title, self)
    tlabel(title, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -144, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = theme.Text, Truncate = true, ZIndex = 3, Parent = KeybindFrame,
    })
    local KeybindButton = h("TextButton", {
        BackgroundColor3 = theme.Well, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(108, 30), Font = Enum.Font.GothamBold, Text = CurrentKey.Name,
        TextColor3 = theme.AccentLight, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false, ZIndex = 4,
        Children = { corner(Theme.Radius.Chip) },
    }, KeybindFrame)
    local function FormatKey(key)
        if typeof(key) == "EnumItem" then return key.Name end
        return tostring(key or "None")
    end
    local function UpdateKey(newKey)
        CurrentKey = newKey
        KeybindButton.Text = FormatKey(newKey)
        KeybindButton.TextColor3 = Window:Theme().AccentLight
        if savekey then self.Window.Save:ElementSave(savekey, newKey.Name) end
        pcall(callback, newKey)
    end
    local listenConn, listenToken = nil, 0
    local function stopListening()
        listening = false
        if listenConn then
            listenConn:Disconnect()
            listenConn = nil
        end
    end
    KeybindButton.Activated:Connect(function()
        if listening then return end
        listening = true
        listenToken = listenToken + (1)
        local token = listenToken
        KeybindButton.Text = "..."
        KeybindButton.TextColor3 = Window:Theme().Warn
        listenConn = UIS.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode ~= Enum.KeyCode.Unknown then
                    stopListening()
                    UpdateKey(input.KeyCode)
                end
            elseif input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.MouseButton2
                or input.UserInputType == Enum.UserInputType.MouseButton3 then
                stopListening()
                UpdateKey(input.UserInputType)
            end
        end)
        task.delay(6, function()
            if listening and token == listenToken then
                stopListening()
                KeybindButton.Text = FormatKey(CurrentKey)
                KeybindButton.TextColor3 = Window:Theme().AccentLight
            end
        end)
    end)
    registerControl(self, savekey, {
        Type = "Keybind", Default = default and default.Name or "RightControl",
        Set = function(val, fireCb)
            local k = toInput(val)
            if k then
                CurrentKey = k
                KeybindButton.Text = FormatKey(k)
                if fireCb ~= false then pcall(callback, k) end
            end
        end,
        Get = function() return CurrentKey and CurrentKey.Name or "None" end,
    })
    return {
        Set = function(_, key)
            local k = toInput(key)
            if k then UpdateKey(k) end
        end,
        Get = function(_) return CurrentKey end,
        Instance = KeybindFrame,
    }
end
function MenuMT:addColorPicker(title, default, callback, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Color Picker"
        default = cfg.Default or cfg.Color or cfg.Value or PAL.AccentLight
        callback = cfg.Callback or cfg.Function or callback
        opts = cfg
    end
    opts = opts or {}
    callback = callback or function() end
    default = Helpers.Hex(default, PAL.AccentLight)
    if not checkCondition(opts.Condition) then return Dummy end
    local savekey = opts.Flag or opts.SaveKey or opts.savekey
    local CurrentColor = default
    local CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
    if savekey then
        self.Window.Save:RegisterKey(savekey)
        local saved = self.Window.Save:Get(savekey, nil)
        if saved then
            CurrentColor = Helpers.Hex(saved, CurrentColor)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
        end
    end
    local isOpen = false
    local draggingSV, draggingHue = false, false
    local Window = self.Window
    local theme = Window:Theme()
    local CPFrame = Kit.card(Window, self.InnerSection, { Name = "ColorPickerFrame", Height = 50, Clip = true })
    Window:RegisterSearchable(CPFrame, title, self, UDim2.fromOffset(18, 25))
    tlabel(title or "Color Picker", {
        Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -164, 0, 50), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = theme.Text, Truncate = true, ZIndex = 3, Parent = CPFrame,
    })
    local Chip = h("TextButton", {
        Name = "ColorPreviewChip", BackgroundColor3 = CurrentColor, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 25),
        Size = UDim2.fromOffset(88, 30), AutoButtonColor = false, Text = "", ZIndex = 4,
        Children = { corner(Theme.Radius.Chip) },
    }, CPFrame)
    local HexBadge = Helpers.label(Helpers.ToHex(CurrentColor), {
        Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.Code, TextSize = 12,
        Color = readableOn(CurrentColor), Align = Enum.TextXAlignment.Center, ZIndex = 5, Parent = Chip,
    })
    local editor
    local presetColors = {
        C(239, 68, 68), C(249, 115, 22), C(234, 179, 8), C(34, 197, 94),
        C(6, 182, 212), C(59, 130, 246), PAL.AccentLight, C(255, 255, 255),
    }
    local function rgbText()
        return string.format("RGB: %d, %d, %d",
            math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255))
    end
    local function syncEditor()
        if not editor then return end
        editor.SVBox.BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1)
        editor.PickerDot.Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0)
        editor.HueCursor.Position = UDim2.new(0.5, 0, CurrentHue, 0)
        editor.RgbDisplay.Text = rgbText()
    end
    local function UpdateUI(doCallback)
        CurrentColor = Color3.fromHSV(CurrentHue, CurrentSat, CurrentVal)
        local hex = Helpers.ToHex(CurrentColor)
        Chip.BackgroundColor3 = CurrentColor
        HexBadge.Text = hex
        HexBadge.TextColor3 = readableOn(CurrentColor)
        syncEditor()
        if savekey then self.Window.Save:ElementSave(savekey, hex) end
        if doCallback ~= false then
            pcall(callback, CurrentColor, hex, {
                R = math.floor(CurrentColor.R * 255),
                G = math.floor(CurrentColor.G * 255),
                B = math.floor(CurrentColor.B * 255),
            })
        end
    end
    local function BuildEditor()
        local EditorContainer = h("Frame", {
            Name = "EditorContainer", BackgroundTransparency = 1,
            Position = UDim2.new(0, 14, 0, 52), Size = UDim2.new(1, -28, 0, 140), ZIndex = 3,
        }, CPFrame)
        local SVBox = h("TextButton", {
            Name = "SVBox", BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1), BorderSizePixel = 0, Text = "", AutoButtonColor = false,
            Size = UDim2.new(1, -32, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                corner(4),
                h("Frame", {
                    Name = "SatLayer", BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0), ZIndex = 5,
                    Children = {
                        corner(4),
                        h("UIGradient", {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(1, 1),
                            }),
                        }),
                    },
                }),
                h("Frame", {
                    Name = "ValLayer", BackgroundColor3 = C(0, 0, 0), BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0), ZIndex = 6,
                    Children = {
                        corner(4),
                        h("UIGradient", {
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(1, 0),
                            }),
                        }),
                    },
                }),
            },
        }, EditorContainer)
        local PickerDot = h("Frame", {
            Name = "PickerDot", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0),
            Size = UDim2.new(0, 10, 0, 10), ZIndex = 8,
            Children = {
                corner(0, 1),
                h("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PAL.Well, BorderSizePixel = 0,
                    Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 6, 0, 6), ZIndex = 9,
                    Children = { corner(0, 1) },
                }),
            },
        }, SVBox)
        local HueBar = h("TextButton", {
            Name = "HueBar", BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, Text = "", AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 22, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                corner(4),
                h("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.00, C(255, 0, 0)),
                        ColorSequenceKeypoint.new(0.17, C(255, 255, 0)),
                        ColorSequenceKeypoint.new(0.33, C(0, 255, 0)),
                        ColorSequenceKeypoint.new(0.50, C(0, 255, 255)),
                        ColorSequenceKeypoint.new(0.67, C(0, 0, 255)),
                        ColorSequenceKeypoint.new(0.83, C(255, 0, 255)),
                        ColorSequenceKeypoint.new(1.00, C(255, 0, 0)),
                    }),
                }),
            },
        }, EditorContainer)
        local HueCursor = h("Frame", {
            Name = "HueCursor", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(0.5, 0, CurrentHue, 0),
            Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Children = { corner(0, 1) },
        }, HueBar)
        local SwatchesRow = h("Frame", {
            Name = "SwatchesRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 88),
            Size = UDim2.new(1, 0, 0, 20), ZIndex = 4,
            Children = { Helpers.listLayout(5, true, Enum.HorizontalAlignment.Center) },
        }, EditorContainer)
        local InfoRow = h("Frame", {
            Name = "InfoRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 114),
            Size = UDim2.new(1, 0, 0, 22), ZIndex = 4,
        }, EditorContainer)
        local RgbDisplay = Helpers.label(rgbText(), {
            Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -78, 1, 0),
            Font = Enum.Font.Code, TextSize = 12, Color = PAL.SubText, ZIndex = 5, Parent = InfoRow,
        })
        local CopyHexBtn = h("TextButton", {
            Name = "CopyHexBtn", BackgroundColor3 = PAL.Tile, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.new(0, 70, 0, 20), Font = Enum.Font.GothamBold, Text = "COPY HEX",
            TextColor3 = PAL.SubText, TextSize = 12, AutoButtonColor = false, ZIndex = 5,
            Children = { corner(4) },
        }, InfoRow)
        editor = { Container = EditorContainer, SVBox = SVBox, PickerDot = PickerDot, HueCursor = HueCursor, RgbDisplay = RgbDisplay }
        for i, col in ipairs(presetColors) do
            local pBtn = h("TextButton", {
                Name = "Preset_" .. i, BackgroundColor3 = col, BorderSizePixel = 0,
                Size = UDim2.new(0, 18, 0, 18), Text = "", AutoButtonColor = false,
                LayoutOrder = i, ZIndex = 5, Children = { corner(3) },
            }, SwatchesRow)
            pBtn.Activated:Connect(function()
                CurrentColor = col
                CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
                UpdateUI(true)
            end)
        end
        CopyHexBtn.Activated:Connect(function()
            local hex = Helpers.ToHex(CurrentColor)
            pcall(function()
                if setclipboard then
                    setclipboard(hex)
                    self.Window.Library:Notify({ Title = "Color Copied", Description = hex .. " copied to clipboard!" })
                end
            end)
        end)
        local function UpdateSVFromInput(input)
            local absPos = SVBox.AbsolutePosition
            local absSize = SVBox.AbsoluteSize
            CurrentSat = math.clamp((input.Position.X - absPos.X) / absSize.X, 0, 1)
            CurrentVal = 1 - math.clamp((input.Position.Y - absPos.Y) / absSize.Y, 0, 1)
            UpdateUI(true)
        end
        local releaseScroll
        local activeColorInput, activeColorTarget
        local function grab()
            if not releaseScroll then releaseScroll = Kit.holdScroll(SVBox) end
        end
        local function UpdateHueFromInput(input)
            local absPos = HueBar.AbsolutePosition
            local absSize = HueBar.AbsoluteSize
            CurrentHue = math.clamp((input.Position.Y - absPos.Y) / math.max(absSize.Y, 1), 0, 1)
            UpdateUI(true)
        end
        local function BeginColorDrag(input, target)
            if activeColorInput then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
            activeColorInput, activeColorTarget = input, target
            draggingSV, draggingHue = target == "SV", target == "Hue"
            grab()
            if target == "SV" then UpdateSVFromInput(input) else UpdateHueFromInput(input) end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    if activeColorInput == input then
                        activeColorInput, activeColorTarget = nil, nil
                        draggingSV, draggingHue = false, false
                        if releaseScroll then releaseScroll() end
                        releaseScroll = nil
                    end
                end
            end)
        end
        SVBox.InputBegan:Connect(function(input) BeginColorDrag(input, "SV") end)
        HueBar.InputBegan:Connect(function(input) BeginColorDrag(input, "Hue") end)
        local function MatchesColorTouch(input)
            return activeColorInput and activeColorInput.UserInputType == Enum.UserInputType.Touch
                and input.UserInputType == Enum.UserInputType.Touch and input.TouchId == activeColorInput.TouchId
        end
        local function UpdateColorDrag(input)
            if activeColorTarget == "SV" then UpdateSVFromInput(input)
            elseif activeColorTarget == "Hue" then UpdateHueFromInput(input) end
        end
        self.Window:Bind(UIS.InputChanged, function(input)
            if activeColorInput and activeColorInput.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseMovement then UpdateColorDrag(input) end
        end)
        self.Window:Bind(UIS.TouchMoved, function(input)
            if MatchesColorTouch(input) then UpdateColorDrag(input) end
        end)
        local function EndColorDrag(input)
            if not activeColorInput then return end
            local mouseRelease = activeColorInput.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseButton1
            if input ~= activeColorInput and not mouseRelease and not MatchesColorTouch(input) then return end
            activeColorInput, activeColorTarget = nil, nil
            draggingSV, draggingHue = false, false
            if releaseScroll then releaseScroll() end
            releaseScroll = nil
        end
        self.Window:Bind(UIS.InputEnded, EndColorDrag)
        self.Window:Bind(UIS.TouchEnded, EndColorDrag)
    end
    Chip.Activated:Connect(function()
        if not editor then BuildEditor() end
        isOpen = not isOpen
        Motor.Tween(CPFrame, { Size = UDim2.new(1, 0, 0, isOpen and 204 or 46) }, 0.26, "Quint.Out")
    end)
    UpdateUI(false)
    registerControl(self, savekey, {
        Type = "ColorPicker", Default = Helpers.ToHex(default),
        Set = function(val, fireCb)
            CurrentColor = Helpers.Hex(val, PAL.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateUI(fireCb ~= false)
        end,
        Get = function() return Helpers.ToHex(CurrentColor) end,
    })
    return {
        Set = function(_, col)
            CurrentColor = Helpers.Hex(col, PAL.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateUI(true)
        end,
        Get = function(_) return CurrentColor end,
        GetValue = function(_) return CurrentColor end,
        GetHex = function(_) return Helpers.ToHex(CurrentColor) end,
        Instance = CPFrame,
    }
end
MenuMT.AddSubMenu = MenuMT.addSubMenu
MenuMT.AddButton = MenuMT.addButton
MenuMT.AddToggle = MenuMT.addToggle
MenuMT.AddSlider = MenuMT.addSlider
MenuMT.AddDropdown = MenuMT.addDropdown
MenuMT.AddMultiDropdown = MenuMT.addMultiDropdown
MenuMT.AddTextBox = MenuMT.addTextbox
MenuMT.AddTextbox = MenuMT.addTextbox
MenuMT.AddInput = MenuMT.addTextbox
MenuMT.addInput = MenuMT.addTextbox
MenuMT.AddLabel = MenuMT.addLabel
MenuMT.AddKeybind = MenuMT.addKeybind
MenuMT.AddLine = MenuMT.addLine
MenuMT.AddDivider = MenuMT.addLine
MenuMT.addDivider = MenuMT.addLine
MenuMT.AddParagraph = MenuMT.addParagraph
MenuMT.AddButtonGrid = MenuMT.addButtonGrid
MenuMT.AddColorPicker = MenuMT.addColorPicker
return true

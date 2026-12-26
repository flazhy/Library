local Library = ...
local Helpers, Kit, Motor, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local UIS, corner, h, stroke = Library.Shared.UIS, Library.Shared.corner, Library.Shared.h, Library.Shared.stroke
local WindowMT = Library.Window.WindowMT
local PIN_REVEAL_TIME = 2.5
function WindowMT:RegisterSearchable(elementFrame, title, menu, pinPosition)
    local tab = menu.Section.Tab
    local entry = {
        tabButton = tab.Button,
        scrollFrame = tab.ScrollFrame,
        sectionScroll = menu.Section.Scroll,
        sectionFrame = menu.Frame,
        elementFrame = elementFrame,
        tabTitle = tab.Title,
        menuTitle = menu.Title,
        SubMenuSelect = menu.SubMenuSelect,
        title = title or "",
        favKey = (tab.Title or "") .. "|" .. (menu.Title or "") .. "|" .. (title or ""),
    }
    table.insert(self.SearchRegistry, entry)
    self.Favorites.Entries[entry.favKey] = entry
    local function isPinned()
        for _, k in ipairs(self.Favorites.List) do
            if k == entry.favKey then return true end
        end
        return false
    end
    local chip, chipIcon, chipEdge
    local rowHover, chipHover, token = false, false, 0
    local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
    local chipTouchUntil = 0
    local touchInput, touchStart, touchStartTime
    local lastTapTime, lastTapPosition = nil, nil
    if not self.HoveredRows then
        self.HoveredRows = {}
        local lifted = 0
        self:Bind(UIS.InputEnded, function(input)
            if input.UserInputType ~= Enum.UserInputType.Touch then return end
            lifted = lifted + (1)
            local mine = lifted
            task.delay(PIN_REVEAL_TIME, function()
                if mine ~= lifted then return end
                for held in pairs(self.HoveredRows) do held.ReleaseHover() end
            end)
        end)
    end
    local function paintChip(instant)
        if not chip then return end
        local th = self:Theme()
        local pinned = isPinned()
        local function apply(inst, goal)
            if instant then Motor.Set(inst, goal) else Motor.Tween(inst, goal, 0.16, "Quad.Out") end
        end
        apply(chip, { BackgroundColor3 = pinned and th.Accent or th.Well })
        apply(chipIcon, { ImageColor3 = pinned and th.OnAccent or th.SubText })
        apply(chipEdge, { Color = pinned and th.AccentLight or th.Line })
    end
    local togglePin, refreshChip
    local function ensureChip()
        if chip then return end
        local th = self:Theme()
        chipEdge = stroke(th.Line, 0, 1)
        chipEdge.Name = "Edge"
        chip = h("TextButton", {
            Name = "_PinChip", BackgroundColor3 = th.Well, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            AnchorPoint = Vector2.new(0.5, 0.5), Position = pinPosition or UDim2.new(0, 18, 0, 0), Size = UDim2.fromOffset(24, 24),
            Visible = false, ZIndex = 60, Children = { corner(0, 1), chipEdge },
        }, elementFrame)
        chipIcon = Kit.icon(chip, Kit.Icons.pin, 12, th.SubText, {
            Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.52, 0.52), ZIndex = 61,
        })
        chip.MouseEnter:Connect(function() chipHover = true end)
        chip.MouseLeave:Connect(function()
            chipHover = false
            if refreshChip then refreshChip() end
        end)
        chip.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then chipTouchUntil = tick() + 0.6 end
        end)
        chip.Activated:Connect(function()
            if tick() < chipTouchUntil or touchOnly then return end
            togglePin()
        end)
        paintChip(true)
    end
    local sizeTween
    local function resizeChip(goal, duration, easing, done)
        if sizeTween then sizeTween:Cancel() end
        sizeTween = Motor.Tween(chip, { Size = goal }, duration, easing, done)
    end
    local function showChip()
        if touchOnly then return end
        ensureChip()
        if chip.Visible and chip.Size.X.Offset >= 24 then return end
        if not chip.Visible then
            paintChip(true)
            chip.Size = UDim2.fromOffset(8, 8)
        end
        chip.Visible = true
        resizeChip(UDim2.fromOffset(24, 24), 0.24, "Back.Out")
    end
    local function hideChip()
        if not chip or not chip.Visible then return end
        resizeChip(UDim2.fromOffset(6, 6), 0.12, "Quad.In", function()
            if chip and not (rowHover or chipHover) then chip.Visible = false end
        end)
    end
    refreshChip = function()
        token = token + (1)
        local mine = token
        if rowHover or chipHover then
            showChip()
        elseif chip and chip.Visible then
            task.delay(0.14, function()
                if mine == token and not (rowHover or chipHover) then hideChip() end
            end)
        end
    end
    togglePin = function()
        local list = self.Favorites.List
        local idx
        for i, k in ipairs(list) do
            if k == entry.favKey then idx = i break end
        end
        if idx then
            table.remove(list, idx)
            self.Library:Notify({ Title = "Favorites", Description = "Removed " .. (entry.title or ""), Icon = "pin" }, { Time = 2 })
        else
            table.insert(list, entry.favKey)
            self.Library:Notify({ Title = "Favorites", Description = "Pinned " .. (entry.title or ""), Icon = "pin" }, { Time = 2 })
        end
        self.Save:Save("_favorites", list)
        if self.Favorites.Refresh then self.Favorites.Refresh() end
        showChip()
        paintChip()
        refreshChip()
        local radius = elementFrame:FindFirstChildOfClass("UICorner")
        local pulse = h("Frame", {
            BackgroundColor3 = self:Theme().Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 40,
            Children = { corner(radius and radius.CornerRadius.Offset or 8) },
        }, elementFrame)
        Motor.Tween(pulse, { BackgroundTransparency = 1 }, 0.5, "Quad.Out", function()
            if pulse then pulse:Destroy() end
        end)
    end
    entry.TogglePin = togglePin
    entry.IsPinned = isPinned
    if isPinned() and self.Favorites.Refresh then self.Favorites.Refresh() end
    function entry.ReleaseHover()
        rowHover, chipHover = false, false
        self.HoveredRows[entry] = nil
        refreshChip()
    end
    elementFrame.MouseEnter:Connect(function()
        rowHover = true
        self.HoveredRows[entry] = true
        refreshChip()
    end)
    elementFrame.MouseLeave:Connect(function()
        rowHover = false
        self.HoveredRows[entry] = nil
        refreshChip()
    end)
    local function finishPinTouch(input)
        if input.UserInputType ~= Enum.UserInputType.Touch or not touchInput
            or input.TouchId ~= touchInput.TouchId then return end
        touchInput = nil
        local now = tick()
        local point = Vector2.new(input.Position.X, input.Position.Y)
        if input.UserInputState == Enum.UserInputState.Cancel or now - touchStartTime > 0.45
            or (point - touchStart).Magnitude > 14 then
            lastTapTime, lastTapPosition = nil, nil
            return
        end
        if lastTapTime and now - lastTapTime <= 0.38 and (point - lastTapPosition).Magnitude <= 28 then
            lastTapTime, lastTapPosition = nil, nil
            togglePin()
        else
            lastTapTime, lastTapPosition = now, point
        end
    end
    elementFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            togglePin()
        elseif input.UserInputType == Enum.UserInputType.Touch then
            if touchInput then
                touchInput, lastTapTime, lastTapPosition = nil, nil, nil
                return
            end
            touchInput = input
            touchStart = Vector2.new(input.Position.X, input.Position.Y)
            touchStartTime = tick()
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    finishPinTouch(input)
                end
            end)
        end
    end)
    elementFrame.InputEnded:Connect(finishPinTouch)
    return entry
end
function WindowMT:RegisterStatic(frame)
    table.insert(self.StaticElements, frame)
    if self.SearchMode then frame.Visible = false end
    return frame
end
function WindowMT:RefreshSectionVisibility()
    local cols, seen = {}, {}
    for _, v in ipairs(self.SearchRegistry) do
        if not seen[v.sectionScroll] then
            seen[v.sectionScroll] = true
            table.insert(cols, v.sectionScroll)
        end
    end
    local keep = self.SearchActiveFrame
    for _, col in ipairs(cols) do
        if col == keep then
            col.Visible = true
        else
        local colVisible = false
        for _, x in ipairs(col:GetChildren()) do
            if x.Name == "Section" then
                local sectionVisible = false
                for _, v in ipairs(self.SearchRegistry) do
                    if v.sectionScroll == col and v.sectionFrame == x and v.elementFrame.Visible then
                        sectionVisible = true
                        break
                    end
                end
                x.Visible = sectionVisible
                if sectionVisible then colVisible = true end
            end
        end
        col.Visible = colVisible
        end
    end
end
function WindowMT:NavigateToSearchEntry(entry)
    if not entry then return end
    if entry.SubMenuSelect then entry.SubMenuSelect() end
    self:ActivateScroll(entry.scrollFrame, entry.tabButton, nil, true)
    if self.SearchMode then self.PreSearchFrame = entry.scrollFrame end
    entry.elementFrame.Visible = true
    entry.sectionFrame.Visible = true
    entry.sectionScroll.Visible = true
    self:RefreshSectionVisibility()
    task.defer(function()
        local el, sc = entry.elementFrame, entry.sectionScroll
        if not (el and el.Parent and sc and sc.Parent) then return end
        local scale = math.max(self.UIScale.Scale, 0.01)
        local page = entry.scrollFrame
        if page and page.Parent and page.AbsoluteSize.X > 0 and sc.AbsoluteSize.X > 0 then
            local left = (sc.AbsolutePosition.X - page.AbsolutePosition.X) / scale
            local width = sc.AbsoluteSize.X / scale
            local view = page.AbsoluteSize.X / scale
            local current = page.CanvasPosition.X
            local goal = current
            if left < 0 then goal = math.max(0, current + left)
            elseif left + width > view then goal = math.max(0, current + left + width - view) end
            if goal ~= current then Motor.Tween(page, { CanvasPosition = Vector2.new(goal, page.CanvasPosition.Y) }, 0.32, "Quint.Out") end
        end
        local rel = (el.AbsolutePosition.Y - sc.AbsolutePosition.Y) / scale + sc.CanvasPosition.Y
        local targetY = math.max(0, rel - 40)
        Motor.Tween(sc, { CanvasPosition = Vector2.new(0, targetY) }, 0.32, "Quint.Out")
        local theme = self:Theme()
        local radius = el:FindFirstChildOfClass("UICorner")
        local flash = h("Frame", {
            BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 50,
            Children = { corner(radius and radius.CornerRadius.Offset or 8) },
        }, el)
        Motor.Tween(flash, { BackgroundTransparency = 1 }, 0.9, "Quad.Out", function()
            if flash then flash:Destroy() end
        end)
    end)
end
function WindowMT:SetupSearch()
    local theme = self:Theme()
    local R = Theme.Radius
    self.SearchMode, self.SearchOpen = false, false
    self.SearchActiveFrame, self.PreSearchFrame = nil, nil
    self.LastSearchMatches = {}
    self.SearchHistory = self.Save:Get("_opt_SearchHistory", {})
    local ROW_H = 44
    local function panelX() return self.SearchX or self.TabX or 252 end
    local function panelW() return math.max(self.SearchW or self.TabW or 380, 320) end
    local toggle = h("TextButton", {
        Name = "SearchBarFrame", BackgroundColor3 = theme.Tile, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.fromOffset(32, 32), LayoutOrder = 0, Children = { corner(R.Tile) },
    }, self.TopBar)
    self.SearchBarFrame, self.SearchToggleBtn = toggle, toggle
    self.SearchIcon = Kit.icon(toggle, Kit.Icons.search, 16, theme.SubText, {
        Name = "SearchIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    local fieldEdge = stroke(theme.Line, 0.5, 1)
    fieldEdge.Name = "Edge"
    local field = h("Frame", {
        Name = "SearchField", BackgroundColor3 = theme.Card, BorderSizePixel = 0, Visible = false, ZIndex = 8,
        AnchorPoint = self.TabContainer.AnchorPoint, Position = UDim2.new(0, self.SearchX or 252, 0.5, 0),
        Size = UDim2.fromOffset(self.SearchW or 380, 40),
        ClipsDescendants = true, Children = { corner(Theme.Radius.Card), fieldEdge },
    }, self.TopFrame)
    self.SearchField = field
    self.SearchFieldIcon = Kit.icon(field, Kit.Icons.search, 16, theme.AccentLight, {
        Name = "FieldIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), ZIndex = 9,
    })
    self.SearchBox = h("TextBox", {
        Name = "SearchBox", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -124, 1, 0),
        Font = Enum.Font.GothamMedium, PlaceholderText = "Search controls...", PlaceholderColor3 = theme.Mute, Text = "",
        TextColor3 = theme.Text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        ClipsDescendants = true, ZIndex = 9,
    }, field)
    self.SearchCountBadge = h("TextLabel", {
        Name = "SearchCount", BackgroundColor3 = theme.Accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(26, 18), Font = Enum.Font.GothamBold, Text = "0",
        TextColor3 = theme.OnAccent, TextSize = 12, Visible = false, ZIndex = 10, Children = { corner(0, 1) },
    }, field)
    self.SearchClearBtn = h("TextButton", {
        Name = "SearchClear", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), Font = Enum.Font.GothamBold, Text = "×", TextColor3 = theme.SubText, TextSize = 20,
        Visible = false, ZIndex = 10, AutoButtonColor = false, Children = { corner(0, 1) },
    }, field)
    local panel = h("Frame", {
        Name = "SearchHistoryFrame", BackgroundColor3 = theme.Body, BorderSizePixel = 0, Visible = false, ZIndex = 50,
        Position = UDim2.fromOffset(panelX(), 58), Size = UDim2.fromOffset(panelW(), 0), ClipsDescendants = true,
        Children = { corner(14), stroke(theme.Line, 0, 1) },
    }, self.Body)
    self.SearchHistoryFrame = panel
    local header = Helpers.label("", {
        Name = "PanelHeader", Position = UDim2.fromOffset(18, 11), Size = UDim2.new(1, -36, 0, 16), Font = Enum.Font.GothamBold,
        TextSize = 12, Color = theme.Mute, ZIndex = 51, Parent = panel,
    })
    local list = h("ScrollingFrame", {
        Name = "SearchTreeScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Visible = false,
        Position = UDim2.fromOffset(6, 34), Size = UDim2.new(1, -12, 0, 0), CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = theme.Line,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 51,
        Children = { Helpers.listLayout(2, false, Enum.HorizontalAlignment.Center), Helpers.padding(2, 4, 2, 4) },
    }, panel)
    self.SearchTreeScroll = list
    local overPanel, pressing = false, false
    panel.MouseEnter:Connect(function() overPanel = true end)
    panel.MouseLeave:Connect(function() overPanel = false end)
    local function hidePanel()
        Motor.CancelAll(panel)
        panel.Visible = false
        list.Visible = false
        overPanel, pressing = false, false
    end
    self.HideSearchPanel = hidePanel
    local function clearRows()
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
    end
    local lastTitle, lastRows
    local function present(title, rowsHeight)
        lastTitle, lastRows = title, rowsHeight
        header.Text = title
        local room = self.BaseH - 58 - 34 - 8 - 12
        local view = math.min(rowsHeight, ROW_H * 7 + 12, math.max(room, ROW_H * 2))
        list.Size = UDim2.new(1, -12, 0, view)
        list.Visible = true
        panel.Position = UDim2.fromOffset(panelX(), 58)
        Motor.CancelAll(panel)
        if not panel.Visible then panel.Size = UDim2.fromOffset(panelW(), 0) end
        panel.Visible = true
        Motor.Tween(panel, { Size = UDim2.fromOffset(panelW(), 34 + view + 8) }, 0.16, "Quint.Out")
    end
    self:AddResizeHook(function()
        if panel.Visible and lastRows then present(lastTitle, lastRows) end
    end)
    local function newRow(order, height)
        local btn = h("TextButton", {
            Name = "Result", BackgroundColor3 = self:Theme().Tile, BackgroundTransparency = 1, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, height), LayoutOrder = order, ZIndex = 52,
            Children = { corner(R.Tile) },
        }, list)
        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                pressing = true
            end
        end)
        return btn
    end
    local function initialsMatch(str, pattern)
        if #pattern < 2 then return false end
        local at = 1
        for word in str:gmatch("%w+") do
            if word:sub(1, 1) == pattern:sub(at, at) then
                at = at + 1
                if at > #pattern then return true end
            end
        end
        return false
    end
    local function closeMatch(str, pattern)
        if #pattern < 3 then return false end
        local first = pattern:sub(1, 1)
        local start = str:find(first, 1, true)
        while start do
            local at, last = 2, start
            for i = start + 1, #str do
                if at > #pattern then break end
                if str:sub(i, i) == pattern:sub(at, at) then
                    at = at + 1
                    last = i
                end
            end
            if at > #pattern and last - start + 1 <= #pattern + 2 then return true end
            start = str:find(first, start + 1, true)
        end
        return false
    end
    local function SplitWords(text)
        local words = {}
        for w in string.gmatch(string.lower(text), "%S+") do table.insert(words, w) end
        return words
    end
    local function ScoreSearchEntry(entry, query)
        local q = query:lower()
        local title = (entry.title or ""):lower()
        local menu = (entry.menuTitle or ""):lower()
        local tab = (entry.tabTitle or ""):lower()
        local path = tab .. " " .. menu .. " " .. title
        local score = 0
        if title == q then return 200 end
        if title:sub(1, #q) == q then score = math.max(score, 160) end
        if title:find(q, 1, true) then score = math.max(score, 120) end
        if menu:find(q, 1, true) then score = math.max(score, 90) end
        if tab:find(q, 1, true) then score = math.max(score, 70) end
        local words = SplitWords(q)
        if #words > 1 then
            local allHit, wordScore = true, 0
            for _, w in ipairs(words) do
                if path:find(w, 1, true) then wordScore = wordScore + 25 else allHit = false end
            end
            if allHit then score = math.max(score, 100 + wordScore) end
        end
        if initialsMatch(title, q) then score = math.max(score, 55) end
        if closeMatch(title, q) then score = math.max(score, 45) end
        return score
    end
    local function SaveSearchToHistory(query)
        query = query:gsub("^%s+", ""):gsub("%s+$", "")
        if query == "" or #query < 2 then return end
        for i = #self.SearchHistory, 1, -1 do
            if self.SearchHistory[i] == query then table.remove(self.SearchHistory, i) end
        end
        table.insert(self.SearchHistory, 1, query)
        if #self.SearchHistory > 8 then table.remove(self.SearchHistory, 9) end
        self.Save:Save("_opt_SearchHistory", self.SearchHistory)
    end
    local function showResults(matches, query)
        clearRows()
        local th = self:Theme()
        if #matches == 0 then
            Helpers.label("Nothing matches \"" .. query .. "\". Try another word.", {
                Name = "NoResults", Size = UDim2.new(1, 0, 0, 36), Font = Enum.Font.Gotham, TextSize = 13, Color = th.Mute,
                Align = Enum.TextXAlignment.Center, ZIndex = 52, Parent = list,
            })
            present("No results", 40)
            return
        end
        local shown = math.min(#matches, 20)
        for i = 1, shown do
            local entry = matches[i]
            local btn = newRow(i, ROW_H)
            Helpers.label(entry.title or "", {
                Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamBold,
                TextSize = 14, Color = th.Text, Truncate = true, ZIndex = 53, Parent = btn,
            })
            Helpers.label((entry.tabTitle or "") .. "  ›  " .. (entry.menuTitle or ""), {
                Position = UDim2.fromOffset(14, 25), Size = UDim2.new(1, -28, 0, 14), Font = Enum.Font.Gotham,
                TextSize = 12, Color = th.Mute, Truncate = true, ZIndex = 53, Parent = btn,
            })
            btn.Activated:Connect(function()
                pressing = false
                self:NavigateToSearchEntry(entry)
                hidePanel()
            end)
        end
        present(#matches .. (#matches == 1 and " result" or " results"), shown * (ROW_H + 2) + 4)
    end
    local function showHistory()
        if #self.SearchHistory == 0 then
            hidePanel()
            return
        end
        clearRows()
        local th = self:Theme()
        for i, query in ipairs(self.SearchHistory) do
            local btn = newRow(i, 36)
            Kit.icon(btn, Kit.Icons.clock, 14, th.Mute, {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 53,
            })
            Helpers.label(query, {
                Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -54, 1, 0), Font = Enum.Font.GothamMedium,
                TextSize = 14, Color = th.SubText, Truncate = true, ZIndex = 53, Parent = btn,
            })
            btn.Activated:Connect(function()
                pressing = false
                self.SearchBox.Text = query
                self:DoSearch(query)
                hidePanel()
            end)
        end
        present("Recent searches", #self.SearchHistory * 38 + 4)
    end
    function self:DoSearch(query)
        query = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
        self.SearchClearBtn.Visible = query ~= ""
        if query == "" then
            self.SearchMode = false
            self.LastSearchMatches = {}
            self.SearchCountBadge.Visible = false
            hidePanel()
            for _, v in ipairs(self.SearchRegistry) do
                v.elementFrame.Visible = true
                v.sectionFrame.Visible = true
                v.sectionScroll.Visible = true
            end
            for _, frame in ipairs(self.StaticElements) do frame.Visible = true end
            for _, v in ipairs(self.Tabs) do v:LayoutAll() end
            local back = self.PreSearchFrame
            self.PreSearchFrame = nil
            if back then
                local owner = self.PageOwner[back]
                if owner then self:ActivateScroll(back, owner.Button, nil, true) end
            end
            return
        end
        if not self.SearchMode then
            self.SearchMode = true
            self.PreSearchFrame = self.SearchActiveFrame
        end
        for _, v in ipairs(self.SearchRegistry) do v.elementFrame.Visible = false end
        for _, frame in ipairs(self.StaticElements) do frame.Visible = false end
        for _, v in ipairs(self.Tabs) do self:PaintTab(v, false, true) end
        local scored = {}
        for i, entry in ipairs(self.SearchRegistry) do
            local score = ScoreSearchEntry(entry, query)
            if score > 0 then table.insert(scored, { entry = entry, score = score, idx = i }) end
        end
        table.sort(scored, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.idx < b.idx
        end)
        self.LastSearchMatches = {}
        local firstEntry
        for _, item in ipairs(scored) do
            local entry = item.entry
            table.insert(self.LastSearchMatches, entry)
            entry.elementFrame.Visible = true
            firstEntry = firstEntry or entry
        end
        local count = #self.LastSearchMatches
        self.SearchCountBadge.Visible = count > 0
        self.SearchCountBadge.Text = tostring(count)
        self.SearchCountBadge.Size = UDim2.fromOffset(math.max(26, #tostring(count) * 8 + 14), 18)
        showResults(self.LastSearchMatches, query)
        if not firstEntry then
            self:HideAllPages()
            return
        end
        self:RefreshSectionVisibility()
        self:ActivateScroll(firstEntry.scrollFrame, firstEntry.tabButton, nil, true)
    end
    local function ExpandSearch()
        if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
        if self.SearchOpen then return end
        self.SearchOpen = true
        self:RefreshHeader()
        local th = self:Theme()
        Motor.Tween(toggle, { BackgroundColor3 = th.Line }, 0.12, "Quad.Out")
        Motor.Tween(self.SearchIcon, { ImageColor3 = th.AccentLight }, 0.12, "Quad.Out")
    end
    local function CollapseSearch(force)
        if not self.SearchOpen then return end
        if not force and (self.SearchBox.Text ~= "" or self.SearchBox:IsFocused()) then return end
        self.SearchOpen = false
        self:RefreshHeader()
        local th = self:Theme()
        Motor.Tween(toggle, { BackgroundColor3 = th.Tile }, 0.14, "Quad.Out")
        Motor.Tween(self.SearchIcon, { ImageColor3 = th.SubText }, 0.14, "Quad.Out")
    end
    self.ExpandSearch, self.CollapseSearch = ExpandSearch, CollapseSearch
    local searchToken = 0
    self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local text = self.SearchBox.Text
        self.SearchClearBtn.Visible = text ~= ""
        if text ~= "" then ExpandSearch() end
        searchToken = searchToken + 1
        local token = searchToken
        task.delay(0.08, function()
            if token ~= searchToken then return end
            self:DoSearch(text)
            if text == "" then hidePanel() end
        end)
    end)
    self.SearchClearBtn.Activated:Connect(function()
        self.SearchBox.Text = ""
        self:DoSearch("")
        hidePanel()
        self.SearchBox:CaptureFocus()
    end)
    toggle.Activated:Connect(function()
        if self.SearchOpen and not self.Minimized then
            self.SearchBox.Text = ""
            self:DoSearch("")
            hidePanel()
            CollapseSearch(true)
        else
            ExpandSearch()
            self.SearchBox:CaptureFocus()
        end
    end)
    self.SearchBox.Focused:Connect(function()
        Motor.Tween(fieldEdge, { Color = self:Theme().Accent }, 0.14, "Quad.Out")
        ExpandSearch()
        local q = self.SearchBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if q ~= "" and #self.LastSearchMatches > 0 then
            showResults(self.LastSearchMatches, q)
        elseif q == "" then
            showHistory()
        else
            hidePanel()
        end
    end)
    self.SearchBox.FocusLost:Connect(function(enterPressed)
        Motor.Tween(fieldEdge, { Color = self:Theme().Line }, 0.18, "Quad.Out")
        if enterPressed then SaveSearchToHistory(self.SearchBox.Text) end
        task.delay(0.18, function()
            if self.SearchBox:IsFocused() or overPanel or pressing then return end
            hidePanel()
            CollapseSearch()
        end)
    end)
    table.insert(self.ThemeHooks, function(to)
        if not self.SearchOpen then self.SearchIcon.ImageColor3 = to.SubText end
    end)
end
return true

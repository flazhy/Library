local Library = ...
local Helpers, Kit, Motor, Theme = Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local UIS = game:GetService("UserInputService")
local h, corner, stroke = Helpers.h, Helpers.corner, Helpers.stroke
local R = Theme.Radius
local ActivePanel = {}
local WIDTH, HEAD, ROW, GAP, MAX_ROWS, EMPTY_H, FOOT, MARGIN = 292, 48, 40, 4, 7, 56, 40, 8
function ActivePanel.Create(Window)
    local panel = { Listeners = {} }
    local built, open, queued = false, false, false
    local frame, scale, header, countLabel, list, empty, footer, offAllButton
    local rows = {}
    local targetH = HEAD + EMPTY_H + 8
    local saveToken = 0
    local anchorBottom = false
    local function panelScale()
        return math.clamp(Window.UIScale.Scale, 0.75, 1.5)
    end
    local function running()
        local out = {}
        for _, fn in ipairs(Window.ActiveFns) do
            local ok, on = pcall(fn.Get)
            if ok and on then out[#out + 1] = fn end
        end
        return out
    end
    local function eligibleCount(items)
        local count = 0
        for _, fn in ipairs(items) do
            if Window:IsBulkOffEligible(fn) then count = count + 1 end
        end
        return count
    end
    local function announce()
        for _, fn in ipairs(panel.Listeners) do pcall(fn, open) end
    end
    local function clamp()
        if not built then return end
        local area, s = Window:GetArea(), scale.Scale
        local pos = frame.Position
        local x = math.clamp(pos.X.Offset, MARGIN, math.max(MARGIN, area.X - WIDTH * s - MARGIN))
        local y = math.clamp(pos.Y.Offset, MARGIN, math.max(MARGIN, area.Y - targetH * s - MARGIN))
        if x ~= pos.X.Offset or y ~= pos.Y.Offset then frame.Position = UDim2.fromOffset(x, y) end
    end
    local function savePosition()
        local area, s = Window:GetArea(), panelScale()
        local freeX = math.max(area.X - WIDTH * s - MARGIN * 2, 1)
        local freeY = math.max(area.Y - targetH * s - MARGIN * 2, 1)
        local pos = frame.Position
        Window.Save:Save("_opt_ActivePanel", {
            x = math.clamp((pos.X.Offset - MARGIN) / freeX, 0, 1),
            y = math.clamp((pos.Y.Offset - MARGIN) / freeY, 0, 1),
        })
    end
    local function defaultSpot(w, hgt, area)
        local pos = Window.Body.AbsolutePosition - Window.ScreenGui.AbsolutePosition
        local size = Window.Body.AbsoluteSize
        if size.X > 0 then
            if pos.X + size.X + 12 + w <= area.X - MARGIN then
                return pos.X + size.X + 12, math.max(pos.Y + 8, MARGIN), false
            elseif pos.X - 12 - w >= MARGIN then
                return pos.X - 12 - w, math.max(pos.Y + 8, MARGIN), false
            end
        end
        return area.X - w - 16, area.Y - hgt - 16, true
    end
    local function startPosition()
        local area, s = Window:GetArea(), panelScale()
        local w, hgt = WIDTH * s, targetH * s
        local saved = Window.Save:Get("_opt_ActivePanel", nil)
        local x, y
        if type(saved) == "table" and tonumber(saved.x) and tonumber(saved.y) then
            x = MARGIN + math.clamp(saved.x, 0, 1) * math.max(area.X - w - MARGIN * 2, 0)
            y = MARGIN + math.clamp(saved.y, 0, 1) * math.max(area.Y - hgt - MARGIN * 2, 0)
            anchorBottom = false
        else
            x, y, anchorBottom = defaultSpot(w, hgt, area)
        end
        frame.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
        clamp()
    end
    local refresh
    local function build()
        if built then return end
        built = true
        local th = Window:Theme()
        frame = h("Frame", {
            Name = "ActivePanel", BackgroundColor3 = th.Card, BorderSizePixel = 0, Active = true, Visible = false,
            Size = UDim2.fromOffset(WIDTH, targetH), ZIndex = 30, ClipsDescendants = true,
            Children = { corner(R.Card), stroke(th.Line, 0.3, 1) },
        }, Window.ScreenGui)
        Kit.tone(frame, th.CardLit, th.Card, 90)
        scale = h("UIScale", { Scale = panelScale() }, frame)
        header = h("Frame", {
            Name = "Header", BackgroundTransparency = 1, Active = true, Size = UDim2.new(1, 0, 0, HEAD), ZIndex = 31,
        }, frame)
        local titleRow = h("Frame", {
            Name = "TitleRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -52, 1, 0),
            ZIndex = 31,
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                }),
            },
        }, header)
        Kit.icon(titleRow, Kit.Icons.grip, 16, th.Mute, { Name = "Grip", LayoutOrder = 1, ZIndex = 32 })
        Kit.text(Window, "Active Functions", "Head", {
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 32,
            Parent = titleRow,
        })
        local _, label = Kit.badge(Window, titleRow, "0", { Name = "CountChip", Order = 3, ZIndex = 32, Size = UDim2.fromOffset(28, 18) })
        countLabel = label
        local close = h("TextButton", {
            Name = "PanelClose", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0, HEAD / 2), Size = UDim2.fromOffset(28, 28), ZIndex = 33, Children = { corner(0, 1) },
        }, header)
        Kit.icon(close, Kit.Icons.close, 14, th.Mute, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 34,
        })
        close.Activated:Connect(function() panel.Close() end)
        list = h("ScrollingFrame", {
            Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, HEAD), Size = UDim2.new(1, -16, 0, EMPTY_H),
            CanvasSize = UDim2.new(), ScrollBarThickness = 2, ScrollBarImageColor3 = th.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 31,
            Children = { Helpers.listLayout(GAP, false, Enum.HorizontalAlignment.Center) },
        }, frame)
        empty = Kit.text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
            Name = "EmptyState", Position = UDim2.fromOffset(24, HEAD), Size = UDim2.new(1, -48, 0, EMPTY_H), Wrapped = true,
            Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center, ZIndex = 32, Parent = frame,
        })
        footer = h("Frame", { Name = "Footer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, FOOT), ZIndex = 31 }, frame)
        local offAll = Kit.actionButton(Window, footer, "Turn all off", {
            Name = "TurnAllOff", Variant = "Soft", Width = WIDTH - 16, Height = 32, ZIndex = 32,
        })
        offAll.Position = UDim2.fromOffset(8, 4)
        offAllButton = offAll
        offAll.Activated:Connect(function()
            Window:BumpAction()
            if eligibleCount(running()) > 0 then Window:TurnAllOff() else Window:RestoreActive() end
            refresh(false)
        end)
        Helpers.MakeDraggable(header, frame, UIS, function(signal, fn) return Window:Bind(signal, fn) end, function()
            anchorBottom = false
            clamp()
            saveToken = saveToken + (1)
            local token = saveToken
            task.delay(0.4, function()
                if token == saveToken and frame.Parent then savePosition() end
            end)
        end)
        Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
            scale.Scale = panelScale()
            clamp()
        end)
        Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), clamp)
        table.insert(Window.ThemeHooks, function()
            if open then refresh(true) end
        end)
    end
    refresh = function(instant)
        if not built then return end
        for _, row in ipairs(rows) do row:Destroy() end
        rows = {}
        local th = Window:Theme()
        local items = running()
        countLabel.Text = tostring(#items)
        local eligible = eligibleCount(items)
        local undo = eligible == 0 and Window.TurnedOff ~= nil and #Window.TurnedOff > 0
        empty.Visible = #items == 0
        list.Visible = #items > 0
        footer.Visible = eligible > 0 or undo
        Window.TSet(offAllButton, undo and ("Restore " .. #Window.TurnedOff) or "Turn all off")
        for i, fn in ipairs(items) do
            local row = Kit.card(Window, list, {
                Button = true, Name = "ActiveRow", Height = ROW, Order = i, Radius = R.Chip, Role = "Tile",
            })
            Kit.text(Window, fn.Title, "Small", {
                Name = "RowTitle", Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -56, 0, 17), Truncate = true, ZIndex = 3,
                Parent = row,
            })
            local entry = fn.Entry
            Kit.text(Window, entry and ((entry.tabTitle or "") .. " › " .. (entry.menuTitle or "")) or "", "Cap", {
                Name = "RowWhere", Position = UDim2.fromOffset(12, 21), Size = UDim2.new(1, -56, 0, 14), Truncate = true, ZIndex = 3,
                Parent = row,
            })
            local off = h("TextButton", {
                Name = "RowOff", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(30, 30), ZIndex = 4, Children = { corner(0, 1) },
            }, row)
            Kit.icon(off, Kit.Icons.power, 15, th.Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4,
            })
            off.Activated:Connect(function()
                Window:BumpAction()
                pcall(fn.Set, false)
                panel.Queue()
            end)
            row.Activated:Connect(function()
                if not fn.Entry then return end
                if not Window.UIVisible then Window:ToggleUI(true) end
                Window:NavigateToSearchEntry(fn.Entry)
            end)
            rows[#rows + 1] = row
        end
        local shown = math.min(#items, MAX_ROWS)
        local listH = #items == 0 and EMPTY_H or (shown * ROW + (shown - 1) * GAP)
        list.Size = UDim2.new(1, -16, 0, listH)
        list.CanvasSize = UDim2.fromOffset(0, #items == 0 and 0 or (#items * ROW + (#items - 1) * GAP))
        footer.Position = UDim2.fromOffset(0, HEAD + listH + 4)
        targetH = HEAD + listH + 8 + ((eligible > 0 or undo) and FOOT or 0)
        if instant or not open then
            frame.Size = UDim2.fromOffset(WIDTH, targetH)
        else
            Motor.Tween(frame, { Size = UDim2.fromOffset(WIDTH, targetH) }, 0.22, "Quint.Out")
            if anchorBottom then
                local area = Window:GetArea()
                local y = math.max(MARGIN, area.Y - targetH * scale.Scale - 16)
                Motor.Tween(frame, { Position = UDim2.fromOffset(frame.Position.X.Offset, math.floor(y)) }, 0.22, "Quint.Out")
            end
        end
        clamp()
    end
    function panel.IsOpen()
        return open
    end
    function panel.Refresh()
        refresh(false)
    end
    function panel.Queue()
        if not open or queued then return end
        queued = true
        task.defer(function()
            queued = false
            if open then refresh(false) end
        end)
    end
    function panel.Open()
        if open then return true end
        build()
        open = true
        scale.Scale = panelScale()
        refresh(true)
        startPosition()
        Motor.CancelAll(frame)
        Motor.CancelAll(scale)
        local goal, base = frame.Position, scale.Scale
        frame.Visible = true
        frame.Position = goal + UDim2.fromOffset(0, 12)
        scale.Scale = base * 0.9
        Motor.Tween(scale, { Scale = base }, 0.26, "Back.Out")
        Motor.Tween(frame, { Position = goal }, 0.3, "Quint.Out")
        announce()
        return true
    end
    function panel.Close()
        if not open then return false end
        open = false
        Motor.CancelAll(frame)
        Motor.CancelAll(scale)
        local goal = frame.Position
        Motor.Tween(scale, { Scale = panelScale() * 0.92 }, 0.16, "Quad.In")
        Motor.Tween(frame, { Position = goal + UDim2.fromOffset(0, 8) }, 0.16, "Quad.In", function()
            if open or not frame.Parent then return end
            frame.Visible = false
            frame.Position = goal
            scale.Scale = panelScale()
        end)
        announce()
        return true
    end
    function panel.Toggle(force)
        local want = force
        if want == nil then want = not open end
        if want then panel.Open() else panel.Close() end
        return open
    end
    return panel
end
return ActivePanel

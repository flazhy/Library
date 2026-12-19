return function(Dependencies)
    local motor = Dependencies.Motor
    local theme = Dependencies.Theme
    local Helpers = Dependencies.Helpers
    local kit = Dependencies.Kit
    local uis = game:GetService("UserInputService")
    local h, Corner, Stroke = Helpers.h, Helpers.corner, Helpers.stroke
    local r = theme.Radius
    local ActivePanel = {}
    local width, head, row1, gap, MAX_ROWS, EMPTY_H, foot, MARGIN = 292, 48, 40, 4, 7, 56, 40, 8
    function ActivePanel.Create(Window)
        local panel = { Listeners = {} }
        local built, open, Queued = false, false, false
        local frame, scale, Header, CountLabel, list, empty, Footer, OffAllButton
        local rows = {}
        local TargetH = head + EMPTY_H + 8
        local SaveToken = 0
        local AnchorBottom = false
        local function PanelScale()
            return math.clamp(Window.UIScale.Scale, 0.75, 1.5)
        end
        local function Running()
            local out = {}
            for _,f in ipairs(Window.ActiveFns) do
                local NoException, on = pcall(f.Get)
                if NoException and on then out[#out + 1] = f end
            end
            return out
        end
        local function EligibleCount(items)
            local count = 0
            for _,f in ipairs(items) do
                if Window:IsBulkOffEligible(f) then count = count + 1 end
            end
            return count
        end
        local function Announce()
            for _,f in ipairs(panel.Listeners) do pcall(f, open) end
        end
        local function clamp()
            if not built then return end
            local area, s = Window:GetArea(), scale.Scale
            local pos = frame.Position
            local x = math.clamp(pos.X.Offset, MARGIN, math.max(MARGIN, area.X - width * s - MARGIN))
            local y = math.clamp(pos.Y.Offset, MARGIN, math.max(MARGIN, area.Y - TargetH * s - MARGIN))
            if x ~= pos.X.Offset or y ~= pos.Y.Offset then frame.Position = UDim2.fromOffset(x, y) end
        end
        local function SavePosition()
            local area, s = Window:GetArea(), PanelScale()
            local freex = math.max(area.X - width * s - MARGIN * 2, 1)
            local freey = math.max(area.Y - TargetH * s - MARGIN * 2, 1)
            local pos = frame.Position
            Window.Save:Save("_opt_ActivePanel", {
                x = math.clamp((pos.X.Offset - MARGIN) / freex, 0, 1),
                y = math.clamp((pos.Y.Offset - MARGIN) / freey, 0, 1),
            })
        end
        local function DefaultSpot(w, hgt, area)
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
        local function StartPosition()
            local area, s = Window:GetArea(), PanelScale()
            local w, hgt = width * s, TargetH * s
            local saved = Window.Save:Get("_opt_ActivePanel", nil)
            local x, y
            if type(saved) == "table" and tonumber(saved.x) and tonumber(saved.y) then
                x = MARGIN + math.clamp(saved.x, 0, 1) * math.max(area.X - w - MARGIN * 2, 0)
                y = MARGIN + math.clamp(saved.y, 0, 1) * math.max(area.Y - hgt - MARGIN * 2, 0)
                AnchorBottom = false
            else
                x, y, AnchorBottom = DefaultSpot(w, hgt, area)
            end
            frame.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
            clamp()
        end
        local Refresh1
        local function build()
            if built then return end
            built = true
            local th = Window:Theme()
            frame = h("Frame", {
                Name = "ActivePanel", BackgroundColor3 = th.Card, BorderSizePixel = 0, Active = true, Visible = false,
                size = UDim2.fromOffset(width, TargetH), ZIndex = 30, ClipsDescendants = true,
                Children = { Corner(r.Card), Stroke(th.Line, 0.3, 1) },
            }, Window.ScreenGui)
            kit.tone(frame, th.CardLit, th.Card, 90)
            scale = h("UIScale", { Scale = PanelScale() }, frame)
            Header = h("Frame", {
                Name = "Header", BackgroundTransparency = 1, Active = true, size = UDim2.new(1, 0, 0, head), ZIndex = 31,
            }, frame)
            local TitleRow = h("Frame", {
                Name = "TitleRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -52, 1, 0),
                ZIndex = 31,
                Children = {
                    h("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                    }),
                },
            }, Header)
            kit.icon(TitleRow, kit.Icons.grip, 16, th.Mute, { Name = "Grip", LayoutOrder = 1, ZIndex = 32 })
            kit.text(Window, "Active Functions", "Head", {
                Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 32,
                Parent = TitleRow,
            })
            local _, label = kit.badge(Window, TitleRow, "0", { Name = "CountChip", Order = 3, ZIndex = 32, size = UDim2.fromOffset(28, 18) })
            CountLabel = label
            local close = h("TextButton", {
                Name = "PanelClose", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0, head / 2), size = UDim2.fromOffset(28, 28), ZIndex = 33, Children = { Corner(0, 1) },
            }, Header)
            kit.icon(close, kit.Icons.close, 14, th.Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 34,
            })
            close.Activated:Connect(function() panel.Close() end)
            list = h("ScrollingFrame", {
                Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, head), size = UDim2.new(1, -16, 0, EMPTY_H),
                CanvasSize = UDim2.new(), ScrollBarThickness = 2, ScrollBarImageColor3 = th.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
                ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 31,
                Children = { Helpers.listLayout(gap, false, Enum.HorizontalAlignment.Center) },
            }, frame)
            empty = kit.text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
                Name = "EmptyState", Position = UDim2.fromOffset(24, head), size = UDim2.new(1, -48, 0, EMPTY_H), Wrapped = true,
                Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center, ZIndex = 32, Parent = frame,
            })
            Footer = h("Frame", { Name = "Footer", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, foot), ZIndex = 31 }, frame)
            local OffAll = kit.actionButton(Window, Footer, "Turn all off", {
                Name = "TurnAllOff", Variant = "Soft", width = width - 16, Height = 32, ZIndex = 32,
            })
            OffAll.Position = UDim2.fromOffset(8, 4)
            OffAllButton = OffAll
            OffAll.Activated:Connect(function()
                Window:BumpAction()
                if EligibleCount(Running()) > 0 then Window:TurnAllOff() else Window:RestoreActive() end
                Refresh1(false)
            end)
            Helpers.MakeDraggable(Header, frame, uis, function(Signal, fn) return Window:Bind(Signal, fn) end, function()
                AnchorBottom = false
                clamp()
                SaveToken = SaveToken + (1)
                local token = SaveToken
                task.delay(0.4, function()
                    if token == SaveToken and frame.Parent then SavePosition() end
                end)
            end)
            Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
                scale.Scale = PanelScale()
                clamp()
            end)
            Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), clamp)
            table.insert(Window.ThemeHooks, function()
                if open then Refresh1(true) end
            end)
        end
        Refresh1 = function(Instant)
            if not built then return end
            for _,r in ipairs(rows) do r:Destroy() end
            rows = {}
            local th = Window:Theme()
            local items = Running()
            CountLabel.Text = tostring(#items)
            local Eligible = EligibleCount(items)
            local undo = Eligible == 0 and Window.TurnedOff ~= nil and #Window.TurnedOff > 0
            empty.Visible = #items == 0
            list.Visible = #items > 0
            Footer.Visible = Eligible > 0 or undo
            Window.TSet(OffAllButton, undo and ("Restore " .. #Window.TurnedOff) or "Turn all off")
            for i,f in ipairs(items) do
                local row = kit.card(Window, list, {
                    Button = true, Name = "ActiveRow", Height = row1, Order = i, Radius = r.Chip, Role = "Tile",
                })
                kit.text(Window, f.Title, "Small", {
                    Name = "RowTitle", Position = UDim2.fromOffset(12, 4), size = UDim2.new(1, -56, 0, 17), Truncate = true, ZIndex = 3,
                    Parent = row,
                })
                local entry = f.Entry
                kit.text(Window, entry and ((entry.tabTitle or "") .. " › " .. (entry.menuTitle or "")) or "", "Cap", {
                    Name = "RowWhere", Position = UDim2.fromOffset(12, 21), size = UDim2.new(1, -56, 0, 14), Truncate = true, ZIndex = 3,
                    Parent = row,
                })
                local off = h("TextButton", {
                    Name = "RowOff", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -6, 0.5, 0), size = UDim2.fromOffset(30, 30), ZIndex = 4, Children = { Corner(0, 1) },
                }, row)
                kit.icon(off, kit.Icons.power, 15, th.Mute, {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4,
                })
                off.Activated:Connect(function()
                    Window:BumpAction()
                    pcall(f.Set, false)
                    panel.Queue()
                end)
                row.Activated:Connect(function()
                    if not f.Entry then return end
                    if not Window.UIVisible then Window:ToggleUI(true) end
                    Window:NavigateToSearchEntry(f.Entry)
                end)
                rows[#rows + 1] = row
            end
            local shown = math.min(#items, MAX_ROWS)
            local listh = #items == 0 and EMPTY_H or (shown * row1 + (shown - 1) * gap)
            list.Size = UDim2.new(1, -16, 0, listh)
            list.CanvasSize = UDim2.fromOffset(0, #items == 0 and 0 or (#items * row1 + (#items - 1) * gap))
            Footer.Position = UDim2.fromOffset(0, head + listh + 4)
            TargetH = head + listh + 8 + ((Eligible > 0 or undo) and foot or 0)
            if Instant or not open then
                frame.Size = UDim2.fromOffset(width, TargetH)
            else
                motor.Tween(frame, { Size = UDim2.fromOffset(width, TargetH) }, 0.22, "Quint.Out")
                if AnchorBottom then
                    local area = Window:GetArea()
                    local y = math.max(MARGIN, area.Y - TargetH * scale.Scale - 16)
                    motor.Tween(frame, { Position = UDim2.fromOffset(frame.Position.X.Offset, math.floor(y)) }, 0.22, "Quint.Out")
                end
            end
            clamp()
        end
        function panel.IsOpen()
            return open
        end
        function panel.Refresh()
            Refresh1(false)
        end
        function panel.Queue()
            if not open or Queued then return end
            Queued = true
            task.defer(function()
                Queued = false
                if open then Refresh1(false) end
            end)
        end
        function panel.Open()
            if open then return true end
            build()
            open = true
            scale.Scale = PanelScale()
            Refresh1(true)
            StartPosition()
            motor.CancelAll(frame)
            motor.CancelAll(scale)
            local goal, base = frame.Position, scale.Scale
            frame.Visible = true
            frame.Position = goal + UDim2.fromOffset(0, 12)
            scale.Scale = base * 0.9
            motor.Tween(scale, { Scale = base }, 0.26, "Back.Out")
            motor.Tween(frame, { Position = goal }, 0.3, "Quint.Out")
            Announce()
            return true
        end
        function panel.Close()
            if not open then return false end
            open = false
            motor.CancelAll(frame)
            motor.CancelAll(scale)
            local goal = frame.Position
            motor.Tween(scale, { Scale = PanelScale() * 0.92 }, 0.16, "Quad.In")
            motor.Tween(frame, { Position = goal + UDim2.fromOffset(0, 8) }, 0.16, "Quad.In", function()
                if open or not frame.Parent then return end
                frame.Visible = false
                frame.Position = goal
                scale.Scale = PanelScale()
            end)
            Announce()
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
end

return function(Dependencies)
    local Helpers = Dependencies.Helpers
    local h = Helpers.h
    
    local VirtualList = {}
    local function ViewportHeight(sf)
        local Layout = sf:FindFirstChildOfClass("UIListLayout")
        local pad = 0
        if Layout then
            pad = Layout.Padding.Offset * 2
    
            if Layout.Padding.Scale > 0 then pad = pad + Layout.Padding.Scale * sf.AbsoluteSize.Y end
        end
        for _,c in ipairs(sf:GetChildren()) do
            if c:IsA("UIPadding") then
                pad = pad + c.PaddingTop.Offset + c.PaddingBottom.Offset
            end
        end
        local scale = 1
        local node = sf
        while node do
            local ui = node:FindFirstChildOfClass("UIScale")
            if ui and ui.Scale > 0 then scale = scale * ui.Scale end
            node = node.Parent
        end
        return math.max(sf.AbsoluteSize.Y - pad, 0) / math.max(scale, 0.01)
    end
    function VirtualList.new(sf, o)
        o = o or {}
        local itemh = math.max(tonumber(o.ItemHeight) or 38, 1)
        local gap = math.max(tonumber(o.Gap) or 0, 0)
        local Overscan1 = math.max(tonumber(o.Overscan) or 2, 1)
        local items, count = {}, 0
        local Mounted, pool = {}, {}
        local PadTop, PadBottom = 0, 0
        local Queued = false
        local Handle = { OnMount = function() end }
        local Padding1
        for _,c in ipairs(sf:GetChildren()) do
            if c:IsA("UIPadding") then Padding1 = c break end
        end
        if Padding1 then
            PadTop = Padding1.PaddingTop.Offset
            PadBottom = Padding1.PaddingBottom.Offset
    
            Padding1.PaddingTop = UDim.new(0, 0)
            Padding1.PaddingBottom = UDim.new(0, 0)
        end
        local function ContentHeight()
            if count <= 0 then return 0 end
            return PadTop + count * itemh + math.max(count - 1, 0) * gap + PadBottom
        end
        local function Release(view)
            view.Host.Visible = false
            view.Host.LayoutOrder = 0
            view.Item = nil
            view.Key = nil
            view.Index = nil
            table.insert(pool, view)
        end
        local function Create()
            local host = h("Frame", {
                Name = "VRow", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, itemh), Visible = false, ZIndex = 3,
            }, sf)
            host:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                local want = host.AbsoluteSize.Y
                if want > 1 and math.abs(want - itemh) > 0.5 then itemh = want end
            end)
            return { Host = host }
        end
        local function mount(view, index)
            local item = items[index]
            view.Item = item
            view.Key = item
            view.Index = index
            view.Host.LayoutOrder = index
            view.Host.Visible = true
            pcall(o.Render, item, view.Host, index)
            pcall(Handle.OnMount, item, view.Host, index)
        end
        local function sync()
            if count <= 0 then
                for _,v in ipairs(Mounted) do Release(v) end
                Mounted = {}
                sf.CanvasSize = UDim2.new()
                return
            end
            local viewh = ViewportHeight(sf)
            if viewh < itemh then viewh = itemh * 4 end
            local MaxScroll = math.max(ContentHeight() - viewh, 0)
            local top = math.clamp(sf.CanvasPosition.Y, 0, MaxScroll)
            local pitch = itemh + gap
            local first = math.floor(math.max(top - PadTop, 0) / pitch) - Overscan1
            local last = math.ceil((math.max(top - PadTop, 0) + viewh) / pitch) + Overscan1
            first = math.clamp(first, 1, count)
            last = math.clamp(last, first, count)
            local Lookup = {}
            for _,v in ipairs(Mounted) do Lookup[v.Key] = v end
            local NextMounted = {}
            for i = first, last do
                local key = items[i]
                local view = Lookup[key]
                if view then
                    Lookup[key] = nil
                    if view.Index ~= i then
                        view.Index = i
                        view.Host.LayoutOrder = i
                        pcall(Handle.OnMount, key, view.Host, i)
                    end
                else
                    view = table.remove(pool) or Create()
                    mount(view, i)
                end
                NextMounted[#NextMounted + 1] = view
            end
            for _,l in pairs(Lookup) do Release(l) end
            Mounted = NextMounted
            sf.CanvasSize = UDim2.fromOffset(0, ContentHeight())
        end
        local function RequestSync()
            if Queued then return end
            Queued = true
            task.defer(function()
                Queued = false
                sync()
            end)
        end
        sf:GetPropertyChangedSignal("CanvasPosition"):Connect(RequestSync)
        sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(RequestSync)
        function Handle.SetItems(list)
            items = list or {}
            count = #items
            for _,v in ipairs(Mounted) do Release(v) end
            Mounted = {}
            sync()
    
            task.defer(function()
                if #Mounted == 0 or count > 0 then RequestSync() end
            end)
        end
        function Handle.Refresh()
            for _,v in ipairs(Mounted) do
                if v.Item ~= nil then pcall(o.Render, v.Item, v.Host, v.Index) end
            end
        end
        function Handle.ScrollToIndex(index, Center)
            if count <= 0 then return end
            index = math.clamp(tonumber(index) or 1, 1, count)
            local viewh = ViewportHeight(sf)
            local RowTop = PadTop + (index - 1) * (itemh + gap)
            local Target = Center and (RowTop - (viewh - itemh) / 2) or RowTop
            local MaxScroll = math.max(ContentHeight() - viewh, 0)
            sf.CanvasPosition = Vector2.new(0, math.clamp(Target, 0, MaxScroll))
            RequestSync()
        end
        function Handle.Count() return count end
        function Handle.ItemHeight() return itemh end
        function Handle.Destroy()
            for _,v in ipairs(Mounted) do
                if v.Host.Parent then v.Host:Destroy() end
            end
            for _,v in ipairs(pool) do
                if v.Host.Parent then v.Host:Destroy() end
            end
            Mounted, pool = {}, {}
            sf:Destroy()
        end
        return Handle
    end
    return VirtualList
end

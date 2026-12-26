local Library = ...
local Helpers = Library.Helpers
local h = Helpers.h
local VirtualList = {}
local function viewportHeight(sf)
    local layout = sf:FindFirstChildOfClass("UIListLayout")
    local pad = 0
    if layout then
        pad = layout.Padding.Offset * 2
        if layout.Padding.Scale > 0 then pad = pad + layout.Padding.Scale * sf.AbsoluteSize.Y end
    end
    for _, child in ipairs(sf:GetChildren()) do
        if child:IsA("UIPadding") then
            pad = pad + child.PaddingTop.Offset + child.PaddingBottom.Offset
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
    local itemH = math.max(tonumber(o.ItemHeight) or 38, 1)
    local gap = math.max(tonumber(o.Gap) or 0, 0)
    local overscan = math.max(tonumber(o.Overscan) or 2, 1)
    local items, count = {}, 0
    local mounted, pool = {}, {}
    local padTop, padBottom = 0, 0
    local queued = false
    local handle = { OnMount = function() end }
    local padding
    for _, child in ipairs(sf:GetChildren()) do
        if child:IsA("UIPadding") then padding = child break end
    end
    if padding then
        padTop = padding.PaddingTop.Offset
        padBottom = padding.PaddingBottom.Offset
        padding.PaddingTop = UDim.new(0, 0)
        padding.PaddingBottom = UDim.new(0, 0)
    end
    local function contentHeight()
        if count <= 0 then return 0 end
        return padTop + count * itemH + math.max(count - 1, 0) * gap + padBottom
    end
    local function release(view)
        view.Host.Visible = false
        view.Host.LayoutOrder = 0
        view.Item = nil
        view.Key = nil
        view.Index = nil
        table.insert(pool, view)
    end
    local function create()
        local host = h("Frame", {
            Name = "VRow", BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, itemH), Visible = false, ZIndex = 3,
        }, sf)
        host:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local want = host.AbsoluteSize.Y
            if want > 1 and math.abs(want - itemH) > 0.5 then itemH = want end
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
        pcall(handle.OnMount, item, view.Host, index)
    end
    local function sync()
        if count <= 0 then
            for _, view in ipairs(mounted) do release(view) end
            mounted = {}
            sf.CanvasSize = UDim2.new()
            return
        end
        local viewH = viewportHeight(sf)
        if viewH < itemH then viewH = itemH * 4 end
        local maxScroll = math.max(contentHeight() - viewH, 0)
        local top = math.clamp(sf.CanvasPosition.Y, 0, maxScroll)
        local pitch = itemH + gap
        local first = math.floor(math.max(top - padTop, 0) / pitch) - overscan
        local last = math.ceil((math.max(top - padTop, 0) + viewH) / pitch) + overscan
        first = math.clamp(first, 1, count)
        last = math.clamp(last, first, count)
        local lookup = {}
        for _, view in ipairs(mounted) do lookup[view.Key] = view end
        local nextMounted = {}
        for index = first, last do
            local key = items[index]
            local view = lookup[key]
            if view then
                lookup[key] = nil
                if view.Index ~= index then
                    view.Index = index
                    view.Host.LayoutOrder = index
                    pcall(handle.OnMount, key, view.Host, index)
                end
            else
                view = table.remove(pool) or create()
                mount(view, index)
            end
            nextMounted[#nextMounted + 1] = view
        end
        for _, leftover in pairs(lookup) do release(leftover) end
        mounted = nextMounted
        sf.CanvasSize = UDim2.fromOffset(0, contentHeight())
    end
    local function requestSync()
        if queued then return end
        queued = true
        task.defer(function()
            queued = false
            sync()
        end)
    end
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(requestSync)
    sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(requestSync)
    function handle.SetItems(list)
        items = list or {}
        count = #items
        for _, view in ipairs(mounted) do release(view) end
        mounted = {}
        sync()
        task.defer(function()
            if #mounted == 0 or count > 0 then requestSync() end
        end)
    end
    function handle.Refresh()
        for _, view in ipairs(mounted) do
            if view.Item ~= nil then pcall(o.Render, view.Item, view.Host, view.Index) end
        end
    end
    function handle.ScrollToIndex(index, center)
        if count <= 0 then return end
        index = math.clamp(tonumber(index) or 1, 1, count)
        local viewH = viewportHeight(sf)
        local rowTop = padTop + (index - 1) * (itemH + gap)
        local target = center and (rowTop - (viewH - itemH) / 2) or rowTop
        local maxScroll = math.max(contentHeight() - viewH, 0)
        sf.CanvasPosition = Vector2.new(0, math.clamp(target, 0, maxScroll))
        requestSync()
    end
    function handle.Count() return count end
    function handle.ItemHeight() return itemH end
    function handle.Destroy()
        for _, view in ipairs(mounted) do
            if view.Host.Parent then view.Host:Destroy() end
        end
        for _, view in ipairs(pool) do
            if view.Host.Parent then view.Host:Destroy() end
        end
        mounted, pool = {}, {}
        sf:Destroy()
    end
    return handle
end
return VirtualList

local Library = ...
local Helpers, Kit, Media, Motor, Theme = Library.Helpers, Library.Kit, Library.Media, Library.Motor, Library.Theme
local corner, h, lookupEnum = Library.Shared.corner, Library.Shared.h, Library.Shared.lookupEnum
local ApplyTranslation, RegisterTranslatable, TranslatedText, TranslationData, tlabel = Library.Translate.ApplyTranslation, Library.Translate.RegisterTranslatable, Library.Translate.TranslatedText, Library.Translate.TranslationData, Library.Translate.tlabel
local WindowMT = Library.Window.WindowMT
local dialogButton, rowButton = Library.Header.dialogButton, Library.Header.rowButton
local FontPresets = {
    { Name = "Default" },
    { Name = "Gotham", Regular = "Gotham", Bold = "GothamBold" },
    { Name = "Source Sans", Regular = "SourceSans", Bold = "SourceSansBold" },
    { Name = "Arial", Regular = "Arial", Bold = "ArialBold" },
    { Name = "Roboto", Regular = "Roboto", Bold = "Roboto" },
    { Name = "Ubuntu", Regular = "Ubuntu", Bold = "Ubuntu" },
    { Name = "Nunito", Regular = "Nunito", Bold = "Nunito" },
    { Name = "Titillium", Regular = "TitilliumWeb", Bold = "TitilliumWeb" },
    { Name = "Oswald", Regular = "Oswald", Bold = "Oswald" },
    { Name = "Jura", Regular = "Jura", Bold = "Jura" },
    { Name = "Merriweather", Regular = "Merriweather", Bold = "Merriweather" },
    { Name = "Code", Regular = "Code", Bold = "Code" },
    { Name = "Roboto Mono", Regular = "RobotoMono", Bold = "RobotoMono" },
}
local FontWeight = {
    Gotham = "Regular", GothamMedium = "Regular", SourceSans = "Regular", SourceSansLight = "Regular",
    Arial = "Regular", GothamBold = "Bold", GothamBlack = "Bold", SourceSansBold = "Bold",
    SourceSansSemibold = "Bold", ArialBold = "Bold",
}
local FontOriginal = setmetatable({}, { __mode = "k" })
local FontHooked = setmetatable({}, { __mode = "k" })
local FontByName = {}
for _, preset in ipairs(FontPresets) do FontByName[preset.Name] = preset end
local function lookupFont(name)
    return lookupEnum(Enum.Font, name)
end
local function isTextObject(inst)
    return inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")
end
local function styleFont(inst, preset)
    if not isTextObject(inst) or Helpers.KeepFont[inst] then return end
    local original = FontOriginal[inst]
    if not original then
        original = inst.Font
        FontOriginal[inst] = original
    end
    local target = original
    local weight = FontWeight[original.Name]
    if preset and preset.Regular and weight then
        target = lookupFont(weight == "Bold" and preset.Bold or preset.Regular) or original
    end
    if inst.Font ~= target then inst.Font = target end
end
local function hookFonts(root, getPreset)
    if not root or FontHooked[root] then return end
    FontHooked[root] = true
    root.DescendantAdded:Connect(function(inst)
        local preset = getPreset()
        if not (preset and preset.Regular) or not isTextObject(inst) then return end
        task.defer(function()
            if inst.Parent then styleFont(inst, getPreset()) end
        end)
    end)
end
local function MiniSlider(Window, parent, labelText, minV, maxV, step, value, fmt, onChange, order)
    local ui
    local function show(v)
        ui.Show((v - minV) / (maxV - minV), false)
        ui.SetValueText(fmt(v), true)
    end
    ui = Kit.slider(Window, parent, {
        Name = "MiniSlider", Title = labelText, Text = fmt(value), Order = order, Editable = false,
        Ratio = (value - minV) / (maxV - minV),
        OnInput = function(ratio, final)
            local v = math.floor((minV + (maxV - minV) * ratio) / step + 0.5) * step
            v = math.floor(math.clamp(v, minV, maxV) * 1000 + 0.5) / 1000
            show(v)
            onChange(v, final)
        end,
    })
    return { Frame = ui.Frame, Set = show }
end
function WindowMT:MakePicker(scroll, titleText, getOptions, getCurrent, onPick, maxHeight, order)
    maxHeight = maxHeight or 180
    local theme = self:Theme()
    local wrap = h("Frame", {
        Name = "Picker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = order or 0, Children = { Helpers.listLayout(6) },
    }, scroll)
    local head = Kit.card(self, wrap, { Button = true, Name = "PickerHead", Height = 52, Order = 1 })
    tlabel(titleText, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.42, 0, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, Color = theme.Text, Truncate = true, Parent = head,
    })
    local valueLabel = Helpers.label("", {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.new(0.58, -56, 0, 18),
        Font = Enum.Font.GothamBold, TextSize = 13, Color = theme.AccentLight,
        Align = Enum.TextXAlignment.Right, Truncate = true, Parent = head,
    })
    local arrow = Kit.icon(head, Kit.Icons.right, 16, theme.SubText, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
    })
    local list = h("ScrollingFrame", {
        Name = "Options", BackgroundColor3 = theme.Card, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(), ScrollBarThickness = 3,
        ScrollBarImageColor3 = theme.Line, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, LayoutOrder = 2,
        Children = { corner(Theme.Radius.Card), Helpers.padding(8, 8, 8, 8), Helpers.listLayout(4) },
    }, wrap)
    local isOpen = false
    local Picker = { Frame = wrap }
    local function setOpen(state)
        isOpen = state
        list.Visible = state
        Motor.Tween(arrow, { Rotation = state and 90 or 0 }, 0.2, "Quint.Out")
    end
    function Picker.Refresh()
        local options = getOptions()
        local current, fallback = getCurrent()
        local th = self:Theme()
        local shown, translate = fallback or "-", false
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        for i, opt in ipairs(options) do
            local active = opt.Value == current
            if active then shown, translate = opt.Label, opt.Translate == true end
            if isOpen then
                local row = h("TextButton", {
                    BackgroundColor3 = active and th.Accent or th.Tile, BackgroundTransparency = active and 0.78 or 1,
                    BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), Text = opt.Label,
                    Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
                    TextColor3 = active and th.AccentLight or th.SubText, LayoutOrder = i,
                    Children = { corner(Theme.Radius.Chip), Helpers.padding(0, 0, 0, 14) },
                }, list)
                if opt.Translate then RegisterTranslatable(row, opt.Label) end
                row.Activated:Connect(function()
                    setOpen(false)
                    onPick(opt.Value, opt.Label)
                    Picker.Refresh()
                end)
            end
        end
        list.Size = UDim2.new(1, 0, 0, isOpen and math.min(maxHeight, #options * 38 + 16) or 0)
        if translate then
            TranslatedText(valueLabel, shown)
        else
            RegisterTranslatable(valueLabel, nil)
            valueLabel.Text = shown
        end
    end
    function Picker.Close() setOpen(false) end
    head.Activated:Connect(function()
        setOpen(not isOpen)
        Picker.Refresh()
    end)
    Picker.Refresh()
    return Picker
end
function WindowMT:InitOptions()
    local autoSaveState = self.Save:Get("_opt_AutoSave", true)
    self.Save.IsAutoSave = function() return autoSaveState end
    self.GetAutoSave = function() return autoSaveState end
    self.SetAutoSave = function(v)
        autoSaveState = v == true
        self.Save:Save("_opt_AutoSave", autoSaveState)
        if self.AutoSaveSwitch then self.AutoSaveSwitch.Set(autoSaveState) end
    end
    self:SetBackgroundOpacity(self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5), true)
    self:SetBackground(self.Save:Get("_opt_Background", self.DefaultBackground or ""), true)
    self:SetFontPreset(self.Save:Get("_opt_Font", self.DefaultFont or "Default"), true)
    local lang = self.Save:Get("_opt_Language", self.DefaultLanguage or "en")
    if lang ~= "en" then self:SetLanguage(lang, true) end
    self:SetLite(self.Save:Get("_opt_Lite", false), true)
end
function WindowMT:BuildSettings(scroll)
    local n = 0
    local function nextOrder()
        n = n + (1)
        return n
    end
    local function switchRow(title, desc, getState, setState)
        local toggle = Kit.toggleRow(self, scroll, {
            Name = "MiniToggle", Title = title, Description = desc, State = getState(), Order = nextOrder(), Height = 60,
        })
        toggle.Frame.Activated:Connect(function()
            local state = not getState()
            setState(state)
            toggle.Switch.Set(state)
        end)
        return toggle.Frame, toggle.Switch
    end
    Kit.sectionTitle(self, scroll, "General", nextOrder())
    local _, autoSaveSwitch = switchRow("Auto Save changes", "Store your settings as you change them",
        function() return self.GetAutoSave() end,
        function(v) self.SetAutoSave(v) end)
    self.AutoSaveSwitch = autoSaveSwitch
    local _, liteSwitch = switchRow("Performance mode", "No animations; hide extra artwork",
        function() return self.Lite == true end,
        function(v) self:SetLite(v) end)
    self.LiteSwitch = liteSwitch
    local kbRow = Kit.card(self, scroll, { Button = true, Name = "UIKeybind", Height = 60, Order = nextOrder() })
    Kit.cardText(self, kbRow, "UI Keybind", "Press a key to show or hide the window", { Right = 136 })
    local kbChip = Kit.chipBox(self, kbRow, {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(108, 30),
    })
    self.KeybindValueLabel = Helpers.label(self.UIKeybindCode.Name, {
        Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Font = Enum.Font.GothamBold, TextSize = 13,
        Color = self:Theme().AccentLight, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = kbChip,
    })
    kbRow.Activated:Connect(function()
        self.UIKeybindListening = true
        self.KeybindValueLabel.Text = "..."
    end)
    local scaleSlider
    self.ScaleSliderSet = function(v) if scaleSlider then scaleSlider.Set(v) end end
    scaleSlider = MiniSlider(self, scroll, "UI Scale", self.UIScaleMin, self.UIScaleMax, 0.05,
        math.clamp(tonumber(self.Save:Get("_opt_UIScale", self.UIScaleDefault)) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax),
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v, final)
            if final then
                self.CommitScaleJob = nil
                self.PendingScale = nil
                self:ApplyUIScale(v)
                if self.ScaleSliderSet then self.ScaleSliderSet(v) end
            else
                self.PreferredScale = v
                self.DesignScale = v
                self:SetUIScalePreview(v)
                self:CommitUIScaleSoon(v)
                if self.ScaleSliderSet then self.ScaleSliderSet(v) end
            end
        end, nextOrder())
    do
        local applied = Helpers.label("", {
            Name = "ScaleApplied", Size = UDim2.new(1, -32, 0, 18), Position = UDim2.fromOffset(16, 0),
            Font = Enum.Font.GothamMedium, TextSize = 12, Color = self:Theme().SubText, Truncate = true,
            LayoutOrder = nextOrder(), ZIndex = 3,
        }, scroll)
        self.ScaleAppliedLabel = applied
        local function paintScaleApplied()
            local want = self.DesignScale or self.UIScaleDefault
            local got = self.CurrentEffectiveScale or want
            local stored = tonumber(self.Save:Get("_opt_UIScale", nil))
            if stored and math.abs(stored - got) > 0.005 then
                applied.Text = string.format("Saved %d%% - this screen renders %d%%", math.floor(stored * 100 + 0.5), math.floor(got * 100 + 0.5))
                applied.TextColor3 = self:Theme().AccentLight
            elseif stored then
                applied.Text = string.format("Saved and rendered at %d%%", math.floor(got * 100 + 0.5))
                applied.TextColor3 = self:Theme().SubText
            else
                applied.Text = string.format("Rendering at %d%% (not saved yet)", math.floor(got * 100 + 0.5))
                applied.TextColor3 = self:Theme().SubText
            end
        end
        paintScaleApplied()
        table.insert(self.ResizeHooks, paintScaleApplied)
        self.PaintScaleApplied = paintScaleApplied
        self.GetScaleReadout = function() return paintScaleApplied end
    end
    Kit.sectionTitle(self, scroll, "Theme Manager", nextOrder(), 8)
    local ThemeCards = {}
    local function paintThemeCards()
        local th = self:Theme()
        for name, entry in pairs(ThemeCards) do
            for _, swatch in ipairs(entry.swatches) do swatch.frame.BackgroundColor3 = swatch.color end
            local active = self.ThemeName == name
            entry.parts.Role = active and "Tile" or "Card"
            entry.card.BackgroundColor3 = th[entry.parts.Role]
            entry.name.TextColor3 = active and th.AccentLight or th.Text
            entry.active.Visible = active
            entry.apply.Visible = not active
        end
    end
    for _, tName in ipairs({ "Default Quantum", "Purple", "Crimson", "Ocean", "Emerald", "Sunset", "Christmas" }) do
        local tData = self.Library.Themes[tName]
        local card, parts = Kit.card(self, scroll, { Button = true, Name = "ThemeCard", Height = 54, Order = nextOrder() })
        local swatches = {}
        for i, col in ipairs(tData.PreviewColors) do
            swatches[i] = {
                color = col,
                frame = h("Frame", {
                    BackgroundColor3 = col, BorderSizePixel = 0, Position = UDim2.new(0, 16 + (i - 1) * 15, 0.5, -10),
                    Size = UDim2.fromOffset(20, 20), ZIndex = i, Children = { corner(0, 1) },
                }, card),
            }
        end
        local nameLabel = tlabel(tData.DisplayName, {
            Position = UDim2.fromOffset(90, 0), Size = UDim2.new(1, -180, 1, 0), Font = Enum.Font.GothamBold,
            TextSize = 14, Color = self:Theme().Text, Parent = card,
        })
        local markOpts = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = card,
        }
        markOpts.Color = self:Theme().AccentLight
        local activeMark = tlabel("Active", markOpts)
        markOpts = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = card,
            Color = self:Theme().Mute,
        }
        local applyMark = tlabel("Apply", markOpts)
        ThemeCards[tName] = { card = card, parts = parts, name = nameLabel, active = activeMark, apply = applyMark, swatches = swatches }
        card.Activated:Connect(function()
            if self.ThemeName == tName then return end
            self:ApplyTheme(tName)
            self.Library:Notify({ Title = "Theme Manager", Description = tName .. " theme applied." }, { Time = 2 })
        end)
    end
    paintThemeCards()
    table.insert(self.ThemeHooks, paintThemeCards)
    self:BuildAppearance(scroll, nextOrder)
end
function WindowMT:SetLite(on, silent)
    on = on == true
    self.Lite = on
    Motor.Lite = on
    if on and self.Intro and self.Intro.Visible then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
    end
    if not silent then self.Save:Save("_opt_Lite", on) end
    if self.LiteSwitch then self.LiteSwitch.Set(on, false) end
    if self.UpdateLiteProfile then self.UpdateLiteProfile(on) end
    if self.OnLite then self:OnLite(on) end
end
function WindowMT:SetLanguage(lang, silent)
    local code
    for name, c in pairs(TranslationData.Languages) do
        if lang == c or lang == name then code = c end
    end
    if not code then return false end
    TranslationData.Notify = function(text)
        self.Library:Notify({ Title = "Language", Description = text, Type = "warning" }, { Time = 5 })
    end
    ApplyTranslation(code)
    if not silent then
        self.Save:Save("_opt_Language", code)
        self.Library:Notify({
            Title = "Language",
            Description = code == "en" and "Interface restored to English." or "Translating the interface...",
        }, { Time = 2 })
    end
    if self.LanguagePicker then self.LanguagePicker.Refresh() end
    return true
end
function WindowMT:SetFontPreset(name, silent)
    local preset = FontByName[name]
    if not preset then return false end
    self.FontPreset = preset
    self.Library.FontPreset = preset
    local roots = { self.ScreenGui, self.Library.Notifications.GUI }
    for _, root in ipairs(roots) do
        hookFonts(root, function() return self.Library.FontPreset end)
        for _, inst in ipairs(root:GetDescendants()) do styleFont(inst, preset) end
    end
    if not silent then
        self.Save:Save("_opt_Font", preset.Name)
        self.Library:Notify({ Title = "Font", Description = preset.Name .. " font applied." }, { Time = 2 })
    end
    if self.FontPicker then self.FontPicker.Refresh() end
    if self.TopFrame then self:LayoutHeader() end
    return true
end
local RETIRED_BACKGROUND = "@bubbles"
function WindowMT:PaintBackground()
    if self.BackgroundTint then self.BackgroundTint.BackgroundTransparency = self.BackgroundOpacity or 0.5 end
end
function WindowMT:BackgroundProblem()
    if self.BackgroundMedia then return nil end
    return "No background is selected. Pick an image or video above, or enter an asset ID."
end
function WindowMT:SetBackgroundOpacity(value, silent)
    value = math.clamp(tonumber(value) or 0.5, 0.1, 1)
    self.BackgroundOpacity = value
    self:PaintBackground()
    if not silent then self.Save:Save("_opt_BackgroundOpacity", value) end
    if self.BackgroundSlider then self.BackgroundSlider.Set(value) end
end
function WindowMT:SetBackground(path, silent)
    local holder = self.BackgroundHolder
    if not holder then return false end
    path = Helpers.Trim(path or "")
    if path == RETIRED_BACKGROUND then path = "" end
    if self.BackgroundMedia then
        self.BackgroundMedia:Destroy()
        self.BackgroundMedia = nil
    end
    self.BackgroundPath = path
    holder.Visible = false
    if path ~= "" then
        local asset = Media.PathToAsset(path, self.Library.RootFolder or self.Library.Save.FolderName)
        if asset then
            local isVideo = Media.IsVideo(path)
            local props = {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 1,
                Name = isVideo and "BackgroundVideo" or "BackgroundImage",
                Children = { corner(10) },
            }
            if isVideo then
                props.Video, props.Looped, props.Volume, props.Playing = asset, true, 0, true
            else
                props.Image, props.ScaleType = asset, Enum.ScaleType.Crop
            end
            self.BackgroundMedia = h(isVideo and "VideoFrame" or "ImageLabel", props, holder)
            holder.Visible = true
        end
    end
    if self.BackgroundTexture then
        self.BackgroundTexture.Visible = self.TextureEnabled
    end
    self:PaintBackground()
    if not silent then self.Save:Save("_opt_Background", path) end
    if self.BackgroundPicker then self.BackgroundPicker.Refresh() end
    return self.BackgroundMedia ~= nil or path == ""
end
function WindowMT:BuildAppearance(scroll, nextOrder)
    Kit.sectionTitle(self, scroll, "Appearance", nextOrder(), 8)
    self.LanguagePicker = self:MakePicker(scroll, "Language",
        function()
            local names = {}
            for name in pairs(TranslationData.Languages) do names[#names + 1] = name end
            table.sort(names, function(a, b)
                if a == "English" or b == "English" then return a == "English" and b ~= "English" end
                return a < b
            end)
            local options = {}
            for i, name in ipairs(names) do options[i] = { Label = name, Value = TranslationData.Languages[name] } end
            return options
        end,
        function() return TranslationData.Current or "en" end,
        function(code) self:SetLanguage(code) end, 170, nextOrder())
    self.FontPicker = self:MakePicker(scroll, "Font",
        function()
            local options = {}
            for i, preset in ipairs(FontPresets) do
                options[i] = { Label = preset.Name, Value = preset.Name, Translate = preset.Name == "Default" }
            end
            return options
        end,
        function() return (self.FontPreset or FontPresets[1]).Name end,
        function(name) self:SetFontPreset(name) end, 170, nextOrder())
    local folder = self.BackgroundFolder
    pcall(function()
        if isfolder and makefolder then
            if not isfolder(self.Save.FolderName) then makefolder(self.Save.FolderName) end
            if not isfolder(folder) then makefolder(folder) end
        end
    end)
    self.BackgroundPicker = self:MakePicker(scroll, "Background",
        function()
            local options = { { Label = "None", Value = "", Translate = true } }
            for _, path in ipairs(Media.ListImages(folder)) do
                options[#options + 1] = { Label = path:match("([^/\\]+)$") or path, Value = path }
            end
            for _, path in ipairs(Media.ListVideos(folder)) do
                options[#options + 1] = { Label = (path:match("([^/\\]+)$") or path) .. " (video)", Value = path }
            end
            return options
        end,
        function() return self.BackgroundPath or "", "Custom" end,
        function(path) self:SetBackground(path) end, 170, nextOrder())
    local theme = self:Theme()
    local boxRow = Kit.card(self, scroll, { Name = "BackgroundRow", Height = 52, Order = nextOrder() })
    local box = h("TextBox", {
        Name = "BackgroundInput", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = theme.Text, PlaceholderText = "Asset ID, URL or file path",
        PlaceholderColor3 = theme.Mute, Text = "", ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
    }, boxRow)
    box.FocusLost:Connect(function(enterPressed)
        if not enterPressed then return end
        self:SetBackground(box.Text)
        box.Text = ""
    end)
    self.BackgroundInput = box
    self.BackgroundSlider = MiniSlider(self, scroll, "Background Opacity", 0.1, 1, 0.05,
        self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5),
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v, final)
            self:SetBackgroundOpacity(v, not final)
            local problem = final and not self.BackgroundHinted and self:BackgroundProblem()
            if problem then
                self.BackgroundHinted = true
                self.Library:Notify({ Title = "Background", Description = problem, Type = "info" }, { Time = 4 })
            end
        end, nextOrder())
    self.LanguagePicker.Refresh()
end
function WindowMT:BuildSaveManager(scroll)
    local saveSystem = self.Save
    local AUTO = "[Auto]"
    local BTN = { Load = 58, Update = 66, Copy = 54, Delete = 62 }
    local GAP, EDGE = 6, 14
    local TEXT_RIGHT = EDGE + BTN.Load + BTN.Update + BTN.Copy + BTN.Delete + GAP * 3 + 12
    local TEXT_W = 500 - 16 - TEXT_RIGHT
    local IMPORT_ERRORS = {
        empty = "Paste a config code first",
        unrecognised = "That is not a QH-Config code",
        invalid = "That config code is damaged",
    }
    local function notify(text, kind)
        self.Library:Notify({ Title = "Save Manager", Description = text, Type = kind or "success" }, { Time = 2 })
    end
    local function clip(text, count)
        local cut = utf8.offset(text, count + 1)
        return cut and text:sub(1, cut - 1) or text
    end
    Kit.text(self, "Snapshots of every setting. Name one, load it any time, or share it as a code.", "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 1, Parent = scroll,
    })
    local maker = Kit.card(self, scroll, { Name = "NewSave", Height = 108, Order = 2 })
    local fieldSize = UDim2.new(1, -(14 + 10 + 120 + 14), 0, 36)
    local _, nameBox = Kit.input(self, maker, {
        Name = "NamePill", BoxName = "NameInput", Placeholder = "Save name (optional)",
        Position = UDim2.fromOffset(14, 12), Size = fieldSize,
    })
    local _, codeBox = Kit.input(self, maker, {
        Name = "CodePill", BoxName = "CodeInput", Placeholder = "Paste a QH-Config code to import",
        Position = UDim2.fromOffset(14, 60), Size = fieldSize,
    })
    local createBtn = dialogButton(self, maker, "Create Save", {
        Name = "CreateSave", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(120, 36),
    })
    local importBtn = dialogButton(self, maker, "Import", {
        Name = "ImportButton", Kind = "quiet", Fill = "Well", TextRole = "Text", Anchor = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 60), Size = UDim2.fromOffset(120, 36),
    })
    local titleRow = Kit.sectionTitle(self, scroll, "Saved configurations", 3, 6)
    local _, countLabel = Kit.badge(self, titleRow, "0", {
        Name = "SaveCount", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0, 21), Size = UDim2.fromOffset(28, 18),
    })
    local listContainer = h("Frame", {
        Name = "SaveList", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 4, Children = { Helpers.listLayout(8, false, Enum.HorizontalAlignment.Center) },
    }, scroll)
    local rowFrames = {}
    local RefreshList
    local function buildRow(save, index, flashName)
        local th = self:Theme()
        local isAuto = save.Name == AUTO
        local loaded = not isAuto and saveSystem.ActiveProfile == save.Name
        local row = Kit.card(self, listContainer, { Name = "SaveRow", Height = 64, Order = index })
        table.insert(rowFrames, row)
        local badgeText = isAuto and "AUTO" or (loaded and "LOADED") or nil
        local badgeW = isAuto and 42 or 60
        local head = h("Frame", {
            Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 11), Size = UDim2.new(1, -(16 + TEXT_RIGHT), 0, 20),
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                }),
            },
        }, row)
        Helpers.label(save.Name, {
            Name = "SaveName", Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Font = Enum.Font.GothamBold,
            TextSize = 14, Color = th.Text, Truncate = true, LayoutOrder = 1, Parent = head,
            Children = { h("UISizeConstraint", { MaxSize = Vector2.new(TEXT_W - (badgeText and badgeW + 8 or 0), 18) }) },
        })
        if badgeText then
            local pill = h("Frame", {
                Name = "StateBadge", BackgroundColor3 = loaded and th.AccentSoft or th.Well, BorderSizePixel = 0,
                Size = UDim2.fromOffset(badgeW, 18), LayoutOrder = 2, Children = { corner(0, 1) },
            }, head)
            Kit.text(self, badgeText, "Tag", {
                Size = UDim2.fromScale(1, 1), TextSize = 12, Color = loaded and th.Text or th.SubText,
                Align = Enum.TextXAlignment.Center, Parent = pill,
            })
        end
        local summary = save.Date .. "  ·  " .. save.Count .. (save.Count == 1 and " setting" or " settings")
        Helpers.label(summary, {
            Name = "SaveMeta", Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -(16 + TEXT_RIGHT), 0, 16),
            Font = Enum.Font.Gotham, TextSize = 12, Color = th.Mute, Truncate = true, Parent = row,
        })
        local x = EDGE
        local function slot(width)
            local position = UDim2.new(1, -x, 0.5, 0)
            x = x + (width + GAP)
            return position
        end
        rowButton(self, row, "Delete", {
            Name = "DeleteButton", Ink = "Bad", Width = BTN.Delete, Anchor = Vector2.new(1, 0.5), Position = slot(BTN.Delete),
            Confirm = "Sure?", OnClick = function()
                saveSystem:DeleteSlot(save.Name)
                notify("Deleted save: " .. save.Name, "info")
                RefreshList()
            end,
        })
        rowButton(self, row, "Copy", {
            Name = "CopyButton", Width = BTN.Copy, Anchor = Vector2.new(1, 0.5), Position = slot(BTN.Copy),
            OnClick = function()
                local code = saveSystem:ExportSave(save.Name)
                if not code then
                    notify("Nothing to copy", "warning")
                elseif pcall(function() (setclipboard or toclipboard)(code) end) then
                    notify("Config code copied")
                else
                    codeBox.Text = code
                    notify("Clipboard unavailable. The code is in the import box.", "warning")
                end
            end,
        })
        rowButton(self, row, "Update", {
            Name = "UpdateButton", Width = BTN.Update, Anchor = Vector2.new(1, 0.5), Position = slot(BTN.Update),
            Confirm = "Sure?", OnClick = function()
                saveSystem:CreateSave(save.Name)
                notify("Updated save: " .. save.Name)
                RefreshList(save.Name)
            end,
        })
        local loadBtn = dialogButton(self, row, "Load", {
            Anchor = Vector2.new(1, 0.5), Position = slot(BTN.Load), Size = UDim2.fromOffset(BTN.Load, 30),
            Radius = Theme.Radius.Chip, TextSize = 13, Name = "LoadButton",
        })
        loadBtn.Activated:Connect(function()
            if saveSystem:LoadSlot(save.Name) then
                notify("Loaded save: " .. save.Name)
            else
                notify("Could not load " .. save.Name, "error")
            end
            RefreshList()
        end)
        if flashName == save.Name and not Motor.Lite then
            row.BackgroundColor3 = th.AccentSoft
            Motor.Tween(row, { BackgroundColor3 = th.Card }, 1, "Quad.Out")
        end
    end
    function RefreshList(flashName)
        for _, f in ipairs(rowFrames) do f:Destroy() end
        rowFrames = {}
        local th = self:Theme()
        local saves = saveSystem:GetSaves()
        countLabel.Text = tostring(#saves)
        if #saves == 0 then
            local box = h("Frame", { Name = "EmptyBox", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76) }, listContainer)
            local title = Helpers.label("No saves found", {
                Name = "EmptyState", Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamMedium,
                TextSize = 14, Color = th.SubText, Align = Enum.TextXAlignment.Center, Parent = box,
            })
            RegisterTranslatable(title, "No saves found")
            local hint = Helpers.label("Create one above, or paste a config code to import it.", {
                Name = "EmptyHint", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.Gotham,
                TextSize = 12, Color = th.Mute, Align = Enum.TextXAlignment.Center, Parent = box,
            })
            RegisterTranslatable(hint, "Create one above, or paste a config code to import it.")
            table.insert(rowFrames, box)
            return
        end
        local ordered = {}
        for _, save in ipairs(saves) do
            if save.Name == AUTO then table.insert(ordered, 1, save) else table.insert(ordered, save) end
        end
        for index, save in ipairs(ordered) do buildRow(save, index, flashName) end
    end
    local function create()
        local want = clip(Helpers.Trim(nameBox.Text), 32)
        if want:lower() == AUTO:lower() then
            notify("That name is reserved for auto save", "warning")
            return
        end
        local name = saveSystem:CreateSave(want ~= "" and saveSystem:NextName(want) or nil)
        nameBox.Text = ""
        notify("Created save: " .. name)
        RefreshList(name)
    end
    local function import()
        local name, why = saveSystem:ImportSave(codeBox.Text)
        if not name then
            notify(IMPORT_ERRORS[why] or "Import failed", "warning")
            return
        end
        codeBox.Text = ""
        notify("Imported save: " .. name)
        RefreshList(name)
    end
    createBtn.Activated:Connect(create)
    importBtn.Activated:Connect(import)
    nameBox.FocusLost:Connect(function(enter) if enter then create() end end)
    codeBox.FocusLost:Connect(function(enter) if enter then import() end end)
    self.RefreshSaveManager = RefreshList
    RefreshList()
end
return true

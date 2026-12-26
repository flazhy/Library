local Library = ...
local Ayaha, Helpers, Kit, Motor, Theme = Library.Ayaha, Library.Helpers, Library.Kit, Library.Motor, Library.Theme
local FlagFor = Library.Flags.FlagFor
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local h, corner = Helpers.h, Helpers.corner
local R = Theme.Radius
local WHITE = Color3.new(1, 1, 1)
local Home = {}
local function mask(str)
    if not str or str == "" then return "User***" end
    local len = #str
    if len <= 2 then return string.sub(str, 1, 1) .. "*" end
    if len <= 4 then return string.sub(str, 1, 1) .. string.rep("*", len - 2) .. string.sub(str, -1) end
    local parts = {}
    for i = 1, len do
        if i == 3 or (i >= 6 and i < len) then parts[#parts + 1] = "*" else parts[#parts + 1] = string.sub(str, i, i) end
    end
    return table.concat(parts)
end
local function escapeRich(text)
    return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function playtimeText(seconds)
    seconds = math.max(0, math.floor(seconds))
    local hours, minutes = math.floor(seconds / 3600), math.floor((seconds % 3600) / 60)
    if hours > 0 then return string.format("%dh %02dm", hours, minutes) end
    if minutes > 0 then return string.format("%dm", minutes) end
    return string.format("%ds", seconds % 60)
end
local function sessionText(seconds)
    seconds = math.max(0, math.floor(seconds))
    local hours = math.floor(seconds / 3600)
    if hours > 0 then
        return string.format("%dh %02dm", hours, math.floor((seconds % 3600) / 60))
    end
    return string.format("%dm %02ds", math.floor(seconds / 60), seconds % 60)
end
local PIN_HINT = "Hover or tap a control and press its pin, or right-click it, to pin it here."
local BULLETS = "••••••••"
local DEFAULT_LINKS = {
    { Name = "Discord", Text = "Join Server", Url = "https://discord.gg/sdRy7663aA", Icon = "discord" },
    { Name = "TikTok", Text = "@trustmenotcondom", Url = "https://www.tiktok.com/@trustmenotcondom?_t=ZS-8syewdU3Bxq&_r=1", Icon = "tiktok" },
}
local function linkIcon(link)
    local ref = link.Icon
    if ref == nil then
        local brand = Kit.brand(link.Name)
        if brand then return brand.Icon, true end
        return Kit.Icons.link, false
    end
    if type(ref) == "string" then
        local brand = Kit.brand(ref)
        if brand then return brand.Icon, true end
        if Kit.Icons[ref] then return Kit.Icons[ref], link.Tint == false end
    end
    if type(ref) == "number" or (type(ref) == "string" and ref:match("^%d+$")) then ref = "rbxassetid://" .. ref end
    if typeof(link.Tint) == "Color3" then return ref, false, link.Tint end
    return ref, link.Tint ~= true
end
function Home.Build(Window)
    local config = Window.Config
    local player = Players.LocalPlayer
    local tab = Window:AddTab("Home", "home")
    local page = tab.ScrollFrame
    local pageLayout = page:FindFirstChildOfClass("UIListLayout")
    if pageLayout then pageLayout:Destroy() end
    local theme = Window:Theme()
    page.AutomaticCanvasSize = Enum.AutomaticSize.None
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = theme.Line
    page.ScrollBarImageTransparency = 0.2
    page.ScrollingEnabled = false
    page.CanvasSize = UDim2.new()
    local LW, GAP, SW = 224, 12, 194
    local state = { active = false, fps = 0, ping = 0 }
    local unsubscribe
    local rawName = (player and player.DisplayName) or "Operator"
    local trueName = rawName
    if config.MaskIdentity then rawName = mask(rawName) end
    nameSource = rawName
    local nameHidden = config.HideName ~= false
    local savedShow = Window.Save:Get("_opt_ShowName", nil)
    if type(savedShow) == "boolean" then nameHidden = not savedShow end
    local setNameHidden
    local function make(name, o)
        o = o or {}
        o.Name = name
        o.Tone = o.Tone or { "CardLit", "Card", 90 }
        return Kit.card(Window, page, o)
    end
    local targets = {}
    local function place(frame, x, y, w, hgt)
        Motor.CancelAll(frame)
        targets[frame] = UDim2.fromOffset(x, y)
        frame.Position = targets[frame]
        frame.Size = UDim2.fromOffset(w, hgt)
    end
    local function header(parent, icon, text)
        Kit.icon(parent, icon, 16, Window:Theme().AccentLight, { Position = UDim2.fromOffset(16, 14), ZIndex = 3 })
        return Kit.text(Window, text, "Head", {
            Position = UDim2.fromOffset(40, 12), Size = UDim2.new(1, -56, 0, 20), TextSize = 15, Truncate = true,
            ZIndex = 3, Parent = parent,
        })
    end
    local avatars, thumbs = {}, {}
    local nameSource
    local function initialsOf(name)
        local text = tostring(name or "")
        if text:find("*", 1, true) then return "" end
        local first, last = text:match("(%a)%w*%s+(%a)"), nil
        if not first then
            first = text:match("^(%a)") or ""
            last = ""
        end
        return string.upper(first .. (last or ""))
    end
    local function paintAvatar(entry)
        local img = entry.img
        local url = thumbs[entry.kind]
        if url then
            img.Image, img.ImageColor3 = url, WHITE
            img.ScaleType = entry.kind == "head" and Enum.ScaleType.Crop or Enum.ScaleType.Fit
            if entry.initials then entry.initials.Visible = false end
        else
            img.Image, img.ImageColor3, img.ScaleType = Kit.Icons.user, Window:Theme().AccentLight, Enum.ScaleType.Fit
            if entry.initials then
                entry.initials.Text = initialsOf(nameSource)
                entry.initials.Visible = true
            end
        end
    end
    local function newAvatar(parent, name, kind, o)
        local img = h("ImageLabel", {
            Name = name, BackgroundColor3 = kind == "head" and theme.Well or WHITE,
            BackgroundTransparency = kind == "head" and 0 or 1, BorderSizePixel = 0, AnchorPoint = o.Anchor,
            Position = o.Position, Size = o.Size, ZIndex = o.ZIndex or 3,
            Children = kind == "head" and { corner(0, 1) } or nil,
        }, parent)
        local entry = { img = img, kind = kind }
        if kind == "head" then
            entry.initials = Kit.plain(Window, "", "Title", {
                Name = "Initials", Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 1, 0),
                Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center,
                TextSize = 20, ZIndex = (o.ZIndex or 3) + 1, Parent = img, Visible = false,
            })
        end
        avatars[#avatars + 1] = entry
        paintAvatar(entry)
        return img
    end
    if not config.MaskIdentity and player and player.UserId then
        task.spawn(function()
            local function fetch(kind, thumbType, size)
                local ok, url = pcall(function() return Players:GetUserThumbnailAsync(player.UserId, thumbType, size) end)
                if ok and type(url) == "string" and url ~= "" then thumbs[kind] = url return true end
                return false
            end
            for attempt = 1, 4 do
                if fetch("head", Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) then break end
                task.wait(attempt * 0.6)
            end
            for _, entry in ipairs(avatars) do
                if entry.img.Parent then paintAvatar(entry) end
            end
        end)
    end
    local info = make("PlayerInfo")
    header(info, Kit.Icons.user, "Player Info").Size = UDim2.new(1, -92, 0, 20)
    local playerAvatar = newAvatar(info, "Avatar", "head", { Position = UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(58, 58) })
    Window.PlayerAvatarImage = playerAvatar
    playerAvatar.Visible = not Window.Lite
    local RAIL = 88
    local nameLabel = Kit.plain(Window, rawName, "Title", {
        Name = "PlayerName", Position = UDim2.fromOffset(RAIL, 54), Size = UDim2.new(1, -(RAIL + 16), 0, 20),
        Truncate = true, ZIndex = 3, Parent = info,
    })
    Window.UpdateLiteProfile = function(performance)
        if playerAvatar and playerAvatar.Parent then playerAvatar.Visible = not performance end
        if nameLabel and nameLabel.Parent then
            nameLabel.Position = performance and UDim2.fromOffset(16, 54) or UDim2.fromOffset(RAIL, 54)
            nameLabel.Size = performance and UDim2.new(1, -32, 0, 20) or UDim2.new(1, -(RAIL + 16), 0, 20)
        end
    end
    Window.UpdateLiteProfile(Window.Lite == true)
    local ACTION_Y = 78
    local eye = h("TextButton", {
        Name = "NameToggle", BackgroundColor3 = theme.Tile, BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, ACTION_Y), Size = UDim2.fromOffset(24, 24), ZIndex = 4,
        Children = { corner(R.Chip) },
    }, info)
    local eyeIcon = Kit.icon(eye, Kit.Icons.eyeOff, 14, theme.Mute, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
    })
    eye.Activated:Connect(function()
        Window:BumpAction()
        setNameHidden(not nameHidden)
    end)
    local copyName = h("TextButton", {
        Name = "CopyName", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, ACTION_Y), Size = UDim2.fromOffset(24, 24), ZIndex = 4,
        Children = { corner(R.Chip) },
    }, info)
    local copyNameIcon = Kit.icon(copyName, Kit.Icons.copy, 14, theme.Mute, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
    })
    local copyToken = 0
    copyName.Activated:Connect(function()
        Window:BumpAction()
        local text = tostring((player and player.Name) or trueName or "")
        if text == "" then return end
        local ok = pcall(function() (setclipboard or toclipboard)(text) end)
        copyNameIcon.Image = ok and Kit.Icons.checkCircle or Kit.Icons.close
        copyNameIcon.ImageColor3 = ok and Window:Theme().Good or Window:Theme().Bad
        copyToken = copyToken + 1
        local token = copyToken
        task.delay(1.2, function()
            if token == copyToken and copyNameIcon.Parent then
                copyNameIcon.Image = Kit.Icons.copy
                copyNameIcon.ImageColor3 = Window:Theme().Mute
            end
        end)
        Window.Library:Notify({
            Title = "Username",
            Description = ok and "Copied to clipboard!" or "Could not copy the username.",
        }, { Time = 2 })
    end)
    local ACTION_H = 24
    local cursorY = ACTION_Y + ACTION_H + 4
    local declaredTier = type(config.Tier) == "string" and config.Tier ~= "" and config.Tier or nil
    local tierIcon, tierLabel
    if declaredTier then
        tierIcon = Kit.icon(info, Kit.Icons.crown, 14, theme.Warn, { Position = UDim2.fromOffset(RAIL, cursorY + 2), ZIndex = 3 })
        tierLabel = Kit.plain(Window, declaredTier, "Tag", {
            Position = UDim2.fromOffset(RAIL + 19, cursorY), Size = UDim2.new(1, -(RAIL + 35), 0, 18), ZIndex = 3, Parent = info,
        })
        cursorY = cursorY + 22
    end
    h("Frame", {
        Name = "Rule", BackgroundColor3 = theme.Line, BorderSizePixel = 0, BackgroundTransparency = 0.35,
        Position = UDim2.fromOffset(16, cursorY + 6), Size = UDim2.new(1, -32, 0, 1), ZIndex = 2, Parent = info,
    })
    local statTop = cursorY + 20
    local function statRow(index, icon, label)
        local y = statTop + (index - 1) * 36
        Kit.icon(info, icon, 14, theme.AccentLight, { Position = UDim2.fromOffset(16, y + 3), ZIndex = 3 })
        Kit.text(Window, label, "Sub", {
            Position = UDim2.fromOffset(40, y), Size = UDim2.new(1, -112, 0, 20), Truncate = true, ZIndex = 3, Parent = info,
        })
        return Kit.plain(Window, "", "Small", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, y), Size = UDim2.fromOffset(88, 20),
            Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = info,
        })
    end
    local playtimeVal = statRow(1, Kit.Icons.clock, "Playtime")
    local sessionVal = statRow(2, Kit.Icons.activity, "Session")
    local function refreshIdentity()
        local th = Window:Theme()
        if tierLabel then
            tierLabel.TextColor3, tierIcon.ImageColor3 = th.Warn, th.Warn
        end
        playtimeVal.TextColor3, sessionVal.TextColor3 = th.Text, th.Text
    end
    local credits = make("Credits")
    header(credits, Kit.Icons.users, "Credits")
    local developer = (type(config.Credits) == "table" and type(config.Credits.Note) == "string")
        and config.Credits.Note or "Developed by Quantum Development"
    local links = config.Links
    if links == nil then
        links = DEFAULT_LINKS
    elseif type(links) ~= "table" or #links == 0 then
        links = {}
        for i, c in ipairs(config.Credits or {}) do
            if i > 2 then break end
            links[#links + 1] = { Name = c.Name, Text = c.Role, Url = c.Url, Icon = i == 1 and "chat" or "music" }
        end
        if #links == 0 then links[1] = { Name = Window.Title, Text = Window.Subtitle, Icon = "crown" } end
    end
    local themedLabels = {}
    local MAX_LINKS = 3
    for i = 1, math.min(#links, MAX_LINKS) do
        local link = links[i]
        local tile = Kit.card(Window, credits, {
            Button = true, Name = "LinkTile", Role = "Tile", Radius = R.Tile,
            Position = UDim2.fromOffset(12, 46 + (i - 1) * 62), Size = UDim2.fromOffset(LW - 24, 54),
        })
        local icon, natural, tint = linkIcon(link)
        Kit.iconTile(Window, tile, icon, 36, {
            Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Radius = R.Chip, Natural = natural, Color = tint,
            Fill = not natural and theme.Well or nil,
        })
        Kit.plain(Window, link.Name or "Link", "Head", {
            Position = UDim2.fromOffset(56, 9), Size = UDim2.new(1, -66, 0, 18), Truncate = true, ZIndex = 3, Parent = tile,
        })
        local subLine = Kit.text(Window, link.Text or "", "Cap", {
            Position = UDim2.fromOffset(56, 29), Size = UDim2.new(1, -84, 0, 16), Truncate = true, ZIndex = 3, Parent = tile,
        })
        subLine.TextColor3 = Window:Theme().SubText
        themedLabels[#themedLabels + 1] = { Label = subLine, Color = "SubText" }
        local copyGlyph = Kit.icon(tile, Kit.Icons.copy, 14, Window:Theme().Mute, {
            Name = "CopyGlyph", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
            ZIndex = 4,
        })
        themedLabels[#themedLabels + 1] = { Glyph = copyGlyph, Color = "Mute" }
        local url = link.Url or link.Link
        local confirmToken = 0
        tile.Activated:Connect(function()
            Window:BumpAction()
            if not (url and url ~= "") then return end
            local ok = pcall(function() (setclipboard or toclipboard)(url) end)
            copyGlyph.Image = ok and Kit.Icons.checkCircle or Kit.Icons.close
            copyGlyph.ImageColor3 = ok and Window:Theme().Good or Window:Theme().Bad
            confirmToken = confirmToken + 1
            local token = confirmToken
            task.delay(1.2, function()
                if token == confirmToken and copyGlyph.Parent then
                    copyGlyph.Image = Kit.Icons.copy
                    copyGlyph.ImageColor3 = Window:Theme().Mute
                end
            end)
            Window.Library:Notify({
                Title = link.Name or "Link",
                Description = ok and "Link copied to clipboard!" or "Could not copy the link.",
            }, { Time = 2 })
        end)
    end
    local footer = Kit.text(Window, tostring(developer), "Cap", {
        Position = UDim2.fromOffset(12, 184), Size = UDim2.new(1, -24, 0, 16),
        Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = credits,
        TextSize = 11,
    })
    footer.TextColor3 = Window:Theme().Mute
    themedLabels[#themedLabels + 1] = { Label = footer, Color = "Mute" }
    table.insert(Window.ThemeHooks, function()
        local next_ = Window:Theme()
        for _, entry in ipairs(themedLabels) do
            local color = next_[entry.Color]
            if entry.Label then entry.Label.TextColor3 = color end
            if entry.Glyph and entry.Glyph.Image == Kit.Icons.copy then entry.Glyph.ImageColor3 = color end
        end
    end)
    local hero = make("Hero", { Tone = { "HeroLit", "Card", 0 }, Clip = true })
    local heroCfgBanner = type(config.Hero) == "table" and config.Hero or {}
    local bannerSetting = heroCfgBanner.Banner
    if bannerSetting == nil then bannerSetting = config.HeroBanner end
    if bannerSetting == nil then bannerSetting = true end
    local bannerStrip
    do
        local okGroup, group = pcall(function()
            return h("CanvasGroup", {
                Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0,
                Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
            }, hero)
        end)
        if okGroup and group then
            bannerStrip = group
        else
            bannerStrip = h("Frame", {
                Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
                Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
            }, hero)
        end
        h("UICorner", { CornerRadius = UDim.new(0, R.Card) }, bannerStrip)
    end
    local bannerImage = h("ImageLabel", {
        Name = "Art", BackgroundTransparency = 1, Image = "", ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), ZIndex = 1,
    }, bannerStrip)
    pcall(function() bannerImage.ResampleMode = Enum.ResampleMode.Render end)
    local function fitArt()
    end
    local bannerScrim = h("Frame", {
        Name = "Scrim", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 0.28, Size = UDim2.fromScale(1, 1), ZIndex = 2,
    }, bannerStrip)
    h("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.34, 0),
            NumberSequenceKeypoint.new(0.5, 0.55),
            NumberSequenceKeypoint.new(0.66, 0.92),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, bannerScrim)
    local bannerBottom = h("Frame", {
        Name = "Fade", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 40), ZIndex = 2,
    }, bannerStrip)
    h("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.45),
        }),
    }, bannerBottom)
    local bannerTop = h("Frame", {
        Name = "FadeTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), ZIndex = 2,
    }, bannerStrip)
    h("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.45),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, bannerTop)
    local function bannerIdFor(value)
        if type(value) == "number" then return "rbxassetid://" .. tostring(value) end
        if type(value) ~= "string" or value == "" then return nil end
        if value:find("^rbxassetid://") or value:find("^rbxasset://") or value:find("^http") then return value end
        if value:find("^%d+$") then return "rbxassetid://" .. value end
        return nil
    end
    local function showBanner(id)
        if not id or not bannerStrip.Parent then return end
        bannerImage.Image = id
        bannerImage.ImageTransparency = bannerSetting == "solid" and 0 or 0.45
        bannerStrip.Visible = true
        fitArt()
        if Motor and Motor.Tween then
            Motor.Tween(bannerImage, { ImageTransparency = bannerSetting == "solid" and 0 or 0.45 }, 0.3, "Quad.Out")
        end
    end
    local function hideBanner()
        bannerImage.ImageTransparency = 1
        bannerStrip.Visible = false
    end
    local function httpGetJson(url)
        local attempts = {
            function() return game:HttpGet(url) end,
            function()
                local response = HttpService:RequestAsync({
                    Url = url, Method = "GET", Headers = { ["Accept"] = "application/json" },
                })
                if type(response) == "table" and response.Success then return response.Body end
                return nil
            end,
            function()
                local env
                pcall(function() env = getgenv and getgenv() or nil end)
                local fn = (env and (env.request or env.http_request)) or request or http_request or (syn and syn.request)
                if type(fn) ~= "function" then return nil end
                local r = fn({ Url = url, Method = "GET" })
                if type(r) == "table" then return r.Body or r.body end
                return nil
            end,
        }
        for _, attempt in ipairs(attempts) do
            local ok, body = pcall(attempt)
            if ok and type(body) == "string" and body ~= "" then return body end
        end
        return nil
    end
    local function gameIconThumb()
        local universe = tonumber(game.GameId) or 0
        if universe <= 0 then return nil end
        return string.format("rbxthumb://type=GameIcon&id=%d&w=512&h=512", universe)
    end
    local function thumbnailsApiIcon()
        local universe = tonumber(game.GameId) or 0
        if universe <= 0 then return nil end
        local url = string.format(
            "https://thumbnails.roblox.com/v1/games/icons?universeIds=%d&size=512x512&format=Png&isCircular=false",
            universe)
        local body = httpGetJson(url)
        if not body then return nil end
        local ok, decoded = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok or type(decoded) ~= "table" or type(decoded.data) ~= "table" then return nil end
        local first = decoded.data[1]
        if type(first) == "table" and type(first.imageUrl) == "string" and first.imageUrl ~= "" then
            return first.imageUrl
        end
        return nil
    end
    local function placeIconId()
        local ok, info = pcall(function()
            return MarketplaceService:GetProductInfo(game.PlaceId)
        end)
        if ok and type(info) == "table" then
            local id = tonumber(info.IconImageAssetId)
            if id and id > 0 then return "rbxassetid://" .. tostring(id) end
        end
        return nil
    end
    local heroBannerWanted = bannerSetting ~= false and bannerSetting ~= "off"
    if heroBannerWanted then
        task.spawn(function()
            local id = bannerIdFor(heroCfgBanner.Image)
            if id then
                showBanner(id)
                return
            end
            id = gameIconThumb() or thumbnailsApiIcon() or placeIconId()
            if id then showBanner(id) else hideBanner() end
        end)
    end

    local heroCfg = type(config.Hero) == "table" and config.Hero or {}
    local heroNamed = heroCfg[2] == nil
    local heroLines = { heroCfg[1] or "Welcome back,", heroCfg[2] or "", heroCfg[3] }
    local heroSub = heroCfg.Subtitle or (Window.Title .. " - " .. Window.Subtitle)
    local heroTitle = heroCfg.Title
    if heroTitle == nil then heroTitle = config.HeroTitle end
    if heroTitle == nil then heroTitle = "NEXT GENERATION" end
    local heroHead, heroFace
    if type(heroTitle) == "string" and heroTitle ~= "" then
        heroHead = Kit.plain(Window, "", "Hero", {
            Name = "HeroTitle", Position = UDim2.fromOffset(22, 8), Size = UDim2.new(1, -230, 0, 32), TextScaled = true, Rich = true,
            ZIndex = 3, Parent = hero, Children = { h("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }) },
        })
        heroFace = config.HeroFont ~= false and Ayaha.Fits(heroTitle) and Ayaha.Face(Window.RootFolder or (Window.Library and Window.Library.RootFolder) or (Window.Save and Window.Save.FolderName)) or nil
        if heroFace then
            heroHead.FontFace = heroFace
            Helpers.KeepFont[heroHead] = true
            heroHead.Position = UDim2.fromOffset(22, 0)
            heroHead.Size = UDim2.new(1, -230, 0, 48)
            heroHead:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 46
        end
    end
    local heroHeadH, nudge = heroFace and 48 or 32, heroFace and 4 or 0
    local function heroLine(y, text, rich)
        return (rich and Kit.plain or Kit.text)(Window, text, "Title", {
            Position = UDim2.fromOffset(22, y), Size = UDim2.new(1, -230, 0, 19), TextScaled = true, Rich = rich,
            ZIndex = 3, Parent = hero, Children = { h("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12 }) },
        })
    end
    local heroLine1 = heroLine(heroHead and 44 + nudge or 20, heroLines[1], false)
    local heroLine2 = heroLine(heroHead and 62 + nudge or 40, "", true)
    local heroSubLabel = Kit.plain(Window, heroSub, "Sub", {
        Position = UDim2.fromOffset(22, heroHead and 86 + nudge or 70), Size = UDim2.new(1, -230, 0, 18), Truncate = true, ZIndex = 3, Parent = hero,
    })
    local function paintHero()
        local th = Window:Theme()
        if heroHead then
            local first, rest = heroTitle:match("^%s*(%S+)%s*(.-)%s*$")
            first = first or heroTitle
            heroHead.Text = string.format('<font color="%s">%s</font>%s', Helpers.ToHex(th.AccentLight), escapeRich(first),
                (rest and rest ~= "") and (" " .. escapeRich(rest)) or "")
            heroHead.TextColor3 = th.Text
        end
        heroLine1.TextColor3 = th.SubText
        local hiddenText = config.MaskIdentity and rawName or BULLETS
        local shown = heroNamed and ((nameHidden and hiddenText or rawName) .. ".") or heroLines[2]
        local second = string.format('<font color="%s">%s</font>', Helpers.ToHex(th.AccentLight), escapeRich(shown))
        if heroLines[3] and heroLines[3] ~= "" then second = second .. " " .. escapeRich(heroLines[3]) end
        heroLine2.Text = second
        heroLine2.TextColor3 = th.Text
        heroSubLabel.TextColor3 = th.SubText
    end
    for _, label in ipairs({ heroHead, heroLine1, heroLine2, heroSubLabel }) do
        if label then
            label.TextStrokeTransparency = 0.45
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
        end
    end
    local function paintName()
        local th = Window:Theme()
        nameLabel.Text = nameHidden and (config.MaskIdentity and rawName or BULLETS) or rawName
        eyeIcon.Image = nameHidden and Kit.Icons.eyeOff or Kit.Icons.eye
        eyeIcon.ImageColor3 = nameHidden and th.Mute or th.AccentLight
        eye.BackgroundColor3 = nameHidden and th.Tile or th.AccentSoft
        eye.BackgroundTransparency = nameHidden and 1 or 0
        eye.Name = nameHidden and "ShowName" or "HideName"
        paintHero()
    end
    setNameHidden = function(hidden, silent)
        nameHidden = hidden == true
        paintName()
        if not silent then Window.Save:Save("_opt_ShowName", not nameHidden) end
    end
    local stage = h("Frame", {
        Name = "Stage", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 196, 1, 0), ZIndex = 2,
    }, hero)
    local bust = newAvatar(stage, "HeroAvatar", "bust", {
        Anchor = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(116, 116), ZIndex = 3,
    })
    task.spawn(function()
        local function loadBust()
            local folder = Window.RootFolder or (Window.Library and Window.Library.RootFolder) or "Quantum Onyx Next"
            local directory = folder .. "/Assets"
            local path = directory .. "/Quantum Onyx Avatar.png"
            local env = getgenv and getgenv()
            local resolver = getcustomasset or (env and env.getcustomasset) or getsynasset or (env and env.getsynasset)
            if type(resolver) ~= "function" or type(writefile) ~= "function" then return nil end
            local function FetchText(URL)
                local Fetched, Body = pcall(function() return game:HttpGet(URL) end)
                if Fetched and type(Body) == "string" and Body ~= "" then return Body end
                local RequestFn = (syn and syn.request) or http_request or (http and http.request) or request or httprequest
                    or (env and env.request) or (env and env.http_request) or (env and env.httprequest)
                if type(RequestFn) ~= "function" then return nil end
                local RequestOk, Response = pcall(RequestFn, { Url = URL, Method = "GET" })
                if RequestOk and type(Response) == "table" and (not Response.StatusCode or Response.StatusCode == 200) then
                    return Response.Body
                end
                return nil
            end
            local CommitUrl = "https://api.github.com/repos/flazhy/QuantumOnyx/commits?path=Util%2FLibraryModule%2FQuantum%20Onyx%20Avatar.png&per_page=1"
            local CommitBody = FetchText(CommitUrl)
            local LatestCommit
            if CommitBody then
                local DecodedOk, Commits = pcall(function() return HttpService:JSONDecode(CommitBody) end)
                if DecodedOk and type(Commits) == "table" and type(Commits[1]) == "table" then
                    LatestCommit = Commits[1].sha
                end
            end
            local AssetPath = LatestCommit and directory .. "/Quantum Onyx Avatar-" .. LatestCommit .. ".png" or path
            local HasAvatar = type(isfile) == "function" and isfile(AssetPath)
            if not HasAvatar then
                local Url = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/Util/LibraryModule/Quantum%20Onyx%20Avatar.png?t=" .. tostring(os.time())
                local Body = FetchText(Url)
                if type(Body) == "string" and Body:sub(1, 8) == "\137PNG\r\n\26\n" then
                    if type(isfolder) == "function" and type(makefolder) == "function" then
                        if not isfolder(folder) then makefolder(folder) end
                        if not isfolder(directory) then makefolder(directory) end
                    end
                    writefile(AssetPath, Body)
                    if LatestCommit then writefile(path, Body) end
                elseif type(isfile) ~= "function" or not isfile(path) then
                    return nil
                else
                    AssetPath = path
                end
            end
            return resolver(AssetPath)
        end
        local asset
        for attempt = 1, 3 do
            local ok, result = pcall(loadBust)
            if ok and type(result) == "string" and result ~= "" then asset = result break end
            if attempt < 3 then task.wait(attempt * 0.8) end
        end
        if type(asset) == "string" and bust.Parent then
            thumbs.bust = asset
            paintAvatar({ img = bust, kind = "bust" })
        end
    end)
    local follow = { x = 0, y = 0, tx = 0, ty = 0 }
    local followConn
    local function applyFollow()
        bust.Position = UDim2.new(0.5, follow.x * 11, 1, 6 + follow.y * 5)
        bust.Rotation = follow.x * 6
    end
    local function stopFollow()
        if followConn then
            followConn:Disconnect()
            followConn = nil
        end
    end
    local function stepFollow(dt)
        local a = 1 - math.exp(-math.min(dt, 0.1) * 12)
        follow.x = follow.x + ((follow.tx - follow.x) * a)
        follow.y = follow.y + ((follow.ty - follow.y) * a)
        if math.abs(follow.tx - follow.x) < 0.002 and math.abs(follow.ty - follow.y) < 0.002 then
            follow.x, follow.y = follow.tx, follow.ty
            stopFollow()
        end
        applyFollow()
    end
    local function aim(tx, ty)
        follow.tx, follow.ty = tx, ty
        if not followConn then followConn = RunService.RenderStepped:Connect(stepFollow) end
    end
    local function resetFollow()
        stopFollow()
        follow.x, follow.y, follow.tx, follow.ty = 0, 0, 0, 0
        applyFollow()
    end
    local overview = make("SystemOverview")
    header(overview, Kit.Icons.dashboard, "System Overview")
    Kit.text(Window, "Server Players", "Small", {
        Name = "ServerPlayersTitle", Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -110, 0, 24),
        Truncate = true, ZIndex = 3, Parent = overview,
    })
    local serverPlayers = Kit.plain(Window, "– / –", "Head", {
        Name = "ServerPlayersCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 44),
        Size = UDim2.fromOffset(78, 24), Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = overview,
    })
    local function refreshServerPlayers()
        local th = Window:Theme()
        local ok, count = pcall(function() return #Players:GetPlayers() end)
        if not ok then
            serverPlayers.Text, serverPlayers.TextColor3 = "– / –", th.Text
            return
        end
        local maximum = Players.MaxPlayers
        serverPlayers.Text = tostring(count) .. " / " .. (type(maximum) == "number" and tostring(maximum) or "–")
        local full = type(maximum) == "number" and maximum > 0 and count >= maximum
        serverPlayers.TextColor3 = full and Window:Theme().Warn or Window:Theme().Text
    end
    refreshServerPlayers()
    Window:Bind(Players.PlayerAdded, function() refreshServerPlayers() end)
    Window:Bind(Players.PlayerRemoving, function() refreshServerPlayers() end)
    local tiles = {}
    local function statTile(index, caption, icon)
        local tileFrame = Kit.card(Window, overview, {
            Name = "StatTile", Radius = R.Tile, Role = "Tile",
            Position = UDim2.fromOffset(16, 88), Size = UDim2.fromOffset(90, 90),
        })
        local captionHead = h("Frame", {
            Name = "CaptionHead", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(1, -8, 0, 16), ZIndex = 3, Parent = tileFrame,
        })
        h("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 5),
        }, captionHead)
        local iconLabel = Kit.icon(captionHead, icon, 12, Window:Theme().SubText, { LayoutOrder = 1, ZIndex = 3 })
        local captionLabel = Kit.plain(Window, string.upper(caption), "Cap", {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 16), Truncate = false,
            TextSize = 10, LayoutOrder = 2, ZIndex = 3, Parent = captionHead,
            Children = { h("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 10 }) },
        })
        local body = h("Frame", {
            Name = "Body", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.new(1, 0, 0, 36), ZIndex = 4, Parent = tileFrame,
        })
        local value = Kit.plain(Window, "-", "Display", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5),
            Size = UDim2.new(1, -12, 0, 26),
            TextSize = 20, Align = Enum.TextXAlignment.Center, ZIndex = 4, Parent = body,
            Children = { h("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 20 }) },
        })
        local sub = Kit.plain(Window, "", "Cap", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.new(1, -12, 0, 16),
            TextSize = 11, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = tileFrame,
        })
        tiles[index] = { Frame = tileFrame, Value = value, Sub = sub, Caption = captionLabel, Icon = iconLabel }
        return tiles[index]
    end
    local fpsTile = statTile(1, "FPS", Kit.Icons.gauge)
    local pingTile = statTile(2, "Ping", Kit.Icons.wifi)
    local regionTile = statTile(3, "Country", Kit.Icons.globe)
    local execTile = statTile(4, "Executor", Kit.Icons.cpu)
    local execName, execVersion = "Roblox", ""
    pcall(function()
        if identifyexecutor then
            local n, v = identifyexecutor()
            execName, execVersion = tostring(n or execName), tostring(v or "")
        end
    end)
    local initialCode
    pcall(function()
        local locale = game:GetService("LocalizationService").RobloxLocaleId or ""
        local tail = tostring(locale):match("[-_](%a%a%a?%a?)$")
        if tail and #tail >= 2 then initialCode = string.upper(tail:sub(1, 2)) end
    end)
    if initialCode then
        local seed = FlagFor(initialCode)
        regionTile.Value.Text = seed or initialCode
        Window.TSet(regionTile.Sub, initialCode)
    else
        regionTile.Value.Text = "-"
        Window.TSet(regionTile.Sub, "locating")
    end
    task.spawn(function()
        local ok, code = pcall(function()
            return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(player)
        end)
        code = ok and tostring(code or "") or ""
        if code == "" and initialCode then code = initialCode end
        if code ~= "" and regionTile.Value.Parent then
            local upper = string.upper(code)
            regionTile.Value.Text = FlagFor(upper) or upper:sub(1, 6)
            Window.TSet(regionTile.Sub, upper)
        elseif regionTile.Value.Parent then
            Window.TSet(regionTile.Sub, "unavailable")
        end
    end)
    execTile.Value.Text = execName
    if execVersion ~= "" then
        Window.TSet(execTile.Sub, execVersion)
    else
        Window.TSet(execTile.Sub, "executor")
    end
    local function quality(value, goodLimit, okLimit, lowerIsBetter)
        local th = Window:Theme()
        local good, ok
        if lowerIsBetter then good, ok = value <= goodLimit, value <= okLimit else good, ok = value >= goodLimit, value >= okLimit end
        if good then return th.Good, "EXCELLENT" end
        if ok then return th.Warn, "GREAT" end
        return th.Bad, "POOR"
    end
    local function paintStats()
        local th = Window:Theme()
        if state.fps > 0 then
            local Color, Word = quality(state.fps, 60, 40, false)
            local Text = tostring(math.floor(state.fps + 0.5))
            if fpsTile.Sub.Text ~= Word then Window.TSet(fpsTile.Sub, Word) end
            if fpsTile.Sub.TextColor3 ~= th.Mute then fpsTile.Sub.TextColor3 = th.Mute end
            if fpsTile.Value.Text ~= Text then fpsTile.Value.Text = Text end
            if fpsTile.Value.TextColor3 ~= Color then fpsTile.Value.TextColor3 = Color end
        else
            if fpsTile.Sub.Text ~= "" then fpsTile.Sub.Text = "" end
            if fpsTile.Sub.TextColor3 ~= th.Mute then fpsTile.Sub.TextColor3 = th.Mute end
            if fpsTile.Value.Text ~= "-" then fpsTile.Value.Text = "-" end
            if fpsTile.Value.TextColor3 ~= th.Mute then fpsTile.Value.TextColor3 = th.Mute end
        end
        if state.ping > 0 then
            local Color, Word = quality(state.ping, 60, 120, true)
            local Text = math.floor(state.ping + 0.5) .. " ms"
            if pingTile.Sub.Text ~= Word then Window.TSet(pingTile.Sub, Word) end
            if pingTile.Sub.TextColor3 ~= th.Mute then pingTile.Sub.TextColor3 = th.Mute end
            if pingTile.Value.Text ~= Text then pingTile.Value.Text = Text end
            if pingTile.Value.TextColor3 ~= Color then pingTile.Value.TextColor3 = Color end
        else
            if pingTile.Sub.Text ~= "" then pingTile.Sub.Text = "" end
            if pingTile.Sub.TextColor3 ~= th.Mute then pingTile.Sub.TextColor3 = th.Mute end
            if pingTile.Value.Text ~= "-" then pingTile.Value.Text = "-" end
            if pingTile.Value.TextColor3 ~= th.Mute then pingTile.Value.TextColor3 = th.Mute end
        end
        if regionTile.Value.TextColor3 ~= WHITE then regionTile.Value.TextColor3 = WHITE end
        if execTile.Value.TextColor3 ~= th.AccentLight then execTile.Value.TextColor3 = th.AccentLight end
        if regionTile.Sub.TextColor3 ~= th.Mute then regionTile.Sub.TextColor3 = th.Mute end
        if execTile.Sub.TextColor3 ~= th.Mute then execTile.Sub.TextColor3 = th.Mute end
        if fpsTile.Caption.TextColor3 ~= th.Mute then fpsTile.Caption.TextColor3 = th.Mute end
        if pingTile.Caption.TextColor3 ~= th.Mute then pingTile.Caption.TextColor3 = th.Mute end
        if regionTile.Caption.TextColor3 ~= th.Mute then regionTile.Caption.TextColor3 = th.Mute end
        if execTile.Caption.TextColor3 ~= th.Mute then execTile.Caption.TextColor3 = th.Mute end
        if fpsTile.Icon.ImageColor3 ~= th.SubText then fpsTile.Icon.ImageColor3 = th.SubText end
        if pingTile.Icon.ImageColor3 ~= th.SubText then pingTile.Icon.ImageColor3 = th.SubText end
        if regionTile.Icon.ImageColor3 ~= th.SubText then regionTile.Icon.ImageColor3 = th.SubText end
        if execTile.Icon.ImageColor3 ~= th.SubText then execTile.Icon.ImageColor3 = th.SubText end
    end
    local pinned = make("Pinned")
    header(pinned, Kit.Icons.pin, "Pinned")
    local pinCount = Kit.badge(Window, pinned, "0", {
        Name = "PinCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(24, 18),
        ZIndex = 3,
    })
    local pinCountLabel = pinCount:FindFirstChildOfClass("TextLabel")
    local pinList = h("ScrollingFrame", {
        Name = "PinList", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 38),
        Size = UDim2.new(1, -16, 1, -44), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = theme.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 3,
        Children = { Helpers.listLayout(4, false, Enum.HorizontalAlignment.Center) },
    }, pinned)
    local quick = make("QuickOptions")
    local quickRows = {}
    local function quickRow(index, label, getState, setState)
        local row = Kit.toggleRow(Window, quick, {
            Name = "QuickRow", Title = label, State = getState(), Height = 31, Role = "Tile", Radius = R.Chip, Style = "Small",
            Inset = 10, TextRight = 62, Position = UDim2.fromOffset(8, 5 + (index - 1) * 35), Size = UDim2.new(1, -16, 0, 31),
        })
        row.Frame.Activated:Connect(function()
            local nextState = not getState()
            setState(nextState)
            row.Switch.Set(nextState)
        end)
        quickRows[#quickRows + 1] = { sw = row.Switch, get = getState }
    end
    quickRow(1, "Auto Save", function()
        if Window.GetAutoSave then return Window.GetAutoSave() == true end
        return true
    end, function(v) if Window.SetAutoSave then Window.SetAutoSave(v) end end)
    quickRow(2, "Performance", function() return Window.Lite == true end, function(v) Window:SetLite(v) end)
    local active = make("ActiveFunctions")
    local headRow = h("Frame", {
        Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -226, 0, 24), ZIndex = 3,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
            }),
        },
    }, active)
    Kit.icon(headRow, Kit.Icons.activity, 16, theme.AccentLight, { LayoutOrder = 1, ZIndex = 3 })
    Kit.text(Window, "Active Functions", "Head", {
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 3, Parent = headRow,
    })
    local _, countLabel = Kit.badge(Window, headRow, "0", { Name = "CountChip", Order = 3, ZIndex = 3 })
    local clearBtn = h("TextButton", {
        Name = "ClearAll", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { corner(R.Chip) },
    }, active)
    local clearIcon = Kit.icon(clearBtn, Kit.Icons.trash, 14, theme.Mute, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3,
    })
    local clearLabel = Kit.text(Window, "Clear All", "Tag", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(64, 20),
        Align = Enum.TextXAlignment.Right, TextColor3 = theme.Mute, ZIndex = 3, Parent = clearBtn,
    })
    local panel = Window.ActivePanel
    local viewBtn = h("TextButton", {
        Name = "ViewAll", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -112, 0, 10), Size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { corner(R.Chip) },
    }, active)
    local viewIcon = Kit.icon(viewBtn, Kit.Icons.expand, 14, theme.Mute, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3 })
    local viewLabel = Kit.text(Window, "View all", "Tag", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(68, 20),
        Align = Enum.TextXAlignment.Right, TextColor3 = theme.Mute, ZIndex = 3, Parent = viewBtn,
    })
    local function paintView(duration)
        local th = Window:Theme()
        local color = panel.IsOpen() and th.AccentLight or th.Mute
        Motor.Tween(viewLabel, { TextColor3 = color }, duration or 0.14, "Quad.Out")
        Motor.Tween(viewIcon, { ImageColor3 = color }, duration or 0.14, "Quad.Out")
    end
    viewBtn.Activated:Connect(function()
        Window:BumpAction()
        panel.Toggle()
    end)
    table.insert(panel.Listeners, function() paintView(0.16) end)
    local emptyNote = Kit.text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
        Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 58), Wrapped = true, Align = Enum.TextXAlignment.Center,
        VAlign = Enum.TextYAlignment.Center, ZIndex = 3, Parent = active,
    })
    local chips = {}
    local chipW = 190
    local function refreshActive()
        for _, c in ipairs(chips) do c:Destroy() end
        chips = {}
        local th = Window:Theme()
        local running = {}
        for _, fn in ipairs(Window.ActiveFns) do
            if fn.Get() then running[#running + 1] = fn end
        end
        local badgeCount = math.min(#running, 6)
        countLabel.Text = badgeCount > 0 and tostring(badgeCount) or "0"
        local eligible = false
        for _, fn in ipairs(running) do
            if Window:IsBulkOffEligible(fn) then eligible = true; break end
        end
        clearBtn.Active = eligible
        clearBtn.AutoButtonColor = eligible
        local clearColor = eligible and th.Text or th.Mute
        clearLabel.TextColor3 = clearColor
        clearIcon.ImageColor3 = eligible and th.Mute or th.Line
        emptyNote.Visible = #running == 0
        local shown = math.min(#running, 6)
        if #running > 6 then shown = 5 end
        for i = 1, shown do
            local fn = running[i]
            local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
            local chipFrame = Kit.card(Window, active, {
                Button = true, Name = "ActiveChip", Radius = R.Chip, Role = "Tile",
                Position = UDim2.fromOffset(16 + col * (chipW + 8), 46 + row * 34), Size = UDim2.fromOffset(chipW, 28),
            })
            Kit.text(Window, fn.Title, "Small", {
                Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -38, 1, 0), Truncate = true,
                Align = Enum.TextXAlignment.Left, ZIndex = 3, Parent = chipFrame,
            })
            local off = h("TextButton", {
                Name = "ChipOff", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(20, 20),
                ZIndex = 4, Children = { corner(R.Chip) },
            }, chipFrame)
            local offIcon = Kit.icon(off, Kit.Icons.close, 11, Window:Theme().Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
            })
            off.Activated:Connect(function()
                Window:BumpAction()
                if fn.Set then pcall(fn.Set, false) end
                Window:ActiveChanged()
                refreshActive()
            end)
            off.MouseEnter:Connect(function() offIcon.ImageColor3 = Window:Theme().Bad end)
            off.MouseLeave:Connect(function() offIcon.ImageColor3 = Window:Theme().Mute end)
            chipFrame.Activated:Connect(function()
                if fn.Entry then Window:NavigateToSearchEntry(fn.Entry) end
            end)
            chips[#chips + 1] = chipFrame
        end
        if #running > 6 then
            local tag = Kit.Styles.Tag
            local more = h("TextButton", {
                Name = "More", BackgroundTransparency = 1, AutoButtonColor = false, Text = "+" .. (#running - 5) .. " more",
                Font = tag[1], TextSize = tag[2], TextColor3 = th.AccentLight,
                Position = UDim2.fromOffset(16 + 2 * (chipW + 8), 80), Size = UDim2.fromOffset(chipW, 28), ZIndex = 3,
            }, active)
            more.Activated:Connect(function()
                Window:BumpAction()
                panel.Open()
            end)
            chips[#chips + 1] = more
        end
    end
    clearBtn.Activated:Connect(function()
        Window:BumpAction()
        Window:TurnAllOff()
        refreshActive()
    end)
    local activeQueued = false
    Window.OnActiveChanged = function()
        Window.ActivePanel.Queue()
        if not state.active or activeQueued then return end
        activeQueued = true
        task.defer(function()
            activeQueued = false
            if state.active and active.Parent then refreshActive() end
        end)
    end
    Window.Favorites.Refresh = function()
        if not pinList.Parent then return end
        for _, child in ipairs(pinList:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
        local th = Window:Theme()
        local list = Window.Favorites.List
        pinCountLabel.Text = tostring(#list)
        if #list == 0 then
            Kit.icon(pinList, Kit.Icons.pin, 14, th.Mute, { Name = "EmptyIcon", LayoutOrder = 1 })
            Kit.text(Window, PIN_HINT, "Cap", {
                Size = UDim2.new(1, 0, 0, 40), Wrapped = true, Align = Enum.TextXAlignment.Center, LayoutOrder = 2,
                VAlign = Enum.TextYAlignment.Top, Name = "EmptyState", Parent = pinList,
            })
            return
        end
        for i, key in ipairs(list) do
            local entry = Window.Favorites.Entries[key]
            local title = entry and entry.title or (key:match("([^|]+)$") or key)
            local sub = entry and ((entry.tabTitle or "") .. " › " .. (entry.menuTitle or "")) or ""
            local row = Kit.card(Window, pinList, {
                Button = true, Name = "PinRow", Height = 31, Order = i, Radius = R.Chip, Role = "Tile",
            })
            Window.TLabel(title, {
                Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -42, 0, 16), Font = Enum.Font.GothamBold, TextSize = 13,
                Color = th.Text, Truncate = true, ZIndex = 3, Parent = row,
            })
            Window.TLabel(sub, {
                Position = UDim2.fromOffset(10, 16), Size = UDim2.new(1, -42, 0, 14), Font = Enum.Font.Gotham, TextSize = 12,
                Color = th.Mute, Truncate = true, ZIndex = 3, Parent = row,
            })
            local unpin = h("TextButton", {
                Name = "Unpin", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 4, Children = { corner(0, 1) },
            }, row)
            Kit.icon(unpin, Kit.Icons.close, 11, th.Mute, {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4,
            })
            unpin.Activated:Connect(function()
                if entry and entry.TogglePin then entry.TogglePin() end
            end)
            row.Activated:Connect(function()
                if entry then Window:NavigateToSearchEntry(entry) end
            end)
        end
    end
    local lastMW
    local function layout(cw, ch)
        local MX = LW + GAP
        local MW = cw - MX
        local wide = MW >= 600
        place(info, 0, 0, LW, 208)
        place(credits, 0, 220, LW, 216)
        place(hero, MX, 0, MW, 112)
        local stageW = math.clamp(math.floor(MW * 0.3), 150, 200)
        stage.Size = UDim2.new(0, stageW, 1, 0)
        if bannerStrip and bannerStrip.Visible then fitArt() end
        if heroHead then heroHead.Size = UDim2.new(1, -(stageW + 34), 0, heroHeadH) end
        for _, obj in ipairs({ heroLine1, heroLine2 }) do obj.Size = UDim2.new(1, -(stageW + 34), 0, 19) end
        heroSubLabel.Size = UDim2.new(1, -(stageW + 34), 0, 18)
        local OW = wide and (MW - SW - 10) or MW
        local GUTTER, PADX = 8, 16
        local cols = 4
        local colW = math.floor((OW - PADX * 2 - (cols - 1) * GUTTER) / cols)
        if colW < 78 then
            cols = 2
            colW = math.floor((OW - PADX * 2 - (cols - 1) * GUTTER) / cols)
        end
        local rows = math.ceil(#tiles / cols)
        local top = 88
        local panelH = top + rows * 90 + (rows - 1) * GUTTER + 12
        place(overview, MX, 122, OW, panelH)
        for i, t in ipairs(tiles) do
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            place(t.Frame, PADX + col * (colW + GUTTER), top + row * (90 + GUTTER), colW, 90)
        end
        local needed
        if wide then
            place(pinned, MX + OW + 10, 122, SW, 106)
            place(quick, MX + OW + 10, 238, SW, 74)
            local below = 122 + panelH + 10
            place(active, MX, below, MW, 114)
            needed = below + 114
        else
            local below = 122 + panelH + 12
            place(pinned, MX, below, MW - SW - 10, 106)
            place(quick, MX + MW - SW, below, SW, 74)
            place(active, MX, below + 116, MW, 114)
            needed = below + 116 + 114 + 2
        end
        chipW = math.floor((MW - 32 - 16) / 3)
        page.CanvasSize = UDim2.fromOffset(0, needed)
        page.ScrollingEnabled = needed > ch + 1
        if lastMW ~= MW and active.Parent then
            lastMW = MW
            refreshActive()
        end
        lastMW = MW
    end
    layout(Window.ContentW, Window.ContentH)
    Window.RelayoutOverview = layout
    Window:AddResizeHook(function() layout(Window.ContentW, Window.ContentH) end)
    local function visible()
        return state.active and Window.UIVisible and not Window.Minimized and page.Visible
    end
    local function onPerf(fps, ping)
        state.fps, state.ping = fps, ping
        if not visible() then return end
        local elapsed = os.clock() - Window.Stats.started
        playtimeVal.Text = playtimeText(elapsed)
        sessionVal.Text = sessionText(elapsed)
        paintStats()
    end
    local lastMove = 0
    Window:Bind(UIS.InputChanged, function(input)
        if Window.Lite then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not visible() then return end
        local now = os.clock()
        if now - lastMove < 0.016 then return end
        lastMove = now
        local size = hero.AbsoluteSize
        if size.X <= 0 then return end
        local center = hero.AbsolutePosition + size / 2
        local body = Window.Body.AbsoluteSize
        aim(math.clamp((input.Position.X - center.X) / math.max(body.X * 0.5, 1), -1, 1),
            math.clamp((input.Position.Y - center.Y) / math.max(body.Y * 0.5, 1), -1, 1))
    end)
    Window.Body.MouseLeave:Connect(function()
        if follow.x ~= 0 or follow.y ~= 0 or follow.tx ~= 0 or follow.ty ~= 0 then aim(0, 0) end
    end)
    local cardOrder = { info, hero, overview, pinned, quick, credits, active }
    local function stagger()
        if Window.Lite then return end
        for i, frame in ipairs(cardOrder) do
            local goal = targets[frame]
            if goal then
                Motor.CancelAll(frame)
                frame.Position = goal + UDim2.fromOffset(0, 12)
                task.delay((i - 1) * 0.04, function()
                    if frame.Parent and targets[frame] == goal then
                        Motor.Tween(frame, { Position = goal }, 0.45, "Quint.Out")
                    end
                end)
            end
        end
    end
    local function activate()
        local wasActive = state.active
        state.active = true
        if Window.Perf then
            state.fps, state.ping = Window.Perf.fps, Window.Perf.ping
        end
        local elapsed = os.clock() - Window.Stats.started
        playtimeVal.Text = playtimeText(elapsed)
        sessionVal.Text = sessionText(elapsed)
        refreshIdentity()
        paintHero()
        for _, q in ipairs(quickRows) do q.sw.Set(q.get(), false) end
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        refreshActive()
        local elapsed = os.clock() - Window.Stats.started
        playtimeVal.Text = playtimeText(elapsed)
        sessionVal.Text = sessionText(elapsed)
        paintStats()
        refreshServerPlayers()
        if not unsubscribe then unsubscribe = Window:SubscribePerf(onPerf) end
        if not wasActive then
            resetFollow()
            stagger()
        end
    end
    local function deactivate()
        state.active = false
        resetFollow()
        if unsubscribe then
            unsubscribe()
            unsubscribe = nil
        end
    end
    Window.OnPageShown = function(_, target)
        if target == tab then activate() end
    end
    Window.OnPageHidden = function(_, prev)
        if prev == tab then deactivate() end
    end
    Window.OnReveal = function()
        if Window.SearchActiveFrame == page and not state.active then activate() end
    end
    Window.OnLite = function()
        for _, q in ipairs(quickRows) do q.sw.Set(q.get(), false) end
        if Window.Lite then resetFollow() end
    end
    table.insert(Window.ThemeHooks, function()
        paintName()
        refreshIdentity()
        paintStats()
        refreshServerPlayers()
        refreshActive()
        paintView(0)
        for _, entry in ipairs(avatars) do paintAvatar(entry) end
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
    end)
    table.insert(Window.CleanupHooks, deactivate)
    refreshIdentity()
    paintName()
    paintStats()
    if Window.Favorites.Refresh then Window.Favorites.Refresh() end
    task.defer(function()
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        task.delay(1.5, function()
            if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        end)
    end)
    tab.SetNameHidden = setNameHidden
    tab.NameHidden = function() return nameHidden end
    return tab
end
return Home

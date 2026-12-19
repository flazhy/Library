return function(Dependencies)
    local motor = Dependencies.Motor
    local Theme1 = Dependencies.Theme
    local Helpers = Dependencies.Helpers
    local kit = Dependencies.Kit
    local ayaha = Dependencies.Ayaha
    local ActivePanel = Dependencies.ActivePanel
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local uis = game:GetService("UserInputService")
    local MarketplaceService = game:GetService("MarketplaceService")
    local HttpService = game:GetService("HttpService")
    local h, Corner = Helpers.h, Helpers.corner
    local r1 = Theme1.Radius
    local white = Color3.new(1, 1, 1)
    local home = {}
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
    local function EscapeRich(text)
        return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
    end
    local function PlaytimeText(Seconds)
        Seconds = math.max(0, math.floor(Seconds))
        local hours, Minutes = math.floor(Seconds / 3600), math.floor((Seconds % 3600) / 60)
        if hours > 0 then return string.format("%dh %02dm", hours, Minutes) end
    
        if Minutes > 0 then return string.format("%dm", Minutes) end
        return string.format("%ds", Seconds % 60)
    end
    
    local function SessionText(Seconds)
        Seconds = math.max(0, math.floor(Seconds))
        local hours = math.floor(Seconds / 3600)
        if hours > 0 then
            return string.format("%dh %02dm", hours, math.floor((Seconds % 3600) / 60))
        end
        return string.format("%dm %02ds", math.floor(Seconds / 60), Seconds % 60)
    end
    local function FlagFor(code)
        local text = tostring(code or "")
        if #text ~= 2 or not text:match("^%a%a$") then return nil end
        local upper = string.upper(text)
        local Symbols = {}
        for i = 1, 2 do
            Symbols[i] = utf8.char(0x1F1E6 + (string.byte(upper, i) - 65))
        end
        return table.concat(Symbols)
    end
    local PIN_HINT = "Hover or tap a control and press its pin, or right-click it, to pin it here."
    local BULLETS = "••••••••"
    local DEFAULT_LINKS = {
        { Name = "Discord", text = "Join Server", url = "https://discord.gg/sdRy7663aA", icon = "discord" },
        { Name = "TikTok", text = "@trustmenotcondom", url = "https://www.tiktok.com/@trustmenotcondom?_t=ZS-8syewdU3Bxq&_r=1", icon = "tiktok" },
    }
    local function LinkIcon(link)
        local ref = link.Icon
        if ref == nil then
            local brand = kit.brand(link.Name)
            if brand then return brand.Icon, true end
            return kit.Icons.link, false
        end
        if type(ref) == "string" then
            local brand = kit.brand(ref)
            if brand then return brand.Icon, true end
            if kit.Icons[ref] then return kit.Icons[ref], link.Tint == false end
        end
        if type(ref) == "number" or (type(ref) == "string" and ref:match("^%d+$")) then ref = "rbxassetid://" .. ref end
        if typeof(link.Tint) == "Color3" then return ref, false, link.Tint end
        return ref, link.Tint ~= true
    end
    function home.Build(Window)
        local Config1 = Window.Config
        local Player = Players.LocalPlayer
        local tab = Window:AddTab("Home", "home")
        local page = tab.ScrollFrame
        local PageLayout = page:FindFirstChildOfClass("UIListLayout")
        if PageLayout then PageLayout:Destroy() end
        local theme = Window:Theme()
        page.AutomaticCanvasSize = Enum.AutomaticSize.None
        page.ScrollingDirection = Enum.ScrollingDirection.Y
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = theme.Line
        page.ScrollBarImageTransparency = 0.2
        page.ScrollingEnabled = false
        page.CanvasSize = UDim2.new()
        local lw, gap, sw = 224, 12, 194
        local state = { active = false, fps = 0, ping = 0 }
        local Unsubscribe
        local RawName = (Player and Player.DisplayName) or "Operator"
    
        local TrueName = RawName
        if Config1.MaskIdentity then RawName = mask(RawName) end
        NameSource = RawName
        local NameHidden1 = Config1.HideName ~= false
        local SavedShow = Window.Save:Get("_opt_ShowName", nil)
        if type(SavedShow) == "boolean" then NameHidden1 = not SavedShow end
        local SetNameHidden1
        local function make(name, o)
            o = o or {}
            o.Name = name
            o.Tone = o.Tone or { "CardLit", "Card", 90 }
            return kit.card(Window, page, o)
        end
        local Targets = {}
        local function place(frame, x, y, w, hgt)
            motor.CancelAll(frame)
            Targets[frame] = UDim2.fromOffset(x, y)
            frame.Position = Targets[frame]
            frame.Size = UDim2.fromOffset(w, hgt)
        end
        local function Header(Parent, icon, text)
            kit.icon(Parent, icon, 16, Window:Theme().AccentLight, { Position = UDim2.fromOffset(16, 14), ZIndex = 3 })
            return kit.text(Window, text, "Head", {
                Position = UDim2.fromOffset(40, 12), size = UDim2.new(1, -56, 0, 20), TextSize = 15, Truncate = true,
                ZIndex = 3, Parent = Parent,
            })
        end
        local Avatars, Thumbs = {}, {}
    
        local NameSource
        local function InitialsOf(name)
            local text = tostring(name or "")
    
            if text:find("*", 1, true) then return "" end
            local first, last = text:match("(%a)%w*%s+(%a)"), nil
            if not first then
                first = text:match("^(%a)") or ""
                last = ""
            end
            return string.upper(first .. (last or ""))
        end
        local function PaintAvatar(entry)
            local img = entry.img
            local url = Thumbs[entry.kind]
            if url then
                img.Image, img.ImageColor3 = url, white
                img.ScaleType = entry.kind == "head" and Enum.ScaleType.Crop or Enum.ScaleType.Fit
                if entry.initials then entry.initials.Visible = false end
            else
                img.Image, img.ImageColor3, img.ScaleType = kit.Icons.user, Window:Theme().AccentLight, Enum.ScaleType.Fit
    
                if entry.initials then
                    entry.initials.Text = InitialsOf(NameSource)
                    entry.initials.Visible = true
                end
            end
        end
        local function NewAvatar(Parent, name, kind, o)
            local img = h("ImageLabel", {
                Name = name, BackgroundColor3 = kind == "head" and theme.Well or white,
                BackgroundTransparency = kind == "head" and 0 or 1, BorderSizePixel = 0, AnchorPoint = o.Anchor,
                Position = o.Position, Size = o.Size, ZIndex = o.ZIndex or 3,
                Children = kind == "head" and { Corner(0, 1) } or nil,
            }, Parent)
            local entry = { img = img, kind = kind }
            if kind == "head" then
                entry.initials = kit.plain(Window, "", "Title", {
                    Name = "Initials", Position = UDim2.fromOffset(0, -2), size = UDim2.new(1, 0, 1, 0),
                    Align = Enum.TextXAlignment.Center, VAlign = Enum.TextYAlignment.Center,
                    TextSize = 20, ZIndex = (o.ZIndex or 3) + 1, Parent = img, Visible = false,
                })
            end
            Avatars[#Avatars + 1] = entry
            PaintAvatar(entry)
            return img
        end
        if not Config1.MaskIdentity and Player and Player.UserId then
            task.spawn(function()
                local function fetch(kind, ThumbType, size)
                    local NoException, url = pcall(function() return Players:GetUserThumbnailAsync(Player.UserId, ThumbType, size) end)
                    if NoException and type(url) == "string" and url ~= "" then Thumbs[kind] = url return true end
                    return false
                end
    
                for a = 1, 4 do
                    if fetch("head", Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) then break end
                    task.wait(a * 0.6)
                end
                for _,e in ipairs(Avatars) do
                    if e.img.Parent then PaintAvatar(e) end
                end
            end)
        end
        local info = make("PlayerInfo")
        Header(info, kit.Icons.user, "Player Info").Size = UDim2.new(1, -92, 0, 20)
        NewAvatar(info, "Avatar", "head", { Position = UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(58, 58) })
    
        local rail = 88
    
        local NameLabel = kit.plain(Window, RawName, "Title", {
            Name = "PlayerName", Position = UDim2.fromOffset(rail, 54), size = UDim2.new(1, -(rail + 16), 0, 20),
            Truncate = true, ZIndex = 3, Parent = info,
        })
    
        local ACTION_Y = 78
        local eye = h("TextButton", {
            Name = "NameToggle", BackgroundColor3 = theme.Tile, BackgroundTransparency = 1, text = "", AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, ACTION_Y), size = UDim2.fromOffset(24, 24), ZIndex = 4,
            Children = { Corner(r1.Chip) },
        }, info)
        local EyeIcon = kit.icon(eye, kit.Icons.eyeOff, 14, theme.Mute, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
        })
        eye.Activated:Connect(function()
            Window:BumpAction()
            SetNameHidden1(not NameHidden1)
        end)
    
        local CopyName = h("TextButton", {
            Name = "CopyName", BackgroundTransparency = 1, text = "", AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, ACTION_Y), size = UDim2.fromOffset(24, 24), ZIndex = 4,
            Children = { Corner(r1.Chip) },
        }, info)
        local CopyNameIcon = kit.icon(CopyName, kit.Icons.copy, 14, theme.Mute, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
        })
        local CopyToken = 0
        CopyName.Activated:Connect(function()
            Window:BumpAction()
    
            local text = tostring((Player and Player.Name) or TrueName or "")
            if text == "" then return end
            local NoException = pcall(function() (setclipboard or toclipboard)(text) end)
            CopyNameIcon.Image = NoException and kit.Icons.checkCircle or kit.Icons.close
            CopyNameIcon.ImageColor3 = NoException and Window:Theme().Good or Window:Theme().Bad
            CopyToken = CopyToken + 1
            local token = CopyToken
            task.delay(1.2, function()
                if token == CopyToken and CopyNameIcon.Parent then
                    CopyNameIcon.Image = kit.Icons.copy
                    CopyNameIcon.ImageColor3 = Window:Theme().Mute
                end
            end)
            Window.Library:Notify({
                Title = "Username",
                Description = NoException and "Copied to clipboard!" or "Could not copy the username.",
            }, { Time = 2 })
        end)
    
        local ACTION_H = 24
        local CursorY = ACTION_Y + ACTION_H + 4
        local DeclaredTier = type(Config1.Tier) == "string" and Config1.Tier ~= "" and Config1.Tier or nil
        local TierIcon, TierLabel
        if DeclaredTier then
            TierIcon = kit.icon(info, kit.Icons.crown, 14, theme.Warn, { Position = UDim2.fromOffset(rail, CursorY + 2), ZIndex = 3 })
            TierLabel = kit.plain(Window, DeclaredTier, "Tag", {
                Position = UDim2.fromOffset(rail + 19, CursorY), size = UDim2.new(1, -(rail + 35), 0, 18), ZIndex = 3, Parent = info,
            })
            CursorY = CursorY + 22
        end
    
        h("Frame", {
            Name = "Rule", BackgroundColor3 = theme.Line, BorderSizePixel = 0, BackgroundTransparency = 0.35,
            Position = UDim2.fromOffset(16, CursorY + 6), size = UDim2.new(1, -32, 0, 1), ZIndex = 2, Parent = info,
        })
    
        local StatTop = CursorY + 20
        local function StatRow(index, icon, label)
            local y = StatTop + (index - 1) * 36
            kit.icon(info, icon, 14, theme.AccentLight, { Position = UDim2.fromOffset(16, y + 3), ZIndex = 3 })
            kit.text(Window, label, "Sub", {
                Position = UDim2.fromOffset(40, y), size = UDim2.new(1, -112, 0, 20), Truncate = true, ZIndex = 3, Parent = info,
            })
            return kit.plain(Window, "", "Small", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, y), size = UDim2.fromOffset(88, 20),
                Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = info,
            })
        end
        local PlaytimeVal = StatRow(1, kit.Icons.clock, "Playtime")
    
        local SessionVal = StatRow(2, kit.Icons.activity, "Session")
        local function RefreshIdentity()
            local th = Window:Theme()
            if TierLabel then
                TierLabel.TextColor3, TierIcon.ImageColor3 = th.Warn, th.Warn
            end
            PlaytimeVal.TextColor3, SessionVal.TextColor3 = th.Text, th.Text
        end
        local Credits1 = make("Credits")
        Header(Credits1, kit.Icons.users, "Credits")
    
        local Developer = (type(Config1.Credits) == "table" and type(Config1.Credits.Note) == "string") and Config1.Credits.Note or "Developed by Quantum Development"
        local links = Config1.Links
        if links == nil then
            links = DEFAULT_LINKS
        elseif type(links) ~= "table" or #links == 0 then
            links = {}
            for i,c in ipairs(Config1.Credits or {}) do
                if i > 2 then break end
                links[#links + 1] = { Name = c.Name, text = c.Role, url = c.Url, icon = i == 1 and "chat" or "music" }
            end
            if #links == 0 then links[1] = { Name = Window.Title, text = Window.Subtitle, icon = "crown" } end
        end
    
        local ThemedLabels = {}
    
        local MAX_LINKS = 3
        for i = 1, math.min(#links, MAX_LINKS) do
            local link = links[i]
            local tile = kit.card(Window, Credits1, {
                Button = true, name = "LinkTile", Role = "Tile", Radius = r1.Tile,
                Position = UDim2.fromOffset(12, 46 + (i - 1) * 62), size = UDim2.fromOffset(lw - 24, 54),
            })
            local icon, Natural1, tint = LinkIcon(link)
            kit.iconTile(Window, tile, icon, 36, {
                Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Radius = r1.Chip, Natural = Natural1, color = tint,
                Fill = not Natural1 and theme.Well or nil,
            })
            kit.plain(Window, link.Name or "Link", "Head", {
                Position = UDim2.fromOffset(56, 9), size = UDim2.new(1, -66, 0, 18), Truncate = true, ZIndex = 3, Parent = tile,
            })
    
            local SubLine = kit.text(Window, link.Text or "", "Cap", {
                Position = UDim2.fromOffset(56, 29), size = UDim2.new(1, -84, 0, 16), Truncate = true, ZIndex = 3, Parent = tile,
            })
            SubLine.TextColor3 = Window:Theme().SubText
            ThemedLabels[#ThemedLabels + 1] = { Label = SubLine, color = "SubText" }
    
            local CopyGlyph = kit.icon(tile, kit.Icons.copy, 14, Window:Theme().Mute, {
                Name = "CopyGlyph", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                ZIndex = 4,
            })
            ThemedLabels[#ThemedLabels + 1] = { Glyph = CopyGlyph, color = "Mute" }
            local url = link.Url or link.Link
            local ConfirmToken = 0
            tile.Activated:Connect(function()
                Window:BumpAction()
                if not (url and url ~= "") then return end
                local NoException = pcall(function() (setclipboard or toclipboard)(url) end)
    
                CopyGlyph.Image = NoException and kit.Icons.checkCircle or kit.Icons.close
                CopyGlyph.ImageColor3 = NoException and Window:Theme().Good or Window:Theme().Bad
                ConfirmToken = ConfirmToken + 1
                local token = ConfirmToken
                task.delay(1.2, function()
                    if token == ConfirmToken and CopyGlyph.Parent then
                        CopyGlyph.Image = kit.Icons.copy
                        CopyGlyph.ImageColor3 = Window:Theme().Mute
                    end
                end)
                Window.Library:Notify({
                    Title = link.Name or "Link",
                    Description = NoException and "Link copied to clipboard!" or "Could not copy the link.",
                }, { Time = 2 })
            end)
        end
    
        local Footer = kit.text(Window, tostring(Developer), "Cap", {
            Position = UDim2.fromOffset(12, 184), size = UDim2.new(1, -24, 0, 16),
            Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = Credits1,
            TextSize = 11,
        })
        Footer.TextColor3 = Window:Theme().Mute
        ThemedLabels[#ThemedLabels + 1] = { Label = Footer, color = "Mute" }
        table.insert(Window.ThemeHooks, function()
            local next_ = Window:Theme()
            for _,e in ipairs(ThemedLabels) do
                local color = next_[e.Color]
                if e.Label then e.Label.TextColor3 = color end
    
                if e.Glyph and e.Glyph.Image == kit.Icons.copy then e.Glyph.ImageColor3 = color end
            end
        end)
        local hero = make("Hero", { Tone = { "HeroLit", "Card", 0 }, Clip = true })
    
        local HeroCfgBanner = type(Config1.Hero) == "table" and Config1.Hero or {}
        local BannerSetting = HeroCfgBanner.Banner
        if BannerSetting == nil then BannerSetting = Config1.HeroBanner end
        if BannerSetting == nil then BannerSetting = true end
    
        local BannerStrip
        do
            local GroupRetrieved, group = pcall(function()
                return h("CanvasGroup", {
                    Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0,
                    size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
                }, hero)
            end)
            if GroupRetrieved and group then
                BannerStrip = group
            else
    
                BannerStrip = h("Frame", {
                    Name = "HeroBanner", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
                    size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
                }, hero)
            end
    
            h("UICorner", { CornerRadius = UDim.new(0, r1.Card) }, BannerStrip)
        end
    
        local BannerImage = h("ImageLabel", {
            Name = "Art", BackgroundTransparency = 1, Image = "", ImageTransparency = 1,
            ScaleType = Enum.ScaleType.Crop, size = UDim2.fromScale(1, 1), ZIndex = 1,
        }, BannerStrip)
    
        pcall(function() BannerImage.ResampleMode = Enum.ResampleMode.Render end)
        local function FitArt()
    
        end
    
        local BannerScrim = h("Frame", {
            Name = "Scrim", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
            BackgroundTransparency = 0.28, size = UDim2.fromScale(1, 1), ZIndex = 2,
        }, BannerStrip)
        h("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.34, 0),
                NumberSequenceKeypoint.new(0.5, 0.55),
                NumberSequenceKeypoint.new(0.66, 0.92),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, BannerScrim)
        local BannerBottom = h("Frame", {
            Name = "Fade", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
            size = UDim2.new(1, 0, 0, 40), ZIndex = 2,
        }, BannerStrip)
        h("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0.45),
            }),
        }, BannerBottom)
        local BannerTop = h("Frame", {
            Name = "FadeTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
            BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 26), ZIndex = 2,
        }, BannerStrip)
        h("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.45),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, BannerTop)
        local function BannerIdFor(value)
            if type(value) == "number" then return "rbxassetid://" .. tostring(value) end
            if type(value) ~= "string" or value == "" then return nil end
            if value:find("^rbxassetid://") or value:find("^rbxasset://") or value:find("^http") then return value end
            if value:find("^%d+$") then return "rbxassetid://" .. value end
            return nil
        end
        local function ShowBanner(id)
            if not id or not BannerStrip.Parent then return end
            BannerImage.Image = id
            BannerImage.ImageTransparency = BannerSetting == "solid" and 0 or 0.45
            BannerStrip.Visible = true
            FitArt()
            if motor and motor.Tween then
                motor.Tween(BannerImage, { ImageTransparency = BannerSetting == "solid" and 0 or 0.45 }, 0.3, "Quad.Out")
            end
        end
        local function HideBanner()
            BannerImage.ImageTransparency = 1
            BannerStrip.Visible = false
        end
        local function HttpGetJson(url)
    
            local Attempts = {
                function() return game:HttpGet(url) end,
                function()
                    local Response1 = HttpService:RequestAsync({
                        Url = url, Method = "GET", Headers = { ["Accept"] = "application/json" },
                    })
                    if type(Response1) == "table" and Response1.Success then return Response1.Body end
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
            for _,a in ipairs(Attempts) do
                local NoException, body = pcall(a)
                if NoException and type(body) == "string" and body ~= "" then return body end
            end
            return nil
        end
    
        local function GameIconThumb()
            local Universe = tonumber(game.GameId) or 0
            if Universe <= 0 then return nil end
            return string.format("rbxthumb://type=GameIcon&id=%d&w=512&h=512", Universe)
        end
    
        local function ThumbnailsApiIcon()
            local Universe = tonumber(game.GameId) or 0
            if Universe <= 0 then return nil end
            local url = string.format(
                "https://thumbnails.roblox.com/v1/games/icons?universeIds=%d&size=512x512&format=Png&isCircular=false",
                Universe)
            local body = HttpGetJson(url)
            if not body then return nil end
            local NoException, Decoded = pcall(function() return HttpService:JSONDecode(body) end)
            if not NoException or type(Decoded) ~= "table" or type(Decoded.data) ~= "table" then return nil end
            local first = Decoded.data[1]
            if type(first) == "table" and type(first.imageUrl) == "string" and first.imageUrl ~= "" then
                return first.imageUrl
            end
            return nil
        end
    
        local function PlaceIconId()
            local NoException, info = pcall(function()
                return MarketplaceService:GetProductInfo(game.PlaceId)
            end)
            if NoException and type(info) == "table" then
                local id = tonumber(info.IconImageAssetId)
                if id and id > 0 then return "rbxassetid://" .. tostring(id) end
            end
            return nil
        end
        local HeroBannerWanted = BannerSetting ~= false and BannerSetting ~= "off"
        if HeroBannerWanted then
            task.spawn(function()
                local id = BannerIdFor(HeroCfgBanner.Image)
                if id then
                    ShowBanner(id)
                    return
                end
    
                id = GameIconThumb() or ThumbnailsApiIcon() or PlaceIconId()
                if id then ShowBanner(id) else HideBanner() end
            end)
        end
    
        local HeroCfg = type(Config1.Hero) == "table" and Config1.Hero or {}
        local HeroNamed = HeroCfg[2] == nil
        local HeroLines = { HeroCfg[1] or "Welcome back,", HeroCfg[2] or "", HeroCfg[3] }
        local HeroSub = HeroCfg.Subtitle or (Window.Title .. " - " .. Window.Subtitle)
        local HeroTitle1 = HeroCfg.Title
        if HeroTitle1 == nil then HeroTitle1 = Config1.HeroTitle end
        if HeroTitle1 == nil then HeroTitle1 = "NEXT GENERATION" end
        local HeroHead, HeroFace
        if type(HeroTitle1) == "string" and HeroTitle1 ~= "" then
            HeroHead = kit.plain(Window, "", "Hero", {
                Name = "HeroTitle", Position = UDim2.fromOffset(22, 8), size = UDim2.new(1, -230, 0, 32), TextScaled = true, Rich = true,
                ZIndex = 3, Parent = hero, Children = { h("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }) },
            })
            HeroFace = Config1.HeroFont ~= false and ayaha.Fits(HeroTitle1) and ayaha.Face(Window.RootFolder or (Window.Library and Window.Library.RootFolder) or (Window.Save and Window.Save.FolderName)) or nil
            if HeroFace then
                HeroHead.FontFace = HeroFace
                Helpers.KeepFont[HeroHead] = true
                HeroHead.Position = UDim2.fromOffset(22, 0)
                HeroHead.Size = UDim2.new(1, -230, 0, 48)
                HeroHead:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 46
            end
        end
        local HeroHeadH, nudge = HeroFace and 48 or 32, HeroFace and 4 or 0
        local function HeroLine(y, text, rich)
            return (rich and kit.plain or kit.text)(Window, text, "Title", {
                Position = UDim2.fromOffset(22, y), size = UDim2.new(1, -230, 0, 19), TextScaled = true, Rich = rich,
                ZIndex = 3, Parent = hero, Children = { h("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12 }) },
            })
        end
        local HeroLine1 = HeroLine(HeroHead and 44 + nudge or 20, HeroLines[1], false)
        local HeroLine2 = HeroLine(HeroHead and 62 + nudge or 40, "", true)
        local HeroSubLabel = kit.plain(Window, HeroSub, "Sub", {
            Position = UDim2.fromOffset(22, HeroHead and 86 + nudge or 70), size = UDim2.new(1, -230, 0, 18), Truncate = true, ZIndex = 3, Parent = hero,
        })
        local function PaintHero()
            local th = Window:Theme()
            if HeroHead then
                local first, rest = HeroTitle1:match("^%s*(%S+)%s*(.-)%s*$")
                first = first or HeroTitle1
                HeroHead.Text = string.format('<font color="%s">%s</font>%s', Helpers.ToHex(th.AccentLight), EscapeRich(first),
                    (rest and rest ~= "") and (" " .. EscapeRich(rest)) or "")
                HeroHead.TextColor3 = th.Text
            end
            HeroLine1.TextColor3 = th.SubText
    
            local HiddenText = Config1.MaskIdentity and RawName or BULLETS
            local shown = HeroNamed and ((NameHidden1 and HiddenText or RawName) .. ".") or HeroLines[2]
            local Second = string.format('<font color="%s">%s</font>', Helpers.ToHex(th.AccentLight), EscapeRich(shown))
            if HeroLines[3] and HeroLines[3] ~= "" then Second = Second .. " " .. EscapeRich(HeroLines[3]) end
            HeroLine2.Text = Second
            HeroLine2.TextColor3 = th.Text
            HeroSubLabel.TextColor3 = th.SubText
        end
    
        for _,l in ipairs({ HeroHead, HeroLine1, HeroLine2, HeroSubLabel }) do
            if l then
                l.TextStrokeTransparency = 0.45
                l.TextStrokeColor3 = Color3.new(0, 0, 0)
            end
        end
        local function PaintName()
            local th = Window:Theme()
    
            NameLabel.Text = NameHidden1 and (Config1.MaskIdentity and RawName or BULLETS) or RawName
    
            EyeIcon.Image = NameHidden1 and kit.Icons.eyeOff or kit.Icons.eye
            EyeIcon.ImageColor3 = NameHidden1 and th.Mute or th.AccentLight
            eye.BackgroundColor3 = NameHidden1 and th.Tile or th.AccentSoft
            eye.BackgroundTransparency = NameHidden1 and 1 or 0
            eye.Name = NameHidden1 and "ShowName" or "HideName"
            PaintHero()
    
        end
        SetNameHidden1 = function(Hidden, Silent)
            NameHidden1 = Hidden == true
            PaintName()
            if not Silent then Window.Save:Save("_opt_ShowName", not NameHidden1) end
        end
        local stage = h("Frame", {
            Name = "Stage", BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), size = UDim2.new(0, 196, 1, 0), ZIndex = 2,
        }, hero)
        local bust = NewAvatar(stage, "HeroAvatar", "bust", {
            Anchor = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(116, 116), ZIndex = 3,
        })
        task.spawn(function()
    
            local function LoadBust()
                local Folder = Window.RootFolder or (Window.Library and Window.Library.RootFolder) or "Quantum Onyx Next"
                local Directory = Folder .. "/Assets"
                local path = Directory .. "/Quantum Onyx Avatar.png"
                local env = getgenv and getgenv()
                local Resolver = getcustomasset or (env and env.getcustomasset) or getsynasset or (env and env.getsynasset)
                if type(Resolver) ~= "function" or type(writefile) ~= "function" then return nil end
                local function FetchText(url2)
                    local Fetched, body2 = pcall(function() return game:HttpGet(url2) end)
                    if Fetched and type(body1) == "string" and body1 ~= "" then return body1 end
                    local RequestFn = (syn and syn.request) or http_request or (http and http.request) or request or httprequest or (env and env.request) or (env and env.http_request) or (env and env.httprequest)
                    if type(RequestFn) ~= "function" then return nil end
                    local RequestOk, Response = pcall(RequestFn, { Url = url2, Method = "GET" })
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
                local AssetPath = LatestCommit and Directory .. "/Quantum Onyx Avatar-" .. LatestCommit .. ".png" or path
                local HasAvatar = type(isfile) == "function" and isfile(AssetPath)
                if not HasAvatar then
                    local url1 = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/Util/LibraryModule/Quantum%20Onyx%20Avatar.png?t=" .. tostring(os.time())
                    local body1 = FetchText(url1)
                    if type(body1) == "string" and body1:sub(1, 8) == "\137PNG\r\n\26\n" then
                        if type(isfolder) == "function" and type(makefolder) == "function" then
                            if not isfolder(Folder) then makefolder(Folder) end
                            if not isfolder(Directory) then makefolder(Directory) end
                        end
                        writefile(AssetPath, body1)
                        if LatestCommit then writefile(path, body1) end
                    elseif type(isfile) ~= "function" or not isfile(path) then
                        return nil
                    else
                        AssetPath = path
                    end
                end
                return Resolver(AssetPath)
            end
            local asset
            for a = 1, 3 do
                local NoException, Result = pcall(LoadBust)
                if NoException and type(Result) == "string" and Result ~= "" then asset = Result break end
                if a < 3 then task.wait(a * 0.8) end
            end
            if type(asset) == "string" and bust.Parent then
                Thumbs.bust = asset
                PaintAvatar({ img = bust, kind = "bust" })
                if Window.TitleAvatar and Window.TitleAvatar.Parent then
                    Window.TitleAvatar.Image = asset
                    Window.TitleAvatarAssetLoaded = true
                    Window:RefreshTitleAvatar()
                end
            end
        end)
        local Follow = { x = 0, y = 0, tx = 0, ty = 0 }
        local FollowConn
        local function ApplyFollow()
            bust.Position = UDim2.new(0.5, Follow.x * 11, 1, 6 + Follow.y * 5)
            bust.Rotation = Follow.x * 6
        end
        local function StopFollow()
            if FollowConn then
                FollowConn:Disconnect()
                FollowConn = nil
            end
        end
        local function StepFollow(dt)
            local a = 1 - math.exp(-math.min(dt, 0.1) * 12)
            Follow.x = Follow.x + ((Follow.tx - Follow.x) * a)
            Follow.y = Follow.y + ((Follow.ty - Follow.y) * a)
            if math.abs(Follow.tx - Follow.x) < 0.002 and math.abs(Follow.ty - Follow.y) < 0.002 then
                Follow.x, Follow.y = Follow.tx, Follow.ty
                StopFollow()
            end
            ApplyFollow()
        end
        local function aim(tx, ty)
            Follow.tx, Follow.ty = tx, ty
            if not FollowConn then FollowConn = RunService.RenderStepped:Connect(StepFollow) end
        end
        local function ResetFollow()
            StopFollow()
            Follow.x, Follow.y, Follow.tx, Follow.ty = 0, 0, 0, 0
            ApplyFollow()
        end
        local Overview = make("SystemOverview")
        Header(Overview, kit.Icons.dashboard, "System Overview")
        kit.text(Window, "Server Players", "Small", {
            Name = "ServerPlayersTitle", Position = UDim2.fromOffset(16, 44), size = UDim2.new(1, -110, 0, 24),
            Truncate = true, ZIndex = 3, Parent = Overview,
        })
        local ServerPlayers = kit.plain(Window, "– / –", "Head", {
            Name = "ServerPlayersCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 44),
            size = UDim2.fromOffset(78, 24), Align = Enum.TextXAlignment.Right, ZIndex = 3, Parent = Overview,
        })
        local function RefreshServerPlayers()
            local th = Window:Theme()
            local NoException, count = pcall(function() return #Players:GetPlayers() end)
            if not NoException then
                ServerPlayers.Text, ServerPlayers.TextColor3 = "– / –", th.Text
                return
            end
            local Maximum = Players.MaxPlayers
            ServerPlayers.Text = tostring(count) .. " / " .. (type(Maximum) == "number" and tostring(Maximum) or "–")
    
            local full = type(Maximum) == "number" and Maximum > 0 and count >= Maximum
            ServerPlayers.TextColor3 = full and Window:Theme().Warn or Window:Theme().Text
        end
    
        RefreshServerPlayers()
        Window:Bind(Players.PlayerAdded, function() RefreshServerPlayers() end)
        Window:Bind(Players.PlayerRemoving, function() RefreshServerPlayers() end)
        local tiles = {}
    
        local HISTORY = 40
        local FpsHistory = {}
        local function PushFps(fps)
            FpsHistory[#FpsHistory + 1] = fps
            while #FpsHistory > HISTORY do table.remove(FpsHistory, 1) end
        end
        local function StatTile(index, Caption, icon)
    
            local TileFrame = kit.card(Window, Overview, {
                Name = "StatTile", Radius = r1.Tile, Role = "Tile",
                Position = UDim2.fromOffset(16, 88), size = UDim2.fromOffset(90, 90),
            })
    
            local CaptionHead = h("Frame", {
                Name = "CaptionHead", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 8), size = UDim2.new(1, -8, 0, 16), ZIndex = 3, Parent = TileFrame,
            })
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 5),
            }, CaptionHead)
            local IconLabel = kit.icon(CaptionHead, icon, 12, Window:Theme().SubText, { LayoutOrder = 1, ZIndex = 3 })
            local CaptionLabel = kit.plain(Window, string.upper(Caption), "Cap", {
                AutomaticSize = Enum.AutomaticSize.X, size = UDim2.new(0, 0, 0, 16), Truncate = false,
                TextSize = 10, LayoutOrder = 2, ZIndex = 3, Parent = CaptionHead,
                Children = { h("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 10 }) },
            })
    
            local body = h("Frame", {
                Name = "Body", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 24), size = UDim2.new(1, 0, 0, 36), ZIndex = 4, Parent = TileFrame,
            })
    
            local spark = h("Frame", {
                Name = "Spark", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2),
                size = UDim2.new(1, -12, 0, 6), ZIndex = 4, Visible = index == 1, ClipsDescendants = true, Parent = body,
                Children = {
                    h("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Bottom,
    
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1),
                    }),
                },
            })
            local SparkBars, SparkCells = {}, {}
            for i = 1, HISTORY do
                local bar = h("Frame", {
    
                    Name = "Bar", BackgroundColor3 = Window:Theme().Good, BorderSizePixel = 0,
                    BackgroundTransparency = 0, LayoutOrder = i, size = UDim2.new(0, 1, 0, 0),
                    ZIndex = 3, Parent = spark, Children = { Corner(0, 1) },
                })
                SparkBars[i] = bar
                SparkCells[i] = { Frame = bar }
            end
    
            local value = kit.plain(Window, "-", "Display", {
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, index == 1 and 1 or 5),
                size = UDim2.new(1, -12, 0, 26),
                TextSize = 20, Align = Enum.TextXAlignment.Center, ZIndex = 4, Parent = body,
                Children = { h("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 20 }) },
            })
            local sub = kit.plain(Window, "", "Cap", {
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), size = UDim2.new(1, -12, 0, 16),
                TextSize = 11, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = TileFrame,
            })
            tiles[index] = {
                Frame = TileFrame, value = value, sub = sub, Caption = CaptionLabel, icon = IconLabel,
                spark = SparkBars,
            }
            return tiles[index]
        end
        local FpsTile = StatTile(1, "FPS", kit.Icons.gauge)
        local PingTile = StatTile(2, "Ping", kit.Icons.wifi)
        local RegionTile = StatTile(3, "Country", kit.Icons.globe)
        local ExecTile = StatTile(4, "Executor", kit.Icons.cpu)
        local ExecName, ExecVersion = "Roblox", ""
        pcall(function()
            if identifyexecutor then
                local n, v = identifyexecutor()
                ExecName, ExecVersion = tostring(n or ExecName), tostring(v or "")
            end
        end)
        local InitialCode
        pcall(function()
    
            local Locale = game:GetService("LocalizationService").RobloxLocaleId or ""
            local tail = tostring(Locale):match("[-_](%a%a%a?%a?)$")
            if tail and #tail >= 2 then InitialCode = string.upper(tail:sub(1, 2)) end
        end)
        if InitialCode then
            local seed = FlagFor(InitialCode)
            RegionTile.value.Text = seed or InitialCode
            Window.TSet(RegionTile.sub, InitialCode)
        else
            RegionTile.value.Text = "-"
            Window.TSet(RegionTile.sub, "locating")
        end
        task.spawn(function()
            local NoException, code = pcall(function()
                return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(Player)
            end)
            code = NoException and tostring(code or "") or ""
    
            if code == "" and InitialCode then code = InitialCode end
            if code ~= "" and RegionTile.value.Parent then
                local upper = string.upper(code)
                RegionTile.value.Text = FlagFor(upper) or upper:sub(1, 6)
                Window.TSet(RegionTile.sub, upper)
            elseif RegionTile.value.Parent then
                Window.TSet(RegionTile.sub, "unavailable")
            end
        end)
    
        ExecTile.value.Text = ExecName
        if ExecVersion ~= "" then
            Window.TSet(ExecTile.sub, ExecVersion)
        else
            Window.TSet(ExecTile.sub, "executor")
        end
    
        local function Quality(value, GoodLimit, GreatLimit, LowerIsBetter)
            local th = Window:Theme()
            local good, great
            if LowerIsBetter then good, great = value <= GoodLimit, value <= GreatLimit else good, great = value >= GoodLimit, value >= GreatLimit end
            if good then return th.Good, "EXCELLENT" end
            if great then return th.Warn, "GREAT" end
            return th.Bad, "POOR"
        end
        local function PaintSpark(th)
            local Container = FpsTile.Spark[1] and FpsTile.Spark[1].Parent
            if not Container then return end
            local room = Container.AbsoluteSize.X
            if room <= 0 then return end
            local n = #FpsHistory
    
            local slots = math.clamp(math.floor(room / 4), 1, HISTORY)
            slots = math.min(slots, n)
            local Sample0 = n - slots
            for i,b in ipairs(FpsTile.Spark) do
    
                if i > slots then b.Size = UDim2.new(0, 0, 0, 0) end
                local Sample = i <= slots and FpsHistory[Sample0 + i] or nil
                if Sample and Sample > 0 then
                    local frac = math.clamp(Sample / 120, 0.25, 1)
    
                    b.Size = UDim2.new(0, 2, 0, math.max(2, math.floor(6 * frac + 0.5)))
    
                    if Sample >= 60 then
                        b.BackgroundColor3 = th.Good
                    elseif Sample >= 40 then
                        b.BackgroundColor3 = th.Warn
                    else
                        b.BackgroundColor3 = th.Bad
                    end
                    b.Visible = true
                else
                    b.Visible = false
                end
            end
        end
        local function PaintStats()
            local th = Window:Theme()
            if state.fps > 0 then
                local color, word = Quality(state.fps, 60, 40, false)
                Window.TSet(FpsTile.sub, word)
                FpsTile.sub.TextColor3 = th.Mute
                FpsTile.value.Text = tostring(math.floor(state.fps + 0.5))
                FpsTile.value.TextColor3 = color
            else
                FpsTile.sub.Text, FpsTile.sub.TextColor3 = "", th.Mute
                FpsTile.value.Text = "-"
                FpsTile.value.TextColor3 = th.Mute
            end
            if state.ping > 0 then
                local color, word = Quality(state.ping, 60, 120, true)
                Window.TSet(PingTile.sub, word)
                PingTile.sub.TextColor3 = th.Mute
                PingTile.value.Text = math.floor(state.ping + 0.5) .. " ms"
                PingTile.value.TextColor3 = color
            else
                PingTile.sub.Text, PingTile.sub.TextColor3 = "", th.Mute
                PingTile.value.Text = "-"
                PingTile.value.TextColor3 = th.Mute
            end
    
            RegionTile.value.TextColor3, ExecTile.value.TextColor3 = white, th.AccentLight
            RegionTile.sub.TextColor3, ExecTile.sub.TextColor3 = th.Mute, th.Mute
            FpsTile.Caption.TextColor3, PingTile.Caption.TextColor3 = th.Mute, th.Mute
            RegionTile.Caption.TextColor3, ExecTile.Caption.TextColor3 = th.Mute, th.Mute
            FpsTile.icon.ImageColor3, PingTile.icon.ImageColor3 = th.SubText, th.SubText
            RegionTile.icon.ImageColor3, ExecTile.icon.ImageColor3 = th.SubText, th.SubText
            PaintSpark(th)
        end
        local Pinned = make("Pinned")
        Header(Pinned, kit.Icons.pin, "Pinned")
        local PinCount = kit.badge(Window, Pinned, "0", {
            Name = "PinCount", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), size = UDim2.fromOffset(24, 18),
            ZIndex = 3,
        })
        local PinCountLabel = PinCount:FindFirstChildOfClass("TextLabel")
        local PinList = h("ScrollingFrame", {
            Name = "PinList", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 38),
            size = UDim2.new(1, -16, 1, -44), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 2, ScrollBarImageColor3 = theme.Line, ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 3,
            Children = { Helpers.listLayout(4, false, Enum.HorizontalAlignment.Center) },
        }, Pinned)
        local quick = make("QuickOptions")
        local QuickRows = {}
        local function QuickRow(index, label, GetState, SetState)
            local row = kit.toggleRow(Window, quick, {
                Name = "QuickRow", title = label, state = GetState(), Height = 31, Role = "Tile", Radius = r1.Chip, Style = "Small",
                Inset = 10, TextRight = 62, Position = UDim2.fromOffset(8, 5 + (index - 1) * 35), size = UDim2.new(1, -16, 0, 31),
            })
            row.Frame.Activated:Connect(function()
                local NextState = not GetState()
                SetState(NextState)
                row.Switch.Set(NextState)
            end)
            QuickRows[#QuickRows + 1] = { sw = row.Switch, get = GetState }
        end
        QuickRow(1, "Auto Save", function()
            if Window.GetAutoSave then return Window.GetAutoSave() == true end
            return true
        end, function(v) if Window.SetAutoSave then Window.SetAutoSave(v) end end)
        QuickRow(2, "Performance", function() return Window.Lite == true end, function(v) Window:SetLite(v) end)
        local Active1 = make("ActiveFunctions")
        local HeadRow = h("Frame", {
            Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 10), size = UDim2.new(1, -226, 0, 24), ZIndex = 3,
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                }),
            },
        }, Active1)
        kit.icon(HeadRow, kit.Icons.activity, 16, theme.AccentLight, { LayoutOrder = 1, ZIndex = 3 })
        kit.text(Window, "Active Functions", "Head", {
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, LayoutOrder = 2, ZIndex = 3, Parent = HeadRow,
        })
        local _, CountLabel = kit.badge(Window, HeadRow, "0", { Name = "CountChip", Order = 3, ZIndex = 3 })
        local ClearBtn = h("TextButton", {
            Name = "ClearAll", BackgroundTransparency = 1, text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -14, 0, 10), size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { Corner(r1.Chip) },
        }, Active1)
        local ClearIcon = kit.icon(ClearBtn, kit.Icons.trash, 14, theme.Mute, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3,
        })
        local ClearLabel = kit.text(Window, "Clear All", "Tag", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), size = UDim2.fromOffset(64, 20),
            Align = Enum.TextXAlignment.Right, TextColor3 = theme.Mute, ZIndex = 3, Parent = ClearBtn,
        })
        local panel = Window.ActivePanel
        local ViewBtn = h("TextButton", {
            Name = "ViewAll", BackgroundTransparency = 1, text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -112, 0, 10), size = UDim2.fromOffset(92, 24), ZIndex = 3, Children = { Corner(r1.Chip) },
        }, Active1)
        local ViewIcon = kit.icon(ViewBtn, kit.Icons.expand, 14, theme.Mute, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), ZIndex = 3 })
        local ViewLabel = kit.text(Window, "View all", "Tag", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), size = UDim2.fromOffset(68, 20),
            Align = Enum.TextXAlignment.Right, TextColor3 = theme.Mute, ZIndex = 3, Parent = ViewBtn,
        })
        local function PaintView(Duration)
            local th = Window:Theme()
            local color = panel.IsOpen() and th.AccentLight or th.Mute
            motor.Tween(ViewLabel, { TextColor3 = color }, Duration or 0.14, "Quad.Out")
            motor.Tween(ViewIcon, { ImageColor3 = color }, Duration or 0.14, "Quad.Out")
        end
        ViewBtn.Activated:Connect(function()
            Window:BumpAction()
            panel.Toggle()
        end)
        table.insert(panel.Listeners, function() PaintView(0.16) end)
        local EmptyNote = kit.text(Window, "Nothing is running. Switch on a toggle and it shows up here.", "Cap", {
            Position = UDim2.fromOffset(16, 46), size = UDim2.new(1, -32, 0, 58), Wrapped = true, Align = Enum.TextXAlignment.Center,
            VAlign = Enum.TextYAlignment.Center, ZIndex = 3, Parent = Active1,
        })
        local chips = {}
        local chipw = 190
        local function RefreshActive()
            for _,c in ipairs(chips) do c:Destroy() end
            chips = {}
            local th = Window:Theme()
            local Running = {}
            for _,f in ipairs(Window.ActiveFns) do
                if f.Get() then Running[#Running + 1] = f end
            end
    
            local BadgeCount = math.min(#Running, 6)
            CountLabel.Text = BadgeCount > 0 and tostring(BadgeCount) or "0"
            local Eligible = false
            for _,f in ipairs(Running) do
                if Window:IsBulkOffEligible(f) then Eligible = true; break end
            end
    
            ClearBtn.Active = Eligible
            ClearBtn.AutoButtonColor = Eligible
            local ClearColor = Eligible and th.Text or th.Mute
            ClearLabel.TextColor3 = ClearColor
            ClearIcon.ImageColor3 = Eligible and th.Mute or th.Line
            EmptyNote.Visible = #Running == 0
            local shown = math.min(#Running, 6)
            if #Running > 6 then shown = 5 end
            for i = 1, shown do
                local fn = Running[i]
                local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
                local ChipFrame = kit.card(Window, Active1, {
                    Button = true, name = "ActiveChip", Radius = r1.Chip, Role = "Tile",
                    Position = UDim2.fromOffset(16 + col * (chipw + 8), 46 + row * 34), size = UDim2.fromOffset(chipw, 28),
                })
    
                kit.text(Window, fn.Title, "Small", {
                    Position = UDim2.fromOffset(10, 0), size = UDim2.new(1, -38, 1, 0), Truncate = true,
                    Align = Enum.TextXAlignment.Left, ZIndex = 3, Parent = ChipFrame,
                })
    
                local off = h("TextButton", {
                    Name = "ChipOff", BackgroundTransparency = 1, text = "", AutoButtonColor = false,
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), size = UDim2.fromOffset(20, 20),
                    ZIndex = 4, Children = { Corner(r1.Chip) },
                }, ChipFrame)
                local OffIcon = kit.icon(off, kit.Icons.close, 11, Window:Theme().Mute, {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5,
                })
                off.Activated:Connect(function()
                    Window:BumpAction()
    
                    if fn.Set then pcall(fn.Set, false) end
                    Window:ActiveChanged()
                    RefreshActive()
                end)
                off.MouseEnter:Connect(function() OffIcon.ImageColor3 = Window:Theme().Bad end)
                off.MouseLeave:Connect(function() OffIcon.ImageColor3 = Window:Theme().Mute end)
                ChipFrame.Activated:Connect(function()
                    if fn.Entry then Window:NavigateToSearchEntry(fn.Entry) end
                end)
                chips[#chips + 1] = ChipFrame
            end
            if #Running > 6 then
                local tag = kit.Styles.Tag
                local more = h("TextButton", {
                    Name = "More", BackgroundTransparency = 1, AutoButtonColor = false, text = "+" .. (#Running - 5) .. " more",
                    Font = tag[1], TextSize = tag[2], TextColor3 = th.AccentLight,
                    Position = UDim2.fromOffset(16 + 2 * (chipw + 8), 80), size = UDim2.fromOffset(chipw, 28), ZIndex = 3,
                }, Active1)
                more.Activated:Connect(function()
                    Window:BumpAction()
                    panel.Open()
                end)
                chips[#chips + 1] = more
            end
        end
        ClearBtn.Activated:Connect(function()
            Window:BumpAction()
            Window:TurnAllOff()
            RefreshActive()
        end)
        local ActiveQueued = false
        Window.OnActiveChanged = function()
            Window.ActivePanel.Queue()
            if not state.active or ActiveQueued then return end
            ActiveQueued = true
            task.defer(function()
                ActiveQueued = false
                if state.active and Active1.Parent then RefreshActive() end
            end)
        end
        Window.Favorites.Refresh = function()
            if not PinList.Parent then return end
            for _,c in ipairs(PinList:GetChildren()) do
                if c:IsA("GuiObject") then c:Destroy() end
            end
            local th = Window:Theme()
            local list = Window.Favorites.List
            PinCountLabel.Text = tostring(#list)
            if #list == 0 then
                kit.icon(PinList, kit.Icons.pin, 14, th.Mute, { Name = "EmptyIcon", LayoutOrder = 1 })
                kit.text(Window, PIN_HINT, "Cap", {
                    Size = UDim2.new(1, 0, 0, 40), Wrapped = true, Align = Enum.TextXAlignment.Center, LayoutOrder = 2,
                    VAlign = Enum.TextYAlignment.Top, name = "EmptyState", Parent = PinList,
                })
                return
            end
            for i,k in ipairs(list) do
                local entry = Window.Favorites.Entries[k]
                local title = entry and entry.title or (k:match("([^|]+)$") or k)
                local sub = entry and ((entry.tabTitle or "") .. " › " .. (entry.menuTitle or "")) or ""
                local row = kit.card(Window, PinList, {
                    Button = true, name = "PinRow", Height = 31, Order = i, Radius = r1.Chip, Role = "Tile",
                })
                Window.TLabel(title, {
                    Position = UDim2.fromOffset(10, 1), size = UDim2.new(1, -42, 0, 16), Font = Enum.Font.GothamBold, TextSize = 13,
                    color = th.Text, Truncate = true, ZIndex = 3, Parent = row,
                })
                Window.TLabel(sub, {
                    Position = UDim2.fromOffset(10, 16), size = UDim2.new(1, -42, 0, 14), Font = Enum.Font.Gotham, TextSize = 12,
                    color = th.Mute, Truncate = true, ZIndex = 3, Parent = row,
                })
                local unpin = h("TextButton", {
                    Name = "Unpin", BackgroundTransparency = 1, text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -4, 0.5, 0), size = UDim2.fromOffset(24, 24), ZIndex = 4, Children = { Corner(0, 1) },
                }, row)
                kit.icon(unpin, kit.Icons.close, 11, th.Mute, {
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
        local LastMW
        local function Layout(cw, ch)
            local mx = lw + gap
            local mw = cw - mx
            local wide = mw >= 600
            place(info, 0, 0, lw, 208)
            place(Credits1, 0, 220, lw, 216)
            place(hero, mx, 0, mw, 112)
            local StageW = math.clamp(math.floor(mw * 0.3), 150, 200)
            stage.Size = UDim2.new(0, StageW, 1, 0)
            if BannerStrip and BannerStrip.Visible then FitArt() end
            if HeroHead then HeroHead.Size = UDim2.new(1, -(StageW + 34), 0, HeroHeadH) end
            for _,o in ipairs({ HeroLine1, HeroLine2 }) do o.Size = UDim2.new(1, -(StageW + 34), 0, 19) end
            HeroSubLabel.Size = UDim2.new(1, -(StageW + 34), 0, 18)
            local ow = wide and (mw - sw1 - 10) or mw
    
            local GUTTER, padx = 8, 16
            local cols = 4
            local colw = math.floor((ow - padx * 2 - (cols - 1) * GUTTER) / cols)
            if colw < 78 then
                cols = 2
                colw = math.floor((ow - padx * 2 - (cols - 1) * GUTTER) / cols)
            end
            local rows = math.ceil(#tiles / cols)
            local top = 88
    
            local PanelH = top + rows * 90 + (rows - 1) * GUTTER + 12
            place(Overview, mx, 122, ow, PanelH)
            for i,t in ipairs(tiles) do
                local col = (i - 1) % cols
                local row = math.floor((i - 1) / cols)
                place(t.Frame, padx + col * (colw + GUTTER), top + row * (90 + GUTTER), colw, 90)
            end
            local Needed
            if wide then
                place(Pinned, mx + ow + 10, 122, sw1, 106)
                place(quick, mx + ow + 10, 238, sw1, 74)
    
                local below = 122 + PanelH + 10
                place(Active1, mx, below, mw, 114)
                Needed = below + 114
            else
    
                local below = 122 + PanelH + 12
                place(Pinned, mx, below, mw - sw1 - 10, 106)
                place(quick, mx + mw - sw1, below, sw1, 74)
                place(Active1, mx, below + 116, mw, 114)
                Needed = below + 116 + 114 + 2
            end
            chipw = math.floor((mw - 32 - 16) / 3)
            page.CanvasSize = UDim2.fromOffset(0, Needed)
    
            page.ScrollingEnabled = Needed > ch + 1
            if LastMW ~= mw and Active1.Parent then
                LastMW = mw
                RefreshActive()
            end
            LastMW = mw
        end
        Layout(Window.ContentW, Window.ContentH)
        Window.RelayoutOverview = Layout
        Window:AddResizeHook(function() Layout(Window.ContentW, Window.ContentH) end)
        local function Visible1()
            return state.active and Window.UIVisible and not Window.Minimized and page.Visible
        end
        local function OnPerf(fps, ping)
            state.fps, state.ping = fps, ping
            if fps and fps > 0 then PushFps(fps) end
            if not Visible1() then return end
            local Elapsed = os.clock() - Window.Stats.started
            PlaytimeVal.Text = PlaytimeText(Elapsed)
            SessionVal.Text = SessionText(Elapsed)
            PaintStats()
        end
        local LastMove = 0
        Window:Bind(uis.InputChanged, function(input)
            if Window.Lite then return end
            if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
            if not Visible1() then return end
            local now = os.clock()
            if now - LastMove < 0.016 then return end
            LastMove = now
            local size = hero.AbsoluteSize
            if size.X <= 0 then return end
            local Center1 = hero.AbsolutePosition + size / 2
            local body = Window.Body.AbsoluteSize
            aim(math.clamp((input.Position.X - Center1.X) / math.max(body.X * 0.5, 1), -1, 1),
                math.clamp((input.Position.Y - Center1.Y) / math.max(body.Y * 0.5, 1), -1, 1))
        end)
        Window.Body.MouseLeave:Connect(function()
            if Follow.x ~= 0 or Follow.y ~= 0 or Follow.tx ~= 0 or Follow.ty ~= 0 then aim(0, 0) end
        end)
        local CardOrder = { info, hero, Overview, Pinned, quick, Credits1, Active1 }
        local function Stagger()
            if Window.Lite then return end
            for i,f in ipairs(CardOrder) do
                local goal = Targets[f]
                if goal then
                    motor.CancelAll(f)
                    f.Position = goal + UDim2.fromOffset(0, 12)
                    task.delay((i - 1) * 0.04, function()
                        if f.Parent and Targets[f] == goal then
                            motor.Tween(f, { Position = goal }, 0.45, "Quint.Out")
                        end
                    end)
                end
            end
        end
        local function Activate()
            local WasActive = state.active
            state.active = true
    
            if Window.Perf then
                state.fps, state.ping = Window.Perf.fps, Window.Perf.ping
            end
            local Elapsed = os.clock() - Window.Stats.started
            PlaytimeVal.Text = PlaytimeText(Elapsed)
            SessionVal.Text = SessionText(Elapsed)
            RefreshIdentity()
            PaintHero()
            for _,q in ipairs(QuickRows) do q.sw.Set(q.get(), false) end
            if Window.Favorites.Refresh then Window.Favorites.Refresh() end
            RefreshActive()
            local Elapsed = os.clock() - Window.Stats.started
            PlaytimeVal.Text = PlaytimeText(Elapsed)
            SessionVal.Text = SessionText(Elapsed)
            PaintStats()
            RefreshServerPlayers()
            if not Unsubscribe then Unsubscribe = Window:SubscribePerf(OnPerf) end
            if not WasActive then
                ResetFollow()
                Stagger()
            end
        end
        local function Deactivate()
            state.active = false
            ResetFollow()
            if Unsubscribe then
                Unsubscribe()
                Unsubscribe = nil
            end
        end
        Window.OnPageShown = function(_, Target)
            if Target == tab then Activate() end
        end
        Window.OnPageHidden = function(_, prev)
            if prev == tab then Deactivate() end
        end
        Window.OnReveal = function()
            if Window.SearchActiveFrame == page and not state.active then Activate() end
        end
        Window.OnLite = function()
            for _,q in ipairs(QuickRows) do q.sw.Set(q.get(), false) end
            if Window.Lite then ResetFollow() end
        end
        table.insert(Window.ThemeHooks, function()
            PaintName()
            RefreshIdentity()
            PaintStats()
            RefreshServerPlayers()
            RefreshActive()
            PaintView(0)
            for _,e in ipairs(Avatars) do PaintAvatar(e) end
            if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        end)
        table.insert(Window.CleanupHooks, Deactivate)
        RefreshIdentity()
        PaintName()
        PaintStats()
        if Window.Favorites.Refresh then Window.Favorites.Refresh() end
        task.defer(function()
            if Window.Favorites.Refresh then Window.Favorites.Refresh() end
            task.delay(1.5, function()
                if Window.Favorites.Refresh then Window.Favorites.Refresh() end
            end)
        end)
        tab.SetNameHidden = SetNameHidden1
        tab.NameHidden = function() return NameHidden1 end
        return tab
    end
    return home
end

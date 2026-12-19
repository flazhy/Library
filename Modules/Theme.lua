return function(Dependencies)
    local theme = {}
    local function c(r, g, b) return Color3.fromRGB(r, g, b) end
    theme.Base = {
        "Body", "Card", "Tile", "Line", "Track",
        "Accent", "AccentLight", "AccentDark",
        "Text", "SubText", "Mute", "Good", "Warn", "Bad",
    }
    theme.Derived = { "OnAccent", "BodyLit", "CardLit", "HeroLit", "AccentMid", "AccentSoft", "AccentDeep", "Well" }
    theme.Roles = {}
    for _,r in ipairs(theme.Base) do table.insert(theme.Roles, r) end
    for _,r in ipairs(theme.Derived) do table.insert(theme.Roles, r) end
    theme.Fonts = {
        Hero = Enum.Font.GothamBlack,
        Title = Enum.Font.GothamBold,
        Body = Enum.Font.GothamMedium,
        Light = Enum.Font.Gotham,
    }
    theme.Radius = { Window = 16, Card = 12, Tile = 10, Chip = 8, Small = 6 }
    function theme.mix(a, b, t)
        return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
    end
    local function Linear(v)
        if v <= 0.03928 then return v / 12.92 end
        return ((v + 0.055) / 1.055) ^ 2.4
    end
    function theme.luminance(color)
        return 0.2126 * Linear(color.R) + 0.7152 * Linear(color.G) + 0.0722 * Linear(color.B)
    end
    function theme.contrast(a, b)
        local la, lb = theme.luminance(a), theme.luminance(b)
        if la < lb then la, lb = lb, la end
        return (la + 0.05) / (lb + 0.05)
    end
    local LIGHT_ON = Color3.fromRGB(253, 252, 255)
    function theme.onColor(bg, dark)
        if theme.contrast(LIGHT_ON, bg) >= 3 then return LIGHT_ON end
        return dark
    end
    local function make(Display, p)
        local t = { DisplayName = Display }
        for _,r in ipairs(theme.Base) do
            local v = p[r]
            t[r] = c(v[1], v[2], v[3])
        end
        t.Well = p.Well and c(p.Well[1], p.Well[2], p.Well[3]) or theme.mix(t.Body, Color3.new(0, 0, 0), 0.06)
        t.BodyLit = theme.mix(t.Body, t.Accent, 0.10)
        t.CardLit = theme.mix(t.Card, t.Accent, 0.08)
        t.HeroLit = theme.mix(t.Card, t.Accent, 0.30)
        t.AccentMid = theme.mix(t.Accent, t.AccentDark, 0.5)
        t.AccentSoft = theme.mix(t.Card, t.Accent, 0.26)
        t.AccentDeep = theme.mix(t.Card, t.Accent, 0.55)
        t.OnAccent = theme.onColor(t.Accent, theme.mix(t.Body, Color3.new(0, 0, 0), 0.4))
        t.Primary, t.Secondary = t.Card, t.Tile
        t.Lit = ColorSequence.new({
            ColorSequenceKeypoint.new(0, t.AccentLight),
            ColorSequenceKeypoint.new(1, t.AccentDark),
        })
        t.PreviewColors = { t.Accent, t.AccentDark, t.AccentLight }
        return t
    end
    local STATUS = { Good = { 72, 218, 142 }, Warn = { 239, 204, 97 }, Bad = { 255, 92, 120 } }
    local function WithStatus(p)
        for k,v in pairs(STATUS) do p[k] = v end
        return p
    end
    theme.Themes = {
        ["Default Quantum"] = make("Default Quantum", WithStatus({
            Body = { 21, 21, 21 }, Card = { 11, 11, 11 }, Tile = { 26, 25, 31 }, Line = { 60, 45, 78 }, Track = { 10, 10, 16 },
            Well = { 12, 12, 17 },
            Accent = { 135, 111, 163 }, AccentLight = { 192, 132, 252 }, AccentDark = { 90, 60, 159 },
            Text = { 220, 220, 228 }, SubText = { 144, 129, 174 }, Mute = { 135, 135, 135 },
        })),
        Purple = make("Purple", WithStatus({
            Body = { 11, 8, 24 }, Card = { 19, 14, 37 }, Tile = { 25, 19, 47 }, Line = { 46, 35, 88 }, Track = { 40, 31, 72 },
            Accent = { 104, 32, 250 }, AccentLight = { 150, 96, 255 }, AccentDark = { 58, 8, 168 },
            Text = { 250, 247, 255 }, SubText = { 196, 178, 245 }, Mute = { 150, 134, 196 },
        })),
        Crimson = make("Crimson", WithStatus({
            Body = { 24, 9, 13 }, Card = { 37, 15, 21 }, Tile = { 46, 19, 27 }, Line = { 92, 36, 50 }, Track = { 74, 30, 42 },
            Accent = { 238, 38, 86 }, AccentLight = { 255, 112, 142 }, AccentDark = { 150, 14, 52 },
            Text = { 255, 246, 248 }, SubText = { 246, 180, 194 }, Mute = { 194, 136, 148 },
        })),
        Ocean = make("Ocean", WithStatus({
            Body = { 7, 13, 25 }, Card = { 13, 22, 41 }, Tile = { 17, 28, 52 }, Line = { 34, 60, 104 }, Track = { 30, 50, 88 },
            Accent = { 30, 126, 255 }, AccentLight = { 104, 178, 255 }, AccentDark = { 12, 74, 186 },
            Text = { 244, 249, 255 }, SubText = { 172, 202, 246 }, Mute = { 122, 148, 192 },
        })),
        Emerald = make("Emerald", WithStatus({
            Body = { 6, 19, 15 }, Card = { 11, 31, 25 }, Tile = { 15, 38, 31 }, Line = { 30, 76, 62 }, Track = { 26, 64, 52 },
            Accent = { 16, 196, 118 }, AccentLight = { 84, 232, 165 }, AccentDark = { 8, 122, 76 },
            Text = { 244, 255, 249 }, SubText = { 172, 236, 210 }, Mute = { 118, 172, 148 },
        })),
        Sunset = make("Sunset", WithStatus({
            Body = { 24, 13, 8 }, Card = { 38, 23, 14 }, Tile = { 47, 29, 18 }, Line = { 96, 58, 34 }, Track = { 78, 48, 30 },
            Accent = { 255, 122, 32 }, AccentLight = { 255, 176, 98 }, AccentDark = { 190, 76, 12 },
            Text = { 255, 249, 244 }, SubText = { 246, 208, 172 }, Mute = { 192, 152, 122 },
        })),
        Christmas = make("Christmas", WithStatus({
            Body = { 10, 25, 20 }, Card = { 16, 40, 31 }, Tile = { 22, 53, 40 }, Line = { 55, 67, 43 }, Track = { 30, 51, 39 },
            Accent = { 190, 34, 57 }, AccentLight = { 245, 199, 105 }, AccentDark = { 117, 20, 40 },
            Text = { 255, 248, 232 }, SubText = { 215, 220, 190 }, Mute = { 148, 171, 145 },
        })),
    }
    local function key(color)
        return math.floor(color.R * 255 + 0.5) * 65536 + math.floor(color.G * 255 + 0.5) * 256 + math.floor(color.B * 255 + 0.5)
    end
    function theme.roleMap(from, to)
        local map = {}
        for _,r in ipairs(theme.Roles) do
            local k = key(from[r])
            if map[k] == nil then map[k] = to[r] end
        end
        return map
    end
    local COLOR_PROPS = {
        { "GuiObject", "BackgroundColor3" },
        { "TextLabel", "TextColor3" }, { "TextButton", "TextColor3" }, { "TextBox", "TextColor3" },
        { "TextBox", "PlaceholderColor3" },
        { "ImageLabel", "ImageColor3" }, { "ImageButton", "ImageColor3" },
        { "UIStroke", "Color" },
        { "ScrollingFrame", "ScrollBarImageColor3" },
    }
    function theme.remap(root, from, to)
        local map = theme.roleMap(from, to)
        local Changed = 0
        local function fix(inst)
            for _,s in ipairs(COLOR_PROPS) do
                if inst:IsA(s[1]) then
                    local prop = s[2]
                    local NoException, value = pcall(function() return inst[prop] end)
                    if NoException and typeof(value) == "Color3" then
                        local Target = map[key(value)]
                        if Target then
                            inst[prop] = Target
                            Changed = Changed + (1)
                        end
                    end
                end
            end
            if inst:IsA("UIGradient") and inst.Name == "Tone" then
                local seq = inst.Color
                local Points, dirty = {}, false
                for i,k in ipairs(seq.Keypoints) do
                    local Target = map[key(k.Value)]
                    if Target then dirty = true end
                    Points[i] = ColorSequenceKeypoint.new(k.Time, Target or k.Value)
                end
                if dirty then
                    inst.Color = ColorSequence.new(Points)
                    Changed = Changed + (1)
                end
            end
        end
        fix(root)
        for _,i in ipairs(root:GetDescendants()) do fix(i) end
        return Changed
    end
    return theme
end

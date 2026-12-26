local Theme = {}
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
Theme.Base = {
    "Body", "Card", "Tile", "Line", "Track",
    "Accent", "AccentLight", "AccentDark",
    "Text", "SubText", "Mute", "Good", "Warn", "Bad",
}
Theme.Derived = { "OnAccent", "BodyLit", "CardLit", "HeroLit", "AccentMid", "AccentSoft", "AccentDeep", "Well" }
Theme.Roles = {}
for _, role in ipairs(Theme.Base) do table.insert(Theme.Roles, role) end
for _, role in ipairs(Theme.Derived) do table.insert(Theme.Roles, role) end
Theme.Fonts = {
    Hero = Enum.Font.GothamBlack,
    Title = Enum.Font.GothamBold,
    Body = Enum.Font.GothamMedium,
    Light = Enum.Font.Gotham,
}
Theme.Radius = { Window = 16, Card = 12, Tile = 10, Chip = 8, Small = 6 }
function Theme.mix(a, b, t)
    return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end
local function linear(v)
    if v <= 0.03928 then return v / 12.92 end
    return ((v + 0.055) / 1.055) ^ 2.4
end
function Theme.luminance(color)
    return 0.2126 * linear(color.R) + 0.7152 * linear(color.G) + 0.0722 * linear(color.B)
end
function Theme.contrast(a, b)
    local la, lb = Theme.luminance(a), Theme.luminance(b)
    if la < lb then la, lb = lb, la end
    return (la + 0.05) / (lb + 0.05)
end
local LIGHT_ON = Color3.fromRGB(253, 252, 255)
function Theme.onColor(bg, dark)
    if Theme.contrast(LIGHT_ON, bg) >= 3 then return LIGHT_ON end
    return dark
end
local function make(display, p)
    local t = { DisplayName = display }
    for _, role in ipairs(Theme.Base) do
        local v = p[role]
        t[role] = C(v[1], v[2], v[3])
    end
    t.Well = p.Well and C(p.Well[1], p.Well[2], p.Well[3]) or Theme.mix(t.Body, Color3.new(0, 0, 0), 0.06)
    t.BodyLit = Theme.mix(t.Body, t.Accent, 0.10)
    t.CardLit = Theme.mix(t.Card, t.Accent, 0.08)
    t.HeroLit = Theme.mix(t.Card, t.Accent, 0.30)
    t.AccentMid = Theme.mix(t.Accent, t.AccentDark, 0.5)
    t.AccentSoft = Theme.mix(t.Card, t.Accent, 0.26)
    t.AccentDeep = Theme.mix(t.Card, t.Accent, 0.55)
    t.OnAccent = Theme.onColor(t.Accent, Theme.mix(t.Body, Color3.new(0, 0, 0), 0.4))
    t.Primary, t.Secondary = t.Card, t.Tile
    t.Lit = ColorSequence.new({
        ColorSequenceKeypoint.new(0, t.AccentLight),
        ColorSequenceKeypoint.new(1, t.AccentDark),
    })
    t.PreviewColors = { t.Accent, t.AccentDark, t.AccentLight }
    return t
end
local STATUS = { Good = { 72, 218, 142 }, Warn = { 239, 204, 97 }, Bad = { 255, 92, 120 } }
local function withStatus(p)
    for k, v in pairs(STATUS) do p[k] = v end
    return p
end
Theme.Themes = {
    ["Default Quantum"] = make("Default Quantum", withStatus({
        Body = { 21, 21, 21 }, Card = { 11, 11, 11 }, Tile = { 26, 25, 31 }, Line = { 60, 45, 78 }, Track = { 10, 10, 16 },
        Well = { 12, 12, 17 },
        Accent = { 135, 111, 163 }, AccentLight = { 192, 132, 252 }, AccentDark = { 90, 60, 159 },
        Text = { 220, 220, 228 }, SubText = { 144, 129, 174 }, Mute = { 135, 135, 135 },
    })),
    Purple = make("Purple", withStatus({
        Body = { 12, 8, 22 }, Card = { 24, 16, 43 }, Tile = { 31, 21, 55 }, Line = { 60, 46, 92 }, Track = { 42, 31, 70 },
        Accent = { 142, 72, 255 }, AccentLight = { 186, 142, 255 }, AccentDark = { 84, 32, 190 },
        Text = { 246, 241, 235 }, SubText = { 200, 188, 224 }, Mute = { 150, 136, 182 },
    })),
    Crimson = make("Crimson", withStatus({
        Body = { 24, 9, 13 }, Card = { 37, 15, 21 }, Tile = { 46, 19, 27 }, Line = { 92, 36, 50 }, Track = { 74, 30, 42 },
        Accent = { 238, 38, 86 }, AccentLight = { 255, 112, 142 }, AccentDark = { 150, 14, 52 },
        Text = { 255, 246, 248 }, SubText = { 246, 180, 194 }, Mute = { 194, 136, 148 },
    })),
    Ocean = make("Ocean", withStatus({
        Body = { 7, 13, 25 }, Card = { 13, 22, 41 }, Tile = { 17, 28, 52 }, Line = { 34, 60, 104 }, Track = { 30, 50, 88 },
        Accent = { 30, 126, 255 }, AccentLight = { 104, 178, 255 }, AccentDark = { 12, 74, 186 },
        Text = { 244, 249, 255 }, SubText = { 172, 202, 246 }, Mute = { 122, 148, 192 },
    })),
    Emerald = make("Emerald", withStatus({
        Body = { 6, 19, 15 }, Card = { 11, 31, 25 }, Tile = { 15, 38, 31 }, Line = { 30, 76, 62 }, Track = { 26, 64, 52 },
        Accent = { 16, 196, 118 }, AccentLight = { 84, 232, 165 }, AccentDark = { 8, 122, 76 },
        Text = { 244, 255, 249 }, SubText = { 172, 236, 210 }, Mute = { 118, 172, 148 },
    })),
    Sunset = make("Sunset", withStatus({
        Body = { 24, 13, 8 }, Card = { 38, 23, 14 }, Tile = { 47, 29, 18 }, Line = { 96, 58, 34 }, Track = { 78, 48, 30 },
        Accent = { 255, 122, 32 }, AccentLight = { 255, 176, 98 }, AccentDark = { 190, 76, 12 },
        Text = { 255, 249, 244 }, SubText = { 246, 208, 172 }, Mute = { 192, 152, 122 },
    })),
    Christmas = make("Christmas", withStatus({
        Body = { 8, 22, 16 }, Card = { 15, 39, 27 }, Tile = { 22, 53, 35 }, Line = { 53, 101, 67 }, Track = { 35, 75, 48 },
        Well = { 9, 29, 19 }, Accent = { 205, 43, 65 }, AccentLight = { 255, 211, 91 }, AccentDark = { 137, 22, 39 },
        Text = { 255, 251, 235 }, SubText = { 218, 235, 193 }, Mute = { 151, 178, 146 },
    })),
}
local ChristmasTheme = Theme.Themes.Christmas
ChristmasTheme.Good = C(72, 202, 113)
ChristmasTheme.Warn = C(255, 205, 87)
ChristmasTheme.Bad = C(255, 78, 88)
ChristmasTheme.PreviewColors = { ChristmasTheme.Accent, C(31, 145, 78), ChristmasTheme.AccentLight }
local function key(color)
    return math.floor(color.R * 255 + 0.5) * 65536 + math.floor(color.G * 255 + 0.5) * 256 + math.floor(color.B * 255 + 0.5)
end
function Theme.roleMap(from, to)
    local map = {}
    for _, role in ipairs(Theme.Roles) do
        local k = key(from[role])
        if map[k] == nil then map[k] = to[role] end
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
local ClassColors = {}
local function ColorsOf(Inst)
    local Props = ClassColors[Inst.ClassName]
    if Props then return Props end
    Props = {}
    for _, V in ipairs(COLOR_PROPS) do
        if Inst:IsA(V[1]) then Props[#Props + 1] = V[2] end
    end
    ClassColors[Inst.ClassName] = Props
    return Props
end
function Theme.remap(root, from, to)
    local map = Theme.roleMap(from, to)
    local changed = 0
    local function fix(inst)
        for _, V in ipairs(ColorsOf(inst)) do
            local target = map[key(inst[V])]
            if target then
                inst[V] = target
                changed = changed + (1)
            end
        end
        if inst:IsA("UIGradient") and inst.Name == "Tone" then
            local seq = inst.Color
            local points, dirty = {}, false
            for i, kp in ipairs(seq.Keypoints) do
                local target = map[key(kp.Value)]
                if target then dirty = true end
                points[i] = ColorSequenceKeypoint.new(kp.Time, target or kp.Value)
            end
            if dirty then
                inst.Color = ColorSequence.new(points)
                changed = changed + (1)
            end
        end
    end
    fix(root)
    for _, inst in ipairs(root:GetDescendants()) do fix(inst) end
    return changed
end
return Theme

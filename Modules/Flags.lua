local function FlagFor(code)
    local text = tostring(code or "")
    if #text ~= 2 or not text:match("^%a%a$") then return nil end
    local upper = string.upper(text)
    local symbols = {}
    for i = 1, 2 do
        symbols[i] = utf8.char(0x1F1E6 + (string.byte(upper, i) - 65))
    end
    return table.concat(symbols)
end
return {
    FlagFor = FlagFor,
}

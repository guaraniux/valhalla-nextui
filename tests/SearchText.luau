-- Propósito: Verifica comparación de acentos y conservación de offsets para resaltado UTF-8.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local foldSearchText = luau.load(fs.readFile("source/localization/SearchText.lua"))()
for _, pair in ipairs({
    {
        "ÁÉÍÓÚÜÑ ÀÂÃÄÅÆÈÊËÌÎÏÐÒÔÕÖØÙÛÝÞ",
        "áéíóúüñ àâãäåæèêëìîïðòôõöøùûýþ",
    },
    { "LÍNEA", "línea" },
    { "Online USERS", "online users" },
    { "× ÷ 日本 🛡", "× ÷ 日本 🛡" },
    { "<ÁREA> & ÑANDÚ", "<área> & ñandú" },
    { "", "" },
}) do
    local folded = foldSearchText(pair[1])
    assert(folded == pair[2])
    assert(#folded == #pair[1], "Case conversion must preserve byte offsets for highlighting")
    assert(foldSearchText(folded) == folded)
end
local title = "🛡 ÁREA: Usuarios en línea"
local first, last = foldSearchText(title):find(foldSearchText("LÍNEA"), 1, true)
assert(first and title:sub(first, last) == "línea")
print("Search text passed: Spanish/English case, Latin-1 accents, literal text and stable UTF-8 byte offsets.")

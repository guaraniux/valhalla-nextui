-- Propósito: Compara búsquedas español/inglés sin alterar los offsets UTF-8 usados al resaltar.
return function(text)
    return (
        tostring(text):lower():gsub(utf8.charpattern, function(character)
            local codepoint = utf8.codepoint(character)
            if codepoint >= 0xC0 and codepoint <= 0xDE and codepoint ~= 0xD7 then
                return utf8.char(codepoint + 0x20)
            end
            return character
        end)
    )
end

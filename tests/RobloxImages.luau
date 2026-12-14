-- Propósito: Usa el cargador nativo para assets Roblox sin pedir autenticación HTTP y conserva reservas y limpieza.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local environment = {
    task = {
        spawn = function(fn)
            fn()
        end,
        wait = function() end,
    },
    Enum = { AssetFetchStatus = { Success = "Success", Failure = "Failure" } },
    warn = function() end,
    game = {
        GetObjects = function()
            return {}
        end,
    },
}
local install =
    luau.load(fs.readFile("source/assets/ImageLoader.lua"), { environment = environment, injectGlobals = true })()
local downloads, releases, tries = 0, 0, {}
local supported = "rbxassetid://191788694"
local context = {
    preloaded = {},
    Cache = {
        release = function()
            releases += 1
        end,
    },
    urlAsset = function(url)
        downloads += 1
        assert(not url:find("roblox.com", 1, true), "Roblox assets must not use unauthenticated HttpGet")
        return "local:external"
    end,
    ContentProvider = {
        PreloadAsync = function(_, images, callback)
            local source = images[1].Image
            tries[#tries + 1] = source
            callback(source, source == supported and "Success" or "Failure")
        end,
    },
}
install(context)
for _, value in ipairs({
    191788694,
    "191788694",
    "rbxassetid://191788694",
    "http://www.roblox.com/asset/?id=191788694",
    "https://roblox.com/asset?id=191788694",
    "https://assetdelivery.roblox.com/v1/asset/?id=191788694",
}) do
    assert(context.imageSrc(value) == "rbxassetid://191788694")
    local image = { Image = "", IsLoaded = false }
    assert(context.loadIcon(image, value) and image.Image == supported and downloads == 0)
end
assert(
    context.imageSrc("http://www.roblox.com/Thumbs/Asset.ashx?width=250&assetId=44")
        == "rbxthumb://type=Asset&id=44&w=420&h=420"
)
assert(context.imageSrc("https://roblox.com.evil.test/asset?id=4") == "https://roblox.com.evil.test/asset?id=4")
table.clear(context.preloaded)
supported = "rbxthumb://type=Asset&id=191788694&w=420&h=420"
table.clear(tries)
local image = { Image = "", IsLoaded = false }
assert(context.loadIcon(image, "rbxassetid://191788694") and image.Image == supported)
assert(#tries == 2 and downloads == 0, "Native URI images retain thumbnail fallback")
supported = "local:external"
table.clear(context.preloaded)
assert(context.loadIcon(image, "https://example.test/image.png") and downloads == 1 and releases == 1)
print("RobloxImages: known Roblox URL normalization, native fetch, thumbnail fallback and external HTTP separation OK")

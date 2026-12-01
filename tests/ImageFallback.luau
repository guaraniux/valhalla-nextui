-- Propósito: Verifica reserva exclusiva, cargas tardías, fallos y cierre de imágenes.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local jobs, listeners, destroyed = {}, {}, 0
local image = { Image = "", IsLoaded = false }
local placeholder = { Image = "fallback" }
function image:GetPropertyChangedSignal()
    return {
        Connect = function(_, callback)
            listeners[callback] = true
            return {
                Disconnect = function()
                    listeners[callback] = nil
                end,
            }
        end,
    }
end
local function signalLoaded(value)
    image.IsLoaded = value
    for callback in pairs(listeners) do
        callback()
    end
end
local controller, whileLoading
local context = {
    imageSrc = function(source)
        return type(source) == "string" and source or ""
    end,
    New = function()
        return {
            Image = "",
            Destroy = function()
                destroyed = destroyed + 1
            end,
        }
    end,
    loadIcon = function(staged, source)
        if whileLoading then
            local callback = whileLoading
            whileLoading = nil
            callback()
        end
        staged.Image = source == "failed" and "" or "resolved:" .. source
        return source ~= "failed"
    end,
}
local bind = luau.load(fs.readFile("source/assets/ImageFallback.lua"), {
    environment = {
        task = {
            spawn = function(callback)
                table.insert(jobs, callback)
            end,
        },
    },
    injectGlobals = true,
})()(context)
controller = bind(image, placeholder)
assert(controller:Set(nil) and placeholder.Visible and not image.Visible)
assert(controller:Set("first") and not placeholder.Visible and not image.Visible)
jobs[#jobs]()
assert(image.Visible and not placeholder.Visible and image.Image == "resolved:first")
signalLoaded(false)
assert(image.Visible and not placeholder.Visible)
controller:Set("failed")
assert(not image.Visible and not placeholder.Visible)
jobs[#jobs]()
assert(not image.Visible and placeholder.Visible)
signalLoaded(true)
assert(image.Visible and not placeholder.Visible)
signalLoaded(false)
controller:Set("old")
local old = jobs[#jobs]
controller:Set("new")
local newest = jobs[#jobs]
old()
newest()
assert(image.Image == "resolved:new" and not placeholder.Visible)
controller:Set("slow")
whileLoading = function()
    controller:Set("replacement")
end
jobs[#jobs]()
assert(image.Image == "replacement")
jobs[#jobs]()
assert(image.Image == "resolved:replacement")
local count = #jobs
controller:Set("replacement")
assert(#jobs == count)
controller:Set("after-close")
local pending = jobs[#jobs]
controller:Destroy()
local lastImage, disposed = image.Image, destroyed
pending()
assert(image.Image == lastImage and destroyed == disposed and next(listeners) == nil)
assert(not controller:Set("ignored"))

local status, releases = "Failure", 0
local loaderContext = {
    ContentProvider = {
        PreloadAsync = function(_, _, callback)
            callback("asset", status)
        end,
    },
    Cache = {
        release = function()
            releases = releases + 1
        end,
    },
    preloaded = {},
    urlAsset = function()
        return "rbxasset://cached.png"
    end,
}
luau.load(fs.readFile("source/assets/ImageLoader.lua"), {
    environment = {
        Enum = { AssetFetchStatus = { Success = "Success" } },
        task = {
            spawn = function(callback)
                callback()
            end,
        },
    },
    injectGlobals = true,
})()(loaderContext)
local target = { Image = "", IsLoaded = false }
assert(not loaderContext.loadIcon(target, "https://example.test/failed.png"))
assert(target.Image == "" and releases == 1)
status = "Success"
assert(loaderContext.loadIcon(target, "https://example.test/loaded.png"))
assert(target.Image == "rbxasset://cached.png" and releases == 2)
print("Image fallback passed: exclusive states, confirmed preload, failure, stale completion, repeat and cleanup.")

-- Propósito: Obtiene los servicios Roblox usados por la biblioteca.
return function()
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local CoreGui = game:GetService("CoreGui")
    local HttpService = game:GetService("HttpService")
    local RunService = game:GetService("RunService")
    local TextService = game:GetService("TextService")
    local ContentProvider = game:GetService("ContentProvider")

    return {
        UIS = UIS,
        TS = TS,
        Players = Players,
        CoreGui = CoreGui,
        HttpService = HttpService,
        RunService = RunService,
        TextService = TextService,
        ContentProvider = ContentProvider,
    }
end

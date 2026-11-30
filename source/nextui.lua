--[[
	NextUI v1.3.5 ~ by Len

	MIT License

	Copyright (c) 2026 Len

	Permission is hereby granted, free of charge, to any person obtaining a copy
	of this software and associated documentation files (the "Software"), to deal
	in the Software without restriction, including without limitation the rights
	to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
	copies of the Software, and to permit persons to whom the Software is
	furnished to do so, subject to the following conditions:

	The above copyright notice and this permission notice shall be included in all
	copies or substantial portions of the Software.

	THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
	IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
	FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
	AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
	LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
	OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
	SOFTWARE.
]]

local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local ContentProvider = game:GetService("ContentProvider")

local genv = (getgenv and getgenv()) or _G
if genv.NextUI and genv.NextUI.Destroy then
    local stopped, result = pcall(genv.NextUI.Destroy, genv.NextUI)
    if not stopped or result == false then
        error("Previous NextUI instance could not be closed", 0)
    end
end

local function C(r, g, b)
    return Color3.fromRGB(r, g, b)
end

local INTRO_ICON = "https://diser.me/nextui/next.png"
local INTRO_TITLE = "Next Development"
local INTRO_SUBTITLE = "UI by diser.me/nextui/"

local Themes = {
    Crimson = {
        Window = C(19, 19, 19),
        Side = C(14, 14, 14),
        Panel = C(17, 17, 17),
        Card = C(13, 13, 13),
        Element = C(27, 27, 27),
        Hover = C(38, 38, 38),
        Border = C(7, 7, 7),
        Accent = C(255, 24, 24),
        Text = C(240, 240, 240),
        Sub = C(112, 112, 112),
        Off = C(34, 34, 34),
    },
    Dark = {
        Window = C(24, 24, 26),
        Side = C(19, 19, 21),
        Panel = C(28, 28, 31),
        Card = C(33, 33, 37),
        Element = C(42, 42, 47),
        Hover = C(54, 54, 60),
        Border = C(10, 10, 12),
        Accent = C(96, 205, 255),
        Text = C(240, 240, 244),
        Sub = C(140, 142, 152),
        Off = C(70, 70, 80),
    },
    Darker = {
        Window = C(12, 12, 14),
        Side = C(8, 8, 10),
        Panel = C(15, 15, 18),
        Card = C(20, 20, 24),
        Element = C(28, 28, 33),
        Hover = C(38, 38, 44),
        Border = C(3, 3, 5),
        Accent = C(96, 205, 255),
        Text = C(240, 240, 244),
        Sub = C(130, 132, 144),
        Off = C(48, 48, 58),
    },
    Light = {
        Window = C(243, 243, 246),
        Side = C(234, 234, 239),
        Panel = C(247, 247, 250),
        Card = C(255, 255, 255),
        Element = C(240, 240, 244),
        Hover = C(228, 228, 234),
        Border = C(214, 214, 222),
        Accent = C(0, 120, 212),
        Text = C(24, 24, 28),
        Sub = C(100, 102, 112),
        Off = C(205, 205, 214),
    },
    Aqua = {
        Window = C(14, 24, 26),
        Side = C(11, 19, 21),
        Panel = C(16, 28, 31),
        Card = C(20, 35, 39),
        Element = C(26, 46, 50),
        Hover = C(34, 60, 65),
        Border = C(5, 11, 13),
        Accent = C(60, 220, 200),
        Text = C(232, 250, 248),
        Sub = C(120, 160, 158),
        Off = C(44, 74, 78),
    },
    Amethyst = {
        Window = C(22, 18, 30),
        Side = C(17, 14, 24),
        Panel = C(25, 20, 36),
        Card = C(30, 25, 43),
        Element = C(40, 33, 57),
        Hover = C(52, 44, 73),
        Border = C(8, 6, 14),
        Accent = C(176, 120, 255),
        Text = C(242, 238, 252),
        Sub = C(150, 140, 176),
        Off = C(62, 52, 88),
    },
    Rose = {
        Window = C(28, 18, 22),
        Side = C(22, 14, 18),
        Panel = C(32, 21, 26),
        Card = C(38, 25, 31),
        Element = C(50, 33, 41),
        Hover = C(64, 44, 54),
        Border = C(11, 6, 9),
        Accent = C(255, 120, 170),
        Text = C(252, 238, 244),
        Sub = C(176, 140, 154),
        Off = C(82, 58, 70),
    },
    Onyx = {
        Window = C(10, 10, 10),
        Side = C(5, 5, 5),
        Panel = C(8, 8, 8),
        Card = C(14, 14, 14),
        Element = C(22, 22, 22),
        Hover = C(34, 34, 34),
        Border = C(0, 0, 0),
        Accent = C(255, 255, 255),
        Text = C(245, 245, 245),
        Sub = C(140, 140, 140),
        Off = C(42, 42, 42),
        OnAccent = C(10, 10, 10),
    },
    Emerald = {
        Window = C(14, 24, 19),
        Side = C(10, 18, 14),
        Panel = C(17, 29, 23),
        Card = C(21, 36, 28),
        Element = C(28, 47, 37),
        Hover = C(37, 62, 49),
        Border = C(5, 11, 8),
        Accent = C(52, 211, 153),
        Text = C(232, 250, 242),
        Sub = C(122, 163, 145),
        Off = C(40, 66, 54),
    },
    Toxic = {
        Window = C(12, 18, 10),
        Side = C(8, 13, 7),
        Panel = C(14, 21, 12),
        Card = C(18, 27, 15),
        Element = C(25, 38, 21),
        Hover = C(34, 52, 29),
        Border = C(3, 6, 2),
        Accent = C(166, 255, 0),
        Text = C(236, 250, 225),
        Sub = C(130, 160, 110),
        Off = C(38, 58, 32),
        OnAccent = C(10, 18, 0),
    },
    Noir = {
        Window = C(10, 8, 9),
        Side = C(5, 4, 5),
        Panel = C(8, 6, 7),
        Card = C(14, 10, 12),
        Element = C(23, 17, 20),
        Hover = C(36, 26, 31),
        Border = C(0, 0, 0),
        Accent = C(255, 92, 150),
        Text = C(250, 240, 245),
        Sub = C(150, 125, 136),
        Off = C(44, 32, 38),
    },
    Lagoon = {
        Window = C(8, 20, 30),
        Side = C(5, 15, 23),
        Panel = C(10, 25, 37),
        Card = C(13, 31, 45),
        Element = C(19, 43, 61),
        Hover = C(27, 58, 80),
        Border = C(2, 8, 13),
        Accent = C(34, 230, 222),
        Text = C(225, 248, 252),
        Sub = C(110, 160, 175),
        Off = C(30, 60, 78),
        OnAccent = C(4, 24, 30),
    },
}

for _, th in pairs(Themes) do
    local card, text = th.Card, th.Text
    local lum = 0.299 * card.R + 0.587 * card.G + 0.114 * card.B
    th.Border = card:Lerp(text, lum > 0.5 and 0.3 or 0.38)
end

local ThemeOrder =
    { "Rose", "Crimson", "Onyx", "Dark", "Darker", "Light", "Aqua", "Lagoon", "Amethyst", "Emerald", "Toxic", "Noir" }

local NextUI = {
    Version = "1.3.5-valhalla.3",
    ApiVersion = 2,
    Flags = {},
    Options = {},
    ThemeName = "Rose",
    ThemeOrder = table.clone(ThemeOrder),
    ToggleKeys = { Enum.KeyCode.Insert, Enum.KeyCode.RightShift },
    ConfigFolder = "NextUI",
    DataFolder = nil,
    Windows = {},
    _conns = {},
    _glass = {},
    _glassLayers = {},
    _binds = {},
    _paints = {},
    _drops = {},
    _configLists = {},
    _tips = {},
    _index = {},
    _scrollers = {},
    TipLength = 16,
    ButtonTipLength = 22,
    TitleCase = true,
    TextScale = 1.15,
    ThemeSweep = true,
    BlurMode = "Parts",
    BlurSize = 16,
    _wipes = {},
}

-- Nota: Hook de localización; traduce etiquetas visibles sin cambiar los IDs internos.
function NextUI:SetLocalizer(localizer)
    self._localizer = type(localizer) == "function" and localizer or nil
    self:RefreshLocalization()
end

function NextUI:RefreshLocalization()
    self:_Emit("LocalizationChanged")
end

function NextUI:Localize(key, fallback)
    local defaultText = tostring(fallback == nil and key or fallback)
    if type(self._localizer) ~= "function" then
        return defaultText
    end
    local ok, translated = pcall(self._localizer, key, defaultText)
    if ok and type(translated) == "string" and translated ~= "" then
        return translated
    end
    return defaultText
end

local TitleSmall = {
    a = true,
    an = true,
    the = true,
    ["and"] = true,
    but = true,
    ["or"] = true,
    nor = true,
    ["for"] = true,
    so = true,
    yet = true,
    as = true,
    at = true,
    by = true,
    ["in"] = true,
    of = true,
    off = true,
    on = true,
    per = true,
    to = true,
    up = true,
    via = true,
    vs = true,
    ["if"] = true,
}
local function TC(s)
    s = tostring(s == nil and "" or s)
    if NextUI.TitleCase == false then
        return s
    end
    local total = 0
    for _ in s:gmatch("%S+") do
        total = total + 1
    end
    local n, force = 0, true
    return (
        s:gsub("%S+", function(w)
            n = n + 1
            local must = force or n == total
            force = w:find("[:?!]$") ~= nil
            if w:find("://", 1, true) or w:find("@", 1, true) or w:find("%a%.%a") then
                return w
            end
            local idx = 0
            local slash = w:find("/", 1, true) ~= nil
            return (
                w:gsub("[^%-/]+", function(part)
                    idx = idx + 1
                    if part:find("%u") then
                        return part
                    end
                    local pre, c, rest = part:match("^(%p*)(%l)(.*)$")
                    if not pre then
                        return part
                    end
                    local core = part:lower():gsub("[^%a]", "")
                    if TitleSmall[core] and not (slash or (must and idx == 1)) then
                        return part
                    end
                    return pre .. c:upper() .. rest
                end)
            )
        end)
    )
end

local T = {
    Font = Enum.Font.BuilderSansMedium,
    FontBold = Enum.Font.BuilderSansBold,
    FontBlack = Enum.Font.BuilderSansExtraBold,
}
for k, v in pairs(Themes.Rose) do
    T[k] = v
end
T.OnAccent = Color3.new(1, 1, 1)
NextUI.Theme = T

local context = {
    UIS = UIS,
    TS = TS,
    Players = Players,
    CoreGui = CoreGui,
    HttpService = HttpService,
    RunService = RunService,
    TextService = TextService,
    ContentProvider = ContentProvider,
    genv = genv,
    C = C,
    INTRO_ICON = INTRO_ICON,
    INTRO_TITLE = INTRO_TITLE,
    INTRO_SUBTITLE = INTRO_SUBTITLE,
    Themes = Themes,
    ThemeOrder = ThemeOrder,
    NextUI = NextUI,
    TC = TC,
    T = T,
}
require("core.Events")(context)
require("appearance.Blur")(context)
require("core.Assets")(context)
require("core.Primitives")(context)
require("appearance.Theme")(context)
require("appearance.Preferences")(context)
require("notifications.Notifications")(context)
require("controls.Primitives")(context)
require("controls.Factory")(context)
require("windows.MainWindow")(context)
require("windows.ExtraWindow")(context)
require("overlays.Watermark")(context)
require("overlays.KeybindList")(context)
require("persistence.Config")(context)
require("persistence.Data")(context)
require("core.Lifecycle")(context)
genv.NextUI = NextUI
return NextUI

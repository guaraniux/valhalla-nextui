-- Propósito: Compone las familias de herramientas compartidas de UI.
return function(context)
    require("rendering.Instances")(context)
    require("text.Metrics")(context)
    require("rendering.Badges")(context)
    require("assets.ImageLoader")(context)
    require("input.Connections")(context)
    require("input.Pointer")(context)
    require("rendering.Tooltips")(context)
    require("core.Callbacks")(context)
    require("rendering.Feedback")(context)
    require("input.Keybinds")(context)
end

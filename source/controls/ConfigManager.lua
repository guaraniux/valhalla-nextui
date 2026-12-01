-- Propósito: Construye el control ConfigManager.
return function(context)
    local NextUI = context.NextUI
    local self = context.self
    function self:AddConfigManager(o)
        o = o or {}
        local list = self:AddDropdown({
            TitleKey = o.TitleKey or (not o.Title and "ui.config.title"),
            Title = o.Title or "Config",
            DescriptionKey = o.DescriptionKey or (not o.Description and "ui.config.description"),
            Description = o.Description or "Saved configs in your workspace",
            Flag = o.Flag or "_config_select",
            Values = NextUI:ListConfigs(),
        })
        table.insert(NextUI._configLists, list)
        local nameBox = self:AddTextbox({
            TitleKey = "ui.config.newName",
            Title = "New config name",
            DescriptionKey = "ui.config.nameHint",
            Description = "Existing names get (1), (2) and so on",
            Flag = (o.Flag and (o.Flag .. "_name")) or "_config_name",
            Placeholder = "my config",
        })
        local function selected()
            local name = list:Get()
            if not name then
                NextUI:Warning(
                    NextUI:Localize("config.noConfig", "No config"),
                    NextUI:Localize("config.selectFirst", "Select a config first.")
                )
            end
            return name
        end

        self:AddButton({
            TitleKey = "ui.config.save",
            Title = "Save config",
            DescriptionKey = "ui.config.saveHint",
            Description = "Creates a new config from the name above",
            Callback = function()
                local name = NextUI:CreateConfig(nameBox:Get())
                if name then
                    nameBox:Set("")
                    NextUI:Success(NextUI:Localize("config.saved", "Config saved"), name)
                else
                    NextUI:Error(
                        NextUI:Localize("config.saveFailed", "Could not save"),
                        NextUI:Localize("config.noFileAccess", "Your executor has no file access.")
                    )
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.update",
            Title = "Update config",
            DescriptionKey = "ui.config.updateHint",
            Description = "Overwrites the selected config with your current settings",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:UpdateConfig(name) then
                    NextUI:Success(NextUI:Localize("config.updated", "Config updated"), name)
                else
                    NextUI:Error(
                        NextUI:Localize("config.updateFailed", "Could not update"),
                        NextUI:Localize("config.noFileAccess", "Your executor has no file access.")
                    )
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.load",
            Title = "Load config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:LoadConfig(name) then
                    NextUI:Success(NextUI:Localize("config.loaded", "Config loaded"), name)
                else
                    NextUI:Warning(
                        NextUI:Localize("config.notFound", "Not found"),
                        NextUI:Localize("config.missing", "That config no longer exists.")
                    )
                    NextUI:RefreshConfigs()
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.delete",
            Title = "Delete config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                local win = NextUI.Windows[#NextUI.Windows]
                win:Dialog({
                    TitleKey = "ui.config.deleteTitle",
                    Title = "Delete config?",
                    Content = NextUI:Message(
                        "ui.config.deleteContent",
                        '"{name}" will be removed from your workspace.',
                        { name = name }
                    ),
                    Buttons = {
                        {
                            TitleKey = "ui.config.deleteButton",
                            Title = "Delete",
                            Primary = true,
                            Callback = function()
                                if NextUI:DeleteConfig(name) then
                                    NextUI:Info(NextUI:Localize("config.deleted", "Deleted"), name)
                                end
                            end,
                        },
                        { TitleKey = "ui.config.cancel", Title = "Cancel" },
                    },
                })
            end,
        })
        return list
    end
end

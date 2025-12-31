-- ALTERNATIVE CONSERVATRICE pour -zoom
-- Si le parsing cause des problèmes, utiliser cette méthode

-- Au lieu de parser dans on_chat_event(), créer un trigger séparé juste pour -zoom:

function BaseCommands.initialize()
    -- ... code existant ...

    -- Trigger SÉPARÉ pour -zoom (plus robuste)
    local zoom_trigger = CreateTrigger()
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            -- Enregistrer pour tous les messages commençant par "-zoom"
            TriggerRegisterPlayerChatEvent(zoom_trigger, Player(i), "-zoom ", false)
        end
    end

    TriggerAddAction(zoom_trigger, function()
        local player_index = GetPlayerId(GetTriggerPlayer())
        local full_message = GetEventPlayerChatString()

        -- Extraire juste le nombre après "-zoom "
        local zoom_str = string.sub(full_message, 7)  -- Skip "-zoom "
        handle_zoom_command(player_index, zoom_str)
    end)
end

RegisterCommand("cclear", function(source, args, rawCommand)
    TriggerClientEvent('chat:client:ClearChat', source)
end)

RegisterCommand('ooc', function(source, args, rawCommand)
    local src = source
    local playerName = GetName(src)

    local message = table.concat(args, ' ')
    TriggerClientEvent('chat:addMessage', -1, {
        template =
        '<div class="chat-message ooc"><span style="color: #c24242d3">[OOC] {0} : <span style="color: #ffffffff">{1}</span></span>&nbsp;</div>',
        args = { playerName, message }
    })
end)

RegisterCommand('me', function(source, args, rawCommand)
    local src = source

    local message = table.concat(args, ' ')
    TriggerClientEvent('madd_chat:client:sendMe', -1, NetworkGetNetworkIdFromEntity(GetPlayerPed(source)), message, src)
end)

RegisterCommand('do', function(source, args, rawCommand)
    local src = source

    local message = table.concat(args, ' ')

    TriggerClientEvent('madd_chat:client:sendDo', -1, NetworkGetNetworkIdFromEntity(GetPlayerPed(source)), message, src)
end)

RegisterCommand('whisper', function(source, args, rawCommand)
    local src = source
    local playerName = GetName(src)
    if args[1] and tonumber(args[1]) then
        local target = tonumber(args[1])
        local targetName = GetName(target)
        if targetName and playerName then
            local dist = #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target)))
            if dist < 10.0 then
                table.remove(args, 1)
                local message = table.concat(args, ' ')
                TriggerClientEvent('chat:addMessage', src, {
                    template =
                    '<div class="chat-message whisper"><span style="color: #007c06ff">[WHISPER] {0} : <span style="font-size: 14px; color: #ffffff;">{1}</span></span>',
                    args = { target, message }
                })
                TriggerClientEvent('madd_chat:client:sendWhisper', src, NetworkGetNetworkIdFromEntity(GetPlayerPed(src)),
                    message)
                TriggerClientEvent('madd_chat:client:sendWhisper', target,
                    NetworkGetNetworkIdFromEntity(GetPlayerPed(src)), message)
                TriggerClientEvent('chat:addMessage', target, {
                    template =
                    '<div class="chat-message whisper2"><span style="color: #00cc0eff">[WHISPER] {0} : <span style="font-size: 14px; color: #ffffff;">{1}</span></span>',
                    args = { src, message }
                })
            end
        end
    end
end)

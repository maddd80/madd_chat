local isRDR = not TerraingridActivate and true or false

local chatInputActive = false
local chatInputActivating = false
local chatLoaded = false

function Draw3DText(x, y, z, text, r, g, b, sprite)
    local onScreen, _x, _y = GetScreenCoordFromWorldCoord(x, y, z)
    local p = GetFinalRenderedCamCoord()
    local distance = GetDistanceBetweenCoords(p.x, p.y, p.z, x, y, z, 1)
    local px, py, pz = table.unpack(GetGameplayCamCoord())
    local dist = #(vector3(px, py, pz) - vector3(x, y, z))
    if dist < 15 then
        if onScreen then
            local factor = (string.len(text)) / 160
            SetTextScale(0.35, 0.35)
            SetTextFontForCurrentCommand(6)
            SetTextColor(r, g, b, 255)
            SetTextCentre(1)
            if sprite then
                DrawSprite("feeds", "toast_bg", _x, _y + 0.0150, (0.015 + factor), 0.032, 0.1, 0, 0, 0, 255, 0)
            end
            DisplayText(CreateVarString(10, "LITERAL_STRING", text), _x, _y)
        end
    end
end

RegisterNetEvent('chatMessage')
RegisterNetEvent('chat:addTemplate')
RegisterNetEvent('chat:addMessage')
RegisterNetEvent('chat:addSuggestion')
RegisterNetEvent('chat:addSuggestions')
RegisterNetEvent('chat:removeSuggestion')
RegisterNetEvent('chat:client:ClearChat')

RegisterNetEvent('__cfx_internal:serverPrint')

RegisterNetEvent('_chat:messageEntered')

AddEventHandler('chatMessage', function(author, color, text)
    local args = { text }
    if author ~= "" then
        table.insert(args, 1, author)
    end
    SendNUIMessage({
        type = 'ON_MESSAGE',
        message = {
            color = color,
            args = args
        }
    })
end)

AddEventHandler('__cfx_internal:serverPrint', function(msg)
    SendNUIMessage({
        type = 'ON_MESSAGE',
        message = {
            templateId = 'print',
            args = { msg }
        }
    })
end)

AddEventHandler('chat:addMessage', function(message)
    SendNUIMessage({
        type = 'ON_MESSAGE',
        message = message
    })
end)

AddEventHandler('chat:addSuggestion', function(name, help, params)
    SendNUIMessage({
        type = 'ON_SUGGESTION_ADD',
        suggestion = {
            name = name,
            help = help,
            params = params or nil
        }
    })
end)

AddEventHandler('chat:addSuggestions', function(suggestions)
    for _, suggestion in ipairs(suggestions) do
        SendNUIMessage({
            type = 'ON_SUGGESTION_ADD',
            suggestion = suggestion
        })
    end
end)

AddEventHandler('chat:removeSuggestion', function(name)
    SendNUIMessage({
        type = 'ON_SUGGESTION_REMOVE',
        name = name
    })
end)

RegisterNetEvent('chat:resetSuggestions')
AddEventHandler('chat:resetSuggestions', function()
    SendNUIMessage({
        type = 'ON_COMMANDS_RESET'
    })
end)

AddEventHandler('chat:addTemplate', function(id, html)
    SendNUIMessage({
        type = 'ON_TEMPLATE_ADD',
        template = {
            id = id,
            html = html
        }
    })
end)

AddEventHandler('chat:client:ClearChat', function(name)
    SendNUIMessage({
        type = 'ON_CLEAR'
    })
end)

RegisterNUICallback('chatResult', function(data, cb)
    chatInputActive = false
    SetNuiFocus(false)
    TriggerServerEvent('madd_chat:server:setTypingStatus', nil)

    if not data.canceled then
        local id = PlayerId()

        local r, g, b = 0, 0x99, 255

        if data.message:sub(1, 1) == '/' then
            ExecuteCommand(data.message:sub(2))
        else
            TriggerServerEvent('_chat:messageEntered', GetPlayerName(id), { r, g, b }, data.message)
        end
    end

    cb('ok')
end)

local function refreshCommands()
    if GetRegisteredCommands then
        local registeredCommands = GetRegisteredCommands()

        local suggestions = {}

        for _, command in ipairs(registeredCommands) do
            if IsAceAllowed(('command.%s'):format(command.name)) then
                table.insert(suggestions, {
                    name = '/' .. command.name,
                    help = ''
                })
            end
        end

        TriggerEvent('chat:addSuggestions', suggestions)
    end
end

local function refreshThemes()
    local themes = {}

    for resIdx = 0, GetNumResources() - 1 do
        local resource = GetResourceByFindIndex(resIdx)

        if GetResourceState(resource) == 'started' then
            local numThemes = GetNumResourceMetadata(resource, 'chat_theme')

            if numThemes > 0 then
                local themeName = GetResourceMetadata(resource, 'chat_theme')
                local themeData = json.decode(GetResourceMetadata(resource, 'chat_theme_extra') or 'null')

                if themeName and themeData then
                    themeData.baseUrl = 'nui://' .. resource .. '/'
                    themes[themeName] = themeData
                end
            end
        end
    end

    SendNUIMessage({
        type = 'ON_UPDATE_THEMES',
        themes = themes
    })
end

AddEventHandler('onClientResourceStart', function(resName)
    if resName ~= GetCurrentResourceName() then return end
    Wait(500)

    refreshCommands()
    refreshThemes()
end)

AddEventHandler('onClientResourceStop', function(resName)
    if resName ~= GetCurrentResourceName() then return end
    Wait(500)

    refreshCommands()
    refreshThemes()
end)

RegisterNUICallback('loaded', function(data, cb)
    TriggerServerEvent('chat:init');

    refreshCommands()
    refreshThemes()

    chatLoaded = true

    cb('ok')
end)

local CHAT_HIDE_STATES = {
    SHOW_WHEN_ACTIVE = 0,
    ALWAYS_SHOW = 1,
    ALWAYS_HIDE = 2
}

local kvpEntry = GetResourceKvpString('hideState')
local chatHideState = kvpEntry and tonumber(kvpEntry) or CHAT_HIDE_STATES.SHOW_WHEN_ACTIVE
local isFirstHide = true

Citizen.CreateThread(function()
    SetTextChatEnabled(false)
    SetNuiFocus(false)

    local lastChatHideState = -1
    local origChatHideState = -1

    while true do
        Wait(0)

        if not chatInputActive then
            if IsControlPressed(0, `INPUT_MP_TEXT_CHAT_ALL`) --[[ INPUT_MP_TEXT_CHAT_ALL ]] then
                chatInputActive = true
                chatInputActivating = true
                SendNUIMessage({
                    type = 'ON_OPEN'
                })
            end
        end

        if chatInputActivating then
            if not IsControlPressed(0, `INPUT_MP_TEXT_CHAT_ALL`) then
                SetNuiFocus(true)

                chatInputActivating = false
            end
        end

        if chatLoaded then
            local forceHide = IsScreenFadedOut() or IsPauseMenuActive()
            local wasForceHide = false

            if chatHideState ~= CHAT_HIDE_STATES.ALWAYS_HIDE then
                if forceHide then
                    origChatHideState = chatHideState
                    chatHideState = CHAT_HIDE_STATES.ALWAYS_HIDE
                end
            elseif not forceHide and origChatHideState ~= -1 then
                chatHideState = origChatHideState
                origChatHideState = -1
                wasForceHide = true
            end

            if chatHideState ~= lastChatHideState then
                lastChatHideState = chatHideState

                SendNUIMessage({
                    type = 'ON_SCREEN_STATE_CHANGE',
                    hideState = chatHideState,
                    fromUserInteraction = not forceHide and not isFirstHide and not wasForceHide
                })

                isFirstHide = false
            end
        end
    end
end)

Citizen.CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/cclear', 'Clear the chat (just for you)', {})
    TriggerEvent('chat:addSuggestion', '/me', "to describe your character's actions in the third person",
        { { name = "Text", max_length = 50 } })
    TriggerEvent('chat:addSuggestion', '/do', "to describe an action or event that occurs in the environment",
        { { name = "Text", max_length = 50 } })
    TriggerEvent('chat:addSuggestion', '/whisper', "Allows you to send a message to a person next to you",
        { { name = "Text", max_length = 50 } })
end)

RegisterNetEvent('madd_chat:client:sendWhisper', function(netid, message)
    if not NetworkDoesEntityExistWithNetworkId(netid) then return end
    local ped = NetworkGetEntityFromNetworkId(netid)
    local endTime = GetGameTimer() + 5000
    while GetGameTimer() <= endTime do
        if DoesEntityExist(ped) then
            local coords = GetEntityCoords(ped)
            Draw3DText(coords.x, coords.y, coords.z, message, 38, 62, 39, true)
        end
        Wait(1)
    end
end)

RegisterNetEvent('madd_chat:client:sendDo', function(netid, message, playerName)
    if not NetworkDoesEntityExistWithNetworkId(netid) then return end
    local ped = NetworkGetEntityFromNetworkId(netid)
    local endTime = GetGameTimer() + 5000

    if DoesEntityExist(ped) and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) < 10 then
        TriggerEvent('chat:addMessage', {
            template =
            '<div class="chat-message do"><span style="color: #0058c4">[DO] {0} : <span style="font-size: 14px; color: #e1e1e1;">{1}</span></span>',
            args = { playerName, message }
        })
    end
    while GetGameTimer() <= endTime do
        if DoesEntityExist(ped) then
            local coords = GetEntityCoords(ped)
            Draw3DText(coords.x, coords.y, coords.z + 0.7, message, 78, 100, 129, true)
        end
        Wait(1)
    end
end)

RegisterNetEvent('madd_chat:client:sendMe', function(netid, message, playerName)
    if not NetworkDoesEntityExistWithNetworkId(netid) then return end
    local ped = NetworkGetEntityFromNetworkId(netid)
    local endTime = GetGameTimer() + 5000

    if DoesEntityExist(ped) and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) < 10 then
        TriggerEvent('chat:addMessage', {
            template =
            '<div class="chat-message me"><span style="color: #c300b4">[ME] {0} : <span style="font-size: 14px; color: #e1e1e1;">{1}</span></span>',
            args = { playerName, message }
        })
    end
    while GetGameTimer() <= endTime do
        if DoesEntityExist(ped) then
            local coords = GetEntityCoords(ped)
            Draw3DText(coords.x, coords.y, coords.z + 0.5, message, 122, 74, 119, true)
        end
        Wait(1)
    end
end)

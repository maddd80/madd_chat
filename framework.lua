if Config.Framework == "VORP" then
    if IsDuplicityVersion() then
        -- serverside
        VorpCore = exports.vorp_core:GetCore()

        function GetName(src)
            local User = VorpCore.getUser(src)
            if not User then return false end
            local Character = User.getUsedCharacter
            return Character.firstname .. ' ' .. Character.lastname
        end
    end
elseif Config.Framework == "RSG" then
    if IsDuplicityVersion() then
        -- serverside
        RSGCore = exports['rsg-core']:GetCoreObject()
        function GetName(src)
            local User = RSGCore.Functions.GetPlayer(src)
            if not User then return false end
            return User.PlayerData.charinfo.firstname .. ' ' .. User.PlayerData.charinfo.lastname
        end
    else

    end
end

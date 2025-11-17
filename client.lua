local QBCore = exports['qb-core']:GetCoreObject()
local MaxDistance = 15.0 -- kaç metreye kadar duyulsun

-- Aktif müzik kaynaklarını takip
local ActiveSources = {}        -- [src] = true
local FollowThreadRunning = false

-- NUI -> Lua: Play olayı
RegisterNUICallback('onPlay', function(data, cb)
    local url = data and data.url
    local position = 0

    if data and data.position then
        position = tonumber(data.position) or 0
    end

    if url and url ~= "" then
        TriggerServerEvent('just-music-sync:server:onPlay', url, position)
    end

    cb({})
end)

-- NUI -> Lua: Stop olayı
RegisterNUICallback('onStop', function(_, cb)
    TriggerServerEvent('just-music-sync:server:onStop')
    cb({})
end)

-- Server -> Client: Belirli bir source için müzik çalmaya başla/güncelle
RegisterNetEvent('just-music-sync:client:play', function(url, position, sourceServerId)
    if not url or url == "" then return end

    local myServerId = GetPlayerServerId(PlayerId())
    local xsound = exports['xsound']
    local soundId = ("lb_music_%d"):format(sourceServerId)

    -- Benim açtığım müzikse: sadece telefondan duyacağım, xsound çalmasın
    if myServerId == sourceServerId then
        if xsound:soundExists(soundId) then
            xsound:Destroy(soundId)
        end
        return
    end

    position = tonumber(position) or 0

    -- Eski sesi sil
    if xsound:soundExists(soundId) then
        xsound:Destroy(soundId)
    end

    -- Bu source şu an benim için stream ediliyor mu?
    local playerId = GetPlayerFromServerId(sourceServerId)
    if playerId == -1 then
        -- Uzakta / loaded değil -> hiç çalma
        ActiveSources[sourceServerId] = nil
        return
    end

    local ped = GetPlayerPed(playerId)
    local pos = GetEntityCoords(ped)

    -- 3D pozisyonlu ses
    xsound:PlayUrlPos(soundId, url, 0.25, pos, true)
    xsound:setSoundDynamic(soundId, true)
    xsound:Distance(soundId, MaxDistance)
    xsound:setVolumeMax(soundId, 0.25)

    -- Pause/continue için: doğrudan verilen pozisyona sar
    xsound:setTimeStamp(soundId, position)

    -- Bu kaynağı aktif listeye ekle
    ActiveSources[sourceServerId] = true

    -- Pozisyon takip thread'i
    if not FollowThreadRunning then
        FollowThreadRunning = true

        CreateThread(function()
            while FollowThreadRunning do
                Wait(250)

                if not next(ActiveSources) then
                    FollowThreadRunning = false
                    break
                end

                local myPed = PlayerPedId()
                local myPos = GetEntityCoords(myPed)
                local xs = exports['xsound']

                for src, _ in pairs(ActiveSources) do
                    local sId = ("lb_music_%d"):format(src)

                    if not xs:soundExists(sId) then
                        ActiveSources[src] = nil
                    else
                        local pId = GetPlayerFromServerId(src)

                        if pId == -1 then
                            -- Artık stream edilmiyorsa sesi kıs
                            xs:setVolumeMax(sId, 0.0)
                        else
                            local sPed = GetPlayerPed(pId)
                            local sPos = GetEntityCoords(sPed)

                            -- Sesi kaynağın yeni konumuna taşı
                            xs:Position(sId, sPos)

                            -- Mesafeye göre volume kontrolü (isteğe bağlı)
                            local dist = #(myPos - sPos)
                            if dist > MaxDistance then
                                xs:setVolumeMax(sId, 0.0)
                            else
                                xs:setVolumeMax(sId, 0.25)
                            end
                        end
                    end
                end
            end
        end)
    end
end)

-- Server -> Client: Belirli bir source için müziği durdur
RegisterNetEvent('just-music-sync:client:stop', function(sourceServerId)
    local xsound = exports['xsound']
    local soundId = ("lb_music_%d"):format(sourceServerId)

    if xsound:soundExists(soundId) then
        xsound:Destroy(soundId)
    end

    ActiveSources[sourceServerId] = nil

    if not next(ActiveSources) then
        FollowThreadRunning = false
    end
end)

-- Oyuncu şehre girdiğinde: o anda çalan tüm kanalları çek
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    QBCore.Functions.TriggerCallback('just-music-sync:server:getCurrent', function(list)
        if not list or #list == 0 then return end

        for _, song in ipairs(list) do
            if song.url and song.src then
                TriggerEvent('just-music-sync:client:play', song.url, song.position or 0, song.src)
            end
        end
    end)
end)

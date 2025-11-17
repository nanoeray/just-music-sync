local QBCore = exports['qb-core']:GetCoreObject()

-- Çoklu kanal: her src için ayrı kayıt
local CurrentSongs = {}
-- [src] = { url = "...", startedAt = <os.time>, src = src }

-- LB-Phone'dan gelen play/pause bilgisi
RegisterNetEvent('just-music-sync:server:onPlay', function(url, position)
    local src = source
    if not url or url == "" then return end

    position = tonumber(position) or 0
    local now = os.time()

    CurrentSongs[src] = {
        url       = url,
        startedAt = now - math.floor(position), -- şarkının 0. saniyesinin gerçek zamanı
        src       = src
    }

    print(("[just-music-sync] Channel %d -> PLAY %s (pos=%.2f)"):format(src, url, position))

    -- Herkese bu kaynağın çaldığını duyur
    TriggerClientEvent('just-music-sync:client:play', -1, url, position, src)
end)

RegisterNetEvent('just-music-sync:server:onStop', function()
    local src = source
    if CurrentSongs[src] then
        print(("[just-music-sync] Channel %d -> STOP (manual)"):format(src))
        CurrentSongs[src] = nil
        TriggerClientEvent('just-music-sync:client:stop', -1, src)
    end
end)

-- Kaynak oyuncu oyundan düşerse kanalı kapat
AddEventHandler('playerDropped', function(reason)
    local src = source

    if CurrentSongs[src] then
        print(("[just-music-sync] Channel %d -> STOP (playerDropped)"):format(src))
        CurrentSongs[src] = nil
        TriggerClientEvent('just-music-sync:client:stop', -1, src)
    end
end)

-- Sonradan oyuna girenler için: tüm aktif kanalları dön
QBCore.Functions.CreateCallback('just-music-sync:server:getCurrent', function(source, cb)
    if not next(CurrentSongs) then
        cb({})
        return
    end

    local now = os.time()
    local list = {}

    for src, data in pairs(CurrentSongs) do
        local position = math.max(0, now - (data.startedAt or now))
        list[#list+1] = {
            url      = data.url,
            position = position,
            src      = src
        }
    end

    cb(list)
end)

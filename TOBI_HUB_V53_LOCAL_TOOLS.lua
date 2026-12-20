-- TOBI HUB V53 • 124 FERRAMENTAS LOCAIS
-- Add-on visual/diagnóstico: só altera a apresentação no cliente local.
-- Não causa dano, não altera outros jogadores e não contorna proteções do servidor.
local env = (getgenv and getgenv()) or _G
local createTab = env.__TOBI_CREATE_TAB
if type(createTab) ~= "function" then
    warn("[TOBI HUB V53] Execute este add-on depois que a interface principal do TOBI HUB carregar.")
    return
end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Stats = game:GetService("Stats")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local tab = createTab("TOBI HUB V53 • FERRAMENTAS")

local original = {
    fov = camera and camera.FieldOfView or 70,
    clock = Lighting.ClockTime,
    brightness = Lighting.Brightness,
    volume = SoundService.Volume,
    minZoom = player.CameraMinZoomDistance,
    maxZoom = player.CameraMaxZoomDistance,
    saturation = nil,
    contrast = nil,
    tint = nil,
    fogStart = Lighting.FogStart,
    fogEnd = Lighting.FogEnd,
    exposure = Lighting.ExposureCompensation,
    ambient = Lighting.Ambient,
    outdoor = Lighting.OutdoorAmbient,
}
local cc = Lighting:FindFirstChild("TOBI_LAB_ColorCorrection")
if not cc then
    cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "TOBI_LAB_ColorCorrection"
    cc.Parent = Lighting
    cc:SetAttribute("TOBI_LAB_CREATED", true)
end
original.saturation = cc.Saturation
original.contrast = cc.Contrast
original.tint = cc.TintColor

local function safeSet(label, fn)
    local ok, err = pcall(fn)
    if not ok then
        warn("[TOBI HUB V53] " .. label .. ": " .. tostring(err))
    end
end
local function addGroup(title, values, apply)
    tab:CreateParagraph({Title = title, Content = "Predefinições locais. Só mudam a sua tela."})
    for _, item in ipairs(values) do
        local entry = item
        tab:CreateButton({
            Name = entry[1],
            Callback = function()
                safeSet(entry[1], function() apply(entry[2]) end)
            end
        })
    end
end

-- 1–12: campo de visão da câmera.
addGroup("CÂMERA • FOV (12)", {
    {"FOV 50",50},{"FOV 55",55},{"FOV 60",60},{"FOV 65",65},
    {"FOV 70",70},{"FOV 75",75},{"FOV 80",80},{"FOV 85",85},
    {"FOV 90",90},{"FOV 100",100},{"FOV 110",110},{"FOV 120",120},
}, function(v) if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end end)

-- 13–24: horário visual.
addGroup("ILUMINAÇÃO • HORÁRIO (12)", {
    {"Madrugada 00h",0},{"Madrugada 02h",2},{"Madrugada 04h",4},
    {"Amanhecer 06h",6},{"Manhã 08h",8},{"Manhã 10h",10},
    {"Meio-dia 12h",12},{"Tarde 14h",14},{"Tarde 16h",16},
    {"Pôr do sol 18h",18},{"Noite 20h",20},{"Noite 22h",22},
}, function(v) Lighting.ClockTime = v end)

-- 25–34: brilho.
addGroup("ILUMINAÇÃO • BRILHO (10)", {
    {"Brilho 0.5",0.5},{"Brilho 1",1},{"Brilho 1.5",1.5},{"Brilho 2",2},
    {"Brilho 2.5",2.5},{"Brilho 3",3},{"Brilho 3.5",3.5},
    {"Brilho 4",4},{"Brilho 4.5",4.5},{"Brilho 5",5},
}, function(v) Lighting.Brightness = v end)

-- 35–44: volume global local.
addGroup("ÁUDIO • VOLUME (10)", {
    {"Volume 0%",0},{"Volume 10%",0.1},{"Volume 20%",0.2},
    {"Volume 30%",0.3},{"Volume 40%",0.4},{"Volume 50%",0.5},
    {"Volume 60%",0.6},{"Volume 70%",0.7},{"Volume 85%",0.85},
    {"Volume 100%",1},
}, function(v) SoundService.Volume = v end)

-- 45–54: zoom máximo da câmera.
addGroup("CÂMERA • ZOOM MÁXIMO (10)", {
    {"Zoom 20",20},{"Zoom 30",30},{"Zoom 40",40},{"Zoom 50",50},
    {"Zoom 60",60},{"Zoom 80",80},{"Zoom 100",100},{"Zoom 120",120},
    {"Zoom 150",150},{"Zoom 200",200},
}, function(v)
    player.CameraMinZoomDistance = math.min(0.5, v)
    player.CameraMaxZoomDistance = v
end)

-- 55–64: saturação.
addGroup("VISUAL • SATURAÇÃO (10)", {
    {"Saturação -1.0",-1},{"Saturação -0.8",-0.8},{"Saturação -0.6",-0.6},
    {"Saturação -0.4",-0.4},{"Saturação -0.2",-0.2},{"Saturação 0",0},
    {"Saturação 0.2",0.2},{"Saturação 0.4",0.4},{"Saturação 0.7",0.7},
    {"Saturação 1.0",1},
}, function(v) cc.Saturation = v end)

-- 65–74: contraste.
addGroup("VISUAL • CONTRASTE (10)", {
    {"Contraste -0.5",-0.5},{"Contraste -0.4",-0.4},{"Contraste -0.3",-0.3},
    {"Contraste -0.2",-0.2},{"Contraste -0.1",-0.1},{"Contraste 0",0},
    {"Contraste 0.1",0.1},{"Contraste 0.2",0.2},{"Contraste 0.3",0.3},
    {"Contraste 0.5",0.5},
}, function(v) cc.Contrast = v end)

-- 75–84: neblina.
addGroup("AMBIENTE • NEBLINA (10)", {
    {"Neblina 100",100},{"Neblina 250",250},{"Neblina 500",500},
    {"Neblina 750",750},{"Neblina 1000",1000},{"Neblina 1500",1500},
    {"Neblina 2000",2000},{"Neblina 3000",3000},{"Neblina 5000",5000},
    {"Neblina desativada",100000},
}, function(v) Lighting.FogStart = 0; Lighting.FogEnd = v end)

-- 85–94: exposição.
addGroup("VISUAL • EXPOSIÇÃO (10)", {
    {"Exposição -2",-2},{"Exposição -1.5",-1.5},{"Exposição -1",-1},
    {"Exposição -0.5",-0.5},{"Exposição 0",0},{"Exposição 0.25",0.25},
    {"Exposição 0.5",0.5},{"Exposição 0.75",0.75},
    {"Exposição 1",1},{"Exposição 2",2},
}, function(v) Lighting.ExposureCompensation = v end)

-- 95–104: tonalidades.
addGroup("VISUAL • TONALIDADES (10)", {
    {"Tom branco",{255,255,255}},{"Tom vermelho",{255,110,110}},
    {"Tom azul",{110,160,255}},{"Tom verde",{120,255,150}},
    {"Tom roxo",{190,130,255}},{"Tom amarelo",{255,230,120}},
    {"Tom ciano",{110,240,255}},{"Tom rosa",{255,145,205}},
    {"Tom laranja",{255,170,100}},{"Tom cinza",{190,190,190}},
}, function(v) cc.TintColor = Color3.fromRGB(v[1],v[2],v[3]) end)

-- 105–114: cores do ambiente.
addGroup("AMBIENTE • CORES (10)", {
    {"Ambiente neutro",{128,128,128}},{"Ambiente escuro",{35,35,45}},
    {"Ambiente vermelho",{110,35,40}},{"Ambiente azul",{35,65,120}},
    {"Ambiente verde",{40,100,60}},{"Ambiente roxo",{85,45,120}},
    {"Ambiente dourado",{130,105,55}},{"Ambiente ciano",{40,105,115}},
    {"Ambiente rosa",{120,65,90}},{"Ambiente claro",{220,220,220}},
}, function(v)
    local color = Color3.fromRGB(v[1],v[2],v[3])
    Lighting.Ambient = color
    Lighting.OutdoorAmbient = color
end)

tab:CreateParagraph({
    Title = "DIAGNÓSTICO LOCAL",
    Content = "Ferramentas de leitura do cliente. Não enviam dados para servidores externos."
})
local function notify(title, message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title, Text = tostring(message), Duration = 5
        })
    end)
end
local function copyValue(label, value)
    local textValue = tostring(value)
    local copied = false
    pcall(function()
        local fn = setclipboard or toclipboard
        if type(fn) == "function" then fn(textValue); copied = true end
    end)
    notify("TOBI HUB V53", copied and (label .. " copiado.") or (label .. ": " .. textValue))
end

tab:CreateButton({Name="Copiar PlaceId", Callback=function() copyValue("PlaceId", game.PlaceId) end})
tab:CreateButton({Name="Copiar JobId", Callback=function() copyValue("JobId", game.JobId) end})
tab:CreateButton({Name="Ver quantidade de jogadores", Callback=function() notify("TOBI HUB V53", #Players:GetPlayers() .. " jogador(es) nesta sessão.") end})
tab:CreateButton({Name="Ver memória do cliente", Callback=function()
    local ok, value = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
    notify("TOBI HUB V53", ok and (string.format("%.1f MB", value)) or "Métrica indisponível neste cliente.")
end})
tab:CreateButton({Name="Ver nome da experiência", Callback=function() notify("TOBI HUB V53", game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name) end})
tab:CreateButton({Name="Restaurar câmera", Callback=function()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = original.fov end
    player.CameraMinZoomDistance = original.minZoom
    player.CameraMaxZoomDistance = original.maxZoom
    notify("TOBI HUB V53", "Câmera restaurada.")
end})
tab:CreateButton({Name="Restaurar iluminação", Callback=function()
    Lighting.ClockTime = original.clock
    Lighting.Brightness = original.brightness
    Lighting.FogStart = original.fogStart
    Lighting.FogEnd = original.fogEnd
    Lighting.ExposureCompensation = original.exposure
    Lighting.Ambient = original.ambient
    Lighting.OutdoorAmbient = original.outdoor
    notify("TOBI HUB V53", "Iluminação restaurada.")
end})
tab:CreateButton({Name="Restaurar áudio", Callback=function()
    SoundService.Volume = original.volume
    notify("TOBI HUB V53", "Volume restaurado.")
end})
tab:CreateButton({Name="Restaurar filtros visuais", Callback=function()
    cc.Saturation = original.saturation
    cc.Contrast = original.contrast
    cc.TintColor = original.tint
    notify("TOBI HUB V53", "Filtros restaurados.")
end})
tab:CreateButton({Name="RESTAURAR TUDO", Callback=function()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = original.fov end
    Lighting.ClockTime = original.clock
    Lighting.Brightness = original.brightness
    Lighting.FogStart = original.fogStart
    Lighting.FogEnd = original.fogEnd
    Lighting.ExposureCompensation = original.exposure
    Lighting.Ambient = original.ambient
    Lighting.OutdoorAmbient = original.outdoor
    SoundService.Volume = original.volume
    player.CameraMinZoomDistance = original.minZoom
    player.CameraMaxZoomDistance = original.maxZoom
    cc.Saturation = original.saturation
    cc.Contrast = original.contrast
    cc.TintColor = original.tint
    notify("TOBI HUB V53", "Todas as opções locais foram restauradas.")
end})

tab:CreateParagraph({
    Title = "CONTAGEM",
    Content = "114 predefinições locais + 10 ferramentas de diagnóstico/restauração. Total: 124 ações."
})

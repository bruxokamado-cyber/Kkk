-- TOBI HUB | CODENAME-REDUX V59
-- Modulo visual leve: FOV e desempenho local. Nao altera combate, stamina,
-- velocidade, objetivos, coleta ou dados de outros jogadores.
local BASE = "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/main/TOBI_HUB_V58_REORGANIZADO.lua"
local function fetch(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    assert(ok and type(body) == "string" and #body > 100, "Nao foi possivel baixar a base V58.")
    return body
end
local function run(src)
    assert(type(loadstring) == "function", "Este ambiente nao oferece loadstring.")
    local fn, err = loadstring(src)
    assert(type(fn) == "function", tostring(err))
    return fn()
end
local ok, err = pcall(function()
    run(fetch(BASE))
    local G = (getgenv and getgenv()) or _G
    local ready = false
    for _ = 1, 100 do
        if type(G.__TOBI_CREATE_TAB) == "function" then ready = true break end
        task.wait(0.2)
    end
    assert(ready, "A interface Tobi Hub nao iniciou.")
    if G.__TOBI_REDUX_V59_LOADED then return end

    local Players = game:GetService("Players")
    local Lighting = game:GetService("Lighting")
    local LocalPlayer = Players.LocalPlayer
    local page = G.__TOBI_CREATE_TAB("REDUX • VISUAL")
    local camera = workspace.CurrentCamera
    local originalFov = camera and camera.FieldOfView or 70
    local savedQuality
    local savedEffects = {}
    local lightMode = false

    page:CreateParagraph({
        Title = "TOBI HUB • CODENAME-REDUX V59",
        Content = "Modulo leve de ajustes locais. FOV e qualidade visual sao configuracoes da sua camera/dispositivo. Nao inclui mira automatica nem alteracoes no estado do jogo."
    })
    page:CreateInput({
        Name = "FOV da camera (50 a 100)",
        PlaceholderText = "Ex.: 80",
        RemoveTextAfterFocusLost = false,
        Callback = function(value)
            local n = tonumber(value)
            if not n or n < 50 or n > 100 then
                pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI REDUX", Text="Use um valor entre 50 e 100.", Duration=3}) end)
                return
            end
            local cam = workspace.CurrentCamera
            if cam then cam.FieldOfView = n end
        end
    })
    page:CreateButton({
        Name = "⚡ MODO LEVE: ativar / desativar",
        Callback = function()
            lightMode = not lightMode
            if lightMode then
                pcall(function()
                    savedQuality = settings().Rendering.QualityLevel
                    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                end)
                for _, obj in ipairs(Lighting:GetDescendants()) do
                    if obj:IsA("PostEffect") then
                        savedEffects[obj] = obj.Enabled
                        obj.Enabled = false
                    end
                end
            else
                pcall(function()
                    if savedQuality then settings().Rendering.QualityLevel = savedQuality end
                end)
                for obj, wasEnabled in pairs(savedEffects) do
                    if obj and obj.Parent then obj.Enabled = wasEnabled end
                end
                savedEffects = {}
            end
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI REDUX", Text=lightMode and "Modo leve ativado." or "Modo leve desativado.", Duration=3})
            end)
        end
    })
    page:CreateButton({
        Name = "↩ Restaurar FOV original",
        Callback = function()
            local cam = workspace.CurrentCamera
            if cam then cam.FieldOfView = originalFov end
        end
    })
    G.__TOBI_REDUX_V59_LOADED = true
end)
if not ok then
    warn("[TOBI REDUX V59] " .. tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI REDUX V59", Text=tostring(err):sub(1, 140), Duration=5})
    end)
end

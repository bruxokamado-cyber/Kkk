-- TOBI HUB V55 + INFINITE YIELD 6.5
-- Loader de integração: mantém o V55 original e adiciona o mecanismo oficial do IY.
-- Infinite Yield: EdgeIY/infiniteyield | MIT License | Copyright (c) 2026 EdgeIY
-- Os comandos continuam sujeitos ao jogo, permissões e funções suportadas pelo executor.

local BASE_URL = "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/main/TOBI_HUB_V55_INTEGRADO.lua"
local IY_URL = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"

local function fetch(url)
    local ok, result = pcall(function()
        return game:HttpGet(url)
    end)
    assert(ok and type(result) == "string" and #result > 100, "Falha ao baixar: " .. url)
    return result
end

local function compileAndRun(source, label)
    assert(type(loadstring) == "function", "Executor sem suporte a loadstring.")
    local fn, err = loadstring(source)
    assert(type(fn) == "function", label .. ": " .. tostring(err))
    return fn()
end

local ok, err = pcall(function()
    -- 1) Carrega o Tobi Hub V55 original, sem substituir a interface.
    compileAndRun(fetch(BASE_URL), "TOBI HUB V55")

    -- Aguarda a interface principal registrar o criador de abas.
    local G = (getgenv and getgenv()) or _G
    local ready = false
    for _ = 1, 100 do
        if type(G.__TOBI_CREATE_TAB) == "function" then
            ready = true
            break
        end
        task.wait(0.25)
    end
    assert(ready, "A interface do Tobi Hub não ficou pronta.")

    -- 2) Carrega o código-fonte oficial do Infinite Yield.
    if not G.__TOBI_IY_V55_LOADED then
        compileAndRun(fetch(IY_URL), "INFINITE YIELD 6.5")
        G.__TOBI_IY_V55_LOADED = true
    end

    -- Aguarda o registro das funções globais do IY.
    for _ = 1, 80 do
        if type(execCmd) == "function" and type(CMDs) == "table" then break end
        task.wait(0.25)
    end
    assert(type(execCmd) == "function", "O mecanismo de comandos do IY não iniciou.")

    -- 3) Cria a área de comandos dentro da própria interface Tobi.
    local page = G.__TOBI_CREATE_TAB("INFINITE YIELD")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local commandText = ""
    local searchInfo

    page:CreateParagraph({
        Title = "TOBI HUB • INFINITE YIELD 6.5",
        Content = "Comandos do Infinite Yield disponíveis nesta aba. Digite o comando e seus argumentos. A disponibilidade depende do jogo e do executor. Comandos catalogados: " .. tostring(type(CMDs) == "table" and #CMDs or 0) .. "."
    })

    page:CreateInput({
        Name = "Comando + argumentos",
        PlaceholderText = "Ex.: speed 32 | fly | esp",
        RemoveTextAfterFocusLost = false,
        Callback = function(value)
            commandText = tostring(value or "")
        end
    })

    page:CreateButton({
        Name = "▶ EXECUTAR COMANDO IY",
        Callback = function()
            local cmd = tostring(commandText):match("^%s*(.-)%s*$")
            if cmd == "" then
                pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI HUB",Text="Digite um comando primeiro.",Duration=3}) end)
                return
            end
            local first = cmd:match("^(%S+)")
            if type(findCmd) == "function" and not findCmd(first) then
                pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title="INFINITE YIELD",Text="Comando não encontrado: "..tostring(first),Duration=3}) end)
                return
            end
            execCmd(cmd, LocalPlayer, true)
        end
    })

    searchInfo = page:CreateParagraph({
        Title = "PESQUISAR COMANDOS",
        Content = "Digite parte do nome ou da descrição no campo de busca."
    })

    page:CreateInput({
        Name = "Buscar comando do IY",
        PlaceholderText = "Ex.: fly, speed, chat, player...",
        RemoveTextAfterFocusLost = false,
        Callback = function(value)
            local query = tostring(value or ""):lower()
            local matches = {}
            if type(CMDs) == "table" then
                for _, item in ipairs(CMDs) do
                    local name = tostring(item.NAME or "")
                    local desc = tostring(item.DESC or "")
                    if query == "" or name:lower():find(query, 1, true) or desc:lower():find(query, 1, true) then
                        matches[#matches + 1] = name .. " — " .. desc
                        if #matches >= 18 then break end
                    end
                end
            end
            local body = #matches == 0 and "Nenhum comando encontrado." or table.concat(matches, "\n")
            if #matches >= 18 then body = body .. "\n... refine a pesquisa para ver mais resultados." end
            pcall(function()
                if searchInfo and searchInfo.Set then searchInfo:Set("RESULTADOS DA PESQUISA", body) end
            end)
        end
    })

    page:CreateButton({
        Name = "MOSTRAR INTERFACE ORIGINAL DO IY",
        Callback = function()
            pcall(function()
                if PARENT and PARENT:IsA("ScreenGui") then PARENT.Enabled = true end
                if ScaledHolder then ScaledHolder.Visible = true end
            end)
        end
    })

    page:CreateButton({
        Name = "OCULTAR INTERFACE ORIGINAL DO IY",
        Callback = function()
            pcall(function()
                if PARENT and PARENT:IsA("ScreenGui") then PARENT.Enabled = false end
            end)
        end
    })

    -- Mantém o motor do IY ativo, mas esconde sua janela separada por padrão.
    pcall(function()
        if PARENT and PARENT:IsA("ScreenGui") then PARENT.Enabled = false end
    end)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "TOBI HUB V55",
            Text = "Infinite Yield 6.5 integrado na aba INFINITE YIELD.",
            Duration = 5
        })
    end)
end)

if not ok then
    warn("[TOBI HUB + IY] " .. tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "TOBI HUB + INFINITE YIELD",
            Text = tostring(err):sub(1, 150),
            Duration = 6
        })
    end)
end

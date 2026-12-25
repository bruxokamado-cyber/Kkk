-- TOBI HUB V60 • TOBI AI + SUB + INFINITE YIELD 6.5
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


local function replaceOnce(source, oldText, newText, label)
    local first = string.find(source, oldText, 1, true)
    assert(first, "Patch V58 não encontrou: " .. label)
    assert(not string.find(source, oldText, first + #oldText, true), "Patch V58 encontrou duplicata inesperada: " .. label)
    return string.sub(source, 1, first - 1) .. newText .. string.sub(source, first + #oldText)
end
local function patchTobiImageSystem(source)
    -- O carregador antigo falhava sem writefile/getcustomasset e ocultava o motivo.
    local a = string.find(source, "s.dl=function(url)", 1, true)
    local b = string.find(source, "\nlocal sv0", a or 1, true)
    assert(a and b and b > a, "Sistema de imagens V55 não encontrado")
    local imageLoader = [==[
s.dl=function(url)
    url=s.fu(url)
    if url=="" then return nil,"link de imagem vazio" end

    local httpOk,data=pcall(function()
        return game:HttpGet(url)
    end)
    if not httpOk or type(data)~="string" or #data<100 then
        return nil,"não foi possível baixar a imagem; confira o link e a conexão"
    end

    local b1,b2,b3,b4=data:byte(1,4)
    local ext
    if b1==137 and b2==80 and b3==78 and b4==71 then
        ext=".png"
    elseif b1==255 and b2==216 then
        ext=".jpg"
    else
        return nil,"formato inválido: use PNG ou JPG direto (link RAW)"
    end

    local assetLoader=getcustomasset or getsynasset
    if type(writefile)~="function" or type(assetLoader)~="function" then
        return nil,"este executor não oferece writefile + getcustomasset/getsynasset; use um ID Roblox válido"
    end

    local fileName="tobi_image_"..tostring(os.time()).."_"..tostring(math.floor(os.clock()*1000))..ext
    local writeOk,writeErr=pcall(writefile,fileName,data)
    if not writeOk then
        return nil,"falha ao salvar a imagem local: "..tostring(writeErr)
    end

    local assetOk,asset=pcall(assetLoader,fileName)
    if not assetOk or type(asset)~="string" or asset=="" then
        pcall(function() if type(delfile)=="function" then delfile(fileName) end end)
        return nil,"o executor baixou a imagem, mas não conseguiu registrar o asset local"
    end
    return asset
end
]==]
    source=string.sub(source,1,a-1)..imageLoader..string.sub(source,b)

    -- Essas duas referências eram inválidas: os arquivos não existem no repositório.
    source=replaceOnce(source,
        '    "87809021892899",\n    "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin6.png",\n    "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin7.png"',
        '    "87809021892899"',
        "skins 6 e 7 inexistentes"
    )
    return source
end

local function reorganizeTobiSource(source)
    local oldTabs = 'ct(tr"Movimento"),ct(tr"Visual"),ct(tr"Protecao"),ct(tr"Automacao"),ct(tr"Animacoes"),ct(tr"Suporte"),ct(tr"Config"),ct("Anti-Lag"),ct("MM2"),ct("Brookhaven"),ct("Forsaken"),ct("Blox Fruits")'
    local newTabs = 'ct("PLAYER"),ct("VISUAL"),ct("DEFESA"),ct("TELEPORT"),ct("ANIMAÇÕES"),ct("SUPORTE"),ct("CONFIGURAÇÕES"),ct("MUNDO"),ct("MUNDO • MM2"),ct("MUNDO • BROOKHAVEN"),ct("MUNDO • FORSAKEN"),ct("MUNDO • BLOX FRUITS")'
    source = replaceOnce(source, oldTabs, newTabs, "nomes das abas principais")
    source = replaceOnce(source, 'local T13=ct("Meus Scripts")', 'local T13=ct("SCRIPTS")', "aba Meus Scripts")
    source = replaceOnce(source, 'tg(T4,tr"FullBright","fb")', 'tg(T2,tr"FullBright","fb")', "FullBright para VISUAL")
    source = replaceOnce(source, 'bt(T4,tr"AntiAFK"', 'bt(T7,tr"AntiAFK"', "AntiAFK para CONFIGURAÇÕES")
    source = replaceOnce(source, 'tg(T4,tr"Walkfling","wf")', '', "remover Walkfling")
    source = replaceOnce(source, 'ip(T4,tr"FlingJogador",tr"FlingPH",fg)', '', "remover FlingJogador")
    source = replaceOnce(source, 'tg(T4,tr"TPAll","ta")', '', "remover TPAll")
    local teleportTarget = 'ip(T4,tr"IrAte",tr"IrAtePH",function(v)local x,o=pl(v),r()local y=x and x.Character:FindFirstChild(HR)if o and y then o.CFrame=y.CFrame*CFrame.new(0,0,3)end end)'
    source = replaceOnce(source, teleportTarget, '', "remover teleporte direcionado a outro jogador")
    local a = string.find(source, "local alApply=", 1, true)
    local b = string.find(source, "local mm2E={}", a or 1, true)
    assert(a and b and b > a, "Bloco Anti-Lag não encontrado")
    local block = string.sub(source, a, b - 1)
    block = block:gsub("T8,", "T2,")
    source = string.sub(source, 1, a - 1) .. block .. string.sub(source, b)
    source = replaceOnce(source, 'T8:CreateButton({\n        Name="↩ Restaurar ajustes locais de câmera e ambiente"', 'T2:CreateButton({\n        Name="↩ Restaurar ajustes locais de câmera e ambiente"', "restaurar ajustes visuais")
    source = source:gsub("TOBI HUB V49", "TOBI HUB V60")
    return source
end

local ok, err = pcall(function()
    -- 1) Carrega o Tobi Hub V55 original, sem substituir a interface.
    local originalSource = fetch(BASE_URL)
    originalSource = patchTobiImageSystem(originalSource)
    compileAndRun(reorganizeTobiSource(originalSource), "TOBI HUB V60")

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
    if not G.__TOBI_IY_V60_LOADED then
        compileAndRun(fetch(IY_URL), "INFINITE YIELD 6.5")
        G.__TOBI_IY_V60_LOADED = true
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


    -- 4) Dez utilidades locais extras, isoladas para não interromper o IY.
    local Lighting = game:GetService("Lighting")
    local RunService = game:GetService("RunService")
    local TeleportService = game:GetService("TeleportService")
    local antiAfkConnection
    local savedLighting
    local function addSafeButton(name, callback)
        page:CreateButton({
            Name = name,
            Callback = function()
                local success, message = pcall(callback)
                if not success then
                    warn("[TOBI HUB] " .. name .. ": " .. tostring(message))
                    pcall(function()
                        game:GetService("StarterGui"):SetCore("SendNotification", {
                            Title = "TOBI HUB",
                            Text = name .. " não disponível neste jogo/executor.",
                            Duration = 3
                        })
                    end)
                end
            end
        })
    end
    local function getCharacter()
        return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    end

    addSafeButton("EXTRA 01 • RESETAR PERSONAGEM", function()
        local h = getCharacter():FindFirstChildOfClass("Humanoid")
        assert(h, "Humanoid indisponível")
        h.Health = 0
    end)
    addSafeButton("EXTRA 02 • REENTRAR NO SERVIDOR", function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end)
    page:CreateToggle({
        Name = "EXTRA 03 • ANTI-AFK",
        CurrentValue = false,
        Callback = function(enabled)
            if enabled then
                if not antiAfkConnection then
                    local VirtualUser = game:GetService("VirtualUser")
                    antiAfkConnection = LocalPlayer.Idled:Connect(function()
                        pcall(function()
                            VirtualUser:CaptureController()
                            VirtualUser:ClickButton2(Vector2.new(0, 0))
                        end)
                    end)
                end
            elseif antiAfkConnection then
                antiAfkConnection:Disconnect()
                antiAfkConnection = nil
            end
        end
    })
    page:CreateToggle({
        Name = "EXTRA 04 • FULLBRIGHT",
        CurrentValue = false,
        Callback = function(enabled)
            if enabled then
                if not savedLighting then
                    savedLighting = {
                        Brightness = Lighting.Brightness,
                        ClockTime = Lighting.ClockTime,
                        FogEnd = Lighting.FogEnd,
                        GlobalShadows = Lighting.GlobalShadows,
                        Ambient = Lighting.Ambient,
                        OutdoorAmbient = Lighting.OutdoorAmbient
                    }
                end
                Lighting.Brightness = 3
                Lighting.ClockTime = 14
                Lighting.FogEnd = 100000
                Lighting.GlobalShadows = false
                Lighting.Ambient = Color3.new(1, 1, 1)
                Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            elseif savedLighting then
                for key, value in pairs(savedLighting) do Lighting[key] = value end
                savedLighting = nil
            end
        end
    })
    addSafeButton("EXTRA 05 • RESTAURAR ILUMINAÇÃO", function()
        assert(savedLighting, "Ative o Fullbright primeiro")
        for key, value in pairs(savedLighting) do Lighting[key] = value end
        savedLighting = nil
    end)
    addSafeButton("EXTRA 06 • GRÁFICOS LEVES", function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    addSafeButton("EXTRA 07 • VELOCIDADE NORMAL", function()
        local h = getCharacter():FindFirstChildOfClass("Humanoid")
        assert(h, "Humanoid indisponível")
        h.WalkSpeed = 16
    end)
    addSafeButton("EXTRA 08 • VELOCIDADE 32", function()
        local h = getCharacter():FindFirstChildOfClass("Humanoid")
        assert(h, "Humanoid indisponível")
        h.WalkSpeed = 32
    end)
    addSafeButton("EXTRA 09 • PULO NORMAL", function()
        local h = getCharacter():FindFirstChildOfClass("Humanoid")
        assert(h, "Humanoid indisponível")
        h.UseJumpPower = true
        h.JumpPower = 50
    end)
    addSafeButton("EXTRA 10 • SENTAR", function()
        local h = getCharacter():FindFirstChildOfClass("Humanoid")
        assert(h, "Humanoid indisponível")
        h.Sit = true
    end)


    -- V56: 100 atalhos de comandos do IY, catálogo pesquisável e chat.
    local actionPage = G.__TOBI_CREATE_TAB("IY • 100 AÇÕES")
    local actionArgs = ""
    actionPage:CreateParagraph({
        Title = "100 ATALHOS DO INFINITE YIELD",
        Content = "Cada botão executa o comando correspondente. Preencha argumentos quando necessário. Os 478+ comandos catalogados continuam acessíveis pela busca e pelo comando /iy no chat."
    })
    actionPage:CreateInput({
        Name = "Argumentos para o comando selecionado",
        PlaceholderText = "Ex.: 32 | nome do jogador | valor...",
        RemoveTextAfterFocusLost = false,
        Callback = function(v) actionArgs = tostring(v or "") end
    })
    local addedIYActions = 0
    if type(CMDs) == "table" then
        for index, item in ipairs(CMDs) do
            if addedIYActions >= 100 then break end
            local label = tostring(item.NAME or "")
            local commandName = label:match("^([^%s/]+)")
            if commandName and commandName ~= "" then
                addedIYActions = addedIYActions + 1
                local capturedName = commandName
                local capturedLabel = label
                actionPage:CreateButton({
                    Name = string.format("%02d • %s", addedIYActions, capturedLabel),
                    Callback = function()
                        local fullCommand = capturedName
                        local args = tostring(actionArgs or ""):match("^%s*(.-)%s*$")
                        if args ~= "" then fullCommand = fullCommand .. " " .. args end
                        local success, commandError = pcall(function()
                            execCmd(fullCommand, LocalPlayer, true)
                        end)
                        if not success then warn("[TOBI V56/IY] " .. tostring(commandError)) end
                    end
                })
            end
        end
    end
    actionPage:CreateParagraph({
        Title = "TOGGLES DO INFINITE YIELD",
        Content = "Estes comandos possuem ações explícitas para ligar e desligar. Os comandos de ação única permanecem como botões."
    })
    local function addIYToggle(label, onCommand, offCommand)
        actionPage:CreateToggle({
            Name = label,
            CurrentValue = false,
            Callback = function(enabled)
                local command = enabled and onCommand or offCommand
                local okToggle, errToggle = pcall(function()
                    execCmd(command, LocalPlayer, true)
                end)
                if not okToggle then warn("[TOBI V56/IY TOGGLE] " .. tostring(errToggle)) end
            end
        })
    end
    addIYToggle("IY • NOCLIP", "noclip", "clip")
    addIYToggle("IY • FLY", "fly", "unfly")
    addIYToggle("IY • VEHICLE FLY", "vehiclefly", "unvehiclefly")
    addIYToggle("IY • FLOAT", "float", "unfloat")
    addIYToggle("IY • SWIM", "swim", "unswim")
    addIYToggle("IY • ESP", "esp", "noesp")
    addIYToggle("IY • INFINITE JUMP", "infinitejump", "uninfinitejump")
    addIYToggle("IY • SPIN", "spin", "unspin")
    actionPage:CreateParagraph({
        Title = "CATÁLOGO COMPLETO",
        Content = tostring(type(CMDs) == "table" and #CMDs or 0) .. " entradas listadas pelo IY. Use a aba INFINITE YIELD para pesquisar qualquer nome/descrição ou digite /iy comando argumentos no chat."
    })

    -- Painel SUB: a chave Gemini fica no Worker, nunca dentro do script.
    local AI_URL = "https://tobiai.bruxokamado.workers.dev"
    local previousInteractionId
    local HttpService = game:GetService("HttpService")
    local function parseTobiResponse(raw)
        local decoded
        local parsed = pcall(function() decoded = HttpService:JSONDecode(raw) end)
        if parsed and type(decoded) == "table" then
            if decoded.interactionId then previousInteractionId = tostring(decoded.interactionId) end
            return tostring(decoded.text or decoded.reply or decoded.response or decoded.answer or decoded.output or decoded.error or raw)
        end
        return raw
    end
    local subGui, subOutput, subInput, subSend
    local function createSubPanel()
        if subGui and subGui.Parent then return end
        local parent
        pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not parent then parent = LocalPlayer:WaitForChild("PlayerGui") end
        subGui = Instance.new("ScreenGui")
        subGui.Name = "TobiSubAIPanel"
        subGui.ResetOnSpawn = false
        subGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        subGui.Parent = parent

        local frame = Instance.new("Frame")
        frame.Name = "Main"
        frame.Size = UDim2.new(0.88, 0, 0, 340)
        frame.Position = UDim2.new(0.06, 0, 0.28, 0)
        frame.BackgroundColor3 = Color3.fromRGB(22, 17, 22)
        frame.BorderSizePixel = 0
        frame.Parent = subGui

        -- V60: escala moderada para o painel SUB em telas menores.
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(390, 800)
        local panelScale = Instance.new("UIScale")
        panelScale.Scale = math.clamp(math.min(viewport.X / 420, viewport.Y / 760), 0.82, 0.94)
        panelScale.Parent = frame
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(155, 35, 55)
        stroke.Thickness = 1.5

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -48, 0, 38)
        title.Position = UDim2.new(0, 12, 0, 4)
        title.BackgroundTransparency = 1
        title.Font = Enum.Font.GothamBold
        title.TextSize = 17
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextColor3 = Color3.fromRGB(255, 255, 255)
        title.Text = "TOBI SUB • IA"
        title.Parent = frame

        -- V60: arrastar o painel pelo cabeçalho com mouse ou toque.
        local UserInputService = game:GetService("UserInputService")
        local dragging, dragInput, dragStart, startPosition
        title.Active = true
        title.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPosition = frame.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)
        title.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(
                    startPosition.X.Scale, startPosition.X.Offset + delta.X,
                    startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
                )
            end
        end)

        local close = Instance.new("TextButton")
        close.Size = UDim2.fromOffset(32, 30)
        close.Position = UDim2.new(1, -38, 0, 7)
        close.Text = "×"
        close.Font = Enum.Font.GothamBold
        close.TextSize = 22
        close.TextColor3 = Color3.new(1, 1, 1)
        close.BackgroundColor3 = Color3.fromRGB(120, 25, 40)
        close.Parent = frame
        Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
        close.MouseButton1Click:Connect(function() subGui.Enabled = false end)

        subOutput = Instance.new("TextLabel")
        subOutput.Size = UDim2.new(1, -24, 0, 190)
        subOutput.Position = UDim2.new(0, 12, 0, 48)
        subOutput.BackgroundColor3 = Color3.fromRGB(34, 28, 35)
        subOutput.TextColor3 = Color3.fromRGB(240, 235, 240)
        subOutput.Font = Enum.Font.Gotham
        subOutput.TextSize = 13
        subOutput.TextWrapped = true
        subOutput.TextXAlignment = Enum.TextXAlignment.Left
        subOutput.TextYAlignment = Enum.TextYAlignment.Top
        subOutput.Text = "Olá! Sou o Tobi SUB. Pergunte sobre scripts, programação, ideias e dúvidas."
        subOutput.Parent = frame
        Instance.new("UICorner", subOutput).CornerRadius = UDim.new(0, 9)

        subInput = Instance.new("TextBox")
        subInput.Size = UDim2.new(1, -24, 0, 38)
        subInput.Position = UDim2.new(0, 12, 0, 246)
        subInput.BackgroundColor3 = Color3.fromRGB(44, 36, 45)
        subInput.TextColor3 = Color3.new(1, 1, 1)
        subInput.PlaceholderColor3 = Color3.fromRGB(185, 175, 185)
        subInput.PlaceholderText = "Digite sua pergunta..."
        subInput.ClearTextOnFocus = false
        subInput.Font = Enum.Font.Gotham
        subInput.TextSize = 14
        subInput.Text = ""
        subInput.Parent = frame
        Instance.new("UICorner", subInput).CornerRadius = UDim.new(0, 9)

        subSend = Instance.new("TextButton")
        subSend.Size = UDim2.new(1, -24, 0, 38)
        subSend.Position = UDim2.new(0, 12, 0, 292)
        subSend.BackgroundColor3 = Color3.fromRGB(135, 25, 45)
        subSend.TextColor3 = Color3.new(1, 1, 1)
        subSend.Font = Enum.Font.GothamBold
        subSend.TextSize = 14
        subSend.Text = "ENVIAR PARA TOBI SUB"
        subSend.Parent = frame
        Instance.new("UICorner", subSend).CornerRadius = UDim.new(0, 9)

        local function askSub()
            local question = tostring(subInput.Text or ""):match("^%s*(.-)%s*$")
            if question == "" then return end
            subSend.Active = false
            subSend.Text = "PENSANDO..."
            subOutput.Text = "Tobi SUB está processando sua pergunta..."
            task.spawn(function()
                local okAI, answer = pcall(function()
                    local payload = { message = question }
                    if previousInteractionId then payload.previousInteractionId = previousInteractionId end
                    local body = HttpService:JSONEncode(payload)
                    local req = (syn and syn.request) or (http and http.request) or request or http_request
                    local response
                    if type(req) == "function" then
                        response = req({
                            Url = AI_URL,
                            Method = "POST",
                            Headers = { ["Content-Type"] = "application/json" },
                            Body = body
                        })
                        assert(response, "O Worker não respondeu.")
                        local status = tonumber(response.StatusCode or response.Status or 200)
                        assert(status >= 200 and status < 300, "Erro HTTP " .. tostring(status))
                        local raw = tostring(response.Body or response.body or "")
                        return parseTobiResponse(raw)
                    end
                    local raw = HttpService:PostAsync(AI_URL, body, Enum.HttpContentType.ApplicationJson, false)
                    return parseTobiResponse(raw)
                end)
                if subOutput and subOutput.Parent then
                    subOutput.Text = okAI and tostring(answer) or ("Não consegui conectar à IA: " .. tostring(answer) .. "\nVerifique se o Worker tobiai está ativo e configurado com GEMINI_API_KEY.")
                end
                if subSend and subSend.Parent then
                    subSend.Active = true
                    subSend.Text = "ENVIAR PARA TOBI SUB"
                end
            end)
        end
        subSend.MouseButton1Click:Connect(askSub)
        subInput.FocusLost:Connect(function(enterPressed)
            if enterPressed then askSub() end
        end)
    end
    G.__TOBI_SUB_OPEN = function()
        createSubPanel()
        if subGui then subGui.Enabled = true end
    end


    -- Aba TOBI AI: conversa com o Worker Gemini, mantendo o contexto entre mensagens.
    local aiPage = G.__TOBI_CREATE_TAB("TOBI AI")
    local aiQuestion = ""
    local aiInfo = aiPage:CreateParagraph({
        Title = "TOBI AI • ONLINE",
        Content = "Conecte-se ao Worker Tobi AI. A chave Gemini permanece somente no servidor. Digite uma pergunta e toque em ENVIAR."
    })
    aiPage:CreateInput({
        Name = "Mensagem para Tobi AI",
        PlaceholderText = "Pergunte sobre Lua, scripts ou ideias...",
        RemoveTextAfterFocusLost = false,
        Callback = function(value) aiQuestion = tostring(value or "") end
    })
    aiPage:CreateButton({
        Name = "ENVIAR PARA TOBI AI",
        Callback = function()
            local question = tostring(aiQuestion):match("^%s*(.-)%s*$")
            if question == "" then return end
            pcall(function() if aiInfo and aiInfo.Set then aiInfo:Set("TOBI AI • PENSANDO", "Aguardando resposta...") end end)
            task.spawn(function()
                local okAI, answer = pcall(function()
                    local payload = { message = question }
                    if previousInteractionId then payload.previousInteractionId = previousInteractionId end
                    local body = HttpService:JSONEncode(payload)
                    local req = (syn and syn.request) or (http and http.request) or request or http_request
                    local raw
                    if type(req) == "function" then
                        local response = req({Url = AI_URL, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
                        assert(response, "Worker sem resposta")
                        local status = tonumber(response.StatusCode or response.Status or 200)
                        assert(status >= 200 and status < 300, "Erro HTTP " .. tostring(status))
                        raw = tostring(response.Body or response.body or "")
                    else
                        raw = HttpService:PostAsync(AI_URL, body, Enum.HttpContentType.ApplicationJson, false)
                    end
                    return parseTobiResponse(raw)
                end)
                local display = okAI and tostring(answer) or ("Falha na Tobi AI: " .. tostring(answer))
                pcall(function() if aiInfo and aiInfo.Set then aiInfo:Set(okAI and "TOBI AI • RESPOSTA" or "TOBI AI • ERRO", display) end end)
            end)
        end
    })
    aiPage:CreateButton({
        Name = "ABRIR PAINEL TOBI SUB",
        Callback = function() G.__TOBI_SUB_OPEN() end
    })
    aiPage:CreateParagraph({
        Title = "PRIVACIDADE E CONTROLE",
        Content = "A IA só recebe mensagens enviadas explicitamente. Ela não lê a tela nem envia mensagens do chat automaticamente. Revise qualquer código sugerido antes de usar."
    })

    -- Comandos de chat: /sub, /subs, /iy <comando> e /tobi <ação>.
    local function runTobiChat(textMessage)
        local msg = tostring(textMessage or ""):match("^%s*(.-)%s*$")
        local lower = msg:lower()
        if lower == "/sub" or lower == "/subs" or lower == "/sub abrir" or lower == "/subs abrir" then
            G.__TOBI_SUB_OPEN()
            return
        end
        local iyCommand = msg:match("^/iy%s+(.+)$")
        if iyCommand then
            execCmd(iyCommand, LocalPlayer, true)
            return
        end
        local tobiCommand = lower:match("^/tobi%s+(.+)$")
        if not tobiCommand then return end
        local humanoid = function()
            local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
            return char:FindFirstChildOfClass("Humanoid")
        end
        if tobiCommand == "help" then
            pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI V60 CHAT",Text="/sub | /iy comando | /tobi speed32, speed16, jump50, sit, reset, fullbright on/off, antiafk on/off, graphicslow, restorelight",Duration=7}) end)
        elseif tobiCommand == "speed32" then
            local h = humanoid(); if h then h.WalkSpeed = 32 end
        elseif tobiCommand == "speed16" then
            local h = humanoid(); if h then h.WalkSpeed = 16 end
        elseif tobiCommand == "jump50" then
            local h = humanoid(); if h then h.UseJumpPower = true; h.JumpPower = 50 end
        elseif tobiCommand == "sit" then
            local h = humanoid(); if h then h.Sit = true end
        elseif tobiCommand == "reset" then
            local h = humanoid(); if h then h.Health = 0 end
        elseif tobiCommand == "restorelight" then
            if savedLighting then
                for key, value in pairs(savedLighting) do Lighting[key] = value end
                savedLighting = nil
            end
        elseif tobiCommand == "fullbright on" then
            if not savedLighting then
                savedLighting = {Brightness=Lighting.Brightness,ClockTime=Lighting.ClockTime,FogEnd=Lighting.FogEnd,GlobalShadows=Lighting.GlobalShadows,Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient}
            end
            Lighting.Brightness=3; Lighting.ClockTime=14; Lighting.FogEnd=100000; Lighting.GlobalShadows=false
            Lighting.Ambient=Color3.new(1,1,1); Lighting.OutdoorAmbient=Color3.new(1,1,1)
        elseif tobiCommand == "fullbright off" then
            if savedLighting then for key,value in pairs(savedLighting) do Lighting[key]=value end; savedLighting=nil end
        elseif tobiCommand == "antiafk on" then
            if not antiAfkConnection then
                local vu=game:GetService("VirtualUser")
                antiAfkConnection=LocalPlayer.Idled:Connect(function() pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new(0,0)) end) end)
            end
        elseif tobiCommand == "antiafk off" then
            if antiAfkConnection then antiAfkConnection:Disconnect(); antiAfkConnection=nil end
        elseif tobiCommand == "graphicslow" then
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end
    end
    local lastChatMessage, lastChatAt = "", 0
    local function chatRouter(message)
        local msg = tostring(message or "")
        if msg == lastChatMessage and os.clock() - lastChatAt < 0.8 then return end
        lastChatMessage, lastChatAt = msg, os.clock()
        local okChat, errChat = pcall(runTobiChat, msg)
        if not okChat then warn("[TOBI V60 CHAT] " .. tostring(errChat)) end
    end
    pcall(function()
        if G.__TOBI_V60_CHAT_CONNECTION then G.__TOBI_V60_CHAT_CONNECTION:Disconnect() end
        G.__TOBI_V60_CHAT_CONNECTION = LocalPlayer.Chatted:Connect(chatRouter)
    end)
    pcall(function()
        local textChat = game:GetService("TextChatService")
        if G.__TOBI_V60_TEXTCHAT_CONNECTION then G.__TOBI_V60_TEXTCHAT_CONNECTION:Disconnect() end
        G.__TOBI_V60_TEXTCHAT_CONNECTION = textChat.MessageReceived:Connect(function(message)
            local source = message.TextSource
            if source and source.UserId == LocalPlayer.UserId then
                chatRouter(message.Text)
            end
        end)
    end)

    -- Mantém o motor do IY ativo, mas esconde sua janela separada por padrão.
    pcall(function()
        if PARENT and PARENT:IsA("ScreenGui") then PARENT.Enabled = false end
    end)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "TOBI HUB V60",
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

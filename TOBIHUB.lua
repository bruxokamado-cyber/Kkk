-- TOBI HUB • TOBIHUB.lua
-- Extensão MODELS + diagnóstico de SEGURANÇA.
-- Modelos e efeitos criados localmente; não concedem autoridade no servidor.
-- Base original V55 preservada. Não substitui nem remove a aba Proteção existente.

local BASE_URL = "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/main/TOBI_HUB_V55_INTEGRADO.lua"

local function fetch(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    assert(ok and type(body) == "string" and #body > 1000, "Não foi possível carregar a base TOBI HUB.")
    return body
end

local function run(source, label)
    assert(type(loadstring) == "function", "Este executor não oferece loadstring.")
    local fn, err = loadstring(source)
    assert(type(fn) == "function", label .. ": " .. tostring(err))
    return fn()
end

local ok, err = pcall(function()
    -- Carrega a interface e as abas originais, incluindo Proteção.
    run(fetch(BASE_URL), "TOBI HUB base")

    local G = (getgenv and getgenv()) or _G
    local ready = false
    for _ = 1, 120 do
        if type(G.__TOBI_CREATE_TAB) == "function" then ready = true break end
        task.wait(0.25)
    end
    assert(ready, "A interface principal não registrou o criador de abas.")

    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")
    local Lighting = game:GetService("Lighting")
    local player = Players.LocalPlayer

    -- Limpa uma execução anterior desta extensão, sem tocar na interface principal.
    if G.__TOBI_MODELS_CLEANUP then pcall(G.__TOBI_MODELS_CLEANUP) end

    local folder = Instance.new("Folder")
    folder.Name = "TOBI_MODELS_LOCAL"
    folder.Parent = workspace

    local connections = {}
    local activeEffects = {}
    local function track(connection)
        connections[#connections + 1] = connection
        return connection
    end

    local function makePart(parent, name, size, color, material, cf, shape)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.Color = color
        p.Material = material or Enum.Material.SmoothPlastic
        p.CFrame = cf
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        if shape then p.Shape = shape end
        p.Parent = parent
        return p
    end

    local function getRoot()
        local char = player.Character
        return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
    end

    local function clearPreview()
        for _, child in ipairs(folder:GetChildren()) do child:Destroy() end
    end

    local function spawnCar()
        clearPreview()
        local root = getRoot()
        assert(root, "Personagem ainda não carregou.")
        local model = Instance.new("Model")
        model.Name = "TOBI_CAR_PREVIEW"
        model.Parent = folder
        local base = root.CFrame * CFrame.new(0, -2.5, -11)
        local red = Color3.fromRGB(165, 18, 38)
        local black = Color3.fromRGB(18, 18, 22)
        makePart(model, "Chassis", Vector3.new(8, 0.65, 13), black, Enum.Material.Metal, base)
        makePart(model, "Body", Vector3.new(7.5, 1.5, 10), red, Enum.Material.Metal, base * CFrame.new(0, 1, 0))
        makePart(model, "Hood", Vector3.new(7.2, 0.45, 3.2), red, Enum.Material.Metal, base * CFrame.new(0, 1.95, -3.2))
        makePart(model, "Cabin", Vector3.new(5.4, 1.8, 4.2), black, Enum.Material.Glass, base * CFrame.new(0, 2.35, 1.2))
        makePart(model, "Roof", Vector3.new(5.6, 0.3, 4.4), red, Enum.Material.Metal, base * CFrame.new(0, 3.35, 1.2))
        for _, x in ipairs({-3.9, 3.9}) do
            for _, z in ipairs({-4.2, 4.2}) do
                makePart(model, "Wheel", Vector3.new(1.5, 1.5, 0.7), Color3.fromRGB(12,12,12), Enum.Material.Rubber,
                    base * CFrame.new(x, -0.15, z) * CFrame.Angles(0, 0, math.pi/2), Enum.PartType.Cylinder)
            end
        end
        makePart(model, "HeadlightL", Vector3.new(1.2,0.35,0.12), Color3.fromRGB(255,240,180), Enum.Material.Neon, base * CFrame.new(-2.3,1.3,-5.05))
        makePart(model, "HeadlightR", Vector3.new(1.2,0.35,0.12), Color3.fromRGB(255,240,180), Enum.Material.Neon, base * CFrame.new(2.3,1.3,-5.05))
        local pivot = base
        local angle = 0
        track(RunService.RenderStepped:Connect(function(dt)
            if not model.Parent then return end
            angle = (angle + dt * 0.45) % (math.pi * 2)
            model:PivotTo(pivot * CFrame.Angles(0, angle, 0))
        end))
    end

    local weaponNames = {"Desert Eagle", "AK-47", "M4A1", "MP5", "AWP", "Shotgun", "Uzi"}
    local function spawnWeapon(index)
        clearPreview()
        local root = getRoot()
        assert(root, "Personagem ainda não carregou.")
        local name = weaponNames[index]
        local model = Instance.new("Model")
        model.Name = "TOBI_PROP_" .. name:gsub("%W","")
        model.Parent = folder
        local base = root.CFrame * CFrame.new(2.5, 1.5, -7) * CFrame.Angles(0, math.rad(-25), 0)
        local metal = Color3.fromRGB(38, 39, 43)
        local red = Color3.fromRGB(160, 20, 38)
        local long = (index == 2 or index == 3 or index == 4 or index == 5)
        local length = long and 5.2 or 2.8
        makePart(model, "Receiver", Vector3.new(0.65,0.75,length), metal, Enum.Material.Metal, base)
        makePart(model, "Barrel", Vector3.new(0.22,0.22,long and 2.5 or 1.1), Color3.fromRGB(15,15,17), Enum.Material.Metal, base * CFrame.new(0,0,-length/2-0.9))
        makePart(model, "Grip", Vector3.new(0.5,1.1,0.65), red, Enum.Material.SmoothPlastic, base * CFrame.new(0,-0.8,0.35) * CFrame.Angles(math.rad(-12),0,0))
        if long then
            makePart(model, "Stock", Vector3.new(0.8,0.65,1.6), red, Enum.Material.Metal, base * CFrame.new(0,0,length/2+0.7))
            makePart(model, "Magazine", Vector3.new(0.5,1.1,0.7), metal, Enum.Material.Metal, base * CFrame.new(0,-0.85,0.1))
        else
            makePart(model, "Slide", Vector3.new(0.7,0.3,length*0.75), red, Enum.Material.Metal, base * CFrame.new(0,0.48,0))
        end
        local original = base
        local t0 = os.clock()
        track(RunService.RenderStepped:Connect(function()
            if not model.Parent then return end
            local t = os.clock()-t0
            model:PivotTo(original * CFrame.Angles(math.sin(t*1.3)*0.08, math.sin(t*0.8)*0.18, math.sin(t*1.1)*0.05))
        end))
    end

    local function kamuiVisual(enabled, mode)
        local char = player.Character
        local root = getRoot()
        if not root then return end
        if enabled then
            local sphere = Instance.new("Part")
            sphere.Name = "TOBI_KAMUI_VISUAL"
            sphere.Shape = Enum.PartType.Ball
            sphere.Size = Vector3.new(8,8,8)
            sphere.Material = Enum.Material.ForceField
            sphere.Color = Color3.fromRGB(90,20,160)
            sphere.Transparency = 0.48
            sphere.Anchored = true
            sphere.CanCollide = false
            sphere.CanTouch = false
            sphere.CanQuery = false
            sphere.Parent = folder
            activeEffects.kamuiSphere = sphere
            activeEffects.kamuiConnection = RunService.RenderStepped:Connect(function()
                if root.Parent and sphere.Parent then
                    sphere.CFrame = root.CFrame
                    sphere.Transparency = 0.35 + (math.sin(os.clock()*4)*0.12)
                end
            end)
            local cc = Instance.new("ColorCorrectionEffect")
            cc.Name = "TOBI_KAMUI_COLOR"
            cc.TintColor = Color3.fromRGB(190,145,255)
            cc.Contrast = 0.18
            cc.Saturation = -0.25
            cc.Parent = Lighting
            activeEffects.kamuiColor = cc
            if mode == "DIMENSÃO • VISUAL" then
                local blur = Instance.new("BlurEffect")
                blur.Name = "TOBI_KAMUI_BLUR"
                blur.Size = 10
                blur.Parent = Lighting
                activeEffects.kamuiBlur = blur
                TweenService:Create(blur, TweenInfo.new(0.6), {Size=3}):Play()
            end
        else
            for _, key in ipairs({"kamuiConnection","kamuiSphere","kamuiColor","kamuiBlur"}) do
                local item = activeEffects[key]
                if item then pcall(function() if item.Disconnect then item:Disconnect() else item:Destroy() end end) end
                activeEffects[key] = nil
            end
        end
    end

    local models = G.__TOBI_CREATE_TAB("MODELS")
    models:CreateParagraph({Title="TOBI HUB • MODELS", Content="Pré-visualizações 3D locais. Os protótipos abaixo são montados pelo próprio script; modelos detalhados do Blender exigem assets Roblox publicados e IDs válidos."})
    models:CreateButton({Name="🚗 CARRO • MOSTRAR MODELO 3D", Callback=spawnCar})
    for i, weaponName in ipairs(weaponNames) do
        local idx = i
        models:CreateButton({Name="🔫 MOSTRAR • "..weaponName, Callback=function() spawnWeapon(idx) end})
    end
    models:CreateButton({Name="🧹 LIMPAR PRÉ-VISUALIZAÇÃO", Callback=clearPreview})
    models:CreateToggle({Name="🌀 KAMUI • INTANGIBILIDADE VISUAL", CurrentValue=false, Callback=function(v) kamuiVisual(v, "INTANGÍVEL • VISUAL") end})
    models:CreateToggle({Name="🌀 KAMUI • DIMENSÃO VISUAL", CurrentValue=false, Callback=function(v) kamuiVisual(v, "DIMENSÃO • VISUAL") end})
    models:CreateParagraph({Title="COMPATIBILIDADE", Content="Os efeitos Kamui desta versão são visuais e locais. Não atravessam colisões do servidor, não anulam dano, não concedem invulnerabilidade e não teleportam outros jogadores."})

    -- Segurança: mantém a aba Proteção original e adiciona diagnóstico honesto.
    local security = G.__TOBI_CREATE_TAB("SEGURANÇA")
    security:CreateParagraph({Title="PROTEÇÃO ORIGINAL PRESERVADA", Content="A aba Proteção que já existe na base continua disponível. Esta área extra faz verificações locais e informa limites reais; não promete bloquear backdoors ou dano controlado pelo servidor."})
    local report = security:CreateParagraph({Title="DIAGNÓSTICO", Content="Toque em VERIFICAR para analisar o estado local do personagem."})
    security:CreateButton({Name="🛡️ VERIFICAR ESTADO LOCAL", Callback=function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local lines = {
            "Personagem: "..(char and "carregado" or "não encontrado"),
            "Humanoid: "..(hum and "encontrado" or "não encontrado"),
            "RootPart: "..(root and "encontrado" or "não encontrado"),
            "Conexão: "..(game:IsLoaded() and "jogo carregado" or "carregando"),
            "Proteção contra dano: depende do servidor",
            "Backdoor: não é possível confirmar por uma checagem local"
        }
        pcall(function() if report and report.Set then report:Set("DIAGNÓSTICO LOCAL", table.concat(lines,"\n")) end end)
    end})
    security:CreateButton({Name="🧹 RESTAURAR EFEITOS DO TOBI", Callback=function()
        kamuiVisual(false)
        clearPreview()
        for _, effectName in ipairs({"TOBI_KAMUI_COLOR","TOBI_KAMUI_BLUR"}) do
            local effect = Lighting:FindFirstChild(effectName)
            if effect then effect:Destroy() end
        end
    end})
    security:CreateParagraph({Title="LIMITES IMPORTANTES", Content="Um script executado no cliente não consegue garantir invulnerabilidade, bloquear scripts maliciosos do servidor ou alterar permissões do jogo. Não insira senhas, tokens ou chaves de API em scripts compartilhados."})

    G.__TOBI_MODELS_CLEANUP = function()
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        kamuiVisual(false)
        if folder then folder:Destroy() end
    end

    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI HUB", Text="MODELS e SEGURANÇA carregados.", Duration=4})
    end)
end)

if not ok then
    warn("[TOBIHUB] "..tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="TOBI HUB", Text=tostring(err):sub(1,150), Duration=6})
    end)
end

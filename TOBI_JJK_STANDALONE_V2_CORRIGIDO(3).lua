-- TOBI HUB • JJK STANDALONE V2
-- Efeitos visuais locais demonstrativos. Não altera outros jogadores nem concede poderes reais.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local TextChatService = game:GetService("TextChatService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then return end

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.TOBI_JJK_GUI then
    pcall(function() env.TOBI_JJK_GUI:Destroy() end)
end

local CONFIG = {
    animations = true,
    duration = 3.5, -- segundos; ajustável entre 1 e 8
    effects = {},
}

local function notify(message)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "TOBI JJK",
            Text = tostring(message),
            Duration = 3
        })
    end)
end

local function getRoot()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local gui = Instance.new("ScreenGui")
gui.Name = "TOBI_JJK_STANDALONE"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local parent = (type(gethui) == "function" and gethui()) or player:WaitForChild("PlayerGui")
gui.Parent = parent
env.TOBI_JJK_GUI = gui

local frame = Instance.new("Frame")
frame.Name = "Main"
local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
local compact = viewport.X < 600
local frameWidth = math.clamp(viewport.X - 24, 300, 430)
local frameHeight = math.clamp(viewport.Y - 70, 390, 650)
frame.Size = UDim2.fromOffset(frameWidth, frameHeight)
frame.Position = UDim2.new(0.5, -frameWidth / 2, 0.5, -frameHeight / 2)
frame.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
frame.BorderSizePixel = 0
frame.Parent = gui
frame.ClipsDescendants = true
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 16)

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(170, 35, 65)
outline.Thickness = 1.6
outline.Parent = frame

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 54)
top.BackgroundColor3 = Color3.fromRGB(35, 13, 26)
top.BorderSizePixel = 0
top.Parent = frame
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 16)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 4)
title.Size = UDim2.new(1, -62, 0, 27)
title.Font = Enum.Font.GothamBold
title.Text = "TOBI HUB  •  JJK"
title.TextColor3 = Color3.fromRGB(255, 225, 235)
title.TextSize = 19
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.fromOffset(15, 30)
subtitle.Size = UDim2.new(1, -25, 0, 17)
subtitle.Font = Enum.Font.Gotham
subtitle.Text = "EFEITOS VISUAIS LOCAIS • 17 PERSONAGENS"
subtitle.TextColor3 = Color3.fromRGB(190, 155, 175)
subtitle.TextSize = 11
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(32, 30)
close.Position = UDim2.new(1, -40, 0, 10)
close.BackgroundColor3 = Color3.fromRGB(115, 25, 48)
close.Text = "×"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 23
close.Font = Enum.Font.GothamBold
close.Parent = top
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

-- Arrastar a janela no celular ou PC.
local dragging, dragStart, startPos
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
    end
end)
top.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local controls = Instance.new("Frame")
controls.Position = UDim2.fromOffset(10, 62)
controls.Size = UDim2.new(1, -20, 0, 76)
controls.BackgroundColor3 = Color3.fromRGB(24, 19, 30)
controls.BorderSizePixel = 0
controls.Parent = frame
Instance.new("UICorner", controls).CornerRadius = UDim.new(0, 10)

local function makeButton(parentObject, text, position, size, color)
    local button = Instance.new("TextButton")
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = color or Color3.fromRGB(43, 32, 45)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(248, 238, 245)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.AutoButtonColor = true
    button.Parent = parentObject
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
    return button
end

local animToggle = makeButton(controls, "ANIMAÇÕES: ON", UDim2.fromOffset(8, 7), UDim2.new(0.53, -10, 0, 29), Color3.fromRGB(105, 25, 54))
local durationLabel = Instance.new("TextLabel")
durationLabel.Position = UDim2.new(0.55, 0, 0, 8)
durationLabel.Size = UDim2.new(0.43, -8, 0, 25)
durationLabel.BackgroundTransparency = 1
durationLabel.Font = Enum.Font.GothamBold
durationLabel.Text = "DURAÇÃO: 3.5s"
durationLabel.TextColor3 = Color3.fromRGB(255, 205, 220)
durationLabel.TextSize = 12
durationLabel.Parent = controls

local minus = makeButton(controls, "−", UDim2.new(0.55, 0, 0, 39), UDim2.new(0, 38, 0, 27), Color3.fromRGB(65, 35, 50))
local plus = makeButton(controls, "+", UDim2.new(1, -46, 0, 39), UDim2.fromOffset(38, 27), Color3.fromRGB(65, 35, 50))
local durationBar = Instance.new("Frame")
durationBar.Position = UDim2.new(0.55, 43, 0, 49)
durationBar.Size = UDim2.new(1, -97, 0, 7)
durationBar.BackgroundColor3 = Color3.fromRGB(65, 48, 65)
durationBar.BorderSizePixel = 0
durationBar.Parent = controls
Instance.new("UICorner", durationBar).CornerRadius = UDim.new(1, 0)
local durationFill = Instance.new("Frame")
durationFill.Size = UDim2.new((CONFIG.duration - 1) / 7, 0, 1, 0)
durationFill.BackgroundColor3 = Color3.fromRGB(225, 65, 105)
durationFill.BorderSizePixel = 0
durationFill.Parent = durationBar
Instance.new("UICorner", durationFill).CornerRadius = UDim.new(1, 0)

local function updateDuration()
    durationLabel.Text = ("DURAÇÃO: %.1fs"):format(CONFIG.duration)
    durationFill.Size = UDim2.new((CONFIG.duration - 1) / 7, 0, 1, 0)
end
minus.MouseButton1Click:Connect(function()
    CONFIG.duration = math.max(1, math.floor((CONFIG.duration - 0.5) * 10 + 0.5) / 10)
    updateDuration()
end)
plus.MouseButton1Click:Connect(function()
    CONFIG.duration = math.min(8, math.floor((CONFIG.duration + 0.5) * 10 + 0.5) / 10)
    updateDuration()
end)
animToggle.MouseButton1Click:Connect(function()
    CONFIG.animations = not CONFIG.animations
    animToggle.Text = CONFIG.animations and "ANIMAÇÕES: ON" or "ANIMAÇÕES: OFF"
    animToggle.BackgroundColor3 = CONFIG.animations and Color3.fromRGB(105, 25, 54) or Color3.fromRGB(55, 55, 62)
    notify(CONFIG.animations and "Animações ativadas." or "Animações desativadas.")
end)

local roster = {
    {"GOJO SATORU", Color3.fromRGB(65,165,255), {"Infinito","Azul","Vermelho","Roxo • Hollow Purple","Six Eyes","Vazio Ilimitado"}},
    {"YUJI ITADORI", Color3.fromRGB(235,75,85), {"Punho Divergente","Black Flash","Sequência de combate","Shrine","Manipulação de Sangue"}},
    {"SUKUNA", Color3.fromRGB(180,30,50), {"Dismantle","Cleave","Fornalha","Santuário Malevolente"}},
    {"TOJI FUSHIGURO", Color3.fromRGB(140,140,155), {"Inventário Amaldiçoado","Lança Invertida","Corrente de Mil Milhas","Investida"}},
    {"MAKI ZENIN", Color3.fromRGB(45,190,125), {"Restrição Celestial","Investida","Golpe com arma","Sentidos aprimorados"}},
    {"YUTA OKKOTSU", Color3.fromRGB(190,190,220), {"Rika","Cópia","Energia amaldiçoada","Expansão de Domínio"}},
    {"MAHORAGA", Color3.fromRGB(220,185,90), {"Invocação • roda de oito cabos","Adaptação progressiva","Espada da Exterminação","Adaptação a ataques"}},
    {"HAKARI", Color3.fromRGB(255,165,40), {"Idle Death Gamble","Jackpot"}},
    {"MEGUMI", Color3.fromRGB(90,105,165), {"Dez Sombras","Cães Divinos","Nue","Jardim das Sombras Quiméricas"}},
    {"AOI TODO", Color3.fromRGB(220,150,70), {"Boogie Woogie","Troca local","Black Flash"}},
    {"MAHITO", Color3.fromRGB(100,190,170), {"Transfiguração Ociosa","Polimorfismo da Alma"}},
    {"CHOSO", Color3.fromRGB(175,45,70), {"Manipulação de Sangue","Perfuração Sangrenta","Supernova"}},
    {"NANAMI", Color3.fromRGB(210,180,100), {"Proporção 7:3","Horas Extras"}},
    {"GETO", Color3.fromRGB(130,95,175), {"Manipulação de Espíritos","Uzumaki"}},
    {"JOGO", Color3.fromRGB(235,95,45), {"Erupção vulcânica","Caixão da Montanha de Ferro"}},
    {"TOBI / OBITO", Color3.fromRGB(185,35,55), {"Kamui","Distorção espacial","Teleporte visual"}},
    {"MADARA UCHIHA", Color3.fromRGB(170,35,45), {"Sharingan","Susanoo","Meteoro"}}
}

local MAX_EFFECTS = 90

local function track(instance, lifetime)
    if #CONFIG.effects >= MAX_EFFECTS then
        local oldest = table.remove(CONFIG.effects, 1)
        if oldest and oldest.Parent then oldest:Destroy() end
    end
    table.insert(CONFIG.effects, instance)
    Debris:AddItem(instance, lifetime)
end

local function clearEffects()
    for _, object in ipairs(CONFIG.effects) do
        if object and object.Parent then
            pcall(function() object:Destroy() end)
        end
    end
    table.clear(CONFIG.effects)
end

local function makeNeonBall(position, color, size)
    local part = Instance.new("Part")
    part.Name = "TOBI_JJK_LocalEffect"
    part.Shape = Enum.PartType.Ball
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Material = Enum.Material.Neon
    part.Color = color
    part.Size = size
    part.CFrame = CFrame.new(position)
    part.Parent = workspace
    return part
end

local function playTobiEffect(moveName, center, duration, color)
    -- Sequência dimensional visual local: não concede intangibilidade nem teleporte real.
    local violet = Color3.fromRGB(105, 45, 190)
    local dark = Color3.fromRGB(24, 12, 42)

    local vortex = Instance.new("Part")
    vortex.Name = "TOBI_JJK_LocalEffect"
    vortex.Shape = Enum.PartType.Cylinder
    vortex.Anchored = true
    vortex.CanCollide = false
    vortex.CanTouch = false
    vortex.CanQuery = false
    vortex.Material = Enum.Material.Neon
    vortex.Color = violet
    vortex.Transparency = 0.22
    vortex.Size = Vector3.new(0.22, 2, 2)
    vortex.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
    vortex.Parent = workspace
    track(vortex, duration + 0.4)

    local scale = moveName:lower():find("kamui") and 18 or 12
    TweenService:Create(vortex, TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.22, scale, scale),
        Transparency = 1
    }):Play()

    -- Fragmentos orbitais em espiral, com quantidade limitada.
    for i = 1, 8 do
        local angle = (math.pi * 2 / 8) * i
        local radius = 1.8 + (i % 3) * 0.35
        local orb = makeNeonBall(
            center + Vector3.new(math.cos(angle) * radius, (i % 2) * 1.1, math.sin(angle) * radius),
            i % 2 == 0 and violet or dark,
            Vector3.new(0.65, 0.65, 0.65)
        )
        track(orb, duration + 0.4)
        local endAngle = angle + math.pi * 1.7
        local finish = center + Vector3.new(math.cos(endAngle) * 0.35, (i % 2) * 1.5, math.sin(endAngle) * 0.35)
        TweenService:Create(orb, TweenInfo.new(duration * 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
            Position = finish,
            Size = Vector3.new(0.08, 0.08, 0.08),
            Transparency = 1
        }):Play()
    end

    local flash = makeNeonBall(center, color, Vector3.new(1, 1, 1))
    track(flash, duration + 0.4)
    TweenService:Create(flash, TweenInfo.new(duration * 0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
        Size = Vector3.new(5, 5, 5),
        Transparency = 1
    }):Play()
end

local function playEffect(color, moveName, characterName)
    if not CONFIG.animations then return end
    local root = getRoot()
    if not root then notify("Seu personagem ainda não carregou."); return end

    local duration = CONFIG.duration
    local center = root.Position
    if characterName == "TOBI / OBITO" then
        playTobiEffect(moveName, center, duration, color)
        return
    end
    local large = (moveName:find("Roxo") or moveName:find("Domínio") or moveName:find("Meteoro")
        or moveName:find("Uzumaki") or moveName:find("Exterminação") or moveName:find("Jackpot")) and 15 or 9

    -- Três ondas de energia, com tempos escalonados.
    for i = 1, 3 do
        local ring = Instance.new("Part")
        ring.Name = "TOBI_JJK_LocalEffect"
        ring.Shape = Enum.PartType.Cylinder
        ring.Anchored = true
        ring.CanCollide = false
        ring.CanTouch = false
        ring.CanQuery = false
        ring.Material = Enum.Material.Neon
        ring.Color = color
        ring.Transparency = 0.18 + (i * 0.08)
        ring.Size = Vector3.new(0.18, 2, 2)
        ring.CFrame = CFrame.new(center - Vector3.new(0, 2.7 - (i * 0.18), 0)) * CFrame.Angles(0, 0, math.rad(90))
        ring.Parent = workspace
        track(ring, duration + 0.5)
        local info = TweenInfo.new(duration * (0.75 + i * 0.12), Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, (i - 1) * 0.12)
        TweenService:Create(ring, info, {
            Size = Vector3.new(0.18, large * (1 + i * 0.22), large * (1 + i * 0.22)),
            Transparency = 1
        }):Play()
    end

    -- Núcleo visual diferente conforme a técnica: corte, raio ou aura.
    local lower = moveName:lower()
    local isSlash = lower:find("cleave") or lower:find("dismantle") or lower:find("corte") or lower:find("proporção")
    local isBeam = lower:find("roxo") or lower:find("purple") or lower:find("perfuração") or lower:find("uzumaki")
    local core
    if isSlash then
        core = Instance.new("Part")
        core.Name = "TOBI_JJK_LocalEffect"
        core.Anchored = true
        core.CanCollide = false
        core.CanTouch = false
        core.CanQuery = false
        core.Material = Enum.Material.Neon
        core.Color = color
        core.Size = Vector3.new(0.22, large * 0.8, 1.1)
        core.CFrame = CFrame.new(center + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(35))
        core.Parent = workspace
        track(core, duration + 0.5)
        TweenService:Create(core, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = Vector3.new(0.05, large * 1.7, 0.15), Transparency = 1
        }):Play()
    elseif isBeam then
        core = Instance.new("Part")
        core.Name = "TOBI_JJK_LocalEffect"
        core.Anchored = true
        core.CanCollide = false
        core.CanTouch = false
        core.CanQuery = false
        core.Material = Enum.Material.Neon
        core.Color = color
        core.Size = Vector3.new(1.3, 1.3, 2)
        core.CFrame = CFrame.new(center + root.CFrame.LookVector * 5 + Vector3.new(0, 1.5, 0), center + root.CFrame.LookVector * 12 + Vector3.new(0, 1.5, 0))
        core.Parent = workspace
        track(core, duration + 0.5)
        TweenService:Create(core, TweenInfo.new(duration * 0.65, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
            Size = Vector3.new(0.25, 0.25, large * 2), Transparency = 1
        }):Play()
    else
        core = makeNeonBall(center + Vector3.new(0, 1.2, 0), color, Vector3.new(1.2, 1.2, 1.2))
        track(core, duration + 0.5)
        TweenService:Create(core, TweenInfo.new(duration * 0.65, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
            Size = Vector3.new(large * 0.72, 1.2, large * 0.72),
            Transparency = 1
        }):Play()
    end

    -- Orbes orbitais em volta do jogador.
    for i = 1, 6 do
        local angle = (math.pi * 2 / 6) * i
        local radius = 2.4
        local start = center + Vector3.new(math.cos(angle) * radius, 0.6 + (i % 2) * 0.8, math.sin(angle) * radius)
        local orb = makeNeonBall(start, color, Vector3.new(0.55, 0.55, 0.55))
        track(orb, duration + 0.5)
        local finish = center + Vector3.new(math.cos(angle + math.pi) * (radius + 2), 1.5 + (i % 2), math.sin(angle + math.pi) * (radius + 2))
        TweenService:Create(orb, TweenInfo.new(duration * 0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            Position = finish,
            Size = Vector3.new(0.12, 0.12, 0.12),
            Transparency = 1
        }):Play()
    end
end

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "CharacterList"
scroll.Position = UDim2.fromOffset(10, 147)
scroll.Size = UDim2.new(1, -20, 1, -157)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = Color3.fromRGB(175, 50, 85)
scroll.CanvasSize = UDim2.new()
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 10)
end)

for _, entry in ipairs(roster) do
    local name, color, moves = entry[1], entry[2], entry[3]
    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, -4, 0, 27)
    header.BackgroundColor3 = Color3.fromRGB(35, 20, 32)
    header.BorderSizePixel = 0
    header.Text = "  ✦  " .. name
    header.TextColor3 = color
    header.Font = Enum.Font.GothamBold
    header.TextSize = 15
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Parent = scroll
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 7)

    for _, move in ipairs(moves) do
        local button = makeButton(scroll, move, UDim2.new(), UDim2.new(1, -4, 0, 39), Color3.fromRGB(25, 22, 32))
        button.Font = Enum.Font.Gotham
        button.TextSize = 14
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.Text = "   " .. move
        button.MouseButton1Click:Connect(function()
            if name == "MAHORAGA" and move:find("Invocação") then
                local root = getRoot()
                if root then
                    pcall(function()
                        TextChatService:DisplayBubble(root, "Com este tesouro, eu invoco...")
                    end)
                end
            end
            if CONFIG.animations then
                playEffect(color, move, name)
            end
            notify(name .. " • " .. move .. (CONFIG.animations and " — efeito ativado" or " — animações desligadas"))
        end)
    end
end

local clear = makeButton(scroll, "LIMPAR TODOS OS EFEITOS", UDim2.new(), UDim2.new(1, -4, 0, 36), Color3.fromRGB(115, 25, 48))
clear.MouseButton1Click:Connect(function()
    clearEffects()
    notify("Efeitos locais removidos.")
end)

gui.Destroying:Connect(function()
    clearEffects()
    if env.TOBI_JJK_GUI == gui then env.TOBI_JJK_GUI = nil end
end)

notify("TOBI JJK V2 carregado.")

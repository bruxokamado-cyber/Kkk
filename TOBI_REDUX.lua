--[[
    TOBI REDUX
    Standalone Luau LocalScript (separate from V63).
    Install in StarterPlayer > StarterPlayerScripts or StarterGui.

    Original implementation inspired by the feature categories of Forsaken Plus.
    Credit: Naiko Scripts — Forsaken Plus (reference/inspiration only).
    This project does not include copied source code, exploit APIs, player ESP,
    aimbot, infinite stamina, remote abuse, auto-solving, or external loadstring.

    Developer tools below use CollectionService tags that YOU add to objects
    in your own Roblox experience:
      - "TobiGenerator"
      - "TobiCoin"
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local oldGui = PlayerGui:FindFirstChild("TobiReduxUI")
if oldGui then oldGui:Destroy() end

local Theme = {
    Background = Color3.fromRGB(12, 12, 18),
    Panel = Color3.fromRGB(22, 21, 30),
    Panel2 = Color3.fromRGB(32, 30, 43),
    Accent = Color3.fromRGB(137, 76, 255),
    Text = Color3.fromRGB(245, 243, 250),
    Muted = Color3.fromRGB(166, 160, 180),
    Good = Color3.fromRGB(93, 220, 155),
    Warn = Color3.fromRGB(255, 190, 90),
    Stroke = Color3.fromRGB(70, 62, 88),
}

local State = {
    Compact = false,
    ShowDeveloperMarkers = false,
    SelectedTab = "Início",
    UIAnimations = true,
}

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function addCorner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 9)}, parent)
end

local function addStroke(parent, color, transparency)
    make("UIStroke", {
        Color = color or Theme.Stroke,
        Transparency = transparency or 0,
        Thickness = 1,
    }, parent)
end

local function addLabel(parent, text, size, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextSize = size or 13,
        TextColor3 = color or Theme.Text,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 24),
        TextWrapped = true,
    }, parent)
end

local gui -- forward declaration used by notifications

local function notify(message)
    local toast = make("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -18),
        Size = UDim2.new(0.8, 0, 0, 38),
        BackgroundColor3 = Theme.Panel2,
        Text = message,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        ZIndex = 20,
    }, gui)
    addCorner(toast, 9)
    addStroke(toast, Theme.Accent, 0.2)
    task.delay(2.2, function()
        if toast and toast.Parent then
            toast:Destroy()
        end
    end)
end

gui = make("ScreenGui", {
    Name = "TobiReduxUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 50,
}, PlayerGui)

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(610, 390),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
}, gui)
addCorner(main, 15)
addStroke(main, Theme.Accent, 0.22)

local uiScale = make("UIScale", {
    Scale = UserInputService.TouchEnabled and 0.78 or 1,
}, main)

local top = make("Frame", {
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
addCorner(top, 15)

local header = addLabel(top, "TOBI REDUX", 16, Theme.Text, true)
header.Position = UDim2.fromOffset(16, 8)
header.Size = UDim2.new(1, -110, 0, 22)

local subHeader = addLabel(top, "FORSAKEN-INSPIRED • STANDALONE LUAU", 9, Theme.Muted, true)
subHeader.Position = UDim2.fromOffset(17, 30)
subHeader.Size = UDim2.new(1, -110, 0, 14)

local closeButton = make("TextButton", {
    Size = UDim2.fromOffset(34, 34),
    Position = UDim2.new(1, -45, 0, 10),
    BackgroundColor3 = Theme.Panel2,
    Text = "×",
    TextColor3 = Theme.Text,
    TextSize = 23,
    Font = Enum.Font.Gotham,
}, top)
addCorner(closeButton, 9)
closeButton.Activated:Connect(function()
    gui:Destroy()
end)

local sidebar = make("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 66),
    Size = UDim2.new(0, 145, 1, -78),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = Theme.Accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
addCorner(sidebar, 11)
make("UIPadding", {
    PaddingTop = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, sidebar)
make("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)

local content = make("Frame", {
    Position = UDim2.fromOffset(169, 66),
    Size = UDim2.new(1, -181, 1, -78),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, main)
addCorner(content, 11)

local pages, navButtons = {}, {}
local function createPage(name)
    local page = make("ScrollingFrame", {
        Name = name,
        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -24, 1, -20),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, content)
    make("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    pages[name] = page
    return page
end

local function showPage(name)
    State.SelectedTab = name
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end
    for buttonName, button in pairs(navButtons) do
        button.BackgroundColor3 = buttonName == name and Theme.Accent or Theme.Panel2
    end
end

local function addNav(name, order)
    local button = make("TextButton", {
        Name = name .. "Button",
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Panel2,
        Text = name,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = true,
    }, sidebar)
    addCorner(button, 8)
    navButtons[name] = button
    button.Activated:Connect(function()
        showPage(name)
    end)
end

local function section(parent, titleText, detailText)
    local holder = make("Frame", {
        Size = UDim2.new(1, 0, 0, detailText and 58 or 34),
        BackgroundColor3 = Theme.Panel2,
        BorderSizePixel = 0,
    }, parent)
    addCorner(holder, 8)
    local title = addLabel(holder, titleText, 13, Theme.Text, true)
    title.Position = UDim2.fromOffset(10, 5)
    title.Size = UDim2.new(1, -20, 0, 20)
    if detailText then
        local detail = addLabel(holder, detailText, 10, Theme.Muted, false)
        detail.Position = UDim2.fromOffset(10, 27)
        detail.Size = UDim2.new(1, -20, 0, 25)
        detail.TextYAlignment = Enum.TextYAlignment.Top
    end
    return holder
end

local function actionButton(parent, text, callback)
    local button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Panel2,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = true,
    }, parent)
    addCorner(button, 8)
    button.Activated:Connect(callback)
    return button
end

local function valueRow(parent, leftText, rightText)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Theme.Panel2,
        BorderSizePixel = 0,
    }, parent)
    addCorner(row, 7)
    local left = addLabel(row, leftText, 11, Theme.Muted, false)
    left.Position = UDim2.fromOffset(9, 2)
    left.Size = UDim2.new(0.5, -9, 1, -4)
    local right = addLabel(row, rightText, 11, Theme.Text, true)
    right.Position = UDim2.new(0.5, 0, 0, 2)
    right.Size = UDim2.new(0.5, -9, 1, -4)
    right.TextXAlignment = Enum.TextXAlignment.Right
    return right
end

-- Início
local home = createPage("Início")
section(home, "Bem-vindo ao Tobi Hub", "TOBI REDUX — painel independente, leve e adaptável para celular.")
section(home, "Status", "Ferramentas locais de interface e utilidades para experiências que você desenvolve.")
valueRow(home, "Jogador", LocalPlayer.DisplayName)
valueRow(home, "Versão", "REDUX 1.0")
valueRow(home, "Dispositivo", UserInputService.TouchEnabled and "Toque / Mobile" or "Mouse / Teclado")

-- Player: only local character information, no player tracking or manipulation.
local playerPage = createPage("Player")
section(playerPage, "Player", "Informações do seu próprio personagem.")
local healthValue = valueRow(playerPage, "Vida", "Carregando...")
local speedValue = valueRow(playerPage, "Velocidade", "Carregando...")
local jumpValue = valueRow(playerPage, "Pulo", "Carregando...")
local function refreshCharacterInfo()
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        healthValue.Text = "Personagem indisponível"
        speedValue.Text = "—"
        jumpValue.Text = "—"
        return
    end
    healthValue.Text = string.format("%d / %d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))
    speedValue.Text = tostring(math.floor(humanoid.WalkSpeed + 0.5))
    jumpValue.Text = tostring(math.floor(humanoid.JumpPower + 0.5))
end
actionButton(playerPage, "Atualizar informações", refreshCharacterInfo)

-- Scripts: plugin/source organizer only; never executes arbitrary remote code.
local scriptsPage = createPage("Script")
section(scriptsPage, "Scripts", "Área para organizar scripts próprios e plugins revisados. Nenhum código remoto é executado.")
section(scriptsPage, "Biblioteca", "Adicione aqui módulos e ferramentas criados por você para o seu próprio jogo.")
actionButton(scriptsPage, "Aviso de segurança", function()
    notify("Use somente scripts próprios ou revisados.")
end)

-- Visual: only this panel's visual settings.
local visualPage = createPage("Visual")
section(visualPage, "Visual", "Personaliza somente a interface do Tobi Hub.")
actionButton(visualPage, "Alternar modo compacto", function()
    State.Compact = not State.Compact
    uiScale.Scale = State.Compact and (UserInputService.TouchEnabled and 0.70 or 0.88)
        or (UserInputService.TouchEnabled and 0.78 or 1)
    notify(State.Compact and "Modo compacto ativado" or "Modo compacto desativado")
end)
actionButton(visualPage, "Alternar animações da interface", function()
    State.UIAnimations = not State.UIAnimations
    notify(State.UIAnimations and "Animações da interface ativadas" or "Animações da interface desativadas")
end)

-- Developer-only world object browser using explicit tags in the user's own experience.
local function listTaggedObjects(tagName)
    local objects = CollectionService:GetTagged(tagName)
    local names = {}
    for _, object in ipairs(objects) do
        table.insert(names, object:GetFullName())
    end
    table.sort(names)
    return names
end

local generatorsPage = createPage("Generators")
section(generatorsPage, "Generators", 'Lista objetos marcados com a tag "TobiGenerator" no seu próprio jogo.')
local generatorCount = valueRow(generatorsPage, "Geradores encontrados", "0")
local generatorList = section(generatorsPage, "Lista", "Pressione atualizar para consultar as tags do seu projeto.")
local function refreshGenerators()
    local names = listTaggedObjects("TobiGenerator")
    generatorCount.Text = tostring(#names)
    for _, child in ipairs(generatorsPage:GetChildren()) do
        if child.Name == "GeneratedGeneratorRow" then child:Destroy() end
    end
    for index, name in ipairs(names) do
        local row = make("Frame", {
            Name = "GeneratedGeneratorRow",
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = Theme.Panel2,
            BorderSizePixel = 0,
        }, generatorsPage)
        addCorner(row, 7)
        local number = addLabel(row, tostring(index), 11, Theme.Muted, false)
        number.Position = UDim2.fromOffset(9, 2)
        number.Size = UDim2.new(0, 28, 1, -4)
        local objectName = addLabel(row, name, 10, Theme.Text, true)
        objectName.Position = UDim2.fromOffset(40, 2)
        objectName.Size = UDim2.new(1, -48, 1, -4)
    end
    notify("Lista de geradores atualizada")
end
actionButton(generatorsPage, "Atualizar geradores", refreshGenerators)

local coinsPage = createPage("Moedas")
section(coinsPage, "Moedas / Colecionáveis", 'Lista objetos marcados com "TobiCoin" no seu próprio jogo.')
local coinCount = valueRow(coinsPage, "Objetos encontrados", "0")
actionButton(coinsPage, "Atualizar colecionáveis", function()
    local names = listTaggedObjects("TobiCoin")
    coinCount.Text = tostring(#names)
    notify("Lista de colecionáveis atualizada: " .. #names)
end)

-- Survivor/Killer pages are informational placeholders, not player ESP.
local survivorPage = createPage("Survivors")
section(survivorPage, "Survivors", "Painel informativo para dados que o criador do seu jogo disponibilizar de forma explícita.")
section(survivorPage, "Integração do desenvolvedor", "Use atributos ou tags públicos criados no seu próprio projeto; este painel não rastreia jogadores.")
local killerPage = createPage("Killer")
section(killerPage, "Killer", "Painel informativo para dados de personagem fornecidos pelo seu próprio jogo.")
section(killerPage, "Integração do desenvolvedor", "Sem ESP, mira automática ou leitura de dados privados de outros jogadores.")

-- Performance: lightweight UI behavior only.
local performancePage = createPage("Desempenho")
section(performancePage, "Modo leve", "Reduz o tamanho da interface e evita efeitos decorativos contínuos.")
actionButton(performancePage, "Ativar modo leve", function()
    State.Compact = true
    State.UIAnimations = false
    uiScale.Scale = UserInputService.TouchEnabled and 0.70 or 0.88
    notify("Modo leve ativado")
end)
actionButton(performancePage, "Restaurar interface", function()
    State.Compact = false
    State.UIAnimations = true
    uiScale.Scale = UserInputService.TouchEnabled and 0.78 or 1
    notify("Interface restaurada")
end)

-- Settings
local settingsPage = createPage("Configurações")
section(settingsPage, "Configurações", "Ajustes do painel.")
actionButton(settingsPage, "Escala padrão", function()
    uiScale.Scale = UserInputService.TouchEnabled and 0.78 or 1
    State.Compact = false
    notify("Escala padrão restaurada")
end)
actionButton(settingsPage, "Fechar painel", function()
    gui:Destroy()
end)

-- Credits
local creditsPage = createPage("Créditos")
section(creditsPage, "Créditos", "TOBI REDUX")
valueRow(creditsPage, "Projeto", "TOBI REDUX")
valueRow(creditsPage, "Edição", "REDUX")
valueRow(creditsPage, "Desenvolvimento", "Tobi")
valueRow(creditsPage, "Linguagem", "Roblox Luau")
valueRow(creditsPage, "Referência", "Forsaken Plus 2.1")
section(creditsPage, "Crédito original", "Naiko Scripts — Forsaken Plus. Referência de categorias e inspiração; código reimplementado de forma independente.")
section(creditsPage, "Aviso", "Não afiliado ao criador de Forsaken ou à Naiko Scripts.")

local tabs = {
    "Início", "Player", "Script", "Visual", "Generators", "Moedas",
    "Survivors", "Killer", "Desempenho", "Configurações", "Créditos",
}
for index, name in ipairs(tabs) do
    addNav(name, index)
end
showPage("Créditos")
refreshCharacterInfo()

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.4)
    refreshCharacterInfo()
end)

-- Drag support for mouse and touch.
local dragging = false
local dragInput, dragStart, startPosition
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

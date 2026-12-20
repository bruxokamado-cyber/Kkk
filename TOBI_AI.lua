--[[
    TOBI AI - ASSISTENTE INDEPENDENTE
    Interface própria para Roblox executors com suporte a request/http_request.
    Backend preservado do projeto: https://tobi-ai-k38o.onrender.com
    Observação: a disponibilidade depende do servidor e do suporte HTTP do executor.
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local API_BASE = "https://tobi-ai-k38o.onrender.com"
local MODEL = "z-ai/glm-5.3:free"
local history = {}
local busy = false
local currentMessage = ""
local currentFilePath = ""
local alive = true

local function getRequest()
    local env = _G
    pcall(function()
        if type(getgenv) == "function" then
            local value = getgenv()
            if type(value) == "table" then env = value end
        end
    end)
    local req = env.request or env.http_request
    if type(req) ~= "function" and type(env.syn) == "table" then
        req = env.syn.request
    end
    if type(req) ~= "function" then
        req = request or http_request
    end
    return req
end

local function extractReply(payload)
    if type(payload) ~= "table" then return nil end
    for _, key in ipairs({"content", "reply", "response", "message"}) do
        if type(payload[key]) == "string" and payload[key] ~= "" then
            return payload[key]
        end
    end
    local choices = payload.choices
    if type(choices) == "table" and type(choices[1]) == "table" then
        local msg = choices[1].message
        if type(msg) == "table" and type(msg.content) == "string" then
            return msg.content
        end
        if type(choices[1].text) == "string" then return choices[1].text end
    end
    if type(payload.data) == "table" then return extractReply(payload.data) end
    return nil
end

local player = Players.LocalPlayer
if not player then return end

local parent
pcall(function()
    if type(gethui) == "function" then parent = gethui() end
end)
if not parent then
    pcall(function() parent = game:GetService("CoreGui") end)
end
if not parent then parent = player:WaitForChild("PlayerGui") end

pcall(function()
    local old = parent:FindFirstChild("TOBI_AI_STANDALONE")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "TOBI_AI_STANDALONE"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local function corner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = obj
    return c
end

local function stroke(obj, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(105, 65, 160)
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = obj
    return s
end

local function make(class, props, parentObject)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parentObject
    return obj
end

local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.92, 0, 0.78, 0),
    BackgroundColor3 = Color3.fromRGB(18, 16, 25),
    BorderSizePixel = 0,
}, gui)
main.Size = UDim2.new(0, 520, 0, 590)
main.SizeConstraint = Enum.SizeConstraint.RelativeYY
main.ClipsDescendants = true
corner(main, 16)
stroke(main, Color3.fromRGB(116, 62, 190), 1.5, 0.12)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(290, 360)
sizeConstraint.MaxSize = Vector2.new(620, 720)
sizeConstraint.Parent = main

local top = make("Frame", {
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = Color3.fromRGB(35, 25, 48),
    BorderSizePixel = 0,
}, main)
corner(top, 16)

local title = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 16, 0, 0),
    Size = UDim2.new(1, -110, 1, 0),
    Font = Enum.Font.GothamBold,
    Text = "TOBI AI  •  ASSISTENTE",
    TextColor3 = Color3.fromRGB(245, 235, 255),
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local close = make("TextButton", {
    Position = UDim2.new(1, -46, 0, 8),
    Size = UDim2.new(0, 36, 0, 36),
    BackgroundColor3 = Color3.fromRGB(115, 42, 55),
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 24,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
}, top)
corner(close, 10)

local status = make("TextLabel", {
    Position = UDim2.new(0, 14, 0, 60),
    Size = UDim2.new(1, -28, 0, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Conecte-se e converse com a TOBI AI.",
    TextColor3 = Color3.fromRGB(180, 165, 200),
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local messages = make("ScrollingFrame", {
    Position = UDim2.new(0, 12, 0, 88),
    Size = UDim2.new(1, -24, 1, -202),
    BackgroundColor3 = Color3.fromRGB(25, 22, 33),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = Color3.fromRGB(130, 85, 190),
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
corner(messages, 12)
local list = make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, messages)
make("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingBottom = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
}, messages)

local input = make("TextBox", {
    Position = UDim2.new(0, 12, 1, -104),
    Size = UDim2.new(1, -104, 0, 44),
    BackgroundColor3 = Color3.fromRGB(37, 32, 48),
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    MultiLine = true,
    Text = "",
    PlaceholderText = "Digite sua mensagem...",
    PlaceholderColor3 = Color3.fromRGB(155, 145, 170),
    TextColor3 = Color3.fromRGB(245, 240, 255),
    TextSize = 14,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, main)
corner(input, 10)

local send = make("TextButton", {
    Position = UDim2.new(1, -82, 1, -104),
    Size = UDim2.new(0, 70, 0, 44),
    BackgroundColor3 = Color3.fromRGB(112, 64, 175),
    BorderSizePixel = 0,
    Text = "ENVIAR",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    Font = Enum.Font.GothamBold,
}, main)
corner(send, 10)

local fileInput = make("TextBox", {
    Position = UDim2.new(0, 12, 1, -52),
    Size = UDim2.new(1, -104, 0, 38),
    BackgroundColor3 = Color3.fromRGB(32, 29, 41),
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Text = "",
    PlaceholderText = "Caminho de arquivo TXT / LUA / JSON / MD (opcional)",
    PlaceholderColor3 = Color3.fromRGB(145, 135, 160),
    TextColor3 = Color3.fromRGB(230, 225, 240),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)
corner(fileInput, 9)

local attach = make("TextButton", {
    Position = UDim2.new(1, -82, 1, -52),
    Size = UDim2.new(0, 70, 0, 38),
    BackgroundColor3 = Color3.fromRGB(65, 55, 85),
    BorderSizePixel = 0,
    Text = "ANEXAR",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
}, main)
corner(attach, 9)

local function scrollBottom()
    task.defer(function()
        messages.CanvasPosition = Vector2.new(0, math.max(0, list.AbsoluteContentSize.Y + 30))
    end)
end

local function addMessage(role, content)
    local isUser = role == "user"
    local bubble = make("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, -8, 0, 0),
        BackgroundColor3 = isUser and Color3.fromRGB(69, 48, 100) or Color3.fromRGB(43, 39, 54),
        BorderSizePixel = 0,
    }, messages)
    corner(bubble, 10)
    local label = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 7),
        Size = UDim2.new(1, -20, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Font = Enum.Font.Gotham,
        Text = (isUser and "VOCÊ\n" or "TOBI AI\n") .. tostring(content or ""),
        TextColor3 = Color3.fromRGB(245, 240, 255),
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, bubble)
    make("UIPadding", {
        PaddingBottom = UDim.new(0, 7),
    }, bubble)
    scrollBottom()
    return bubble
end

local function sendToAI(message)
    if busy then
        addMessage("assistant", "Aguarde a resposta anterior.")
        return
    end
    message = tostring(message or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if message == "" then return end
    local req = getRequest()
    if type(req) ~= "function" then
        addMessage("assistant", "Seu executor não oferece request/http_request. A TOBI AI precisa desse suporte para conectar ao servidor.")
        return
    end

    busy = true
    status.Text = "Enviando mensagem..."
    table.insert(history, {role = "user", content = message})
    while #history > 20 do table.remove(history, 1) end
    addMessage("user", message)

    task.spawn(function()
        local ok, err = xpcall(function()
            local body = HttpService:JSONEncode({
                model = MODEL,
                messages = history,
            })
            local requestOk, response = pcall(req, {
                Url = API_BASE .. "/api/chat",
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json",
                    ["Accept"] = "application/json",
                },
                Body = body,
            })
            if not requestOk then error("Falha HTTP: " .. tostring(response)) end
            if type(response) ~= "table" then error("Resposta inválida do servidor.") end
            local code = tonumber(response.StatusCode or response.Status or response.status_code or 0) or 0
            local raw = response.Body or response.body or response.ResponseBody or ""
            local decoded, payload = pcall(function() return HttpService:JSONDecode(raw) end)
            if code < 200 or code >= 300 then
                local detail = decoded and type(payload) == "table" and (payload.detail or payload.error or payload.message) or ("HTTP " .. tostring(code))
                error(tostring(detail))
            end
            if not decoded then error("O servidor retornou JSON inválido.") end
            local reply = extractReply(payload)
            if type(reply) ~= "string" or reply == "" then error("A API não retornou uma mensagem.") end
            table.insert(history, {role = "assistant", content = reply})
            while #history > 20 do table.remove(history, 1) end
            addMessage("assistant", reply)
            status.Text = "Conectado • histórico desta sessão ativo"
        end, debug.traceback)
        if not ok then
            addMessage("assistant", "Não consegui obter resposta: " .. tostring(err):sub(1, 700))
            status.Text = "Falha de conexão • confira o backend"
        end
        busy = false
    end)
end

send.MouseButton1Click:Connect(function()
    local textValue = input.Text
    input.Text = ""
    sendToAI(textValue)
end)

input.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        local textValue = input.Text
        input.Text = ""
        sendToAI(textValue)
    end
end)

attach.MouseButton1Click:Connect(function()
    local path = tostring(fileInput.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if path == "" then
        addMessage("assistant", "Digite o caminho do arquivo primeiro. O envio depende de readfile no executor.")
        return
    end
    local env = _G
    pcall(function()
        if type(getgenv) == "function" then
            local value = getgenv()
            if type(value) == "table" then env = value end
        end
    end)
    local reader = env.readfile or readfile
    if type(reader) ~= "function" then
        addMessage("assistant", "Este executor não oferece readfile.")
        return
    end
    local ok, data = pcall(reader, path)
    if not ok or type(data) ~= "string" then
        addMessage("assistant", "Não consegui ler o arquivo. Confira o caminho e as permissões.")
        return
    end
    local ext = (path:match("%.([%w]+)$") or ""):lower()
    if ext ~= "txt" and ext ~= "lua" and ext ~= "json" and ext ~= "md" then
        addMessage("assistant", "Formato não suportado. Use TXT, LUA, JSON ou MD.")
        return
    end
    if #data > 30000 then data = data:sub(1, 30000) .. "\n[Arquivo cortado em 30.000 caracteres]" end
    sendToAI("Analise o arquivo anexado (" .. ext .. "):\n" .. data)
end)

close.MouseButton1Click:Connect(function()
    alive = false
    gui:Destroy()
end)

-- Arrastar a janela por toque ou mouse.
local dragging, dragStart, startPosition
top.InputBegan:Connect(function(inputObject)
    if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = inputObject.Position
        startPosition = main.Position
        inputObject.Changed:Connect(function()
            if inputObject.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(inputObject)
    if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then
        local delta = inputObject.Position - dragStart
        main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)

addMessage("assistant", "Olá! Eu sou a TOBI AI. Envie uma mensagem para começar. A conexão usa o backend configurado pelo projeto.")
status.Text = "Pronta • aguardando sua mensagem"

--[[
    CODENAME REDUX  •  V3.9.3 MOBILE — TOBI HUB
    BUILD: 2026-12-28-startup-trace

    Forsaken Plus Made by Naiko Scripts • https://naikoscripts.pages.dev/ForsakenPlus
    Integração parcial em código aberto. Preserve os créditos e o código aberto nas cópias.
    Painel Luau de cliente. Base de Pedro Bernardo com Claude e ChatGPT.
    Músicas • Biblioteca pessoal e catálogo de áudio do Roblox.
    Apenas IDs Roblox autorizados. Links do YouTube são referências locais.
    Habilidades, mira de câmera, ESP de jogadores e o ESP de moedas da V2.
    Os modos dependem dos controles visíveis e das ferramentas equipadas.
    Só agem na sessão atual. A troca de personagem desarma as automações.
    Arraste a barra, minimize com −, toque no Tobi para voltar ou encerre em ×.
]]
local function __TOBI_MAIN__()
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Tags = game:GetService("CollectionService")
local World = game:GetService("Workspace")
local me = Players.LocalPlayer
if not me then
    warn("[Redux] Execute no cliente.")
    return
end
local playerGui = me:WaitForChild("PlayerGui")
do
local previousCoins = _G.CODENAME_REDUX_COINS
if type(previousCoins)=="table" and type(previousCoins.destroy)=="function" and playerGui:FindFirstChild("CodenameReduxCoinsUI") then
    pcall(previousCoins.destroy)
end
local old = _G.CODENAME_REDUX_V3
if type(old) == "table" and type(old.destroy) == "function" then
    pcall(old.destroy)
end
for _,child in ipairs(playerGui:GetChildren()) do
    if child:IsA("ScreenGui") and (child.Name=="ReduxV3Center" or child.Name=="CodenameReduxV3UI") then
        child:Destroy()
    end
end
end
local app = {alive = true, connections = {}}
local defaults = {
    blur=false,injury=false,scare=false,deathLayer=false,staminaMode=1,autoStop=false,gen=false,item=false,candy=false,gift=false,pumpkin=false,hideDone=true,
    puzzle=true,mapNames=true,mapRange=400,genHue=1,itemHue=2,hunterHue=4,runnerHue=5,
    wide=false,far=false,viewAngle=85,zoomRange=200,roundClock=false,
    smooth=false, fps=false, players=false, killers=true, survivors=true, unknown=true, outlines=true, playerWalls=true,
    onePlayer=false, health=false, xpLeft="", xpReward="", names=true, playerRange=350, alerts=false, danger=35,
    dock=false, timers=true, pause=false, lowHP=50, melee=10, aidRange=60, coinInterval=25,
    stableTouch=true,showLv=true,showGen=true,manualLv="",body=2,allAngles=true,reticle="",
    aim=false, hold=true, pressOnly=false, left=true, dot=false, aimRange=175, fov=45, strength=65, turnRate=900, nearAim=true, lead=50, duration=13,
    coins = false, nearest = false, through = true, coinRange = 400,
    limit = 16, light = false, coinName = "", goldDiscs = true,
}
local opt = table.clone(defaults)
local state = {
    tipTime=0, tip="", picking=false,
    learning = false, minimized = false,
    feedback = "", expires = 0,
}
local paint = {}
local function connect(signal, callback, bag)
    if not signal or type(callback) ~= "function" then
        warn("[Redux] Conexão ignorada: sinal ou callback indisponível.")
        return nil
    end
    local c = signal:Connect(function(...)
        -- Compatibilidade com ambientes Luau de executor que não expõem
        -- table.pack. Mantém a quantidade exata de argumentos (incluindo nil).
        local args = {...}
        local count = select("#", ...)
        local unpackArgs = table.unpack or unpack
        local ok, err = xpcall(function()
            if type(unpackArgs) == "function" then
                return callback(unpackArgs(args, 1, count))
            end
            -- Fallback para callbacks que não precisam de argumentos.
            if count == 0 then return callback() end
            return callback(args[1], args[2], args[3], args[4], args[5])
        end, function(message)
            local trace = debug and debug.traceback
            return type(trace) == "function" and trace(tostring(message), 2) or tostring(message)
        end)
        if not ok then
            warn("[Redux] Erro em callback protegido (" .. tostring(err) .. ")")
        end
    end)
    table.insert(bag or app.connections, c)
    return c
end
local function disconnect(bag)
    for _, c in ipairs(bag) do c:Disconnect() end
    table.clear(bag)
end
local function create(kind, parent, props)
    local obj = Instance.new(kind)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Compatibilidade centralizada com executores mobile (incluindo Delta).
-- A presença de uma função é verificada antes de qualquer chamada; nenhum
-- recurso de executor é presumido como disponível.
local function executorEnv()
    local env = _G
    local getter
    pcall(function() getter = getgenv end)
    if type(getter) == "function" then
        local ok, value = pcall(getter)
        if ok and type(value) == "table" then env = value end
    end
    return env
end
local function executorFunction(name)
    local env = executorEnv()
    local fn = env[name]
    if type(fn) == "function" then return fn end
    local fnOk, globalFn = pcall(function() return _G[name] end)
    if fnOk and type(globalFn) == "function" then return globalFn end
    return nil
end
local function readExecutorFile(path)
    local fn = executorFunction("readfile")
    if not fn then return false, "readfile indisponível" end
    return pcall(fn, path)
end
local function writeExecutorFile(path, data)
    local fn = executorFunction("writefile")
    if not fn then return false, "writefile indisponível" end
    return pcall(fn, path, data)
end
local function getExecutorRequest()
    local env = executorEnv()
    local fn = env.request or env.http_request
    if type(fn) ~= "function" and type(env.syn) == "table" then fn = env.syn.request end
    if type(fn) ~= "function" and type(env.http) == "table" then fn = env.http.request end
    if type(fn) ~= "function" then
        fn = executorFunction("request") or executorFunction("http_request")
    end
    if type(fn) == "function" then return fn end
    return nil
end
local function norm(s)
    if type(s) ~= "string" then return "" end
    s = s:lower()
    if s:find("[\128-\255]") then
        s = s:gsub("í","i"):gsub("Í","i"):gsub("á", "a"):gsub("ã", "a"):gsub("â", "a"):gsub("é", "e"):gsub("ó", "o"):gsub("ç", "c")
    end
    return (s:gsub("[^%w]", ""))
end
local function note(text)
    state.feedback, state.expires = text, os.clock() + 3
end
local function refresh()
    for _, update in ipairs(paint) do update() end
end

local roles = {
    hunter = "K", hunters = "K", murderer = "K", slasher = "K",
    killer = "K", killers = "K", assassino = "K", assassinos = "K",
    runner = "S", runners = "S", survivorside = "S",
    survivor = "S", survivors = "S", sobrevivente = "S", sobreviventes = "S",
    lobby = "X", spectating = "X", spectators = "X", spectator = "X", espectador = "X",
    dead = "X", eliminated = "X", morto = "X", waiting = "X",
}
local roleKeys = {"Role", "Team", "Status", "PlayerRole", "CharacterType"}
local function field(obj, name)
    local v = obj:GetAttribute(name)
    if v ~= nil then return v end
    local child = obj:FindFirstChild(name)
    if child and (child:IsA("StringValue") or child:IsA("BoolValue")) then
        return child.Value
    end
    return nil
end
local function role(p, character)
    local found = nil
    local function add(r)
        if r == nil then return end
        if not found or found=="X" then found=r end
    end
    local function read(obj)
        if not obj then return end
        for _, key in ipairs(roleKeys) do add(roles[norm(field(obj, key))]) end
        if field(obj, "IsKiller") == true then add("K") end
        if field(obj, "IsSurvivor") == true then add("S") end
        if obj:GetAttribute("Spectating") == true or obj:GetAttribute("Eliminated") == true then add("X") end
    end
    read(character)
    read(p)
    if p and p.Team and not p.Neutral then add(roles[norm(p.Team.Name)]) end
    local parent = character and character.Parent
    for _ = 1, 4 do
        if not parent or parent == World then break end
        if parent:IsA("Folder") or parent:IsA("Model") then add(roles[norm(parent.Name)]) end
        parent = parent.Parent
    end
    if p and (p:GetAttribute("Spectating")==true or p:GetAttribute("Eliminated")==true) then return "X" end
    if character and (character:GetAttribute("Eliminated")==true or character:GetAttribute("Spectating")==true) then return "X" end
    return found or "?"
end

local function liveRoot(character)
    if not character or not character:IsDescendantOf(World) then return nil end
    local h = character:FindFirstChildOfClass("Humanoid")
    local r = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
        or character:FindFirstChild("UpperTorso")
    r=r or character.PrimaryPart or character:FindFirstChild("Head")
    if h and h.Health > 0 and r and r:IsA("BasePart") then return r end
    return nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
local excluded = nil
local function filterCharacter()
    if excluded ~= me.Character then
        excluded = me.Character
        rayParams.FilterDescendantsInstances = excluded and {excluded} or {}
    end
end

-- Moedas de habilidade. Os nomes automáticos são hipóteses configuráveis.
-- Um exemplo aprendido substitui as regras gerais e não sai desta sessão.
local coinNames = {
    abilitycoin = true, skillcoin = true, abilitytoken = true, skilltoken = true,
    coinpickup = true, pickupcoin = true, abilitycoinpickup = true,
    moedadehabilidade = true, moedahabilidade = true, fichadehabilidade = true,
    moeda = true, coin = true,
}
local coinFolders = {
    abilitycoins = true, skillcoins = true, abilitytokens = true, skilltokens = true,
    moedasdehabilidade = true, moedas = true, coins = true,
}
local coinTags = {"AbilityCoin", "SkillCoin", "AbilityToken", "SkillToken", "CoinPickup", "Coin", "Moeda"}
local generic = {
    part = true, meshpart = true, union = true, unionoperation = true, sphere = true,
    model = true, mesh = true, handle = true, root = true, hitbox = true, cylinder = true,
    item = true, base = true, pickup = true, object = true, main = true, block = true, ball = true,
    wedge = true, terrain = true, map = true, spawn = true, group = true, folder = true,
}
local coins = {
    queue = {}, cursor = 1, pending = {}, candidates = {}, labels = {}, connections = {},
    learned = nil, visual = {}, active = false, count = 0, shown = 0, distance = nil, elapsed = 0,
}
local function itemName(s)
    return (norm(s):gsub("%d+$", ""))
end
local function meshId(part)
    local mesh = part:IsA("MeshPart") and part or part:FindFirstChildOfClass("SpecialMesh")
    if not mesh then return nil end
    local id = mesh.MeshId
    if type(id) == "string" and id ~= "" then return id end
    return nil
end
local function inScene(obj)
    if not obj or not obj:IsDescendantOf(World) then return false end
    local p = obj
    while p and p ~= World do
        if p:IsA("Tool") or p:IsA("Accessory") or p:IsA("Camera")
            or (p:IsA("Model") and (p:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(p))) then
            return false
        end
        p = p.Parent
    end
    return true
end
-- O filtro visual combina cor, proporção e orientação de um disco em pé.
local function looksGold(color)
    return color.R >= 0.50 and color.G >= color.R * 0.49 and color.G <= color.R * 1.02
        and color.B < color.G * 0.68
end
local function goldenDisc(part)
    if not part:IsA("BasePart") or part:IsA("Terrain") then return false end
    local size = part.Size
    local small = math.min(size.X, size.Y, size.Z)
    local big = math.max(size.X, size.Y, size.Z)
    if big < 0.45 or big > 7 or small > big * 0.45 then return false end
    if size.X + size.Y + size.Z - big - small < big * 0.76 then return false end
    local isCylinder = part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
    if not (isCylinder or part:IsA("MeshPart") or part:IsA("UnionOperation")
        or part:FindFirstChildOfClass("SpecialMesh") or part:FindFirstChildOfClass("CylinderMesh")) then
        return false
    end
    local cf = part.CFrame
    local normalAxis = small == size.X and cf.RightVector or (small == size.Y and cf.UpVector or cf.LookVector)
    if math.abs(normalAxis.Y) > 0.65 then return false end
    if looksGold(part.Color) then return true end
    local light = part:FindFirstChildWhichIsA("Light")
    return light and light.Enabled and looksGold(light.Color) or false
end
local function sampleCoin()
    local camera = World.CurrentCamera
    if not camera then return nil, "Aguardando câmera" end
    filterCharacter()
    local middle = camera.ViewportSize * 0.5
    local ray = camera:ViewportPointToRay(middle.X, middle.Y)
    local hit = World:Raycast(ray.Origin, ray.Direction * 160, rayParams)
    local part = hit and hit.Instance
    -- Certas moedas não participam do Raycast. Só considera objetos no
    -- centro da câmera e à frente da primeira superfície interceptada.
    local closest = hit and hit.Distance or 160
    for candidate in pairs(coins.visual) do
        if candidate.Parent and candidate.Transparency < 0.99 and candidate.LocalTransparencyModifier < 0.99 then
            local delta = candidate.Position - ray.Origin
            local depth = delta:Dot(ray.Direction)
            if depth > 0 and depth < closest then
                local radius = math.clamp(candidate.Size.Magnitude * 0.26, 0.12, 1.9)
                if (delta - ray.Direction * depth).Magnitude <= radius then
                    part, closest = candidate, depth
                end
            end
        end
    end
    if not part or not part:IsA("BasePart") or part:IsA("Terrain") or not inScene(part) then
        return nil, "Aponte o centro para a moeda"
    end
    if part.Size.Magnitude > 20 or part.Transparency >= 0.99 or part.LocalTransparencyModifier >= 0.99 then
        return nil, "Aproxime-se da moeda visível"
    end
    local id = meshId(part)
    if id then return {kind = "mesh", id = id, text = part.Name .. " · malha"} end
    local key = itemName(part.Name)
    if key ~= "" and not generic[key] then
        return {kind = "name", key = key, text = part.Name .. " · nome"}
    end
    local parent = part.Parent
    if parent and parent ~= World and parent:IsA("Model") then
        key = itemName(parent.Name)
        if key ~= "" and not generic[key] and not coinFolders[key] and #parent:GetChildren() <= 48
            and parent:GetExtentsSize().Magnitude <= 20 then
            return {kind = "name", key = key, text = parent.Name .. " · modelo"}
        end
    end
    -- Nunca procura todas as peças chamadas "Part". Compara a aparência e o grupo.
    return {
        kind = "look", class = part.ClassName, size = part.Size, material = part.Material,
        color = part.Color, shape = part:IsA("Part") and part.Shape or nil,
        parent = itemName(parent.Name), text = part.Name .. " · aparência e grupo",
    }
end
local function matchesSample(o, rule)
    if rule.kind == "name" then return itemName(o.Name) == rule.key end
    if not o:IsA("BasePart") then return false end
    if rule.kind == "mesh" then return meshId(o) == rule.id end
    return o.ClassName == rule.class and (o.Size - rule.size).Magnitude < 0.08
        and o.Material == rule.material and o.Color == rule.color
        and (not rule.shape or o.Shape == rule.shape) and itemName(o.Parent.Name) == rule.parent
end
local function isCoin(o)
    if coins.learned then return matchesSample(o, coins.learned) end
    if opt.coinName ~= "" then return o.Name:lower() == opt.coinName:lower() end
    local name = itemName(o.Name)
    if coinNames[name] then return true end
    if coinFolders[name] then return false end
    if o:GetAttribute("IsAbilityCoin") == true or o:GetAttribute("IsCoin") == true
        or coinNames[norm(o:GetAttribute("PickupType"))] or coinNames[norm(o:GetAttribute("ItemType"))] then
        return true
    end
    for _, tag in ipairs(coinTags) do
        if Tags:HasTag(o, tag) then return true end
    end
    if o.Parent and coinFolders[norm(o.Parent.Name)] and not name:find("spawn", 1, true)
        and name ~= "marker" and name ~= "hitbox" and name ~= "template" then
        return true
    end
    local prompt = o:FindFirstChildOfClass("ProximityPrompt")
    if prompt and coinNames[norm(prompt.ObjectText)] then return true end
    if name:find("spawn", 1, true) or name == "marker" or name == "template" then return false end
    return opt.goldDiscs and goldenDisc(o)
end
local function collected(o)
    return o:GetAttribute("Collected") == true or o:GetAttribute("PickedUp") == true
        or o:GetAttribute("IsCollected") == true or o:GetAttribute("Active") == false
        or o:GetAttribute("Available") == false
end
local function usable(o)
    return o and o:IsA("BasePart") and o.Transparency < 0.99 and o.LocalTransparencyModifier < 0.99
        and not collected(o)
end
local function anchor(o, previous)
    if collected(o) then return nil end
    if o:IsA("BasePart") then return usable(o) and o or nil end
    if o:IsA("Attachment") then
        if usable(o.Parent) then return o end
        return nil
    end
    if usable(o.PrimaryPart) then return o.PrimaryPart end
    if previous and previous:IsDescendantOf(o) and usable(previous) then return previous end
    local part = o:FindFirstChildWhichIsA("BasePart", true)
    if usable(part) then return part end
    if part then
        for _, child in ipairs(o:GetDescendants()) do
            if usable(child) then return child end
        end
    end
    return nil
end

-- A fila é processada em lotes. Novos itens entram por evento.
local function enqueue(o, expand)
    if not coins.active or not o then return end
    local waiting = coins.pending[o]
    if waiting then
        if expand then waiting.expand = true end
        return
    end
    local entry = {obj = o, expand = expand}
    coins.pending[o] = entry
    table.insert(coins.queue, entry)
end
local function indexOne(o)
    if o ~= World and not o:IsDescendantOf(World) then
        coins.candidates[o] = nil
        return
    end
    if state.learning then
        if o:IsA("BasePart") and not o:IsA("Terrain") and o.CanQuery == false
            and o.Size.Magnitude <= 12 and inScene(o) then coins.visual[o] = true end
        return
    end
    if o:IsA("ProximityPrompt") or o:IsA("SpecialMesh") or o:IsA("CylinderMesh") or o:IsA("Light") then
        enqueue(o.Parent, false)
        return
    end
    if not (o:IsA("Model") or o:IsA("BasePart") or o:IsA("Attachment")) or o:IsA("Terrain") then return end
    if isCoin(o) and inScene(o) then
        coins.candidates[o] = coins.candidates[o] or {}
    else
        coins.candidates[o] = nil
    end
end
local function processQueue()
    local q = coins.queue
    if coins.cursor > #q then return end
    local last = math.min(#q, coins.cursor + ((opt.light or opt.smooth) and 149 or 349))
    local budget = os.clock() + ((opt.light or opt.smooth) and 0.001 or 0.002)
    while coins.cursor <= last do
        local entry = q[coins.cursor]
        q[coins.cursor] = false
        coins.cursor += 1
        local o = entry.obj
        coins.pending[o] = nil
        if o == World or o:IsDescendantOf(World) then
            indexOne(o)
            if entry.expand and not (o:IsA("Camera") or o:IsA("Tool") or o:IsA("Accessory")
                or (o:IsA("Model") and o:FindFirstChildOfClass("Humanoid"))) then
                for _, child in ipairs(o:GetChildren()) do enqueue(child, true) end
            end
        end
        if os.clock() >= budget then break end
    end
    if coins.cursor > #q then
        table.clear(q)
        coins.cursor = 1
    elseif coins.cursor > 4096 and coins.cursor > #q / 2 then
        -- Também limita a fila em mapas onde sempre há novos objetos.
        local left = #q - coins.cursor + 1
        table.move(q, coins.cursor, #q, 1)
        for i = #q, left + 1, -1 do q[i] = nil end
        coins.cursor = 1
    end
end
local function removeLabels()
    for _, tag in pairs(coins.labels) do tag.gui:Destroy() end
    table.clear(coins.labels)
    coins.count, coins.shown, coins.distance = 0, 0, nil
end
local function setupCoins()
    coins.active = false
    disconnect(coins.connections)
    removeLabels()
    table.clear(coins.candidates)
    table.clear(coins.visual)
    table.clear(coins.pending)
    table.clear(coins.queue)
    coins.cursor, coins.elapsed = 1, 0
    if not app.alive or not (opt.coins or state.learning) then return end
    coins.active = true
    connect(World.DescendantAdded, function(o) enqueue(o, false) end, coins.connections)
    connect(World.DescendantRemoving, function(o)
        coins.candidates[o], coins.visual[o] = nil, nil
        if o:IsA("ProximityPrompt") or o:IsA("SpecialMesh") or o:IsA("CylinderMesh") or o:IsA("Light") then
            enqueue(o.Parent, false)
        end
    end, coins.connections)
    if not state.learning and not coins.learned and opt.coinName == "" then
        local function changed(o)
            if o:IsDescendantOf(World) then enqueue(o, false) end
        end
        for _, tag in ipairs(coinTags) do
            connect(Tags:GetInstanceAddedSignal(tag), changed, coins.connections)
            connect(Tags:GetInstanceRemovedSignal(tag), changed, coins.connections)
        end
    end
    enqueue(World, true)
end

local rgb = Color3.fromRGB
local C = {
    bg = rgb(18, 12, 32), header = rgb(39, 24, 65), card = rgb(40, 28, 65),
    stroke = rgb(131, 94, 189), muted = rgb(217, 205, 242), text = rgb(239, 248, 249),
    mint = rgb(198, 162, 255), gold = rgb(255, 208, 97), ink = rgb(24, 12, 42),
    blue = rgb(120, 201, 255), red = rgb(255, 124, 128), off = rgb(86, 71, 115),
}
local px, scale = UDim2.fromOffset, UDim2.fromScale
local bold, normal = Enum.Font.GothamBold, Enum.Font.Gotham
local function round(obj, n)
    create("UICorner", obj, {CornerRadius = UDim.new(0, n)})
    return obj
end
local function frame(parent, size, pos, color, radius)
    local f = create("Frame", parent, {
        Size = size, Position = pos, BackgroundColor3 = color or C.bg,
        BackgroundTransparency = color and 0 or 1, BorderSizePixel = 0,
    })
    if radius then round(f, radius) end
    return f
end
local function label(parent, str, size, pos, fontSize, color, font)
    return create("TextLabel", parent, {
        Size = size, Position = pos, BackgroundTransparency = 1, Font = font or normal,
        Text = str, TextSize = fontSize, TextColor3 = color or C.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
end
local function wrap(t)
    t.TextTruncate = Enum.TextTruncate.None
    t.TextWrapped = true
    return t
end
local function button(parent, str, size, pos, bg, textColor, callback)
    local b = round(create("TextButton", parent, {
        Name = str, Text = str, TextSize = 14, Font = bold, Size = size, Position = pos,
        BorderSizePixel = 0, BackgroundColor3 = bg, TextColor3 = textColor or C.text,
        AutoButtonColor = true,
    }), 10)
    if callback then connect(b.Activated, callback) end
    return b
end
local function marker(part)
    local gui = create("BillboardGui", playerGui, {
        Name = "ReduxCoinMarker", ResetOnSpawn = false, Adornee = part,
        Size = px(128, 26), StudsOffsetWorldSpace = Vector3.new(0, 1.45, 0),
        AlwaysOnTop = opt.through, LightInfluence = 0,
    })
    local info = label(gui, "", scale(1, 1), px(0, 0), 13, C.gold, bold)
    info.TextXAlignment = Enum.TextXAlignment.Center
    info.BackgroundColor3, info.BackgroundTransparency = C.bg, 0.14
    round(info, 9)
    return {gui = gui, text = info}
end
local function nested(o)
    local p = o.Parent
    while p and p ~= World do
        if coins.candidates[p] or collected(p) then return true end
        p = p.Parent
    end
    return false
end
local function distanceText(n)
    return tostring(n) .. (n == 1 and " stud" or " studs")
end
local function updateLabels()
    local mine = liveRoot(me.Character)
    if not mine then removeLabels() return end
    local items, used = {}, {}
    local count = 0
    for obj, record in pairs(coins.candidates) do
        if not inScene(obj) or not isCoin(obj) then
            coins.candidates[obj] = nil
        elseif not nested(obj) then
            local part = anchor(obj, record.part)
            record.part = part
            if part then
                local pos = part:IsA("Attachment") and part.WorldPosition or part.Position
                -- A borda e o centro podem ser duas peças no mesmo ponto.
                local cell = string.format("%d/%d/%d", math.round(pos.X * 4), math.round(pos.Y * 4), math.round(pos.Z * 4))
                if not used[cell] then
                    used[cell] = true
                    count += 1
                    local d = (mine.Position - pos).Magnitude
                    if d <= opt.coinRange then table.insert(items, {part = part, dist = d}) end
                end
            end
        end
    end
    table.sort(items, function(a, b) return a.dist < b.dist end)
    local limit = opt.nearest and 1 or ((opt.light or opt.smooth) and math.min(8, opt.limit) or opt.limit)
    local n = math.min(#items, limit)
    coins.count, coins.shown = count, n
    coins.distance = items[1] and math.floor(items[1].dist + 0.5) or nil
    local keep = {}
    for i = 1, n do
        local part = items[i].part
        keep[part] = true
        local tag = coins.labels[part]
        if not tag or tag.gui.Parent == nil then
            tag = marker(part)
            coins.labels[part] = tag
        end
        tag.gui.AlwaysOnTop = opt.through
        tag.text.TextColor3 = i == 1 and C.ink or C.gold
        tag.text.BackgroundColor3 = i == 1 and C.gold or C.bg
        tag.text.Text = "Moeda · " .. distanceText(math.round(items[i].dist))
    end
    for part, tag in pairs(coins.labels) do
        if not keep[part] then
            tag.gui:Destroy()
            coins.labels[part] = nil
        end
    end
end

-- Interface. A área segura do Roblox delimita o painel e os botões.
local gui = create("ScreenGui", playerGui, {
    Name = "CodenameReduxV3UI", DisplayOrder = 100, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local safe = frame(gui, scale(1, 1), px(0, 0))
local window = frame(safe, px(342, 440), px(12, 12), C.bg, 17)
window.Name, window.Active, window.ClipsDescendants = "Painel", true, true
create("UIStroke", window, {Color = C.stroke, Thickness = 1.5})
state.wallpaper=round(create("ImageLabel",window,{
    Name="Obito",Size=scale(1,1),Position=px(0,0),BackgroundTransparency=1,
    ScaleType=Enum.ScaleType.Crop,ImageTransparency=0.33,Active=false,
}),17)
local head = frame(window, UDim2.new(1, 0, 0, 50), px(0, 0), C.header, 17)
frame(head, UDim2.new(1, 0, 0, 16), px(0, 34), C.header)
local handle = frame(head, UDim2.new(1, -98, 1, 0), px(0, 0))
handle.Active = true
local badge = frame(handle, px(33, 33), px(10, 8), C.mint, 10)
label(badge, "CR", scale(1, 1), px(0, 0), 14, C.ink, bold).TextXAlignment = Enum.TextXAlignment.Center
label(handle, "Codename Redux", UDim2.new(1, -53, 0, 21), px(52, 6), 15, C.text, bold)
local mini = button(safe, "TOBI", px(48, 48), px(12, 78), C.header, C.mint)
mini.TextSize=12
create("UIStroke",mini,{Color=C.mint,Thickness=1.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
do
    local icon=round(create("ImageLabel",mini,{Name="Tobi",Size=scale(1,1),Position=px(0,0),
        Active=false,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop,Visible=false}),10)
    local avatar=round(create("ImageLabel",badge,{Name="Tobi",Size=scale(1,1),Position=px(0,0),
        Active=false,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop,Visible=false,ZIndex=2}),10)
    local function syncIcon()
        icon.Visible=icon.IsLoaded and icon.Image~=""
        avatar.Visible=avatar.IsLoaded and avatar.Image~=""
        mini.Text=icon.Visible and "" or "TOBI"
    end
    connect(icon:GetPropertyChangedSignal("IsLoaded"),syncIcon)
    connect(avatar:GetPropertyChangedSignal("IsLoaded"),syncIcon)
    local function loadArt(file,hash,bytes,apply)
        local asset=executorFunction("getcustomasset") or executorFunction("getsynasset")
        if type(asset)~="function" or not executorFunction("writefile") then return end
        local path="Redux_"..hash.."_"..file
        local function valid(data)
            return type(data)=="string" and #data==bytes and data:sub(1,8)==string.char(137,80,78,71,13,10,26,10)
        end
        local ok,data=readExecutorFile(path)
        if not ok or not valid(data) then
            local url="https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/f787e5b40a2604ca58a95945b0fc94c50ca19fd7/"..file
            ok,data=pcall(function() return game:HttpGet(url) end)
            if not ok or not valid(data) or not app.alive then return end
            if not writeExecutorFile(path,data) then return end
        end
        local ready,uri=pcall(asset,path)
        if ready and type(uri)=="string" and app.alive then apply(uri) end
    end
    function state.loadTheme()
        if not task or not task.spawn then return end
        task.spawn(loadArt,"tobi.png","218ed942",84137,function(uri)
            icon.Image,avatar.Image=uri,uri
            syncIcon()
        end)
        task.spawn(loadArt,"fundo.png","b158f9ea",395239,function(uri)
            state.wallpaper.Image=uri
        end)
    end
end
mini.Visible = false
local centerGui = create("ScreenGui", playerGui, {
    Name = "ReduxV3Center", DisplayOrder = 99, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false,
})
local cross = frame(centerGui, px(10, 10), UDim2.new(0.5, -5, 0.5, -5), C.gold, 5)
create("UIStroke", cross, {Thickness = 2, Color = C.bg})
cross.Visible = false

local pages, tabs = {}, {}
local selected = 1
local colors = {C.mint, C.mint, C.blue, C.gold, C.mint, rgb(118,242,192), C.red}
local nav = create("ScrollingFrame", window, {
    Size = UDim2.new(1, -16, 0, 40), Position = px(8, 55),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
    ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
    CanvasSize = px(0,0), Active = true,
})
create("UIListLayout", nav, {
    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,4),
    SortOrder = Enum.SortOrder.LayoutOrder,
})
local statusBox = frame(window, UDim2.new(1, -20, 0, 46), px(10, 101), C.header, 10)
local primary = label(statusBox, "", UDim2.new(1, -18, 0, 21), px(9, 3), 14, C.mint, bold)
local secondary = label(statusBox, "", UDim2.new(1, -18, 0, 18), px(9, 24), 12, C.muted)
local function selectTab(index)
    selected = index
    statusBox.Visible=index~=6
    if state.musicTop then state.musicTop.Visible=index==6 end
    for i, tab in ipairs(tabs) do
        local enabled = index == i
        pages[i].Visible = enabled
        tab.BackgroundColor3, tab.TextColor3 = enabled and colors[i] or C.header, enabled and C.ink or C.text
        tab.BackgroundTransparency=enabled and 0 or 0.10
    end
    primary.TextColor3 = colors[index]
    state.expires = 0
end
for i, name in ipairs({"Habilidades", "Mira", "ESP", "Moedas","Plus","Músicas","TOBI AI"}) do
    tabs[i] = button(nav, name, px(74,40), px(0,0), C.card, C.text,
        function() selectTab(i) end)
    tabs[i].TextSize = 11
    local page = create("ScrollingFrame", window, {
        Name = "Pagina" .. i, Size = UDim2.new(1, -16, 1, -160), Position = px(10, 153),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
        ScrollBarImageColor3 = colors[i], ScrollingDirection = Enum.ScrollingDirection.Y,
        CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    })
    create("UIListLayout", page, {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder})
    if i==6 then
        page.Size=UDim2.new(1,-16,1,-196)
        page.Position=px(10,190)
        page.ScrollBarThickness=3
    end
    pages[i] = page
end
local skillPage, aimPage, espPage, coinPage = pages[1], pages[2], pages[3], pages[4]
local function pageColor(page)
    return page == pages[7] and C.red or ((page == skillPage or page == aimPage) and C.mint or (page == espPage and C.blue or C.gold))
end
selectTab(1)
local dock = frame(safe, px(246, 52), px(75, 60), C.bg, 13)
dock.Name, dock.Visible = "Atalhos", false
create("UIStroke", dock, {Color = C.stroke, Thickness = 1})
local grip = frame(dock, px(38, 52), px(0, 0))
grip.Active = true
for i = 0, 2 do frame(grip, px(15, 2), px(11, 19 + 6*i), C.muted, 1) end
local strip = frame(safe, UDim2.new(1, -16, 0, 34), UDim2.new(0.5, 0, 0, 4), C.bg, 12)
strip.Name, strip.Visible, strip.AnchorPoint = "Avisos", false, Vector2.new(0.5,0)
create("UISizeConstraint", strip, {MaxSize = Vector2.new(330,34)})
local alertText = label(strip, "", UDim2.new(1,-14,1,0), px(7,0), 14, C.text, bold)
alertText.TextXAlignment = Enum.TextXAlignment.Center

-- Nível da conta. Somente dados locais replicados, sem consultas ao servidor.
do
    local subtitle = label(handle, "", UDim2.new(1,-53,0,15), px(52,27), 11, C.mint, bold)
    local hud = frame(safe, px(124,25), px(12,42), C.header, 10)
    hud.Name, hud.Visible, hud.ZIndex = "NivelLocal", false, 5
    create("UIStroke",hud,{Color=C.stroke,Thickness=1})
    local value = label(hud,"",scale(1,1),px(0,0),11,C.mint,bold)
    value.TextXAlignment = Enum.TextXAlignment.Center
    value.Size=UDim2.new(1,-8,1,-4)
    value.Position=px(4,2)
    create("UITextSizeConstraint",value,{MinTextSize=8,MaxTextSize=11})
    local keys = {characterlevel=3,playerlevel=1,accountlevel=2,level=3,nivel=4,lvl=5,lv=6}
    local xpKeys={
        generatorstolevelup="count", generatorsneededfornextlevel="count", generatorstonextlevel="count",
        xpremainingfornextlevel="left", xpneededtolevelup="left", remainingxp="left", xptonextlevel="left",
        xppergenerator="reward", generatorxp="reward", experiencepergenerator="reward",
        currentxp="current", xp="current", experience="current", levelexp="current", exp="current",
        requiredxp="goal", maxxp="goal", xpneeded="goal", xpfornextlevel="goal", maxexp="goal",
    }
    local folders = {leaderstats=1,playerdata=2,data=3,stats=4,profile=5,playerstats=6,progression=7,progress=8,account=9,attributes=10,playerprofile=11}
    local function readPanel(accept)
        if not playerGui then return end
        local others={}
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=me then others[norm(p.Name)]=true end
        end
        local function visit(obj,depth,localPanel)
            if depth>12 or obj==gui or obj==centerGui then return end
            if obj:IsA("ScreenGui") then
                if not obj.Enabled then return end
            elseif not obj:IsA("GuiObject") or not obj.Visible then return end
            local k=norm(obj.Name)
            local owner=obj:GetAttribute("UserId") or obj:GetAttribute("PlayerUserId")
            if owner and tostring(owner)~=tostring(me.UserId) then return end
            if others[k] or k:find("otherplayer") or k:find("opponent") or k:find("spectat") or k:find("inspect") or k:find("enemy") then return end
            if k:find("leaderboard") or k:find("playerlist") or k:find("shop") or k:find("chat") or k:find("roster") then return end
            localPanel=localPanel or k:find("profile") or k:find("progress") or k:find("playerinfo") or k:find("hud") or k:find("stats") or k:find("perfil")
            if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and obj.AbsoluteSize.X>0 then
                local t=trim(obj.ContentText):lower():gsub("í","i"):gsub("Í","i")
                t=t:gsub(" "," "):gsub("%s+"," ")
                if localPanel then
                    local level=t:match("%f[%a]nivel%s*[:%.%-]?%s*(%d+)%f[%D]") or t:match("%f[%a]level%s*[:%.%-]?%s*(%d+)%f[%D]") or t:match("%f[%a]lvl?%.?%s*:?%s*(%d+)%f[%D]")
                    if level then accept("level",level,500,obj.Parent) end
                end
                local prefix,num=t:match("^([a-z]+)[%s%.:]+(%d+)$")
                if prefix and keys[prefix] and (localPanel or keys[k] or k:find("level")) then accept("level",num,500,obj.Parent) end
                if localPanel and (keys[k] or xpKeys[k]) then accept(k,t,500,obj.Parent) end
                if localPanel and (k:find("xp") or k:find("experience") or t:find("xp")) then
                    local a,b=t:match("^%s*(%d+)%s*/%s*(%d+)%s*x?p?%s*$")
                    if not a then a,b=t:match("^xp%s*:?%s*(%d+)%s*/%s*(%d+)$") end
                    if not a then a,b=t:match("xp%s*:?%s*(%d+)%s*/%s*(%d+)") end
                    if not a then a,b=t:match("(%d+)%s*/%s*(%d+)%s*xp") end
                    if a and tonumber(b)>0 then accept("xp",a,500,obj) accept("maxxp",b,500,obj) end
                end
            end
            for _,child in ipairs(obj:GetChildren()) do visit(child,depth+1,localPanel) end
        end
        for _,screen in ipairs(playerGui:GetChildren()) do
            if screen:IsA("ScreenGui") and screen.Name~="TouchGui" then visit(screen,0,false) end
        end
    end
    local function readLevel()
        local best, rank = nil, math.huge
        local stats, ranks = {}, {}
        local sources={}
        local function accept(name,v,base,source)
            local key=norm(name)
            local stat=xpKeys[key]
            if stat then
                local num=type(v)=="number" and v or (type(v)=="string" and tonumber(v))
                if (stat=="current" or stat=="goal") and num and num>=0 and num<math.huge then
                    local group=sources[source] or {rank=base}
                    sources[source]=group
                    group[stat]=num
                    return
                end
                if num and num>=0 and num<math.huge and base<(ranks[stat] or math.huge)
                    and (stat~="count" or num%1==0) and (num>0 or (stat~="goal" and stat~="reward")) then
                    stats[stat],ranks[stat]=num,base
                end
                return
            end
            local priority=keys[key]
            if not priority or base+priority>=rank then return end
            if type(v)=="string" then
                v=trim(v):lower():gsub("í","i"):gsub("Í","i")
                local prefix,digits=v:match("^([a-z]*)[%.:%s]*(%d+)$")
                if not digits or (prefix~="" and not keys[prefix]) then return end
                v=tonumber(digits)
            end
            if type(v)=="number" and v>=0 and v%1==0 then
                best,rank=v,base+priority
            end
        end
        local function inspect(root,base,depth)
            for name,v in pairs(root:GetAttributes()) do accept(name,v,base,root) end
            for _,child in ipairs(root:GetChildren()) do
                local key=norm(child.Name)
                if (keys[key] or xpKeys[key]) and (child:IsA("IntValue") or child:IsA("NumberValue") or child:IsA("StringValue")) then
                    accept(child.Name,child.Value,base,root)
                elseif depth<4 and folders[key] and (child:IsA("Folder") or child:IsA("Configuration")) then
                    inspect(child,base+folders[key]*10,depth+1)
                end
            end
        end
        inspect(me,0,0)
        if me.Character then inspect(me.Character,200,0) end
        local function remaining()
            local result,priority=nil,math.huge
            for _,g in pairs(sources) do
                if g.goal and g.goal>0 and g.current and g.current<=g.goal and g.rank<priority then
                    result,priority=g.goal-g.current,g.rank
                end
            end
            return result
        end
        if (opt.showLv and not best) or (opt.showGen and not (stats.count or stats.left or remaining())) then
            readPanel(accept)
        end
        if stats.count then return best,stats.count,false end
        local left=stats.left or remaining()
        local reward=stats.reward or tonumber(opt.xpReward)
        if state then state.needXP=left==nil and opt.xpLeft=="" state.needReward=not reward end
        local manualLeft=left==nil
        local manual=manualLeft or not stats.reward
        left=left or tonumber(opt.xpLeft)
        if left==0 then return best,0,manualLeft end
        if left and reward and reward>0 and left/reward<math.huge then
            return best,math.ceil(left/reward),manual
        end
        return best,nil,false
    end
    local last
    local function updateLevel()
        local n,count,manual=readLevel()
        local cache=state.progress
        if not cache or cache.ch~=me.Character or cache.reward~=opt.xpReward or cache.left~=opt.xpLeft
            or cache.override~=opt.manualLv or (n and cache.n and n~=cache.n) then
            cache={ch=me.Character,reward=opt.xpReward,left=opt.xpLeft,override=opt.manualLv}
            state.progress=cache
        end
        local now=os.clock()
        if n then cache.n,cache.nt=n,now end
        if count then cache.count,cache.ct,cache.manual=count,now,manual end
        local lv=n and tostring(n) or (opt.manualLv~="" and opt.manualLv.."*" or "?")
        local gen=count and (tostring(count)..(manual and "*" or "")) or "?"
        if lv=="?" and cache.n and now-cache.nt<60 then lv=tostring(cache.n).."~" end
        if gen=="?" and cache.count and now-cache.ct<60 then gen=tostring(cache.count)..(cache.manual and "*" or "").."~" end
        if state.progressHelp then
            local hints={}
            if opt.showLv and lv=="?" then table.insert(hints,"Abra seu perfil ou informe o nível.") end
            if opt.showGen and gen=="?" then
                if state.needXP then table.insert(hints,"Falta o XP restante.") end
                if state.needReward then table.insert(hints,"Informe o XP por gerador.") end
            end
            state.progressHelp.Text=#hints>0 and table.concat(hints," ") or "LV = nível • GEN = geradores até subir. * manual • ~ última leitura."
        end
        local parts={}
        if opt.showLv then table.insert(parts,"LV "..lv) end
        if opt.showGen then table.insert(parts,"GEN "..gen) end
        local str=table.concat(parts," · ")
        if str~="" then
            hud.Size=px(124,25)
            value.TextScaled=true
        end
        hud.Visible=mini.Visible and str~=""
        if str~=last then
            last=str
            subtitle.Text=str~="" and str or "V3.9   /   MOBILE"
            value.Text=str
        end
    end
    hud.Active=true
    state.levelHud=hud
    state.refreshLevel=updateLevel
    connect(mini:GetPropertyChangedSignal("Visible"),function() hud.Visible=mini.Visible and (opt.showLv or opt.showGen) end)
    table.insert(paint,function()
        if not opt.showLv and not opt.showGen then
            subtitle.Text="V3.9   /   MOBILE"
            hud.Visible=false
            last=nil
        end
    end)
    updateLevel()
    local elapsed=0
    connect(Run.Heartbeat,function(dt)
        elapsed=elapsed+dt
        if elapsed>=((opt.light or opt.smooth) and 2 or 1) and (opt.showLv or opt.showGen) then elapsed=0 updateLevel() end
    end)
end

local tracker
local function pointDown(io)
    return io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1
end
local function released(start, io)
    return io == start or (start.UserInputType == Enum.UserInputType.MouseButton1
        and io.UserInputType == Enum.UserInputType.MouseButton1)
end
local function stopDrag(cancel)
    local prior = tracker
    tracker = nil
    if prior and prior.finish then prior.finish(cancel, prior.moved) end
end
local function drag(io, update, finish)
    if tracker or not pointDown(io) then return false end
    tracker = {start = io, origin = io.Position, update = update, finish = finish, moved = false}
    return true
end
connect(Input.InputChanged, function(io)
    local t = tracker
    if not t or (t.start ~= io and not (t.start.UserInputType == Enum.UserInputType.MouseButton1
        and io.UserInputType == Enum.UserInputType.MouseMovement)) then return end
    if io.UserInputState == Enum.UserInputState.Cancel then stopDrag(true) return end
    local d = io.Position - t.origin
    if d.Magnitude > 5 then t.moved = true end
    t.update(io.Position, d, t.moved)
end)
connect(Input.InputEnded, function(io)
    if tracker and released(tracker.start, io) then stopDrag(io.UserInputState == Enum.UserInputState.Cancel) end
end)
local function setPosition(obj, x, y)
    local s = safe.AbsoluteSize
    x = math.clamp(x, 4, math.max(4, s.X - obj.Size.X.Offset - 4))
    y = math.clamp(y, 4, math.max(4, s.Y - obj.Size.Y.Offset - 4))
    obj.Position = px(math.floor(x), math.floor(y))
end
local function draggable(bar, obj, tap)
    connect(bar.InputBegan, function(io)
        local origin = obj.Position
        drag(io, function(_, d, moved)
            if moved then setPosition(obj, origin.X.Offset + d.X, origin.Y.Offset + d.Y) end
        end, function(cancel, moved)
            if tap and not cancel and not moved then tap() end
        end)
    end)
end
draggable(state.levelHud,state.levelHud)
local function layout(center)
    local s = safe.AbsoluteSize
    if s.X < 40 or s.Y < 40 then return end
    stopDrag(true)
    local w, h = math.min(408, s.X - 12), math.min(530, s.Y - 12)
    local hud=state.levelHud
    setPosition(hud,center and 12 or hud.Position.X.Offset,center and 42 or hud.Position.Y.Offset)
    window.Size = px(w, h)
    tabs[1].Text = w < 396 and "Skills" or "Habilidades"
    tabs[6].Text = w < 292 and "Som" or "Músicas"
    for _,tab in ipairs(tabs) do tab.TextSize=w<350 and 11 or 12 end
    if type(state.musicLayout)=="function" then pcall(state.musicLayout,center) end
    dock.Size = px(math.min(246, s.X-10), 52)
    setPosition(dock,dock.Position.X.Offset,dock.Position.Y.Offset)
    if center then
        if s.X<320 then setPosition(dock,12,116) else setPosition(dock,74,78) end
    end
    if center then
        setPosition(window, (s.X - w) / 2, (s.Y - h) / 2)
    else
        setPosition(window, window.Position.X.Offset, window.Position.Y.Offset)
    end
    setPosition(mini, mini.Position.X.Offset, mini.Position.Y.Offset)
end
do
    local centered=false
    local function resize()
        layout(not centered)
        centered=safe.AbsoluteSize.X>=40 and safe.AbsoluteSize.Y>=40
    end
    connect(safe:GetPropertyChangedSignal("AbsoluteSize"),resize)
    resize()
end
local function minimize(value)
    state.minimized = value
    if type(state.musicMini)=="function" then pcall(state.musicMini) end
    window.Visible, mini.Visible = not value, value
    dock.Visible = value and opt.dock
    if type(state.paintAim)=="function" then pcall(state.paintAim) end
    strip.Visible = false
end
draggable(handle, window)
draggable(grip, dock)
draggable(mini, mini, function() minimize(false) end)
button(head, "−", px(42, 40), UDim2.new(1, -94, 0, 5), C.card, C.text, function() minimize(true) end).TextSize = 22
button(head, "×", px(42, 40), UDim2.new(1, -47, 0, 5), C.card, C.red, function() app.destroy() end).TextSize = 22
connect(Input.WindowFocusReleased, function() stopDrag(true) end)

-- Botões, campos e controles deslizantes compartilham a mesma configuração.
local order = 0
local function row(page, height, plain)
    order += 1
    local f = frame(page, UDim2.new(1, -6, 0, height), px(0, 0), C.card, 11)
    f.BackgroundTransparency=plain and 0.44 or 0.19
    f.LayoutOrder = order
    return f
end
local function hint(page, text, height)
    local f = row(page, height or 44, true)
    f.BackgroundTransparency=0.28
    return wrap(label(f, text, UDim2.new(1, -12, 1, 0), px(6, 0), 13, C.muted))
end
local function action(page, text, color, cb)
    return button(row(page, 45, true), text, scale(1, 1), px(0, 0), color, C.ink, cb)
end
local function toggle(page, text, key, after)
    local f = row(page, 48)
    f.Name = key
    wrap(label(f, text, UDim2.new(1, -80, 1, 0), px(12, 0), 14, C.text, bold))
    local rail = frame(f, px(46, 26), UDim2.new(1, -58, 0.5, -13), C.off, 13)
    local pin = frame(rail, px(20, 20), px(3, 3), C.text, 10)
    local color = pageColor(page)
    local function update()
        rail.BackgroundColor3 = opt[key] and color or C.off
        pin.BackgroundColor3 = opt[key] and C.ink or C.text
        pin.Position = px(opt[key] and 23 or 3, 3)
    end
    local target = button(f, "", scale(1, 1), px(0, 0), C.card, C.text, function()
        opt[key] = not opt[key]
        if after then after(opt[key]) end
        if key=="light" then refresh() end
        update()
    end)
    target.Name, target.BackgroundTransparency = "Alternar", 1
    table.insert(paint, update)
end
local function slider(page, text, key, low, high, step, unit)
    local f = row(page, 68)
    f.Name = key
    local accent = pageColor(page)
    label(f, text, UDim2.new(1, -104, 0, 22), px(12, 3), 14, C.text, bold)
    local readout = label(f, "", px(94, 22), UDim2.new(1, -104, 0, 3), 14, accent, bold)
    readout.TextXAlignment = Enum.TextXAlignment.Right
    local area = frame(f, UDim2.new(1, -94, 0, 41), px(47, 25))
    area.Active = true
    local track = frame(area, UDim2.new(1, -14, 0, 6), px(7, 17), C.off, 3)
    local fill = frame(track, scale(0, 1), px(0, 0), accent, 3)
    local knob = frame(track, px(17, 17), px(0, -5), accent, 9)
    local function update()
        local ratio = (opt[key] - low) / (high - low)
        readout.Text = unit == "ds" and string.format("%.1f s",opt[key]/10) or (tostring(opt[key]) .. unit)
        fill.Size = scale(ratio, 1)
        knob.Position = UDim2.new(ratio, -8, 0.5, -8)
    end
    local function change(value)
        opt[key] = math.clamp(low + math.round((value - low) / step) * step, low, high)
        update()
    end
    local function move(position)
        if track.AbsoluteSize.X < 1 then return end
        local ratio = math.clamp((position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        change(low + ratio * (high - low))
    end
    connect(area.InputBegan, function(io)
        if drag(io, move, function() page.ScrollingEnabled = true end) then
            page.ScrollingEnabled = false
            move(io.Position)
        end
    end)
    button(f, "−", px(39, 38), px(5, 25), C.stroke, C.text, function() change(opt[key] - step) end).TextSize = 19
    button(f, "+", px(39, 38), UDim2.new(1, -44, 0, 25), C.stroke, C.text, function() change(opt[key] + step) end).TextSize = 18
    table.insert(paint, update)
end
local function fieldRow(page, text, key, placeholder, apply)
    local f = row(page, 78)
    f.Name = key
    label(f, text, UDim2.new(1, -20, 0, 24), px(12, 3), 13, C.text, bold)
    local box = round(create("TextBox", f, {
        Name = "Entrada", Size = UDim2.new(1, -16, 0, 40), Position = px(8, 30),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Text = opt[key], TextSize = 14,
        TextColor3 = C.text, PlaceholderText = placeholder, PlaceholderColor3 = C.muted,
        ClearTextOnFocus = false, Font = normal, MultiLine = false,
    }), 8)
    connect(box.FocusLost, function()
        if not app.alive then return end
        local s = trim(box.Text)
        if #s > 96 then note("Esse nome é longo demais.") else apply(s) end
        box.Text = opt[key]
    end)
    table.insert(paint, function() box.Text = opt[key] end)
end

-- Equipes e dados exibidos pelo cliente. Um papel desconhecido fica neutro.
local roleTitles = {K = "Killer", S = "Sobrevivente", X = "Fora da rodada", ["?"] = "Sem equipe"}
local roleColors = {K = C.red, S = rgb(102,238,181), ["?"] = C.muted}
local function actorName(p, ch)
    if not ch then return nil end
    for _, key in ipairs({"ActorName", "CharacterName", "SurvivorName", "KillerName", "CharacterId", "Actor", "Personagem"}) do
        local val = field(ch, key) or field(p, key)
        if type(val) == "string" and trim(val) ~= "" and #val <= 50 and val ~= p.Name then return val end
    end
    if ch.Name ~= p.Name and ch.Name ~= p.DisplayName and not generic[norm(ch.Name)] and norm(ch.Name) ~= "character" then
        return ch.Name
    end
    return nil
end
local function hpPercent(h)
    if not h then return 0 end
    local now,limit=h.Health,h.MaxHealth
    if limit<=0 or limit>=math.huge or now~=now then return 0 end
    return math.clamp(math.round(now*100/limit),0,100)
end
local function direction(offset)
    local cam = World.CurrentCamera
    if not cam then return "" end
    local d = cam.CFrame:VectorToObjectSpace(offset)
    if math.abs(d.X) + math.abs(d.Z) < 1 then return "aqui" end
    if math.abs(d.X) > math.abs(d.Z) then return d.X < 0 and "esquerda" or "direita" end
    return d.Z > 0 and "atrás" or "à frente"
end
local power = {pulse = 0, lamp = nil, beacon = nil, beaconGui = nil, focus = nil, focusTime = 0}
local radar = {marks = {}, shown = 0, closest = nil, users = {}, mine = "?", overrides = {}, info = ""}
local function clearMark(p)
    local mark = radar.marks[p]
    if not mark then return end
    if mark.line then mark.line:Destroy() end
    mark.gui:Destroy()
    radar.marks[p] = nil
end
local function clearRadar()
    for p in pairs(radar.marks) do clearMark(p) end
    radar.shown, radar.closest, radar.info = 0, nil, ""
    table.clear(radar.users)
    strip.Visible = false
end
local function showMark(rec)
    local p, ch, part = rec.p, rec.ch, rec.root
    local color = roleColors[rec.role] or C.muted
    local onlyHP = opt.health and not opt.players and power.pulse<=0
    local hpColor = rec.hp<=25 and C.red or (rec.hp<=55 and C.gold or rgb(102,238,181))
    local m = radar.marks[p]
    if m and (m.ch ~= ch or not m.gui.Parent) then clearMark(p) m = nil end
    if not m then
        local tag = create("BillboardGui", playerGui, {
            Name = "ReduxPlayerMarker", Adornee = part, ResetOnSpawn = false,
            Size = px(180, 45), LightInfluence = 0, StudsOffsetWorldSpace = Vector3.new(0, 3.85, 0),
        })
        local box = frame(tag, scale(1, 1), px(0, 0), C.bg, 9)
        box.BackgroundTransparency = 0.12
        local title = label(box, "", UDim2.new(1,-10,0,19), px(5,1), 13, color, bold)
        local caption = label(box, "", UDim2.new(1,-8,0,17), px(4,19), 12, C.text)
        title.TextXAlignment, caption.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
        local bar = frame(box, UDim2.new(1,-16,0,3), px(8,38), C.stroke, 2)
        local fill = frame(bar, scale(1,1), px(0,0), color, 2)
        local points=label(box,"",UDim2.new(1,-8,0,18),px(4,36),13,C.text,bold)
        points.TextXAlignment=Enum.TextXAlignment.Center
        m = {points=points,ch=ch, gui=tag, title=title, caption=caption, bar=bar, fill=fill}
        radar.marks[p] = m
    end
    m.gui.Adornee, m.gui.AlwaysOnTop = part, opt.playerWalls
    local who = rec.actor or p.DisplayName or p.Name
    if opt.names and rec.actor then who = rec.actor .. " · " .. (p.DisplayName or p.Name) end
    if not opt.names then who = rec.actor or roleTitles[rec.role] end
    m.title.Text, m.title.TextColor3 = who, color
    local title = roleTitles[rec.role]
    if not opt.names and not rec.actor then title = "" else title ..= " · " end
    m.caption.Text = title .. distanceText(rec.dist)
    m.caption.Visible=not onlyHP
    m.title.Visible=not onlyHP
    m.points.Visible,m.bar.Visible=opt.health,opt.health
    m.gui.Size=onlyHP and px(148,30) or px(180,opt.health and 62 or 40)
    if opt.health then
        m.points.Position=px(4,onlyHP and 2 or 36)
        m.points.Text=rec.points.." HP  ·  "..rec.hp.."%"
        m.points.TextColor3=hpColor
        m.bar.Position=px(8,onlyHP and 22 or 55)
        m.fill.Size,m.fill.BackgroundColor3=scale(rec.hp/100,1),hpColor
    end
    if not onlyHP and opt.outlines and not (opt.light or opt.smooth) then
        if not m.line or not m.line.Parent then
            m.line = create("Highlight", ch, {
                Name="ReduxOutline", Adornee=ch, FillTransparency=0.87, OutlineTransparency=0.04,
            })
        end
        m.line.OutlineColor, m.line.FillColor = color, color
        m.line.DepthMode = opt.playerWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    elseif m.line then
        m.line:Destroy()
        m.line = nil
    end
end
local function resolveRole(p, ch)
    local manual = radar.overrides[p]
    if manual and manual.ch ~= ch then radar.overrides[p], manual = nil, nil end
    local r = role(p, ch)
    if r == "X" and not manual then return r end
    return manual and manual.value or r
end
local function scanPlayers()
    local mine = liveRoot(me.Character)
    if not mine then radar.mine = "?" clearRadar() return end
    radar.mine = resolveRole(me, me.Character)
    local list = {}
    local nearest
    for _, p in ipairs(Players:GetPlayers()) do
        local ch = p.Character
        local root = p ~= me and liveRoot(ch)
        if root then
            local kind = resolveRole(p, ch)
            if kind ~= "X" or selected==3 or opt.health or opt.players then
                local delta = root.Position - mine.Position
                local h=ch:FindFirstChildOfClass("Humanoid")
                local hp,maxHP=h.Health,h.MaxHealth
                for _,src in ipairs({ch,h,p}) do
                    local a=src:GetAttribute("Health") or src:GetAttribute("HP")
                    local b=src:GetAttribute("MaxHealth") or src:GetAttribute("MaxHP")
                    if type(a)=="number" and type(b)=="number" and b>0 and a>=0 and a<=b then
                        hp,maxHP=a,b
                        break
                    end
                end
                local rec = {p=p, ch=ch, root=root, role=kind, dist=math.round(delta.Magnitude),
                    points=math.ceil(hp).."/"..math.ceil(maxHP), hp=math.clamp(math.round(100*hp/math.max(1,maxHP)),0,100), actor=actorName(p, ch)}
                table.insert(list, rec)
                local rival = (kind == "K" and (radar.mine == "S" or radar.mine == "?"))
                    or (kind == "S" and radar.mine == "K")
                if rival and (not nearest or rec.dist < nearest.dist) then nearest = rec end
            end
        end
    end
    table.sort(list, function(a,b) return a.dist < b.dist or (a.dist == b.dist and a.p.Name < b.p.Name) end)
    local keep, shown = {}, 0
    local pulsing = power.pulse > 0
    for _, rec in ipairs(list) do
        local filter = (rec.role=="X" and opt.unknown) or (rec.role == "K" and opt.killers) or (rec.role == "S" and opt.survivors)
            or (rec.role == "?" and opt.unknown)
        if (pulsing or ((opt.players or opt.health) and filter)) and rec.dist <= opt.playerRange
            and (pulsing or not opt.onePlayer or shown == 0) then
            showMark(rec)
            keep[rec.p], shown = true, shown + 1
        end
    end
    for p in pairs(radar.marks) do if not keep[p] then clearMark(p) end end
    radar.shown, radar.users, radar.closest = shown, list, nearest
    radar.info = ""
    if nearest and opt.alerts and nearest.dist <= opt.danger then
        radar.info = roleTitles[nearest.role] .. " · " .. distanceText(nearest.dist)
            .. " · " .. direction(nearest.root.Position - mine.Position)
    end
end
connect(Players.PlayerRemoving, function(p)
    clearMark(p)
    radar.overrides[p] = nil
end)

toggle(espPage,"Nível flutuante","showLv",function() state.refreshLevel() end)
toggle(espPage,"Geradores restantes","showGen",function() state.refreshLevel() end)
state.progressHelp=hint(espPage,"Lendo nível e XP…",78)
action(espPage,"Reexibir LV e GEN",C.mint,function()
    opt.showLv,opt.showGen=true,true
    setPosition(state.levelHud,12,42)
    refresh()
    state.refreshLevel()
end)
toggle(espPage, "ESP de jogadores", "players")
toggle(espPage, "ESP de vida • HP e barra", "health")
hint(espPage,"Arraste LV/GEN ao minimizar. Abra seu perfil com XP. ? = sem dados. ~ = última leitura por até 60 s. * = valor manual, atualize ao ganhar XP.",108)
do
    local function input(key,title)
        fieldRow(espPage,title,key,"Vazio = automático",function(s)
            if s=="" then opt[key]="" state.refreshLevel() return end
            local n=tonumber((s:gsub(",",".")))
            if not n or not (n>=0 and n<math.huge) or (n==0 and key=="xpReward") then
                note("Confira o valor de XP")
                return
            end
            opt[key]=tostring(n) state.refreshLevel()
        end)
    end
    fieldRow(espPage,"Nível manual","manualLv","Opcional",function(s)
        if s=="" or (#s<=7 and s:match("^%d+$")) then opt.manualLv=s state.refreshLevel() else note("Nível inválido") end
    end)
    input("xpReward","XP por gerador completo")
    input("xpLeft","XP que falta para subir de nível")
end
toggle(espPage, "Killers", "killers")
toggle(espPage, "Sobreviventes", "survivors")
toggle(espPage, "Lobby e sem equipe", "unknown")
toggle(espPage, "Mostrar nome do jogador", "names")

toggle(espPage, "Contorno colorido", "outlines")
toggle(espPage, "Ver através de paredes", "playerWalls")
toggle(espPage, "Só o mais próximo", "onePlayer")
slider(espPage, "Alcance", "playerRange", 25, 1000, 25, " studs")
toggle(espPage, "Avisar quando o rival se aproxima", "alerts")
slider(espPage, "Distância do aviso", "danger", 10, 150, 5, " studs")
hint(espPage, "Vermelho indica killer, verde indica sobrevivente e cinza indica equipe desconhecida. O modo leve oculta os contornos.", 70)
local rosterTitle = hint(espPage, "Marcação manual para esta rodada. Toque em um nome para alternar entre automático, killer e sobrevivente.", 64)
local roster = {}
local function showRoster()
    local team = {}
    if liveRoot(me.Character) then table.insert(team, me) end
    for _, rec in ipairs(radar.users) do table.insert(team, rec.p) end
    table.sort(team, function(a,b)
        if a == me then return b ~= me end
        if b == me then return false end
        return a.Name < b.Name
    end)
    for i,p in ipairs(team) do
        if not roster[i] then
            local item = {root=row(espPage,44)}
            item.btn = button(item.root, "", scale(1,1), px(0,0), C.card, C.text, function()
                local player = item.player
                if not player or not liveRoot(player.Character) then return end
                local old = radar.overrides[player]
                local val = "K"
                if old then val = old.value == "K" and "S" or nil end
                radar.overrides[player] = val and {ch=player.Character, value=val} or nil
                scanPlayers()
                showRoster()
            end)
            item.btn.TextTruncate = Enum.TextTruncate.AtEnd
            roster[i] = item
        end
        local r = roster[i]
        local kind = resolveRole(p,p.Character)
        r.player, r.root.Visible = p, true
        r.btn.TextColor3 = roleColors[kind] or C.muted
        r.btn.Text = (p == me and "Você" or p.Name) .. "  ·  " .. roleTitles[kind]
            .. (radar.overrides[p] and "  (manual)" or "  (auto)")
    end
    for i=#team+1,#roster do roster[i].root.Visible, roster[i].player = false,nil end
    rosterTitle.Parent.Visible = #team > 0
end

-- As três ações locais independem do nome ou da skin do personagem.
local function clearBeacon()
    if power.beaconGui then power.beaconGui:Destroy() end
    if power.beacon then power.beacon:Destroy() end
    power.beacon, power.beaconGui, power.beaconText = nil, nil, nil
end
local function clearFocus()
    if power.focus then power.focus:Destroy() end
    power.focus, power.focusTime = nil, 0
end
local function clearPowers()
    clearBeacon()
    clearFocus()
    if power.lamp then power.lamp:Destroy() end
    power.lamp, power.pulse = nil, 0
end
local function beginPulse()
    if not liveRoot(me.Character) then note("Aguardando seu personagem") return end
    power.pulse = power.pulse > 0 and 0 or 6
    scanPlayers()
end
local function switchLamp()
    if power.lamp then
        power.lamp:Destroy()
        power.lamp = nil
        return
    end
    local mine = liveRoot(me.Character)
    if not mine then note("Aguardando seu personagem") return end
    power.lamp = create("PointLight", mine, {
        Name = "ReduxLight", Color = rgb(248, 248, 225), Brightness = 2, Range = 36, Shadows = false,
    })
end
local function switchBeacon()
    if power.beacon then clearBeacon() return end
    local mine = liveRoot(me.Character)
    if not mine then note("Aguardando seu personagem") return end
    local anchorPoint = create("Attachment", World.Terrain, {Name="ReduxBeacon"})
    anchorPoint.WorldPosition = mine.Position
    power.beacon = anchorPoint
    power.beaconGui = create("BillboardGui", playerGui, {
        Name = "ReduxWaypoint", ResetOnSpawn = false, Adornee = anchorPoint,
        Size = px(156,30), StudsOffsetWorldSpace = Vector3.new(0,2.6,0), AlwaysOnTop = true, LightInfluence = 0,
    })
    local plate = frame(power.beaconGui,scale(1,1),px(0,0),C.blue,10)
    power.beaconText = label(plate,"Voltar aqui",scale(1,1),px(0,0),13,C.ink,bold)
    power.beaconText.TextXAlignment = Enum.TextXAlignment.Center
end

-- Mira do cliente. Só acompanha NPCs explicitamente marcados na experiência autorizada.
-- Só altera a orientação da câmera. Não atira nem muda a posição de ninguém.
-- A solicitação contínua pertence ao botão. Perder um alvo, ficar sem foco
-- ou renascer só descarta a referência ao personagem da rodada anterior.
local aim={remaining=0,kind=1,held=nil,latched=false,focus=true,target=nil,next=0,
    message="Mira desligada",status="Pronta"}
function aim.manual()
    return opt.aim and (not opt.hold or (opt.pressOnly and aim.held~=nil) or (not opt.pressOnly and aim.latched))
end
function aim.drop()
    aim.turnTime=0
    aim.target,aim.next,aim.turnSign,aim.velocity,aim.part=nil,0,nil,nil,nil
end
local function stopAim(message)
    aim.remaining,aim.held,aim.pointer=0,nil,nil
    aim.drop()
    aim.status="Aguardando"
    aim.message=message or "Mira desligada"
end
local function readyToPlay()
    return app.alive and not state.learning and aim.focus and not Input:GetFocusedTextBox()
        and not state.picking and liveRoot(me.Character)~=nil
end
local function beginAim(kind)
    if not kind or kind==0 or not readyToPlay() or opt.pause or aim.manual() then return end
    aim.drop()
    aim.kind,aim.remaining=kind,opt.duration/10
end
aim.parts={"Cabeça","Peito","Joelho","Pernas","Quadril"}
function aim.point(ch,root)
    local part=opt.body
    local function get(name)
        local v=ch:FindFirstChild(name)
        if v and v:IsA("BasePart") then return v end
    end
    if part==1 then return get("Head") or root end
    if part==2 then return get("UpperTorso") or get("Torso") or root end
    if part==5 then return get("LowerTorso") or root end
    local leg=get("RightLowerLeg") or get("LeftLowerLeg") or get("Right Leg") or get("Left Leg")
    if not leg then return root end
    local y=part==3 and (leg.Name:find("Lower") and 0.48 or 0) or -0.24
    return leg,leg.CFrame.UpVector*(leg.Size.Y*y)
end
-- Em terceira pessoa, a câmera orbita o foco. Usar só a lente como
-- referência inverte a direção de quem está entre ela e o avatar.
function aim.pivot(cam,cf,mine)
    local focus=cam.Focus and cam.Focus.Position
    if focus then
        local arm=focus-cf.Position
        if arm.Magnitude>0.9 and (focus-mine.Position).Magnitude<9 and arm.Unit:Dot(cf.LookVector)>0.94 then
            return focus
        end
    end
    return cf.Position
end

function aim.clearPath(origin,point,ch)
    local segment=point-origin
    if segment.Magnitude<0.01 then return true end
    local hit=World:Raycast(origin,segment,rayParams)
    return not hit or hit.Instance:IsDescendantOf(ch)
end
-- Mira apenas NPCs explicitamente autorizados pelo criador da experiência.
-- Marque o Model do NPC com CollectionService:AddTag(model,"TOBI_AIM_TARGET").
-- Personagens de jogadores são sempre rejeitados, mesmo se receberem a tag.
function aim.acquireNPC(kind,cf,mine,pivot,dt)
    if kind==2 then
        aim.drop()
        return nil
    end
    local function candidate(model)
        if not model or not model:IsA("Model") or not model:IsDescendantOf(World) then return nil end
        if not Tags:HasTag(model,"TOBI_AIM_TARGET") then return nil end
        if Players:GetPlayerFromCharacter(model) then return nil end
        local humanoid=model:FindFirstChildOfClass("Humanoid")
        local root=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Head")
        if not humanoid or humanoid.Health<=0 or not root or not root:IsA("BasePart") then return nil end
        local distance=(root.Position-mine.Position).Magnitude
        if distance>opt.aimRange then return nil end
        local part,shift=aim.point(model,root)
        if not part then return nil end
        local point=part.Position+(shift or Vector3.zero)
        local origin=pivot or cf.Position
        local delta=point-origin
        if delta.Magnitude<=0.025 or delta.Magnitude==math.huge then return nil end
        local alignment=cf.LookVector:Dot(delta.Unit)
        if not opt.allAngles and alignment<math.cos(math.rad(opt.fov)) then return nil end
        if not aim.clearPath(origin,point,model) then return nil end
        if origin~=cf.Position and not aim.clearPath(cf.Position,point,model) then return nil end
        local score=opt.nearAim and (-distance+alignment*0.2) or alignment
        return {p=model,ch=model,dist=distance},part,shift,score
    end

    local current=aim.target
    local best,bestPart,bestShift,bestScore
    if current then
        best,bestPart,bestShift,bestScore=candidate(current.ch)
        if not best then aim.drop(); current=nil end
    end
    aim.next=aim.next-dt
    if aim.next<=0 then
        for _,model in ipairs(Tags:GetTagged("TOBI_AIM_TARGET")) do
            if not current or model~=current.ch then
                local rec,part,shift,score=candidate(model)
                if rec and (not bestScore or score>bestScore) then
                    best,bestPart,bestShift,bestScore=rec,part,shift,score
                end
            end
        end
        if best~=current then
            aim.drop()
            aim.target=best
        end
        aim.next=(opt.light or opt.smooth) and 0.16 or 0.10
    end
    return bestPart,bestShift
end

-- Um ponto de mira por quadro. A previsão perde força em curta distância
-- e, se sair da área visível, volta à posição real.
function aim.predict(part,shift,cf,pivot,mine,dt)
    local point=part.Position+(shift or Vector3.zero)
    if opt.lead<=0 then return point end
    local v=part.AssemblyLinearVelocity
    if not (v.Magnitude<=250) then v=Vector3.zero end
    if aim.part~=part or not aim.velocity or v:Dot(aim.velocity)<0 then
        aim.velocity=v
        aim.part=part
    else
        aim.velocity=aim.velocity+(v-aim.velocity)*(1-math.exp(-38*dt))
    end
    local range=(point-mine.Position).Magnitude
    local offset=aim.velocity*(opt.lead/1000)*math.clamp(range/18,0.08,1)
    local limit=math.min(7,range*0.16)
    if offset.Magnitude>limit then offset=offset.Unit*limit end
    if offset.Magnitude<0.015 then return point end
    local goal=point+offset
    if not aim.clearPath(pivot,goal,aim.target.ch) then return point end
    if pivot~=cf.Position and not aim.clearPath(cf.Position,goal,aim.target.ch) then return point end
    return goal
end

-- O deslocamento lateral do Shift Lock pode ser maior que a distância
-- até o rival. Limitar a compensação evita girar ao redor dele sem parar.
function aim.steer(cam,cf,pivot,mine,goal,dt)
    local stable=Input.MouseBehavior==Enum.MouseBehavior.LockCenter or (opt.stableTouch and Input.TouchEnabled)
    local origin=pivot
    if pivot~=cf.Position then
        local lateral=Vector3.new(pivot.X-mine.Position.X,0,pivot.Z-mine.Position.Z)
        local flatRange=Vector3.new(goal.X-mine.Position.X,0,goal.Z-mine.Position.Z).Magnitude
        local maxSide=math.max(0,flatRange*0.72)
        if lateral.Magnitude>maxSide then
            origin=pivot-lateral+lateral.Unit*maxSide
        end
    end
    local diff=goal-origin
    if not (diff.Magnitude>0.025 and diff.Magnitude<math.huge) or dt<=0 then return end
    local to,from=diff.Unit,cf.LookVector
    local yaw=math.atan2(-from.X,-from.Z)
    local delta=0
    if to.X*to.X+to.Z*to.Z>0.000001 then
        local raw=math.atan2(-to.X,-to.Z)-yaw
        delta=math.atan2(math.sin(raw),math.cos(raw))
        if math.abs(delta)>math.rad(174) and aim.turnSign then
            delta=math.abs(delta)*aim.turnSign
        elseif math.abs(delta)>0.01 then
            aim.turnSign=delta>0 and 1 or -1
        end
    end
    local pitch=math.asin(math.clamp(from.Y,-1,1))
    local vertical=math.clamp(math.asin(math.clamp(to.Y,-1,1)),-1.42,1.42)-pitch
    if math.abs(delta)<0.0009 and math.abs(vertical)<0.0009 then
        aim.turnTime=0
        return
    end
    local step=math.min(dt,0.06)
    -- Integra a aceleração em vez de multiplicar o limite por quadro.
    -- Assim o primeiro toque é suave mesmo em celulares de 30 FPS.
    local t=aim.turnTime or 0
    local ramp=stable and 0.065 or 0.035
    local rising=math.clamp(ramp-t,0,step)
    local travel=(t+0.5*rising)*rising/ramp+(step-rising)
    aim.turnTime=math.min(t+step,ramp)
    local speed=math.rad(opt.turnRate)*travel
    local response=1-(1-opt.strength/100)^(step*60)
    if stable then response=math.min(response,1-math.exp(-(10+0.55*opt.strength)*step)) end
    yaw=yaw+math.clamp(delta*response,-speed,speed)
    pitch=pitch+math.clamp(vertical*response,-speed,speed)
    local flat=math.cos(pitch)
    local look=Vector3.new(-math.sin(yaw)*flat,math.sin(pitch),-math.cos(yaw)*flat)
    -- O Roblox continua responsável por zoom, colisão e posição da câmera.
    cam.CFrame=CFrame.lookAt(cf.Position,cf.Position+look)
end
local function aimTick(dt)
    if not app.alive then return end
    if type(state.frameTime)=="function" then pcall(state.frameTime,dt) end
    if aim.remaining>0 then aim.remaining=math.max(0,aim.remaining-dt) end
    if opt.pause then
        if aim.target or aim.remaining>0 or aim.held then stopAim() end
        aim.message,aim.status="Funções automáticas em pausa","Pausa"
        return
    end
    local running=aim.manual()
    if not running and aim.remaining<=0 then
        if aim.target then aim.drop() end
        aim.message=opt.aim and (opt.pressOnly and "Segure o botão para mirar" or "Toque em MIRAR para ligar") or "Mira desligada"
        aim.status="Pronta"
        return
    end
    local cam=World.CurrentCamera
    if not readyToPlay() or not cam or cam.CameraType==Enum.CameraType.Scriptable or cam.CameraType==Enum.CameraType.Fixed then
        aim.drop()
        aim.message,aim.status="Mira em espera","Em espera"
        return
    end
    local kind=not running and aim.remaining>0 and aim.kind or 1
    if kind==2 then
        aim.drop()
        aim.message,aim.status="Este modo procura NPCs marcados, não aliados jogadores","Somente NPC"
        return
    end
    local mine=liveRoot(me.Character)
    local cf=cam.CFrame
    local pivot=aim.pivot(cam,cf,mine)
    filterCharacter()
    local part,shift=aim.acquireNPC(1,cf,mine,pivot,dt)
    if not part then
        aim.message="Buscando NPC marcado e visível"
        aim.status="Buscando NPC"
        return
    end
    local goal=aim.predict(part,shift,cf,pivot,mine,dt)
    aim.steer(cam,cf,pivot,mine,goal,dt)
    local who=aim.target.p
    aim.status=who.Name
    aim.message=aim.status.." · "..distanceText(math.round((mine.Position-part.Position).Magnitude))
end
local aimButton=button(safe,"MIRAR",px(96,48),UDim2.new(0.23,-48,0.47,-24),C.mint,C.ink)
aimButton.Visible=false
aimButton.Active=true
aimButton.ZIndex=6
do
    local info=round(label(aimButton,"",UDim2.new(1,0,0,19),px(0,50),11,C.text,bold),7)
    info.Name="EstadoMira"
    info.BackgroundTransparency=0.12
    info.BackgroundColor3=C.bg
    info.TextXAlignment=Enum.TextXAlignment.Center
    info.Visible=false
    function state.paintAim()
        local show=state.minimized and not state.learning and not state.picking and opt.aim and opt.hold and not opt.pause
        aimButton.Visible=show
        if not show then aim.held=nil aim.pointer=nil end
        local engaged=aim.manual()
        aimButton.BackgroundColor3=engaged and C.gold or C.mint
        if opt.pressOnly then aimButton.Text=engaged and "SOLTAR" or "SEGURAR"
        else aimButton.Text=engaged and "PARAR" or "MIRAR" end
        info.Visible=show and engaged
        info.Text=aim.status
    end
    function aim.toggle()
        if not (app.alive and opt.aim and opt.hold and state.minimized) or opt.pressOnly or opt.pause then return end
        aim.latched=not aim.latched
        aim.drop()
        aim.remaining=0
        aim.status=aim.latched and "Buscando" or "Pronta"
        if type(state.paintAim)=="function" then local ok,err=pcall(state.paintAim); if not ok then warn("[Redux] Indicador da mira indisponível: "..tostring(err)) end end
    end
end

-- Um único evento por toque, mesmo se o dedo for arrastado para fora
-- do botão, o Roblox também emitir Activated ou outro dedo estiver movendo.
connect(aimButton.InputBegan,function(io)
    if not pointDown(io) or not aimButton.Visible or aim.pointer or opt.pause then return end
    aim.pointer=io
    if opt.pressOnly then
        aim.held=io
        aim.remaining=0
        aim.drop()
        state.paintAim()
    else
        aim.toggle()
    end
end)
connect(aimButton.Activated,function(io)
    if io and pointDown(io) then return end
    aim.toggle()
end)
function aim.release(io)
    if aim.pointer and released(aim.pointer,io) then
        aim.pointer=nil
        if aim.held then
            aim.held=nil
            aim.drop()
            state.paintAim()
        end
    end
end
connect(Input.InputEnded,aim.release)
connect(Input.InputChanged,function(io)
    if io.UserInputState==Enum.UserInputState.Cancel then aim.release(io) end
end)
connect(Input.WindowFocusReleased,function() aim.focus=false stopAim() end)
connect(Input.WindowFocused,function() aim.focus=true end)
connect(Input.TextBoxFocused,function() stopAim() end)
toggle(aimPage,"Ativar mira","aim",function() aim.latched=false stopAim() end)
toggle(aimPage,"Mostrar botão MIRAR","hold",function() stopAim() end)
toggle(aimPage,"Só enquanto segura","pressOnly",function() aim.latched=false stopAim() end)
hint(aimPage,"Toque em MIRAR uma vez. PARAR indica que está ligada, mesmo sem alvo. Sem botão, a mira fica contínua.",76)
toggle(aimPage,"Buscar atrás • 360°","allAngles",function() aim.drop() end)
toggle(aimPage,"Priorizar o mais próximo","nearAim",function() aim.drop() end)
slider(aimPage,"Velocidade do giro","turnRate",180,1440,60,"°/s")
toggle(aimPage,"Estabilizar Shift Lock móvel","stableTouch")
hint(aimPage,"A mira só acompanha NPCs autorizados: marque o Model com CollectionService:AddTag(npc, \"TOBI_AIM_TARGET\"). Jogadores nunca são selecionados.",84)
do
    local cycle=action(aimPage,"",C.mint,function()
        opt.body=opt.body%#aim.parts+1
        aim.drop()
        refresh()
    end)
    table.insert(paint,function() cycle.Text="Alvo: "..aim.parts[opt.body].."  ›" end)
    local icon=create("ImageLabel",centerGui,{Name="Reticulo",Size=px(30,30),Position=UDim2.new(0.5,-15,0.5,-15),BackgroundTransparency=1,Visible=false})
    aim.icon=icon
    local function idField(key,title,placeholder)
        fieldRow(aimPage,title,key,placeholder,function(v)
            v=v:gsub("^rbxassetid://","")
            if v~="" and (#v>18 or not v:match("^[1-9]%d*$")) then note("Use um ID numérico") return end
            opt[key]=v
            if key=="reticle" and v~="" then opt.dot=true end
            aim.drop()
            refresh()
        end)
    end
    idField("reticle","ID da imagem da mira","Vazio = ponto padrão")
    table.insert(paint,function()
        local uri=opt.reticle~="" and "rbxassetid://"..opt.reticle or ""
        if icon.Image~=uri then icon.Image=uri end
    end)
end
toggle(aimPage,"MIRAR à esquerda","left")
toggle(aimPage,"Ponto no centro","dot")
slider(aimPage,"Alcance","aimRange",10,300,5," studs")
slider(aimPage,"Ângulo sem 360°","fov",5,90,5,"°")
slider(aimPage,"Força da mira","strength",5,100,5,"%")
slider(aimPage,"Previsão","lead",0,250,10," ms")
slider(aimPage,"Mira por habilidade","duration",3,30,1,"ds")
hint(aimPage,"Para priorizar o centro, desligue a preferência pelo mais próximo. Equipe incorreta? Ajuste na aba ESP.",68)
hint(aimPage,"A mira de habilidade é temporária. Enquanto MIRAR estiver ativo, a escolha manual tem prioridade.",64)

-- Calibração local. A seleção só é aplicada após confirmar o exemplo no centro.
local learnBox = frame(safe, UDim2.new(1, -16, 0, 102), px(0, 6), C.bg, 14)
learnBox.AnchorPoint = Vector2.new(0.5, 0)
learnBox.Position, learnBox.Visible = UDim2.new(0.5, 0, 0, 6), false
create("UISizeConstraint", learnBox, {MaxSize = Vector2.new(400, 102)})
create("UIStroke", learnBox, {Color = C.gold, Thickness = 1})
label(learnBox, "APONTE O CENTRO PARA UMA MOEDA", UDim2.new(1, -24, 0, 20), px(12, 5), 12, C.gold, bold)
local preview = label(learnBox, "", UDim2.new(1, -24, 0, 22), px(12, 25), 14, C.text)
local function setLearning(on)
    state.learning = on
    stopAim()
    dock.Visible,strip.Visible,aimButton.Visible=false,false,false
    state.sample = nil
    preview.Text = "Ajuste a câmera"
    window.Visible, mini.Visible = not on, false
    state.minimized = false
    learnBox.Visible, cross.Visible = on, on
    setupCoins()
end
button(learnBox, "Cancelar", UDim2.new(0.40, -12, 0, 42), px(8, 51), C.card, C.text, function()
    setLearning(false)
end)
local useSample = button(learnBox, "Usar esta moeda", UDim2.new(0.60, -8, 0, 42),
    UDim2.new(0.40, 0, 0, 51), C.gold, C.ink, function()
        local example = state.sample
        if not state.learning or not example then return end
        coins.learned, opt.coinName, opt.coins = example, "", true
        setLearning(false)
        refresh()
        note("Filtro aprendido · " .. example.text)
    end)

toggle(coinPage, "ESP de moedas de habilidade", "coins", setupCoins)
action(coinPage, "Aprender moeda", C.gold, function() setLearning(true) end)
local filterText = hint(coinPage, "", 46)
toggle(coinPage, "Só a moeda mais próxima", "nearest")
toggle(coinPage, "Ver através de paredes", "through")
slider(coinPage, "Alcance", "coinRange", 25, 1000, 25, " studs")
slider(coinPage, "Limite de marcas", "limit", 1, 32, 1, "")
toggle(coinPage, "Modo leve", "light")
hint(coinPage, "No modo leve, há até oito etiquetas e a distância é atualizada com menos frequência.", 58)
toggle(coinPage, "Também buscar discos dourados", "goldDiscs", function()
    if coins.learned or opt.coinName ~= "" then
        note("Discos valem no filtro automático")
    elseif opt.coins then
        setupCoins()
    end
end)
fieldRow(coinPage, "Buscar pelo nome exato do objeto", "coinName", "Vazio para o filtro automático", function(s)
    if s == opt.coinName then return end
    local k = itemName(s)
    if s ~= "" and (generic[k] or k == "") then
        note("Nome genérico. Use Aprender moeda.")
        return
    end
    opt.coinName, coins.learned, opt.coins = s, nil, true
    setupCoins()
    refresh()
end)
action(coinPage, "Buscar novamente", C.gold, function()
    opt.coins = true
    setupCoins()
    refresh()
    note("Atualizando moedas")
end)
action(coinPage, "Voltar ao filtro automático", C.mint, function()
    opt.coinName, coins.learned = "", nil
    setupCoins()
    refresh()
    note("Filtro automático restaurado")
end)
hint(coinPage, "A mais próxima fica dourada. Se aparecerem outros objetos, use Aprender moeda perto de uma moeda visível.", 64)

-- Habilidades equipadas. Lê somente controles visíveis e ferramentas do próprio jogador.
-- Uma ação de interface fica no botão original, com destaque temporário para o toque.
local skills = {rows={}, since=100, count=0, dirty=true, lastBar=""}
local function visibleControl(o)
    if not o or not o:IsDescendantOf(playerGui) then return false end
    local curr=o
    while curr and curr~=playerGui do
        if curr:IsA("GuiObject") and not curr.Visible then return false end
        if curr:IsA("ScreenGui") and not curr.Enabled then return false end
        if curr==gui or curr==centerGui then return false end
        curr=curr.Parent
    end
    return curr==playerGui and o.AbsoluteSize.X>0 and o.AbsoluteSize.Y>0
end
local function clean(s)
    if type(s) ~= "string" then return "" end
    return trim((s:gsub("<[^>]+>",""):gsub("%s+"," ")))
end
local function readLabel(o)
    if o and (o:IsA("TextLabel") or o:IsA("TextButton")) then return clean(o.Text) end
    return ""
end
local function attributeName(o)
    for _,k in ipairs({"AbilityName","SkillName","AbilityId","SkillId"}) do
        local val=clean(o:GetAttribute(k))
        if val~="" then return val end
    end
    return ""
end
local function skillGroup(o)
    local name=norm(o.Name)
    return name:find("abilit",1,true) or name:find("habilidad",1,true) or name:find("skill",1,true)
        or name:find("moveset",1,true) or name=="poderes" or name=="powers" or name=="movebuttons"
end
local function skillRoot(b)
    local p, branch = b, b
    local candidate
    for _=1,9 do
        if not p or p==playerGui then break end
        local k=norm(p.Name)
        if k:find("shop",1,true) or k:find("store",1,true) or k:find("inventory",1,true)
            or k:find("template",1,true) or k:find("tutorial",1,true) or k:find("settings",1,true)
            or k=="menu" or k=="loja" then return nil end
        if p==b and (attributeName(b)~="" or skillGroup(b)) then candidate=b end
        if p~=b and skillGroup(p) then
            if branch==b and p:IsA("GuiObject") and (k=="ability" or k=="skill" or k:match("^ability%d+$")
                or k:match("^skill%d+$")) then
                candidate=p
            else
                candidate=candidate or branch
            end
        end
        if p~=b and p:IsA("GuiObject") and attributeName(p)~="" then candidate=p end
        branch,p=p,p.Parent
    end
    return candidate
end
local function keyText(k)
    return k=="key" or k=="keybind" or k=="bind" or k=="hotkey" or k=="input" or k=="tecla"
end
local function timerText(k)
    return k=="cd" or k=="timeleft" or k=="timer" or k:find("cooldown",1,true)
        or k:find("recarga",1,true) or k:find("remaining",1,true)
end
local function details(b, root)
    local name=attributeName(b)
    if name=="" then name=attributeName(root) end
    local key=""
    local genericLabel, timers = nil,{}
    for _, x in ipairs(root:GetDescendants()) do
        if x:IsA("TextLabel") or x:IsA("TextButton") then
            local k=norm(x.Name)
            local s=readLabel(x)
            if timerText(k) then
                table.insert(timers,x)
            elseif s~="" and #s<=50 and x.Visible then
                if keyText(k) then key=s
                elseif k=="name" or k=="title" or k=="abilityname" or k=="skillname" or k=="nome" then
                    if name=="" then name=s end
                elseif #s>1 and not tonumber(s) then genericLabel=genericLabel or s end
            end
        end
    end
    if name=="" then name=readLabel(b) end
    if name=="" or #name==1 then name=genericLabel or root.Name end
    local k=norm(name)
    if k=="close" or k=="fechar" or k=="cancel" or k=="x" or k=="buy" or k=="comprar" then return nil end
    if k=="frame" or k=="imagebutton" or k=="button" or k=="textbutton" or k=="ability" or k=="skill" then
        local keyName=norm(b.Name)
        if keyName~="button" and keyName~="textbutton" and keyName~="imagebutton" and keyName~="ability" and keyName~="skill" then
            name=b.Name
        else
            name="Habilidade"
        end
    end
    local short=name
    if key~="" and #key<=8 then name=key.." · "..name end
    return {obj=b,root=root,kind="button",name=name,short=short,timers=timers}
end
local function leftTime(entry)
    for _,src in ipairs({entry.obj,entry.root,entry.action or entry.obj}) do
        for _, k in ipairs({"CooldownRemaining","RemainingCooldown","CooldownLeft","TimeLeft","RecargaRestante"}) do
            local v=src:GetAttribute(k)
            if type(v)=="number" and v>0 and v<86400 then return tostring(math.ceil(v)).."s" end
        end
    end
    for _,l in ipairs(entry.timers) do
        if visibleControl(l) then
            local val=readLabel(l)
            if #val<=18 and val:find("%d") and not val:match("^0[.,]?0*s?$") then return val end
        end
    end
    return nil
end
local function inInventory(t)
    local bag=me:FindFirstChildOfClass("Backpack")
    return t.Parent and (t.Parent==me.Character or t.Parent==bag)
end
-- Uma ação pode oferecer um segundo vínculo Scriptable, configurado pelo próprio jogo.
-- Se houver apenas o vínculo comum do botão, fica disponível o aviso visual.
local function linkButtons(all,actions)
    for _,item in ipairs(all) do
        local action=actions[item.obj]
        if action and action.Type==Enum.InputActionType.Bool then
            for _,binding in ipairs(action:GetChildren()) do
                if binding:IsA("InputBinding") and binding.Type==Enum.InputBindingType.Scriptable then
                    item.binding,item.action=binding,action
                    if item.short=="Habilidade" or norm(item.short)=="ability" then
                        item.short=clean(action.DisplayName)
                        if item.short=="" then item.short=action.Name end
                        item.name=item.short
                    end
                    break
                end
            end
        end
    end
end
local function bindingReady(item)
    local a,b=item.action,item.binding
    if not b or not a or not a.Enabled or b.Parent~=a or not a:IsDescendantOf(playerGui) then return false end
    if a:GetAttribute("OnCooldown")==true or item.obj:GetAttribute("OnCooldown")==true then return false end
    if b.Type~=Enum.InputBindingType.Scriptable or a.Type~=Enum.InputActionType.Bool then return false end
    local context=a:FindFirstAncestorOfClass("InputContext")
    if context and not context.Enabled then return false end
    return visibleControl(item.obj) and item.obj.Active and a:GetState()==false
end
local function useBinding(item)
    if not bindingReady(item) or not readyToPlay() or leftTime(item) then return false end
    local ok=pcall(function()
        item.binding:Fire(true)
        item.binding:Fire(false)
    end)
    if not ok then
        if item.cfg then item.cfg.enabled=false end
        note("Ação indisponível. Use o botão do jogo.")
        return false
    end
    if item.cfg and item.cfg.aim~=0 then beginAim(item.cfg.aim) end
    return true
end

local function triggerSlot(item)
    if not item or state.learning then return end
    local o=item.obj
    if item.binding then
        if not useBinding(item) then note("Aguarde ou use o botão da habilidade") end
        return
    end
    if item.kind=="button" then
        if not visibleControl(o) then skills.dirty=true note("Botão indisponível agora") return end
        clearFocus()
        power.focus=create("UIStroke",o,{
            Name="ReduxGuide",ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=C.gold,Thickness=3,
        })
        power.focusTime=4
        minimize(true)
        note("Toque no botão destacado")
        return
    end
    if not inInventory(o) or not liveRoot(me.Character) then note("Ferramenta indisponível") return end
    if not o.Enabled or leftTime(item) or o:GetAttribute("OnCooldown")==true then note("Aguarde a recarga") return end
    local h=me.Character:FindFirstChildOfClass("Humanoid")
    if o.RequiresHandle and not o:FindFirstChild("Handle") then note("Ferramenta sem objeto equipado") return end
    if o.Parent~=me.Character then
        h:EquipTool(o)
        note(o.Parent==me.Character and "Equipada. Toque em Usar." or "Confira a ferramenta na mochila")
    else
        local activated, activationError = pcall(function() o:Activate() end)
        if not activated then
            note("Não foi possível ativar "..o.Name)
            warn("[Redux] Falha ao ativar ferramenta: "..tostring(activationError))
            return
        end
        note("Ação solicitada · "..o.Name)
    end
    skills.dirty=true
end
local skillTitle=hint(skillPage,"Habilidades do personagem",38)
skillTitle.TextColor3,skillTitle.Font=C.mint,bold
-- Uma regra por habilidade e personagem. As sugestões não ligam nenhuma ação.
-- A identificação usa o que está equipado ou aparece no próprio painel da rodada.
local rules={profiles={}, links={}, custom={}, tips=""}
local presets={}
local function describe(mode,aimKind,words)
    for alias in words:gmatch("%S+") do presets[alias]={mode=mode,aim=aimKind} end
end
describe("coin",0,"coinflip flipcoin cointoss tosscoin lancarmoeda jogarmoeda girarmoeda caracoroa caraoucoroa")
describe("block",0,"block parry guard bloquear bloqueio counter defesa defend")
describe("low",0,"reroll rollhealth friedchicken frango cura heal medkit bandage regenerate regenerar healself")
describe("full",0,"hatfix fixhat arrumarchapeu consertarchapeu")
describe("support",2,"throwpizza pizzathrow pizza lancarpizza bubble shield spawnprotection protection protecao")
describe("support",2,"plasmaray cure healingbeam healally raiodeplasma")
describe("near",0,"rushhour bloxycola slateskin slateskinpotion ghostburger cloak clone invisibility dash sprint trap tripwire subspacetripmine")
describe("strike",1,"punch charge soco investida slash golpe stab dagger facada behead gashingwound lunge walkspeedoverride")
describe("ranged",1,"oneshot tiro disparo pistol pistola flintlock revolver gun shot shoot fire corruptnature entanglement massinfection corruptedenergy nova voidstar voidrush implantar throw")
describe("ready",0,"teleport c00lgui inject detonate sentry dispenser sentryconstruction dispenserconstruction build construir")
local titles={coin="Coin",block="Bloqueio",near="Rival perto",low="Vida baixa",full="Carga cheia",
    support="Aliado ferido",strike="Corpo a corpo",ranged="Na mira",ready="Recarga"}
local aimLabels={[0]="Mira off",[1]="Mira rival",[2]="Mira aliada"}
local function profileFor(item)
    local who=actorName(me,me.Character) or (me.Character and me.Character.Name) or me.Name
    local k=norm(item.short or item.name)
    local channel=item.binding and "action" or item.kind
    local key=who.."/"..channel.."/"..k
    if item.kind=="button" and (k=="habilidade" or k=="") then key..="/"..tostring(item.obj.LayoutOrder) end
    if rules.profiles[key] then return rules.profiles[key] end
    local preset=presets[k]
    if not preset and (k=="coin" or k=="moeda" or k=="flip" or k=="toss") and norm(who)=="chance" then
        preset={mode="coin",aim=0}
    end
    local mode=preset and preset.mode or "ready"
    local cfg={mode=mode,manual=(mode=="ranged" or mode=="strike"),rec=preset and preset.aim or 0,aim=0,enabled=false,delay=0,latched=false}
    cfg.choices={mode}
    for _,val in ipairs({"ready","near","block","low","support","strike","ranged","full"}) do
        if val~=mode then table.insert(cfg.choices,val) end
    end
    rules.profiles[key]=cfg
    return cfg
end
local function skillTriggered(item)
    if item and item.cfg and item.cfg.aim~=0 and not state.picking then
        beginAim(item.cfg.aim)
    end
end
local function bindSlot(item)
    item.cfg=profileFor(item)
    local o=item.obj
    if item.kind=="button" then
        connect(o.InputBegan,function(io)
            if pointDown(io) and visibleControl(o) and o.Active and not leftTime(item) then skillTriggered(item) end
        end,rules.links)
    else
        connect(o.Activated,function() if o.Parent==me.Character then skillTriggered(item) end end,rules.links)
    end
end
local function getCharges(item)
    for _,src in ipairs({item.obj,item.root,item.action or item.obj,me.Character}) do
        local have=tonumber(src:GetAttribute("Charges")) or tonumber(src:GetAttribute("CurrentCharges"))
        local max=tonumber(src:GetAttribute("MaxCharges"))
        if have and max and max>0 then return have,max end
    end
    return nil,nil
end
local function permitted(item)
    local mode=item.cfg.mode
    local mine=liveRoot(me.Character)
    if not mine or radar.mine=="X" then return false end
    local rival=radar.closest
    if mode=="coin" or mode=="full" then
        local have,max=getCharges(item)
        if mode=="full" then return have~=nil and have>=max end
        return not have or have<max
    elseif mode=="low" then
        return hpPercent(me.Character:FindFirstChildOfClass("Humanoid"))<=opt.lowHP
    elseif mode=="near" then return rival and rival.dist<=opt.danger
    elseif mode=="block" or mode=="strike" then return rival and rival.dist<=opt.melee
    elseif mode=="ranged" then
        local cam=World.CurrentCamera
        if not cam then return false end
        filterCharacter()
        for _,rec in ipairs(radar.users) do if eligible(rec,1,cam.CFrame,mine) then return true end end
        return false
    elseif mode=="support" then
        for _,rec in ipairs(radar.users) do
            if rec.role~="?" and rec.role==radar.mine and rec.dist<=opt.aidRange and rec.hp<=opt.lowHP then return true end
        end
        return false
    end
    return mode=="ready"
end
local function modeLabel(item)
    local key=item.cfg.mode
    if (item.kind=="button" and not item.binding) or item.cfg.manual then return "Aviso" end
    if key=="coin" then return "Auto Coin" end
    if key=="block" then return "Auto Block" end
    if key=="ranged" or key=="strike" or key=="ready" then return "Aviso" end
    return "Auto"
end
local function cycleMode(item)
    local cfg=item.cfg
    local n=table.find(cfg.choices,cfg.mode) or 1
    cfg.mode=cfg.choices[n%#cfg.choices+1]
    cfg.enabled,cfg.latched,cfg.delay=false,false,0
end
local function evaluateRules(dt)
    rules.tips=""
    if not readyToPlay() or radar.mine=="X" or opt.pause then return end
    local fired,seen=false,{}
    for i=1,skills.count do
        local item=skills.rows[i].entry
        local cfg=item and item.cfg
        if not cfg or not cfg.enabled then continue end
        if seen[cfg] then continue end
        if item.kind=="tool" and item.obj.Parent~=me.Character then continue end
        seen[cfg]=true
        cfg.delay=math.max(0,cfg.delay-dt)
        local o=item.obj
        local tool=item.kind=="tool"
        if (tool and o.Parent~=me.Character) or (not tool and (not visibleControl(o) or not o.Active)) then
            cfg.latched=false
            continue
        end
        if leftTime(item) or (tool and not o.Enabled) or o:GetAttribute("OnCooldown")==true
            or (item.binding and not bindingReady(item)) then
            cfg.latched=false
            continue
        end
        if not permitted(item) then cfg.latched=false continue end
        if cfg.delay>0 or cfg.latched then continue end
        if modeLabel(item)=="Aviso" then
            if rules.tips=="" then rules.tips=item.name.." · "..titles[cfg.mode] end
            cfg.delay=3
            cfg.latched=true
            if not tool and not power.focus then
                power.focus=create("UIStroke",o,{Name="ReduxGuide",ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
                    Color=C.gold,Thickness=3})
                power.focusTime=2
            end
        elseif not fired and not (tool and o.RequiresHandle and not o:FindFirstChild("Handle")) then
            -- Usa a Tool equipada ou o vínculo da própria habilidade.
            local src=item.action or o
            local duration=tonumber(src:GetAttribute("Cooldown")) or tonumber(src:GetAttribute("CooldownDuration")) or 0
            cfg.delay=math.max(duration,cfg.mode=="coin" and opt.coinInterval/10 or 2)
            cfg.latched=cfg.mode~="coin"
            fired=true
            if item.binding then
                if not useBinding(item) then continue end
            else
                local activated, activationError = pcall(function() o:Activate() end)
                if not activated then
                    cfg.enabled,cfg.latched=false,false
                    warn("[Redux] Automação desativada após falha de ativação: "..tostring(activationError))
                    continue
                end
            end
            rules.tips=modeLabel(item).." · "..item.name
        end
    end
    if rules.tips~="" then
        state.tip,state.tipTime=rules.tips,1.9
    end
end
local function slotRow()
    local r={box=row(skillPage,108)}
    r.box.LayoutOrder=50+#skills.rows
    r.name=label(r.box,"",UDim2.new(1,-184,0,22),px(10,6),14,C.text,bold)
    r.detail=label(r.box,"",UDim2.new(1,-184,0,20),px(10,29),12,C.muted)
    r.btn=button(r.box,"",px(90,42),UDim2.new(1,-98,0,7),C.mint,C.ink,function() triggerSlot(r.entry) end)
    r.mode=button(r.box,"",UDim2.new(0.37,-6,0,42),px(6,59),C.bg,C.text,function()
        if r.entry then cycleMode(r.entry) end
    end)
    r.auto=button(r.box,"",UDim2.new(0.32,-5,0,42),UDim2.new(0.37,4,0,59),C.off,C.text,function()
        if not r.entry then return end
        local cfg=r.entry.cfg
        cfg.enabled,cfg.latched=not cfg.enabled,false
        if cfg.enabled then
            if modeLabel(r.entry)=="Aviso" then note("Aviso ligado · toque para usar")
            elseif r.entry.kind=="tool" and r.entry.obj.Parent~=me.Character then note("Equipe para ativar o automático")
            elseif opt.pause then note("Automação em pausa") end
        end
    end)
    r.aim=button(r.box,"",UDim2.new(0.31,-9,0,42),UDim2.new(0.69,3,0,59),C.bg,C.text,function()
        if not r.entry then return end
        local cfg=r.entry.cfg
        local first=cfg.rec==2 and 2 or 1
        cfg.aim=cfg.aim==0 and first or (cfg.aim==first and 3-first or 0)
        if cfg.aim==0 then aim.remaining=0 end
    end)
    for _, control in ipairs({r.mode,r.auto,r.aim}) do control.TextSize=12 control.TextWrapped=true end
    return r
end
local function paintRule(r)
    local item=r.entry
    local cfg=item.cfg
    r.mode.Text=titles[cfg.mode]
    r.auto.Text=modeLabel(item)..(cfg.enabled and " ✓" or "")
    r.auto.BackgroundColor3,r.auto.TextColor3=cfg.enabled and C.mint or C.off,cfg.enabled and C.ink or C.text
    r.aim.Text=aimLabels[cfg.aim]
    r.aim.BackgroundColor3,r.aim.TextColor3=cfg.aim~=0 and C.blue or C.bg,cfg.aim~=0 and C.ink or C.text
    if cfg.enabled and cfg.mode=="full" and not getCharges(item) then r.detail.Text="Cargas não informadas" end
    if cfg.mode=="coin" and not leftTime(item) then
        local have,max=getCharges(item)
        if have then r.detail.Text="Cargas · "..have.."/"..max end
    end
    if cfg.enabled and modeLabel(item)~="Aviso" and item.kind=="tool" and item.obj.Parent~=me.Character then r.detail.Text="Equipe para automatizar" end
    if cfg.enabled and opt.pause then r.detail.Text="Em pausa" end
end

local function collectSkills()
    local all,actions={},{}
    local function addTools(bag)
        if not bag then return end
        for _,t in ipairs(bag:GetChildren()) do
            if t:IsA("Tool") then table.insert(all,{obj=t,root=t,kind="tool",name=t.Name,timers={}}) end
        end
    end
    addTools(me.Character)
    addTools(me:FindFirstChildOfClass("Backpack"))
    for _,screen in ipairs(playerGui:GetChildren()) do
        if screen~=gui and screen~=centerGui and screen:IsA("ScreenGui") and screen.Enabled
            and screen.Name~="TouchGui" and screen.Name~="CodenameReduxUI" and screen.Name~="CodenameReduxCoinsUI" then
            for _,o in ipairs(screen:GetDescendants()) do
                if o:IsA("InputBinding") and o.UIButton and o.Parent and o.Parent:IsA("InputAction") then
                    actions[o.UIButton]=o.Parent
                elseif o:IsA("GuiButton") and visibleControl(o) then
                    local group=skillRoot(o) or (rules.custom[o] and o)
                    if group then
                        local item=details(o,group)
                        if item then table.insert(all,item) end
                    end
                end
            end
        end
    end
    if next(actions) then
        -- Clientes antigos podem não expor vínculos programáveis. Os botões continuam manuais.
        local ok=pcall(linkButtons,all,actions)
        if not ok then
            for _,item in ipairs(all) do item.action,item.binding=nil,nil end
        end
    end
    table.sort(all,function(a,b)
        if a.kind~=b.kind then return a.kind=="button" end
        if a.kind=="button" and a.obj.AbsolutePosition.X~=b.obj.AbsolutePosition.X then
            return a.obj.AbsolutePosition.X<b.obj.AbsolutePosition.X
        end
        return a.name<b.name
    end)
    disconnect(rules.links)
    for obj in pairs(rules.custom) do if not obj:IsDescendantOf(playerGui) then rules.custom[obj]=nil end end
    skills.count,skills.since,skills.dirty=#all,0,false
    for i,item in ipairs(all) do
        bindSlot(item)
        local r=skills.rows[i] or slotRow()
        skills.rows[i]=r
        r.entry,r.box.Visible,r.name.Text=item,true,item.name
    end
    for i=#all+1,#skills.rows do
        skills.rows[i].entry,skills.rows[i].box.Visible=nil,false
    end
    skillTitle.Text=#all>0 and "Habilidades e ferramentas" or "Nenhum botão ou ferramenta detectado."
end
local function renderSkills()
    local timers={}
    for i=1,skills.count do
        local r=skills.rows[i]
        local item=r.entry
        local o=item.obj
        local tool=item.kind=="tool"
        if (tool and not inInventory(o)) or (not tool and not visibleControl(o)) then
            r.box.Visible=false
            skills.dirty=true
            continue
        end
        local cooldown=leftTime(item)
        local waiting=(tool and not o.Enabled) or (item.binding and not bindingReady(item))
            or ((tool or item.binding~=nil) and (cooldown~=nil or o:GetAttribute("OnCooldown")==true))
        waiting=not not waiting
        r.btn.Active,r.btn.AutoButtonColor=not waiting,not waiting
        r.btn.BackgroundColor3=waiting and C.off or (tool and C.mint or C.blue)
        r.btn.TextColor3=waiting and C.text or C.ink
        r.btn.Text=tool and (waiting and "Aguarde" or (o.Parent==me.Character and "Usar" or "Equipar")) or "Localizar"
        r.detail.TextColor3=cooldown and C.gold or C.muted
        r.detail.Text=cooldown and ("Recarga · "..cooldown) or (tool and (o.Enabled and "Ferramenta" or "Indisponível") or "Botão do jogo")
        if item.binding then
            r.btn.Text=waiting and "Aguarde" or "Usar"
            if not cooldown then r.detail.Text=waiting and "Indisponível" or "Ação do jogo" end
        end
        paintRule(r)
        if cooldown and #timers<2 then table.insert(timers,item.name.." "..cooldown) end
    end
    skills.lastBar=table.concat(timers,"   ·   ")
end
local function resetSkills()
    disconnect(rules.links)
    skills.dirty,skills.count,skills.lastBar=true,0,""
    for _,r in ipairs(skills.rows) do r.entry,r.box.Visible=nil,false end
end
local function retarget(o)
    if o:IsA("GuiButton") and not o:IsDescendantOf(gui) then skills.dirty=true end
end
connect(playerGui.DescendantAdded,retarget)
connect(playerGui.DescendantRemoving,retarget)

order=1000
-- Escolha manual para controles que chegam sem nome de habilidade.
local mask=button(safe,"",scale(1,1),px(0,0),C.bg,C.text)
mask.Name,mask.Visible,mask.BackgroundTransparency,mask.ZIndex="EscolherBotao",false,0.8,8
local cancelMask=button(safe,"Toque na habilidade ou aqui para cancelar",UDim2.new(1,-16,0,46),px(8,3),C.gold,C.ink)
cancelMask.Visible,cancelMask.ZIndex,cancelMask.TextWrapped=false,9,true
local function picking(on)
    state.picking=on
    mask.Visible,cancelMask.Visible=on,on
    window.Visible,mini.Visible=not on,false
    state.minimized=false
    if on then stopAim() clearFocus() end
end
connect(cancelMask.Activated,function() picking(false) end)
connect(mask.Activated,function(io)
    if not state.picking or not io then return end
    for _,obj in ipairs(playerGui:GetGuiObjectsAtPosition(io.Position.X,io.Position.Y)) do
        local o=obj
        while o and o~=playerGui and not o:IsA("GuiButton") do o=o.Parent end
        if o and o~=playerGui and visibleControl(o) then
            local screen=o:FindFirstAncestorOfClass("ScreenGui")
            if screen and screen.Name~="TouchGui" and screen.Name~="CodenameReduxUI" then
                rules.custom[o]=true
                picking(false)
                skills.dirty=true
                note("Botão adicionado · "..o.Name)
                return
            end
        end
    end
    picking(false)
    note("Toque em um botão visível do jogo")
end)
-- Redução reversível dos efeitos locais. Não muda física, velocidade ou controles.
do
    local lighting=game:GetService("Lighting")
    local saved,links={},{}
    local function disable(obj,key)
        if saved[obj] then return end
        local ok,was=pcall(function() return obj[key] end)
        if ok and was==true and pcall(function() obj[key]=false end) then saved[obj]=key end
    end
    local function effect(obj)
        if obj and (obj:IsA("BloomEffect") or obj:IsA("DepthOfFieldEffect") or obj:IsA("SunRaysEffect")) then
            disable(obj,"Enabled")
        end
    end
    local function watch(parent)
        if not parent then return end
        for _,o in ipairs(parent:GetChildren()) do effect(o) end
        connect(parent.ChildAdded,effect,links)
    end
    function state.smooth(on)
        disconnect(links)
        for obj,key in pairs(saved) do
            pcall(function() if obj[key]==false then obj[key]=true end end)
        end
        table.clear(saved)
        if not on or not app.alive then return end
        disable(lighting,"GlobalShadows")
        watch(lighting)
        watch(World.CurrentCamera)
        connect(World:GetPropertyChangedSignal("CurrentCamera"),function() state.smooth(opt.smooth) end,links)
    end
    local counter=label(mini,"",UDim2.new(1,0,0,15),px(0,33),10,C.text,bold)
    counter.Name="FPS"
    counter.BackgroundColor3=C.bg
    counter.BackgroundTransparency=0.10
    counter.TextXAlignment=Enum.TextXAlignment.Center
    counter.ZIndex=3
    counter.Visible=false
    local frames,seconds=0,0
    function state.frameTime(dt)
        if not opt.fps then return end
        frames,seconds=frames+1,seconds+dt
        if seconds>=0.75 then
            counter.Text=tostring(math.round(frames/seconds)).." FPS"
            frames,seconds=0,0
        end
    end
    table.insert(paint,function() counter.Visible=opt.fps end)
    toggle(skillPage,"Tela lisa • reduzir efeitos","smooth",state.smooth)
    toggle(skillPage,"FPS no botão do Tobi","fps",function(on)
        frames,seconds=0,0
        counter.Text="… FPS"
        counter.Visible=on
    end)
    hint(skillPage,"Tela lisa reduz sombras, brilho e desfoque de fundo e ativa as otimizações do modo leve. Desligue para restaurar os efeitos.",78)
end
-- Recursos locais inspirados em Forsaken Plus, de Naiko Scripts.
function state.buildPlus()
    local page=pages[5]
    local rs=game:GetService("ReplicatedStorage")
    local plus={marks={},items={},links={},elapsed=1,clock=1,sprintTime=3}
    local palette={C.gold,C.blue,C.mint,C.red,rgb(102,238,181),C.text}
    local hues={"Dourado","Azul","Lilás","Vermelho","Verde","Branco"}
    local function colorButton(title,key)
        local b=action(page,title,C.card,function()
            opt[key]=opt[key]%#palette+1
            refresh()
        end)
        table.insert(paint,function()
            b.Text=title.." · "..hues[opt[key]].."  ›"
            b.TextColor3=palette[opt[key]]
            b.BackgroundColor3=C.card
            roleColors.K,roleColors.S=palette[opt.hunterHue],palette[opt.runnerHue]
        end)
    end
    local function clearMarks()
        for _,m in pairs(plus.marks) do m.gui:Destroy() end
        table.clear(plus.marks)
    end
    local function classify(o)
        if not (o:IsA("Model") or o:IsA("BasePart") or o:IsA("Tool")) then return end
        local k=norm(o.Name)
        if k=="generator" or k=="gerador" then return "gen" end
        if k=="gift" or k=="present" or k=="presente" then return "gift" end
        if k=="c00lcandy" or k=="candy" or k=="doce" then return "candy" end
        if k:find("pumpkin") or k=="abobora" then return "pumpkin" end
        if k=="medkit" or k=="bloxycola" or k=="flashlight" or k=="gear" or k=="document" or
            (o.Parent and (o.Parent.Name=="Items" or o.Parent.Name=="Pickups")) then return "item" end
    end
    local function add(o)
        local key=classify(o)
        if key then plus.items[o]=key end
    end
    local function stop()
        disconnect(plus.links)
        table.clear(plus.items)
        clearMarks()
        plus.active=false
    end
    local function monitor()
        local enabled=opt.gen or opt.item or opt.gift or opt.candy or opt.pumpkin
        if not enabled then stop() return end
        if plus.active then return end
        plus.active=true
        connect(World.DescendantAdded,add,plus.links)
        connect(World.DescendantRemoving,function(o) plus.items[o]=nil end,plus.links)
        for _,o in ipairs(World:GetDescendants()) do add(o) end
    end
    local function progress(o)
        local v=o:FindFirstChild("Progress")
        if v and (v:IsA("NumberValue") or v:IsA("IntValue")) then return math.clamp(v.Value,0,100) end
        local ui=o:FindFirstChild("BarUI",true)
        local bar=ui and ui:FindFirstChild("Bar")
        if bar and bar:IsA("GuiObject") then return math.clamp(bar.Size.X.Scale*100,0,100) end
        local n=o:GetAttribute("Progress")
        if type(n)=="number" then return math.clamp(n,0,100) end
    end
    local function paintMap()
        local root=liveRoot(me.Character)
        if not root then clearMarks() return end
        local list={}
        for o,key in pairs(plus.items) do
            if opt[key] and o.Parent and not plus.items[o.Parent] and not collected(o) and inScene(o:IsA("Tool") and o.Parent or o) then
                local part=o:IsA("BasePart") and o or o:FindFirstChild("Main") or o:FindFirstChildWhichIsA("BasePart",true)
                if part and part:IsA("BasePart") then
                    local d=(part.Position-root.Position).Magnitude
                    local pct=key=="gen" and progress(o) or nil
                    if d<=opt.mapRange and not (pct and pct>=100 and opt.hideDone) then
                        table.insert(list,{o=o,key=key,p=part,d=d,pct=pct})
                    end
                end
            end
        end
        table.sort(list,function(a,b)return a.d<b.d end)
        local keep={}
        for i=1,math.min(#list,(opt.smooth or opt.light) and 8 or 24) do
            local v=list[i]
            local m=plus.marks[v.o]
            if not m or not m.gui.Parent then
                m=marker(v.p)
                m.gui.Name="ReduxMapMarker"
                m.gui.Size=px(178,26)
                plus.marks[v.o]=m
            end
            keep[v.o]=true
            local name=v.key=="gen" and "GEN" or v.o.Name
            local puzzle=v.key=="gen" and opt.puzzle and v.o:GetAttribute("Puzzle")
            if puzzle then name=name.." "..tostring(puzzle) end
            if v.pct then name=name.." "..math.floor(v.pct).."%" end
            m.gui.Adornee,m.gui.AlwaysOnTop=v.p,opt.playerWalls
            m.text.Text=(opt.mapNames and name.." · " or "")..distanceText(math.round(v.d))
            m.text.TextColor3=palette[v.key=="gen" and opt.genHue or opt.itemHue]
        end
        for o,m in pairs(plus.marks) do if not keep[o] then m.gui:Destroy() plus.marks[o]=nil end end
    end
    local timer=round(label(safe,"",px(82,25),px(12,136),13,C.text,bold),8)
    timer.BackgroundTransparency,timer.BackgroundColor3,timer.TextXAlignment=0.12,C.bg,Enum.TextXAlignment.Center
    timer.Active,timer.Visible=true,false
    draggable(timer,timer)
    connect(safe:GetPropertyChangedSignal("AbsoluteSize"),function()
        setPosition(timer,timer.Position.X.Offset,timer.Position.Y.Offset)
    end)
    local function clock()
        timer.Visible=opt.roundClock and state.minimized and not state.learning and not state.picking
        if not timer.Visible then return end
        local t=rs:FindFirstChild("RoundTimer")
        local n=World:GetAttribute("BloodHuntActive") and World:GetAttribute("BloodHuntTimerTime") or (t and t:GetAttribute("TimeLeft"))
        if type(n)~="number" or n<0 or n>=86400 then timer.Text="--:--" return end
        n=math.ceil(n)
        timer.Text=string.format("%02d:%02d",math.floor(n/60),n%60)
    end
    local function restoreView()
        if plus.cam then
            if plus.cam.FieldOfView==plus.applied then plus.cam.FieldOfView=plus.original end
            plus.cam,plus.setView=nil,nil
        end
        if plus.zoom then
            if me.CameraMaxZoomDistance==plus.lastZoom then me.CameraMaxZoomDistance=plus.zoom end
            plus.zoom=nil
        end
    end
    local function view()
        local camera=World.CurrentCamera
        if plus.cam and (plus.cam~=camera or not opt.wide) or plus.zoom and not opt.far then restoreView() end
        if opt.wide and camera and camera.CameraType~=Enum.CameraType.Scriptable then
            if not plus.cam then plus.cam,plus.original=camera,camera.FieldOfView end
            if plus.applied~=opt.viewAngle or not plus.setView or plus.setView~=camera then
                camera.FieldOfView=opt.viewAngle
                plus.applied,plus.setView=opt.viewAngle,camera
            end
        end
        if opt.far then
            plus.zoom=plus.zoom or me.CameraMaxZoomDistance
            plus.lastZoom=math.max(plus.zoom,opt.zoomRange)
            me.CameraMaxZoomDistance=plus.lastZoom
        end
    end
    local modes={"Original","Recuperação leve","Recuperação rápida","Infinita local"}
    local status=hint(page,"Naiko Scripts • Forsaken Plus 2.1\nRecursos locais integrados ao Redux.",60)
    local mode=action(page,"Stamina",C.mint,function()
        opt.staminaMode=opt.staminaMode%4+1
        plus.sprintTime=3
        refresh()
    end)
    table.insert(paint,function() mode.Text="Stamina · "..modes[opt.staminaMode].."  ›" end)
    toggle(page,"Parar corrida com 1 de stamina","autoStop")
    local function sprint(dt)
        if opt.staminaMode==1 and not opt.autoStop then
            if plus.idle then return end
            plus.idle=true
            status.Text="Naiko Scripts • Forsaken Plus 2.1\nRecursos locais integrados ao Redux."
            return
        end
        plus.idle=false
        if opt.pause then status.Text="Stamina em pausa" return end
        if not plus.sprint then
            plus.sprintTime=plus.sprintTime+dt
            if plus.sprintTime<3 or plus.loading then return end
            plus.sprintTime=0
            local source=rs
            for _,k in ipairs({"Systems","Character","Game","Sprinting"}) do source=source and source:FindFirstChild(k) end
            status.Text="Módulo de corrida indisponível neste cliente."
            if source and source:IsA("ModuleScript") then
                plus.loading=true
                task.spawn(function()
                    local ok,m=pcall(require,source)
                    plus.loading=false
                    if app.alive and ok and type(m)=="table" and type(m.Stamina)=="number" and type(m.MaxStamina)=="number" then plus.sprint=m end
                end)
            end
            return
        end
        local m=plus.sprint
        local n,cap=m.Stamina,m.MaxStamina
        if type(n)~="number" or type(cap)~="number" or cap<=0 then plus.sprint=nil return end
        if opt.staminaMode>1 then
            local desired=opt.staminaMode==4 and cap or math.max(n,math.min(cap*0.8,n+dt*cap*(opt.staminaMode==2 and 0.15 or 0.30)))
            if not pcall(function() m.Stamina=desired end) then
                opt.staminaMode=1 refresh() status.Text="Stamina protegida pelo jogo." return
            end
        end
        if opt.autoStop and opt.staminaMode~=4 and n<=1 and m.IsSprinting and not plus.stopped and type(m.Toggle)=="function" then
            plus.stopped=pcall(function() m:Toggle() end)
        elseif n>1 then plus.stopped=false end
        status.Text="Stamina local · "..math.floor(m.Stamina).."/"..math.floor(cap).."\nO servidor pode limitar esta opção."
    end
    toggle(page,"Relógio da rodada","roundClock",clock)
    toggle(page,"Marcar geradores","gen",monitor)
    toggle(page,"Ocultar geradores completos","hideDone")
    toggle(page,"Exibir tipo de puzzle","puzzle")
    toggle(page,"Marcar itens","item",monitor)
    toggle(page,"Marcar doces","candy",monitor)
    toggle(page,"Marcar presentes","gift",monitor)
    toggle(page,"Marcar abóboras","pumpkin",monitor)
    toggle(page,"Nomes nas marcações","mapNames")
    slider(page,"Alcance do mapa","mapRange",50,1000,25," studs")
    colorButton("Geradores","genHue")
    colorButton("Itens","itemHue")
    colorButton("Assassinos","hunterHue")
    colorButton("Sobreviventes","runnerHue")
    toggle(page,"Campo de visão ampliado","wide",view)
    slider(page,"Campo de visão","viewAngle",50,115,5,"°")
    toggle(page,"Zoom estendido","far",view)
    slider(page,"Distância de zoom","zoomRange",25,400,25," studs")
    local hidden={}
    local function restoreFilters()
        for o,k in pairs(hidden) do
            pcall(function() if o[k]==false then o[k]=true end end)
        end
        table.clear(hidden)
    end
    local function filterEffects()
        local lighting=game:GetService("Lighting")
        local function hide(o,k)
            if o and o[k]==true then hidden[o]=k o[k]=false end
        end
        if opt.injury then
            local o=lighting:FindFirstChild("HealthDesaturation")
            if o and o:IsA("ColorCorrectionEffect") then hide(o,"Enabled") end
        end
        if opt.blur then
            local o=lighting:FindFirstChild("BlindnessBlur")
            if o and o:IsA("BlurEffect") then hide(o,"Enabled") end
        end
        local function hideLayer(name)
            local o=playerGui:FindFirstChild(name,true)
            if o and o:IsA("ScreenGui") then hide(o,"Enabled")
            elseif o and o:IsA("GuiObject") then hide(o,"Visible") end
        end
        if opt.scare then hideLayer("C00lCandyJumpscare") end
        if opt.deathLayer then hideLayer("DeathUI") end
        for o in pairs(hidden) do if not o.Parent then hidden[o]=nil end end
    end
    local function changeFilter() restoreFilters() filterEffects() end
    toggle(page,"Reduzir efeito de ferimento","injury",changeFilter)
    toggle(page,"Remover desfoque de cegueira","blur",changeFilter)
    toggle(page,"Ocultar sustos de doces","scare",changeFilter)
    toggle(page,"Ocultar tela de morte","deathLayer",changeFilter)
    function state.plusTick(dt)
        sprint(dt)
        plus.elapsed=plus.elapsed+dt
        if plus.elapsed<((opt.light or opt.smooth) and 0.55 or 0.25) then return end
        plus.elapsed=0
        if plus.active then paintMap() end
        if opt.injury or opt.blur or opt.scare or opt.deathLayer then filterEffects() end
        if opt.roundClock or timer.Visible then clock() end
        if opt.wide or opt.far or plus.cam or plus.zoom then view() end
    end
    function state.plusReset()
        restoreFilters()
        stop()
        restoreView()
        plus.applied,plus.setView,plus.sprint,plus.stopped=nil,nil,nil,false
        timer.Visible=false
        setPosition(timer,12,136)
    end
end
state.buildPlus()

local function returnDefaults()
    if type(state.plusReset)=="function" then pcall(state.plusReset) end
    if type(state.smooth)=="function" then pcall(state.smooth,false) end
    state.progress=nil
    opt=table.clone(defaults)
    aim.latched=false
    coins.learned=nil
    state.tipTime,state.expires=0,0
    table.clear(rules.profiles)
    table.clear(rules.custom)
    table.clear(radar.overrides)
    stopAim()
    resetSkills()
    clearRadar()
    clearPowers()
    setupCoins()
    layout(true)
    setPosition(mini,12,78)
    refresh()
    note("Configuração restaurada")
end
action(skillPage,"Aprender botão",C.blue,function() picking(true) end)
action(skillPage,"Atualizar habilidades",C.mint,function()
    skills.dirty=true
    note("Lendo habilidades do personagem")
end)
hint(skillPage,"Toque no primeiro botão de cada linha para mudar a condição. O botão do meio liga a função. A mira pode seguir um rival ou aliado.",74)
hint(skillPage,"Auto usa ferramentas equipadas ou ações compatíveis. Aviso sinaliza quando tocar. Localizar destaca o botão original. A mira não dispara.",82)
toggle(skillPage,"Pausar automações e mira","pause",function() stopAim() end)
toggle(skillPage,"Recargas ao minimizar","timers")
slider(skillPage,"Vida baixa","lowHP",10,90,5,"%")
slider(skillPage,"Bloqueio e ataque","melee",3,25,1," studs")
slider(skillPage,"Alcance de suporte","aidRange",10,200,5," studs")
slider(skillPage,"Intervalo da moeda","coinInterval",10,100,5,"ds")
hint(skillPage,"Auto Coin usa a habilidade de jogar a moeda. Se o jogo informar o limite de cargas, a função pausa quando ele for atingido.",74)
hint(skillPage,"Auto Block reage à distância do rival. Ajuste o alcance acima. As funções automáticas desligam ao trocar de personagem.",72)
hint(skillPage,"Ações visuais para qualquer personagem",36).TextColor3=C.mint

local powerRow = row(skillPage, 50, true)
local buttons = {}
for i, option in ipairs({{"Pulso",beginPulse},{"Luz",switchLamp},{"Marcar",switchBeacon}}) do
    local a = button(powerRow, option[1], UDim2.new(1/3,-4,1,0), UDim2.new((i-1)/3,2,0,0), C.card, C.text, option[2])
    local b = button(dock, option[1], UDim2.new(1/3,-16,1,-8), UDim2.new((i-1)/3,38-14*(i-1),0,4),
        C.card, C.text, option[2])
    b.TextSize = 12
    buttons[i] = {a,b}
end
local function paintPowers()
    local titles = {power.pulse > 0 and ("Pulso "..math.ceil(power.pulse).."s") or "Pulso",
        power.lamp and "Apagar" or "Luz", power.beacon and "Limpar" or "Marcar"}
    local on = {power.pulse > 0, power.lamp ~= nil, power.beacon ~= nil}
    for i, group in ipairs(buttons) do
        for _, b in ipairs(group) do
            b.Text = titles[i]
            b.BackgroundColor3 = on[i] and C.mint or C.card
            b.TextColor3 = on[i] and C.ink or C.text
        end
    end
end
local function updatePowers()
    local mine = liveRoot(me.Character)
    if not mine then clearPowers() end
    if power.lamp and power.lamp.Parent ~= mine then power.lamp:Destroy() power.lamp = nil end
    if power.beacon then
        if not power.beacon.Parent or not power.beaconGui.Parent then
            clearBeacon()
        else
            local d = (mine.Position - power.beacon.WorldPosition).Magnitude
            power.beaconText.Text = "Voltar · " .. distanceText(math.round(d))
        end
    end
    paintPowers()
    dock.Visible = opt.dock and state.minimized and not state.learning
end
toggle(skillPage,"Atalhos ao minimizar", "dock")
hint(skillPage,"Pulso destaca jogadores por 6 s. Luz ilumina o caminho. Marcar guarda um ponto de retorno até você limpar a marca.",64)

toggle(skillPage,"Modo leve","light")
action(skillPage,"Centralizar painel e atalhos",C.blue,function()
    setPosition(mini,12,78)
    layout(true)
end)
action(skillPage,"Restaurar padrões",C.gold,returnDefaults)
hint(skillPage,"Arraste pelo título. Toque em − para minimizar, no Tobi para reabrir e em × para encerrar. Os ajustes valem nesta sessão.",72)
refresh()

-- Chat oficial Roblox. Só envia quando o usuário toca em Enviar;
-- TextChatService aplica os filtros e regras de entrega do próprio Roblox.
do
    local page=pages[5]
    hint(page,"CHAT ROBLOX · envio manual pelo TextChatService. As mensagens passam pelos filtros oficiais do Roblox; nenhum texto é enviado automaticamente.",66)
    local chatLogRow=row(page,148,true)
    local chatLog=label(chatLogRow,"Conectando ao chat oficial...",UDim2.new(1,-16,1,-12),px(8,6),11,C.text,normal)
    chatLog.TextWrapped=true
    chatLog.TextYAlignment=Enum.TextYAlignment.Top
    chatLog.TextTruncate=Enum.TextTruncate.None
    local chatInputRow=row(page,42,true)
    local chatInput=create("TextBox",chatInputRow,{
        Size=UDim2.new(1,-18,1,-8),Position=px(9,4),
        BackgroundColor3=rgb(25,18,24),BorderSizePixel=0,
        ClearTextOnFocus=false,Text="",PlaceholderText="Mensagem para o chat Roblox...",
        PlaceholderColor3=C.muted,TextColor3=C.text,TextSize=12,Font=normal,
        MultiLine=false,TextXAlignment=Enum.TextXAlignment.Left,
    })
    round(chatInput,8)
    create("UIPadding",chatInput,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
    local chatLines={}
    local channel=nil
    local lastSent=0
    local function appendChat(prefix,message)
        message=tostring(message or ""):gsub("[%c]"," ")
        if message=="" then return end
        table.insert(chatLines,prefix..": "..message)
        while #chatLines>24 do table.remove(chatLines,1) end
        chatLog.Text=table.concat(chatLines,"\n")
    end
    local function resolveChannel()
        local ok,service=pcall(function() return game:GetService("TextChatService") end)
        if not ok or not service then return nil end
        local folder=service:FindFirstChild("TextChannels")
        if not folder then return nil end
        return folder:FindFirstChild("RBXGeneral") or folder:FindFirstChild("RBXTeam")
    end
    channel=resolveChannel()
    if channel then
        chatLog.Text="Chat oficial conectado. As mensagens recebidas aparecerão aqui."
        connect(channel.MessageReceived,function(message)
            local prefix="Roblox"
            local source=message.TextSource
            if source and source.UserId==me.UserId then
                prefix="Você"
            elseif message.PrefixText and message.PrefixText~="" then
                prefix=message.PrefixText
            end
            appendChat(prefix,message.Text)
        end)
    else
        chatLog.Text="TextChatService/RBXGeneral não está disponível nesta experiência. O envio fica desativado."
    end
    local sendChat
    sendChat=action(page,"Enviar no chat oficial",C.red,function()
        local message=trim(chatInput.Text)
        if message=="" then return end
        if #message>180 then
            note("Mensagem muito longa. Limite local: 180 caracteres.")
            return
        end
        if os.clock()-lastSent<1.5 then
            note("Aguarde um instante antes de enviar outra mensagem.")
            return
        end
        channel=resolveChannel()
        if not channel then
            note("Chat oficial indisponível nesta experiência.")
            return
        end
        lastSent=os.clock()
        sendChat.Text="Enviando..."
        sendChat.Active=false
        task.spawn(function()
            local ok,err=pcall(function() channel:SendAsync(message) end)
            if ok then
                chatInput.Text=""
                appendChat("Você","Mensagem enviada ao TextChatService")
            else
                note("O Roblox recusou o envio: "..tostring(err):sub(1,180))
            end
            if app.alive then
                sendChat.Text="Enviar no chat oficial"
                sendChat.Active=true
            end
        end)
    end)
    connect(chatInput.FocusLost,function(enterPressed)
        if enterPressed and sendChat.Active then sendChat:Activate() end
    end)
end

-- Redux Music. O som fica no SoundService deste cliente. Não há faixas
-- embutidas nem consultas de áudio a sites externos.
function state.buildMusic()
    local page,accent=pages[6],colors[6]
    local assets=game:GetService("AssetService")
    local audio=game:GetService("SoundService")
    local json=game:GetService("HttpService")
    local file="ReduxMusic_v1_"..tostring(me.UserId)..".json"
    local M={queue={},favs={},links={},playlists={},selectedPlaylist=1,results={},hist={},heard={},list={},section=1,serial=0,query=0,
        volume=45,repeatMode=1,shuffle=false,mini=true,phase="idle",hint="",dirty=false,
        canSave=executorFunction("readfile")~=nil and executorFunction("writefile")~=nil}
    local ui={}
    local function cleanText(v)
        if type(v)~="string" or #v>512 then return "" end
        return trim((v:gsub("%c"," ")))
    end
    local function digits(v)
        if type(v)=="number" and v>0 and v%1==0 and v<9007199254740992 then v=string.format("%.0f",v) end
        if type(v)=="string" and #v<=18 and v:match("^[1-9]%d*$") then return v end
    end
    local function track(id,title,artist)
        id=digits(id)
        if not id then return nil end
        title=cleanText(title)
        return {id=id,title=title~="" and title or ("Áudio "..id),artist=cleanText(artist)}
    end
    local function video(v)
        if type(v)=="string" and #v==11 and v:match("^[%w_%-]+$") then return v end
    end
    local function parse(s)
        local lower=s:lower()
        if digits(s) then return "id",s end
        local asset=digits(lower:match("^rbxassetid://(%d+)$"))
        if asset then return "id",asset end
        local host,path=s:match("^https?://([^/]+)/(.+)$")
        if not host then host,path=s:match("^([%w%.%-]+%.[%a]+)/(.+)$") end
        if host then
            host=host:lower():gsub("^www%.","")
            local bare=path:match("^[^?#]+") or ""
            local y
            if host=="youtu.be" then y=bare:match("^([^/]+)/?$")
            elseif host=="youtube.com" or host=="m.youtube.com" or host=="music.youtube.com" then
                if bare=="watch" then y=path:match("[?&]v=([^&#]+)")
                else y=bare:match("^shorts/([^/]+)/?$") or bare:match("^live/([^/]+)/?$") or bare:match("^embed/([^/]+)/?$") end
            elseif host=="create.roblox.com" or host=="roblox.com" then
                local a=digits(bare:match("^store/asset/(%d+)%f[%D]") or bare:match("^library/(%d+)%f[%D]"))
                if a then return "id",a end
            end
            if video(y) then return "yt",y end
            return "invalid"
        end
        if s=="" or #s>100 or s:find("://",1,true) or s:match("^%d+$") or s:find("/",1,true) then return "invalid" end
        return "search",s
    end
    local function index(list,id)
        for i,t in ipairs(list) do if t.id==id then return i end end
    end
    local function mark() M.dirty=true M.wait=0.5 end
    local function save()
        M.dirty=false
        if not M.canSave then return end
        local ok=pcall(function()
            local serialized=json:JSONEncode({version=2,queue=M.queue,favs=M.favs,links=M.links,playlists=M.playlists,
                selectedPlaylist=M.selectedPlaylist,volume=M.volume,shuffle=M.shuffle,mini=M.mini,repeatMode=M.repeatMode})
            local saved,saveErr=writeExecutorFile(file,serialized)
            if not saved then error(saveErr or "Falha ao salvar") end
        end)
        if not ok then M.canSave=false end
    end
    local function restore()
        if not M.canSave then return end
        local ok,s=readExecutorFile(file)
        if not ok or type(s)~="string" or s=="" then return end
        if #s>524288 then M.canSave=false return end
        local decoded,d=pcall(function()return json:JSONDecode(s)end)
        if not decoded or type(d)~="table" or (d.version~=1 and d.version~=2) then M.canSave=false return end
        for _,key in ipairs({"queue","favs","links"}) do
            if type(d[key])=="table" then
                for _,src in ipairs(d[key]) do
                    if #M[key]>=80 then break end
                    if type(src)=="table" then
                        if key=="links" then
                            if video(src.id) and not index(M.links,src.id) then
                                local link={id=src.id}
                                local assoc=src.audio
                                if type(assoc)=="table" then link.audio=track(assoc.id,assoc.title,assoc.artist) end
                                table.insert(M.links,link)
                            end
                        else
                            local t=track(src.id,src.title,src.artist)
                            if t and not index(M[key],t.id) then table.insert(M[key],t) end
                        end
                    end
                end
            end
        end
        if type(d.playlists)=="table" then
            for _,src in ipairs(d.playlists) do
                if #M.playlists>=20 then break end
                if type(src)=="table" and type(src.name)=="string" and #src.name<=48 then
                    local playlist={name=cleanText(src.name),tracks={}}
                    if playlist.name~="" then
                        if type(src.tracks)=="table" then
                            for _,item in ipairs(src.tracks) do
                                if #playlist.tracks>=80 then break end
                                if type(item)=="table" then
                                    local t=track(item.id,item.title,item.artist)
                                    if t and not index(playlist.tracks,t.id) then table.insert(playlist.tracks,t) end
                                end
                            end
                        end
                        table.insert(M.playlists,playlist)
                    end
                end
            end
        end
        if type(d.selectedPlaylist)=="number" then M.selectedPlaylist=math.clamp(math.floor(d.selectedPlaylist),1,math.max(1,#M.playlists)) end
        if type(d.volume)=="number" then M.volume=math.clamp(math.round(d.volume),0,100) end
        if d.repeatMode==2 or d.repeatMode==3 then M.repeatMode=d.repeatMode end
        M.mini=d.mini~=false
        M.shuffle=d.shuffle==true
    end
    restore()
    local function length()
        if M.sound and M.sound.IsLoaded then return M.sound.TimeLength end
        return 0
    end
    local function stamp(n)
        n=math.floor(math.clamp(n,0,359999))
        return string.format("%d:%02d",math.floor(n/60),n%60)
    end
    local function drop()
        M.serial=M.serial+1
        if M.ended then M.ended:Disconnect() M.ended=nil end
        local old=M.sound
        M.sound=nil
        if old then old:Stop() old:Destroy() end
        M.phase="idle"
    end
    function M.error(message)
        drop()
        M.phase="error"
        M.reason=message
        M.paint()
    end
    function M.start(t,back)
        if not t or not digits(t.id) then return end
        local at=index(M.queue,t.id)
        if not at then
            if #M.queue>=80 then
                M.hint="Fila cheia. Remova uma faixa."
                M.show(3)
                return
            end
            table.insert(M.queue,t)
            mark()
        else t=M.queue[at] end
        if not back and M.current and M.current.id~=t.id then
            table.insert(M.hist,M.current.id)
            if #M.hist>80 then table.remove(M.hist,1) end
        end
        drop()
        M.current=t
        if M.shuffle then M.heard[t.id]=true end
        M.phase="loading"
        M.loadTime=0
        M.reason=""
        local token=M.serial
        local ok=pcall(function()
            local snd=Instance.new("Sound")
            M.sound=snd
            snd.Name="ReduxMusicLocal"
            snd.Volume=M.volume/100
            snd.Looped=false
            snd.SoundId="rbxassetid://"..t.id
            M.ended=snd.Ended:Connect(function()
                if token~=M.serial or not app.alive or M.phase~="playing" then return end
                if M.repeatMode==2 then
                    snd.TimePosition=0
                    snd:Play()
                else
                    M.step(1,true)
                end
            end)
            snd.Parent=audio
        end)
        if not ok then M.error("O cliente não aceitou o áudio.") return end
        if t.title=="Áudio "..t.id then
            task.spawn(function()
                local good,meta=pcall(function()
                    return assets:GetAudioMetadataAsync({"rbxassetid://"..t.id})
                end)
                if not app.alive or token~=M.serial or not good or type(meta)~="table" then return end
                local item=meta[1]
                if type(item)~="table" or digits(item.AssetId)~=t.id then return end
                local info=track(t.id,item.Title,item.Artist)
                t.title,t.artist=info.title,info.artist
                mark()
                if M.section==1 then M.paint() else M.render() end
            end)
        end
        M.paint()
    end
    function M.step(dir,auto)
        local n=#M.queue
        if n==0 then return end
        local i=M.current and index(M.queue,M.current.id) or 0
        if dir<0 and M.shuffle then
            while #M.hist>0 do
                local h=index(M.queue,table.remove(M.hist))
                if h and h~=i then M.start(M.queue[h],true) return end
            end
        end
        if M.shuffle and dir>0 then
            local choices={}
            for j,t in ipairs(M.queue) do
                if not M.heard[t.id] and j~=i then table.insert(choices,j) end
            end
            if #choices==0 then
                M.heard={}
                if auto and M.repeatMode~=3 then drop() M.paint() return end
                for j=1,n do
                    if n==1 or j~=i then table.insert(choices,j) end
                end
            end
            i=choices[math.random(1,#choices)]
        elseif auto and i==n and M.repeatMode~=3 then
            drop()
            M.paint()
            return
        elseif i==0 then i=dir<0 and n or 1
        else i=(i-1+dir)%n+1 end
        M.start(M.queue[i],dir<0)
    end
    function M.play()
        if M.phase=="playing" then
            M.sound:Pause()
            M.phase="paused"
        elseif M.phase=="paused" then
            M.sound:Resume()
            M.phase="playing"
        elseif M.phase=="loading" then
            drop()
        elseif M.current or M.queue[1] then
            M.start(M.current or M.queue[1])
        else
            M.show(2)
            pcall(function() ui.input:CaptureFocus() end)
        end
        M.paint()
    end
    local function toggleList(list,t)
        if not t then return end
        local at=index(list,t.id)
        if at then
            if list==M.queue and M.current and M.current.id==t.id then drop() M.current=nil end
            if list==M.queue then M.heard[t.id]=nil end
            table.remove(list,at)
        elseif #list<80 then table.insert(list,t)
        else M.hint="Limite de 80. Remova um item." end
        mark()
        M.render()
    end
    local dark=rgb(23,17,39)
    local soft=rgb(57,42,83)
    local function key(parent,name,text,size,pos,callback,bg,fg)
        local b=button(parent,text,size,pos,bg or soft,fg or C.text,callback)
        b.Name=name
        b.TextSize=12
        return b
    end
    local function center(parent,text,size,pos,fontsize,color)
        local t=label(parent,text,size,pos,fontsize,color,bold)
        t.TextXAlignment=Enum.TextXAlignment.Center
        return t
    end
    local function box(name,h)
        local b=row(page,h)
        b.Name,b.BackgroundColor3,b.BackgroundTransparency=name,dark,0.04
        return b
    end
    -- Busca fixa e cinco seções. A lista é rolável independentemente da busca.
    local top=frame(window,UDim2.new(1,-20,0,85),px(10,100))
    top.Name,top.Visible="NavegacaoMusical",false
    state.musicTop=top
    ui.input=round(create("TextBox",top,{
        Name="BuscarMusica",Size=UDim2.new(1,-78,0,42),Position=px(0,0),
        BackgroundColor3=dark,TextColor3=C.text,PlaceholderColor3=C.muted,BorderSizePixel=0,
        Text="",PlaceholderText="Nome, ID ou link do YouTube",TextSize=13,
        Font=normal,ClearTextOnFocus=false,MultiLine=false,TextXAlignment=Enum.TextXAlignment.Left
    }),11)
    create("UIPadding",ui.input,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,6)})
    key(top,"MusicGo","Buscar",px(72,42),UDim2.new(1,-72,0,0),function() M.submit() end,accent,C.ink)
    connect(ui.input.FocusLost,function(enter) if enter then M.submit() end end)
    ui.sections={}
    for i,title in ipairs({"Ouvir","Busca","Fila","Curtidas","Links","Playlists"}) do
        local start=(i-1)/6
        ui.sections[i]=key(top,"Musica"..i,title,UDim2.new(1/6,-3,0,36),UDim2.new(start,1,0,48),
            function() M.hint="" M.show(i) end)
        ui.sections[i].TextSize=10
    end
    local card=box("PlayerMusical",220)
    create("UIStroke",card,{Thickness=1,Color=soft})
    local cover=frame(card,px(42,42),px(10,9),C.mint,10)
    for i,n in ipairs({10,21,29,16,24}) do
        frame(cover,px(4,n),px(6+(i-1)*6,math.floor((42-n)/2)),C.ink,2)
    end
    ui.title=label(card,"",UDim2.new(1,-119,0,21),px(61,10),15,C.text,bold)
    ui.artist=label(card,"",UDim2.new(1,-119,0,18),px(61,31),12,C.muted,normal)
    ui.star=key(card,"MusicFav","♡",px(43,42),UDim2.new(1,-52,0,9),function()
        toggleList(M.favs,M.current)
    end)
    ui.star.TextSize=21
    ui.input.ClipsDescendants=true
    ui.at=center(card,"0:00",px(44,26),px(5,53),11,C.muted)
    ui.total=center(card,"0:00",px(44,26),UDim2.new(1,-49,0,53),11,C.muted)
    local function sliderBar(name,w,pos,set)
        local hit=frame(card,w,pos)
        hit.Name,hit.Active=name,true
        local rail=frame(hit,UDim2.new(1,-8,0,5),UDim2.new(0,4,0.5,-2),soft,3)
        local fill=frame(rail,UDim2.new(0,0,1,0),px(0,0),accent,3)
        local knob=frame(rail,px(12,12),px(-6,-4),C.text,6)
        local function move(p)
            if rail.AbsoluteSize.X>=1 then set(math.clamp((p.X-rail.AbsolutePosition.X)/rail.AbsoluteSize.X,0,1)) end
        end
        connect(hit.InputBegan,function(io)
            if drag(io,move,function() page.ScrollingEnabled=true end) then
                page.ScrollingEnabled=false
                move(io.Position)
            end
        end)
        return function(f)
            fill.Size=UDim2.new(f,0,1,0)
            knob.Position=UDim2.new(f,-6,0,-4)
        end
    end
    ui.seek=sliderBar("MusicSeek",UDim2.new(1,-102,0,28),px(51,52),function(f)
        local n=length()
        if n>0 then
            M.sound.TimePosition=math.min(f*n,math.max(0,n-0.02))
            M.progress()
        end
    end)
    key(card,"MusicBack","Anterior",UDim2.new(0.245,-6,0,42),px(7,82),function() M.step(-1) end)
    ui.play=key(card,"MusicPlay","Tocar",UDim2.new(0.305,-5,0,42),UDim2.new(0.245,5,0,82),M.play,accent,C.ink)
    key(card,"MusicNext","Próxima",UDim2.new(0.245,-6,0,42),UDim2.new(0.55,5,0,82),function() M.step(1) end)
    key(card,"MusicStop","Parar",UDim2.new(0.205,-11,0,42),UDim2.new(0.795,4,0,82),function()
        drop() M.paint()
    end)
    local function volume(n)
        M.volume=math.clamp(n,0,100)
        if M.sound then M.sound.Volume=M.volume/100 end
        mark()
        M.paint()
    end
    ui.mute=key(card,"MusicMute","Volume",px(70,36),px(7,130),function()
        if M.volume>0 then M.beforeMute=M.volume volume(0) else volume(M.beforeMute or 45) end
    end)
    ui.volText=center(card,"",px(42,29),UDim2.new(1,-48,0,134),12,accent)
    ui.volume=sliderBar("MusicVolume",UDim2.new(1,-139,0,38),px(84,129),function(f) volume(math.round(100*f)) end)
    ui.random=key(card,"MusicShuffle","Aleatório",UDim2.new(0.33,-9,0,38),px(7,174),function()
        M.shuffle=not M.shuffle M.hist={} M.heard={}
        if M.shuffle and M.current then M.heard[M.current.id]=true end
        mark() M.paint()
    end)
    ui.loop=key(card,"MusicRepeat","Repetir",UDim2.new(0.38,-5,0,38),UDim2.new(0.33,3,0,174),function()
        M.repeatMode=M.repeatMode%3+1 mark() M.paint()
    end)
    ui.mini=key(card,"MusicMini","Mini",UDim2.new(0.29,-10,0,38),UDim2.new(0.71,3,0,174),function()
        M.mini=not M.mini mark() M.paint()
    end)
    ui.message=box("MusicInfo",57)
    ui.line=wrap(label(ui.message,"",UDim2.new(1,-18,1,-6),px(9,3),12,C.muted))
    ui.all=box("MusicAll",42)
    ui.allBtn=key(ui.all,"MusicAllBtn","Adicionar à fila",scale(1,1),px(0,0),function()
        local list=M.section==2 and M.results or M.favs
        local count=0
        for _,t in ipairs(list) do
            if #M.queue>=80 then break end
            if not index(M.queue,t.id) then table.insert(M.queue,t) count=count+1 end
        end
        mark()
        M.hint=count.." adicionadas • "..#M.queue.."/80 na fila"
        M.show(3)
    end,soft,accent)
    ui.more=box("MusicMore",42)
    ui.more.LayoutOrder=100000
    key(ui.more,"MusicPage","Mais resultados",scale(1,1),px(0,0),function() M.searchPage() end)
    local playlistTools=box("MusicPlaylistTools",154)
    ui.playlistName=round(create("TextBox",playlistTools,{
        Name="PlaylistName",Size=UDim2.new(1,-16,0,36),Position=px(8,7),
        BackgroundColor3=rgb(34,25,49),BorderSizePixel=0,Text="",ClearTextOnFocus=false,
        PlaceholderText="Nome da playlist (ou uma existente)",PlaceholderColor3=C.muted,TextColor3=C.text,
        TextSize=12,Font=normal,
    }),8)
    create("UIPadding",ui.playlistName,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
    ui.playlistCreate=key(playlistTools,"PlaylistCreate","Criar / selecionar",UDim2.new(0.5,-11,0,34),px(8,48),function()
        local name=cleanText(ui.playlistName.Text)
        if name=="" then M.hint="Digite o nome da playlist."
        else
            local found
            for i,p in ipairs(M.playlists) do if p.name:lower()==name:lower() then found=i break end end
            if found then M.selectedPlaylist=found; M.hint="Playlist selecionada."
            elseif #M.playlists>=20 then M.hint="Limite de 20 playlists."
            else table.insert(M.playlists,{name=name,tracks={}}); M.selectedPlaylist=#M.playlists; M.hint="Playlist criada e selecionada." end
        end
        mark(); M.render()
    end,accent,C.ink)
    ui.playlistAdd=key(playlistTools,"PlaylistAddCurrent","Adicionar faixa atual",UDim2.new(0.5,-11,0,34),UDim2.new(0.5,3,0,48),function()
        local p=M.playlists[M.selectedPlaylist]
        if not p then M.hint="Crie ou selecione uma playlist primeiro."
        elseif not M.current then M.hint="Toque ou selecione uma faixa antes."
        elseif index(p.tracks,M.current.id) then M.hint="Essa faixa já está na playlist."
        elseif #p.tracks>=80 then M.hint="Playlist cheia (80 faixas)."
        else table.insert(p.tracks,M.current); M.hint="Faixa adicionada à playlist." end
        mark(); M.render()
    end,soft,C.text)
    ui.playlistPlay=key(playlistTools,"PlaylistPlay","Enviar playlist à fila",UDim2.new(0.5,-11,0,34),px(8,91),function()
        local p=M.playlists[M.selectedPlaylist]
        if not p or #p.tracks==0 then M.hint="Playlist vazia."
        else
            for _,t in ipairs(p.tracks) do if not index(M.queue,t.id) and #M.queue<80 then table.insert(M.queue,t) end end
            mark(); M.hint="Playlist adicionada à fila."; M.show(3)
        end
        M.render()
    end,soft,C.text)
    ui.playlistDelete=key(playlistTools,"PlaylistDelete","Excluir playlist",UDim2.new(0.5,-11,0,34),UDim2.new(0.5,3,0,91),function()
        if M.playlists[M.selectedPlaylist] then
            table.remove(M.playlists,M.selectedPlaylist)
            M.selectedPlaylist=math.max(1,math.min(M.selectedPlaylist,#M.playlists))
            M.hint="Playlist excluída."
        else M.hint="Nenhuma playlist selecionada." end
        mark(); M.render()
    end,soft,C.text)
    -- Miniplayer desacoplado da aba. Arraste o título ou toque para abrir.
    local little=frame(safe,px(216,44),px(142,42),dark,12)
    little.Name,little.Visible,little.ZIndex="MiniMusica",false,4
    create("UIStroke",little,{Color=accent,Thickness=1})
    local grip=frame(little,px(121,44),px(0,0))
    grip.Active=true
    label(grip,"REDUX  /  SOM",px(105,14),px(10,5),10,accent,bold)
    ui.littleTitle=label(grip,"",px(105,18),px(10,20),12,C.text,bold)
    ui.littlePlay=key(little,"MusicMiniPlay","▶",px(41,36),px(123,4),M.play,accent,C.ink)
    key(little,"MusicMiniNext","››",px(41,36),px(170,4),function() M.step(1) end).TextSize=18
    draggable(grip,little,function() selectTab(6) M.show(1) minimize(false) end)
    function state.musicLayout(centered)
        local w=safe.AbsoluteSize.X
        local x=math.max(143,(w-216)/2)
        local y=40
        if w<365 then x,y=(w-216)/2,185 end
        if opt.dock and w<850 and w>=365 then x,y=w-224,130 end
        setPosition(little,centered and x or little.Position.X.Offset,centered and y or little.Position.Y.Offset)
    end
    function state.musicMini()
        if state.minimized and M.dock~=opt.dock then
            if M.dock~=nil then state.musicLayout(true) end
            M.dock=opt.dock
        end
        little.Visible=M.mini and state.minimized and not state.learning and not state.picking
            and (M.phase=="playing" or M.phase=="paused" or M.phase=="loading")
    end
    M.dock=opt.dock
    state.musicLayout(true)
    function M.progress()
        local n=length()
        local t=n>0 and M.sound.TimePosition or 0
        ui.at.Text=stamp(t)
        ui.total.Text=stamp(n)
        ui.seek(n>0 and math.clamp(t/n,0,1) or 0)
    end
    local function accentBtn(b,on)
        b.BackgroundColor3=on and accent or soft
        b.TextColor3=on and C.ink or C.text
    end
    function M.paint()
        local t=M.current
        local playing=M.phase=="playing"
        local loading=M.phase=="loading"
        ui.title.Text=t and t.title or "Redux Music"
        ui.artist.Text=loading and "Carregando…" or M.phase=="error" and "Áudio indisponível"
            or t and ((t.artist~="" and t.artist.." · " or "").."ID "..t.id) or "Busque por nome ou cole um ID"
        ui.star.Visible=t~=nil
        ui.star.Text=t and index(M.favs,t.id) and "♥" or "♡"
        ui.star.TextColor3=accent
        cover.BackgroundColor3=playing and accent or C.mint
        ui.play.Text=playing and "Pausar" or M.phase=="paused" and "Continuar" or loading and "Cancelar"
            or M.phase=="error" and "Tentar" or not t and #M.queue==0 and "Buscar" or "Tocar"
        ui.volText.Text=M.volume.."%"
        ui.volume(M.volume/100)
        ui.mute.Text=M.volume==0 and "Ativar" or "Silenciar"
        ui.loop.Text=({"Repetir","Repetir 1","Repetir fila"})[M.repeatMode]
        accentBtn(ui.random,M.shuffle) accentBtn(ui.loop,M.repeatMode~=1) accentBtn(ui.mini,M.mini)
        ui.littleTitle.Text=t and t.title or ""
        ui.littlePlay.Text=loading and "×" or playing and "Ⅱ" or "▶"
        ui.littlePlay.TextSize=16
        if M.section==1 then
            if M.phase=="error" then ui.line.Text=M.reason
            elseif t then ui.line.Text="Fila  •  "..(index(M.queue,t.id) or 0).." de "..#M.queue.."     "..(M.canSave and "Biblioteca local" or "Só nesta sessão")
            else ui.line.Text="Use áudios permitidos no Roblox. Links do YouTube podem virar atalhos para IDs na seção Links." end
        end
        state.musicMini()
        M.progress()
    end
    local function loadTrack(t)
        M.hint=""
        M.show(1)
        M.start(t)
    end
    local function makeRow(i)
        local r={root=box("MusicRow"..i,57)}
        r.main=key(r.root,"Listen"..i,"",UDim2.new(1,-101,1,0),px(0,0),function()
            local t=r.item
            if not t then return end
            if M.section~=5 then loadTrack(t) return end
            if t.audio then loadTrack(t.audio) return end
            ui.input.Text="https://youtu.be/"..t.id
            M.hint="Link no campo acima. Toque um áudio do Roblox e volte para vinculá-lo."
            M.render()
        end,dark)
        r.title=label(r.main,"",UDim2.new(1,-14,0,21),px(10,7),14,C.text,bold)
        r.artist=label(r.main,"",UDim2.new(1,-14,0,18),px(10,29),11,C.muted)
        r.a=key(r.root,"MusicStar"..i,"",px(47,41),UDim2.new(1,-101,0,8),function()
            local t=r.item
            if not t then return end
            if M.section~=5 then M.hint="" toggleList(M.favs,t) return end
            if t.audio then
                t.audio=nil
                M.hint="Atalho removido. O link continua salvo."
            elseif M.current and (M.phase=="playing" or M.phase=="paused") then
                t.audio=M.current
                M.hint="Atalho vinculado ao ID "..M.current.id.."."
            else
                M.hint="Toque um áudio do Roblox antes de vincular."
            end
            mark() M.render()
        end)
        r.b=key(r.root,"MusicQueue"..i,"",px(42,41),UDim2.new(1,-49,0,8),function()
            if r.item then
                M.hint=""
                if M.section==6 then
                    local p=M.playlists[M.selectedPlaylist]
                    if p then
                        local at=index(p.tracks,r.item.id)
                        if at then table.remove(p.tracks,at); M.hint="Faixa removida da playlist." end
                        mark(); M.render()
                    end
                else
                    toggleList(M.section==5 and M.links or M.queue,r.item)
                end
            end
        end)
        return r
    end
    function M.render()
        local n=M.section
        local playlist=M.playlists[M.selectedPlaylist]
        local source=n==2 and M.results or n==3 and M.queue or n==4 and M.favs or n==5 and M.links or n==6 and (playlist and playlist.tracks or {}) or {}
        card.Visible=n==1
        playlistTools.Visible=n==6
        ui.all.Visible=(n==2 or n==4) and #source>0
        ui.more.Visible=n==2 and M.pages~=nil and not M.busy and #M.results<60
        for i,b in ipairs(ui.sections) do
            b.BackgroundColor3=i==n and C.mint or dark
            b.TextColor3=i==n and C.ink or C.muted
        end
        if n==2 then ui.line.Text=M.searchInfo or "Digite o nome de uma música ou um ID. Toque em + para adicionar sem tocar agora."
        elseif n==3 then ui.line.Text=M.hint~="" and M.hint or (#source==0 and "Fila vazia. Use + na Busca." or #source.." de 80 na fila. Toque para ouvir ou use − para retirar.")
        elseif n==4 then ui.line.Text=M.hint~="" and M.hint or #source==0 and "Toque no coração de uma música para salvá-la." or (#source.." curtidas • "..(M.canSave and "Salvas neste dispositivo" or "Só nesta sessão"))
        elseif n==5 then ui.line.Text=M.hint~="" and M.hint or "Salve links do YouTube como referência. Vincule ao áudio do Roblox em reprodução para usar como atalho."
        elseif n==6 then
            ui.line.Text=M.hint~="" and M.hint or (playlist and (playlist.name.." · "..#playlist.tracks.." faixas") or "Digite um nome para criar ou selecionar uma playlist.")
        end
        for i=1,math.max(#source,#M.list) do
            local t=source[i]
            local r=M.list[i] or makeRow(i)
            M.list[i]=r
            r.root.Visible=t~=nil
            r.item=t
            if t then
                if n==5 then
                    r.title.Text=t.audio and t.audio.title or "YouTube • "..t.id
                    r.title.TextColor3=C.text
                    r.artist.Text=t.audio and ("ID "..t.audio.id.." · "..t.id) or "Toque para ver o link"
                    r.a.Text=t.audio and "Soltar" or "Vincular"
                    r.a.TextSize=10
                    r.a.TextColor3=accent
                    r.b.Text="×"
                else
                    r.title.Text=t.title
                    r.title.TextColor3=M.current and t.id==M.current.id and accent or C.text
                    r.artist.Text=(t.artist~="" and t.artist.." · " or "")..t.id
                    r.a.TextSize=20
                    r.a.Text=index(M.favs,t.id) and "♥" or "♡"
                    r.a.TextColor3=accent
                    r.b.Text=index(M.queue,t.id) and "−" or "+"
                end
                r.b.TextSize=19
            end
        end
        M.paint()
    end
    function M.show(n)
        M.section=n
        page.CanvasPosition=Vector2.new(0,0)
        if n~=5 and n~=3 and n~=4 then M.hint="" end
        M.render()
    end
    local function fold(x)
        return norm(x:gsub("Á","a"):gsub("Ã","a"):gsub("É","e"):gsub("Ó","o"):gsub("Ç","c"):gsub("õ","o"):gsub("ú","u"))
    end
    local function searchRemote(q)
        local p=Instance.new("AudioSearchParams")
        local ok,result=pcall(function()
            p.SearchKeyword=q
            pcall(function() p.MaxPageSize=12 end)
            pcall(function() p.AudioSubType=Enum.AudioSubType.Music end)
            return assets:SearchAudioAsync(p)
        end)
        p:Destroy()
        if not ok then return nil end
        return result
    end
    function M.searchPage(q)
        if M.busy and not q then return end
        local pages=M.pages
        M.query=M.query+1
        local seq=M.query
        M.busy=true M.queryAge=0
        M.searchInfo="Buscando no catálogo do Roblox…"
        if q then
            M.results={} M.pages=nil
            local needle=fold(q)
            for _,list in ipairs({M.favs,M.queue}) do
                for _,t in ipairs(list) do
                    if #M.results<60 and needle~="" and fold(t.title.." "..t.artist):find(needle,1,true) and not index(M.results,t.id) then
                        table.insert(M.results,t)
                    end
                end
            end
            M.show(2)
        else M.render() end
        task.spawn(function()
            local ok,items,finished=pcall(function()
                if q then pages=searchRemote(q)
                elseif pages then pages:AdvanceToNextPageAsync() end
                if not pages then return nil,true end
                return pages:GetCurrentPage(),pages.IsFinished
            end)
            if not app.alive or seq~=M.query then return end
            M.busy=false
            if ok and type(items)=="table" then
                for _,v in ipairs(items) do
                    if type(v)=="table" then
                        local t=track(v.Id or v.AssetId,v.Title,v.Artist)
                        if t and not index(M.results,t.id) and #M.results<60 then table.insert(M.results,t) end
                    end
                end
                M.pages=not finished and pages or nil
                M.searchInfo=#M.results==0 and "Nenhum resultado. Tente outro termo ou use o ID do áudio." or (#M.results.." resultados. Toque para ouvir ou use + para a fila.")
            else
                M.pages=nil
                M.searchInfo="Catálogo indisponível. Use um ID ou as faixas locais encontradas."
            end
            if M.section==2 then M.render() end
        end)
    end
    function M.submit()
        local q=trim(ui.input.Text)
        if #q>1024 then q="" end
        local kind,id=parse(q)
        if kind=="search" then M.searchPage(id) return end
        M.query=M.query+1
        if M.busy then M.searchInfo="Busca cancelada." end
        M.busy=false
        if kind=="id" then
            local t=M.favs[index(M.favs,id)] or M.results[index(M.results,id)] or track(id)
            loadTrack(t)
        elseif kind=="yt" then
            local i=index(M.links,id)
            if i and M.links[i].audio then loadTrack(M.links[i].audio) return end
            if i then M.hint="Link já salvo. Vincule uma faixa do Roblox em reprodução."
            elseif #M.links>=80 then M.hint="Limite de 80 links. Apague um para continuar."
            else
                table.insert(M.links,1,{id=id})
                M.hint="Link salvo. Use Vincular com uma faixa do Roblox tocando. Não há reprodução direta do YouTube."
                mark()
            end
            M.show(5)
        else
            M.results={} M.pages=nil
            M.searchInfo="Use um nome, ID de áudio Roblox ou link de vídeo do YouTube."
            M.show(2)
        end
    end
    function state.musicTick(dt)
        if M.dirty then
            M.wait=M.wait-dt
            if M.wait<=0 then save() end
        end
        if M.busy then
            M.queryAge=M.queryAge+dt
            if M.queryAge>12 then
                M.query=M.query+1 M.busy=false M.pages=nil
                M.searchInfo="A busca demorou demais. Tente novamente ou cole um ID."
                if M.section==2 then M.render() end
            end
        end
        if not M.sound then return end
        if not M.sound.Parent then M.error("Som removido pelo jogo. Tente novamente.") return end
        if M.phase=="loading" then
            M.loadTime=M.loadTime+dt
            if M.sound.IsLoaded then
                M.phase="playing"
                local ok=pcall(function() M.sound:Play() end)
                if not ok then M.error("Não foi possível tocar este ID.") else M.paint() end
            elseif M.loadTime>=12 then
                M.error("Falha ao carregar. Verifique o ID, a conexão e a permissão do áudio nesta experiência.")
            end
        elseif M.phase=="playing" and selected==6 and M.section==1 and not state.minimized then
            M.age=(M.age or 0)+dt
            if M.age>0.20 then M.age=0 M.progress() end
        end
    end
    function state.closeMusic()
        M.query=M.query+1
        if M.dirty then save() end
        drop()
    end
    M.show(1)
end
state.buildMusic()



-- TOBI AI / EDWARD BRIDGE
-- Integração baseada no cliente TOBI_AI.lua e no contrato /api/chat usado
-- pelo aplicativo Edward AI. O arquivo APK é um WebView; não é um ModuleScript Luau.
do
    local page = pages[7]
    local HttpService = game:GetService("HttpService")
    local API_BASE = "https://tobi-ai-k38o.onrender.com"
    local MODEL = "z-ai/glm-5.3:free"
    local history = {}
    local HISTORY_FILE = "TOBI_AI_history_"..tostring(me.UserId)..".json"
    local memoryAvailable = executorFunction("readfile")~=nil and executorFunction("writefile")~=nil
    local busy, aiAlive, requestSeq = false, true, 0
    local circleArmed, circleDrawing = false, nil
    local circleVisual

    local function getRequest()
        return getExecutorRequest()
    end

    local function saveHistory()
        if not memoryAvailable then return false end
        local ok,data=pcall(function() return HttpService:JSONEncode({version=1,messages=history}) end)
        if not ok or type(data)~="string" or #data>131072 then return false end
        local saved=writeExecutorFile(HISTORY_FILE,data)
        return saved==true
    end
    local function extractReply(payload)
        if type(payload) ~= "table" then return nil end
        for _, key in ipairs({"content", "reply", "response", "message"}) do
            if type(payload[key]) == "string" and payload[key] ~= "" then return payload[key] end
        end
        local choices = payload.choices
        if type(choices) == "table" and type(choices[1]) == "table" then
            local msg = choices[1].message
            if type(msg) == "table" and type(msg.content) == "string" then return msg.content end
            if type(choices[1].text) == "string" then return choices[1].text end
        end
        if type(payload.data) == "table" then return extractReply(payload.data) end
        return nil
    end

    local titleRow = row(page, 43, true)
    local aiTitle = label(titleRow, "TOBI AI  ·  EDWARD BRIDGE", UDim2.new(1,-16,1,0), px(10,0), 14, C.red, bold)
    local statusRow = row(page, 38, true)
    local statusLabel = label(statusRow, "Backend: aguardando primeira conexão", UDim2.new(1,-16,1,0), px(10,0), 12, C.muted)
    state.tobiStatus = "Backend ainda não testado"

    local logFrame = row(page, 192, true)
    logFrame.BackgroundTransparency = 0.08
    local chatLog = create("ScrollingFrame", logFrame, {
        Name = "TOBI_AI_History", Size = scale(1,1), Position = px(0,0),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = px(0,0),
        ScrollingDirection = Enum.ScrollingDirection.Y,
    })
    local logLayout = create("UIListLayout", chatLog, {
        Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder,
    })
    create("UIPadding", chatLog, {
        PaddingTop = UDim.new(0,5), PaddingBottom = UDim.new(0,7),
        PaddingLeft = UDim.new(0,6), PaddingRight = UDim.new(0,6),
    })

    local function addAIMessage(roleName, content)
        local isUser = roleName == "user"
        local textValue = tostring(content or "")
        local item = create("TextLabel", chatLog, {
            Name = isUser and "UserMessage" or "AssistantMessage",
            Size = UDim2.new(1,-4,0,0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = isUser and rgb(75,27,44) or rgb(34,24,30),
            BackgroundTransparency = 0.04, BorderSizePixel = 0,
            Font = normal, TextSize = 12, TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            TextColor3 = C.text, Text = (isUser and "VOCÊ\n" or "TOBI\n") .. textValue,
        })
        round(item, 8)
        create("UIPadding", item, {
            PaddingTop = UDim.new(0,7), PaddingBottom = UDim.new(0,7),
            PaddingLeft = UDim.new(0,8), PaddingRight = UDim.new(0,8),
        })
        task.defer(function()
            if chatLog.Parent then
                chatLog.CanvasPosition = Vector2.new(0, math.max(0, logLayout.AbsoluteContentSize.Y + 30))
            end
        end)
        return item
    end

    local memoryLoaded=false
    if memoryAvailable then
        local ok,data=readExecutorFile(HISTORY_FILE)
        if ok and type(data)=="string" and #data<=131072 and data~="" then
            local decoded,payload=pcall(function() return HttpService:JSONDecode(data) end)
            if decoded and type(payload)=="table" and type(payload.messages)=="table" then
                for _,entry in ipairs(payload.messages) do
                    if #history>=20 then break end
                    if type(entry)=="table" and (entry.role=="user" or entry.role=="assistant")
                        and type(entry.content)=="string" and #entry.content<=6000 then
                        table.insert(history,{role=entry.role,content=entry.content})
                        addAIMessage(entry.role,entry.content)
                    end
                end
                memoryLoaded=#history>0
            end
        end
    end

    local tokenRow = row(page, 38, true)
    local bearerToken = create("TextBox", tokenRow, {
        Size=UDim2.new(1,-18,1,-8), Position=px(9,4),
        BackgroundColor3=rgb(25,18,24), BorderSizePixel=0,
        ClearTextOnFocus=false, Text="", PlaceholderText="Bearer token Edward/Supabase (opcional; não salvo)",
        PlaceholderColor3=C.muted, TextColor3=C.text, TextSize=11, Font=normal,
    })
    bearerToken.TextEditable = true
    round(bearerToken,8)
    create("UIPadding",bearerToken,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})

    local promptRow = row(page, 48, true)
    local prompt = create("TextBox", promptRow, {
        Name = "TOBI_AI_Prompt", Size = UDim2.new(1,-18,1,-8), Position = px(9,4),
        BackgroundColor3 = rgb(25,18,24), BorderSizePixel = 0,
        ClearTextOnFocus = false, MultiLine = true, Text = "",
        PlaceholderText = "Pergunte algo ao TOBI...", PlaceholderColor3 = C.muted,
        TextColor3 = C.text, TextSize = 13, Font = normal,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    })
    round(prompt, 8)
    create("UIPadding", prompt, {PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8)})

    local sendButton
    sendButton = action(page, "Enviar mensagem", C.red, function()
        if busy or not aiAlive then return end
        local message = trim(prompt.Text)
        if message == "" then return end
        prompt.Text = ""
        if #message > 6000 then message = message:sub(1,6000) end
        local req = getRequest()
        if type(req) ~= "function" then
            addAIMessage("assistant", "Este executor não oferece request/http_request. Ative um executor com suporte HTTP para conectar ao backend Edward/TOBI.")
            state.tobiStatus = "Executor sem suporte HTTP"
            statusLabel.Text = state.tobiStatus
            return
        end
        busy = true
        requestSeq += 1
        local seq = requestSeq
        state.tobiStatus = "Enviando mensagem..."
        statusLabel.Text = state.tobiStatus
        table.insert(history, {role="user", content=message})
        while #history > 20 do table.remove(history,1) end
        saveHistory()
        addAIMessage("user", message)
        sendButton.Text = "Aguarde..."
        task.spawn(function()
            local ok, err = xpcall(function()
                local body = HttpService:JSONEncode({model=MODEL, messages=history})
                local headers = {["Content-Type"]="application/json", ["Accept"]="application/json"}
                local token = trim(bearerToken.Text)
                if token ~= "" then headers.Authorization = "Bearer " .. token end
                local requestOk, response = pcall(req, {
                    Url = API_BASE .. "/api/chat", Method = "POST",
                    Headers = headers,
                    Body = body, Timeout = 30,
                })
                if not requestOk then error("Falha HTTP: " .. tostring(response)) end
                if type(response) ~= "table" then error("Resposta inválida do servidor.") end
                local code = tonumber(response.StatusCode or response.Status or response.ResponseCode or response.status_code or response.response_code or 0) or 0
                local raw = response.Body or response.body or response.ResponseBody or response.responseBody or ""
                if type(raw) ~= "string" then error("O servidor retornou um corpo inválido.") end
                if #raw > 262144 then error("Resposta do servidor excedeu o limite de 256 KB.") end
                local decoded, payload = pcall(function() return HttpService:JSONDecode(raw) end)
                if code < 200 or code >= 300 then
                    local detail = decoded and type(payload)=="table" and (payload.detail or payload.error or payload.message) or ("HTTP "..tostring(code))
                    error(tostring(detail))
                end
                if not decoded then error("O servidor retornou JSON inválido.") end
                local reply = extractReply(payload)
                if type(reply) ~= "string" or reply == "" then error("A API não retornou uma mensagem.") end
                if #reply > 6000 then reply = reply:sub(1,6000) .. "\n[Resposta limitada a 6.000 caracteres]" end
                if not aiAlive or seq ~= requestSeq then return end
                table.insert(history, {role="assistant", content=reply})
                while #history > 20 do table.remove(history,1) end
                saveHistory()
                addAIMessage("assistant", reply)
                state.tobiStatus = "Conectado · histórico desta sessão"
            end, function(e) return tostring(e) end)
            if aiAlive and seq == requestSeq then
                if not ok then
                    addAIMessage("assistant", "Não consegui obter resposta: " .. tostring(err):sub(1,650))
                    state.tobiStatus = "Falha de conexão · confira o backend"
                end
                statusLabel.Text = state.tobiStatus
                sendButton.Text = "Enviar mensagem"
                busy = false
            end
        end)
    end)

    connect(prompt.FocusLost, function(enterPressed)
        if enterPressed and not busy then sendButton:Activate() end
    end)

    action(page, "Testar conexão com Edward", C.blue, function()
        local req = getRequest()
        if type(req) ~= "function" then
            state.tobiStatus = "Executor sem suporte HTTP"
            statusLabel.Text = state.tobiStatus
            return
        end
        state.tobiStatus = "Testando backend..."
        statusLabel.Text = state.tobiStatus
        task.spawn(function()
            local ok, response = pcall(req, {
                Url = API_BASE .. "/health", Method = "GET", Timeout = 15,
                Headers = {["Accept"]="application/json"},
            })
            local code = ok and type(response)=="table" and tonumber(response.StatusCode or response.Status or response.ResponseCode or response.status_code or response.response_code or 0) or 0
            if ok and code >= 200 and code < 300 then
                state.tobiStatus = "Backend respondeu · /health"
            else
                state.tobiStatus = "Backend indisponível ou bloqueado"
            end
            if aiAlive then statusLabel.Text = state.tobiStatus end
        end)
    end)

    local fileRow = row(page, 42, true)
    local filePath = create("TextBox", fileRow, {
        Size=UDim2.new(1,-18,1,-8), Position=px(9,4),
        BackgroundColor3=rgb(25,18,24), BorderSizePixel=0,
        ClearTextOnFocus=false, Text="", PlaceholderText="Caminho TXT / LUA / JSON / MD (opcional)",
        PlaceholderColor3=C.muted, TextColor3=C.text, TextSize=11, Font=normal,
    })
    round(filePath,8)
    create("UIPadding",filePath,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
    action(page, "Anexar arquivo de texto", C.gold, function()
        local path = trim(filePath.Text)
        if path == "" then addAIMessage("assistant","Informe o caminho local do arquivo primeiro."); return end
        local reader = executorFunction("readfile")
        if type(reader) ~= "function" then addAIMessage("assistant","Este Delta não disponibilizou readfile nesta sessão."); return end
        local ext = (path:match("%.([%w]+)$") or ""):lower()
        if ext~="txt" and ext~="lua" and ext~="json" and ext~="md" and ext~="csv" then
            addAIMessage("assistant","Formato não suportado. Use TXT, LUA, JSON, MD ou CSV."); return
        end
        local ok, data = pcall(reader,path)
        if not ok or type(data)~="string" then addAIMessage("assistant","Não consegui ler o arquivo. Confira o caminho e as permissões."); return end
        if #data>20000 then data=data:sub(1,20000).."\n[Arquivo truncado em 20.000 caracteres]" end
        prompt.Text = "Analise o arquivo anexado ("..ext.."):\n"..data
        sendButton:Activate()
    end)
    action(page, "Copiar última resposta", C.card, function()
        local last
        for i=#history,1,-1 do if history[i].role=="assistant" then last=history[i].content break end end
        local copier=executorFunction("setclipboard") or executorFunction("toclipboard")
        if last and type(copier)=="function" then
            local ok=pcall(copier,last)
            note(ok and "Resposta copiada" or "Clipboard indisponível")
        else
            note(last and "Clipboard indisponível neste executor" or "Ainda não há resposta")
        end
    end)
    action(page, "Copiar última resposta como loadstring", C.gold, function()
        local last
        for i=#history,1,-1 do if history[i].role=="assistant" then last=history[i].content break end end
        local copier=executorFunction("setclipboard") or executorFunction("toclipboard")
        if not last then note("Ainda não há código para converter"); return end
        if type(copier)~="function" then note("Clipboard indisponível neste executor"); return end
        local wrapper
        for level=0,8 do
            local eq=string.rep("=",level)
            local close="]"..eq.."]"
            if not last:find(close,1,true) then wrapper="loadstring(["..eq.."["..last..close..")()"; break end
        end
        if not wrapper then note("Não foi possível delimitar o código com segurança"); return end
        local ok=pcall(copier,wrapper)
        note(ok and "Loadstring copiado — revise antes de executar" or "Clipboard indisponível")
    end)
    action(page, "Apagar memória local do TOBI", C.card, function()
        table.clear(history)
        for _,child in ipairs(chatLog:GetChildren()) do if child.Name=="UserMessage" or child.Name=="AssistantMessage" then child:Destroy() end end
        if memoryAvailable then
            local ok=writeExecutorFile(HISTORY_FILE,HttpService:JSONEncode({version=1,messages={}}))
            note(ok and "Memória local apagada" or "Não consegui limpar o arquivo")
        else note("Histórico limpo nesta sessão; executor sem persistência de arquivos") end
        state.tobiStatus="Histórico local limpo"; statusLabel.Text=state.tobiStatus
    end)

    hint(page, "Edward AI no APK usa o backend /api/chat. O TOBI mantém até 20 mensagens localmente quando readfile/writefile existem. Anexos de texto aceitos: TXT, LUA, JSON, MD e CSV. Imagem/OCR dependem de endpoint multimodal ainda não identificado; o círculo analisa objetos 3D, não pixels.", 76)

    local circleRow = row(page, 44, true)
    local circleButton
    circleButton = button(circleRow, "Círculo inteligente · DESLIGADO", scale(1,1), px(0,0), C.card, C.text, function()
        circleArmed = not circleArmed
        circleButton.Text = circleArmed and "Desenhe um círculo na tela..." or "Círculo inteligente · DESLIGADO"
        circleButton.BackgroundColor3 = circleArmed and C.red or C.card
        note(circleArmed and "Toque e arraste para selecionar uma região" or "Seleção circular cancelada")
    end)
    circleButton.TextSize = 12

    circleVisual = frame(safe, px(0,0), px(0,0), nil, nil)
    circleVisual.Name = "TOBI_AI_CircleSelection"
    circleVisual.Visible = false
    circleVisual.BackgroundTransparency = 1
    circleVisual.ZIndex = 200
    local circleStroke = create("UIStroke",circleVisual,{Color=C.red,Thickness=2,Transparency=0.05})
    create("UICorner",circleVisual,{CornerRadius=UDim.new(1,0)})

    local function projectPoint(camera, position)
        local point, visible = camera:WorldToScreenPoint(position)
        return Vector2.new(point.X,point.Y), visible and point.Z>0
    end

    local function analyzeCircle(center, radius)
        local camera = World.CurrentCamera
        if not camera then return "Câmera indisponível." end
        local output, seen = {}, {}
        local visited = 0
        for _, obj in ipairs(World:GetDescendants()) do
            visited += 1
            if visited > 2500 or #output >= 24 then break end
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(obj) then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChild("Head")
                if hum and hum.Health>0 and root and root:IsA("BasePart") and not seen[obj] then
                    local p, visible = projectPoint(camera,root.Position)
                    if visible and (p-center).Magnitude<=radius then
                        seen[obj]=true
                        table.insert(output,"NPC: "..obj.Name.." · vida "..math.floor(hum.Health))
                    end
                end
            elseif obj:IsA("BasePart") and not obj:IsDescendantOf(me.Character) then
                local model = obj:FindFirstAncestorOfClass("Model")
                local hasHumanoid = model and model:FindFirstChildOfClass("Humanoid")
                if not hasHumanoid and not seen[obj] and obj.Transparency<0.98 then
                    local p, visible = projectPoint(camera,obj.Position)
                    if visible and (p-center).Magnitude<=radius then
                        seen[obj]=true
                        table.insert(output,"Objeto: "..obj.Name.." · "..obj.ClassName)
                    end
                end
            end
        end
        if #output==0 then return "Nenhum NPC ou objeto elegível foi encontrado dentro da região selecionada." end
        return "Analise os elementos visíveis selecionados no mundo 3D do Roblox. Não é uma captura de pixels nem OCR.\n"..table.concat(output,"\n")
    end

    connect(Input.InputBegan,function(io,processed)
        if not circleArmed or circleDrawing or processed or not pointDown(io) then return end
        if tracker then return end
        circleArmed=false
        circleButton.Text="Círculo inteligente · DESLIGADO"
        circleButton.BackgroundColor3=C.card
        local start=Vector2.new(io.Position.X,io.Position.Y)
        circleDrawing={start=start,current=start,input=io}
        circleVisual.Position=px(start.X-safe.AbsolutePosition.X,start.Y-safe.AbsolutePosition.Y)
        circleVisual.Size=px(1,1)
        circleVisual.AnchorPoint=Vector2.new(0,0)
        circleVisual.Visible=true
    end)
    connect(Input.InputChanged,function(io)
        local d=circleDrawing
        if not d then return end
        if io==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and io.UserInputType==Enum.UserInputType.MouseMovement) then
            d.current=Vector2.new(io.Position.X,io.Position.Y)
            local delta=d.current-d.start
            local diameter=math.max(1,delta.Magnitude)
            local center=(d.start+d.current)*0.5
            circleVisual.AnchorPoint=Vector2.new(0.5,0.5)
            circleVisual.Position=px(center.X-safe.AbsolutePosition.X,center.Y-safe.AbsolutePosition.Y)
            circleVisual.Size=px(diameter,diameter)
        end
    end)
    connect(Input.InputEnded,function(io)
        local d=circleDrawing
        if not d or not released(d.input,io) then return end
        circleDrawing=nil
        circleVisual.Visible=false
        local center=(d.start+d.current)*0.5
        local radius=(d.current-d.start).Magnitude*0.5
        if radius<18 then note("Desenho muito pequeno. Tente novamente."); return end
        local report=analyzeCircle(center,radius)
        addAIMessage("assistant",report)
        prompt.Text="Explique estes elementos identificados no círculo:\n"..report
        sendButton:Activate()
    end)

    if not memoryLoaded then addAIMessage("assistant","Olá! Sou o TOBI AI. A integração usa o backend do projeto Edward/TOBI. Faça uma pergunta para começar.") end
    state.tobiStatus = memoryAvailable and (memoryLoaded and "Memória local restaurada" or "Memória local pronta") or "Histórico só nesta sessão"
    statusLabel.Text = state.tobiStatus
    state.closeTobiAI = function()
        aiAlive=false
        requestSeq += 1
        circleArmed=false
        circleDrawing=nil
        if circleVisual then circleVisual:Destroy() end
    end
end


local function updateCoinPanel()
    if state.minimized then return end
    local description = coins.learned and coins.learned.text
        or (opt.coinName ~= "" and "Nome exato · " .. opt.coinName)
        or (opt.goldDiscs and "Moeda, tags e discos dourados" or "Moeda, nomes alternativos e tags")
    local scan = coins.active and #coins.queue > 0
    local detail = coins.count .. (coins.count == 1 and " encontrada" or " encontradas")
        .. "  ·  " .. coins.shown .. (coins.shown == 1 and " marcada" or " marcadas")
    if not coins.active then
        detail = "ESP de moedas desligado"
    elseif scan and coins.count == 0 then
        detail = "Buscando moedas…"
    end
    local near = coins.distance and ("Mais próxima · " .. distanceText(coins.distance))
        or (scan and "Analisando o mapa" or "Nenhuma moeda no alcance")
    if os.clock() < state.expires then
        primary.Text, secondary.Text = state.feedback, detail
    else
        primary.Text = detail
        secondary.Text = coins.active and near or "Ative o ESP ou aprenda uma moeda"
    end
    filterText.Text = "Filtro em uso\n" .. description
    if state.learning then
        local example, reason = sampleCoin()
        state.sample = example
        preview.Text = example and example.text or reason
        useSample.BackgroundColor3 = example and C.gold or C.off
        useSample.Active = example ~= nil
    end
end


local function updateAbilityPanel()
    local char=me.Character
    local roleText=roleTitles[radar.mine]
    local actor=actorName(me,char)
    local h=char and char:FindFirstChildOfClass("Humanoid")
    local hp=h and (" · "..hpPercent(h).."% HP") or ""
    local title=(actor and (actor.." · ") or "")..roleText..hp
    local detail=skills.count==1 and "1 controle detectado" or (skills.count.." controles detectados")
    if skills.count==0 then detail="Use Aprender botão se faltar uma ação" end
    if opt.pause then detail="Automações e mira em pausa" end
    if selected==6 then return end
    if selected==5 then
        title,detail="Plus · Naiko Scripts","Recursos locais • V3.9"
    elseif selected==2 then
        title,detail=aim.message,title
    elseif selected==7 then
        title,detail="TOBI AI",state.tobiStatus or "Assistente aguardando mensagem"
    elseif selected==3 then
        title=radar.shown.." em destaque · "..#radar.users.." na área"
        detail=radar.info~="" and radar.info or ("Você · "..roleText)
        showRoster()
    end
    if os.clock()<state.expires then title=state.feedback end
    primary.Text,secondary.Text=title,detail
end
local function updateHud()
    local minimized=state.minimized and not state.learning and not state.picking
    aimButton.Position=UDim2.new(opt.left and 0.23 or 0.77,-48,0.47,-24)
    state.paintAim()
    aim.icon.Visible=opt.dot and not state.picking and not state.learning and opt.reticle~="" and aim.icon.IsLoaded
    cross.Visible=state.learning or (opt.dot and not state.picking and not aim.icon.Visible)
    cross.BackgroundColor3=state.learning and C.gold or (aim.target and C.mint or C.text)
    local text,ink="",C.text
    if radar.info~="" then text,ink=radar.info,C.red
    elseif state.tipTime>0 then text,ink=state.tip,C.gold
    elseif minimized and os.clock()<state.expires then text=state.feedback
    elseif minimized and opt.timers and skills.lastBar~="" then text=skills.lastBar
    elseif minimized and power.beacon and liveRoot(me.Character) then
        local diff=power.beacon.WorldPosition-liveRoot(me.Character).Position
        text,ink="Marca · "..distanceText(math.round(diff.Magnitude)).." · "..direction(diff),C.blue
    end
    alertText.Text,alertText.TextColor3=text,ink
    strip.Visible=minimized and text~=""
end
local renderName = "CodenameReduxV3_LocalCamera"
local bound = false
local function resetRound()
    stopAim()
    -- Preserva a configuração de mira ao renascer.
    refresh()
    removeLabels()
    clearPowers()
    clearRadar()
    resetSkills()
    table.clear(rules.custom)
    table.clear(radar.overrides)
    for _,cfg in pairs(rules.profiles) do cfg.delay,cfg.latched,cfg.enabled,cfg.aim=0,false,false,0 end
    if state.picking then picking(false) end
    if state.learning then setLearning(false) end
    state.expires,state.tipTime=0,0
end
local function destroy(fromGui)
    if not app.alive then return end
    app.alive=false
    if type(state.closeTobiAI)=="function" then local ok,err=pcall(state.closeTobiAI); if not ok then warn("[Redux] Falha ao fechar TOBI AI: "..tostring(err)) end end
    if type(state.closeMusic)=="function" then local ok,err=pcall(state.closeMusic); if not ok then warn("[Redux] Falha ao fechar música: "..tostring(err)) end end
    if type(state.plusReset)=="function" then pcall(state.plusReset) end
    if type(state.smooth)=="function" then pcall(state.smooth,false) end
    if bound then Run:UnbindFromRenderStep(renderName) bound=false end
    disconnect(app.connections)
    stopDrag(true)
    resetSkills()
    stopAim()
    clearRadar()
    clearPowers()
    setupCoins()
    centerGui:Destroy()
    if not fromGui then gui:Destroy() end
    if _G.CODENAME_REDUX_V3 == app then _G.CODENAME_REDUX_V3=nil end
end
app.destroy=function() destroy(false) end
_G.CODENAME_REDUX_V3=app
connect(gui.Destroying,function() destroy(true) end)
connect(me.CharacterRemoving,resetRound)
connect(me.CharacterAdded,function()
    resetRound()
    coins.elapsed=1
end)
local function startUpdates()
local uiTime,playerTime=0,1
local priorCharacter, priorActor=me.Character,actorName(me,me.Character)
local priorRole=role(me,me.Character)
connect(Run.Heartbeat,function(dt)
    if not app.alive then return end
    if type(state.musicTick)=="function" then local ok,err=pcall(state.musicTick,dt); if not ok then warn("[Redux] Atualização musical pausada: "..tostring(err)) end end
    if type(state.plusTick)=="function" then
        local ok,err=pcall(state.plusTick,dt)
        if not ok then warn("[Redux] Plus pausado após erro: "..tostring(err)) end
    end
    uiTime+=dt
    playerTime+=dt
    skills.since+=dt
    state.tipTime=math.max(0,state.tipTime-dt)
    local pulseWasActive=power.pulse>0
    power.pulse=math.max(0,power.pulse-dt)
    if power.focus then
        power.focusTime-=dt
        if power.focusTime<=0 or not power.focus.Parent then clearFocus() end
    end
    if coins.active then
        processQueue()
        coins.elapsed+=dt
        if not state.learning and coins.elapsed >= ((opt.light or opt.smooth) and 0.48 or 0.20) then
            coins.elapsed=0
            updateLabels()
        end
    end
    local slow=opt.light or opt.smooth
    local scanInterval=aim.manual() and (slow and 0.18 or 0.10) or (slow and 0.38 or 0.13)
    if playerTime>=scanInterval or (pulseWasActive and power.pulse<=0) then
        local actor=actorName(me,me.Character)
        local nowRole=role(me,me.Character)
        local changed=nowRole~=priorRole and (nowRole=="X" or (priorRole=="K" and nowRole=="S") or (priorRole=="S" and nowRole=="K"))
        if priorCharacter~=me.Character or priorActor~=actor or changed then resetRound() end
        priorCharacter,priorActor,priorRole=me.Character,actor,nowRole
        if state.learning then clearRadar() else scanPlayers() end
        playerTime=0
    end
    if uiTime>=(state.learning and 0.08 or ((opt.light or opt.smooth) and 0.25 or 0.12)) then
        if not state.learning and not state.picking then
            local interval=(opt.light or opt.smooth) and 3 or 1.6
            if state.minimized and not opt.timers then interval=math.max(4,interval) end
            if (skills.dirty and skills.since>=0.20) or skills.since>=interval then collectSkills() end
            renderSkills()
            evaluateRules(uiTime)
        end
        updatePowers()
        updateHud()
        if not state.minimized and not state.picking then
            if selected==4 or state.learning then updateCoinPanel() else updateAbilityPanel() end
        end
        uiTime=0
    end
end)
end
startUpdates()
Run:BindToRenderStep(renderName,Enum.RenderPriority.Last.Value-1,function(dt)
    local ok, err = pcall(aimTick, dt)
    if not ok then
        stopAim()
        warn("[Redux] Mira pausada após erro: "..tostring(err))
    end
end)
bound=true
scanPlayers()
collectSkills()
renderSkills()
updatePowers()
updateHud()
updateAbilityPanel()

if type(state.loadTheme)=="function" then
    local ok,err=pcall(state.loadTheme)
    if not ok then warn("[Redux] Tema visual não carregado: "..tostring(err)) end
else
    warn("[Redux] Carregador de tema indisponível; interface seguirá sem imagens.")
end


end

-- Captura a falha de inicialização com a linha real do arquivo.
local __tobi_ok, __tobi_error = xpcall(__TOBI_MAIN__, function(message)
    local trace = debug and debug.traceback
    if type(trace) == "function" then
        return trace(tostring(message), 2)
    end
    return tostring(message)
end)
if not __tobi_ok then
    warn("[TOBI HUB STARTUP ERROR]\n" .. tostring(__tobi_error))
end

-- TOBI HUB V3.9.5 | PART 1/4
-- Executado pelo loader principal em ambiente compartilhado.
--[[
    CODENAME REDUX  •  V3.9.4 MOBILE — TOBI HUB
    BUILD: 2026-12-28-remove-register-overflow-wrapper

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
Players = game:GetService("Players")
Run = game:GetService("RunService")
Input = game:GetService("UserInputService")
Tags = game:GetService("CollectionService")
World = game:GetService("Workspace")
me = Players.LocalPlayer
if not me then
    warn("[Redux] Execute no cliente.")
    return
end
playerGui = me:WaitForChild("PlayerGui")
do
previousCoins = _G.CODENAME_REDUX_COINS
if type(previousCoins)=="table" and type(previousCoins.destroy)=="function" and playerGui:FindFirstChild("CodenameReduxCoinsUI") then
    pcall(previousCoins.destroy)
end
old = _G.CODENAME_REDUX_V3
if type(old) == "table" and type(old.destroy) == "function" then
    pcall(old.destroy)
end
for _,child in ipairs(playerGui:GetChildren()) do
    if child:IsA("ScreenGui") and (child.Name=="ReduxV3Center" or child.Name=="CodenameReduxV3UI") then
        child:Destroy()
    end
end
end
app = {alive = true, connections = {}}
defaults = {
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
opt = table.clone(defaults)
state = {
    tipTime=0, tip="", picking=false,
    learning = false, minimized = false,
    feedback = "", expires = 0,
}
paint = {}
function connect(signal, callback, bag)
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
function disconnect(bag)
    for _, c in ipairs(bag) do c:Disconnect() end
    table.clear(bag)
end
function create(kind, parent, props)
    local obj = Instance.new(kind)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Compatibilidade centralizada com executores mobile (incluindo Delta).
-- A presença de uma função é verificada antes de qualquer chamada; nenhum
-- recurso de executor é presumido como disponível.
function executorEnv()
    local env = _G
    local getter
    pcall(function() getter = getgenv end)
    if type(getter) == "function" then
        local ok, value = pcall(getter)
        if ok and type(value) == "table" then env = value end
    end
    return env
end
function executorFunction(name)
    local env = executorEnv()
    local fn = env[name]
    if type(fn) == "function" then return fn end
    local fnOk, globalFn = pcall(function() return _G[name] end)
    if fnOk and type(globalFn) == "function" then return globalFn end
    return nil
end
function readExecutorFile(path)
    local fn = executorFunction("readfile")
    if not fn then return false, "readfile indisponível" end
    return pcall(fn, path)
end
function writeExecutorFile(path, data)
    local fn = executorFunction("writefile")
    if not fn then return false, "writefile indisponível" end
    return pcall(fn, path, data)
end
function getExecutorRequest()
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
function norm(s)
    if type(s) ~= "string" then return "" end
    s = s:lower()
    if s:find("[\128-\255]") then
        s = s:gsub("í","i"):gsub("Í","i"):gsub("á", "a"):gsub("ã", "a"):gsub("â", "a"):gsub("é", "e"):gsub("ó", "o"):gsub("ç", "c")
    end
    return (s:gsub("[^%w]", ""))
end
function note(text)
    state.feedback, state.expires = text, os.clock() + 3
end
function refresh()
    for _, update in ipairs(paint) do update() end
end

roles = {
    hunter = "K", hunters = "K", murderer = "K", slasher = "K",
    killer = "K", killers = "K", assassino = "K", assassinos = "K",
    runner = "S", runners = "S", survivorside = "S",
    survivor = "S", survivors = "S", sobrevivente = "S", sobreviventes = "S",
    lobby = "X", spectating = "X", spectators = "X", spectator = "X", espectador = "X",
    dead = "X", eliminated = "X", morto = "X", waiting = "X",
}
roleKeys = {"Role", "Team", "Status", "PlayerRole", "CharacterType"}
function field(obj, name)
    local v = obj:GetAttribute(name)
    if v ~= nil then return v end
    local child = obj:FindFirstChild(name)
    if child and (child:IsA("StringValue") or child:IsA("BoolValue")) then
        return child.Value
    end
    return nil
end
function role(p, character)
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

function liveRoot(character)
    if not character or not character:IsDescendantOf(World) then return nil end
    local h = character:FindFirstChildOfClass("Humanoid")
    local r = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
        or character:FindFirstChild("UpperTorso")
    r=r or character.PrimaryPart or character:FindFirstChild("Head")
    if h and h.Health > 0 and r and r:IsA("BasePart") then return r end
    return nil
end

rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
excluded = nil
function filterCharacter()
    if excluded ~= me.Character then
        excluded = me.Character
        rayParams.FilterDescendantsInstances = excluded and {excluded} or {}
    end
end

-- Moedas de habilidade. Os nomes automáticos são hipóteses configuráveis.
-- Um exemplo aprendido substitui as regras gerais e não sai desta sessão.
coinNames = {
    abilitycoin = true, skillcoin = true, abilitytoken = true, skilltoken = true,
    coinpickup = true, pickupcoin = true, abilitycoinpickup = true,
    moedadehabilidade = true, moedahabilidade = true, fichadehabilidade = true,
    moeda = true, coin = true,
}
coinFolders = {
    abilitycoins = true, skillcoins = true, abilitytokens = true, skilltokens = true,
    moedasdehabilidade = true, moedas = true, coins = true,
}
coinTags = {"AbilityCoin", "SkillCoin", "AbilityToken", "SkillToken", "CoinPickup", "Coin", "Moeda"}
generic = {
    part = true, meshpart = true, union = true, unionoperation = true, sphere = true,
    model = true, mesh = true, handle = true, root = true, hitbox = true, cylinder = true,
    item = true, base = true, pickup = true, object = true, main = true, block = true, ball = true,
    wedge = true, terrain = true, map = true, spawn = true, group = true, folder = true,
}
coins = {
    queue = {}, cursor = 1, pending = {}, candidates = {}, labels = {}, connections = {},
    learned = nil, visual = {}, active = false, count = 0, shown = 0, distance = nil, elapsed = 0,
}
function itemName(s)
    return (norm(s):gsub("%d+$", ""))
end
function meshId(part)
    local mesh = part:IsA("MeshPart") and part or part:FindFirstChildOfClass("SpecialMesh")
    if not mesh then return nil end
    local id = mesh.MeshId
    if type(id) == "string" and id ~= "" then return id end
    return nil
end
function inScene(obj)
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
function looksGold(color)
    return color.R >= 0.50 and color.G >= color.R * 0.49 and color.G <= color.R * 1.02
        and color.B < color.G * 0.68
end
function goldenDisc(part)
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
function sampleCoin()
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
function matchesSample(o, rule)
    if rule.kind == "name" then return itemName(o.Name) == rule.key end
    if not o:IsA("BasePart") then return false end
    if rule.kind == "mesh" then return meshId(o) == rule.id end
    return o.ClassName == rule.class and (o.Size - rule.size).Magnitude < 0.08
        and o.Material == rule.material and o.Color == rule.color
        and (not rule.shape or o.Shape == rule.shape) and itemName(o.Parent.Name) == rule.parent
end
function isCoin(o)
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
function collected(o)
    return o:GetAttribute("Collected") == true or o:GetAttribute("PickedUp") == true
        or o:GetAttribute("IsCollected") == true or o:GetAttribute("Active") == false
        or o:GetAttribute("Available") == false
end
function usable(o)
    return o and o:IsA("BasePart") and o.Transparency < 0.99 and o.LocalTransparencyModifier < 0.99
        and not collected(o)
end
function anchor(o, previous)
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
function enqueue(o, expand)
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
function indexOne(o)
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
function processQueue()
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
function removeLabels()
    for _, tag in pairs(coins.labels) do tag.gui:Destroy() end
    table.clear(coins.labels)
    coins.count, coins.shown, coins.distance = 0, 0, nil
end
function setupCoins()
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

rgb = Color3.fromRGB
C = {
    bg = rgb(18, 12, 32), header = rgb(39, 24, 65), card = rgb(40, 28, 65),
    stroke = rgb(131, 94, 189), muted = rgb(217, 205, 242), text = rgb(239, 248, 249),
    mint = rgb(198, 162, 255), gold = rgb(255, 208, 97), ink = rgb(24, 12, 42),
    blue = rgb(120, 201, 255), red = rgb(255, 124, 128), off = rgb(86, 71, 115),
}
px, scale = UDim2.fromOffset, UDim2.fromScale
bold, normal = Enum.Font.GothamBold, Enum.Font.Gotham
function round(obj, n)
    create("UICorner", obj, {CornerRadius = UDim.new(0, n)})
    return obj
end
function frame(parent, size, pos, color, radius)
    local f = create("Frame", parent, {
        Size = size, Position = pos, BackgroundColor3 = color or C.bg,
        BackgroundTransparency = color and 0 or 1, BorderSizePixel = 0,
    })
    if radius then round(f, radius) end
    return f
end
function label(parent, str, size, pos, fontSize, color, font)
    return create("TextLabel", parent, {
        Size = size, Position = pos, BackgroundTransparency = 1, Font = font or normal,
        Text = str, TextSize = fontSize, TextColor3 = color or C.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
end
function wrap(t)
    t.TextTruncate = Enum.TextTruncate.None
    t.TextWrapped = true
    return t
end
function button(parent, str, size, pos, bg, textColor, callback)
    local b = round(create("TextButton", parent, {
        Name = str, Text = str, TextSize = 14, Font = bold, Size = size, Position = pos,
        BorderSizePixel = 0, BackgroundColor3 = bg, TextColor3 = textColor or C.text,
        AutoButtonColor = true,
    }), 10)
    if callback then connect(b.Activated, callback) end
    return b
end
function marker(part)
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
function nested(o)
    local p = o.Parent
    while p and p ~= World do
        if coins.candidates[p] or collected(p) then return true end
        p = p.Parent
    end
    return false
end
function distanceText(n)
    return tostring(n) .. (n == 1 and " stud" or " studs")
end
function updateLabels()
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
gui = create("ScreenGui", playerGui, {
    Name = "CodenameReduxV3UI", DisplayOrder = 100, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
safe = frame(gui, scale(1, 1), px(0, 0))
window = frame(safe, px(342, 440), px(12, 12), C.bg, 17)
window.Name, window.Active, window.ClipsDescendants = "Painel", true, true
create("UIStroke", window, {Color = C.stroke, Thickness = 1.5})
state.wallpaper=round(create("ImageLabel",window,{
    Name="Obito",Size=scale(1,1),Position=px(0,0),BackgroundTransparency=1,
    ScaleType=Enum.ScaleType.Crop,ImageTransparency=0.33,Active=false,
}),17)
head = frame(window, UDim2.new(1, 0, 0, 50), px(0, 0), C.header, 17)
frame(head, UDim2.new(1, 0, 0, 16), px(0, 34), C.header)
handle = frame(head, UDim2.new(1, -98, 1, 0), px(0, 0))
handle.Active = true
badge = frame(handle, px(33, 33), px(10, 8), C.mint, 10)
label(badge, "CR", scale(1, 1), px(0, 0), 14, C.ink, bold).TextXAlignment = Enum.TextXAlignment.Center
label(handle, "Codename Redux", UDim2.new(1, -53, 0, 21), px(52, 6), 15, C.text, bold)
mini = button(safe, "TOBI", px(48, 48), px(12, 78), C.header, C.mint)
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
centerGui = create("ScreenGui", playerGui, {
    Name = "ReduxV3Center", DisplayOrder = 99, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false,
})
cross = frame(centerGui, px(10, 10), UDim2.new(0.5, -5, 0.5, -5), C.gold, 5)
create("UIStroke", cross, {Thickness = 2, Color = C.bg})
cross.Visible = false

pages, tabs = {}, {}
selected = 1
colors = {C.mint, C.mint, C.blue, C.gold, C.mint, rgb(118,242,192), C.red}
nav = create("ScrollingFrame", window, {
    Size = UDim2.new(1, -16, 0, 40), Position = px(8, 55),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
    ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
    CanvasSize = px(0,0), Active = true,
})
create("UIListLayout", nav, {
    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,4),
    SortOrder = Enum.SortOrder.LayoutOrder,
})
statusBox = frame(window, UDim2.new(1, -20, 0, 46), px(10, 101), C.header, 10)
primary = label(statusBox, "", UDim2.new(1, -18, 0, 21), px(9, 3), 14, C.mint, bold)
secondary = label(statusBox, "", UDim2.new(1, -18, 0, 18), px(9, 24), 12, C.muted)
function selectTab(index)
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
skillPage, aimPage, espPage, coinPage = pages[1], pages[2], pages[3], pages[4]
function pageColor(page)
    return page == pages[7] and C.red or ((page == skillPage or page == aimPage) and C.mint or (page == espPage and C.blue or C.gold))
end
selectTab(1)
dock = frame(safe, px(246, 52), px(75, 60), C.bg, 13)
dock.Name, dock.Visible = "Atalhos", false
create("UIStroke", dock, {Color = C.stroke, Thickness = 1})
grip = frame(dock, px(38, 52), px(0, 0))
grip.Active = true
for i = 0, 2 do frame(grip, px(15, 2), px(11, 19 + 6*i), C.muted, 1) end
strip = frame(safe, UDim2.new(1, -16, 0, 34), UDim2.new(0.5, 0, 0, 4), C.bg, 12)
strip.Name, strip.Visible, strip.AnchorPoint = "Avisos", false, Vector2.new(0.5,0)
create("UISizeConstraint", strip, {MaxSize = Vector2.new(330,34)})
alertText = label(strip, "", UDim2.new(1,-14,1,0), px(7,0), 14, C.text, bold)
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
function pointDown(io)
    return io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1
end
function released(start, io)
    return io == start or (start.UserInputType == Enum.UserInputType.MouseButton1
        and io.UserInputType == Enum.UserInputType.MouseButton1)
end
function stopDrag(cancel)
    local prior = tracker
    tracker = nil
    if prior and prior.finish then prior.finish(cancel, prior.moved) end
end
function drag(io, update, finish)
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
function setPosition(obj, x, y)
    local s = safe.AbsoluteSize
    x = math.clamp(x, 4, math.max(4, s.X - obj.Size.X.Offset - 4))
    y = math.clamp(y, 4, math.max(4, s.Y - obj.Size.Y.Offset - 4))
    obj.Position = px(math.floor(x), math.floor(y))
end
function draggable(bar, obj, tap)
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
function layout(center)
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
function minimize(value)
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
order = 0
function row(page, height, plain)
    order += 1
    local f = frame(page, UDim2.new(1, -6, 0, height), px(0, 0), C.card, 11)
    f.BackgroundTransparency=plain and 0.44 or 0.19
    f.LayoutOrder = order
    return f
end
function hint(page, text, height)
    local f = row(page, height or 44, true)
    f.BackgroundTransparency=0.28
    return wrap(label(f, text, UDim2.new(1, -12, 1, 0), px(6, 0), 13, C.muted))
end
function action(page, text, color, cb)
    return button(row(page, 45, true), text, scale(1, 1), px(0, 0), color, C.ink, cb)
end
function toggle(page, text, key, after)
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
function slider(page, text, key, low, high, step, unit)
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
function fieldRow(page, text, key, placeholder, apply)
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

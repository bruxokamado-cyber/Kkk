--[[
    CODENAME REDUX  •  V2 Mobile
    Original de Pedro Bernardo, com ajuda do Claude (Anthropic).
    Versão independente, revisada com ChatGPT. LocalScript do cliente.
    Interface própria em PlayerGui. Sem bibliotecas externas e sem chamadas ao servidor.
    A mira e o ESP começam desligados. Ajustes e exemplo de moeda valem por sessão.
    A mira orienta a câmera e pode girar o personagem. Não dispara nem coleta itens.
    O filtro Moeda também reconhece nomes alternativos e discos dourados.
    Se a moeda for texturizada ou tiver outro formato, use Moedas > Aprender moeda.
]]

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
local old = _G.CODENAMEREDUX
if type(old) == "table" and type(old.destroy) == "function" then
    pcall(old.destroy)
end
local oldGui = playerGui:FindFirstChild("CodenameReduxUI")
if oldGui and oldGui:IsA("ScreenGui") then oldGui:Destroy() end

local app = {alive = true, connections = {}}
local defaults = {
    aim = false, turn = false, hold = false, key = "Q", gunName = "",
    range = 150, angle = 45, lead = 100, strength = 50, ping = true,
    walls = true, training = true, dot = false,
    coins = false, nearest = false, through = true, coinRange = 400,
    limit = 16, light = false, coinName = "", goldDiscs = true, leftHand = true,
}
local opt = table.clone(defaults)
local state = {
    held = false, pressed = nil, focus = true, learning = false, minimized = false,
    message = "Mira desligada", target = nil, latency = 0, nextSearch = 0,
    feedback = "", expires = 0,
}
local paint = {}
local function connect(signal, callback, bag)
    local c = signal:Connect(callback)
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
local function norm(s)
    if type(s) ~= "string" then return "" end
    s = s:lower()
    if s:find("[\128-\255]") then
        s = s:gsub("á", "a"):gsub("ã", "a"):gsub("â", "a"):gsub("é", "e"):gsub("ó", "o"):gsub("ç", "c")
    end
    return (s:gsub("[^%w]", ""))
end
local function note(text)
    state.feedback, state.expires = text, os.clock() + 3
end
local function refresh()
    for _, update in ipairs(paint) do update() end
end
local function clearHold()
    state.held, state.pressed = false, nil
end
local function unlock(reason)
    state.target, state.message = nil, reason
end

-- Um papel desconhecido ou contraditório não libera a mira.
-- A exclusão do jogador local só ocorre na seleção de alvos.
local roles = {
    killer = "K", killers = "K", assassino = "K", assassinos = "K",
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
        if found and found ~= r then found = "X" else found = r end
    end
    local function read(obj)
        if not obj then return end
        for _, key in ipairs(roleKeys) do add(roles[norm(field(obj, key))]) end
        if field(obj, "IsKiller") == true then add("K") end
        if field(obj, "IsSurvivor") == true then add("S") end
        if obj:GetAttribute("Spectating") == true or obj:GetAttribute("Eliminated") == true then add("X") end
    end
    read(p)
    read(character)
    if p and p.Team and not p.Neutral then add(roles[norm(p.Team.Name)]) end
    local parent = character and character.Parent
    for _ = 1, 4 do
        if not parent or parent == World then break end
        if parent:IsA("Folder") or parent:IsA("Model") then add(roles[norm(parent.Name)]) end
        parent = parent.Parent
    end
    return found or "?"
end
local function liveRoot(character)
    if not character or not character:IsDescendantOf(World) then return nil end
    local h = character:FindFirstChildOfClass("Humanoid")
    local r = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
        or character:FindFirstChild("UpperTorso")
    if h and h.Health > 0 and r and r:IsA("BasePart") then return r end
    return nil
end
local gunTypes = {
    gun = true, handgun = true, pistol = true, pistola = true, revolver = true,
    firearm = true, rifle = true, shotgun = true, arma = true, armadefogo = true,
    stungun = true, flintlock = true, musket = true,
}
local function firearm(item, exact)
    if exact ~= "" then return item.Name:lower() == exact end
    return gunTypes[norm(item.Name)] or gunTypes[norm(item:GetAttribute("WeaponType"))]
        or gunTypes[norm(item:GetAttribute("ToolType"))] or item:GetAttribute("IsGun") == true
end
local function visibleWeapon(item)
    local part = item:IsA("BasePart") and item or item:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Transparency < 0.99 and part.LocalTransparencyModifier < 0.99
end
local function equipped(character)
    if not character then return nil, nil end
    local firstTool
    local exact = opt.gunName:lower()
    for _, item in ipairs(character:GetChildren()) do
        if item:IsA("Tool") then
            firstTool = firstTool or item
            if firearm(item, exact) then return item, item end
        end
    end
    -- Uma habilidade pode representar a arma com um modelo visível na mão.
    -- A existência dos botões Load ou Fire, por si só, não confirma a arma equipada.
    for _, limb in ipairs({"RightHand", "Right Arm", "LeftHand", "Left Arm"}) do
        local hand = character:FindFirstChild(limb)
        if hand then
            for _, item in ipairs(hand:GetChildren()) do
                if (item:IsA("Model") or item:IsA("BasePart")) and visibleWeapon(item) then
                    firstTool = firstTool or item
                    if firearm(item, exact) then return item, item end
                end
            end
        end
    end
    return nil, firstTool
end

-- Mira. As buscas são espaçadas, mas as condições de uso são revalidadas em cada quadro.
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
local function evaluate(model, camera, mine)
    if not model or model == me.Character then return nil end
    local targetRoot = liveRoot(model)
    if not targetRoot then return nil end
    local p = Players:GetPlayerFromCharacter(model)
    if p == me or (p and p.Character ~= model) then return nil end
    if not p then
        local folder = World:FindFirstChild("Players")
        local killers = folder and folder:FindFirstChild("Killers")
        if not opt.training or not killers or model.Parent ~= killers then return nil end
    end
    if role(p, model) ~= "K" then return nil end
    local distance = (targetRoot.Position - mine.Position).Magnitude
    if distance > opt.range then return nil end
    local cf = camera.CFrame
    local delta = targetRoot.Position - cf.Position
    if delta.Magnitude < 0.1 then return nil end
    local alignment = cf.LookVector:Dot(delta.Unit)
    if alignment < math.cos(math.rad(opt.angle)) then return nil end
    if opt.walls then
        local hit = World:Raycast(cf.Position, delta, rayParams)
        if hit and not hit.Instance:IsDescendantOf(model) then return nil end
    end
    return targetRoot, distance, alignment
end
local function findTarget(camera, mine)
    local best, point, dist, score = nil, nil, nil, -2
    local function check(model)
        local root, d, a = evaluate(model, camera, mine)
        if root and (a > score or (a == score and d < dist)) then
            best, point, dist, score = model, root, d, a
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then check(p.Character) end
    end
    if not best and opt.training then
        local folder = World:FindFirstChild("Players")
        local killers = folder and folder:FindFirstChild("Killers")
        if killers then
            for _, model in ipairs(killers:GetChildren()) do
                if model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then check(model) end
            end
        end
    end
    return best, point, dist
end
local function aimFrame(dt)
    if not opt.aim then return end
    if not app.alive or state.learning or not state.focus or Input:GetFocusedTextBox() then
        return unlock("Mira em pausa")
    end
    local character = me.Character
    local mine = liveRoot(character)
    if not mine then return unlock("Aguardando personagem") end
    local r = role(me, character)
    if r == "K" then return unlock("Você é o killer") end
    if r ~= "S" then return unlock(r == "?" and "Papel não identificado" or "Fora da rodada ou conflito") end
    if not equipped(character) then return unlock("Equipe a arma") end
    if opt.hold and not (state.held or state.pressed) then return unlock("Segure MIRAR ou " .. opt.key) end
    local camera = World.CurrentCamera
    if not camera or camera.CameraType == Enum.CameraType.Scriptable then return unlock("Câmera em pausa") end
    filterCharacter()
    local root, distance
    if state.target then root, distance = evaluate(state.target, camera, mine) end
    local now = os.clock()
    if not root and now >= state.nextSearch then
        state.nextSearch = now + 0.10
        state.target, root, distance = findTarget(camera, mine)
    end
    if not root then return unlock("Sem killer visível na mira") end
    local cf = camera.CFrame
    local offset = root.AssemblyLinearVelocity * (opt.lead / 1000 + (opt.ping and state.latency or 0))
    if offset.Magnitude > 10 then offset = offset.Unit * 10 end
    local pos = root.Position + offset
    if (pos - cf.Position).Magnitude < 0.1 then return unlock("Alvo muito perto") end
    local amount = 1 - (1 - opt.strength / 100) ^ (math.clamp(dt, 0.001, 0.10) * 60)
    camera.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, pos), amount)
    if opt.turn and not mine.Anchored then
        local flat = Vector3.new(pos.X, mine.Position.Y, pos.Z)
        if (flat - mine.Position).Magnitude > 0.5 then
            mine.CFrame = mine.CFrame:Lerp(CFrame.lookAt(mine.Position, flat), amount)
        end
    end
    state.message = string.format("Killer na mira  •  %d studs", math.floor(distance + 0.5))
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
-- Os prints mostram discos dourados em pé. Cor, tamanho e proporção são
-- pistas complementares. Uma parede ou um bloco amarelo não basta.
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
        if o.Parent and o.Parent:IsA("BasePart") and not collected(o.Parent) then return o end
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
    if o:IsA("ProximityPrompt") or o:IsA("SpecialMesh") or o:IsA("Light") then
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
    local last = math.min(#q, coins.cursor + (opt.light and 149 or 349))
    local budget = os.clock() + (opt.light and 0.001 or 0.002)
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
        if o:IsA("ProximityPrompt") or o:IsA("SpecialMesh") then enqueue(o.Parent, false) end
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
    bg = rgb(12, 20, 24), header = rgb(19, 33, 38), card = rgb(25, 41, 46),
    stroke = rgb(48, 70, 77), muted = rgb(170, 191, 198), text = rgb(239, 248, 249),
    mint = rgb(102, 238, 181), gold = rgb(255, 208, 97), ink = rgb(8, 28, 26),
    red = rgb(255, 145, 138), deep = rgb(26, 66, 56), off = rgb(67, 88, 94),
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
        Name = "ReduxAbilityCoin", ResetOnSpawn = false, Adornee = part,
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
    local limit = opt.nearest and 1 or (opt.light and math.min(8, opt.limit) or opt.limit)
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
        tag.text.Text = string.format("Moeda · %d studs", math.floor(items[i].dist + 0.5))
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
    Name = "CodenameReduxUI", DisplayOrder = 100, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local safe = frame(gui, scale(1, 1), px(0, 0))
local window = frame(safe, px(342, 440), px(12, 12), C.bg, 17)
window.Name, window.Active, window.ClipsDescendants = "Painel", true, true
create("UIStroke", window, {Color = C.stroke, Thickness = 1.5})
local head = frame(window, UDim2.new(1, 0, 0, 50), px(0, 0), C.header, 17)
frame(head, UDim2.new(1, 0, 0, 16), px(0, 34), C.header)
local handle = frame(head, UDim2.new(1, -98, 1, 0), px(0, 0))
handle.Active = true
local badge = frame(handle, px(33, 33), px(10, 8), C.mint, 10)
label(badge, "CR", scale(1, 1), px(0, 0), 14, C.ink, bold).TextXAlignment = Enum.TextXAlignment.Center
label(handle, "Codename Redux", UDim2.new(1, -53, 0, 21), px(52, 6), 16, C.text, bold)
label(handle, "V2   /   MOBILE", UDim2.new(1, -53, 0, 15), px(52, 27), 11, C.mint, bold)
local mini = button(safe, "CR", px(52, 48), px(12, 60), C.mint, C.ink)
mini.Visible = false
local holdBtn = button(safe, "MIRAR", px(82, 50), UDim2.new(0.25, -41, 0.32, -25), C.mint, C.ink)
holdBtn.Visible = false
local aimGui = create("ScreenGui", playerGui, {
    Name = "ReduxSight", DisplayOrder = 99, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false,
})
local cross = frame(aimGui, px(10, 10), UDim2.new(0.5, -5, 0.5, -5), C.gold, 5)
create("UIStroke", cross, {Thickness = 2, Color = C.bg})
cross.Visible = false

local nav = frame(window, UDim2.new(1, -20, 0, 38), px(10, 57))
local statusBox = frame(window, UDim2.new(1, -20, 0, 46), px(10, 102), C.header, 10)
local primary = label(statusBox, "", UDim2.new(1, -20, 0, 21), px(10, 3), 14, C.mint, bold)
local secondary = label(statusBox, "", UDim2.new(1, -20, 0, 18), px(10, 24), 12, C.muted)
local pages, tabs, selected = {}, {}, 1
local function selectTab(index)
    selected = index
    for i, tab in ipairs(tabs) do
        local chosen = i == index
        pages[i].Visible = chosen
        tab.BackgroundColor3 = chosen and (i == 2 and C.gold or C.mint) or C.card
        tab.TextColor3 = chosen and C.ink or C.muted
    end
end
for i, title in ipairs({"Mira", "Moedas", "Ajustes"}) do
    tabs[i] = button(nav, title, UDim2.new(1 / 3, -4, 1, 0),
        UDim2.new((i - 1) / 3, 2, 0, 0), C.card, C.text, function() selectTab(i) end)
    local page = create("ScrollingFrame", window, {
        Name = title, Size = UDim2.new(1, -16, 1, -162), Position = px(10, 155),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.muted, ScrollingDirection = Enum.ScrollingDirection.Y,
        CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    })
    create("UIListLayout", page, {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder})
    pages[i] = page
end
selectTab(1)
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
    if io == state.pressed and io.UserInputState == Enum.UserInputState.Cancel then state.pressed = nil end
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
    if state.pressed and released(state.pressed, io) then state.pressed = nil end
    if io.UserInputType == Enum.UserInputType.Keyboard and io.KeyCode.Name == opt.key then state.held = false end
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
local function layout(center)
    local s = safe.AbsoluteSize
    if s.X < 40 or s.Y < 40 then return end
    stopDrag(true)
    local w, h = math.min(354, s.X - 12), math.min(484, s.Y - 12)
    window.Size = px(w, h)
    if center then
        setPosition(window, (s.X - w) / 2, (s.Y - h) / 2)
    else
        setPosition(window, window.Position.X.Offset, window.Position.Y.Offset)
    end
    setPosition(mini, mini.Position.X.Offset, mini.Position.Y.Offset)
end
connect(safe:GetPropertyChangedSignal("AbsoluteSize"), function() layout(false) end)
layout(true)
local function minimize(value)
    state.minimized = value
    window.Visible, mini.Visible = not value, value
    clearHold()
end
draggable(handle, window)
draggable(mini, mini, function() minimize(false) end)
button(head, "−", px(42, 40), UDim2.new(1, -94, 0, 5), C.card, C.text, function() minimize(true) end).TextSize = 22
button(head, "×", px(42, 40), UDim2.new(1, -47, 0, 5), C.card, C.red, function() app.destroy() end).TextSize = 22
connect(holdBtn.InputBegan, function(io)
    if opt.aim and opt.hold and pointDown(io) and not state.pressed and not state.learning then state.pressed = io end
end)
connect(Input.InputBegan, function(io, processed)
    if not processed and state.focus and not state.learning and not Input:GetFocusedTextBox()
        and opt.aim and opt.hold and io.UserInputType == Enum.UserInputType.Keyboard and io.KeyCode.Name == opt.key then
        state.held = true
    end
end)
connect(Input.WindowFocusReleased, function()
    state.focus = false
    clearHold()
    stopDrag(true)
end)
connect(Input.WindowFocused, function() state.focus = true end)
connect(Input.TextBoxFocused, clearHold)

-- Botões, campos e controles deslizantes compartilham a mesma configuração.
local order = 0
local function row(page, height, plain)
    order += 1
    local f = frame(page, UDim2.new(1, -6, 0, height), px(0, 0), C.card, 11)
    if plain then f.BackgroundTransparency = 1 end
    f.LayoutOrder = order
    return f
end
local function hint(page, text, height)
    local f = row(page, height or 44, true)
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
    local color = page == pages[2] and C.gold or C.mint
    local function update()
        rail.BackgroundColor3 = opt[key] and color or C.off
        pin.BackgroundColor3 = opt[key] and C.ink or C.text
        pin.Position = px(opt[key] and 23 or 3, 3)
    end
    local target = button(f, "", scale(1, 1), px(0, 0), C.card, C.text, function()
        opt[key] = not opt[key]
        if after then after(opt[key]) end
        update()
    end)
    target.Name, target.BackgroundTransparency = "Alternar", 1
    table.insert(paint, update)
end
local function slider(page, text, key, low, high, step, unit)
    local f = row(page, 68)
    f.Name = key
    local accent = page == pages[2] and C.gold or C.mint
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
        readout.Text = tostring(opt[key]) .. unit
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
    state.sample = nil
    preview.Text = "Ajuste a câmera"
    clearHold()
    unlock(on and "Escolhendo moeda" or (opt.aim and "Procurando alvo" or "Mira desligada"))
    window.Visible, mini.Visible = not on, false
    state.minimized = false
    learnBox.Visible, cross.Visible = on, on
    holdBtn.Visible = false
    setupCoins()
end
button(learnBox, "Cancelar", UDim2.new(0.40, -12, 0, 42), px(8, 51), C.card, C.text, function()
    setLearning(false)
end)
local useSample = button(learnBox, "Usar esta moeda", UDim2.new(0.60, -8, 0, 42),
    UDim2.new(0.40, 0, 0, 51), C.gold, C.ink, function()
        local example = state.sample
        if not example then return end
        coins.learned, opt.coinName, opt.coins = example, "", true
        setLearning(false)
        refresh()
        note("Filtro aprendido · " .. example.text)
    end)

local aimPage, coinPage, settings = pages[1], pages[2], pages[3]
toggle(aimPage, "Mira no killer", "aim", function(value)
    clearHold()
    unlock(value and "Verificando papel" or "Mira desligada")
end)
toggle(aimPage, "Segurar para mirar", "hold", clearHold)
hint(aimPage, "Com essa opção ligada, minimize o painel e segure MIRAR ou a tecla escolhida. A arma precisa estar na mão.", 54)
toggle(aimPage, "Verificar paredes", "walls")
toggle(aimPage, "Virar o personagem junto", "turn")
toggle(aimPage, "Ponto no centro da tela", "dot")
slider(aimPage, "Alcance", "range", 20, 300, 5, " studs")
slider(aimPage, "Ângulo a partir do centro", "angle", 5, 90, 1, "°")
slider(aimPage, "Previsão de movimento", "lead", 0, 250, 5, " ms")
slider(aimPage, "Força da mira", "strength", 5, 100, 5, "%")
toggle(aimPage, "Compensar latência", "ping")
toggle(aimPage, "Permitir NPCs de treino", "training")
fieldRow(aimPage, "Tecla para segurar", "key", "Q ou LeftShift", function(s)
    clearHold()
    if s == "" then
        opt.hold, opt.key = false, defaults.key
        refresh()
        return
    end
    for _, code in ipairs(Enum.KeyCode:GetEnumItems()) do
        if code.Name ~= "Unknown" and code.Name:lower() == s:lower() then
            opt.key, opt.hold = code.Name, true
            refresh()
            return
        end
    end
    note("Tecla inválida. Mantive " .. opt.key)
end)
fieldRow(aimPage, "Nome exato da arma equipada", "gunName", "Vazio para detectar automaticamente", function(s)
    opt.gunName = s
    unlock("Verificando arma")
end)
hint(aimPage, "Se a arma tiver outro nome, veja a ferramenta atual em Ajustes. A mira não dispara por você.", 52)

toggle(coinPage, "ESP de moedas de habilidade", "coins", setupCoins)
action(coinPage, "Aprender moeda", C.gold, function() setLearning(true) end)
local filterText = hint(coinPage, "", 46)
toggle(coinPage, "Também buscar discos dourados", "goldDiscs", function()
    if coins.learned or opt.coinName ~= "" then
        note("Discos valem no filtro automático")
    elseif opt.coins then
        setupCoins()
    end
end)
toggle(coinPage, "Só a moeda mais próxima", "nearest")
toggle(coinPage, "Ver através de paredes", "through")
slider(coinPage, "Alcance das moedas", "coinRange", 25, 1000, 25, " studs")
slider(coinPage, "Máximo de etiquetas", "limit", 1, 32, 1, "")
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
hint(coinPage, "O destaque dourado indica a moeda mais próxima. Se aparecerem itens errados, aproxime-se de uma moeda e use Aprender moeda.", 64)

local roleText = hint(settings, "", 44)
local coinText = hint(settings, "", 44)
toggle(settings, "Botão MIRAR à esquerda", "leftHand")
toggle(settings, "Modo leve", "light")
hint(settings, "No modo leve, há até oito etiquetas e a distância é atualizada com menos frequência.", 46)
action(settings, "Centralizar painel", C.mint, function()
    layout(true)
    setPosition(mini, 12, 60)
end)
action(settings, "Desligar mira e moedas", C.mint, function()
    opt.aim, opt.coins = false, false
    clearHold()
    unlock("Mira desligada")
    setupCoins()
    refresh()
    note("Mira e moedas desligadas")
end)
action(settings, "Restaurar padrões", C.gold, function()
    opt = table.clone(defaults)
    coins.learned = nil
    clearHold()
    unlock("Mira desligada")
    setupCoins()
    layout(true)
    setPosition(mini, 12, 60)
    refresh()
    note("Configuração restaurada")
end)
hint(settings, "Arraste pela barra superior. O botão − minimiza o painel e × encerra o script. As preferências valem para esta sessão.", 66)
hint(settings, "Original de Pedro Bernardo com Claude (Anthropic). Revisão independente com ChatGPT.", 48)
refresh()

local titles = {K = "Killer", S = "Sobrevivente", X = "Fora da rodada ou conflito", ["?"] = "Papel desconhecido"}
local function updatePanel()
    local name = titles[role(me, me.Character)]
    local gun, tool = equipped(me.Character)
    local description = coins.learned and coins.learned.text
        or (opt.coinName ~= "" and "Nome exato · " .. opt.coinName)
        or (opt.goldDiscs and "Moeda, tags e discos dourados" or "Moeda, nomes alternativos e tags")
    local scan = coins.active and #coins.queue > 0
    local detail = scan and "Buscando moedas…" or string.format("%d encontradas  ·  %d visíveis", coins.count, coins.shown)
    if not coins.active then detail = "ESP de moedas desligado" end
    local near = coins.distance and ("Perto de você · " .. coins.distance .. " studs") or "Nenhuma moeda no alcance"
    if os.clock() < state.expires then
        primary.Text, primary.TextColor3 = state.feedback, C.gold
        secondary.Text = selected == 2 and detail or name
    elseif selected == 2 then
        primary.Text, primary.TextColor3 = detail, C.gold
        secondary.Text = coins.active and near or "Ative o ESP ou aprenda uma moeda"
    else
        primary.Text = opt.aim and state.message or "Mira desligada"
        primary.TextColor3 = opt.aim and C.mint or C.muted
        secondary.Text = name .. (gun and ("  ·  " .. gun.Name) or (tool and "  ·  Outra ferramenta" or "  ·  Sem arma"))
    end
    filterText.Text = "Filtro em uso\n" .. description
    roleText.Text = "Papel · " .. name .. "\nFerramenta · " .. (tool and tool.Name or "Nenhuma")
    coinText.Text = detail .. "\n" .. (coins.active and near or "Use a aba Moedas para configurar.")
    holdBtn.Position = UDim2.new(opt.leftHand and 0.25 or 0.75, -41, 0.32, -25)
    holdBtn.Visible = opt.aim and opt.hold and state.minimized and not state.learning
    holdBtn.BackgroundColor3 = (state.held or state.pressed) and C.gold or C.mint
    cross.Visible = state.learning or (opt.aim and opt.dot)
    cross.BackgroundColor3 = state.learning and C.gold or (state.target and C.mint or C.text)
    if state.learning then
        local example, reason = sampleCoin()
        state.sample = example
        preview.Text = example and example.text or reason
        useSample.BackgroundColor3 = example and C.gold or C.off
        useSample.Active = example ~= nil
    end
end

local renderName = "CodenameRedux_V2_Camera"
local bound = false
local function destroy(fromGui)
    if not app.alive then return end
    app.alive = false
    if bound then
        Run:UnbindFromRenderStep(renderName)
        bound = false
    end
    disconnect(app.connections)
    stopDrag(true)
    clearHold()
    unlock("Encerrado")
    setupCoins()
    aimGui:Destroy()
    if not fromGui then gui:Destroy() end
    if _G.CODENAMEREDUX == app then _G.CODENAMEREDUX = nil end
end
app.destroy = function() destroy(false) end
_G.CODENAMEREDUX = app
connect(gui.Destroying, function() destroy(true) end)
connect(me.CharacterRemoving, function()
    clearHold()
    removeLabels()
    unlock("Aguardando personagem")
    if state.learning then setLearning(false) end
end)
connect(me.CharacterAdded, function()
    clearHold()
    unlock("Verificando papel")
    state.nextSearch = 0
end)
local uiTime, pingTime = 0, 1
connect(Run.Heartbeat, function(dt)
    if not app.alive then return end
    uiTime += dt
    pingTime += dt
    if opt.aim and opt.ping and pingTime >= 1 then
        pingTime = 0
        local ok, p = pcall(function() return me:GetNetworkPing() end)
        state.latency = ok and type(p) == "number" and math.clamp(p * 0.5, 0, 0.16) or 0
    end
    if coins.active then
        processQueue()
        coins.elapsed += dt
        if not state.learning and coins.elapsed >= (opt.light and 0.48 or 0.20) then
            coins.elapsed = 0
            updateLabels()
        end
    end
    if uiTime >= (state.learning and 0.08 or 0.15) then
        uiTime = 0
        updatePanel()
    end
end)
Run:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 2, aimFrame)
bound = true
updatePanel()

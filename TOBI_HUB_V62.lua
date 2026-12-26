-- TOBI HUB V62 • Edição local para celular
-- Base: TOBI_HUB_V61_UNIFICADO.lua, bruxokamado-cyber/Kkk, 635e1af.
-- Roblox Studio: use como LocalScript em StarterPlayer > StarterPlayerScripts.
-- Interface, câmera e efeitos locais. Nenhum código é baixado para execução.
-- Com arquivos locais disponíveis, guarda preferências em tobi_v62_config.json.
-- Sem esse recurso, conserva a configuração em PlayerGui durante a sessão.
-- O chat de IA é opcional e recebe somente mensagens confirmadas em Enviar.

local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local JSON = game:GetService("HttpService")
local me = Players.LocalPlayer
if not me then
    warn("TOBI HUB V62 precisa ser iniciado no cliente.")
    return
end
local host = me:WaitForChild("PlayerGui")
local ROOT = "TobiHubLocalV62"
local SETTINGS = "tobi_v62_config.json"
local MEMORY = "TobiV62Preferences"
local AI_URL = "https://tobiai.bruxokamado.workers.dev"
local offset, pos, rgb = UDim2.fromOffset, UDim2.new, Color3.fromRGB
local D = {
    panel = rgb(18, 16, 21),
    card = rgb(33, 29, 36),
    soft = rgb(46, 39, 48),
    edge = rgb(69, 54, 64),
    text = rgb(255, 244, 246),
    muted = rgb(198, 180, 190),
    accent = rgb(190, 26, 55),
    rose = rgb(255, 111, 135),
}
local font, bold = Enum.Font.Gotham, Enum.Font.GothamBold
local function trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end
local function shorten(value, count)
    local raw = trim(value)
    local ok, cut = pcall(utf8.offset, raw, count + 1)
    if not ok then
        return ""
    end
    return cut and raw:sub(1, cut - 1) or raw
end
local function fold(s)
    s = trim(s):lower()
    for _, pair in ipairs({
        { "á", "a" },
        { "ã", "a" },
        { "â", "a" },
        { "à", "a" },
        { "é", "e" },
        { "ê", "e" },
        { "í", "i" },
        { "ó", "o" },
        { "ô", "o" },
        { "õ", "o" },
        { "ú", "u" },
        { "ç", "c" },
        { "Á", "a" },
        { "Ã", "a" },
        { "É", "e" },
        { "Ç", "c" },
        { "Ô", "o" },
    }) do
        s = s:gsub(pair[1], pair[2])
    end
    return s
end
local function number(x, low, high, default)
    local n = tonumber(x)
    if not n or n ~= n then
        return default
    end
    return math.clamp(math.floor(n + 0.5), low, high)
end
local function assetId(v)
    local s = trim(v)
    local id = s:match("^(%d+)$") or s:match("^rbxassetid://(%d+)$")
    if id and #id <= 18 and not id:match("^0+$") then
        return "rbxassetid://" .. id
    end
    return nil
end
local function guard(fn, ...)
    local ok, result = pcall(fn, ...)
    if not ok then
        warn("[TOBI V62] " .. tostring(result))
    end
    return ok, result
end

-- Cada execução encerra apenas a cópia anterior deste mesmo painel.
local old = host:FindFirstChild(ROOT)
if old and old:GetAttribute("TobiVersion") == 62 then
    local shutdown = old:FindFirstChild("Encerrar")
    if shutdown and shutdown:IsA("BindableEvent") then
        shutdown:Fire()
        task.wait()
    end
    if old.Parent then
        old:Destroy()
    end
end
local app = {
    alive = true,
    wires = {},
    pageWires = {},
    timers = {},
    state = {},
    entries = {},
    index = {},
    active = "Início",
    filter = "",
    view = "",
    pageId = 0,
    selectedTab = "",
    quiet = false,
}
function app:wire(signal, fn, transient)
    local list = transient and self.pageWires or self.wires
    local link = signal:Connect(function(...)
        if self.alive then
            fn(...)
        end
    end)
    table.insert(list, link)
    return link
end
function app:disconnect(list)
    for _, wire in ipairs(list) do
        wire:Disconnect()
    end
    table.clear(list)
end
function app:cancel(key)
    local thread = self.timers[key]
    self.timers[key] = nil
    if thread and thread ~= coroutine.running() then
        pcall(task.cancel, thread)
    end
end
function app:later(key, seconds, callback)
    self:cancel(key)
    local ticket
    ticket = task.delay(seconds, function()
        if self.timers[key] ~= ticket then
            return
        end
        self.timers[key] = nil
        if self.alive then
            guard(callback)
        end
    end)
    self.timers[key] = ticket
end
function app:hum()
    local ch = me.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end
local function tableOnly(t)
    return type(t) == "table" and t or {}
end
local function cleanSettings(raw, skipProfiles)
    raw = tableOnly(raw)
    local p = {
        favorites = {},
        groups = {},
        scale = number(raw.scale, 80, 120, 100),
        skin = number(raw.skin, 0, 20, 0),
        custom = assetId(raw.custom),
        title = shorten(raw.title, 22),
        text = "FFF3F5",
    }
    if p.title == "" then
        p.title = "TOBI HUB"
    end
    if type(raw.text) == "string" and raw.text:match("^%x%x%x%x%x%x$") then
        p.text = raw.text
    end
    for k, v in pairs(tableOnly(raw.favorites)) do
        if type(k) == "string" and #k <= 48 and v == true then
            p.favorites[k] = true
        end
    end
    local seen = {}
    for _, g in ipairs(tableOnly(raw.groups)) do
        if #p.groups >= 12 then
            break
        end
        if type(g) == "table" and type(g.name) == "string" then
            local n = shorten(g.name, 20)
            if n ~= "" and not seen[fold(n)] then
                seen[fold(n)] = true
                local copy = { name = n, items = {} }
                for id, v in pairs(tableOnly(g.items)) do
                    if type(id) == "string" and #id <= 48 and v == true then
                        copy.items[id] = true
                    end
                end
                table.insert(p.groups, copy)
            end
        end
    end
    if not skipProfiles then
        p.profiles = {}
        for i = 1, 3 do
            local snap = tableOnly(raw.profiles)[tostring(i)]
            if type(snap) == "table" then
                p.profiles[tostring(i)] = cleanSettings(snap, true)
            end
        end
    end
    return p
end
local function parseSaved(raw)
    if type(raw) ~= "string" or #raw > 120000 then
        return nil
    end
    local ok, decoded = pcall(function()
        return JSON:JSONDecode(raw)
    end)
    if ok and type(decoded) == "table" then
        return decoded
    end
    return nil
end
local function readLocal(path)
    if type(readfile) ~= "function" then
        return nil
    end
    local ok, raw = pcall(readfile, path)
    if ok then
        return parseSaved(raw)
    end
    return nil
end
local function settings()
    local loaded = parseSaved(host:GetAttribute(MEMORY)) or readLocal(SETTINGS)
    if loaded then
        return cleanSettings(loaded)
    end
    -- Importa só os campos de aparência e os favoritos compatíveis da V61.
    local prior = readLocal("xvideo_cfg.json") or {}
    local previous = readLocal("TOBI_HUB_V6_FAVORITOS.json") or {}
    local p = cleanSettings({ title = prior.name, text = prior.textColor, custom = prior.skinBg or prior.img })
    local i = tonumber(trim(prior.skinBg or prior.img):match("^emb:(%d+)$") or "")
    if i and i >= 1 and i <= 13 then
        p.skin = i + 7
    end
    for oldName, newKey in pairs({
        ["Tobi Hub Aura"] = "aura",
        ["Tobi Hub Ninja"] = "ninja",
        ["Tobi Hub R6"] = "r6",
    }) do
        if previous[oldName] == true then
            p.favorites[newKey] = true
        end
    end
    return p
end
local prefs = settings()
function app:save()
    local ok, raw = pcall(function()
        return JSON:JSONEncode(prefs)
    end)
    if not ok then
        return false
    end
    local session = pcall(function()
        host:SetAttribute(MEMORY, raw)
    end)
    self.diskSaved = false
    if type(writefile) == "function" and type(readfile) == "function" then
        self.diskSaved = pcall(writefile, SETTINGS, raw)
    end
    return self.diskSaved or session
end

-- Os 13 JPEG e o PNG do botão são os mesmos dados locais da V61.
-- Não há vídeo, áudio embutido ou download de scripts na abertura.

local EMB_IMG = [==[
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
]==]
local function b64dec(str)
    local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local LK = {}
    for i = 1, 64 do
        LK[A:byte(i)] = i - 1
    end
    str = str:gsub("[^%w%+/]", "")
    local out, n = {}, 0
    for i = 1, #str, 4 do
        local c1, c2, c3, c4 = str:byte(i, i + 3)
        local v = LK[c1] * 262144 + LK[c2] * 4096 + (c3 and LK[c3] or 0) * 64 + (c4 and LK[c4] or 0)
        n = n + 1
        out[n] = string.char(math.floor(v / 65536) % 256)
        if c3 then
            n = n + 1
            out[n] = string.char(math.floor(v / 256) % 256)
        end
        if c4 then
            n = n + 1
            out[n] = string.char(v % 256)
        end
    end
    return table.concat(out)
end
local TOBI_SKINS = {
    {
        n = "Madara Rosa",
        d = [==[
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
k2j/2Q==
]==],
    },
    {
        n = "Madara Sábio dos Seis Caminhos",
        d = [==[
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
]==],
    },
    {
        n = "Madara Sombrio",
        d = [==[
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
2Q==
]==],
    },
    {
        n = "Madara Gatinho",
        d = [==[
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
5hRMae3/2Q==
]==],
    },
    {
        n = "Madara Deserto",
        d = [==[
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
]==],
    },
    {
        n = "Madara Sorriso",
        d = [==[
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
be+30FFUxSSPaUq3JlPQ9R867XZSxgSf/9k=
]==],
    },
    {
        n = "Madara Chibi",
        d = [==[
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
]==],
    },
    {
        n = "Sasuke Chibi",
        d = [==[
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
]==],
    },
    {
        n = "Naruto Triste",
        d = [==[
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
]==],
    },
    {
        n = "Naruto Desenhado",
        d = [==[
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
]==],
    },
    {
        n = "Naruto Seis Caminhos",
        d = [==[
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
]==],
    },
    {
        n = "Naruto Chorão",
        d = [==[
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
DnNQxkZNlayFTu1Rlv8AeKll50xetQOR/9k=
]==],
    },
    {
        n = "Naruto Paz",
        d = [==[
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
]==],
    },
}
local skinPreviewIds = {
    "rbxassetid://93370240020425",
    "rbxassetid://76467610923572",
    "rbxassetid://96297079679174",
    "rbxassetid://116416808674834",
    "rbxassetid://87809021892899",
}

local function new(kind, parent, props)
    local object = Instance.new(kind)
    for key, v in pairs(props or {}) do
        object[key] = v
    end
    object.Parent = parent
    return object
end
local function round(o, n)
    new("UICorner", o, { CornerRadius = UDim.new(0, n or 12) })
    return o
end
local function frame(parent, size, position, tint)
    return new("Frame", parent, {
        Size = size,
        Position = position or offset(0, 0),
        BackgroundColor3 = tint or D.card,
        BorderSizePixel = 0,
        BackgroundTransparency = tint and 0 or 1,
    })
end
local function label(parent, text, size, at, px, color, weight)
    return new("TextLabel", parent, {
        Size = size,
        Position = at,
        BackgroundTransparency = 1,
        Font = weight or font,
        TextSize = px or 14,
        TextColor3 = color or D.text,
        Text = text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
end
local function button(parent, text, size, at, fn, color)
    local b = round(
        new("TextButton", parent, {
            Text = text,
            Size = size,
            Position = at,
            Font = bold,
            TextSize = 14,
            BorderSizePixel = 0,
            TextColor3 = D.text,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundColor3 = color or D.soft,
            AutoButtonColor = true,
        }),
        10
    )
    b.Activated:Connect(function()
        if not app.alive then
            return
        end
        local ok = guard(fn)
        if not ok then
            app:notify("Não foi possível concluir essa ação.")
        end
    end)
    return b
end
local function input(parent, hint, size, at)
    local o = round(
        new("TextBox", parent, {
            Text = "",
            PlaceholderText = hint,
            Position = at,
            Size = size,
            Font = font,
            TextSize = 15,
            TextColor3 = D.text,
            PlaceholderColor3 = D.muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            BackgroundColor3 = D.soft,
            BorderSizePixel = 0,
        }),
        10
    )
    new("UIPadding", o, { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) })
    return o
end
local root = new(
    "ScreenGui",
    host,
    { Name = ROOT, DisplayOrder = 60, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
)
root:SetAttribute("TobiVersion", 62)
local closeEvent = new("BindableEvent", root, { Name = "Encerrar" })
local safe = frame(root, pos(1, 0, 1, 0))
local win = round(frame(safe, offset(370, 460), offset(0, 0), D.panel), 19)
win.Name = "Main"
win.ClipsDescendants = true
new("UIStroke", win, { Color = rgb(147, 38, 63), Thickness = 1.4 })
local wall = new("ImageLabel", win, {
    BackgroundTransparency = 1,
    Size = pos(1, 0, 1, 0),
    ImageTransparency = 0.86,
    ScaleType = Enum.ScaleType.Crop,
    Image = "",
    ZIndex = 1,
})
local header = frame(win, pos(1, 0, 0, 54), nil, rgb(49, 19, 30))
header.Active = true
header.ZIndex = 2
new("UIGradient", header, { Color = ColorSequence.new(rgb(255, 214, 231), rgb(119, 139, 165)) })
local caption = label(header, prefs.title, pos(1, -120, 0, 26), offset(15, 4), 19, D.text, bold)
local sub = label(header, "V62   /   LOCAL", pos(1, -118, 0, 17), offset(16, 29), 11, D.rose, bold)
button(header, "–", offset(40, 40), pos(1, -92, 0, 7), function()
    app:open(false)
end)
button(header, "×", offset(40, 40), pos(1, -46, 0, 7), function()
    app:close()
end, D.accent)
local toggle = button(safe, "T", offset(48, 48), offset(6, 72), function()
    if not app.dragged and os.clock() - (app.dragTime or -2) > 0.15 then
        app:open(not win.Visible)
        app:render()
    end
end, D.accent)
toggle.Name = "TobiToggle"
toggle.ZIndex = 5
toggle.TextSize = 21
local icon = round(
    new("ImageLabel", toggle, {
        BackgroundTransparency = 1,
        Image = "",
        Size = pos(1, 0, 1, 0),
        ScaleType = Enum.ScaleType.Crop,
        Visible = false,
    }),
    12
)
new("UIStroke", toggle, { Color = D.rose, Thickness = 1.5 })
local nav = new("ScrollingFrame", win, {
    Name = "Abas",
    Position = offset(10, 60),
    Size = pos(1, -20, 0, 44),
    ZIndex = 2,
    CanvasSize = offset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = D.rose,
})
new("UIListLayout", nav, {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
})
local search = input(win, "Buscar função ou aba…", pos(1, -63, 0, 38), offset(11, 110))
search.ZIndex = 2
local clear = button(win, "×", offset(37, 38), pos(1, -47, 0, 110), function()
    search.Text = ""
    search:ReleaseFocus()
end)
clear.ZIndex = 2
local list = new("ScrollingFrame", win, {
    Name = "Conteudo",
    Position = offset(11, 156),
    Size = pos(1, -22, 1, -166),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = offset(0, 0),
    BackgroundTransparency = 1,
    ZIndex = 2,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = D.rose,
})
new("UIListLayout", list, { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder })
local toast = round(label(safe, "", pos(1, -20, 0, 48), pos(0.5, 0, 1, -10), 14, D.text, bold))
toast.BackgroundTransparency = 0.03
toast.BackgroundColor3 = D.accent
toast.ZIndex = 12
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextWrapped = true
toast.Visible = false
new("UISizeConstraint", toast, { MaxSize = Vector2.new(505, 80) })
function app:notify(message)
    if not self.alive or self.quiet then
        return
    end
    toast.Text = tostring(message)
    toast.Visible = true
    self:later("aviso", 3, function()
        toast.Visible = false
    end)
end
function app:row(h, card)
    self.order = (self.order or 0) + 1
    local f = frame(list, pos(1, -6, 0, h), nil, card and D.card or nil)
    f.LayoutOrder = self.order
    if card then
        round(f)
    end
    return f
end
function app:note(body, heading)
    local f = self:row(0, true)
    f.AutomaticSize = Enum.AutomaticSize.Y
    new("UIPadding", f, {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
    })
    new("UIListLayout", f, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
    if heading then
        label(f, heading, pos(1, 0, 0, 20), offset(0, 0), 15, D.rose, bold).LayoutOrder = 1
    end
    local l = label(f, body, pos(1, 0, 0, 0), offset(0, 0), 14, D.muted)
    l.LayoutOrder = 2
    l.TextWrapped = true
    l.TextTruncate = Enum.TextTruncate.None
    l.AutomaticSize = Enum.AutomaticSize.Y
    return l
end
function app:action(name, callback, highlight)
    return button(self:row(44), name, pos(1, 0, 1, 0), offset(0, 0), callback, highlight and D.accent or D.soft)
end
function app:field(hint, action, callback, initial)
    local f = self:row(44)
    local box = input(f, hint, pos(1, -95, 1, 0), offset(0, 0))
    box.Text = initial or ""
    button(f, action, offset(89, 44), pos(1, -89, 0, 0), function()
        callback(trim(box.Text), box)
    end, D.accent)
    return box
end
function app:pair(a, ca, b, cb)
    local f = self:row(44)
    button(f, a, pos(0.5, -3, 1, 0), offset(0, 0), ca)
    return button(f, b, pos(0.5, -3, 1, 0), pos(0.5, 3, 0, 0), cb)
end
local function pointer(i)
    return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end
local function moves(start, i)
    return i == start
        or (
            start.UserInputType == Enum.UserInputType.MouseButton1
            and i.UserInputType == Enum.UserInputType.MouseMovement
        )
end
function app:slider(name, lo, hi, step, current, callback)
    local f = self:row(75, true)
    local text = label(f, name, pos(1, -22, 0, 22), offset(11, 6), 14, D.text, bold)
    local area = frame(f, pos(1, -100, 0, 41), offset(50, 29))
    area.Active = true
    local track = round(frame(area, pos(1, 0, 0, 6), pos(0, 0, 0.5, -3), D.edge), 5)
    local fill = round(frame(track, pos(0, 0, 1, 0), nil, D.rose), 5)
    round(frame(fill, offset(14, 14), pos(1, -7, 0.5, -7), D.text), 7)
    local value = current
    local function set(n, fire)
        value = math.clamp(lo + math.floor((n - lo) / step + 0.5) * step, lo, hi)
        fill.Size = pos((value - lo) / (hi - lo), 0, 1, 0)
        text.Text = name .. "   " .. value
        if fire then
            callback(value)
        end
    end
    local function change(i)
        local rel = (i.Position.X - area.AbsolutePosition.X) / math.max(1, area.AbsoluteSize.X)
        set(lo + math.clamp(rel, 0, 1) * (hi - lo), true)
    end
    local touch
    area.InputBegan:Connect(function(i)
        if not touch and pointer(i) then
            touch = i
            change(i)
        end
    end)
    self:wire(Input.InputChanged, function(i)
        if touch and moves(touch, i) then
            change(i)
        end
    end, true)
    self:wire(Input.InputEnded, function(i)
        if i == touch then
            touch = nil
        end
    end, true)
    button(f, "−", offset(37, 37), offset(6, 31), function()
        set(value - step, true)
    end)
    button(f, "+", offset(37, 37), pos(1, -43, 0, 31), function()
        set(value + step, true)
    end)
    set(current, false)
end
local function bounded(x, y, w, h, v)
    return offset(math.clamp(x, 0, math.max(0, v.X - w)), math.clamp(y, 0, math.max(0, v.Y - h)))
end
local function geometry(v, pct)
    local width = math.max(1, math.min(v.X - 12, math.floor(585 * pct / 100)))
    local height = math.max(1, math.min(v.Y - 12, math.floor(575 * pct / 100)))
    if v.X < 540 then
        width = math.max(1, math.floor((v.X - 12) * math.min(1, pct / 100)))
    end
    return width, height
end
function app:layout()
    local v = safe.AbsoluteSize
    if v.X < 1 or v.Y < 1 then
        return
    end
    local w, h = geometry(v, prefs.scale)
    local before = win.Position
    local x = self.moved and before.X.Offset or (v.X - w) / 2
    local y = self.moved and before.Y.Offset or (v.Y - h) / 2
    win.Size = offset(w, h)
    win.Position = bounded(x, y, w, h, v)
    local t = toggle.Position
    toggle.Position = bounded(t.X.Offset, t.Y.Offset, 48, 48, v)
    local compact = h < 380
    search.Visible = not compact or self.active == "Busca" or self.filter ~= ""
    clear.Visible = search.Visible
    local top = search.Visible and 156 or 111
    list.Position = offset(11, top)
    list.Size = pos(1, -22, 1, -top - 8)
end
function app:open(show)
    if show and self.exitFreeCamera then
        self.exitFreeCamera()
    end
    win.Visible = show
    toggle.Visible = not show
    if not show then
        search:ReleaseFocus()
    end
    self:layout()
end
local function drag(handle, target)
    local touch, origin, start
    app:wire(handle.InputBegan, function(i)
        if touch or not pointer(i) then
            return
        end
        touch, origin, start = i, i.Position, target.Position
        if target == toggle then
            app.dragged = false
        end
    end)
    app:wire(Input.InputChanged, function(i)
        if not touch or not moves(touch, i) then
            return
        end
        local delta = i.Position - origin
        if delta.Magnitude < 7 then
            return
        end
        if target == toggle then
            app.dragged = true
        else
            app.moved = true
        end
        target.Position = bounded(
            start.X.Offset + delta.X,
            start.Y.Offset + delta.Y,
            target.AbsoluteSize.X,
            target.AbsoluteSize.Y,
            safe.AbsoluteSize
        )
    end)
    app:wire(Input.InputEnded, function(i)
        if touch == i then
            touch = nil
            if target == toggle and app.dragged then
                app.dragTime = os.clock()
            end
        end
    end)
end
drag(header, win)
drag(toggle, toggle)
app:wire(safe:GetPropertyChangedSignal("AbsoluteSize"), function()
    app:layout()
end)
app:open(true)

-- A câmera e o efeito visual têm um único proprietário por vez.
local cameraMode = { free = false, subjects = {}, held = {} }
local function resetCamera(forceLocal)
    local c = cameraMode
    c.free = false
    if c.frame then
        c.frame:Disconnect()
        c.frame = nil
    end
    if c.keys then
        c.keys:Destroy()
        c.keys = nil
    end
    if c.watching then
        c.watching:Disconnect()
        c.watching = nil
    end
    c.player = nil
    table.clear(c.held)
    for cam, st in pairs(c.subjects) do
        pcall(function()
            if cam.Parent then
                cam.CameraType = st.kind
                cam.CameraSubject = (st.subject and st.subject.Parent and st.subject) or app:hum()
                cam.FieldOfView = st.fov
                if st.kind == Enum.CameraType.Scriptable then
                    cam.CFrame = st.cf
                end
            end
        end)
    end
    table.clear(c.subjects)
    if forceLocal then
        local cam = workspace.CurrentCamera
        local hum = app:hum()
        if cam and hum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
        end
    end
end
app.exitFreeCamera = function()
    if cameraMode.free then
        resetCamera(true)
    end
end
local function rememberCamera(cam)
    if cam and not cameraMode.subjects[cam] then
        cameraMode.subjects[cam] =
            { kind = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
    end
    return cam
end
local function setFov(value)
    local cam = rememberCamera(workspace.CurrentCamera)
    if cam then
        cam.FieldOfView = math.clamp(value, 40, 100)
    end
end
local function spectate(who)
    local same = cameraMode.player == who
    resetCamera(true)
    if same or not who or who == me then
        return app:notify("Câmera no seu personagem.")
    end
    local ch = who.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or not workspace.CurrentCamera then
        return app:notify("Personagem indisponível.")
    end
    local cam = rememberCamera(workspace.CurrentCamera)
    cameraMode.player = who
    cam.CameraType = Enum.CameraType.Custom
    cam.CameraSubject = hum
    cameraMode.watching = who.CharacterRemoving:Connect(function()
        resetCamera(true)
    end)
    app:notify("Assistindo a " .. who.DisplayName .. ". Toque de novo para voltar.")
end
local function startCamera()
    if cameraMode.free then
        resetCamera(true)
        return
    end
    resetCamera(false)
    local cam = rememberCamera(workspace.CurrentCamera)
    if not cam then
        return app:notify("Câmera indisponível.")
    end
    local c = cameraMode
    c.free = true
    cam.CameraType = Enum.CameraType.Scriptable
    local cf = cam.CFrame
    local pitch, yaw = cf:ToOrientation()
    local here = cf.Position
    app:open(false)
    local keys = frame(safe, pos(1, 0, 1, 0))
    c.keys = keys
    keys.ZIndex = 4
    local function held(text, at)
        local b = button(keys, text, offset(42, 42), at, function() end)
        b.InputBegan:Connect(function(i)
            if pointer(i) then
                c.held[text] = i
            end
        end)
    end
    held("↑", pos(0.5, -21, 1, -98))
    held("↓", pos(0.5, -21, 1, -50))
    held("←", pos(0.5, -69, 1, -50))
    held("→", pos(0.5, 27, 1, -50))
    held("+", pos(1, -51, 1, -98))
    held("−", pos(1, -51, 1, -50))
    held("↶", pos(0, 9, 1, -98))
    held("↷", pos(0, 9, 1, -50))
    button(keys, "Voltar à câmera", offset(153, 42), pos(0.5, -76, 0, 8), function()
        resetCamera(true)
        app:open(true)
        app:render()
    end, D.accent)
    local function down(label, key)
        return (c.held[label] or (not Input:GetFocusedTextBox() and Input:IsKeyDown(key))) and 1 or 0
    end
    c.frame = Run.RenderStepped:Connect(function(dt)
        if not app.alive or not c.free or workspace.CurrentCamera ~= cam then
            resetCamera(true)
            return
        end
        dt = math.min(dt, 0.06)
        yaw += (down("↶", Enum.KeyCode.Left) - down("↷", Enum.KeyCode.Right)) * dt * 1.5
        local orient = CFrame.fromOrientation(pitch, yaw, 0)
        local delta = orient.LookVector * (down("↑", Enum.KeyCode.W) - down("↓", Enum.KeyCode.S))
            + orient.RightVector * (down("→", Enum.KeyCode.D) - down("←", Enum.KeyCode.A))
            + Vector3.new(0, down("+", Enum.KeyCode.E) - down("−", Enum.KeyCode.Q), 0)
        here += delta * dt * 22
        cam.CFrame = CFrame.new(here) * orient
    end)
end
app:wire(Input.InputEnded, function(i)
    for key, active in pairs(cameraMode.held) do
        if active == i then
            cameraMode.held[key] = nil
        end
    end
end)
app:wire(Input.WindowFocusReleased, function()
    table.clear(cameraMode.held)
end)
app:wire(Players.PlayerRemoving, function(who)
    if who == cameraMode.player then
        resetCamera(true)
    end
end)
app:wire(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if cameraMode.free or cameraMode.player then
        resetCamera(true)
    end
end)

local visual = { items = {}, enabled = false, seq = 0 }
local function endVisual()
    app:cancel("efeito60")
    visual.seq += 1
    visual.enabled = false
    for item, st in pairs(visual.items) do
        pcall(function()
            if item.Parent then
                item[st.prop] = st.value
            end
        end)
    end
    table.clear(visual.items)
end
local function startVisual()
    local ch = me.Character
    if not ch then
        return app:notify("Personagem indisponível.")
    end
    for _, item in ipairs(ch:GetDescendants()) do
        local prop
        if item:IsA("BasePart") then
            prop = "LocalTransparencyModifier"
        elseif item:IsA("Decal") or item:IsA("Texture") then
            prop = "Transparency"
        end
        if prop then
            if not visual.items[item] then
                visual.items[item] = { prop = prop, value = item[prop] }
            end
            item[prop] = 1
        end
    end
    visual.seq += 1
    visual.enabled = true
    local seq = visual.seq
    app:later("efeito60", 60, function()
        if seq == visual.seq then
            endVisual()
            app:notify("Aparência local restaurada.")
            if win.Visible then
                app:render()
            end
        end
    end)
    app:notify("Efeito local por 60 s. Repetir renova o prazo.")
end

-- Apenas valores ajustados nesta sessão são restaurados.
local changed = {}
local function change(obj, prop, value)
    if not obj then
        return
    end
    changed[obj] = changed[obj] or {}
    if changed[obj][prop] == nil then
        changed[obj][prop] = obj[prop]
    end
    obj[prop] = value
end
local function restore(obj)
    if not obj or not changed[obj] then
        return
    end
    for prop, v in pairs(changed[obj]) do
        pcall(function()
            obj[prop] = v
        end)
    end
    changed[obj] = nil
end
local function resetPlayer()
    restore(app:hum())
    restore(me)
end
local function resetScene()
    restore(Lighting)
    restore(workspace)
end
local function setAura(style)
    if app.glow then
        app.glow:Destroy()
        app.glow = nil
    end
    app.state.aura = nil
    if not style or not me.Character then
        return
    end
    local tint = style == "Ninja" and rgb(131, 155, 255) or D.rose
    app.glow = new("Highlight", me.Character, {
        Adornee = me.Character,
        Name = "TobiLocalAura",
        FillColor = tint,
        OutlineColor = tint,
        FillTransparency = 0.85,
        OutlineTransparency = 0.08,
        DepthMode = Enum.HighlightDepthMode.Occluded,
    })
    app.state.aura = style
end
app:wire(me.CharacterRemoving, function()
    endVisual()
    resetCamera(false)
    resetPlayer()
    setAura(nil)
end)

-- Efeitos, áudio da experiência e indicadores. Uma inscrição por origem.
local lite = { saved = {}, links = {} }
local function reduceObject(o)
    if lite.saved[o] or not app.state.lite then
        return
    end
    if
        o:IsA("ParticleEmitter")
        or o:IsA("Trail")
        or o:IsA("Beam")
        or o:IsA("Fire")
        or o:IsA("Smoke")
        or o:IsA("Sparkles")
        or o:IsA("PostEffect")
        or o:IsA("Light")
    then
        lite.saved[o] = { prop = "Enabled", value = o.Enabled }
        o.Enabled = false
    end
end
local function setLite(on)
    if (app.state.lite == true) == on then
        return
    end
    app.state.lite = on
    if on then
        lite.saved[Lighting] = { prop = "GlobalShadows", value = Lighting.GlobalShadows }
        Lighting.GlobalShadows = false
        for _, parent in ipairs({ workspace, Lighting }) do
            table.insert(lite.links, parent.DescendantAdded:Connect(reduceObject))
            for _, o in ipairs(parent:GetDescendants()) do
                reduceObject(o)
            end
        end
    else
        app:disconnect(lite.links)
        for o, st in pairs(lite.saved) do
            pcall(function()
                if o.Parent then
                    o[st.prop] = st.value
                end
            end)
        end
        table.clear(lite.saved)
    end
end
local audioLevels = {}
local function quietAudio(on)
    if app.soundWires then
        app:disconnect(app.soundWires)
    end
    app.soundWires = {}
    app.state.quiet = on
    if on then
        local function mute(s)
            if app.state.quiet and s:IsA("Sound") and audioLevels[s] == nil then
                audioLevels[s] = s.Volume
                s.Volume = 0
            end
        end
        for _, parent in ipairs({ workspace, game:GetService("SoundService") }) do
            table.insert(app.soundWires, parent.DescendantAdded:Connect(mute))
            for _, s in ipairs(parent:GetDescendants()) do
                mute(s)
            end
        end
    else
        for s, v in pairs(audioLevels) do
            pcall(function()
                if s.Parent then
                    s.Volume = v
                end
            end)
        end
        table.clear(audioLevels)
    end
end
local monitor = round(label(safe, "", offset(225, 30), pos(1, -232, 0, 70), 13, D.text, bold), 9)
monitor.Name = "PainelDeDados"
monitor.Active = true
monitor.ZIndex = 6
monitor.Visible = false
monitor.BackgroundTransparency = 0.12
monitor.BackgroundColor3 = D.panel
monitor.TextXAlignment = Enum.TextXAlignment.Center
drag(monitor, monitor)
local statKeys = { "fps", "ping", "coords", "clock" }
local function setMonitor()
    if app.statsConn then
        app.statsConn:Disconnect()
        app.statsConn = nil
    end
    local count = 0
    for _, k in ipairs(statKeys) do
        if app.state[k] then
            count += 1
        end
    end
    monitor.Visible = count > 0
    if count == 0 then
        return
    end
    monitor.Size = offset(225, count * 20 + 10)
    local function align()
        local mp = monitor.Position
        local x = mp.X.Scale * safe.AbsoluteSize.X + mp.X.Offset
        monitor.Position = bounded(x, mp.Y.Offset, 225, count * 20 + 10, safe.AbsoluteSize)
    end
    align()
    local elapsed, frames = 0, 0
    local function tickStats()
        local t = {}
        if app.state.fps then
            table.insert(
                t,
                elapsed > 0 and string.format("%d FPS", math.floor(frames / elapsed + 0.5)) or "Medindo FPS…"
            )
        end
        if app.state.ping then
            local ok, ping = pcall(function()
                return me:GetNetworkPing() * 1000
            end)
            table.insert(t, ok and string.format("Ping   %.0f ms", ping) or "Ping indisponível")
        end
        if app.state.coords then
            local part = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
            if part then
                local v = part.Position
                table.insert(t, ("XYZ   %.1f  %.1f  %.1f"):format(v.X, v.Y, v.Z))
            else
                table.insert(t, "Aguardando personagem")
            end
        end
        if app.state.clock then
            table.insert(t, os.date("%H:%M:%S"))
        end
        monitor.Text = table.concat(t, "\n")
    end
    tickStats()
    app.statsConn = Run.RenderStepped:Connect(function(dt)
        if not app.alive then
            return
        end
        frames += 1
        elapsed += dt
        if elapsed >= 0.65 then
            tickStats()
            elapsed = 0
            frames = 0
        end
    end)
end
app:wire(safe:GetPropertyChangedSignal("AbsoluteSize"), function()
    if monitor.Visible then
        setMonitor()
    end
end)

-- Galeria com cache por imagem e alternativas locais independentes de HTTP.
local skinCache = {}
local getAsset = getcustomasset or getsynasset
local hasImages = type(getAsset) == "function" and type(writefile) == "function"
local function localImage(file, encoded)
    if not hasImages then
        return nil
    end
    if skinCache[file] then
        return skinCache[file]
    end
    local ok, result = pcall(function()
        writefile(file, b64dec(encoded))
        return getAsset(file)
    end)
    if ok and type(result) == "string" and result ~= "" then
        skinCache[file] = result
        return result
    end
    return nil
end
local function skinData(i)
    if i == 0 then
        return "Padrão", nil, 1
    end
    if i <= 5 then
        return "Skin " .. i, nil, i
    end
    if i == 6 then
        return "Rubi", 1, 1
    end
    if i == 7 then
        return "Noite", 3, 3
    end
    return TOBI_SKINS[i - 7].n, i - 7, ((i - 8) % 5) + 1
end
local function applyAppearance()
    app:cancel("imageFallback")
    local currentName, embedded, fallback = skinData(prefs.skin)
    local src = prefs.custom
    if not src and embedded then
        src = localImage("tobi_v62_skin_" .. embedded .. ".jpg", TOBI_SKINS[embedded].d)
    end
    if prefs.skin == 0 and not src then
        icon.Image = localImage("tobi_v62_logo.png", EMB_IMG) or ""
        wall.Image = ""
    else
        src = src or skinPreviewIds[fallback]
        icon.Image = src
        wall.Image = src
    end
    icon.Visible = icon.Image ~= ""
    toggle.Text = icon.Visible and "" or "T"
    D.accent = (prefs.skin == 7) and rgb(80, 60, 167) or rgb(190, 26, 55)
    toggle.BackgroundColor3 = D.accent
    header.BackgroundColor3 = (prefs.skin == 7) and rgb(28, 22, 70) or rgb(49, 19, 30)
    caption.Text = prefs.title
    D.text = Color3.fromHex(prefs.text)
    caption.TextColor3 = D.text
    app.skinName = prefs.custom and "Imagem por ID" or currentName
    if embedded and not hasImages then
        app.skinName = currentName .. " · alternativa Roblox"
    end
    app:later("checkImage", 7, function()
        if icon.Visible and not icon.IsLoaded then
            local numeric = icon.Image:match("^rbxassetid://(%d+)$")
            if numeric then
                local thumb = "rbxthumb://type=Asset&id=" .. numeric .. "&w=420&h=420"
                icon.Image = thumb
                if not wall.IsLoaded then
                    wall.Image = thumb
                end
            end
            app:later("imageFallback", 4, function()
                if icon.Visible and not icon.IsLoaded then
                    icon.Visible = false
                    toggle.Text = "T"
                    if not wall.IsLoaded then
                        wall.Image = ""
                    end
                    app:notify("Imagem indisponível. Mantive o botão com a letra T.")
                end
            end)
        end
    end)
end
local function changeSkin(i, id)
    prefs.skin = i
    prefs.custom = id
    app:save()
    applyAppearance()
end

function app:reset()
    self.quiet = true
    endVisual()
    resetCamera(false)
    resetPlayer()
    resetScene()
    setAura(nil)
    setLite(false)
    quietAudio(false)
    for _, k in ipairs(statKeys) do
        self.state[k] = false
    end
    setMonitor()
    self.quiet = false
end
function app:close(fromDestroy)
    if not self.alive then
        return
    end
    self.alive = false
    self:disconnect(self.wires)
    self:disconnect(self.pageWires)
    for key in pairs(self.timers) do
        self:cancel(key)
    end
    if self.chat then
        self.chat.generation += 1
    end
    guard(function()
        self:reset()
    end)
    self:save()
    if not fromDestroy and root.Parent then
        root:Destroy()
    end
end
app:wire(closeEvent.Event, function()
    app:close()
end)
app:wire(root.Destroying, function()
    app:close(true)
end)

-- Um registro único atende ao menu, à pesquisa, às abas criadas e aos favoritos.
local tabs = {
    "Início",
    "Busca",
    "Meus Scripts",
    "Favoritos",
    "Player",
    "Visual",
    "Skins",
    "Câmera",
    "Anti-Lag",
    "Monitor",
    "TOBI AI",
    "Minhas Abas",
    "Perfis",
    "Config",
}
local navButtons = {}
local function add(id, section, name, callback, active, info)
    assert(not app.index[id], "ID duplicado: " .. id)
    local item = { id = id, section = section, name = name, callback = callback, active = active, info = info }
    item.query = fold(name .. " " .. section .. " " .. (info or ""))
    app.index[id] = item
    table.insert(app.entries, item)
end
local function isOn(field)
    return function()
        return app.state[field] == true
    end
end
local function panel(tab)
    return function()
        app:go(tab)
    end
end
local function switchAura(style)
    if app.state.aura == style then
        setAura(nil)
    else
        setAura(style)
    end
end
local function stopAll()
    app:reset()
    app:notify("Efeitos e indicadores locais desligados.")
end
add("aura", "Meus Scripts", "Aura", function()
    switchAura("Aura")
end, function()
    return app.state.aura == "Aura"
end, "Contorno rubi local")
add("ninja", "Meus Scripts", "Ninja", function()
    switchAura("Ninja")
end, function()
    return app.state.aura == "Ninja"
end, "Contorno azul local")
add("laser", "Meus Scripts", "Laser Gun Visual · 60 s", startVisual, function()
    return visual.enabled
end, "Renovar efeito só no seu avatar")
add("visible", "Meus Scripts", "Restaurar aparência", endVisual)
add("c00l", "Meus Scripts", "c00lgui · câmera", panel("c00lgui"))
add("r6", "Meus Scripts", "Prévia R6", panel("Prévia R6"), nil, "Modelo isolado em uma janela")
add("calc", "Meus Scripts", "Calculadora", panel("Calculadora"))
add("sub", "Meus Scripts", "TOBI SUB", panel("TOBI AI"), nil, "Mensagens de texto")
add("info", "Player", "Informações do personagem", panel("Meu perfil"))
add("seat", "Player", "Sentar ou levantar", function()
    local h = app:hum()
    if h then
        change(h, "Sit", not h.Sit)
    end
end, function()
    local h = app:hum()
    return h and h.Sit
end)
add("resetplayer", "Player", "Restaurar movimento", resetPlayer)
add("focus", "Câmera", "Restaurar câmera", function()
    resetCamera(true)
end)
add("free", "Câmera", "Câmera livre", startCamera, function()
    return cameraMode.free
end, "Controles de toque e teclado")
add("watch", "Câmera", "Espectar jogador", panel("Espectar"), function()
    return cameraMode.player ~= nil
end)
add("classic", "Câmera", "Visão padrão", function()
    resetCamera(true)
    change(me, "CameraMode", Enum.CameraMode.Classic)
end)
add("first", "Câmera", "Primeira pessoa", function()
    resetCamera(true)
    change(me, "CameraMode", Enum.CameraMode.LockFirstPerson)
end)
add("fov70", "Câmera", "FOV 70", function()
    setFov(70)
end)
add("fov90", "Câmera", "FOV 90", function()
    setFov(90)
end)
add("skins", "Visual", "Galeria de skins", panel("Skins"))
for _, pair in ipairs({ { "Manhã", 8 }, { "Meio-dia", 12 }, { "Entardecer", 17.5 }, { "Noite", 0 } }) do
    local at = pair[2]
    add("time" .. at, "Visual", "Horário · " .. pair[1], function()
        change(Lighting, "ClockTime", at)
    end)
end
add("mist", "Visual", "Reduzir neblina", function()
    change(Lighting, "FogEnd", 100000)
end)
add("backlight", "Visual", "Restaurar ambiente", resetScene)
add("lite", "Anti-Lag", "Modo leve", function()
    setLite(not app.state.lite)
end, isOn("lite"), "Partículas, luzes e sombras")
add("silent", "Anti-Lag", "Silenciar ambiente", function()
    quietAudio(not app.state.quiet)
end, isOn("quiet"))
add("normal", "Anti-Lag", "Restaurar efeitos e som", function()
    setLite(false)
    quietAudio(false)
end)
for i, k in ipairs(statKeys) do
    local title = ({ "Mostrar FPS", "Mostrar ping", "Mostrar coordenadas", "Mostrar relógio" })[i]
    add(k, "Monitor", title, function()
        app.state[k] = not app.state[k]
        setMonitor()
    end, isOn(k))
end
add("nomonitor", "Monitor", "Ocultar indicadores", function()
    for _, k in ipairs(statKeys) do
        app.state[k] = false
    end
    setMonitor()
end)
add("profiles", "Config", "Perfis de aparência", panel("Perfis"))
add("home", "Config", "Centralizar o menu", function()
    app.moved = false
    app:layout()
end)
add("off", "Config", "Desativar todas as funções", stopAll)
add("close", "Config", "Fechar TOBI HUB", function()
    app:close()
end)

local function groupFor(tab)
    local index = tonumber(tab:match("^grupo(%d+)$") or "")
    return index and prefs.groups[index]
end
function app:go(where)
    self.active = where
    self.filter = ""
    self.changing = true
    search.Text = ""
    self.changing = false
    self:cancel("filter")
    self:layout()
    self:render(true)
end
function app:rebuildNav()
    for _, btn in pairs(navButtons) do
        btn:Destroy()
    end
    table.clear(navButtons)
    local count = 0
    local function make(tab, title)
        count += 1
        local chars = utf8.len(title) or #title
        local btn = button(nav, title, offset(math.clamp(chars * 9 + 28, 83, 226), 39), offset(0, 0), function()
            self:go(tab)
        end)
        btn.LayoutOrder = count
        navButtons[tab] = btn
    end
    for _, tab in ipairs(tabs) do
        make(tab, tab)
    end
    for i, g in ipairs(prefs.groups) do
        make("grupo" .. i, g.name)
    end
end
function app:card(item, group, editing)
    local active = item.active and item.active()
    local fav = prefs.favorites[item.id] == true
    local row = self:row(item.info and 67 or 50, true)
    local top = button(row, "", pos(1, -56, 1, -4), offset(2, 2), function()
        if editing then
            group.items[item.id] = not group.items[item.id] or nil
            self:save()
        else
            local before = self.pageId
            local ok = guard(item.callback)
            if not ok then
                self:notify("Ação indisponível neste momento.")
            end
            if not self.alive or not win.Visible or self.pageId ~= before then
                return
            end
        end
        self:render()
    end, D.card)
    top.Name = item.id
    local prefix = editing and (group.items[item.id] and "✓  " or "+  ") or ""
    local name = label(
        top,
        prefix .. item.name,
        pos(1, item.active and not editing and -76 or -16, 0, 23),
        offset(10, item.info and 8 or 11),
        14,
        D.text,
        bold
    )
    name.TextTruncate = Enum.TextTruncate.AtEnd
    if item.active and not editing then
        local stateLabel = label(
            top,
            active and "ON" or "OFF",
            offset(45, 25),
            pos(1, -49, 0.5, -12),
            12,
            active and D.rose or D.muted,
            bold
        )
        stateLabel.TextXAlignment = Enum.TextXAlignment.Center
    end
    if item.info then
        label(top, item.info, pos(1, -17, 0, 19), offset(10, 34), 12, D.muted)
    end
    local star = button(row, fav and "★" or "☆", offset(42, 42), pos(1, -47, 0.5, -21), function()
        prefs.favorites[item.id] = not prefs.favorites[item.id] or nil
        local saved = self:save()
        self:render()
        if not saved then
            app:notify("Alteração mantida só no painel aberto.")
        end
    end, fav and D.accent or D.soft)
    star.Name = "Favorito_" .. item.id
    star.TextSize = 21
end
function app:results(section, filter, group, editing)
    local query = fold(filter)
    local count = 0
    for _, item in ipairs(self.entries) do
        local relevant = (
            section == "Busca"
            or section == item.section
            or (section == "Favoritos" and prefs.favorites[item.id])
            or (group and (editing or group.items[item.id]))
        )
        if relevant and (query == "" or item.query:find(query, 1, true)) then
            self:card(item, group, editing)
            count += 1
        end
    end
    if count == 0 then
        self:note(
            section == "Favoritos" and "Toque na estrela do recurso para colocá-lo aqui."
                or "Nenhum recurso encontrado. Você pode limpar a pesquisa ou mudar de aba."
        )
    end
end

local pages = {}
pages["Início"] = function()
    app:note(
        "Toque em uma função para abrir. A estrela salva um atalho. Arraste pela barra superior ou use o botão de minimizar.",
        "TOBI HUB   /   V62"
    )
    app:pair("Meus Scripts", panel("Meus Scripts"), "Favoritos", panel("Favoritos"))
    app:pair("Câmera", panel("Câmera"), "Monitor", panel("Monitor"))
    app:pair("Skins", panel("Skins"), "Configurar", panel("Config"))
    app:action("Restaurar todas as alterações locais", function()
        stopAll()
        app:render()
    end, true)
    app:note(
        "Edição local. Os recursos ficam no próprio arquivo. Sem carregadores externos, comandos públicos ou coleta de identificadores.",
        "O que mudou"
    )
end
pages["Meus Scripts"] = function()
    app:note(
        "Estas versões locais dos módulos usam a mesma janela. O botão de fechar encerra também os efeitos."
    )
    app:results("Meus Scripts")
end
pages["Favoritos"] = function()
    app:note(
        "Cada estrela pertence a uma função. "
            .. (
                app.diskSaved and "Preferências salvas em arquivo."
                or "Preferências mantidas na sessão atual."
            )
    )
    app:results("Favoritos", app.filter)
end
pages["Player"] = function()
    local h = app:hum()
    if not h then
        app:note("Aguardando o personagem.")
    else
        app:slider("Caminhada", 0, 32, 1, h.WalkSpeed, function(v)
            change(app:hum(), "WalkSpeed", v)
        end)
        if h.UseJumpPower then
            app:slider("Força do pulo", 0, 80, 1, h.JumpPower, function(v)
                change(app:hum(), "JumpPower", v)
            end)
        else
            app:slider("Altura do pulo", 0, 16, 1, h.JumpHeight, function(v)
                change(app:hum(), "JumpHeight", v)
            end)
        end
    end
    app:results("Player")
end
pages["Meu perfil"] = function()
    local h = app:hum()
    app:note(
        me.DisplayName
            .. "   @"
            .. me.Name
            .. "\n"
            .. (h and ("Vida  " .. math.ceil(h.Health) .. " / " .. math.ceil(h.MaxHealth)) or "Aguardando personagem")
            .. "\nJogadores  "
            .. #Players:GetPlayers(),
        "Sessão"
    )
    app:pair("Atualizar", panel("Meu perfil"), "Voltar", panel("Player"))
end
pages["Câmera"] = function()
    local cam = workspace.CurrentCamera
    if cam then
        app:slider("Campo de visão", 40, 100, 1, cam.FieldOfView, setFov)
    end
    app:results("Câmera")
end
pages["c00lgui"] = function()
    app:note(
        "Ajustes visuais do jogador. A câmera normal encerra o modo livre e a mudança de alvo.",
        "c00lgui  /  V62"
    )
    app:pair(
        "FOV 60",
        function()
            setFov(60)
        end,
        "FOV 80",
        function()
            setFov(80)
        end
    )
    app:pair(
        "FOV 90",
        function()
            setFov(90)
        end,
        "FOV 100",
        function()
            setFov(100)
        end
    )
    app:card(app.index.free)
    app:card(app.index.focus)
    app:action("Voltar a Meus Scripts", panel("Meus Scripts"))
end
pages["Espectar"] = function()
    app:action("Voltar ao meu personagem", function()
        resetCamera(true)
        app:go("Câmera")
    end, true)
    app:note("Toque no nome novamente para sair. A câmera também volta quando o jogador sai.")
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then
            app:action(p.DisplayName .. "   @" .. p.Name, function()
                spectate(p)
                app:render()
            end, cameraMode.player == p)
        end
    end
    app:action("Atualizar lista", panel("Espectar"))
end
pages["Visual"] = function()
    app:slider("Brilho", 0, 6, 1, Lighting.Brightness, function(v)
        change(Lighting, "Brightness", v)
    end)
    app:slider("Hora local", 0, 23, 1, Lighting.ClockTime, function(v)
        change(Lighting, "ClockTime", v)
    end)
    app:results("Visual")
end
pages["Skins"] = function()
    app:note(
        "Toque numa skin para trocar o fundo e o botão. "
            .. (
                hasImages and "As imagens locais são carregadas sob demanda."
                or "Sem arquivos locais, as imagens extras usam uma das cinco prévias Roblox."
            ),
        "Atual  /  " .. app.skinName
    )
    app:field("ID de imagem do Roblox", "Aplicar", function(text)
        local id = assetId(text)
        if not id then
            return app:notify("Digite um ID numérico de imagem.")
        end
        changeSkin(0, id)
        app:render()
    end)
    app:action("Restaurar aparência do painel", function()
        changeSkin(0)
        app:render()
    end)
    for i = 1, 20 do
        local name, embedded, fallback = skinData(i)
        local title = i <= 5 and name or (i .. "  /  " .. name)
        local row = app:row(54, true)
        local choose = button(row, "", pos(1, 0, 1, 0), offset(0, 0), function()
            changeSkin(i)
            app:render()
        end, (prefs.skin == i and not prefs.custom) and D.accent or D.card)
        choose.Name = "Skin" .. i
        local preview = skinPreviewIds[fallback]
        if embedded then
            preview = skinCache["tobi_v62_skin_" .. embedded .. ".jpg"]
        end
        if preview then
            round(
                new("ImageLabel", choose, {
                    Size = offset(42, 42),
                    Position = offset(6, 6),
                    Image = preview,
                    BackgroundColor3 = D.soft,
                    ScaleType = Enum.ScaleType.Crop,
                }),
                9
            )
        else
            local badge = round(label(choose, tostring(i), offset(42, 42), offset(6, 6), 15, D.text, bold), 9)
            badge.TextXAlignment = Enum.TextXAlignment.Center
            badge.BackgroundTransparency = 0
            badge.BackgroundColor3 = Color3.fromHSV((i * 0.082) % 1, 0.65, 0.54)
        end
        label(choose, title, pos(1, -68, 1, 0), offset(59, 0), 14, D.text, bold)
    end
end
pages["Anti-Lag"] = function()
    app:note(
        "O modo leve faz uma única varredura inicial e acompanha apenas novos objetos. Ao sair, ele devolve luzes, partículas e volumes aos valores anteriores."
    )
    app:results("Anti-Lag")
end
pages["Monitor"] = function()
    app:note("Arraste o indicador para mudar sua posição. Os dados ficam no aparelho.")
    app:results("Monitor")
end
pages["Perfis"] = function()
    app:note(
        "Cada perfil guarda o tamanho, a cor do texto, a skin, o título, os favoritos e as suas abas. Carregar um perfil não ativa efeitos no jogo."
    )
    for i = 1, 3 do
        local key = tostring(i)
        local profile = prefs.profiles[key]
        app:note(
            profile and (profile.title .. "   /   " .. profile.scale .. "%") or "Espaço disponível",
            "Perfil " .. key
        )
        local function saveSlot()
            if profile and app.pendingSave ~= key then
                app.pendingSave = key
                app:later("slot", 3, function()
                    app.pendingSave = nil
                end)
                return app:notify("Toque outra vez em até 3 s para substituir esse perfil.")
            end
            app.pendingSave = nil
            prefs.profiles[key] = cleanSettings(prefs, true)
            local ok = app:save()
            app:render()
            app:notify(
                ok and (app.diskSaved and "Perfil salvo em arquivo." or "Perfil salvo nesta sessão.")
                    or "Perfil mantido só no painel."
            )
        end
        local function loadSlot()
            local slots = prefs.profiles
            prefs = cleanSettings(profile, true)
            prefs.profiles = slots
            app.editGroup = nil
            app.pendingSave = nil
            app:save()
            applyAppearance()
            app:layout()
            app:rebuildNav()
            app:render()
            app:notify("Perfil " .. key .. " carregado.")
        end
        if profile then
            app:pair("Substituir", saveSlot, "Carregar " .. key, loadSlot)
        else
            app:action("Salvar perfil " .. key, saveSlot)
        end
    end
end
pages["Config"] = function()
    app:field("Nome do painel", "Salvar", function(txt)
        prefs.title = shorten(txt, 22)
        if prefs.title == "" then
            prefs.title = "TOBI HUB"
        end
        caption.Text = prefs.title
        app:save()
    end, prefs.title)
    app:slider("Tamanho (%)", 80, 120, 5, prefs.scale, function(v)
        prefs.scale = v
        app:layout()
        app:later("config", 0.4, function()
            app:save()
        end)
    end)
    local function textColor(hex)
        prefs.text = hex
        D.text = Color3.fromHex(hex)
        caption.TextColor3 = D.text
        app:save()
        app:rebuildNav()
        app:render()
    end
    app:pair(
        "Texto claro",
        function()
            textColor("FFF3F5")
        end,
        "Texto vermelho",
        function()
            textColor("FF8497")
        end
    )
    app:field("Cor HEX · exemplo FFCCAA", "Aplicar", function(txt)
        txt = txt:gsub("^#", "")
        if not txt:match("^%x%x%x%x%x%x$") then
            return app:notify("Use seis dígitos hexadecimais.")
        end
        local color = Color3.fromHex(txt)
        if color.R * 0.21 + color.G * 0.72 + color.B * 0.07 < 0.48 then
            return app:notify("Escolha uma cor mais clara para o fundo escuro.")
        end
        textColor(txt)
    end)
    app:results("Config")
    app:note(
        "Versão local 62   •   "
            .. #app.entries
            .. " atalhos no catálogo.\n"
            .. (app.diskSaved and "Configuração em arquivo local." or "Configuração nesta sessão.")
    )
end
pages["Minhas Abas"] = function()
    app:note("Crie uma aba e escolha quais funções aparecem nela. As estrelas de Favoritos ficam separadas.")
    app:field("Nome da nova aba", "Criar", function(text)
        local n = shorten(text, 20)
        if n == "" or #prefs.groups >= 12 then
            return app:notify("Use um nome válido. Limite de 12 abas.")
        end
        for _, t in ipairs(tabs) do
            if fold(n) == fold(t) then
                return app:notify("Esse nome já existe.")
            end
        end
        for _, t in ipairs(prefs.groups) do
            if fold(n) == fold(t.name) then
                return app:notify("Esse nome já existe.")
            end
        end
        table.insert(prefs.groups, { name = n, items = {} })
        app:save()
        app:rebuildNav()
        app.editGroup = "grupo" .. #prefs.groups
        app:go(app.editGroup)
    end)
    for i, g in ipairs(prefs.groups) do
        app:action(g.name, function()
            app:go("grupo" .. i)
        end)
    end
end
local function customView(group)
    local editing = app.editGroup == app.active
    app:action(editing and "Concluir seleção" or "Escolher funções", function()
        app.editGroup = not editing and app.active or nil
        app:render(true)
    end, true)
    if editing then
        app:note("Toque no nome para adicionar ou remover um atalho. Uma marca indica os itens escolhidos.")
        app:action("Excluir esta aba", function()
            if app.deleteConfirm ~= group then
                app.deleteConfirm = group
                app:later("deleteConfirm", 3, function()
                    app.deleteConfirm = nil
                end)
                return app:notify("Toque outra vez em até 3 s para confirmar.")
            end
            local i = table.find(prefs.groups, group)
            if i then
                table.remove(prefs.groups, i)
            end
            app.editGroup = nil
            app.deleteConfirm = nil
            app:save()
            app:rebuildNav()
            app:go("Minhas Abas")
        end)
    end
    app:results(app.active, app.filter, group, editing)
end

local function evaluate(str: string)
    local pos = 1
    local exprF
    local function peek()
        return str:sub(pos, pos)
    end
    local function factor()
        local c = peek()
        if c == "-" then
            pos += 1
            return -factor()
        end
        if c == "(" then
            pos += 1
            local v = exprF()
            if peek() ~= ")" then
                error("p")
            end
            pos += 1
            return v
        end
        local num = str:sub(pos):match("^%d+%.?%d*") or str:sub(pos):match("^%.%d+")
        if not num then
            error("n")
        end
        pos += #num
        return tonumber(num)
    end
    local function term()
        local v = factor()
        while true do
            local c = peek()
            if c == "*" then
                pos += 1
                v = v * factor()
            elseif c == "/" then
                pos += 1
                local d = factor()
                if d == 0 then
                    error("z")
                end
                v = v / d
            else
                break
            end
        end
        return v
    end
    exprF = function()
        local v = term()
        while true do
            local c = peek()
            if c == "+" then
                pos += 1
                v = v + term()
            elseif c == "-" then
                pos += 1
                v = v - term()
            else
                break
            end
        end
        return v
    end
    local v = exprF()
    if pos <= #str then
        error("x")
    end
    return v
end

pages["Calculadora"] = function()
    local expr = ""
    local fresh = false
    local display = app:note("0", "Calculadora")
    local function press(k)
        if fresh and k:match("^[%d%.%(]$") then
            expr = ""
        end
        fresh = false
        if k == "C" then
            expr = ""
        elseif k == "DEL" then
            expr = expr:sub(1, -2)
        elseif k == "=" then
            if expr == "" then
                return
            end
            local ok, value = pcall(evaluate, expr)
            if not ok or not value or value ~= value or math.abs(value) == math.huge then
                display.Text = "Expressão inválida"
                expr = ""
                return
            end
            expr = string.format("%.8f", value):gsub("0+$", ""):gsub("%.$", "")
            fresh = true
        elseif #expr < 72 then
            expr = expr .. k
        end
        display.Text = expr ~= "" and expr or "0"
    end
    for _, row in ipairs({
        { "C", "DEL", "(", ")" },
        { "7", "8", "9", "/" },
        { "4", "5", "6", "*" },
        { "1", "2", "3", "-" },
        { "0", ".", "=", "+" },
    }) do
        local f = app:row(44)
        for j, k in ipairs(row) do
            button(f, k, pos(0.25, -4, 1, 0), pos((j - 1) * 0.25, 0, 0, 0), function()
                press(k)
            end, k == "=" and D.accent or D.card)
        end
    end
    app:action("Voltar", panel("Meus Scripts"))
end
pages["Prévia R6"] = function()
    local here = app.pageId
    local row = app:row(236, true)
    local viewport = new("ViewportFrame", row, {
        Size = pos(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Ambient = rgb(214, 205, 201),
        LightColor = rgb(255, 234, 222),
    })
    local world = new("WorldModel", viewport)
    local cam = new(
        "Camera",
        viewport,
        { FieldOfView = 36, CFrame = CFrame.lookAt(Vector3.new(3, 1, -10), Vector3.zero) }
    )
    viewport.CurrentCamera = cam
    local status = app:note("Montando a prévia…", "R6  /  somente visual")
    app:action("Voltar", panel("Meus Scripts"))
    task.spawn(function()
        local ok, model = pcall(function()
            local h = app:hum()
            if not h then
                return nil
            end
            return Players:CreateHumanoidModelFromDescriptionAsync(
                h:GetAppliedDescription(),
                Enum.HumanoidRigType.R6
            )
        end)
        if not app.alive or app.pageId ~= here or not world.Parent then
            if ok and model then
                model:Destroy()
            end
            return
        end
        if not ok or not model then
            status.Text =
                "O avatar não pôde ser carregado agora. Tente outra vez após o personagem aparecer."
            return
        end
        model.Parent = world
        model:PivotTo(CFrame.new())
        status.Text = "Esta prévia não altera seu personagem nem a câmera do jogo."
    end)
end

-- O envio é manual. Nenhuma resposta é interpretada como código.
local requestText = request
    or http_request
    or (type(syn) == "table" and syn.request)
    or (type(http) == "table" and http.request)
local chat = { generation = 0, busy = false, question = "", answer = "", context = nil }
app.chat = chat
local function ask(text)
    if chat.busy or text == "" then
        return
    end
    local question = shorten(text, 1600)
    if question ~= text then
        return app:notify("Use até 1.600 caracteres.")
    end
    if type(requestText) ~= "function" then
        return app:notify("Este ambiente não permite o envio de mensagens.")
    end
    chat.generation += 1
    local current = chat.generation
    chat.busy = true
    chat.draft = ""
    chat.question = question
    chat.answer = "Aguardando resposta…"
    app:render()
    local function finish(response, context)
        if not app.alive or current ~= chat.generation or not chat.busy then
            return
        end
        app:cancel("ai")
        chat.busy = false
        chat.answer = response
        chat.context = context or chat.context
        if app.active == "TOBI AI" and app.filter == "" then
            app:render()
        end
    end
    app:later("ai", 30, function()
        finish("O serviço não respondeu em 30 segundos.")
    end)
    task.spawn(function()
        local ok, reply, context = pcall(function()
            local payload = { message = question, previousInteractionId = chat.context }
            local response = requestText({
                Url = AI_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = JSON:JSONEncode(payload),
            })
            local code = tonumber(response.StatusCode or response.Status)
            if not code or code < 200 or code >= 300 then
                return "Resposta HTTP inválida. Tente novamente depois."
            end
            local raw = response.Body or response.body
            if type(raw) ~= "string" or #raw > 240000 then
                return "Resposta inválida ou muito longa."
            end
            local data = JSON:JSONDecode(raw)
            local answer = data.text or data.reply or data.response or data.answer or data.output or data.error
            if type(answer) ~= "string" or trim(answer) == "" then
                return "O serviço não devolveu texto."
            end
            return shorten(answer, 12000), type(data.interactionId) == "string" and data.interactionId or nil
        end)
        finish(ok and reply or "Falha ao conectar ao serviço de IA.", context)
    end)
end
pages["TOBI AI"] = function()
    app:note(
        "Enviar encaminha a mensagem e o contexto da conversa a tobiai.bruxokamado.workers.dev. Evite dados pessoais. A resposta é exibida apenas como texto.",
        "TOBI AI  /  SUB"
    )
    if type(requestText) ~= "function" then
        app:note("O envio está indisponível neste ambiente. Os demais recursos continuam locais.")
        return
    end
    if not chat.busy then
        local box = app:field("Sua mensagem", "Enviar", ask, chat.draft or "")
        box:GetPropertyChangedSignal("Text"):Connect(function()
            chat.draft = box.Text
        end)
    end
    app:action(chat.busy and "Cancelar pedido" or "Limpar conversa", function()
        chat.generation += 1
        chat.busy = false
        chat.draft = ""
        chat.question = ""
        chat.answer = ""
        chat.context = nil
        app:cancel("ai")
        app:render(true)
    end)
    if chat.question ~= "" then
        app:note(chat.question, "Você")
    end
    if chat.answer ~= "" then
        app:note(chat.answer, "TOBI AI")
    end
end

local function searchView()
    local query = fold(app.filter)
    if query == "" then
        app:note(
            "Busque pelo nome ou pela categoria. Toque no item desejado ou salve-o pela estrela.",
            "Catálogo  /  " .. #app.entries .. " funções"
        )
    else
        for _, tab in ipairs(tabs) do
            if tab ~= "Busca" and fold(tab):find(query, 1, true) then
                app:action("Abrir aba  /  " .. tab, panel(tab), true)
            end
        end
        for i, g in ipairs(prefs.groups) do
            if fold(g.name):find(query, 1, true) then
                app:action("Abrir  /  " .. g.name, panel("grupo" .. i), true)
            end
        end
    end
    app:results("Busca", query)
end
function app:render(reset)
    if not self.alive then
        return
    end
    self.pageId += 1
    self:disconnect(self.pageWires)
    local scroll = list.CanvasPosition
    for _, x in ipairs(list:GetChildren()) do
        if x:IsA("GuiObject") then
            x:Destroy()
        end
    end
    self.order = 0
    local group = groupFor(self.active)
    local name = group and group.name or self.active
    local searched = self.filter ~= "" and self.active ~= "Favoritos"
    local highlight = searched and "Busca" or self.active
    sub.Text = "V62   /   " .. (searched and "Busca" or name)
    for k, b in pairs(navButtons) do
        b.BackgroundColor3 = k == highlight and D.accent or D.soft
    end
    if searched or self.active == "Busca" then
        searchView()
    elseif group then
        customView(group)
    elseif pages[self.active] then
        pages[self.active]()
    else
        self:results(self.active)
    end
    local pageId = self.pageId
    task.defer(function()
        if not self.alive or pageId ~= self.pageId then
            return
        end
        list.CanvasPosition = reset and Vector2.zero or scroll
        local b = navButtons[highlight]
        if b then
            local left = b.AbsolutePosition.X - nav.AbsolutePosition.X
            local right = left + b.AbsoluteSize.X
            local dx = left < 0 and left or math.max(0, right - nav.AbsoluteSize.X)
            nav.CanvasPosition = Vector2.new(math.max(0, nav.CanvasPosition.X + dx), 0)
        end
    end)
end
app:wire(search:GetPropertyChangedSignal("Text"), function()
    if app.changing then
        return
    end
    app.filter = trim(search.Text)
    app:later("filter", 0.12, function()
        app:render(true)
    end)
end)
app:wire(me.CharacterAdded, function()
    app:later("respawn", 0.7, function()
        if app.active == "Player" or app.active == "Meu perfil" then
            app:render()
        end
    end)
end)
app:wire(Input.InputBegan, function(i, consumed)
    if consumed or Input:GetFocusedTextBox() then
        return
    end
    if i.KeyCode == Enum.KeyCode.RightShift then
        if cameraMode.free then
            resetCamera(true)
        end
        app:open(not win.Visible)
        app:render()
    end
end)
applyAppearance()
app:save()
app:rebuildNav()
app:go("Início")

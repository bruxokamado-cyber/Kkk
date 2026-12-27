-- TOBI Music | Luau • player local para celular e PC
-- Pesquisar > Baixar > Música > Ouvir
-- Baixar pré-carrega pelo Roblox. O JSON guarda a lista, sem copiar arquivos de áudio.
-- O único arquivo usado é TOBI_Music_v1.json na pasta de trabalho do executor.
-- Sem chave, script remoto ou servidor próprio.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
local Assets = game:GetService("AssetService")
local Marketplace = game:GetService("MarketplaceService")
local Content = game:GetService("ContentProvider")
local player = Players.LocalPlayer
assert(player, "Abra o player no cliente do Roblox.")
local playerGui = player:WaitForChild("PlayerGui")
local NAME, FILE = "TobiMusic_Local_v1", "TOBI_Music_v1.json"

-- Executar de novo reabre a janela já existente, sem tocar duas faixas.
local old = playerGui:FindFirstChild(NAME)
if old then
    local open = old:FindFirstChild("Reabrir")
    if open and open:IsA("BindableEvent") then open:Fire() return end
    old:Destroy()
end

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function clean(s, fallback)
    if type(s) ~= "string" then return fallback end
    s = trim(s:gsub("%c", " "))
    if s == "" or #s > 512 or not utf8.len(s) then return fallback end
    return s
end

local function idText(value)
    if type(value) == "number" and value > 0 and value % 1 == 0 then
        value = string.format("%.0f", value)
    end
    if type(value) ~= "string" or not value:match("^%d+$") then return nil end
    value = value:gsub("^0+", "")
    if #value < 1 or #value > 16 or tonumber(value) > 9007199254740991 then return nil end
    return value
end

local function track(id, title, artist, duration)
    id = idText(id)
    if not id then return nil end
    local seconds = tonumber(duration) or 0
    if not (seconds >= 0 and seconds < 86400) then seconds = 0 end
    return {
        id = id, title = clean(title, "Áudio " .. id),
        artist = clean(artist, "Roblox"), duration = math.floor(seconds),
    }
end

local function clock(seconds)
    local v = math.max(0, math.floor(seconds or 0))
    return string.format("%d:%02d", math.floor(v / 60), v % 60)
end

-- A lista fica na memória mesmo se o executor não oferecer acesso a arquivos.
local library, saved = {}, {}
local disk = type(isfile) == "function" and type(readfile) == "function"
    and type(writefile) == "function"
if disk then
    disk = pcall(function()
        if not isfile(FILE) then return end
        local data = Http:JSONDecode(readfile(FILE))
        assert(type(data) == "table" and data.version == 1 and type(data.tracks) == "table")
        for _, row in ipairs(data.tracks) do
            if type(row) == "table" then
                local t = track(row.id, row.title, row.artist, row.duration)
                if t and not saved[t.id] then
                    table.insert(library, t)
                    saved[t.id] = t
                end
            end
        end
    end)
end

local function saveList()
    if not disk then return end
    disk = pcall(function()
        local json = Http:JSONEncode({version = 1, tracks = library})
        local result = writefile(FILE, json)
        assert(result ~= false and isfile(FILE) and readfile(FILE) == json)
    end)
end

-- Componentes da interface. As formas são nativas e não dependem de imagens.
local rgb, offset = Color3.fromRGB, UDim2.fromOffset
local BG, ROW, FIELD = rgb(17,17,23), rgb(29,29,38), rgb(43,43,55)
local RED, PINK, WHITE = rgb(194,26,62), rgb(255,86,114), rgb(250,249,253)
local SUB, MINT, WARN = rgb(188,188,205), rgb(100,231,181), rgb(255,177,124)
local W = 374
local function make(class, parent, props)
    local o = Instance.new(class)
    for k,v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function round(o, n)
    make("UICorner", o, {CornerRadius = UDim.new(0,n)})
    return o
end

local function frame(parent, x, y, w, h, color, radius)
    local o = make("Frame", parent, {
        Position = offset(x,y), Size = offset(w,h), BorderSizePixel = 0,
        BackgroundColor3 = color or BG, BackgroundTransparency = color and 0 or 1
    })
    if radius then round(o, radius) end
    return o
end

local function label(parent, str, x, y, w, h, size, color, bold)
    return make("TextLabel", parent, {
        Position = offset(x,y), Size = offset(w,h), BackgroundTransparency = 1,
        Text = str, TextSize = size, TextColor3 = color, RichText = false,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local function button(parent, str, x, y, w, h, bg, fg, size)
    return round(make("TextButton", parent, {
        Position = offset(x,y), Size = offset(w,h), Text = str,
        BackgroundColor3 = bg or BG, BackgroundTransparency = bg and 0 or 1,
        TextColor3 = fg or WHITE, TextSize = size or 15, BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, AutoButtonColor = true,
    }), 10)
end

local gui = make("ScreenGui", playerGui, {
    Name = NAME, ResetOnSpawn = false, DisplayOrder = 42,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local root = frame(gui,0,0,0,0)
root.Size = UDim2.fromScale(1,1)
local panel = frame(root,0,0,W,480,BG,19)
panel.Active = true
make("UIStroke", panel, {Color = rgb(72,62,77), Thickness = 1})
local scale = make("UIScale", panel, {Scale = 1})
local bar = frame(panel,0,0,W-96,48)
bar.Active = true
local bars = {}
for i,h in ipairs({9,18,26,14,21}) do
    bars[i] = frame(bar,13+i*5,24-h/2,3,h,PINK,2)
end
local brand = label(bar,"TOBI MUSIC",53,0,185,48,17,WHITE,true)
local minimize = button(panel,"−",W-92,3,42,42,nil,WHITE,24)
local close = button(panel,"×",W-48,3,42,42,nil,SUB,24)
local body = frame(panel,0,48,W,432)
local tabSearch = button(body,"Pesquisar",14,0,169,40,RED)
local tabMusic = button(body,"Música",191,0,169,40,ROW)
local searchBar = frame(body,14,50,346,43)
local box = round(make("TextBox",searchBar,{
    Size = offset(248,43), BackgroundColor3 = ROW, BorderSizePixel = 0,
    Font = Enum.Font.Gotham, TextSize = 15, TextColor3 = WHITE, Text = "",
    PlaceholderText = "Nome, estilo ou ID do Roblox", PlaceholderColor3 = SUB,
    ClearTextOnFocus = false, MultiLine = false, TextXAlignment = Enum.TextXAlignment.Left,
}),11)
make("UIPadding",box,{PaddingLeft = UDim.new(0,11),PaddingRight = UDim.new(0,8)})
local find = button(searchBar,"Buscar",256,0,90,43,FIELD)
local info = label(body,"",16,96,342,26,13,SUB,false)
local scroll = make("ScrollingFrame",body,{
    Position = offset(14,124), Size = offset(346,200), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = PINK,
    ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = offset(0,0),
    ClipsDescendants = true, Active = true,
})
local dock = frame(body,14,0,346,99,ROW,13)
local now = label(dock,"",12,5,211,23,15,WHITE,true)
local times = label(dock,"",224,5,110,23,13,SUB,false)
times.TextXAlignment = Enum.TextXAlignment.Right
local pause = button(dock,"Pausar",9,52,95,39,RED)
local stop = button(dock,"Parar",111,52,70,39,FIELD)
local volumeLabel = label(dock,"Vol. 40%",193,49,142,21,12,SUB,true)
volumeLabel.TextXAlignment = Enum.TextXAlignment.Center

local function slider(x,y,w,hitHeight)
    local hit = frame(dock,x,y,w,hitHeight)
    hit.Active = true
    local line = frame(hit,0,(hitHeight-4)/2,w,4,FIELD,2)
    local fill = frame(line,0,0,0,4,PINK,2)
    local knob = frame(line,0,2,12,12,WHITE,6)
    knob.AnchorPoint = Vector2.new(0.5,0.5)
    return hit,function(value)
        value = math.clamp(value,0,1)
        fill.Size = UDim2.new(value,0,0,4)
        knob.Position = UDim2.new(value,0,0.5,0)
    end
end
local seekHit, setSeek = slider(15,25,316,26)
local volHit, setVol = slider(200,65,127,30)

local alive, small, music = true, false, false
local height, volume = 480, 0.40
local active, sound, paused, pending = nil, nil, false, nil
local results, pages, seen, query = {}, nil, {}, ""
local searching, lastSearch, serial = false, -math.huge, 0
local confirm, alert, alertColor, msgSerial = nil, nil, nil, 0
local scrollY = { [false] = 0, [true] = 0 }
local globalConnections = {}
local function bind(signal, fn)
    table.insert(globalConnections, signal:Connect(fn))
end

local function status()
    if alert then
        info.Text,info.TextColor3 = alert,alertColor
        return
    end
    info.TextColor3 = SUB
    if music then
        local count = #library == 1 and "1 faixa" or (#library .. " faixas")
        info.Text = count .. (disk and "  •  Lista no aparelho" or "  •  Lista só nesta sessão")
    elseif searching then
        info.Text = "Pesquisando no Roblox…"
    elseif query == "" then
        info.Text = "Catálogo de músicas do Roblox"
    elseif #results == 0 then
        info.Text = "Nenhuma faixa. Tente outro nome ou ID."
    else
        info.Text = #results == 1 and "1 resultado" or (#results .. " resultados")
    end
end

local function message(text, color)
    msgSerial += 1
    local n = msgSerial
    alert, alertColor = text, color or MINT
    status()
    if text then
        task.delay(4,function()
            if alive and n == msgSerial then alert = nil status() end
        end)
    end
end

local render, search, choose, remove
local function layout()
    body.Size = offset(W,height-48)
    searchBar.Visible = not music
    info.Position = offset(16, music and 44 or 95)
    local top = music and 72 or 123
    local showDock = active ~= nil and (music or height >= 385)
    dock.Visible = showDock
    dock.Position = offset(14,height-48-110)
    scroll.Position = offset(14,top)
    scroll.Size = offset(346,height-48-top-(showDock and 119 or 12))
end

-- Se adapta à orientação do dispositivo e mantém a janela dentro da tela.
local fullPos, miniPos, drag = nil, nil, nil
local function move(x,y)
    local s = root.AbsoluteSize
    local k = scale.Scale
    local w,h = (small and 149 or W)*k,(small and 48 or height)*k
    x = math.clamp(x,4,math.max(4,s.X-w-4))
    y = math.clamp(y,4,math.max(4,s.Y-h-4))
    panel.Position = offset(math.round(x),math.round(y))
    if small then miniPos = panel.Position else fullPos = panel.Position end
end

local function resize()
    local s = root.AbsoluteSize
    if s.X < 1 or s.Y < 1 then return end
    drag = nil
    local k = math.clamp(math.min((s.X-14)/W,(s.Y-14)/320),0.1,1)
    scale.Scale = small and math.min(1,(s.X-8)/149) or k
    height = math.clamp(math.floor((s.Y-14)/k),320,505)
    local w,h = small and 149 or W,small and 48 or height
    panel.Size = offset(w,h)
    body.Visible,close.Visible = not small,not small
    bar.Size = offset(small and 103 or W-96,48)
    brand.Text = small and "TOBI" or "TOBI MUSIC"
    brand.Size = offset(small and 49 or 185,48)
    minimize.Text = small and "+" or "−"
    minimize.Position = offset(small and 103 or W-92,3)
    if small then
        move(miniPos and miniPos.X.Offset or s.X-w-8,miniPos and miniPos.Y.Offset or 10)
    else
        move(fullPos and fullPos.X.Offset or (s.X-w*k)/2,fullPos and fullPos.Y.Offset or (s.Y-h*k)/2)
    end
    layout()
end

local function setSmall(value)
    if box:IsFocused() then box:ReleaseFocus(false) end
    small = value
    resize()
end
minimize.Activated:Connect(function() setSmall(not small) end)
close.Activated:Connect(function() gui:Destroy() end)
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

local function pointer(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1
end

local function applyDrag(input)
    if not drag then return end
    local pos = input.Position
    if drag.obj == bar then
        move(drag.x+pos.X-drag.start.X,drag.y+pos.Y-drag.start.Y)
        return
    end
    local hit = drag.obj
    local v = math.clamp((pos.X-hit.AbsolutePosition.X)/math.max(1,hit.AbsoluteSize.X),0,1)
    if hit == volHit then
        volume = v
        if sound then sound.Volume = v end
        setVol(v)
        volumeLabel.Text = "Vol. " .. math.round(v*100) .. "%"
    elseif sound and sound.TimeLength > 0 then
        sound.TimePosition = v * math.max(0,sound.TimeLength-0.05)
        setSeek(v)
    end
end

for _,obj in ipairs({bar,seekHit,volHit}) do
    obj.InputBegan:Connect(function(input)
        if drag or not pointer(input) then return end
        drag = {obj=obj, input=input, start=input.Position, x=panel.Position.X.Offset, y=panel.Position.Y.Offset}
        applyDrag(input)
    end)
end
bind(UIS.InputChanged,function(input)
    if drag and (input == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement)) then applyDrag(input) end
end)
bind(UIS.InputEnded,function(input)
    if drag and (input == drag.input or (input.UserInputType == Enum.UserInputType.MouseButton1
        and drag.input.UserInputType == Enum.UserInputType.MouseButton1)) then drag = nil end
end)
bind(UIS.WindowFocusReleased,function() drag = nil end)
setVol(volume)

local function switch(toMusic, reset)
    scrollY[music] = scroll.CanvasPosition.Y
    music, confirm = toMusic,nil
    if reset then scrollY[music] = 0 end
    message(nil)
    render(scrollY[music])
end
tabSearch.Activated:Connect(function() switch(false) end)
tabMusic.Activated:Connect(function() switch(true) end)

-- Lista rolável com botões grandes. Ao voltar de Música, a busca é preservada.
local function drawRow(t,y)
    local current = active and active.id == t.id
    local busy = pending and pending.id == t.id
    local card = frame(scroll,0,y,339,62,current and rgb(52,28,40) or ROW,12)
    local width = music and 184 or 220
    label(card,t.title,12,6,width,25,16,WHITE,true)
    local duration = t.duration > 0 and (clock(t.duration) .. "  •  ") or ""
    label(card,duration .. t.artist,12,31,width,24,13,SUB,false)
    local text, bg, fg = "Baixar",RED,WHITE
    if busy then
        text,bg,fg = music and "Abrindo" or "Baixando",FIELD,SUB
    elseif music then
        text = current and (paused and "Retomar" or "Pausar") or "Ouvir"
    elseif saved[t.id] then
        text,bg,fg = "Salva",FIELD,MINT
    end
    local main = button(card,text,music and 201 or 235,10,music and 86 or 95,42,bg,fg,14)
    main.Activated:Connect(function() choose(t) end)
    if music then
        local ask = confirm == t.id
        local del = button(card,ask and "Sim" or "×",289,9,46,44,nil,ask and PINK or SUB,ask and 14 or 22)
        del.Activated:Connect(function() remove(t) end)
    end
end

render = function(target)
    target = target or scroll.CanvasPosition.Y
    tabSearch.BackgroundColor3 = music and ROW or RED
    tabMusic.BackgroundColor3 = music and RED or ROW
    find.Text = searching and "…" or "Buscar"
    layout()
    status()
    scroll:ClearAllChildren()
    local rows = music and library or results
    local y = 0
    for _,t in ipairs(rows) do
        drawRow(t,y)
        y += 69
    end
    if y == 0 then
        if music then
            label(scroll,"Sua lista está vazia",6,5,324,30,18,WHITE,true)
            label(scroll,"Toque em Baixar nos resultados da pesquisa.",6,35,331,26,14,SUB,false)
            button(scroll,"Pesquisar músicas",5,72,202,42,RED).Activated:Connect(function() switch(false) end)
            y = 122
        elseif searching then
            label(scroll,"Buscando músicas…",6,9,325,32,16,WHITE,true)
            y = 50
        else
            label(scroll,"Experimente um estilo",5,5,324,30,16,WHITE,true)
            for i,term in ipairs({"Lo-fi","Piano","Samba"}) do
                local chip = button(scroll,term,4+(i-1)*113,44,105,42,ROW,WHITE,15)
                chip.Activated:Connect(function() box.Text = term search(false) end)
            end
            label(scroll,"As faixas salvas ficam na aba Música.",5,96,335,28,14,SUB,false)
            y = 128
        end
    elseif not music and pages then
        local more = button(scroll,searching and "Buscando…" or "Mais resultados",0,y,339,43,FIELD)
        more.Activated:Connect(function() search(true) end)
        y += 50
    end
    scroll.CanvasSize = offset(0,y)
    scroll.CanvasPosition = Vector2.new(0,math.max(0,target))
    if active then
        now.Text = active.title
        pause.Text = paused and "Retomar" or "Pausar"
    end
end

-- Busca de metadados. Só são consultados os serviços nativos do Roblox.
local function fetch(term, nextPage)
    local rows, rest = {},nil
    local raw = term:lower():match("^rbxassetid://(%d+)$") or term:match("^(%d+)$")
    if raw then
        local id = idText(raw)
        if not id then error("BAD_AUDIO") end
        local ok, data = pcall(function()
            return Marketplace:GetProductInfoAsync(tonumber(id),Enum.InfoType.Asset)
        end)
        if not ok and tostring(data):find("not a valid member",1,true) then
            data = Marketplace:GetProductInfo(tonumber(id),Enum.InfoType.Asset)
        elseif not ok then
            error(data)
        end
        if tonumber(data.AssetTypeId) ~= Enum.AssetType.Audio.Value then error("BAD_AUDIO") end
        table.insert(rows,track(id,data.Name,data.Creator and data.Creator.Name,0))
    else
        local p = nextPage
        if p then
            p:AdvanceToNextPageAsync()
        else
            local params = Instance.new("AudioSearchParams")
            params.SearchKeyword = term
            params.AudioSubType = Enum.AudioSubType.Music
            params.MaxPageSize = 24
            local ok,result = pcall(function() return Assets:SearchAudioAsync(params) end)
            if not ok and tostring(result):find("not a valid member",1,true) then
                ok,result = pcall(function() return Assets:SearchAudio(params) end)
            end
            params:Destroy()
            if not ok then error(result) end
            p = result
        end
        for _,audio in ipairs(p:GetCurrentPage()) do
            local creator = audio.Creator
            local t = track(audio.Id or audio.AssetId,audio.Title or audio.Name,
                audio.Artist or (creator and creator.Name),audio.Duration)
            if t then table.insert(rows,t) end
        end
        if not p.IsFinished then rest = p end
    end
    return rows, rest
end

search = function(more)
    if searching then return end
    local term = more and query or trim(box.Text)
    if term == "" then message("Digite um nome, estilo ou ID.",WARN) return end
    if #term > 160 then message("Tente uma busca mais curta.",WARN) return end
    if more and not pages then return end
    if os.clock()-lastSearch < 1.25 then message("Espere um instante e tente de novo.",WARN) return end
    lastSearch = os.clock()
    serial += 1
    local token, nextPage = serial, more and pages or nil
    if not more then
        results,seen,pages,query = {},{},nil,term
        scrollY[false] = 0
    end
    searching = true
    message(nil)
    render(not more and 0 or nil)
    task.delay(16,function()
        if not alive or token ~= serial or not searching then return end
        serial += 1
        searching,pages = false,nil
        if not music then message("A pesquisa demorou. Tente de novo.",WARN) render() end
    end)
    task.spawn(function()
        local ok, rows, rest = pcall(fetch,term,nextPage)
        if not alive or token ~= serial then return end
        searching = false
        if ok then
            pages = rest
            for _,t in ipairs(rows) do
                if not seen[t.id] then
                    seen[t.id] = true
                    table.insert(results,t)
                end
            end
        elseif not music then
            local err = tostring(rows)
            local msg = "Busca indisponível. Tente um ID de áudio."
            if err:find("BAD_AUDIO",1,true) then msg = "Esse ID não é de áudio."
            elseif err:find("429",1,true) then msg = "Muitas buscas. Aguarde alguns segundos."
            elseif err:find("null",1,true) then msg = "Tente outra palavra."
            elseif term:match("^%d+$") then msg = "Não encontrei esse ID de áudio." end
            message(msg,WARN)
        end
        if not music then render() end
    end)
end
find.Activated:Connect(function() search(false) end)
box.FocusLost:Connect(function(enter) if enter then search(false) end end)

-- Até três faixas recentes ficam em memória para acelerar a primeira reprodução.
-- A faixa em reprodução é separada desse cache.
local cache = {}
local function take(id)
    for i,item in ipairs(cache) do
        if item.id == id then
            table.remove(cache,i)
            return item.sound
        end
    end
end

local function keep(id,s)
    table.insert(cache,1,{id=id,sound=s})
    if #cache > 3 then table.remove(cache).sound:Destroy() end
end

local function stopAudio()
    local oldSound = sound
    active,sound,paused = nil,nil,false
    if oldSound then oldSound:Stop() oldSound:Destroy() end
    setSeek(0)
end

local function togglePause()
    if not sound then return end
    if paused then sound:Resume() else sound:Pause() end
    paused = not paused
    render()
end

local function startAudio(t,s)
    stopAudio()
    active,sound,paused = t,s,false
    s.Volume = volume
    s.Looped = false
    s.Ended:Connect(function()
        if alive and sound == s then stopAudio() render() end
    end)
    times.Text = "0:00 / " .. clock(s.TimeLength)
    s:Play()
    render()
end

-- Só inclui uma faixa depois que o cliente confirma que conseguiu carregá-la.
local function prepare(t, download)
    if pending then message("Aguarde o carregamento da faixa.",WARN) return end
    local cached = take(t.id)
    if cached then
        if not download and cached.IsLoaded then startAudio(t,cached) return end
        cached:Destroy()
    end
    local s = make("Sound",gui,{Name="Faixa",Volume=0,Looped=false})
    local job = {id=t.id,sound=s}
    pending = job
    render()
    local loadedConnection
    local function finish(ok)
        if not alive or pending ~= job then return end
        pending = nil
        if loadedConnection then loadedConnection:Disconnect() end
        if not ok then
            s:Destroy()
            message("Áudio indisponível neste jogo. Tente outro.",WARN)
            render()
            return
        end
        if s.TimeLength > 0 then t.duration = math.floor(s.TimeLength) end
        if download then
            saved[t.id] = t
            table.insert(library,1,t)
            keep(t.id,s)
            scrollY[true] = 0
            saveList()
            if not alive then return end
            message(disk and "Salva em Música. Toque em Ouvir." or "Salva em Música só nesta sessão.",disk and MINT or WARN)
            render(music and 0 or nil)
        else
            startAudio(t,s)
        end
    end
    loadedConnection = s.Loaded:Connect(function() finish(true) end)
    s.SoundId = "rbxassetid://" .. t.id
    if s.IsLoaded then finish(true) return end
    task.delay(20,function()
        if alive and pending == job then finish(s.IsLoaded) end
    end)
    task.spawn(function()
        if not alive or pending ~= job then return end
        local failed = false
        pcall(function()
            Content:PreloadAsync({s},function(_,state)
                if state == Enum.AssetFetchStatus.Failure or state == Enum.AssetFetchStatus.TimedOut then
                    failed = true
                end
            end)
        end)
        if alive and pending == job then
            if s.IsLoaded then finish(true) elseif failed then finish(false) end
        end
    end)
end

choose = function(t)
    confirm = nil
    message(nil)
    if not music then
        if saved[t.id] then switch(true,true) else prepare(t,true) end
    elseif active and active.id == t.id then
        togglePause()
    elseif saved[t.id] then
        prepare(saved[t.id],false)
    end
end

remove = function(t)
    if pending and pending.id == t.id then message("Espere a faixa carregar.",WARN) return end
    if confirm ~= t.id then
        confirm = t.id
        message("Remover da lista? Toque em Sim.",WARN)
        render()
        task.delay(4,function()
            if alive and confirm == t.id then confirm = nil render() end
        end)
        return
    end
    confirm = nil
    if active and active.id == t.id then stopAudio() end
    local cached = take(t.id)
    if cached then cached:Destroy() end
    saved[t.id] = nil
    for i,item in ipairs(library) do
        if item.id == t.id then table.remove(library,i) break end
    end
    saveList()
    if alive then
        message(disk and "Faixa removida." or "Removida só nesta sessão.",disk and MINT or WARN)
        render()
    end
end

pause.Activated:Connect(togglePause)
stop.Activated:Connect(function() stopAudio() render() end)
local elapsed = 0
bind(Run.Heartbeat,function(dt)
    elapsed += dt
    if elapsed < 0.12 or not alive then return end
    elapsed = 0
    if sound and dock.Visible and not small then
        local pos, length = sound.TimePosition,sound.TimeLength
        setSeek(length > 0 and pos/length or 0)
        times.Text = clock(pos) .. " / " .. clock(length)
    end
    if sound and not paused then
        local amp = math.clamp(sound.PlaybackLoudness/450,0,1)
        for i,stripe in ipairs(bars) do
            local h = 6 + math.floor(amp*(12+10*math.sin(os.clock()*9+i*1.5)))
            stripe.Size = offset(3,h)
            stripe.Position = offset(13+i*5,24-h/2)
        end
    end
end)
gui.Destroying:Connect(function()
    alive,pending,drag = false,nil,nil
    for _,c in ipairs(globalConnections) do c:Disconnect() end
    -- Todos os sons estão dentro da ScreenGui e são destruídos junto com ela.
end)
resize()
render(0)
local reopen = make("BindableEvent",gui,{Name="Reabrir"})
reopen.Event:Connect(function() gui.Enabled = true setSmall(false) end)

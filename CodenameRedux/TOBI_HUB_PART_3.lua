-- TOBI HUB V3.9.5 | PART 3/4
-- Executado pelo loader principal em ambiente compartilhado.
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

function returnDefaults()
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

powerRow = row(skillPage, 50, true)
buttons = {}
for i, option in ipairs({{"Pulso",beginPulse},{"Luz",switchLamp},{"Marcar",switchBeacon}}) do
    local a = button(powerRow, option[1], UDim2.new(1/3,-4,1,0), UDim2.new((i-1)/3,2,0,0), C.card, C.text, option[2])
    local b = button(dock, option[1], UDim2.new(1/3,-16,1,-8), UDim2.new((i-1)/3,38-14*(i-1),0,4),
        C.card, C.text, option[2])
    b.TextSize = 12
    buttons[i] = {a,b}
end
function paintPowers()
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
function updatePowers()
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



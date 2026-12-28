-- TOBI HUB V3.9.5 | PART 4/4
-- Executado pelo loader principal em ambiente compartilhado.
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


function updateCoinPanel()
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


function updateAbilityPanel()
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
function updateHud()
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
renderName = "CodenameReduxV3_LocalCamera"
bound = false
function resetRound()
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
function destroy(fromGui)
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
function startUpdates()
uiTime,playerTime=0,1
priorCharacter, priorActor=me.Character,actorName(me,me.Character)
priorRole=role(me,me.Character)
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


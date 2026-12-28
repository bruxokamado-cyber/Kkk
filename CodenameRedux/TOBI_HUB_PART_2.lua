-- TOBI HUB V3.9.5 | PART 2/4
-- Executado pelo loader principal em ambiente compartilhado.
-- Equipes e dados exibidos pelo cliente. Um papel desconhecido fica neutro.
roleTitles = {K = "Killer", S = "Sobrevivente", X = "Fora da rodada", ["?"] = "Sem equipe"}
roleColors = {K = C.red, S = rgb(102,238,181), ["?"] = C.muted}
function actorName(p, ch)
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
function hpPercent(h)
    if not h then return 0 end
    local now,limit=h.Health,h.MaxHealth
    if limit<=0 or limit>=math.huge or now~=now then return 0 end
    return math.clamp(math.round(now*100/limit),0,100)
end
function direction(offset)
    local cam = World.CurrentCamera
    if not cam then return "" end
    local d = cam.CFrame:VectorToObjectSpace(offset)
    if math.abs(d.X) + math.abs(d.Z) < 1 then return "aqui" end
    if math.abs(d.X) > math.abs(d.Z) then return d.X < 0 and "esquerda" or "direita" end
    return d.Z > 0 and "atrás" or "à frente"
end
power = {pulse = 0, lamp = nil, beacon = nil, beaconGui = nil, focus = nil, focusTime = 0}
radar = {marks = {}, shown = 0, closest = nil, users = {}, mine = "?", overrides = {}, info = ""}
function clearMark(p)
    local mark = radar.marks[p]
    if not mark then return end
    if mark.line then mark.line:Destroy() end
    mark.gui:Destroy()
    radar.marks[p] = nil
end
function clearRadar()
    for p in pairs(radar.marks) do clearMark(p) end
    radar.shown, radar.closest, radar.info = 0, nil, ""
    table.clear(radar.users)
    strip.Visible = false
end
function showMark(rec)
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
function resolveRole(p, ch)
    local manual = radar.overrides[p]
    if manual and manual.ch ~= ch then radar.overrides[p], manual = nil, nil end
    local r = role(p, ch)
    if r == "X" and not manual then return r end
    return manual and manual.value or r
end
function scanPlayers()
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
rosterTitle = hint(espPage, "Marcação manual para esta rodada. Toque em um nome para alternar entre automático, killer e sobrevivente.", 64)
roster = {}
function showRoster()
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
function clearBeacon()
    if power.beaconGui then power.beaconGui:Destroy() end
    if power.beacon then power.beacon:Destroy() end
    power.beacon, power.beaconGui, power.beaconText = nil, nil, nil
end
function clearFocus()
    if power.focus then power.focus:Destroy() end
    power.focus, power.focusTime = nil, 0
end
function clearPowers()
    clearBeacon()
    clearFocus()
    if power.lamp then power.lamp:Destroy() end
    power.lamp, power.pulse = nil, 0
end
function beginPulse()
    if not liveRoot(me.Character) then note("Aguardando seu personagem") return end
    power.pulse = power.pulse > 0 and 0 or 6
    scanPlayers()
end
function switchLamp()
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
function switchBeacon()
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
aim={remaining=0,kind=1,held=nil,latched=false,focus=true,target=nil,next=0,
    message="Mira desligada",status="Pronta"}
function aim.manual()
    return opt.aim and (not opt.hold or (opt.pressOnly and aim.held~=nil) or (not opt.pressOnly and aim.latched))
end
function aim.drop()
    aim.turnTime=0
    aim.target,aim.next,aim.turnSign,aim.velocity,aim.part=nil,0,nil,nil,nil
end
function stopAim(message)
    aim.remaining,aim.held,aim.pointer=0,nil,nil
    aim.drop()
    aim.status="Aguardando"
    aim.message=message or "Mira desligada"
end
function readyToPlay()
    return app.alive and not state.learning and aim.focus and not Input:GetFocusedTextBox()
        and not state.picking and liveRoot(me.Character)~=nil
end
function beginAim(kind)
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
function aimTick(dt)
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
aimButton=button(safe,"MIRAR",px(96,48),UDim2.new(0.23,-48,0.47,-24),C.mint,C.ink)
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
learnBox = frame(safe, UDim2.new(1, -16, 0, 102), px(0, 6), C.bg, 14)
learnBox.AnchorPoint = Vector2.new(0.5, 0)
learnBox.Position, learnBox.Visible = UDim2.new(0.5, 0, 0, 6), false
create("UISizeConstraint", learnBox, {MaxSize = Vector2.new(400, 102)})
create("UIStroke", learnBox, {Color = C.gold, Thickness = 1})
label(learnBox, "APONTE O CENTRO PARA UMA MOEDA", UDim2.new(1, -24, 0, 20), px(12, 5), 12, C.gold, bold)
preview = label(learnBox, "", UDim2.new(1, -24, 0, 22), px(12, 25), 14, C.text)
function setLearning(on)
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
useSample = button(learnBox, "Usar esta moeda", UDim2.new(0.60, -8, 0, 42),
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
filterText = hint(coinPage, "", 46)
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
skills = {rows={}, since=100, count=0, dirty=true, lastBar=""}
function visibleControl(o)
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
function clean(s)
    if type(s) ~= "string" then return "" end
    return trim((s:gsub("<[^>]+>",""):gsub("%s+"," ")))
end
function readLabel(o)
    if o and (o:IsA("TextLabel") or o:IsA("TextButton")) then return clean(o.Text) end
    return ""
end
function attributeName(o)
    for _,k in ipairs({"AbilityName","SkillName","AbilityId","SkillId"}) do
        local val=clean(o:GetAttribute(k))
        if val~="" then return val end
    end
    return ""
end
function skillGroup(o)
    local name=norm(o.Name)
    return name:find("abilit",1,true) or name:find("habilidad",1,true) or name:find("skill",1,true)
        or name:find("moveset",1,true) or name=="poderes" or name=="powers" or name=="movebuttons"
end
function skillRoot(b)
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
function keyText(k)
    return k=="key" or k=="keybind" or k=="bind" or k=="hotkey" or k=="input" or k=="tecla"
end
function timerText(k)
    return k=="cd" or k=="timeleft" or k=="timer" or k:find("cooldown",1,true)
        or k:find("recarga",1,true) or k:find("remaining",1,true)
end
function details(b, root)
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
function leftTime(entry)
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
function inInventory(t)
    local bag=me:FindFirstChildOfClass("Backpack")
    return t.Parent and (t.Parent==me.Character or t.Parent==bag)
end
-- Uma ação pode oferecer um segundo vínculo Scriptable, configurado pelo próprio jogo.
-- Se houver apenas o vínculo comum do botão, fica disponível o aviso visual.
function linkButtons(all,actions)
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
function bindingReady(item)
    local a,b=item.action,item.binding
    if not b or not a or not a.Enabled or b.Parent~=a or not a:IsDescendantOf(playerGui) then return false end
    if a:GetAttribute("OnCooldown")==true or item.obj:GetAttribute("OnCooldown")==true then return false end
    if b.Type~=Enum.InputBindingType.Scriptable or a.Type~=Enum.InputActionType.Bool then return false end
    local context=a:FindFirstAncestorOfClass("InputContext")
    if context and not context.Enabled then return false end
    return visibleControl(item.obj) and item.obj.Active and a:GetState()==false
end
function useBinding(item)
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

function triggerSlot(item)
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
skillTitle=hint(skillPage,"Habilidades do personagem",38)
skillTitle.TextColor3,skillTitle.Font=C.mint,bold
-- Uma regra por habilidade e personagem. As sugestões não ligam nenhuma ação.
-- A identificação usa o que está equipado ou aparece no próprio painel da rodada.
rules={profiles={}, links={}, custom={}, tips=""}
presets={}
function describe(mode,aimKind,words)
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
titles={coin="Coin",block="Bloqueio",near="Rival perto",low="Vida baixa",full="Carga cheia",
    support="Aliado ferido",strike="Corpo a corpo",ranged="Na mira",ready="Recarga"}
aimLabels={[0]="Mira off",[1]="Mira rival",[2]="Mira aliada"}
function profileFor(item)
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
function skillTriggered(item)
    if item and item.cfg and item.cfg.aim~=0 and not state.picking then
        beginAim(item.cfg.aim)
    end
end
function bindSlot(item)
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
function getCharges(item)
    for _,src in ipairs({item.obj,item.root,item.action or item.obj,me.Character}) do
        local have=tonumber(src:GetAttribute("Charges")) or tonumber(src:GetAttribute("CurrentCharges"))
        local max=tonumber(src:GetAttribute("MaxCharges"))
        if have and max and max>0 then return have,max end
    end
    return nil,nil
end
function permitted(item)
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
function modeLabel(item)
    local key=item.cfg.mode
    if (item.kind=="button" and not item.binding) or item.cfg.manual then return "Aviso" end
    if key=="coin" then return "Auto Coin" end
    if key=="block" then return "Auto Block" end
    if key=="ranged" or key=="strike" or key=="ready" then return "Aviso" end
    return "Auto"
end
function cycleMode(item)
    local cfg=item.cfg
    local n=table.find(cfg.choices,cfg.mode) or 1
    cfg.mode=cfg.choices[n%#cfg.choices+1]
    cfg.enabled,cfg.latched,cfg.delay=false,false,0
end
function evaluateRules(dt)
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
function slotRow()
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
function paintRule(r)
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

function collectSkills()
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
function renderSkills()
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
function resetSkills()
    disconnect(rules.links)
    skills.dirty,skills.count,skills.lastBar=true,0,""
    for _,r in ipairs(skills.rows) do r.entry,r.box.Visible=nil,false end
end
function retarget(o)
    if o:IsA("GuiButton") and not o:IsDescendantOf(gui) then skills.dirty=true end
end
connect(playerGui.DescendantAdded,retarget)
connect(playerGui.DescendantRemoving,retarget)

order=1000
-- Escolha manual para controles que chegam sem nome de habilidade.
mask=button(safe,"",scale(1,1),px(0,0),C.bg,C.text)
mask.Name,mask.Visible,mask.BackgroundTransparency,mask.ZIndex="EscolherBotao",false,0.8,8
cancelMask=button(safe,"Toque na habilidade ou aqui para cancelar",UDim2.new(1,-16,0,46),px(8,3),C.gold,C.ink)
cancelMask.Visible,cancelMask.ZIndex,cancelMask.TextWrapped=false,9,true
function picking(on)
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
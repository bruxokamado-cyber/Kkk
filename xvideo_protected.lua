local FIREBASE_PROJECT_ID = "ghost-ban"
local FIRESTORE_BASE = "https://firestore.googleapis.com/v1/projects/"
  .. FIREBASE_PROJECT_ID .. "/databases/(default)/documents/activeKeys/"
local SITE_URL = "https://ghost-keygeneratorcomghostvercelapp-phi.vercel.app/"
local DISCORD_URL = "https://discord.gg/Sf4hYqYkQt"
local function getHttpRequest()
  if syn and syn.request then return syn.request end
  if http and http.request then return http.request end
  if http_request then return http_request end
  if request then return request end
  if fluxus and fluxus.request then return fluxus.request end
  return nil
end
local httpRequest = getHttpRequest()
local function getHWID()
  local ok, id
  ok, id = pcall(function() return gethwid() end)
  if ok and id and id ~= "" then return tostring(id) end
  ok, id = pcall(function() return get_hwid() end)
  if ok and id and id ~= "" then return tostring(id) end
  ok, id = pcall(function() return syn.get_hwid() end)
  if ok and id and id ~= "" then return tostring(id) end
  ok, id = pcall(function() return gethostname and gethostname() end)
  if ok and id and id ~= "" then return "host_" .. tostring(id) end
  local okFile = pcall(function() return isfile ~= nil end)
  if okFile then
    local path = "ghostkey_hwid.txt"
    local okRead, existing = pcall(function()
      if isfile(path) then return readfile(path) end
      return nil
    end)
    if okRead and existing and existing ~= "" then
      return "soft_" .. existing
    end
    local newId = "GEN" .. tostring(math.random(100000, 999999)) .. tostring(os.time())
    pcall(function() writefile(path, newId) end)
    return "soft_" .. newId
  end
  return "unknown_hwid"
end
local function notify(titulo, texto, duracao)
  pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
      Title = titulo,
      Text = texto,
      Duration = duracao or 8
    })
  end)
end
local function copiarLinks()
  pcall(function()
    if setclipboard then
      setclipboard(SITE_URL .. " | Discord: " .. DISCORD_URL)
    end
  end)
end
local function bloquear(motivo)
  notify("gHOST Key — bloqueado", motivo, 10)
  warn("[gHOST Key] Bloqueado: " .. motivo)
  warn("[gHOST Key] Site: " .. SITE_URL)
  warn("[gHOST Key] Discord: " .. DISCORD_URL)
  copiarLinks()
end
local HttpService = game:GetService("HttpService")
local function fsGet(key)
  if not httpRequest then return nil, "sem suporte a HTTP nesse executor" end
  local ok, res = pcall(function()
    return httpRequest({
      Url = FIRESTORE_BASE .. HttpService:UrlEncode(key),
      Method = "GET"
    })
  end)
  if not ok or not res then return nil, "falha na requisição HTTP" end
  if res.StatusCode == 404 then return false end
  if res.StatusCode ~= 200 then return nil, "erro HTTP " .. tostring(res.StatusCode) end
  local okJson, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
  if not okJson then return nil, "resposta inválida do servidor" end
  return data
end
local function fsPatchHwid(key, hwid, userId)
  if not httpRequest then return false end
  local url = FIRESTORE_BASE .. HttpService:UrlEncode(key)
    .. "?updateMask.fieldPaths=hwid&updateMask.fieldPaths=robloxUserId"
  local body = HttpService:JSONEncode({
    fields = {
      hwid = { stringValue = hwid },
      robloxUserId = { integerValue = tostring(userId) }
    }
  })
  local ok = pcall(function()
    httpRequest({
      Url = url,
      Method = "PATCH",
      Headers = { ["Content-Type"] = "application/json" },
      Body = body
    })
  end)
  return ok
end
local function fieldStr(fields, name)
  if fields and fields[name] and fields[name].stringValue then
    return fields[name].stringValue
  end
  return nil
end
local function fieldBool(fields, name)
  if fields and fields[name] and fields[name].booleanValue ~= nil then
    return fields[name].booleanValue
  end
  return false
end
local function fieldIntOrNil(fields, name)
  if fields and fields[name] then
    if fields[name].integerValue then return tonumber(fields[name].integerValue) end
    if fields[name].doubleValue then return fields[name].doubleValue end
  end
  return nil
end
local function copiarDiscord()
  pcall(function()
    if setclipboard then setclipboard(DISCORD_URL) end
  end)
  notify("gHOST Key", "Link do Discord copiado! Pede sua key la.", 6)
end
local function abrirGateDeKey()
  local ok, result = pcall(function()
    local gui = Instance.new("ScreenGui")
    gui.Name = "GhostKeyGate"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 300, 0, 224)
    frame.Position = UDim2.new(.5, -150, .5, -112)
    frame.BackgroundColor3 = Color3.fromRGB(18, 14, 15)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, 0, 0, 30)
    title.Position = UDim2.new(0, 0, 0, 10)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextColor3 = Color3.fromRGB(230, 210, 210)
    title.Text = "gHOST Key"
    title.Parent = frame

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -30, 0, 36)
    box.Position = UDim2.new(0, 15, 0, 50)
    box.PlaceholderText = "Key:"
    box.ClearTextOnFocus = false
    box.Text = ""
    box.BackgroundColor3 = Color3.fromRGB(32, 20, 21)
    box.TextColor3 = Color3.fromRGB(230, 210, 210)
    box.PlaceholderColor3 = Color3.fromRGB(150, 110, 110)
    box.Font = Enum.Font.Gotham
    box.TextSize = 14
    box.Parent = frame
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

    local confirmBtn = Instance.new("TextButton")
    confirmBtn.Size = UDim2.new(1, -30, 0, 36)
    confirmBtn.Position = UDim2.new(0, 15, 0, 96)
    confirmBtn.Text = "Confirmar"
    confirmBtn.Font = Enum.Font.GothamBold
    confirmBtn.TextSize = 14
    confirmBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 48)
    confirmBtn.TextColor3 = Color3.fromRGB(240, 225, 225)
    confirmBtn.AutoButtonColor = true
    confirmBtn.Parent = frame
    Instance.new("UICorner", confirmBtn).CornerRadius = UDim.new(0, 8)

    local getKeyBtn = Instance.new("TextButton")
    getKeyBtn.Size = UDim2.new(1, -30, 0, 32)
    getKeyBtn.Position = UDim2.new(0, 15, 0, 140)
    getKeyBtn.Text = "GET KEY"
    getKeyBtn.Font = Enum.Font.GothamBold
    getKeyBtn.TextSize = 13
    getKeyBtn.BackgroundColor3 = Color3.fromRGB(70, 30, 32)
    getKeyBtn.TextColor3 = Color3.fromRGB(230, 210, 210)
    getKeyBtn.AutoButtonColor = true
    getKeyBtn.Parent = frame
    Instance.new("UICorner", getKeyBtn).CornerRadius = UDim.new(0, 8)

    local discordBtn = Instance.new("TextButton")
    discordBtn.Size = UDim2.new(1, -30, 0, 32)
    discordBtn.Position = UDim2.new(0, 15, 0, 180)
    discordBtn.Text = "Discord"
    discordBtn.Font = Enum.Font.GothamBold
    discordBtn.TextSize = 13
    discordBtn.BackgroundColor3 = Color3.fromRGB(70, 30, 32)
    discordBtn.TextColor3 = Color3.fromRGB(230, 210, 210)
    discordBtn.AutoButtonColor = true
    discordBtn.Parent = frame
    Instance.new("UICorner", discordBtn).CornerRadius = UDim.new(0, 8)

    getKeyBtn.MouseButton1Click:Connect(copiarDiscord)
    discordBtn.MouseButton1Click:Connect(copiarDiscord)

    local confirmed = false
    local confirmedKey = nil
    local function tryConfirm()
      local v = box.Text
      if v and v ~= "" then
        confirmedKey = v
        confirmed = true
      end
    end
    confirmBtn.MouseButton1Click:Connect(tryConfirm)
    box.FocusLost:Connect(function(enterPressed)
      if enterPressed then tryConfirm() end
    end)

    while not confirmed do
      task.wait(0.25)
    end

    gui:Destroy()
    return confirmedKey
  end)
  if ok and result and result ~= "" then
    return result
  end
  return nil
end
local function validarKey()
  local key = getgenv().Key
  if not key or key == "" then
    local gated = abrirGateDeKey()
    if gated then
      getgenv().Key = gated
      key = gated
    else
      notify("gHOST Key", "Rodando sem key. Pega a sua em " .. SITE_URL .. " — link copiado!", 8)
      copiarLinks()
      return true
    end
  end
  if key == "NEW" then
    getgenv().__GhostTrial = true
    notify("gHOST Key", "Key demo (NEW) ativada: 30 minutos de uso liberados.", 6)
    return true
  end
  if not httpRequest then
    notify("gHOST Key", "Checagem online indisponível nesse executor, liberando sem trava extra.", 6)
    return true
  end
  local data, err = fsGet(key)
  if data == nil then
    notify("gHOST Key", "Sem conexão com o servidor agora, liberando sem trava extra.", 6)
    return true
  end
  if data == false then
    notify("gHOST Key", "Key sem registro online (provavelmente antiga), liberando mesmo assim.", 6)
    return true
  end
  local fields = data.fields or {}
  if fieldBool(fields, "banned") then
    bloquear("Essa key foi banida. Fala no Discord se achar que foi engano: " .. DISCORD_URL)
    return false
  end
  local expiresAtMs = fieldIntOrNil(fields, "expiresAtMs")
  if expiresAtMs and expiresAtMs > 0 then
    local nowMs = os.time() * 1000
    if nowMs >= expiresAtMs then
      bloquear("Sua key expirou. Gera uma nova em " .. SITE_URL)
      return false
    end
  end
  local myHwid = getHWID()
  local myUserId = game:GetService("Players").LocalPlayer.UserId
  local savedHwid = fieldStr(fields, "hwid")
  if not savedHwid or savedHwid == "" then
    fsPatchHwid(key, myHwid, myUserId)
  elseif savedHwid ~= myHwid then
    bloquear("Essa key já está vinculada a outro aparelho. Cada key é de uma pessoa só. Gera a sua em " .. SITE_URL)
    return false
  end
  return true
end
if not validarKey() then
  return
end
notify("gHOST Key", "Key validada! Carregando o TOBI HUB...", 4)
local SC=function(t0)pcall(function()game:GetService"StarterGui":SetCore("SendNotification",{Title="TOBI HUB",Text=t0,Duration=5})end)end SC"carregando..."
local ok_ex,ex_nm=pcall(function()return identifyexecutor and identifyexecutor()end)if ok_ex and ex_nm and not tostring(ex_nm):lower():find("delta",1,true)then SC"Execute este script pelo Delta."do return end end
local DC,D1,D2="edwww444/SAitama","https://discord.gg/6A9w4nFmBv","https://discord.gg/2mSffY6ab"
local g,w,HR,HS,UT=game,workspace,"HumanoidRootPart",Enum.HumanoidStateType,Enum.UserInputType
local e=function(n)return g:GetService(n)end
local b,R,U,L,C=e"Players",e"RunService",e"UserInputService",e"Lighting",e"CoreGui"
local p=b.LocalPlayer
local s,I,z,Z,rg={e={},spv=50,jpv=100,fv=60,hv=10},Instance.new,Vector3.new,Vector3.zero,Color3.fromRGB
local H,CF=e"HttpService","xvideo_cfg.json"
local j={t={},v={}}pcall(function()local o=H:JSONDecode(readfile(CF))if type(o)=="table"then j.t=o.t or{}j.v=o.v or{}j.img=o.img j.keyv=o.keyv j.keyexp=o.keyexp j.lang=o.lang j.theme=o.theme end end)
if j.keyexp and os.time()>j.keyexp then SC"Sua key expirou. Pegue uma key nova no Discord."do return end end
for k0,v in pairs(j.v)do s[k0]=v end
local sv0 local sv=function()if sv0 then return end sv0=true task.delay(1,function()sv0=nil pcall(function()writefile(CF,H:JSONEncode(j))end)end)end
local function BuildTobiUI()
  local Lib = {}
  local AK = {
    TextColor=Color3.fromRGB(240,225,225), Background=Color3.fromRGB(18,14,15),
    Topbar=Color3.fromRGB(28,18,19), ElementBackground=Color3.fromRGB(32,20,21),
    ElementStroke=Color3.fromRGB(70,30,32), TabBackground=Color3.fromRGB(26,17,18),
    TabBackgroundSelected=Color3.fromRGB(178,34,42), TabTextColor=Color3.fromRGB(210,190,190),
    SelectedTabTextColor=Color3.fromRGB(20,8,8), ToggleEnabled=Color3.fromRGB(200,40,48),
    ToggleDisabled=Color3.fromRGB(70,50,51), SliderBackground=Color3.fromRGB(40,24,25),
    SliderProgress=Color3.fromRGB(200,40,48), InputBackground=Color3.fromRGB(32,20,21),
    InputStroke=Color3.fromRGB(80,40,42), PlaceholderColor=Color3.fromRGB(150,110,110)
  }
  local theme = AK
  local regList = {}
  local function reg(inst,prop,token)
    inst[prop] = theme[token] or inst[prop]
    regList[#regList+1] = {inst,prop,token}
  end

  local gui = Instance.new("ScreenGui")
  gui.Name = "TobiUI"
  gui.ResetOnSpawn = false
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  gui.Parent = (gethui and gethui() or game:GetService("CoreGui"))

  local main = Instance.new("Frame")
  main.Name="Main"
  main.Size=UDim2.new(0,460,0,340)
  main.Position=UDim2.new(.5,-230,.5,-170)
  main.BackgroundColor3=theme.Background
  main.BorderSizePixel=0
  main.ClipsDescendants=true
  main.Visible=false
  main.Parent=gui
  Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
  reg(main,"BackgroundColor3","Background")

  local BG_IMG="https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/fundo.png"
  local bgImg=Instance.new("ImageLabel")
  bgImg.Name="Bg"
  bgImg.Size=UDim2.new(1,0,1,0)
  bgImg.BackgroundTransparency=1
  bgImg.ScaleType=Enum.ScaleType.Crop
  bgImg.ImageTransparency=0.35
  bgImg.ZIndex=-2
  bgImg.Parent=main
  local function setBgFromUrl(url)
    task.spawn(function()
      local ok,dd=pcall(function()return g:HttpGet(url)end)
      if ok and dd and #dd>100 then
        local ok2,res=pcall(function()
          local f="tobi_bg_"..#dd..".png"
          writefile(f,dd)
          return getcustomasset(f)
        end)
        if ok2 then bgImg.Image=res end
      end
    end)
  end
  setBgFromUrl(BG_IMG)
  local bgTint=Instance.new("Frame")
  bgTint.Name="BgTint"
  bgTint.Size=UDim2.new(1,0,1,0)
  bgTint.BackgroundColor3=Color3.fromRGB(0,0,0)
  bgTint.BackgroundTransparency=0.55
  bgTint.BorderSizePixel=0
  bgTint.ZIndex=-1
  bgTint.Parent=main

  local topbar=Instance.new("Frame")
  topbar.Name="Topbar"
  topbar.Size=UDim2.new(1,0,0,46)
  topbar.BackgroundColor3=theme.Topbar
  topbar.BorderSizePixel=0
  topbar.Parent=main
  Instance.new("UICorner",topbar).CornerRadius=UDim.new(0,14)
  reg(topbar,"BackgroundColor3","Topbar")
  local topFix=Instance.new("Frame")
  topFix.Size=UDim2.new(1,0,0,14)
  topFix.Position=UDim2.new(0,0,1,-14)
  topFix.BackgroundColor3=theme.Topbar
  topFix.BorderSizePixel=0
  topFix.ZIndex=0
  topFix.Parent=topbar
  reg(topFix,"BackgroundColor3","Topbar")

  local cloudLbl=Instance.new("TextLabel")
  cloudLbl.BackgroundTransparency=1
  cloudLbl.Size=UDim2.new(0,30,0,30)
  cloudLbl.Position=UDim2.new(0,8,.5,-15)
  cloudLbl.Font=Enum.Font.GothamBold
  cloudLbl.TextSize=20
  cloudLbl.Text="\226\152\129\239\184\143"
  cloudLbl.TextColor3=Color3.fromRGB(200,40,48)
  cloudLbl.Parent=topbar

  local titleLbl=Instance.new("TextLabel")
  titleLbl.BackgroundTransparency=1
  titleLbl.Size=UDim2.new(1,-90,0,20)
  titleLbl.Position=UDim2.new(0,42,0,5)
  titleLbl.Font=Enum.Font.GothamBold
  titleLbl.TextSize=15
  titleLbl.TextXAlignment=Enum.TextXAlignment.Left
  titleLbl.TextColor3=theme.TextColor
  titleLbl.Parent=topbar
  reg(titleLbl,"TextColor3","TextColor")

  local subLbl=Instance.new("TextLabel")
  subLbl.BackgroundTransparency=1
  subLbl.Size=UDim2.new(1,-90,0,16)
  subLbl.Position=UDim2.new(0,42,0,23)
  subLbl.Font=Enum.Font.Gotham
  subLbl.TextSize=11
  subLbl.TextXAlignment=Enum.TextXAlignment.Left
  subLbl.TextColor3=theme.PlaceholderColor
  subLbl.Parent=topbar
  reg(subLbl,"TextColor3","PlaceholderColor")

  local closeBtn=Instance.new("TextButton")
  closeBtn.Size=UDim2.new(0,30,0,30)
  closeBtn.Position=UDim2.new(1,-38,.5,-15)
  closeBtn.BackgroundColor3=theme.ElementBackground
  closeBtn.Text="x"
  closeBtn.TextColor3=theme.TextColor
  closeBtn.Font=Enum.Font.GothamBold
  closeBtn.TextSize=16
  closeBtn.AutoButtonColor=false
  closeBtn.Parent=topbar
  Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,8)
  reg(closeBtn,"BackgroundColor3","ElementBackground")
  reg(closeBtn,"TextColor3","TextColor")
  closeBtn.MouseButton1Click:Connect(function() main.Visible=false end)

  local dragging,dragStart,startPos=false,nil,nil
  topbar.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      dragging=true dragStart=i.Position startPos=main.Position
      i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then dragging=false end end)
    end
  end)
  topbar.InputChanged:Connect(function(i)
    if dragging and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
      local delta=i.Position-dragStart
      main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
    end
  end)

  local tabBar=Instance.new("Frame")
  tabBar.Name="TabBar"
  tabBar.Size=UDim2.new(0,120,1,-46)
  tabBar.Position=UDim2.new(0,0,0,46)
  tabBar.BackgroundColor3=theme.TabBackground
  tabBar.BorderSizePixel=0
  tabBar.Parent=main
  reg(tabBar,"BackgroundColor3","TabBackground")
  local tabScroll=Instance.new("ScrollingFrame")
  tabScroll.Size=UDim2.new(1,0,1,0)
  tabScroll.BackgroundTransparency=1
  tabScroll.BorderSizePixel=0
  tabScroll.ScrollBarThickness=3
  tabScroll.CanvasSize=UDim2.new(0,0,0,0)
  tabScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
  tabScroll.Parent=tabBar
  local tabLayout=Instance.new("UIListLayout")
  tabLayout.Padding=UDim.new(0,4)
  tabLayout.Parent=tabScroll
  local tabPad=Instance.new("UIPadding")
  tabPad.PaddingTop=UDim.new(0,6)
  tabPad.PaddingLeft=UDim.new(0,6)
  tabPad.PaddingRight=UDim.new(0,6)
  tabPad.Parent=tabScroll

  local contentHolder=Instance.new("Frame")
  contentHolder.Name="Content"
  contentHolder.Size=UDim2.new(1,-120,1,-46)
  contentHolder.Position=UDim2.new(0,120,0,46)
  contentHolder.BackgroundTransparency=1
  contentHolder.Parent=main

  local tabs={}
  local selectedTab=nil

  local function selectTab(tabObj)
    if selectedTab then
      selectedTab.page.Visible=false
      selectedTab.btn.BackgroundColor3=theme.TabBackground
      selectedTab.btn.TextColor3=theme.TabTextColor
    end
    tabObj.page.Visible=true
    tabObj.btn.BackgroundColor3=theme.TabBackgroundSelected
    tabObj.btn.TextColor3=theme.SelectedTabTextColor
    selectedTab=tabObj
  end

  function Lib:CreateTab(name)
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,0,32)
    btn.BackgroundColor3=theme.TabBackground
    btn.Text=name
    btn.Font=Enum.Font.Gotham
    btn.TextSize=12
    btn.TextColor3=theme.TabTextColor
    btn.AutoButtonColor=false
    btn.Parent=tabScroll
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,8)

    local page=Instance.new("ScrollingFrame")
    page.Size=UDim2.new(1,0,1,0)
    page.BackgroundTransparency=1
    page.BorderSizePixel=0
    page.ScrollBarThickness=3
    page.CanvasSize=UDim2.new(0,0,0,0)
    page.AutomaticCanvasSize=Enum.AutomaticSize.Y
    page.Visible=false
    page.Parent=contentHolder
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,8)
    layout.Parent=page
    local pad=Instance.new("UIPadding")
    pad.PaddingTop=UDim.new(0,10)
    pad.PaddingLeft=UDim.new(0,10)
    pad.PaddingRight=UDim.new(0,10)
    pad.PaddingBottom=UDim.new(0,10)
    pad.Parent=page

    local tabObj={btn=btn,page=page}
    btn.MouseButton1Click:Connect(function() selectTab(tabObj) end)
    tabs[#tabs+1]=tabObj
    if not selectedTab then selectTab(tabObj) end

    local T={}
    function T:CreateToggle(o)
      local row=Instance.new("Frame")
      row.Size=UDim2.new(1,0,0,36)
      row.BackgroundColor3=theme.ElementBackground
      row.Parent=page
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
      reg(row,"BackgroundColor3","ElementBackground")
      local lbl=Instance.new("TextLabel")
      lbl.BackgroundTransparency=1
      lbl.Size=UDim2.new(1,-54,1,0)
      lbl.Position=UDim2.new(0,10,0,0)
      lbl.TextXAlignment=Enum.TextXAlignment.Left
      lbl.Font=Enum.Font.Gotham
      lbl.TextSize=13
      lbl.TextColor3=theme.TextColor
      lbl.Text=o.Name or ""
      lbl.TextWrapped=true
      lbl.Parent=row
      reg(lbl,"TextColor3","TextColor")
      local sw=Instance.new("TextButton")
      sw.Size=UDim2.new(0,38,0,20)
      sw.Position=UDim2.new(1,-46,.5,-10)
      sw.Text=""
      sw.AutoButtonColor=false
      sw.BackgroundColor3=o.CurrentValue and theme.ToggleEnabled or theme.ToggleDisabled
      sw.Parent=row
      Instance.new("UICorner",sw).CornerRadius=UDim.new(1,0)
      local dot=Instance.new("Frame")
      dot.Size=UDim2.new(0,16,0,16)
      dot.Position=o.CurrentValue and UDim2.new(1,-18,.5,-8) or UDim2.new(0,2,.5,-8)
      dot.BackgroundColor3=Color3.new(1,1,1)
      dot.Parent=sw
      Instance.new("UICorner",dot).CornerRadius=UDim.new(1,0)
      local val=o.CurrentValue==true
      sw.MouseButton1Click:Connect(function()
        val=not val
        sw.BackgroundColor3=val and theme.ToggleEnabled or theme.ToggleDisabled
        dot:TweenPosition(val and UDim2.new(1,-18,.5,-8) or UDim2.new(0,2,.5,-8),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,.15,true)
        if o.Callback then pcall(o.Callback,val) end
      end)
    end
    function T:CreateSlider(o)
      local row=Instance.new("Frame")
      row.Size=UDim2.new(1,0,0,44)
      row.BackgroundColor3=theme.ElementBackground
      row.Parent=page
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
      reg(row,"BackgroundColor3","ElementBackground")
      local lo,hi=o.Range[1],o.Range[2]
      local cur=o.CurrentValue or lo
      local lbl=Instance.new("TextLabel")
      lbl.BackgroundTransparency=1
      lbl.Size=UDim2.new(1,-20,0,16)
      lbl.Position=UDim2.new(0,10,0,2)
      lbl.TextXAlignment=Enum.TextXAlignment.Left
      lbl.Font=Enum.Font.Gotham
      lbl.TextSize=12
      lbl.TextColor3=theme.TextColor
      lbl.Text=(o.Name or "").." ("..tostring(cur)..")"
      lbl.Parent=row
      reg(lbl,"TextColor3","TextColor")
      local track=Instance.new("Frame")
      track.Size=UDim2.new(1,-20,0,8)
      track.Position=UDim2.new(0,10,0,26)
      track.BackgroundColor3=theme.SliderBackground
      track.Parent=row
      Instance.new("UICorner",track).CornerRadius=UDim.new(1,0)
      reg(track,"BackgroundColor3","SliderBackground")
      local fill=Instance.new("Frame")
      fill.BackgroundColor3=theme.SliderProgress
      fill.Size=UDim2.new((cur-lo)/math.max(1,hi-lo),0,1,0)
      fill.Parent=track
      Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
      reg(fill,"BackgroundColor3","SliderProgress")
      local inc=o.Increment or 1
      local dragging=false
      local function setFromX(px)
        local rel=math.clamp((px-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
        local v=lo+(hi-lo)*rel
        v=math.floor(v/inc+.5)*inc
        v=math.clamp(v,lo,hi)
        fill.Size=UDim2.new((v-lo)/math.max(1,hi-lo),0,1,0)
        lbl.Text=(o.Name or "").." ("..tostring(v)..")"
        if o.Callback then pcall(o.Callback,v) end
      end
      track.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
          dragging=true setFromX(i.Position.X)
        end
      end)
      track.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
      end)
      game:GetService("UserInputService").InputChanged:Connect(function(i)
        if dragging and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then setFromX(i.Position.X) end
      end)
    end
    function T:CreateButton(o)
      local btn2=Instance.new("TextButton")
      btn2.Size=UDim2.new(1,0,0,34)
      btn2.BackgroundColor3=theme.ElementBackground
      btn2.Text=o.Name or ""
      btn2.Font=Enum.Font.Gotham
      btn2.TextSize=13
      btn2.TextColor3=theme.TextColor
      btn2.AutoButtonColor=false
      btn2.TextWrapped=true
      btn2.Parent=page
      Instance.new("UICorner",btn2).CornerRadius=UDim.new(0,8)
      reg(btn2,"BackgroundColor3","ElementBackground")
      reg(btn2,"TextColor3","TextColor")
      btn2.MouseButton1Click:Connect(function() if o.Callback then pcall(o.Callback) end end)
    end
    function T:CreateInput(o)
      local row=Instance.new("Frame")
      row.Size=UDim2.new(1,0,0,36)
      row.BackgroundColor3=theme.InputBackground
      row.Parent=page
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
      reg(row,"BackgroundColor3","InputBackground")
      local box=Instance.new("TextBox")
      box.Size=UDim2.new(1,-20,1,0)
      box.Position=UDim2.new(0,10,0,0)
      box.BackgroundTransparency=1
      box.PlaceholderText=o.PlaceholderText or (o.Name or "")
      box.PlaceholderColor3=theme.PlaceholderColor
      box.Text=""
      box.ClearTextOnFocus=false
      box.Font=Enum.Font.Gotham
      box.TextSize=13
      box.TextColor3=theme.TextColor
      box.Parent=row
      reg(box,"TextColor3","TextColor")
      reg(box,"PlaceholderColor3","PlaceholderColor")
      box.FocusLost:Connect(function(enter)
        if enter and box.Text~="" then
          if o.Callback then pcall(o.Callback,box.Text) end
          if o.RemoveTextAfterFocusLost then box.Text="" end
        end
      end)
    end
    function T:CreateParagraph(o)
      local frame=Instance.new("Frame")
      frame.Size=UDim2.new(1,0,0,0)
      frame.AutomaticSize=Enum.AutomaticSize.Y
      frame.BackgroundColor3=theme.ElementBackground
      frame.Parent=page
      Instance.new("UICorner",frame).CornerRadius=UDim.new(0,8)
      reg(frame,"BackgroundColor3","ElementBackground")
      local pad2=Instance.new("UIPadding")
      pad2.PaddingTop=UDim.new(0,8)
      pad2.PaddingBottom=UDim.new(0,8)
      pad2.PaddingLeft=UDim.new(0,10)
      pad2.PaddingRight=UDim.new(0,10)
      pad2.Parent=frame
      local lay=Instance.new("UIListLayout")
      lay.Padding=UDim.new(0,4)
      lay.Parent=frame
      local tt=Instance.new("TextLabel")
      tt.BackgroundTransparency=1
      tt.Size=UDim2.new(1,0,0,16)
      tt.Font=Enum.Font.GothamBold
      tt.TextSize=13
      tt.TextXAlignment=Enum.TextXAlignment.Left
      tt.TextColor3=theme.TextColor
      tt.Text=o.Title or ""
      tt.Parent=frame
      reg(tt,"TextColor3","TextColor")
      local ct2=Instance.new("TextLabel")
      ct2.BackgroundTransparency=1
      ct2.Size=UDim2.new(1,0,0,0)
      ct2.AutomaticSize=Enum.AutomaticSize.Y
      ct2.Font=Enum.Font.Gotham
      ct2.TextSize=12
      ct2.TextWrapped=true
      ct2.TextXAlignment=Enum.TextXAlignment.Left
      ct2.TextColor3=theme.PlaceholderColor
      ct2.Text=o.Content or ""
      ct2.Parent=frame
      reg(ct2,"TextColor3","PlaceholderColor")
    end
    return T
  end

  local notifHolder=Instance.new("Frame")
  notifHolder.Size=UDim2.new(0,260,1,-20)
  notifHolder.Position=UDim2.new(1,-270,0,10)
  notifHolder.BackgroundTransparency=1
  notifHolder.Parent=gui
  local notifLayout=Instance.new("UIListLayout")
  notifLayout.VerticalAlignment=Enum.VerticalAlignment.Bottom
  notifLayout.Padding=UDim.new(0,6)
  notifLayout.Parent=notifHolder

  function Lib:Notify(o)
    local n=Instance.new("Frame")
    n.Size=UDim2.new(1,0,0,0)
    n.AutomaticSize=Enum.AutomaticSize.Y
    n.BackgroundColor3=theme.ElementBackground
    n.Parent=notifHolder
    Instance.new("UICorner",n).CornerRadius=UDim.new(0,8)
    local pad3=Instance.new("UIPadding")
    pad3.PaddingTop=UDim.new(0,8)
    pad3.PaddingBottom=UDim.new(0,8)
    pad3.PaddingLeft=UDim.new(0,10)
    pad3.PaddingRight=UDim.new(0,10)
    pad3.Parent=n
    local lay2=Instance.new("UIListLayout")
    lay2.Padding=UDim.new(0,2)
    lay2.Parent=n
    local t1=Instance.new("TextLabel")
    t1.BackgroundTransparency=1
    t1.Size=UDim2.new(1,0,0,14)
    t1.Font=Enum.Font.GothamBold
    t1.TextSize=12
    t1.TextXAlignment=Enum.TextXAlignment.Left
    t1.TextColor3=theme.TextColor
    t1.Text=o.Title or "Aviso"
    t1.Parent=n
    local t2=Instance.new("TextLabel")
    t2.BackgroundTransparency=1
    t2.Size=UDim2.new(1,0,0,0)
    t2.AutomaticSize=Enum.AutomaticSize.Y
    t2.Font=Enum.Font.Gotham
    t2.TextSize=11
    t2.TextWrapped=true
    t2.TextXAlignment=Enum.TextXAlignment.Left
    t2.TextColor3=theme.PlaceholderColor
    t2.Text=o.Content or ""
    t2.Parent=n
    task.delay(o.Duration or 4, function() pcall(function() n:Destroy() end) end)
  end

  function Lib:ChangeTheme(newTheme)
    theme=newTheme
    for _,ent in ipairs(regList) do
      local inst,prop,token=ent[1],ent[2],ent[3]
      if theme[token] then pcall(function() inst[prop]=theme[token] end) end
    end
  end

  function Lib:CreateWindow(o)
    if o.Theme then Lib:ChangeTheme(o.Theme) end
    titleLbl.Text=o.Name or "Menu"
    subLbl.Text=o.LoadingSubtitle or ""
    local function openMain() main.Visible=true end
    if o.KeySystem and o.KeySettings then
      local keyFrame=Instance.new("Frame")
      keyFrame.Size=UDim2.new(0,320,0,180)
      keyFrame.Position=UDim2.new(.5,-160,.5,-90)
      keyFrame.BackgroundColor3=theme.Background
      keyFrame.Parent=gui
      Instance.new("UICorner",keyFrame).CornerRadius=UDim.new(0,14)
      reg(keyFrame,"BackgroundColor3","Background")
      local kt=Instance.new("TextLabel")
      kt.BackgroundTransparency=1
      kt.Size=UDim2.new(1,-20,0,24)
      kt.Position=UDim2.new(0,10,0,12)
      kt.Font=Enum.Font.GothamBold
      kt.TextSize=16
      kt.TextColor3=theme.TextColor
      kt.Text=o.KeySettings.Title or "Key"
      kt.Parent=keyFrame
      reg(kt,"TextColor3","TextColor")
      local kn=Instance.new("TextLabel")
      kn.BackgroundTransparency=1
      kn.Size=UDim2.new(1,-20,0,50)
      kn.Position=UDim2.new(0,10,0,38)
      kn.Font=Enum.Font.Gotham
      kn.TextSize=12
      kn.TextWrapped=true
      kn.TextColor3=theme.PlaceholderColor
      kn.Text=o.KeySettings.Note or ""
      kn.Parent=keyFrame
      reg(kn,"TextColor3","PlaceholderColor")
      local kbox=Instance.new("TextBox")
      kbox.Size=UDim2.new(1,-20,0,32)
      kbox.Position=UDim2.new(0,10,0,94)
      kbox.BackgroundColor3=theme.InputBackground
      kbox.PlaceholderText="XVD-...."
      kbox.PlaceholderColor3=theme.PlaceholderColor
      kbox.TextColor3=theme.TextColor
      kbox.Font=Enum.Font.Gotham
      kbox.TextSize=13
      kbox.ClearTextOnFocus=false
      kbox.Parent=keyFrame
      Instance.new("UICorner",kbox).CornerRadius=UDim.new(0,8)
      reg(kbox,"BackgroundColor3","InputBackground")
      reg(kbox,"TextColor3","TextColor")
      local kerr=Instance.new("TextLabel")
      kerr.BackgroundTransparency=1
      kerr.Size=UDim2.new(1,-20,0,14)
      kerr.Position=UDim2.new(0,10,0,128)
      kerr.Font=Enum.Font.Gotham
      kerr.TextSize=11
      kerr.TextColor3=Color3.fromRGB(255,90,90)
      kerr.Text=""
      kerr.Parent=keyFrame
      local ksub=Instance.new("TextButton")
      ksub.Size=UDim2.new(1,-20,0,30)
      ksub.Position=UDim2.new(0,10,0,144)
      ksub.BackgroundColor3=theme.ToggleEnabled
      ksub.Text="Confirmar"
      ksub.Font=Enum.Font.GothamBold
      ksub.TextSize=13
      ksub.TextColor3=theme.TextColor
      ksub.AutoButtonColor=false
      ksub.Parent=keyFrame
      Instance.new("UICorner",ksub).CornerRadius=UDim.new(0,8)
      reg(ksub,"BackgroundColor3","ToggleEnabled")
      local function tryKey()
        local v=kbox.Text
        local ok=false
        for _,k in ipairs(o.KeySettings.Key or {}) do if k==v then ok=true break end end
        if ok then keyFrame:Destroy() openMain()
        else kerr.Text="Key invalida" end
      end
      ksub.MouseButton1Click:Connect(tryKey)
      kbox.FocusLost:Connect(function(enter) if enter then tryKey() end end)
    else
      openMain()
    end
    return Lib
  end

  Lib.gui=gui
  Lib.SetBg=setBgFromUrl
  return Lib
end
local o1,F=pcall(BuildTobiUI)if not o1 or not F then local em="Menu falhou: "..tostring(F)SC(em:sub(1,100))warn("[TOBI HUB] "..em)pcall(function()if setclipboard then setclipboard(em)end end)do return end end
local function mkTheme(sp)local t={}for k0,a,b0,c0 in sp:gmatch"(%w+)=(%d+),(%d+),(%d+);"do t[k0]=rg(tonumber(a),tonumber(b0),tonumber(c0))end return t end local THEMES={roxo=mkTheme("TextColor=240,230,255;Background=36,24,54;Topbar=52,34,78;Shadow=20,12,32;NotificationBackground=40,28,60;NotificationActionsBackground=200,170,255;TabBackground=60,40,90;TabStroke=90,60,130;TabBackgroundSelected=180,140,240;TabTextColor=230,215,255;SelectedTabTextColor=30,15,50;ElementBackground=48,32,72;ElementBackgroundHover=60,42,90;SecondaryElementBackground=40,26,62;ElementStroke=85,58,125;SecondaryElementStroke=70,46,105;SliderBackground=120,80,180;SliderProgress=190,150,250;SliderStroke=210,175,255;ToggleBackground=40,26,62;ToggleEnabled=190,150,250;ToggleDisabled=100,80,130;ToggleEnabledStroke=210,175,255;ToggleDisabledStroke=120,95,155;ToggleEnabledOuterStroke=120,80,180;ToggleDisabledOuterStroke=70,50,100;DropdownSelected=60,42,90;DropdownUnselected=44,30,66;InputBackground=44,30,66;InputStroke=110,80,160;PlaceholderColor=170,150,200;"),azul=mkTheme("TextColor=230,242,255;Background=24,39,54;Topbar=34,56,78;Shadow=12,22,32;NotificationBackground=28,44,60;NotificationActionsBackground=170,212,255;TabBackground=40,65,90;TabStroke=60,95,130;TabBackgroundSelected=140,190,240;TabTextColor=215,235,255;SelectedTabTextColor=15,32,50;ElementBackground=32,52,72;ElementBackgroundHover=42,66,90;SecondaryElementBackground=26,44,62;ElementStroke=58,92,125;SecondaryElementStroke=46,76,105;SliderBackground=80,130,180;SliderProgress=150,200,250;SliderStroke=175,215,255;ToggleBackground=26,44,62;ToggleEnabled=150,200,250;ToggleDisabled=80,105,130;ToggleEnabledStroke=175,215,255;ToggleDisabledStroke=95,125,155;ToggleEnabledOuterStroke=80,130,180;ToggleDisabledOuterStroke=50,75,100;DropdownSelected=42,66,90;DropdownUnselected=30,48,66;InputBackground=30,48,66;InputStroke=80,120,160;PlaceholderColor=150,175,200;"),verde=mkTheme("TextColor=230,255,234;Background=24,54,29;Topbar=34,78,41;Shadow=12,32,15;NotificationBackground=28,60,33;NotificationActionsBackground=170,255,184;TabBackground=40,90,48;TabStroke=60,130,72;TabBackgroundSelected=140,240,157;TabTextColor=215,255,222;SelectedTabTextColor=15,50,21;ElementBackground=32,72,39;ElementBackgroundHover=42,90,50;SecondaryElementBackground=26,62,32;ElementStroke=58,125,69;SecondaryElementStroke=46,105,56;SliderBackground=80,180,97;SliderProgress=150,250,167;SliderStroke=175,255,188;ToggleBackground=26,62,32;ToggleEnabled=150,250,167;ToggleDisabled=80,130,88;ToggleEnabledStroke=175,255,188;ToggleDisabledStroke=95,155,105;ToggleEnabledOuterStroke=80,180,97;ToggleDisabledOuterStroke=50,100,58;DropdownSelected=42,90,50;DropdownUnselected=30,66,36;InputBackground=30,66,36;InputStroke=80,160,93;PlaceholderColor=150,200,158;"),vermelho=mkTheme("TextColor=255,232,230;Background=54,26,24;Topbar=78,38,34;Shadow=32,14,12;NotificationBackground=60,31,28;NotificationActionsBackground=255,177,170;TabBackground=90,44,40;TabStroke=130,66,60;TabBackgroundSelected=240,148,140;TabTextColor=255,218,215;SelectedTabTextColor=50,18,15;ElementBackground=72,35,32;ElementBackgroundHover=90,46,42;SecondaryElementBackground=62,29,26;ElementStroke=125,64,58;SecondaryElementStroke=105,51,46;SliderBackground=180,88,80;SliderProgress=250,158,150;SliderStroke=255,182,175;ToggleBackground=62,29,26;ToggleEnabled=250,158,150;ToggleDisabled=130,84,80;ToggleEnabledStroke=255,182,175;ToggleDisabledStroke=155,100,95;ToggleEnabledOuterStroke=180,88,80;ToggleDisabledOuterStroke=100,54,50;DropdownSelected=90,46,42;DropdownUnselected=66,33,30;InputBackground=66,33,30;InputStroke=160,87,80;PlaceholderColor=200,154,150;"),akatsuki=mkTheme("TextColor=240,225,225;Background=18,14,15;Topbar=28,18,19;Shadow=8,5,6;NotificationBackground=32,20,21;NotificationActionsBackground=200,40,48;TabBackground=26,17,18;TabStroke=70,30,32;TabBackgroundSelected=178,34,42;TabTextColor=210,190,190;SelectedTabTextColor=20,8,8;ElementBackground=32,20,21;ElementBackgroundHover=42,26,27;SecondaryElementBackground=26,17,18;ElementStroke=70,30,32;SecondaryElementStroke=55,24,26;SliderBackground=40,24,25;SliderProgress=200,40,48;SliderStroke=220,70,78;ToggleBackground=32,20,21;ToggleEnabled=200,40,48;ToggleDisabled=70,50,51;ToggleEnabledStroke=220,70,78;ToggleDisabledStroke=90,65,66;ToggleEnabledOuterStroke=150,30,36;ToggleDisabledOuterStroke=60,42,43;DropdownSelected=42,26,27;DropdownUnselected=28,18,19;InputBackground=32,20,21;InputStroke=80,40,42;PlaceholderColor=150,110,110;")} local TH=THEMES[j.theme]or THEMES.akatsuki local LG={pt={Movimento="Movimento",Visual="Visual",Protecao="Protecao",Automacao="Automacao",Animacoes="Animacoes",Suporte="Suporte",Config="Config",Velocidade="Velocidade",Pulo="Pulo",VelocidadeVoo="Velocidade voo",Noclip="Noclip",PuloInfinito="Pulo infinito",ESP="ESP",Aimbot="Aimbot",Hitbox="Hitbox",TamanhoHitbox="Tamanho hitbox",AntiTudo="ANTI TUDO",AntiFling="Anti-Fling",AntiSit="Anti-Sit",AntiVoid="Anti-Void",AntiRagdoll="Anti-Ragdoll",Walkfling="Walkfling",FlingJogador="Fling jogador",FlingPH="nome ou parte",ClickTP="Click TP",TPAll="TP All (cliente)",IrAte="Ir ate jogador",IrAtePH="nome ou parte",FullBright="FullBright",AntiAFK="Anti-AFK",RestaurarAnim="Restaurar animacoes",Dono="Dono",Devs="Devs",SuporteT="Suporte",DiscordDonoT="Discord do dono",NovidadesT="Novidades v5",NovidadesVal="Conta gratis: key de 30 minutos no gerador. Conta paga: key de 30 dias (1 key por conta a cada 24h), com uma chancinha de sair uma key PARA SEMPRE. Tem tambem a key de 40 dias e a especial de LANCAMENTO. Sua key: ",ConfirmarKeyT="Confirmar key (ver validade)",ConfirmarKeyPH="cole sua key aqui",CopiarIDBtn="Copiar ID Roblox do SAitama",CopiarDiscordDonoBtn="Copiar Discord do dono",CopiarDiscordCatnapBtn="Copiar Discord Catnap Hub",CopiarUsuarioBtn="Copiar usuario SAitama",ApagarConfigBtn="Apagar configuracoes",ImagemBotaoT="Imagem do botao (link ou ID)",ImagemBotaoPH="link direto ou ID; vazio = padrao",IdiomaT="Idioma",IdiomaDesc="Escolha o idioma do script. O efeito completo aparece ao executar o script de novo.",BtnPT="Portugues",BtnEN="English",BtnES="Espanol",IdiomaSetMsg="Idioma salvo: ",CorT="Cor da interface",CorDesc="Escolha a cor do menu. Aplica agora e fica salva para a proxima vez.",BtnRoxo="Roxo",BtnAzul="Azul",BtnVerde="Verde",BtnVermelho="Vermelho",BtnAkatsuki="Akatsuki",CorSetMsg="Cor aplicada: ",KeyConfirmadaMsg="Key confirmada: dura ",KeyInvalidaMsg="Key nao reconhecida",Copiado="copiado",TirarFoto="📸 Tirar print",FotoOkMsg="Print tirado (olha a galeria/screenshots do dispositivo)",FotoErroMsg="Nao consegui tirar o print nesse executor"},en={Movimento="Movement",Visual="Visual",Protecao="Protection",Automacao="Automation",Animacoes="Animations",Suporte="Support",Config="Settings",Velocidade="Speed",Pulo="Jump height",VelocidadeVoo="Fly speed",Noclip="Noclip",PuloInfinito="Infinite jump",ESP="ESP",Aimbot="Aimbot",Hitbox="Hitbox",TamanhoHitbox="Hitbox size",AntiTudo="ANTI EVERYTHING",AntiFling="Anti-Fling",AntiSit="Anti-Sit",AntiVoid="Anti-Void",AntiRagdoll="Anti-Ragdoll",Walkfling="Walkfling",FlingJogador="Fling player",FlingPH="name or part",ClickTP="Click TP",TPAll="TP All (client)",IrAte="Go to player",IrAtePH="name or part",FullBright="FullBright",AntiAFK="Anti-AFK",RestaurarAnim="Restore animations",Dono="Owner",Devs="Devs",SuporteT="Support",DiscordDonoT="Owner's Discord",NovidadesT="What's new v5",NovidadesVal="Free account: 30-minute key on the generator. Paid account: 30-day key (1 key per account every 24h), with a tiny chance of a FOREVER key. There is also the 40-day key and the special LAUNCH key. Your key: ",ConfirmarKeyT="Confirm key (check validity)",ConfirmarKeyPH="paste your key here",CopiarIDBtn="Copy SAitama Roblox ID",CopiarDiscordDonoBtn="Copy owner's Discord",CopiarDiscordCatnapBtn="Copy Catnap Hub Discord",CopiarUsuarioBtn="Copy SAitama username",ApagarConfigBtn="Delete settings",ImagemBotaoT="Button image (link or ID)",ImagemBotaoPH="direct link or ID; empty = default",IdiomaT="Language",IdiomaDesc="Choose the script's language. Full effect appears the next time you run the script.",BtnPT="Portugues",BtnEN="English",BtnES="Espanol",IdiomaSetMsg="Language saved: ",CorT="Interface color",CorDesc="Choose the menu color. Applies now and is saved for next time.",BtnRoxo="Purple",BtnAzul="Blue",BtnVerde="Green",BtnVermelho="Red",BtnAkatsuki="Akatsuki",CorSetMsg="Color applied: ",KeyConfirmadaMsg="Key confirmed: lasts ",KeyInvalidaMsg="Key not recognized",Copiado="copied",TirarFoto="📸 Take screenshot",FotoOkMsg="Screenshot taken (check your device's gallery/screenshots)",FotoErroMsg="Couldn't take a screenshot on this executor"},es={Movimento="Movimiento",Visual="Visual",Protecao="Proteccion",Automacao="Automatizacion",Animacoes="Animaciones",Suporte="Soporte",Config="Config",Velocidade="Velocidad",Pulo="Salto",VelocidadeVoo="Velocidad de vuelo",Noclip="Noclip",PuloInfinito="Salto infinito",ESP="ESP",Aimbot="Aimbot",Hitbox="Hitbox",TamanhoHitbox="Tamano del hitbox",AntiTudo="ANTI TODO",AntiFling="Anti-Fling",AntiSit="Anti-Sit",AntiVoid="Anti-Void",AntiRagdoll="Anti-Ragdoll",Walkfling="Walkfling",FlingJogador="Fling jugador",FlingPH="nombre o parte",ClickTP="Click TP",TPAll="TP All (cliente)",IrAte="Ir hacia jugador",IrAtePH="nombre o parte",FullBright="FullBright",AntiAFK="Anti-AFK",RestaurarAnim="Restaurar animaciones",Dono="Dueno",Devs="Devs",SuporteT="Soporte",DiscordDonoT="Discord del dueno",NovidadesT="Novedades v5",NovidadesVal="Cuenta gratis: key de 30 minutos en el generador. Cuenta paga: key de 30 dias (1 key por cuenta cada 24h), con una chance minima de salir una key PARA SIEMPRE. Tambien esta la key de 40 dias y la especial de LANZAMIENTO. Tu key: ",ConfirmarKeyT="Confirmar key (ver validez)",ConfirmarKeyPH="pega tu key aqui",CopiarIDBtn="Copiar ID de Roblox de SAitama",CopiarDiscordDonoBtn="Copiar Discord del dueno",CopiarDiscordCatnapBtn="Copiar Discord Catnap Hub",CopiarUsuarioBtn="Copiar usuario SAitama",ApagarConfigBtn="Borrar configuraciones",ImagemBotaoT="Imagen del boton (link o ID)",ImagemBotaoPH="link directo o ID; vacio = por defecto",IdiomaT="Idioma",IdiomaDesc="Elige el idioma del script. El efecto completo aparece al ejecutar el script de nuevo.",BtnPT="Portugues",BtnEN="English",BtnES="Espanol",IdiomaSetMsg="Idioma guardado: ",CorT="Color de la interfaz",CorDesc="Elige el color del menu. Se aplica ahora y queda guardado para la proxima vez.",BtnRoxo="Morado",BtnAzul="Azul",BtnVerde="Verde",BtnVermelho="Rojo",BtnAkatsuki="Akatsuki",CorSetMsg="Color aplicado: ",KeyConfirmadaMsg="Key confirmada: dura ",KeyInvalidaMsg="Key no reconocida",Copiado="copiado",TirarFoto="📸 Tomar captura",FotoOkMsg="Captura tomada (mira la galeria/capturas del dispositivo)",FotoErroMsg="No pude tomar la captura en este executor"}} local LANG=(j.lang and LG[j.lang])and j.lang or"pt" local function tr(k)return(LG[LANG]and LG[LANG][k])or LG.pt[k]or k end
local nf=function(t)pcall(F.Notify,F,{Title="TOBI HUB",Content=t,Duration=3})end
local h=function()local x=p.Character return x and x:FindFirstChildOfClass"Humanoid"end
local r=function()local x=p.Character return x and x:FindFirstChild(HR)end
local q=function(f)for _,x in b:GetPlayers()do if x~=p and x.Character then f(x)end end end
local d=function(x)if x then x:Destroy()end end
local pl=function(a)a=a:lower()for _,x in b:GetPlayers()do if x~=p and x.Character and(x.Name:lower():find(a,1,true)or x.DisplayName:lower():find(a,1,true))then return x end end end
local st=function(on)local u=h()if u then pcall(function()for _,y in ipairs{HS.Seated,HS.Ragdoll,HS.FallingDown}do u:SetStateEnabled(y,not on)end end)end end
local fg=function(a)local x,o=pl(a),r()if not(x and o)then nf"jogador nao encontrado"return end local home=o.CFrame s.fg=true task.spawn(function()local t0=os.clock()while os.clock()-t0<2 do local y=x.Character and x.Character:FindFirstChild(HR)if not(y and o.Parent)then break end o.CFrame=y.CFrame o.AssemblyLinearVelocity=z(1e6,1e6,1e6)o.AssemblyAngularVelocity=z(1e6,1e6,1e6)R.Heartbeat:Wait()end o.AssemblyLinearVelocity=Z o.AssemblyAngularVelocity=Z o.CFrame=home s.fg=nil end)end
task.spawn(function()while true do R.Heartbeat:Wait()if s.wf then local o=r()if o then local v=o.AssemblyLinearVelocity o.AssemblyLinearVelocity=v*1e4+z(0,1e4,0)R.RenderStepped:Wait()o.AssemblyLinearVelocity=v end end end end)
R.Heartbeat:Connect(function()local u,o,m=h(),r(),w.CurrentCamera if not(u and o)then return end
if s.sp then u.WalkSpeed=s.spv end
if s.jp then u.UseJumpPower=true u.JumpPower=s.jpv end
if s.as then u.Sit=false end
if s.af and not s.fl and not s.wf and not s.fg and(o.AssemblyLinearVelocity.Magnitude>120 or o.AssemblyAngularVelocity.Magnitude>40)then o.AssemblyLinearVelocity=Z o.AssemblyAngularVelocity=Z end
if s.fl then if not(s.bv and s.bv.Parent==o)then d(s.bv)d(s.bg)s.bv=I("BodyVelocity",o)s.bv.MaxForce=z(9e9,9e9,9e9)s.bg=I("BodyGyro",o)s.bg.MaxTorque=z(9e9,9e9,9e9)s.bg.P=9e4 end local f=m.CFrame local l=f:VectorToObjectSpace(u.MoveDirection)local y=(U:IsKeyDown(Enum.KeyCode.E)and 1 or 0)-(U:IsKeyDown(Enum.KeyCode.Q)and 1 or 0)s.bv.Velocity=(f.LookVector*-l.Z+f.RightVector*l.X+z(0,y,0))*s.fv s.bg.CFrame=f elseif s.bv then d(s.bv)d(s.bg)s.bv,s.bg=nil,nil end
if s.hb then q(function(x)local y=x.Character:FindFirstChild(HR)if y then y.Size=z(s.hv,s.hv,s.hv)y.Transparency=.5 y.CanCollide=false end end)end
if s.fb then L.Brightness=2 L.FogEnd=9e9 L.GlobalShadows=false L.Ambient=Color3.new(1,1,1)L.OutdoorAmbient=Color3.new(1,1,1)end
if s.es then q(function(x)local y=x.Character:FindFirstChild(HR)local f=s.e[x]if y and not(f and f[1].Adornee==y)then d(f and f[1])d(f and f[2])local a=I("BoxHandleAdornment",C)a.Adornee=y a.Size=z(4,6,1)a.AlwaysOnTop=true a.ZIndex=1 a.Transparency=.6 a.Color3=Color3.new(1,0,0)local bb=I("BillboardGui",C)bb.Adornee=y bb.Size=UDim2.new(0,80,0,14)bb.AlwaysOnTop=true bb.StudsOffset=z(0,4,0)local tl=I("TextLabel",bb)tl.Size=UDim2.new(1,0,1,0)tl.BackgroundTransparency=1 tl.TextColor3=Color3.new(1,1,1)tl.TextScaled=true tl.Text=x.Name s.e[x]={a,bb}end end)end
if s.av then local y=w.FallenPartsDestroyHeight+60 if o.Position.Y>y and u.FloorMaterial~=Enum.Material.Air then s.ls=o.CFrame elseif o.Position.Y<y and s.ls then o.CFrame=s.ls+z(0,4,0)o.AssemblyLinearVelocity=Z end end
if s.ar then local t0=u:GetState()if t0==HS.Ragdoll or t0==HS.FallingDown then u:ChangeState(HS.GettingUp)end u.PlatformStand=false end
if s.ta then local i0=0 q(function(x)local y=x.Character:FindFirstChild(HR)if y then i0=i0+1 y.CFrame=o.CFrame*CFrame.new((i0-1)%5*4-8,0,-6-math.floor((i0-1)/5)*4)end end)end
end)
R.Stepped:Connect(function()if s.nc and p.Character then for _,x in p.Character:GetDescendants()do if x:IsA"BasePart"then x.CanCollide=false end end end end)
R:BindToRenderStep("xvaim",Enum.RenderPriority.Camera.Value+1,function()if not s.am then return end local m=w.CurrentCamera local c0,bt,bd=m.ViewportSize/2,nil,9e9 q(function(x)local hd,hm=x.Character:FindFirstChild"Head",x.Character:FindFirstChildOfClass"Humanoid"if hd and hm and hm.Health>0 then local v,on=m:WorldToViewportPoint(hd.Position)if on then local dd=(Vector2.new(v.X,v.Y)-c0).Magnitude if dd<bd then bt,bd=hd,dd end end end end)if bt then m.CFrame=m.CFrame:Lerp(CFrame.lookAt(m.CFrame.Position,bt.Position),.35)end end)
U.JumpRequest:Connect(function()if s.ij then local u=h()if u then u:ChangeState(HS.Jumping)end end end)
U.InputBegan:Connect(function(i,gp)if s.tp and not gp and(i.UserInputType==UT.MouseButton1 or i.UserInputType==UT.Touch)then local m,o=w.CurrentCamera,r()if o then local y=m:ScreenPointToRay(i.Position.X,i.Position.Y)local rp=RaycastParams.new()rp.FilterDescendantsInstances={p.Character}local x=w:Raycast(y.Origin,y.Direction*1e3,rp)if x then o.CFrame=CFrame.new(x.Position+z(0,3,0))end end end end)
b.PlayerRemoving:Connect(function(x)local f=s.e[x]if f then d(f[1])d(f[2])s.e[x]=nil end end)
local AN={idle={"idle","Animation1"},idle2={"idle","Animation2"},walk={"walk","WalkAnim"},run={"run","RunAnim"},jump={"jump","JumpAnim"},fall={"fall","FallAnim"},climb={"climb","ClimbAnim"},swim={"swim","Swim"}}
s.an,s.oa={},{}
local sa=function(k,id,raw)local a=p.Character and p.Character:FindFirstChild"Animate"local t=AN[k]local o=a and a:FindFirstChild(t[1])o=o and o:FindFirstChild(t[2])if not o then return end if not s.oa[k]then s.oa[k]=o.AnimationId end o.AnimationId=raw and id or"rbxassetid://"..id end
local ra=function()local c=p.Character local a=c and c:FindFirstChild"Animate"local u=h()if not(a and u)then return end for _,t in ipairs(u:GetPlayingAnimationTracks())do t:Stop()end a.Disabled=true task.wait()a.Disabled=false end
local an=function(m)for k,v in pairs(m)do s.an[k]=v sa(k,v)end ra()end
p.CharacterAdded:Connect(function()task.wait(1.5)if next(s.an)then an(s.an)end end)
local PK={Ninja={idle=656117400,idle2=656118341,walk=656121766,run=656118852,jump=656117878,fall=656115606,climb=656114359,swim=656119721},Zombie={idle=616158929,idle2=616160636,walk=616168032,run=616163682,jump=616161997,fall=616157476,climb=616156119,swim=616165109}}
local FOREVER=9e9*1e12*365*86400 local DLs={pt={[1800]="30 minutos",[3600]="1 hora",[2592000]="30 dias",[3456000]="40 dias",[FOREVER]="PARA SEMPRE (Lancamento/Sorte grande)"},en={[1800]="30 minutes",[3600]="1 hour",[2592000]="30 days",[3456000]="40 days",[FOREVER]="FOREVER (Launch key/jackpot)"},es={[1800]="30 minutos",[3600]="1 hora",[2592000]="30 dias",[3456000]="40 dias",[FOREVER]="PARA SIEMPRE (Lanzamiento/suerte)"}} local DL=DLs.pt
local KD={["XVD-UUW6-GMJY"]=1800,["XVD-72KN-ARL9"]=1800,["XVD-63X1-HXPP"]=1800,["XVD-1IFY-TKLY"]=1800,["XVD-MXZB-2L1Z"]=1800,["XVD-1OTG-P972"]=1800,["XVD-OR21-G91A"]=1800,["XVD-I1OY-ACYT"]=1800,["XVD-Z9SQ-SXTR"]=1800,["XVD-TLL0-93D8"]=1800,["XVD-XWQA-R8BD"]=1800,["XVD-B638-2DHC"]=1800,["XVD-AQOM-VKAD"]=1800,["XVD-2EW5-L9LZ"]=1800,["XVD-6JIX-I9ZH"]=1800,["XVD-WE1A-GODT"]=1800,["XVD-1UNE-E9S6"]=1800,["XVD-5YMK-SDAB"]=1800,["XVD-4G3A-FFI5"]=1800,["XVD-M6XM-Y9DY"]=1800,["XVD-4BA7-GU72"]=1800,["XVD-SAYD-TVBZ"]=1800,["XVD-KPXB-3WGD"]=1800,["XVD-5OSX-BGVK"]=1800,["XVD-TTOU-NSK6"]=1800,["XVD-N7VV-AKZZ"]=1800,["XVD-RM8S-69NJ"]=1800,["XVD-CTEZ-47S2"]=1800,["XVD-261C-YHYX"]=1800,["XVD-2QWJ-WHX1"]=1800,["XVD-PBZW-780D"]=1800,["XVD-EG32-IIML"]=1800,["XVD-OIM1-DVYL"]=1800,["XVD-0W8J-AIEA"]=1800,["XVD-OBJ3-9R14"]=1800,["XVD-HOPN-7PYS"]=1800,["XVD-L10W-CGNB"]=1800,["XVD-B4SE-UNDA"]=1800,["XVD-SA4Z-852X"]=1800,["XVD-IDV6-SGKY"]=1800,["XVD-F7WY-ZW52"]=1800,["XVD-OU55-9O93"]=1800,["XVD-5NSF-79M5"]=1800,["XVD-98TV-J3WG"]=1800,["XVD-UN5H-3910"]=1800,["XVD-QI8A-NLQ9"]=1800,["XVD-8LR0-68X6"]=1800,["XVD-ESXT-WGAJ"]=1800,["XVD-FW0S-BI3M"]=1800,["XVD-PKNS-HR3G"]=1800,["XVD-40WQ-ADVS"]=2592000,["XVD-VXU5-ABKX"]=2592000,["XVD-BH9W-SJBV"]=2592000,["XVD-TLRC-SPM5"]=2592000,["XVD-S4NA-2F0I"]=2592000,["XVD-QEN6-1P1D"]=2592000,["XVD-TX3J-7PD9"]=2592000,["XVD-KQ6C-O4T8"]=2592000,["XVD-HRP0-DYF4"]=2592000,["XVD-BV1M-DS5E"]=2592000,["XVD-FT2I-KLCX"]=2592000,["XVD-54MJ-EKLD"]=2592000,["XVD-NAQ9-LKZD"]=2592000,["XVD-YGC6-7HSB"]=2592000,["XVD-NCP3-G4NY"]=2592000,["XVD-9CVM-QFLX"]=2592000,["XVD-N9E5-Q2BT"]=2592000,["XVD-3HQ4-CO3J"]=2592000,["XVD-X8SB-5ARC"]=2592000,["XVD-BM10-WE17"]=2592000,["XVD-H1DQ-H1QY"]=2592000,["XVD-G4R2-NAPY"]=2592000,["XVD-1XWC-UJSN"]=2592000,["XVD-12LW-Q52X"]=2592000,["XVD-1M30-LGIJ"]=2592000,["XVD-VEZ6-KFGK"]=2592000,["XVD-SGDA-ZU2Z"]=2592000,["XVD-YIZU-H0HG"]=2592000,["XVD-GE52-6QQ4"]=2592000,["XVD-5K62-DP74"]=2592000,["XVD-X4IU-HCRH"]=2592000,["XVD-LKBI-IPHL"]=2592000,["XVD-SM0R-C59F"]=2592000,["XVD-PFA5-DAZ6"]=2592000,["XVD-U8E3-GSHD"]=2592000,["XVD-Y1J2-OQB5"]=2592000,["XVD-SRTJ-33OK"]=2592000,["XVD-SAPS-KLOI"]=2592000,["XVD-7ZWO-RS8I"]=2592000,["XVD-EB0Q-8OCL"]=2592000,["XVD-8EF5-6NJR"]=2592000,["XVD-88RY-GS2P"]=2592000,["XVD-JR5K-RD0Q"]=2592000,["XVD-PCDD-F8Q1"]=2592000,["XVD-NJRI-TAS5"]=2592000,["XVD-HHXP-QKNT"]=2592000,["XVD-D6L4-KZN1"]=2592000,["XVD-Q5FL-1EBG"]=2592000,["XVD-UMAY-69CJ"]=2592000,["XVD-1J7Z-ZE2X"]=2592000,["XVD-LANCAMENTO-PT"]=FOREVER,["XVD-LAUNCH-EN"]=FOREVER,["XVD-29DAYS-40DAYS-GHHA"]=3456000,["XVD-GGNEW-GGNEW"]=FOREVER,["XVD-SORTE-GRANDE"]=FOREVER}
local KLIST={}for k in pairs(KD)do KLIST[#KLIST+1]=k end
local o=I("TextButton")o.Text="x"o.Size=UDim2.new(0,44,0,44)o.Position=UDim2.new(0,12,.4,0)o.BackgroundColor3=rg(190,150,250)o.TextColor3=rg(30,15,50)o.Font=Enum.Font.GothamBold o.TextSize=20 o.Parent=gethui and gethui()or C
I("UICorner",o).CornerRadius=UDim.new(1,0)
local im=I("ImageLabel",o)im.Size=UDim2.new(1,0,1,0)im.BackgroundTransparency=1 im.ScaleType=Enum.ScaleType.Crop im.Visible=false im.Active=false I("UICorner",im).CornerRadius=UDim.new(1,0)
local ti=function(u)u=(u or""):gsub("^%s+",""):gsub("%s+$","")j.img=u~=""and u or nil sv()if u==""then im.Visible=false o.Text="x"return end local src=u if tonumber(u)then src="rbxassetid://"..u else local ok,dd=pcall(function()return g:HttpGet(u)end)if not ok or#dd<100 then nf"falha ao baixar imagem"return end local ok2,res=pcall(function()local f="xv_"..#dd..".png"writefile(f,dd)return getcustomasset(f)end)if not ok2 then nf"sem getcustomasset"return end src=res end im.Image=src im.Visible=true o.Text=""end
local DEFAULT_IMG="https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/tobi.png"
task.spawn(ti,j.img or DEFAULT_IMG)
local on,dr,sp,so,mv=true
local gu=function()for _,x in ipairs{gethui and gethui()or C,C,p:FindFirstChild"PlayerGui"}do local y=x and x:FindFirstChild"TobiUI"if y then return y end end end
if getgenv().__GhostTrial then
  task.delay(1800,function()
    local y=gu()
    if y then y.Enabled=false end
    o.Visible=false
    SC("Key demo (NEW) expirou (30 min de uso). Pega sua key de verdade no gerador.")
  end)
end
o.InputBegan:Connect(function(i)if i.UserInputType==UT.MouseButton1 or i.UserInputType==UT.Touch then dr,sp,so,mv=true,i.Position,o.Position,false end end)
U.InputChanged:Connect(function(i)if dr and(i.UserInputType==UT.MouseMovement or i.UserInputType==UT.Touch)then local dl=i.Position-sp if dl.Magnitude>6 then mv=true end if mv then o.Position=UDim2.new(so.X.Scale,so.X.Offset+dl.X,so.Y.Scale,so.Y.Offset+dl.Y)end end end)
U.InputEnded:Connect(function(i)if dr and(i.UserInputType==UT.MouseButton1 or i.UserInputType==UT.Touch)then dr=false if not mv then on=not on local y=gu()if y then y.Enabled=on end end end end)
local okUI,errUI=pcall(function()
local W=F:CreateWindow({Name="TOBI HUB",LoadingTitle="TOBI HUB",LoadingSubtitle="v6",ConfigurationSaving={Enabled=false},Discord={Enabled=false},KeySystem=false,Theme=TH})local tg=function(T,a,y,f)local ini=j.t[y]==true if ini then s[y]=true end T:CreateToggle({Name=a,CurrentValue=ini,Callback=function(v)s[y]=v j.t[y]=v or nil sv()if f then f(v)end end})if ini and f then pcall(f,true)end end local sl=function(T,a,y,lo,hi)T:CreateSlider({Name=a,Range={lo,hi},Increment=1,CurrentValue=s[y],Callback=function(v)s[y]=v j.v[y]=v sv()end})end local bt=function(T,a,f)T:CreateButton({Name=a,Callback=f})end local ip=function(T,a,ph,f)T:CreateInput({Name=a,PlaceholderText=ph,RemoveTextAfterFocusLost=false,Callback=function(v)if v~=""then f(v)end end})end local ct=function(k)return W:CreateTab(k,4483362458)end local T1,T2,T3,T4,T5,T6,T7,T8,T9,T10,T11,T12=ct(tr"Movimento"),ct(tr"Visual"),ct(tr"Protecao"),ct(tr"Automacao"),ct(tr"Animacoes"),ct(tr"Suporte"),ct(tr"Config"),ct("Anti-Lag"),ct("MM2"),ct("Brookhaven"),ct("Forsaken"),ct("Blox Fruits")
tg(T1,"WalkSpeed","sp",function(v)if not v then local u=h()if u then u.WalkSpeed=16 end end end)sl(T1,tr"Velocidade","spv",16,300)tg(T1,"JumpPower","jp",function(v)if not v then local u=h()if u then u.JumpPower=50 end end end)sl(T1,tr"Pulo","jpv",50,300)tg(T1,tr"Fly","fl")sl(T1,tr"VelocidadeVoo","fv",10,300)tg(T1,tr"Noclip","nc")tg(T1,tr"PuloInfinito","ij")
tg(T2,tr"ESP","es",function(v)if not v then for _,x in pairs(s.e)do d(x[1])d(x[2])end s.e={}end end)tg(T2,tr"Aimbot","am")tg(T2,tr"Hitbox","hb",function(v)if not v then q(function(x)local y=x.Character:FindFirstChild(HR)if y then y.Size=z(2,2,1)y.Transparency=1 end end)end end)sl(T2,tr"TamanhoHitbox","hv",2,50)
tg(T3,tr"AntiTudo","aa",function(v)s.af,s.as,s.av,s.ar=v,v,v,v st(v)end)tg(T3,tr"AntiFling","af")tg(T3,tr"AntiSit","as",st)tg(T3,tr"AntiVoid","av")tg(T3,tr"AntiRagdoll","ar",st)
tg(T4,tr"Walkfling","wf")ip(T4,tr"FlingJogador",tr"FlingPH",fg)tg(T4,tr"ClickTP","tp")tg(T4,tr"TPAll","ta")ip(T4,tr"IrAte",tr"IrAtePH",function(v)local x,o=pl(v),r()local y=x and x.Character:FindFirstChild(HR)if o and y then o.CFrame=y.CFrame*CFrame.new(0,0,3)end end)tg(T4,tr"FullBright","fb")bt(T4,tr"AntiAFK",function()pcall(function()for _,x in getconnections(p.Idled)do x:Disable()end end)local v=e"VirtualUser"p.Idled:Connect(function()v:CaptureController()v:ClickButton2(Vector2.new())end)end)
for n0,m in pairs(PK)do bt(T5,"Pacote "..n0,function()an(m)end)end bt(T5,tr"RestaurarAnim",function()for k,v in pairs(s.oa)do sa(k,v,true)end s.an={}ra()end)local cp=function(t)nf(pcall(setclipboard,t)and tr"Copiado"or t)end
local function fmtrem(rr)local D=DLs[LANG]or DLs.pt if not rr then return LANG=="en"and"no key confirmed yet"or(LANG=="es"and"ninguna key confirmada aun"or"nenhuma key confirmada ainda")end if rr>1e15 then return D[FOREVER]or"FOREVER"end if rr<=0 then return LANG=="en"and"expired"or"expirada"end local dd=math.floor(rr/86400)local hh=math.floor((rr%86400)/3600)local mm=math.floor((rr%3600)/60)local u1,u2,u3=LANG=="en"and"d "or"d ",LANG=="en"and"h "or"h ",LANG=="en"and" min left"or" min restantes"local suf=LANG=="en"and" left"or" restantes" if dd>0 then return dd..u1..hh..u2..suf elseif hh>0 then return hh..u2..mm.."m"..suf else return mm..u3 end end
local rem=j.keyexp and(j.keyexp-os.time())
T6:CreateParagraph({Title=tr"Dono",Content="bruxokamado"})T6:CreateParagraph({Title=tr"Devs",Content="bruxokamado e Claude (Anthropic)"})T6:CreateParagraph({Title=tr"SuporteT",Content="Catnap Hub\n"..D2.."\n"..DC.."\nID Roblox: 8710564279"})T6:CreateParagraph({Title=tr"DiscordDonoT",Content=D1})T6:CreateParagraph({Title=tr"NovidadesT",Content=tr"NovidadesVal"..fmtrem(rem)})
ip(T6,tr"ConfirmarKeyT",tr"ConfirmarKeyPH",function(v)local dd=KD[v]if dd then j.keyv=v j.keyexp=(dd>=FOREVER and dd or os.time()+dd)sv()nf(tr"KeyConfirmadaMsg"..((DLs[LANG]or DLs.pt)[dd]or"?"))else nf(tr"KeyInvalidaMsg")end end)bt(T6,tr"CopiarIDBtn",function()cp("8710564279")end)bt(T6,tr"CopiarDiscordDonoBtn",function()cp(D1)end)bt(T6,tr"CopiarDiscordCatnapBtn",function()cp(D2)end)bt(T6,tr"CopiarUsuarioBtn",function()cp(DC)end)bt(T6,tr"ApagarConfigBtn",function()j.t,j.v,j.img={},{},nil pcall(delfile,CF)nf"OK"end)
bt(T7,tr"TirarFoto",function()local ok=pcall(function()e"StarterGui":TakeScreenshot()end)nf(ok and tr"FotoOkMsg"or tr"FotoErroMsg")end)
T7:CreateParagraph({Title=tr"IdiomaT",Content=tr"IdiomaDesc"})bt(T7,tr"BtnPT",function()j.lang="pt"sv()nf(tr"IdiomaSetMsg".."Portugues")end)bt(T7,tr"BtnEN",function()j.lang="en"sv()nf(tr"IdiomaSetMsg"..""..  "English")end)bt(T7,tr"BtnES",function()j.lang="es"sv()nf(tr"IdiomaSetMsg"..""..  "Espanol")end)
T7:CreateParagraph({Title=tr"CorT",Content=tr"CorDesc"})bt(T7,"🟪 "..tr"BtnRoxo",function()j.theme="roxo"sv()pcall(function()F:ChangeTheme(THEMES.roxo)end)nf(tr"CorSetMsg"..tr"BtnRoxo")end)bt(T7,"🟦 "..tr"BtnAzul",function()j.theme="azul"sv()pcall(function()F:ChangeTheme(THEMES.azul)end)nf(tr"CorSetMsg"..tr"BtnAzul")end)bt(T7,"🟩 "..tr"BtnVerde",function()j.theme="verde"sv()pcall(function()F:ChangeTheme(THEMES.verde)end)nf(tr"CorSetMsg"..tr"BtnVerde")end)bt(T7,"🟥 "..tr"BtnVermelho",function()j.theme="vermelho"sv()pcall(function()F:ChangeTheme(THEMES.vermelho)end)nf(tr"CorSetMsg"..tr"BtnVermelho")end)bt(T7,"☁️ "..tr"BtnAkatsuki",function()j.theme="akatsuki"sv()pcall(function()F:ChangeTheme(THEMES.akatsuki)end)nf(tr"CorSetMsg"..tr"BtnAkatsuki")end)
ip(T6,tr"ImagemBotaoT",tr"ImagemBotaoPH",ti)
T6:CreateParagraph({Title="Skins prontas",Content="Clica numa pra trocar o botao e o fundo do menu de uma vez"})
local SKINS={"https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin1.png","https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin2.png","https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin3.png","https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin4.png","https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/refs/heads/main/skin5.png"}
for i0,u0 in ipairs(SKINS)do bt(T6,"Skin "..i0,function()ti(u0)pcall(function()F:SetBg(u0)end)nf("Skin "..i0.." aplicada")end)end
local alApply=function()for _,x in ipairs(w:GetDescendants())do local cn=x.ClassName if s.alpart and(cn=="ParticleEmitter"or cn=="Trail"or cn=="Beam"or cn=="Fire"or cn=="Smoke"or cn=="Sparkles")then pcall(function()x.Enabled=false end)end if s.allight and(cn=="PointLight"or cn=="SpotLight"or cn=="SurfaceLight")then pcall(function()x.Enabled=false end)end if s.alsound and cn=="Sound"then pcall(function()x.Volume=0 end)end end end
w.DescendantAdded:Connect(function()if s.alpart or s.allight or s.alsound then task.wait()pcall(alApply)end end)
task.spawn(function()while true do task.wait(3)if s.alpart or s.allight or s.alsound then pcall(alApply)end end end)
local function alUndo(cn0)for _,x in ipairs(w:GetDescendants())do local cn=x.ClassName if cn==cn0 then pcall(function()if cn=="Sound"then x.Volume=.5 else x.Enabled=true end end)end end end
tg(T8,"Qualidade grafica minima","alq",function(v)pcall(function()settings().Rendering.QualityLevel=v and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic end)end)
tg(T8,"Desligar sombras","alsh",function(v)pcall(function()L.GlobalShadows=not v end)end)
tg(T8,"Desligar neblina/distancia de neblina","alfog",function(v)pcall(function()if v then s.alfogv=L.FogEnd L.FogEnd=1e9 else L.FogEnd=s.alfogv or 1e4 end end)end)
tg(T8,"Desligar particulas/trilhas/fogo/fumaca","alpart",function(v)if v then pcall(alApply)else alUndo"ParticleEmitter"alUndo"Trail"alUndo"Beam"alUndo"Fire"alUndo"Smoke"alUndo"Sparkles"end end)
tg(T8,"Desligar luzes extras (point/spot/surface)","allight",function(v)if v then pcall(alApply)else alUndo"PointLight"alUndo"SpotLight"alUndo"SurfaceLight"end end)
tg(T8,"Desligar som ambiente/efeitos","alsound",function(v)if v then pcall(alApply)else alUndo"Sound"end end)
tg(T8,"Desligar efeitos de pos-processamento (blur/bloom/etc)","alpost",function(v)for _,x in ipairs(L:GetChildren())do if x:IsA"PostEffect"then pcall(function()x.Enabled=not v end)end end end)
tg(T8,"Reduzir distancia de streaming (carrega menos mapa)","alstream",function(v)pcall(function()w.StreamingEnabled=true w.StreamingTargetRadius=v and 128 or 1024 w.StreamingMinRadius=v and 64 or 128 end)end)
tg(T8,"Desligar texturas/decalques","aldecal",function(v)for _,x in ipairs(w:GetDescendants())do if x:IsA"Decal"or x:IsA"Texture"then pcall(function()x.Transparency=v and 1 or 0 end)end end end)
tg(T8,"Congelar animacoes de outros jogadores","alanim",function(v)q(function(x)local u=x.Character and x.Character:FindFirstChildOfClass"Humanoid"if u then pcall(function()u.AnimatorThrottling=v and Enum.AnimatorThrottlingMode.Disabled or Enum.AnimatorThrottlingMode.Default end)end end)end)
local function alHideOthers(v)q(function(x)local c=x.Character if c then for _,part in ipairs(c:GetDescendants())do if part:IsA"BasePart"then pcall(function()part.LocalTransparencyModifier=v and 1 or 0 end)elseif part:IsA"Decal"then pcall(function()part.Transparency=v and 1 or 0 end)end end end end)end
tg(T8,"Esconder outros personagens (so o seu fica visivel)","alho",alHideOthers)
task.spawn(function()while true do task.wait(2)if s.alho then pcall(alHideOthers,true)end end end)
bt(T8,"Modo baixo consumo (liga tudo de uma vez)",function()pcall(function()settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)pcall(function()L.GlobalShadows=false end)s.alpart,j.t.alpart=true,true s.allight,j.t.allight=true,true s.alsound,j.t.alsound=true,true pcall(alApply)for _,x in ipairs(L:GetChildren())do if x:IsA"PostEffect"then pcall(function()x.Enabled=false end)end end pcall(function()w.StreamingEnabled=true w.StreamingTargetRadius=128 w.StreamingMinRadius=64 end)sv()nf"Modo baixo consumo ativado"end)
bt(T8,"Restaurar tudo (desliga anti-lag)",function()s.alpart,s.allight,s.alsound=false,false,false j.t.alpart,j.t.allight,j.t.alsound=nil,nil,nil pcall(function()settings().Rendering.QualityLevel=Enum.QualityLevel.Automatic end)pcall(function()L.GlobalShadows=true end)alUndo"ParticleEmitter"alUndo"Trail"alUndo"Beam"alUndo"Fire"alUndo"Smoke"alUndo"Sparkles"alUndo"PointLight"alUndo"SpotLight"alUndo"SurfaceLight"alUndo"Sound"for _,x in ipairs(L:GetChildren())do if x:IsA"PostEffect"then pcall(function()x.Enabled=true end)end end pcall(function()w.StreamingTargetRadius=1024 w.StreamingMinRadius=128 end)sv()nf"Restaurado"end)
local mm2E={}
local function mm2Color(tm)if tm=="Murderer"then return Color3.fromRGB(255,60,60)elseif tm=="Sheriff"then return Color3.fromRGB(70,140,255)else return Color3.fromRGB(80,220,120)end end
local function mm2Clear()for _,f in pairs(mm2E)do d(f[1])d(f[2])end mm2E={}end
local function mm2Apply()for _,x in ipairs(b:GetPlayers())do if x~=p and x.Character then local tm=x.Team and x.Team.Name or"?"if(s.mm2only=="murderer"and tm~="Murderer")or(s.mm2only=="sheriff"and tm~="Sheriff")then local f=mm2E[x]if f then d(f[1])d(f[2])mm2E[x]=nil end else local y=x.Character:FindFirstChild(HR)local f=mm2E[x]if y and not(f and f[1].Adornee==y)then d(f and f[1])d(f and f[2])local a=I("BoxHandleAdornment",C)a.Adornee=y a.Size=z(4,6,1)a.AlwaysOnTop=true a.ZIndex=1 a.Transparency=.5 a.Color3=mm2Color(tm)local bbg=I("BillboardGui",C)bbg.Adornee=y bbg.Size=UDim2.new(0,110,0,16)bbg.AlwaysOnTop=true bbg.StudsOffset=z(0,4,0)local tl=I("TextLabel",bbg)tl.Size=UDim2.new(1,0,1,0)tl.BackgroundTransparency=1 tl.TextColor3=Color3.new(1,1,1)tl.TextScaled=true tl.Text=x.Name.." ["..tm.."]"mm2E[x]={a,bbg}end end end end end
tg(T9,"ESP por time (vermelho=assassino, azul=sheriff, verde=inocente)","mm2esp",function(v)if not v then mm2Clear()end end)
bt(T9,"ESP so do assassino",function()s.mm2only="murderer"mm2Clear()nf"ESP filtrado: so assassino"end)
bt(T9,"ESP so do sheriff",function()s.mm2only="sheriff"mm2Clear()nf"ESP filtrado: so sheriff"end)
bt(T9,"ESP de todo mundo de novo",function()s.mm2only=nil mm2Clear()nf"ESP normal"end)
task.spawn(function()while true do R.Heartbeat:Wait()if s.mm2esp then pcall(mm2Apply)end end end)
b.PlayerRemoving:Connect(function(x)local f=mm2E[x]if f then d(f[1])d(f[2])mm2E[x]=nil end end)
p:GetPropertyChangedSignal"Team":Connect(function()if s.mm2rolenotify then nf("Seu papel agora: "..(p.Team and p.Team.Name or"?"))end end)
tg(T9,"Avisar quando meu papel mudar","mm2rolenotify")
task.spawn(function()while true do task.wait(1)if s.mm2radar then local o=r()if o then for _,x in ipairs(b:GetPlayers())do if x~=p and x.Team and x.Team.Name=="Murderer"and x.Character then local hd=x.Character:FindFirstChild(HR)if hd then local dd=(hd.Position-o.Position).Magnitude if dd<30 then nf("⚠️ Assassino por perto! ("..math.floor(dd).." studs)")end end end end end end end end)
tg(T9,"Radar de assassino (avisa quando perto)","mm2radar")
bt(T9,"TP ate a faca (se tiver caida no mapa)",function()local k=w:FindFirstChild("Knife",true)local o=r()if not o then return end if k and k:IsA"BasePart"then o.CFrame=k.CFrame+z(0,3,0)elseif k and k.PrimaryPart then o.CFrame=k.PrimaryPart.CFrame+z(0,3,0)else nf"Faca nao encontrada no mapa agora"end end)
bt(T9,"TP ate a arma do sheriff (se tiver caida)",function()local k=w:FindFirstChild("Gun",true)local o=r()if not o then return end if k and k:IsA"BasePart"then o.CFrame=k.CFrame+z(0,3,0)elseif k and k.PrimaryPart then o.CFrame=k.PrimaryPart.CFrame+z(0,3,0)else nf"Arma nao encontrada no mapa agora"end end)
local function mm2Coins()local l={}for _,x in ipairs(w:GetDescendants())do if x:IsA"BasePart"and x.Name:lower():find("coin",1,true)then l[#l+1]=x end end return l end
bt(T9,"TP ate a moeda mais perto",function()local o=r()if not o then return end local best,bd for _,cn in ipairs(mm2Coins())do local dd=(cn.Position-o.Position).Magnitude if not bd or dd<bd then best,bd=cn,dd end end if best then o.CFrame=best.CFrame+z(0,2,0)else nf"Nenhuma moeda encontrada perto"end end)
tg(T9,"Ima de moedas (puxa moedas proximas ate voce -- so funciona se a parte for do cliente)","mm2magnet")
task.spawn(function()while true do task.wait(.5)if s.mm2magnet then local o=r()if o then for _,cn in ipairs(mm2Coins())do pcall(function()if(cn.Position-o.Position).Magnitude<40 then cn.CFrame=CFrame.new(o.Position)end end)end end end end end)
bt(T9,"Contar jogadores por time agora",function()local c={Innocent=0,Sheriff=0,Murderer=0}for _,x in ipairs(b:GetPlayers())do local tm=x.Team and x.Team.Name if tm and c[tm]~=nil then c[tm]=c[tm]+1 end end nf("Inocentes: "..c.Innocent.." | Sheriff: "..c.Sheriff.." | Assassino: "..c.Murderer)end)
T9:CreateParagraph({Title="Dica",Content="O ESP e o radar usam o Time (Team) de cada jogador pra saber quem e assassino/sheriff -- igual o placar do MM2 ja mostra. Se a faca/arma/moeda nao forem encontradas, pode ser que o MM2 tenha mudado o nome delas numa atualizacao -- avisa que eu ajusto."})
local function bhVehicles()local l={}for _,x in ipairs(w:GetDescendants())do if x:IsA"VehicleSeat"then l[#l+1]=x end end return l end
local bhE={}
local function bhClear()for _,f in pairs(bhE)do d(f[1])d(f[2])end bhE={}end
local function bhApply()local seen={}for _,x in ipairs(bhVehicles())do seen[x]=true local f=bhE[x]if not(f and f[1].Adornee==x)then d(f and f[1])d(f and f[2])local a=I("BoxHandleAdornment",C)a.Adornee=x a.Size=x.Size+z(1,1,1)a.AlwaysOnTop=true a.ZIndex=1 a.Transparency=.5 a.Color3=Color3.fromRGB(255,200,60)local bbg=I("BillboardGui",C)bbg.Adornee=x bbg.Size=UDim2.new(0,110,0,16)bbg.AlwaysOnTop=true bbg.StudsOffset=z(0,3,0)local tl=I("TextLabel",bbg)tl.Size=UDim2.new(1,0,1,0)tl.BackgroundTransparency=1 tl.TextColor3=Color3.new(1,1,1)tl.TextScaled=true tl.Text=x.Parent and x.Parent.Name or x.Name bhE[x]={a,bbg}end end for x,f in pairs(bhE)do if not seen[x]then d(f[1])d(f[2])bhE[x]=nil end end end
tg(T10,"ESP de veiculos","bhesp",function(v)if not v then bhClear()end end)
task.spawn(function()while true do task.wait(1)if s.bhesp then pcall(bhApply)end end end)
bt(T10,"TP ate o veiculo mais perto",function()local o=r()if not o then return end local best,bd for _,x in ipairs(bhVehicles())do local dd=(x.Position-o.Position).Magnitude if not bd or dd<bd then best,bd=x,dd end end if best then o.CFrame=best.CFrame+z(0,3,0)else nf"Nenhum veiculo encontrado"end end)
tg(T10,"Entrar automaticamente no veiculo vazio mais perto","bhauto")
task.spawn(function()while true do task.wait(1.5)if s.bhauto then local o=r()if o then local best,bd for _,x in ipairs(bhVehicles())do if not x.Occupant then local dd=(x.Position-o.Position).Magnitude if not bd or dd<bd then best,bd=x,dd end end end if best and bd<60 then o.CFrame=best.CFrame+z(0,2,0)end end end end end)
tg(T10,"Auto-interagir com prompts proximos","bhprompt")
task.spawn(function()while true do task.wait(.5)if s.bhprompt then local o=r()if o then for _,x in ipairs(w:GetDescendants())do if x:IsA"ProximityPrompt"then local pt=x.Parent if pt and pt:IsA"BasePart"and(pt.Position-o.Position).Magnitude<(x.MaxActivationDistance or 10)then pcall(fireproximityprompt,x)end end end end end end end)
bt(T10,"Contar veiculos no mapa agora",function()nf("Veiculos encontrados: "..#bhVehicles())end)
T10:CreateParagraph({Title="Dica",Content="O ESP e a entrada automatica usam VehicleSeat (assento de veiculo), que e padrao do Roblox -- funciona no Brookhaven e em qualquer jogo com veiculos parecidos. O auto-interagir tenta qualquer prompt (ProximityPrompt) por perto."})
local function fkEnemies()local l={}for _,x in ipairs(w:GetDescendants())do if x:IsA"Humanoid"and x.Parent and not b:GetPlayerFromCharacter(x.Parent)then l[#l+1]=x end end return l end
local fkE={}
local function fkClear()for _,f in pairs(fkE)do d(f[1])d(f[2])end fkE={}end
local function fkApply()local seen={}for _,u in ipairs(fkEnemies())do if u.Health>0 then local y=u.Parent:FindFirstChild(HR)if y then seen[u]=true local f=fkE[u]if not(f and f[1].Adornee==y)then d(f and f[1])d(f and f[2])local a=I("BoxHandleAdornment",C)a.Adornee=y a.Size=z(4,6,1)a.AlwaysOnTop=true a.ZIndex=1 a.Transparency=.5 a.Color3=Color3.fromRGB(255,40,40)local bbg=I("BillboardGui",C)bbg.Adornee=y bbg.Size=UDim2.new(0,110,0,16)bbg.AlwaysOnTop=true bbg.StudsOffset=z(0,4,0)local tl=I("TextLabel",bbg)tl.Size=UDim2.new(1,0,1,0)tl.BackgroundTransparency=1 tl.TextColor3=Color3.new(1,1,1)tl.TextScaled=true tl.Text=u.Parent.Name fkE[u]={a,bbg}end end end end for u,f in pairs(fkE)do if not seen[u]then d(f[1])d(f[2])fkE[u]=nil end end end
tg(T11,"ESP de inimigos (NPCs)","fkesp",function(v)if not v then fkClear()end end)
task.spawn(function()while true do task.wait(.5)if s.fkesp then pcall(fkApply)end end end)
task.spawn(function()while true do task.wait(1)if s.fkradar then local o=r()if o then for _,u in ipairs(fkEnemies())do local y=u.Parent:FindFirstChild(HR)if y then local dd=(y.Position-o.Position).Magnitude if dd<25 then nf("⚠️ Inimigo por perto! ("..math.floor(dd).." studs)")end end end end end end end)
tg(T11,"Radar de inimigo proximo","fkradar")
bt(T11,"Contar inimigos vivos agora",function()local c=0 for _,u in ipairs(fkEnemies())do if u.Health>0 then c=c+1 end end nf("Inimigos vivos: "..c)end)
bt(T11,"Ir ate o inimigo mais perto",function()local o=r()if not o then return end local best,bd for _,u in ipairs(fkEnemies())do if u.Health>0 then local y=u.Parent:FindFirstChild(HR)if y then local dd=(y.Position-o.Position).Magnitude if not bd or dd<bd then best,bd=y,dd end end end end if best then o.CFrame=best.CFrame+z(0,3,0)else nf"Nenhum inimigo encontrado"end end)
T11:CreateParagraph({Title="Dica",Content="Detecta qualquer Humanoid que nao seja de jogador (zumbi/killer/NPC) -- funciona bem no Forsaken porque os inimigos la sao assim. Se o jogo mudar como os inimigos sao feitos, pode nao achar nada (so avisa, nao trava o script)."})
local function bfPrompts()local l={}for _,x in ipairs(w:GetDescendants())do if x:IsA"ProximityPrompt"then l[#l+1]=x end end return l end
local bfE={}
local function bfClear()for _,f in pairs(bfE)do d(f[1])d(f[2])end bfE={}end
local function bfApply()local seen={}for _,x in ipairs(bfPrompts())do local pt=x.Parent if pt and pt:IsA"BasePart"then seen[x]=true local f=bfE[x]if not(f and f[1].Adornee==pt)then d(f and f[1])d(f and f[2])local a=I("BoxHandleAdornment",C)a.Adornee=pt a.Size=pt.Size+z(.5,.5,.5)a.AlwaysOnTop=true a.ZIndex=1 a.Transparency=.5 a.Color3=Color3.fromRGB(140,220,255)local bbg=I("BillboardGui",C)bbg.Adornee=pt bbg.Size=UDim2.new(0,130,0,16)bbg.AlwaysOnTop=true bbg.StudsOffset=z(0,2,0)local tl=I("TextLabel",bbg)tl.Size=UDim2.new(1,0,1,0)tl.BackgroundTransparency=1 tl.TextColor3=Color3.new(1,1,1)tl.TextScaled=true tl.Text=(x.ObjectText~=""and x.ObjectText or x.ActionText~=""and x.ActionText or pt.Name)bfE[x]={a,bbg}end end end for x,f in pairs(bfE)do if not seen[x]then d(f[1])d(f[2])bfE[x]=nil end end end
tg(T12,"ESP de interacoes proximas (frutas/baus/NPCs)","bfesp",function(v)if not v then bfClear()end end)
task.spawn(function()while true do task.wait(1)if s.bfesp then pcall(bfApply)end end end)
bt(T12,"TP ate a interacao mais perto",function()local o=r()if not o then return end local best,bd for _,x in ipairs(bfPrompts())do local pt=x.Parent if pt and pt:IsA"BasePart"then local dd=(pt.Position-o.Position).Magnitude if not bd or dd<bd then best,bd=pt,dd end end end if best then o.CFrame=best.CFrame+z(0,3,0)else nf"Nenhuma interacao encontrada perto"end end)
tg(T12,"Auto-interagir automaticamente","bfauto")
task.spawn(function()while true do task.wait(.5)if s.bfauto then local o=r()if o then for _,x in ipairs(bfPrompts())do local pt=x.Parent if pt and pt:IsA"BasePart"and(pt.Position-o.Position).Magnitude<(x.MaxActivationDistance or 10)then pcall(fireproximityprompt,x)end end end end end end)
bt(T12,"Contar interacoes proximas agora",function()nf("Interacoes no mapa: "..#bfPrompts())end)
T12:CreateParagraph({Title="Dica",Content="Essa aba detecta qualquer interacao (ProximityPrompt) no mapa -- frutas, baus, NPCs, etc do Blox Fruits, e funciona tambem em outros jogos que usam esse mesmo sistema do Roblox."})
end)
if not okUI then local em="Erro no menu: "..tostring(errUI)SC(em:sub(1,100))warn("[TOBI HUB] "..em)pcall(function()if setclipboard then setclipboard(em)end end)end

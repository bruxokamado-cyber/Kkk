-- TOBI HUB • JJK MODULE (standalone)
-- Efeitos locais demonstrativos. Não executa backdoors nem altera outros jogadores.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local TextChatService = game:GetService("TextChatService")
local lp = Players.LocalPlayer

local old = (getgenv and getgenv()) or _G
if old.TOBI_JJK_GUI then pcall(function() old.TOBI_JJK_GUI:Destroy() end) end

local gui = Instance.new("ScreenGui")
gui.Name = "TOBI_JJK_STANDALONE"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
gui.Parent = parent
old.TOBI_JJK_GUI = gui

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(330, 430)
frame.Position = UDim2.new(0.5,-165,0.5,-215)
frame.BackgroundColor3 = Color3.fromRGB(12,10,18)
frame.BorderSizePixel = 0
Instance.new("UICorner",frame).CornerRadius=UDim.new(0,14)
local stroke=Instance.new("UIStroke",frame); stroke.Color=Color3.fromRGB(150,35,65); stroke.Thickness=1.5
local title=Instance.new("TextLabel",frame)
title.Size=UDim2.new(1,-50,0,42); title.Position=UDim2.fromOffset(14,5)
title.BackgroundTransparency=1; title.Text="TOBI HUB  •  JJK"; title.TextColor3=Color3.fromRGB(255,225,235)
title.Font=Enum.Font.GothamBold; title.TextSize=19; title.TextXAlignment=Enum.TextXAlignment.Left
local close=Instance.new("TextButton",frame); close.Size=UDim2.fromOffset(32,30); close.Position=UDim2.new(1,-40,0,8)
close.Text="×"; close.TextSize=22; close.TextColor3=Color3.new(1,1,1); close.BackgroundColor3=Color3.fromRGB(100,25,45); Instance.new("UICorner",close)
close.MouseButton1Click:Connect(function() gui:Destroy() end)
local info=Instance.new("TextLabel",frame); info.Size=UDim2.new(1,-24,0,34); info.Position=UDim2.fromOffset(12,47)
info.BackgroundTransparency=1; info.Text="Técnicas e efeitos visuais locais • toque para ativar"; info.TextColor3=Color3.fromRGB(190,175,195); info.Font=Enum.Font.Gotham; info.TextSize=11
local scroll=Instance.new("ScrollingFrame",frame); scroll.Position=UDim2.fromOffset(10,85); scroll.Size=UDim2.new(1,-20,1,-97)
scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=4; scroll.CanvasSize=UDim2.new()
local layout=Instance.new("UIListLayout",scroll); layout.Padding=UDim.new(0,6); layout.SortOrder=Enum.SortOrder.LayoutOrder
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() scroll.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+8) end)

local roster={
{"GOJO SATORU",Color3.fromRGB(65,165,255),{"Infinito","Azul","Vermelho","Roxo • Hollow Purple","Six Eyes","Vazio Ilimitado"}},
{"YUJI ITADORI",Color3.fromRGB(235,75,85),{"Punho Divergente","Black Flash","Sequência de combate","Shrine","Manipulação de Sangue"}},
{"SUKUNA",Color3.fromRGB(180,30,50),{"Dismantle","Cleave","Fornalha","Santuário Malevolente"}},
{"TOJI FUSHIGURO",Color3.fromRGB(140,140,155),{"Inventário Amaldiçoado","Lança Invertida","Corrente de Mil Milhas","Investida"}},
{"MAKI ZENIN",Color3.fromRGB(45,190,125),{"Restrição Celestial","Investida","Golpe com arma","Sentidos aprimorados"}},
{"YUTA OKKOTSU",Color3.fromRGB(190,190,220),{"Rika","Cópia","Energia amaldiçoada","Expansão de Domínio"}},
{"MAHORAGA",Color3.fromRGB(220,185,90),{"Invocação • roda de oito cabos","Adaptação progressiva","Espada da Exterminação","Adaptação a ataques"}},
{"HAKARI",Color3.fromRGB(255,165,40),{"Idle Death Gamble","Jackpot"}},
{"MEGUMI",Color3.fromRGB(90,105,165),{"Dez Sombras","Cães Divinos","Nue","Jardim das Sombras Quiméricas"}},
{"AOI TODO",Color3.fromRGB(220,150,70),{"Boogie Woogie","Troca local","Black Flash"}},
{"MAHITO",Color3.fromRGB(100,190,170),{"Transfiguração Ociosa","Polimorfismo da Alma"}},
{"CHOSO",Color3.fromRGB(175,45,70),{"Manipulação de Sangue","Perfuração Sangrenta","Supernova"}},
{"NANAMI",Color3.fromRGB(210,180,100),{"Proporção 7:3","Horas Extras"}},
{"GETO",Color3.fromRGB(130,95,175),{"Manipulação de Espíritos","Uzumaki"}},
{"JOGO",Color3.fromRGB(235,95,45),{"Erupção vulcânica","Caixão da Montanha de Ferro"}},
{"TOBI / OBITO",Color3.fromRGB(185,35,55),{"Kamui","Distorção espacial","Teleporte visual"}},
{"MADARA UCHIHA",Color3.fromRGB(170,35,45),{"Sharingan","Susanoo","Meteoro"}}
}
local function root()
 local c=lp.Character; return c and c:FindFirstChild("HumanoidRootPart")
end
local function notify(t)
 pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",{Title="TOBI JJK",Text=t,Duration=3}) end)
end
local function effect(color,big)
 local r=root(); if not r then notify("Personagem ainda não carregou."); return end
 local p=Instance.new("Part"); p.Name="TOBI_JJK_LocalEffect"; p.Shape=Enum.PartType.Ball
 p.Anchored=true; p.CanCollide=false; p.Material=Enum.Material.Neon; p.Color=color
 p.Transparency=.2; p.Size=Vector3.new(1,1,1); p.CFrame=r.CFrame; p.Parent=workspace
 TweenService:Create(p,TweenInfo.new(.65,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.new(big,big,big),Transparency=1}):Play()
 Debris:AddItem(p,.8)
 local ring=Instance.new("Part"); ring.Name="TOBI_JJK_LocalEffect"; ring.Shape=Enum.PartType.Cylinder
 ring.Anchored=true; ring.CanCollide=false; ring.Material=Enum.Material.Neon; ring.Color=color
 ring.Transparency=.25; ring.Size=Vector3.new(.15,2,2); ring.CFrame=r.CFrame*CFrame.new(0,-2.5,0)*CFrame.Angles(0,0,math.rad(90)); ring.Parent=workspace
 TweenService:Create(ring,TweenInfo.new(.8,Enum.EasingStyle.Quart),{Size=Vector3.new(.15,big*1.4,big*1.4),Transparency=1}):Play()
 Debris:AddItem(ring,1)
end
for _,entry in ipairs(roster) do
 local name,color,moves=entry[1],entry[2],entry[3]
 local header=Instance.new("TextLabel",scroll); header.Size=UDim2.new(1,-4,0,27); header.BackgroundColor3=Color3.fromRGB(35,20,32)
 header.Text="  ✦ "..name; header.TextColor3=color; header.Font=Enum.Font.GothamBold; header.TextSize=13; header.TextXAlignment=Enum.TextXAlignment.Left; Instance.new("UICorner",header).CornerRadius=UDim.new(0,7)
 for _,move in ipairs(moves) do
  local b=Instance.new("TextButton",scroll); b.Size=UDim2.new(1,-4,0,31); b.BackgroundColor3=Color3.fromRGB(25,22,32)
  b.Text=move; b.TextColor3=Color3.fromRGB(240,235,245); b.Font=Enum.Font.Gotham; b.TextSize=12; Instance.new("UICorner",b).CornerRadius=UDim.new(0,7)
  b.MouseButton1Click:Connect(function()
   if name=="MAHORAGA" and move:find("Invocação") then
    local r=root()
    if r then pcall(function() TextChatService:DisplayBubble(r,"Com este tesouro, eu invoco...") end) end
   end
   local size=(move:find("Roxo") or move:find("Domínio") or move:find("Meteoro") or move:find("Uzumaki")) and 18 or 10
   effect(color,size); notify(name.." • "..move.." (efeito visual local)")
  end)
 end
end
local clear=Instance.new("TextButton",scroll); clear.Size=UDim2.new(1,-4,0,32); clear.BackgroundColor3=Color3.fromRGB(100,25,45)
clear.Text="LIMPAR EFEITOS"; clear.TextColor3=Color3.new(1,1,1); clear.Font=Enum.Font.GothamBold; clear.TextSize=12; Instance.new("UICorner",clear)
clear.MouseButton1Click:Connect(function()
 for _,o in ipairs(workspace:GetChildren()) do if o.Name=="TOBI_JJK_LocalEffect" then o:Destroy() end end
 notify("Efeitos removidos.")
end)
notify("Módulo JJK aberto.")

--[[
 PEDRO E EDW v2 REMASTERED
 Key: 123KKK
 Mobile + PC | R6 + R15
]]
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local lp=Players.LocalPlayer
if _G.PEDROEDW and _G.PEDROEDW.Destroy then pcall(_G.PEDROEDW.Destroy) end
local A={Connections={}}
_G.PEDROEDW=A
local function connect(s,f) local c=s:Connect(f); table.insert(A.Connections,c); return c end
local gui=Instance.new("ScreenGui")
gui.Name="PedroEdwV2"; gui.ResetOnSpawn=false; gui.Parent=lp:WaitForChild("PlayerGui"); A.Gui=gui
local blue=Color3.fromRGB(0,145,255)
local dark=Color3.fromRGB(12,17,30)
local white=Color3.fromRGB(245,245,255)
local gate=Instance.new("Frame"); gate.Size=UDim2.fromOffset(290,165); gate.Position=UDim2.new(.5,-145,.5,-82); gate.BackgroundColor3=dark; gate.Parent=gui
Instance.new("UICorner",gate).CornerRadius=UDim.new(0,14)
local gs=Instance.new("UIStroke",gate); gs.Color=blue; gs.Thickness=2
local gt=Instance.new("TextLabel"); gt.Size=UDim2.new(1,0,0,42); gt.BackgroundTransparency=1; gt.Text="PEDRO E EDW | KEY"; gt.TextColor3=white; gt.Font=Enum.Font.GothamBold; gt.TextSize=18; gt.Parent=gate
local keybox=Instance.new("TextBox"); keybox.Size=UDim2.new(1,-28,0,38); keybox.Position=UDim2.fromOffset(14,52); keybox.PlaceholderText="Enter key"; keybox.Text=""; keybox.ClearTextOnFocus=false; keybox.BackgroundColor3=Color3.fromRGB(25,37,58); keybox.TextColor3=white; keybox.Font=Enum.Font.Gotham; keybox.TextSize=16; keybox.Parent=gate; Instance.new("UICorner",keybox).CornerRadius=UDim.new(0,8)
local submit=Instance.new("TextButton"); submit.Size=UDim2.new(1,-28,0,38); submit.Position=UDim2.fromOffset(14,103); submit.Text="UNLOCK"; submit.BackgroundColor3=blue; submit.TextColor3=white; submit.Font=Enum.Font.GothamBold; submit.TextSize=14; submit.Parent=gate; Instance.new("UICorner",submit).CornerRadius=UDim.new(0,8)
local function build()
 gate:Destroy()
 local main=Instance.new("Frame"); main.Size=UDim2.fromOffset(340,390); main.Position=UDim2.new(.5,-170,.5,-195); main.BackgroundColor3=dark; main.Parent=gui; A.Main=main
 Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
 local stroke=Instance.new("UIStroke",main); stroke.Color=blue; stroke.Thickness=2
 local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,0,0,48); title.BackgroundColor3=Color3.fromRGB(15,30,55); title.Text="PEDRO E EDW v2"; title.TextColor3=white; title.TextSize=21; title.Font=Enum.Font.GothamBold; title.Parent=main; Instance.new("UICorner",title).CornerRadius=UDim.new(0,12)
 local tabs=Instance.new("Frame"); tabs.Position=UDim2.fromOffset(8,58); tabs.Size=UDim2.new(1,-16,0,42); tabs.BackgroundTransparency=1; tabs.Parent=main
 local tl=Instance.new("UIListLayout",tabs); tl.FillDirection=Enum.FillDirection.Horizontal; tl.Padding=UDim.new(0,4)
 local content=Instance.new("ScrollingFrame"); content.Position=UDim2.fromOffset(10,108); content.Size=UDim2.new(1,-20,1,-118); content.BackgroundColor3=Color3.fromRGB(19,26,42); content.BorderSizePixel=0; content.ScrollBarThickness=4; content.AutomaticCanvasSize=Enum.AutomaticSize.Y; content.Parent=main
 local layout=Instance.new("UIListLayout",content); layout.Padding=UDim.new(0,7)
 local function clear() for _,v in ipairs(content:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end end
 local function button(t,fn) local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-10,0,42); b.BackgroundColor3=Color3.fromRGB(30,45,70); b.TextColor3=white; b.Text=t; b.TextSize=14; b.Font=Enum.Font.GothamBold; b.Parent=content; Instance.new("UICorner",b).CornerRadius=UDim.new(0,8); b.MouseButton1Click:Connect(fn); return b end
 local function playerTab()
  clear()
  button("Speed ON / OFF",function() local h=lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=h.WalkSpeed==16 and 32 or 16 end end)
  button("Infinite Jump ON / OFF",function() A.InfiniteJump=not A.InfiniteJump end)
  button("Respawn",function() local h=lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h.Health=0 end end)
 end
 local function flyTab()
  clear()
  button("Fly ON / OFF",function()
   A.Fly=not A.Fly; local ch=lp.Character; local root=ch and ch:FindFirstChild("HumanoidRootPart"); if not root then A.Fly=false; return end
   if A.Fly then local bv=Instance.new("BodyVelocity"); bv.Name="PEDRO_FLY"; bv.MaxForce=Vector3.new(1e5,1e5,1e5); bv.Parent=root; A.FlyVelocity=bv
   elseif A.FlyVelocity then A.FlyVelocity:Destroy(); A.FlyVelocity=nil end
  end)
 end
 local function adminTab() clear(); button("Fullbright ON / OFF",function() local L=game:GetService("Lighting"); A.Bright=not A.Bright; L.Brightness=A.Bright and 3 or 1; L.ClockTime=A.Bright and 14 or 12 end) end
 local function forsakenTab() clear(); button("Forsaken ESP (local toggle)",function() A.ForsakenESP=not A.ForsakenESP end) end
 local function mm2Tab() clear(); button("MM2 ESP (local toggle)",function() A.MM2ESP=not A.MM2ESP end) end
 local pages={Fly=flyTab,Player=playerTab,Forsaken=forsakenTab,MM2=mm2Tab,Admin=adminTab}
 for name,fn in pairs(pages) do local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(62,36); b.BackgroundColor3=blue; b.Text=name; b.TextColor3=white; b.TextSize=11; b.Font=Enum.Font.GothamBold; b.Parent=tabs; Instance.new("UICorner",b).CornerRadius=UDim.new(0,7); b.MouseButton1Click:Connect(fn) end
 local dragging,dragStart,startPos
 connect(title.InputBegan,function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position; startPos=main.Position end end)
 connect(UIS.InputChanged,function(input) if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then local d=input.Position-dragStart; main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y) end end)
 connect(UIS.InputEnded,function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
 local circle=Instance.new("TextButton"); circle.Size=UDim2.fromOffset(58,58); circle.Position=UDim2.new(0,20,.5,0); circle.BackgroundColor3=blue; circle.Text="PE"; circle.TextColor3=white; circle.TextSize=20; circle.Font=Enum.Font.GothamBold; circle.Visible=false; circle.Parent=gui; Instance.new("UICorner",circle).CornerRadius=UDim.new(1,0)
 local function hideUI() main.Visible=false; circle.Visible=true end
 local function showUI() main.Visible=true; circle.Visible=false end
 local last=0
 connect(title.InputBegan,function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then local now=os.clock(); if now-last<.35 then hideUI() end; last=now end end)
 circle.MouseButton1Click:Connect(showUI)
 connect(UIS.JumpRequest,function() if A.InfiniteJump then local h=lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
 connect(RunService.Heartbeat,function()
  if not A.Fly or not A.FlyVelocity then return end
  local cam=workspace.CurrentCamera; if not cam then return end
  local dir=Vector3.zero
  if UIS:IsKeyDown(Enum.KeyCode.W) then dir+=cam.CFrame.LookVector end
  if UIS:IsKeyDown(Enum.KeyCode.S) then dir-=cam.CFrame.LookVector end
  if UIS:IsKeyDown(Enum.KeyCode.A) then dir-=cam.CFrame.RightVector end
  if UIS:IsKeyDown(Enum.KeyCode.D) then dir+=cam.CFrame.RightVector end
  if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.yAxis end
  if dir.Magnitude>0 then dir=dir.Unit end
  A.FlyVelocity.Velocity=dir*60
 end)
end
submit.MouseButton1Click:Connect(function()
 if string.upper((keybox.Text:gsub("%s","")))=="123KKK" then build()
 else keybox.Text=""; keybox.PlaceholderText="Invalid key" end
end)
function A.Destroy()
 for _,c in ipairs(A.Connections) do pcall(function() c:Disconnect() end) end
 if A.FlyVelocity then A.FlyVelocity:Destroy() end
 if gui then gui:Destroy() end
 _G.PEDROEDW=nil
end
print("PEDRO E EDW v2 loaded")

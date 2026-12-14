local ok, err = xpcall(function()
-- HORIZON // 9.2.1 (Rayfield Gen2 interface)
-- Game-first dashboard. Use only in experiences where permitted.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local VERSION = "9.2.1"

-- DOORS-specific panels are registered below using the official universe ID.


-- Clean up a previously loaded copy, including its local effects.
local old = pg:FindFirstChild("HorizonSession")
if old then
    local stop = old:FindFirstChild("Stop")
    if stop and stop:IsA("BindableFunction") then pcall(function() stop:Invoke() end) end
    if old.Parent then old:Destroy() end
end
-- Native game-first dashboard. All screen controls are local.
local c=Color3.fromHex
local function make(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end

for _,n in ipairs({"HorizonDashboard","HorizonOverlay"}) do local g=pg:FindFirstChild(n); if g then g:Destroy() end end
for _,n in ipairs({"HorizonDoorsOutlines","HorizonHeistOutlines"}) do local g=workspace:FindFirstChild(n); if g then g:Destroy() end end
do local g=Lighting:FindFirstChild("HorizonColor"); if g then g:Destroy() end end
local createDashboard=(function()
-- Horizon Rayfield Gen2 adapter, based on the supplied 9.1 interface.
return function()
    local UIS=game:GetService("UserInputService")
    local HttpService=game:GetService("HttpService")
    local StarterGui=game:GetService("StarterGui")
    local c=Color3.fromHex
    local gameName=(game.GameId==2440500124 or game.PlaceId==6516141723) and "DOORS" or ((game.GameId==16680835 or game.PlaceId==21532277 or game.PlaceId==1242009557) and "Notoriety" or nil)
    local okLoad,Rayfield=pcall(function() return loadstring(game:HttpGet("https://sirius.menu/gen2"))() end)
    if not okLoad or type(Rayfield)~="table" then error("Could not download Rayfield Gen2: "..tostring(Rayfield)) end
    local T={bg=c("#151517"),line=c("#38383A"),text=c("#FFFFFF"),sub=c("#9A9AA0"),faint=c("#636366")}
    local family=pcall(function() return Enum.Font.BuilderSans end) and "rbxasset://fonts/families/BuilderSans.json" or "rbxasset://fonts/families/GothamSSm.json"
    local FONT={regular=Font.new(family,Enum.FontWeight.Regular),medium=Font.new(family,Enum.FontWeight.Medium),semibold=Font.new(family,Enum.FontWeight.SemiBold),bold=Font.new(family,Enum.FontWeight.Bold)}
    local THEME_IDS={Default="default",Cobalt="cobalt",Ember="ember",Amethyst="amethyst",Frost="frost",Rose="rose"}
    local THEMES={"Default","Cobalt","Ember","Amethyst","Frost","Rose"}
    local prefs={values={},theme="Default",menuKey="RightShift",configs={}}
    local filename="HorizonPreferences_rayfield.json"
    if type(readfile)=="function" then
        local ok,data=pcall(function() return HttpService:JSONDecode(readfile(filename)) end)
        if ok and type(data)=="table" then
            if type(data.values)=="table" then prefs.values=data.values end
            if type(data.theme)=="string" and THEME_IDS[data.theme] then prefs.theme=data.theme end
            if type(data.menuKey)=="string" and pcall(function() return Enum.KeyCode[data.menuKey] end) then prefs.menuKey=data.menuKey end
            if type(data.configs)=="table" then prefs.configs=data.configs end
        end
    end
    local pending=false
    local function save()
        if pending or type(writefile)~="function" then return end
        pending=true
        task.delay(.25,function() pending=false; pcall(function() writefile(filename,HttpService:JSONEncode(prefs)) end) end)
    end
    local IMG={home=110908061043900,case=119696465247383,running=89759466188696,safe=131949849590358,magic=134561599449883,handStars=77864301483163,walking=133190246297220,ghost=98147715916360,siren=80264845612183,eye=111781708911036,tuning=106185406308820,key=93569468678423,sun=117590500180033,target=71083101429210,stars=117722835180948,cpu=92919014193893,camera=87068166927681,palette=135940003948216,globe=87049589839481,settings=140704441124047,gamepad=132228762224767,widget=124133264580702,bell=117594985029884,check=82820801644879,danger=111725057016862,info=94529541997278}
    local tabIcons={Run="running",Heist="case",Loot="safe",Bags="safe",Interaction="handStars",Automation="magic",Alerts="siren",Stealth="ghost",ESP="eye",["ESP options"]="tuning",Puzzles="key",Visuals="sun",Combat="target",Player="walking",Settings="settings",Home="home",["Silent Aim"]="target",Config="settings"}
    local win=Rayfield:CreateWindow({name="Horizon",subtitle=gameName and (gameName.." edition") or "Universal edition",icon=IMG.stars,theme=THEME_IDS[prefs.theme],sidebarLayout=true})
    local Window={destroyed=false,Theme=T,Font=FONT,Themes=THEMES,connections={}}
    local order={Home={},Game={},Universal={}}
    local pages,restore,configItems={},{},{}
    local function proxy()
        local px={real=nil,pending=nil}
        function px:Set(v)
            if self.real then
                local ok,e=pcall(function() self.real:Set(self.isDropdown and tostring(v) or v) end)
                if not ok then warn("[Horizon] control update: "..tostring(e)) end
            else self.pending=v end
        end
        function px:Select(v) self:Set(v) end
        function px:Get() return self.value end
        function px:SetDescription(text)
            self.desc=text
            if self.real then pcall(function() self.real:SetDescription(text) end) end
        end
        return px
    end
    local function register(key,px,o) if not o.NoConfig then table.insert(configItems,{key=key,px=px}) end end
    local function addOp(p,kind,fn) table.insert(p.ops,{kind=kind,fn=fn}) end
    local function page(which,name)
        local id=which..":"..name
        if pages[id] then return pages[id] end
        local p={name=name,which=which,ops={}}
        pages[id]=p
        if which~="Game" or gameName then table.insert(order[which],p) end
        local function key(t) return which..":"..(which=="Game" and (gameName or "Other") or "Universal")..":"..name..":"..t end
        local function flag(t) return (key(t):gsub("[^%w]","")) end
        local function flush(px) if px.pending~=nil then local v=px.pending; px.pending=nil; px:Set(v) end end
        function p:Button(o)
            local px=proxy(); px.desc=o.Desc or "Tap to run"
            addOp(p,"tile",function(tab) px.real=tab:CreateButton({name=o.Title,description=px.desc,callback=o.Callback}) end)
            return px
        end
        function p:Toggle(o)
            local px=proxy(); local auto=o.Desc==nil
            px.desc=o.Desc or (o.Value and "On" or "Off"); px.value=o.Value==true; register(flag(o.Title),px,o)
            addOp(p,"tile",function(tab)
                px.real=tab:CreateToggle({name=o.Title,description=px.desc,value=o.Value==true,flag=flag(o.Title),forgetState=true,callback=function(v)
                    px.value=v
                    if auto then px:SetDescription(v and "On" or "Off") end
                    if o.Callback then o.Callback(v) end
                end})
                flush(px)
            end)
            return px
        end
        function p:Section(title) addOp(p,"wide",function(tab) tab:CreateSection({name=title}) end) end
        function p:Text(title,body) addOp(p,"wide",function(tab) tab:CreateText({name=title,text=body}) end) end
        function p:Paragraph(o) end
        function p:Custom(title,height,render) addOp(p,"wide",function(tab) tab:CreateCustom({name=title,value=0,height=height,render=function(frame) render(frame) end}) end) end
        function p:Slider(o)
            local px=proxy(); local k=key(o.Title); local lo,hi=o.Value.Min,o.Value.Max; local v=o.Value.Default
            if not o.NoSave and type(prefs.values[k])=="number" then v=math.clamp(prefs.values[k],lo,hi) end
            px.value=v; register(flag(o.Title),px,o)
            addOp(p,"tile",function(tab)
                px.real=tab:CreateSlider({name=o.Title,range={lo,hi},increment=o.Step or 1,value=v,flag=flag(o.Title),forgetState=true,callback=function(x)
                    x=tonumber(x); if not x then return end
                    x=math.clamp(x,lo,hi); px.value=x
                    if not o.NoSave then prefs.values[k]=x; save() end
                    if o.Callback then o.Callback(x) end
                end}); flush(px)
            end)
            if not o.NoSave then table.insert(restore,function() if o.Callback then pcall(o.Callback,v) end end) end
            return px
        end
        function p:Dropdown(o)
            local px=proxy(); local k=key(o.Title); local v=o.Value
            local saved=not o.NoSave and prefs.values[k]~=nil and table.find(o.Values,prefs.values[k])
            if saved then v=prefs.values[k] end
            local options={}; for _,val in ipairs(o.Values) do table.insert(options,tostring(val)) end
            px.value=v; px.isDropdown=true; register(flag(o.Title),px,o)
            addOp(p,"wide",function(tab)
                px.real=tab:CreateDropdown({name=o.Title,options=options,value=tostring(v),flag=flag(o.Title),forgetState=true,callback=function(choice)
                    if type(choice)=="table" then choice=choice[1] end
                    for _,val in ipairs(o.Values) do
                        if tostring(val)==tostring(choice) then
                            px.value=val
                            if not o.NoSave then prefs.values[k]=val; save() end
                            if o.Callback then o.Callback(val) end
                            break
                        end
                    end
                end}); flush(px)
            end)
            if saved then table.insert(restore,function() if o.Callback then pcall(o.Callback,v) end end) end
            return px
        end
        return p
    end
    function Window:Notify(title,content,kind,duration)
        local iconId=(kind=="bad" or kind=="warn") and IMG.danger or (kind=="good" and IMG.check or IMG.bell)
        local okN=not self.destroyed and pcall(function() win:Notify({title=tostring(title),content=tostring(content or ""),icon=iconId,duration=duration or 4}) end)
        if not okN then pcall(function() StarterGui:SetCore("SendNotification",{Title=tostring(title),Text=tostring(content),Duration=4}) end) end
    end
    function Window:Dialog(o)
        local options={}
        for _,b in ipairs(o.Buttons or {}) do
            local style=(b.Variant=="Destructive" and "danger") or (b.Variant=="Primary" and "primary") or "neutral"
            table.insert(options,{text=b.Title,style=style,callback=b.Callback})
        end
        pcall(function() win:Popup({title=o.Title,content=o.Content,options=options}) end)
    end
    function Window:GetTheme() return prefs.theme end
    function Window:GetMenuKey() return prefs.menuKey end
    function Window:SetMenuKey(name) if pcall(function() return Enum.KeyCode[name] end) then prefs.menuKey=name; save() end end
    function Window:SaveConfig(name)
        local t={}; for _,it in ipairs(configItems) do if it.px.value~=nil then t[it.key]=it.px.value end end
        prefs.configs[name]=t; save()
        return type(writefile)=="function"
    end
    function Window:LoadConfig(name)
        local t=prefs.configs[name]; if type(t)~="table" then return false end
        for _,it in ipairs(configItems) do local v=t[it.key]; if v~=nil and v~=it.px.value then it.px:Set(v) end end
        return true
    end
    function Window:SetTheme(name)
        if not THEME_IDS[name] then return end
        if pcall(function() win:ChangeTheme(THEME_IDS[name]) end) then prefs.theme=name; save() end
    end
    function Window:OnDestroy(fn) self.onDestroy=fn end
    function Window:Destroy()
        if self.destroyed then return end
        self.destroyed=true
        for _,conn in ipairs(self.connections) do pcall(function() conn:Disconnect() end) end
        pcall(function() win:Unload() end)
    end
    function Window:Progress() end
    local builtTabs={}
    function Window:Navigate(name) local t=builtTabs[name]; if t then pcall(function() win:Navigate(t) end) end end
    local function buildGroup(title,list)
        if #list==0 then return end
        if title then pcall(function() win:CreateSection({name=title}) end) end
        for _,p in ipairs(list) do
            if #p.ops==0 then continue end
            local okTab,tab=pcall(function() return win:CreateTab({name=p.name,icon=IMG[tabIcons[p.name] or "widget"]}) end)
            if okTab and tab then
                builtTabs[p.name]=builtTabs[p.name] or tab
                local row
                for _,op in ipairs(p.ops) do
                    local target=tab
                    if op.kind=="tile" then
                        if row==nil then local ok,g=pcall(function() return tab:CreateGroup({direction="row"}) end); row=ok and g or false end
                        target=row or tab
                    else row=nil end
                    local ok,e=pcall(op.fn,target)
                    if not ok and target~=tab then ok,e=pcall(op.fn,tab) end
                    if not ok then warn("[Horizon] Rayfield element failed on "..p.name..": "..tostring(e)) end
                end
            else warn("[Horizon] Could not create tab "..p.name..": "..tostring(tab)) end
        end
    end
    function Window:Finish()
        buildGroup(nil,order.Home)
        if gameName then buildGroup(gameName,order.Game) end
        buildGroup("Universal",order.Universal)
        for _,f in ipairs(restore) do f() end
        table.insert(self.connections,UIS.InputBegan:Connect(function(i,gp)
            if not gp and not self.destroyed and i.KeyCode.Name==prefs.menuKey then pcall(function() win:ToggleHide() end) end
        end))
        task.spawn(function()
            while not self.destroyed do
                task.wait(1)
                local unloaded=false; pcall(function() unloaded=win.unloaded==true end)
                if unloaded and not self.destroyed then
                    self.destroyed=true
                    for _,conn in ipairs(self.connections) do pcall(function() conn:Disconnect() end) end
                    if self.onDestroy then pcall(self.onDestroy) end
                end
            end
        end)
    end
    return Window,page
end

end)()

local Window,page=createDashboard()
local Theme,Fonts=Window.Theme,Window.Font
local function notify(title,content,kind) Window:Notify(title,content,kind) end
local session = Instance.new("Folder")
session.Name = "HorizonSession"
session.Parent = pg
local stop = Instance.new("BindableFunction")
stop.Name = "Stop"
stop.Parent = session
local connections = {}
local active = true
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end
local overlay = make("ScreenGui", pg, {Name="HorizonOverlay", ResetOnSpawn=false, DisplayOrder=20, IgnoreGuiInset=false})
local hud = make("Frame", overlay, {BackgroundColor3=c("#101426"), BackgroundTransparency=.1, BorderSizePixel=0,
    Position=UDim2.new(1,-12,0,12), AnchorPoint=Vector2.new(1,0), Size=UDim2.fromOffset(172,88), Visible=false})
make("UICorner",hud,{CornerRadius=UDim.new(0,12)})
make("UIStroke",hud,{Color=c("#596B9E"), Transparency=.3})
local heading = make("TextLabel",hud,{BackgroundTransparency=1, Position=UDim2.fromOffset(12,5), Size=UDim2.new(1,-24,0,20),
    Text="HORIZON / LIVE", TextColor3=c("#91B7FF"), Font=Enum.Font.GothamBold, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left})
local readout = make("TextLabel",hud,{BackgroundTransparency=1, Position=UDim2.fromOffset(12,25), Size=UDim2.new(1,-24,0,57),
    Text="Collecting data...", TextColor3=c("#EFF4FF"), Font=Enum.Font.GothamMedium, TextSize=13,
    TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top})
local fps, elapsed, frames, sessionStart = 0, 0, 0, os.clock()
local function ping()
    local success, value = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString() end)
    return success and tostring(value) or "Unavailable"
end
local function memory()
    local success, value = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
    return success and string.format("%.0f MB",value) or "Unavailable"
end
local function timeString(seconds)
    seconds = math.floor(seconds)
    return string.format("%02d:%02d:%02d", math.floor(seconds/3600), math.floor(seconds/60)%60, seconds%60)
end
connect(RunService.RenderStepped,function(dt)
    frames += 1; elapsed += dt
    if elapsed >= .5 then
        fps = math.floor(frames/elapsed+.5); frames = 0; elapsed = 0
        if hud.Visible then
            readout.Text = string.format("%d FPS  |  %s\nRAM  %s\nTIME  %s",fps,ping(),memory(),timeString(os.clock()-sessionStart))
        end
    end
end)

-- Local-only camera and visual settings. Original values are restored on cleanup.
local cameraOriginals = setmetatable({}, {__mode="k"})
local fovActive, fovValue = false, 70
local function applyFov()
    local cam=workspace.CurrentCamera
    if not cam then return end
    if not cameraOriginals[cam] then cameraOriginals[cam]=cam.FieldOfView end
    if fovActive then cam.FieldOfView=fovValue end
end
local function resetFov()
    fovActive=false
    for cam,value in pairs(cameraOriginals) do pcall(function() cam.FieldOfView=value end) end
    table.clear(cameraOriginals)
end
connect(workspace:GetPropertyChangedSignal("CurrentCamera"),function() if fovActive then applyFov() end end)

local isDoors=game.GameId==2440500124 or game.PlaceId==6516141723
local isNotoriety=game.GameId==16680835 or game.PlaceId==21532277 or game.PlaceId==1242009557
local Home=page("Home","Home")
local Player=page("Universal","Player")
local Settings=page("Universal","Settings")
local Game,Gameplay,ESP,Alerts,ESPSettings,Log,GameVisuals,Library
if isDoors then
    Game=page("Game","Run"); Library=Game
    Gameplay=page("Game","Automation"); Alerts=page("Game","Alerts")
    ESP=page("Game","ESP"); ESPSettings=page("Game","ESP options")
    Log=page("Game","Puzzles"); GameVisuals=page("Game","Visuals")
end
local function button(t,title,desc,icon,fn)
    return t:Button({Title=title,Desc=desc,Icon=icon,Callback=function()
        if not active then return end
        local worked,err=pcall(fn)
        if not worked then notify("Action unavailable",err) end
    end})
end
local function toggle(t,title,desc,fn)
    return t:Toggle({Title=title,Desc=desc,Value=false,Callback=function(state)
        if not active then return end
        local worked,err=pcall(fn,state)
        if not worked then notify("Setting unavailable",err) end
    end})
end
local function slider(t,title,desc,min,max,default,step,fn)
    return t:Slider({Title=title,Desc=desc,Step=step,Value={Min=min,Max=max,Default=default},Callback=function(value)
        if not active then return end
        local worked,err=pcall(fn,value)
        if not worked then notify("Setting unavailable",err) end
    end})
end
local function paragraph(t,title,desc,icon)
    return t:Paragraph({Title=title,Desc=desc,Image=icon,ImageSize=24})
end
local noclip=false
local collisionOriginals=setmetatable({}, {__mode="k"})
local function restoreCollision()
    for part,oldValue in pairs(collisionOriginals) do pcall(function() part.CanCollide=oldValue end) end
    table.clear(collisionOriginals)
end
local function setNoclip(v)
    noclip=v
    if not v then restoreCollision() end
end
connect(player.CharacterRemoving,restoreCollision)
connect(RunService.Stepped,function()
    if not active or not noclip or not player.Character then return end
    for _,part in ipairs(player.Character:GetDescendants()) do
        if part:IsA("BasePart") then
            if collisionOriginals[part]==nil then collisionOriginals[part]=part.CanCollide end
            if part.CanCollide then part.CanCollide=false end
        end
    end
end)
local PromptService=game:GetService("ProximityPromptService")
local instant=false
local promptOriginals=setmetatable({}, {__mode="k"})
local function shortenPrompt(p)
    if not instant or not p:IsA("ProximityPrompt") or not p.Enabled then return end
    if promptOriginals[p]==nil then promptOriginals[p]=p.HoldDuration end
    p.HoldDuration=0
end
local function setInstant(v)
    instant=v
    if v then
        for _,o in ipairs(workspace:GetDescendants()) do if o:IsA("ProximityPrompt") then shortenPrompt(o) end end
    else
        for p,value in pairs(promptOriginals) do pcall(function() p.HoldDuration=value end) end
        table.clear(promptOriginals)
    end
end
connect(PromptService.PromptShown,shortenPrompt)
connect(workspace.DescendantAdded,function(o) if instant and o:IsA("ProximityPrompt") then task.defer(function() if active then shortenPrompt(o) end end) end end)
local function holdPrompt(p)
    if instant then shortenPrompt(p) end
    p:InputHoldBegin()
    task.wait(math.max(.03,p.HoldDuration+.03))
    p:InputHoldEnd()
end
local speedEnabled=false
local speedValue=22
local originalSpeed=setmetatable({}, {__mode="k"})
local function restoreSpeed()
    for h,v in pairs(originalSpeed) do pcall(function() h.WalkSpeed=v end) end
    table.clear(originalSpeed)
end
local function applySpeed()
    if not active or not speedEnabled then return end
    local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if h then if originalSpeed[h]==nil then originalSpeed[h]=h.WalkSpeed end; h.WalkSpeed=speedValue end
end

-- Player utilities; the Notoriety module owns overlapping movement and prompt controls.
local controls={}
local function keep(ctl) table.insert(controls,ctl); return ctl end
keep(toggle(Player,"Performance HUD","FPS, ping and RAM",function(v) hud.Visible=v end))
keep(toggle(Player,"Wide FOV","Local camera field of view",function(v) fovActive=v; if v then applyFov() else resetFov() end end))
fovValue=100
slider(Player,"Field of view","Degrees",50,120,100,1,function(v) fovValue=v; if fovActive then applyFov() end end)
local flySpeed=50
local flying,infJump,jumpBoost,antiAfk=false,false,false,false
local jumpPower=75
local jumpOriginals=setmetatable({},{__mode="k"})
local flyOriginals=setmetatable({},{__mode="k"})
local function humanoidAndRoot()
    local ch=player.Character
    return ch and ch:FindFirstChildOfClass("Humanoid"),ch and ch:FindFirstChild("HumanoidRootPart")
end
local function stopFly()
    flying=false
    for h,v in pairs(flyOriginals) do pcall(function() h.PlatformStand=v end) end
    table.clear(flyOriginals)
end
local function restoreJump()
    for h,o in pairs(jumpOriginals) do pcall(function() h.UseJumpPower=o[1]; h.JumpPower=o[2] end) end
    table.clear(jumpOriginals)
end
local function applyJump()
    local h=humanoidAndRoot()
    if h and jumpBoost then
        if not jumpOriginals[h] then jumpOriginals[h]={h.UseJumpPower,h.JumpPower} end
        h.UseJumpPower=true; h.JumpPower=jumpPower
    end
end
connect(UIS.JumpRequest,function() if active and infJump then local h=humanoidAndRoot(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
connect(player.Idled,function() if active and antiAfk then pcall(function() local vu=game:GetService("VirtualUser"); vu:CaptureController(); vu:ClickButton2(Vector2.new()) end) end end)
connect(player.CharacterAdded,function() stopFly(); task.defer(applyJump) end)
connect(RunService.RenderStepped,function(dt)
    if not active or not flying then return end
    local h,r=humanoidAndRoot(); local cam=workspace.CurrentCamera
    if not h or not r or not cam or h.Health<=0 then stopFly(); return end
    if flyOriginals[h]==nil then flyOriginals[h]=h.PlatformStand end
    h.PlatformStand=true
    local look,right=cam.CFrame.LookVector,cam.CFrame.RightVector
    local flat=Vector3.new(look.X,0,look.Z)
    flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.new(0,0,-1)
    local side=Vector3.new(right.X,0,right.Z)
    side=side.Magnitude>1e-3 and side.Unit or Vector3.xAxis
    local d=look*h.MoveDirection:Dot(flat)+right*h.MoveDirection:Dot(side)
    if UIS:IsKeyDown(Enum.KeyCode.Space) then d+=Vector3.yAxis end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d-=Vector3.yAxis end
    local step=d.Magnitude>1e-3 and d.Unit*flySpeed*math.min(dt,.1) or Vector3.zero
    r.AssemblyLinearVelocity=Vector3.zero
    r.CFrame=CFrame.lookAt(r.Position+step,r.Position+step+flat)
end)
if not isNotoriety then
    speedValue=32
    keep(toggle(Player,"Noclip","Walk through walls",setNoclip))
    keep(toggle(Player,"Speed boost","Uses WalkSpeed slider",function(v) speedEnabled=v; if v then applySpeed() else restoreSpeed() end end))
    keep(toggle(Player,"Fly","Stick to move, camera to aim",function(v) if v then flying=true else stopFly() end end))
    keep(toggle(Player,"Jump boost","Uses JumpPower slider",function(v) jumpBoost=v; if v then applyJump() else restoreJump() end end))
    keep(toggle(Player,"Instant interact","No hold time on standard prompts",setInstant))
    slider(Player,"WalkSpeed","Movement speed",16,120,32,1,function(v) speedValue=v; applySpeed() end)
    slider(Player,"JumpPower","Jump strength",50,250,75,5,function(v) jumpPower=v; applyJump() end)
    slider(Player,"Fly speed","Flight speed",10,250,50,5,function(v) flySpeed=v end)
end
keep(toggle(Player,"Infinite jump","Jump again in mid-air",function(v) infJump=v end))
keep(toggle(Player,"Anti-AFK","No idle kick",function(v) antiAfk=v end))
-- Home: the supplied Rayfield dashboard structure and live session cards.
local edition=isDoors and "DOORS" or isNotoriety and "Notoriety" or "Universal"
local execName="Unknown"
pcall(function() if type(identifyexecutor)=="function" then execName=tostring((identifyexecutor())) end end)
local homeLabels={}
local function buildHome(frame)
    local F=Fonts
    local function txt(parent,str,size,font,props)
        local p={BackgroundTransparency=1,Text=str,TextSize=size,FontFace=font or F.medium,TextColor3=c("#FFFFFF"),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd}
        for k,v in pairs(props or {}) do p[k]=v end
        return make("TextLabel",parent,p)
    end
    local function round(o,r) make("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
    local function edge(o,tr) make("UIStroke",o,{Color=c("#FFFFFF"),Transparency=tr or .9,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
    local function card(pos,size,tint,rot,title,sub)
        local f=make("Frame",frame,{Position=pos,Size=size,BackgroundColor3=tint,BorderSizePixel=0})
        round(f,12); edge(f,.86)
        local g=make("UIGradient",f,{Rotation=rot,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(.4,.85),NumberSequenceKeypoint.new(1,.93)})})
        txt(f,title,15,F.bold,{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,20)})
        if sub then txt(f,sub,11,F.medium,{Position=UDim2.fromOffset(12,28),Size=UDim2.new(1,-24,0,15),TextTransparency=.4}) end
        return f,g
    end
    local function stat(parent,key,name,value)
        local t=make("Frame",parent,{BackgroundColor3=c("#FFFFFF"),BackgroundTransparency=.9,BorderSizePixel=0})
        round(t,8); edge(t,.92)
        txt(t,name,12,F.semibold,{Position=UDim2.fromOffset(10,5),Size=UDim2.new(1,-16,0,16)})
        homeLabels[key]=txt(t,value,10,F.medium,{Position=UDim2.fromOffset(10,21),Size=UDim2.new(1,-16,0,13),TextTransparency=.45})
    end
    local function grid(parent,y)
        local g=make("Frame",parent,{Position=UDim2.fromOffset(10,y),Size=UDim2.new(1,-20,1,-(y+10)),BackgroundTransparency=1})
        make("UIGridLayout",g,{CellSize=UDim2.new(.5,-4,0,38),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
        return g
    end
    local avatar=make("ImageLabel",frame,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(68,68),BackgroundColor3=c("#FFFFFF"),BackgroundTransparency=.9,BorderSizePixel=0,Image="rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"})
    round(avatar,12); edge(avatar,.88)
    local hello=make("Frame",frame,{Position=UDim2.fromOffset(78,6),Size=UDim2.new(1,-78,0,56),BackgroundColor3=c("#FFFFFF"),BackgroundTransparency=.92,BorderSizePixel=0})
    round(hello,12); edge(hello,.85)
    txt(hello,"Hello, "..player.DisplayName,16,F.bold,{Position=UDim2.fromOffset(14,9),Size=UDim2.new(1,-28,0,20)})
    txt(hello,"@"..player.Name.."  ·  Horizon  ·  "..edition,12,F.medium,{Position=UDim2.fromOffset(14,30),Size=UDim2.new(1,-28,0,16),TextTransparency=.35})
    local top=80
    local server=card(UDim2.fromOffset(0,top),UDim2.new(.5,-5,0,146),c("#2BD67B"),-50,"Server","Your current session")
    local sg=grid(server,52)
    stat(sg,"players","Players","…"); stat(sg,"ping","Latency","…"); stat(sg,"fps","Frame rate","…"); stat(sg,"time","In server for","00:00:00")
    local gameCard=make("TextButton",frame,{Position=UDim2.new(0,0,0,top+154),Size=UDim2.new(.5,-5,0,60),BackgroundColor3=c("#FFFFFF"),BorderSizePixel=0,Text="",AutoButtonColor=false})
    round(gameCard,12); edge(gameCard,.85)
    local gameGrad=make("UIGradient",gameCard,{Rotation=0,Color=ColorSequence.new(c("#4C5CFF"),c("#9B4DFF")),Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(1,.75)})})
    txt(gameCard,edition,17,F.bold,{Position=UDim2.fromOffset(14,9),Size=UDim2.new(1,-28,0,22)})
    txt(gameCard,"Tap to open "..edition.." tools",12,F.medium,{Position=UDim2.fromOffset(14,32),Size=UDim2.new(1,-28,0,16),TextTransparency=.2})
    connect(gameCard.Activated,function() Window:Navigate(isDoors and "Run" or isNotoriety and "Heist" or "Player") end)
    card(UDim2.new(.5,5,0,top),UDim2.new(.5,-5,0,96),c("#E5484D"),-20,execName,"Running the "..edition.." module")
    local friends=card(UDim2.new(.5,5,0,top+104),UDim2.new(.5,-5,0,110),c("#E0A526"),-50,"Friends","Who's around right now")
    local fg=grid(friends,52); stat(fg,"online","Online","…"); stat(fg,"here","In this server","…")
    TweenService:Create(gameGrad,TweenInfo.new(4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Offset=Vector2.new(.25,0)}):Play()
end
Home:Custom("Home",294,buildHome)
local function setStat(k,v) local l=homeLabels[k]; if l and l.Parent then l.Text=v end end
local function refreshFriends()
    local ok,list=pcall(function() return player:GetFriendsOnline(200) end)
    setStat("online",ok and type(list)=="table" and (#list.." online") or "Unavailable")
    local here=0
    for _,p in ipairs(Players:GetPlayers()) do if p~=player then local yes,v=pcall(function() return player:IsFriendsWith(p.UserId) end); if yes and v then here+=1 end end end
    setStat("here",here==0 and "None here" or (here.." in server"))
end
task.spawn(function()
    local n=0
    while active do
        setStat("players",#Players:GetPlayers().." playing"); setStat("ping",ping()); setStat("time",timeString(os.clock()-sessionStart)); setStat("fps",fps.." FPS")
        if n%15==0 then task.spawn(refreshFriends) end
        n+=1; task.wait(2)
    end
end)
local function compactTarget(o)
    local ok,size=pcall(function()
        if o:IsA("BasePart") then return o.Size end
        if o:IsA("Model") then return o:GetExtentsSize() end
    end)
    return ok and size and math.max(size.X,size.Y,size.Z)<=45
end
-- DOORS module. Instance names are best-effort and may change after updates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DoorsCleanup = function() end
if isDoors then
    local Run,Threats,Interact,Puzzle,Light=Game,Alerts,Gameplay,Log,GameVisuals
    local opts = {Door=false, Key=false, Hide=false, Loot=false, Puzzle=false, Entity=false, Player=false, Distance=false, Labels=false, Alert=false, RunHUD=false, AutoDoor=false, AutoLoot=false}
    local palette = {Door=c("#64DEFF"),Key=c("#FFD66B"),Hide=c("#6FE6A9"),Loot=c("#C6A4FF"),Puzzle=c("#FFAC67"),Entity=c("#FF5970"),Player=c("#8CAEFF")}
    local entities = {
        rushmoving={"Rush","Find a hiding spot."}, ambushmoving={"Ambush","Hide, and listen for returning passes."},
        eyes={"Eyes","Look away."}, screech={"Screech","Look toward the sound."},
        figureragdoll={"Figure","Crouch and keep your distance."}, figure={"Figure","Stay quiet."},
        backdoorrush={"Blitz","Find a hiding spot."}, backdoorlookman={"Lookman","Look away."},
        a60={"A-60","Hide immediately."}, a120={"A-120","Hide until it passes."},
        a90={"A-90","Stop moving."}, halt={"Halt","Follow the on-screen directions."},
        giggle={"Giggle","Watch the ceiling."}, grumble={"Grumble","Keep clear of its path."},
        snare={"Snare","Watch the floor."}, gloombats={"Gloombats","Avoid attracting them with light."},
        seek={"Seek","Follow the chase route."}, jeffthekiller={"Jeff the Killer","Keep away."},
        haste={"Haste","Find a timer lever."}, dread={"Dread","Keep progressing."},
    }
    local objects = {
        door={"Door","Door"}, wax_door={"Door","Door"}, keyobtain={"Key","Key"}, skeletonkey={"Key","Skeleton key"},
        wardrobe={"Hide","Wardrobe"}, closet={"Hide","Closet"}, locker={"Hide","Locker"}, toolshed={"Hide","Toolshed"},
        bed={"Hide","Bed"}, dumpster={"Hide","Dumpster"}, sewerdrain={"Hide","Drain"}, hidingbox={"Hide","Hiding box"},
        livehintbook={"Puzzle","Library book"},
        leverforgate={"Puzzle","Lever"}, lever={"Puzzle","Lever"}, generator={"Puzzle","Generator"},
        fuseobtain={"Puzzle","Fuse"}, fuse={"Puzzle","Fuse"}, battery={"Loot","Battery"}, batteryobtain={"Loot","Battery"},
        goldpile={"Loot","Gold"}, gold={"Loot","Gold"}, flashlight={"Loot","Flashlight"}, lighter={"Loot","Lighter"},
        vitamins={"Loot","Vitamins"}, bandage={"Loot","Bandage"}, lockpick={"Loot","Lockpick"}, crucifix={"Loot","Crucifix"},
        bulklight={"Loot","Bulklight"}, glowstick={"Loot","Glowstick"}, alarmclock={"Loot","Alarm clock"},
        bandagepack={"Loot","Bandage pack"}, batterypack={"Loot","Battery pack"}, starlight={"Loot","Starlight"},
    }
    -- Common aliases from multiple floors; intentionally do not classify unknown names as threats.
    objects.livebreakerpolepickup={"Puzzle","Breaker"}
    objects.livebreakerpole={"Puzzle","Breaker"}
    local function norm(name) return string.lower(name):gsub("[%s%-]", "") end
    local function rooms() return workspace:FindFirstChild("CurrentRooms") end
    local function data() return ReplicatedStorage:FindFirstChild("GameData") end
    local function readValue(name)
        local d=data(); local v=d and d:FindFirstChild(name)
        if v and v:IsA("ValueBase") then return v.Value end
        return nil
    end
    local function root()
        local ch=player.Character
        return ch and ch:FindFirstChild("HumanoidRootPart")
    end
    local function partOf(obj)
        if obj:IsA("BasePart") then return obj end
        if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end
        return obj:FindFirstChildWhichIsA("BasePart",true)
    end
    local function classify(obj)
        if not (obj:IsA("Model") or obj:IsA("BasePart")) then return end
        local n=norm(obj.Name); local e=entities[n]
        if e then return "Entity",e[1],e[2] end
        local a=objects[n]
        if a then return a[1],a[2] end
        if obj:IsA("Model") then
            local pickup=obj:GetAttribute("Pickup")
            if pickup==true then return "Loot",obj.Name end
        end
    end
    local doorsRange,doorsCap=120,12
    local markers, known, alerted = {}, {}, setmetatable({}, {__mode="k"})
    local markerFolder=make("Folder",overlay,{Name="DOORSMarkers"})
    local highlightFolder=make("Folder",workspace,{Name="HorizonDoorsOutlines"})
    local function removeMarker(obj)
        local m=markers[obj]
        if m then m.h:Destroy(); m.b:Destroy(); markers[obj]=nil end
    end
    local function addMarker(obj, cat, name)
        if markers[obj] then return end
        local p=partOf(obj); if not p then return end
        local h=make("Highlight",highlightFolder,{Adornee=obj,FillColor=palette[cat],OutlineColor=palette[cat],FillTransparency=1,OutlineTransparency=.18,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})
        local b=make("BillboardGui",markerFolder,{Adornee=p,AlwaysOnTop=true,Size=UDim2.fromOffset(88,14),StudsOffset=Vector3.new(0,2.4,0),MaxDistance=doorsRange,Enabled=opts.Labels,LightInfluence=0})
        local l=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextColor3=palette[cat],TextSize=10,Font=Enum.Font.GothamMedium,Text=name,TextStrokeTransparency=.25})
        make("UICorner",l,{CornerRadius=UDim.new(0,7)})
        markers[obj]={h=h,b=b,l=l,p=p,cat=cat,name=name}
    end
    local function remember(obj, cat, name, tip)
        if not cat then return end
        -- Prefer a matching model over any same-category nested part.
        local parent=obj.Parent
        if parent and parent:IsA("Model") then
            local pc=classify(parent)
            if pc==cat then return end
        end
        known[obj]={cat=cat,name=name,tip=tip}
    end
    local function scan()
        local r=rooms()
        if r then
            for _,room in ipairs(r:GetChildren()) do
                for _,obj in ipairs(room:GetDescendants()) do
                    local cat,name,tip=classify(obj); remember(obj,cat,name,tip)
                end
            end
        end
        for _,obj in ipairs(workspace:GetChildren()) do
            local cat,name,tip=classify(obj)
            if cat=="Entity" then remember(obj,cat,name,tip) end
        end
        local cam=workspace.CurrentCamera
        if cam then
            for _,obj in ipairs(cam:GetChildren()) do
                local cat,name,tip=classify(obj)
                if cat=="Entity" then remember(obj,cat,name,tip) end
            end
        end
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player and p.Character then known[p.Character]={cat="Player",name=p.DisplayName} end
        end
    end
    local seenRooms, threatCount, runStart = {}, 0, os.clock()
    local runCard=make("Frame",overlay,{Name="DoorsRunHUD",Position=UDim2.fromOffset(12,70),Size=UDim2.fromOffset(170,105),BackgroundColor3=c("#111727"),BackgroundTransparency=.15,Visible=false})
    make("UICorner",runCard,{CornerRadius=UDim.new(0,11)})
    make("UIStroke",runCard,{Color=c("#536BFF"),Transparency=.45})
    local runText=make("TextLabel",runCard,{Position=UDim2.fromOffset(10,8),Size=UDim2.new(1,-20,1,-16),BackgroundTransparency=1,TextColor3=c("#EAF0FF"),TextSize=13,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Text="HORIZON / DOORS"})
    local function getFloor() return tostring(readValue("Floor") or "Unknown") end
    local function getRoom() return readValue("LatestRoom") or player:GetAttribute("CurrentRoom") or "?" end
    local function getHealth()
        local ch=player.Character; local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        return hum and math.floor(hum.Health) or 0
    end
    local function update()
        local r=root(); local position=r and r.Position
        local room=tostring(getRoom()); if room~="?" then seenRooms[room]=true end
        local roomCount=0; for _ in pairs(seenRooms) do roomCount+=1 end
        if runCard.Visible then runText.Text=string.format("HORIZON / %s\nRoom: %s   HP: %d\nTime: %s\nRooms seen: %d | Threats: %d",getFloor(),room,getHealth(),timeString(os.clock()-runStart),roomCount,threatCount) end
        local candidates={}
        for obj,info in pairs(known) do
            if not obj:IsDescendantOf(workspace) then known[obj]=nil; removeMarker(obj)
            else
                local p=partOf(obj)
                local dist=(p and position) and (p.Position-position).Magnitude or math.huge
                if info.cat=="Entity" and opts.Alert and not alerted[obj] and dist<=300 then
                    alerted[obj]=true; threatCount+=1
                    notify("ENTITY / "..info.name,info.tip or "Stay alert.")
                end
                if opts[info.cat] and dist<=doorsRange and compactTarget(obj) then table.insert(candidates,{obj=obj,info=info,d=dist}) end
            end
        end
        table.sort(candidates,function(a,b) return a.d<b.d end)
        local keep={}
        for i=1,math.min(doorsCap,#candidates) do
            local a=candidates[i]; local obj,info,dist=a.obj,a.info,a.d; keep[obj]=true
            addMarker(obj,info.cat,info.name)
            local m=markers[obj]
            if m then m.b.Enabled=opts.Labels; m.b.MaxDistance=doorsRange; m.l.Text=info.name..(opts.Distance and string.format(" %.0f st",dist) or "") end
        end
        for obj in pairs(markers) do if not keep[obj] then removeMarker(obj) end end
    end
    paragraph(Run,"HORIZON / DOORS","Dedicated game module. Hotel and Mines are primary targets; other floors are best-effort.","door-open")
    toggle(Run,"Run HUD","Room, floor, health, elapsed time and threat alerts.",function(v) opts.RunHUD=v; runCard.Visible=v end)
    button(Run,"Run snapshot","Show your current progress.","activity",function() notify("DOORS / Run",getFloor().." | Room "..tostring(getRoom()).." | HP "..getHealth()) end)
    button(Run,"Reset run statistics","Reset the local session counter.","timer",function() seenRooms={}; threatCount=0; runStart=os.clock() end)
    button(Run,"Rescan loaded rooms","Refresh the object registry.","refresh-cw",function() scan(); update(); notify("Scanner","Loaded objects refreshed.") end)
    paragraph(ESP,"World overlays","Color-coded highlights and distance labels. Only loaded, recognized objects appear.","eye")
    local espControls={}
    for _,entry in ipairs({{"Door","Doors"},{"Key","Keys"},{"Hide","Hiding spots"},{"Loot","Items and gold"},{"Puzzle","Puzzle objects"},{"Entity","Entities"},{"Player","Teammates"}}) do
        local cat,label=entry[1],entry[2]
        espControls[cat]=toggle(ESP,label,"Highlight recognized "..string.lower(label)..".",function(v) opts[cat]=v; if v then scan() end; update() end)
    end
    ESPSettings:Toggle({Title="Distance labels",Value=false,Callback=function(v) opts.Distance=v; update() end})
    ESPSettings:Toggle({Title="Object labels",Value=false,Callback=function(v) opts.Labels=v; update() end})
    slider(ESPSettings,"Maximum distance","Studs",40,300,120,10,function(v) doorsRange=v; update() end)
    slider(ESPSettings,"Marker limit","Maximum simultaneous markers",4,30,12,1,function(v) doorsCap=v; update() end)
    button(ESP,"Clear all ESP","Disable and remove all highlights.","eye-off",function()
        for cat,control in pairs(espControls) do opts[cat]=false; pcall(function() control:Set(false) end) end
        for obj in pairs(markers) do removeMarker(obj) end
    end)
    paragraph(Threats,"Entity radar","Alerts recognize loaded entity objects. They are not a prediction of future spawns.","bell-ring")
    toggle(Threats,"Entity notifications","Notify once when a recognized entity approaches.",function(v) opts.Alert=v end)
    button(Threats,"Check nearby threats","List recognized entities within 300 studs.","radar",function()
        scan(); local list={}; local r=root()
        for obj,info in pairs(known) do
            local p=partOf(obj)
            if r and p and info.cat=="Entity" and obj:IsDescendantOf(workspace) and (p.Position-r.Position).Magnitude<=300 then
                table.insert(list,info.name.." ("..math.floor((p.Position-r.Position).Magnitude).." studs)")
            end
        end
        notify("Entity radar",#list>0 and table.concat(list,"\n") or "No recognized nearby entities.")
    end)

    -- Only operate ordinary, enabled, visible prompts within their existing activation distance.
    local promptCache, held, lastInteraction = {}, false, 0
    local function refreshPrompts()
        table.clear(promptCache); local r=rooms(); if not r then return end
        for _,v in ipairs(r:GetDescendants()) do if v:IsA("ProximityPrompt") then table.insert(promptCache,v) end end
    end
    local function promptCategory(p)
        local obj=p.Parent
        while obj and obj~=workspace do
            local cat=classify(obj)
            if cat then return cat end
            obj=obj.Parent
        end
        local n=norm(p.Name)
        if n=="unlockprompt" or n=="doorprompt" then return "Door" end
        if n=="lootprompt" or n=="moduleprompt" then return "Loot" end
        return "Other"
    end
    local function promptPart(p)
        local parent=p.Parent
        if not parent then return nil end
        if parent:IsA("Attachment") then return parent.Parent and parent.Parent:IsA("BasePart") and parent.Parent or nil end
        return partOf(parent)
    end
    local function nearestPrompt(filter)
        local r=root(); local cam=workspace.CurrentCamera; if not r or not cam then return end
        local nearest,best=nil,math.huge
        for _,p in ipairs(promptCache) do
            if p.Parent and p.Enabled and p:IsDescendantOf(workspace) then
                local part=promptPart(p)
                if part then
                    local cat=promptCategory(p); local d=(part.Position-r.Position).Magnitude
                    local _,visible=cam:WorldToViewportPoint(part.Position)
                    if visible and filter(cat,p) and d<=math.min(p.MaxActivationDistance,12) and d<best then
                        local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances=player.Character and {player.Character} or {}
                        local hit=workspace:Raycast(cam.CFrame.Position,part.Position-cam.CFrame.Position,params)
                        local model=part:FindFirstAncestorOfClass("Model")
                        if not hit or hit.Instance==part or (model and hit.Instance:IsDescendantOf(model)) then nearest,best=p,d end
                    end
                end
            end
        end
        return nearest,best
    end
    local function activate(p)
        if held or not p or os.clock()-lastInteraction<1 then return end
        held=true; lastInteraction=os.clock()
        task.spawn(function()
            pcall(function()
                holdPrompt(p)
            end)
            held=false
        end)
    end
    paragraph(Interact,"Interaction","Uses ordinary proximity prompts. Instant mode is in Universal / Quick.","hand")
    button(Interact,"Interact with nearest prompt","Tap to operate an eligible nearby prompt.","hand",function() refreshPrompts(); local p=nearestPrompt(function() return true end); if p then activate(p) else notify("Interaction","No eligible prompt in view.") end end)
    toggle(Interact,"Auto nearby doors","Attempts normal interaction with recognized doors in view.",function(v) opts.AutoDoor=v; if v then refreshPrompts() end end)
    toggle(Interact,"Auto nearby loot","Attempts ordinary pickup prompts in view and within reach.",function(v) opts.AutoLoot=v; if v then refreshPrompts() end end)
    paragraph(Puzzle,"Puzzles","Locate recognized books, breakers, fuses and levers using puzzle ESP. Record clues manually.","puzzle")
    local notes={"?","?","?","?","?"}
    for i=1,5 do
        local index=i
        Puzzle:Dropdown({Title="Library code digit "..index,Values={"?","0","1","2","3","4","5","6","7","8","9"},Value="?",Callback=function(v) notes[index]=tostring(v) end})
    end
    button(Puzzle,"Show recorded code","Display your manually recorded digits.","key-round",function() notify("Library code",table.concat(notes," ")) end)
    button(Puzzle,"Find nearest puzzle object","Show the closest loaded, recognized puzzle object's distance.","scan",function()
        scan(); local r=root(); local nearest,dist=nil,math.huge
        for obj,info in pairs(known) do local p=partOf(obj); if r and p and info.cat=="Puzzle" and obj:IsDescendantOf(workspace) then local d=(p.Position-r.Position).Magnitude; if d<dist then nearest,dist=info.name,d end end end
        notify("Puzzle finder",nearest and string.format("%s / %.0f studs",nearest,dist) or "No recognized puzzle object loaded.")
    end)
    paragraph(Puzzle,"Library / Breaker / Mines","Use book clues in the order shown by the library paper. At the breaker panel, match the indicated numbers and states. Follow visible generator and fuse clues in the Mines.","book-open")
    local savedLight={}; local lamp; local lampEnabled=false; local lampRange=24
    local brightProps={Brightness=2,Ambient=c("#BBBBBB"),OutdoorAmbient=c("#BBBBBB"),FogEnd=100000}
    local function setBright(v)
        if v then for k,val in pairs(brightProps) do if savedLight[k]==nil then savedLight[k]=Lighting[k] end; Lighting[k]=val end
        else for k,val in pairs(savedLight) do pcall(function() Lighting[k]=val end) end; table.clear(savedLight) end
    end
    local function syncLamp()
        local r=root()
        if lamp and (not lampEnabled or lamp.Parent~=r) then lamp:Destroy(); lamp=nil end
        if lampEnabled and r and not lamp then lamp=make("PointLight",r,{Name="HorizonLocalLamp",Brightness=1.7,Range=lampRange,Shadows=false,Color=c("#FFF4DA")}) end
        if lamp then lamp.Range=lampRange end
    end
    paragraph(Light,"Lighting","Visual changes affect your client only. Original lighting is restored when disabled.","sun")
    toggle(Light,"Fullbright","Brighten dark areas on this client.",setBright)
    toggle(Light,"Personal light","Local light attached to your character; no inventory item required.",function(v) lampEnabled=v; syncLamp() end)
    slider(Light,"Light radius","Personal light radius in studs.",8,60,24,2,function(v) lampRange=v; syncLamp() end)
    connect(player.CharacterAdded,function() task.defer(syncLamp) end)
    local scanElapsed,updateElapsed,interactElapsed=2,0,0
    connect(RunService.Heartbeat,function(dt)
        if not active then return end
        scanElapsed+=dt; updateElapsed+=dt; interactElapsed+=dt
        local needed=opts.Alert or opts.RunHUD or opts.AutoDoor or opts.AutoLoot or opts.Door or opts.Key or opts.Hide or opts.Loot or opts.Puzzle or opts.Entity or opts.Player
        if scanElapsed>=2 then scanElapsed=0; if needed then scan() end; if opts.AutoDoor or opts.AutoLoot then refreshPrompts() end; syncLamp() end
        if updateElapsed>=.35 then updateElapsed=0; if needed then update() end end
        if interactElapsed>=.7 then
            interactElapsed=0
            if opts.AutoDoor or opts.AutoLoot then
                local p=nearestPrompt(function(cat) return (cat=="Door" and opts.AutoDoor) or ((cat=="Key" or cat=="Loot") and opts.AutoLoot) end)
                if p then activate(p) end
            end
        end
    end)
    DoorsCleanup=function()
        opts.AutoDoor=false; opts.AutoLoot=false; lampEnabled=false; syncLamp(); setBright(false)
        for obj in pairs(markers) do removeMarker(obj) end
        highlightFolder:Destroy()
    end
    paragraph(Library,"DOORS detected","All DOORS controls are in this tab. General utilities are in Universal.","check-circle")
    notify("Horizon / DOORS","Dedicated module loaded. All optional assists start disabled.")

end
local installNotoriety=(function()
-- Horizon Notoriety module, 9.2.1
-- Independently written for Horizon's page/button/toggle/slider API.
-- Historical implementation references: brickmane-scripts/Notoriety (Dec 2024),
-- ScriptBlox March 2025 Notoriety source. Current runtime compatibility is untested.
-- Only use in experiences where you have permission.
return function(C)
    local player,make,page,notify,overlay=C.player,C.make,C.page,C.notify,C.overlay
    local Players=game:GetService("Players")
    local RS=game:GetService("ReplicatedStorage")
    local Run=game:GetService("RunService")
    local UIS=game:GetService("UserInputService")
    local PS=game:GetService("ProximityPromptService")
    local Http=game:GetService("HttpService")
    local live=true
    local conns={}
    local function on(signal,fn)
        local c=signal:Connect(function(...) if live then fn(...) end end)
        table.insert(conns,c)
        return c
    end
    local function tell(t,m) notify(t,tostring(m)) end
    local function safe(fn,...)
        local ok,e=pcall(fn,...)
        if not ok then tell("Notoriety",e) end
        return ok,e
    end
    local function root()
        local ch=player.Character
        return ch and ch:FindFirstChild("HumanoidRootPart")
    end
    local function humanoid()
        return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    end
    local function criminal() local f=workspace:FindFirstChild("Criminals"); return f and f:FindFirstChild(player.Name) end
    local function equipped()
        return player.Character and player.Character:FindFirstChildOfClass("Tool")
    end
    local function remote(name)
        local pkg=RS:FindFirstChild("RS_Package")
        if not pkg then return end
        local assets=pkg:FindFirstChild("Assets")
        for _,p in ipairs({pkg,assets or pkg}) do
            local folder=p:FindFirstChild("Remotes")
            local v=folder and folder:FindFirstChild(name)
            if v and v:IsA("RemoteEvent") then return v end
        end
        local v=pkg:FindFirstChild(name,true)
        if v and v:IsA("RemoteEvent") then return v end
    end
    local function asPart(o)
        if not o then return end
        if o:IsA("BasePart") then return o end
        if o:IsA("Attachment") then return asPart(o.Parent) end
        if o:IsA("Model") then
            local r=o:FindFirstChild("HumanoidRootPart")
            return o.PrimaryPart or (r and r:IsA("BasePart") and r) or o:FindFirstChildWhichIsA("BasePart",true)
        end
    end
    local function numberValue(ch,n)
        local v=ch and ch:FindFirstChild(n)
        return v and (v:IsA("NumberValue") or v:IsA("IntValue")) and v or nil
    end
    local H=page("Game","Heist")
    local E=page("Game","ESP")
    local M=page("Game","Stealth")
    local B=page("Game","Loot")
    local W=page("Game","Combat")
    local P=page("Game","Player")
    local I=page("Game","Interaction")
    local A=page("Game","Silent Aim")
    local O=page("Game","ESP options")
    local F=page("Game","Config")
    local settings={speed=24,jump=65,flySpeed=35,fireDelay=.08,accuracy=100,reload=.3,bolt=.15,fov=110,aimDistance=250,chance=100,aimPart="Head",espDistance=220,espLimit=24,style="Outline",policeColor="Red",citizenColor="Blue",lootColor="Green",markInterval=1.5}
    local toggles,adjusters={},{}
    local states={}
    local function action(p,title,fn,icon)
        p:Button({Title=title,Icon=icon or "info",Callback=function() if live then safe(fn) end end})
    end
    local function toggle(p,key,title,fn)
        states[key]=false
        local ctl
        ctl=p:Toggle({Title=title,Value=false,Callback=function(v)
            if not live then return end
            states[key]=v==true
            if fn then safe(fn,states[key]) end
        end})
        toggles[key]=ctl
        return ctl
    end
    local function slider(p,key,title,min,max,step,fn)
        adjusters[key]=p:Slider({Title=title,Step=step,Value={Min=min,Max=max,Default=settings[key]},Callback=function(v)
            settings[key]=math.clamp(v,min,max)
            if fn then safe(fn) end
        end})
    end
    local function dropdown(p,key,title,values,fn)
        adjusters[key]=p:Dropdown({Title=title,Values=values,Value=settings[key],Callback=function(v)
            if table.find(values,v) then settings[key]=v; if fn then safe(fn) end end
        end})
    end
    local configFile="HorizonNotoriety_v7.json"
    local function saveConfig()
        if type(writefile)~="function" then tell("Config","File saving is unavailable in this executor."); return end
        writefile(configFile,Http:JSONEncode(settings))
        tell("Config","Notoriety adjustment values saved; active toggles are not saved.")
    end
    local function loadConfig()
        if type(readfile)~="function" then tell("Config","File loading unavailable."); return end
        local data=Http:JSONDecode(readfile(configFile))
        if type(data)~="table" then return end
        for k,ctl in pairs(adjusters) do
            if type(data[k])==type(settings[k]) then
                if type(data[k])=="number" and ctl.Set then safe(function() ctl:Set(data[k]) end)
                elseif type(data[k])=="string" and ctl.Select then safe(function() ctl:Select(data[k]) end) end
            end
        end
        tell("Config","Saved adjustment values loaded.")
    end
    action(F,"Save config",saveConfig,"settings")
    action(F,"Load config",loadConfig,"settings")
    -- Movement: use the game-owned BaseSpeed/Stamina values when they exist.
    local original=setmetatable({},{__mode="k"})
    local function setProperty(obj,key,value)
        if not obj then return end
        local record=original[obj]
        if not record then record={}; original[obj]=record end
        if record[key]==nil then record[key]=obj[key] end
        if obj[key]~=value then obj[key]=value end
    end
    local function restoreProperty(key)
        for obj,rec in pairs(original) do
            if rec[key]~=nil then pcall(function() obj[key]=rec[key] end); rec[key]=nil end
        end
    end
    local speedOriginal=setmetatable({},{__mode="k"})
    local function restoreSpeed()
        for v,n in pairs(speedOriginal) do pcall(function() if v:IsA("Humanoid") then v.WalkSpeed=n else v.Value=n end end) end
        table.clear(speedOriginal)
    end
    toggle(P,"speed","WalkSpeed",function(v) if not v then restoreSpeed() end end)
    slider(P,"speed","Heist walk speed",8,70,1)
    toggle(P,"jump","JumpPower",function(v) if not v then restoreProperty("JumpPower"); restoreProperty("UseJumpPower") end end)
    slider(P,"jump","Jump power",20,125,5)
    toggle(P,"noclip","Noclip",function(v) if not v then restoreProperty("CanCollide") end end)
    toggle(P,"stamina","Infinite stamina",function(v)
        if not v then restoreProperty("Value") elseif not numberValue(player.Character,"Stamina") and not numberValue(criminal(),"Stamina") then tell("Stamina","No stamina value found. Enter an active heist.") end
    end)
    local flyGui=make("Frame",overlay,{Name="HorizonFlyControls",Size=UDim2.fromOffset(56,112),Position=UDim2.new(1,-74,.5,-56),BackgroundTransparency=1,Visible=false})
    local vertical=0
    for i,dir in ipairs({1,-1}) do
        local b=make("TextButton",flyGui,{Size=UDim2.fromOffset(52,48),Position=UDim2.fromOffset(0,(i-1)*56),Text=dir==1 and "UP" or "DOWN",TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(36,36,40),TextSize=13,BorderSizePixel=0})
        make("UICorner",b,{CornerRadius=UDim.new(0,12)})
        on(b.InputBegan,function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then vertical=dir end end)
        on(b.InputEnded,function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then vertical=0 end end)
    end
    toggle(P,"fly","CFrame fly",function(v) flyGui.Visible=v; vertical=0; if not v then restoreProperty("PlatformStand") end end)
    slider(P,"flySpeed","Flight speed",10,100,5)
    on(Run.Heartbeat,function(dt)
        local ch,h,r=player.Character,humanoid(),root()
        if not ch or not h or not r or h.Health<=0 then return end
        if states.speed then
            local v=numberValue(criminal(),"BaseSpeed") or numberValue(ch,"BaseSpeed")
            if v then if speedOriginal[v]==nil then speedOriginal[v]=v.Value end; v.Value=settings.speed
            else if speedOriginal[h]==nil then speedOriginal[h]=h.WalkSpeed end; h.WalkSpeed=settings.speed end
        end
        if states.jump then setProperty(h,"UseJumpPower",true); setProperty(h,"JumpPower",settings.jump) end
        if states.stamina then
            for _,model in ipairs({ch,criminal() or ch}) do
                local v,m=numberValue(model,"Stamina"),numberValue(model,"MaxStamina")
                if m then setProperty(m,"Value",90000) end
                if v then setProperty(v,"Value",m and m.Value or 90000) end
            end
        end
        if states.noclip then for _,p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then setProperty(p,"CanCollide",false) end end end
        if states.fly then
            setProperty(h,"PlatformStand",true)
            local up=vertical
            if UIS:IsKeyDown(Enum.KeyCode.Space) then up=1 elseif UIS:IsKeyDown(Enum.KeyCode.LeftControl) then up=-1 end
            local d=h.MoveDirection+Vector3.new(0,up,0)
            if d.Magnitude>1 then d=d.Unit end
            r.AssemblyLinearVelocity=Vector3.zero
            r.CFrame=r.CFrame+d*settings.flySpeed*math.min(dt,.1)
        end
    end)
    -- Exact historical prompt events; no garbage-collector scans.
    local changedPrompts=setmetatable({},{__mode="k"})
    local promptSent=0
    local pending=setmetatable({},{__mode="k"})
    local function fastPrompt(p)
        if not live or not p or not p:IsA("ProximityPrompt") or not p.Enabled or pending[p] then return false end
        pending[p]=true
        local ok=pcall(function()
            if type(fireproximityprompt)=="function" then fireproximityprompt(p); promptSent+=1
            else
                local s,e=remote("StartInteraction"),remote("CompleteInteraction")
                if s and e then s:FireServer(p); task.wait(.08); if live and p.Parent then e:FireServer(p); promptSent+=1 end
                else p:InputHoldBegin(); task.wait(math.max(.05,p.HoldDuration+.03)); p:InputHoldEnd(); promptSent+=1 end
            end
        end)
        task.delay(.7,function() pending[p]=nil end)
        return ok
    end
    local function shorten(p)
        if states.instant and p:IsA("ProximityPrompt") and p.Enabled then
            if changedPrompts[p]==nil then changedPrompts[p]=p.HoldDuration end
            p.HoldDuration=0
        end
    end
    local function restorePrompts()
        for p,v in pairs(changedPrompts) do pcall(function() p.HoldDuration=v end) end
        table.clear(changedPrompts)
    end
    toggle(I,"instant","Instant interact",function(v)
        if v then
            for _,p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") then shorten(p) end end
            tell("Instant interact",remote("StartInteraction") and remote("CompleteInteraction") and "Historical events detected. Server acceptance unverified." or "Custom interaction events missing; standard prompt shortening only.")
        else restorePrompts() end
    end)
    on(PS.PromptShown,shorten)
    toggle(I,"autoInteract","Auto interact")
    on(PS.PromptShown,function(p) if states.autoInteract then task.spawn(fastPrompt,p) end end)
    on(workspace.DescendantAdded,function(p) if states.instant and p:IsA("ProximityPrompt") then task.defer(shorten,p) end end)
    on(PS.PromptButtonHoldBegan,function(p,who)
        if states.instant and (who==nil or who==player) then task.spawn(fastPrompt,p) end
    end)
    on(PS.PromptTriggered,function(p,who)
        if states.instant and (who==nil or who==player) then task.spawn(fastPrompt,p) end
    end)
    action(I,"Interaction status",function() tell("Interaction status","Start: "..tostring(remote("StartInteraction")~=nil).." | Complete: "..tostring(remote("CompleteInteraction")~=nil).." | Submitted: "..promptSent) end,"info")
    local function bagFolder() return workspace:FindFirstChild("Bags") end
    local function zone()
        local a=workspace:FindFirstChild("BagSecuredArea")
        if not a then return nil end
        if a:IsA("BasePart") then return a end
        local p=a:FindFirstChild("FloorPart",true)
        return p and p:IsA("BasePart") and p or a:FindFirstChildWhichIsA("BasePart",true)
    end
    local function bags()
        local out,seen={},{}
        local f=bagFolder()
        if f then for _,p in ipairs(f:GetDescendants()) do
            if p:IsA("BasePart") then
                local n=string.lower(p.Name)
                if string.find(n,"bag",1,true) and not string.find(n,"weld",1,true) then
                    local assembly=p.AssemblyRootPart or p
                    if assembly:IsDescendantOf(f) and not seen[assembly] then seen[assembly]=true; table.insert(out,assembly) end
                end
            end
        end end
        return out
    end
    local bagBusy=false
    local function moveBags(toZone)
        if bagBusy then return end
        local r=root(); local target=toZone and zone() or r
        if not r or not target then tell("Bags","Character or extraction floor missing."); return end
        local all=bags()
        if #all==0 then tell("Bags","No dropped bag parts detected."); return end
        bagBusy=true
        local dest=target.CFrame*CFrame.new(0,toZone and 4 or 1,toZone and 0 or -5)
        task.spawn(function()
            local moved,removed,near=0,0,0
            for _,p in ipairs(all) do
                if not live then break end
                if p.Parent and pcall(function() p.CFrame=dest end) then moved+=1 end
            end
            task.wait(.5)
            for _,p in ipairs(all) do
                if not p:IsDescendantOf(workspace) then removed+=1
                elseif (p.Position-dest.Position).Magnitude<12 then near+=1 end
            end
            bagBusy=false
            if live then tell("Bags",string.format("%d attempted / %d nearby / %d removed. Payout unverified.",moved,near,removed)) end
        end)
    end
    action(B,"Bring all bags",function() moveBags(false) end,"navigation")
    action(B,"Bags to van",function() moveBags(true) end,"navigation")
    toggle(B,"extract","Auto extract bags",function(v) if v then moveBags(true) end end)
    action(B,"Teleport to extraction",function()
        local r,z=root(),zone()
        if r and z then r.CFrame=z.CFrame+Vector3.new(0,5,0) else tell("Extraction","Floor not loaded.") end
    end,"navigation")
    action(B,"Bag detection",function() tell("Heist objects",#bags().." dropped bag assemblies | Extraction: "..tostring(zone()~=nil)) end,"scan")
    local bulkBusy=false
    local function bulkPrompt(filter,title)
        if bulkBusy then return end
        bulkBusy=true
        task.spawn(function()
            local sent=0
            local ok,err=pcall(function()
                for _,p in ipairs(workspace:GetDescendants()) do
                    if not live then break end
                    if p:IsA("ProximityPrompt") and p.Enabled and filter(p) then
                        if fastPrompt(p) then sent+=1 end
                        task.wait(.12)
                    end
                end
            end)
            bulkBusy=false
            if live then tell(title,sent.." activation attempts; completion unverified."..(ok and "" or (" Error: "..tostring(err)))) end
        end)
    end
    action(I,"Open deposit boxes",function()
        bulkPrompt(function(p) return p.ActionText=="OPEN" and string.find(string.lower(p:GetFullName()),"depositbox",1,true)~=nil end,"Deposit boxes")
    end)
    action(I,"Open safes",function()
        bulkPrompt(function(p) return p.ActionText=="PICK LOCK" and string.find(string.lower(p:GetFullName()),"safe",1,true)~=nil end,"Safes")
    end)
    local pagerClock=0
    toggle(I,"pager","Auto pager")
    toggle(B,"pickup","Auto bag pickup")
    on(Run.Heartbeat,function(dt)
        if not states.pager and not states.pickup then return end
        pagerClock+=dt
        if pagerClock<.5 then return end
        pagerClock=0
        local bodies=workspace:FindFirstChild("Bodies")
        if states.pager and bodies then
            for _,p in ipairs(bodies:GetDescendants()) do
                if p:IsA("ProximityPrompt") and p.Enabled then
                    local n=string.lower(p.ActionText.." "..p.Name)
                    if string.find(n,"pager",1,true) or string.find(n,"answer",1,true) then task.spawn(fastPrompt,p) end
                end
            end
        end
        if states.pickup then
            local r=root()
            if r then
                for _,f in ipairs({workspace:FindFirstChild("Bags") or workspace.Terrain,workspace:FindFirstChild("Lootables") or workspace.Terrain,workspace:FindFirstChild("RandomLoot") or workspace.Terrain}) do
                    for _,p in ipairs(f:GetDescendants()) do
                        if p:IsA("ProximityPrompt") and p.Enabled and (p.ActionText=="TAKE" or p.ActionText=="BAG" or p.ActionText=="GRAB" or p.ActionText=="PICK UP") then
                            local q=asPart(p.Parent)
                            if q and (q.Position-r.Position).Magnitude<=p.MaxActivationDistance then task.spawn(fastPrompt,p) end
                        end
                    end
                end
            end
        end
    end)
    -- Documented weapon data tables. Restore every modified setting on disable.
    local weaponOriginal=setmetatable({},{__mode="k"})
    local moduleCache=setmetatable({},{__mode="k"})
    local function weaponData()
        local tool=equipped()
        local mod=tool and tool:FindFirstChild("Data")
        if not mod or not mod:IsA("ModuleScript") then return end
        if moduleCache[mod]~=nil then return moduleCache[mod] or nil end
        local ok,v=pcall(require,mod)
        moduleCache[mod]=ok and type(v)=="table" and v or false
        return moduleCache[mod] or nil
    end
    local function restoreWeapons()
        for t,fields in pairs(weaponOriginal) do
            for k,v in pairs(fields) do pcall(function() t[k]=v end) end
        end
        table.clear(weaponOriginal)
    end
    local function writeWeapon(t,k,v)
        if type(t[k])~="number" or table.isfrozen(t) then return false end
        local o=weaponOriginal[t] or {}; weaponOriginal[t]=o
        if o[k]==nil then o[k]=t[k] end
        t[k]=v
        return true
    end
    toggle(W,"weapon","Weapon mods",function(v)
        if not v then restoreWeapons() elseif not weaponData() then tell("Weapons","Equip a gun with a readable Data module first.") end
    end)
    slider(W,"fireDelay","Fire delay",.03,1,.01)
    slider(W,"accuracy","Gun accuracy",1,100,1)
    slider(W,"reload","Reload time",.1,4,.1)
    slider(W,"bolt","Bolt duration",.05,2,.05)
    action(W,"Weapon status",function()
        local d=weaponData()
        if not d then tell("Weapons","Data module not found."); return end
        local a={}
        for _,k in ipairs({"FireDelay","Accuracy","ReloadTime","BoltDuration"}) do table.insert(a,k..": "..tostring(d[k])) end
        tell("Weapon data",table.concat(a," | "))
    end,"info")
    -- Infinite ammo and true bullet redirection intentionally omitted: no verified
    -- current ammo/shot API. No permanent hooks or guessed damage requests.
    -- Historical PlayerYell and HitObject endpoints; submit bounded requests.
    local function citizens()
        local f=workspace:FindFirstChild("Citizens")
        return f and f:GetChildren() or {}
    end
    local function yell(targets)
        local event=remote("PlayerYell")
        if not event then return false end
        if #targets==0 then return true end
        for i=1,#targets,20 do
            local batch={}
            for j=i,math.min(i+19,#targets) do table.insert(batch,targets[j]) end
            event:FireServer(batch)
            if i+20<=#targets then task.wait(.15) end
        end
        return true
    end
    action(M,"Yell all citizens",function()
        local a=citizens()
        if not yell(a) then tell("Yell","PlayerYell event missing.") else tell("Yell",#a.." targets submitted; server acceptance unverified.") end
    end,"users")
    local yelled=setmetatable({},{__mode="k"})
    toggle(M,"autoYell","Auto yell new citizens",function(v) if not v then table.clear(yelled) end end)
    slider(M,"markInterval","Auto yell interval",.5,5,.5)
    local function breakObjects(folder, camera)
        local event,tool=remote("HitObject"),equipped()
        local f=workspace:FindFirstChild(folder)
        if not event or not tool or not f then tell("Objects","Equip a weapon and enter a heist; required objects/event not found."); return end
        local n=0
        for _,o in ipairs(f:GetChildren()) do
            if not live then break end
            local p=camera and (o:FindFirstChild("Union",true) or o:FindFirstChild("CamPart",true) or o:FindFirstChild("Head",true) or asPart(o)) or o
            if p and p:IsA("BasePart") then
                event:FireServer(tool,p,false,nil,nil,Vector3.zero,90,nil,p.Position)
                n+=1
                if n%8==0 then task.wait(.15) end
            end
        end
        tell("Objects",n.." hit requests submitted. Destruction not verified.")
    end
    action(M,"Destroy cameras",function() breakObjects("Cameras",true) end,"camera")
    action(M,"Break glass",function() breakObjects("Glass",false) end,"target")
    -- Native ESP: use exact heist NPC folders instead of guessing model names.
    local hues={Red="#FF666E",Blue="#86AEFF",Green="#76F1AB",Orange="#FFAD63",Purple="#C49AFF",White="#FFFFFF",Yellow="#FFE078",Cyan="#57D6D1"}
    local colorChoices={"Red","Blue","Green","Orange","Purple","White","Yellow","Cyan"}
    local fixed={Guards="Red",Bags="Cyan",Cameras="Yellow",Keys="Purple",Drills="Orange",Interactions="White",Crew="Blue"}
    local espRoot=make("Folder",overlay,{Name="Horizon7ESP"})
    local highlightRoot=make("Folder",workspace,{Name="HorizonHeistOutlines"})
    local markers={}
    local function remove(o)
        local m=markers[o]
        if m then m.h:Destroy(); m.b:Destroy(); markers[o]=nil end
    end
    local function colorFor(k)
        local name=k=="Police" and settings.policeColor or k=="Citizens" and settings.citizenColor or k=="Lootables" and settings.lootColor or fixed[k] or "White"
        return Color3.fromHex(hues[name] or hues.White)
    end
    local function clearESP() for o in pairs(markers) do remove(o) end end
    for _,k in ipairs({"Guards","Police","Citizens","Lootables","Bags","Cameras","Keys","Drills","Interactions","Crew"}) do
        toggle(E,"esp"..k,"Show "..k,function(v) if not v then for o,m in pairs(markers) do if m.kind==k then remove(o) end end end end)
    end
    toggle(O,"names","Object names")
    toggle(O,"health","Police health")
    toggle(O,"distance","Distance labels")
    toggle(O,"occluded","Visible only")
    dropdown(O,"style","ESP style",{"Outline","Filled","Labels only"})
    dropdown(O,"policeColor","Police color",colorChoices)
    dropdown(O,"citizenColor","Citizen color",colorChoices)
    dropdown(O,"lootColor","Lootable color",colorChoices)
    slider(O,"espDistance","ESP distance",30,600,10)
    slider(O,"espLimit","ESP marker limit",4,30,1)
    local function espUpdate()
        local r=root()
        if not r then clearESP(); return end
        local list,seen={},{}
        local function add(o,k)
            if not o or seen[o] or not states["esp"..k] then return end
            local p=asPart(o)
            if not p then return end
            local h=o:IsA("Model") and o:FindFirstChildOfClass("Humanoid")
            if h and h.Health<=0 then return end
            local d=(r.Position-p.Position).Magnitude
            if d<=settings.espDistance then seen[o]=true; table.insert(list,{o=o,p=p,k=k,h=h,d=d}) end
        end
        local function folder(f,k)
            if f and states["esp"..k] then for _,o in ipairs(f:GetChildren()) do add(o,k) end end
        end
        local police=workspace:FindFirstChild("Police")
        if police then for _,o in ipairs(police:GetChildren()) do
            local h=o:FindFirstChildOfClass("Humanoid")
            if h and h.Health>0 then local guard=string.lower(o.Name)=="guard" or string.lower(tostring(o:GetAttribute("Appearance") or ""))=="guard"; add(o,guard and "Guards" or "Police") end
        end end
        folder(workspace:FindFirstChild("Citizens"),"Citizens")
        folder(workspace:FindFirstChild("Bags"),"Bags")
        folder(workspace:FindFirstChild("Cameras"),"Cameras")
        folder(workspace:FindFirstChild("Lootables"),"Lootables")
        folder(workspace:FindFirstChild("RandomLoot"),"Lootables")
        if states.espLootables then for _,o in ipairs(workspace:GetChildren()) do if o.Name:match("^Deposit") then add(o,"Lootables") end end end
        local map=workspace:FindFirstChild("Map")
        if map then
            for _,n in ipairs({"BigLoot","SmallLoot","Crates"}) do folder(map:FindFirstChild(n),"Lootables") end
            folder(map:FindFirstChild("Keys"),"Keys")
            folder(map:FindFirstChild("Drills"),"Drills")
        end
        if states.espCrew then for _,p in ipairs(Players:GetPlayers()) do if p~=player then add(p.Character,"Crew") end end end
        if states.espInteractions or states.espDrills then
            for _,p in ipairs(workspace:GetDescendants()) do
                if p:IsA("ProximityPrompt") and p.Enabled then
                    local n=string.lower(p.ActionText.." "..p.ObjectText.." "..p.Name)
                    local part=asPart(p.Parent)
                    if string.find(n,"drill",1,true) and states.espDrills then add(part,"Drills")
                    else add(part,"Interactions") end
                end
            end
        end
        table.sort(list,function(a,b) return a.d<b.d end)
        local keep={}
        for i=1,math.min(settings.espLimit,#list) do
            local a=list[i]; local o=a.o; keep[o]=true
            local col=colorFor(a.k)
            local m=markers[o]
            if not m then
                local h=make("Highlight",highlightRoot,{Adornee=o,FillTransparency=1,OutlineTransparency=.12})
                local b=make("BillboardGui",espRoot,{Adornee=a.p,Size=UDim2.fromOffset(130,28),StudsOffset=Vector3.new(0,2.8,0),LightInfluence=0})
                local l=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextSize=11,Font=Enum.Font.GothamMedium,TextStrokeTransparency=.25,TextWrapped=true})
                m={h=h,b=b,l=l,kind=a.k}; markers[o]=m
            end
            m.h.FillColor=col; m.h.OutlineColor=col
            m.h.FillTransparency=settings.style=="Filled" and .78 or 1
            m.h.Enabled=settings.style~="Labels only"
            m.h.DepthMode=states.occluded and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
            m.b.AlwaysOnTop=not states.occluded; m.b.MaxDistance=settings.espDistance
            m.b.Enabled=states.names or states.distance or (states.health and (a.k=="Police" or a.k=="Guards")) or settings.style=="Labels only"
            local lines={}
            if states.names or settings.style=="Labels only" then table.insert(lines,o.Name) end
            if states.health and (a.k=="Police" or a.k=="Guards") and a.h then table.insert(lines,math.floor(a.h.Health).."/"..math.floor(a.h.MaxHealth).." HP") end
            if states.distance then table.insert(lines,math.floor(a.d).." st") end
            m.l.Text=table.concat(lines,"  "); m.l.TextColor3=col
        end
        for o in pairs(markers) do if not keep[o] then remove(o) end end
    end
    action(E,"Disable all ESP",function()
        for k,ctl in pairs(toggles) do if k:sub(1,3)=="esp" then ctl:Set(false) end end
        clearESP()
    end,"eye-off")
    -- A centered, native FOV circle works on touch without executor Drawing support.
    local ring=make("Frame",overlay,{Name="HorizonFOV",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(settings.fov*2,settings.fov*2),BackgroundTransparency=1,Visible=false})
    make("UICorner",ring,{CornerRadius=UDim.new(1,0)})
    make("UIStroke",ring,{Thickness=1,Color=Color3.fromRGB(235,235,235),Transparency=.25})
    toggle(A,"circle","Show FOV circle",function(v) ring.Visible=v end)
    slider(A,"fov","FOV radius",30,300,5,function() ring.Size=UDim2.fromOffset(settings.fov*2,settings.fov*2) end)
    local mouse=player:GetMouse()
    local aimTarget=nil
    local mt,oldIndex,indexHook
    local function removeAimHook()
        aimTarget=nil
        if not mt or not indexHook then return end
        local ok=pcall(function()
            if mt.__index==indexHook then
                local wasReadOnly=true
                if type(isreadonly)=="function" then wasReadOnly=isreadonly(mt) end
                setreadonly(mt,false)
                mt.__index=oldIndex
                setreadonly(mt,wasReadOnly)
            end
        end)
        if ok then mt=nil; oldIndex=nil; indexHook=nil end
    end
    local function installAimHook()
        if indexHook then return true end
        if type(getrawmetatable)~="function" or type(setreadonly)~="function" or type(newcclosure)~="function" then
            tell("Silent aim","Required executor hook support unavailable.")
            return false
        end
        local ok,err=pcall(function()
            mt=getrawmetatable(game)
            oldIndex=mt.__index
            if type(oldIndex)~="function" and type(oldIndex)~="table" then error("Unsupported index handler") end
            local previous=oldIndex
            indexHook=newcclosure(function(self,key)
                local part=aimTarget
                if live and states.silent and self==mouse and part and part.Parent then
                    if key=="Hit" then return part.CFrame elseif key=="Target" then return part end
                end
                if type(previous)=="function" then return previous(self,key) end
                return previous[key]
            end)
            local wasReadOnly=true
            if type(isreadonly)=="function" then wasReadOnly=isreadonly(mt) end
            setreadonly(mt,false)
            mt.__index=indexHook
            setreadonly(mt,wasReadOnly)
        end)
        if not ok then tell("Silent aim","Hook failed: "..tostring(err)); removeAimHook() end
        return ok
    end
    toggle(A,"silent","Silent aim",function(v)
        if v then
            if not installAimHook() then
                states.silent=false
                task.defer(function() if live then toggles.silent:Set(false) end end)
            else tell("Silent aim","Mouse hook enabled. Weapon compatibility is not confirmed.") end
        else removeAimHook() end
    end)
    toggle(A,"autoShoot","Auto shoot")
    toggle(A,"aimCitizens","Include citizens")
    toggle(A,"wallCheck","Wall check")
    toggle(A,"visibleCheck","Visible check")
    dropdown(A,"aimPart","Target part",{"Head","HumanoidRootPart","Torso"})
    slider(A,"aimDistance","Maximum aim distance",20,600,10)
    slider(A,"chance","Hit chance",0,100,5)
    local aimClock,shotClock=0,0
    on(Run.Heartbeat,function(dt)
        if not (states.silent or states.autoShoot or states.circle) then return end
        local cam=workspace.CurrentCamera
        local r=root()
        if not cam or not r then aimTarget=nil; return end
        local center=UIS.TouchEnabled and cam.ViewportSize/2 or Vector2.new(mouse.X,mouse.Y)
        ring.Position=UDim2.fromOffset(center.X,center.Y)
        aimClock+=dt; shotClock+=dt
        if aimClock<.08 then return end
        aimClock=0
        aimTarget=nil
        if not (states.silent or states.autoShoot) then return end
        local nearest,best=nil,settings.fov
        local folders={workspace:FindFirstChild("Police") or workspace.Terrain}
        if states.aimCitizens then table.insert(folders,workspace:FindFirstChild("Citizens") or workspace.Terrain) end
        for _,f in ipairs(folders) do
            for _,o in ipairs(f:GetChildren()) do
                local h=o:FindFirstChildOfClass("Humanoid")
                local p=o:FindFirstChild(settings.aimPart)
                if h and h.Health>0 and p and p:IsA("BasePart") and (p.Position-r.Position).Magnitude<=settings.aimDistance then
                    local v,visible=cam:WorldToViewportPoint(p.Position)
                    if v.Z>0 and (not states.visibleCheck or visible) then
                        local d=(Vector2.new(v.X,v.Y)-center).Magnitude
                        if d<best then
                            local clear=true
                            if states.wallCheck then
                                local params=RaycastParams.new()
                                params.FilterType=Enum.RaycastFilterType.Exclude
                                params.FilterDescendantsInstances=player.Character and {player.Character} or {}
                                local hit=workspace:Raycast(cam.CFrame.Position,p.Position-cam.CFrame.Position,params)
                                clear=not hit or hit.Instance:IsDescendantOf(o)
                            end
                            if clear then nearest,best=p,d end
                        end
                    end
                end
            end
        end
        if nearest and math.random(1,100)<=settings.chance then aimTarget=nearest end
        if states.autoShoot and states.silent and aimTarget and shotClock>=math.max(settings.fireDelay,.1) then
            shotClock=0
            local tool=equipped()
            if tool then pcall(function() tool:Activate() end) end
        end
    end)
    action(A,"Compatibility status",function() tell("Silent aim","Mouse hook: "..tostring(indexHook~=nil).." | Target: "..(aimTarget and aimTarget.Name or "none").." | Server hit validation unverified.") end,"info")
    action(H,"Heist compatibility",function()
        local a={}
        for _,n in ipairs({"Police","Citizens","Bags","Cameras","Lootables","Map","BagSecuredArea"}) do table.insert(a,n..": "..(workspace:FindFirstChild(n) and "yes" or "no")) end
        tell("Heist structures",table.concat(a," | "))
    end,"scan")
    action(H,"Game API status",function()
        local a={}
        for _,n in ipairs({"StartInteraction","CompleteInteraction","ThrowBag","PlayerYell","HitObject"}) do table.insert(a,n..": "..(remote(n) and "yes" or "no")) end
        tell("Game API",table.concat(a," | "))
    end,"info")
    local tEsp,tWeapon,tYell,tBag=0,0,0,0
    on(Run.Heartbeat,function(dt)
        tEsp+=dt; tWeapon+=dt; tYell+=dt; tBag+=dt
        if tEsp>=.4 then
            tEsp=0
            local enabled=false
            for k,v in pairs(states) do if v and k:sub(1,3)=="esp" then enabled=true; break end end
            if enabled then safe(espUpdate) elseif next(markers) then clearESP() end
        end
        if states.weapon and tWeapon>=.2 then
            tWeapon=0
            local d=weaponData()
            if d then pcall(function()
                writeWeapon(d,"FireDelay",settings.fireDelay)
                writeWeapon(d,"Accuracy",settings.accuracy)
                writeWeapon(d,"ReloadTime",settings.reload)
                writeWeapon(d,"BoltDuration",settings.bolt)
            end) end
        end
        if states.autoYell and tYell>=settings.markInterval then
            tYell=0
            local new={}
            for _,o in ipairs(citizens()) do if not yelled[o] then table.insert(new,o) end end
            if #new>0 then task.spawn(function() if live and states.autoYell and safe(function() if yell(new) then for _,o in ipairs(new) do yelled[o]=true end end end) then end end) end
        end
        if states.extract and tBag>=4 then tBag=0; if not bagBusy and #bags()>0 and zone() then moveBags(true) end end
    end)
    return function()
        live=false
        removeAimHook()
        for _,x in ipairs(conns) do pcall(function() x:Disconnect() end) end
        restoreSpeed(); restoreProperty("JumpPower"); restoreProperty("UseJumpPower"); restoreProperty("CanCollide"); restoreProperty("PlatformStand"); restoreProperty("Value")
        restorePrompts(); restoreWeapons(); clearESP()
        flyGui:Destroy(); ring:Destroy(); espRoot:Destroy(); highlightRoot:Destroy()
    end
end

end)()

local NotorietyCleanup=function() end
if isNotoriety then NotorietyCleanup=installNotoriety({player=player,make=make,page=page,notify=notify,overlay=overlay}) end
Settings:Dropdown({Title="Theme",NoConfig=true,NoSave=true,Values=Window.Themes,Value=Window:GetTheme(),Callback=function(v) Window:SetTheme(v) end})
Settings:Dropdown({Title="Menu key",NoConfig=true,NoSave=true,Values={"RightShift","RightControl","LeftAlt","Insert","Home","End","K","M","F1","F2"},Value=Window:GetMenuKey(),Callback=function(v) Window:SetMenuKey(v) end})
local profile="Config 1"
Settings:Dropdown({Title="Config profile",NoConfig=true,NoSave=true,Values={"Config 1","Config 2","Config 3"},Value=profile,Callback=function(v) profile=v end})
button(Settings,"Save config","Store current setup","settings",function()
    local disk=Window:SaveConfig(profile)
    notify("Config saved",disk and (profile.." saved.") or (profile.." stored for this session only."),"good")
end)
button(Settings,"Load config","Apply a saved setup","settings",function() if Window:LoadConfig(profile) then notify("Config loaded",profile.." applied.","good") else notify("Nothing saved",profile.." is empty.","warn") end end)
button(Settings,"Turn off universal tools","Restore Player controls","rotate-ccw",function() for _,ctl in ipairs(controls) do pcall(function() ctl:Set(false) end) end end)
local function cleanup(destroyWindow)
    if not active then return end
    active=false
    pcall(function() setNoclip(false); speedEnabled=false; restoreSpeed(); stopFly(); infJump=false; antiAfk=false; jumpBoost=false; restoreJump(); setInstant(false) end)
    pcall(DoorsCleanup); pcall(NotorietyCleanup); resetFov()
    for _,conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
    pcall(function() overlay:Destroy() end)
    if destroyWindow then pcall(function() Window:Destroy() end) end
    task.defer(function() if session.Parent then session:Destroy() end end)
end
stop.OnInvoke=function() cleanup(true); return true end
Window:OnDestroy(function() cleanup(false) end)
button(Settings,"Unload Horizon","Restore changes and close","log-out",function()
    Window:Dialog({Title="Unload Horizon?",Content="Restore changes and close the window.",Buttons={
        {Title="Cancel",Variant="Secondary",Callback=function() end},
        {Title="Unload",Variant="Destructive",Callback=function() cleanup(true) end},
    }})
end)
Window:Finish()
notify("Horizon 9.2.1 is ready",Window:GetMenuKey().." toggles the window on keyboard.","good")
end,function(e) return tostring(e).."\n"..debug.traceback() end)
if not ok then
    warn("[Horizon] Initialization failed: "..tostring(err))
    pcall(function()
        local pg=game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
        local session=pg and pg:FindFirstChild("HorizonSession")
        local stop=session and session:FindFirstChild("Stop")
        if stop and stop:IsA("BindableFunction") then task.spawn(function() pcall(function() stop:Invoke() end) end) end
        game:GetService("StarterGui"):SetCore("SendNotification",{Title="Horizon failed to load",Text=tostring(err):sub(1,200),Duration=8})
    end)
end

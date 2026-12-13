local ok, err = xpcall(function()
-- HORIZON // 6.1.0
-- Game-first dashboard. Use only in experiences where permitted.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local VERSION = "6.1.0"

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
local function createDashboard()
    local TweenService=game:GetService("TweenService")
    local HttpService=game:GetService("HttpService")
    local gameName=game.GameId==2440500124 or game.PlaceId==6516141723
    gameName=gameName and "DOORS" or ((game.GameId==16680835 or game.PlaceId==21532277) and "Notoriety" or nil)
    local palette={bg=c("#17171B"),panel=c("#2B2B31"),line=c("#424249"),text=c("#F2F2F7"),muted=c("#A0A0AA"),green=c("#50D890"),white=c("#FFFFFF")}
    local prefs={values={},opacity=0,x=.5,y=.5,ix=.5,iy=.10}
    local filename="HorizonPreferences_v6.json"
        if type(readfile)=="function" then
        local ok,data=pcall(function() return HttpService:JSONDecode(readfile(filename)) end)
        if ok and type(data)=="table" then
            for _,k in ipairs({"opacity","x","y","ix","iy"}) do if type(data[k])=="number" then prefs[k]=math.clamp(data[k],0,k=="opacity" and .8 or 1) end end
            if type(data.values)=="table" then prefs.values=data.values end
        end
    end
    local pending=false
    local function save()
        if pending or type(writefile)~="function" then return end
        pending=true
        task.delay(.25,function() pending=false; pcall(function() writefile(filename,HttpService:JSONEncode(prefs)) end) end)
    end
    local Window={groups={},connections={},restore={},links={},destroyed=false}
    local function bind(signal,fn) local v=signal:Connect(fn); table.insert(Window.connections,v); return v end
    local function round(o,r) make("UICorner",o,{CornerRadius=UDim.new(0,r or 16)}) end
    local function border(o,col) return make("UIStroke",o,{Color=col or palette.line,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
    local function label(parent,t,size,props)
        local p={BackgroundTransparency=1,Text=t,Font=Enum.Font.GothamMedium,TextSize=size or 13,TextColor3=palette.text,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd}
        for k,v in pairs(props or {}) do p[k]=v end
        return make("TextLabel",parent,p)
    end
    local function button(parent,t,props,fn)
        local p={BackgroundColor3=palette.panel,BorderSizePixel=0,Text=t,Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=palette.text,AutoButtonColor=true,TextTruncate=Enum.TextTruncate.AtEnd}
        for k,v in pairs(props or {}) do p[k]=v end
        local b=make("TextButton",parent,p); round(b,12); if fn then b.Activated:Connect(fn) end; return b
    end
    local function safe(fn,...)
        if not fn then return end
        local ok,err=pcall(fn,...)
        if not ok then warn("[Horizon] "..tostring(err)); pcall(function() StarterGui:SetCore("SendNotification",{Title="Horizon",Text=tostring(err),Duration=4}) end) end
    end
    local function tween(o,time,props) TweenService:Create(o,TweenInfo.new(time,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play() end
    local gui=make("ScreenGui",pg,{Name="HorizonDashboard",ResetOnSpawn=false,DisplayOrder=100,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local root=make("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=palette.bg,BorderSizePixel=0,ClipsDescendants=true,Visible=false,BackgroundTransparency=prefs.opacity}); round(root,22); border(root)
    local loader=make("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(290,180),BackgroundColor3=palette.bg,BorderSizePixel=0}); round(loader,22); border(loader)
    label(loader,"◉",32,{Position=UDim2.fromOffset(0,12),Size=UDim2.new(1,0,0,40),TextXAlignment=Enum.TextXAlignment.Center})
    label(loader,"Horizon",23,{Position=UDim2.fromOffset(0,51),Size=UDim2.new(1,0,0,29),TextXAlignment=Enum.TextXAlignment.Center,Font=Enum.Font.GothamBold})
    local status=label(loader,"Initializing…",12,{Position=UDim2.fromOffset(12,87),Size=UDim2.new(1,-24,0,37),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,TextColor3=palette.muted})
    local track=make("Frame",loader,{Position=UDim2.new(0,22,1,-44),Size=UDim2.new(1,-44,0,5),BackgroundColor3=palette.line,BorderSizePixel=0}); round(track,5)
    local fill=make("Frame",track,{Size=UDim2.fromScale(0,1),BackgroundColor3=palette.white,BorderSizePixel=0}); round(fill,5)
    local percent=label(loader,"0%",11,{Position=UDim2.new(0,0,1,-31),Size=UDim2.new(1,0,0,22),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=palette.muted})
    function Window:Progress(n,s,positive) status.Text=s; status.TextColor3=positive and palette.green or palette.muted; percent.Text=math.floor(n*100).."%"; tween(fill,.16,{Size=UDim2.fromScale(n,1)}); task.wait(.12) end
    Window:Progress(.12,"Detecting experience…")
    Window:Progress(.30,gameName and (gameName.." detected") or "Unsupported game — universal utilities",gameName~=nil)
    if not gameName then task.wait(.7) end
    local header=make("Frame",root,{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1})
    local back=button(header,"‹",{Position=UDim2.fromOffset(7,6),Size=UDim2.fromOffset(35,30),TextSize=26,BackgroundTransparency=1,Visible=false})
    local heading=label(header,"Horizon",17,{Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-120,1,0),Font=Enum.Font.GothamBold,Active=true})
    local gear=button(header,"⚙",{Position=UDim2.new(1,-75,0,5),Size=UDim2.fromOffset(32,32),TextSize=19,BackgroundTransparency=1})
    local minimize=button(header,"−",{Position=UDim2.new(1,-39,0,5),Size=UDim2.fromOffset(32,32),TextSize=22,BackgroundTransparency=1})
    local island=button(gui,"◉  Horizon",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(112,36),BackgroundColor3=c("#101013"),TextSize=13,Visible=false}); island:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(1,0); border(island)
    local host=make("Frame",root,{Position=UDim2.fromOffset(11,43),Size=UDim2.new(1,-22,1,-54),BackgroundTransparency=1})
    local dashboard=make("Frame",host,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
    local titleCard=make("Frame",dashboard,{Size=UDim2.new(1,0,0,46),BackgroundColor3=palette.panel,BorderSizePixel=0}); round(titleCard,13)
    local gameTitle=label(titleCard,gameName or "Universal utilities",17,{Position=UDim2.fromOffset(12,4),Size=UDim2.new(1,-24,0,22),Font=Enum.Font.GothamBold})
    local gameStatus=label(titleCard,gameName and "●  Game detected" or "Unsupported experience",10,{Position=UDim2.fromOffset(12,25),Size=UDim2.new(1,-24,0,17),TextColor3=gameName and palette.green or palette.muted})
    local folderButton=button(dashboard,"Universal utilities     ›",{Position=UDim2.new(0,0,1,-33),Size=UDim2.new(1,0,0,33),TextSize=12})
    local function scroller(parent,position,size)
        local f=make("ScrollingFrame",parent,{Position=position,Size=size,BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=2,ScrollBarImageColor3=palette.muted,ClipsDescendants=true})
        local l=make("UIGridLayout",f,{CellSize=UDim2.new(.5,-5,0,62),CellPadding=UDim2.fromOffset(8,8),FillDirectionMaxCells=2,SortOrder=Enum.SortOrder.LayoutOrder})
        bind(l:GetPropertyChangedSignal("AbsoluteContentSize"),function() f.CanvasSize=UDim2.fromOffset(0,l.AbsoluteContentSize.Y+3) end)
        return f,l
    end
    local categoryGrid,categoryLayout=scroller(dashboard,UDim2.fromOffset(0,53),UDim2.new(1,0,1,-91))
    local group=gameName and "Game" or "Universal"
    local selected,modal
    local function closeModal() if modal then modal:Destroy(); modal=nil end end
    local function iconFor(s)
        local map={Run="◷",Heist="◷",Interaction="⚡",Movement="↗",Stealth="◈",Alerts="!",ESP="◎",Puzzles="◇",Visuals="◐",Combat="⊕",Performance="◷",Camera="◉",Session="↻",Settings="⚙",Quick="◆",Colors="◐",Automation="⚡",["Heist tools"]="▣",["ESP options"]="⚙",Bags="▣"}
        return map[s] or "◇"
    end
    local function tile(parent,title,icon,detail,order,callback)
        local f=button(parent,"",{LayoutOrder=order,AutoButtonColor=false},callback); f:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,15)
        local outline=border(f)
        local glyph=label(f,icon or "◇",20,{Position=UDim2.fromOffset(10,4),Size=UDim2.new(1,-48,0,25)})
        local name=label(f,title,12,{Position=UDim2.fromOffset(10,28),Size=UDim2.new(1,-20,0,19),Font=Enum.Font.GothamBold})
        local sub=label(f,detail or "",10,{Position=UDim2.fromOffset(10,47),Size=UDim2.new(1,-20,0,15),TextColor3=palette.muted})
        if parent==categoryGrid then
            glyph.Position=UDim2.fromOffset(12,0); glyph.Size=UDim2.fromOffset(30,44)
            name.Position=UDim2.fromOffset(48,6); name.Size=UDim2.new(1,-54,0,20)
            sub.Position=UDim2.fromOffset(48,25); sub.Size=UDim2.new(1,-54,0,16)
        end
        return f,outline,glyph,sub,name
    end
    local function setHeading(s,isBack) heading.Text=s; back.Visible=isBack; heading.Position=UDim2.fromOffset(isBack and 43 or 14,0); heading.Size=UDim2.new(1,isBack and -145 or -110,1,0) end
    local function showPage(p)
        closeModal(); if selected then selected.frame.Visible=false end
        selected=p; dashboard.Visible=false; p.frame.Visible=true; p.frame.CanvasPosition=Vector2.zero; setHeading(p.name,true)
    end
    local function showDashboard(which)
        closeModal(); if selected then selected.frame.Visible=false end; selected=nil
        group=which; dashboard.Visible=true; setHeading("Horizon",which=="Universal" and gameName~=nil)
        gameTitle.Text=which=="Game" and (gameName or "Game") or "Universal utilities"
        gameStatus.Text=which=="Game" and "●  Game detected" or (gameName and "Secondary tools" or "Unsupported experience")
        gameStatus.TextColor3=which=="Game" and palette.green or palette.muted
        folderButton.Visible=which=="Game"
        categoryGrid.Size=UDim2.new(1,0,1,which=="Game" and -91 or -54)
        for _,o in ipairs(categoryGrid:GetChildren()) do if o:IsA("GuiButton") then o:Destroy() end end
        local g=Window.groups[which]; if not g then return end
        local n=0
        for _,p in ipairs(g.pages) do
            if p.name~="Settings" and p.name~="ESP options" then n+=1; tile(categoryGrid,p.name,iconFor(p.name),tostring(p.count).." controls",n,function() showPage(p) end) end
        end
        categoryGrid.CanvasPosition=Vector2.zero
    end
    back.Activated:Connect(function() if selected and selected.name=="ESP options" then showPage(Window.groups.Game.lookup.ESP) elseif selected then showDashboard(group) else showDashboard(gameName and "Game" or "Universal") end end)
    folderButton.Activated:Connect(function() showDashboard("Universal") end)
    gear.Activated:Connect(function() local p=Window.groups.Universal and Window.groups.Universal.lookup.Settings; if p then showPage(p) end end)
    minimize.Activated:Connect(function() closeModal(); root.Visible=false; island.Visible=true end)
    local function viewport() local cam=workspace.CurrentCamera; return cam and cam.ViewportSize or Vector2.new(740,420) end
    local function place(obj,x,y)
        local v=viewport(); local half=obj.AbsoluteSize/2
        local px=math.clamp(x*v.X,half.X,math.max(half.X,v.X-half.X)); local py=math.clamp(y*v.Y,half.Y,math.max(half.Y,v.Y-half.Y))
        obj.Position=UDim2.fromOffset(px,py)
    end
    local function resize()
        local v=viewport(); local landscape=v.X>v.Y
        root.Size=UDim2.fromOffset(math.min(v.X-20,math.max(270,math.min(650,v.X*(landscape and .61 or .91)))),math.min(v.Y-18,math.max(200,math.min(505,v.Y*(landscape and .85 or .68)))))
        place(root,prefs.x,prefs.y); place(island,prefs.ix,prefs.iy)
        local cellHeight=math.clamp(math.floor((root.Size.Y.Offset-162)/3),48,76)
        categoryLayout.CellSize=UDim2.new(.5,-5,0,cellHeight)
        for _,g in pairs(Window.groups) do for _,p in ipairs(g.pages) do p.layout.CellSize=UDim2.new(.5,-5,0,math.max(68,cellHeight)) end end
    end
    local camConn
    local function attach() if camConn then camConn:Disconnect() end; local cam=workspace.CurrentCamera; if cam then camConn=bind(cam:GetPropertyChangedSignal("ViewportSize"),resize) end; resize() end
    bind(workspace:GetPropertyChangedSignal("CurrentCamera"),attach); attach()
    local function draggable(handle,obj,xkey,ykey,onTap)
        local drag,start,origin,moved
        handle.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=i; start=i.Position; origin=obj.AbsolutePosition+obj.AbsoluteSize/2; moved=false end end)
        bind(UIS.InputChanged,function(i)
            if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
                local d=i.Position-start; if d.Magnitude>5 then moved=true end
                if moved then local v=viewport(); place(obj,(origin.X+d.X)/v.X,(origin.Y+d.Y)/v.Y) end
            end
        end)
        bind(UIS.InputEnded,function(i) if i==drag then
            drag=nil
            if moved then local v=viewport(); prefs[xkey]=obj.Position.X.Offset/v.X; prefs[ykey]=obj.Position.Y.Offset/v.Y; save() elseif onTap then onTap() end
        end end)
    end
    draggable(heading,root,"x","y")
    draggable(island,island,"ix","iy",function() root.Visible=true; island.Visible=false end)
    local function modalBox(title)
        closeModal(); modal=make("Frame",root,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=.32,BorderSizePixel=0,ZIndex=30,Active=true})
        local b=make("Frame",modal,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.88,0,.87,0),BackgroundColor3=palette.bg,BorderSizePixel=0,ZIndex=31}); round(b,18); border(b)
        label(b,title,16,{Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-60,0,40),ZIndex=32,Font=Enum.Font.GothamBold})
        button(b,"×",{Position=UDim2.new(1,-39,0,5),Size=UDim2.fromOffset(32,30),ZIndex=32,TextSize=19},closeModal)
        return b
    end
    local function openMenu(title,values,callback)
        local b=modalBox(title)
        local sc=make("ScrollingFrame",b,{Position=UDim2.fromOffset(10,42),Size=UDim2.new(1,-20,1,-52),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=2,ZIndex=32})
        make("UIGridLayout",sc,{CellSize=UDim2.new(.5,-4,0,38),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder})
        for i,v in ipairs(values) do local value=v; button(sc,tostring(v),{LayoutOrder=i,ZIndex=33},function() closeModal(); callback(value) end) end
    end
    local persistent={ ["Walk speed"]=true,["Field of view"]=true,["Light radius"]=true,["Low health threshold"]=true,["Maximum distance"]=true,["Marker limit"]=true,["Fill transparency"]=true,["Outline transparency"]=true,["Rescan interval"]=true,["Window transparency"]=true,["Crosshair color"]=true,["Color preset"]=true,["Brightness"]=true,["Saturation"]=true,["Contrast"]=true }
    local function page(which,name)
        local g=Window.groups[which]; if not g then g={pages={},lookup={}}; Window.groups[which]=g end
        if g.lookup[name] then return g.lookup[name] end
        local p={name=name,count=0,toggles={},sliders={}}; table.insert(g.pages,p); g.lookup[name]=p
        p.frame,p.layout=scroller(host,UDim2.new(),UDim2.fromScale(1,1)); p.frame.Visible=false
        local function add(title,icon,detail,callback) p.count+=1; return tile(p.frame,title,icon,detail,p.count,callback) end
        local function key(t) return which..":"..(which=="Game" and (gameName or "Other") or "Universal")..":"..name..":"..t end
        function p:Button(o) return add(o.Title,"↗","Open",function() safe(o.Callback) end) end
        function p:Toggle(o)
            local state=o.Value==true; local ctl={}
            local f,outline,glyph,sub=add(o.Title,"○","Disabled",function() ctl:Set(not state) end)
            local function paint() outline.Color=state and palette.green or palette.line; glyph.TextColor3=state and palette.green or palette.muted; glyph.Text=state and "✓" or "○"; sub.Text=state and "Enabled" or "Disabled"; sub.TextColor3=state and palette.green or palette.muted end
            function ctl:Set(v) state=v==true; paint(); safe(o.Callback,state) end
            function ctl:AddSettings(open) button(f,"⚙",{Position=UDim2.new(1,-34,0,3),Size=UDim2.fromOffset(30,28),TextSize=16,BackgroundTransparency=1},open) end
            p.toggles[o.Title]=ctl; paint(); return ctl
        end
        function p:Slider(o)
            local lo,hi,step=o.Value.Min,o.Value.Max,o.Step or 1; local v=o.Value.Default; local k=key(o.Title); local persist=persistent[o.Title]
            if persist and type(prefs.values[k])=="number" then v=math.clamp(prefs.values[k],lo,hi) end
            if o.Title=="Window transparency" then v=prefs.opacity end
            local ctl={}; local sub,readout
            local function fmt() return string.format("%.3g",v) end
            local function open()
                local b=modalBox(o.Title)
                readout=label(b,fmt(),26,{Position=UDim2.fromOffset(14,43),Size=UDim2.new(1,-28,0,35),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=32})
                local bar=button(b,"",{Position=UDim2.new(0,22,.52,0),Size=UDim2.new(1,-44,0,20),ZIndex=32,BackgroundColor3=palette.line,AutoButtonColor=false})
                local progress=make("Frame",bar,{Size=UDim2.fromScale((v-lo)/math.max(hi-lo,.00001),1),BackgroundColor3=palette.green,BorderSizePixel=0,ZIndex=33}); round(progress,10)
                local dragging
                local function move(x) ctl:Set(lo+(hi-lo)*math.clamp((x-bar.AbsolutePosition.X)/math.max(1,bar.AbsoluteSize.X),0,1)); progress.Size=UDim2.fromScale((v-lo)/math.max(hi-lo,.00001),1) end
                bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=i; move(i.Position.X) end end)
                local a,bb; a=UIS.InputChanged:Connect(function(i) if dragging and (i==dragging or (dragging.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then move(i.Position.X) end end)
                bb=UIS.InputEnded:Connect(function(i) if i==dragging then dragging=nil end end)
                b.Destroying:Connect(function() a:Disconnect(); bb:Disconnect(); readout=nil end)
                button(b,"−",{Position=UDim2.new(0,22,1,-48),Size=UDim2.fromOffset(44,35),ZIndex=32,TextSize=20},function() ctl:Set(v-step); progress.Size=UDim2.fromScale((v-lo)/(hi-lo),1) end)
                button(b,"+",{Position=UDim2.new(1,-66,1,-48),Size=UDim2.fromOffset(44,35),ZIndex=32,TextSize=20},function() ctl:Set(v+step); progress.Size=UDim2.fromScale((v-lo)/(hi-lo),1) end)
                button(b,"Done",{Position=UDim2.new(.5,-42,1,-48),Size=UDim2.fromOffset(84,35),ZIndex=32},closeModal)
            end
            function ctl:Set(x) v=math.clamp(lo+math.floor((x-lo)/step+.5)*step,lo,hi); if sub then sub.Text=fmt().."  ·  Adjust" end; if readout then readout.Text=fmt() end; if persist then prefs.values[k]=v; save() end; safe(o.Callback,v) end
            local f,_,_,s=add(o.Title,"⚙",fmt().."  ·  Adjust",open); sub=s
            local links={["Walk speed"]="Custom walk speed",["Field of view"]="Apply custom FOV",["Light radius"]="Personal light",["Low health threshold"]="Low health alert"}
            if links[o.Title] then table.insert(Window.links,function() local t=p.toggles[links[o.Title]]; if t then t:AddSettings(open); f:Destroy(); p.count-=1; sub=nil end end) end
            if persist then table.insert(Window.restore,function() safe(o.Callback,v) end) end
            return ctl
        end
        function p:Dropdown(o)
            local v=o.Value; local k=key(o.Title); local persist=persistent[o.Title]
            if persist and table.find(o.Values,prefs.values[k]) then v=prefs.values[k] end
            local ctl={}; local _,_,_,sub=add(o.Title,"⚙",tostring(v),function() openMenu(o.Title,o.Values,function(x) ctl:Select(x) end) end)
            function ctl:Select(x) v=x; sub.Text=tostring(x); if persist then prefs.values[k]=x; save() end; safe(o.Callback,x) end
            if persist then table.insert(Window.restore,function() safe(o.Callback,v) end) end
            return ctl
        end
        function p:Paragraph(o) end
        resize(); return p
    end
    function Window:Dialog(o) local values,lookup={},{}; for _,b in ipairs(o.Buttons) do table.insert(values,b.Title); lookup[b.Title]=b.Callback end; openMenu(o.Title,values,function(v) safe(lookup[v]) end) end
    function Window:SelectTab(index) showDashboard(index==2 and gameName and "Game" or "Universal") end
    function Window:SetBackgroundTransparency(v) prefs.opacity=math.clamp(v,0,.8); root.BackgroundTransparency=prefs.opacity; save() end
    function Window:OnDestroy(fn) self.onDestroy=fn end
    function Window:Destroy() if self.destroyed then return end; self.destroyed=true; closeModal(); for _,x in ipairs(self.connections) do x:Disconnect() end; gui:Destroy() end
    function Window:Finish()
        local g=self.groups.Game
        if g and g.lookup.ESP and g.lookup["ESP options"] then
            g.lookup.ESP:Button({Title="ESP settings",Callback=function() showPage(g.lookup["ESP options"]) end})
        end
        for _,f in ipairs(self.links) do f() end
        for _,f in ipairs(self.restore) do f() end
        self:Progress(.93,gameName and ("Preparing "..gameName.." dashboard") or "Preparing universal utilities",gameName~=nil)
        showDashboard(gameName and "Game" or "Universal"); self:Progress(1,"Ready",true); task.wait(.18); loader:Destroy(); root.Visible=true; resize()
    end
    return Window,page
end
local Window,page=createDashboard()
local function notify(title,content)
    pcall(function() StarterGui:SetCore("SendNotification",{Title=title,Text=tostring(content),Duration=4}) end)
end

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
local originalShadows = nil
local effects = {}
local reduceEffects = false
local function isPostEffect(obj) return obj:IsA("PostEffect") end
local function disableEffect(obj)
    if not reduceEffects or not isPostEffect(obj) or obj.Name == "HorizonColor" then return end
    if effects[obj] == nil then effects[obj]=obj.Enabled end
    obj.Enabled=false
end
local function setReduced(state)
    reduceEffects=state
    if state then
        for _,obj in ipairs(Lighting:GetChildren()) do disableEffect(obj) end
        local cam=workspace.CurrentCamera
        if cam then for _,obj in ipairs(cam:GetChildren()) do disableEffect(obj) end end
    else
        for obj,enabled in pairs(effects) do pcall(function() obj.Enabled=enabled end) end
        table.clear(effects)
    end
end
connect(Lighting.ChildAdded,disableEffect)
local function setShadows(state)
    if state then
        if originalShadows == nil then originalShadows=Lighting.GlobalShadows end
        Lighting.GlobalShadows=false
    elseif originalShadows ~= nil then
        Lighting.GlobalShadows=originalShadows; originalShadows=nil
    end
end
local color = make("ColorCorrectionEffect",Lighting,{Name="HorizonColor",Enabled=false})
local filters = {
    ["Original"]={0,0,0,c("#FFFFFF")},
    ["Monochrome"]={0,.05,-1,c("#FFFFFF")},
    ["Cool film"]={0,.10,-.12,c("#D4E7FF")},
    ["Warm film"]={0,.06,-.10,c("#FFE5C5")},
    ["Soft color"]={.015,-.08,-.20,c("#FFFFFF")},
}
local filterName, brightness, saturation, contrast = "Original",0,0,0
local colorEnabled=false
local function updateColor()
    local f=filters[filterName] or filters.Original
    color.Brightness=math.clamp(f[1]+brightness,-1,1)
    color.Contrast=math.clamp(f[2]+contrast,-1,1)
    color.Saturation=math.clamp(f[3]+saturation,-1,1)
    color.TintColor=f[4]
    color.Enabled=colorEnabled and (filterName~="Original" or brightness~=0 or saturation~=0 or contrast~=0)
end

local isDoors = game.GameId == 2440500124 or game.PlaceId == 6516141723
local isNotoriety = game.GameId == 16680835 or game.PlaceId == 21532277
local Home=page("Universal","Quick")
Window:Progress(.48,"Loading universal utilities")
local Movement=page("Universal","Movement")
local Interaction=page("Universal","Interact")
local Performance=page("Universal","Performance")
local Camera=page("Universal","Camera")
local Visuals=page("Universal","Colors")
local Session=page("Universal","Session")
local Settings=page("Universal","Settings")
local Game=page("Game",isDoors and "Run" or "Heist tools")
local Library=Game
local Gameplay,ESP,Alerts,ESPSettings,Log,GameVisuals,HeistInteraction,HeistBags
if isDoors or isNotoriety then
    Gameplay=page("Game","Automation")
    Alerts=page("Game",isDoors and "Alerts" or "Stealth")
    ESP=page("Game","ESP")
    ESPSettings=page("Game","ESP options")
    Log=page("Game",isDoors and "Puzzles" or "Heist tools")
    GameVisuals=page("Game",isDoors and "Visuals" or "Combat")
    if isNotoriety then HeistInteraction=page("Game","Interaction"); HeistBags=page("Game","Bags") end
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
-- Movement and ordinary prompt controls; off by default, reversible on unload.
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
local noclipToggle=toggle(Movement,"Noclip","Disable local character collisions.",setNoclip)
local instantToggle={Set=function(_,v) setInstant(v) end}
if not isNotoriety then instantToggle=toggle(Interaction,"Instant interaction","Remove hold delay for standard prompts.",setInstant) end
button(Movement,"Restore collisions","Disable noclip and restore original collisions.","rotate-ccw",function() noclipToggle:Set(false) end)
if not isNotoriety then button(Interaction,"Restore prompt delays","Disable instant interaction and restore prompt timings.","rotate-ccw",function() instantToggle:Set(false) end) end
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
local speedToggle=toggle(Movement,"Custom walk speed","Local movement speed override.",function(v) speedEnabled=v; if v then applySpeed() else restoreSpeed() end end)
slider(Movement,"Walk speed","Studs per second",8,40,22,1,function(v) speedValue=v; applySpeed() end)
connect(player.CharacterAdded,function() task.defer(function() local ch=player.Character; if ch then ch:WaitForChild("Humanoid",5); applySpeed() end end) end)

paragraph(Home,"HORIZON / 6.1",(isDoors and "DOORS" or isNotoriety and "NOTORIETY" or "UNIVERSAL").." EDITION\nDesigned for mobile and desktop.","orbit")
paragraph(Home,"Current session",player.DisplayName.."  /  "..(UIS.TouchEnabled and "TOUCH" or "DESKTOP").."\nPlace ID: "..game.PlaceId,"user")
local function report()
    notify("Session diagnostics",string.format("%d FPS | %s | %s",fps,ping(),memory()))
end
button(Home,"Quick diagnostics","Show frame rate, ping and memory usage.","activity",report)

paragraph(Home,"Modular game library","Open the Game tab for automatically detected game-specific features.","layers")

paragraph(Performance,"Diagnostics","Local measurements. Actual performance depends on the experience and device.","activity")
local hudToggle=toggle(Performance,"Live performance HUD","Show FPS, ping, RAM and session time.",function(state) hud.Visible=state end)
button(Performance,"Performance snapshot","Display the latest readings.","gauge",report)
button(Performance,"Reset session timer","Restart the elapsed-time counter.","timer",function() sessionStart=os.clock() end)
paragraph(Performance,"Rendering","Optional local rendering changes. They may not improve FPS on every device.","monitor")
local postToggle=toggle(Performance,"Reduce post-processing","Disable existing bloom, blur and other post effects locally.",setReduced)
local shadowToggle=toggle(Performance,"Disable shadows","Reduce local dynamic shadows.",setShadows)

paragraph(Camera,"Camera","Adjust your own camera. Some experiences override these settings.","camera")
local initialFov=workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70
fovValue=math.clamp(math.floor(initialFov+.5),50,100)
local fovSlider=slider(Camera,"Field of view","Adjust the view angle; enable the override below.",50,100,fovValue,1,function(value) fovValue=value; if fovActive then applyFov() end end)
local fovToggle=toggle(Camera,"Apply custom FOV","Use the selected field of view on your camera.",function(state) if state then fovActive=true; applyFov() else resetFov() end end)
button(Camera,"Restore original camera","Return the field of view to its previous value.","rotate-ccw",function() resetFov(); pcall(function() fovToggle:Set(false) end) end)
button(Camera,"Camera information","Show viewport resolution and field of view.","scan",function()
    local cam=workspace.CurrentCamera
    if cam then notify("Camera",string.format("%d x %d | FOV %.0f",cam.ViewportSize.X,cam.ViewportSize.Y,cam.FieldOfView)) end
end)

paragraph(Visuals,"Color correction","Local color correction with reversible adjustments.","palette")
local colorToggle=toggle(Visuals,"Color correction","Apply saved color adjustments.",function(v) colorEnabled=v; updateColor() end)
local filterDropdown=Visuals:Dropdown({Title="Color preset",Values={"Original","Monochrome","Cool film","Warm film","Soft color"},Value="Original",Callback=function(value)
    if active then filterName=value; updateColor() end
end})
local brightSlider=slider(Visuals,"Brightness","Adjust the color correction brightness.",-.15,.15,0,.01,function(v) brightness=v; updateColor() end)
local satSlider=slider(Visuals,"Saturation","Adjust color intensity.",-.5,.5,0,.05,function(v) saturation=v; updateColor() end)
local contrastSlider=slider(Visuals,"Contrast","Adjust the contrast of the image.",-.3,.3,0,.05,function(v) contrast=v; updateColor() end)
local function resetColor()
    colorToggle:Set(false)
    filterName,brightness,saturation,contrast="Original",0,0,0
    pcall(function() filterDropdown:Select("Original") end)
    for _,control in ipairs({brightSlider,satSlider,contrastSlider}) do pcall(function() control:Set(0) end) end
    updateColor()
end
button(Visuals,"Restore original colors","Remove Horizon's color correction.","rotate-ccw",resetColor)

paragraph(Session,"Session","Place ID: "..game.PlaceId.."\nUniverse ID: "..game.GameId,"globe")
button(Session,"Experience details","Look up the current place name.","info",function()
    local info=MarketplaceService:GetProductInfo(game.PlaceId)
    notify("Experience",(info.Name or "Unknown").." | Place "..game.PlaceId)
end)
button(Session,"Player count","Show the number of players in this server.","users",function() notify("Server population",#Players:GetPlayers().." / "..Players.MaxPlayers) end)
button(Session,"Session duration","Show time since Horizon opened.","clock",function() notify("Session duration",timeString(os.clock()-sessionStart)) end)
button(Session,"Rejoin experience","Confirm before reconnecting to the current experience.","refresh-cw",function()
    Window:Dialog({Title="Rejoin experience?",Content="You may lose unsaved progress.",Buttons={
        {Title="Cancel",Variant="Secondary",Callback=function() end},
        {Title="Rejoin",Variant="Primary",Callback=function()
            local success,err=pcall(function() TeleportService:Teleport(game.PlaceId,player) end)
            if not success then notify("Rejoin failed",err) end
        end},
    }})
end)

-- Ignore oversized geometry in overlays. This prevents misclassified map-sized models from dominating the view.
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
Window:Progress(.68,isDoors and "Registering DOORS tools" or isNotoriety and "Preparing heist tools" or "Registering general tools")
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
elseif not isNotoriety then
    button(Home,"Supported games","DOORS and Notoriety","info",function() notify("Game modules","No supported game detected. Join DOORS or Notoriety.") end)
    paragraph(Library,"Game modules installed","No supported game detected. Join DOORS or Notoriety to load its features. Universal tools are always available.","gamepad-2")
end

local function installNotoriety()
    local opts, controls, known, marks, counts = {}, {}, {}, {}, {}
    local group = make("Folder",overlay,{Name="NotorietyMarkers"})
    local highlightGroup=make("Folder",workspace,{Name="HorizonHeistOutlines"})
    local categories = {
        {"Guard","Guards","#FF666E"},{"Police","Police / SWAT","#FF995B"},
        {"Civilian","Civilians","#86AEFF"},{"Camera","Security cameras","#FFE078"},
        {"Loot","Loose loot / valuables","#76F1AB"},{"Bag","Loot bags","#57D6D1"},
        {"Keycard","Keycards / keys","#B7A0FF"},{"Drill","Drills / saws","#FBB16A"},
        {"Pager","Pagers","#FF8BCD"},{"Objective","Objectives / equipment","#C4D5FF"},
        {"Escape","Escape / drop-off","#71E5FF"},{"Player","Crew members","#A5D7FF"}
    }
    local colors, names = {}, {}
    for _,e in ipairs(categories) do colors[e[1]]=c(e[3]); names[e[1]]=e[2]; opts[e[1]]=false end
    local distance, maxRange, cap, through, labels = false, 120, 12, true, false
    local fill, outline = 1, .18
    local scanPeriod, scanTime, drawTime = 2, 2, 0
    local auto = {Pager=false, Drill=false, Loot=false}; local promptCache={}; local promptClock=0; local busy=false; local heldPrompt=nil; local lastUse=0
    local lowHealth,healthWarned=false,false; local healthThreshold=30
    local alertPager, alertDrill, alertGuard, showHUD = false,false,false,false
    local seen=setmetatable({},{__mode="k"})
    local started, pagerUsed, lootCount = os.clock(),0,0
    local function norm(s) return string.lower(s):gsub("[^%w]","") end
    local function has(s, words) for _,w in ipairs(words) do if string.find(s,w,1,true) then return true end end return false end
    local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
    local function part(o)
        if o:IsA("BasePart") then return o end
        if o:IsA("Attachment") then return o.Parent and o.Parent:IsA("BasePart") and o.Parent or nil end
        if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChild("HumanoidRootPart") or o:FindFirstChildWhichIsA("BasePart",true) end
    end
    local function classify(o)
        if not (o:IsA("Model") or o:IsA("BasePart")) then return end
        if o:IsA("Model") and Players:GetPlayerFromCharacter(o) then return end
        if o:IsDescendantOf(player.Character or overlay) then return end
        if o:FindFirstAncestorOfClass("Tool") then return end
        local n=norm(o.Name); local p=o.Parent and norm(o.Parent.Name) or ""
        if has(n,{"pager"}) then return "Pager" end
        if has(n,{"keycard","accesscard","vaultkey"}) then return "Keycard" end
        if has(n,{"securitycamera","cctv","surveillancecamera"}) or n=="camera" or p=="cameras" then return "Camera" end
        if has(n,{"lootbag","moneybag","bodybag","carrybag","duffelbag","dufflebag"}) or p=="bags" or p=="lootbags" or p=="droppedbags" or p=="moneybags" then return "Bag" end
        if has(n,{"loot","goldbar","necklace","painting","masterpiece","shadowbox","cashbundle","diamond","jewelry","jewellery"}) or p=="lootables" or p=="bigloot" or p=="shadowboxes" then return "Loot" end
        if has(n,{"drill","powersaw","thermitedrill"}) then return "Drill" end
        if has(n,{"escapepoint","escapezone","securezone","lootdropoff","dropoff","extractionzone"}) or n=="van" or n=="escapevan" or n=="lootvan" or n=="getawayvan" or n=="bagsecure" or n=="lootsecure" then return "Escape" end
        if has(n,{"powerbox","crowbar","vaultdoor","depositbox","ecmjammer","objective","c4charge","computerterminal","keypad","safedoor"}) then return "Objective" end
        if o:IsA("Model") and (o:FindFirstChildOfClass("Humanoid") or o:FindFirstChild("HumanoidRootPart")) then
            local s=n..p..norm(tostring(o:GetAttribute("NPCType") or ""))..norm(tostring(o:GetAttribute("Type") or ""))
            if has(s,{"civilian","citizen","hostage"}) then return "Civilian" end
            if has(s,{"police","swat","shield","sniper","bulldozer","taser","cloaker","specter","firebug","medic","fbi","enforcer"}) then return "Police" end
            if has(s,{"guard","security","thug"}) then return "Guard" end
        end
    end
    local function remove(o) local m=marks[o]; if m then m.h:Destroy(); m.b:Destroy(); marks[o]=nil end end
    local function scan()
        local nextKnown={}
        table.clear(promptCache)
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("ProximityPrompt") then table.insert(promptCache,o) end
            local k=classify(o)
            if k and part(o) then
                local parent=o.Parent
                if not (parent and parent:IsA("Model") and classify(parent)==k) then nextKnown[o]=k end
            end
        end
        for _,p in ipairs(Players:GetPlayers()) do if p~=player and p.Character and part(p.Character) then nextKnown[p.Character]="Player" end end
        known=nextKnown
        for o in pairs(marks) do if not known[o] then remove(o) end end
    end
    local function mark(o,k,p,d)
        local m=marks[o]
        if not m then
            local h=make("Highlight",highlightGroup,{Adornee=o,FillColor=colors[k],OutlineColor=colors[k]})
            local b=make("BillboardGui",group,{Adornee=p,Size=UDim2.fromOffset(92,14),StudsOffset=Vector3.new(0,2.4,0),LightInfluence=0})
            local l=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextStrokeTransparency=.25,TextColor3=colors[k],Font=Enum.Font.GothamMedium,TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd})
            make("UICorner",l,{CornerRadius=UDim.new(0,7)})
            m={h=h,b=b,l=l}; marks[o]=m
        end
        m.h.DepthMode=through and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
        m.h.FillTransparency=fill; m.h.OutlineTransparency=outline
        m.b.AlwaysOnTop=through; m.b.Enabled=labels; m.b.MaxDistance=maxRange
        m.l.Text=string.sub(o.Name,1,14)..(distance and string.format(" %.0f st",d) or "")
    end
    local card=make("Frame",overlay,{Position=UDim2.fromOffset(12,110),Size=UDim2.fromOffset(192,108),BackgroundColor3=c("#101426"),BackgroundTransparency=.12,Visible=false,BorderSizePixel=0})
    make("UICorner",card,{CornerRadius=UDim.new(0,12)}); make("UIStroke",card,{Color=c("#5D79D0"),Transparency=.25})
    local cardText=make("TextLabel",card,{Position=UDim2.fromOffset(10,8),Size=UDim2.new(1,-20,1,-16),BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=c("#E9F0FF"),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top})
    local function update()
        local r=root(); local candidates={}; table.clear(counts)
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if lowHealth and hum and hum.MaxHealth>0 and hum.Health>0 and hum.Health/hum.MaxHealth*100<=healthThreshold then
            if not healthWarned then healthWarned=true; notify("HEIST / HEALTH","Health below "..healthThreshold.."%") end
        else healthWarned=false end
        for o,k in pairs(known) do
            local p=o:IsDescendantOf(workspace) and part(o)
            if p then
                counts[k]=(counts[k] or 0)+1
                local d=r and (r.Position-p.Position).Magnitude or math.huge
                local alarm=(k=="Pager" and alertPager and d<=65) or (k=="Guard" and alertGuard and d<=35) or (k=="Drill" and alertDrill and d<=80 and (o:GetAttribute("Jammed")==true or o:GetAttribute("Broken")==true))
                if alarm and not seen[o] then seen[o]=true; notify("HEIST / "..k,o.Name.." / "..math.floor(d).." studs") elseif not alarm then seen[o]=nil end
                if opts[k] and d<=maxRange and compactTarget(o) then table.insert(candidates,{o=o,k=k,p=p,d=d}) end
            end
        end
        table.sort(candidates,function(a,b) return a.d<b.d end)
        local keep={}; for i=1,math.min(cap,#candidates) do local a=candidates[i]; keep[a.o]=true; mark(a.o,a.k,a.p,a.d) end
        for o in pairs(marks) do if not keep[o] then remove(o) end end
        if showHUD then
            cardText.Text=string.format("HORIZON / HEIST\nHP %d | %s\nGuards %d | Police %d\nLoot %d | Bags %d\nPagers noted %d | Secured %d",hum and math.floor(hum.Health) or 0,timeString(os.clock()-started),counts.Guard or 0,counts.Police or 0,counts.Loot or 0,counts.Bag or 0,pagerUsed,lootCount)
        end
    end
    local function nearest(k)
        local r=root(); local best,dist=nil,math.huge
        if r then for o,cat in pairs(known) do if cat==k and o:IsDescendantOf(workspace) then local p=part(o); if p then local d=(r.Position-p.Position).Magnitude; if d<dist then best,dist=o,d end end end end end
        return best,dist
    end
    local function promptKind(p)
        local n=norm(p.Name.." "..p.ActionText.." "..p.ObjectText)
        if has(n,{"pager"}) then return "Pager" end
        if has(n,{"repairdrill","fixdrill","restartdrill","drilljam","repair"}) then return "Drill" end
        if has(n,{"takeloot","pickuploot","grabloot","bagloot","pickupbag"}) then return "Loot" end
        local o=p.Parent
        for _=1,4 do
            if not o or o==workspace then break end
            local k=classify(o)
            if k=="Pager" or k=="Drill" then return k end
            if k=="Loot" or k=="Bag" or k=="Keycard" then return "Loot" end
            o=o.Parent
        end
        return "Other"
    end
    local function nearestPrompt(filter)
        local r=root(); local cam=workspace.CurrentCamera
        if not r or not cam then return end
        local best,dist=nil,math.huge
        local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances={player.Character}
        for _,p in ipairs(promptCache) do
            if p.Parent and p.Enabled and p:IsDescendantOf(workspace) and filter(promptKind(p)) then
                local q=part(p.Parent)
                if q then
                    local d=(q.Position-r.Position).Magnitude
                    local _,visible=cam:WorldToViewportPoint(q.Position)
                    if visible and d<dist and d<=math.min(p.MaxActivationDistance,12) then
                        local hit=workspace:Raycast(cam.CFrame.Position,q.Position-cam.CFrame.Position,params)
                        if not hit or hit.Instance==q then best,dist=p,d end
                    end
                end
            end
        end
        return best
    end
    local function usePrompt(p)
        if not p or busy or os.clock()-lastUse<1 then return end
        busy=true; heldPrompt=p; lastUse=os.clock()
        task.spawn(function()
            pcall(function() holdPrompt(p) end)
            heldPrompt=nil; busy=false
        end)
    end
    -- Notoriety-specific interaction and loot actions. All changes are best-effort
    -- on the local client; server authority can reject them.
    local customOn=false
    local customValues=setmetatable({}, {__mode="k"})
    local customAttrs=setmetatable({}, {__mode="k"})
    local customTables=setmetatable({}, {__mode="k"})
    local customClock=0
    local exactTiming={interacttime=true,interactiontime=true,interactduration=true,interactionduration=true,interactdelay=true,interactiondelay=true,interactionholdtime=true,interactholdtime=true}
    local genericTiming={duration=true,holdtime=true,holdduration=true,delay=true,time=true}
    local function interactionContext(o)
        for _=1,3 do
            if not o then break end
            local name=norm(o.Name)
            if name=="interact" or name=="interaction" or name=="interactions" or name=="interactable" or name=="interactiondata" or name=="interactdata" or name=="interactionconfig" or name=="interactconfig" then return true end
            o=o.Parent
        end
        return false
    end
    local function patchTiming(o)
        local n=norm(o.Name)
        if (o:IsA("NumberValue") or o:IsA("IntValue")) and (exactTiming[n] or (genericTiming[n] and interactionContext(o.Parent))) and o.Value>0 and o.Value<=300 then
            if customValues[o]==nil then customValues[o]=o.Value end
            pcall(function() o.Value=0 end)
        end
        for key,value in pairs(o:GetAttributes()) do
            local k=norm(key)
            if type(value)=="number" and value>0 and value<=300 and (exactTiming[k] or (genericTiming[k] and interactionContext(o))) then
                local saved=customAttrs[o] or {}; customAttrs[o]=saved
                if saved[key]==nil then saved[key]=value end
                pcall(function() o:SetAttribute(key,0) end)
            end
        end
    end
    local function patchInteractionTables()
        -- Optional executor capability; patch only explicit interaction timing
        -- fields, never guessed remote arguments or generic numeric constants.
        if type(getgc)~="function" then return end
        local ok,objects=pcall(getgc,true)
        if not ok or type(objects)~="table" then return end
        for _,t in ipairs(objects) do
            if not customOn then break end
            if type(t)=="table" and not table.isfrozen(t) then
                for k,v in next,t do
                    if type(k)=="string" and exactTiming[norm(k)] and type(v)=="number" and v>0 and v<=300 then
                        local saved=customTables[t] or {}; customTables[t]=saved
                        if saved[k]==nil then saved[k]=v end
                        pcall(rawset,t,k,0)
                    end
                end
            end
        end
    end
    local function timingCount()
        local n=0
        for _ in pairs(customValues) do n+=1 end
        for _,a in pairs(customAttrs) do for _ in pairs(a) do n+=1 end end
        for _,a in pairs(customTables) do for _ in pairs(a) do n+=1 end end
        local p=0; for _ in pairs(promptOriginals) do p+=1 end
        return n,p
    end
    local function refreshTiming(includeTables)
        if not customOn then return end
        local roots={workspace,pg,game:GetService("ReplicatedStorage")}
        local scripts=player:FindFirstChild("PlayerScripts"); if scripts then table.insert(roots,scripts) end
        for _,parent in ipairs(roots) do
            for _,o in ipairs(parent:GetDescendants()) do if not customOn then return end; patchTiming(o) end
        end
        if includeTables then patchInteractionTables() end
    end
    local function setHeistInstant(v)
        customOn=v
        setInstant(v)
        if v then
            refreshTiming(true)
            local n,p=timingCount()
            notify("Instant interaction",string.format("%d custom fields / %d standard prompts found. In-heist test required.",n,p))
        else
            for o,value in pairs(customValues) do pcall(function() if o.Value==0 then o.Value=value end end) end
            for o,a in pairs(customAttrs) do for k,v in pairs(a) do pcall(function() if o:GetAttribute(k)==0 then o:SetAttribute(k,v) end end) end end
            for t,a in pairs(customTables) do for k,v in pairs(a) do pcall(function() if rawget(t,k)==0 then rawset(t,k,v) end end) end end
            table.clear(customValues); table.clear(customAttrs); table.clear(customTables)
        end
    end
    local function lootBags()
        local result,seenBags={},{}
        local function isBagContainer(o)
            local n=norm(o.Name)
            return n=="bags" or n=="lootbags" or n=="droppedbags" or n=="moneybags" or n=="carrybags"
        end
        for _,o in ipairs(workspace:GetDescendants()) do
            if (o:IsA("Model") or o:IsA("BasePart")) and not o:FindFirstAncestorOfClass("Tool") then
                local n=norm(o.Name)
                local p=o.Parent
                local bag=has(n,{"lootbag","moneybag","carrybag","duffelbag","dufflebag"}) or (p and isBagContainer(p))
                if bag and not has(n,{"bodybag","bagpile","bagspawn","bagdrop","bagsecure","bagzone","bagtemplate"}) and not isBagContainer(o) then
                    local ancestor=o.Parent; local inCharacter=false
                    while ancestor and ancestor~=workspace do
                        if ancestor:IsA("Model") and (Players:GetPlayerFromCharacter(ancestor) or ancestor:FindFirstChildOfClass("Humanoid")) then inCharacter=true; break end
                        ancestor=ancestor.Parent
                    end
                    local target=o
                    if p and p:IsA("Model") and not isBagContainer(p) and has(norm(p.Name),{"lootbag","moneybag","carrybag","duffelbag","dufflebag"}) then target=p end
                    if not inCharacter and not seenBags[target] and part(target) then seenBags[target]=true; table.insert(result,target) end
                end
            end
        end
        return result
    end
    local function escapeTarget()
        local r=root(); local best,score,dist=nil,-1,math.huge
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("Model") or o:IsA("BasePart") then
                local n=norm(o.Name)
                local priority=0
                if has(n,{"securezone","lootdropoff","lootsecure","bagsecure","bagdropoff","dropoffzone"}) then priority=3
                elseif has(n,{"escapezone","extractionzone","escapepoint","escapevan","getawayvan","lootvan"}) then priority=2
                elseif n=="van" then priority=1 end
                local p=priority>0 and part(o)
                if p then
                    local d=r and (r.Position-p.Position).Magnitude or 0
                    if priority>score or (priority==score and d<dist) then best,score,dist=o,priority,d end
                end
            end
        end
        return best
    end
    local function moveObject(o,cf)
        if o:IsA("Model") then o:PivotTo(cf) elseif o:IsA("BasePart") then o.CFrame=cf else error("Not a movable object") end
    end
    local bagActionBusy=false
    local function moveBags(toVan)
        if bagActionBusy then notify("Bags","Previous move still being checked."); return end
        local r=root()
        if not r then notify("Bags","Spawn inside a heist first."); return end
        local target=toVan and escapeTarget() or r
        if not target then notify("Bags","No recognized extraction or drop-off point loaded."); return end
        local p=part(target)
        if not p then return end
        local bags=lootBags()
        if #bags==0 then notify("Bags","No loaded dropped loot bags recognized."); return end
        local destination=p.CFrame
        local attempted,results=0,{}
        bagActionBusy=true
        for i,o in ipairs(bags) do
            local cf=destination*CFrame.new(((i-1)%5-2)*1.5,2,math.floor((i-1)/5)*1.5+(toVan and 0 or -5))
            local ok=pcall(moveObject,o,cf)
            if ok then attempted+=1; table.insert(results,{o=o,pos=cf.Position}) end
        end
        notify("Bags",string.format("Attempted %d/%d local moves to %s.",attempted,#bags,toVan and target.Name or "you"))
        task.delay(1.5,function()
            bagActionBusy=false
            if not active then return end
            local nearby,removed,rejected=0,0,0
            for _,entry in ipairs(results) do
                local o=entry.o
                if not o:IsDescendantOf(workspace) then removed+=1
                else
                    local q=part(o)
                    if q and (q.Position-entry.pos).Magnitude<=10 then nearby+=1 else rejected+=1 end
                end
            end
            notify("Bag move check",string.format("%d still nearby / %d removed / %d moved away. Server secured count unverified.",nearby,removed,rejected))
        end)
    end
    local previousPosition
    local function goTo(o)
        local r=root(); local p=o and part(o)
        if not r or not p then notify("Teleport","Target not loaded."); return end
        previousPosition=r.CFrame
        r.CFrame=p.CFrame*CFrame.new(0,3,-3)
        notify("Teleport","Local move attempted: "..o.Name)
    end
    local heistInstantToggle=toggle(HeistInteraction,"Instant interaction","Notoriety-specific timing scan plus standard prompt support.",setHeistInstant)
    button(HeistInteraction,"Interaction status","Count detected timing fields and standard prompts.","info",function()
        local n,p=timingCount()
        notify("Interaction status",string.format("Custom timing fields changed: %d | Standard prompts changed: %d",n,p))
    end)
    button(HeistInteraction,"Rescan interaction","Retry timing detection after spawning into the heist.","refresh-cw",function()
        if not customOn then notify("Interaction","Enable Instant interaction first."); return end
        refreshTiming(true); local n,p=timingCount(); notify("Interaction scan",string.format("%d custom fields / %d prompts",n,p))
    end)
    button(HeistBags,"Bring all bags","Attempt to move recognized dropped loot bags near your character.","briefcase",function() moveBags(false) end)
    button(HeistBags,"Bags to van","Attempt to move recognized dropped loot bags to the loaded extraction point.","briefcase",function() moveBags(true) end)
    button(HeistBags,"Teleport to van","Move your character to the recognized extraction point.","navigation",function() goTo(escapeTarget()) end)
    button(HeistBags,"Teleport to nearest bag","Move your character to the nearest recognized dropped loot bag.","navigation",function()
        local r=root(); if not r then return end
        local best,d=nil,math.huge
        for _,o in ipairs(lootBags()) do local p=part(o); if p then local dd=(r.Position-p.Position).Magnitude; if dd<d then best,d=o,dd end end end
        goTo(best)
    end)
    button(HeistBags,"Undo player teleport","Return to the previous character position.","rotate-ccw",function()
        local r=root(); if r and previousPosition then r.CFrame=previousPosition; previousPosition=nil else notify("Teleport","No previous position saved.") end
    end)
    button(HeistBags,"Scan bags / van","Report recognized dropped bags and extraction target.","scan",function()
        local bags=lootBags(); local van=escapeTarget()
        notify("Loot scan",string.format("%d dropped bags | Extraction: %s",#bags,van and van:GetFullName() or "not detected"))
    end)
    paragraph(Game,"NOTORIETY / HEIST COMMAND","Stealth, loud and objective utilities. Object recognition is best-effort; join a heist for map tools.","shield")
    toggle(Game,"Heist HUD","Local health, timer, visible loaded counts and manual counters.",function(v) showHUD=v; card.Visible=v end)
    button(Game,"Heist snapshot","Display recognized objects in the loaded map.","scan",function() scan(); update(); local a={}; for _,e in ipairs(categories) do if counts[e[1]] then table.insert(a,e[2]..": "..counts[e[1]]) end end; notify("Heist snapshot",#a>0 and table.concat(a," | ") or "No recognized objects. Enter a heist.") end)
    paragraph(Gameplay,"STEALTH / ALERTS","Local alerts for recognized nearby objects; pager tracking is manual.","bell-ring")
    toggle(Alerts,"Nearby guard warning","Warn when a recognized guard enters 35 studs.",function(v) alertGuard=v end)
    toggle(Alerts,"Nearby pager warning","Warn for a recognized pager within 65 studs.",function(v) alertPager=v end)
    toggle(Alerts,"Jammed drill warning","Warn when a nearby drill exposes a Jammed or Broken attribute.",function(v) alertDrill=v end)
    toggle(Alerts,"Low health alert","Notify once when health drops below the selected threshold.",function(v) lowHealth=v end)
    slider(Alerts,"Low health threshold","Percent of maximum health.",10,60,30,5,function(v) healthThreshold=v end)
    button(Log,"Record answered pager","Add one to your manual pager counter.","plus",function() pagerUsed+=1; notify("Pager log",pagerUsed.." recorded") end)
    button(Log,"Record secured bag","Add one to your manual secured-loot counter.","plus",function() lootCount+=1; notify("Loot log",lootCount.." recorded") end)
    button(Log,"Reset heist log","Reset the counters and timer.","rotate-ccw",function() pagerUsed=0; lootCount=0; started=os.clock() end)
    local chosen="Loot"
    local values={}; for _,e in ipairs(categories) do table.insert(values,e[1]) end
    Log:Dropdown({Title="Nearest object category",Values=values,Value=chosen,Callback=function(v) chosen=v end})
    button(Log,"Find nearest object","Shows a name, distance and relative compass direction.","navigation",function() scan(); local o,d=nearest(chosen); if not o then notify("Finder","No recognized "..chosen.." loaded."); return end; local r,p=root(),part(o); local delta=p.Position-r.Position; local angle=math.deg(math.atan2(delta.X,-delta.Z)); notify("Nearest "..chosen,string.format("%s / %.0f studs / bearing %.0f°",o.Name,d,(angle+360)%360)) end)
    button(HeistInteraction,"Nearby prompts","List normal enabled prompts currently within their activation range.","hand",function() local r=root(); if not r then return end; local a={}; for _,p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") and p.Enabled then local q=part(p.Parent); if q then local d=(q.Position-r.Position).Magnitude; if d<=p.MaxActivationDistance then table.insert(a,{n=p.ActionText~="" and p.ActionText or p.Name,d=d}) end end end end; table.sort(a,function(x,y) return x.d<y.d end); local lines={}; for i=1,math.min(6,#a) do table.insert(lines,string.format("%s / %.0f studs",a[i].n,a[i].d)) end; notify("Nearby prompts",#lines>0 and table.concat(lines,"\n") or "None found") end)
    paragraph(HeistInteraction,"PROMPT TOOLS","The instant toggle attempts custom timing fields. These buttons use standard Roblox prompts.","hand")
    button(HeistInteraction,"Use nearest prompt","Interact using existing range and line of sight. Instant mode optional.","hand",function() scan(); local p=nearestPrompt(function() return true end); if p then usePrompt(p) else notify("Interaction","No eligible prompt in view.") end end)
    for _,e in ipairs({{"Pager","Auto nearby pager"},{"Drill","Auto nearby drill"},{"Loot","Auto nearby loot"}}) do
        local k=e[1]; toggle(Gameplay,e[2],"Use recognized normal prompts in range, if supported.",function(v) auto[k]=v; if v then scan() end end)
    end
    button(Log,"Undo recorded pager","Subtract one from the manual count.","minus",function() pagerUsed=math.max(0,pagerUsed-1) end)
    button(Log,"Undo recorded bag","Subtract one from the manual count.","minus",function() lootCount=math.max(0,lootCount-1) end)
    paragraph(ESP,"WORLD OVERLAYS","Independent color-coded categories; only client-loaded objects are recognized.","eye")
    local ESPObjects=ESP
    for i,e in ipairs(categories) do local k=e[1]; local target=(i<=4 or k=="Player") and ESP or ESPObjects; controls[k]=toggle(target,e[2],"Highlight recognized objects.",function(v) opts[k]=v; if v then scan() end; update() end) end
    ESPSettings:Toggle({Title="Through-wall highlights",Value=true,Callback=function(v) through=v; update() end})
    ESPSettings:Toggle({Title="Object labels",Value=false,Callback=function(v) labels=v; update() end})
    ESPSettings:Toggle({Title="Distance labels",Value=false,Callback=function(v) distance=v; update() end})
    slider(ESPSettings,"Maximum distance","Studs",40,500,120,10,function(v) maxRange=v; update() end)
    slider(ESPSettings,"Marker limit","Lower values reduce mobile rendering load.",4,30,12,1,function(v) cap=v; update() end)
    slider(ESPSettings,"Fill transparency","Higher values make highlights less intrusive.",0,1,1,.05,function(v) fill=v; update() end)
    slider(ESPSettings,"Outline transparency","Adjust outline visibility.",0,1,.18,.05,function(v) outline=v; update() end)
    slider(ESPSettings,"Rescan interval","Seconds between map scans.",1,8,2,1,function(v) scanPeriod=v end)
    local function clear() for k,control in pairs(controls) do opts[k]=false; pcall(function() control:Set(false) end) end; for o in pairs(marks) do remove(o) end end
    button(ESP,"Clear all markers","Disable all ESP categories.","eye-off",clear)
    button(ESP,"Rescan map","Refresh the loaded object registry.","refresh-cw",function() scan(); update() end)
    local cross=make("Frame",overlay,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(2,2),BackgroundColor3=c("#FFFFFF"),BorderSizePixel=0,Visible=false})
    local arms={}; for _,a in ipairs({{-9,0,6,2},{4,0,6,2},{0,-9,2,6},{0,4,2,6}}) do table.insert(arms,make("Frame",cross,{Position=UDim2.fromOffset(a[1],a[2]),Size=UDim2.fromOffset(a[3],a[4]),BackgroundColor3=c("#FFFFFF"),BorderSizePixel=0})) end
    paragraph(Game,"CROSSHAIR","Local static crosshair settings.","crosshair")
    toggle(GameVisuals,"Center crosshair","Optional static center reference; not aim assistance.",function(v) cross.Visible=v end)
    GameVisuals:Dropdown({Title="Crosshair color",Values={"White","Cyan","Green","Pink"},Value="White",Callback=function(v) local palette={White="#FFFFFF",Cyan="#61E5FF",Green="#76F1AB",Pink="#FF8BCD"}; local col=c(palette[v] or "#FFFFFF"); cross.BackgroundColor3=col; for _,a in ipairs(arms) do a.BackgroundColor3=col end end})
    connect(RunService.Heartbeat,function(dt)
        if not active then return end
        scanTime+=dt; drawTime+=dt; promptClock+=dt
        if customOn then customClock+=dt; if customClock>=6 then customClock=0; refreshTiming(false) end end
        local autoOn=auto.Pager or auto.Drill or auto.Loot
        local needed=showHUD or alertPager or alertGuard or alertDrill or lowHealth or autoOn
        for _,e in ipairs(categories) do if opts[e[1]] then needed=true; break end end
        if needed and scanTime>=scanPeriod then scanTime=0; scan() end
        if needed and drawTime>=.35 then drawTime=0; update() end
        if autoOn and promptClock>=.75 then promptClock=0; usePrompt(nearestPrompt(function(k) return auto[k]==true end)) end
    end)
    notify("Horizon / Notoriety","Heist module loaded. Optional features start disabled.")
    return function() setHeistInstant(false); for k in pairs(auto) do auto[k]=false end; if heldPrompt then pcall(function() heldPrompt:InputHoldEnd() end) end; for o in pairs(marks) do remove(o) end; group:Destroy(); highlightGroup:Destroy(); card:Destroy(); cross:Destroy() end
end

local NotorietyCleanup=function() end
if isNotoriety then NotorietyCleanup=installNotoriety() end

paragraph(Settings,"Personalization","Customize Horizon's appearance or restore your session.","settings")
slider(Settings,"Window transparency","Control the opacity of the interface background.",0,.8,0,.05,function(value) Window:SetBackgroundTransparency(value) end)
button(Settings,"Reset universal settings","Reset performance, camera and color changes.","rotate-ccw",function()
    setReduced(false); setShadows(false); resetFov(); resetColor(); hud.Visible=false; noclipToggle:Set(false); instantToggle:Set(false); speedToggle:Set(false)
    for _,control in ipairs({hudToggle,postToggle,shadowToggle,fovToggle}) do pcall(function() control:Set(false) end) end
    notify("Settings restored","Universal settings were reset.")
end)
local function cleanup(destroyWindow)
    if not active then return end
    active=false
    pcall(function() setNoclip(false); setInstant(false); speedEnabled=false; restoreSpeed() end)
    pcall(DoorsCleanup)
    pcall(NotorietyCleanup)
    pcall(function() setReduced(false) end)
    pcall(function() setShadows(false) end)
    resetFov()
    for _,connection in ipairs(connections) do connection:Disconnect() end
    pcall(function() color:Destroy() end)
    pcall(function() overlay:Destroy() end)
    if destroyWindow then pcall(function() Window:Destroy() end) end
    task.defer(function() if session.Parent then session:Destroy() end end)
end
stop.OnInvoke=function() cleanup(true); return true end
pcall(function() Window:OnDestroy(function() cleanup(false) end) end)
button(Settings,"Unload Horizon","Restore settings and remove the hub.","log-out",function() cleanup(true) end)
paragraph(Settings,"BUILD / "..VERSION,"Native compact UI. DOORS and NOTORIETY modules included.","code")
Window:Finish()
notify("Horizon is ready","Dashboard loaded.")

end, function(e) return tostring(e) end)
if not ok then
    warn("[Horizon] Initialization failed: "..tostring(err))
    pcall(function()
        local pg=game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
        local session=pg and pg:FindFirstChild("HorizonSession")
        local stop=session and session:FindFirstChild("Stop")
        if stop and stop:IsA("BindableFunction") then task.spawn(function() pcall(function() stop:Invoke() end) end) end
        local g=pg and pg:FindFirstChild("HorizonDashboard")
        if g then g:Destroy() end
        game:GetService("StarterGui"):SetCore("SendNotification",{Title="Horizon failed to load",Text=tostring(err),Duration=8})
    end)
end

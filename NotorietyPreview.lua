local ok, err = xpcall(function()
-- HORIZON // 7.0-preview (older dashboard)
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
local VERSION = "7.0-preview"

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
            if p.name~="Settings" and p.name~="ESP options" and p.count>0 then n+=1; tile(categoryGrid,p.name,iconFor(p.name),tostring(p.count).." controls",n,function() showPage(p) end) end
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
if isDoors then
    Gameplay=page("Game","Automation")
    Alerts=page("Game",isDoors and "Alerts" or "Stealth")
    ESP=page("Game","ESP")
    ESPSettings=page("Game","ESP options")
    Log=page("Game",isDoors and "Puzzles" or "Heist tools")
    GameVisuals=page("Game",isDoors and "Visuals" or "Combat")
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

paragraph(Home,"HORIZON / 7.0-preview",(isDoors and "DOORS" or isNotoriety and "NOTORIETY" or "UNIVERSAL").." EDITION\nDesigned for mobile and desktop.","orbit")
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

local installNotoriety=(function()
-- Horizon Notoriety module, 7.0-preview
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
    local P=page("Game","Player")
    local I=page("Game","Interaction")
    local B=page("Game","Bags")
    local A=page("Game","Silent Aim")
    local W=page("Game","Combat")
    local M=page("Game","Stealth")
    local E=page("Game","ESP")
    local O=page("Game","ESP options")
    local H=page("Game","Heist tools")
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
        if v and not numberValue(player.Character,"Stamina") then tell("Stamina","Character stamina value not found. Enter an active heist.") end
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
            local v=numberValue(ch,"BaseSpeed")
            if v then if speedOriginal[v]==nil then speedOriginal[v]=v.Value end; v.Value=settings.speed
            else if speedOriginal[h]==nil then speedOriginal[h]=h.WalkSpeed end; h.WalkSpeed=settings.speed end
        end
        if states.jump then setProperty(h,"UseJumpPower",true); setProperty(h,"JumpPower",settings.jump) end
        if states.stamina then
            local v,m=numberValue(ch,"Stamina"),numberValue(ch,"MaxStamina")
            if v and m and m.Value>0 and v.Value<m.Value then v.Value=m.Value end
        end
        if states.noclip then for _,p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then setProperty(p,"CanCollide",false) end end end
        if states.fly then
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
        if not p or not p:IsA("ProximityPrompt") or not p.Enabled or pending[p] then return false end
        local s,e=remote("StartInteraction"),remote("CompleteInteraction")
        if not s or not e then return false end
        pending[p]=true
        local ok=pcall(function()
            s:FireServer(p)
            task.wait(.1)
            if live and p.Parent then e:FireServer(p); promptSent+=1 end
        end)
        pending[p]=nil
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
        return a and (a:IsA("BasePart") and a or a:FindFirstChildWhichIsA("BasePart",true)) or nil
    end
    local function bagPart(o)
        local p=o and o:FindFirstChild("MoneyBag",true)
        return p and p:IsA("BasePart") and p or nil
    end
    local function bags()
        local out={}
        local f=bagFolder()
        if f then for _,v in ipairs(f:GetChildren()) do if v:IsA("Model") and bagPart(v) then table.insert(out,v) end end end
        return out
    end
    local bagBusy=false
    local function moveBags(toZone)
        if bagBusy then return end
        local r,ch=root(),player.Character
        local target=toZone and zone() or r
        local throw=remote("ThrowBag")
        if not r or not target or not throw then tell("Bags","Character, extraction zone or ThrowBag missing."); return end
        local all=bags()
        if #all==0 then tell("Bags","No MoneyBag models detected."); return end
        bagBusy=true
        local origin,dest=r.CFrame,target.CFrame
        task.spawn(function()
            local moved,removed,skipped=0,0,0
            local ok,err=pcall(function()
                for i,b in ipairs(all) do
                    if not live or player.Character~=ch or not r.Parent then break end
                    local p=bagPart(b)
                    if not p or not b.Parent then skipped+=1; continue end
                    local last=b:FindFirstChild("LastHeldBy")
                    local function owned() return last and last:IsA("ObjectValue") and last.Value==ch end
                    if not owned() then
                        local prompt=p:FindFirstChildWhichIsA("ProximityPrompt",true)
                        if prompt then r.CFrame=p.CFrame; task.wait(.2); fastPrompt(prompt); task.wait(.4) end
                    end
                    if not owned() then skipped+=1; continue end
                    if p:FindFirstChild("BagWeld") then throw:FireServer(Vector3.zero); task.wait(.4) end
                    if not b.Parent then removed+=1
                    elseif not p:FindFirstChild("BagWeld") then
                        local base=b.PrimaryPart or p
                        base.CFrame=dest+Vector3.new(toZone and 0 or ((i%4)-1.5)*2,1,toZone and 0 or -4)
                        moved+=1; task.wait(.4)
                        if not b.Parent then removed+=1 end
                    else skipped+=1 end
                end
            end)
            if r.Parent and player.Character==ch then pcall(function() r.CFrame=origin end) end
            bagBusy=false
            if live then tell("Bags",string.format("%d local moves / %d removed / %d skipped. Payout not verified.",moved,removed,skipped)..(ok and "" or (" Error: "..tostring(err)))) end
        end)
    end
    action(B,"Bring all bags",function() moveBags(false) end,"navigation")
    action(B,"Bags to van",function() moveBags(true) end,"navigation")
    toggle(B,"extract","Auto extract bags",function(v) if v then moveBags(true) end end)
    action(B,"Bag detection",function() tell("Heist objects",#bags().." bags | Extraction: "..tostring(zone()~=nil)) end,"scan")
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
            local p=camera and o:FindFirstChild("Lens") or o
            if p and p:IsA("BasePart") then
                event:FireServer(tool,p,false,nil,nil,Vector3.zero,camera and 50 or 100,nil,p.Position)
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
    local fixed={Bags="Cyan",Cameras="Yellow",Keys="Purple",Drills="Orange",Interactions="White",Crew="Blue"}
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
    for _,k in ipairs({"Police","Citizens","Lootables","Bags","Cameras","Keys","Drills","Interactions","Crew"}) do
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
        folder(workspace:FindFirstChild("Police"),"Police")
        folder(workspace:FindFirstChild("Citizens"),"Citizens")
        folder(workspace:FindFirstChild("Bags"),"Bags")
        folder(workspace:FindFirstChild("Cameras"),"Cameras")
        folder(workspace:FindFirstChild("Lootables"),"Lootables")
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
            m.b.Enabled=states.names or states.distance or (states.health and a.k=="Police") or settings.style=="Labels only"
            local lines={}
            if states.names or settings.style=="Labels only" then table.insert(lines,o.Name) end
            if states.health and a.k=="Police" and a.h then table.insert(lines,math.floor(a.h.Health).."/"..math.floor(a.h.MaxHealth).." HP") end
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
    action(A,"Compatibility status",function() tell("Silent aim","FOV overlay is available. Current shot redirection, wall penetration and automatic shooting are not implemented.") end,"info")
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
        for _,x in ipairs(conns) do pcall(function() x:Disconnect() end) end
        restoreSpeed(); restoreProperty("JumpPower"); restoreProperty("UseJumpPower"); restoreProperty("CanCollide"); restoreProperty("PlatformStand")
        restorePrompts(); restoreWeapons(); clearESP()
        flyGui:Destroy(); ring:Destroy(); espRoot:Destroy(); highlightRoot:Destroy()
    end
end

end)()

local NotorietyCleanup=function() end
if isNotoriety then NotorietyCleanup=installNotoriety({player=player,make=make,page=page,notify=notify,overlay=overlay}) end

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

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

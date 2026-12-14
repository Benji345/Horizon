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

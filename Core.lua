-- HORIZON // 4.1.0
-- WindUI-based client utility dashboard. Use only in experiences where permitted.
-- WindUI is a third-party MIT-licensed UI library by Footagesus.
-- The library is fetched at runtime from its versioned official repository.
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
local VERSION = "4.1.0"
local LIBRARY = "https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua"

-- DOORS-specific panels are registered below using the official universe ID.


-- Clean up a previously loaded copy, including its local effects.
local old = pg:FindFirstChild("HorizonSession")
if old then
    local stop = old:FindFirstChild("Stop")
    if stop and stop:IsA("BindableFunction") then pcall(function() stop:Invoke() end) end
    if old.Parent then old:Destroy() end
end
local ok, WindUI = pcall(function()
    local source = game:HttpGet(LIBRARY)
    local compiled, err = loadstring(source)
    if not compiled then error(err) end
    return compiled()
end)
if not ok or type(WindUI) ~= "table" then
    warn("[Horizon] WindUI failed to load: " .. tostring(WindUI))
    pcall(function() StarterGui:SetCore("SendNotification", {Title="Horizon", Text="Could not load WindUI. Check network/executor support.", Duration=8}) end)
    return
end
local c = Color3.fromHex
local themeName = "Horizon Midnight"
local themeOK = pcall(function()
    WindUI:AddTheme({
        Name = themeName, Accent = c("#171A2B"), Background = c("#0C1020"),
        Outline = c("#6572A3"), Text = c("#F0F3FF"), Placeholder = c("#828DAE"),
        Button = c("#293350"), Icon = c("#9FBEFF"),
    })
    WindUI:SetTheme(themeName)
end)
if not themeOK then themeName = "Dark" end
local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(700,460)
local w = math.min(660, math.max(300, viewport.X - 34))
local h = math.min(490, math.max(230, viewport.Y - 64))
local Window = WindUI:CreateWindow({
    Title = "HORIZON", Author = "MULTI-GAME / CLIENT UTILITIES", Icon = "orbit",
    Folder = "Horizon", Theme = themeName, Size = UDim2.fromOffset(w,h),
    SideBarWidth = w < 480 and 120 or 156, Acrylic = false,
    HideSearchBar = false, NewElements = true,
    OpenButton = {
        Title = "HORIZON", Icon = "orbit", Enabled = true, OnlyMobile = false,
        CornerRadius = UDim.new(0,16), StrokeThickness = 2, Draggable = true,
        Color = ColorSequence.new(c("#465CFF"), c("#40D8E8")),
    },
})
pcall(function() Window:Tag({Title="V"..VERSION, Color=c("#536BFF")}) end)
local function notify(title, content)
    pcall(function() WindUI:Notify({Title=title, Content=tostring(content), Duration=4, Icon="info"}) end)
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
local function make(class, parent, props)
    local obj = Instance.new(class)
    for key,value in pairs(props) do obj[key] = value end
    obj.Parent = parent
    return obj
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
local function updateColor()
    local f=filters[filterName] or filters.Original
    color.Brightness=math.clamp(f[1]+brightness,-1,1)
    color.Contrast=math.clamp(f[2]+contrast,-1,1)
    color.Saturation=math.clamp(f[3]+saturation,-1,1)
    color.TintColor=f[4]
    color.Enabled=filterName~="Original" or brightness~=0 or saturation~=0 or contrast~=0
end

local function tab(name,icon) return Window:Tab({Title=name,Icon=icon}) end
local isDoors = game.GameId == 2440500124 or game.PlaceId == 6516141723
local isNotoriety = game.GameId == 16680835 or game.PlaceId == 21532277
local Universal=tab("Universal","globe")
local Game=tab("Game","gamepad-2")
local Home,Performance,Camera,Visuals,Session,Settings=Universal,Universal,Universal,Universal,Universal,Universal
local Gameplay,ESP,Library=Game,Game,Game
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
paragraph(Home,"HORIZON / 4.1",(isDoors and "DOORS" or isNotoriety and "NOTORIETY" or "UNIVERSAL").." EDITION\nDesigned for mobile and desktop.","orbit")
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
local filterDropdown=Visuals:Dropdown({Title="Color preset",Values={"Original","Monochrome","Cool film","Warm film","Soft color"},Value="Original",Callback=function(value)
    if active then filterName=value; updateColor() end
end})
local brightSlider=slider(Visuals,"Brightness","Adjust the color correction brightness.",-.15,.15,0,.01,function(v) brightness=v; updateColor() end)
local satSlider=slider(Visuals,"Saturation","Adjust color intensity.",-.5,.5,0,.05,function(v) saturation=v; updateColor() end)
local contrastSlider=slider(Visuals,"Contrast","Adjust the contrast of the image.",-.3,.3,0,.05,function(v) contrast=v; updateColor() end)
local function resetColor()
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

-- DOORS module. Instance names are best-effort and may change after updates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DoorsCleanup = function() end
if isDoors then
    local Run,Threats,Interact,Puzzle,Light=Game,Game,Game,Game,Game
    local opts = {Door=false, Key=false, Hide=false, Loot=false, Puzzle=false, Entity=false, Player=false, Distance=true, Alert=false, RunHUD=false, AutoDoor=false, AutoLoot=false}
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
    local markers, known, alerted = {}, {}, setmetatable({}, {__mode="k"})
    local markerFolder=make("Folder",overlay,{Name="DOORSMarkers"})
    local function removeMarker(obj)
        local m=markers[obj]
        if m then m.h:Destroy(); m.b:Destroy(); markers[obj]=nil end
    end
    local function addMarker(obj, cat, name)
        if markers[obj] then return end
        local p=partOf(obj); if not p then return end
        local h=make("Highlight",markerFolder,{Adornee=obj,FillColor=palette[cat],OutlineColor=palette[cat],FillTransparency=.82,OutlineTransparency=.05,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})
        local b=make("BillboardGui",markerFolder,{Adornee=p,AlwaysOnTop=true,Size=UDim2.fromOffset(160,31),StudsOffset=Vector3.new(0,2.4,0),MaxDistance=180,LightInfluence=0})
        local l=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=.28,BackgroundColor3=c("#101426"),TextColor3=palette[cat],TextSize=12,Font=Enum.Font.GothamBold,Text=name,TextStrokeTransparency=.65})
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
        local count=0
        for obj,info in pairs(known) do
            if not obj:IsDescendantOf(workspace) then known[obj]=nil; removeMarker(obj)
            else
                local p=partOf(obj)
                local dist=(p and position) and (p.Position-position).Magnitude or math.huge
                if info.cat=="Entity" and opts.Alert and not alerted[obj] and dist<=300 then
                    alerted[obj]=true; threatCount+=1
                    notify("ENTITY / "..info.name,info.tip or "Stay alert.")
                end
                if opts[info.cat] and dist<=180 and count<28 then
                    count+=1; addMarker(obj,info.cat,info.name)
                    local m=markers[obj]
                    if m then m.l.Text=info.name..(opts.Distance and string.format(" · %.0f studs",dist) or "") end
                else removeMarker(obj) end
            end
        end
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
    ESP:Toggle({Title="Distance labels",Value=true,Callback=function(v) opts.Distance=v; update() end})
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
                p:InputHoldBegin(); task.wait(math.max(.1,p.HoldDuration+.05)); p:InputHoldEnd()
            end)
            held=false
        end)
    end
    paragraph(Interact,"Interaction","Uses normal prompt hold duration, range and line of sight. No remote spam or distance bypass.","hand")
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
        if scanElapsed>=2 then scanElapsed=0; scan(); if opts.AutoDoor or opts.AutoLoot then refreshPrompts() end; syncLamp() end
        if updateElapsed>=.35 then updateElapsed=0; update() end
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
    end
    paragraph(Library,"DOORS detected","All DOORS controls are in this tab. General utilities are in Universal.","check-circle")
    notify("Horizon / DOORS","Dedicated module loaded. All optional assists start disabled.")
elseif not isNotoriety then
    paragraph(Library,"Game modules installed","No supported game detected. Join DOORS or Notoriety to load its features. Universal tools are always available.","gamepad-2")
end

local function installNotoriety()
    local opts, controls, known, marks, counts = {}, {}, {}, {}, {}
    local group = make("Folder",overlay,{Name="NotorietyMarkers"})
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
    local distance, maxRange, cap, through, labels = true, 200, 24, true, true
    local fill, outline = .85, .12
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
        if o:FindFirstAncestorOfClass("Tool") then return end
        local n=norm(o.Name); local p=o.Parent and norm(o.Parent.Name) or ""
        if has(n,{"pager"}) then return "Pager" end
        if has(n,{"keycard","accesscard","vaultkey"}) then return "Keycard" end
        if has(n,{"securitycamera","cctv","surveillancecamera"}) or n=="camera" or p=="cameras" then return "Camera" end
        if has(n,{"lootbag","moneybag","bodybag","carrybag"}) or p=="bags" then return "Bag" end
        if has(n,{"loot","goldbar","necklace","painting","masterpiece","shadowbox","cashbundle","diamond","jewelry","jewellery"}) or p=="lootables" or p=="bigloot" or p=="shadowboxes" then return "Loot" end
        if has(n,{"drill","powersaw","thermitedrill"}) then return "Drill" end
        if has(n,{"escapepoint","escapezone","securezone","lootdropoff","dropoff","extractionzone"}) or n=="van" then return "Escape" end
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
            local h=make("Highlight",group,{Adornee=o,FillColor=colors[k],OutlineColor=colors[k]})
            local b=make("BillboardGui",group,{Adornee=p,Size=UDim2.fromOffset(144,30),StudsOffset=Vector3.new(0,2.4,0),LightInfluence=0})
            local l=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundColor3=c("#101522"),BackgroundTransparency=.25,TextColor3=colors[k],Font=Enum.Font.GothamBold,TextSize=11,TextTruncate=Enum.TextTruncate.AtEnd})
            make("UICorner",l,{CornerRadius=UDim.new(0,7)})
            m={h=h,b=b,l=l}; marks[o]=m
        end
        m.h.DepthMode=through and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
        m.h.FillTransparency=fill; m.h.OutlineTransparency=outline
        m.b.AlwaysOnTop=through; m.b.Enabled=labels; m.b.MaxDistance=maxRange
        m.l.Text=string.sub(o.Name,1,22)..(distance and string.format(" / %.0f studs",d) or "")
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
                if opts[k] and d<=maxRange then table.insert(candidates,{o=o,k=k,p=p,d=d}) end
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
            pcall(function() p:InputHoldBegin(); task.wait(math.max(.05,p.HoldDuration+.05)); p:InputHoldEnd() end)
            heldPrompt=nil; busy=false
        end)
    end
    paragraph(Game,"NOTORIETY / HEIST COMMAND","Stealth, loud and objective utilities. Object recognition is best-effort; join a heist for map tools.","shield")
    toggle(Game,"Heist HUD","Local health, timer, visible loaded counts and manual counters.",function(v) showHUD=v; card.Visible=v end)
    button(Game,"Heist snapshot","Display recognized objects in the loaded map.","scan",function() scan(); update(); local a={}; for _,e in ipairs(categories) do if counts[e[1]] then table.insert(a,e[2]..": "..counts[e[1]]) end end; notify("Heist snapshot",#a>0 and table.concat(a," | ") or "No recognized objects. Enter a heist.") end)
    paragraph(Gameplay,"STEALTH / ALERTS","Local alerts for recognized nearby objects; pager tracking is manual.","bell-ring")
    toggle(Gameplay,"Nearby guard warning","Warn when a recognized guard enters 35 studs.",function(v) alertGuard=v end)
    toggle(Gameplay,"Nearby pager warning","Warn for a recognized pager within 65 studs.",function(v) alertPager=v end)
    toggle(Gameplay,"Jammed drill warning","Warn when a nearby drill exposes a Jammed or Broken attribute.",function(v) alertDrill=v end)
    toggle(Gameplay,"Low health alert","Notify once when health drops below the selected threshold.",function(v) lowHealth=v end)
    slider(Gameplay,"Low health threshold","Percent of maximum health.",10,60,30,5,function(v) healthThreshold=v end)
    button(Gameplay,"Record answered pager","Add one to your manual pager counter.","plus",function() pagerUsed+=1; notify("Pager log",pagerUsed.." recorded") end)
    button(Gameplay,"Record secured bag","Add one to your manual secured-loot counter.","plus",function() lootCount+=1; notify("Loot log",lootCount.." recorded") end)
    button(Gameplay,"Reset heist log","Reset the counters and timer.","rotate-ccw",function() pagerUsed=0; lootCount=0; started=os.clock() end)
    local chosen="Loot"
    local values={}; for _,e in ipairs(categories) do table.insert(values,e[1]) end
    Gameplay:Dropdown({Title="Nearest object category",Values=values,Value=chosen,Callback=function(v) chosen=v end})
    button(Gameplay,"Find nearest object","Shows a name, distance and relative compass direction.","navigation",function() scan(); local o,d=nearest(chosen); if not o then notify("Finder","No recognized "..chosen.." loaded."); return end; local r,p=root(),part(o); local delta=p.Position-r.Position; local angle=math.deg(math.atan2(delta.X,-delta.Z)); notify("Nearest "..chosen,string.format("%s / %.0f studs / bearing %.0f°",o.Name,d,(angle+360)%360)) end)
    button(Gameplay,"Nearby prompts","List normal enabled prompts currently within their activation range.","hand",function() local r=root(); if not r then return end; local a={}; for _,p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") and p.Enabled then local q=part(p.Parent); if q then local d=(q.Position-r.Position).Magnitude; if d<=p.MaxActivationDistance then table.insert(a,{n=p.ActionText~="" and p.ActionText or p.Name,d=d}) end end end end; table.sort(a,function(x,y) return x.d<y.d end); local lines={}; for i=1,math.min(6,#a) do table.insert(lines,string.format("%s / %.0f studs",a[i].n,a[i].d)) end; notify("Nearby prompts",#lines>0 and table.concat(lines,"\n") or "None found") end)
    paragraph(Gameplay,"INTERACTION / NORMAL PROMPTS","Only supports ordinary Roblox ProximityPrompts. Custom Notoriety interactions may not be recognized.","hand")
    button(Gameplay,"Use nearest prompt","Interact using the existing range, line of sight and hold duration.","hand",function() scan(); local p=nearestPrompt(function() return true end); if p then usePrompt(p) else notify("Interaction","No eligible prompt in view.") end end)
    for _,e in ipairs({{"Pager","Auto nearby pager"},{"Drill","Auto nearby drill"},{"Loot","Auto nearby loot"}}) do
        local k=e[1]; toggle(Gameplay,e[2],"Use recognized normal prompts in range, if supported.",function(v) auto[k]=v; if v then scan() end end)
    end
    button(Gameplay,"Undo recorded pager","Subtract one from the manual count.","minus",function() pagerUsed=math.max(0,pagerUsed-1) end)
    button(Gameplay,"Undo recorded bag","Subtract one from the manual count.","minus",function() lootCount=math.max(0,lootCount-1) end)
    paragraph(ESP,"WORLD OVERLAYS","Independent color-coded categories; only client-loaded objects are recognized.","eye")
    for _,e in ipairs(categories) do local k=e[1]; controls[k]=toggle(ESP,e[2],"Highlight recognized objects.",function(v) opts[k]=v; if v then scan() end; update() end) end
    ESP:Toggle({Title="Through-wall highlights",Value=true,Callback=function(v) through=v; update() end})
    ESP:Toggle({Title="Object labels",Value=true,Callback=function(v) labels=v; update() end})
    ESP:Toggle({Title="Distance labels",Value=true,Callback=function(v) distance=v; update() end})
    slider(ESP,"Maximum distance","Studs",40,500,200,10,function(v) maxRange=v; update() end)
    slider(ESP,"Marker limit","Lower values reduce mobile rendering load.",8,30,24,1,function(v) cap=v; update() end)
    slider(ESP,"Fill transparency","Higher values make highlights less intrusive.",0,1,.85,.05,function(v) fill=v; update() end)
    slider(ESP,"Outline transparency","Adjust outline visibility.",0,1,.12,.05,function(v) outline=v; update() end)
    slider(ESP,"Rescan interval","Seconds between map scans.",1,8,2,1,function(v) scanPeriod=v end)
    local function clear() for k,control in pairs(controls) do opts[k]=false; pcall(function() control:Set(false) end) end; for o in pairs(marks) do remove(o) end end
    button(ESP,"Clear all markers","Disable all ESP categories.","eye-off",clear)
    button(ESP,"Rescan map","Refresh the loaded object registry.","refresh-cw",function() scan(); update() end)
    local cross=make("Frame",overlay,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(2,2),BackgroundColor3=c("#FFFFFF"),BorderSizePixel=0,Visible=false})
    local arms={}; for _,a in ipairs({{-9,0,6,2},{4,0,6,2},{0,-9,2,6},{0,4,2,6}}) do table.insert(arms,make("Frame",cross,{Position=UDim2.fromOffset(a[1],a[2]),Size=UDim2.fromOffset(a[3],a[4]),BackgroundColor3=c("#FFFFFF"),BorderSizePixel=0})) end
    paragraph(Game,"CROSSHAIR","Local static crosshair settings.","crosshair")
    toggle(Game,"Center crosshair","Optional static center reference; not aim assistance.",function(v) cross.Visible=v end)
    Game:Dropdown({Title="Crosshair color",Values={"White","Cyan","Green","Pink"},Value="White",Callback=function(v) local palette={White="#FFFFFF",Cyan="#61E5FF",Green="#76F1AB",Pink="#FF8BCD"}; local col=c(palette[v] or "#FFFFFF"); cross.BackgroundColor3=col; for _,a in ipairs(arms) do a.BackgroundColor3=col end end})
    connect(RunService.Heartbeat,function(dt)
        if not active then return end
        scanTime+=dt; drawTime+=dt; promptClock+=dt
        local autoOn=auto.Pager or auto.Drill or auto.Loot
        local needed=showHUD or alertPager or alertGuard or alertDrill or lowHealth or autoOn
        for _,e in ipairs(categories) do if opts[e[1]] then needed=true; break end end
        if needed and scanTime>=scanPeriod then scanTime=0; scan() end
        if needed and drawTime>=.35 then drawTime=0; update() end
        if autoOn and promptClock>=.75 then promptClock=0; usePrompt(nearestPrompt(function(k) return auto[k]==true end)) end
    end)
    notify("Horizon / Notoriety","Heist module loaded. Optional features start disabled.")
    return function() for k in pairs(auto) do auto[k]=false end; if heldPrompt then pcall(function() heldPrompt:InputHoldEnd() end) end; for o in pairs(marks) do remove(o) end; group:Destroy(); card:Destroy(); cross:Destroy() end
end

local NotorietyCleanup=function() end
if isNotoriety then NotorietyCleanup=installNotoriety() end

paragraph(Settings,"Personalization","Customize Horizon's appearance or restore your session.","settings")
local availableThemes={themeName,"Dark","Light"}
if themeName=="Dark" then availableThemes={"Dark","Light"} end
Settings:Dropdown({Title="Interface theme",Values=availableThemes,Value=themeName,Callback=function(value) pcall(function() WindUI:SetTheme(value) end) end})
slider(Settings,"Window transparency","Control the opacity of the interface background.",0,.65,0,.05,function(value) Window:SetBackgroundTransparency(value) end)
button(Settings,"Restore all local settings","Reset performance, camera and color changes.","rotate-ccw",function()
    setReduced(false); setShadows(false); resetFov(); resetColor(); hud.Visible=false
    for _,control in ipairs({hudToggle,postToggle,shadowToggle,fovToggle}) do pcall(function() control:Set(false) end) end
    notify("Settings restored","All Horizon effects were reset.")
end)
local function cleanup(destroyWindow)
    if not active then return end
    active=false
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
paragraph(Settings,"BUILD / "..VERSION,"Powered by WindUI. No key system. DOORS and NOTORIETY modules included.","code")
pcall(function() Window:SelectTab(1) end)
notify("Horizon is ready","Dashboard loaded.")

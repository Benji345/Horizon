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

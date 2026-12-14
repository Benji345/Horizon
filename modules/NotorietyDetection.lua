-- Horizon 9.1 / Notoriety detection revision 1
-- Grounded in the Brick Bank client scan, place 1242009557, 2026-12-13.
-- This module only reads loaded objects. It does not modify prompts or send remotes.
-- Integration: in installNotoriety, immediately after the original scan() definition:
-- local D = loadstring(game:HttpGet("https://raw.githubusercontent.com/Benji345/Horizon/main/modules/NotorietyDetection.lua"))()
-- classifyNPC, promptKind, rootOf, promptText = D.ClassifyNPC, D.PromptKind, D.RootOf, D.PromptText
-- scan = function() npcs, cams, prompts = D.Scan() end
local Players=game:GetService("Players")
local CollectionService=game:GetService("CollectionService")
local D={}
local function lower(v) return string.lower(tostring(v or "")) end
local function has(s,words)
    for _,w in ipairs(words) do if string.find(s,w,1,true) then return true end end
    return false
end
local function inFolder(o,name)
    local f=workspace:FindFirstChild(name)
    return f~=nil and o:IsDescendantOf(f)
end
local function ancestorNamed(o,names)
    while o and o~=workspace do
        if names[lower(o.Name)] then return o end
        o=o.Parent
    end
end
local special={"shield","taser","cloaker","specter","spectre","bulldozer","dozer","sniper","medic","firebug","juggernaut","commander","heavy"}
function D.ClassifyNPC(m)
    if not m or not m:IsA("Model") or not m:IsDescendantOf(workspace) then return "Ignored" end
    if Players:GetPlayerFromCharacter(m) then return "Crew" end
    if inFolder(m,"Citizens") then return "Civilian" end
    if not inFolder(m,"Police") then return "Ignored" end
    local n=lower(m.Name).." "..lower(m:GetAttribute("Variant")).." "..lower(m:GetAttribute("Appearance"))
    if has(n,special) then return "Special" end
    if lower(m.Name)=="guard" or lower(m:GetAttribute("Appearance"))=="guard" then return "Guard" end
    return "Police"
end
local lootNames={depositmoney=true,depositmoneystack=true,depositgoldbar=true,depositring=true,depositpapers=true,goldbars=true}
local objectives={usb=true,keycard=true,cardreader=true,usbcomputer=true,codekeypad=true,scanner1=true,computerhacks=true,depositbox=true,depositboxholder=true,folders=true,fuse=true,fuses=true,vaultdoor=true,brickbankvaultdoor=true}
function D.PromptKind(p)
    if not p or not p:IsA("ProximityPrompt") or not p.Parent then return "Ignored" end
    local a=lower(p.ActionText):match("^%s*(.-)%s*$")
    local n=lower(p.Name)
    local o=p.Parent
    if a=="" or a=="-" then return "Ignored" end
    if inFolder(p,"Criminals") or inFolder(p,"WS_Package") then return "Ignored" end
    if inFolder(p,"Citizens") or inFolder(p,"Police") then
        if has(a,{"pager","answer"}) then return "Pager" end
        return "Ignored"
    end
    if inFolder(p,"Cameras") then
        -- Cameras are registered separately, so do not duplicate their markers.
        return "Ignored"
    end
    if has(a,{"pager","answer"}) then return "Pager" end
    if has(a,{"drill","repair","restart","saw"}) then return "Drill" end
    if ancestorNamed(o,objectives) or has(a,{"usb","keycard","insert","enter code","hack","reset","pick lock","kick door","observe"}) then return "Objective" end
    if inFolder(p,"BagSecuredArea") or a=="secure" then return "Objective" end
    if inFolder(p,"Bags") or inFolder(p,"RandomLoot") or inFolder(p,"Lootables") or ancestorNamed(o,lootNames) then return "Loot" end
    if a=="take" or a=="grab" or a=="bag" or has(a,{"loot","collect","pick up","pickup"}) then return "Loot" end
    return "Objective"
end
function D.RootOf(o)
    if not o then return nil end
    if o:IsA("BasePart") then return o end
    if o:IsA("Attachment") then return D.RootOf(o.Parent) end
    if o:IsA("ProximityPrompt") then return D.RootOf(o.Parent) end
    if o:IsA("Model") then
        for _,name in ipairs({"HumanoidRootPart","Head","Hitbox","InteractionPart","Main","Lens","Union"}) do
            local p=o:FindFirstChild(name,true)
            if p and p:IsA("BasePart") then return p end
        end
        return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart",true)
    end
    -- A NavScript or other non-physical prompt parent may be inside an NPC.
    local p=o.Parent
    for _=1,3 do
        if not p or p==workspace then break end
        if p:IsA("BasePart") or (p:IsA("Model") and p:FindFirstChildOfClass("Humanoid")) then return D.RootOf(p) end
        p=p.Parent
    end
    return nil
end
function D.PromptText(p)
    local a,o=p.ActionText,p.ObjectText
    if o~="" and o~="-" then return a~="" and o.." · "..a or o end
    local item=ancestorNamed(p.Parent,lootNames) or ancestorNamed(p.Parent,objectives)
    if item then return item.Name.." · "..a end
    if a~="" then return a end
    return p.Parent and p.Parent.Name or "Prompt"
end
function D.Scan()
    local npcs,cams,prompts={},{},{}
    for _,name in ipairs({"Police","Citizens"}) do
        local folder=workspace:FindFirstChild(name)
        if folder then
            for _,o in ipairs(folder:GetDescendants()) do
                if o:IsA("Humanoid") and o.Health>0 and o.Parent and o.Parent:IsA("Model") then
                    local kind=D.ClassifyNPC(o.Parent)
                    if kind~="Ignored" then npcs[o.Parent]=kind end
                end
            end
        end
    end
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=Players.LocalPlayer and p.Character and p.Character:IsDescendantOf(workspace) then npcs[p.Character]="Crew" end
    end
    local cameras=workspace:FindFirstChild("Cameras")
    if cameras then
        for _,o in ipairs(cameras:GetChildren()) do
            if (o:IsA("Model") or o:IsA("BasePart")) and D.RootOf(o) then cams[o]=true end
        end
    end
    for _,p in ipairs(workspace:GetDescendants()) do
        if p:IsA("ProximityPrompt") and p.Enabled then
            local kind=D.PromptKind(p)
            if kind~="Ignored" and D.RootOf(p.Parent) then prompts[p]=kind end
        end
    end
    return npcs,cams,prompts
end
function D.BagContainers()
    return workspace:FindFirstChild("Bags"),workspace:FindFirstChild("BagSecuredArea"),workspace:FindFirstChild("EscapeVan"),workspace:FindFirstChild("EscapeHeli")
end
return D

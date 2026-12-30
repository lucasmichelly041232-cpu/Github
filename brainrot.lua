-- ============================================================
-- BRAINROT PREMIUM — DELTA CLIENT SCRIPT
-- v1.0 — Tudo client-side (não altera servidor)
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local CoreGui           = game:GetService("CoreGui")
local HttpService       = game:GetService("HttpService")
local Workspace         = game:GetService("Workspace")

local LP = Players.LocalPlayer
local Cam = Workspace.CurrentCamera

-- ============ CONFIG PADRÃO ============
local DEFAULT = {
    -- Player
    walkSpeed=16, jumpPower=50, infiniteJump=false, fly=false, flySpeed=80,
    noclip=false, speedBoost=false, noSlow=false, autoRespawn=false,
    -- ESP
    espBrainrot=false, espPlayers=false, espBases=false, espMoney=false,
    espRarity=true, espName=true, espDist=true, espBox=true, espSkel=false,
    espTracer=false, espHP=true, espHL=true, espChams=false, espMax=1000,
    -- FOV
    fovShow=true, fovRad=200, fovColor={0,255,180}, fovTransp=0.3,
    -- Brainrot
    filterRarity="All", filterValue=0, search="", alerts=true,
    -- Base
    baseMonitor=true, baseAlertRadius=120,
    -- Auto Interact
    autoInteract=false, autoInteractRange=10, autoInteractCD=0.5,
    -- UI
    accent={255,60,60}, size={560,420}, min=false,
    pos={0.5,-280,0.5,-210}, favorites={},
    -- Game detection
    brainrotKW={"Brainrot","brainrot","BROT","Brot","Pet","pet"},
    baseKW={"Base","base","Plot","plot","House","Casa","Territory"},
    rarityKW={
        Common={"common","comum"}, Uncommon={"uncommon","incomum"},
        Rare={"rare","raro"}, Epic={"epic","epico","épico"},
        Legendary={"legendary","lendario","lendário"},
        Mythic={"mythic","mitico","mítico"},
        Secret={"secret","secreto","god","ultra"},
    },
    rarityColors={
        Common=Color3.fromRGB(180,180,180), Uncommon=Color3.fromRGB(80,220,120),
        Rare=Color3.fromRGB(70,150,255),   Epic=Color3.fromRGB(180,80,255),
        Legendary=Color3.fromRGB(255,200,60), Mythic=Color3.fromRGB(255,90,90),
        Secret=Color3.fromRGB(255,60,220),
    },
}
local CFG = {}
local function dc(t) local o={} for k,v in pairs(t) do if type(v)=="table" then o[k]=dc(v) else o[k]=v end end return o end
CFG = dc(DEFAULT)

-- ============ UTILS ============
local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then warn("[BP]", err) end
    return ok, err
end
local function hum() local c=LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp() local c=LP.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function toColor(t) return Color3.fromRGB(t[1],t[2],t[3]) end
local function serColor(c) return {math.floor(c.R*255),math.floor(c.G*255),math.floor(c.B*255)} end
local function w2s(p) local s,on=Cam:WorldToViewportPoint(p) return on and Vector2.new(s.X,s.Y) or nil end
local function hasKW(name, kws) local l=name:lower() for _,k in ipairs(kws) do if l:find(k:lower(),1,true) then return true end end return false end
local function isBrainrot(o) if not o or (not o:IsA("Model") and not o:IsA("BasePart")) then return false end
    if o:GetAttribute("Rarity") or o:GetAttribute("Value") or o:GetAttribute("rarity") then return true end
    return hasKW(o.Name, CFG.brainrotKW) end
local function isBase(o) return o and o:IsA("Model") and hasKW(o.Name, CFG.baseKW) end
local function isMoney(o) if not o then return false end local n=o.Name:lower()
    return n:find("money") or n:find("cash") or n:find("coin") or n:find("dinheiro") end
local function getRarity(o)
    local a=o:GetAttribute("Rarity") or o:GetAttribute("rarity")
    if type(a)=="string" then return a end
    for r,kws in pairs(CFG.rarityKW) do
        for _,k in ipairs(kws) do if o.Name:lower():find(k,1,true) then return r end end
    end
    return "Common"
end
local function getValue(o)
    local a=o:GetAttribute("Value") or o:GetAttribute("value")
    if type(a)=="number" then return a end
    for _,d in ipairs(o:GetDescendants()) do
        if d:IsA("NumberValue") or d:IsA("IntValue") then
            local n=d.Name:lower()
            if n:find("value") or n:find("price") or n:find("valor") then return d.Value end
        end
    end
    return 0
end
local function getOwner(o)
    local a=o:GetAttribute("Owner") or o:GetAttribute("owner") or o:GetAttribute("UserId")
    if a then return tostring(a) end
    for _,d in ipairs(o:GetDescendants()) do
        if d:IsA("StringValue") and d.Name:lower():find("owner") then return d.Value end
        if d:IsA("ObjectValue") and d.Name:lower():find("owner") and d.Value then return d.Value.Name end
    end
    return nil
end

-- ============ DRAWING SETUP ============
local DRAW = {}
local drawing_fallback = false
if not Drawing then drawing_fallback = true end

local function newText(pos, txt, color, size)
    local t = Drawing.new("Text")
    t.Position = pos; t.Text = txt; t.Color = color; t.Size = size or 13
    t.Center = true; t.Outline = true; t.Visible = true
    return t
end
local function newBox(pos, size, color)
    local r = Drawing.new("Square")
    r.Position = pos; r.Size = size; r.Color = color
    r.Thickness = 1; r.Filled = false; r.Transparency = 1; r.Visible = true
    return r
end
local function newLine(a, b, color, th)
    local l = Drawing.new("Line")
    l.From = a; l.To = b; l.Color = color; l.Thickness = th or 1
    l.Transparency = 1; l.Visible = true
    return l
end

local espCache = {}
local function espObj(key, factory)
    espCache[key] = espCache[key] or {}
    return espCache[key]
end
local function clearESP(key)
    if espCache[key] then
        for _,o in pairs(espCache[key]) do pcall(function() o:Remove() end) end
        espCache[key] = nil
    end
end

local function renderTarget(part, opts)
    if not part or not part.Parent then clearESP(part) return end
    local sc = w2s(part.Position)
    if not sc then clearESP(part) return end
    local c = espObj(part)
    local color = opts.color or Color3.fromRGB(255,255,255)
    local sz = opts.size or Vector2.new(60,60)
    if opts.box then
        local p = Vector2.new(sc.X-sz.X/2, sc.Y-sz.Y/2)
        if not c.box then c.box = newBox(p, sz, color)
        else c.box.Position=p; c.box.Size=sz; c.box.Color=color; c.box.Visible=true end
    elseif c.box then c.box.Visible=false end
    if opts.tracer then
        local f = Vector2.new(Cam.ViewportSize.X/2, Cam.ViewportSize.Y)
        if not c.tracer then c.tracer = newLine(f, sc, color, 1)
        else c.tracer.From=f; c.tracer.To=sc; c.tracer.Color=color; c.tracer.Visible=true end
    elseif c.tracer then c.tracer.Visible=false end
    if opts.name then
        local txt = opts.nameTxt or part.Name
        if not c.name then c.name = newText(Vector2.new(sc.X, sc.Y-sz.Y/2-18), txt, color, 14)
        else c.name.Position=Vector2.new(sc.X, sc.Y-sz.Y/2-18); c.name.Text=txt; c.name.Color=color; c.name.Visible=true end
    elseif c.name then c.name.Visible=false end
    if opts.dist then
        local d = (Cam.CFrame.Position - part.Position).Magnitude
        local t = string.format("%.0fm", d)
        if not c.dist then c.dist = newText(Vector2.new(sc.X, sc.Y+sz.Y/2+10), t, Color3.fromRGB(220,220,220), 12)
        else c.dist.Position=Vector2.new(sc.X, sc.Y+sz.Y/2+10); c.dist.Text=t; c.dist.Visible=true end
    elseif c.dist then c.dist.Visible=false end
    if opts.hp and opts.hum then
        local pct = math.clamp(opts.hum.Health/math.max(1,opts.hum.MaxHealth), 0, 1)
        if not c.hpBg then
            c.hpBg = Drawing.new("Square"); c.hpBg.Filled=true; c.hpBg.Color=Color3.fromRGB(40,40,40); c.hpBg.Visible=true
            c.hpFg = Drawing.new("Square"); c.hpFg.Filled=true; c.hpFg.Visible=true
        end
        local bp = Vector2.new(sc.X-sz.X/2, sc.Y+sz.Y/2+4)
        c.hpBg.Position=bp; c.hpBg.Size=Vector2.new(sz.X,5)
        c.hpFg.Position=bp; c.hpFg.Size=Vector2.new(sz.X*pct,5)
        c.hpFg.Color = Color3.fromRGB(255,60,60):Lerp(Color3.fromRGB(80,255,120), pct)
    elseif c.hpBg then c.hpBg.Visible=false; c.hpFg.Visible=false end
    if opts.skel and opts.char then
        local bones = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
            {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},
            {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},
            {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},
            {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"}}
        c.skel = c.skel or {}
        for i,pair in ipairs(bones) do
            local a,b = opts.char:FindFirstChild(pair[1]), opts.char:FindFirstChild(pair[2])
            if a and b then
                local sa = w2s(a.Position); local sb = w2s(b.Position)
                if sa and sb then
                    if not c.skel[i] then c.skel[i] = newLine(sa, sb, color, 1)
                    else c.skel[i].From=sa; c.skel[i].To=sb; c.skel[i].Color=color; c.skel[i].Visible=true end
                elseif c.skel[i] then c.skel[i].Visible=false end
            end
        end
    end
    if opts.hl then
        local h = part:FindFirstChild("BP_HL")
        if not h then
            h = Instance.new("Highlight"); h.Name="BP_HL"
            h.FillColor=color; h.OutlineColor=color
            h.FillTransparency = opts.chams and 0.4 or 0.75
            h.OutlineTransparency = 0; h.Adornee=part; h.Parent=part
        else
            h.FillColor=color; h.OutlineColor=color
            h.FillTransparency = opts.chams and 0.4 or 0.75
        end
    else
        local h = part:FindFirstChild("BP_HL")
        if h then h:Destroy() end
    end
end

-- ============ DETECÇÃO ============
local function scanBrainrots()
    local list = {}
    for _, o in ipairs(Workspace:GetDescendants()) do
        if isBrainrot(o) then
            local part = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
            if part then
                table.insert(list, {model=o, part=part, rarity=getRarity(o),
                    value=getValue(o), owner=getOwner(o), name=o.Name})
            end
        end
    end
    return list
end
local function scanBases()
    local list = {}
    for _, o in ipairs(Workspace:GetDescendants()) do
        if isBase(o) then
            local part = o:FindFirstChildWhichIsA("BasePart", true)
            if part then table.insert(list, {model=o, part=part, owner=getOwner(o), name=o.Name}) end
        end
    end
    return list
end
local function scanMoney()
    local list = {}
    for _, o in ipairs(Workspace:GetDescendants()) do
        if isMoney(o) then
            local part = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
            if part then table.insert(list, {model=o, part=part}) end
        end
    end
    return list
end

-- ============ FOV ============
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness=1; fovCircle.NumSides=64; fovCircle.Filled=false; fovCircle.Transparency=0.7

-- ============ PLAYER MODS ============
local flyBV, flyBG
local function applySpeed()
    local h=hum()
    if h then h.WalkSpeed = CFG.speedBoost and 80 or CFG.walkSpeed end
end
local function applyJump() local h=hum() if h then h.JumpPower=CFG.jumpPower end end
local function enableFly()
    local r=hrp() if not r then return end
    flyBV = Instance.new("BodyVelocity"); flyBV.MaxForce=Vector3.new(1e5,1e5,1e5); flyBV.Parent=r
    flyBG = Instance.new("BodyGyro"); flyBG.MaxTorque=Vector3.new(1e5,1e5,1e5); flyBG.P=1e4; flyBG.Parent=r
end
local function disableFly() if flyBV then flyBV:Destroy(); flyBV=nil end if flyBG then flyBG:Destroy(); flyBG=nil end end
local function applyNoclip(on)
    local c=LP.Character if not c then return end
    for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=not on end end
end

UserInputService.JumpRequest:Connect(function()
    if CFG.infiniteJump then local h=hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

RunService.RenderStepped:Connect(function(dt)
    if CFG.fly and flyBV and flyBG then
        local mv = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then mv += Cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then mv -= Cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then mv -= Cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then mv += Cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.new(0,1,0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then mv -= Vector3.new(0,1,0) end
        flyBV.Velocity = mv * CFG.flySpeed
        flyBG.CFrame = Cam.CFrame
    end
    if CFG.noclip then applyNoclip(true) end
    if CFG.fovShow then
        fovCircle.Position = Vector2.new(Cam.ViewportSize.X/2, Cam.ViewportSize.Y/2)
        fovCircle.Radius = CFG.fovRad
        fovCircle.Color = toColor(CFG.fovColor)
        fovCircle.Transparency = 1 - CFG.fovTransp
        fovCircle.Visible = true
    else fovCircle.Visible = false end
end)

task.spawn(function()
    while true do
        task.wait(0.2)
        if hum() then applySpeed(); applyJump() end
        if CFG.autoRespawn and (not hum() or hum().Health <= 0) then
            safe(function() LP:LoadCharacter() end)
        end
    end
end)

-- ============ ESP LOOP ============
local alertedRarities = {}
local function alert(msg, color)
    local sg = Instance.new("ScreenGui"); sg.Name="BPAlert"; sg.ResetOnSpawn=false; sg.Parent=CoreGui
    local f = Instance.new("Frame"); f.Size=UDim2.new(0,340,0,60); f.Position=UDim2.new(0.5,-170,0,-80)
    f.BackgroundColor3=color or Color3.fromRGB(30,30,30); f.BackgroundTransparency=0.1; f.BorderSizePixel=0; f.Parent=sg
    local fc = Instance.new("UICorner"); fc.CornerRadius=UDim.new(0,10); fc.Parent=f
    local l = Instance.new("TextLabel"); l.Size=UDim2.new(1,-20,1,-10); l.Position=UDim2.new(0,10,0,5)
    l.BackgroundTransparency=1; l.Text=msg; l.TextColor3=Color3.new(1,1,1); l.Font=Enum.Font.GothamBold
    l.TextSize=15; l.TextWrapped=true; l.Parent=f
    TweenService:Create(f, TweenInfo.new(0.3), {Position=UDim2.new(0.5,-170,0,40)}):Play()
    task.delay(3, function()
        TweenService:Create(f, TweenInfo.new(0.3), {Position=UDim2.new(0.5,-170,0,-80)}):Play()
        task.delay(0.4, function() sg:Destroy() end)
    end)
end

task.spawn(function()
    while true do
        task.wait(1/20)
        if CFG.espBrainrot then
            local br = scanBrainrots()
            for _, b in ipairs(br) do
                local dist = hrp() and (hrp().Position - b.part.Position).Magnitude or 9999
                if dist <= CFG.espMax then
                    local col = CFG.rarityColors[b.rarity] or CFG.rarityColors.Common
                    renderTarget(b.part, {color=col, box=CFG.espBox, tracer=CFG.espTracer,
                        name=CFG.espName, nameTxt=(CFG.espRarity and ("["..b.rarity.."] ") or "")..b.name,
                        dist=CFG.espDist, hl=CFG.espHL, chams=CFG.espChams})
                    if CFG.alerts and not alertedRarities[b.model] then
                        if b.rarity=="Secret" or b.rarity=="Mythic" or b.rarity=="Legendary" then
                            alertedRarities[b.model]=true
                            alert("✨ "..b.rarity..": "..b.name, col)
                        end
                    end
                else clearESP(b.part) end
            end
        end
        if CFG.espPlayers then
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl~=LP and pl.Character then
                    local r = pl.Character:FindFirstChild("HumanoidRootPart")
                    local h = pl.Character:FindFirstChildOfClass("Humanoid")
                    if r and h and h.Health>0 then
                        local dist = (hrp() and (hrp().Position-r.Position).Magnitude) or 9999
                        if dist <= CFG.espMax then
                            renderTarget(r, {color=Color3.fromRGB(255,80,80), box=CFG.espBox,
                                tracer=CFG.espTracer, name=CFG.espName, nameTxt=pl.DisplayName,
                                dist=CFG.espDist, hp=CFG.espHP, hum=h, skel=CFG.espSkel,
                                char=pl.Character, hl=CFG.espHL, chams=CFG.espChams,
                                size=Vector2.new(50,100)})
                        else clearESP(r) end
                    end
                end
            end
        end
        if CFG.espBases then
            for _, bs in ipairs(scanBases()) do
                local dist = hrp() and (hrp().Position - bs.part.Position).Magnitude or 9999
                if dist <= CFG.espMax then
                    renderTarget(bs.part, {color=Color3.fromRGB(80,180,255), box=true,
                        name=true, nameTxt=(bs.owner and "["..bs.owner.."] " or "")..bs.name,
                        dist=CFG.espDist, size=Vector2.new(120,80)})
                else clearESP(bs.part) end
            end
        end
        if CFG.espMoney then
            for _, m in ipairs(scanMoney()) do
                local dist = hrp() and (hrp().Position - m.part.Position).Magnitude or 9999
                if dist <= CFG.espMax then
                    renderTarget(m.part, {color=Color3.fromRGB(80,255,120), box=false,
                        name=false, dist=CFG.espDist, size=Vector2.new(20,20)})
                else clearESP(m.part) end
            end
        end
    end
end)

-- ============ AUTO INTERACT (dispara ProximityPrompt próximos) ============
task.spawn(function()
    while true do
        task.wait(CFG.autoInteractCD)
        if CFG.autoInteract and hrp() then
            local myPos = hrp().Position
            for _, o in ipairs(Workspace:GetDescendants()) do
                if o:IsA("ProximityPrompt") and o.Enabled then
                    local parent = o.Parent
                    local part = parent and (parent:IsA("BasePart") and parent or parent:FindFirstChildWhichIsA("BasePart", true))
                    if part and (part.Position - myPos).Magnitude <= CFG.autoInteractRange then
                        safe(function() fireproximityprompt(o) end)
                    end
                end
            end
        end
    end
end)

-- ============ BASE / INVASÃO ============
local myBase = nil
local function findMyBase()
    for _, bs in ipairs(scanBases()) do
        local own = bs.owner
        if own and (own:lower():find(LP.Name:lower()) or own==tostring(LP.UserId)) then
            return bs
        end
    end
    return nil
end
task.spawn(function()
    while true do
        task.wait(2)
        if CFG.baseMonitor then
            myBase = myBase or findMyBase()
            if myBase and myBase.part and hrp() then
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl~=LP and pl.Character then
                        local r = pl.Character:FindFirstChild("HumanoidRootPart")
                        if r and (r.Position - myBase.part.Position).Magnitude <= CFG.baseAlertRadius then
                            alert("🚨 "..pl.DisplayName.." perto da sua base!", Color3.fromRGB(255,60,60))
                        end
                    end
                end
            end
        end
    end
end)

-- ============ CONFIG PERSISTENCE ============
local FNAME = "brainrot_premium.json"
local function saveCfg()
    if not writefile then return end
    local c = dc(CFG)
    c.accent = serColor(toColor(CFG.accent))
    c.fovColor = CFG.fovColor
    safe(function() writefile(FNAME, HttpService:JSONEncode(c)) end)
end
local function loadCfg()
    if not (isfile and isfile(FNAME)) then return end
    local ok, d

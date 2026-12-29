-- Layouts: whole arrangements to pick from by picture. Your own arrangement
-- is always kept and one click away. A setup can also travel to your other
-- characters through a settings file they all share.
local G=WarpUI
local win="G10Setup"
local corner={24,24,"topleft","topleft"}
local spots={
    classic={Player={-310,110},Friendly={-310,176},FriendlyBuffs={-310,232},Hostile={310,110},HostileBuffs={310,166},
        Power={0,130},Cast={0,215},Quick={0,50},Hits={-190,-60},Warband=corner,Scenario=corner},
    -- Your group stands right above your own bars, next to the character.
    healer={Party={-310,18},Player={-310,184},Friendly={-310,242},FriendlyBuffs={-310,294},Hostile={310,184},HostileBuffs={310,238},
        Power={0,130},Cast={0,215},Quick={0,50},Hits={190,-60},Warband=corner,Scenario=corner},
    center={Player={-235,10},Friendly={-235,72},FriendlyBuffs={-235,126},Hostile={235,10},HostileBuffs={235,64},
        Power={0,112},Cast={0,190},Quick={0,250},Hits={-190,-130},Warband=corner,Scenario=corner}}
-- This repeats what a layout already shows.
local extra={Vitals=true}
local cards={
    {"classic","WoW style","You on the left, your enemy","on the right, both low.","Good for everyone."},
    {"healer","Healer","Your group beside your","character, big and close.","Good for healing."},
    {"center","Close combat","Both health bars right next","to your character.","Good for melee and duels."},
    {nil,"My own","The frames where you put","them yourself.","Change it in Edit mode."}}
-- Little pictures, in the 160 by 90 screen of a card: x, y, w, h, color.
local you,foe,ally,grey,gold={96,214,118},{245,79,80},{107,205,253},{70,80,96},{240,192,103}
local common={{124,4,32,18,grey},{40,78,80,8,grey},{4,60,34,24,{40,47,58}}}
local pictures={
    classic={{34,50,30,5,you},{34,58,30,4,ally},{96,50,30,5,foe},{68,64,24,3,gold},{6,24,20,4,you},{6,30,20,4,you},{6,36,20,4,you}},
    healer={{34,62,30,5,you},{34,69,30,4,ally},{96,62,30,5,foe},{68,64,24,3,gold},{38,30,22,5,you},{38,37,22,5,you},{38,44,22,5,you},{38,51,22,5,you}},
    center={{44,44,26,5,you},{44,51,26,4,ally},{90,44,26,5,foe},{68,62,24,3,gold},{6,24,20,4,you},{6,30,20,4,you},{6,36,20,4,you}},
    own={{16,20,30,5,you},{110,40,30,5,foe},{56,62,30,5,ally},{74,30,20,3,gold}}}
local healers={ARCHMAGE=true,WARRIOR_PRIEST=true,RUNE_PRIEST=true,SHAMAN=true,ZEALOT=true,DISCIPLE=true,BLOOD_PRIEST=true}
local tanks={IRON_BREAKER=true,KNIGHT=true,SWORDMASTER=true,CHOSEN=true,BLACK_ORC=true,BLACKGUARD=true,SHADE=true}
function G.role()
    local line=GameData.Player.career and GameData.Player.career.line
    for k,v in pairs(GameData.CareerLine) do
        if v==line and line and line~=0 then return healers[k] and "healer" or tanks[k] and "tank" or "damage" end
    end
    return "damage"
end
local function copy(v)
    if type(v)~="table" then return v end
    local t={}
    for k,x in pairs(v) do t[k]=copy(x) end
    return t
end
local function now() local p=G.profile();return p.beforeSimple and (p.layout or "classic") or nil end
G.layoutName=now
local function at(s) return {point=s[4] or "center",own=s[3] or "center",x=s[1],y=s[2]} end
-- Where the current layout wants a frame. Nothing means its own default.
function G.spot(m)
    local set=spots[now() or ""]
    if set and set[m.key] then return at(set[m.key]) end
    if now() and m.key=="PlayerBuffs" then return {point="topright",own="topright",x=-390,y=22} end
end
function G.applyLayout(name)
    if G.layoutOn() then return end
    local p=G.profile()
    if not name then
        if not p.beforeSimple then return end
        for _,m in ipairs(G.list) do G.stop(m) end
        -- Style is about looks, not places. It stays when the layout changes.
        local look=p.items.Look
        p.items,p.beforeSimple,p.layout=p.beforeSimple,nil,nil
        p.items.Look=look or p.items.Look
        G.all()
        return
    end
    if not p.beforeSimple then p.beforeSimple=copy(p.items) end
    local last=now()
    p.layout=name
    local set=spots[name]
    for _,m in ipairs(G.list) do
        if m.registered and not m.outside then
            if not p.items[m.key] then G.bind(m) end
            local cfg=p.items[m.key]
            if G.standard(m) or set[m.key] then cfg.enabled=not extra[m.key] end
            local spot=G.spot(m)
            -- Leaving a layout also leaves the places only that one uses.
            if spot then cfg.anchor=spot elseif last and spots[last] and spots[last][m.key] then cfg.anchor=nil end
        end
    end
    G.all()
end
function G.simple(back) if back then G.applyLayout() else G.applyLayout("classic") end end
function G.isSimple() return G.profile().beforeSimple~=nil end
-- Shared between all your characters on this server.
local function shared() return type(WarpUIShared)=="table" and type(WarpUIShared.setup)=="table" and WarpUIShared or nil end
function G.shareSetup()
    local p=copy(G.profile())
    -- What the game had before WarpUI belongs to one character only.
    p.beforeFresh=nil
    WarpUIShared={setup=p,from=tostring(G.clean(GameData.Player.name or L"")),version=G.version}
    if ModulesSaveSettings then ModulesSaveSettings() end
end
local mine
function G.takeShared()
    local s=shared()
    if not s and not mine or G.layoutOn() then return end
    for _,m in ipairs(G.list) do G.stop(m) end
    local slot=WarpUISettings.index
    if mine then WarpUISettings.profiles[slot],mine=mine,nil
    else mine=WarpUISettings.profiles[slot];WarpUISettings.profiles[slot]=copy(s.setup) end
    G.migrate()
    G.all()
end
-- A new character starts arranged for its class, or with the setup you saved
-- for your other characters. False while the game does not know the class yet.
function G.suited() return G.role()=="healer" and "healer" or "classic" end
function G.firstSetup()
    local p=GameData.Player
    if not p.career or (p.career.line or 0)==0 or G.layoutOn() then return false end
    if shared() then G.takeShared() else G.applyLayout(G.suited()) end
    if DoesWindowExist(win) and WindowGetShowing(win) then G.setupDraw() end
    return true
end
local function tint(n,c) WindowSetTintColor(n,c[1],c[2],c[3]) end
local sent
local function draw()
    local current=now()
    local best=G.suited()
    G.text(win.."Title",G.freshStart and "Welcome to "..G.brand or "Layouts",24)
    G.text(win.."Help",G.freshStart and "You are ready to play. Close this, or pick another look. You can always switch later." or "Pick how you want your screen. You can switch as often as you like, nothing gets lost.",16,G.muted)
    G.text(win.."CloseLabel","X",16);tint(win.."CloseBg",{26,31,39});tint(win.."Accent",G.gold);tint(win.."Glow",G.gold)
    for i,c in ipairs(cards) do
        local w=win.."Card"..i
        local on=c[1]==current
        tint(w.."Edge",on and G.gold or {44,51,62})
        for k=1,14 do G.show(w.."B"..k,false) end
        local n=0
        for _,list in ipairs({common,pictures[c[1] or "own"]}) do for _,b in ipairs(list) do
            n=n+1
            G.box(w,"B"..n,10+b[1],10+b[2],b[3],b[4]);tint(w.."B"..n,b[5]);G.show(w.."B"..n,true)
        end end
        G.text(w.."Name",c[2],18,on and G.gold or nil)
        for k=1,3 do G.text(w.."T"..k,c[2+k],14,G.muted) end
        G.text(w.."Tag",c[1]==best and "Suggested for your class" or "",14,{105,214,174})
        G.text(w.."Use",on and "In use" or c[1]==nil and not G.isSimple() and "In use" or "Use this",16,on and G.gold or nil)
        tint(w.."UseBg",on and G.wash or {38,45,56})
    end
    G.text(win.."StyleHead","Style",18);G.text(win.."StyleSub","Looks only. Nothing moves.",14,G.muted)
    for i,v in ipairs({{"clean","Clean","Modern and flat"},{"classic","Classic","Round, like the game's own"}}) do
        local w=win.."Look"..i
        local on=G.modules.Look.db.style==v[1]
        tint(w.."Edge",on and G.gold or {44,51,62});tint(w.."Bg",on and G.wash or {26,31,39})
        G.image(w.."Pic",i==1 and "G5PCHOSEN" or "G26ECHOSEN",128)
        tint(w.."BarBg",{8,10,13});tint(w.."Bar",i==1 and {112,152,240} or {70,150,68})
        G.text(w.."Name",v[2]..(on and "  -  in use" or ""),16,on and G.gold or nil);G.text(w.."Sub",v[3],14,G.muted)
    end
    local s=shared()
    local me=tostring(G.clean(GameData.Player.name or L""))
    G.text(win.."Line1",s and "Setup saved by "..tostring(s.from) or "No setup saved for other characters yet",16,s and {222,228,236} or G.muted)
    G.show(win.."Do1",mine~=nil or s~=nil and s.from~=me);G.text(win.."Do1Label",mine and "Undo" or "Use it here",16);tint(win.."Do1Bg",{38,45,56})
    G.text(win.."Line2","Share this setup with my other characters",16,{222,228,236})
    G.text(win.."Do2Label",sent and "Saved" or "Save",16,sent and {105,214,174} or nil);tint(win.."Do2Bg",{38,45,56})
    G.text(win.."Foot","Open this again with /warp, then Layouts.",14,G.muted)
end
G.setupDraw=draw
function G.setupOpen()
    if G.layoutOn() then return end
    local first=G.freshStart
    if G.closeAll then G.closeAll() end
    G.freshStart=first
    sent=false
    G.create(win,win,nil,true)
    local x,y=WindowGetDimensions("Root")
    WindowSetScale(win,G.baseScale()*math.min(1,(x-12)/792,(y-12)/568))
    draw()
    WindowSetShowing(win,true)
end
function G.setupClose() G.freshStart=nil;if DoesWindowExist(win) then WindowSetShowing(win,false) end end
function G.setupClick()
    local id=(SystemData.ActiveWindow.name or ""):sub(#win+1)
    local card=tonumber(id:match("^Card(%d)$"))
    if id=="Close" then G.setupClose();return
    elseif card then
        local c=cards[card]
        if c[1]~=now() then G.applyLayout(c[1]) end
    elseif id=="Look1" or id=="Look2" then
        local m=G.modules.Look
        m.db.style=id=="Look2" and "classic" or "clean"
        G.restart(m)
    elseif id=="Do1" then G.takeShared()
    elseif id=="Do2" then G.shareSetup();sent=true end
    G.saveSoon()
    draw()
end

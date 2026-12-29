-- Class resource. One emblem or slim bar under your health and energy. The art
-- comes as sheets of 170x121 cells, and only the parts that change are touched.
local G=WarpUI
local m=G:NewModule("Power")
m.title,m.icon,m.description="Class resource","ToK","Your class mechanic, right under your health and energy."
m.template,m.x,m.y,m.interval="G7Power",.5,.68,.05
m.options={G.choice("style","Style","Look","emblem",{"emblem","Emblem"},{"slim","Slim bar"}),G.step("size","Emblem size","Look",50,220,10,100," px"),
    G.step("barW","Slim width","Look",60,360,10,160," px"),G.step("barH","Slim height","Look",3,20,1,6," px"),
    G.flag("text","Number","Show",true),G.flag("quiet","Hide when empty","Show",true),G.flag("warn","Danger colors","Show",true)}
local CW,CH,BOXW,BOXH=170,121,132,94
local green,gold,red={111,220,134},{246,192,62},{250,62,70}
-- kind: fill (level in a vessel), dial, step (whole pieces), two (two sides),
-- pet, aura. top/bot are the vessel's edges in the drawing.
local def={
    SORCERER={kind="fill",sheet="SORCERER",max=100,top=17,bot=59,gem=3,ticks={10,30,70,90},heat={{30,96,110,255},{70,156,88,255},{90,255,80,190},{100,255,62,70}}},
    BRIGHT_WIZARD={kind="fill",sheet="BRIGHT_WIZARD",max=100,top=3,bot=68,over=3,ticks={10,30,70,90},heat={{30,255,196,84},{70,255,150,46},{90,255,100,40},{100,255,56,56}}},
    SLAYER={kind="dial",sheet="RAGE",max=100,ticks={25,75}},CHOPPA={kind="dial",sheet="RAGE",max=100,ticks={25,75}},
    WITCH_ELF={kind="step",sheet="WITCH_ELF",max=5,cells=5,color={255,72,156}},WITCH_HUNTER={kind="step",sheet="WITCH_HUNTER",max=5,cells=5,color={236,196,132}},
    ARCHMAGE={kind="two",sheet="ARCHMAGE",max=5,top=13,bot=59,color={56,222,184},other={255,208,84}},SHAMAN={kind="two",sheet="SHAMAN",max=5,top=6,bot=80,color={255,206,74},other={156,238,66}},
    WARRIOR_PRIEST={kind="fill",sheet="WARRIOR_PRIEST",max=250,top=17,bot=59,gem=3,color={255,188,66}},DISCIPLE={kind="fill",sheet="DISCIPLE",max=250,top=35,bot=71,gem=3,color={238,44,70}},
    IRON_BREAKER={kind="step",sheet="IRON_BREAKER",max=100,cells=4,color={255,180,72}},BLACKGUARD={kind="step",sheet="BLACKGUARD",max=100,cells=4,color={250,62,82}},
    SWORDMASTER={kind="step",sheet="SWORDMASTER",max=2,cells=3,order=true,color={84,200,255}},BLACK_ORC={kind="step",sheet="BLACK_ORC",max=2,cells=3,order=true,color={112,214,124}},
    KNIGHT={kind="aura",sheet="AURA",cell=0,light=1,color={255,216,74}},CHOSEN={kind="aura",sheet="AURA",cell=2,light=3,color={120,140,255}},
    WHITE_LION={kind="pet",sheet="PET",cell=0,max=100},SQUIG_HERDER={kind="pet",sheet="PET",cell=1,max=100},ENGINEER={kind="pet",sheet="PET",cell=2,max=100},MAGUS={kind="pet",sheet="PET",cell=3,max=100},
    SHADOW_WARRIOR={kind="aura",sheet="STANCE",cell=0,color={170,166,240}},MARAUDER={kind="aura",sheet="STANCE",cell=1,color={240,164,160}},
    RUNE_PRIEST={kind="aura",sheet="STANCE",cell=2,color={240,222,164}},ZEALOT={kind="aura",sheet="STANCE",cell=3,color={226,142,232}}}
local names={BLACKGUARD="SHADE",SLAYER="HAMMERER",DISCIPLE="BLOOD_PRIEST",WHITE_LION="SEER",MARAUDER="WARRIOR",WITCH_ELF="ASSASSIN"}
local function mine(line)
    for k,d in pairs(def) do
        local l=GameData.CareerLine
        if l[k]==line or names[k] and l[names[k]]==line then return d,k end
    end
end
function m:Measure()
    local d=self.db
    self.width=d.style=="slim" and d.barW+6 or d.size
    self.height=(d.style=="slim" and d.barH+4 or math.ceil(d.size*BOXH/BOXW))+(d.text and 18 or 0)
end
local function place(w,part,sheet,cell,from,to)
    -- Show a slice of one cell. from and to are heights in the drawing.
    local n,k=w..part,m.db.size/BOXW
    local x,y=cell%3*CW,math.floor(cell/3)*CH
    local a,b=(from or -4)+4,(to or BOXH-4)+4
    G.box(w,part,0,a*k,m.db.size,(b-a)*k)
    DynamicImageSetTexture(n,"G8"..sheet,x,y+a*CH/BOXH)
    DynamicImageSetTextureDimensions(n,CW,(b-a)*CH/BOXH)
    WindowSetShowing(n,true)
end
local function hue(w,part,c) WindowSetTintColor(w..part,c[1],c[2],c[3]) end
local function hide(w,...) for _,p in ipairs({...}) do WindowSetShowing(w..p,false) end end
local function light(c,k) return {c[1]+(255-c[1])*k,c[2]+(255-c[2])*k,c[3]+(255-c[3])*k} end
-- Everything that stays put. Runs when the module, class or a setting changes.
local function lay(w,d)
    local db,slim=m.db,m.db.style=="slim"
    WindowSetDimensions(w,m.width,m.height)
    hide(w,"Frame","Lit","Line","Gem","Over","Needle","Icon","Track","Fill")
    for i=1,5 do hide(w,"Pip"..i) end
    for i=1,4 do hide(w,"Tick"..i) end
    for i=1,20 do hide(w,"Seg"..i) end
    G.box(w,"Text",-60,m.height-18,m.width+120,18)
    WindowSetShowing(w.."Text",db.text)
    if slim then
        local e=G.line(w,2)
        local wide,tall=G.snap(w,db.barW+6),G.line(w,db.barH)
        local n=d.kind=="step" and d.cells or d.kind=="two" and d.max or 0
        m.slim={e,wide,tall}
        if n>0 then
            local gap=G.line(w,2)
            for i=1,n do
                local a=G.snap(w,(i-1)*(wide+gap)/n)
                G.box(w,"Pip"..i,a,0,G.snap(w,i*(wide+gap)/n)-gap-a,tall+e)
                WindowSetShowing(w.."Pip"..i,true)
            end
        elseif d.kind~="aura" then
            G.box(w,"Track",0,0,wide,tall+2*e);WindowSetShowing(w.."Track",true)
            for i,t in ipairs(d.ticks or {}) do
                G.box(w,"Tick"..i,G.snap(w,e+(wide-2*e)*t/100),e,G.line(w,1),tall)
                WindowSetShowing(w.."Tick"..i,true)
            end
        end
        return
    end
    place(w,"Frame",d.sheet,d.cell or 0)
    if d.kind=="dial" then
        place(w,"Over",d.sheet,4);place(w,"Gem",d.sheet,5)
        local k=db.size/BOXW
        -- The needle turns about the hub, so its picture is centred there.
        G.box(w,"Needle",(60+6-48)*k,(68+4-48)*k,96*k,96*k)
        DynamicImageSetTexture(w.."Needle","G8NEEDLE",0,0);DynamicImageSetTextureDimensions(w.."Needle",128,128)
        WindowSetShowing(w.."Needle",true)
    elseif d.kind=="pet" then
        local k=db.size/BOXW
        for i=1,20 do
            local n=w.."Seg"..i
            local s=31/50*128*k
            G.box(w,"Seg"..i,(60+6)*k-s/2,(43+4)*k-s/2,s,s)
            DynamicImageSetTexture(n,"G8SEG",0,0);DynamicImageSetTextureDimensions(n,128,128)
            DynamicImageSetRotation(n,(i-.5)*18)
        end
    elseif d.kind=="aura" and d.sheet=="STANCE" then
        local k=db.size/BOXW
        G.box(w,"Icon",(43+6)*k,(25+4)*k,34*k,34*k)
    end
    if d.gem then place(w,"Gem",d.sheet,d.gem) end
    if d.over then place(w,"Over",d.sheet,d.over) end
end
local function shade(d,v)
    if d.kind=="dial" then return v>=75 and red or v>=25 and gold or {92,204,104} end
    if d.kind=="pet" then return v>50 and green or v>25 and gold or red end
    if d.kind=="two" then return v<0 and d.color or d.other end
    if d.heat then
        if not m.db.warn then return {d.heat[2][2],d.heat[2][3],d.heat[2][4]} end
        for i,h in ipairs(d.heat) do if v<=h[1] or i==#d.heat then return {h[2],h[3],h[4]} end end
    end
    return d.color
end
local function words(d,v)
    if d.kind=="two" then return v==0 and "" or (v<0 and "Healing " or "Damage ")..math.abs(v) end
    if d.kind=="pet" then return v.."%" end
    if d.order then return "Step "..(v+1).." of 3" end
    if d.kind=="step" and d.max<=5 then return v>0 and v.." of "..d.max or "" end
    return tostring(v)
end
-- Everything that moves. v is the value, aura the active stance.
local function paint(w,d,v,aura)
    local slim,c=m.db.style=="slim",shade(d,v)
    local p=G.clamp(math.abs(v)/(d.max or 1),0,1)
    if d.kind=="aura" then
        if slim then hide(w,"Icon")
        elseif d.light then
            if aura then place(w,"Lit",d.sheet,d.light);hue(w,"Lit",d.color) else hide(w,"Lit") end
        else
            WindowSetShowing(w.."Icon",aura~=nil and (aura.icon or 0)>0)
            if aura and (aura.icon or 0)>0 then
                local t,x,y=GetIconData(aura.icon)
                DynamicImageSetTexture(w.."Icon",t,x,y);DynamicImageSetTextureDimensions(w.."Icon",64,64)
            end
        end
        G.text(w.."Text",m.db.text and aura and aura.name or "",15,light(d.color,.35))
        return
    end
    local lit=d.kind=="step" and (d.order and v+1 or math.floor(p*d.cells+1e-6)) or 0
    if slim then
        if d.kind=="step" or d.kind=="two" then
            local n=d.kind=="two" and math.abs(v) or lit
            for i=1,d.cells or d.max do hue(w,"Pip"..i,i<=n and c or {16,20,26}) end
        else
            local e,wide,tall=m.slim[1],m.slim[2],m.slim[3]
            G.box(w,"Fill",e,e,math.max(1,G.snap(w,(wide-2*e)*p)),tall)
            WindowSetShowing(w.."Fill",p>0);hue(w,"Fill",c)
        end
    elseif d.kind=="fill" or d.kind=="two" then
        local cell=d.kind=="two" and v>0 and 3 or 1
        if p>0 then
            local at=d.bot-(d.bot-d.top)*p
            place(w,"Lit",d.sheet,cell,at,d.bot+1);hue(w,"Lit",c)
            if p<1 then place(w,"Line",d.sheet,cell+1,at-.4,at+1.1);hue(w,"Line",light(c,.75)) else hide(w,"Line") end
        else hide(w,"Lit","Line") end
        if d.over then WindowSetShowing(w.."Over",p>.15) end
    elseif d.kind=="step" then
        if lit>0 then place(w,"Lit",d.sheet,math.min(lit,d.cells));hue(w,"Lit",c) else hide(w,"Lit") end
    elseif d.kind=="dial" then
        place(w,"Lit",d.sheet,v>=75 and 3 or v>=25 and 2 or 1);hue(w,"Lit",c)
        DynamicImageSetRotation(w.."Needle",p*180-90)
    elseif d.kind=="pet" then
        local n=v>0 and math.max(1,math.floor(p*20+.5)) or 0
        for i=1,20 do WindowSetShowing(w.."Seg"..i,i<=n);if i<=n then hue(w,"Seg"..i,c) end end
    end
    if not slim and (d.gem or d.kind=="dial") then hue(w,"Gem",c) end
    G.text(w.."Text",m.db.text and words(d,v) or "",16,light(c,.4))
end
function m:Initialize() G.create(self.window,self.template) end
function m:Preview(w)
    self:Measure()
    local d=mine(GameData.Player.career and GameData.Player.career.line) or def.SORCERER
    lay(w,d)
    paint(w,d,d.kind=="two" and -3 or d.order and 1 or d.max==5 and 3 or d.max==250 and 145 or 64,{name=L"Stance",icon=1})
    WindowSetShowing(w,true)
end
-- Sits under the health and energy meter, or your player frame, until moved.
function m:Follow()
    for _,k in ipairs({"Vitals","Player"}) do
        local o=G.modules[k]
        if o and o.active and DoesWindowExist(o.window) then
            G.anchor(self.window,"bottom",o.window,"top",0,k=="Vitals" and 0 or 6)
            return true
        end
    end
end
-- Leaving the layout editor saves a fixed spot. Keep following unless it moved.
function m:Placed()
    local saved=self.db.anchor
    if not saved then return end
    local x,y=WindowGetScreenPosition(self.window)
    self.db.anchor=nil
    G.place(self)
    local a,b=WindowGetScreenPosition(self.window)
    if x and a and (math.abs(x-a)>4 or math.abs(y-b)>4) then self.db.anchor=saved;G.place(self) end
end
local function reset() m.value,m.aura,m.on,m.line=nil,nil,nil,nil end
function m:OnEnable()
    reset()
    self.level=0
    for e,fn in pairs({PLAYER_CAREER_RESOURCE_UPDATED="Changed",PLAYER_PET_UPDATED="Changed",PLAYER_PET_HEALTH_UPDATED="Changed",
        PLAYER_EFFECTS_UPDATED="Auras",PLAYER_ABILITIES_LIST_UPDATED="Learned",LOADING_END="Learned"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,fn) end
    end
    WindowSetAlpha(self.window,0);WindowSetFontAlpha(self.window,0)
end
function m:OnDisable() self.stances=nil end
function m:Learned() self.stances=nil;reset();self:Refresh() end
function m:Changed() self:Refresh() end
function m:Auras() if self.def and self.def.kind=="aura" then self:Refresh() end end
-- Your own standing effect that comes from one of your own abilities. Real
-- stances first, then anything that lasts until you change it.
local function standing()
    if not m.stances then
        m.stances={}
        for _,a in pairs(Player and Player.GetAbilityTable and Player.GetAbilityTable(GameData.AbilityType and GameData.AbilityType.STANDARD) or {}) do
            if a.id then m.stances[a.id]=(a.stanceOrder or 0)>0 and 2 or 1 end
        end
    end
    local best,rank=nil,0
    for _,e in pairs(G.effects(GameData.BuffTargetType.SELF).list) do
        local r=e.castByPlayer and m.stances[e.abilityId] or 0
        if r==1 and not e.permanentUntilDispelled then r=0 end
        if r>rank or r==rank and r>0 and (e.abilityId or 0)<best.id then best,rank={id=e.abilityId or 0,name=G.clean(e.name or L""),icon=e.iconNum},r end
    end
    return best
end
local function value(d)
    if d.kind=="pet" then
        local p=GameData.Player.Pet
        if not p or not p.name or p.name==L"" then return nil end
        return G.clamp(math.floor((p.healthPercent or 0)+.5),0,100)
    end
    if d.kind=="aura" then return 0 end
    local v=GetCareerResource and GetCareerResource(GameData.BuffTargetType.SELF) or 0
    if d.kind=="two" and v>d.max then v=d.max-v end
    return v
end
function m:Refresh()
    local line=GameData.Player.career and GameData.Player.career.line
    if self.line~=line then
        self.line,self.value,self.aura=line,nil,nil
        self.def=mine(line)
        if self.def then lay(self.window,self.def) end
    end
    local d=self.def
    local v=d and value(d)
    local fight=GameData.Player.inCombat==true
    local aura=d and d.kind=="aura" and standing() or nil
    local on=v~=nil
    if on and d.kind=="aura" then on=aura~=nil and (fight or not self.db.quiet)
    elseif on and self.db.quiet then
        if d.kind=="pet" then on=fight or v<100 else on=v~=0 end
    end
    if on and (v~=self.value or (aura and aura.id)~=self.aura) then
        self.value,self.aura=v,aura and aura.id
        paint(self.window,d,v,aura)
    end
    if on~=self.on then
        self.on=on
        if on and not WindowGetShowing(self.window) then WindowSetShowing(self.window,true) end
    end
end
-- Fades in fast and out slowly. Between fades this returns at once.
function m:Tick(dt)
    local fight=GameData.Player.inCombat==true
    if fight~=self.fight then self.fight=fight;self:Refresh() end
    local want=self.on and 1 or 0
    if self.level==want and self.dim==(self.fadeAlpha or 1) then return end
    self.level=want>self.level and math.min(1,self.level+dt/.12) or want<self.level and math.max(0,self.level-dt/.4) or want
    self.dim=self.fadeAlpha or 1
    WindowSetAlpha(self.window,self.level*self.dim);WindowSetFontAlpha(self.window,self.level*self.dim)
    if self.level==0 and WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end
end
-- Pet classes keep the game's window, because it holds their command buttons.
function G.powerStock()
    local d=m.def
    return m.active and d~=nil and d.kind~="pet"
end
G:Register(m)

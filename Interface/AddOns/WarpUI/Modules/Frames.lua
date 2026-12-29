local G=WarpUI
local S,K=G.styles,G.classic
local F,H,M="selffriendlytarget","selfhostiletarget","mouseovertarget"
-- Friend or enemy, readable at a glance: bar and name in one color each.
local side={foe={244,63,60},friend={64,196,120},foeName={255,150,140},friendName={170,238,192}}
local function tint(m,c,hp,hostile)
    local mode=m.db.colorMode
    if mode=="side" then return hostile and side.foe or side.friend end
    if mode=="health" then return G.health(hp) end
    if mode=="custom" then return G.tone(m.db.color) end
    return c
end
-- Work out sizes once per settings change. Drawing only reads the result.
-- The Classic style has sizes of its own, so both styles keep what you set.
local function classicSize(m)
    local d,small=m.db,m.world
    local up,k=K.up(),K.get("ring")/100
    local g={classic=true,len=d.cW,h=d.cH}
    if small then
        g.r=14*k
        g.badge=2*g.r
        g.row=18+up
        g.cx,g.cy=g.r+2,math.max(g.r+2,g.row+g.h/2-2)
        g.y=math.max(g.row,g.cy+2-g.h/2)
        g.x=g.cx+g.r*.94
        g.hpW=d.detail and 46+2*up or 0
        m.width=g.x+g.len+(g.hpW>0 and g.hpW+4 or 4)
        m.height=math.max(g.cy+g.r+2,g.y+g.h+4+(d.title and 15+up or 0))
    else
        local lv=K.get("level")
        g.r=27*k
        g.badge=2*g.r
        g.ap=m.key=="Player" and K.get("power") or 0
        g.total=g.h+(g.ap>0 and g.ap+3 or 0)
        g.onBar=K.get("place")=="bar"
        g.row=(d.showName or d.hpText~="off" and not g.onBar) and 22+up or 0
        g.hp=d.hpText~="off" and ((d.hpText=="both" or d.hpText=="full") and 104+2*up or 54+2*up) or 0
        local edge=math.max(g.r+3,lv and 22.6*k+10 or 0)
        g.cx,g.cy=edge,math.max(edge,g.row+1+g.total/2)
        g.y=g.cy+1-g.total/2
        g.x=g.cx+g.r*.88
        m.width=g.x+g.len+3
        m.height=math.max(g.cy+g.r+3,g.y+g.total+4+((K.get("line") or m.key=="Player" and d.apText~="off") and 18+up or 0))
    end
    m.geo=g
end
local function align(n,how) if LabelSetTextAlign then LabelSetTextAlign(n,how) end end
-- Numbers in the middle of the health bar instead of above it.
local function onBar(w,x,middle,wide)
    local size=14+K.up()
    G.box(w,"HP",x,middle-size*.62,wide,size+6);align(w.."HP","center")
end
-- Action points as a number, under the right end of the bar.
local function powerText(m,w,x,y,wide)
    if m.key~="Player" then return end
    local on=m.db.apText~="off"
    if on and not DoesWindowExist(w.."APText") then G.create(w.."APText","G26Number",w);align(w.."APText","rightcenter") end
    if DoesWindowExist(w.."APText") then WindowSetShowing(w.."APText",on) end
    if on then G.box(w,"APText",x,y,wide,18+K.up()) end
end
local function classicArrange(m,w)
    local g,d=m.geo,m.db
    local up=K.up()
    WindowSetDimensions(w,m.width,m.height)
    for _,k in ipairs({"Badge","Track","Mark","APTrack"}) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,false) end end
    m.fills=m.fills or {}
    m.dressed=m.dressed or {}
    m.dressed[w]=true
    if m.world then
        m.fills[w]=K.bar(w,{x=g.x,y=g.y,len=g.len,h=g.h})
        K.ring(w,g.cx,g.cy,g.r)
        G.box(w,"Name",g.cx+g.r+4,g.y-23-up,g.len+20,20+up)
        G.box(w,"HP",g.x+g.len+4,g.y+g.h/2-11,g.hpW,22);align(w.."HP","leftcenter")
        if not DoesWindowExist(w.."Title") then CreateWindowFromTemplate(w.."Title","G7TextL",w) end
        G.box(w,"Title",g.cx+g.r+4,g.y+g.h+3,g.len+60,18)
        return
    end
    local mirror=m.key=="Hostile"
    local function X(x,wide) return mirror and m.width-x-wide or x end
    m.fills[w]=K.bar(w,{x=X(g.x,g.len),y=g.y,len=g.len,h=g.h,ap=g.ap,mirror=mirror})
    local cx=X(g.cx,0)
    K.ring(w,cx,g.cy,g.r)
    K.portrait(w,"G26Face",cx,g.cy,g.r,m.key=="Player" and K.get("face")=="portrait")
    local from=g.cx+g.r+7
    local wide=g.x+g.len-from-(g.onBar and 0 or g.hp)
    G.show(w.."Name",d.showName);G.show(w.."HP",g.hp>0)
    G.box(w,"Name",X(from,wide),g.y-g.row-2,wide,g.row);align(w.."Name",mirror and "rightcenter" or "leftcenter")
    G.box(w,"HP",X(g.x+g.len-g.hp-2,g.hp),g.y-g.row,g.hp,g.row);align(w.."HP",mirror and "leftcenter" or "rightcenter")
    if g.onBar then onBar(w,X(g.x,g.len),g.y+g.h/2,g.len) end
    local far=g.x+g.len-from
    powerText(m,w,X(from,far),g.y+g.total+3,far)
    G.box(w,"Class",X(from,far),g.y+g.total+3,far,18+up);align(w.."Class",mirror and "rightcenter" or "leftcenter")
    G.show(w.."Class",K.get("line"))
    local s=g.r/27*22.6
    local bx,by=X(g.cx-s,0),g.cy-s
    if K.get("level") then
        if not DoesWindowExist(w.."KLevel") then G.create(w.."KLevel","G26Badge",w);G.create(w.."KNumber","G26Number",w) end
        WindowSetShowing(w.."KLevel",true);WindowSetShowing(w.."KNumber",true)
        G.box(w,"KLevel",bx-12.2,by-12.2,24.4,24.4)
        G.box(w,"KNumber",bx-14,by-7.5-up/2,28,18+up)
        G.image(w.."KLevel",mirror and "G26LevelE" or "G26LevelF",64)
    else for _,k in ipairs({"KLevel","KNumber"}) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,false) end end end
    if m.key=="Player" and K.get("morale") then
        if not DoesWindowExist(w.."KOrb") then G.create(w.."KOrb","G26Orb",w) end
        WindowSetShowing(w.."KOrb",true)
        local o=g.r/27
        G.box(w,"KOrb",cx+24.6*o-9,g.cy+21.5*o-9,18,18)
    elseif DoesWindowExist(w.."KOrb") then WindowSetShowing(w.."KOrb",false) end
end
local function clean(m,w)
    if not (m.dressed and m.dressed[w]) then return end
    m.dressed[w]=nil
    K.hide(w)
    WindowSetShowing(w.."Badge",true);WindowSetShowing(w.."Track",true)
    DynamicImageSetTexture(w.."Life","G13Bar",0,0);DynamicImageSetTextureDimensions(w.."Life",64,16)
    align(w.."Name","leftcenter");align(w.."HP","rightcenter")
    if not m.world then
        DynamicImageSetTexture(w.."AP","G13Bar",0,0);DynamicImageSetTextureDimensions(w.."AP",64,16)
        align(w.."Class","leftcenter");WindowSetShowing(w.."Class",true)
    end
end
local function measure(m)
    if K.on() then classicSize(m);return end
    local d,small=m.db,m.world
    local g={}
    local up=K.up()
    local badge=d.badge>0 and d.badge or 0
    g.badge,g.x=badge,badge>0 and badge+2 or 0
    g.pad=small and 2 or 3
    g.bar,g.barH=d.barW,d.barH
    g.track=g.bar+g.pad*2
    g.hp=d.hpText~="off" and ((d.hpText=="both" or d.hpText=="full") and 104+2*up or 54+2*up) or 0
    if small then
        g.rowH=24+up
        g.trackY=g.rowH
        g.hpW=m.db.detail and 48+2*up or 0
        m.width=g.x+g.track+(g.hpW>0 and g.hpW or 14)
        m.height=math.max(badge,g.trackY+g.barH+7+(d.title and 13 or 0))
    else
        g.rowH=(d.showName or g.hp>0 and K.get("place")~="bar") and 22+up or 0
        g.trackY=g.rowH
        local extra=m.key=="Player" and d.apH>0 and math.max(0,d.apH-2) or 0
        g.classY=g.trackY+g.barH+6+extra
        m.width=g.x+g.track
        g.onBar=K.get("place")=="bar"
        local low=d.detail or m.key=="Player" and d.apText~="off"
        m.height=math.max(badge,low and g.classY+16+up or g.classY)
    end
    m.geo=g
end
local function arrange(m,w)
    if m.geo.classic then classicArrange(m,w);return end
    clean(m,w)
    local g,d=m.geo,m.db
    WindowSetDimensions(w,m.width,m.height)
    -- Whole pixels, so the dark edge is even around every bar.
    local e=G.line(w,1)
    local pad=e
    local tx,ty,tw,bh=G.snap(w,g.x),G.snap(w,g.trackY),G.snap(w,g.track),G.line(w,g.barH)
    m.fills=m.fills or {}
    local f={bar=tw-2*pad,barH=bh}
    m.fills[w]=f
    G.show(w.."Badge",g.badge>0)
    G.box(w,"Badge",0,0,g.badge,g.badge)
    G.box(w,"Track",tx,ty,tw,bh+2*e)
    WindowSetAlpha(w.."Track",d.bg/100)
    G.box(w,"Life",tx+pad,ty+e,f.bar,bh)
    if m.world then
        G.box(w,"Name",g.x,-1,g.track+20,g.rowH)
        G.box(w,"HP",g.x+g.track,g.trackY-5,48,22)
        G.box(w,"Mark",g.x+g.track+14,4,12,13)
        if not DoesWindowExist(w.."Title") then CreateWindowFromTemplate(w.."Title","G7TextL",w) end
        G.box(w,"Title",g.x,g.trackY+g.barH+4,g.track+60,18)
        return
    end
    G.show(w.."Name",d.showName)
    G.show(w.."HP",g.hp>0)
    G.box(w,"Name",g.x,-1,g.track-(g.onBar and 0 or g.hp)-2,g.rowH+2)
    G.box(w,"HP",g.x+g.track-g.hp,0,g.hp,g.rowH);align(w.."HP","rightcenter")
    if g.onBar then onBar(w,tx,ty+e+bh/2,tw) end
    G.box(w,"Mark",g.x+g.track+2,g.trackY-1,12,13)
    local ap=m.key=="Player" and d.apH or 0
    local l=G.line(w,1)
    f.ap=G.line(w,ap)
    G.box(w,"APTrack",tx,ty+bh+e,tw,f.ap+2*l)
    G.box(w,"AP",tx+pad,ty+bh+e+l,f.bar,f.ap)
    powerText(m,w,g.x,g.classY,g.track-2)
    G.box(w,"Class",g.x+1,g.classY,g.track-3,18+K.up())
end
-- What stands in for the health of a big frame.
local function words(m,hp,value)
    local mode=m.db.hpText
    if value and (mode=="value" or mode=="both" or mode=="full") then
        if K.quiet(hp) and mode~="full" then return mode=="value" and G.count(value) or "" end
        if mode=="value" then return G.count(value) end
        if mode=="full" then return G.count(value).." / "..G.count(m.most or value) end
        return G.count(value)..string.format("   %d%%",math.floor(hp*100+.5))
    end
    return K.percent(mode,hp)
end
-- On top of a color the quiet gray would be hard to read.
local function bright(g,w,hp) if g.onBar and (hp<=0 or hp>=.25) then LabelSetTextColor(w.."HP",255,252,244) end end
local function power(m,w,ap)
    local how=m.db.apText
    if m.key~="Player" or how=="off" then return end
    K.text(w.."APText",how=="value" and tostring(m.points or 0) or string.format("%d%%",math.floor((ap or 0)*100+.5)),13+K.numbers(),K.number)
end
local function classicDraw(m,w,name,c,hp,lv,career,ap,hostile,small,value)
    local g,d,f=m.geo,m.db,m.fills[w]
    K.emblem(w,c,small)
    if small or d.showName then K.text(w.."Name",G.clean(name),(small and 16 or 18)+K.names(),d.nameColor and c or hostile and K.rose or K.cream) end
    K.fill(w,f,hp,K.color(c,hp,hostile))
    if small then
        WindowSetShowing(w.."HP",d.detail)
        if d.detail then K.health(w.."HP",K.percent(d.hpText,hp),hp) end
        G.text(w.."Title",value or "",14,G.muted)
        return
    end
    if g.hp>0 then K.health(w.."HP",words(m,hp,value),hp);bright(g,w,hp) end
    power(m,w,ap)
    if K.get("level") then
        local shown=(tonumber(lv) or 0)>0
        WindowSetShowing(w.."KLevel",shown);WindowSetShowing(w.."KNumber",shown)
        if shown then K.text(w.."KNumber",tostring(lv),12,K.cream) end
    end
    if K.get("line") then G.text(w.."Class",towstring(lv or "")..L"   "..(career or L""),14,G.muted) end
    if f.ap>0 then K.fillAP(w,f,ap or 0) end
end
local function render(m,w,name,c,hp,lv,career,ap,hostile,small,value)
    local live=not small and w==m.window
    if live then
        local last=m.lastFrame
        if last and last.name==name and last.c==c and last.hp==hp and last.lv==lv and last.value==value
            and last.career==career and last.ap==ap and WindowGetShowing(w) then return end
        last=last or {}
        last.name,last.c,last.hp,last.lv,last.career,last.ap,last.value=name,c,hp,lv,career,ap,value
        m.lastFrame=last
    end
    local g,d,f=m.geo,m.db,m.fills[w]
    if g.classic then classicDraw(m,w,name,c,hp,lv,career,ap,hostile,small,value);WindowSetShowing(w,true);return end
    if g.badge>0 then G.image(w.."Badge",c.diamond,128) end
    local color=tint(m,c,hp,hostile)
    if small or d.showName then G.text(w.."Name",G.clean(name),20+K.names(),d.nameColor and c or d.colorMode=="side" and (hostile and side.foeName or side.friendName) or nil) end
    G.fill(w.."Life",hp,f.bar,f.barH,color)
    WindowSetShowing(w.."Mark",hostile and d.mark~=false)
    if small then
        WindowSetShowing(w.."HP",d.detail)
        if d.detail then G.healthText(w.."HP",K.percent(d.hpText,hp),hp,K.numbers()) end
        G.text(w.."Title",value or "",14,G.muted)
    else
        if g.hp>0 then
            G.healthText(w.."HP",words(m,hp,value),hp,K.numbers())
            bright(g,w,hp)
        end
        power(m,w,ap)
        local line=d.detail and (towstring(lv or "")..L"   "..(career or L"")) or L""
        G.text(w.."Class",line,14,G.muted)
        local shown=ap~=nil and d.apH>0
        WindowSetShowing(w.."APTrack",shown)
        if shown then G.fill(w.."AP",ap,f.bar,f.ap,G.tone(d.apColor)) else WindowSetShowing(w.."AP",false) end
    end
    WindowSetShowing(w,true)
end
local modes={{"class","Class color"},{"health","Green to red"},{"custom","My color"}}
local function barOptions(m,big)
    local o={}
    o[#o+1]=G.step("cW","Bar width","Layout",big and 100 or 70,big and 420 or 260,10,big and 180 or 120," px")
    o[#o+1]=G.step("cH","Bar height","Layout",big and 6 or 4,34,1,big and 12 or 6," px")
    o[#o+1]=G.step("barW","Bar width","Layout",big and 100 or 70,big and 420 or 260,10,big and 180 or 122," px")
    o[#o+1]=G.step("barH","Bar height","Layout",3,30,1,big and 8 or 7," px")
    o[#o+1]=G.step("badge","Class icon size","Layout",0,84,4,big and 52 or 42," px")
    if big then
        o[#o+1]=G.flag("showName","Name","Text",true)
        o[#o+1]=m.key=="Player" and G.choice("hpText","Health number","Text","percent",{"percent","Percent"},{"value","Amount"},{"both","Amount and percent"},{"full","Amount / maximum"},{"missing","What is missing"},{"off","Off"})
            or G.choice("hpText","Health number","Text","percent",{"percent","Percent"},{"missing","What is missing"},{"off","Off"})
    end
    if not big then o[#o+1]=G.choice("hpText","The number shows","Text","percent",{"percent","Percent"},{"missing","What is missing"}) end
    o[#o+1]=G.flag("detail",m.detailText or "Level and class","Text",true)
    o[#o+1]=G.flag("nameColor","Name in class color","Text",false)
    if big then o[#o+1]=G.choice("colorMode","Health color","Colors","class",unpack(modes))
    else o[#o+1]=G.choice("colorMode","Health color","Colors","side",{"side","Green and red"},unpack(modes)) end
    o[#o+1]=G.color("color","My color","Colors",7)
    o[#o+1]=G.step("bg","Darkness behind the bar","Colors",0,100,10,100,"%")
    return o
end
local function sample(m,w)
    m:Measure()
    arrange(m,w)
    local player=m.key=="Player"
    local hostile=m.key=="Hostile"
    local small=m.world
    if player then m.most,m.points=7264,205 end
    local line=GameData.CareerLine
    local c=player and line.WHITE_LION or hostile and line.CHOSEN or line.ARCHMAGE
    render(m,w,player and L"Cuhye" or hostile and L"Varkhul" or L"Darla",
        S.style(c),player and 1 or hostile and .62 or .86,player and 4 or 10,
        player and L"White Lion" or hostile and L"Chosen" or L"Archmage",player and .82 or nil,hostile,small,player and 7264 or small and m.db.title and L"Very Special Dye Vendor" or nil)
end
-- Four quarters, one for every morale rank you can use.
local function showOrb(w,level)
    if DoesWindowExist(w.."KOrb") then G.image(w.."KOrb","G26Orb"..G.clamp(math.floor(tonumber(level) or 0),0,4),32) end
end
local player=G:NewModule("Player")
player.title,player.description,player.icon="Player frame","Your health, action points and career.","Character"
player.template,player.x,player.y="G5Unit",.19,.22
player.Preview,player.Measure,player.family=function(m,w) sample(m,w);if m.geo.classic then showOrb(w,2) end end,measure,"unit"
player.options=barOptions(player,true)
table.insert(player.options,6,G.step("apH","Action point bar height","Layout",0,14,1,2," px"))
player.options[#player.options+1]=G.choice("apText","Action point number","Text","off",{"off","Off"},{"value","Points"},{"percent","Percent"})
player.options[#player.options+1]=G.color("apColor","Action point color","Colors",9)
function WarpUI.TargetSelf()
    if player.active then BroadcastEvent(SystemData.Events.TARGET_SELF) end
end
function player:Initialize()
    G.create(self.window,self.template)
    WindowRegisterCoreEventHandler(self.window,"OnLButtonDown","WarpUI.TargetSelf")
    WindowRegisterCoreEventHandler(self.window,"OnRButtonUp","WarpUI.unitMenu")
end
function player:Rank(_,level) showOrb(self.window,level) end
function player:OnEnable()
    arrange(self,self.window)
    if K.on() and K.get("morale") then
        showOrb(self.window,GetPlayerMoraleLevel and GetPlayerMoraleLevel() or 0)
        if SystemData.Events.PLAYER_MORALE_UPDATED then self:RegisterEvent("PLAYER_MORALE_UPDATED","Rank") end
    end
    WindowSetHandleInput(self.window,true)
    for _,event in ipairs({"LOADING_END","PLAYER_CUR_HIT_POINTS_UPDATED","PLAYER_MAX_HIT_POINTS_UPDATED","PLAYER_CUR_ACTION_POINTS_UPDATED","PLAYER_MAX_ACTION_POINTS_UPDATED","PLAYER_CAREER_RANK_UPDATED"}) do self:RegisterEvent(event) end
end
function player:Refresh()
    local p=GameData.Player
    if G.vitalsOnly() then WindowSetShowing(self.window,false);return end
    if not p or not p.career or not p.hitPoints or not p.actionPoints then WindowSetShowing(self.window,false);return end
    local h,a,c=p.hitPoints,p.actionPoints,p.career
    self.most,self.points=h.maximum,a.current
    render(self,self.window,p.name or L"",S.style(c.line),G.ratio(h.current,h.maximum),p.level,
        c.line==GameData.CareerLine.KNIGHT and L"KOTS" or c.name,G.ratio(a.current,a.maximum),false,false,h.current)
end
player.interval,player.Tick=.5,player.Refresh
G:Register(player)

-- Health and energy under your character. The camera keeps you centred, so a
-- fixed spot works and nothing has to follow you every frame.
local vitals=G:NewModule("Vitals")
vitals.title,vitals.description,vitals.icon="Health under you","A small meter under your character.","Friend"
vitals.template,vitals.x,vitals.y="G7Vitals",.5,.62
vitals.options={G.step("barW","Bar width","Layout",60,360,10,160," px"),G.step("barH","Health height","Layout",2,24,1,7," px"),
    G.step("apH","Action point height","Layout",0,16,1,3," px"),
    G.flag("replace","Hide your player frame and plate","Show",true),G.flag("quiet","Hide when full and out of combat","Show",true),
    G.choice("hpText","Health number","Show","hurt",{"hurt","When hurt"},{"always","Always"},{"off","Off"}),
    G.choice("colorMode","Health color","Colors","class",unpack(modes)),G.color("color","My color","Colors",7),G.color("apColor","Action point color","Colors",9)}
function G.vitalsOnly() return vitals.active and vitals.db.replace end
function vitals:Measure()
    local d=self.db
    self.width,self.height=d.barW+6,d.barH+4+(d.apH>0 and d.apH+2 or 0)+(d.hpText~="off" and 18 or 0)
end
local function lay(m,w)
    local d,e=m.db,G.line(w,1)
    local wide,tall=G.snap(w,d.barW+6),G.line(w,d.barH)
    local ap,l=G.line(w,d.apH),G.line(w,1)
    WindowSetDimensions(w,m.width,m.height)
    G.box(w,"Track",0,0,wide,tall+2*e)
    G.box(w,"Life",e,e,wide-2*e,tall)
    G.box(w,"APTrack",0,tall+e+l,wide,ap+2*l)
    G.box(w,"AP",e,tall+e+2*l,wide-2*e,ap)
    G.box(w,"HP",0,tall+2*e+(d.apH>0 and ap+2*l or 0)+1,wide,18)
    WindowSetShowing(w.."APTrack",d.apH>0)
    m.fills=m.fills or {}
    m.fills[w]={wide-2*e,tall,ap}
end
local function meter(m,w,hp,ap,c)
    local d,f=m.db,m.fills[w]
    G.fill(w.."Life",hp,f[1],f[2],tint(m,c,hp))
    if d.apH>0 then G.fill(w.."AP",ap,f[1],f[3],G.tone(d.apColor)) else WindowSetShowing(w.."AP",false) end
    G.healthText(w.."HP",(d.hpText=="always" or d.hpText=="hurt" and hp<1) and string.format("%d%%",math.floor(hp*100+.5)) or "",hp)
end
function vitals:Preview(w) self:Measure();lay(self,w);meter(self,w,.72,.55,S.style(GameData.CareerLine.WHITE_LION));WindowSetShowing(w,true) end
local function others() for _,k in ipairs({"Player","Plates"}) do local m=G.modules[k];if m and m.active then G.call(m,"Refresh") end end end
function vitals:OnEnable()
    lay(self,self.window)
    self.on,self.hp,self.ap,self.line=nil,nil,nil,nil
    for _,e in ipairs({"LOADING_END","PLAYER_CUR_HIT_POINTS_UPDATED","PLAYER_MAX_HIT_POINTS_UPDATED","PLAYER_CUR_ACTION_POINTS_UPDATED","PLAYER_MAX_ACTION_POINTS_UPDATED"}) do self:RegisterEvent(e) end
    others()
end
function vitals:OnDisable() others() end
function vitals:Refresh()
    local p=GameData.Player
    local h,a,c=p.hitPoints,p.actionPoints,p.career
    local ready=h and a and c
    local hp,ap=ready and G.ratio(h.current,h.maximum) or 0,ready and G.ratio(a.current,a.maximum) or 0
    local on=ready and (not self.db.quiet or p.inCombat or hp<1 or ap<1) and true or false
    if self.on~=on or WindowGetShowing(self.window)~=on then self.on=on;WindowSetShowing(self.window,on) end
    if not on or (self.hp==hp and self.ap==ap and self.line==c.line) then return end
    self.hp,self.ap,self.line=hp,ap,c.line
    meter(self,self.window,hp,ap,S.style(c.line))
end
vitals.interval,vitals.Tick=.5,vitals.Refresh
G:Register(vitals)

-- What an NPC does, such as "Dye Vendor". Players have a career instead.
local function npcTitle(unit)
    local types,kind=SystemData.TargetObjectType,TargetInfo:UnitType(unit)
    if not TargetInfo.UnitNPCTitle or (kind~=types.ALLY_NON_PLAYER and kind~=types.ENEMY_NON_PLAYER) then return end
    local title=TargetInfo:UnitNPCTitle(unit)
    if title and title~=0 and title~=L"" then return G.clean(title) end
end
local function drawTarget(m,w,unit)
    local name=TargetInfo:UnitName(unit)
    local id=TargetInfo:UnitCareer(unit)
    local hp=G.clamp((TargetInfo:UnitHealth(unit) or 0)/100,0,1)
    if not name or name==L"" or TargetInfo:UnitType(unit)==SystemData.TargetObjectType.NONE then
        if WindowGetShowing(w) then WindowSetShowing(w,false) end
        return
    end
    render(m,w,name,S.targetStyle(id,unit),hp,TargetInfo:UnitLevel(unit),
        id==GameData.CareerLine.KNIGHT and L"KOTS" or npcTitle(unit) or G.clean(TargetInfo:UnitCareerName(unit)),nil,unit==H,m.world)
end
local function watch(self)
    self:RegisterEvent("PLAYER_TARGET_UPDATED","Changed")
    self:RegisterEvent("LOADING_END")
end
local function changed(self,unit)
    -- Mouseover changes share this event. They never affect these frames.
    if unit=="mouseovertarget" then return end
    self:Refresh()
end
-- The stock target window normally plays these. Take over while it is off.
local heard={}
function G.targetSound()
    local count,moved=0,false
    for _,unit in ipairs({F,H}) do
        local id=TargetInfo:UnitEntityId(unit) or 0
        if id~=0 then count=count+1 end
        if (heard[unit] or 0)~=id then moved=true;heard[unit]=id end
    end
    local before=heard.count or 0
    heard.count=count
    if moved and G.targetsReplaced and Sound and Sound.Play then
        Sound.Play(count<before and Sound.TARGET_DESELECT or Sound.TARGET_SELECT)
    end
end
local function addTarget(key,title,unit,x,icon)
    local m=G:NewModule(key)
    m.title,m.description,m.icon=title,"Class colors for players. Green or red for NPCs.",icon
    m.template,m.x,m.y="G5Unit",x,.72
    m.unit,m.Changed=unit,changed
    m.Preview,m.Measure,m.family,m.interval=sample,measure,"unit",.5
    m.options=barOptions(m,true)
    if unit==H then m.options[#m.options+1]=G.flag("mark","Red mark on enemies","Layout",true) end
    function m:Initialize()
        G.create(self.window,self.template)
        if unit==F then WindowRegisterCoreEventHandler(self.window,"OnRButtonUp","WarpUI.unitMenu") end
    end
    function m:OnEnable()
        arrange(self,self.window)
        if unit==F then WindowSetHandleInput(self.window,self.db.menu) end
        watch(self)
    end
    if unit==F then m.options[#m.options+1]=G.flag("menu","Right-click menu","Layout",true) end
    function m:Refresh()
        G.readTargets()
        drawTarget(self,self.window,unit)
    end
    m.Tick=m.Refresh
    G:Register(m)
end
addTarget("Friendly","Friendly target",F,.33,"Friend")
addTarget("Hostile","Enemy target",H,.67,"Enemy")
function G.modules.Hostile:Changed(unit)
    if unit=="mouseovertarget" then return end
    self:Refresh()
    G.targetSound()
end

local plates=G:NewModule("Plates")
plates.title,plates.description,plates.icon="Nameplates","Names and health bars over players and monsters.","OpenParty"
plates.world,plates.template,plates.width,plates.height=true,"G5Plate",218,42
function plates:Changed(unit)
    if G.crowd then G.crowd.see(unit) end
    if unit~=M or self.db.hover then self:Refresh() end
end
function plates:Found() G.crowd.found() end
plates.Preview,plates.Measure,plates.detailText=sample,measure,"Health number"
plates.options=barOptions(plates,false)
for _,o in ipairs({G.step("offset","Height (+ is lower)","Layout",-160,200,5,0," px"),G.flag("friendly","On your friendly target","Show",true),
    G.flag("hostile","On your enemy target","Show",true),
    G.choice("ally","Friendly players","Players","full",{"full","Plate on target"},{"name","Names only"}),
    G.choice("foes","Enemy players","Players","all",{"all","Everyone"},{"target","Target only"}),
    G.choice("nameFont","Names over everyone","Players","game",{"small","Clean, small"},{"medium","Clean, medium"},{"large","Clean, large"},{"game","The game's font"}),G.flag("guild","Guild names","Players",true),G.flag("lookup","Look up unknown guilds","Players",true),G.flag("showSelf","Yourself when targeted","Show",false),G.flag("hover","Class icon on enemies you point at","Show",false),G.step("lift","Class icon height","Layout",0,160,5,45," px"),
    G.flag("title","NPC title under the bar","Show",true),G.flag("edges","Arrow to a target off screen","Show",true),G.flag("mark","Red mark on enemies","Show",true),
    G.choice("gameBars","The game's own health bars","Show","target",{"target","Hide on target"},{"all","Hide except enemies"},{"keep","Leave alone"})}) do plates.options[#plates.options+1]=o end
function plates:OnEnable()
    for _,p in ipairs(self.nodes) do
        arrange(self,p.w);arrange(self,p.edge)
        p.scale,p.en,p.ec,p.es,p.ex,p.compact=nil,nil,nil,nil,nil,nil
    end
    watch(self)
    self:RegisterEvent("LOADING_END","Loaded")
    if G.crowd then G.crowd.start(self) end
end
-- Projected positions stop updating offscreen. Remember only a witnessed
-- edge crossing. Never infer a bearing from a hidden world pin.
local function unpin(p)
    if p.side then
        WindowSetShowing(p.edge,false)
        WindowSetShowing(p.w,true)
    end
    p.side,p.ex,p.ey,p.sx,p.sy,p.back=nil,nil,nil,nil,nil,nil
end
local function dock(m,p,rw,rh,x,y,side,other)
    local s=G.scale(m)
    local sw,sh=m.width*s,m.height*s
    local right,bottom=rw-sw-28,rh-sh-78
    if right<28 or bottom<28 then unpin(p);return end
    local left=G.clamp(x-sw/2,28,right)
    local top=G.clamp(y-sh/2,28,bottom)
    if side=="left" then left=28 elseif side=="right" then left=right
    elseif side=="up" then top=28 else top=bottom end
    if other and other.side and math.abs(other.ex-left)<sw+6 and math.abs(other.ey-top)<sh+8 then
        local step=sh+10
        top=other.ey+step<=bottom and other.ey+step or other.ey-step
    end
    left,top=math.floor(left),math.floor(top)
    local w=p.edge
    local scale=G.baseScale()*s
    if not p.side then WindowSetShowing(p.w,false) end
    if p.es~=scale then WindowSetScale(w,scale);arrange(m,w);p.es,p.en=scale,nil end
    if p.ex~=left or p.ey~=top then
        G.anchor(w,"topleft","Root","topleft",left,top)
        p.ex,p.ey=left,top
    end
    if p.side~=side or p.ec~=p.style then
        local horizontal=side=="left" or side=="right"
        for i=1,7 do
            local a=w.."Arrow"..i
            local span=16-2*i
            local ax=horizontal and (side=="left" and -4-i*2 or m.width+2+i*2) or math.floor(m.width/2)-span/2
            local ay=horizontal and math.floor(m.height/2)-span/2 or (side=="up" and -4-i*2 or m.height+2+i*2)
            WindowSetDimensions(a,horizontal and 2 or span,horizontal and span or 2)
            G.anchor(a,"topleft",w,"topleft",ax,ay)
            WindowSetTintColor(a,p.style[1],p.style[2],p.style[3])
        end
        p.ec=p.style
    end
    if not p.side or p.en~=p.name or p.ehp~=p.hp or p.est~=p.style or p.ef~=p.font or p.ed~=p.detail or p.et~=p.title then
        render(m,w,p.name,p.style,p.hp,nil,nil,nil,p.unit==H,true,p.title)
        p.en,p.ehp,p.est,p.ef,p.ed,p.et=p.name,p.hp,p.style,p.font,p.detail,p.title
    end
    p.side=side
end
local function project(m,p,other,dt)
    if not p.id then return end
    if not m.db.edges then unpin(p);return end
    local rw,rh=WindowGetDimensions("Root")
    if not rw or not rh or rw<1 or rh<1 then return end
    if WindowGetShowing(p.anchor) then
        local x,y=WindowGetScreenPosition(p.anchor)
        if x and y and not (x==0 and y==0) then
            local sw,sh
            if GetScreenResolution then sw,sh=GetScreenResolution() end
            if sw and sh and sw>0 and sh>0 then x,y=x*rw/sw,y*rh/sh
            else x,y=x/G.baseScale(),y/G.baseScale() end
            local s=G.scale(m)
            local cx,cy=x,y+m.db.offset*s
            local side
            local hw,hh=m.width/2*s,m.height/2*s
            if cx<hw then side="left" elseif cx>rw-hw then side="right"
            elseif cy<hh then side="up" elseif cy>rh-hh or y>rh-14 then side="down" end
            if side then
                p.sx,p.sy,p.back=cx,cy,nil
                dock(m,p,rw,rh,cx,cy,side,other)
                return
            elseif p.side then
                local margin=math.min(cx-hw,rw-cx-hw,cy-hh,rh-cy-hh,rh-y-14)
                if margin>10 then p.back=(p.back or 0)+dt else p.back=nil end
                if (p.back or 0)>=.10 then unpin(p);return end
            end
        end
    else p.back=nil end
    if p.side then dock(m,p,rw,rh,p.sx,p.sy,p.side,other) end
end
local function detach(p)
    unpin(p)
    if not p.id then return end
    WindowSetShowing(p.anchor,false)
    DetachWindowFromWorldObject(p.anchor,p.id)
    p.id,p.style,p.name,p.hp,p.detail,p.font,p.incomplete,p.hostile,p.left=nil
end

-- The game already draws a name and a bar over this player. Then a second one
-- on top only makes a mess, so the class icon goes above it instead.
local function gameDraws(kind)
    local n,t=SystemData.Settings and SystemData.Settings.Names,SystemData.TargetObjectType
    if not n then return false end
    if kind==t.ENEMY_PLAYER then return n.enemyplayers==true end
    if kind==t.ALLY_PLAYER then return n.friendlyplayers==true end
    if kind==t.ENEMY_NON_PLAYER then return n.enemynpcs==true end
    if kind==t.ALLY_NON_PLAYER then return n.friendlynpcs==true end
    return false
end
local parts={"Name","HP","Track","Life","Title","Mark"}
local function shape(m,p,compact)
    arrange(m,p.w)
    for _,k in ipairs(parts) do WindowSetShowing(p.w..k,not compact) end
    if m.geo.classic then
        for _,k in ipairs({"Track","Mark"}) do WindowSetShowing(p.w..k,false) end
        if compact then K.hide(p.w) end
        WindowSetShowing(p.w.."Badge",compact)
    end
    if compact then
        local size=math.floor(m.geo.badge*.75)
        WindowSetDimensions(p.w,size,size)
        G.box(p.w,"Badge",0,0,size,size)
    else WindowSetShowing(p.w.."Mark",p.unit==H and m.db.mark and not m.geo.classic) end
    -- Everything below is drawn again after a change of shape.
    p.style,p.name,p.hp,p.font,p.detail,p.title,p.hostile,p.bare=nil
end
-- The client controls projection and clipping after attachment.
-- Never force an attached pin visible from the health poll.
local function paint(m,p,id,name,hp,compact)
    local w=p.w
    local fresh=not p.id
    local style=S.targetStyle(TargetInfo:UnitCareer(p.unit),p.unit)
    local kind,types=TargetInfo:UnitType(p.unit),SystemData.TargetObjectType
    local hostile=p.unit==H or p.unit==M and (kind==types.ENEMY_PLAYER or kind==types.ENEMY_NON_PLAYER)
    local bySide=m.db.colorMode=="side" and not m.db.nameColor
    local font=G.profile().font
    -- Friends a little smaller, so enemies stand out in a crowd.
    local scale=G.baseScale()*G.scale(m)*(hostile and 1 or m.db.colorMode=="side" and .85 or 1)
    compact=compact and true or false
    if p.scale~=scale or p.offset~=m.db.offset or p.compact~=compact then
        if WindowGetScale(w)~=scale then WindowSetScale(w,scale);arrange(m,w);p.hp=nil end
        if p.compact~=compact or compact then shape(m,p,compact) end
        G.anchor(w,"center",p.anchor,compact and "bottom" or "center",0,m.db.offset-(compact and m.db.lift or 0))
        p.scale,p.offset,p.compact=scale,m.db.offset,compact
    end
    local classic=m.geo.classic
    if p.style~=style and m.geo.badge>0 then
        if classic and not compact then K.emblem(w,style,true) else G.image(w.."Badge",classic and K.face(style) or style.diamond,128) end
    end
    if compact then
        p.style,p.name,p.hostile=style,name,hostile
        if fresh then
            WindowSetShowing(w,true)
            AttachWindowToWorldObject(p.anchor,id)
            p.id=id
            WindowSetShowing(p.anchor,true)
        end
        return
    end
    -- The client keeps its own name over players, even when told not to for a
    -- target. It stands right where ours would, so ours steps aside.
    local bare=gameDraws(kind)
    if p.bare~=bare then p.bare=bare;WindowSetShowing(w.."Name",not bare) end
    if p.name~=name or p.font~=font or m.db.nameColor and p.style~=style or p.hostile~=hostile then
        if classic then K.text(w.."Name",G.clean(name),16+K.names(),m.db.nameColor and style or hostile and K.rose or K.cream)
        else G.text(w.."Name",G.clean(name),20+K.names(),m.db.nameColor and style or bySide and (hostile and side.foeName or side.friendName) or nil) end
    end
    if p.hp~=hp or p.font~=font then
        (classic and K.health or G.healthText)(w.."HP",K.percent(m.db.hpText,hp),hp,K.numbers())
    end
    if p.hp~=hp or p.style~=style or p.hostile~=hostile then
        if classic then K.fill(w,m.fills[w],hp,K.color(style,hp,hostile))
        else G.fill(w.."Life",hp,m.fills[w].bar,m.fills[w].barH,tint(m,style,hp,hostile)) end
    end
    if p.detail~=m.db.detail then WindowSetShowing(w.."HP",m.db.detail) end
    local title=m.db.title and npcTitle(p.unit) or G.crowd and G.crowd.guild(p.unit,name)
    if p.title~=title or p.titleFont~=font or fresh then G.text(w.."Title",title or "",14,G.muted)
    end
    p.title,p.titleFont,p.hostile=title,font,hostile
    p.style,p.name,p.hp,p.font,p.detail=style,name,hp,font,m.db.detail
    if fresh then
        WindowSetShowing(w.."Mark",hostile and m.db.mark and not classic)
        WindowSetShowing(w,true)
        AttachWindowToWorldObject(p.anchor,id)
        p.id=id
        WindowSetShowing(p.anchor,true)
    end
end
function plates:Initialize()
    self.nodes={}
    for i,unit in ipairs({F,H,M}) do
        local a=self.window..i
        local p={anchor=a,w=a.."Plate",unit=unit}
        self.nodes[i]=p
        G.create(a,"G5Pin")
        G.create(p.w,self.template,a)
        p.edge=a.."Edge"
        G.create(p.edge,"G5EdgePlate")
    end
end
plates.interval=.05
function plates:Tick(dt)
    if G.crowd then G.crowd.tick(dt) end
    if not (self.nodes[1].id or self.nodes[2].id or self.nodes[3].id or self.reattach) then return end
    self.poll=(self.poll or 0)+dt
    if self.poll>=.10 then self:Refresh(self.poll);self.poll=0 end
    project(self,self.nodes[1],nil,dt)
    project(self,self.nodes[2],self.nodes[1],dt)
end
-- Point at an enemy and the class shows, no click needed. Friends and quest
-- givers get nothing from pointing, only from a click. An enemy keeps it
-- for a moment after the mouse moves on. Not longer: the client never tells
-- when a player leaves your view, and an old plate would hang in the air.
local function hover(self,p,dt)
    local types=SystemData.TargetObjectType
    local id,kind=TargetInfo:UnitEntityId(M) or 0,TargetInfo:UnitType(M)
    local a,b=TargetInfo:UnitEntityId(F),TargetInfo:UnitEntityId(H)
    local hostile=kind==types.ENEMY_PLAYER or kind==types.ENEMY_NON_PLAYER
    -- Over the game's own plate: the class icon for players, nothing for NPCs.
    local compact=gameDraws(kind)
    if compact and (self.geo.badge<=0 or kind==types.ENEMY_NON_PLAYER) then hostile=false end
    local ok=self.db.hover and id>0 and id~=a and id~=b and id~=GameData.Player.worldObjNum and hostile
    if ok then
        local name,health=TargetInfo:UnitName(M),TargetInfo:UnitHealth(M)
        if not name or name==L"" or health==nil then ok=false
        else
            if p.id and p.id~=id then detach(p) end
            paint(self,p,id,name,G.clamp(health/100,0,1),compact)
            p.left=3
            return
        end
    end
    if not p.id then return end
    p.left=(p.left or 0)-(type(dt)=="number" and dt or 0)
    if p.left<=0 or not self.db.hover or p.id==a or p.id==b then detach(p) end
end
function plates:Loaded()
    G.barsAgain()
    self:Refresh()
end
function plates:Refresh(dt)
    self.reattach=false
    G.readTargets()
    local first
    hover(self,self.nodes[3],dt)
    for i=1,2 do
        local p=self.nodes[i]
        local id=TargetInfo:UnitEntityId(p.unit)
        if p.id and p.id~=id then detach(p) end
        -- Names only leaves friendly players to the game's own name and guild.
        local own=p.unit==F and self.db.ally=="name"
        if own then
            local t=TargetInfo:UnitType(p.unit)
            own=t==SystemData.TargetObjectType.ALLY_PLAYER or t==SystemData.TargetObjectType.SELF
        end
        if own or (p.unit==F and not self.db.friendly) or (p.unit==H and not self.db.hostile) or not id or id<=0 or id==first or ((not self.db.showSelf or G.vitalsOnly()) and id==GameData.Player.worldObjNum) then
            detach(p)
        else
            first=id
            local name=TargetInfo:UnitName(p.unit)
            local health=TargetInfo:UnitHealth(p.unit)
            local kind=TargetInfo:UnitType(p.unit)
            if not name or name==L"" or not kind or kind==SystemData.TargetObjectType.NONE or health==nil then
                self.reattach=true
                -- Only a matching, nonzero ID can keep the previous sample.
                if p.id then
                    p.incomplete=(p.incomplete or 0)+(type(dt)=="number" and dt or 0)
                    if p.incomplete>=.20 then detach(p) end
                end
            else
                p.incomplete=nil
                paint(self,p,id,name,G.clamp(health/100,0,1))
            end
        end
    end
end
function plates:OnDisable()
    for _,p in ipairs(self.nodes or {}) do detach(p) end
    if G.crowd then G.crowd.stop() end
end
G:Register(plates)

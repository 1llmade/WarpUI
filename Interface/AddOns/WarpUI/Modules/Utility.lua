local G=WarpUI
local function timeText(m,tenth)
    local total=m.total or 1.5
    if m.db.timeText=="total" then return string.format("%.1f / %.1f",math.max(0,total-tenth/10),total) end
    return string.format("%.1fs",tenth/10)
end
local K=G.classic
-- Classic: the ability in the ring, the bar with cut corners next to it.
local function ringSize(d)
    local r=d.icon and 17*K.get("ring")/100 or 0
    local x=r>0 and r*1.9+2 or 3
    local y=math.max(22+K.up(),r>0 and r+4-d.cH/2 or 0)
    return r,x,y,x+d.barW+4,math.max(y+d.cH+5,r>0 and y+d.cH/2+r or 0)
end
local function ringPlace(m,w)
    local d,up=m.db,K.up()
    local r,x,y=ringSize(d)
    WindowSetShowing(w.."Icon",false);WindowSetShowing(w.."Track",false)
    WindowSetDimensions(w,m.width,m.height)
    m.fits=m.fits or {}
    local f=K.bar(w,{x=x,y=y,len=d.barW,h=d.cH,fill="Bar"})
    f.cx,f.cy,f.r=r+2,y+d.cH/2-2,r
    m.fits[w],m.tall=f,f.barH
    if r>0 then K.ring(w,f.cx,f.cy,r) else for _,k in ipairs({"KRing","KFace"}) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,false) end end end
    local from=r>0 and f.cx+r+5 or 4
    G.box(w,"Name",from,y-22-up,x+d.barW-from-(d.detail and 88 or 0),20+up)
    G.show(w.."Time",d.detail)
    G.box(w,"Time",x+d.barW-88,y-22-up,86,20+up)
end
local function castPlace(m,w)
    local d=m.db
    if K.on() then ringPlace(m,w) return end
    if m.fits and m.fits[w] then
        m.fits[w]=nil
        K.hide(w);WindowSetShowing(w.."Track",true)
        DynamicImageSetTexture(w.."Bar","G13Bar",0,0);DynamicImageSetTextureDimensions(w.."Bar",64,16)
    end
    local x=d.icon and d.barH+31 or 0
    local size=d.barH+27
    WindowSetDimensions(w,m.width,m.height)
    G.show(w.."Icon",d.icon)
    G.box(w,"Icon",0,1,size,size)
    G.box(w,"Name",x,0,d.barW-(d.detail and 88 or 0),23)
    G.show(w.."Time",d.detail)
    G.box(w,"Time",x+d.barW-86,0,88,23)
    local e,tx,ty=G.line(w,1),G.snap(w,x),G.snap(w,24)
    m.tall=G.line(w,d.barH)
    G.box(w,"Track",tx,ty,G.snap(w,d.barW)+2*e,m.tall+2*e)
    G.box(w,"Bar",tx+e,ty+e,d.barW,m.tall)
end
local function castDraw(m,w,name,fraction,remaining,sample)
    local live=not sample and w==m.window
    local fresh=not live or m.iconDirty
    local fit=m.fits and m.fits[w]
    local round=fit and m.db.icon
    if fresh then
        local icon=w.."Icon"
        local ok,data=false,nil
        if live and m.id and m.id>0 then ok,data=pcall(GetAbilityData,m.id) end
        local done=false
        if ok and data and data.iconNum and data.iconNum>0 then
            local got,tex,x,y=pcall(GetIconData,data.iconNum)
            if got and tex then
                if round then K.icon(w,fit.cx,fit.cy,fit.r,tex,x,y) end
                DynamicImageSetTexture(icon,tex,x,y)
                DynamicImageSetTextureDimensions(icon,64,64)
                done=true
            end
        end
        if not done then G.image(icon,live and m.kind=="interaction" and "G5BackPack" or "G5Abilities",64) end
        if round then
            -- Without an ability to show, the ring has your class in it.
            local p=GameData.Player.career
            K.emblem(w,G.styles.style(p and p.line),true)
            if not done and DoesWindowExist(w.."KFace") then WindowSetShowing(w.."KFace",false) end
        end
        if live then m.iconDirty=false end
    end
    -- Only write text when its visible value changes. The options
    -- sample must not overwrite the active cast's render cache.
    local instant=live and m.kind=="instant"
    local tenth=math.floor(remaining*10+.5)
    if fresh then
        G.text(w.."Name",m.db.showName and name or L"",18)
        WindowSetShowing(w,true)
    end
    if fresh or (m.db.detail and not instant and tenth~=m.lastTenth) then
        local text=m.db.detail and (instant and "Instant" or timeText(m,tenth)) or ""
        G.text(w.."Time",text,16,G.muted)
        if live then m.lastTenth=tenth end
    end
    local frac=instant and 1 or G.clamp(m.db.drain and 1-fraction or fraction,0,1)
    local pixels=math.max(1,math.floor(frac*m.db.barW+.5))
    local shown=frac>0
    if fit then
        if fresh or m.lastWidth~=pixels or m.fillShown~=shown then
            K.fill(w,fit,frac,K.calm(G.tone(live and m.channel and m.db.channelColor or m.db.castColor)))
        end
    elseif fresh then
        G.fill(w.."Bar",frac,m.db.barW,m.tall,G.tone(live and m.channel and m.db.channelColor or m.db.castColor))
    else
        if m.lastWidth~=pixels then WindowSetDimensions(w.."Bar",pixels,m.tall) end
        if m.fillShown~=shown then WindowSetShowing(w.."Bar",shown) end
    end
    if live then m.lastWidth,m.fillShown=pixels,shown end
end
local cast=G:NewModule("Cast")
cast.title,cast.icon,cast.description="Cast bar","Abilities","Your casts, channels and timed interactions."
cast.width,cast.height,cast.y,cast.template=280,36,.68,"G5Cast"
cast.detailText="Remaining time"
cast.options={G.step("barW","Bar width","Layout",120,520,10,236," px"),G.step("barH","Bar height","Layout",3,30,1,6," px"),G.step("cH","Bar height","Layout",4,30,1,8," px"),
    G.flag("icon","Ability icon","Layout",true),G.flag("showName","Ability name","Text",true),G.flag("detail","Time","Text",true),
    G.choice("timeText","Time format","Text","left",{"left","Remaining"},{"total","Elapsed / total"}),
    G.flag("drain","Drain instead of fill","Colors",false),G.color("castColor","Cast color","Colors",1),G.color("channelColor","Channel color","Colors",9)}
function cast:Measure()
    local d=self.db
    self.width=(d.icon and d.barH+31 or 0)+d.barW+4
    self.height=d.barH+30
    if K.on() then local _;_,_,_,self.width,self.height=ringSize(d) end
end
function cast:Preview(w) self:Measure();castPlace(self,w);castDraw(self,w,L"Radiant Lance",.64,.9,true) end
-- Cast timing adapted from Amethyst 2.0.1 (Talvinen), using WarpUI
-- windows instead of LibGUI and an independent event source so Phantom
-- and the default cast timer never need to be patched.
local events={
    {"PLAYER_BEGIN_CAST","Begin"}, {"PLAYER_END_CAST","Finish"},
    {"PLAYER_CAST_TIMER_SETBACK","Setback"}, {"PLAYER_START_INTERACT_TIMER","Interact"},
    {"INTERACT_DONE","Done"}
}
local function handler(method)
    return function(...)
        if cast.active then G.call(cast,method,...) end
    end
end
for _,entry in ipairs(events) do G["Cast"..entry[2]]=handler(entry[2]) end
function cast:OnEnable()
    self:RegisterEvent("LOADING_END","End")
    castPlace(self,self.window)
    self.iconDirty=true
    self.bound={}
    self.source="G52CastEvents"
    G.create(self.source,"G5Pin")
    G.anchor(self.source,"topleft","Root","topleft",0,0)
    WindowSetShowing(self.source,true)
    self.starts,self.instants,self.interactions=0,0,0
    for _,entry in ipairs(events) do
        local event=SystemData.Events[entry[1]]
        local callback="WarpUI.Cast"..entry[2]
        if event then
            WindowRegisterEventHandler(self.source,event,callback)
            self.bound[event]=callback
        elseif entry[2]=="Begin" or entry[2]=="Finish" then
            error("Missing "..entry[1])
        end
    end
end
function cast:OnDisable()
    for event in pairs(self.bound or {}) do WindowUnregisterEventHandler(self.source,event) end
    if self.source and DoesWindowExist(self.source) then WindowSetShowing(self.source,false) end
    self.bound={}
    self:End()
end
local function abilityName(id)
    if not id or id==0 then return L"Casting" end
    if GetAbilityName then
        local ok,name=pcall(GetAbilityName,id)
        if ok and name and name~=L"" then return name end
    end
    local ok,data=pcall(GetAbilityData,id)
    if ok and data and data.name and data.name~=L"" then return data.name end
    return L"Casting"
end
function cast:Start(kind,name,duration,channel,held,id)
    local left=duration
    if kind=="cast" and self.kind=="cast" and id==self.id and not channel and not self.channel
        and not held and not self.held and self.left then
        left=duration*self.left/self.total
    end
    self.iconDirty=true
    self.current=duration-left
    self.heldFor=0
    self.age,self.kind,self.name,self.left,self.total=0,kind,name,left,duration
    self.channel,self.held,self.id=channel,held,id
    self:Refresh()
end
function cast:Begin(id,channel,duration,hold)
    self.starts=self.starts+1
    duration=tonumber(duration)
    if not duration or duration<0 then return end
    if duration==0 then
        self.instants=self.instants+1
        if id and id~=0 and self.kind~="cast" and self.kind~="interaction" then
            self:Start("instant",abilityName(id),.45,false,false,id)
        end
        return
    end
    self:Start("cast",abilityName(id),duration,channel==true or channel==1,hold==true,id)
end
function cast:Interact()
    local t=GameData.InteractTimer
    if t and t.time and t.time>0 then
        self.interactions=self.interactions+1
        self:Start("interaction",t.objectName or L"Interacting",t.time,false,false)
    end
end
function cast:Demo() self:Start("demo",L"Cast test",5,false,false) end
function cast:Setback(left)
    if self.kind=="cast" and tonumber(left) then
        self.current=math.max(0,self.total-tonumber(left))
        self.left=self.total-self.current
        self.held=false
        self:Refresh()
    end
end
function cast:Finish(cancel)
    if self.kind=="cast" or (self.kind=="instant" and cancel==true) then self:End() end
end
function cast:Done() if self.kind=="interaction" then self:End() end end
function cast:End()
    self.left,self.kind,self.held=nil,nil,false
    WindowSetShowing(self.window,false)
end
function cast:Tick(dt)
    if not self.left then return end
    if self.held then
        self.heldFor=(self.heldFor or 0)+dt
        if self.heldFor>self.total+5 then self:End() end
        return
    end
    self.current=self.current+dt
    self.left=self.total-self.current
    self:Refresh()
end
function cast:Refresh()
    if not self.left or self.left<=0 then self:End();return end
    local a
    if self.channel then
        a=math.max(0,self.total-self.current)
    else
        a=math.min(self.current,self.total)
    end
    castDraw(self,self.window,self.name,a/self.total,self.left)
end
G:Register(cast)

-- One effect is a square icon, its time on a dark fade at the foot of the icon,
-- stacks in the top corner, and a thin line below that runs out with it.
local LINE=6
function G.auraSize(db) return db.size or 32,(db.size or 32)+(db.detail and db.line~=false and LINE or 0) end
function G.auraPlace(w,wide,db)
    local size,tall=G.auraSize(db)
    local d,sharp=db.detail,db.line~=false
    for i=1,16 do
        local s=w.."Slot"..i
        local col=(i-1)%wide
        -- From the right, the first one sits at the right end of the frame.
        if db.grow=="left" then col=wide-1-col end
        G.anchor(s,"topleft",w,"topleft",col*(size+db.gap),math.floor((i-1)/wide)*(tall+db.gap))
        WindowSetDimensions(s,size,tall)
        G.framed(s,"Base",{"Icon"},0,0,size,2)
        local foot=math.floor(size*.6)
        G.box(s,"Fade",2,size-foot-2,size-4,foot)
        G.box(s,"Track",0,size+2,size,3)
        G.box(s,"Bar",0,size+2,size,3)
        local high=size>=40 and 21 or 17
        G.box(s,"Time",-4,size-high,size+8,high)
        G.box(s,"Count",0,0,size-2,high)
    end
end
local numbers={12,13,14,16,18,20}
local faces={}
local function number(w,text,size,color)
    local face
    if G.profile().font==1 then
        size=size+(G.profile().textSize or 0)
        local best=12
        for _,s in ipairs(numbers) do if math.abs(s-size)<math.abs(best-size) then best=s end end
        face="G9Num"..best
    else face=G.font(size) end
    -- Changing a font makes the client lay the text out again. Only when needed.
    if faces[w]~=face then faces[w]=face;LabelSetFont(w,face,WindowUtils.FONT_DEFAULT_TEXT_LINESPACING) end
    LabelSetTextColor(w,color[1],color[2],color[3])
    LabelSetText(w,text)
end
local bright,soon,stacks={255,255,255},{255,138,112},{255,214,128}
-- The client gives the time left, not the full length. Remember the longest
-- time seen for each effect, so the line starts full after the first cast.
local longest={}
function G.auraDraw(m,w,rows,limit)
    -- Keep primitive copies only. The client may mutate effect tables in place.
    m.auraCache=m.auraCache or {}
    local slots=m.auraCache[w]
    if not slots then slots={};m.auraCache[w]=slots end
    local db=m.db
    local size=G.auraSize(db)
    local font=G.profile().font*100+(G.profile().textSize or 0)+size*1000
    local lines=db.detail and db.line~=false
    for i=1,16 do
        local item=i<=(limit or 8) and rows[i] or nil
        local prev=slots[i]
        if not prev then prev={w=w.."Slot"..i};slots[i]=prev end
        local slot=prev.w
        if prev.visible~=(item~=nil) then
            prev.visible=item~=nil
            WindowSetShowing(slot,prev.visible)
        end
        if item then
            local icon=item.preview or item.iconNum
            if prev.icon~=icon then
                if item.preview then G.image(slot.."Icon","G5"..item.preview,64)
                else
                    local tex,x,y=GetIconData(item.iconNum)
                    DynamicImageSetTexture(slot.."Icon",tex,x,y)
                    DynamicImageSetTextureDimensions(slot.."Icon",64,64)
                end
                prev.icon=icon
            end
            local duration=item.duration or 0
            local remaining=db.detail and not item.permanentUntilDispelled and duration>0 and math.max(1,math.ceil(duration-.01)) or 0
            local count=db.detail and (item.stackCount or 0)>1 and item.stackCount or 0
            local color=(item.isDebuff or item.bad) and 1 or item.castByPlayer and 2 or 3
            if prev.color~=color then
                local c=color==1 and {236,92,88} or color==2 and G.gold or nil
                local e=c or {14,17,23}
                WindowSetTintColor(slot.."Base",e[1],e[2],e[3])
                c=c or {150,196,236}
                WindowSetTintColor(slot.."Bar",c[1],c[2],c[3])
                prev.color=color
            end
            if prev.count~=count or prev.font~=font then
                number(slot.."Count",count>0 and towstring(count) or L"",size>=40 and 16 or 13,stacks)
                prev.count=count
            end
            local long=duration>=60
            if prev.remaining~=remaining or prev.long~=long or prev.font~=font then
                local text=L""
                if remaining>0 then text=long and TimeUtils.FormatTimeCondensed(duration) or towstring(remaining) end
                local base=size>=44 and 18 or size>=36 and 16 or size>=28 and 14 or 12
                number(slot.."Time",text,(long or #tostring(text)>2) and math.max(12,base-2) or base,remaining>0 and remaining<=3 and soon or bright)
                prev.remaining,prev.long=remaining,long
            end
            if prev.fade~=(remaining>0) then prev.fade=remaining>0;WindowSetShowing(slot.."Fade",prev.fade) end
            local width=0
            if lines and remaining>0 then
                local key=item.preview or item.abilityId or item.iconNum
                local full=item.full or longest[key] or 0
                if duration>full then full=duration;longest[key]=duration end
                width=math.max(1,math.floor(size*G.clamp(duration/full,0,1)+.5))
            end
            if prev.width~=width then
                if (prev.width or -1)<=0 or width==0 then WindowSetShowing(slot.."Bar",width>0);WindowSetShowing(slot.."Track",width>0) end
                if width>0 then WindowSetDimensions(slot.."Bar",width,3) end
                prev.width=width
            end
            prev.font=font
        end
    end
    m.picked=rows
    if WindowGetShowing(w)~=(#rows>0) then WindowSetShowing(w,#rows>0) end
end
local function addAuras(key,title,token,kind,x,y,on)
    local m=G:NewModule(key)
    m.title,m.icon,m.description=title,"Queue","Buffs and debuffs with their time left. Smart hides clutter and puts the important ones first."
    m.width,m.height,m.x,m.y,m.template,m.interval=240,45,x,y,"G7Auras",.5
    m.detailText,m.family,m.own,m.defaultOn="Timers and stacks","aura",kind=="self",on
    m.effectList=true
    m.options={G.step("limit","Most shown","Layout",1,16,1,8),G.choice("grow","Direction","Layout","right",{"right","Left to right"},{"left","Right to left"}),G.step("wide","Per row","Layout",1,16,1,8),G.step("size","Icon size","Layout",20,48,2,32," px"),G.flag("line","Time line under icons","Layout",true),G.step("gap","Spacing","Layout",0,12,1,4," px"),
        G.choice("filter","Show","Filter","smart",unpack(G.filters)),G.flag("untimed","Buffs without a timer","Filter",true),
        G.choice("sort","Order","Filter","short",{"short","Shortest first"},{"important","Important first"}),
        G.flag("detail","Timers and stacks","Text",true),G.flag("tips","Hover for details","Text",true)}
    function m:Measure()
        local d=self.db
        local wide=math.min(d.wide,d.limit)
        local size,tall=G.auraSize(d)
        self.width=wide*(size+d.gap)-d.gap
        self.height=math.ceil(d.limit/wide)*(tall+d.gap)-d.gap
    end
    function m:Preview(w)
        self:Measure()
        WindowSetDimensions(w,self.width,self.height)
        G.auraPlace(w,math.min(self.db.wide,self.db.limit),self.db)
        local list={{preview="Abilities",duration=9,full=15,castByPlayer=true},{preview="GuildF",duration=28,full=30},{preview="Character",stackCount=3},{preview="Enemy",duration=176,full=300,isDebuff=true}}
        for i=5,self.db.limit do list[i]={preview=i%2==0 and "Queue" or "ToK",duration=i*11,full=120} end
        G.auraDraw(self,w,list,self.db.limit)
    end
    local cache={}
    local function rank(e,opt)
        local score=G.wanted(e,opt)
        if not score then return end
        if score==14 then return 20 end
        if opt.sort=="short" then score=0 end
        if e.expires then return score+1 end
        return score+(e.permanentUntilDispelled and 0 or 2)
    end
    function m:Initialize()
        G.create(self.window,self.template,nil,true)
        for i=1,16 do
            local s=self.window.."Slot"..i
            WindowRegisterCoreEventHandler(s,"OnMouseOver","WarpUI.auraOver")
            WindowRegisterCoreEventHandler(s,"OnMouseOverEnd","WarpUI.auraOut")
            if self.own then WindowRegisterCoreEventHandler(s,"OnRButtonUp","WarpUI.auraDrop") end
        end
    end
    function m:OnEnable()
        local d=self.db
        G.staleEffects()
        self.pick={kind=kind,mode=d.filter,untimed=d.untimed,sort=d.sort}
        WindowSetDimensions(self.window,self.width,self.height)
        G.auraPlace(self.window,math.min(d.wide,d.limit),d)
        for i=1,16 do WindowSetHandleInput(self.window.."Slot"..i,d.tips) end
        self:RegisterEvent(token=="SELF" and "PLAYER_EFFECTS_UPDATED" or "PLAYER_TARGET_EFFECTS_UPDATED","Dirty")
        if token~="SELF" then self:RegisterEvent("PLAYER_TARGET_UPDATED","Dirty") end
    end
    function m:Dirty() self.age=self.interval end
    function m:Refresh()
        if token~="SELF" then
            local id=TargetInfo:UnitEntityId(token=="TARGET_FRIENDLY" and "selffriendlytarget" or "selfhostiletarget")
            if not id or id==0 or (id==GameData.Player.worldObjNum and G.modules.PlayerBuffs.active) then
                if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end;return
            end
        end
        G.auraDraw(self,self.window,G.pickEffects(cache,G.effects(GameData.BuffTargetType[token]),self.db.limit,rank,self.pick),self.db.limit)
    end
    m.Tick=m.Refresh
    G:Register(m)
end
addAuras("PlayerBuffs","Your buffs","SELF","self",.19,.155,true)
addAuras("FriendlyBuffs","Friendly target buffs","TARGET_FRIENDLY","friendly",.33,.655,true)
addAuras("HostileBuffs","Enemy target buffs","TARGET_HOSTILE","hostile",.67,.655,false)

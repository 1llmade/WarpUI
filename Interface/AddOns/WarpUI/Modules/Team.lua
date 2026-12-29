-- Integrated group module
local G=WarpUI
local K=G.classic
local muted={128,138,150}
local blank={}
local danger={255,126,110}
local white={255,255,255}
-- Each member update touches only what changed. In a full warband most
-- updates are one health value, so avoid rewriting names, icons and targets.
local function measure(m)
    local d,raid=m.db,m.raid
    local up=K.up()
    local g={floating=not (d.back and d.bg>0)}
    g.badge=d.badge
    g.x=d.badge>0 and d.badge+(g.floating and 6 or raid and 3 or 4) or 4
    g.row=(raid and (g.floating and 24 or 22) or 26)+up
    g.barH=d.barH
    g.h=math.max(d.badge,g.row+d.barH+3)
    g.life=d.slotW-g.x-4
    g.classic=K.on()
    if g.classic then
        -- Emblem, name on top, bar tucked under the ring.
        g.floating=true
        g.r=d.badge*.41*K.get("ring")/100
        g.barH=d.cH
        g.row=19+up
        g.cy=math.max(g.r+2,g.row+g.barH/2-2)
        g.row=math.max(g.row,g.cy+2-g.barH/2)
        g.x=g.r>0 and g.r*1.94+2 or 3
        g.h=math.max(g.cy+g.r+2,g.row+g.barH+3)
        g.life=d.slotW-g.x-4
    end
    g.hp=d.hpText~="off" and 40+up*2 or 0
    g.hp=math.min(g.hp,math.floor(g.life*.46))
    g.labelH=raid and g.row or g.row-4
    g.nameW=g.life-g.hp
    if g.classic then g.nameX,g.labelH=g.x+(g.r>0 and 6 or 0),20+up;g.nameW=g.nameW-6 end
    g.across=m.many and d.across or 1
    g.groups=m.many and 4 or 1
    g.per=(m.many or d.me) and 6 or 5
    g.count=m.many and 24 or 6
    g.blockW,g.blockH=d.slotW+d.groupGap,g.per*(g.h+d.gap)-d.gap
    m.width=g.across*g.blockW-d.groupGap
    m.height=math.ceil(g.groups/g.across)*(g.blockH+d.groupGap)-d.groupGap
    m.geo=g
end
-- Rows the template does not have are added the first time they are needed.
local function grow(w,from,to)
    for i=from,to do if not DoesWindowExist(w.."Slot"..i) then G.create(w.."Slot"..i,"G7TeamRow",w) end end
end
local function arrange(m,w)
    local d,g=m.db,m.geo
    WindowSetDimensions(w,m.width,m.height)
    if not m.many then grow(w,6,6) end
    m.fits=m.fits or {}
    for slot=1,(w==m.window and m.rows or g.count) do
        -- Your own row is slot 6 of the party and sits on top.
        local i=slot
        if not m.many then i=slot==6 and 1 or d.me and slot+1 or slot end
        local block=math.floor((i-1)/g.per)
        local row=w.."Slot"..slot
        G.box(w,"Slot"..slot,(block%g.across)*g.blockW,math.floor(block/g.across)*(g.blockH+d.groupGap)+((i-1)%g.per)*(g.h+d.gap),d.slotW,g.h)
        G.box(row,"Back",0,0,d.slotW,g.h)
        G.show(row.."Back",d.back)
        WindowSetAlpha(row.."Back",d.bg/100)
        G.show(row.."Badge",g.badge>0)
        G.box(row,"Badge",0,0,g.badge,g.badge)
        if not DoesWindowExist(row.."Rail") then
            for _,part in ipairs({"Rail","Alert"}) do G.create(row..part,"G919"..part,row) end
        end
        G.show(row.."Rail",g.floating)
        G.show(row.."Alert",false)
        G.box(row,"Rail",g.x-1,g.row-1,g.life+2,d.barH+2)
        G.box(row,"Name",g.x,0,g.nameW,g.labelH)
        G.box(row,"HP",d.slotW-g.hp-3,0,g.hp,m.raid and g.row or g.row-4)
        G.box(row,"Life",g.x,g.row,1,d.barH)
        if g.classic then
            G.show(row.."Rail",false);G.show(row.."Badge",false)
            m.fits[row]=K.bar(row,{x=g.x,y=g.row,len=g.life,h=g.barH})
            if g.r>0 then K.ring(row,g.r+2,g.cy,g.r) elseif DoesWindowExist(row.."KRing") then WindowSetShowing(row.."KRing",false) end
            -- The client only draws portraits of your own party.
            local mate=not m.many and g.r>0 and K.get("face")=="portrait"
            K.portrait(row,slot==6 and "G26FaceMe" or "G26FaceMate",g.r+2,g.cy,g.r,mate,slot<6 and slot or nil)
            G.box(row,"Name",g.nameX,g.row-g.labelH-2,g.nameW,g.labelH)
            G.box(row,"HP",d.slotW-g.hp-3,g.row-g.labelH,g.hp,g.labelH)
        elseif m.fits[row] then
            m.fits[row]=nil
            K.hide(row)
            DynamicImageSetTexture(row.."Life","G13Bar",0,0);DynamicImageSetTextureDimensions(row.."Life",64,16)
        end
    end
end
-- Health lost in one blow stays on the bar as a pale strip for a moment.
local function wound(m,row,index,from,to)
    if not DoesWindowExist(row.."Loss") then G.create(row.."Loss","G7Fill",row) end
    G.box(row,"Loss",m.geo.x+to,m.geo.row,from-to,m.geo.barH)
    WindowSetTintColor(row.."Loss",255,236,214)
    WindowSetAlpha(row.."Loss",.85);G.show(row.."Loss",true)
    m.loss=m.loss or {}
    m.loss[index]=.5
end
local function star(row,on)
    if on and not DoesWindowExist(row.."Star") then G.create(row.."Star","G9StarMark",row);G.box(row,"Star",-4,-4,15,15) end
    if DoesWindowExist(row.."Star") then G.show(row.."Star",on) end
end
local function draw(m,w,index,unit,demo)
    local row=w.."Slot"..index
    local last=blank
    if not demo then
        m.slots=m.slots or {}
        last=m.slots[index]
        if not last then last={};m.slots[index]=last end
    end
    if not unit or not unit.name or unit.name==L"" then
        if demo then WindowSetShowing(row,false)
        elseif last.shown~=false then
            WindowSetGameActionData(row,0,0,L"")
            WindowSetShowing(row,false)
            if last.star then star(row,false) end
            m.slots[index]={shown=false}
        end
        return false
    end
    local style=G.styles.style(unit.careerLine)
    local font=G.profile().font
    local offline=unit.online==false
    local hp=offline and 0 or G.clamp(unit.healthPercent or 0,0,100)
    local mode=m.db.hpText
    local state=mode=="off" and "none" or offline and "off" or hp<=0 and "dead" or math.floor(hp)
    if state==100 and (mode=="missing" or K.quiet(1)) then state="none" end
    local gone=offline or hp<=0
    local width,tall=m.geo.life,m.geo.barH
    local pixels=hp>0 and math.max(1,math.floor(width*hp/100+.5)) or 0
    local alpha=unit.isDistant and m.db.farAlpha/100 or 1
    local g=m.geo
    local critical=g.floating and hp>0 and hp<25
    local changed=last.critical~=critical
    local tint=style
    local classic=g.classic
    if classic and last.gone~=gone and g.r>0 then
        local v=gone and 110 or 255
        WindowSetTintColor(row.."KRing",v,v,v)
    end
    if last.style~=style and g.badge>0 then
        if classic then K.emblem(row,style,true) else G.image(row.."Badge",style.diamond,128) end
    end
    if changed or last.name~=unit.name or last.offline~=offline or last.gone~=gone or last.font~=font or (m.db.nameColor and last.style~=style) then
        local reserve=critical and g.nameW>=62 and 18 or 0
        local available=g.nameW-reserve
        if changed then
            WindowSetDimensions(row.."Name",available,g.labelH)
            G.show(row.."Alert",critical)
        end
        if classic then K.text(row.."Name",G.clean(unit.name),15+K.names(),gone and K.grey or m.db.nameColor and style or K.cream)
        else G.text(row.."Name",G.clean(unit.name),(g.floating and 18 or m.raid and 14 or 16)+K.names(),gone and muted or m.db.nameColor and style or white) end
        if critical then
            local tw=LabelGetTextDimensions and LabelGetTextDimensions(row.."Name") or available
            local x=reserve>0 and (g.nameX or g.x)+math.min(available,tw>0 and tw or available)+2 or g.x-18
            G.box(row,"Alert",x,classic and g.row-g.labelH+1 or (g.labelH-16)/2,16,16)
        end
    end
    if changed or last.state~=state or last.font~=font then
        (classic and K.text or G.text)(row.."HP",mode=="off" and L"" or offline and L"Off" or state=="dead" and L"Dead" or state=="none" and L"" or towstring(mode=="missing" and "-"..(100-state).."%" or state.."%"),(critical and 16 or 14)+K.numbers(),critical and danger or classic and (gone and K.grey or K.number) or G.soft)
    end
    local color=m.db.colorMode=="custom" and G.tone(m.db.color) or critical and danger or tint
    if classic then
        if changed or last.pixels~=pixels or last.style~=style then K.fill(row,m.fits[row],hp/100,critical and K.red() or K.color(style,hp/100)) end
    elseif m.db.colorMode=="health" and (last.pixels~=pixels or last.style~=style or changed) then G.fill(row.."Life",hp/100,width,tall,G.health(hp/100))
    elseif changed or last.pixels~=pixels or last.style~=style then
        if not changed and last.pixels and pixels>0 and last.pixels>0 and last.style==style then WindowSetDimensions(row.."Life",pixels,tall)
        else G.fill(row.."Life",hp/100,width,tall,color) end
    end
    if last.alpha~=alpha then WindowSetAlpha(row,alpha) end
    local lead=m.db.star and unit.isMainAssist==true
    if (last.star or false)~=lead then star(row,lead) end
    last.star=lead
    if m.db.burst and not demo and last.name==unit.name and last.pixels and last.pixels-pixels>=width*.2 then wound(m,row,index,last.pixels,pixels)
    elseif not demo and m.loss and m.loss[index] and last.pixels and pixels>last.pixels then m.loss[index]=nil;G.show(row.."Loss",false) end
    if demo then WindowSetHandleInput(row,false);WindowSetShowing(row,true);return true end
    if last.name~=unit.name then WindowSetGameActionData(row,GameData.PlayerActions.SET_TARGET,0,unit.name) end
    if not last.shown then WindowSetHandleInput(row,true);WindowSetShowing(row,true) end
    last.critical,last.gone=critical,gone
    last.style,last.name,last.offline,last.font=style,unit.name,offline,font
    last.state,last.pixels,last.alpha,last.shown=state,pixels,alpha,true
    last.line,last.level=unit.careerLine,unit.level
    return true
end
-- Scenarios have their own party. A warband left open in the world still
-- reports as active there, so it must not hide the scenario party.
function G.inScenario()
    local p=GameData.Player
    return p.isInScenario==true or p.isInSiege==true
end
local function belongs(raid)
    if not G.inScenario() then return raid==not not IsWarBandActive() end
    if raid then return false end
    local cfg=ScenarioGroupWindow and ScenarioGroupWindow.GroupWindowSettings
    return not (cfg and cfg.showMainGroup==false)
end
local function group(raid,battle)
    local m=G:NewModule(battle and "Scenario" or raid and "Warband" or "Party")
    m.raid,m.many=raid,raid or battle
    m.title=battle and "Scenario groups" or raid and "Warband" or "Party"
    m.icon=raid and "GuildF" or "OpenParty"
    m.description=raid and "Four groups of six. Click a member to target." or "Up to five party members. Click a member to target."
    if battle then m.description="The rest of your side, right under your party and in the same look." end
    m.template=m.many and "G6WarbandTemplate" or "G6PartyTemplate"
    m.Measure,m.family=measure,"team"
    m.options={G.step("slotW","Width","Layout",80,340,5,raid and 170 or 200," px"),G.step("cH","Health bar height","Layout",4,30,1,6," px"),G.step("barH","Health bar height","Layout",3,30,1,5," px"),
        G.step("badge","Class icon size","Layout",0,48,2,raid and 32 or 34," px"),G.step("gap","Spacing","Layout",0,16,1,3," px"),
        G.choice("hpText","Health number","Text","missing",{"percent","Percent"},{"missing","What is missing"},{"off","Off"}),
        G.flag("nameColor","Names in class color","Text",false),
        G.choice("colorMode","Health color","Colors","class",{"class","Class color"},{"health","Green to red"},{"custom","My color"}),
        G.color("color","My color","Colors",7),G.flag("back","Dark background","Colors",false),G.step("bg","Background opacity","Colors",0,100,2,86,"%"),
        G.step("farAlpha","Out of range opacity","Colors",10,100,2,52,"%")}
    if m.many then
        table.insert(m.options,6,G.step("across","Groups side by side","Layout",1,4,1,battle and 2 or 4))
        table.insert(m.options,7,G.step("groupGap","Group spacing","Layout",0,40,1,18," px"))
    else
        m.defaults.groupGap=0
        m.options[#m.options+1]=G.flag("me","Show yourself","Show",true)
    end
    m.rows=battle and 36 or raid and 24 or 6
    m.x,m.y=battle and .345 or raid and .24 or .14,.45
    function m:Initialize()
        G.create(self.window,self.template,nil,true)
        grow(self.window,1,m.rows)
        for i=1,m.rows do
            local slot=self.window.."Slot"..i
            -- The client skips a window without a click handler, even when the
            -- click itself is a game action. The game's own rows do the same.
            WindowRegisterCoreEventHandler(slot,"OnLButtonDown","WarpUI.teamPress")
            WindowRegisterCoreEventHandler(slot,"OnRButtonDown","WarpUI.teamPressR")
            WindowRegisterCoreEventHandler(slot,"OnMButtonDown","WarpUI.teamPressM")
            WindowRegisterCoreEventHandler(slot,"OnLButtonUp","WarpUI.teamPick")
            WindowRegisterCoreEventHandler(slot,"OnRButtonUp","WarpUI.teamMenu")
            WindowRegisterCoreEventHandler(slot,"OnMouseOver","WarpUI.teamOver")
            WindowRegisterCoreEventHandler(slot,"OnMouseOverEnd","WarpUI.teamOut")
        end
        G.create(self.window.."Mark","G7TeamMark",self.window)
        G.create(self.window.."Hover","G7TeamHover",self.window)
    end
    function m:Preview(w)
        self:Measure()
        arrange(self,w)
        if w==self.window then self.slots=nil end
        local names={L"Darla",L"Cuhye",L"Lenzy",L"Riften",L"Marretus",L"Alric"}
        local c=GameData.CareerLine
        local ids={c.ARCHMAGE,c.WHITE_LION,c.SLAYER,c.WITCH_HUNTER,c.WARRIOR_PRIEST,c.KNIGHT}
        for i=1,self.geo.count do
            if i==6 and not m.many and not self.db.me then draw(self,w,i,nil,true);break end
            local j=(i-1+math.floor((i-1)/6))%6+1
            draw(self,w,i,{name=names[j],careerLine=ids[j],healthPercent=i==4 and 7 or i%3==1 and 100 or 100-((i*13)%43)},true)
        end
        WindowSetShowing(w,true)
    end
    function m:OnEnable()
        if self.db.detail==false then self.db.hpText,self.db.detail="off",nil end
        self:Measure()
        arrange(self,self.window)
        self:RegisterEvent("LOADING_END")
        self:RegisterEvent("BATTLEGROUP_UPDATED","Roster")
        for event,fn in pairs({SCENARIO_BEGIN="Refresh",SCENARIO_END="Refresh",CITY_SCENARIO_BEGIN="Refresh",CITY_SCENARIO_END="Refresh",SCENARIO_GROUP_JOIN="Roster",SCENARIO_GROUP_LEAVE="Roster"}) do
            if SystemData.Events[event] then self:RegisterEvent(event,fn) end
        end
        if raid then self:RegisterEvent("BATTLEGROUP_MEMBER_UPDATED","Member")
        else
            self:RegisterEvent("GROUP_UPDATED","Roster");self:RegisterEvent("GROUP_STATUS_UPDATED","Member")
            if self.db.me then self:RegisterEvent("PLAYER_CUR_HIT_POINTS_UPDATED","Me");self:RegisterEvent("PLAYER_MAX_HIT_POINTS_UPDATED","Me") end
        end
    end
    -- You, from the client's own player record. Only shown with company.
    function m:Me(show)
        if show==nil or type(show)=="number" then show=WindowGetShowing(self.window) end
        local p=GameData.Player
        local ready=show and self.db.me and p.name and p.career and p.hitPoints
        local me=self.meUnit or {online=true}
        self.meUnit=me
        if ready then me.name,me.careerLine,me.level,me.healthPercent=p.name,p.career.line,p.level,G.ratio(p.hitPoints.current,p.hitPoints.maximum)*100 end
        draw(self,self.window,6,ready and me or nil,false)
    end
    function m:Refresh()
        if not belongs(raid) then WindowSetShowing(self.window,false);return end
        local roster=(raid and PartyUtils.GetWarbandData() or (not raid and PartyUtils.GetPartyData())) or {}
        local any=false
        for i=1,(raid and 24 or 5) do
            local u
            if raid then
                local block=roster[math.floor((i-1)/6)+1]
                u=block and block.players and block.players[(i-1)%6+1]
            else u=roster[i] end
            if draw(self,self.window,i,u,false) then any=true end
        end
        if not raid then self:Me(any) end
        WindowSetShowing(self.window,any)
    end
    function m:Member(a,b)
        if not belongs(raid) then
            if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end
            return
        end
        if type(a)~="number" or a<1 or a>(raid and 4 or 5) then self:Roster();return end
        local i,u
        if raid then
            if type(b)~="number" or b<1 or b>6 then self:Roster();return end
            i=(a-1)*6+b
            u=PartyUtils.GetWarbandMember(a,b)
        else
            i=a
            u=PartyUtils.GetPartyMember(i)
        end
        if u and u.name and u.name~=L"" then
            local prior=self.slots and self.slots[i]
            local changed=not prior or prior.name~=u.name or not WindowGetShowing(self.window)
            draw(self,self.window,i,u,false)
            if not WindowGetShowing(self.window) then
                WindowSetShowing(self.window,true)
                if not raid then self:Me(true) end
            end
            if changed then self:Mark() end
        else self:Roster() end
    end
    m.options[#m.options+1]=G.flag("target","Mark your target","Show",true)
    m.options[#m.options+1]=G.flag("cure","Cleanse and heal-cut marks","Show",true)
    m.options[#m.options+1]=G.flag("burst","Show big hits on the bar","Show",true)
    m.options[#m.options+1]=G.flag("star","Main assist star","Show",true)
    m.options[#m.options+1]=G.choice("tips","Details on hover","Show","always",{"always","Always"},{"shift","With Shift"},{"never","Never"})
    if battle then G.scenarioGroups(m,draw,arrange) end
    -- One outline and one hover sheet per frame, moved to the row that needs it.
    local enable,refresh,slow=m.OnEnable,m.Refresh,m.Tick
    function m:OnEnable()
        if type(self.db.tips)=="boolean" then self.db.tips=self.db.tips and "always" or "never" end
        self.last,self.late,self.idle=nil,nil,0
        enable(self)
        self.marked=nil
        local e=G.line(self.window,2)
        local mark,g=self.window.."Mark",self.geo
        WindowSetShowing(mark,false);WindowSetShowing(self.window.."Hover",false)
        WindowSetDimensions(mark,self.db.slotW,g.h)
        local hover=self.window.."Hover"
        local boxed=self.db.back and self.db.bg>0
        G.show(mark.."Top",boxed)
        G.show(mark.."Bottom",boxed)
        for i=1,4 do
            local cap=mark.."Cap"..i
            G.create(cap,"G7Border",mark)
            WindowSetTintColor(cap,255,255,255)
            G.show(cap,not boxed)
        end
        for _,side in ipairs({"Left","Right"}) do
            WindowSetTintColor(mark..side,boxed and 240 or 255,boxed and 192 or 255,boxed and 103 or 255)
        end
        if boxed then
            G.box(mark,"Top",0,0,self.db.slotW,e);G.box(mark,"Bottom",0,g.h-e,self.db.slotW,e)
            G.box(mark,"Left",0,0,e,g.h);G.box(mark,"Right",self.db.slotW-e,0,e,g.h)
            self.hoverX,self.hoverY=0,0
            WindowSetDimensions(hover,self.db.slotW,g.h)
            WindowSetDimensions(hover.."Fill",self.db.slotW,g.h)
            WindowSetAlpha(hover.."Fill",.10)
        else
            -- Reuse the existing noninteractive overlays. Leave row hitboxes alone.
            local px=1/WindowGetScale(self.window)
            local x,y=G.snap(self.window,g.x),G.snap(self.window,g.row)
            local right=G.snap(self.window,g.x+g.life)
            local bottom=G.snap(self.window,g.row+g.barH)
            local tick=math.min(e,math.max(px,G.snap(self.window,1.5)))
            local left,edge=x-tick-2*px,right+2*px
            G.box(mark,"Left",left,y-3*px,tick,bottom-y+6*px)
            G.box(mark,"Right",edge,y-3*px,tick,bottom-y+6*px)
            for i,cy in ipairs({y-3*px,bottom+2*px}) do
                G.box(mark,"Cap"..i,left,cy,tick+2*px,px)
                G.box(mark,"Cap"..(i+2),edge-2*px,cy,tick+2*px,px)
            end
            -- Classic has the emblem where the left bracket goes: one line under the bar instead.
            for _,k in ipairs({"Right","Cap1","Cap2","Cap3","Cap4"}) do WindowSetShowing(mark..k,not g.classic) end
            if g.classic then G.box(mark,"Left",x,bottom+2*e+px,right-x-3,math.max(px,G.snap(self.window,1.5))) end
            self.hoverX,self.hoverY=x,bottom+(g.classic and 2*e or px)
            WindowSetDimensions(hover,right-x,px)
            WindowSetDimensions(hover.."Fill",right-x,px)
            WindowSetAlpha(hover.."Fill",.72)
        end
        self:RegisterEvent("PLAYER_TARGET_UPDATED","Target")
        for i in pairs(self.loss or {}) do G.show(self.window.."Slot"..i.."Loss",false) end
        self.loss={}
        G.matesOff(self)
        if self.db.cure and SystemData.Events.GROUP_EFFECTS_UPDATED then self:RegisterEvent("GROUP_EFFECTS_UPDATED","Ills") end
        local others=self.key=="Party" and G.modules.Scenario
        if others and others.active then others:Joined() end
    end
    function m:Refresh()
        self.last,self.late=G.frameTime or 0,nil
        refresh(self);self:Mark();G.mates(self)
    end
    -- Many people zoning at once send one roster event each. Draw the first at
    -- once and fold the rest into a single pass a tenth of a second later.
    function m:Roster()
        if self.last and (G.frameTime or 0)-self.last<.1 then self.late=true else self:Refresh() end
    end
    m.interval=.1
    function m:Tick(dt)
        if self.late then self:Refresh() end
        if self.loss and next(self.loss) then
            for i,left in pairs(self.loss) do
                left=left-(dt or 0)
                local w=self.window.."Slot"..i.."Loss"
                if left<=0 then self.loss[i]=nil;G.show(w,false)
                else self.loss[i]=left;WindowSetAlpha(w,math.min(.85,left*1.7)) end
            end
        end
        if slow then
            self.idle=self.idle+(dt or 0)
            if self.idle>=.5 then self.idle=0;slow(self) end
        end
    end
    function m:Ills(kind,list,full) G.ills(self,kind,list,full) end
    function m:Target(unit) if unit~="mouseovertarget" then self:Mark() end end
    function m:Mark()
        local at
        if self.db.target and WindowGetShowing(self.window) then
            G.readTargets()
            local name=TargetInfo:UnitName("selffriendlytarget")
            if name and name~=L"" then
                name=G.clean(name)
                for i,s in pairs(self.slots or {}) do if s.shown and G.clean(s.name)==name then at=i;break end end
            end
        end
        if at==self.marked then return end
        self.marked=at
        if at then G.anchor(self.window.."Mark","topleft",self.window.."Slot"..at,"topleft",0,0) end
        WindowSetShowing(self.window.."Mark",at~=nil)
    end
    G:Register(m)
end
-- Scenario groups. Same rows as the party, fed by the scenario roster. A group
-- already on screen as your party is left out, so nobody shows twice.
local ids={[20]="IRON_BREAKER",[21]="SLAYER",[22]="RUNE_PRIEST",[23]="ENGINEER",[24]="BLACK_ORC",[25]="CHOPPA",[26]="SHAMAN",[27]="SQUIG_HERDER",
    [60]="WITCH_HUNTER",[61]="KNIGHT",[62]="BRIGHT_WIZARD",[63]="WARRIOR_PRIEST",[64]="CHOSEN",[65]="MARAUDER",[66]="ZEALOT",[67]="MAGUS",
    [100]="SWORDMASTER",[101]="SHADOW_WARRIOR",[102]="WHITE_LION",[103]="ARCHMAGE",[104]="BLACKGUARD",[105]="WITCH_ELF",[106]="DISCIPLE",[107]="SORCERER"}
local fallback={BLACKGUARD="SHADE",SLAYER="HAMMERER",DISCIPLE="BLOOD_PRIEST",MARAUDER="WARRIOR",WHITE_LION="SEER",WITCH_ELF="ASSASSIN"}
local function career(id)
    -- The client lists each career several times, in blocks of eight.
    id=tonumber(id) or 0
    local base=id>=92 and 92 or id>=52 and 52 or 12
    local k=id>=12 and id<=131 and ids[base+8+(id-base)%8]
    return k and (GameData.CareerLine[k] or GameData.CareerLine[fallback[k] or k]) or nil
end
G.careerFromId=career
function G.scenarioGroups(m,draw,arrange)
    local at={}
    -- Every group by default, or the ones picked with the game's eye buttons.
    m.options[#m.options+1]=G.choice("groups","Groups shown","Show","all",{"all","All"},{"eyes","Eye buttons"})
    m.options[#m.options+1]=G.flag("join","One list with your party","Show",true)
    -- In a match your own group is the party frame, which knows more: buffs,
    -- range, cleanses. The rest hangs right under it and looks the same.
    local look={"scale","slotW","barH","cH","badge","gap","hpText","nameColor","colorMode","color","back","bg","farAlpha"}
    local function sync(self)
        local party=G.modules.Party
        if not self.db.join or not (party and party.active and party.db) then return false end
        local seen,changed=self.db.joined or {},false
        for _,k in ipairs(look) do
            -- Changed here and not there: you want it different after all.
            if self.db[k]~=party.db[k] and seen[k]~=nil and self.db[k]~=seen[k] and party.db[k]==seen[k] then
                self.db.join,self.db.joined=false,nil
                return false
            end
        end
        for _,k in ipairs(look) do
            if self.db[k]~=party.db[k] then self.db[k]=party.db[k];changed=true end
            seen[k]=party.db[k]
        end
        self.db.joined=seen
        return changed
    end
    -- The lowest row of the party that is in use.
    local function last()
        local party=G.modules.Party
        for i=5,1,-1 do local s=party.slots and party.slots[i];if s and s.shown then return i end end
        return 6
    end
    function m:Dock()
        self.docked=nil
        if not self.db.join or not self.partyUp or not G.inScenario() then return false end
        local party=G.modules.Party
        local i=last()
        local row=party.window.."Slot"..i
        -- No room left under the party: use its own place.
        local _,y=WindowGetScreenPosition(row)
        local _,h=WindowGetDimensions("Root")
        local s=WindowGetScale(party.window)
        if y+(party.geo.h+(self.tallUsed or self.geo.blockH)+self.db.gap+4)*s>h*G.baseScale()+1 then return false end
        G.anchor(self.window,"bottomleft",row,"topleft",0,self.db.gap+4)
        self.docked=i
        return true
    end
    -- Dragged somewhere else in Edit mode: leave it there from now on.
    function m:Placed()
        if not self.docked then return end
        local _,_,ref=WindowGetAnchor(self.window,1)
        if ref=="Root" then self.docked=nil;self.db.join,self.db.joined=false,nil end
    end
    function m:Joined() if self.active and sync(self) then G.restart(self) elseif self.active then self.spot=nil end end
    local every={true,true,true,true,true,true}
    local function wanted()
        if m.db.groups~="eyes" then return every,"111111" end
        local cfg=ScenarioGroupWindow and ScenarioGroupWindow.GroupWindowSettings
        local eyes=cfg and cfg.floatingVisibility or {}
        local s=""
        for i=1,6 do s=s..(eyes[i] and "1" or "0") end
        return eyes,s
    end
    local function partyUp()
        local party=G.modules.Party
        return party and party.active and DoesWindowExist(party.window) and WindowGetShowing(party.window) or false
    end
    local function mine(roster)
        local me=G.clean(GameData.Player.name)
        for _,u in ipairs(roster) do if G.clean(u.name)==me then return u.sgroupindex end end
    end
    function m:OnEnable()
        sync(self)
        self.spot=nil
        self:Measure()
        arrange(self,self.window)
        self.tall=self.height
        for e,fn in pairs({LOADING_END="Refresh",SCENARIO_BEGIN="Refresh",SCENARIO_END="Refresh",CITY_SCENARIO_BEGIN="Refresh",CITY_SCENARIO_END="Refresh",
            SCENARIO_GROUP_JOIN="Roster",SCENARIO_GROUP_LEAVE="Roster",GROUP_UPDATED="Roster",SCENARIO_PLAYERS_LIST_GROUPS_UPDATED="Roster",SCENARIO_PLAYER_HITS_UPDATED="Member"}) do
            if SystemData.Events[e] then self:RegisterEvent(e,fn) end
        end
    end
    function m:Refresh()
        at={}
        local eyes,sign=wanted()
        self.sign=sign
        local roster=G.inScenario() and sign~="000000" and GameData.GetScenarioPlayerGroups and GameData.GetScenarioPlayerGroups() or nil
        if not roster then if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end return end
        local own,block,used,filled=mine(roster),{},0,{}
        for _,u in ipairs(roster) do filled[u.sgroupindex]=true end
        self.partyUp=partyUp()
        local function take(i) if i and eyes[i] and filled[i] and not block[i] then block[i]=used;used=used+1 end end
        if not self.partyUp then take(own) end
        for i=1,6 do if i~=own then take(i) end end
        -- Grow for a fifth and sixth group. Rows outside the frame get no mouse.
        local g=self.geo
        local tall=math.max(self.height,math.ceil(used/g.across)*(g.blockH+self.db.groupGap)-self.db.groupGap)
        if tall~=self.tall then self.tall=tall;WindowSetDimensions(self.window,self.width,tall) end
        self.tallUsed=math.ceil(used/g.across)*(g.blockH+self.db.groupGap)-self.db.groupGap
        self:Settle()
        local slots={}
        for _,u in ipairs(roster) do
            local b=block[u.sgroupindex]
            local n=u.sgroupslotnum
            if b and n and n>=1 and n<=6 then
                local i=b*6+n
                slots[i]={name=u.name,careerLine=career(u.careerId),healthPercent=u.health,level=u.rank,isMainAssist=u.isMainAssist,online=true}
                at[u.sgroupindex*10+n]=i
                WindowSetId(self.window.."Slot"..i,(u.sgroupindex-1)*6+n)
            end
        end
        self.units=slots
        local any=false
        for i=1,m.rows do if draw(self,self.window,i,slots[i],false) then any=true end end
        if WindowGetShowing(self.window)~=any then WindowSetShowing(self.window,any) end
    end
    -- One health value for one player. Touches one row.
    function m:Member(g,n,hits)
        local i=type(g)=="number" and type(n)=="number" and at[g*10+n]
        local u=i and self.units[i]
        if not u or not G.inScenario() then return end
        u.healthPercent=hits
        draw(self,self.window,i,u,false)
    end
    -- The eye buttons change a setting without an event.
    function m:Tick()
        if not G.inScenario() then return end
        local _,sign=wanted()
        if sign~=self.sign or partyUp()~=self.partyUp then self:Refresh() else self:Settle() end
    end
    -- Moves only when the end of the party list moved.
    function m:Settle()
        if G.layoutOn() then return end
        local spot=self.db.join and self.partyUp and last()*10000+(self.tallUsed or 0) or 0
        if spot~=self.spot then self.spot=spot;G.place(self) end
    end
end
local function hovered()
    local key,i=SystemData.ActiveWindow.name:match("^G5HUD(%a+)Slot(%d+)$")
    local m=key and G.modules[key]
    i=tonumber(i)
    local s=m and m.active and m.slots and m.slots[i]
    if s and s.shown then return m,m.window.."Slot"..i,s end
end
-- Targeting is the row's game action. The press and release handlers make the
-- row clickable. A teleport scroll on the cursor uses the click, as in stock.
local function press(button,flags)
    local m,row,s=hovered()
    if not m then return end
    local i=tonumber(row:match("Slot(%d+)$"))
    G.menuHeld=nil
    local did=G.clickCast and G.clickCast(row,s.name,m.marked==i,button,flags)
    if button=="r" and did==true then G.menuHeld=row end
    if did=="menu" and button~="r" then G.teamMenu() end
end
function G.teamPress(flags) press("l",flags) end
function G.teamPressR(flags) press("r",flags) end
function G.teamPressM(flags) press("m",flags) end
function G.teamPick()
    if GetDesiredInteractAction and SystemData.InteractActions and UseItemTargeting
        and GetDesiredInteractAction()==SystemData.InteractActions.TELEPORT then UseItemTargeting.SendTeleport() end
end
local function held(flags)
    local s=SystemData.ButtonFlags and SystemData.ButtonFlags.SHIFT
    return s and type(flags)=="number" and flags%(2*s)>=s
end
function G.teamOver(flags)
    local m,row,s=hovered()
    if not m then return end
    G.anchor(m.window.."Hover","topleft",row,"topleft",m.hoverX,m.hoverY)
    WindowSetShowing(m.window.."Hover",true)
    if m.db.tips=="always" or m.db.tips=="shift" and held(flags) then
        local state=s.offline and "Offline" or s.state=="dead" and "Dead" or type(s.state)=="number" and s.state.."% health" or "Full health"
        local lines={{G.clean(s.name),s.style}}
        local class=s.line and GetCareerLine and G.clean(GetCareerLine(s.line)) or ""
        local rank=s.level and s.level>0 and "Rank "..s.level or ""
        local about=rank..(rank~="" and class~="" and " " or "")..class
        if about~="" then lines[2]={about} end
        lines[#lines+1]={state}
        local i=tonumber(row:match("Slot(%d+)$"))
        for _,e in ipairs(G.illsOn(m,i)) do lines[#lines+1]={e.name,e.tone} end
        local before=#lines
        if G.clickHints then G.clickHints(lines) end
        if #lines==before then lines[#lines+1]={"Click to target. Right-click for options.",G.muted} end
        G.tip(row,lines,Tooltips and Tooltips.ANCHOR_WINDOW_RIGHT)
    end
end
function G.teamOut()
    local key=SystemData.ActiveWindow.name:match("^G5HUD(%a+)Slot%d+$")
    if key and DoesWindowExist("G5HUD"..key.."Hover") then WindowSetShowing("G5HUD"..key.."Hover",false) end
    G.untip()
end
-- Debuffs you can remove, and healing cuts. The client reports effects for your
-- own party only, never for the rest of a warband.
local tones={isHex={190,130,255},isCurse={255,150,90},isAilment={120,226,120}}
local cutTone={255,84,84}
local cuts={}
for id in ("3075 1853 9424 1773 1746 1905 8401 32124 10717 8270 1434 3569 8184 8112 1633 3393 3915 9247 9109"):gmatch("%d+") do cuts[tonumber(id)]=true end
local function cures()
    local c,line=GameData.CareerLine,GameData.Player.career and GameData.Player.career.line
    if not line then return {} end
    if line==c.WARRIOR_PRIEST or line==c.ZEALOT then return {isHex=true,isCurse=true} end
    if line==c.ARCHMAGE or line==(c.DISCIPLE or c.BLOOD_PRIEST) then return {isHex=true,isAilment=true} end
    if line==c.SHAMAN or line==c.RUNE_PRIEST then return {isAilment=true,isCurse=true} end
    return {}
end
local function show(m,i)
    local row=m.window.."Slot"..i
    local mark,cut
    for _,e in pairs(m.ill and m.ill[i] or {}) do
        if e.cure and (not mark or e.id<mark.id) then mark=e end
        if e.cut then cut=true end
    end
    m.ailing=m.ailing or {}
    local key=(mark and mark.id or 0)*2+(cut and 1 or 0)
    if (m.ailing[i] or 0)==key then return end
    m.ailing[i]=key
    if mark and not DoesWindowExist(row.."Cure") then G.create(row.."Cure","G9Cure",row) end
    if DoesWindowExist(row.."Cure") then G.show(row.."Cure",mark~=nil) end
    if mark then
        local size=G.clamp(math.floor(m.geo.badge*.56),14,22)
        G.box(row,"Cure",math.max(0,m.geo.badge-size+3),math.max(0,m.geo.h-size),size,size)
        G.framed(row.."Cure","Edge",{"Icon"},0,0,size,1.5)
        WindowSetTintColor(row.."CureEdge",mark.tone[1],mark.tone[2],mark.tone[3])
        G.slotIcon(row.."Cure",mark.icon)
    end
    if cut and not DoesWindowExist(row.."Cut") then G.create(row.."Cut","G7Fill",row) end
    if DoesWindowExist(row.."Cut") then G.show(row.."Cut",cut) end
    if cut then
        G.box(row,"Cut",m.geo.x,m.geo.row+m.geo.barH+(m.geo.classic and 3 or 1),m.geo.life,2)
        WindowSetTintColor(row.."Cut",cutTone[1],cutTone[2],cutTone[3])
    end
end
local function take(m,i,list,full)
    m.ill=m.ill or {}
    local mine=(not full and m.ill[i]) or {}
    m.ill[i]=mine
    for id,e in pairs(list or {}) do
        mine[id]=nil
        if type(e)=="table" and e.abilityId then
            local tone
            for k in pairs(m.cures) do if e[k] then tone=tones[k] end end
            local cut=cuts[e.abilityId]
            if tone or cut then mine[id]={id=e.abilityId,cure=tone~=nil,cut=cut,tone=tone or cutTone,icon=e.iconNum,name=e.name or L""} end
        end
    end
    show(m,i)
end
-- Which row belongs to which reported party member: everyone but you, in order.
function G.mates(m)
    if not m.db.cure or not (GameData.BuffTargetType and GameData.BuffTargetType.GROUP_MEMBER_START) then return end
    local rows,sign={},""
    if not m.many then for i=1,5 do rows[i]=i end
    else
        local me,block=G.clean(GameData.Player.name)
        for i,s in pairs(m.slots or {}) do if s.shown and G.clean(s.name)==me then block=math.floor((i-1)/6);break end end
        if block then for i=block*6+1,block*6+6 do
            local s=m.slots[i]
            if s and s.shown and G.clean(s.name)~=me then rows[#rows+1]=i end
        end end
    end
    for n,i in pairs(rows) do local s=m.slots and m.slots[i];sign=sign..n..":"..i..tostring(s and s.shown and s.name or "")..";" end
    if sign==m.matesSign then return end
    G.matesOff(m)
    m.matesSign,m.mateRows,m.cures=sign,rows,cures()
    for n,i in ipairs(rows) do
        local s=m.slots and m.slots[i]
        if s and s.shown then
            local ok,list=pcall(GetBuffs,GameData.BuffTargetType.GROUP_MEMBER_START+n-1)
            take(m,i,ok and list or nil,true)
        end
    end
end
function G.matesOff(m)
    for i in pairs(m.ill or {}) do m.ill[i]=nil;show(m,i) end
    m.ill,m.ailing,m.matesSign,m.mateRows={},{},nil,{}
end
function G.ills(m,kind,list,full)
    local t=GameData.BuffTargetType
    if not list or not t or not t.GROUP_MEMBER_START or type(kind)~="number" or kind<t.GROUP_MEMBER_START or kind>t.GROUP_MEMBER_END then return end
    local i=m.mateRows and m.mateRows[kind-t.GROUP_MEMBER_START+1]
    if i and m.cures and m.slots and m.slots[i] and m.slots[i].shown then take(m,i,list,full) end
end
function G.illsOn(m,i)
    local out={}
    for _,e in pairs(m.ill and m.ill[i] or {}) do out[#out+1]=e end
    table.sort(out,function(a,b) return a.id<b.id end)
    return out
end
group(false)
group(true)
group(false,true)

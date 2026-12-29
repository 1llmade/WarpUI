-- Link. A line from you to whoever you guard, or whoever guards you.
-- It works the way Tether does, step by step (Tether, after Teather by
-- Sullemunk, with LibGroup for the group and the distances). The look and the
-- code are WarpUI's. Nothing is scanned or drawn without a link.
local G=WarpUI
local link=G:NewModule("Link")
link.title,link.icon,link.description="Link","Friend","Distance to the ally you guard, or the tank guarding you."
link.template,link.width,link.height,link.x,link.y,link.interval="G7Link",240,20,.5,.7,.1
link.options={G.choice("trail","Line","Show","always",{"always","Always"},{"far","Out of range only"},{"off","Off"}),
    G.flag("text","Name of your partner","Show",true),G.flag("mine","Your own class icon","Show",true),G.flag("out","Ally you guard","Show",true),G.flag("inn","Tank guarding you","Show",true),
    G.step("thick","Line thickness","Layout",2,12,1,4," px"),G.step("icon","Class icon","Layout",24,72,4,40," px"),G.step("drop","Partner height (+ is lower)","Layout",0,260,10,110," px")}
local good,bad,gray,white={105,214,174},{245,79,80},{160,166,176},{236,239,244}
local RANGE,FAR,FIX=30,130,1/1.06
local careers={[1363]="IRON_BREAKER",[8013]="KNIGHT",[8325]="CHOSEN",[9008]="SWORDMASTER",[9325]="BLACKGUARD",[1674]="BLACK_ORC",[1008]=false}
G.guards={}
for id in pairs(careers) do G.guards[id]=true end
local function selfId() return GameData.Player.worldObjNum end
local function real(id) return id~=nil and id~=0 and id~=selfId() end
local function own() return GetBuffs(GameData.BuffTargetType.SELF) or {} end
local function guardIn(list)
    for i,e in pairs(list or {}) do if type(e)=="table" and e.castByPlayer==true and careers[e.abilityId]~=nil then return i end end
end

---------------------------------------------------------------- your group of six
-- From the scenario, the warband or the party, whichever counts right now. A
-- member keeps its last real object number, because the client sends zero while
-- the group is being rebuilt.
local band={by={},flag=true,wait=0}
-- The scenario list has another career number.
local lines={[20]="IRON_BREAKER",[100]="SWORDMASTER",[64]="CHOSEN",[24]="BLACK_ORC",[60]="WITCH_HUNTER",[102]="WHITE_LION",[65]="MARAUDER",[105]="WITCH_ELF",
    [62]="BRIGHT_WIZARD",[67]="MAGUS",[107]="SORCERER",[23]="ENGINEER",[101]="SHADOW_WARRIOR",[27]="SQUIG_HERDER",[63]="WARRIOR_PRIEST",[106]="DISCIPLE",
    [103]="ARCHMAGE",[26]="SHAMAN",[22]="RUNE_PRIEST",[66]="ZEALOT",[104]="BLACKGUARD",[61]="KNIGHT",[25]="CHOPPA",[21]="SLAYER"}
local old={WHITE_LION="SEER",MARAUDER="WARRIOR",WITCH_ELF="ASSASSIN",DISCIPLE="BLOOD_PRIEST",BLACKGUARD="SHADE",SLAYER="HAMMERER"}
local function lineOf(id) local k=lines[id];return k and (GameData.CareerLine[k] or old[k] and GameData.CareerLine[old[k]]) or 1 end
local function feed(m,d)
    if d.online~=nil then m.online=d.online end
    m.region=d.isInSameRegion
    if d.zoneNum then m.zone=d.zoneNum end
    if d.careerLine and d.careerLine~=0 then m.line=d.careerLine end
    if d.healthPercent then m.alive=d.healthPercent>0 end
    if not m.ft and d.isDistant~=nil then m.distant=d.isDistant end
    if real(d.worldObjNum) and m.id~=d.worldObjNum then
        local old=m.id
        m.id=d.worldObjNum
        if old then m.pin,m.left,m.tries=nil,nil,0 end
    end
end
local function put(new,d,slot,index)
    if not d or not d.name or d.name==L"" or not d.careerLine or d.careerLine==0 then return end
    local n=G.clean(d.name)
    if n==G.clean(GameData.Player.name) then return end
    local m=band.by[n] or {name=n,tries=0}
    m.raw,m.slot,m.index=d.name,slot,index
    feed(m,d)
    new[n]=m
end
local function roster()
    local P=GameData.Player
    local me=G.clean(P.name)
    local new={}
    if P.isInSiege or P.isInScenario then
        band.mode="scenario"
        local all=GameData.GetScenarioPlayerGroups and GameData.GetScenarioPlayerGroups() or {}
        local mine,seat
        for _,d in ipairs(all) do if (d.sgroupindex or 0)>0 and d.name and G.clean(d.name)==me then mine,seat=d.sgroupindex,d.sgroupslotnum or 6 end end
        for _,d in ipairs(all) do
            if mine and d.sgroupindex==mine and d.name and G.clean(d.name)~=me then
                local slot=d.sgroupslotnum or 1
                local index=slot>seat and slot-1 or slot
                -- The party data knows more, when it is about the same person.
                local p=PartyUtils.GetPartyMember(index)
                if p and p.name and G.clean(p.name)==G.clean(d.name) then put(new,p,slot,index)
                else put(new,{name=d.name,careerLine=lineOf(d.careerId),healthPercent=d.health,worldObjNum=d.worldObjNum,online=true,isInSameRegion=true},slot,index) end
            end
        end
        if not mine then for i=1,5 do put(new,PartyUtils.GetPartyMember(i),i,i) end end
    elseif IsWarBandActive() and PartyUtils.GetWarbandData then
        band.mode="warband"
        local found
        for g,party in ipairs(PartyUtils.GetWarbandData() or {}) do
            local seat
            for j,d in ipairs(party.players or {}) do if d.name and G.clean(d.name)==me then seat=j end end
            if seat then
                found,band.group=true,g
                for j,d in ipairs(party.players) do if j~=seat then put(new,d,j,j>seat and j-1 or j) end end
                break
            end
        end
        -- A warband that is being rebuilt can miss you for a moment. Keep the
        -- group as it was and ask again.
        if not found then band.flag=(band.retry or 0)<4;band.retry=(band.retry or 0)+1;return end
    else
        band.mode="party"
        for i=1,5 do put(new,PartyUtils.GetPartyMember(i),i,i) end
    end
    band.retry=0
    band.by=new
end
-- Health and object number of one member, without reading the whole group.
local function refresh(m)
    local d
    if band.mode=="warband" then d=band.group and PartyUtils.GetWarbandMember and PartyUtils.GetWarbandMember(band.group,m.slot)
    else d=PartyUtils.GetPartyMember(m.index) end
    if d and d.name and G.clean(d.name)==m.name then feed(m,d) end
end

---------------------------------------------------------------- distance
-- Feet come from the pins of the overhead map, 720 places at most. A found pin
-- is read ten times a second. A lost one is searched for, 128 places a frame,
-- and the last distance stands until every place was looked at.
local MAP,PINS,BUDGET="EA_Window_OverheadMapMapDisplay",720,128
local cursor,rest,grace,clock=1,0,0,0
local lastSelf,lastAlive
local want={}
local function measure(normal)
    -- Every distance is from your own body. A new one, or getting up again,
    -- makes the old numbers worthless.
    local hp=GameData.Player.hitPoints
    local alive=hp and (hp.current or 0)>0 or false
    local id=selfId()
    if id and id~=0 then
        if lastSelf and (lastSelf~=id or alive and lastAlive==false) then
            for _,m in pairs(want) do m.pin,m.left,m.ft,m.distant,m.tries=nil,nil,nil,true,0 end
            cursor,rest,grace=1,0,.5
            link.rebind=true
        end
        lastSelf=id
    end
    lastAlive=alive
    if not GetMapPointData or not DoesWindowExist(MAP) then return false end
    local open
    for _,m in pairs(want) do
        if m.pin and normal then
            local p=GetMapPointData(MAP,m.pin)
            if p and p.distance and p.name and (p.name==m.raw or G.clean(p.name)==m.name) then m.ft,m.distant=p.distance,false
            else m.pin,m.left=nil,PINS;rest=0 end
        end
        if not m.pin then open=true;m.left=m.left or PINS end
    end
    if not open or rest>0 or grace>0 then return false end
    local n=0
    while n<BUDGET do
        local p=GetMapPointData(MAP,cursor)
        if p and p.distance and p.name then
            local clean
            for _,m in pairs(want) do
                if not m.pin and (p.name==m.raw or (clean or G.clean(p.name))==m.name) then
                    m.pin,m.left,m.tries,m.ft,m.distant=cursor,nil,0,p.distance,false
                end
            end
        end
        cursor=cursor%PINS+1
        n=n+1
    end
    local more,quick=false,false
    for _,m in pairs(want) do
        if not m.pin then
            m.left=m.left-n
            if m.left<=0 then
                -- Not on the map. A few quick tries, then now and then.
                m.ft,m.distant,m.left=nil,true,nil
                m.tries=(m.tries or 0)+1
                if m.tries<6 then quick=true end
            else more=true end
        end
    end
    if not more then rest=quick and .5 or 3 end
    return more
end

---------------------------------------------------------------- the line
local LONG,GAP=60,58
local function me() return link.window.."Me" end
local function pin() return link.window.."Pin" end
local function tip() return link.window.."PinEnd" end
local function part(i) return link.window.."Line"..i end
local made,lit,settle=0,0,0
local px,py,sx,sy,count,turn
local dirty=true
local function piece(i)
    if i>made then
        for k=made+1,i do
            G.create(part(k),"G7Line")
            WindowSetScale(part(k),G.baseScale())
            WindowSetAlpha(part(k).."Body",0)
            WindowSetShowing(part(k).."Body",true)
            WindowSetShowing(part(k),true)
        end
        made=i
    end
    return part(i)
end
local function hideLine()
    for i=1,lit do WindowSetAlpha(part(i).."Body",0) end
    lit,dirty=0,true
end
local function say(text,color)
    if link.said~=text or link.tone~=color then link.said,link.tone=text,color;G.text(link.window.."Text",text,15,color) end
end
local function fade(a) if link.seen~=a then link.seen=a;WindowSetAlpha(tip(),a);WindowSetFontAlpha(tip(),a) end end
local function detach()
    if lit>0 then hideLine() end
    if real(link.id) then DetachWindowFromWorldObject(pin(),link.id) end
    link.id,link.name,link.rebind=nil,nil,nil
    WindowSetShowing(link.window,false)
    WindowSetShowing(tip(),false)
end
local function icons(line)
    local mine=G.styles.style(GameData.Player.career and GameData.Player.career.line).diamond
    local theirs=G.styles.style(line).diamond
    if link.a~=mine then link.a=mine;G.image(me(),mine,128) end
    if link.b~=theirs then link.b=theirs;G.image(tip().."Badge",theirs,128) end
end
local function attach(name,id,line)
    if not name or not real(id) then return end
    icons(line)
    if link.id==id and link.name==name and not link.rebind then return end
    if real(link.id) then DetachWindowFromWorldObject(pin(),link.id) end
    link.id,link.name,link.rebind=id,name,nil
    -- A moment to settle, or the first frame draws from the old place.
    settle,dirty,link.seen,link.said=.1,true,nil,nil
    -- The client shows and hides an attached window by itself.
    AttachWindowToWorldObject(pin(),id)
    G.text(tip().."Feet",link.db.text and name or L"",15,white)
    WindowSetShowing(tip(),true)
    WindowSetShowing(link.window,true)
end
-- ft is nil when unknown. Forced means linked by hand, maybe not in your group.
local function render(dt,ft,distant,dead,forced)
    local seen=WindowGetShowing(pin())
    local color=dead and gray or ft and (ft<=RANGE and good or bad) or gray
    link.ft,link.color=ft,color
    link.note=dead and "Dead" or ft and (ft>FAR and not forced and "Far" or ft.." ft") or (not forced and "Distant" or "")
    say(link.note,color)
    if not forced and (not ft or distant==true) then fade(0);if lit>0 then hideLine() end return end
    fade(seen and 1 or 0)
    local trail=link.db.trail
    if not seen or not forced and ft>FAR or trail=="off" or trail=="far" and not (ft and ft>RANGE) then if lit>0 then hideLine() end return end
    local base=G.baseScale()
    local tx,ty=WindowGetScreenPosition(tip())
    local mx,my=WindowGetScreenPosition(me())
    local moved=dirty or tx~=px or ty~=py or mx~=sx or my~=sy
    if moved then
        px,py,sx,sy=tx,ty,mx,my
        local dx,dy=tx-mx,ty-my
        local all=math.sqrt(dx*dx+dy*dy)/base
        local w,h=WindowGetDimensions("Root")
        count=math.min(math.floor(all/GAP),math.ceil(math.sqrt(w*w+h*h)/GAP))
        turn=math.atan2(dy,dx)*180/math.pi-90
        dx,dy=dx/base/math.max(1,all),dy/base/math.max(1,all)
        -- Overlapping pieces from you, and a last one that ends at the partner.
        for i=1,count do
            local at=GAP*i-40
            G.anchor(piece(i),"center",me(),"center",dx*at,dy*at)
        end
        G.anchor(piece(count+1),"center",tip(),"center",-dx*43,-dy*43)
    end
    local n=count+1
    local fresh=dirty or n>lit
    if fresh or link.painted~=color then
        link.painted=color
        for i=1,n do
            WindowSetTintColor(part(i).."Body",color[1],color[2],color[3])
            WindowSetDimensions(part(i).."Body",link.db.thick*2*G.scale(link),LONG)
        end
    end
    if settle>0 then settle=settle-dt end
    for i=1,n do
        local body=part(i).."Body"
        if settle<=0 and (dirty or i>lit) then WindowSetAlpha(body,1) end
        -- Set again every frame, after the layout. The client drops it otherwise.
        if dirty or i>lit then DynamicImageSetRotation(body,0) end
        DynamicImageSetRotation(body,turn)
    end
    for i=n+1,lit do WindowSetAlpha(part(i).."Body",0) end
    if settle<=0 then lit,dirty=n,false else lit=math.max(lit,n) end
end

---------------------------------------------------------------- your guard on someone
-- The target is taken at the moment you cast. It counts once the guard shows
-- on you, asked eight times in a row. Moving a guard draws the new line at once
-- and goes back if the cast did not land.
local out={}
local tanks,tankCount,nearest={},0,nil
local pick
local function mode() return link.forced and "hand" or out.name and "out" or tankCount>0 and "in" or nil end
local function wake(name) local m=band.by[name];if m then m.tries,m.left=0,nil;if not m.ft then m.pin=nil end;rest=0 else band.flag,band.wait=true,0 end;clock=0 end
local function show()
    local k=mode()
    if k=="hand" then attach(link.forced.name,link.forced.id,link.forced.line)
    elseif k=="out" then local m=band.by[out.name];attach(out.name,out.id,m and m.line or out.line)
    elseif k=="in" then pick()
    else detach() end
end
local function clearOut() out={};show() end
local function confirm(index)
    local p=out.pending
    if not p then return false end
    index=index or guardIn(own())
    if not index then return false end
    -- Still the effect of the guard before this one.
    if p.before and p.before.name~=p.name and index==p.before.index and not p.gone then return false end
    link.forced=nil
    out={name=p.name,id=p.id,line=p.line,index=index}
    wake(out.name);show()
    return true
end
local function hydrateOut()
    if not link.db.out or out.name or out.pending then return end
    local index=guardIn(own())
    if not index then return end
    for _,m in pairs(band.by) do
        if m.index and guardIn(GetBuffs(GameData.BuffTargetType.GROUP_MEMBER_START+m.index-1)) and real(m.id) then
            out={name=m.name,id=m.id,line=m.line,index=index}
            wake(m.name);show()
            return true
        end
    end
end
local function chosen()
    if TargetInfo.UpdateFromClient then TargetInfo:UpdateFromClient() end
    local unit="selffriendlytarget"
    local name,id=TargetInfo:UnitName(unit),TargetInfo:UnitEntityId(unit)
    if name and name~=L"" and name~="" and real(id) then return G.clean(name),id,TargetInfo:UnitCareer(unit) end
end
function link:Cast(spell)
    if careers[spell]==nil or not self.db.out then return end
    out.pending=nil
    local name,id,line=chosen()
    if not name then return end
    local before=out.name and {name=out.name,id=out.id,line=out.line,index=out.index} or nil
    local p={name=name,id=id,line=line,before=before,tries=8,timer=.2}
    if before then out={name=name,id=id,line=line,index=before.index};wake(name);if not self.forced then show() end end
    out.pending=p
end
function link:Effects(changes,full)
    -- No list with it: read them all.
    if type(changes)~="table" then changes,full=own(),true end
    local p=out.pending
    if out.name and out.index then
        local e=changes[out.index]
        if full and not e or e and (not e.name or e.castByPlayer~=true or careers[e.abilityId]==nil) then
            if p then out.index,p.gone=nil,true
            else
                -- A full list can also give the same guard a new number.
                local moved=full and guardIn(changes)
                if moved then out.index=moved else clearOut() end
                if self.leaving then self.leaving=nil;G.worked("guard let go") end
                return
            end
        end
    elseif not p and not out.name and guardIn(changes) then
        band.flag,band.wait=true,0
    end
    if p then local i=guardIn(changes);if i then confirm(i) end end
    if tankCount==0 and self.db.inn then for _,e in pairs(changes) do if type(e)=="table" and careers[e.abilityId]~=nil and not e.castByPlayer and e.name then band.flag,band.wait=true,0 end end end
end
local function verify(dt)
    local p=out.pending
    if not p then return end
    p.timer=p.timer-dt
    if p.timer>0 then return end
    p.timer,p.tries=.2,p.tries-1
    if confirm() or p.tries>0 then return end
    -- It never landed.
    if p.gone or not p.before then clearOut() else out=p.before;show() end
end

---------------------------------------------------------------- tanks guarding you
-- The server says it: "LibGuard:Apply:Name" and "LibGuard:Remove:Name". Your
-- own effects only help after a login or a loading screen. The closest tank is
-- the one the line goes to.
pick=function()
    nearest=nil
    for name in pairs(tanks) do
        local m=band.by[name]
        if m and m.ft and real(m.id) and (not nearest or m.ft<nearest.ft) then nearest=m end
    end
    if nearest and mode()=="in" then attach(nearest.name,nearest.id,nearest.line) end
end
local function track(name)
    if not tanks[name] then tanks[name]=true;tankCount=tankCount+1 end
    link.nobuff,link.asked=nil,0
    wake(name);pick()
end
local function untrack(name)
    if not tanks[name] then return end
    tanks[name]=nil;tankCount=tankCount-1
    if tankCount<=0 then tankCount,nearest=0,nil;show() elseif nearest and nearest.name==name then pick() end
end
local function clearTanks() tanks,tankCount,nearest={},0,nil;link.nobuff=nil;show() end
local function hydrateIn()
    if not link.db.inn or tankCount>0 then return end
    for _,e in pairs(own()) do
        local key=type(e)=="table" and not e.castByPlayer and careers[e.abilityId]
        local line=key and (GameData.CareerLine[key] or key=="BLACKGUARD" and GameData.CareerLine.SHADE)
        if line then
            -- Two tanks of that class: the server has to say which one.
            local found,twice
            for _,m in pairs(band.by) do if m.line==line then if found then twice=true end;found=m end end
            if found and not twice then track(found.name) end
        end
    end
end
local function packet(text)
    if not link.active or not link.db.inn then return end
    local action,name=tostring(text):match("^LibGuard:(%a+):([^:]+)")
    if action=="Apply" then track(towstring(name)) elseif action=="Remove" then untrack(towstring(name)) end
end
local function guardedStill(dt)
    if tankCount==0 then return end
    link.asked=(link.asked or 0)+dt
    if link.asked<2 then return end
    link.asked=0
    for _,e in pairs(own()) do if type(e)=="table" and careers[e.abilityId]~=nil and not e.castByPlayer then link.nobuff=nil;return end end
    link.nobuff=(link.nobuff or 0)+2
    if link.nobuff>5 then clearTanks() end
end

---------------------------------------------------------------- life
function link:Preview(w)
    local d=self.db
    G.show(w.."Me",d.mine)
    G.box(w,"Me",120-d.icon/2,-1-d.icon,d.icon,d.icon)
    G.image(w.."Me",G.styles.style(GameData.Player.career and GameData.Player.career.line).diamond,128)
    G.text(w.."Text","23 ft",15,good);WindowSetShowing(w,true)
end
function link:Initialize()
    G.create(self.window,self.template)
    G.create(pin(),"G17Pin")
    G.create(tip(),"G7LinkEnd",pin())
end
local function listen()
    if ror_PacketHandling and ror_PacketHandling.Register and not link.heard then link.heard=true;ror_PacketHandling.Register("LibGuard",packet) end
end
function link:OnEnable()
    local d=self.db
    self.said,self.tone,self.seen,self.a,self.b,self.painted=nil,nil,nil,nil,nil,nil
    local e=tip()
    WindowSetScale(e,G.baseScale()*G.scale(self))
    WindowSetDimensions(e,d.icon,d.icon)
    WindowSetDimensions(e.."Badge",d.icon,d.icon)
    WindowSetShowing(e.."Badge",true)
    G.anchor(e,"center",pin(),"center",0,d.drop)
    -- Your end has the same size, so the line runs from middle to middle.
    G.box(self.window,"Me",120-d.icon/2,-1-d.icon,d.icon,d.icon)
    WindowSetShowing(self.window.."Me",true);WindowSetAlpha(self.window.."Me",d.mine and 1 or 0)
    for i=1,made do WindowSetScale(part(i),G.baseScale()) end
    dirty=true
    band.flag,band.wait=true,0
    for name,fn in pairs({PLAYER_BEGIN_CAST="Cast",PLAYER_EFFECTS_UPDATED="Effects",GROUP_UPDATED="Group",BATTLEGROUP_UPDATED="Group",SCENARIO_BEGIN="Group",SCENARIO_END="Group",
        SCENARIO_GROUP_JOIN="Group",SCENARIO_PLAYERS_LIST_GROUPS_UPDATED="Group",CITY_SCENARIO_BEGIN="Group",CITY_SCENARIO_END="Group",PLAYER_ZONE_CHANGED="Area",PLAYER_RVRLAKE_CHANGED="Area",PLAYER_AREA_CHANGED="Area",
        GROUP_LEAVE="Left",SCENARIO_GROUP_LEAVE="Left",LOADING_BEGIN="Leaving",LOADING_END="Arrived"}) do
        if SystemData.Events[name] then self:RegisterEvent(name,fn) end
    end
    listen()
end
function link:OnDisable()
    if self.heard and ror_PacketHandling and ror_PacketHandling.Unregister then ror_PacketHandling.Unregister("LibGuard",packet);self.heard=nil end
    self.forced,self.leaving=nil,nil
    out,tanks,tankCount,nearest={},{},0,nil
    detach()
end
function link:Group() band.flag=true end
function link:Area() band.flag=true;rest,clock=0,0 end
function link:Left() clearTanks();band.flag=true end
function link:Leaving() if self.forced then self.forced=nil;show() end end
function link:Arrived()
    listen()
    band.flag,band.wait=true,.5
    -- Give the overhead map time to fill.
    rest,clock,cursor=math.max(rest,2),.5,1
    for _,m in pairs(band.by) do m.pin,m.left,m.tries=nil,nil,0 end
    local still
    for _,e in pairs(own()) do if type(e)=="table" and careers[e.abilityId]~=nil and not e.castByPlayer then still=true end end
    if not still then clearTanks() end
    self.rebind=true
end
function link:Refresh() end
-- Ten times a second. Asleep unless something was cast or the group changed.
function link:Tick(dt)
    verify(dt)
    guardedStill(dt)
    if self.leaving then
        self.leaving=self.leaving-dt
        if self.leaving<=0 then self.leaving=nil;G.log("The game kept your guard. Cast it on someone else to move it.") end
    end
    if band.wait>0 then band.wait=band.wait-dt end
    if band.flag and band.wait<=0 then
        local busy=mode() or out.pending
        if not busy then
            for _,e in pairs(own()) do if type(e)=="table" and careers[e.abilityId]~=nil then busy=true end end
        end
        band.flag,band.wait=false,.5
        if busy then
            roster()
            hydrateOut();hydrateIn()
            -- Someone we wait for is not in the list yet.
            local missing=out.name and not band.by[out.name]
            for n in pairs(tanks) do if not band.by[n] then missing=true end end
            if missing and (band.passes or 0)<6 then band.passes=(band.passes or 0)+1;band.flag=true else band.passes=0 end
        end
    end
end
-- Every frame while linked.
function link:Draw(dt)
    dt=dt or 0
    local k=mode()
    if not k then return end
    if G.layoutOn() then if lit>0 then hideLine() end return end
    -- Distances: only for the ones the line can go to.
    for n in pairs(want) do want[n]=nil end
    if k=="in" then for n in pairs(tanks) do want[n]=band.by[n] end
    else local n=k=="hand" and self.forced.name or out.name;want[n]=band.by[n] end
    if rest>0 then rest=rest-dt end
    if grace>0 then grace=grace-dt end
    clock=clock-dt
    local normal=clock<=0
    if next(want) and (normal or self.hunting) then
        if normal then
            clock=.1
            self.slow=(self.slow or 0)+1
            if self.slow>=5 then self.slow=0;for _,m in pairs(want) do refresh(m) end end
        end
        self.hunting=measure(normal)
        if normal and k=="in" then pick() end
    end
    local m
    if k=="in" then
        m=nearest
        if not m then if self.id then render(dt,nil,true,false,false) end return end
    else
        local o=k=="hand" and self.forced or out
        m=band.by[o.name]
        -- The number from your target is newer than the group's, until that one
        -- really changes.
        if m and real(m.id) then
            if o.base and o.base~=m.id then o.id=m.id end
            o.base=m.id
        end
        if m and o.id~=self.id or self.rebind and m and m.ft then attach(o.name,o.id,m.line) end
    end
    if not self.id then return end
    local ft=m and m.ft and math.floor(m.ft*FIX) or nil
    render(dt,ft,not ft and m and m.distant or nil,m~=nil and m.alive==false,k=="hand")
end

---------------------------------------------------------------- for the button and /warp link
function G.linkTo()
    if not link.active then G.log("Turn on Link in /warp first.");return end
    local name,id,line=chosen()
    if not name then G.log("Target a friendly player first.");return end
    link.forced={name=name,id=id,line=line}
    band.flag,band.wait=true,0
    wake(name);show()
    return true
end
-- The cast itself is seen in Cast. A line by hand makes room for it.
function G.linkSoon() if link.forced then link.forced=nil;show() end end
-- Let go: the line by hand, and the guard itself, the same way a right-click
-- on its icon does. Someone else's guard on you is theirs to take off.
function G.linkDrop()
    local any=link.forced~=nil
    link.forced=nil
    for i,e in pairs(own()) do
        if type(e)=="table" and careers[e.abilityId]~=nil and e.castByPlayer and RemoveEffect then RemoveEffect(e.effectIndex or i);any,link.leaving=true,2 end
    end
    if not any then G.log(tankCount>0 and "They are guarding you. Only they can let go." or "You are not linked to anyone.") end
    show()
    return any
end
-- The same command again lets go.
function G.linkTarget()
    if link.active and link.forced then link.forced=nil;show();G.log("Link cleared.");return end
    G.linkTo()
end
-- "out" when you guard them, "in" when they guard you, "hand" for your own line.
function G.linkKind() return mode() end
function G.linkForced() return link.forced~=nil end
-- What the Link button shows: who, their class, how far, and the color of it.
function G.linked()
    local k=mode()
    if not link.active or not k then return end
    if k=="in" then if nearest then return nearest.name,nearest.line,link.note or "",link.color end return end
    local o=k=="hand" and link.forced or out
    local m=band.by[o.name]
    return o.name,m and m.line or o.line,link.note or "",link.color
end
-- For tests.
function G.linkState() return {mode=mode(),out=out,tanks=tanks,count=tankCount,nearest=nearest,by=band.by,lit=lit,want=want} end
G:Register(link)

-- Battlefield. Both keeps and every flag of the RvR zone you are in, on one
-- strip. The game's own tracker is a bare map whose capture timers no longer
-- run. This reads the status lines the server sends for State of the Realm and
-- asks for them only while the strip is wanted.
local G=WarpUI
local m=G:NewModule("Front",{anchor={point="top",own="top",x=0,y=14}})
m.title,m.icon,m.description="Battlefield","G7City","Keeps, flags and capture timers of the RvR zone you are in."
m.template,m.width,m.height,m.interval="G9Front",272,42,.5
m.options={G.choice("show","Show it","Layout","lake",{"lake","In RvR lakes"},{"zone","In RvR zones"},{"ask","When I ask"}),
    G.flag("alerts","Say when a keep or flag is hit","Show",true),G.flag("people","Population and bonus","Show",false),
    G.flag("quiet","Flag names while quiet","Show",false),G.step("bg","Background","Layout",0,100,5,0,"%")}
local tones={[0]={186,195,207},[1]={104,170,255},[2]={255,104,96}}
local sides={[0]="Neutral",[1]="Order",[2]="Destruction"}
local gold,soft={255,205,110},{150,160,174}
local FRESH=25
local data,last,stamp,zoneAt=nil,nil,-100,nil
local want,asked,askedAt,doCall,enable=nil,nil,-100,nil,nil
local hook,unhook
local blink=false
-- What is on screen: the live status, or what the client itself knows.
local current,base,baseAt,wantedAt=nil,nil,-100,-100
local function now() return G.frameTime or 0 end
local function other(realm) return realm==1 and 2 or realm==2 and 1 or 0 end
-- Two halves of one battlefield can have different zone ids.
local function here(id)
    local z=GameData.Player.zone
    if id==z then return true end
    local pair=RoR_SoR_Static and RoR_SoR_Static.ZoneNames and RoR_SoR_Static.ZoneNames[z]
    return pair~=nil and (pair[1]==id or pair[2]==id)
end
local function campaign()
    if GameData.Player.isInScenario or GameData.Player.isInSiege or (GameData.Player.zone or 0)<=0 then return end
    local z=GetCampaignZoneData and GetCampaignZoneData(GameData.Player.zone)
    return z and z.tierId and z or nil
end
local function name(id,keep)
    if id==0 then return keep and "Keep" or "Flag" end
    local fn=keep and GetKeepName or GetObjectiveName
    local ok,text=pcall(fn or function() end,id)
    text=ok and text and tostring(G.clean(text)) or ""
    return text~="" and text or keep and "Keep" or "Flag"
end
local function clock(s) s=math.max(0,math.ceil(s));return string.format("%d:%02d",math.floor(s/60),s%60) end

-- Which feeds the client needs is one command, so the wishes of State of the
-- Realm and of this strip have to go out together.
local function send(force)
    local s=RoR_SoR and RoR_SoR.Settings
    if not s or not SendChatText or not (ChatSettings and ChatSettings.Channels and ChatSettings.Channels[0]) then return end
    local t1,t4=s.Enabled and s.ShowT1 or want=="T1",s.Enabled and s.ShowT4 or want=="T4"
    local forts=s.Enabled and s.ShowForts
    local line=(s.Enabled or want) and "]sorenable"..(t1 and " T1" or "")..(t4 and " T4" or "")..(forts and " Forts" or "") or "]sordisable"
    if line==asked and not force and now()-askedAt<8 then return end
    asked,askedAt=line,now()
    SendChatText(towstring(line),ChatSettings.Channels[0].serverCmd)
    G.worked("battlefield asked")
end
local function wish(self)
    local z=self.active and not self.hush and campaign()
    local on=z and (self.peek or self.db.show=="zone" or self.db.show=="lake" and GameData.Player.isInRvRLake)
    return on and (z.tierId==1 and "T1" or "T4") or nil
end
local function subscribe(self,force)
    -- Between two zones nothing is known yet. Wait for the next one.
    if self.active and (GameData.Player.zone or 0)<=0 then return end
    local new=wish(self)
    if new==want and not force then return end
    local before=want
    want=new
    if not new then data,last,self.ready=nil,nil,false end
    if new or before then send(force) end
    local map=G.modules.Map
    if map and map.active and map.Marks then G.call(map,"Marks") end
end

local function say(self,text)
    local n=G.modules.Notifications
    if self.db.alerts and GameData.Player.isInRvRLake and n and n.active then n:Push("battle",towstring(text)) end
end
local parts={[2]="outer door",[3]="inner door",[4]="lord"}
-- Compare with the last status of the same battlefield. Never on the first one.
local function changes(self,old,new)
    for i=1,2 do
        local a,b=old.keeps and old.keeps[i],new.keeps and new.keeps[i]
        if a and b and a.id==b.id then
            if a.realm~=b.realm then say(self,name(b.id,true).." captured by "..(sides[b.realm] or "?"))
            elseif a.status~=b.status and parts[b.status] then say(self,name(b.id,true)..", "..parts[b.status].." under attack")
            elseif parts[a.status] and b.status==1 then say(self,name(b.id,true).." is safe") end
        end
    end
    for i=1,4 do
        local a,b=old.objectives[i],new.objectives[i]
        if a and b and a.id==b.id then
            if a.realm~=b.realm and b.realm~=0 then say(self,name(b.id).." taken by "..sides[b.realm])
            elseif a.state~=b.state and b.state==4 then say(self,name(b.id).." is being taken"..(b.realm~=0 and " by "..sides[other(b.realm)] or "")) end
        end
    end
end
-- The siege screen shows door health from this table. State of the Realm fills
-- it only while its own panels are on.
local function doors(d)
    local w=SiegeWeaponGolfFireWindow
    if not w or type(w.KeepInfo)~="table" or not d.keeps or not d.keeps[1] or not d.keeps[2] then return end
    local out={}
    for i=1,2 do
        local k=d.keeps[i]
        out[other(k.realm)]={[2]=k.outerPercentage,[3]=k.innerPercentage,[4]=k.keepLordPercentage,State=k.status}
    end
    w.KeepInfo[d.zoneId]=out
end
local function take(text)
    local id=tonumber(text:match('"zoneId":(%d+)'))
    if not id or not here(id) then return end
    stamp=now()
    if text==last then return end
    local at=text:find("{",1,true)
    local new=at and RoR_SoR_Json and RoR_SoR_Json.Decode(text,at)
    if type(new)~="table" or type(new.objectives)~="table" then return end
    last=text
    new.zoneId=id
    for _,o in ipairs(new.objectives) do o.left=o.timer and o.timer>0 and o.timer<300 and o.timer or nil end
    for _,k in ipairs(new.keeps or {}) do k.left=k.safeTimer and k.safeTimer>0 and k.safeTimer<600 and k.safeTimer or nil end
    if data and data.zoneId==id then changes(m,data,new) end
    data=new
    if not (RoR_SoR and RoR_SoR.Settings and RoR_SoR.Settings.Enabled) then doors(new) end
    if not m.ready then G.worked("battlefield data") end
    m.ready=true
    m:Refresh()
end
local function listen(text,...)
    if type(text)=="string" and text:sub(1,10)=="SOR_STATUS" then
        local ok,err=pcall(take,text)
        if not ok and not m.told then m.told=true;G.log("Battlefield  "..tostring(err)) end
        -- With its panels off, State of the Realm would build hidden ones.
        if not (RoR_SoR and RoR_SoR.Settings and RoR_SoR.Settings.Enabled) then return end
    end
    return doCall(text,...)
end

-- The server sends nothing for a locked zone. Flags and their owners are known
-- to the client anyway, and in a locked zone everything belongs to one side.
local function known()
    local z=campaign()
    if not z or not GameData.Player.isInRvRLake then return end
    local zone,locked,owner=GameData.Player.zone,z.isLocked==true,z.controllingRealm or 0
    local out={zoneId=zone,objectives={},keeps={}}
    -- This call raises an error in zones without zone control.
    if GetZoneObjectivesData and GlyphDisplay and GlyphDisplay.DoesZoneHaveZoneControl and GlyphDisplay.DoesZoneHaveZoneControl(zone) then
        local ok,list=pcall(GetZoneObjectivesData,zone)
        for _,o in ipairs(ok and type(list)=="table" and list or {}) do
            if #out.objectives<4 and o.objId then
                local fine,more=pcall(GameData.GetObjectiveData or function() end,o.objId)
                local t=o.objMapTimer or 0
                out.objectives[#out.objectives+1]={id=o.objId,realm=fine and more and more.controllingRealm or locked and owner or 0,state=locked and 10 or 0,left=t>0 and t<600 and t or nil}
            end
        end
    end
    if locked then
        local three=RoR_SoR_Static and RoR_SoR_Static.ThreeObjectiveZones and RoR_SoR_Static.ThreeObjectiveZones[zone]
        if #out.objectives==0 then for i=1,three and 3 or 4 do out.objectives[i]={id=0,realm=owner,state=10} end end
        for i=1,2 do out.keeps[i]={id=0,realm=owner,status=6} end
    end
    return #out.objectives>0 and out or nil
end
local function clean(v) return v and tostring(G.clean(v)) or "" end
-- The flag you stand at, or where the war went. Replaces the game's own
-- Battlefield Objective Tracker.
local function where()
    local P=GameData.Player
    if P.isInScenario or P.isInSiege then return end
    local z=campaign()
    local o=DataUtils and DataUtils.activeObjectivesData and DataUtils.activeObjectivesData[1]
    if o and not o.isBattlefieldObjective and not o.isKeep then o=nil end
    if z and z.isLocked and not (o and o.isFortress) then
        if not o and not want then return end
        local pair=GetCampaignPairingData and GetCampaignPairingData(z.pairingId)
        local front=pair and (pair.contestedZone or 0)~=0 and clean(GetZoneName(pair.contestedZone)) or ""
        local note=front~="" and "The war is in "..front or sides[z.controllingRealm] and z.controllingRealm~=0 and "Held by "..sides[z.controllingRealm] or ""
        if o then return clean(o.name),"Locked"..(note~="" and ". "..note or ""),o.controllingRealm end
        return "Zone locked",note,0
    end
    -- An open keep has its own tracker, with the choice for loot bags.
    if not o or o.isKeep then return end
    local q,note=o.Quest and o.Quest[1],""
    if q then
        for _,c in ipairs(q.conditions or {}) do
            local t=clean(c.name)
            if t~="" then note=note..(note~="" and ", " or "")..t..((c.maxCounter or 0)>0 and " "..(c.curCounter or 0).."/"..c.maxCounter or "") end
        end
        if note=="" then note=clean(q.name) end
        if GameData.PQTimerState and q.timerState and q.timerState~=GameData.PQTimerState.NONE and DataUtils.GetPQTimerRemaining then
            note=note..(note~="" and "  " or "")..clock(DataUtils.GetPQTimerRemaining(q.timerState,q.timerValue) or 0)
        end
    end
    return clean(o.name),note,o.controllingRealm
end

-- Drawing. Every value is compared first, so a quiet battlefield costs nothing.
local drawn={}
local function put(w,k,v,fn)
    local s=drawn[w] or {}
    drawn[w]=s
    if s[k]==v then return end
    s[k]=v
    fn(v)
end
local function color(w,c) put(w,"tint",c[1]*65536+c[2]*256+c[3],function() WindowSetTintColor(w,c[1],c[2],c[3]) end) end
local function text(w,s,c) put(w,"text",s..c[1]..","..c[2],function() G.text(w,s,14,c) end) end
local function show(w,on) put(w,"show",on and true or false,function(v) WindowSetShowing(w,v) end) end
local function flag(self,w,o)
    show(w,o~=nil)
    if not o then return end
    local mine=tones[o.realm] or tones[0]
    local s=o.state
    local taking,locked=s==4,s==8 or s==9 or s==10
    color(w.."Icon",taking and blink and (tones[other(o.realm)] or gold) or mine)
    put(w.."Icon","alpha",locked and .5 or 1,function(v) WindowSetAlpha(w.."Icon",v) end)
    local note,c="",mine
    if o.left then note,c=clock(o.left),taking and gold or s==16 and gold or soft
    elseif taking or s==16 or locked then note=""
    elseif self.db.quiet then note,c=(name(o.id):match("^%S+%s*%S*") or ""):sub(1,11),soft end
    text(w.."Note",note,c)
end
local function keep(self,w,k)
    show(w,k~=nil)
    if not k then return end
    local mine=tones[k.realm] or tones[0]
    local s=k.status
    local hit=parts[s]
    color(w.."Icon",hit and blink and gold or mine)
    put(w.."Icon","alpha",s==6 and .5 or 1,function(v) WindowSetAlpha(w.."Icon",v) end)
    local pct=s==2 and k.outerPercentage or s==3 and k.innerPercentage or s==4 and k.keepLordPercentage or nil
    show(w.."Track",pct~=nil);show(w.."Bar",pct~=nil and pct>0)
    if pct then
        put(w.."Bar","width",pct,function(v) WindowSetDimensions(w.."Bar",math.max(1,math.floor(36*G.clamp(v/100,0,1)+.5)),2) end)
        color(w.."Bar",s==4 and tones[2] or gold)
    end
    local note,c="",soft
    if hit then note,c=math.floor(pct or 0).."%",gold
    elseif k.left then note=clock(k.left) end
    text(w.."Note",note,c)
end
local none={objectives={}}
local function draw(self,w,d,top,note,owner)
    d=d or none
    local objectives,keeps=d.objectives,d.keeps or {}
    keep(self,w.."Keep1",keeps[1]);keep(self,w.."Keep2",keeps[2])
    for i=1,4 do flag(self,w.."Flag"..i,objectives[i]) end
    -- Three flags sit centered like four do.
    local n=#objectives
    put(w,"flags",n,function() for i=1,4 do G.box(w,"Flag"..i,136-n*20+(i-1)*40,0,40,40) end end)
    local ranges=RoR_SoR_Static and RoR_SoR_Static.PopulationRanges or {}
    local function crowd(v) return v and tostring(ranges[v] or v) or "" end
    local on=self.db.people
    text(w.."Order",on and d.orderPopulation and "Order "..crowd(d.orderPopulation) or "",tones[1])
    text(w.."Chaos",on and d.destructionPopulation and crowd(d.destructionPopulation).." Destruction" or "",tones[2])
    local bonus=on and (d.aaoRealm or 0)>0 and (d.aaoMultiplier or 0)>0
    text(w.."Bonus",bonus and "+"..d.aaoMultiplier.."% "..sides[d.aaoRealm] or "",bonus and tones[d.aaoRealm] or soft)
    local low=on and d.orderPopulation and 60 or 42
    put(w,"low",low,function(v) G.box(w,"Where",-64,v,400,20);G.box(w,"Say",-64,v+20,400,18) end)
    text(w.."Where",top or "",owner and owner~=0 and tones[owner] or {236,239,244})
    text(w.."Say",note or "",soft)
    put(w,"size",on and 60 or 42,function(v) WindowSetDimensions(w,272,v);G.box(w,"BG",0,0,272,v) end)
    put(w.."BG","alpha",self.db.bg,function(v) WindowSetAlpha(w.."BG",v/100) end)
end
local sample={zoneId=0,orderPopulation="Warbands",destructionPopulation="Vanguard",aaoRealm=1,aaoMultiplier=40,
    keeps={{id=0,realm=1,status=2,rank=3,outerPercentage=63},{id=0,realm=2,status=1,rank=2}},
    objectives={{id=0,realm=1,state=0},{id=0,realm=2,state=4,left=94},{id=0,realm=2,state=9,left=41},{id=0,realm=0,state=0}}}
function m:Measure() self.width,self.height=272,self.db.people and 60 or 42 end
function m:Preview(w)
    for k in pairs(drawn) do if k:sub(1,#w)==w then drawn[k]=nil end end
    draw(self,w,sample)
    WindowSetShowing(w,true)
end
function m:Refresh()
    subscribe(self)
    local w=self.window
    if not data or not here(data.zoneId) or now()-stamp>FRESH then self.ready=false end
    if want and not self.ready and now()-baseAt>5 then base,baseAt=known(),now() end
    current=want and (self.ready and data or base) or nil
    local top,note,owner
    if not self.hush then top,note,owner=where() end
    local on=current~=nil or top~=nil
    -- The game's trackers stay away. Only when nothing at all comes in for a
    -- while they may help out.
    if not want or current then wantedAt=now() end
    self.covers=now()-wantedAt<20
    if G.layoutOn() then return end
    if on then draw(self,w,current,top,note,owner) end
    if WindowGetShowing(w)~=on then WindowSetShowing(w,on) end
end
function m:Tick(dt)
    local d=data
    if d and self.ready then
        for _,o in ipairs(d.objectives) do if o.left then o.left=o.left-dt;if o.left<=0 then o.left=nil end end end
        for _,k in ipairs(d.keeps or {}) do if k.left then k.left=k.left-dt;if k.left<=0 then k.left=nil end end end
    end
    if base and not self.ready then for _,o in ipairs(base.objectives) do if o.left then o.left=o.left-dt;if o.left<=0 then o.left=nil end end end end
    blink=not blink
    -- Wanted, but nothing comes in. Ask again now and then.
    if want and now()-stamp>FRESH and now()-askedAt>30 then send(true) end
    self:Refresh()
end
-- The game's trackers switch themselves on again with every change. Its events
-- end up in these functions, so this is where they are kept quiet. Everything
-- else in them, sounds and data, keeps running.
function G.frontCovers() return m.active and not m.waiting and m.covers~=false and not G.profile().stock end
local hooks={}
local function wrap(owner,key,fn)
    if type(owner)~="table" or type(owner[key])~="function" then return end
    local old=owner[key]
    local new=function(...) return fn(old,...) end
    owner[key]=new
    hooks[#hooks+1]={owner,key,old,new}
end
local keepFonts={Label={18,"font_default_sub_heading"},DuringActionQuest={14,"font_default_text_small"},DuringActionTimerValue={14,"font_clear_small"}}
local function keepLook(on)
    for k,f in pairs(keepFonts) do
        local w="EA_Window_KeepObjectiveTracker"..k
        if DoesWindowExist(w) then LabelSetFont(w,on and G.font(f[1]) or f[2],WindowUtils.FONT_DEFAULT_TEXT_LINESPACING) end
    end
end
function hook()
    wrap(EA_Window_RvRTracker,"UpdateShowing",function(old,...)
        if G.frontCovers() then G.keepHidden("EA_Window_RvRTracker") else return old(...) end
    end)
    wrap(EA_Window_BattlefieldObjectiveTracker,"UpdateTracker",function(old,...)
        if not G.frontCovers() then return old(...) end
        G.keepHidden("EA_Window_BattlefieldObjectiveTracker")
        m:Refresh()
    end)
    wrap(EA_Window_KeepObjectiveTracker,"UpdateTracker",function(old,...)
        old(...)
        local z,o=campaign(),DataUtils.activeObjectivesData and DataUtils.activeObjectivesData[1]
        if G.frontCovers() and z and z.isLocked and o and o.isKeep and not o.isFortress and DoesWindowExist("EA_Window_KeepObjectiveTracker") then
            WindowSetShowing("EA_Window_KeepObjectiveTracker",false)
        end
    end)
    keepLook(true)
end
function unhook()
    for i=#hooks,1,-1 do
        local h=hooks[i]
        if h[1][h[2]]==h[4] then h[1][h[2]]=h[3] end
        hooks[i]=nil
    end
    keepLook(false)
    if EA_Window_KeepObjectiveTracker then pcall(EA_Window_KeepObjectiveTracker.UpdateTracker) end
end
function m:Initialize()
    G.create(self.window,self.template,nil,true)
end
function m:Zoned()
    data,last,self.ready,self.peek,self.hush=nil,nil,false,nil,nil
    base,baseAt=nil,-100
    subscribe(self,true)
    self:Refresh()
end
function m:Lake() self.hush=nil;self:Refresh() end
function m:Owners() baseAt=-100;self:Refresh() end
function m:Ready() return ror_PacketHandling~=nil and RoR_SoR~=nil and RoR_SoR_Json~=nil end
function m:OnEnable()
    drawn={}
    self.waiting=not self:Ready()
    if self.waiting then return end
    if not doCall then
        doCall=ror_PacketHandling.DoCallback
        ror_PacketHandling.DoCallback=listen
    end
    if not enable and RoR_SoR.Enable then
        enable=RoR_SoR.Enable
        self.enableHook=function(...)
            if not want then asked=nil;return enable(...) end
            send(true)
            if RoR_SoR.OnSizeUpdated then RoR_SoR.OnSizeUpdated() end
        end
        RoR_SoR.Enable=self.enableHook
    end
    base,baseAt,wantedAt,self.covers=nil,-100,now(),true
    hook()
    self:RegisterEvent("LOADING_END","Zoned")
    for _,e in ipairs({"OBJECTIVE_OWNER_UPDATED","CAMPAIGN_ZONE_UPDATED"}) do if SystemData.Events[e] then self:RegisterEvent(e,"Owners") end end
    for e,fn in pairs({PLAYER_ZONE_CHANGED="Zoned",PLAYER_RVRLAKE_CHANGED="Lake"}) do if SystemData.Events[e] then self:RegisterEvent(e,fn) end end
end
function m:OnDisable()
    unhook()
    self.peek,self.hush=nil,nil
    if want then want=nil;send(true) end
    if doCall and ror_PacketHandling and ror_PacketHandling.DoCallback==listen then ror_PacketHandling.DoCallback=doCall end
    doCall=nil
    if enable and RoR_SoR and RoR_SoR.Enable==self.enableHook then RoR_SoR.Enable=enable end
    enable,self.enableHook=nil,nil
    data,last,self.ready,current,base=nil,nil,false,nil,nil
end
-- For the minimap: is there a battlefield here, and is the strip up?
function G.frontState()
    if not m.active or m.waiting or not campaign() then return end
    return want~=nil and "on" or "off"
end
-- One click brings the strip up anywhere in an RvR zone, the next puts it away.
function G.frontPeek()
    if not m.active then return end
    if not campaign() then G.log("There is no battlefield in this zone.");return end
    -- Put away means until you leave the lake or the zone, never for good.
    if want then m.peek,m.hush=nil,true else m.peek,m.hush=true,nil end
    subscribe(m)
    m:Refresh()
end
function G.frontOver()
    local w=SystemData.ActiveWindow.name
    local kind,i=w:match("Front(%a+)(%d)$")
    i=tonumber(i)
    local data=current
    if not data or not i then return end
    local lines
    if kind=="Keep" then
        local k=data.keeps and data.keeps[i]
        if not k then return end
        lines={{name(k.id,true),tones[k.realm] or tones[0]},{(sides[k.realm] or "Neutral").." keep"..(k.rank and ", rank "..k.rank or "")..(parts[k.status] and ", "..parts[k.status].." under attack" or k.status==5 and ", captured" or k.status==6 and ", locked" or "")}}
        if k.claimedByGuild and k.claimedByGuild~="" then lines[#lines+1]={"Claimed by "..tostring(k.claimedByGuild)} end
        if k.outerPercentage then lines[#lines+1]={"Outer door "..(k.outerPercentage or 0).."%, inner door "..(k.innerPercentage or 0).."%, lord "..(k.keepLordPercentage or 0).."%"} end
        if k.currentResourcePercent then lines[#lines+1]={"Supplies "..k.currentResourcePercent.."%"} end
    else
        local o=data.objectives[i]
        if not o then return end
        local s=o.state
        lines={{name(o.id),tones[o.realm] or tones[0]},{s==4 and "Being taken"..(o.realm~=0 and " by "..sides[other(o.realm)] or "") or s==16 and "Being secured" or (s==8 or s==9 or s==10) and (sides[o.realm] or "Neutral")..", locked" or s==2 and (sides[o.realm] or "Neutral")..", abandoned" or sides[o.realm] or "Neutral"}}
    end
    lines[#lines+1]={"Click for the world map. Right-click to put this away.",G.muted}
    G.tip(w,lines,Tooltips and Tooltips.ANCHOR_WINDOW_BOTTOM)
end
function G.frontOut() G.untip() end
function G.frontMap() G.untip();G.mapClick() end
function G.frontAway() G.untip();G.frontPeek() end
G:Register(m)

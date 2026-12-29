-- WarpUI 0.24.0. All registrations stay local to this addon.
WarpUI = { list={}, modules={}, version="0.24.0", brand="WarpUI", apiVersion=1, slots={"Main","Group","RvR"} }
local G=WarpUI
local routes, prototype={},{}
local floor,min,max=math.floor,math.min,math.max
function G.clamp(n,a,b) return max(a,min(b,n)) end
local function copy(v)
    if type(v)~="table" then return v end
    local t={}
    for k,x in pairs(v) do t[k]=copy(x) end
    return t
end
function G.log(msg)
    if EA_ChatWindow and EA_ChatWindow.Print then EA_ChatWindow.Print(towstring(G.brand.."  "..msg))
    elseif d then d(towstring(msg)) end
end
-- A short diary in the settings file: every error once, and which parts have
-- really worked against the live server. It is the only way to see from the
-- outside what happens in a real game. Nothing is sent anywhere.
local function diary()
    if type(WarpUISettings)~="table" then return end
    local d=WarpUISettings.diary
    if type(d)~="table" or d.version~=G.version then d={version=G.version,errors={},seen={}};WarpUISettings.diary=d end
    return d
end
function G.fault(where,err)
    local d=diary()
    if not d then return end
    err=tostring(err):sub(1,240)
    for _,e in ipairs(d.errors) do if e.where==where and e.text==err then e.count=e.count+1 return end end
    if #d.errors<30 then d.errors[#d.errors+1]={where=where,text=err,count=1,zone=GameData.Player.zone,combat=GameData.Player.inCombat==true} end
end
-- Short harmful effects the stun timer did not recognise, by name.
function G.unknown(id,name,text,left)
    local d=diary()
    if not d or not id then return end
    d.effects=d.effects or {}
    if d.effects[id]==nil then d.effects[id]={name=tostring(name or ""),text=tostring(text or ""):sub(1,160),time=math.floor(left*10)/10} end
end
function G.worked(what)
    local d=diary()
    if d then d.seen[what]=(d.seen[what] or 0)+1 end
end
function G:NewModule(key,defaults)
    -- Tolerate the pre-0.6 group extension while upgrading.
    if (key=="Party" or key=="Warband") and self.modules[key] then
        return setmetatable({legacyDuplicate=true,key=key},{__index=prototype})
    end
    assert(type(key)=="string" and key:match("^[A-Za-z][A-Za-z0-9_]*$") and not self.modules[key],"Invalid or duplicate WarpUI module")
    local m=setmetatable({key=key,title=key,description="",icon="Queue",width=240,height=52,
        defaults=defaults or {},subscriptions={},window="G5HUD"..key,view="G5Preview"..key},{__index=prototype})
    return m
end
-- Share reads for one dispatch or one scheduled HUD pass only. A nested
-- event invalidates the outer snapshot. Never cache target data across frames.
local pass,reading,targetPass=0,false,nil
local function beginPass()
    local previous=reading
    pass=pass+1
    reading=true
    return previous
end
local function endPass(previous)
    reading=previous
    if previous then pass=pass+1 end
end
function G.readTargets()
    if reading and targetPass==pass then return end
    TargetInfo:UpdateFromClient()
    if reading then targetPass=pass end
end
-- Effect stores. The client reports effects as (changes, isFullList), where an
-- empty entry means removed. Copy primitives because the client and the stock
-- trackers mutate those tables. GetBuffs runs on a target swap, after loading,
-- and as a slow safety net for a missed event. It is never polled per frame.
local RESYNC,SETTLE=5,.4
local auraClock,mark,stores=0,0,{}
local fields={"iconNum","castByPlayer","permanentUntilDispelled","stackCount","isDebuff","isHex","isCurse","isAilment","isCripple","effectIndex","abilityId"}
local function store(token)
    local s=stores[token]
    if not s then s={list={},version=0,stale=true};stores[token]=s end
    return s
end
local function write(s,k,raw)
    local e=s.list[k]
    if type(raw)~="table" or not raw.iconNum or raw.iconNum<=0 then
        s.list[k]=nil
        return e~=nil
    end
    local changed=not e
    if not e then e={};s.list[k]=e end
    for i=1,#fields do
        local f=fields[i]
        if e[f]~=raw[f] then e[f]=raw[f];changed=true end
    end
    local left=raw.duration or 0
    if not raw.permanentUntilDispelled and left>0 then
        local at=auraClock+left
        if not e.expires or math.abs(e.expires-at)>.25 then changed=true end
        e.expires=at
        if not s.nextExpiry or at<s.nextExpiry then s.nextExpiry=at end
    elseif e.expires then e.expires=nil;changed=true end
    -- Wide strings are not compared. They only feed the hover card.
    e.name,e.effectText=raw.name,raw.effectText
    local id=raw.abilityId
    if id and e.noted~=id and G.noteEffect then e.noted=id;G.noteEffect(e) end
    e.bad=(e.isDebuff or e.isHex or e.isCurse or e.isAilment or e.isCripple) and true or false
    e.index=tonumber(e.effectIndex or k) or 0
    e.seen=mark
    return changed
end
local function apply(s,changes,full)
    mark=mark+1
    local changed=false
    for k,raw in pairs(changes) do if write(s,k,raw) then changed=true end end
    if full then
        for k,e in pairs(s.list) do
            if e.seen~=mark then s.list[k]=nil;changed=true end
        end
    end
    if changed then s.version=s.version+1 end
end
function G.timeLeft(e) return e.expires and e.expires-auraClock end
function G.effectsChanged() for _,s in pairs(stores) do s.version=s.version+1 end end
function G.staleEffects() for _,s in pairs(stores) do s.stale=true end end
-- Runs before module handlers, so each effect event is stored exactly once.
local before={LOADING_END=G.staleEffects}
function before.PLAYER_EFFECTS_UPDATED(changes,full)
    local s=store(GameData.BuffTargetType.SELF)
    if type(changes)=="table" then apply(s,changes,full==true) else s.stale=true end
end
function before.PLAYER_TARGET_EFFECTS_UPDATED(kind,changes,full)
    local types=GameData.BuffTargetType
    if type(changes)=="table" and (kind==types.TARGET_FRIENDLY or kind==types.TARGET_HOSTILE) then
        apply(store(kind),changes,full==true)
    else
        store(types.TARGET_FRIENDLY).stale=true
        store(types.TARGET_HOSTILE).stale=true
    end
end
function G.effects(token)
    local s=store(token)
    local types=GameData.BuffTargetType
    local unit=token==types.TARGET_FRIENDLY and "selffriendlytarget" or token==types.TARGET_HOSTILE and "selfhostiletarget"
    if unit then
        G.readTargets()
        local id=TargetInfo:UnitEntityId(unit) or 0
        if s.id~=id then s.id,s.stale,s.settle=id,true,true end
        if id<=0 then
            if next(s.list) then s.list={};s.version=s.version+1 end
            return s
        end
    end
    if s.stale or auraClock>=(s.resync or 0) then
        apply(s,GetBuffs(token) or {},true)
        -- Read a fresh target once more in case its effects arrive late.
        s.resync=auraClock+(s.settle and SETTLE or RESYNC)
        s.stale,s.settle=false,false
    end
    return s
end
local function agePass(delta)
    auraClock=auraClock+delta
    local shift=auraClock>2000 and auraClock or 0
    auraClock=auraClock-shift
    for _,s in pairs(stores) do
        if shift>0 then
            for _,e in pairs(s.list) do if e.expires then e.expires=e.expires-shift end end
            if s.nextExpiry then s.nextExpiry=s.nextExpiry-shift end
            if s.resync then s.resync=s.resync-shift end
        end
        if s.nextExpiry and auraClock>=s.nextExpiry then
            local soonest
            for _,e in pairs(s.list) do
                local at=e.expires
                if at and at>auraClock and (not soonest or at<soonest) then soonest=at end
            end
            s.nextExpiry=soonest
            s.version=s.version+1
            s.resync=min(s.resync or 0,auraClock+.5)
        end
    end
end
local function ahead(score,e,otherScore,other)
    if score~=otherScore then return score>otherScore end
    local a,b=e.expires or 0,other.expires or 0
    if a~=b then return a<b end
    return e.index<other.index
end
-- Keep only the visible rows. No sorting or allocation when a keep lord
-- carries hundreds of effects, and no work at all when nothing changed.
function G.pickEffects(cache,s,limit,rank,option)
    local rows=cache.rows
    if not rows then rows={};cache.rows,cache.scores=rows,{} end
    if cache.source~=s or cache.version~=s.version or cache.option~=option then
        cache.source,cache.version,cache.option=s,s.version,option
        local scores,n=cache.scores,0
        for _,e in pairs(s.list) do
            local score=(not e.expires or e.expires>auraClock) and rank(e,option)
            if score then
                local at=n+1
                while at>1 and ahead(score,e,scores[at-1],rows[at-1]) do at=at-1 end
                if at<=limit then
                    n=min(n+1,limit)
                    for i=n,at+1,-1 do rows[i],scores[i]=rows[i-1],scores[i-1] end
                    rows[at],scores[at]=e,score
                end
            end
        end
        for i=#rows,n+1,-1 do rows[i]=nil end
    end
    for i=1,#rows do
        local e=rows[i]
        e.duration=e.expires and max(0,e.expires-auraClock) or 0
    end
    return rows
end
function prototype:RegisterEvent(name,method)
    local event=SystemData.Events[name]
    if not event then error("Unknown event "..name) end
    local route=routes[name]
    if not route then
        local key="Dispatch_"..name
        local symbol="WarpUI."..key
        route={symbol=symbol,event=event,handlers={}}
        G[key]=function(...)
            local prior=beginPass()
            local first=before[name]
            if first and not pcall(first,...) then G.staleEffects() end
            for m,fn in pairs(route.handlers) do
                if m.active then G.call(m,fn,...) end
            end
            endPass(prior)
        end
        routes[name]=route
    end
    local fn=method or "Refresh"
    assert(type(self[fn])=="function","Missing event method "..fn)
    if not next(route.handlers) then RegisterEventHandler(event,route.symbol) end
    route.handlers[self]=fn
    self.subscriptions[name]=true
end
function prototype:Unsubscribe()
    for key in pairs(self.subscriptions) do
        local r=routes[key]
        r.handlers[self]=nil
        if not next(r.handlers) then UnregisterEventHandler(r.event,r.symbol) end
    end
    self.subscriptions={}
end
-- One bad sample from the client must not cost a frame for the session. Skip
-- it and carry on. Repeated errors stop the module, then it restarts itself.
local lifecycle={Initialize=true,OnEnable=true}
local retries={5,15,45}
function G.call(m,fn,...)
    if not m[fn] then return true end
    if m.layoutSample and G.layoutOn() and (fn=="Refresh" or fn=="Tick" or fn=="Member") then return true end
    local ok,err=pcall(m[fn],m,...)
    if not ok then
        err=tostring(err)
        m.lastFrame,m.auraCache,m.slots=nil,nil,nil
        G.fault(m.key.." "..fn,err)
        if m.lastError~=err then m.lastError=err;G.log(m.key.." / "..fn.."  "..err) end
        if fn=="OnDisable" or fn=="Preview" then m.failure=err;return false end
        m.strikes,m.calm=(m.strikes or 0)+1,0
        if lifecycle[fn] or m.strikes>=3 then
            m.failure=err
            G.stop(m)
            m.retry=not lifecycle[fn] and retries[(m.tries or 0)+1] or nil
        end
        return false
    end
    return true
end
function G.stop(m)
    local active=m.active
    if m.inLayout then
        LayoutEditor.UnregisterWindow(m.window)
        m.inLayout=nil
    end
    m.active=false
    G.sweep=true
    m:Unsubscribe()
    if active then G.call(m,"OnDisable") end
    if DoesWindowExist(m.window) then WindowSetShowing(m.window,false) end
end
function G.profile()
    local db=WarpUISettings
    local p=db.profiles[db.index]
    if not p then p={items={},scale=100,font=1};db.profiles[db.index]=p end
    return p
end
local builtins={Look=true,Loot=true,Hits=true,Front=true,Quick=true,Clicks=true,Recap=true,Notifications=true,Quests=true,Scenario=true,Score=true,Match=true,Board=true,Book=true,Sheet=true,Power=true,Link=true,Vitals=true,Tactics=true,Morale=true,Bags=true,Mouseover=true,Tooltips=true,Tweaks=true,Actions=true,Player=true,Friendly=true,Hostile=true,Plates=true,Effects=true,PlayerBuffs=true,FriendlyBuffs=true,Cast=true,Party=true,Warband=true,Data=true,Map=true,Chat=true}
-- A module lists its settings once. Defaults, saved values, the settings
-- panel and "copy to" all read the same list.
function G.step(key,label,group,low,high,step,default,unit)
    return {key=key,label=label,group=group,kind="step",min=low,max=high,step=step,default=default,unit=unit or ""}
end
function G.flag(key,label,group,default) return {key=key,label=label,group=group,kind="toggle",default=default} end
function G.choice(key,label,group,default,...) return {key=key,label=label,group=group,kind="choice",default=default,values={...}} end
function G.color(key,label,group,default) return {key=key,label=label,group=group,kind="color",default=default} end
G.palette={{240,192,103},{236,239,244},{150,160,174},{245,79,80},{255,138,64},{250,221,90},{72,224,124},{74,201,170},{107,205,253},{86,132,246},{170,120,250},{237,100,170},{58,66,80}}
function G.tone(i) return G.palette[i] or G.palette[1] end
local function prepare(m)
    m.options=m.options or {}
    if not m.plain then
        table.insert(m.options,1,G.step("scale","Size","Layout",60,200,5,100,"%"))
        if not m.world then
            m.options[#m.options+1]=G.step("alphaIn","Opacity in combat","Layout",0,100,10,100,"%")
            m.options[#m.options+1]=G.step("alphaOut","Opacity out of combat","Layout",0,100,10,100,"%")
        end
    end
    m.tabs={}
    local seen={}
    for _,o in ipairs(m.options) do
        if o.key and m.defaults[o.key]==nil then m.defaults[o.key]=o.default end
        if not seen[o.group] then seen[o.group]=true;m.tabs[#m.tabs+1]=o.group end
    end
end
function G.fade(m,force)
    if m.world or m.plain or not m.active or not m.db.alphaIn then return end
    local a=(GameData.Player.inCombat and m.db.alphaIn or m.db.alphaOut)/100
    if G.calmLevel and G.calmKeys[m.key] then a=a*G.calmLevel end
    if G.layoutOn() then a=1 end
    if not force and (m.fadeAlpha or 1)==a then return end
    m.fadeAlpha=a
    WindowSetAlpha(m.window,a)
    WindowSetFontAlpha(m.window,a)
end
-- "Hide when nothing happens": health, target, resource and ability frames
-- fade out while you are at full health, out of combat, without a target and
-- not pointing at them. The map, chat, quests and your group stay.
G.calmKeys={Player=true,Vitals=true,Power=true,Morale=true,Tactics=true,Quick=true}
local calmAge,calmBars=0,{}
local function busy()
    local p=GameData.Player
    if p.inCombat or G.layoutOn() or not p.hitPoints or (p.hitPoints.current or 0)<(p.hitPoints.maximum or 0) then return true end
    G.readTargets()
    if (TargetInfo:UnitEntityId("selfhostiletarget") or 0)>0 or (TargetInfo:UnitEntityId("selffriendlytarget") or 0)>0 then return true end
    if G.dragging and G.dragging() then return true end
    local over=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    if over:find("^EA_ActionBar") then return true end
    local key=over:match("^G5HUD(%u%l+)")
    return key~=nil and G.calmKeys[key]==true
end
local function level(v)
    G.calmLevel=v<1 and v or nil
    for _,m in ipairs(G.list) do if m.active and G.calmKeys[m.key] then G.fade(m) end end
    for _,bar in pairs(ActionBars and ActionBars.m_Bars or {}) do
        local n=bar.GetName and bar:GetName() or bar.m_Name
        if n and DoesWindowExist(n) then
            if v<1 then
                if calmBars[n]==nil then calmBars[n]=WindowGetAlpha(n) end
                WindowSetAlpha(n,calmBars[n]*v);WindowSetFontAlpha(n,v)
            elseif calmBars[n]~=nil then WindowSetAlpha(n,calmBars[n]);WindowSetFontAlpha(n,1);calmBars[n]=nil end
        end
    end
end
function G.calmPass(dt)
    local on=G.profile().calm
    if not on and not G.calmLevel then return end
    calmAge=calmAge+dt
    if calmAge<.1 then return end
    calmAge=0
    local now=G.calmLevel or 1
    local want=on and not busy() and 0 or 1
    -- Come back at once, leave gently.
    if want>now then level(1) elseif want<now then level(math.max(0,now-.08)) end
end
function G.combatChanged() for _,m in ipairs(G.list) do G.fade(m) end end
-- Health under you hides the player frame. That is a choice, not a start.
local extras={Vitals=true}
local function recommended(m) return not extras[m.key] and (builtins[m.key] or m.defaultOn==true) or false end
function G.standard(m) return builtins[m.key]==true end
local function bind(m)
    local p=G.profile()
    local cfg=p.items[m.key]
    if not cfg then cfg={enabled=recommended(m),scale=100,detail=m.defaults.detail~=false};p.items[m.key]=cfg end
    for k,v in pairs(m.defaults) do if cfg[k]==nil then cfg[k]=copy(v) end end
    m.db=cfg
    if m.Measure then m:Measure() end
end
G.bind=bind
function G.baseScale() return InterfaceCore.GetScale() or 1 end
function G.scale(m) return G.profile().scale*m.db.scale/10000 end
function G.anchor(w,point,relative,own,x,y)
    WindowClearAnchors(w)
    WindowAddAnchor(w,point,relative,own,x,y)
end
function G.place(m)
    local w=m.window
    local rw,rh=WindowGetDimensions("Root")
    local s=G.scale(m)
    WindowSetScale(w,G.baseScale()*s)
    if m.Dock and m:Dock() then return end
    local a=m.db.anchor
    if a and a.point and a.own then
        G.anchor(w,a.point,"Root",a.own,a.x,a.y)
        return
    end
    if m.Follow and not m.db.x and m:Follow() then return end
    local x=m.db.x or m.x or 0.5
    local y=m.db.y or m.y or 0.5
    local l=G.clamp(rw*x-m.width*s/2,0,max(0,rw-m.width*s))
    local t=G.clamp(rh*y-m.height*s/2,0,max(0,rh-m.height*s))
    G.anchor(w,"topleft","Root","topleft",floor(l+.5),floor(t+.5))
end
-- Turning input off on a window also blocks everything inside it. Pass open
-- for a frame whose children must take the mouse. Those templates use
-- skipinput, so the gaps between children stay click-through.
-- Lines under a selected tab wear the accent color, whatever it is set to.
local tabs={G7Match={"Line"},G7Book={"Tab1Mark","Tab2Mark","Tab3Mark","Tab4Mark"},G7Bags={"Tab1Mark","Tab2Mark","Tab3Mark","Tab4Mark","Tab5Mark"},
    G7SheetFace={"Tab1Mark","Tab2Mark","Tab3Mark","Page1Mark","Page2Mark","Page3Mark","Page4Mark","Page5Mark"}}
local marked={}
function G.paintMarks()
    for n in pairs(marked) do
        if DoesWindowExist(n) then WindowSetTintColor(n,G.gold[1],G.gold[2],G.gold[3]) else marked[n]=nil end
    end
end
function G.create(w,template,parent,open)
    if not DoesWindowExist(w) then CreateWindowFromTemplate(w,template,parent or "Root") end
    assert(DoesWindowExist(w),"Could not create "..w)
    -- New children start at the global scale, even inside a resized frame.
    if parent and parent~="Root" then WindowSetScale(w,WindowGetScale(parent)) end
    WindowSetShowing(w,false)
    WindowSetHandleInput(w,open==true)
    for _,k in ipairs(tabs[template] or {}) do
        marked[w..k]=true
        WindowSetTintColor(w..k,G.gold[1],G.gold[2],G.gold[3])
    end
end
function prototype:Initialize()
    G.create(self.window,self.template)
end
local function startModule(m)
    bind(m)
    m.failure,m.retry,m.strikes=nil,nil,0
    if not m.db.enabled and not m.always then return end
    m.age=0
    m.lastFrame,m.auraCache,m.slots=nil,nil,nil
    if not m.created then
        if not G.call(m,"Initialize") then return end
        m.created=true
    end
    if not m.world and not m.fixed then
        if not DoesWindowExist(m.window) then m.failure="Missing module window";G.log(m.key.." missing window");return end
        G.place(m)
        local label=towstring(G.brand.." - "..m.title)
        LayoutEditor.RegisterWindow(m.window,label,label,false,false,false,nil)
        m.inLayout=true
    end
    m.active=true
    G.sweep=true
    if G.call(m,"OnEnable") then G.call(m,"Refresh") end
    if m.active then G.fade(m,(m.fadeAlpha or 1)~=1) end
end
function G.start(m)
    local ok,err=pcall(startModule,m)
    if not ok then
        m.failure=tostring(err)
        G.fault(m.key.." start",err)
        G.stop(m)
        G.log(m.key.." startup  "..m.failure)
    end
end
local function recover()
    for _,m in ipairs(G.list) do
        -- Some stock windows load after WarpUI. Attach once they exist.
        if m.waiting and m.active and m:Ready() then G.restart(m) end
        if m.retry then
            m.retry=m.retry-1
            if m.retry<=0 then
                m.tries=(m.tries or 0)+1
                G.start(m)
                if m.active then G.log(m.key.." restarted.") end
                G.redraw()
            end
        elseif (m.strikes or 0)>0 or (m.tries or 0)>0 then
            m.calm=(m.calm or 0)+1
            if m.calm>=60 then m.strikes,m.tries,m.calm=0,0,0 end
        end
    end
end
function G:Register(m)
    if m and m.legacyDuplicate then return self.modules[m.key] end
    assert(m and not self.modules[m.key] and m.template and type(m.Preview)=="function","Provide a unique key, template and Preview")
    prepare(m)
    self.modules[m.key]=m
    self.list[#self.list+1]=m
    m.registered=true
    if self.ready then G.start(m);self.redraw() end
    return m
end
function G.restart(m)
    G.stop(m)
    G.start(m)
end
function G.all()
    for _,m in ipairs(G.list) do if m.registered then G.restart(m) end end
end
function G.switch(slot,clone)
    if G.layoutOn() then return end
    if clone then WarpUISettings.profiles[slot]=copy(G.profile()) end
    WarpUISettings.index=slot
    G.migrate()
    G.all()
    G.redraw()
end
function G.reset(m)
    G.stop(m)
    G.profile().items[m.key]=nil
    G.start(m)
end
function G.defaults(undo)
    local p=G.profile()
    if undo and not p.before60 then G.log("No previous choices to restore.");return end
    local flags={}
    for _,m in ipairs(G.list) do
        if builtins[m.key] then
            local cfg=p.items[m.key]
            flags[m.key]=cfg and cfg.enabled or false
            if not cfg then bind(m);cfg=m.db end
            if undo then cfg.enabled=p.before60[m.key]==true else cfg.enabled=recommended(m) end
        end
    end
    p.before60=flags
    p.ready60=true
end
local function migrate()
    local p=G.profile()
    if not p.clean61 then G.defaults(false);p.clean61=true;p.buffHead69=true;p.stock=false end
    if not p.buffHead69 then
        local cfg=p.items.Effects
        if cfg then cfg.enabled=true;cfg.personal=true end
        p.buffHead69=true
    end
    if not p.settings70 then
        local cfg=p.items.Effects
        if cfg then cfg.filter=cfg.mine and "mine" or "smart" end
        p.settings70=true
    end
    if not p.heights75 then
        -- Rows moved down in 0.7.5. Keep a height you picked yourself.
        local a,b=p.items.Plates,p.items.Effects
        if a and a.offset==-70 then a.offset=nil end
        if b then b.offset=nil end
        p.heights75=true
    end
    if not p.scenario90 then
        -- Scenario groups start out looking like the party you already set up.
        local a=p.items.Party
        if a and not p.items.Scenario then
            local b={enabled=true}
            for _,k in ipairs({"scale","slotW","barH","badge","gap","hpText","nameColor","colorMode","color","bg","farAlpha","alphaIn","alphaOut"}) do b[k]=copy(a[k]) end
            p.items.Scenario=b
        end
        p.scenario90=true
    end
    if not p.heights76 then
        local a=p.items.Plates
        if a and a.offset==30 then a.offset=nil end
        p.heights76=true
    end
    if p.plates78 then
        -- 0.9.5 shrank nameplates. Undo that, but keep a size you picked.
        local a=p.items.Plates
        if a then
            if a.badge==28 then a.badge=nil end
            if a.barH==5 then a.barH=nil end
            if a.detail==false then a.detail=nil end
        end
        p.plates78=nil
    end
    if p.items.Plates and p.items.Plates.foes=="glass" then p.items.Plates.foes="all" end
    if p.beforeSimple and not p.link935 and p.items.Link then
        -- Guard range is the one thing a tank cannot play without.
        p.items.Link.enabled=true
    end
    p.link935=true
    if not p.sleek11 then
        -- 0.11: no panels behind HUD text, enemy plates on, red against green.
        local function drop(key,...) local t=p.items[key];if t then for _,k in ipairs({...}) do t[k]=nil end end end
        drop("Front","bg","people");drop("Mouseover","bg");drop("Control","note")
        drop("Plates","colorMode","nameColor","foes","gameBars");drop("Loot","gap")
        if p.items.Plates then p.items.Plates.hostile=true end
        p.sleek11=true
    end
    if not p.buffs932 then
        -- The old rows had no spacing by default. A gap you picked stays.
        for _,k in ipairs({"Effects","PlayerBuffs","FriendlyBuffs","HostileBuffs"}) do
            local a=p.items[k]
            if a and a.gap==0 then a.gap=nil end
        end
        p.buffs932=true
    end
    if not p.always931 then
        -- Enemy plates and empty buttons went wrong for some saved profiles.
        local a,b=p.items.Plates,p.items.Actions
        if a then a.hostile=true end
        if b then b.empties=true end
        p.always931=true
    end
    if not p.actions922 then
        local a=p.items.Actions
        if a and a.inset==4 then a.inset=2 end
        p.actions922=true
    end
    if not p.floating919 then
        for _,key in ipairs({"Party","Warband","Scenario"}) do
            local a=p.items[key]
            if a then
                a.back=false
                if a.hpText=="percent" then a.hpText="missing" end
                local raid=key=="Warband"
                if a.slotW==(raid and 139 or 191) then a.slotW=nil end
                if a.badge==(raid and 28 or 32) then a.badge=nil end
                if a.groupGap==(raid and 3 or 8) then a.groupGap=nil end
            end
        end
        p.floating919=true
    end
    if not p.plates122 then
        -- Back to plates on targets only, with the game's own names elsewhere.
        local a=p.items.Plates
        if a then a.hover,a.nameFont=nil,nil end
        p.plates122=true
    end
    if not p.warp12 then
        -- Gold was the old default. A color you picked yourself stays.
        if p.accent==1 then p.accent=nil end
        p.warp12=true
    end
    if not p.small21 then
        -- Classic is smaller out of the box. Sizes from 0.19 and 0.20 that nobody
        -- touched follow, the ones you picked stay.
        local function follow(key,k,...)
            local t=p.items[key]
            if t then for _,was in ipairs({...}) do if t[k]==was then t[k]=nil;break end end end
        end
        follow("Look","power",8,9)
        for _,k in ipairs({"Player","Friendly","Hostile"}) do follow(k,"cW",210,180);follow(k,"cH",16,21) end
        follow("Plates","cW",142,150)
        for _,k in ipairs({"Plates","Party","Warband","Scenario"}) do follow(k,"cH",8,9) end
        p.small21,p.iron20=true,nil
    end
    if not p.font211 then
        -- Classic uses the WarpUI font now. The old lettering is a choice.
        p.font211=true
    end
    if not p.heads017 then
        -- 0.13 switched the buffs on nameplates off. Back on, for enemies. Where
        -- they were still on, nothing changes.
        local a=p.items.Effects
        if a and a.enabled==false then a.enabled,a.hostile,a.friendly,a.personal=true,true,false,false end
        p.heads017=true
    end
    if not p.shade015 then
        -- A shadow behind each line is the standard again. The choice stays.
        local a=p.items.Chat
        if a and a.shape=="block" then a.shape=nil end
        p.shade015=true
    end
    if not p.haze914 then
        -- 0.9.11 to 0.9.13 saved the bar as off without being asked.
        local a=p.items.Chat
        if a and a.haze==0 then a.haze=nil end
        p.haze914=true
    end
    G.accent()
end
G.migrate=migrate
-- WarpUI was called GlassUI until 0.11.3. The small GlassUI folder next to this
-- one only loads those settings. Copy them once per character. The old ones
-- stay as they were, so going back still works.
local function copyAll(v)
    if type(v)~="table" then return v end
    local o={}
    for k,x in pairs(v) do o[k]=copyAll(x) end
    return o
end
local function adopt()
    local old,shared=GlassUISettings,GlassUIShared
    if (type(WarpUISettings)~="table" or not WarpUISettings.profiles) and type(old)=="table" and old.profiles then
        WarpUISettings=copyAll(old)
        G.adopted=true
    end
    if type(WarpUIShared)~="table" and type(shared)=="table" then WarpUIShared=copyAll(shared) end
end
function G.Initialize()
    -- Both at once would draw everything twice and fight over the same frames.
    if type(GlassUI)=="table" and GlassUI.Initialize then
        G.log("The old GlassUI is still installed. Copy the whole Interface folder from the ZIP over it, then restart the game.")
        return
    end
    adopt()
    local fresh=type(WarpUISettings)~="table" or not WarpUISettings.profiles
    if fresh then WarpUISettings={index=1,profiles={},schema=1} end
    local order={"Look","Player","Vitals","Power","Friendly","Hostile","Plates","Effects","PlayerBuffs","FriendlyBuffs","HostileBuffs","Cast","Hits","Party","Warband","Scenario","Score","Match","Board","Book","Sheet","Link","Actions","Morale","Tactics","Data","Map","Chat","Bags","Mouseover","Tooltips","Quests","Notifications","Clicks","Recap","Loot","Front","Quick","Control","Skin"}
    local list,seen={},{}
    for _,key in ipairs(order) do
        if G.modules[key] then list[#list+1]=G.modules[key];seen[key]=true end
    end
    for _,m in ipairs(G.list) do if not seen[m.key] then list[#list+1]=m end end
    G.list=list
    G.migrate()
    LayoutEditor.RegisterEditCallback(G.layoutChanged)
    local combat=SystemData.Events.PLAYER_COMBAT_FLAG_UPDATED
    if combat then RegisterEventHandler(combat,"WarpUI.combatChanged");G.combatEvent=combat end
    G.ready=true
    G.selected=0
    G.freshStart=fresh or nil
    if G.menuEntry then G.menuEntry() end
    G.all()
    if fresh and G.firstSetup then G.pendingSetup=not G.firstSetup() end
    G.openUI()
    if G.trimEditor then G.trimEditor(true) end
    if LibSlash and LibSlash.RegisterSlashCmd then
        G.slash=LibSlash.RegisterSlashCmd("glass",G.command)
        LibSlash.RegisterSlashCmd("warp",G.command)
        LibSlash.RegisterSlashCmd("edit",function() G.command("move") end)
    end
    if not LibSlash and EA_ChatWindow and EA_ChatWindow.OnKeyEnter then
        local original=EA_ChatWindow.OnKeyEnter
        G.originalEnter=original
        G.handleEnter=function(...)
            local box=EA_TextEntryGroupEntryBoxTextInput
            local line=box and box.Text and tostring(box.Text) or ""
            local args=line:match("^/glass%s+(.*)$") or line:match("^/warp%s+(.*)$")
            local edit=line:lower():match("^/edit%s*$")
            if line=="/glass" or line=="/warp" or args or edit then
                box.Text=L""
                original(...)
                G.command(edit and "move" or args or "")
                return
            end
            return original(...)
        end
        EA_ChatWindow.OnKeyEnter=G.handleEnter
    end
    WindowSetShowing("G5Launcher",not G.slash and not G.handleEnter)
    -- Start directly in the world. Only a new character sees the layouts.
    G.log("0.24.0 loaded. "..(G.adopted and "Your GlassUI settings came along. " or "")..((G.slash or G.handleEnter) and "Type /warp to configure." or "Click the logo to configure."))
end
function G.Shutdown()
    for i=#LayoutEditor.EventHandlers,1,-1 do
        if LayoutEditor.EventHandlers[i]==G.layoutChanged then table.remove(LayoutEditor.EventHandlers,i) end
    end
    if G.editing() then G.editEnd(false) end
    if G.keysOn() then G.keyDone() end
    for _,m in ipairs(G.list) do G.stop(m) end
    if G.slash and LibSlash.UnregisterSlashCmd then LibSlash.UnregisterSlashCmd("glass");LibSlash.UnregisterSlashCmd("warp");LibSlash.UnregisterSlashCmd("edit") end
    if G.handleEnter and EA_ChatWindow.OnKeyEnter==G.handleEnter then EA_ChatWindow.OnKeyEnter=G.originalEnter end
    if G.combatEvent then UnregisterEventHandler(G.combatEvent,"WarpUI.combatChanged");G.combatEvent=nil end
    if G.restoreBase then G.restoreBase(true) end
    if G.trimEditor then G.trimEditor(false) end
    G.ready=false
end
-- The client writes settings only on a clean logout. A crash or a killed game
-- would lose them, so a change is written a few seconds after the last one.
local unsaved
function G.saveSoon() unsaved=3 end
function G.savePass()
    if not unsaved or GameData.Player.inCombat then return end
    unsaved=unsaved-1
    if unsaved>0 then return end
    unsaved=nil
    if ModulesSaveSettings then ModulesSaveSettings() end
end
local elapsed,watch=0,0
local lastX,lastY,lastScale
function G.Update(dt)
    G.ticks=(G.ticks or 0)+1
    G.frameTime=(G.frameTime or 0)+(dt or 0)
    if not G.ready then return end
    -- Keep cast time independent of the HUD polling accumulator. A new
    -- cast must never inherit time from earlier frames in this batch.
    local cast=G.modules.Cast
    if cast and cast.active and cast.left and dt and dt>0 then
        G.call(cast,"Tick",dt)
    end
    local link=G.modules.Link
    if link and link.active and (link.id or G.linkKind()) then G.call(link,"Draw",dt or 0) end
    if G.editing() then G.editPass() end
    if G.hitsPass then G.hitsPass(dt or 0) end
    elapsed=elapsed+(dt or 0)
    if elapsed<.05 then return end
    local prior=beginPass()
    local delta=elapsed
    elapsed=0
    agePass(delta)
    if G.checkBase then G.checkBase(delta) end
    if G.queueOpen then G.queuePass(delta) end
    if G.calmPass then G.calmPass(delta) end
    if G.pickOpen then G.pickPass(delta) end
    if G.sliding then G.slidePass(delta) end
    watch=watch+delta
    if watch>=1 and not G.layoutOn() then
        watch=0
        G.savePass()
        recover()
        if G.pendingSetup then G.pendingSetup=not G.firstSetup() end
        local x,y=WindowGetDimensions("Root")
        local scale=G.baseScale()
        if lastX and (lastX~=x or lastY~=y or lastScale~=scale) then
            for _,m in ipairs(G.list) do
                if m.active then
                    if m.world or m.fixed then G.call(m,"Refresh") else G.place(m) end
                end
            end
        end
        lastX,lastY,lastScale=x,y,scale
    end
    for _,m in ipairs(G.list) do
        if m~=cast and m.active and m.Tick then
            m.age=(m.age or 0)+delta
            if m.age>=(m.interval or .05) then
                local age=m.age
                m.age=0
                G.call(m,"Tick",age)
            end
        end
    end
    endPass(prior)
end

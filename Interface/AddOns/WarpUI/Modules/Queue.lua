-- Map icons and the scenario queue menu. The menu only ever queues what you
-- click. Nothing here joins, accepts or leaves on its own.
local G=WarpUI
local map=G.modules.Map
local kinds={
    {key="queue",option="queueIcon",icon="G5Queue"},{key="front",option="frontIcon",icon="G7City"},{key="war",option="warIcon",icon="G7War"},{key="realm",option="realmIcon",icon="G7Flag"},{key="rank",option="rankIcon",icon="G7Trophy"},{key="mail",option="mailIcon",icon="G7Mail"},
    {key="rally",option="rallyIcon",icon="G7Horn"},{key="panel",option="panelIcon",icon="G7Gear"}
}
local idle,ready,box={195,204,215},{105,214,174},"G7QueueMenu"
local shown,waits,rally={},{},nil
local function name(k) return map.window.."Mark"..k end
local function paint(k,color,count)
    local s=shown[k]
    if not s or (s.color==color and s.count==count) then return end
    s.color,s.count=color,count
    WindowSetTintColor(name(k).."Icon",color[1],color[2],color[3])
    G.text(name(k).."Count",count or "",14)
end
-- Active queues, keyed by scenario. City sieges use the same list.
local function active()
    local data=GetScenarioQueueData and GetScenarioQueueData()
    local out,n={},0
    for i=1,(data and data.totalQueuedScenarios or 0) do
        local q=data[i]
        if q and q.id and q.id~=0 then out[q.id]=q.type or 3;n=n+1 end
    end
    for id in pairs(waits) do if not out[id] then waits[id]=nil end end
    for id in pairs(out) do waits[id]=waits[id] or G.frameTime or 0 end
    return out,n
end
local function unread()
    local m=GameData.Mailbox
    if not m then return 0 end
    return (m.PLAYER and m.PLAYER.unreadCount or 0)+(m.AUCTION and m.AUCTION.unreadCount or 0)
end
local function place(m)
    -- Chain each icon to the last one, so spacing holds at any map size.
    local side,step,last=m.db.side,0,nil
    for _,k in ipairs(kinds) do
        local on=shown[k.key] and shown[k.key].on
        if on then
            local w=name(k.key)
            if last then G.anchor(w,side=="inside" and "topright" or "bottomleft",last,"topleft",side=="inside" and 2 or 0,side=="inside" and 0 or 3)
            elseif side=="inside" then G.anchor(w,"topleft",m.window,"topleft",7,7)
            elseif side=="left" then G.anchor(w,"topleft",m.window,"topright",-4,0)
            else G.anchor(w,"topright",m.window.."Frame","topleft",4,0) end
            last=w
        end
    end
end
-- Quiet icons stay faint until you point at the map. Anything that needs you,
-- such as a queue, mail or a rally call, stays bright.
local lit,off=false,0
local function shine(m)
    local base=m.fadeAlpha or 1
    for _,k in ipairs(kinds) do
        local s=shown[k.key]
        if s then
            local a=base*((not m.db.dim or lit or s.color~=idle) and 1 or .35)
            if s.alpha~=a then s.alpha=a;WindowSetAlpha(name(k.key),a);WindowSetFontAlpha(name(k.key),a) end
        end
    end
end
local function refresh(m)
    if not next(shown) then return end
    local _,n=active()
    local mail=unread()
    local up=WindowGetShowing(m.window)
    m.marksUp=up
    local state={queue=up and m.db.queueIcon,war=up and m.db.warIcon and EA_Window_CurrentEvents~=nil,mail=up and m.db.mailIcon and mail>0,rally=up and m.db.rallyIcon and rally~=nil,panel=up and m.db.panelIcon,
        front=up and m.db.frontIcon and G.frontState and G.frontState()~=nil,realm=up and m.db.realmIcon and RoR_SoR~=nil,rank=up and m.db.rankIcon and RoR_RankedLeaderboard~=nil}
    local moved=false
    for _,k in ipairs(kinds) do
        local s=shown[k.key]
        local on=state[k.key] and true or false
        if s.on~=on then s.on=on;moved=true;WindowSetShowing(name(k.key),on) end
    end
    if moved then place(m) end
    paint("queue",n>0 and ready or idle,n>0 and tostring(n) or nil)
    paint("mail",G.gold,mail>0 and tostring(math.min(99,mail)) or nil)
    paint("rally",ready);paint("panel",idle);paint("rank",idle);paint("war",idle)
    if G.frontState then paint("front",G.frontState()=="on" and ready or idle) end
    local on=RoR_SoR and RoR_SoR.Settings and RoR_SoR.Settings.Enabled
    paint("realm",on and ready or idle)
    shine(m)
    if G.queueOpen then G.queueDraw() end
end
function G.markersOn(m)
    for _,k in ipairs(kinds) do
        local w=name(k.key)
        G.create(w,"G7MapIcon")
        WindowSetScale(w,G.baseScale()*G.scale(m))
        WindowSetHandleInput(w,true)
        G.image(w.."Icon",k.icon,64)
        shown[k.key]={on=false}
    end
    for _,e in ipairs({"SCENARIO_ACTIVE_QUEUE_UPDATED","INTERACT_UPDATED_SCENARIO_QUEUE_LIST","MAILBOX_UNREAD_COUNT_CHANGED"}) do
        if SystemData.Events[e] then m:RegisterEvent(e,"Marks") end
    end
    if SystemData.Events.RALLY_CALL_INVITE then m:RegisterEvent("RALLY_CALL_INVITE","Rally") end
    refresh(m)
end
function G.markersOff()
    G.queueClose()
    for k in pairs(shown) do if DoesWindowExist(name(k)) then WindowSetShowing(name(k),false) end end
    shown={}
end
function map:Marks() refresh(self) end
function map:Rally() rally=(G.frameTime or 0)+120;refresh(self) end
function G.markersTick(m)
    if rally and (G.frameTime or 0)>rally then rally=nil;refresh(m)
    elseif m.marksUp~=WindowGetShowing(m.window) then refresh(m) end
    local over=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    if over:sub(1,#m.window)==m.window or G.queueOpen then lit,off=true,0 else off=off+1;if off>=2 then lit=false end end
    shine(m)
end
local function which() return SystemData.ActiveWindow.name:match("^G5HUDMapMark(%a+)$") end
function G.markerOver()
    local k=which()
    if not k then return end
    lit,off=true,0;shine(map)
    WindowSetTintColor(name(k).."Bg",52,58,68)
    if k=="queue" then G.queueShow();return end
    if k=="front" then G.tip(name(k),{{"Battlefield",G.gold},{"Keeps, flags and timers of this zone."},{"Click to show or put away.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_LEFT);return end
    if k=="realm" then G.tip(name(k),{{"State of the Realm",G.gold},{"Keeps, objectives and forts for every zone."},{"Click to show or hide. Right-click for options.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_LEFT);return end
    if k=="war" then G.tip(name(k),{{"War report",G.gold},{"Where the fighting is right now. Closed while you are in combat.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_LEFT);return end
    if k=="rank" then G.tip(name(k),{{"Ranked leaderboard",G.gold},{"Season standings and ranked queue."}},Tooltips and Tooltips.ANCHOR_WINDOW_LEFT);return end
    local text=k=="mail" and unread().." unread in your mailbox" or k=="rally" and "Rally call. Click to join." or G.brand.." settings"
    G.tip(name(k),{{text}},Tooltips and Tooltips.ANCHOR_WINDOW_LEFT)
end
function G.markerOut()
    local k=which()
    if k then WindowSetTintColor(name(k).."Bg",14,17,22) end
    if k~="queue" then G.untip() end
end
function G.markerClick()
    local k=which()
    if k=="queue" then G.mapQueue()
    elseif k=="panel" then G.untip();G.toggle()
    elseif k=="front" then G.untip();G.frontPeek()
    elseif k=="war" and EA_Window_CurrentEvents then G.untip();EA_Window_CurrentEvents.ToggleShowing()
    elseif k=="realm" and RoR_SoR and RoR_SoR.Toggle then RoR_SoR.Toggle();G.untip();refresh(map)
    elseif k=="rank" and RoR_RankedLeaderboard then G.untip();RoR_RankedLeaderboard.ToggleAdvancedWarWindow()
    elseif k=="rally" and rally then BroadcastEvent(SystemData.Events.RALLY_CALL_JOIN);rally=nil;G.untip();refresh(map) end
end
function G.markerAlt()
    local k=which()
    if k=="queue" then G.mapQueue() elseif k=="realm" and RoR_SoR and RoR_SoR.OnTabRBU then G.untip();RoR_SoR.OnTabRBU() end
end
-- Queue menu
local rows,grace,second={},0,0
local function mayGroup()
    local p=GameData.Player
    return p.isGroupLeader==true or p.isWarbandAssistant==true
end
local function info(id)
    local all=EA_Window_ScenarioLobby and EA_Window_ScenarioLobby.SC_queue_Data
    return all and all[id] or nil
end
local function collect()
    local on=active()
    rows={}
    local listed={}
    for i=1,40 do
        local q=GameData.ScenarioQueueData and GameData.ScenarioQueueData[i]
        if not q then break end
        local id=q.id
        if id and id~=0 and not listed[id] then listed[id]=true;rows[#rows+1]={id=id,on=on[id]} end
    end
    for id,kind in pairs(on) do if not listed[id] then rows[#rows+1]={id=id,on=kind} end end
    local at={}
    for i,r in ipairs(rows) do at[r]=i end
    table.sort(rows,function(a,b)
        if (a.on~=nil)~=(b.on~=nil) then return a.on~=nil end
        return at[a]<at[b]
    end)
end
local function clock(s) return string.format("%d:%02d",math.floor(s/60),math.floor(s)%60) end
local function wait()
    local first
    for _,t in pairs(waits) do if not first or t<first then first=t end end
    G.text(box.."Wait",first and "waiting "..clock((G.frameTime or 0)-first) or "",14,ready)
end
function G.queueDraw()
    collect()
    local n=math.min(10,#rows)
    local group=G.queueGroup and mayGroup()
    for i=1,10 do
        local w,r=box.."Row"..i,rows[i]
        WindowSetShowing(w,i<=n)
        if i<=n then
            local d=info(r.id)
            local usable=not d or d.Enabled~=false
            local blocked=not r.on and (not usable or (group and d and d.AllowGroupQueue==false))
            r.blocked=blocked
            local need={}
            if d then
                if d.TankIncentive then need[#need+1]="T" end
                if d.HealerIncentive then need[#need+1]="H" end
                if d.DpsIncentive then need[#need+1]="D" end
            end
            G.text(w.."Label",GetScenarioName(r.id) or L"?",16,blocked and {105,114,127} or nil)
            local words={T="Tank",H="Healer",D="DPS"}
            G.text(w.."Bonus",#need==0 and "" or "+ "..(#need==1 and words[need[1]] or table.concat(need," ")),14,G.gold)
            G.text(w.."Action",r.on and "Leave" or blocked and "-" or "Join",16,r.on and {255,150,122} or blocked and {105,114,127} or ready)
            WindowSetShowing(w.."Mark",r.on~=nil)
        end
    end
    local y=36+math.max(1,n)*32
    G.text(box.."Title",#rows==0 and "No scenarios listed yet" or "Scenarios",18)
    G.anchor(box.."Mode","topleft",box,"topleft",6,y)
    G.anchor(box.."Lobby","topleft",box,"topleft",148,y)
    G.text(box.."ModeLabel",group and "As group" or mayGroup() and "Solo" or "Solo only",16,group and ready or G.muted)
    G.text(box.."LobbyLabel",#rows>10 and "All "..#rows or "Open lobby",16,G.gold)
    WindowSetDimensions(box,290,y+34)
    WindowSetDimensions(box.."Edge",290,y+34)
    WindowSetDimensions(box.."BG",288,y+32)
    wait()
end
function G.queueShow()
    if not map.active or G.layoutOn() then return end
    G.create(box,"G7Queue")
    WindowSetHandleInput(box,true)
    WindowSetScale(box,G.baseScale()*G.scale(map))
    local right=map.db.side=="right"
    G.anchor(box,right and "topright" or "topleft",name("queue"),right and "topleft" or "topright",right and 4 or -4,0)
    -- Keep the menu on screen if the map sits near the left edge.
    local x=WindowGetScreenPosition(name("queue"))
    if not right and x and x<300*G.baseScale()*G.scale(map) then G.anchor(box,"bottomleft",name("queue"),"topleft",0,4) end
    grace,second,G.queueOpen=.3,0,true
    G.queueDraw()
    WindowSetShowing(box,true)
end
function G.queueClose()
    G.queueOpen=false
    if DoesWindowExist(box) then WindowSetShowing(box,false) end
end
function G.queuePass(dt)
    local over=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    if over:sub(1,#box)==box or over==name("queue") then grace=.3 else grace=grace-dt end
    if grace<=0 or not map.active or G.layoutOn() then G.queueClose();return end
    second=second+dt
    if second>=1 then second=0;wait() end
end
function G.queueClick()
    local id=SystemData.ActiveWindow.name:sub(#box+1)
    if id=="Lobby" then G.queueClose();G.mapQueue();return end
    if id=="Mode" then
        if mayGroup() then G.queueGroup=not G.queueGroup;G.queueDraw() end
        return
    end
    local r=rows[tonumber(id:match("^Row(%d+)$") or 0)]
    if not r or r.blocked then return end
    local e=SystemData.Events
    if r.on==4 then BroadcastEvent(e.CITY_CAPTURE_LEAVE_QUEUE);return end
    GameData.ScenarioQueueData.selectedId=r.id
    if r.on then BroadcastEvent(e.INTERACT_LEAVE_SCENARIO_QUEUE)
    elseif G.queueGroup and mayGroup() then BroadcastEvent(e.INTERACT_GROUP_JOIN_SCENARIO_QUEUE)
    else BroadcastEvent(e.INTERACT_JOIN_SCENARIO_QUEUE) end
end

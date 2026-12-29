-- Zone control and the city siege race, as two slim bars under the minimap.
-- Both read what the stock bars read, and hovering shows the stock details.
local G=WarpUI
local map=G.modules.Map
local thick=4
local order,chaos,wide={86,150,240},{224,72,66},0
local function win() return map.window.."Realm" end
local last={}
local function row(k,on,a,b,note)
    local w=win()..k
    local s=last[k] or {}
    last[k]=s
    if s.on~=on then s.on=on;WindowSetShowing(w,on) end
    if not on then return end
    if s.a==a and s.b==b and s.note==note then return end
    s.a,s.b,s.note=a,b,note
    local left,right=G.clamp(a,0,100),G.clamp(b,0,100)
    local half=math.floor((wide-2)/2)
    -- Each side fills from its own edge toward the middle.
    G.fill(w.."Order",left/100,half,thick,order)
    G.fill(w.."Chaos",right/100,half,thick,chaos)
    G.text(w.."A",math.floor(a+.5).."%",14,order)
    G.text(w.."B",math.floor(b+.5).."%"..(note or ""),14,chaos)
end
local function share(p)
    if not p or not p.curVal or not p.maxVal or p.maxVal<=0 then return 0 end
    return 100*p.curVal/p.maxVal
end
local function short(minutes)
    if not minutes or minutes<=0 then return "" end
    if minutes<60 then return "  "..math.ceil(minutes).."m" end
    if minutes<1440 then return "  "..math.floor(minutes/60+.5).."h" end
    return "  "..math.floor(minutes/1440+.5).."d"
end
-- The expedition to the Land of the Dead. Only there while one is running.
local function tomb()
    local kind=GameData.RRQDisplayType and GameData.RRQDisplayType.ERRQDISPLAY_TOMB_KINGS
    if not kind or not RRQProgressBar or not RRQProgressBar.GetFirstQuestDataOfType then return end
    return RRQProgressBar.GetFirstQuestDataOfType(kind)
end
G.tombData=tomb
local function city()
    return RRQProgressBar and RRQProgressBar.GetFirstQuestDataOfType and RRQProgressBar.GetFirstQuestDataOfType(4) or nil
end
function map:Realm()
    if not DoesWindowExist(win()) then return end
    local d=self.db
    local zone=d.zoneBar and GetCampaignZoneData and GetCampaignZoneData(GameData.Player.zone) or nil
    local a,b,note=0,0,nil
    if zone then
        local none=GameData.Realm and GameData.Realm.NONE or 0
        if zone.tierId==1 or zone.controllingRealm~=none then
            a,b=zone.controlPoints and zone.controlPoints[1] or 0,zone.controlPoints and zone.controlPoints[2] or 0
        elseif GetRewardPools then a,b=GetRewardPools() end
        if zone.isLocked then
            note="  lock"
            -- A locked zone belongs to one side. Show whose.
            if zone.controllingRealm==1 then a,b=100,0 elseif zone.controllingRealm==2 then a,b=0,100 end
        end
    end
    row("Zone",zone~=nil,a or 0,b or 0,note)
    local c=d.cityBar and city() or nil
    local p=c and c.realmProgress or {}
    row("City",c~=nil,share(p[1]),share(p[2]),c and short(c.minutesUntilUnpause) or nil)
    local t=d.tombBar and tomb() or nil
    p=t and t.realmProgress or {}
    row("Tomb",t~=nil,share(p[1]),share(p[2]),t and t.paused and short(t.minutesUntilUnpause) or nil)
    if t then
        local c=t.realmWithAccess==1 and order or t.realmWithAccess==2 and chaos or {186,195,207}
        WindowSetTintColor(win().."TombIcon",c[1],c[2],c[3])
        local down=(zone and 20 or 0)+(c and d.cityBar and city() and 20 or 0)
        if self.tombY~=down then self.tombY=down;G.anchor(win().."Tomb","topleft",win(),"topleft",0,down) end
    end
    local step=zone and 20 or 0
    if self.cityY~=step then self.cityY=step;G.anchor(win().."City","topleft",win(),"topleft",0,step) end
end
function G.realmOn(m)
    local d,w=m.db,win()
    last,m.cityY,m.tombY={},nil,nil
    if not d.zoneBar and not d.cityBar and not d.tombBar then if DoesWindowExist(w) then WindowSetShowing(w,false) end;return end
    G.create(w,"G7Realm",m.window,true)
    local width=d.mapW+4
    wide=width-118
    local y=d.mapH+7+(d.detail and 25 or 0)+((d.clock or d.fps) and 22 or 0)
    G.anchor(w,"topleft",m.window,"topleft",0,y)
    WindowSetDimensions(w,width,60)
    for _,k in ipairs({"Zone","City","Tomb"}) do
        WindowSetDimensions(w..k,width,18)
        local r,e=w..k,G.line(w,1)
        local tall=G.snap(w,6)
        G.box(r,"Track",G.snap(w,56),G.snap(w,6),G.snap(w,wide),tall)
        thick=tall-2*e
        G.anchor(r.."Order","topleft",r.."Track","topleft",e,e)
        G.anchor(r.."Chaos","topright",r.."Track","topright",-e,e)
        G.box(w..k,"A",18,0,36,18)
        G.box(w..k,"B",width-60,0,60,18)
    end
    WindowRegisterCoreEventHandler(w.."Zone","OnLButtonUp","WarpUI.frontPeek")
    WindowSetShowing(w,true)
    for _,e in ipairs({"CAMPAIGN_ZONE_UPDATED","RVR_REWARD_POOLS_UPDATED","RRQ_LIST_UPDATED","PLAYER_ZONE_CHANGED"}) do
        if SystemData.Events[e] then m:RegisterEvent(e,"Realm") end
    end
    m:Realm()
end
function G.realmOff() if DoesWindowExist(win()) then WindowSetShowing(win(),false) end end
function G.realmOver()
    local w=SystemData.ActiveWindow.name
    local ok=false
    -- The stock hover text looks its bar up by window id.
    if w==win().."Zone" and ThreePartBar and ThreePartBar.OnMouseoverCallback and DoesWindowExist("EA_Window_ZoneControlContainer") then
        WindowSetId(w,WindowGetId("EA_Window_ZoneControlContainer"))
        ok=pcall(ThreePartBar.OnMouseoverCallback)
    elseif w==win().."City" and ror_rrq and RoR_Window_RRQTracker and RoR_Window_RRQTracker.UpdateRRQWindowID then
        WindowSetId(w,RoR_Window_RRQTracker.UpdateRRQWindowID)
        ok=pcall(ror_rrq.DefaultOnMouseoverCallback)
    end
    if w==win().."Tomb" then
        local t=tomb()
        local p=t and t.realmProgress or {}
        local who=t and (t.realmWithAccess==1 and "Order" or t.realmWithAccess==2 and "Destruction")
        G.tip(w,{{"Land of the Dead",G.gold},{who and who.." can enter the tombs right now." or "Neither side has access yet. Resources from RvR open the way."},
            {"Order "..math.floor(share(p[1])+.5).."%, Destruction "..math.floor(share(p[2])+.5).."%"},{"Right-click to hide",G.muted}})
        return
    end
    if not ok then G.tip(w,{{w==win().."Zone" and "Zone control" or "City siege progress",G.gold},{"Order on the left, Destruction on the right."},{"Right-click to hide",G.muted}}) end
end
function G.realmHide()
    local w=SystemData.ActiveWindow.name
    local zone=w==win().."Zone"
    local grave=w==win().."Tomb"
    if not zone and not grave and w~=win().."City" then return end
    G.untip()
    map.db[zone and "zoneBar" or grave and "tombBar" or "cityBar"]=false
    G.restart(map);G.redraw()
    G.log((zone and "Zone control" or grave and "Land of the Dead" or "City siege").." bar hidden. Turn it back on in /warp, Minimap, Realm.")
end
function G.realmOut() G.untip() end

-- Keep native influence hit testing, reward tooltip, PQ events and location
-- localization. Only swap the artwork if the three reward thresholds exist.
local loc="EA_Window_PublicQuestTrackerLocation"
local ib="EA_Window_PublicQuestTrackerInfluenceBar"
local skin,labels,parts={},{},{}
local function restoreChapter()
    for w,a in pairs(skin) do if DoesWindowExist(w) then WindowSetAlpha(w,a) end end
    for w,c in pairs(labels) do
        if DoesWindowExist(w) then
            LabelSetFont(w,"font_default_text_small",WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
            LabelSetTextColor(w,c[1],c[2],c[3])
        end
    end
    for w in pairs(parts) do if DoesWindowExist(w) then G.show(w,false) end end
    skin,labels,parts={},{},{}
end
local function silence(w)
    if DoesWindowExist(w) and not skin[w] then
        skin[w]=WindowGetAlpha and WindowGetAlpha(w) or 1
        WindowSetAlpha(w,0)
    end
end
local function piece(id,parent)
    local w="G922Inf"..id
    if not parts[w] or not DoesWindowExist(w) then
        G.create(w,"G7Fill",parent)
        parts[w]=true
    end
    return w
end
local function chapter()
    local src=EA_Window_PublicQuestTracker
    if not map.active or not map.db.chapter or G.profile().stock or not (src and src.GetLocalAreaInfluenceID and DataUtils and DataUtils.GetInfluenceData and DoesWindowExist(ib)) then return restoreChapter() end
    local id=src.GetLocalAreaInfluenceID()
    local data=id and id>0 and DataUtils.GetInfluenceData(id)
    local levels=data and data.rewardLevel
    if not levels or not data.curValue then return restoreChapter() end
    local last=0
    for i=1,3 do
        local cap=levels[i] and levels[i].amountNeeded
        if not cap or cap<=last then return restoreChapter() end
        last=cap
    end
    local width=math.floor((WindowGetDimensions(ib)-24)/3)
    if width<10 then return restoreChapter() end
    last=0
    for i=1,3 do
        local cap=levels[i].amountNeeded
        local track,fill=piece("Rail"..i,ib),piece("Progress"..i,ib)
        G.anchor(track,"topleft",ib,"topleft",10+(i-1)*(width+2),3)
        G.fill(track,1,width,7,{15,19,26})
        G.anchor(fill,"topleft",track,"topleft",1,1)
        G.fill(fill,(data.curValue-last)/(cap-last),width-2,5,data.curValue>=cap and G.gold or {104,207,197})
        last=cap
    end
    for _,suffix in ipairs({"Fill","Background","LeftCap","RightCap","FillReward1","FillReward2","FillReward3"}) do silence(ib..suffix) end
    if DoesWindowExist(loc) then
        for _,suffix in ipairs({"PairingLabel","ChapterLabel"}) do
            local w=loc..suffix
            if DoesWindowExist(w) and not labels[w] then
                labels[w]=LabelGetTextColor and {LabelGetTextColor(w)} or {11,192,185}
                LabelSetFont(w,G.font(15),WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
                local c=suffix=="ChapterLabel" and G.gold or G.muted
                LabelSetTextColor(w,c[1],c[2],c[3])
            end
        end
        local flag=piece("Flag",loc)
        G.image(flag,"G7Flag",64);WindowSetDimensions(flag,16,16)
        G.anchor(flag,"center",loc,"center",0,0)
        G.show(flag,true);silence(loc.."PublicQuestIcon")
    end
end
function map:Chapter()
    local ok,err=pcall(chapter)
    if not ok then restoreChapter();G.log("Chapter strip  "..tostring(err)) end
end
function G.chapterOn(m)
    for _,e in ipairs({"PLAYER_AREA_CHANGED","PLAYER_INFLUENCE_UPDATED","PLAYER_INFLUENCE_RANK_UPDATED","PUBLIC_QUEST_ADDED","PUBLIC_QUEST_REMOVED"}) do
        if SystemData.Events[e] then m:RegisterEvent(e,"Chapter") end
    end
    m:Chapter()
end
G.chapterOff=restoreChapter

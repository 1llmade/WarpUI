-- Menu destinations adapted from WarBoard_GameMenu. No WarBoard dependencies.
local G=WarpUI
local menu={
 {"Abilities","AbilitiesWindow","Abilities"},{"BackPack","EA_Window_Backpack","Backpack"},
 {"Character","CharacterWindow","Character"},{"ToK","TomeWindow","Tome of Knowledge"},
 {"MainMenu","MainMenuWindow","Main menu"},{"OpenParty","EA_Window_OpenParty","Open parties"},
 {"CustomizeInterface","SettingsWindowTabbed","Customize interface"},
 {"Guild","GuildWindow","Guild"},{"HelpElement","EA_Window_Help","Help"}
}
local bar=G:NewModule("Data")
bar.title,bar.icon,bar.description="Bottom bar","Coin","Ranks, main menu, currency and local time."
bar.width,bar.height,bar.template,bar.interval=1080,38,"G5Data",1
bar.fixed,bar.defaultOn,bar.detailText=true,not WarBoard,"Silver and brass"
bar.options={G.step("height","Bar height","Layout",30,56,2,38," px"),G.step("bg","Background","Layout",0,100,2,86,"%"),
    G.flag("ranks","Career and renown rank","Show",true),G.flag("percent","Rank percentages","Show",true),G.flag("menu","Menu icons","Show",true),
    G.flag("money","Money","Show",true),G.flag("detail","Silver and brass","Show",true),G.flag("clock","Clock","Show",true),
    G.choice("hours","Clock format","Show","24",{"24","24 hour"},{"12","12 hour"})}
function G.clockText(t,hours)
    local h,m=math.floor(t/3600)%24,math.floor(t/60)%60
    if hours~="12" then return string.format("%02d:%02d",h,m) end
    return string.format("%d:%02d %s",(h+11)%12+1,m,h<12 and "am" or "pm")
end
local toggles={"ToggleAbilitiesWindow","ToggleBackpackWindow","ToggleCharacterWindow",
    "ToggleTomeWindow","ToggleMenuWindow","ToggleOpenPartyWindow","ToggleSettingsWindow",
    "ToggleGuildWindow","ToggleHelpWindow"}
local function item()
    if not bar.active then return end
    local name=SystemData.ActiveWindow.name
    for i,b in ipairs(menu) do
        local key=bar.window.."Key"..i
        if name==key or name==key.."Icon" then return key,b,i end
    end
end
function G.menuClick()
    local n,b,i=item()
    if not n then return end
    local fn=MenuBarWindow and MenuBarWindow[toggles[i]]
    if i==7 and MainMenuWindow and MainMenuWindow.OnOpenCustomizeInterfaceWindow then
        fn=MainMenuWindow.OnOpenCustomizeInterfaceWindow
    elseif i==5 and MainMenuWindow and MainMenuWindow.ToggleShowing then
        fn=MainMenuWindow.ToggleShowing
    end
    if type(fn)=="function" and pcall(fn) then return end
    if DoesWindowExist(b[2]) then WindowUtils.ToggleShowing(b[2])
    else G.log(b[3].." is unavailable.") end
end
-- Use the same client setting as ActionBarQuickLock. It belongs to
-- the game, so changing profiles or turning the skin off must not flip it.
function G.slotLocked()
    local ui=SystemData.Settings and SystemData.Settings.Interface
    if ui then return ui.lockActionBars end
end
local lock="G67SlotLock"
local function dismiss()
    if bar.open then WindowSetShowing(lock,false) end
    bar.open,bar.overKey,bar.overLock,bar.grace=false,false,false,nil
end
local function paintLock()
    if not bar.open then return end
    local locked=G.slotLocked()
    G.image(lock.."Icon",locked and "G67Closed" or "G67Open",64)
    local c=bar.overLock and G.gold or (locked and {236,239,244} or {127,222,193})
    WindowSetTintColor(lock.."Icon",c[1],c[2],c[3])
    G.text(lock.."Label",locked and "Unlock slots" or "Lock slots",16,c)
    bar.lockState=locked
end
local function reveal()
    bar.grace,bar.overKey,bar.open=nil,true,true
    WindowSetShowing(bar.window.."Tip",false)
    paintLock()
    WindowSetShowing(lock,true)
end
function G.lockEnter()
    if not bar.open then return end
    bar.overLock,bar.grace=true,nil
    paintLock()
end
function G.lockLeave()
    bar.overLock,bar.grace=false,.28
    paintLock()
end
function G.lockClick()
    if bar.active and bar.open then G.setSlotLock() end
end
local function updateLock(dt)
    if not bar.open then return end
    if not bar.active or G.layoutOn() or not WindowGetShowing(bar.window) then dismiss();return end
    if bar.lockState~=G.slotLocked() then paintLock() end
    if not bar.overKey and not bar.overLock then
        bar.grace=(bar.grace or .28)-dt
        if bar.grace<=0 then dismiss() end
    end
end
function G.setSlotLock(value)
    local ui=SystemData.Settings and SystemData.Settings.Interface
    if not ui then G.log("Action bar settings are not ready.");return end
    if value==nil then value=not ui.lockActionBars end
    if ui.lockActionBars~=value then
        ui.lockActionBars=value
        BroadcastEvent(SystemData.Events.USER_SETTINGS_CHANGED)
        local actions=G.modules.Actions
        if actions and actions.active then G.call(actions,"Refresh") end
    end
    paintLock()
    G.redraw()
end
local function flagged() local p=GameData.Player;return p.rvrPermaFlagged==true or p.rvrZoneFlagged==true end
local function tone(n,b)
    if b==menu[3] and flagged() then WindowSetTintColor(n.."Icon",255,110,96) else WindowSetTintColor(n.."Icon",239,242,246) end
end
function G.menuAlt()
    local n,b=item()
    if not n then return end
    if b==menu[5] then G.toggle()
    elseif b==menu[6] then BroadcastEvent(SystemData.Events.TOGGLE_SOCIAL_WINDOW)
    -- Flagging for RvR and leaving a group live in your own menu, which has no
    -- other way in while your player frame is hidden and you are not in a party.
    elseif b==menu[3] and PlayerWindow and PlayerWindow.ShowMenu then
        local ok,err=pcall(PlayerWindow.ShowMenu)
        if not ok then G.log("Player menu  "..tostring(err)) end
    end
end
function G.menuEnter()
    local n,b=item()
    if not n then return end
    WindowSetTintColor(n.."Icon",244,197,112)
    if b==menu[5] then reveal();return end
    local hint=b==menu[6] and "   /   Right-click for Social" or b==menu[3] and (flagged() and "   /   RvR flagged" or "").."   /   Right-click to flag for RvR or leave the group" or ""
    if bar.open then return end
    G.text(bar.window.."Tip",b[3]..hint,16)
    WindowSetShowing(bar.window.."Tip",true)
end
function G.menuLeave()
    local n,b=item()
    if b==menu[5] then bar.overKey=false;bar.grace=.28 end
    if n then tone(n,b);WindowSetShowing(bar.window.."Tip",false) end
end
local function layout(w,width)
    local d=bar.db
    local tall=d.height
    local mid=math.floor((tall-38)/2)
    WindowSetDimensions(w,width,tall)
    WindowSetDimensions(w.."BG",width,tall)
    WindowSetAlpha(w.."BG",d.bg/100)
    WindowSetAlpha(w.."Edge",d.bg/100)
    for _,k in ipairs({"Level","XP","XPTrack","Rank","RP","RPTrack"}) do G.show(w..k,d.ranks) end
    for _,k in ipairs({"LevelPct","RankPct"}) do G.show(w..k,d.ranks and d.percent) end
    for k,x in pairs({Level=20,LevelPct=69,Rank=162,RankPct=211}) do G.anchor(w..k,"topleft",w,"topleft",x,1+mid) end
    for k,x in pairs({XP=20,XPTrack=20,RP=162,RPTrack=162}) do G.anchor(w..k,"topleft",w,"topleft",x,31+mid) end
    G.show(w.."Coin",d.money);G.show(w.."Money",d.money)
    G.show(w.."Sep",d.money and d.clock);G.show(w.."Clock",d.clock)
    WindowSetDimensions(w.."Clock",76,38)
    WindowSetDimensions(w.."Edge",width,1)
    for i,b in ipairs(menu) do
        local key=w.."Key"..i
        G.anchor(key,"topleft",w,"topleft",math.floor((width-324)/2)+(i-1)*36,1+mid)
        G.show(key,d.menu)
        G.image(key.."Icon",(i>7 and "G54" or "G5")..b[1],64)
        WindowSetTintColor(key.."Icon",239,242,246)
        WindowSetHandleInput(key,w==bar.window)
    end
    G.anchor(w.."Coin","topright",w,"topleft",-271,10+mid)
    G.anchor(w.."Money","topright",w,"topleft",-245,0+mid)
    G.anchor(w.."Sep","topright",w,"topleft",-96,11+mid)
    G.anchor(w.."Clock","topright",w,"topleft",-92,mid)
    G.anchor(w.."Tip","top",w,"bottom",0,-3)
    WindowSetShowing(w.."Tip",false)
end
local function draw(m,w,level,xp,rank,rp,money,t)
    local purple={191,157,255}
    G.text(w.."Level","CR "..level,16,G.gold)
    G.text(w.."Rank","RR "..rank,16,purple)
    G.text(w.."LevelPct",string.format("%.1f%%",100*xp),16,G.gold)
    G.text(w.."RankPct",string.format("%.1f%%",100*rp),16,purple)
    if m.db.ranks then
        G.fill(w.."XP",xp,124,3,G.gold)
        G.fill(w.."RP",rp,124,3,purple)
    end
    local cash=math.floor(money/10000).."g"
    if m.db.detail then cash=cash..string.format("   %02ds   %02db",math.floor(money/100)%100,money%100) end
    G.text(w.."Money",cash,16,G.muted)
    G.text(w.."Clock",G.clockText(t,m.db.hours),18)
    WindowSetShowing(w,true)
end
function bar:Preview(w) layout(w,1080);draw(self,w,12,.64,9,.38,840276,74640) end
function bar:OnDisable() dismiss() end
function bar:OnEnable()
    G.create(lock,"G67LockButton")
    WindowSetHandleInput(lock,true)
    dismiss()
    self.last=nil
    WindowSetHandleInput(self.window,true)
end
function bar:Refresh()
    local w=self.window
    local width=WindowGetDimensions("Root")
    if not width or width<20 then return end
    local s=math.min(G.scale(self),width/1000)
    if self.last~=width or self.scale~=G.baseScale()*s then
        self.last,self.scale=width,G.baseScale()*s
        WindowSetScale(w,self.scale)
        layout(w,math.ceil(width/s))
        WindowSetScale(lock,self.scale)
        G.anchor(lock,"top",w.."Key5","bottom",0,0)
        G.anchor(w,"bottom","Root","bottom",0,0)
    end
    local p=GameData.Player
    if self.flag~=flagged() then self.flag=flagged();if self.db.menu then tone(w.."Key3",menu[3]) end end
    local x,r=p.Experience or {},p.Renown or {}
    draw(self,w,p.level or 0,G.ratio(x.curXpEarned,x.curXpNeeded),r.curRank or 0,G.ratio(r.curRenownEarned,r.curRenownNeeded),p.money or 0,GetComputerTime())
end
bar.Tick=bar.Refresh
G:Register(bar)

-- Native map surface and camera, following CMap's zone and zoom calls.
local map=G:NewModule("Map",{anchor={point="topright",own="topright",x=-18,y=20}})
map.title,map.icon,map.description="Minimap","CustomizeInterface","Scroll to zoom. Click for world map. Right-click for scenarios."
map.template,map.width,map.height,map.interval="G54Map",304,231,.5
map.defaultOn,map.detailText=not CMapWindow,"Zone label"
map.previewTemplate="G54MapSample"
map.options={G.step("mapW","Map width","Layout",180,560,10,300," px"),G.step("mapH","Map height","Layout",120,420,10,180," px"),
    G.flag("shadow","Shadow","Layout",true),G.flag("detail","Zone name","Text",true),G.flag("clock","Clock if the bottom bar has none","Text",true),
    G.flag("fps","FPS","Text",true),G.flag("chapter","Chapter strip","Realm",true),G.flag("zoneBar","Zone control bar","Realm",true),G.flag("cityBar","City siege bar","Realm",true),G.flag("tombBar","Land of the Dead bar","Realm",true),
    G.choice("side","Icon side","Icons","left",{"left","Left"},{"right","Right"},{"inside","Inside"}),G.flag("dim","Dim until you point at the map","Icons",true),G.flag("frontIcon","Battlefield, in RvR zones","Icons",true),G.flag("warIcon","War report","Icons",true),G.flag("queueIcon","Scenario queue","Icons",true),
    G.flag("realmIcon","State of the Realm","Icons",true),G.flag("rankIcon","Ranked leaderboard","Icons",true),G.flag("mailIcon","Unread mail","Icons",true),G.flag("rallyIcon","Rally call","Icons",true),G.flag("panelIcon","WarpUI settings","Icons",true)}
function map:Measure()
    self.width=self.db.mapW+4
    self.height=self.db.mapH+4+(self.db.detail and 25 or 0)+((self.db.clock or self.db.fps) and 22 or 0)+(self.db.zoneBar and 20 or 0)+(self.db.cityBar and 20 or 0)
end
local function zoneLabel(m,w,text)
    WindowSetShowing(w.."Zone",m.db.detail)
    G.text(w.."Zone",m.db.detail and text or L"",18)
end
local function meter(m,w,sample)
    local t=GetComputerTime()
    -- One clock is enough. The bottom bar's wins.
    local data=G.modules.Data
    local clock=m.db.clock and not (data and data.active and data.db.clock)
    local line=(clock and G.clockText(t,data and data.db and data.db.hours) or "")..(clock and m.db.fps and "    /    " or "")..(m.db.fps and (m.rate or "--").." FPS" or "")
    if sample or m.line~=line then
        G.text(w.."Meter",line,14,{195,204,215})
        if not sample then m.line=line end
    end
end
local function resetMeter(m)
    m.startTime,m.startFrames=G.frameTime or 0,G.ticks or 0
    m.rate,m.line=nil,nil
end
-- Each shadow strip meets the same pixel boundary as the frame.
-- Corners share its endpoints. No stretched hole or per-frame positioning.
local function mapShade(w,width,height,enabled)
    local r=G.line(w,7)
    local scale=WindowGetScale(w)
    local function piece(part,x,y,dx,dy)
        local key="Soft"..part
        G.show(w..key,enabled)
        if enabled then
            WindowSetScale(w..key,scale)
            G.box(w,key,x,y,dx,dy)
        end
    end
    piece("T",0,-r,width,r)
    piece("B",0,height,width,r)
    piece("Left",-r,0,r,height)
    piece("R",width,0,r,height)
    piece("TL",-r,-r,r,r)
    piece("TR",width,-r,r,r)
    piece("BL",-r,height,r,r)
    piece("BR",width,height,r,r)
end
function map:Preview(w)
    mapShade(w,G.snap(w,204),G.snap(w,78),self.db.shadow)
    G.text(w.."Title",self.db.mapW.." x "..self.db.mapH,18,G.muted)
    zoneLabel(self,w,L"The Blighted Isle")
    meter(self,w,true)
    WindowSetShowing(w,true)
end
function map:OnEnable()
    resetMeter(self)
    local d,w=self.db,self.window
    WindowSetDimensions(w,self.width,self.height)
    -- The map runs one pixel under the border, and the border sits on top, so
    -- rounding inside the map display cannot show.
    local e,px=G.line(w,2),1/WindowGetScale(w)
    local fw,fh,tuck=G.snap(w,d.mapW+4),G.snap(w,d.mapH+4),math.max(0,e-px)
    mapShade(w,fw,fh,d.shadow)
    G.box(w,"Frame",0,0,fw,fh)
    G.box(w,"Surface",tuck,tuck,fw-2*tuck,fh-2*tuck)
    for k,r in pairs({EdgeT={0,0,fw,e},EdgeB={0,fh-e,fw,e},EdgeL={0,0,e,fh},EdgeR={fw-e,0,e,fh}}) do
        if not DoesWindowExist(w..k) then CreateWindowFromTemplate(w..k,"G7Border",w) end
        WindowSetScale(w..k,WindowGetScale(w))
        G.box(w,k,r[1],r[2],r[3],r[4])
    end
    G.box(w,"Zone",0,d.mapH+5,d.mapW+4,26)
    G.box(w,"Meter",0,d.mapH+(d.detail and 29 or 5),d.mapW+4,20)
    self.zone=nil
    local surface=self.window.."Surface"
    WindowSetHandleInput(self.window,true)
    WindowSetHandleInput(surface,true)
    if not self.instance then
        assert(CreateMapInstance(surface,SystemData.MapTypes.OVERHEAD)~=false,"Cannot initialize overhead map")
        self.instance=true
    end
    self:RegisterEvent("LOADING_END","Loaded")
    G.realmOn(self)
    G.chapterOn(self)
    G.markersOn(self)
end
function map:OnDisable()
    G.markersOff()
    G.chapterOff()
    G.realmOff()
    self.zone=nil
    if self.instance then
        RemoveMapInstance(self.window.."Surface")
        self.instance=nil
    end
end
function map:Loaded() self:Chapter();resetMeter(self);self:Reload() end
function map:Reload() self.zone=nil;self:Refresh() end
function map:Refresh()
    local zone=GameData.Player.zone
    local w=self.window
    if not zone or zone<=0 then self.zone=nil;WindowSetShowing(w,false);G.markersTick(self);return end
    local elapsed=(G.frameTime or 0)-self.startTime
    if elapsed>=1 then
        self.rate=math.floor(((G.ticks or 0)-self.startFrames)/elapsed+.5)
        self.startTime,self.startFrames=G.frameTime,G.ticks
    end
    meter(self,w,false)
    G.markersTick(self)
    if self.zone~=zone then
        WindowSetShowing(w,true)
        assert(MapSetMapView(w.."Surface",GameDefs.MapLevel.ZONE_MAP,zone)~=false,"Cannot bind map zone")
        local cfg=EA_Window_OverheadMap and EA_Window_OverheadMap.Settings
        if cfg then
            for k,v in pairs(cfg.mapPinFilters or {}) do MapSetPinFilter(w.."Surface",k,v) end
            for k,v in pairs(cfg.mapPinGutters or {}) do MapSetPinGutter(w.."Surface",k,v) end
        end
        local text=GetZoneName(zone)
        zoneLabel(self,w,text)
        if text and text~=L"" then self.zone=zone end
    end
end
map.Tick=map.Refresh
function G.mapClick() WindowUtils.ToggleShowing("EA_Window_WorldMap") end
function G.mapPin()
    if G5HUDMapSurface and G5HUDMapSurface.MouseoverPoints and Tooltips and Tooltips.CreateMapPointTooltip then
        Tooltips.CreateMapPointTooltip("G5HUDMapSurface",G5HUDMapSurface.MouseoverPoints,Tooltips.ANCHOR_CURSOR_LEFT)
    end
end
function G.mapQueue()
    BroadcastEvent(SystemData.Events.INTERACT_SHOW_SCENARIO_QUEUE_LIST)
end
function G.mapWheel(x,y,delta)
    if not delta or delta==0 then return end
    local z=SystemData.OverheadMap
    SetOverheadMapZoomLevel(G.clamp(GetOverheadMapZoomLevel()+(delta>0 and 1 or -1),z.MIN_ZOOM_LEVEL,z.MAX_ZOOM_LEVEL))
    map:Reload()
end
G:Register(map)

-- Hide only replaced native windows. Preserve the game's event handlers,
-- layout settings, chat and overhead-name preferences.
local pairsToHide={EA_Window_QuestTracker="Quests",EA_Window_QuestTrackerNub="Quests",PlayerWindow="Player",TargetWindow="Hostile",FriendlyTargetWindow="Friendly",
    GroupWindow="Party",LayerTimerWindowCastTimer="Cast",MenuBarWindow="Data",XpBarWindow="Data",RpBarWindow="Data",
    ActionBarLockToggler="Data",OpenPartySearchButton="Data",EA_Window_OverheadMap="Map",MouseOverTargetWindow="Mouseover",EA_MoraleBarContents="Morale",EA_TacticsEditorContents="Tactics",
    EA_Window_ZoneControl="Map",EA_Window_ROR_RRQTracker="Map",RoR_SoR_Button="Map",RoR_RankedLeaderboard_Toggler="Map",ChatWindowSocialWindowButton="Chat"}
for i=1,6 do pairsToHide["FloatingScenarioGroup"..i.."Window"]="Scenario" end
pairsToHide.EA_Window_ScenarioTracker="Score"
pairsToHide.EA_Window_RvRTracker="Front"
pairsToHide.EA_Window_BattlefieldObjectiveTracker="Front"
pairsToHide.EA_AssistWindowMainAssist="Quick"
pairsToHide.EA_Window_RRQTracker="Map"
pairsToHide.ScenarioSummaryWindow="Board"
pairsToHide.EA_CareerResourceWindow="Power"
for i=1,4 do pairsToHide["BattlegroupHUDGroup"..i.."LayoutWindow"]="Warband" end
local hidden,elapsed,pace={},0,.1
local function release(w,key)
    if not hidden[w] then return end
    hidden[w]=nil
    if not DoesWindowExist(w) then return end
    if key=="Cast" or key=="Mouseover" or key=="Board" then return end
    if key=="Front" then
        -- The game decides again by itself whether they belong on screen.
        local rvr=w=="EA_Window_RvRTracker"
        local o=rvr and EA_Window_RvRTracker or not rvr and EA_Window_BattlefieldObjectiveTracker
        local fn=o and (rvr and o.UpdateShowing or o.UpdateTracker)
        if fn then pcall(fn);return end
        if not rvr or not GameData.Player.isInRvRLake then return end
    end
    if key=="Quick" and IsPlayerSolo and IsPlayerSolo()==1 then return end
    if w=="EA_Window_RRQTracker" and not (G.tombData and G.tombData()) then return end
    if key=="Hostile" or key=="Friendly" then
        local id=TargetInfo:UnitEntityId(key=="Hostile" and "selfhostiletarget" or "selffriendlytarget")
        if not id or id==0 then return end
    end
    if key=="Score" and (GameData.Player.isInScenario~=true or GameData.Player.isInCampaignScenario) then return end
    if key=="Scenario" then
        local cfg=ScenarioGroupWindow and ScenarioGroupWindow.GroupWindowSettings
        if not G.inScenario() or not (cfg and cfg.floatingVisibility and cfg.floatingVisibility[tonumber(w:match("%d"))]) then return end
    end
    if key=="Warband" and (not IsWarBandActive() or G.inScenario()) then return end
    WindowSetShowing(w,true)
end
-- Hiding a stock frame is not enough. Its handlers keep running and show it
-- again. Disconnect the redundant ones and reconnect them when a module or
-- automatic hiding is turned off. Leave roster, RvR flag, morale and scenario
-- handlers alone because stock menus read the state they maintain.
function G.keepHidden(w)
    hidden[w]=true
    if DoesWindowExist(w) and WindowGetShowing(w) then WindowSetShowing(w,false) end
end
local function safe(fn,...) if type(fn)=="function" then pcall(fn,...) end end
local sources={
    {keys={"Cast"},window="LayerTimerWindow",owner=function() return LayerTimerWindow end,events={
        {"PLAYER_START_INTERACT_TIMER","LayerTimerWindow.StartInteractTimer"},{"INTERACT_DONE","LayerTimerWindow.HideCastBar"},
        {"PLAYER_BEGIN_CAST","LayerTimerWindow.ShowCastBar"},{"PLAYER_END_CAST","LayerTimerWindow.HideCastBar"},
        {"PLAYER_CAST_TIMER_SETBACK","LayerTimerWindow.SetbackCastBar"}},
     off=function(o) safe(o.ShowCastBar,0,false,0);safe(o.RemoveQueuedCastBarHide);safe(o.SetActionName,nil,false) end},
    {keys={"Friendly","Hostile"},window="TargetWindow",owner=function() return TargetWindow end,events={
        {"PLAYER_COMBAT_FLAG_UPDATED","TargetWindow.UpdateTargetCombat"},{"PLAYER_TARGET_UPDATED","TargetWindow.UpdateTarget"},
        {"PLAYER_TARGET_EFFECTS_UPDATED","TargetWindow.OnEffectsUpdated"}},
     off=function() G.targetsReplaced=true end,
     on=function(o)
        G.targetsReplaced=false
        safe(o.UpdateTargetCombat)
        safe(o.UpdateTarget,"selfhostiletarget")
        for _,unit in ipairs({"selfhostiletarget","selffriendlytarget"}) do
            local frame=UnitFrames and UnitFrames.UnitFrameFromUnitId and UnitFrames:UnitFrameFromUnitId(unit)
            local tracker=frame and frame.m_BuffTracker
            if tracker then safe(tracker.Refresh,tracker) end
        end
     end},
    {keys={"Mouseover"},window="MouseOverTargetWindow",owner=function() return MouseOverTargetWindow end,events={
        {"PLAYER_TARGET_UPDATED","MouseOverTargetWindow.UpdateTarget"}},
     on=function(o) safe(o.UpdateTarget,"mouseovertarget") end},
    {keys={"Player"},window="PlayerWindow",owner=function() return PlayerWindow end,events={
        {"PLAYER_CUR_ACTION_POINTS_UPDATED","PlayerWindow.UpdateCurrentActionPoints"},{"PLAYER_MAX_ACTION_POINTS_UPDATED","PlayerWindow.UpdateMaximumActionPoints"},
        {"PLAYER_CUR_HIT_POINTS_UPDATED","PlayerWindow.UpdateCurrentHitPoints"},{"PLAYER_MAX_HIT_POINTS_UPDATED","PlayerWindow.UpdateMaximumHitPoints"},
        {"PLAYER_EFFECTS_UPDATED","PlayerWindow.OnEffectsUpdated"}},
     on=function(o)
        safe(o.UpdateMaximumHitPoints);safe(o.UpdateCurrentHitPoints)
        safe(o.UpdateMaximumActionPoints);safe(o.UpdateCurrentActionPoints)
        if o.playerBuffs then safe(o.playerBuffs.Refresh,o.playerBuffs) end
     end},
    {keys={"Party"},owner=function() return GroupWindow end,events={
        {"GROUP_STATUS_UPDATED","GroupWindow.OnStatusUpdated"},{"GROUP_EFFECTS_UPDATED","GroupWindow.OnEffectsUpdated"}},
     on=function(o) safe(o.OnGroupUpdated) end},
    {keys={"Power"},owner=function() return CareerResource end,events={{"PLAYER_CAREER_RESOURCE_UPDATED","CareerResource.UpdateResourceDisplay"}},
     on=function(o) safe(o.UpdateResourceDisplay,0,GetCareerResource and GetCareerResource(GameData.BuffTargetType.SELF) or 0) end},
    {keys={"Match"},window="EA_Window_ScenarioLobby",owner=function() return EA_Window_ScenarioLobby end,events={
        {"SCENARIO_SHOW_JOIN_PROMPT","EA_Window_ScenarioLobby.ShowJoinPrompt"},{"SCENARIO_STARTING_SCENARIO_UPDATED","EA_Window_ScenarioLobby.UpdateStartingScenario"}}},
    {keys={"Board"},window="ScenarioSummaryWindow",owner=function() return ScenarioSummaryWindow end,events={
        {"TOGGLE_SCENARIO_SUMMARY_WINDOW","ScenarioSummaryWindow.ToggleShowing"},{"SCENARIO_POST_MODE","ScenarioSummaryWindow.ShowIfInPostMode"}},
     on=function(o) safe(o.ShowIfInPostMode) end},
    {keys={"Warband"},owner=function() return BattlegroupHUD end,events={
        {"BATTLEGROUP_UPDATED","BattlegroupHUD.Update"},{"BATTLEGROUP_MEMBER_UPDATED","BattlegroupHUD.SingleMemberUpdate"}},
     on=function(o) if IsWarBandActive() and not G.inScenario() then safe(o.Update) end end}
}
local function connect(src,on,quiet)
    local o=src.owner()
    if type(o)~="table" or (src.window and not DoesWindowExist(src.window)) then
        if on then src.cut=nil end
        return
    end
    for _,e in ipairs(src.events) do
        local event=SystemData.Events[e[1]]
        if event and src.window then
            if on then WindowRegisterEventHandler(src.window,event,e[2]) else WindowUnregisterEventHandler(src.window,event) end
        elseif event then
            if on then RegisterEventHandler(event,e[2]) else UnregisterEventHandler(event,e[2]) end
        end
    end
    src.cut=not on
    if on then if not quiet then safe(src.on,o) end else safe(src.off,o) end
end
local function replaced(src)
    if G.profile().stock then return false end
    for _,key in ipairs(src.keys) do
        local m=G.modules[key]
        if not (m and m.active) then return false end
    end
    return true
end
-- Returns true when only one half of the shared target window is replaced.
local function updateSources()
    local partial=false
    for _,src in ipairs(sources) do
        local want=replaced(src)
        if want~=(src.cut==true) then
            local ok,err=pcall(connect,src,not want)
            if not ok then src.cut=want;G.log("Stock "..src.keys[1].." frame  "..tostring(err)) end
        end
        if not want and #src.keys>1 then partial=true end
    end
    return partial
end
function G.restoreBase(quiet)
    for _,src in ipairs(sources) do if src.cut then pcall(connect,src,true,quiet) end end
    for w,key in pairs(pairsToHide) do release(w,key) end
end
-- The Layout Editor lists every stock frame, even ones WarpUI replaces.
-- Leave those out while it is open and put them back afterwards.
local editorNames={TargetWindow="Hostile",PrimaryTargetLayoutWindow="Hostile",SecondaryTargetLayoutWindow="Friendly",EA_MoraleBar="Morale",EA_TacticsEditor="Tactics",EA_AssistWindow="Quick"}
local stash,begin,wrapped={},nil,nil
-- Take the game's frames that WarpUI replaces out of the editor's list.
function G.hideReplaced()
    local function trim(w,key)
        local m=G.modules[key]
        if key=="Quests" and not (m and m.ready) or key=="Front" and not G.frontCovers() then return end
        if m and m.active and not G.profile().stock and LayoutEditor.windowsList[w] then
            stash[w]=LayoutEditor.windowsList[w]
            LayoutEditor.windowsList[w]=nil
        end
    end
    for w,key in pairs(pairsToHide) do trim(w,key) end
    for w,key in pairs(editorNames) do trim(w,key) end
end
function G.trimEditor(on)
    if not on then
        if wrapped and LayoutEditor.Begin==wrapped then LayoutEditor.Begin=begin end
        wrapped=nil
        return
    end
    if wrapped or not LayoutEditor.Begin then return end
    begin=LayoutEditor.Begin
    wrapped=function(...) G.hideReplaced();return begin(...) end
    LayoutEditor.Begin=wrapped
end
function G.untrimEditor()
    for w,data in pairs(stash) do if not LayoutEditor.windowsList[w] then LayoutEditor.windowsList[w]=data end end
    stash={}
end
-- The client draws its own names and health bars over every head. Plates use
-- them for the enemies WarpUI cannot see an ID for, and turn off the ones it
-- draws itself. Remember what was set and give it back when plates are off.
-- Bars are 1 off, 2 when hurt, 3 on. Written on a change or after loading.
local bars={"targethealth","yourhealth","grouphealth","friendlyhealth","enemyhealth","npchealth","friendlyplayers","friendlytitles","friendlyguilds","enemyplayers","enemyguilds","target","targettitle","targetguild"}
local barsMode
-- The game draws the names over all heads, but it lets us pick the font. This
-- is the one way to restyle every nameplate at once, without knowing any ID.
-- It stretches them by a third, so this font is a third too narrow.
local nameFonts={small={"G12Name20","G12Name15"},medium={"G12Name24","G12Name17"},large={"G12Name28","G12Name19"}}
local ourFont=false
local function nameFont(pick)
    if not SetNamesAndTitlesFont then return end
    local f=nameFonts[pick]
    if f then
        SetNamesAndTitlesFont(f[1],f[2])
        ourFont=true
    elseif ourFont then
        -- Give back what is picked in the game's own settings.
        local suffix=SystemData.Settings.Names.font==2 and "" or "_old"
        SetNamesAndTitlesFont("font_name_plate_names"..suffix,"font_name_plate_titles"..suffix)
        ourFont=false
    end
end
-- After every loading screen the choice is sent to the game again. Entering a
-- scenario otherwise kept the old look until something else changed.
function G.barsAgain() barsMode=nil end
local function nativeBars()
    local names=SystemData.Settings and SystemData.Settings.Names
    local zone=GameData.Player.zone or 0
    if not names or names.targethealth==nil or zone<=0 then return end
    local m=G.modules.Plates
    local d=m and m.active and not G.profile().stock and m.db
    local mode=d and table.concat({d.gameBars,d.ally,d.foes,tostring(d.friendly),tostring(d.hostile),d.nameFont,zone}," ") or "keep"
    if mode==barsMode then return end
    barsMode=mode
    nameFont(d and d.nameFont)
    local want={}
    if d then
        if d.gameBars=="all" then for i=1,6 do want[bars[i]]=1 end elseif d.gameBars=="target" then want.targethealth=1 end
        if d.ally=="name" and d.friendly then
            want.friendlyhealth=1
            want.friendlyplayers,want.friendlyguilds=true,true
        end
        if d.foes~="target" then
            want.enemyhealth=3
            want.enemyplayers,want.enemyguilds=true,true
        end
    end
    local saved,set,dirty=WarpUISettings.gameBars or {},WarpUISettings.gameSet or {},next(want)~=nil
    for _,k in ipairs(bars) do
        if want[k]~=nil and names[k]~=nil then
            if saved[k]==nil and names[k]~=want[k] then saved[k]=names[k] end
            if names[k]~=want[k] then names[k]=want[k];dirty=true end
            if saved[k]~=nil then set[k]=want[k] end
        elseif saved[k]~=nil then
            local mine=set[k]
            if mine==nil then mine=1 end
            if names[k]==mine then names[k]=saved[k];dirty=true end
            saved[k],set[k]=nil,nil
        end
    end
    WarpUISettings.gameBars=next(saved)~=nil and saved or nil
    WarpUISettings.gameSet=next(set)~=nil and set or nil
    if dirty then BroadcastEvent(SystemData.Events.USER_SETTINGS_CHANGED) end
end
-- A WarpUI line in the Escape menu. It sits under the game's own entries and
-- the menu grows by one row.
local menuRoot,entry="MainMenuWindow","MainMenuWindowWarpUIItem"
function G.menuEntry()
    if DoesWindowExist(entry) or not DoesWindowExist(menuRoot.."AccountEntitlementsItem") then return end
    local above=menuRoot.."AccountEntitlementsItem"
    local trial=menuRoot.."UpgradeNowItem"
    if DoesWindowExist(trial) and WindowGetShowing(trial) then above=trial end
    G.create(entry,"G9MenuItem",menuRoot,true)
    G.anchor(entry,"bottomleft",above,"topleft",0,0)
    local w,h=WindowGetDimensions(menuRoot)
    WindowSetDimensions(menuRoot,w,h+55)
    G.text(entry.."Label",G.brand,18,{240,243,247})
    WindowSetTintColor(entry.."Line",G.gold[1],G.gold[2],G.gold[3])
    G.show(entry.."Line",false)
    G.show(entry,true)
end
local function glow(on)
    local c=on and G.gold or {240,243,247}
    LabelSetTextColor(entry.."Label",c[1],c[2],c[3])
    WindowSetAlpha(entry.."Hover",on and 1 or 0)
    G.show(entry.."Line",on)
end
function G.menuOpenOver() glow(true) end
function G.menuOpenOut() glow(false) end
function G.menuOpen()
    glow(false)
    WindowSetShowing(menuRoot,false)
    if not DoesWindowExist("G5Panel") or not WindowGetShowing("G5Panel") then G.toggle() end
end
function G.checkBase(dt)
    updateLock(dt)
    elapsed=elapsed+dt
    if (elapsed<pace and not G.sweep) or G.layoutOn() then return end
    elapsed,G.sweep=0,false
    -- The sweep below is a fallback once the stock handlers are disconnected.
    pace=updateSources() and .1 or .25
    nativeBars()
    G.menuEntry()
    for w,key in pairs(pairsToHide) do
        local m=G.modules[key]
        local replace=m and m.active and not G.profile().stock
        if key=="Power" then replace=replace and G.powerStock() end
        if replace and key=="Quests" then replace=m.ready end
        if key=="Front" then replace=G.frontCovers() end
        if replace and key=="Quick" then replace=m.db.assist end
        if replace and key=="Map" then replace=m.zone~=nil end
        if replace and key=="Data" then replace=m.last~=nil end
        if replace and key=="Chat" then replace=m.ready end
        if replace then
            if DoesWindowExist(w) and WindowGetShowing(w) then
                hidden[w]=true
                WindowSetShowing(w,false)
            end
        else release(w,key) end
    end
end

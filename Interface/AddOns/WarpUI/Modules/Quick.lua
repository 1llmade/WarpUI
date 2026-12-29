-- Two buttons for group fights. Assist targets what your main assist targets,
-- through the game's own action. Link draws the line to an ally, for tanks.
local G=WarpUI
local m=G:NewModule("Quick",{anchor={point="center",own="center",x=0,y=215}})
m.title,m.icon,m.description="Assist and Guard buttons","G9Assist","Help your main assist. Guard your friendly target with a left-click, let go with a right-click."
m.template,m.width,m.height,m.interval="G9Quick",98,64,.25
m.options={G.flag("assist","Assist button","Show",true),
    G.choice("link","Guard and Link button","Show","tank",{"tank","Tanks"},{"all","Every class"},{"off","Off"}),
    G.flag("notes","Text under the buttons","Show",true)}
local tanks={"IRON_BREAKER","KNIGHT","SWORDMASTER","CHOSEN","BLACK_ORC","BLACKGUARD","SHADE"}
local calm,ready={150,160,174},{240,192,103}
local lit=false
local function tank()
    local line=GameData.Player.career and GameData.Player.career.line
    if not line then return false end
    for _,k in ipairs(tanks) do if GameData.CareerLine[k]==line then return true end end
    return false
end
G.isTank=tank
local function grouped() return IsPlayerSolo==nil or IsPlayerSolo()~=1 end
-- Which guard this career knows. The ids are the ones Link watches for. The
-- ability list is long, so the answer is kept, and asked again now and then.
local known,asked={},0
function G.guardAbility()
    local line=GameData.Player.career and GameData.Player.career.line
    if known.line==line and (known.id or asked>0) then return known.id end
    known.line,known.id,asked=line,nil,20
    if not Player or not Player.GetAbilityTable or not GameData.AbilityType then return end
    for _,a in pairs(Player.GetAbilityTable(GameData.AbilityType.STANDARD) or {}) do if G.guards[a.id] then known.id=a.id;return a.id end end
end
local function friend()
    G.readTargets()
    local unit="selffriendlytarget"
    local id=TargetInfo:UnitEntityId(unit)
    if id and id~=0 and id~=GameData.Player.worldObjNum and TargetInfo:UnitType(unit)==SystemData.TargetObjectType.ALLY_PLAYER then return TargetInfo:UnitName(unit) end
end
local function paint(self,k,on,icon,color,note,tone)
    local w=self.window..k
    local s=self.seen[k] or {}
    self.seen[k]=s
    if s.on~=on then s.on=on;WindowSetShowing(w,on);s.moved=true end
    if not on then return end
    if s.icon~=icon then s.icon=icon;G.image(w.."Icon",icon,icon:sub(1,3)=="G5P" and 128 or 64) end
    local c=color[1]..","..color[2]
    if s.color~=c then s.color=c;WindowSetTintColor(w.."Icon",color[1],color[2],color[3]) end
    if s.note~=note or s.tone~=tone then s.note,s.tone=note,tone;G.text(w.."Note",note,14,tone) end
end
-- The client casts what is set on a button as you press it, also in combat.
-- Nothing is set while a click would guard nobody or the same one again.
local function arm(self,id)
    if self.armed==id then return end
    self.armed=id
    WindowSetGameActionData(self.window.."Link",id and GameData.PlayerActions.DO_ABILITY or 0,id or 0,L"")
end
local function draw(self,sample)
    local d=self.db
    local assist=d.assist and (sample or grouped())
    paint(self,"Assist",assist and true or false,"G9Assist",(sample or lit) and ready or calm,d.notes and "Assist" or "",(sample or lit) and ready or calm)
    local allowed=d.link=="all" or d.link=="tank" and (sample or tank())
    local who,line,feet,tone
    if G.linked then who,line,feet,tone=G.linked() end
    local target=allowed and friend()
    target=target and G.clean(target)
    local kind=G.linkKind and G.linkKind()
    -- Someone else is targeted: a click moves the link over.
    local other=target and (target~=who or kind=="in")
    local guard=not sample and allowed and G.guardAbility() or nil
    if not sample then arm(self,other and guard or nil) end
    local on=allowed and (sample or who or target or grouped()) and true or false
    if who then paint(self,"Link",on,G.styles.style(line).diamond,{255,255,255},d.notes and (other and (guard and "Guard" or "Link") or feet~="" and feet or "Linked") or "",other and ready or tone or calm)
    else paint(self,"Link",on,"G9Chain",target and ready or calm,d.notes and (guard and "Guard" or "Link") or "",target and ready or calm) end
    local a,b=self.seen.Assist,self.seen.Link
    if a.moved or b.moved then
        a.moved,b.moved=nil,nil
        -- A lone button sits in the middle.
        G.box(self.window,"Assist",b.on and 0 or 27,0,44,64)
        G.box(self.window,"Link",a.on and 54 or 27,0,44,64)
    end
    local any=a.on or b.on
    if WindowGetShowing(self.window)~=any then WindowSetShowing(self.window,any) end
end
function m:Preview(w)
    local real,seen=self.window,self.seen
    self.window,self.seen=w,{}
    local ok,err=pcall(draw,self,true)
    self.window,self.seen=real,w==real and {} or seen
    if not ok then error(err) end
end
function m:Initialize()
    self.seen={}
    G.create(self.window,self.template,nil,true)
    if GameData.PlayerActions.ASSIST_PLAYER and GameData.AssistType then
        WindowSetGameActionData(self.window.."Assist",GameData.PlayerActions.ASSIST_PLAYER,GameData.AssistType.MAIN_ASSIST,L"")
    end
end
function m:OnEnable()
    self.seen={}
    self.armed=false;asked=0;known.line=nil
    for e,fn in pairs({MAIN_ASSIST_TARGET_UPDATED="Main",GROUP_UPDATED="Refresh",BATTLEGROUP_UPDATED="Refresh",PLAYER_TARGET_UPDATED="Changed",LOADING_END="Refresh"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,fn) end
    end
end
function m:Main(has) if has then G.worked("assist target") end;lit=has and true or false;self:Refresh() end
function m:Changed(unit) if unit~="mouseovertarget" then self:Refresh() end end
function m:Refresh() if not G.layoutOn() then draw(self) end end
function m:Tick() asked=math.max(0,asked-1);if self.seen.Link and self.seen.Link.on then self:Refresh() end end
local function which() return SystemData.ActiveWindow.name:match("Quick(%a+)$") end
function G.quickOver()
    local w=SystemData.ActiveWindow.name
    WindowSetTintColor(w.."BG",52,58,68)
    if w:match("Assist$") then
        local who
        local ok,a=pcall(function() return PartyUtils.GetWarbandMainAssist and IsWarBandActive() and PartyUtils.GetWarbandMainAssist() end)
        if ok and a then who=a.name end
        if not who then for i=1,5 do local p=PartyUtils.GetPartyMember(i);if p and p.isMainAssist then who=p.name end end end
        G.tip(w,{{"Assist",G.gold},{who and "Target what "..tostring(G.clean(who)).." is attacking." or "Target what the main assist is attacking."},{lit and "Gold means they have a target." or "They have no target right now.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP)
    else
        local who=G.linked()
        local t=friend()
        t=t and G.clean(t)
        local kind,verb=G.linkKind(),G.guardAbility() and "guard" or "link to"
        local lines={{G.guardAbility() and "Guard" or "Link",G.gold}}
        if who then lines[2]={(kind=="in" and "" or kind=="out" and "You guard " or "Linked to ")..tostring(who)..(kind=="in" and " guards you." or ".")} end
        if t and (t~=who or kind=="in") then lines[#lines+1]={"Left-click to "..verb.." "..tostring(t).."."}
        elseif not who then lines[#lines+1]={"Target a friendly player, then left-click."} end
        if who and kind~="in" then lines[#lines+1]={"Right-click to let go.",G.muted} end
        G.tip(w,lines,Tooltips and Tooltips.ANCHOR_WINDOW_TOP)
    end
end
function G.quickOut() WindowSetTintColor(SystemData.ActiveWindow.name.."BG",15,19,26);G.untip() end
-- Left: guard your friendly target, or draw the line if your class has no
-- guard. The cast itself is the game's, set on the button in arm(). A second
-- left click never takes anything away.
function G.quickClick()
    if which()~="Link" then return end
    local link=G.modules.Link
    if not link.active then link.db.enabled=true;G.restart(link) end
    local name=friend()
    G.untip()
    if not name then G.log("Target a friendly player first.");return end
    name=G.clean(name)
    local who=G.linked()
    if who==name and G.linkKind()~="in" then G.log("Already linked to "..tostring(name)..". Right-click to let go.")
    elseif m.armed then G.linkSoon(name);G.worked("guard cast")
    else G.linkTo() end
    m:Refresh()
end
-- Right: let go, whatever it is.
function G.quickAlt()
    if which()~="Link" then return end
    G.untip();G.linkDrop();m:Refresh()
end
G:Register(m)

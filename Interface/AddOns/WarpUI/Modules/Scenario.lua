-- Scenario score. Race bar, clock and objectives in one slim frame. It reads
-- what the stock tracker reads, and writes only what changed.
local G=WarpUI
local s=G:NewModule("Score",{anchor={point="top",own="top",x=0,y=14}})
s.title,s.icon,s.description="Scenario score","G7Trophy","Score, clock and objectives while you are in a scenario."
s.template,s.width,s.height,s.interval="G7Score",320,56,.25
s.options={G.step("barW","Bar width","Layout",120,420,10,200," px"),G.step("barH","Bar height","Layout",3,20,1,7," px"),
    G.flag("name","Scenario name","Show",true),G.flag("clock","Time left","Show",true),G.flag("objectives","Objectives","Show",true)}
local order,chaos,plain={86,150,240},{224,72,66},{182,193,207}
local ROWS=8
local function put(w,part,text,size,color)
    if w==s.window then
        local k=part.."/"..size
        local c=s.seen[k]
        if c and c[1]==text and c[2]==color then return end
        s.seen[k]={text,color}
    end
    G.text(w..part,text,size,color)
end
local function lay(w)
    local d=s.db
    local up=(d.name or d.clock) and 24 or 0
    local bar=G.snap(w,d.barW)
    local x,y=G.snap(w,56),G.snap(w,up+10)
    local e,tall=G.line(w,2),G.line(w,d.barH)
    WindowSetDimensions(w,s.width,s.height)
    G.box(w,"Name",0,0,s.width,24)
    G.box(w,"Track",x,y,bar,tall+2*e)
    G.box(w,"Mid",x+bar/2-G.line(w,1)/2,y,G.line(w,1),tall+2*e)
    G.anchor(w.."Order","topleft",w.."Track","topleft",e,e)
    G.anchor(w.."Chaos","topright",w.."Track","topright",-e,e)
    G.box(w,"A",0,up,52,26)
    G.box(w,"B",x+bar+4,up,52,26)
    s.fills[w]={bar/2-e-G.line(w,1)/2,tall}
    for i=1,ROWS do G.box(w,"Row"..i,56,up+30+(i-1)*18,bar,18) end
end
local function paint(w,a,b,goal,title,rows)
    local d,f=s.db,s.fills[w]
    put(w,"Name",title,18)
    put(w,"A",tostring(a),22,order)
    put(w,"B",tostring(b),22,chaos)
    local l,r=G.ratio(a,goal),G.ratio(b,goal)
    if w~=s.window or s.l~=l or s.r~=r then
        G.fill(w.."Order",l,f[1],f[2],order)
        G.fill(w.."Chaos",r,f[1],f[2],chaos)
        if w==s.window then s.l,s.r=l,r end
    end
    for i=1,ROWS do
        local row,k=rows[i],w.."Row"..i
        if WindowGetShowing(k)~=(row~=nil) then WindowSetShowing(k,row~=nil) end
        if row then
            put(w,"Row"..i.."Name",row.name,14,row.color)
            put(w,"Row"..i.."Time",row.time or "",14,plain)
        end
    end
end
function s:Measure()
    local d=self.db
    self.width=d.barW+112
    self.height=((d.name or d.clock) and 24 or 0)+30+(d.objectives and 3*18 or 0)
end
function s:Preview(w)
    self:Measure()
    self.fills=self.fills or {}
    lay(w)
    local rows=self.db.objectives and {{name=L"The Phoenix Gate",color=order,time="0:42"},{name=L"Order flag",color=plain},{name=L"Destruction flag",color=chaos}} or {}
    paint(w,310,180,500,(self.db.name and "Phoenix Gate" or "")..(self.db.clock and "   8:06" or ""),rows)
    WindowSetShowing(w,true)
end
function s:Initialize() G.create(self.window,self.template,nil,true) end
function s:OnEnable()
    self.fills,self.seen,self.l,self.r=self.fills or {},{},nil,nil
    lay(self.window)
    for _,e in ipairs({"SCENARIO_BEGIN","SCENARIO_UPDATE_POINTS","SCENARIO_END","PLAYER_OBJECTIVES_UPDATED","OBJECTIVE_OWNER_UPDATED","LOADING_END"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,"Changed") end
    end
    self.stale=true
end
function s:Changed() self.stale=true;self:Refresh() end
local function left(o)
    local q=o and o.Quest and o.Quest[1]
    if not q or not GameData.PQTimerState or q.timerState==GameData.PQTimerState.NONE or not DataUtils.GetPQTimerRemaining then return end
    return TimeUtils.FormatClock(DataUtils.GetPQTimerRemaining(q.timerState,q.timerValue))
end
function s:Refresh()
    local p,d=GameData.Player,GameData.ScenarioData
    local on=p.isInScenario==true and not p.isInCampaignScenario and d~=nil and (d.id or 0)~=0
    if WindowGetShowing(self.window)~=on then WindowSetShowing(self.window,on) end
    if not on then return end
    if self.stale then
        self.stale=false
        self.title2=G.clean(GetScenarioName(d.id) or L"")
        self.places={}
        for _,o in pairs(self.db.objectives and GetGameDataObjectives and GetGameDataObjectives() or {}) do
            if o.name and o.name~=L"" and #self.places<ROWS then
                self.places[#self.places+1]={id=o.id,name=G.clean(o.name),color=o.controllingRealm==1 and order or o.controllingRealm==2 and chaos or plain}
            end
        end
    end
    for _,row in ipairs(self.places) do
        row.time=nil
        for _,o in ipairs(DataUtils and DataUtils.activeObjectivesData or {}) do if o.id==row.id then row.time=left(o);break end end
    end
    local title=self.db.name and self.title2 or L""
    if self.db.clock then title=title..towstring(self.db.name and "   " or "")..towstring(TimeUtils.FormatClock(d.timeLeft or 0)) end
    paint(self.window,d.orderPoints or 0,d.destructionPoints or 0,d.pointMax or 500,title,self.places)
end
s.Tick=s.Refresh
function G.scoreOver()
    local d=GameData.ScenarioData
    if not s.active or not d then return end
    local lines={{G.clean(GetScenarioName(d.id) or L""),G.gold},{"First to "..(d.pointMax or 500).." points wins."}}
    local why=GetScenarioScoreDesc and GetScenarioScoreDesc(d.id)
    if why and why~=L"" then lines[#lines+1]={why,G.muted} end
    G.tip(s.window.."Hit",lines)
end
function G.scoreOut() G.untip() end
G:Register(s)

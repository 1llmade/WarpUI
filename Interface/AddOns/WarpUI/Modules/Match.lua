-- Match pop-up and scoreboard. Both send the same signals as the game's own
-- windows. Nothing is joined, left or accepted without a click.
local G=WarpUI
local order,chaos,ready,quiet,dark={86,150,240},{224,72,66},{105,214,174},{135,147,163},{30,36,45}
local function fire(e) if SystemData.Events[e] then BroadcastEvent(SystemData.Events[e]) end end
local function clock(t) t=math.max(0,math.ceil(t));return string.format("%d:%02d",math.floor(t/60),t%60) end
local function lobby() return EA_Window_ScenarioLobby end
local function put(m,w,text,size,color)
    -- Labels are rewritten only when they change.
    local c=m.seen[w]
    if c and c[1]==text and c[2]==color and c[3]==size then return end
    m.seen[w]={text,color,size}
    G.text(w,text,size,color)
end

-- Match pop-up
local p=G:NewModule("Match")
p.title,p.icon,p.description="Queue pop-up","Queue","Join, wait or leave when a scenario is ready."
p.template,p.width,p.height,p.interval,p.x,p.y="G7Match",300,96,.1,.5,.3
p.options={G.flag("sound","Sound","Show",true),G.flag("bar","Countdown line","Show",true)}
p.seen={}
local function button(m,w,k,x,wide,text,color,bg)
    WindowSetShowing(w..k,wide~=nil)
    if not wide then return end
    G.box(w,k,x,64,wide,30)
    for _,part in ipairs({"Bg","Hover"}) do G.box(w..k,part,0,0,wide,30) end
    G.box(w..k,"Label",0,0,wide,28)
    WindowSetTintColor(w..k.."Bg",bg[1],bg[2],bg[3])
    put(m,w..k.."Label",text,16,color)
end
local function card(w,state,name,left,total,fight)
    put(p,w.."Name",name,18)
    put(p,w.."Sub",fight and "Leave combat to join" or state=="ready" and "Your match is ready" or "Waiting. The match starts soon.",14,fight and G.gold or quiet)
    put(p,w.."Clock",clock(left),22,G.gold)
    WindowSetShowing(w.."Line",p.db.bar and left>0)
    G.box(w,"Line",1,1,math.max(1,math.floor(298*G.clamp(left/total,0,1)+.5)),3)
    local on,bg=fight and {105,114,127} or ready,fight and dark or {23,54,48}
    if state=="ready" then
        button(p,w,"Join",2,132,"Join",on,bg);button(p,w,"Wait",136,80,"Wait",G.muted,dark);button(p,w,"Leave",218,80,"Leave",G.muted,dark)
    else
        button(p,w,"Join",2,147,"Join now",on,bg);button(p,w,"Wait");button(p,w,"Leave",151,147,"Leave",G.muted,dark)
    end
end
function p:Initialize() G.create(self.window,self.template,nil,true) end
function p:Preview(w)
    self.seen={}
    card(w,"ready","Phoenix Gate",41,60,false)
    WindowSetShowing(w,true)
end
function p:OnEnable()
    self.seen={}
    for e,fn in pairs({SCENARIO_SHOW_JOIN_PROMPT="Ready",SCENARIO_STARTING_SCENARIO_UPDATED="Starting",SCENARIO_ACTIVE_QUEUE_UPDATED="Queues",SCENARIO_BEGIN="Done"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,fn) end
    end
end
local function title()
    local id=GameData.ScenarioData and GameData.ScenarioData.startingScenario or 0
    local n=GetScenarioName(id)
    return n and n~=L"" and G.clean(n) or towstring("Scenario #"..id)
end
function p:Ready()
    local l=lobby()
    if l and l.Hide then pcall(l.Hide) end
    self.total=l and l.AUTO_CANCEL_TIME or 60
    self.state,self.name,self.ends="ready",title(),(G.frameTime or 0)+self.total
    if self.db.sound and Sound and Sound.SCENARIO_INVITE then Sound.Play(Sound.SCENARIO_INVITE) end
    self:Refresh()
end
function p:Starting()
    if self.state~="wait" then return end
    if (GameData.ScenarioData.startingScenario or 0)==0 then self:Done() else self.name=title();self:Refresh() end
end
function p:Queues() if self.state=="ready" then self:Done() end end
function p:Done() self.state=nil;self:Refresh() end
function p:Refresh()
    if not self.state then if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end return end
    card(self.window,self.state,self.name,self.ends-(G.frameTime or 0),self.total,GameData.Player.inCombat==true)
    if not WindowGetShowing(self.window) then WindowSetShowing(self.window,true) end
end
function p:Tick()
    if not self.state then return end
    if (G.frameTime or 0)>=self.ends then
        -- The game drops an unanswered invite after a minute. So does this.
        if self.state=="ready" then fire("SCENARIO_INSTANCE_CANCEL") end
        self:Done()
    else self:Refresh() end
end
-- Turned off, or stopped by an error, with an invite open: hand it back.
function p:OnDisable()
    if self.state=="ready" then
        local l,left=lobby(),self.ends-(G.frameTime or 0)
        if l and l.ShowJoinPrompt and left>1 then l.ShowJoinPrompt();l.autoCancelTime=left end
    end
    self.state=nil
end
function G.matchClick()
    local k=SystemData.ActiveWindow.name:match("^G5HUDMatch(%a+)$")
    if not p.active or not p.state or G.layoutOn() then return end
    if k=="Join" then
        if GameData.Player.inCombat==true then return end
        fire("SCENARIO_INSTANCE_JOIN_NOW");p:Done()
    elseif k=="Wait" and p.state=="ready" then
        fire("SCENARIO_INSTANCE_JOIN_WAIT")
        p.total=lobby() and lobby().JOIN_WAIT_TIME or 59
        p.state,p.ends="wait",(G.frameTime or 0)+p.total
        p:Refresh()
    elseif k=="Leave" then
        if GameData.ScenarioQueueData then GameData.ScenarioQueueData.selectedId=GameData.ScenarioData.activeQueue end
        fire("INTERACT_LEAVE_SCENARIO_QUEUE");p:Done()
    end
end
G:Register(p)

-- Scoreboard
local b=G:NewModule("Board",{anchor={point="top",own="top",x=0,y=120}})
b.title,b.icon,b.description="Scoreboard","G7Trophy","Both realms side by side, during a match and at the end."
b.template,b.width,b.height,b.interval="G7Board",780,420,.25
b.options={G.step("rowH","Row height","Layout",18,30,1,22," px"),G.flag("best","Mark the best in gold","Show",true),
    G.choice("first","Sort by","Show","damage",{"damage","Damage"},{"healing","Healing"},{"kills","Kills"},{"name","Name"})}
b.seen,b.made={},{}
local SIDE,MAX=378,24
local cols={{"Name","name",24,130,"Name"},{"Kills","kills",154,36,"K","Kills"},{"Blows","blows",190,36,"DB","Deathblows"},{"Deaths","deaths",226,34,"D","Deaths"},
    {"Damage","damage",260,56,"Dmg","Damage"},{"Healing","healing",316,56,"Heal","Healing"}}
local function short(n)
    n=tonumber(n) or 0
    if n>=1e6 then return string.format("%.1fm",n/1e6) elseif n>=1e4 then return math.floor(n/1000+.5).."k" elseif n>=1e3 then return string.format("%.1fk",n/1e3) end
    return tostring(math.floor(n))
end
local function full(n)
    local s,k=tostring(math.floor(tonumber(n) or 0)),0
    repeat s,k=s:gsub("^(%d+)(%d%d%d)","%1,%2") until k==0
    return s
end
local function read()
    local out={{},{}}
    for _,v in ipairs(GameData.GetScenarioPlayers and GameData.GetScenarioPlayers() or {}) do
        local side=out[v.realm]
        if side and v.name and v.name~=L"" then
            -- This server packs extra numbers into fields it does not use.
            local packed=tostring(v.experiencebonus or "")
            side[#side+1]={name=G.clean(v.name),raw=v.name,sort=tostring(G.clean(v.name)):lower(),line=G.careerFromId(v.careerId),career=v.career,rank=v.rank,me=v.isplayer==true or v.isplayer==1,
                kills=v.groupkills or 0,blows=v.deathblows or 0,deaths=v.deaths or 0,damage=v.damagedealt or 0,healing=v.healingdealt or 0,
                killdamage=v.renownbonus or 0,protection=v.solokills or 0,objective=tonumber(packed:sub(1,-2)) or 0,renown=v.renown or 0,xp=v.experience or 0}
        end
    end
    return out
end
local function arrange(sides,key,up)
    for _,list in ipairs(sides) do
        table.sort(list,function(x,y)
            local a,c=key=="name" and x.sort or x[key],key=="name" and y.sort or y[key]
            if a~=c then if up then return a<c else return a>c end end
            return x.sort<y.sort
        end)
    end
end
local function tops(sides)
    local t={}
    for _,list in ipairs(sides) do for _,r in ipairs(list) do for i=2,6 do local k=cols[i][2];if k~="deaths" then t[k]=math.max(t[k] or 1,r[k]) end end end end
    return t
end
local function row(w,s,i,r,tall,best,demo)
    local n=w..s..i
    if not b.made[n] or not DoesWindowExist(n) then
        G.create(n,"G7BoardRow",w,true)
        b.made[n]={}
    end
    local last=b.made[n]
    if last.tall~=tall then
        last.tall=tall
        G.box(w,s..i,(s=="O" and 8 or 16+SIDE),122+(i-1)*tall,SIDE,tall)
        G.box(n,"Bg",0,0,SIDE,tall);G.box(n,"Hover",0,0,SIDE,tall)
        G.box(n,"Badge",3,math.floor((tall-18)/2),18,18)
        for _,c in ipairs(cols) do G.box(n,c[1],c[3],0,c[4],tall-1) end
    end
    if last.shown~=(r~=nil) then last.shown=r~=nil;WindowSetShowing(n,r~=nil) end
    if not r then return end
    local style=G.styles.style(r.line)
    if last.style~=style then last.style=style;G.image(n.."Badge",style.diamond,128) end
    local me=r.me==true
    if last.me~=me then last.me=me;WindowSetShowing(n.."Bg",me) end
    if not demo and last.raw~=r.raw then last.raw=r.raw;WindowSetGameActionData(n,GameData.PlayerActions.SET_TARGET,0,r.raw) end
    put(b,n.."Name",r.name,14)
    for j=2,6 do
        local k=cols[j][2]
        put(b,n..cols[j][1],short(r[k]),14,b.db.best and best[k]==r[k] and G.gold or G.muted)
    end
end
local function board(w,sides,d,demo)
    local best,n=tops(sides),1
    for s,list in ipairs(sides) do n=math.max(n,math.min(MAX,#list)) end
    local tall=b.db.rowH
    local foot=122+n*tall+8
    local height=foot+34
    if b.sizes[w]~=height then
        b.sizes[w]=height
        WindowSetDimensions(w,b.width,height)
        G.box(w,"Edge",0,0,b.width,height);G.box(w,"BG",1,1,b.width-2,height-2)
    end
    for s,id in ipairs({"O","C"}) do
        for i=1,MAX do if sides[s][i] or b.made[w..id..i] then row(w,id,i,sides[s][i],tall,best,demo) end end
        for _,c in ipairs(cols) do put(b,w..id.."Head"..c[1].."Label",c[5],14,b.sort==c[2] and G.gold or quiet) end
    end
    put(b,w.."CloseLabel","X",16,quiet)
    local win=d.over and (d.order>d.chaos and 1 or d.order<d.chaos and 2 or 0)
    put(b,w.."Title",win==1 and "Order wins" or win==2 and "Destruction wins" or win==0 and "Draw" or d.name,22,win==1 and order or win==2 and chaos or nil)
    put(b,w.."Name",win and d.name or d.time or "",14,quiet)
    put(b,w.."A",tostring(d.order),22,order);put(b,w.."B",tostring(d.chaos),22,chaos)
    local e,h=G.line(w,1),G.line(w,8)
    G.box(w,"Track",270,66,240,h+2*e)
    G.anchor(w.."Order","topleft",w.."Track","topleft",e,e);G.anchor(w.."Chaos","topright",w.."Track","topright",-e,e)
    G.fill(w.."Order",G.ratio(d.order,d.goal),119-e,h,order);G.fill(w.."Chaos",G.ratio(d.chaos,d.goal),119-e,h,chaos)
    local me
    for _,list in ipairs(sides) do for _,r in ipairs(list) do if r.me then me=r end end end
    G.box(w,"Earned",16,foot,560,24)
    put(b,w.."Earned",win and me and "Earned   "..full(me.renown).." renown   "..full(me.xp).." experience" or #sides[1]+#sides[2].." players",14,G.muted)
    WindowSetShowing(w.."Leave",win~=false and win~=nil)
    G.box(w,"Leave",b.width-138,foot-2,130,28)
    put(b,w.."LeaveLabel","Leave"..(d.time and "   "..d.time or ""),16,G.muted)
end
function b:Initialize() G.create(self.window,self.template,nil,true) end
function b:Preview(w)
    self.sizes=self.sizes or {}
    -- The settings page rebuilds its sample window, so start its cache over.
    self.seen,self.sizes={},{}
    for n in pairs(self.made) do if n:sub(1,#w)==w then self.made[n]={} end end
    self.sort=self.sort or self.db.first
    local c=GameData.CareerLine
    local function r(n,line,k,db,d,dmg,heal,me) return {name=towstring(n),sort=n:lower(),line=line,kills=k,blows=db,deaths=d,damage=dmg,healing=heal,renown=4820,xp=12300,me=me} end
    local sides={{r("Emberly",c.BRIGHT_WIZARD,21,9,2,184000,0),r("Cuhye",c.WHITE_LION,22,11,1,151000,0,true),r("Darla",c.ARCHMAGE,22,0,0,19000,203000)},
        {r("Zaniome",c.SORCERER,9,4,4,139000,0),r("Gezbo",c.CHOPPA,8,3,5,117000,0),r("Nippers",c.SHAMAN,9,0,3,15000,148000)}}
    arrange(sides,self.sort,self.sort=="name")
    board(w,sides,{over=true,order=500,chaos=185,goal=500,name="Phoenix Gate",time="0:45"},true)
    WindowSetShowing(w,true)
end
local function over()
    local d=GameData.ScenarioData
    return d and GameData.ScenarioMode and d.mode==GameData.ScenarioMode.POST_MODE and not GameData.Player.isInSiege or false
end
function b:OnEnable()
    self.seen,self.sizes={},{}
    for _,l in pairs(self.made) do l.raw,l.tall=nil,nil end
    self.sort,self.up=self.db.first,self.db.first=="name"
    for e,fn in pairs({TOGGLE_SCENARIO_SUMMARY_WINDOW="Toggle",SCENARIO_POST_MODE="Final",SCENARIO_PLAYERS_LIST_UPDATED="Changed",SCENARIO_PLAYERS_LIST_STATS_UPDATED="Changed",
        SCENARIO_UPDATE_POINTS="Changed",CITY_SCENARIO_UPDATE_POINTS="Changed",SCENARIO_BEGIN="Close",LOADING_END="Loaded"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,fn) end
    end
    if over() then self:Final() end
end
function b:Changed() self.stale=true end
function b:Open()
    if self.open and WindowGetShowing(self.window) then return end
    self.open,self.stale,self.sizes=true,true,{}
    fire("SCENARIO_START_UPDATING_PLAYERS_STATS")
    self:Refresh()
    if WindowUtils and WindowUtils.AddToOpenList then WindowUtils.AddToOpenList(self.window,G.boardClose,nil) end
end
function b:Close()
    if self.open then
        self.open=false
        fire("SCENARIO_STOP_UPDATING_PLAYERS_STATS")
        if WindowUtils and WindowUtils.RemoveFromOpenList then WindowUtils.RemoveFromOpenList(self.window) end
        G.untip()
    end
    if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end
end
function b:Loaded() if not G.inScenario() then self:Close() end end
function b:Toggle()
    if G.layoutOn() then return end
    if self.open and WindowGetShowing(self.window) then self:Close() elseif G.inScenario() then self:Open() end
end
function b:Final() if over() then self:Open();self.stale=true end end
function b:OnDisable() self:Close() end
function b:Refresh()
    if not self.open then if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end return end
    self.stale=false
    self.sides=read()
    arrange(self.sides,self.sort,self.up)
    self:Paint()
    if not WindowGetShowing(self.window) then WindowSetShowing(self.window,true) end
end
function b:Paint()
    local city=GameData.Player.isInSiege==true
    local d=city and GameData.CityScenarioData or GameData.ScenarioData
    local a,c=d.orderPoints or 0,d.destructionPoints or 0
    local left=GameData.ScenarioData.timeLeft
    board(self.window,self.sides,{over=over(),order=a,chaos=c,goal=city and math.max(1,a,c) or d.pointMax or 500,
        name=city and G.clean(GetZoneName(GameData.Player.zone)) or G.clean(GetScenarioName(GameData.ScenarioData.id) or L""),time=not city and left and clock(left) or nil},false)
end
-- Closed, this returns at once. Open, a burst of updates becomes one redraw.
function b:Tick()
    if not self.open then return end
    -- Escape hides the window without telling anyone.
    if not WindowGetShowing(self.window) then self:Close() return end
    if self.stale then self:Refresh() return end
    local left=math.ceil(GameData.ScenarioData.timeLeft or 0)
    if left~=self.left then self.left=left;self:Paint() end
end
function G.boardClose() if b.active then b:Close() end end
function G.boardLeave() if b.active and b.open and over() then fire("SCENARIO_FINAL_SCOREBOARD_CLOSED") end end
function G.boardSort()
    local k=SystemData.ActiveWindow.name:match("^G5HUDBoard[OC]Head(%a+)$")
    for _,c in ipairs(cols) do
        if c[1]==k and b.open then
            if b.sort==c[2] then b.up=not b.up else b.sort,b.up=c[2],c[2]=="name" end
            arrange(b.sides,b.sort,b.up);b:Paint()
        end
    end
end
function G.boardHead()
    local w=SystemData.ActiveWindow.name
    local k=w:match("^G5HUDBoard[OC]Head(%a+)$")
    for _,c in ipairs(cols) do if c[1]==k then G.tip(w,{{c[6] or c[5],G.gold},{"Click to sort.",G.muted}}) end end
end
function G.boardOver()
    local w=SystemData.ActiveWindow.name
    local s,i=w:match("^G5HUDBoard([OC])(%d+)$")
    if not s or not b.open then return end
    WindowSetAlpha(w.."Hover",.09)
    local r=b.sides[s=="O" and 1 or 2][tonumber(i)]
    if not r then return end
    G.tip(w,{{r.name,G.styles.style(r.line)},{"Rank "..(r.rank or 0).."   "..tostring(G.clean(r.career or L"")),G.muted},{"Kill damage   "..short(r.killdamage)},
        {"Protection   "..short(r.protection)},{"Objective score   "..short(r.objective)}})
end
G:Register(b)

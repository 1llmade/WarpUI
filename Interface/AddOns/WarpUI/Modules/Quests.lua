-- Tracked quests use the same journal data as the Tome. Keep the EA
-- tracker subscribed so its tracking limit and journal actions still work.
local G=WarpUI
local m=G:NewModule("Quests")
m.title,m.icon,m.template="Quest tracker","G7Quest","G920Tracker"
m.description="Click a quest to open the Tome. The arrow hides or restores the list."
m.options={G.step("width","Tracker width","Layout",260,500,10,330," px"),
    G.step("gap","Quest spacing","Layout",2,20,2,10," px"),
    G.step("limit","Quests per page","Layout",1,10,1,10,""),
    G.step("goalSize","Objective size","Text",14,18,1,14," pt"),
    G.flag("byType","Title colors by type","Text",true),
    G.flag("goals","Show objectives","Show",true),
    G.flag("empty","Hide when empty","Show",true)}
local gold,green,light,white={248,215,143},{119,235,169},{205,214,226},{255,255,255}
local coral,violet,blue,rose,aqua={255,151,134},{203,172,255},{146,205,255},{243,179,213},{134,225,221}
-- A group quest may also be RvR. Give the crossed swords and title
-- the same priority, then fall back to gold for unclassified entries.
local function titleColor(d,types,typ,pvp)
    if not d.byType then return white end
    if pvp then return coral end
    if types[typ.EPIC] then return violet end
    if types[typ.GROUP] then return blue end
    if types[typ.TOME] then return rose end
    if types[typ.TRAVEL] then return aqua end
    return gold
end
function m:Measure() self.width,self.height=self.db.width,30 end
function m:Follow()
    local _,h=WindowGetDimensions("Root")
    G.anchor(self.window,"topright","Root","topright",-10,math.floor(h*.31/G.scale(self)))
    return true
end
function m:Initialize()
    G.create(self.window,self.template,nil,true)
    WindowRegisterCoreEventHandler(self.window.."Toggle","OnLButtonUp","WarpUI.questToggle")
    WindowRegisterCoreEventHandler(self.window.."Page","OnLButtonUp","WarpUI.questPage")
    WindowRegisterCoreEventHandler(self.window.."Page","OnRButtonUp","WarpUI.questBack")
end
local function title(w,i,live)
    local n=w.."Title"..i
    if not DoesWindowExist(n) then
        G.create(n,"G920Title",w,live)
        if live then
            WindowRegisterCoreEventHandler(n,"OnLButtonUp","WarpUI.questClick")
            WindowRegisterCoreEventHandler(n,"OnMouseOver","WarpUI.questOver")
            WindowRegisterCoreEventHandler(n,"OnMouseOverEnd","WarpUI.questOut")
        end
    end
    return n
end
local function clock(q)
    if q and q.timeLeft and TimeUtils and TimeUtils.FormatClock then return TimeUtils.FormatClock(q.timeLeft) end
    return L""
end
local function line(n,s,width,sz,col)
    local h=sz+6+(G.profile().textSize or 0)
    WindowSetDimensions(n,width,h)
    G.text(n,s,sz,col)
    if LabelGetTextDimensions and s~=L"" then
        local _,actual=LabelGetTextDimensions(n)
        if actual then h=math.max(h,math.ceil(actual)+2) end
    end
    WindowSetDimensions(n,width,h)
    return h
end
local function paint(self,w,list,preview)
    local d=self.db
    local width=d.width
    local closed=not preview and d.closed==true
    local count=#list
    local before=self.pool[w] or {titles=0,goals=0}
    local rows,goals={},{}
    local h=32+(G.profile().textSize or 0)
    local _,screen=WindowGetDimensions("Root")
    local maxH=math.max(160,math.floor(screen*.64/G.scale(self)))
    local page,y,rowStart=1,h,1
    local typ=GameData.QuestTypes or {}
    if not closed then
        for i,q in ipairs(list) do
            local n=title(w,i,w==self.window)
            local done=q.complete==true
            local types=q.questTypes or {}
            local pvp=types[typ.RVR] or types[typ.PLAYER_KILL]
            local color=done and green or titleColor(d,types,typ,pvp)
            local timed=(q.maxTimer or 0)>0 and not done and (q.timeLeft or 0)>0
            local tw=timed and 83 or 0
            local th=math.max(24,line(n.."Name",q.name,width-31-tw,19,color))
            G.anchor(n.."Name","topleft",n,"topleft",30,0)
            G.box(n,"Icon",0,0,25,25)
            G.box(n,"Timer",width-82,0,81,th)
            G.show(n.."Timer",timed)
            if timed then G.text(n.."Timer",clock(q),16,gold) end
            local row={win=n,q=q,h=th,timed=timed}
            rows[i]=row
            local all=#(q.conditions or {})>0
            for _,c in ipairs(q.conditions or {}) do
                local cur,cap=c.curCounter or 0,c.maxCounter or 0
                local complete=cap>0 and cur>=cap
                if not complete then all=false end
                if d.goals and c.name and c.name~=L"" then
                    local b=w.."Goal"..(#goals+1)
                    if not DoesWindowExist(b) then G.create(b,"G920Goal",w) end
                    local reserve=complete and 24 or cap>0 and 74 or 0
                    local bh=line(b.."Name",c.name,width-31-reserve,d.goalSize,complete and green or light)
                    G.anchor(b.."Name","topleft",b,"topleft",0,0)
                    G.box(b,"Count",width-103,0,72,bh)
                    G.text(b.."Count",cap>0 and not complete and towstring(cur.."/"..cap) or L"",d.goalSize,gold)
                    G.box(b,"Check",width-50,(bh-18)/2,18,18)
                    G.show(b.."Check",complete)
                    goals[#goals+1]={win=b,row=row,offset=row.h,h=bh}
                    row.h=row.h+bh
                end
            end
            row.done=done or all
            if row.done and row.timed then row.timed=false;G.show(n.."Timer",false) end
            row.color=row.done and green or color
            if all and not done then LabelSetTextColor(n.."Name",green[1],green[2],green[3]) end
            G.image(n.."Icon",row.done and "G920Done" or pvp and "G920Pvp" or "G920Quest",128)
            if y>h and (y+row.h>maxH or i-rowStart>=d.limit) then page=page+1;y=h end
            if y==h then rowStart=i end
            row.y,row.page=y,page
            y=y+row.h+d.gap
            WindowSetDimensions(n,width,th)
        end
    end
    local current=preview and 1 or math.min(self.page or 1,page)
    local height=h
    local timers={}
    for _,r in ipairs(rows) do
        local visible=r.page==current
        if visible then
            G.anchor(r.win,"topleft",w,"topleft",0,r.y)
            height=r.y+r.h
            if r.timed then timers[r.win]=r.q.id end
        end
        G.show(r.win,visible)
    end
    for _,b in ipairs(goals) do
        local visible=b.row.page==current
        if visible then
            G.anchor(b.win,"topleft",w,"topleft",30,b.row.y+b.offset)
            WindowSetDimensions(b.win,width-30,b.h)
        end
        G.show(b.win,visible)
    end
    for i=#rows+1,before.titles do G.show(w.."Title"..i,false) end
    for i=#goals+1,before.goals do G.show(w.."Goal"..i,false) end
    self.pool[w]={titles=#rows,goals=#goals}
    WindowSetDimensions(w,width,height)
    G.box(w,"Toggle",width-28,0,28,28)
    G.box(w.."Toggle","Arrow",2,2,24,24)
    G.image(w.."ToggleArrow",closed and "G920Open" or "G920Fold",64)
    G.box(w,"Head",2,0,119,h)
    G.text(w.."Head",L"Q U E S T S",16,white)
    local tw=LabelGetTextDimensions and LabelGetTextDimensions(w.."Head") or 95
    G.box(w,"Total",math.min(tw,119)+10,0,40,h)
    G.text(w.."Total",towstring(count),16,gold)
    G.box(w,"Page",width-102,0,70,h)
    G.box(w.."Page","Text",0,0,65,h)
    G.text(w.."PageText",current.." / "..page,15,gold)
    G.show(w.."Page",not closed and page>1)
    G.show(w.."Head",not closed);G.show(w.."Total",not closed)
    G.show(w,preview or count>0 or not d.empty or G.layoutOn())
    if not preview then
        self.rows,self.height=rows,height
        if not closed and count>0 then
            self.page,self.pages=current,page
            self.db.page=current
        end
        self.timers=timers
        self.Tick=next(timers) and self.UpdateTimers or nil
    end
end
m.pool={}
m.previewTemplate=m.template
function m:Preview(w)
    paint(self,w,{{name=L"By Torchlight",conditions={{name=L"Ironclaw Watchas",curCounter=1,maxCounter=2},{name=L"Watchtower Destroyed",curCounter=1,maxCounter=1}}}},true)
end
function m:OnEnable()
    self.page=math.max(1,math.floor(tonumber(self.db.page) or 1))
    for _,e in ipairs({"LOADING_END","QUEST_LIST_UPDATED","QUEST_INFO_UPDATED"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,"Changed") end
    end
end
-- The client reports every quest change to everyone listening, most of them
-- about quests that look the same as before. Compare first, draw second.
local function stamp(list)
    local t={}
    for _,q in ipairs(list) do
        if q.tracking==true then
            t[#t+1]=tostring(q.id)..tostring(q.name)..(q.complete and "c" or "")..((q.timeLeft or 0)>0 and "t" or "")
            for _,c in ipairs(q.conditions or {}) do t[#t+1]=tostring(c.name)..(c.curCounter or 0).."/"..(c.maxCounter or 0) end
        end
    end
    return table.concat(t,";")
end
function m:Changed()
    local data=DataUtils and DataUtils.GetQuests and DataUtils.GetQuests()
    if data and self.ready and self.seen==stamp(data) then return end
    self:Refresh()
end
function m:Refresh()
    local data=DataUtils and DataUtils.GetQuests and DataUtils.GetQuests()
    if not data then
        self.ready=false;self.Tick=nil;self.rows=nil;self.seen=nil
        G.show(self.window,false)
        return
    end
    local list={}
    for _,q in ipairs(data) do
        if q.tracking==true and q.name and q.name~=L"" then list[#list+1]=q end
    end
    paint(self,self.window,list,false)
    self.ready=true
    self.seen=stamp(data)
end
m.interval=1
function m:UpdateTimers()
    if not DataUtils.GetQuestData then return end
    for n,id in pairs(self.timers) do
        local q=DataUtils.GetQuestData(id)
        if not q or not q.tracking or q.complete or (q.timeLeft or 0)<=0 then
            self.timers[n]=nil
            G.show(n.."Timer",false)
        else LabelSetText(n.."Timer",clock(q)) end
    end
    if not next(self.timers) then self.Tick=nil end
end
function m:OnDisable() self.ready=false;self.Tick=nil;self.rows=nil end
function G.questToggle()
    if not m.active then return end
    m.db.closed=not m.db.closed
    G.call(m,"Refresh")
end
local function turn(delta)
    if not m.active or m.db.closed or not m.pages or m.pages<2 then return end
    m.page=(m.page-1+delta)%m.pages+1
    G.call(m,"Refresh")
end
function G.questPage() turn(1) end
function G.questBack() turn(-1) end
local function active()
    local i=tonumber(SystemData.ActiveWindow.name:match("Title(%d+)$"))
    return m.active and m.rows and m.rows[i]
end
function G.questOver()
    local r=active()
    if r then
        local c=r.color==white and gold or white
        LabelSetTextColor(r.win.."Name",c[1],c[2],c[3])
    end
end
function G.questOut()
    local r=active()
    if r then
        local c=r.color
        LabelSetTextColor(r.win.."Name",c[1],c[2],c[3])
    end
end
function G.questClick(flags)
    local r=active()
    if not r then return end
    if SystemData.ButtonFlags and flags==SystemData.ButtonFlags.SHIFT and EA_ChatWindow and EA_ChatWindow.InsertQuestLink then
        EA_ChatWindow.InsertQuestLink(r.q)
    elseif TomeWindow and TomeWindow.OpenToQuest then
        if MenuBarWindow and MenuBarWindow.ToggleTomeWindow and not WindowGetShowing("TomeWindow") then MenuBarWindow.ToggleTomeWindow() end
        TomeWindow.OpenToQuest(r.q.id)
    end
end
G:Register(m)

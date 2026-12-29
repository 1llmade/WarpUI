local G=WarpUI
local m=G:NewModule("Notifications")
m.title,m.icon,m.template="Alerts","G7Horn","G922Notices"
m.description="Short alerts and rewards, and one small line when you cannot cast."
m.width,m.height,m.x,m.y=430,132,.5,.20
m.options={G.step("duration","Hold time","Layout",2,10,1,4," s"),
    G.step("shadow","Shadow strength","Layout",0,100,5,45,"%"),
    G.step("limit","Visible messages","Layout",1,5,1,3,""),
    G.flag("exclusive","Hide the game's own","Show",true),
    G.flag("party","Nearby parties","Show",true),G.flag("quest","Quests","Show",true),
    G.flag("zone","Zone discoveries","Show",true),G.flag("loot","Loot and money","Show",true),
    G.flag("reward","XP, renown and influence","Show",true),G.flag("system","System messages","Show",true),
    G.choice("errors","Out of range and other errors","Show","small",{"small","Small line"},{"off","Hidden"},{"game","Game's big text"})}
local colors={zone={150,218,238},quest={145,232,178},party={170,206,245},
    loot={241,212,155},xp={249,216,149},rr={203,171,252},system={224,230,239},battle={255,176,120}}
local icons={zone="G7Flag",quest="G7Quest",party="G5OpenParty",loot="G5BackPack",coin="G5Coin",xp="G7Trophy",rr="G7War",system="G7Horn",battle="G7City"}
colors.coin=colors.loot
-- Loot lines cover the whole group and flood in RvR. Only yours matter here.
local function mine(text)
    if not text:match(L"^You") then return false end
    return not text:match(L"^You are not eligible") and not text:match(L"^You cannot")
end
local function draw(w,items)
    local y=0
    for i=1,5 do
        local r=w.."Row"..i
        local a=items[i]
        G.show(r,a~=nil)
        if a then
            local txt=a.text
            if a.count>1 then txt=txt..L"  x"..towstring(a.count) end
            G.box(r,"Text",28,0,400,28)
            G.text(r.."Text",txt,18,colors[a.kind])
            local h,wide=28,400
            if LabelGetTextDimensions then
                local width,actual=LabelGetTextDimensions(r.."Text")
                if width and width>0 then wide=G.clamp(width,55,400) end
                h=math.max(28,(actual or 0)+4)
            end
            G.box(w,"Row"..i,0,y,430,h)
            WindowSetDimensions(r.."Text",400,h)
            -- Row alpha handles the entire fade, including the shadow.
            G.show(r.."Mist",m.db.shadow>0)
            if m.db.shadow>0 then
                G.box(r,"Mist",-22,-9,wide+84,h+20)
                WindowSetAlpha(r.."Mist",m.db.shadow/100)
            end
            G.box(r,"Icon",2,(h-20)/2,20,20)
            G.image(r.."Icon",icons[a.kind],64)
            WindowSetAlpha(r,a.alpha);WindowSetFontAlpha(r,a.alpha)
            y=y+h+3
        end
    end
    WindowSetDimensions(w,430,math.max(y,32))
    G.show(w,#items>0)
end
function m:Preview(w)
    draw(w,{{text=L"By Torchlight",kind="quest",count=1,alpha=1},
        {text=L"Nordland",kind="zone",count=1,alpha=1},
        {text=L"120 XP",kind="xp",count=1,alpha=1}})
end
local function fade(self,dt)
    if G.layoutOn() then return end
    local changed=false
    for i=#self.items,1,-1 do
        local a=self.items[i]
        a.left=a.left-dt
        if a.left<=0 then changed=true;table.remove(self.items,i);changed=true
        elseif a.left<.65 then
            local x=a.left/.65
            a.alpha=x*x*(3-2*x)
            local r=self.window.."Row"..i
            WindowSetAlpha(r,a.alpha);WindowSetFontAlpha(r,a.alpha)
        end
    end
    if changed or self.dirty then self.dirty=nil;draw(self.window,self.items) end
    if #self.items==0 then self.Tick=nil end
end
-- Points add up in one line while it is on screen: "1,240 Renown".
local sum=G.sum
function m:Push(kind,text,amount,unit)
    if not text or text==L"" or G.layoutOn() then return false end
    local queue=self.items
    local a=queue[1]
    if amount and unit then
        a=nil
        for _,o in ipairs(queue) do if o.unit==unit then a=o end end
        text=towstring(sum(amount)..unit)
    end
    if a and amount then
        a.amount=a.amount+amount
        a.text=towstring(sum(a.amount)..unit)
    elseif a and a.kind==kind and a.text==text and not a.unit then a.count=a.count+1
    else
        a={kind=kind,text=text,count=1,amount=amount,unit=unit}
        table.insert(queue,1,a)
        if #queue>self.db.limit then table.remove(queue) end
    end
    a.alpha,a.left=1,self.db.duration+.65
    -- Draw the first at once. The rest of a burst shares the next pass.
    local now=G.frameTime or 0
    if self.drawn and now-self.drawn<.1 then self.dirty=true
    else self.drawn=now;draw(self.window,queue) end
    self.Tick=fade
    return true
end
-- Pair each world reward with at most one matching log entry, in either
-- order. Identical consecutive gains from one source still count separately.
local function reward(self,id,amount,source,kind,text)
    if not amount or not id then return self:Push(kind,text) end
    local now=G.frameTime or 0
    local pending=self.recent
    for i=#pending,1,-1 do
        local a=pending[i]
        if now-a.at>.75 then table.remove(pending,i)
        elseif a.id==id and a.amount==amount and a.source~=source then
            table.remove(pending,i)
            return true
        end
    end
    if not self:Push(kind,text,amount,self.units[id]) then return false end
    if #pending>=32 then table.remove(pending,1) end
    pending[#pending+1]={id=id,amount=amount,at=now,source=source}
    return true
end
function m:Log(id,raw)
    local kind=self.filters[id]
    if not kind or not raw then return end
    local text=(wstring and wstring.gsub or string.gsub)(raw,L"<[^>]+>",L"")
    if self.db.exclusive and (kind=="xp" or kind=="rr") then
        local digits=text:match(L"(%d[%d,]*)")
        local amount
        if digits then
            local plain=(wstring and wstring.gsub or string.gsub)(digits,L",",L"")
            amount=tonumber(WStringToString and WStringToString(plain) or plain)
        end
        reward(self,id,amount,"log",kind,text)
    elseif kind=="loot" and not mine(text) then return
    else self:Push(kind,text) end
end
-- "Target is out of range" and its kind. One small line in one place. The same
-- message again only keeps it there, a new one replaces it. The client fades it.
local oops="G16Oops"
local shown
local function complain(text)
    if not DoesWindowExist(oops) then
        G.create(oops,oops)
        WindowSetScale(oops,G.baseScale())
        G.anchor(oops,"top","Root","top",0,250)
    end
    if shown~=text or not WindowGetShowing(oops) then shown=text;G.text(oops.."Text",text,16,{255,140,124}) end
    WindowStopAlphaAnimation(oops.."Text")
    WindowSetAlpha(oops.."Text",1);WindowSetFontAlpha(oops.."Text",1)
    WindowSetShowing(oops,true)
    WindowStartAlphaAnimation(oops.."Text",Window.AnimationType.EASE_OUT,1,0,.4,false,1.1,0)
    return true
end
local function route(types,text)
    if not m.active or G.profile().stock or not types or not text or not types[1] then return end
    local t=SystemData.AlertText and SystemData.AlertText.Types
    if not t then return end
    local id=types[1]
    if m.db.errors~="game" and (id==t.COMBAT or id==t.STATUS_ERRORS or id==t.ABILITY) and not types[2] and #text==1 and text[1] and text[1]~=L"" then
        return m.db.errors=="off" or complain(text[1])
    end
    local lines,kind={},nil
    for i,id in ipairs(types) do
        local k
        if m.db.zone and (id==t.ENTERAREA or id==t.ENTERZONE) then k="zone"
        elseif m.db.quest and (id==t.QUEST_NAME or id==t.QUEST_CONDITION or id==t.QUEST_END) then k="quest"
        elseif m.db.system and id==t.DEFAULT then k="system"
        elseif m.db.exclusive and m.db.system and (id==t.STATUS_ACHIEVEMENTS_GOLD or id==t.STATUS_ACHIEVEMENTS_PURPLE or id==t.STATUS_ACHIEVEMENTS_RANK or id==t.STATUS_ACHIEVEMENTS_RENOUN or id==t.GUILD_RANK) then k="system"
        else return end
        if kind and kind~=k then return end
        kind=k
        if text[i] and text[i]~=L"" then lines[#lines+1]=text[i] end
    end
    if #lines==0 or #text>#types then return end
    local s=lines[1]
    for i=2,#lines do s=s..L"  "..lines[i] end
    return m:Push(kind,s)
end
local function party()
    if not m.active or not m.db.party or G.profile().stock then return end
    local list=GetOpenPartyNotificationList()
    if not list then return end
    local text=L"No open parties nearby"
    if #list>0 then
        text=towstring(#list)..(#list==1 and L" open party" or L" open parties")
        for i=1,math.min(3,#list) do
            local p=list[i]
            if p.leaderName then
                text=text..L"   "..G.clean(p.leaderName)
                if p.numGroupMembers then text=text..L" ("..towstring(p.numGroupMembers)..(p.isWarband and L"/24)" or L"/6)") end
            end
        end
    end
    return m:Push("party",text)
end
-- Only consume alerts that rendered successfully. Leave mixed messages,
-- combat warnings, public quests and invitations on the original path.
local function exclusive()
    return m.active and m.db.exclusive and not G.profile().stock and not G.layoutOn()
end
local function tome(a)
    if not exclusive() or not m.db.system or not a then return end
    local text=a.name
    if not text or text==L"" then text=a.text end
    return m:Push("system",text)
end
-- Point gain animations have a separate path from hits and heals.
local gains={{"xp","EXP"," XP"},{"rr","RENOWN"," Renown"},{"xp","INFL"," Influence"}}
local function points(target,data)
    if not exclusive() or not m.db.reward or not data or not data.amount then return end
    local g=gains[data.type]
    if not g then return end
    -- Never discard a gain just because a chat filter exists.
    local id=(SystemData.ChatLogFilters or {})[g[2]]
    return reward(m,id,data.amount,"world",g[1],towstring(data.amount)..towstring(g[3]))
end
local function wrap(self,obj,key,fn)
    if not obj or type(obj[key])~="function" then return end
    for _,h in ipairs(self.hooks) do if h.obj==obj and h.key==key then return end end
    local old=obj[key]
    local function wrapped(...)
        local ok,consumed=pcall(fn,...)
        if not ok or not consumed then return old(...) end
    end
    self.hooks[#self.hooks+1]={obj=obj,key=key,old=old,wrapper=wrapped}
    obj[key]=wrapped
end
function m:Connect()
    wrap(self,EA_System_EventText,"AddPointGain",points)
    wrap(self,TomeAlertWindow,"QueueAlert",tome)
    wrap(self,AlertTextWindow,"SetAlertData",route)
    if GetOpenPartyNotificationList then wrap(self,EA_Window_OpenParty,"OnOpenPartyNotification",party) end
    local f=SystemData.ChatLogFilters or {}
    self.filters,self.units={},{}
    if f.EXP then self.units[f.EXP]=" XP" end
    if f.RENOWN then self.units[f.RENOWN]=" Renown" end
    if f.INFL then self.units[f.INFL]=" Influence" end
    local function add(id,k) if id then self.filters[id]=k end end
    if self.db.loot then add(f.LOOT,"loot");add(f.LOOT_COIN,"coin") end
    if self.db.reward then add(f.EXP,"xp");add(f.RENOWN,"rr");if self.db.exclusive then add(f.INFL,"xp") end end
    if self.db.system then add(f.SYSTEM,"system");add(f.MISC,"system") end
    G.feed.notices(next(self.filters)~=nil)
end
function m:OnEnable()
    self.hooks,self.items,self.recent,self.drawn,self.dirty={},{},{},nil,nil
    self:RegisterEvent("LOADING_END","Connect")
    self:Connect()
end
function m:Refresh() draw(self.window,self.items) end
function m:OnDisable()
    if DoesWindowExist(oops) then WindowSetShowing(oops,false) end
    shown=nil
    for _,h in ipairs(self.hooks or {}) do
        if h.obj[h.key]==h.wrapper then h.obj[h.key]=h.old end
    end
    self.Tick=nil
    G.feed.notices(false)
end
G:Register(m)

-- Abilities. The game's own window stays open underneath with its contents
-- hidden, so the keybind, Escape and morale editing behave as before.
local G=WarpUI
local m=G:NewModule("Book",{anchor={point="topleft",own="topleft",x=60,y=140}})
m.title,m.icon,m.description="Ability list","Abilities","Every ability in one list, grouped by path. Drag to a bar or right-click to place."
m.template,m.width,m.height,m.interval="G7Book",576,560,.1
m.fixed,m.plain,m.movable=true,true,true
m.options={G.step("scale","Size","Layout",60,200,5,100,"%"),G.step("bg","Background","Layout",40,100,5,95,"%"),
    G.flag("dot","Mark what is not on your bars","Show",true),G.flag("detail","Cost, cooldown and range","Show",true)}
local stock="AbilitiesWindow"
local quiet,dim={135,147,163},{105,114,127}
local TOP,LIST,ROW,HEAD,W=92,428,44,28,274
local tabs={{key="STANDARD",name="Actions"},{key="MORALE",name="Morale"},{key="TACTIC",name="Tactics"},{name="General"}}
local parts={"Background","TitleBar","Close","CornerIcon","TopBookend","BottomBookend","ModeTab1","ModeTab2","ModeTab3","ModeTab4",
    "FilterTab1","FilterTab2","FilterTab3","FilterTab4","FilterTab5","FilterTab6","FilterTab7","NoAbilitiesText","PrevPage","NextPage","PageNumber"}
for i=1,20 do parts[#parts+1]="AbilityEntry"..i end
local function aw() return AbilitiesWindow end
local function conceal()
    for _,k in ipairs(parts) do
        local w=stock..k
        if DoesWindowExist(w) and WindowGetShowing(w) then m.kept[k]=true;WindowSetShowing(w,false) end
    end
    WindowSetAlpha(stock,0)
    WindowSetHandleInput(stock,false)
end
local function put(w,text,size,color)
    local c=m.seen[w]
    if c and c[1]==text and c[2]==color then return end
    m.seen[w]={text,color}
    G.text(w,text,size,color)
end
local function lower(s) return tostring(G.clean(s or L"")):lower() end
local function num(n) return n==math.floor(n) and string.format("%d",n) or string.format("%.1f",n) end
local function detail(a,kind)
    if kind=="TACTIC" then return "" end
    local out,id={},a.id
    if kind=="MORALE" then out[1]="Rank "..(a.moraleLevel or 1)
    else
        local ap=GetAbilityActionPointCost and GetAbilityActionPointCost(id) or 0
        out[1]=ap>0 and ap.." AP"..(a.hasAPCostPerSecond and "/s" or "") or "Free"
    end
    local cast=GetAbilityCastTime and GetAbilityCastTime(id) or 0
    if cast>0 then out[#out+1]=num(cast).."s cast" end
    local cd=(GetAbilityCooldown and GetAbilityCooldown(id) or 0)/1000
    if cd>0 then out[#out+1]=cd>=60 and num(cd/60).."m cd" or num(cd).."s cd" end
    local lo,hi=0,0
    if GetAbilityRanges then lo,hi=GetAbilityRanges(id) end
    if (hi or 0)>0 then out[#out+1]=((lo or 0)>0 and lo.."-" or "")..hi.." ft" end
    return table.concat(out,"   ")
end
-- Everything on any bar page, so a hidden page never counts as missing.
local function placed()
    local on={}
    if not GetHotbarData or not GameDefs then return end
    for i=1,GameDefs.HOTBAR_SWAPPABLE_SLOT_COUNT or 60 do
        local _,id=GetHotbarData(i)
        if id and id~=0 then on[id]=true end
    end
    for i=GameDefs.FIRST_GRANTED_ABILITY_SLOT or 1,GameDefs.LAST_GRANTED_ABILITY_SLOT or 0 do
        local _,id=GetHotbarData(i)
        if id and id~=0 then on[id]=true end
    end
    return on
end
local function path(i)
    local p=GameData.Player["SPECIALIZATION_PATH_"..i]
    local n=p and GetSpecializationPathName and GetSpecializationPathName(p)
    return n and n~=L"" and tostring(G.clean(n)) or "Path "..i
end
local function gather()
    local tab=tabs[m.tab]
    local groups,order={},{}
    local function add(rank,name,item)
        local g=groups[name]
        if not g then g={rank=rank,name=name};groups[name]=g;order[#order+1]=g end
        g[#g+1]=item
    end
    if tab.key then
        local on=m.tab==1 and m.db.dot and placed() or nil
        for _,a in pairs(Player.GetAbilityTable(GameData.AbilityType[tab.key]) or {}) do
            local item={id=a.id,name=a.name,sort=lower(a.name),icon=a.iconNum,src=a,sub=m.db.detail and detail(a,tab.key) or ""}
            item.blocked=Player.IsAbilityBlocked and Player.IsAbilityBlocked(a.id,a.abilityType) or false
            item.missing=on~=nil and not on[a.id] and (a.stanceOrder or 0)==0
            if tab.key=="MORALE" then add(a.moraleLevel or 1,"Rank "..(a.moraleLevel or 1),item)
            elseif tab.key=="TACTIC" then
                local kind=(a.tacticType or 0)-(GameData.TacticType and GameData.TacticType.FIRST or 0)
                add(kind,({[0]="Career tactics","Renown tactics","Tome tactics"})[kind] or "Tactics",item)
            elseif (a.minimumRenown or 0)>0 then add(9,"Renown",item)
            elseif (a.specialization or 0)>0 then add(a.specialization,path(a.specialization),item)
            else add(0,"Core",item) end
        end
    else
        local o,g=aw(),aw().GeneralTabs
        o.UpdatePassiveAbilitiesList();o.UpdatePassiveSkillsList();o.UpdateTradeSkillsList()
        for rank,s in ipairs({{g.FILTER_TRADE_SKILLS,"Trades"},{g.FILTER_PASSIVE_SKILLS,"Skills"},{g.FILTER_PASSIVE_ABILITIES,"Passive abilities"}}) do
            for _,d in ipairs(o.GeneralLists[s[1]] or {}) do
                local craft=d.tradeSkillId and d.tradeSkillId~=GameData.TradeSkills.BUTCHERING and d.tradeSkillId~=GameData.TradeSkills.SCAVENGING
                add(rank,s[2],{name=d.name,sort=lower(d.name),icon=d.iconNum,general=d,craft=craft,sub=craft and "Click to open" or ""})
            end
        end
        conceal()
    end
    table.sort(order,function(a,b) return a.rank<b.rank end)
    m.lines={}
    for _,g in ipairs(order) do
        table.sort(g,function(a,b) return a.sort<b.sort end)
        local list={}
        for _,a in ipairs(g) do if not m.query or a.sort:find(m.query,1,true) then list[#list+1]=a end end
        if #list>0 then
            m.lines[#m.lines+1]={head=g.name}
            for i=1,#list,2 do m.lines[#m.lines+1]={list[i],list[i+1]} end
        end
    end
    -- The furthest you can scroll still fills the page.
    local h=0
    m.last=1
    for i=#m.lines,1,-1 do
        h=h+(m.lines[i].head and HEAD or ROW)
        if h>LIST then break end
        m.last=i
    end
    m.at=G.clamp(m.at or 1,1,m.last)
end
local function icon(w,id)
    if m.icons[w]==id then return end
    m.icons[w]=id
    local tex,x,y=GetIconData(id or 0)
    DynamicImageSetTexture(w,tex,x,y)
    DynamicImageSetTextureDimensions(w,64,64)
end
local function cell(w,i,a,x,y)
    local n=w.."Cell"..i
    if not DoesWindowExist(n) then G.create(n,"G7BookCell",w,true) end
    G.box(w,"Cell"..i,x,y,W,ROW-2)
    icon(n.."Icon",a.icon)
    local tint=a.blocked and 110 or 255
    WindowSetTintColor(n.."Icon",tint,tint,tint)
    WindowSetShowing(n.."Dot",a.missing==true)
    local plain=a.sub==""
    G.box(n,"Name",a.missing and 56 or 44,plain and 8 or 2,W-(a.missing and 62 or 50),22)
    put(n.."Name",a.name or L"",16,a.blocked and dim or nil)
    put(n.."Sub",a.sub,14,quiet)
    WindowSetShowing(n,true)
end
local function draw(w)
    local y,c,h=TOP,0,0
    m.cells={}
    for i=m.at,#m.lines do
        local l=m.lines[i]
        local tall=l.head and HEAD or ROW
        -- A heading never sits alone at the bottom.
        if y+tall+(l.head and ROW or 0)>TOP+LIST then break end
        if l.head then
            h=h+1
            local n=w.."Head"..h
            if not DoesWindowExist(n) then G.create(n,"G7BookHead",w) end
            G.box(w,"Head"..h,14,y,W*2,HEAD)
            put(n.."Label",l.head,14,G.gold)
            WindowSetShowing(n,true)
        else
            for j=1,2 do if l[j] then c=c+1;m.cells[c]=l[j];cell(w,c,l[j],12+(j-1)*(W+4),y) end end
        end
        y=y+tall
    end
    for i=c+1,m.usedCells or 0 do WindowSetShowing(w.."Cell"..i,false) end
    for i=h+1,m.usedHeads or 0 do WindowSetShowing(w.."Head"..i,false) end
    m.usedCells,m.usedHeads=c,h
    for i,t in ipairs(tabs) do
        put(w.."Tab"..i.."Label",t.name,16,i==m.tab and G.gold or quiet)
        WindowSetShowing(w.."Tab"..i.."Mark",i==m.tab)
    end
    put(w.."Title","Abilities",18)
    put(w.."CloseLabel","X",16,quiet)
    put(w.."Hint",m.query and "" or "Search",14,dim)
    put(w.."Empty",#m.lines==0 and (m.query and "Nothing matches" or "Nothing learned yet") or "",16,quiet)
    local dots=m.tab==1 and m.db.dot
    WindowSetShowing(w.."Dot",dots)
    put(w.."Legend",dots and "Not on your action bars" or "",14,quiet)
    local more=m.last>1
    WindowSetShowing(w.."Rail",more);WindowSetShowing(w.."Thumb",more)
    if more then
        local size=math.max(30,math.floor(LIST*(#m.lines-m.last+1)/#m.lines))
        G.box(w,"Thumb",568,TOP+math.floor((LIST-size)*(m.at-1)/(m.last-1)+.5),3,size)
    end
    for _,k in ipairs({"Up","Down"}) do WindowSetShowing(w..k,more) end
    put(w.."UpLabel","Up",14,m.at>1 and G.muted or dim);put(w.."DownLabel","Down",14,m.at<m.last and G.muted or dim)
end
local function redraw()
    m.stale=false
    gather();draw(m.window)
end
local function show()
    if m.open then return end
    m.open,m.at=true,1
    G.place(m)
    redraw()
    WindowSetShowing(m.window,true)
end
local function hide()
    if not m.open then return end
    m.open=false
    if m.query then TextEditBoxSetText(m.window.."Field",L"");m.query=nil end
    WindowAssignFocus(m.window.."Field",false)
    G.untip()
    WindowSetShowing(m.window,false)
end
local function hook(name,after)
    local o=aw()
    local original=o[name]
    if type(original)~="function" then return end
    local mine=function(...)
        local a=original(...)
        if m.active then pcall(after) end
        return a
    end
    m.hooks[name]={original=original,mine=mine}
    o[name]=mine
end
function m:Initialize()
    G.create(self.window,self.template)
    WindowSetHandleInput(self.window,true)
    if TextEditBoxSetTextColor then TextEditBoxSetTextColor(self.window.."Field",240,242,246) end
end
function m:Preview(w)
    self.seen,self.icons={},{}
    local keep={self.lines,self.at,self.last,self.tab,self.usedCells,self.usedHeads,self.query,self.cells}
    local function a(name,sub,missing) return {name=name,sort=name,icon=1,sub=self.db.detail and sub or "",missing=missing and self.db.dot} end
    self.tab,self.at,self.last,self.query,self.usedCells,self.usedHeads=1,1,1,nil,0,0
    self.lines={{head="Core"},{a("First ability","25 AP   5 ft"),a("Second ability","30 AP   10s cd   65 ft")},{a("Third ability","Free   30s cd",true)},
        {head="Path of an example"},{a("Fourth ability","35 AP   1.5s cast   100 ft"),a("Fifth ability","40 AP   20s cd",true)}}
    WindowSetAlpha(w.."BG",self.db.bg/100);WindowSetAlpha(w.."Edge",self.db.bg/100)
    draw(w)
    self.lines,self.at,self.last,self.tab,self.usedCells,self.usedHeads,self.query,self.cells=keep[1],keep[2],keep[3],keep[4],keep[5],keep[6],keep[7],keep[8]
    self.seen,self.icons={},{}
    WindowSetShowing(w,true)
end
function m:Ready() return aw()~=nil and DoesWindowExist(stock) and aw().GeneralLists~=nil and Player~=nil and Player.GetAbilityTable~=nil end
function m:OnEnable()
    self.hooks,self.kept={},self.kept or {}
    self.waiting=not self:Ready()
    if self.waiting then return end
    self.seen,self.icons,self.open,self.tab={},{},false,self.tab or 1
    WindowSetAlpha(self.window.."BG",self.db.bg/100);WindowSetAlpha(self.window.."Edge",self.db.bg/100)
    hook("OnOpen",function() conceal();show() end)
    hook("OnClose",hide)
    for _,e in ipairs({"PLAYER_ABILITIES_LIST_UPDATED","PLAYER_SINGLE_ABILITY_UPDATED","PLAYER_BLOCKED_ABILITIES_UPDATED","TRADE_SKILL_UPDATED","PLAYER_HOT_BAR_UPDATED"}) do
        if SystemData.Events[e] then self:RegisterEvent(e,"Mark") end
    end
    if WindowGetShowing(stock) then conceal();show() end
end
function m:Mark() self.stale=true end
function m:Refresh() if self.open then G.place(self);redraw() end end
function m:Tick(dt)
    if not self.open then return end
    if not WindowGetShowing(stock) then hide();return end
    -- The stock window shows its rows again whenever its own list changes.
    if self.stale then conceal();redraw() return end
    self.beat=(self.beat or 0)+dt
    if self.beat>=.5 then self.beat=0;conceal() end
end
function m:OnDisable()
    hide()
    local o=aw()
    for name,h in pairs(self.hooks or {}) do if o and o[name]==h.mine then o[name]=h.original end end
    self.hooks={}
    if self.waiting or not DoesWindowExist(stock) then return end
    WindowSetAlpha(stock,1)
    WindowSetHandleInput(stock,true)
    for k in pairs(self.kept or {}) do if DoesWindowExist(stock..k) then WindowSetShowing(stock..k,true) end end
    self.kept={}
    if o.SetMode then pcall(o.SetMode,o.currentMode or 1) end
end
local function at() return m.open and m.cells[tonumber(SystemData.ActiveWindow.name:match("Cell(%d+)$")) or 0] end
function G.bookClose() if WindowGetShowing(stock) then aw().Hide() end;hide() end
function G.bookTab()
    m.tab=tonumber(SystemData.ActiveWindow.name:match("Tab(%d)$")) or 1
    m.at=1;G.untip();redraw()
end
local function scroll(by)
    if not m.open then return end
    local to=G.clamp(m.at+by,1,m.last)
    if to~=m.at then m.at=to;G.untip();draw(m.window) end
end
function G.bookWheel(x,y,delta) if delta and delta~=0 then scroll(delta>0 and -1 or 1) end end
function G.bookUp() scroll(-6) end
function G.bookDown() scroll(6) end
function G.bookSearch()
    if not m.open then return end
    local t=lower(TextEditBoxGetText(m.window.."Field") or L"")
    m.query=t~="" and t or nil
    m.at=1;redraw()
end
function G.bookSearchEnd()
    TextEditBoxSetText(m.window.."Field",L"")
    WindowAssignFocus(m.window.."Field",false)
    m.query=nil
    if m.open then redraw() end
end
function G.bookGrabAbility()
    local a=at()
    if a and a.id then G.untip();Cursor.PickUp(Cursor.SOURCE_ACTION_LIST,nil,a.id,a.icon,false) end
end
function G.bookRelease()
    local a=at()
    if a and a.craft and not (Cursor.IconOnCursor and Cursor.IconOnCursor()) then
        local id=a.general.tradeSkillId
        if id==GameData.TradeSkills.SALVAGING then SalvagingWindow.BeginSalvage() else CraftingSystem.ToggleShowing(id) end
    end
    Cursor.Clear()
end
function G.bookPlace()
    local a=at()
    if not a or not a.id then return end
    if m.tab==1 then SetHotbarData(-1,GameData.PlayerActions.DO_ABILITY,a.id)
    elseif m.tab==2 then SetMoraleBarData(a.src.moraleLevel,a.id)
    else TacticsEditor.ExternalAddTactic(a.id) end
end
function G.bookOver()
    G.hover()
    local a,w=at(),SystemData.ActiveWindow.name
    if not a or not Tooltips then return end
    local side=Tooltips.ANCHOR_WINDOW_RIGHT
    if a.id then
        local note=a.blocked and GetString(StringTables.Default.TEXT_BLOCKED_ABILITY_DESC) or a.missing and towstring("Not on your action bars. Drag it there or right-click.") or nil
        Tooltips.CreateAbilityTooltip(a.src,w,side,note)
    elseif a.general.tradeSkillId then Tooltips.CreateTradeskillTooltip(a.general.tradeSkillId);Tooltips.AnchorTooltip(side)
    elseif a.general.id and Player.GetAbilityData then Tooltips.CreateAbilityTooltip(Player.GetAbilityData(a.general.id),w,side)
    else
        local lines={{a.name,G.gold}}
        if a.general.advanceID then lines[2]={GetStringFromTable("PackageDescriptions",a.general.advanceID)} end
        G.tip(w,lines,side)
    end
end
function G.bookGrab()
    if Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() then return end
    WindowSetMoving(m.window,true);m.moving=true
end
function G.bookDrop()
    WindowSetMoving(m.window,false)
    if not m.moving then return end
    m.moving=false
    local point,own,ref,x,y=WindowGetAnchor(m.window,1)
    if ref~="Root" or not x then return end
    m.db.anchor={point=point,own=own,x=x,y=y}
end
G:Register(m)

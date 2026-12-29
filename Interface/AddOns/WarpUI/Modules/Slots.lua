-- Tactics and morale. The game keeps every rule: what fits, what is locked,
-- when tactics can change and what a key press does. These are new faces for
-- it, plus a picker so you never have to drag from the ability book.
local G=WarpUI
local dim,red={105,114,127},{255,130,120}
local function icon(w,num)
    WindowSetShowing(w.."Icon",num~=nil and num>0)
    if num and num>0 then
        local tex,x,y=GetIconData(num)
        DynamicImageSetTexture(w.."Icon",tex,x,y)
        DynamicImageSetTextureDimensions(w.."Icon",64,64)
    end
end
local function edge(w,c) WindowSetTintColor(w.."Edge",c[1],c[2],c[3]) end
local function fit(w,size)
    WindowSetDimensions(w,size,size)
    G.framed(w,"Edge",{"Fill","Icon","Shade","Hover"},0,0,size,2)
end
local function which(key) return tonumber(SystemData.ActiveWindow.name:match("^G5HUD"..key.."Slot(%d+)$")) end

-- Picker: a short list that opens above a slot.
local pick,list,page,choose,owner,grace="G7SlotPicker",{},1,nil,nil,0
local function drawPick()
    local pages=math.max(1,math.ceil(#list/10))
    page=G.clamp(page,1,pages)
    local n=0
    for i=1,10 do
        local a=list[(page-1)*10+i]
        local w=pick.."Row"..i
        WindowSetShowing(w,a~=nil)
        if a then
            n=n+1
            icon(w,a.iconNum)
            G.text(w.."Label",a.name or L"",16,a.used and dim or nil)
        end
    end
    G.text(pick.."Page",pages>1 and page.."/"..pages.."  scroll" or "",14,G.muted)
    local h=36+math.max(n,1)*32
    WindowSetDimensions(pick,250,h);WindowSetDimensions(pick.."Edge",250,h);WindowSetDimensions(pick.."BG",248,h-2)
end
function G.pickClose()
    G.pickOpen=false
    if DoesWindowExist(pick) then WindowSetShowing(pick,false) end
end
local function openPick(m,slot,title,items,fn)
    G.untip()
    G.create(pick,"G7Picker",nil,true)
    list,page,choose,owner,grace=items,1,fn,slot,1.2
    table.sort(list,function(a,b)
        if (a.used and 1 or 0)~=(b.used and 1 or 0) then return not a.used end
        if (a.top or 9)~=(b.top or 9) then return (a.top or 9)<(b.top or 9) end
        return tostring(a.name)<tostring(b.name)
    end)
    G.text(pick.."Title",#items>0 and title or "Nothing learned for this slot",16,G.gold)
    WindowSetScale(pick,G.baseScale()*G.scale(m))
    local _,y=WindowGetScreenPosition(slot)
    local high=y and y<380*G.baseScale()
    G.anchor(pick,high and "bottomleft" or "topleft",slot,high and "topleft" or "bottomleft",0,high and 4 or -4)
    drawPick()
    G.pickOpen=true
    WindowSetShowing(pick,true)
end
function G.pickPass(dt)
    local over=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    if over:sub(1,#pick)==pick or over==owner then grace=.35 else grace=grace-dt end
    if grace<=0 or G.layoutOn() then G.pickClose() end
end
local function picked() return list[(page-1)*10+(tonumber(SystemData.ActiveWindow.name:match("Row(%d+)$")) or 0)] end
function G.pickClick()
    local a=picked()
    if not a or not choose then return end
    if not a.used then choose(a) end
    G.untip();G.pickClose()
end
function G.pickOver()
    G.hover()
    local a=picked()
    if a and a.src and Tooltips and Tooltips.CreateAbilityTooltip then
        Tooltips.CreateAbilityTooltip(a.src,SystemData.ActiveWindow.name,Tooltips.ANCHOR_WINDOW_RIGHT)
    end
end
function G.pickWheel(x,y,delta)
    if not delta or delta==0 then return end
    page=page+(delta>0 and -1 or 1)
    G.untip();drawPick()
end
local function known(kind)
    return Player and Player.GetAbilityTable and GameData.AbilityType and Player.GetAbilityTable(GameData.AbilityType[kind]) or {}
end
local function ability(id,kind)
    return id and id>0 and Player and Player.GetAbilityData and Player.GetAbilityData(id,Player.AbilityType and Player.AbilityType[kind]) or nil
end

G.openPick,G.knownAbilities,G.slotIcon=openPick,known,icon
-- ---------------------------------------------------------------- tactics
local t=G:NewModule("Tactics",{anchor={point="bottomright",own="bottomright",x=-495,y=-60}})
t.title,t.icon,t.description="Tactics","ToK","Your tactics and saved sets. Click a slot to choose, right-click to remove."
t.template,t.width,t.height,t.interval="G7Tactics",300,62,.25
t.options={G.step("size","Slot size","Layout",26,64,2,40," px"),G.step("gap","Spacing","Layout",0,12,1,3," px"),
    G.flag("sets","Set buttons","Show",true),G.flag("empty","Empty slots","Show",true),G.flag("quiet","Dim while locked in combat","Show",true)}
local kinds={{240,192,103},{170,120,250},{74,201,170}}
local names={"Career tactics","Renown tactics","Tome tactics"}
local function tone(kind) return kinds[kind-(GameData.TacticType and GameData.TacticType.FIRST or 0)+1] or kinds[1] end
local function title(kind) return names[kind-(GameData.TacticType and GameData.TacticType.FIRST or 0)+1] or "Tactics" end
function t:Measure()
    local d=self.db
    self.width=math.max(d.sets and 138 or 0,(self.count or 6)*(d.size+d.gap)-d.gap)
    self.height=(d.sets and 22 or 0)+d.size
end
local function layTactics(self,w,n)
    local d=self.db
    WindowSetDimensions(w,self.width,self.height)
    for i=1,5 do G.show(w.."Set"..i,d.sets) end
    G.show(w.."Note",d.sets)
    for i=1,10 do
        local s=w.."Slot"..i
        G.anchor(s,"topleft",w,"topleft",(i-1)*(d.size+d.gap),d.sets and 22 or 0)
        fit(s,d.size)
        G.box(s,"Plus",0,0,d.size,d.size-2)
        G.show(s,i<=n)
    end
end
local function drawSlot(self,w,c,data,kind,blocked,locked)
    local key=table.concat({data and data.id or 0,kind,blocked and 1 or 0,locked and 1 or 0},"/")
    if c.key==key then return end
    c.key=key
    icon(w,data and (data.iconNum or data.icon))
    local k=tone(kind)
    edge(w,blocked and {150,50,46} or data and k or {math.floor(k[1]*.4),math.floor(k[2]*.4),math.floor(k[3]*.4)})
    G.text(w.."Plus",not data and (blocked and "x" or "+") or "",22,blocked and red or {math.floor(k[1]*.7),math.floor(k[2]*.7),math.floor(k[3]*.7)})
    WindowSetAlpha(w.."Shade",blocked and .5 or locked and self.db.quiet and .45 or 0)
    WindowSetShowing(w,data~=nil or self.db.empty)
end
-- Same order and same filling rule as the stock window, so slot 3 here is
-- slot 3 there and the stock click handlers can be used as they are.
local function readTactics()
    local slots,counts={},GetNumTacticsSlots and GetNumTacticsSlots() or {}
    local first,last=GameData.TacticType.FIRST,GameData.TacticType.NUM_TYPES
    for kind=first,last do for i=1,counts[kind] or 0 do slots[#slots+1]={kind=kind} end end
    for _,id in pairs(GetActiveTactics() or {}) do
        local a=ability(id,"TACTIC")
        for i=1,a and a.numTacticSlots or 0 do
            for _,s in ipairs(slots) do if s.kind==a.tacticType and not s.data then s.data=a;break end end
        end
    end
    return slots
end
local function sameSet(set,active)
    local n,m=0,0
    for _ in pairs(active) do m=m+1 end
    for _,id in pairs(set or {}) do n=n+1;if not active[id] then return false end end
    return n==m
end
local function findSet()
    local active={}
    for _,id in pairs(GetActiveTactics() or {}) do active[id]=true end
    for i=0,4 do if sameSet(GetTacticsSet(i),active) then return i end end
end
function t:Ready() return TacticsEditor~=nil and GetActiveTactics~=nil and DoesWindowExist("EA_TacticsEditorContents") end
function t:Initialize() G.create(self.window,self.template,nil,true) end
function t:OnEnable()
    self.waiting=not self:Ready()
    self.cells,self.slots,self.note,self.setShown={},{},nil,nil
    if self.waiting then WindowSetShowing(self.window,false);return end
    for _,e in ipairs({"PLAYER_ACTIVE_TACTICS_UPDATED","PLAYER_NUM_TACTIC_SLOTS_UPDATED","PLAYER_BLOCKED_ABILITIES_UPDATED","LOADING_END","PLAYER_CAREER_RANK_UPDATED"}) do
        if SystemData.Events[e] then self:RegisterEvent(e) end
    end
    self.count=nil
end
local function locked() return TacticsEditor and TacticsEditor.isDisabled and true or false end
function t:Refresh()
    if self.waiting then return end
    local slots=readTactics()
    self.slots=slots
    local n=math.min(10,#slots)
    if self.count~=n then
        self.count=n
        self:Measure()
        layTactics(self,self.window,n)
        self.cells={}
        G.place(self)
    end
    if n==0 then if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end;return end
    local off=locked()
    local career=0
    local allowed=math.min(math.max(math.floor((GameData.Player.level or 1)/8),1),4)
    for i=1,n do
        local s=slots[i]
        if s.kind==GameData.TacticType.CAREER then career=career+1 end
        s.blocked=s.kind==GameData.TacticType.CAREER and career>allowed or false
        self.cells[i]=self.cells[i] or {}
        drawSlot(self,self.window.."Slot"..i,self.cells[i],s.data,s.kind,s.blocked,off)
    end
    local set=self.want or findSet()
    if self.want and findSet()==self.want then self.want=nil end
    if self.setShown~=(set or -1) or self.setOff~=off then
        self.setShown,self.setOff=set or -1,off
        for i=1,5 do
            local on=set==i-1
            G.text(self.window.."Set"..i.."Label",tostring(i),14,on and G.gold or off and dim or G.muted)
            WindowSetTintColor(self.window.."Set"..i.."Bg",on and 47 or 18,on and 43 or 21,on and 36 or 27)
        end
    end
    self.off=off
    if not WindowGetShowing(self.window) then WindowSetShowing(self.window,true) end
end
-- The lock after combat is a countdown, so only that part is timed.
function t:Tick()
    if self.waiting then return end
    local off=locked()
    if off~=self.off then self:Refresh() end
    local left=off and not GameData.Player.inCombat and math.ceil(TacticsEditor.TimeUntilEnable or 0) or 0
    local note=off and (left>0 and "unlocks in "..left.."s" or "locked in combat") or ""
    if note~=self.note then self.note=note;G.text(self.window.."Note",self.db.sets and note or "",14,G.muted) end
end
function t:OnDisable() G.pickClose() end
function t:Preview(w)
    local n=self.count or 6
    self:Measure()
    layTactics(self,w,n)
    local first=GameData.TacticType and GameData.TacticType.FIRST or 0
    for i=1,n do
        local s=w.."Slot"..i
        local kind=first+(i<=math.max(1,n-2) and 0 or i==n-1 and 1 or 2)
        drawSlot(self,s,{},i%3~=0 and {id=i,iconNum=0} or nil,kind,false,false)
        WindowSetShowing(s,true)
        if i%3~=0 then WindowSetShowing(s.."Icon",true);G.image(s.."Icon",({"G5Abilities","G5Skull","G5Character","G5Enemy"})[(i-1)%4+1],64) end
    end
    for i=1,5 do G.text(w.."Set"..i.."Label",tostring(i),14,i==1 and G.gold or G.muted) end
    G.text(w.."Note","",14)
    if w==self.window then self.cells,self.setShown={},nil end
    WindowSetShowing(w,true)
end
local function giveId(i) WindowSetId(SystemData.ActiveWindow.name,i) end
function G.tacDown(...)
    local i=which("Tactics")
    if not i or not t.active then return end
    t.dropped=Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() or false
    if t.dropped then giveId(i);TacticsEditor.OnActiveTacticLButtonDown(...) end
end
function G.tacUp()
    local i=which("Tactics")
    local s=i and t.slots and t.slots[i]
    if not s or t.dropped then t.dropped=false;return end
    if locked() or s.blocked then return end
    local used,items={},{}
    for _,x in ipairs(t.slots) do if x.data then used[x.data.id]=true end end
    for id,a in pairs(known("TACTIC")) do
        if type(a)=="table" and a.tacticType==s.kind and (a.numTacticSlots or 0)>0 then
            items[#items+1]={used=used[a.id] or false,src=a,id=a.id,name=a.name,iconNum=a.iconNum}
        end
    end
    openPick(t,t.window.."Slot"..i,title(s.kind),items,function(a)
        -- The row takes the slot's number, so the stock remove acts on it.
        giveId(i)
        if s.data then TacticsEditor.OnActiveTacticRButtonDown(0) end
        TacticsEditor.ExternalAddTactic(a.id)
        t:Refresh()
    end)
end
function G.tacAlt(...)
    local i=which("Tactics")
    if not i or not t.active then return end
    giveId(i);G.untip()
    TacticsEditor.OnActiveTacticRButtonDown(...)
end
function G.tacOver(...)
    local i=which("Tactics")
    local s=i and t.slots and t.slots[i]
    if not s then return end
    WindowSetAlpha(SystemData.ActiveWindow.name.."Hover",.14)
    giveId(i)
    if s.data then pcall(TacticsEditor.OnMouseoverActiveTactic,...)
    else G.tip(SystemData.ActiveWindow.name,{{title(s.kind),tone(s.kind)},{s.blocked and "This slot opens at a higher rank." or locked() and "Tactics are locked in combat." or "Click to choose a tactic."}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP) end
end
function G.tacOut() WindowSetAlpha(SystemData.ActiveWindow.name.."Hover",0);G.untip() end
local function setIndex() return tonumber(SystemData.ActiveWindow.name:match("Set(%d)$")) end
function G.tacSetUp()
    local i=setIndex()
    if not i or not t.active or locked() then return end
    t.want=i-1
    TacticsEditor.OnSetMenuSelectionChanged(i)
    G.untip()
    t:Refresh()
end
function G.tacSetOver()
    G.hover()
    local i=setIndex()
    if not i then return end
    local lines={{"Set "..i,G.gold}}
    for _,id in pairs(GetTacticsSet(i-1) or {}) do
        local a=ability(id,"TACTIC")
        if a then lines[#lines+1]={a.name} end
    end
    if #lines==1 then lines[2]={"Empty",G.muted} end
    lines[#lines+1]={locked() and "Locked in combat" or "Click to use this set",G.muted}
    G.tip(SystemData.ActiveWindow.name,lines,Tooltips and Tooltips.ANCHOR_WINDOW_TOP)
end
function G.tacSetOut() G.leave() end
G:Register(t)

-- ----------------------------------------------------------------- morale
local m=G:NewModule("Morale",{anchor={point="bottomright",own="bottomright",x=-280,y=-60}})
m.title,m.icon,m.description="Morale","Skull","Four morale abilities with a charge bar under each. Click or use your key."
m.template,m.width,m.height,m.interval="G7Morale",196,56,.1
m.options={G.step("size","Button size","Layout",28,80,2,46," px"),G.step("gap","Spacing","Layout",0,20,1,4," px"),G.step("barH","Charge bar","Layout",2,16,1,4," px"),
    G.flag("keys","Keybinds","Text",true),G.color("ready","Ready color","Colors",1),G.color("charge","Charging color","Colors",9),
    G.flag("empty","Empty slots","Show",true),G.flag("quiet","Hide at zero out of combat","Show",false)}
function m:Measure()
    local d=self.db
    self.width=4*(d.size+d.gap)-d.gap
    self.height=d.size+d.barH+6
end
local function layMorale(self,w)
    local d=self.db
    WindowSetDimensions(w,self.width,self.height)
    for i=1,4 do
        local s,x=w.."Slot"..i,(i-1)*(d.size+d.gap)
        G.anchor(s,"topleft",w,"topleft",x,0)
        fit(s,d.size)
        G.box(s,"Key",2,1,d.size-5,16)
        G.box(s,"Time",0,math.floor(d.size/2)-11,d.size,22)
        G.box(w,"Track"..i,x,d.size+3,d.size,d.barH+2)
        G.box(w,"Seg"..i,x+1,d.size+4,d.size-2,d.barH)
    end
end
local function drawMorale(self,w,i,c,data,fill,lit,usable,left)
    local d,s=self.db,w.."Slot"..i
    local num=data and data.iconNum or 0
    if c.num~=num then c.num=num;icon(s,num) end
    local on=data~=nil or d.empty
    if c.on~=on then c.on=on;WindowSetShowing(s,on);WindowSetShowing(w.."Track"..i,on) end
    local state=not data and "none" or lit and (usable and "ready" or "far") or "wait"
    if c.state~=state then
        c.state=state
        local r=G.tone(d.ready)
        edge(s,state=="ready" and r or state=="far" and {170,60,56} or {46,52,62})
        WindowSetAlpha(s.."Shade",state=="ready" and 0 or state=="far" and .3 or .55)
    end
    local px=math.floor((d.size-2)*G.clamp(fill,0,1)+.5)
    if c.px~=px or c.lit~=lit then
        c.px,c.lit=px,lit
        G.fill(w.."Seg"..i,on and fill or 0,d.size-2,d.barH,G.tone(lit and d.ready or d.charge))
    end
    local text=left>0 and (left<60 and tostring(math.ceil(left)) or math.ceil(left/60).."m") or not data and tostring(i) or ""
    if c.text~=text then c.text=text;G.text(s.."Time",text,20,not data and dim or nil) end
end
local function keyName(i)
    if not (KeyUtils and KeyUtils.GetBindingsForAction) then return "" end
    local b={}
    KeyUtils.GetBindingsForAction("MORALE_BAR_"..i,b)
    if not b[1] or not b[1].name then return "" end
    return KeyUtils.ShortenBindingName and KeyUtils.ShortenBindingName(b[1].name) or b[1].name
end
local function trigger(w,i)
    local k=SystemData.Settings and SystemData.Settings.Keybindings and SystemData.Settings.Keybindings.MORALE_BAR_1
    if k and k.id and WindowSetGameActionTrigger and DoesWindowExist(w) then WindowSetGameActionTrigger(w,k.id+i-1) end
end
function m:Ready() return MoraleSystem~=nil and GetMoraleBarData~=nil and DoesWindowExist("EA_MoraleBarContents") end
function m:Initialize() G.create(self.window,self.template,nil,true) end
function m:OnEnable()
    self.waiting=not self:Ready()
    self.cells={{},{},{},{}}
    self.ids=self.ids or {}
    if self.waiting then WindowSetShowing(self.window,false);return end
    layMorale(self,self.window)
    self.level=GetPlayerMoraleLevel and GetPlayerMoraleLevel() or 0
    self.need={[0]=0}
    for i=1,4 do self.need[i]=GetMoralePercentForLevel(i) or i*25 end
    if not self.percent then self.percent=self.need[self.level] or 0 end
    self:RegisterEvent("PLAYER_MORALE_BAR_UPDATED","Load")
    self:RegisterEvent("PLAYER_MORALE_UPDATED","Charge")
    for _,e in ipairs({"PLAYER_SINGLE_ABILITY_UPDATED","KEYBINDINGS_UPDATED","LOADING_END"}) do if SystemData.Events[e] then self:RegisterEvent(e,"Load") end end
    -- The key press follows the window that holds the trigger.
    for i=1,4 do trigger(self.window.."Slot"..i,i) end
    self:Load()
end
function m:Load()
    if self.waiting then return end
    self.data={}
    for i=1,4 do
        local _,id=GetMoraleBarData(i)
        id=id or 0
        self.data[i]=ability(id,"MORALE")
        if self.ids[i]~=id then
            self.ids[i]=id
            WindowSetGameActionData(self.window.."Slot"..i,GameData.PlayerActions.DO_ABILITY,id,L"")
        end
        if id>0 and Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() and Cursor.Data and Cursor.Data.ObjectId==id and Cursor.Drop then Cursor.Drop(nil) end
        G.text(self.window.."Slot"..i.."Key",self.db.keys and self.data[i] and keyName(i) or "",14)
    end
    self:Refresh()
end
function m:Charge(percent,level)
    self.percent,self.level=percent or 0,level or 0
    self:Refresh()
end
function m:Refresh()
    if self.waiting or not self.data then return end
    if self.db.quiet and self.percent<=0 and not GameData.Player.inCombat then
        if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end;return
    end
    self.busy=false
    for i=1,4 do
        local a,b=self.need[i-1],self.need[i]
        local lit=self.level>=i
        local fill=lit and 1 or b>a and (self.percent-a)/(b-a) or 0
        local data=self.data[i]
        local left=data and GetMoraleCooldown and GetMoraleCooldown(i) or 0
        if left<=1.6 then left=0 end
        local usable=true
        if data and lit then
            if IsAbilityEnabled and not IsAbilityEnabled(data.id) then usable=false
            elseif IsTargetValid then local ok,has=IsTargetValid(data.id);usable=ok or has==false end
        end
        if data and (lit or left>0) then self.busy=true end
        drawMorale(self,self.window,i,self.cells[i],data,fill,lit,usable,left)
    end
    if not WindowGetShowing(self.window) then WindowSetShowing(self.window,true) end
end
-- Range and cooldown only matter once something is charged.
function m:Tick() if self.busy or self.db.quiet then self:Refresh() end end
function m:OnDisable()
    G.pickClose()
    if self.waiting then return end
    for i=1,4 do trigger("EA_MoraleBarContentsButton"..i,i) end
end
function m:Preview(w)
    self:Measure();layMorale(self,w)
    local icons={"G5Abilities","G5Skull","G5Enemy","G5Character"}
    for i=1,4 do
        drawMorale(self,w,i,{},{iconNum=0},i<3 and 1 or i==3 and .55 or 0,i<3,true,0)
        local s=w.."Slot"..i
        WindowSetShowing(s.."Icon",true);G.image(s.."Icon",icons[i],64)
        G.text(s.."Key",self.db.keys and "F"..i or "",14)
    end
    if w==self.window then self.cells={{},{},{},{}} end
    WindowSetShowing(w,true)
end
function G.morDown(...)
    local i=which("Morale")
    if i and Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() and MoraleButton then MoraleButton.OnLButtonDown({m_MoraleLevel=i},...) end
end
local function choices(i)
    local items={}
    for _,a in pairs(known("MORALE")) do
        if type(a)=="table" and a.moraleLevel==i then
            items[#items+1]={used=m.data and m.data[i] and m.data[i].id==a.id or false,src=a,id=a.id,name=a.name,iconNum=a.iconNum}
        end
    end
    openPick(m,m.window.."Slot"..i,"Morale rank "..i,items,function(a) SetMoraleBarData(i,a.id) end)
end
function G.morUp()
    local i=which("Morale")
    if i and m.data and not m.data[i] and not (Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor()) then choices(i) end
end
function G.morAlt() local i=which("Morale");if i and m.data then choices(i) end end
function G.morOver()
    local i=which("Morale")
    if not i or not m.data then return end
    local w=SystemData.ActiveWindow.name
    WindowSetAlpha(w.."Hover",.14)
    local a=m.data[i]
    if a and Tooltips and Tooltips.CreateAbilityTooltip then Tooltips.CreateAbilityTooltip(a,w,Tooltips.ANCHOR_WINDOW_TOP,towstring("Right-click to change"))
    else G.tip(w,{{"Morale rank "..i,G.gold},{"Click to choose an ability."}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP) end
end
function G.morOut() WindowSetAlpha(SystemData.ActiveWindow.name.."Hover",0);G.untip() end
G:Register(m)

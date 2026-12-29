-- Loot rolls. The game's window keeps running underneath: it owns the timers,
-- the automatic rolls and what happens when time runs out. This is its face.
-- Hiding the real window passes on everything, so it is only made invisible.
local G=WarpUI
local m=G:NewModule("Loot",{anchor={point="right",own="right",x=-40,y=190}})
m.title,m.icon,m.description="Loot rolls","BackPack","Left-click an item to need, right-click to greed, middle-click to pass."
m.template,m.previewTemplate,m.width,m.height="G9Loot","G9Loot",272,200
m.options={G.step("rows","Items at once","Layout",1,6,1,4,""),G.step("gap","Spacing","Layout",0,24,2,8," px"),G.flag("names","Names and words","Show",true),G.flag("shade","Soft shadow","Show",true),
    G.flag("fit","Say if you can use it","Show",true),G.flag("all","Pass all button","Show",true)}
local stock="EA_Window_LootRoll"
local need,greed={105,214,174},{240,192,103}
local red,grey={255,130,120},{150,160,174}
local parts={"Background","TitleBar","Close","List","HelpText"}
local function usable(item)
    if not DataUtils or not DataUtils.PlayerCanEventuallyUseItem then return end
    if not ((DataUtils.ItemIsWeapon and DataUtils.ItemIsWeapon(item)) or (DataUtils.ItemIsArmor and DataUtils.ItemIsArmor(item))) then return end
    return DataUtils.PlayerCanEventuallyUseItem(item) and true or false
end
local function draw(self,w,list)
    local d=self.db
    local step=44+d.gap
    local n=math.min(#list,d.rows)
    for i=1,6 do
        local r=w.."Row"..i
        local e=i<=n and list[i]
        if e then
            if not DoesWindowExist(r) then G.create(r,"G9LootRow",w,w==self.window) end
            local item=e.itemData
            e.glassWide=nil
            local c=DataUtils.GetItemRarityColor(item)
            local tone=c and c.r and {c.r,c.g,c.b} or {150,150,150}
            G.anchor(r,"topleft",w,"topleft",0,(i-1)*step)
            G.framed(r,"Frame",{"Icon"},0,0,40,2)
            WindowSetTintColor(r.."Frame",tone[1],tone[2],tone[3])
            G.slotIcon(r,item.iconNum)
            G.text(r.."Name",item.name,16,tone);G.show(r.."Name",d.names)
            local count=item.stackCount or 1
            G.text(r.."Count",count>1 and tostring(count) or "",14)
            for _,b in ipairs({{"Need",e.allowNeed and need or {82,91,104}},{"Greed",greed},{"Pass",grey}}) do
                G.text(r..b[1].."Label",b[1],14,b[2]);G.show(r..b[1],d.names)
            end
            local can=d.fit and d.names and usable(item)
            G.text(r.."Note",can==false and "Not for you" or "",14,can and need or red)
            WindowSetTintColor(r.."Time",240,192,103)
            WindowSetDimensions(r.."Time",40,2)
            -- The shadow is as long as what stands on it.
            G.box(r,"Shade",-24,-13,d.names and 310 or 92,70);G.show(r.."Shade",d.shade)
            G.show(r,true)
        elseif DoesWindowExist(r) then G.show(r,false) end
    end
    local more=#list-n
    local foot=more>0 or d.all and #list>1
    local pass=d.all and #list>1
    G.box(w,"All",d.names and 50 or 0,n*step,60,20);G.show(w.."All",pass);G.text(w.."AllLabel","Pass all",14,grey)
    G.box(w,"More",(d.names and 50 or 0)+(pass and 70 or 0),n*step,90,20);G.text(w.."More",more>0 and "+"..more.." more" or "",14,G.muted)
    WindowSetDimensions(w,m.width,math.max(44,n*step+(foot and 20 or 0)))
end
function m:Measure() self.width,self.height=self.db.names and 272 or 130,math.max(44,self.db.rows*(44+self.db.gap)) end
function m:Initialize()
    G.create(self.window,self.template,nil,true)
    WindowRegisterCoreEventHandler(self.window.."All","OnLButtonUp","WarpUI.lootAll")
end
local function item(name,rarity,icon) return {itemData={name=name,rarity=rarity,iconNum=icon,stackCount=1,id=1},allowNeed=true} end
function m:Preview(w)
    draw(self,w,{item(L"Sovereign Boots",5,3)})
    WindowSetShowing(w,true)
end
function m:Ready() return EA_Window_LootRoll~=nil and DoesWindowExist(stock) end
local function hush(on)
    if not DoesWindowExist(stock) then return end
    WindowSetAlpha(stock,on and 0 or 1)
    WindowSetHandleInput(stock,not on)
    for _,p in ipairs(parts) do if DoesWindowExist(stock..p) then WindowSetShowing(stock..p,not on and p~="HelpText") end end
end
function m:Refresh()
    if not self:Ready() or self.testing then return end
    local s=EA_Window_LootRoll
    local list={}
    if s.lootData and WindowGetShowing(stock) then
        for _,i in ipairs(s.lootDataDisplayOrder or {}) do
            local e=s.lootData[i]
            if e and e.itemData then list[#list+1]=e;e.glassIndex=i end
        end
    end
    if #list>0 and not self.list then G.worked("loot roll") end
    self.list=list
    if #list==0 then WindowSetShowing(self.window,false);self.Tick=nil;return end
    draw(self,self.window,list)
    WindowSetShowing(self.window,true)
    self.Tick=self.Count
end
m.interval=.1
function m:Count()
    if not WindowGetShowing(stock) then self:Refresh();return end
    -- Siege weapons switch the real window's help line on.
    if WindowGetShowing(stock.."HelpText") then WindowSetShowing(stock.."HelpText",false) end
    local full=EA_Window_LootRoll.MAX_ROLL_CHOICE_TIME or 60
    for i=1,math.min(#self.list,self.db.rows) do
        local e=self.list[i]
        local left=G.clamp((e.timer or full)/full,0,1)
        local wide=math.floor(40*left)
        if e.glassWide~=wide then
            e.glassWide=wide
            local bar=self.window.."Row"..i.."Time"
            WindowSetDimensions(bar,math.max(1,wide),2)
            if left<.25 then WindowSetTintColor(bar,255,110,96) end
        end
    end
end
function m:OnEnable()
    self.testing=nil
    self.waiting=not self:Ready()
    if self.waiting then return end
    hush(true)
    local s=EA_Window_LootRoll
    if not self.original then
        local original=s.UpdateLootRollData
        self.original=original
        self.wrapper=function(...)
            original(...)
            if m.active then G.call(m,"Refresh") end
        end
        s.UpdateLootRollData=self.wrapper
    end
end
function m:OnDisable()
    local s=EA_Window_LootRoll
    if s and self.original then
        if s.UpdateLootRollData==self.wrapper then s.UpdateLootRollData=self.original end
        self.original,self.wrapper=nil,nil
    end
    self.Tick,self.testing=nil,nil
    hush(false)
end
function m:Try()
    self.testing=true
    draw(self,self.window,{item(L"Sovereign Boots",5,3),item(L"Darkpromise Helm",4,4),item(L"Scrap of Leather",2,5)})
    WindowSetShowing(self.window,true)
    self.left=6
    self.Tick=function(x,dt)
        x.left=x.left-(dt or 0)
        if x.left<=0 then x.testing,x.Tick=nil,nil;WindowSetShowing(x.window,false);x:Refresh() end
    end
end
local function row() return tonumber(SystemData.ActiveWindow.name:match("Row(%d)")) end
local function roll(i,kind)
    local e=i and m.list and m.list[i]
    if m.testing or not e then return end
    local s=EA_Window_LootRoll
    if kind=="Need" and not e.allowNeed then return end
    -- The list may have changed since it was drawn. Never roll on a neighbour.
    if not s.lootData or s.lootData[e.glassIndex]~=e then G.call(m,"Refresh") return end
    s.SelectRollOption(e.glassIndex,kind=="Need" and s.ROLL_CHOICE_NEED or kind=="Greed" and s.ROLL_CHOICE_GREED or s.ROLL_CHOICE_PASS)
    G.untip()
end
function G.lootPick() roll(row(),SystemData.ActiveWindow.name:match("Row%d(%a+)$")) end
-- The item itself is the button, as in Tidy Roll.
function G.lootLeft() roll(row(),"Need") end
function G.lootRight() roll(row(),"Greed") end
function G.lootMiddle() roll(row(),"Pass") end
function G.lootAll()
    if m.testing or not m.list then return end
    local s=EA_Window_LootRoll
    for _,e in ipairs(m.list) do SelectItemRollChoice(e.sourceId,e.lootSlot,s.ROLL_CHOICE_PASS) end
    s.UpdateLootRollData()
end
function G.lootOver()
    local i=row()
    local e=i and m.list and m.list[i]
    if e and not m.testing and Tooltips and Tooltips.CreateItemTooltip then Tooltips.CreateItemTooltip(e.itemData,SystemData.ActiveWindow.name,Tooltips.ANCHOR_WINDOW_LEFT) end
end
function G.lootOut() G.untip() end
G:Register(m)

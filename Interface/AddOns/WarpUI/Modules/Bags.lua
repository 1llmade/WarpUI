-- One compact bag. The game's backpack stays the authority on what is open,
-- locked, sold, used or refined. Its contents are hidden while this is on, so
-- vendors, crafting, the keybind and Escape all behave as before. The client
-- pushes off-screen windows back into view, so never hide it by moving it.
local G=WarpUI
local bag=G:NewModule("Bags",{anchor={point="bottomright",own="bottomright",x=-24,y=-150},tab=1})
bag.title,bag.icon,bag.description="Bags","BackPack","One compact bag with quality borders, search and cooldowns."
bag.template,bag.previewTemplate,bag.width,bag.height,bag.interval="G7Bags","G7BagSample",380,100,.1
bag.fixed,bag.plain,bag.movable=true,true,true
bag.options={G.step("scale","Size","Layout",60,200,5,100,"%"),G.step("cols","Columns","Layout",6,24,1,10),G.step("slot","Slot size","Layout",24,56,2,36," px"),
    G.step("gap","Spacing","Layout",0,10,1,3," px"),G.step("bg","Background","Layout",20,100,5,95,"%"),
    G.flag("quality","Quality borders","Items",true),G.step("edge","Border thickness","Items",1,4,1,2," px"),G.flag("cool","Cooldown timers","Items",true),
    G.flag("compact","Hide empty slots","Items",false),G.flag("search","Search box","Show",true),G.flag("money","Money","Show",true),
    G.flag("free","Free slots","Show",true),G.flag("sale","Slots you can buy","Show",true),G.flag("junk","Sell junk button at merchants","Show",true)}
local tabs={{type=2,icon="G5BackPack",name="Items"},{type=4,icon="G7Craft",name="Crafting"},{type=3,icon="G5Coin",name="Currency"},
    {type=1,icon="G7Quest",name="Quest items"},{type=0,icon="G7Grid",name="Everything you carry"}}
local stock="EA_Window_Backpack"
local plainEdge,empty={58,64,74},{34,39,47}
local cells,view,stamps={},{},{}
local function bp() return EA_Window_Backpack end
local function win() return bag.window end
local function cell(i) return win().."GridSlot"..i end
local function valid(item) return item~=nil and bp().ValidItem(item) end
local function items(kind)
    if kind==1 then return DataUtils.GetQuestItems() or {} end
    return bp().GetItemsFromBackpack(kind) or {}
end
local function capacity(kind)
    if kind==1 then local n=0;for i in pairs(items(1)) do if type(i)=="number" and i>n then n=i end end;return n end
    -- The client's total includes the sections you have not bought yet.
    return math.max(0,(bp().numberOfSlots[kind] or 0)-((bp().numberOfSlotsUnpurchased or {})[kind] or 0))
end
-- The game reports a cooldown once, when a slot changes. Count down from then.
local function cooldown(kind,slot,item)
    local found,left=bp().ItemHasTimer(item)
    local list=stamps[kind]
    if not list then list={};stamps[kind]=list end
    if not found then list[slot]=nil;return 0 end
    local s,now=list[slot],G.frameTime or 0
    if not s or s.raw~=left or s.id~=item.uniqueID or s.new then s={raw=left,id=item.uniqueID,at=now+left};list[slot]=s end
    return math.max(0,s.at-now)
end
local function short(n)
    if n<=0 then return "" elseif n<60 then return tostring(math.ceil(n))
    elseif n<3600 then return math.ceil(n/60).."m" elseif n<86400 then return math.ceil(n/3600).."h" end
    return math.ceil(n/86400).."d"
end
-- Bought and total slots, in the blocks the game sells them in.
local function blocks()
    local all=bp().numberOfSlots[2] or 0
    local left=(bp().numberOfSlotsUnpurchased or {})[2] or 0
    local each=(bp().NUM_OF_SLOTS_PER_POCKET or {})[2] or 16
    if each<=0 or all/each>10 then each=math.max(1,math.ceil(all/10)) end
    return all-left,all,each
end
-- The next block of slots the game will sell, and its price.
local function offer()
    local p=GameData.Player
    local left=(bp().numberOfSlotsUnpurchased or {})[2] or 0
    local n,cost=p.backpackExpansionSlots or 0,p.backpackExpansionSlotsCost or 0
    if left<=0 or (n<=0 and cost<=0) then return 0,0 end
    return math.min(left,n>0 and n or 16),cost
end
local function price(n)
    local g,s,b=math.floor(n/10000),math.floor(n/100)%100,n%100
    local out={}
    if g>0 then out[#out+1]=g.."g" end
    if s>0 then out[#out+1]=s.."s" end
    if b>0 or #out==0 then out[#out+1]=b.."b" end
    return table.concat(out," ")
end
local function same(c,key,v) if c[key]==v then return true end;c[key]=v end
local function drawCell(i,entry)
    local w,c=cell(i),cells[i]
    if entry.type=="buy" then
        c.type,c.slot,c.left,c.uid,c.asked=entry.type,entry.slot,false,nil,nil
        if not same(c,"icon","lock") then WindowSetShowing(w.."Icon",true);G.image(w.."Icon","G67Closed",64) end
        if not same(c,"count",0) then G.text(w.."Count","",14) end
        if not same(c,"text","") then G.text(w.."Time","",16) end
        if not same(c,"tone",0x5C4B2E) then WindowSetTintColor(w.."Edge",92,75,46) end
        if not same(c,"tint",0xB0925A) then WindowSetTintColor(w.."Icon",176,146,90) end
        if not same(c,"shade",0) then WindowSetAlpha(w.."Shade",0) end
        return
    end
    local item=items(entry.type)[entry.slot]
    if not valid(item) then item=nil end
    c.type,c.slot=entry.type,entry.slot
    local icon=item and item.iconNum or 0
    if not same(c,"icon",icon) then
        WindowSetShowing(w.."Icon",icon>0)
        if icon>0 then
            local tex,x,y=GetIconData(icon)
            DynamicImageSetTexture(w.."Icon",tex,x,y)
            DynamicImageSetTextureDimensions(w.."Icon",64,64)
        end
    end
    local count=item and (item.stackCount or 0)>1 and item.stackCount or 0
    if not same(c,"count",count) then G.text(w.."Count",count>0 and tostring(count) or "",14) end
    local q=item and bag.db.quality and DataUtils.GetItemRarityColor(item)
    -- Utility items such as mounts come back with no quality color. Use gray.
    local base=not item and empty or bag.db.quality and {150,150,150} or plainEdge
    local r,g,b=base[1],base[2],base[3]
    if q and q.r then
        r,g,b=q.r,q.g,q.b
    end
    if not same(c,"tone",r*65536+g*256+b) then WindowSetTintColor(w.."Edge",r,g,b) end
    local locked,by=false,nil
    if entry.type~=1 then locked,by=bp().IsSlotLocked(entry.slot,entry.type) end
    local found=true
    if bag.query then
        local id=item and item.uniqueID
        if c.uid~=id or c.asked~=bag.query then
            c.uid,c.asked=id,bag.query
            c.found=item~=nil and tostring(item.name or ""):lower():find(bag.query,1,true)~=nil
        end
        found=c.found
    end
    local left=item and bag.db.cool and cooldown(entry.type,entry.slot,item) or 0
    c.left=left>0
    local shade=(locked or not found) and .72 or left>0 and .5 or 0
    if not same(c,"shade",shade) then WindowSetAlpha(w.."Shade",shade) end
    local h=locked and by and by.highLightColor
    local lr,lg,lb=255,255,255
    if h and h.r then lr,lg,lb=h.r,h.g,h.b end
    if not same(c,"tint",lr*65536+lg*256+lb) then WindowSetTintColor(w.."Icon",lr,lg,lb) end
    local text=short(left)
    if not same(c,"text",text) then G.text(w.."Time",text,16) end
end
local function makeCell(i)
    local w=cell(i)
    if not cells[i] then
        CreateWindowFromTemplate(w,"G7Slot",win().."Grid")
        WindowSetScale(w,WindowGetScale(win()))
        WindowSetId(w,i)
        cells[i]={}
    end
    return w
end
local function place(i,w)
    local d,c=bag.db,cells[i]
    local lock=view[i].type=="buy"
    if c.lock~=lock or c.size~=d.slot or c.edge~=d.edge or c.cols~=d.cols or c.gap~=d.gap then
        c.lock,c.size,c.edge,c.cols,c.gap=lock,d.slot,d.edge,d.cols,d.gap
        local s,e=d.slot,d.edge
        G.anchor(w,"topleft",win().."Grid","topleft",((i-1)%d.cols)*(s+d.gap),math.floor((i-1)/d.cols)*(s+d.gap))
        WindowSetDimensions(w,s,s)
        G.framed(w,"Edge",{"Fill","Icon","Shade","Hover"},0,0,s,e)
        if lock then local k=math.floor(s*.46);G.box(w,"Icon",math.floor((s-k)/2),math.floor((s-k)/2),k,k) end
        G.box(w,"Count",0,s-19,s-e-1,17)
        G.box(w,"Time",0,math.floor(s/2)-11,s,20)
    end
end
local function build()
    local d,tab=bag.db,tabs[bag.db.tab] or tabs[1]
    local n,free,total=0,0,0
    local function add(kind,slot) n=n+1;local e=view[n] or {};view[n]=e;e.type,e.slot=kind,slot end
    for _,t in ipairs(tabs) do
        if t.type~=0 and (tab.type==0 or t.type==tab.type) then
            local list,size,gap=items(t.type),capacity(t.type),false
            for i=1,size do
                if valid(list[i]) then add(t.type,i)
                else
                    if t.type~=1 then free=free+1 end
                    if tab.type~=0 and (not d.compact or not gap) and t.type~=1 then add(t.type,i);gap=true end
                end
            end
            if t.type~=1 then total=total+size end
        end
    end
    if tab.type==2 and d.sale and not d.compact and not bag.query then
        for i=1,(offer()) do add("buy",i) end
    end
    for i=n+1,#view do view[i]=nil end
    return n,free,total,tab
end
local function moneyText(n)
    return string.format("%dg  %02ds  %02db",math.floor(n/10000),math.floor(n/100)%100,n%100)
end
local function draw()
    local w,d=win(),bag.db
    local n,free,total,tab=build()
    for i=1,math.max(n,bag.used or 0) do
        if i<=n then
            local c=makeCell(i)
            place(i,c)
            drawCell(i,view[i])
            if not cells[i].on then cells[i].on=true;WindowSetShowing(c,true) end
        elseif cells[i].on then cells[i].on=false;WindowSetShowing(cells[i] and cell(i),false) end
    end
    bag.used=n
    local rows=math.max(1,math.ceil(n/d.cols))
    local grid=rows*(d.slot+d.gap)-d.gap
    local width=math.max(300,d.cols*(d.slot+d.gap)-d.gap+20)
    local y=70+grid+8
    local over=valid(bp().overflowItem)
    local spare,cost=0,0
    if tab.type==2 and d.sale then spare,cost=offer() end
    local sale=y
    local have,all,each=0,0,16
    if tab.type==2 and d.sale then have,all,each=blocks() end
    local lots=have<all and math.ceil(all/each) or 0
    if lots>0 then sale=y+40;y=y+40 end
    if spare>0 then y=y+34 end
    local foot=d.money and 30 or 4
    local height=y+foot+(over and 44 or 0)
    local shape=table.concat({width,height,grid,foot,over and 1 or 0,spare,lots,d.tab,d.search and 1 or 0},"/")
    if bag.shape~=shape then
        bag.shape=shape
        WindowSetDimensions(w,width,height)
        G.box(w,"Edge",0,0,width,height);G.box(w,"BG",1,1,width-2,height-2)
        G.shade(w,width,height)
        WindowSetDimensions(w.."Head",width-40,34)
        WindowSetDimensions(w.."Grid",width-20,grid)
        G.box(w,"Close",width-32,5,24,24)
        G.anchor(w.."Free","topleft",w,"topleft",width-130,0)
        local fx=width-126
        G.show(w.."FieldBG",d.search);G.show(w.."FieldIcon",d.search);G.show(w.."Field",d.search)
        G.box(w,"FieldBG",fx,37,116,24);G.anchor(w.."FieldIcon","topleft",w,"topleft",fx+5,42)
        G.anchor(w.."Hint","topleft",w,"topleft",fx+24,37);G.anchor(w.."Field","topleft",w,"topleft",fx+24,38)
        G.box(w,"Rule",10,y,width-20,1);G.show(w.."Rule",foot>4)
        G.anchor(w.."Money","topleft",w,"topleft",11,y+2)
        G.show(w.."Cap",lots>0)
        G.box(w,"Cap",10,sale-38,width-20,34)
        G.box(w.."Cap","Left",width-200,0,180,20)
        local e=G.line(w,3)
        for i=1,10 do
            G.show(w.."CapSeg"..i,i<=lots);G.show(w.."CapUse"..i,false)
            if i<=lots then
                local a=G.snap(w,(i-1)*(width-20+e)/lots)
                G.box(w.."Cap","Seg"..i,a,22,G.snap(w,i*(width-20+e)/lots)-e-a,10)
            end
        end
        bag.cap=nil
        G.show(w.."Buy",spare>0)
        G.box(w,"Buy",10,sale,width-20,28)
        for _,k in ipairs({"BuyBg","BuyHover","BuyLabel"}) do WindowSetDimensions(w..k,width-20,28) end
        for i,t in ipairs(tabs) do
            local on=i==d.tab
            local c=on and G.gold or G.muted
            G.show(w.."Tab"..i.."Mark",on)
            WindowSetTintColor(w.."Tab"..i.."Icon",c[1],c[2],c[3])
        end
        G.text(w.."Title",tab.name=="Items" and "Backpack" or tab.type==0 and "Everything" or tab.name,18)
        G.show(w.."OverSlot",over);G.show(w.."Over",over)
        G.anchor(w.."OverSlot","topleft",w,"topleft",10,y+foot+2);G.anchor(w.."Over","topleft",w,"topleft",54,y+foot+5)
    end
    -- Bought blocks fill as you carry more. Gold is the next one for sale.
    if lots>0 then
        local used=total-free
        local key=have.."/"..all.."/"..used
        if bag.cap~=key then
            bag.cap=key
            G.text(w.."CapHave",have.." of "..all.." slots unlocked",14)
            G.text(w.."CapLeft",(all-have).." left to buy",14,G.gold)
            for i=1,lots do
                local first=(i-1)*each
                local own,nxt=first<have,first>=have and first<have+each
                local c=own and {52,61,74} or nxt and {150,118,58} or {30,28,26}
                WindowSetTintColor(w.."CapSeg"..i,c[1],c[2],c[3])
                local p=own and G.clamp((used-first)/each,0,1) or 0
                G.show(w.."CapUse"..i,p>0)
                if p>0 then
                    local a=G.line(w,3)
                    local x=G.snap(w,(i-1)*(width-20+a)/lots)
                    G.box(w.."Cap","Use"..i,x,22,math.max(1,G.snap(w,(G.snap(w,i*(width-20+a)/lots)-a-x)*p)),10)
                end
            end
        end
    end
    local deal=spare>0 and spare.."/"..cost.."/"..((GameData.Player.money or 0)>=cost and 1 or 0) or ""
    if bag.deal~=deal then
        bag.deal=deal
        local rich=(GameData.Player.money or 0)>=cost
        G.text(w.."BuyLabel","Unlock "..spare.." more slots      "..price(cost),16,rich and G.gold or {255,130,110})
        WindowSetTintColor(w.."BuyBg",44,38,27)
    end
    if over then
        local item,s=bp().overflowItem,w.."OverSlot"
        local tex,x,yy=GetIconData(item.iconNum)
        DynamicImageSetTexture(s.."Icon",tex,x,yy);DynamicImageSetTextureDimensions(s.."Icon",64,64)
        G.text(s.."Count",(item.stackCount or 0)>1 and tostring(item.stackCount) or "",14)
        G.text(w.."Over",(bp().overflowCount or 1).." waiting. Right-click to take.",14,{255,176,112})
    end
    local label=d.free and tab.type~=1 and total>0 and free.." of "..total.." free" or ""
    if bag.freeText~=label then bag.freeText=label;G.text(w.."Free",label,14,free<=3 and {255,130,110} or G.muted) end
    local cash=GameData.Player.money or 0
    if bag.cash~=cash then bag.cash=cash;G.text(w.."Money",d.money and moneyText(cash) or "",16,G.muted) end
    G.show(w.."Hint",d.search and not bag.query and not bag.typing)
end
local function redraw() if bag.open then bag.dirty=false;draw() end end
local function entry()
    local name=SystemData.ActiveWindow.name
    if name==win().."OverSlot" then return "over",name end
    local i=tonumber(name:match("GridSlot(%d+)$"))
    local c=i and cells[i]
    if c and c.on and c.type=="buy" then return "buy",name end
    if c and c.on then
        bp().currentlyInListView=false
        bp().currentMode=c.type
        return c,name
    end
end
function G.bagDown(flags)
    local c=entry()
    if not c then return end
    if c=="buy" then return
    elseif c=="over" then bp().OverflowLButtonDown(1,flags)
    elseif c.type==1 then
        local item=items(1)[c.slot]
        if Cursor.IconOnCursor() then Cursor.Clear()
        elseif valid(item) then Cursor.PickUp(Cursor.SOURCE_QUEST_ITEM,c.slot,item.uniqueID,item.iconNum,true) end
    else bp().EquipmentLButtonDown(c.slot,flags) end
end
function G.bagUp()
    local c=entry()
    if c=="buy" then if not Cursor.IconOnCursor() then G.bagBuy() end;return end
    if c and c~="over" and c.type~=1 then bp().EquipmentLButtonUp(c.slot) end
end
function G.bagUse(flags)
    local c=entry()
    if not c or c=="buy" then return end
    if c=="over" then bp().OverflowRButtonUp()
    elseif c.type==1 then bp().UseQuestItemSlot(c.slot)
    else bp().EquipmentRButtonUp(c.slot,flags) end
end
-- Every slot in the block lights up, so it is clear what one purchase adds.
local function glow(on)
    for i=1,bag.used or 0 do if cells[i].type=="buy" then WindowSetAlpha(cell(i).."Hover",on and .16 or 0) end end
    WindowSetAlpha(win().."BuyHover",on and .09 or 0)
end
local function pitch(name)
    local n,cost=offer()
    if n<=0 then return end
    glow(true)
    local rich=(GameData.Player.money or 0)>=cost
    G.tip(name,{{"Unlock "..n.." more slots",G.gold},{"Costs "..price(cost)..(rich and "" or ". You have "..price(GameData.Player.money or 0)),not rich and {255,130,110} or nil},
        {"Click to buy. You will be asked to confirm.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP)
end
function G.bagOver()
    local c,name=entry()
    if not c then return end
    if c=="buy" then pitch(name);return end
    WindowSetAlpha(name.."Hover",.14)
    local item=c=="over" and bp().overflowItem or c~="over" and items(c.type)[c.slot]
    if not valid(item) then return end
    if c~="over" and c.type==1 then Tooltips.CreateItemTooltip(item,name,Tooltips.ANCHOR_WINDOW_RIGHT)
    else
        -- The game's version adds sell and use hints. Fall back to the plain
        -- item card if one of the windows it asks about is unavailable.
        local ok,err=pcall(bp().DisplayItemTooltip,item,name)
        if not ok then
            if bag.tipError~=err then bag.tipError=err;G.log("Item tooltip  "..tostring(err)) end
            Tooltips.CreateItemTooltip(item,name,Tooltips.ANCHOR_WINDOW_RIGHT)
        end
    end
end
function G.bagCapOver()
    local have,all,each=blocks()
    local n,cost=offer()
    G.tip(win().."Cap",{{have.." of "..all.." slots unlocked",G.gold},{"Each block is "..each.." slots. Light means full, gray means free."},
        n>0 and {"Next block: "..n.." slots for "..price(cost)} or {(all-have).." left to buy"},{"Dark blocks are still locked.",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP)
end
function G.bagOut()
    local c,name=entry()
    if c=="buy" then glow(false);G.untip();return end
    if name then WindowSetAlpha(name.."Hover",0) end
    if bp() and bp().MouseOverEquipmentSlotEnd then bp().MouseOverEquipmentSlotEnd() end
end
function G.bagClose() bp().Hide() end
function G.bagTab()
    local i=tonumber(SystemData.ActiveWindow.name:match("Tab(%d)$"))
    if not i then return end
    if Cursor.IconOnCursor() then Cursor.Clear() end
    bag.db.tab=i
    redraw()
end
function G.bagTabOver()
    G.hover()
    local w=SystemData.ActiveWindow.name
    local t=tabs[tonumber(w:match("Tab(%d)$"))]
    if t then G.tip(w,{{t.name}},Tooltips and Tooltips.ANCHOR_WINDOW_TOP) end
end
function G.bagBuy() bp().OnBuyPocket() end
function G.bagBuyOver() pitch(win().."Buy") end
function G.bagBuyOut() glow(false);G.untip() end
function G.bagSearch()
    local text=tostring(TextEditBoxGetText(win().."Field") or ""):lower()
    bag.query=text~="" and text or nil
    redraw()
end
function G.bagSearchEnd()
    TextEditBoxSetText(win().."Field",L"")
    WindowAssignFocus(win().."Field",false)
    bag.query=nil
    redraw()
end
function G.bagGrab()
    if Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() then return end
    WindowSetMoving(win(),true)
    bag.moving=true
end
function G.bagDrop()
    WindowSetMoving(win(),false)
    if not bag.moving then return end
    bag.moving=false
    local point,own,ref,x,y=WindowGetAnchor(win(),1)
    if ref~="Root" or not x then return end
    if point=="topleft" and own=="topleft" then
        -- Hold the bottom right corner so the bag grows up and left.
        local rw,rh=WindowGetDimensions("Root")
        local width,height=WindowGetDimensions(win())
        local s=G.scale(bag)
        point,own,x,y="bottomright","bottomright",math.floor(x+width*s-rw+.5),math.floor(y+height*s-rh+.5)
    end
    bag.db.anchor={point=point,own=own,x=x,y=y}
    G.place(bag)
end
local function show()
    if bag.open then return end
    bag.open=true
    G.place(bag)
    draw()
    WindowSetShowing(win(),true)
end
local function hide()
    if not bag.open then return end
    bag.open=false
    if bag.query then TextEditBoxSetText(win().."Field",L"");bag.query=nil end
    WindowAssignFocus(win().."Field",false)
    G.untip()
    WindowSetShowing(win(),false)
end
local parts={"TitleBar","CornerImage","Close","Background","Money","CheckBox","CheckBoxLabel","Tabs","PocketsAnchor",
    "IconView","CurrencyView","CraftingView","QuestView","ListView","Overflow"}
local function conceal()
    for _,k in ipairs(parts) do
        local w=stock..k
        if DoesWindowExist(w) and WindowGetShowing(w) then bag.kept[k]=true;WindowSetShowing(w,false) end
    end
    WindowSetAlpha(stock,0)
    WindowSetHandleInput(stock,false)
end
-- Each hook calls the original and is put back exactly as it was found.
local function hook(name,after,replace)
    local o=bp()
    local original=o[name]
    if type(original)~="function" then return end
    local mine=function(...)
        if not bag.active then return original(...) end
        if replace then return replace(...) end
        local a=original(...)
        pcall(after,...)
        return a
    end
    bag.hooks[name]={original=original,mine=mine}
    o[name]=mine
end
local function mark() bag.dirty=true end
function bag:Initialize()
    G.create(self.window,self.template)
    local w=self.window
    WindowSetHandleInput(w,true)
    CreateWindowFromTemplate(w.."OverSlot","G7Slot",w)
    WindowSetShowing(w.."OverSlot",false)
    WindowSetTintColor(w.."OverSlotEdge",255,176,112)
    for i,t in ipairs(tabs) do G.image(w.."Tab"..i.."Icon",t.icon,64) end
    if TextEditBoxSetTextColor then TextEditBoxSetTextColor(w.."Field",240,242,246) end
    G.text(w.."CloseLabel","X",16,G.muted)
    G.text(w.."Hint","Search",14,{110,120,134})
end
function bag:Preview(w)
    local d=self.db
    G.text(w.."Title","Backpack",18)
    G.text(w.."Free",d.free and "37 free" or "",14,G.muted)
    G.text(w.."Money",d.money and "84g  02s  76b" or "",16,G.muted)
    local tones={{157,157,157},{255,255,255},{30,220,60},{0,112,221},{163,53,238},{255,128,0},{30,220,60},{0,112,221}}
    local icons={"Abilities","BackPack","Character","ToK","Coin","Friend","Queue","Skull"}
    for i=1,8 do
        local s=w.."Slot"..i
        G.image(s.."Icon","G5"..icons[i],64)
        local c=d.quality and tones[i] or plainEdge
        WindowSetTintColor(s.."Edge",c[1],c[2],c[3])
        local e=d.edge
        G.box(s,"Fill",e,e,36-2*e,36-2*e);G.box(s,"Icon",e,e,36-2*e,36-2*e)
    end
    WindowSetShowing(w,true)
end
function bag:Ready() return bp()~=nil and DoesWindowExist(stock) and bp().GetItemsFromBackpack~=nil end
function bag:OnEnable()
    self.hooks={}
    self.waiting=not self:Ready()
    if self.waiting then return end
    self.hooks,self.kept,self.open,self.shape,self.freeText,self.cash,self.deal={},{},false,nil,nil,nil,nil
    local w=self.window
    WindowSetAlpha(w.."BG",self.db.bg/100);WindowSetAlpha(w.."Edge",self.db.bg/100)
    for _,c in ipairs(cells) do c.tone,c.icon,c.count,c.text,c.shade=nil,nil,nil,nil,nil end
    hook("UpdateIconViewSlot",function(kind,slot) local s=stamps[kind] and stamps[kind][slot];if s then s.new=true end;mark() end)
    hook("UpdateQuestItemSlot",mark);hook("DisplayOverflowItem",mark);hook("GrowBackpack",mark)
    hook("OnShown",nil,function() WindowUtils.OnShown(bp().Hide);conceal();show() end)
    hook("OnHidden",hide)
    if SystemData.Events.PLAYER_MONEY_UPDATED then self:RegisterEvent("PLAYER_MONEY_UPDATED","Mark") end
    if WindowGetShowing(stock) then conceal();show() end
end
function bag:Mark() self.dirty=true end
function bag:Refresh() if self.open then G.place(self);redraw() end end
-- "Sell junk" shows above the bag while a merchant is open. Junk is what the
-- game itself calls trash: gray, not wearable, not usable, no known purpose.
-- Point at the button to see the list first. The merchant keeps what you
-- sold on his buy back page.
local junk="G10Junk"
local pile,selling={},nil
local function isJunk(item)
    if not valid(item) or item.rarity~=(SystemData.ItemRarity and SystemData.ItemRarity.UTILITY) then return false end
    if (item.sellPrice or 0)<=0 or (item.equipSlot or 0)~=0 or (item.cultivationType or 0)~=0 then return false end
    if item.flags and GameData.Item and GameData.Item.EITEMFLAG_NO_SELL and item.flags[GameData.Item.EITEMFLAG_NO_SELL] then return false end
    for k,v in pairs(GameData.ItemTypes or {}) do if v==item.type and k~="NONE" and v~=0 then return false end end
    return true
end
local function merchant()
    local s=EA_Window_InteractionStore
    return s~=nil and DoesWindowExist("EA_Window_InteractionStore") and WindowGetShowing("EA_Window_InteractionStore")
        and s.InteractingWithStore~=nil and s.InteractingWithStore() and s.repairModeOn~=true
end
local function coins(n)
    n=math.floor(n)
    local g,s,b=math.floor(n/10000),math.floor(n/100)%100,n%100
    return (g>0 and g.."g " or "")..(s>0 and s.."s " or "")..((b>0 or g+s==0) and b.."b" or "")
end
local function gather()
    pile={}
    local sum=0
    for slot,item in pairs(items(2)) do
        if type(slot)=="number" and isJunk(item) then
            pile[#pile+1]={slot=slot,id=item.uniqueID,name=G.clean(item.name),count=item.stackCount or 1}
            sum=sum+item.sellPrice*(item.stackCount or 1)
        end
    end
    table.sort(pile,function(a,b) return a.slot<b.slot end)
    return sum
end
local function junkPass(self,dt)
    if selling then
        selling.wait=selling.wait-dt
        if selling.wait>0 then return end
        selling.wait=.15
        local e=table.remove(selling.list,1)
        if not e or not merchant() then selling=nil;return end
        local item=items(2)[e.slot]
        -- Sell only what is still the same thing in the same slot.
        if isJunk(item) and item.uniqueID==e.id then
            GameData.InteractStoreData.CurrentItemIndex=e.slot
            GameData.InteractStoreData.NumItems=item.stackCount or 1
            GameData.InteractStoreData.CurrentBackpackIndex=2
            BroadcastEvent(SystemData.Events.INTERACT_SELL_ITEM)
            G.worked("junk sold")
        end
        return
    end
    local on=self.db.junk and merchant()
    local sum=on and gather() or 0
    on=on and #pile>0
    if on then
        G.create(junk,junk,nil,true)
        WindowSetScale(junk,WindowGetScale(self.window))
        G.anchor(junk,"topright",self.window,"bottomright",0,-6)
        G.text(junk.."Label","Sell "..#pile.." junk   "..coins(sum),16)
        WindowSetTintColor(junk.."Icon",G.gold[1],G.gold[2],G.gold[3])
        WindowSetShowing(junk,true)
        self.junkOn=true
    elseif self.junkOn then self.junkOn=nil;WindowSetShowing(junk,false) end
end
function G.junkSell()
    if selling or not merchant() then return end
    gather()
    if #pile==0 then return end
    selling={list=pile,wait=0}
    G.untip()
    WindowSetShowing(junk,false)
end
function G.junkOver()
    WindowSetAlpha(junk.."Hover",.09)
    local lines={{"Sells these",G.gold}}
    for i=1,math.min(12,#pile) do lines[#lines+1]={(pile[i].count>1 and pile[i].count.." x " or "")..tostring(pile[i].name)} end
    if #pile>12 then lines[#lines+1]={"and "..(#pile-12).." more",G.muted} end
    lines[#lines+1]={"You can buy them back from the merchant.",G.muted}
    G.tip(junk,lines,Tooltips and Tooltips.ANCHOR_WINDOW_LEFT)
end
function G.junkOut() WindowSetAlpha(junk.."Hover",0);G.untip() end
local function junkOff() selling=nil;if bag.junkOn then bag.junkOn=nil;if DoesWindowExist(junk) then WindowSetShowing(junk,false) end end end
function bag:Tick(dt)
    if not self.open then return end
    if not WindowGetShowing(stock) then hide();junkOff();return end
    self.till=(self.till or 0)+dt
    if selling or self.till>=.4 then junkPass(self,self.till);self.till=0 end
    if self.dirty then redraw();return end
    self.beat=(self.beat or 0)+dt
    if self.beat<.5 then return end
    self.beat=0
    conceal()
    for i=1,self.used or 0 do if cells[i].left then drawCell(i,view[i]) end end
end
function bag:OnDisable()
    hide();junkOff()
    local o=bp()
    for name,h in pairs(self.hooks or {}) do if o and o[name]==h.mine then o[name]=h.original end end
    self.hooks={}
    if self.waiting or not DoesWindowExist(stock) then return end
    WindowSetAlpha(stock,1)
    WindowSetHandleInput(stock,true)
    for k in pairs(self.kept or {}) do if not k:match("View$") then WindowSetShowing(stock..k,true) end end
    self.kept={}
    if o and o.SetViewShowing and o.views then
        local mode=o.currentMode or 2
        for i=1,4 do if i~=mode then pcall(o.SetViewShowing,i,false) end end
        pcall(o.SetViewShowing,mode,true)
        if o.UpdateViewStyle then pcall(o.UpdateViewStyle,mode) end
        if o.DisplayOverflowItem then pcall(o.DisplayOverflowItem) end
    end
end
G:Register(bag)

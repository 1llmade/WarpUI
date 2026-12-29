-- Character sheet. This is the game's own window with new art. Gear, trophies,
-- dragging, dyes, appearances and the 3D character are all untouched. The slot
-- buttons draw their stone frame over their contents, so each new face sits
-- beside its slot and lets the mouse through.
local G=WarpUI
local m=G:NewModule("Sheet")
m.title,m.icon,m.description="Character window","Character","The same layout, restyled, with quality borders and one-click stat pages."
m.template,m.width,m.height,m.fixed,m.plain="G7SheetSample",420,96,true,true
m.options={G.step("size","Window size","Style",60,110,5,80,"%"),G.step("bg","Background","Style",40,100,5,95,"%"),G.step("edge","Border thickness","Style",1,5,1,2," px"),G.flag("quality","Quality borders","Style",true),G.flag("lock","Lock your character in place","Style",true),
    G.choice("back","Behind your character","Style","dark",{"dark","Dark"},{"glow","Faint glow"},{"full","Original"})}
local stock="CharacterWindow"
local C,E=stock.."Contents",stock.."ContentsEquipment"
local BACK,FACE,PANEL=stock.."G7Back",stock.."G7Face",C.."G7Panel"
local LOOK,COVER,SCENE=C.."AppearanceMode",C.."G7Cover",stock.."Scene"
local quiet,plain,ready,red={135,147,163},{46,53,63},{105,214,174},{255,94,90}
local gone={stock.."Background",stock.."TitleBar",stock.."CornerImage",stock.."Close",C.."BG",C.."BGImageLabel",C.."BackgroundImageLabel",C.."StatsFrame",C.."StatsFrameBackgroundImage",
    C.."BackgroundTopLeft",C.."ComboboxBG",C.."StatCombobox",C.."ImageNameLabel",C.."ImageTitleLabel",stock.."TabsCharTab",stock.."TabsBragsTab",stock.."TabsTimeoutTab"}
local pages={"Stats","Defense","Melee","Ranged","Magic"}
local slots={}
for _,i in ipairs({1,2,3,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20,21,22,23,24,25}) do slots[#slots+1]=i end
local TROPHY=21
local function cw() return CharacterWindow end
local function put(w,text,size,color)
    local c=m.seen[w]
    if c and c[1]==text and c[2]==color then return end
    m.seen[w]={text,color}
    G.text(w,text,size,color)
end
local function strip()
    for _,w in ipairs(gone) do if DoesWindowExist(w) and WindowGetShowing(w) then m.kept[w]=true;WindowSetShowing(w,false) end end
    WindowSetAlpha(stock.."Image",m.db.back=="full" and 1 or m.db.back=="glow" and .28 or 0)
end
local function edge(w,c) for _,k in ipairs({"Top","Bottom","Left","Right"}) do WindowSetTintColor(w..k,c[1],c[2],c[3]) end end
local function face(i)
    local slot,w=E.."Slot"..i,E.."G7Slot"..i
    if not DoesWindowExist(slot) then return end
    if not DoesWindowExist(w) then
        G.create(w,"G7SheetSlot",E)
        local x,y=WindowGetDimensions(slot)
        x,y=x>10 and x or 75,y>10 and y or 75
        WindowSetDimensions(w,x-6,y-6)
        G.anchor(w,"center",slot,"center",0,0)
    end
    local x,y=WindowGetDimensions(w)
    local e=G.line(w,m.db.edge)
    G.box(w,"Fill",0,0,x,y);G.box(w,"Icon",e,e,x-2*e,y-2*e)
    G.box(w,"Top",0,0,x,e);G.box(w,"Bottom",0,y-e,x,e);G.box(w,"Left",0,0,e,y);G.box(w,"Right",x-e,0,e,y)
    G.box(w,"Lock",math.floor(x/2)-10,math.floor(y/2)-10,20,20)
    WindowSetShowing(w,true)
end
local function paint(i)
    local w=E.."G7Slot"..i
    if not DoesWindowExist(w) then return end
    local o=cw()
    local trophy=i>=TROPHY
    local item
    if trophy then item=o.trophyData and o.trophyData[i-TROPHY+1] else item=o.equipmentData and o.equipmentData[i] end
    local swap=o.mode==o.MODE_ITEM_APPEARANCE
    local num=item and (swap and item.customizedIconNum or not swap and item.iconNum) or 0
    local worn=item and num and num~=0
    local locked=trophy and DoesWindowExist(E.."Slot"..i.."LockIcon") and WindowGetShowing(E.."Slot"..i.."LockIcon")
    local info=o.EquipmentSlotInfo and o.EquipmentSlotInfo[i]
    local show=worn and num or not trophy and info and info.iconNum or 0
    local fade=worn and 1 or .22
    if swap and item and item.uniqueID~=0 and DataUtils.IsItemAppearanceCustomizable and not DataUtils.IsItemAppearanceCustomizable(i,item) then fade=.12 end
    WindowSetShowing(w.."Icon",show~=0)
    if show~=0 then
        local tex,x,y=GetIconData(show)
        DynamicImageSetTexture(w.."Icon",tex,x,y)
        DynamicImageSetTextureDimensions(w.."Icon",64,64)
        WindowSetAlpha(w.."Icon",fade)
    end
    WindowSetShowing(w.."Lock",locked==true)
    -- The slot still takes the mouse. Only its stone frame goes.
    WindowSetAlpha(E.."Slot"..i,0)
    WindowSetTintColor(E.."Slot"..i,15,18,23)
    local c=plain
    if o.selectedDyeSlotName==E.."Slot"..i then c=G.gold
    elseif trophy and worn and DoesWindowExist(E.."Slot"..i.."MiniIcon") and WindowGetShowing(E.."Slot"..i.."MiniIcon") then c=red
    elseif worn and m.db.quality and DataUtils.GetItemRarityColor then
        -- Utility items, such as starter gear, come back with no color.
        local q=DataUtils.GetItemRarityColor(item)
        c=q and q.r and {q.r,q.g,q.b} or {150,150,150}
    end
    edge(w,c)
end
local function gear() for _,i in ipairs(slots) do paint(i) end end
local function stats()
    local on=cw().currentStatSelection or 1
    for i,name in ipairs(pages) do
        put(FACE.."Page"..i.."Label",name,14,i==on and G.gold or quiet)
        WindowSetShowing(FACE.."Page"..i.."Mark",i==on)
    end
end
local function worn(slot) return GetEquippedItemVisible and GetEquippedItemVisible(slot) or false end
local function words()
    local p=GameData.Player
    G.image(FACE.."Badge",G.styles.style(p.career and p.career.line).diamond,128)
    put(FACE.."Name",G.clean(p.name),18)
    local title="Rank "..(p.level or 0).." "..tostring(G.clean(p.career and p.career.name or L""))
    local wide=LabelGetTextDimensions and LabelGetTextDimensions(FACE.."Name") or 0
    G.box(FACE,"Rank",36+(wide>0 and wide or 110)+12,3,280,26)
    put(FACE.."Rank",title,14,quiet)
    put(FACE.."CloseLabel","X",16,quiet)
    local h,c=worn(GameData.EquipSlots.HELM),worn(GameData.EquipSlots.BACK)
    put(FACE.."HelmLabel",h and "Helm on" or "Helm off",14,h and ready or quiet)
    put(FACE.."CloakLabel",c and "Cloak on" or "Cloak off",14,c and ready or quiet)
end
-- Which of the three pages is up, and what belongs on it.
local function mode()
    local o=cw()
    local dye=o.mode==o.MODE_DYE_MERCHANT
    local page=o.mode==o.MODE_BRAGS and 2 or o.mode==o.MODE_TIMEOUTS and 3 or 1
    for i,name in ipairs({"Character","Brags","Lockouts"}) do
        put(FACE.."Tab"..i.."Label",name,16,i==page and G.gold or quiet)
        WindowSetShowing(FACE.."Tab"..i.."Mark",i==page)
        WindowSetShowing(FACE.."Tab"..i,not dye)
    end
    for i=1,5 do WindowSetShowing(FACE.."Page"..i,page==1 and not dye) end
    local swap=o.mode==o.MODE_ITEM_APPEARANCE
    if DoesWindowExist(LOOK.."Label") then put(LOOK.."Label",swap and "Appearance on" or "Appearance",14,swap and ready or quiet) end
    for _,k in ipairs({"Helm","Cloak"}) do WindowSetShowing(FACE..k,page==1 and not dye) end
end
local function labels(on)
    for i=1,8 do
        for _,side in ipairs({"Left","Right"}) do
            local w=C.."StatsWindow"..i..side
            if DoesWindowExist(w) then
                LabelSetFont(w,on and G.font(16) or "font_chat_text",on and 18 or WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
                if side=="Left" then
                    local c=on and G.muted or {255,255,0}
                    LabelSetTextColor(w,c[1],c[2],c[3])
                    G.anchor(w,"topleft",C.."StatsWindow"..i,"topleft",on and 0 or 18,0)
                end
            end
        end
        if DoesWindowExist(C.."StatsWindow"..i.."IconBase") then WindowSetAlpha(C.."StatsWindow"..i.."IconBase",on and 0 or 1) end
    end
    if DoesWindowExist(LOOK) then
        G.anchor(LOOK,"topleft",on and C.."StatsFrame" or C.."BackgroundImageLabel","bottomleft",10,on and -28 or 10)
        WindowSetDimensions(LOOK,on and 150 or 280,32)
        if DoesWindowExist(LOOK.."Button") then WindowSetShowing(LOOK.."Button",not on) end
        if DoesWindowExist(LOOK.."Label") then
            G.anchor(LOOK.."Label","topleft",LOOK,"topleft",on and 0 or 35,on and 12 or 3)
            if not on then
                LabelSetFont(LOOK.."Label","font_default_text",WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
                LabelSetTextColor(LOOK.."Label",255,255,255)
                LabelSetText(LOOK.."Label",GetString(StringTables.Default.CHECK_BOX_LABEL_APPEARANCE_MODE))
            end
        end
    end
    for _,w in ipairs({stock.."BragsHeader",stock.."BragsFooter",stock.."TimeoutsTitleLabel"}) do
        if on and DoesWindowExist(w) then LabelSetFont(w,G.font(16),20) end
    end
end
local function hook(name,after)
    local o=cw()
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
-- The whole window, 3D character and all, at one scale.
local function fit(size)
    local s=G.baseScale()*size/100
    if math.abs(WindowGetScale(stock)-s)>.001 then WindowSetScale(stock,s) end
end
function m:Initialize() G.create(self.window,self.template) end
function m:Preview(w)
    local tones={{255,255,255},{30,220,60},{0,112,221},{163,53,238},{255,128,0},plain}
    for i=1,6 do
        local s=w.."Slot"..i
        local e=G.line(s,self.db.edge)
        G.box(s,"Fill",0,0,56,56);G.box(s,"Icon",12,12,32,32)
        G.box(s,"Top",0,0,56,e);G.box(s,"Bottom",0,56-e,56,e);G.box(s,"Left",0,0,e,56);G.box(s,"Right",56-e,0,e,56)
        G.image(s.."Icon","G5Character",64)
        WindowSetAlpha(s.."Icon",i==6 and .22 or 1)
        WindowSetShowing(s.."Lock",false)
        edge(s,self.db.quality and tones[i] or plain)
    end
    WindowSetShowing(w,true)
end
function m:Ready() return cw()~=nil and DoesWindowExist(stock) and DoesWindowExist(E.."Slot1") and cw().equipmentData~=nil end
function m:OnEnable()
    self.hooks,self.kept,self.seen={},self.kept or {},{}
    self.waiting=not self:Ready()
    if self.waiting then return end
    WindowSetShowing(self.window,false)
    if not DoesWindowExist(BACK) then
        G.create(BACK,"G7SheetBack",stock)
        G.create(FACE,"G7SheetFace",stock,true)
        G.create(PANEL,"G7SheetPanel",C)
        G.create(COVER,"G7SheetCover",C,true)
        G.anchor(COVER,"topleft",stock.."Image","topleft",0,0)
        WindowAddAnchor(COVER,"topright",C.."StatsFrame","bottomright",-2,-54)
        for _,w in ipairs({BACK,FACE}) do
            -- Two corners, so it follows when the dye merchant widens the window.
            G.anchor(w,"topleft",stock,"topleft",0,0)
            WindowAddAnchor(w,"bottomright",stock,"bottomright",-30,-6)
        end
        -- The stats box and its tabs follow the game's own stats area.
        G.anchor(PANEL,"topleft",C.."StatsFrame","topleft",3,-24)
        WindowAddAnchor(PANEL,"bottomright",C.."StatsFrame","bottomright",-3,-3)
        for i=1,5 do G.anchor(FACE.."Page"..i,"topleft",C.."StatsFrame","topleft",8+(i-1)*72,-24) end
        G.anchor(FACE.."Cloak","topright",C.."StatsFrame","bottomright",-8,-28)
        G.anchor(FACE.."Helm","topright",C.."StatsFrame","bottomright",-84,-28)
    end
    WindowSetAlpha(BACK.."BG",self.db.bg/100)
    for _,w in ipairs({BACK,FACE,PANEL}) do WindowSetShowing(w,true) end
    -- Dragging on the 3D character spins it. Take the mouse away from it and
    -- pass on only the drop that equips an item.
    WindowSetShowing(COVER,self.db.lock)
    if DoesWindowExist(SCENE) then WindowSetHandleInput(SCENE,not self.db.lock) end
    strip()
    for _,i in ipairs(slots) do face(i) end
    labels(true)
    hook("UpdateSlotIcons",gear);hook("UpdateTrophySlotIcons",gear);hook("UnlockTrophies",gear)
    hook("HighlightSlot",function() self.recolor=true end);hook("UnHighlightSlot",function() self.recolor=true end)
    hook("UpdateStatsNew",stats)
    hook("UpdateMode",function() strip();mode();gear();stats() end)
    hook("OnShown",function() fit(m.db.size);strip();words();mode();gear();stats() end)
    hook("UpdateCareerRank",function() strip();words() end)
    hook("OnVisibleEquipmentUpdated",words)
    words();mode();gear();stats()
    fit(self.db.size)
end
-- Dye picks set their slot after the highlight call, so color them next frame.
m.interval=.1
function m:Tick() if self.recolor then self.recolor=false;gear() end end
function m:OnDisable()
    local o=cw()
    for name,h in pairs(self.hooks or {}) do if o and o[name]==h.mine then o[name]=h.original end end
    self.hooks={}
    if self.waiting or not DoesWindowExist(BACK) then return end
    for _,w in ipairs({BACK,FACE,PANEL,COVER}) do WindowSetShowing(w,false) end
    if DoesWindowExist(SCENE) then WindowSetHandleInput(SCENE,true) end
    for _,i in ipairs(slots) do if DoesWindowExist(E.."G7Slot"..i) then WindowSetShowing(E.."G7Slot"..i,false);WindowSetAlpha(E.."Slot"..i,1);WindowSetTintColor(E.."Slot"..i,255,255,255) end end
    if o.UpdateSlotIcons then pcall(o.UpdateSlotIcons) end
    for w in pairs(self.kept) do WindowSetShowing(w,true) end
    self.kept={}
    WindowSetAlpha(stock.."Image",1)
    fit(100)
    labels(false)
    if o.UpdateMode and o.mode==o.MODE_NORMAL then pcall(o.UpdateMode,o.MODE_NORMAL) end
    if o.UpdateStatsNew then pcall(o.UpdateStatsNew) end
end
local function id(k) return tonumber(SystemData.ActiveWindow.name:match(k.."(%d)$")) end
function G.sheetTab()
    local fn=({cw().OnTabSelectChar,cw().OnTabSelectBrags,cw().OnTabSelectTimeouts})[id("Tab") or 1]
    if fn then fn() end
end
function G.sheetPage()
    -- Keep the hidden dropdown in step, in case the restyle is turned off.
    local i=id("Page") or 1
    if ComboBoxSetSelectedMenuItem then ComboBoxSetSelectedMenuItem(C.."StatCombobox",i) end
    cw().OnFilterSelChanged(i)
end
function G.sheetDoll() cw().PaperDollMouseUp() end
function G.sheetClose() cw().Hide() end
function G.sheetHelm() SetEquippedItemVisible(GameData.EquipSlots.HELM,not worn(GameData.EquipSlots.HELM)) end
function G.sheetCloak() SetEquippedItemVisible(GameData.EquipSlots.BACK,not worn(GameData.EquipSlots.BACK)) end
function G.sheetGrab() if not (Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor()) then WindowSetMoving(stock,true) end end
function G.sheetDrop() WindowSetMoving(stock,false) end
G:Register(m)

-- Click casting. Point at a group row and press. The game evaluates a plain
-- left click by itself in combat, so that one always means "target". Every
-- other press casts through the client's own window action, never a script.
local G=WarpUI
local m=G:NewModule("Clicks")
m.title,m.icon,m.description="Click casting","Abilities","Cast on group members with your mouse. Press Set up, or drop a spell on a line."
m.template,m.previewTemplate,m.width,m.height,m.fixed,m.plain="G9Clicks","G9Clicks",300,330,true,true
m.options={G.flag("first","Target before casting","Casting",true),G.flag("hint","List your clicks on hover","Casting",true)}
local combos={{"r","Right"},{"m","Middle"},{"Sl","Shift + Left"},{"Sr","Shift + Right"},{"Sm","Shift + Middle"},
    {"Cl","Ctrl + Left"},{"Cr","Ctrl + Right"},{"Al","Alt + Left"},{"Ar","Alt + Right"},{"Am","Alt + Middle"}}
local special={assist={name=L"Assist: take their target"},menu={name=L"Open the player menu"}}
local board="G9ClickBoard"
-- Spells belong to a career, so every career keeps its own list.
local function binds()
    local line=GameData.Player.career and GameData.Player.career.line or 0
    m.db.careers=type(m.db.careers)=="table" and m.db.careers or {}
    local all=m.db.careers
    if type(all[line])~="table" then all[line]={Cl="assist"} end
    return all[line]
end
G.clickBinds=binds
local function spell(id)
    if special[id] then return special[id] end
    return id and Player and Player.GetAbilityData and Player.GetAbilityData(id) or nil
end
local function has(flags,name)
    local bit=SystemData.ButtonFlags and SystemData.ButtonFlags[name]
    return bit and type(flags)=="number" and flags%(2*bit)>=bit
end
local function combo(button,flags)
    local s,c,a=has(flags,"SHIFT"),has(flags,"CONTROL"),has(flags,"ALT")
    if (s and 1 or 0)+(c and 1 or 0)+(a and 1 or 0)>1 then return end
    return (s and "S" or c and "C" or a and "A" or "")..button
end
-- True when the press was a cast, so the row does nothing else with it.
function G.clickCast(row,name,targeted,button,flags)
    if not m.active or not WindowGameAction or not name then return false end
    local key=combo(button,flags)
    local id=key and key~="l" and binds()[key]
    if not id then return false end
    if id=="menu" then return "menu" end
    local act=GameData.PlayerActions
    if id=="assist" then WindowSetGameActionData(row,act.ASSIST_PLAYER,0,name)
    else
        if m.db.first and not targeted then WindowGameAction(row) end
        WindowSetGameActionData(row,act.DO_ABILITY,id,name)
    end
    local ok,err=pcall(WindowGameAction,row)
    -- Always hand the row back as a plain target button.
    WindowSetGameActionData(row,act.SET_TARGET,0,name)
    if not ok then G.log("Click casting  "..tostring(err)) end
    return true
end
function G.clickHints(lines)
    if not m.active or not m.db.hint then return end
    local set=binds()
    for _,c in ipairs(combos) do
        local a=set[c[1]] and spell(set[c[1]])
        if a then lines[#lines+1]={towstring(c[2])..L"   "..(a.name or L""),G.muted} end
    end
end
local function paint(w,live)
    local set=binds()
    -- The settings preview has room for the lines in use, not all ten.
    local list={}
    for _,c in ipairs(combos) do if live or set[c[1]] and #list<3 then list[#list+1]=c end end
    if not live then for _,c in ipairs(combos) do if #list<3 and not set[c[1]] then list[#list+1]=c end end end
    G.card(w,300,60+#list*27)
    G.text(w.."Title","Click casting",18,G.gold)
    G.text(w.."Note",live and "Click a line to choose. Right-click to clear." or "Left click always targets.",14,G.muted)
    for i,c in ipairs(list) do
        local r=w.."Row"..i
        if not DoesWindowExist(r) then
            G.create(r,"G9ClickRow",w,live)
            G.show(r.."Hover",false)
            if live then
                WindowRegisterCoreEventHandler(r,"OnLButtonUp","WarpUI.clickRow")
                WindowRegisterCoreEventHandler(r,"OnRButtonUp","WarpUI.clickClear")
                WindowRegisterCoreEventHandler(r,"OnMouseOver","WarpUI.clickOver")
                WindowRegisterCoreEventHandler(r,"OnMouseOverEnd","WarpUI.clickOut")
            end
        end
        G.box(w,"Row"..i,8,52+(i-1)*27,284,26)
        local a=set[c[1]] and spell(set[c[1]])
        G.text(r.."Key",c[2],14,a and {214,220,229} or G.muted)
        G.slotIcon(r,a and a.iconNum)
        G.text(r.."Name",a and a.name or "",15,special[set[c[1]] or 0] and G.gold or nil)
        G.show(r,true)
    end
end
function m:Initialize() end
function m:Preview(w) paint(w,false);G.show(w.."Close",false);WindowSetShowing(w,true) end
function m:OnEnable() binds();if DoesWindowExist(board) and WindowGetShowing(board) then paint(board,true) end end
function m:Refresh() end
function m:OnDisable() G.clickBoard(false) end
function G.clickBoard(on)
    if on==nil then on=not (DoesWindowExist(board) and WindowGetShowing(board)) end
    if not on then G.pickClose();if DoesWindowExist(board) then WindowSetShowing(board,false) end return end
    -- Setting it up means you want it.
    if not m.active then m.db.enabled=true;G.restart(m) end
    if not m.active then return end
    if not DoesWindowExist(board) then
        G.create(board,"G9Clicks",nil,true)
        G.image(board.."CloseIcon","G925Cross",64)
        WindowRegisterCoreEventHandler(board.."Close","OnLButtonUp","WarpUI.clickClose")
        G.anchor(board,"center","Root","center",0,0)
        WindowSetMovable(board,true)
    end
    WindowSetScale(board,G.baseScale())
    paint(board,true)
    WindowSetShowing(board,true)
end
function G.clickClose() G.clickBoard(false) end
local function line()
    local i=tonumber(SystemData.ActiveWindow.name:match("^"..board.."Row(%d+)$"))
    return combos[i or 0],i
end
local function set(c,id)
    binds()[c[1]]=id
    paint(board,true)
end
function G.clickRow()
    local c,i=line()
    if not c then return end
    if Cursor and Cursor.IconOnCursor and Cursor.IconOnCursor() then
        local d=Cursor.Data
        if d and d.Source==Cursor.SOURCE_ACTION_LIST and d.ObjectId and d.ObjectId>0 then set(c,d.ObjectId) end
        Cursor.Clear()
        return
    end
    -- Heals and buffs first. Damage is left out, it cannot land on a friend.
    local items={}
    for _,a in pairs(G.knownAbilities("STANDARD")) do
        if type(a)=="table" and a.id and a.id>0 and a.name and not (a.isDamaging and not a.isHealing) then
            items[#items+1]={id=a.id,name=a.name,iconNum=a.iconNum,src=a,top=a.isHealing and 1 or a.isBuff and 2 or 3}
        end
    end
    items[#items+1]={id="assist",name=special.assist.name,top=0}
    items[#items+1]={id="menu",name=special.menu.name,top=0}
    G.openPick(m,board.."Row"..i,c[2],items,function(a) set(c,a.id) end)
end
function G.clickClear() local c=line();if c then set(c,nil) end end
function G.clickOver()
    local c=line()
    if not c then return end
    local w=SystemData.ActiveWindow.name
    G.show(w.."Hover",true)
    local id=binds()[c[1]]
    local a=id and not special[id] and spell(id)
    if a and Tooltips and Tooltips.CreateAbilityTooltip then Tooltips.CreateAbilityTooltip(a,w,Tooltips.ANCHOR_WINDOW_RIGHT) end
end
function G.clickOut() G.show(SystemData.ActiveWindow.name.."Hover",false);G.untip() end
G:Register(m)

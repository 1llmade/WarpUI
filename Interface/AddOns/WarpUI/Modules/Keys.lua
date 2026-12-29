-- Key binds the easy way: point at a button, press a key. It uses the game's
-- own bindings, so they show up in the game's key window and stay without
-- WarpUI.
local G=WarpUI
local layer,bar="G10Keys","G10KeyBar"
local K
local alt,ctrl,shift,escape=56,29,42,1
local same={[157]=ctrl,[54]=shift,[184]=alt}
local function name(action)
    local list={}
    if KeyUtils and KeyUtils.GetBindingsForAction then KeyUtils.GetBindingsForAction(action,list) end
    local s=list[1] and list[1].name or L""
    if s~=L"" and KeyUtils.ShortenBindingName then
        local ok,short=pcall(KeyUtils.ShortenBindingName,s)
        if ok and short and short~=L"" then s=short end
    end
    return s,list
end
local function draw(c)
    local n=c.cell
    local key=name(c.action)
    local on=K.over==c
    local tone=on and G.gold or key~=L"" and {107,205,253} or {82,91,104}
    for _,k in ipairs({"T","B","Le","Ri"}) do WindowSetTintColor(n..k,tone[1],tone[2],tone[3]) end
    WindowSetTintColor(n.."Fill",on and 70 or 20,on and 56 or 26,on and 30 or 36)
    G.text(n.."Label",key~=L"" and key or "-",18,on and G.gold or key==L"" and G.muted or nil)
end
local function say(s) G.text(bar.."Help",s,15,G.muted) end
local intro="Point at a button and press a key. Right-click clears it."
local function collect()
    local out={}
    for _,b in pairs(ActionBars and ActionBars.m_Bars or {}) do
        local shown=b.GetName and b:GetName() or b.m_Name
        if shown and DoesWindowExist(shown) and WindowGetShowing(shown) then
            for _,x in ipairs(b.m_Buttons or {}) do
                local w=x.m_Name
                if w and DoesWindowExist(w) and x.GetActionName then out[#out+1]={src=w,action=x:GetActionName()} end
            end
        end
    end
    local m=G.modules.Morale
    if m and m.active and WindowGetShowing(m.window) then
        for i=1,4 do
            local w=m.window.."Slot"..i
            if DoesWindowExist(w) then out[#out+1]={src=w,action="MORALE_BAR_"..i} end
        end
    end
    return out
end
-- Keys go to the button you point at, as in the game's own key window. A
-- window behind it would never hear them.
local function focus()
    local c=K and K.over
    if c and WindowAssignFocus then pcall(WindowAssignFocus,c.cell,true) end
end
local function pointed()
    for _,w in ipairs({SystemData.MouseOverWindow,SystemData.ActiveWindow}) do
        local i=tonumber(tostring(w and w.name or ""):match("^G10KeyCell(%d+)$"))
        if i and K.cells[i] then return K.cells[i] end
    end
end
function G.keysStart()
    if K then return end
    if G.layoutOn() then return end
    if GameData.Player.inCombat then G.log("Key binds open when you are out of combat.") return end
    if not (AddBinding and RemoveBinding and GetButtonName and KeyUtils) then G.log("This client has no key bind support for addons.") return end
    if G.closeAll then G.closeAll() end
    local cells=collect()
    K={cells=cells,held={}}
    G.create(layer,layer)
    WindowSetShowing(layer,true)
    for i,c in ipairs(cells) do
        c.cell="G10KeyCell"..i
        G.create(c.cell,"G10KeyCell",nil,true)
        local a,b=WindowGetDimensions(c.src)
        WindowSetScale(c.cell,WindowGetScale(c.src))
        WindowSetDimensions(c.cell,a,b)
        G.anchor(c.cell,"topleft",c.src,"topleft",0,0)
        G.box(c.cell,"Fill",0,0,a,b);G.box(c.cell,"T",0,0,a,2);G.box(c.cell,"B",0,b-2,a,2);G.box(c.cell,"Le",0,0,2,b);G.box(c.cell,"Ri",a-2,0,2,b)
        G.box(c.cell,"Label",2,b/2-12,a-4,24)
        WindowSetShowing(c.cell,true)
        draw(c)
    end
    G.create(bar,bar,nil,true)
    WindowSetScale(bar,G.baseScale())
    G.anchor(bar,"top","Root","top",0,90)
    G.text(bar.."Title","Key binds",20)
    G.text(bar.."DoneLabel","Done",16,G.gold)
    WindowSetTintColor(bar.."Accent",G.gold[1],G.gold[2],G.gold[3]);WindowSetTintColor(bar.."DoneBg",42,39,33)
    say(#cells>0 and intro or "No action bars found.")
    WindowSetShowing(bar,true)
    focus()
end
function G.keysOn() return K end
function G.keyDone()
    if not K then return end
    for _,c in ipairs(K.cells) do if DoesWindowExist(c.cell) then WindowSetShowing(c.cell,false) end end
    WindowSetShowing(bar,false)
    if K.over and WindowAssignFocus then pcall(WindowAssignFocus,K.over.cell,false) end
    WindowSetShowing(layer,false)
    if K.changed then
        if ActionBars and ActionBars.UpdateKeyBindings then ActionBars:UpdateKeyBindings() end
        BroadcastEvent(SystemData.Events.USER_SETTINGS_CHANGED)
        G.worked("key bound")
    end
    K=nil
end
function G.keyFocus()
    if not K then return end
    local c=pointed()
    if c and K.over~=c then local old=K.over;K.over=c;if old then draw(old) end;draw(c) end
    focus()
end
function G.keyOver()
    if not K then return end
    local c=K.cells[tonumber((SystemData.ActiveWindow.name or ""):match("^G10KeyCell(%d+)$")) or 0]
    local old=K.over
    K.over=c
    if old then draw(old) end
    if c then draw(c);G.worked("key button pointed at");focus() end
    say(intro)
end
function G.keyOut()
    local c=K and K.over
    if c then K.over=nil;draw(c) end
end
local function wipe(c)
    local _,list=name(c.action)
    for _,b in ipairs(list) do
        if b.deviceId and b.deviceId~=0 and b.buttons and #b.buttons>0 then RemoveBinding(c.action,b.deviceId,b.buttons);K.changed=true end
    end
end
local function redraw() for _,c in ipairs(K.cells) do draw(c) end end
function G.keyClear()
    if not K or not K.over then return end
    wipe(K.over);redraw();say("Cleared.");focus()
end
function G.keyEscape() G.keyDone() end
function G.keyInput(device,key,down)
    if not K then return end
    local pressed=down==1 or down==true
    local board=device==SystemData.InputDevice.KEYBOARD
    if board then key=same[key] or key end
    if board and (key==alt or key==ctrl or key==shift) then K.held[key]=pressed or nil;return end
    if not pressed then return end
    G.worked("key press received")
    if board and key==escape then G.keyDone();return end
    -- Left and right mouse always belong to the game.
    if not board and key<2 then return end
    local c=K.over or pointed()
    if not c then say("Point at a button first.");return end
    local buttons={}
    for _,k in ipairs({alt,ctrl,shift}) do if K.held[k] then buttons[#buttons+1]=k end end
    buttons[#buttons+1]=key
    wipe(c)
    -- A key can only do one thing. Say what it did before.
    local lost
    for _,x in ipairs(K.cells) do
        local _,list=name(x.action)
        for _,b in ipairs(list) do
            if x~=c and b.deviceId==device and table.concat(b.buttons or {},",")==table.concat(buttons,",") then lost=true;RemoveBinding(x.action,b.deviceId,b.buttons) end
        end
    end
    AddBinding(c.action,device,buttons)
    K.changed=true
    redraw()
    say(lost and "Set. The button that had this key lost it." or "Set.")
end

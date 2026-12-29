-- Edit mode. Drag a frame to move it, a corner to resize it, a side for its
-- width or height. Scrolling resizes too, right-click opens its settings. It moves WarpUI frames and the game's own ones the same way the
-- stock layout editor does, and tells the game through the same callbacks.
local G=WarpUI
local layer,bar,line="G10Edit","G10EditBar","G10Guide"
local E
local points={topleft={0,0},top={.5,0},topright={1,0},left={0,.5},center={.5,.5},right={1,.5},bottomleft={0,1},bottom={.5,1},bottomright={1,1}}
local order={"center","top","bottom","left","right","topleft","topright","bottomleft","bottomright"}
local reach=8
function G.layoutOn() return LayoutEditor.isActive==true or E~=nil end
local function focusOn(on) if WindowAssignFocus then pcall(WindowAssignFocus,layer,on) end end
local function tint(n,c) WindowSetTintColor(n,c[1],c[2],c[3]) end
local function ui() return G.baseScale() end
local function screen() local a,b=WindowGetDimensions("Root");return a*WindowGetScale("Root"),b*WindowGetScale("Root") end
local function size(w)
    local a,b=WindowGetDimensions(w)
    local s=WindowGetScale(w)
    return a*s,b*s
end
local function moduleOf(w) for _,m in ipairs(G.list) do if m.window==w and m.inLayout then return m end end end
-- What a side changes on a WarpUI frame. The game's own frames bring their own
-- rules. A corner always works: it scales, or sizes a frame like the chat.
local wide,high={"cW","barW","slotW","mapW","width"},{"cH","barH","mapH","height"}
local noSide={Morale=true,Tactics=true}
-- These draw themselves from live data, so they catch up when you let go.
local late={Map=true,Data=true,Quests=true}
local function option(m,keys)
    if not m or noSide[m.key] or m.key=="Power" and m.db.style~="slim" or m.key=="Scenario" and m.many and m.db.join~=false then return end
    for _,k in ipairs(keys) do for _,o in ipairs(m.options or {}) do if o.key==k and o.kind=="step" and ((k~="cW" and k~="cH") or G.classic.on()) then return o end end end
end
local function sides(b)
    if b.m then return b.ox~=nil,b.oy~=nil end
    return b.data.allowSizeWidth==true,b.data.allowSizeHeight==true
end
local function values(b) return b.m and {x=b.ox and b.m.db[b.ox.key],y=b.oy and b.m.db[b.oy.key]} or {} end
-- Which part of the box is under the mouse: a corner, a side or the middle.
local function grip(b,x,y)
    local s=ui()
    local w,h=math.max(24*s,b.w),math.max(18*s,b.h)
    local gx,gy=math.min(12*s,w/3),math.min(12*s,h/3)
    local hx=x<b.x+gx and -1 or x>b.x+w-gx and 1 or 0
    local hy=y<b.y+gy and -1 or y>b.y+h-gy and 1 or 0
    if hx~=0 and hy~=0 then return hx,hy end
    local sx,sy=sides(b)
    return sx and hx or 0,sy and hy or 0
end
local corners={{"C1",0,0},{"C2",1,0},{"C3",0,1},{"C4",1,1}}
local function grips(b,w,h,on)
    local n=b.box
    local sx,sy=sides(b)
    local c=on and G.gold or {214,222,232}
    local k=math.min(8,h/3)
    for _,p in ipairs(corners) do
        G.show(n..p[1],on);G.box(n,p[1],p[2]*(w-k),p[3]*(h-k),k,k);tint(n..p[1],c)
    end
    local tall,long=math.min(22,h/3),math.min(28,w/3)
    G.show(n.."S1",on and sx);G.show(n.."S2",on and sx);G.show(n.."S3",on and sy);G.show(n.."S4",on and sy)
    G.box(n,"S1",0,(h-tall)/2,4,tall);G.box(n,"S2",w-4,(h-tall)/2,4,tall)
    G.box(n,"S3",(w-long)/2,0,long,3);G.box(n,"S4",(w-long)/2,h-3,long,3)
    for i=1,4 do tint(n.."S"..i,c) end
end
-- Everything is measured in screen pixels. Boxes use the global UI scale.
local function draw(b)
    local s=ui()
    local w,h=math.max(24*s,b.w)/s,math.max(18*s,b.h)/s
    local n=b.box
    WindowSetScale(n,s)
    WindowSetDimensions(n,w,h)
    G.anchor(n,"topleft","Root","topleft",b.x/s,b.y/s)
    G.box(n,"Fill",0,0,w,h);G.box(n,"T",0,0,w,1);G.box(n,"B",0,h-1,w,1);G.box(n,"Le",0,0,1,h);G.box(n,"Ri",w-1,0,1,h)
    G.box(n,"Label",0,h/2-10,w,20)
    local on=E.pick==b
    local c=on and G.gold or b.m and {107,205,253} or {146,158,175}
    for _,k in ipairs({"T","B","Le","Ri"}) do tint(n..k,c) end
    tint(n.."Fill",on and G.wash or b.hidden and {60,30,32} or {30,38,50})
    WindowSetAlpha(n.."Fill",b.note and .12 or E.over==b and .75 or .5)
    grips(b,w,h,on or E.over==b)
    G.text(n.."Label",b.note or b.name,15,b.hidden and {255,150,140} or on and G.gold or nil)
    WindowSetShowing(n,b.shown or b.touched or b.hidden)
end
local function hold(b)
    -- The frame rides on its box while you drag, like the game's editor.
    if b.held then return end
    b.held=true
    local a,c=WindowGetDimensions(b.src)
    G.anchor(b.src,"topleft",b.box,"topleft",0,0)
    if a>0 and c>0 then WindowSetDimensions(b.src,a,c) end
end
local function state(b) return {b=b,x=b.x,y=b.y,scale=WindowGetScale(b.src),dims={WindowGetDimensions(b.src)},hidden=b.hidden,set=values(b)} end
local function remember(b)
    E.undo[#E.undo+1]=state(b)
    if #E.undo>60 then table.remove(E.undo,1) end
    b.touched,b.default=true,nil
end
local function show()
    local b=E.pick
    G.text(bar.."Title",b and b.name or "Edit mode",20,b and G.gold or nil)
    G.text(bar.."Help",b and "" or "Drag the middle to move, a corner to resize, a side for width or height. Right-click a blue frame for its settings.",15,G.muted)
    for _,k in ipairs({"Less","More","Default","Hide","Open"}) do G.show(bar..k,b~=nil) end
    G.show(bar.."Name",b~=nil);G.show(bar.."Size",b~=nil)
    local function button(k,s,on) G.text(bar..k.."Label",s,16,on and G.gold or nil);tint(bar..k.."Bg",on and G.wash or {26,31,39}) end
    button("Grid",E.grid and "Grid on" or "Grid off",E.grid);button("Undo","Undo",#E.undo>0)
    button("Reset",E.sure and "Sure?" or "Reset all",E.sure);button("Cancel","Cancel");button("Done","Done",true)
    tint(bar.."Accent",G.gold)
    if not b then return end
    G.text(bar.."Name",b.sized and "Width and height" or "Size",16,G.muted)
    local full=ui()*(b.m and G.profile().scale/100 or 1)
    G.text(bar.."Size",b.sized and "" or math.floor(WindowGetScale(b.src)/full*100+.5).."%",16)
    button("Less","-");button("More","+");button("Default","Put back")
    button("Hide",b.hidden and "Show it" or "Turn off",b.hidden);G.show(bar.."Hide",b.m~=nil or b.data.allowHiding==true)
    button("Open","Settings");G.show(bar.."Open",b.m~=nil)
end
local function select(b)
    local old=E.pick
    E.pick=b
    if old then draw(old) end
    if b then draw(b) end
    E.sure=false
    show()
end
local function guide(id,at,vertical,strong)
    local n=line..id
    G.create(n,line)
    local s=ui()
    local w,h=screen()
    local t=strong and 2 or 1
    WindowSetScale(n,s)
    if vertical then WindowSetDimensions(n,t/s,h/s);G.anchor(n,"topleft","Root","topleft",at/s,0)
    else WindowSetDimensions(n,w/s,t/s);G.anchor(n,"topleft","Root","topleft",0,at/s) end
    local a,b=WindowGetDimensions(n)
    G.box(n,"Fill",0,0,a,b)
    tint(n.."Fill",strong and G.gold or {120,140,165})
    WindowSetAlpha(n.."Fill",strong and .9 or id:sub(1,1)=="C" and .4 or .14)
    WindowSetShowing(n,true)
    return n
end
local function grid(on)
    for _,n in ipairs(E.lines or {}) do if DoesWindowExist(n) then WindowSetShowing(n,false) end end
    E.lines={}
    if not on then return end
    local w,h=screen()
    local step=h/20
    for i=1,math.floor(w/2/step) do for _,k in ipairs({-1,1}) do E.lines[#E.lines+1]=guide("V"..i..(k<0 and "a" or "b"),w/2+k*i*step,true) end end
    for i=1,9 do for _,k in ipairs({-1,1}) do E.lines[#E.lines+1]=guide("H"..i..(k<0 and "a" or "b"),h/2+k*i*step,false) end end
    E.lines[#E.lines+1]=guide("CV",w/2,true);E.lines[#E.lines+1]=guide("CH",h/2,false)
end
local function clear() for _,k in ipairs({"SnapX","SnapY"}) do if DoesWindowExist(line..k) then WindowSetShowing(line..k,false) end end end
-- Edges and centers of the screen and of every other visible frame attract
-- the frame you drag. The line it caught on lights up.
local function snap(b,x,y)
    local w,h=screen()
    local near=reach*ui()
    local bx,by,lx,ly
    local dx,dy=near,near
    local function try(mine,at,axis)
        local d=at-mine
        if axis=="x" then if math.abs(d)<dx then dx=math.abs(d);bx=d;lx=at end
        elseif math.abs(d)<dy then dy=math.abs(d);by=d;ly=at end
    end
    local function against(ox,oy,ow,oh)
        for _,f in ipairs({0,.5,1}) do
            for _,g in ipairs({0,.5,1}) do
                if (f==.5)==(g==.5) then
                    try(x+b.w*f,ox+ow*g,"x")
                    try(y+b.h*f,oy+oh*g,"y")
                end
            end
        end
    end
    -- The screen itself wins over a neighbour that happens to be near.
    against(0,0,w,h)
    if lx then dx=-1 end
    if ly then dy=-1 end
    for _,o in ipairs(E.boxes) do if o~=b and not o.hidden and o.shown then against(o.x,o.y,o.w,o.h) end end
    clear()
    if lx then guide("SnapX",math.min(w-2,lx),true,true) end
    if ly then guide("SnapY",math.min(h-2,ly),false,true) end
    return x+(bx or 0),y+(by or 0)
end
local function inside(b,x,y)
    local w,h=screen()
    return G.clamp(x,math.min(0,w-b.w),math.max(0,w-b.w)),G.clamp(y,math.min(0,h-b.h),math.max(0,h-b.h))
end
local function measure(b) b.w,b.h=size(b.src) end
-- Show a frame with new width or height settings while it is being edited.
local function repaint(b)
    local m=b.m
    b.tuned=true
    if late[m.key] then
        local scale=WindowGetScale(b.src)
        G.restart(m)
        b.data=LayoutEditor.windowsList[b.src] or b.data
        WindowSetScale(b.src,scale)
        b.held=nil;hold(b)
    else
        G.call(m,"Preview",m.window)
        m.layoutSample=true
        WindowSetDimensions(b.src,m.width,m.height)
    end
    measure(b)
end
local function apply(b,set)
    local d,changed=b.m and b.m.db,false
    if not d then return end
    if b.ox and set.x and d[b.ox.key]~=set.x then d[b.ox.key]=set.x;changed=true end
    if b.oy and set.y and d[b.oy.key]~=set.y then d[b.oy.key]=set.y;changed=true end
    if changed then repaint(b) end
end
-- One setting can count for several columns or rows. The step before shows how
-- many pixels one unit is worth, so the edge stays under the mouse.
local function solve(d,b,axis,o,target)
    local db=b.m.db
    local now=axis=="x" and b.w or b.h
    local s=WindowGetScale(b.src)
    local unit=d["unit"..axis] or s
    local v=db[o.key]+(target-now)/unit
    v=G.clamp(math.floor(v+.5),o.min,o.max)
    if v==db[o.key] then return end
    local old=db[o.key]
    db[o.key]=v
    if late[b.m.key] then
        if axis=="x" then b.w=now+(v-old)*s else b.h=now+(v-old)*s end
        b.pending=true
        return
    end
    repaint(b)
    local gain=((axis=="x" and b.w or b.h)-now)/(v-old)
    if gain>=s*.5 then d["unit"..axis]=gain end
end
local function stretch(d,x,y)
    local b,f=d.b,d.from
    local tw,th=math.max(8,f.w+d.hx*(x-d.sx)),math.max(6,f.h+d.hy*(y-d.sy))
    if b.sized then
        local s=WindowGetScale(b.src)
        local min=b.data.minSize or {}
        local a,c=f.dims[1],f.dims[2]
        if d.hx~=0 and b.data.allowSizeWidth then a=math.max(min.x or 120,tw/s) end
        if d.hy~=0 and b.data.allowSizeHeight then c=math.max(min.y or 60,th/s) end
        WindowSetDimensions(b.src,a,c)
        measure(b)
        b.note=math.floor(a+.5).." x "..math.floor(c+.5)
    elseif d.hx~=0 and d.hy~=0 then
        local full=ui()*(b.m and G.profile().scale/100 or 1)
        local pct=G.clamp(math.floor(f.scale/full*(tw/f.w+th/f.h)*50+.5),40,250)
        WindowSetScale(b.src,full*pct/100)
        measure(b)
        b.note=pct.."%"
    elseif d.hx~=0 then solve(d,b,"x",b.ox,tw);b.note="Width "..b.m.db[b.ox.key]
    else solve(d,b,"y",b.oy,th);b.note="Height "..b.m.db[b.oy.key] end
    -- The side across from the mouse stays where it is.
    b.x=d.hx<0 and f.x+f.w-b.w or f.x
    b.y=d.hy<0 and f.y+f.h-b.h or f.y
    draw(b)
end
local function resize(b,by)
    remember(b)
    hold(b)
    local cx,cy=b.x+b.w/2,b.y+b.h/2
    if b.sized then
        local a,c=WindowGetDimensions(b.src)
        local min=b.data.minSize or {}
        if b.data.allowSizeWidth then a=math.max(min.x or 120,a*(1+by*.05)) end
        if b.data.allowSizeHeight then c=math.max(min.y or 60,c*(1+by*.05)) end
        WindowSetDimensions(b.src,a,c)
    else
        local full=ui()*(b.m and G.profile().scale/100 or 1)
        local now=math.floor(WindowGetScale(b.src)/full*20+.5)*5
        WindowSetScale(b.src,full*G.clamp(now+by*5,40,250)/100)
    end
    measure(b)
    b.x,b.y=inside(b,cx-b.w/2,cy-b.h/2)
    draw(b)
end
local function back(e)
    local b=e.b
    b.default=nil
    hold(b)
    b.x,b.y=e.x,e.y
    WindowSetScale(b.src,e.scale)
    if e.dims[1]>0 and e.dims[2]>0 then WindowSetDimensions(b.src,e.dims[1],e.dims[2]) end
    apply(b,e.set)
    b.hidden=e.hidden
    measure(b)
    draw(b)
end
local function anchors(w)
    local list={}
    for i=1,WindowGetAnchorCount and WindowGetAnchorCount(w) or 1 do
        local p,own,ref,x,y=WindowGetAnchor(w,i)
        if p and ref then list[#list+1]={p,ref,own,x,y} end
    end
    return list
end
local function restore(b)
    WindowSetScale(b.src,b.old.scale)
    if b.old.dims[1]>0 and b.old.dims[2]>0 then WindowSetDimensions(b.src,b.old.dims[1],b.old.dims[2]) end
    if #b.old.anchors>0 then
        WindowClearAnchors(b.src)
        for _,a in ipairs(b.old.anchors) do WindowAddAnchor(b.src,a[1],a[2],a[3],a[4],a[5]) end
    elseif WindowSetOffsetFromParent then WindowSetOffsetFromParent(b.src,b.old.offset[1],b.old.offset[2]) end
end
-- Hang the frame on the nearest corner, edge or center of the screen, so it
-- stays put when the resolution changes.
local function settle(b)
    local w,h=screen()
    local best,far
    for _,k in ipairs(order) do
        if not b.data.anchorsAllowed or b.data.anchorsAllowed[k] then
            local p=points[k]
            local dx,dy=b.x+b.w*p[1]-w*p[1],b.y+b.h*p[2]-h*p[2]
            local d=dx*dx+dy*dy
            if not far or d<far-1 then far,best=d,{k,dx,dy} end
        end
    end
    if not best then restore(b) return end
    local s=WindowGetScale(WindowGetParent(b.src) or "Root")
    local a,c=WindowGetDimensions(b.src)
    G.anchor(b.src,best[1],"Root",best[1],best[2]/s,best[3]/s)
    if a>0 and c>0 then WindowSetDimensions(b.src,a,c) end
end
local function words(v) v=tostring(v or "");return (v:gsub("^"..G.brand.." %- ","")) end
local function add(w,data)
    local x,y=WindowGetScreenPosition(w)
    local b={src=w,data=data,m=moduleOf(w),x=x,y=y,hidden=data.isUserHidden==true,shown=WindowGetShowing(w) and data.isUserHidden~=true}
    b.name=b.m and b.m.title or words(data.displayName)
    b.sized=not b.m and (data.allowSizeWidth or data.allowSizeHeight) and true or false
    b.old={anchors=anchors(w),scale=WindowGetScale(w),dims={WindowGetDimensions(w)},offset=WindowGetOffsetFromParent and {WindowGetOffsetFromParent(w)} or {0,0}}
    measure(b)
    if b.w<=1 or b.h<=1 then return end
    b.ox,b.oy=option(b.m,wide),option(b.m,high)
    b.start=values(b)
    E.boxes[#E.boxes+1]=b
end
local function finish(save)
    local s=E
    if not s then return end
    if s.up then UnregisterEventHandler(s.up,"WarpUI.boxUp") end
    clear();grid(false)
    for _,b in ipairs(s.boxes) do
        if DoesWindowExist(b.box) then WindowSetShowing(b.box,false) end
        if DoesWindowExist(b.src) then
            if save and b.held then settle(b) elseif b.held then restore(b) end
        end
    end
    if DoesWindowExist(bar) then WindowSetShowing(bar,false) end
    if DoesWindowExist(layer) then
        focusOn(false)
        WindowSetShowing(layer,false)
    end
    E=nil
    for _,b in ipairs(s.boxes) do
        if b.tuned and not save then
            local d=b.m.db
            if b.ox then d[b.ox.key]=b.start.x end
            if b.oy then d[b.oy.key]=b.start.y end
        end
    end
    LayoutEditor.CallRegisteredEditorCallbacks(LayoutEditor.EDITING_END)
    for _,b in ipairs(s.boxes) do
        if b.tuned and not (save and (b.default or b.hidden~=b.was)) then G.restart(b.m) end
        if save and b.default then
            local d=b.m.db
            d.anchor,d.x,d.y,d.scale=G.spot(b.m),nil,nil,100
            if b.tuned then G.restart(b.m) else G.place(b.m) end
        end
        if save and b.hidden~=b.was then
            if b.m then b.m.db.enabled=not b.hidden;G.restart(b.m)
            elseif LayoutEditor.windowsList[b.src] then
                (b.hidden and LayoutEditor.UserHide or LayoutEditor.UserShow)(b.src)
                if b.data.OnSetHidden then b.data.OnSetHidden() end
            end
        end
        if save and b.touched and not b.m then
            if b.data.OnMoveEnd then pcall(b.data.OnMoveEnd) end
            if b.sized and b.data.OnResizeEnd then pcall(b.data.OnResizeEnd) end
        end
    end
    if save then
        for w,d in pairs(LayoutEditor.windowsList) do
            if LayoutEditor.Settings then LayoutEditor.Settings[w]={locked=d.isLocked,hidden=d.isUserHidden} end
        end
        if ModulesSaveSettings then ModulesSaveSettings() end
    end
end
function G.editEnd(save) finish(save==true) end
local function begin(focus)
    if WindowUtils and WindowUtils.ClearOpenList then WindowUtils.ClearOpenList() end
    G.hideReplaced()
    E={boxes={},undo={},grid=WarpUISettings.grid~=false}
    LayoutEditor.CallRegisteredEditorCallbacks(LayoutEditor.EDITING_BEGIN)
    for w,data in pairs(LayoutEditor.windowsList) do if DoesWindowExist(w) then add(w,data) end end
    -- Small frames go on top of the big ones they sit in.
    table.sort(E.boxes,function(a,b) if a.w*a.h~=b.w*b.h then return a.w*a.h>b.w*b.h end return a.src<b.src end)
    G.create(layer,layer,nil,true)
    WindowSetShowing(layer,true)
    for i,b in ipairs(E.boxes) do
        b.box="G10Box"..i
        b.was=b.hidden
        G.create(b.box,"G10Box",nil,true)
        draw(b)
        if focus and b.m==focus then E.pick=b end
    end
    grid(E.grid)
    G.create(bar,bar,nil,true)
    WindowSetScale(bar,ui())
    if not E.bar then G.anchor(bar,"top","Root","top",0,64) end
    WindowSetShowing(bar,true)
    if E.pick then draw(E.pick) end
    show()
    focusOn(true)
    -- The button can come up anywhere, also outside the box.
    local up=SystemData.Events.L_BUTTON_UP_PROCESSED
    if up then E.up=up;RegisterEventHandler(up,"WarpUI.boxUp") end
end
function G.editStart(focus)
    if G.layoutOn() then return end
    if GameData.Player.inCombat then G.log("Edit mode opens when you are out of combat.") return end
    if G.closeAll then G.closeAll() end
    if focus and not focus.active then focus.db.enabled=true;G.restart(focus) end
    local ok,err=pcall(begin,focus)
    if ok then return end
    G.fault("Edit mode",err)
    pcall(finish,false)
    E=nil
    G.log("Edit mode could not open, so here is the game's own editor.")
    LayoutEditor.Begin()
end
function G.editing() return E end
local function boxOf() return E and E.boxes[tonumber((SystemData.ActiveWindow.name or ""):match("^G10Box(%d+)$")) or 0] end
local function mouse() local m=SystemData.MousePosition;return m and m.x,m and m.y end
function G.boxDown()
    local b=boxOf()
    if not b then return end
    select(b)
    local x,y=mouse()
    if not x then return end
    local hx,hy=grip(b,x,y)
    E.drag={b=b,dx=x-b.x,dy=y-b.y,sx=x,sy=y,hx=hx,hy=hy,from=state(b)}
    E.drag.from.w,E.drag.from.h=b.w,b.h
end
function G.barDown()
    if not E then return end
    local x,y=mouse()
    if not x then return end
    local a,b=WindowGetScreenPosition(bar)
    E.drag={bar=true,dx=x-a,dy=y-b}
end
function G.editPass()
    local d=E and E.drag
    if not d then return end
    local x,y=mouse()
    if not x or x==d.lx and y==d.ly then return end
    d.lx,d.ly=x,y
    if d.bar then G.anchor(bar,"topleft","Root","topleft",(x-d.dx)/ui(),(y-d.dy)/ui());return end
    -- A click with a shaky hand is not a move.
    if not d.moved and math.abs(x-d.sx)+math.abs(y-d.sy)<4*ui() then return end
    local b=d.b
    if not d.moved then d.moved=true;hold(b) end
    if d.hx~=0 or d.hy~=0 then stretch(d,x,y) return end
    local a,c=inside(b,x-d.dx,y-d.dy)
    b.x,b.y=snap(b,a,c)
    local s=ui()
    G.anchor(b.box,"topleft","Root","topleft",b.x/s,b.y/s)
end
function G.boxUp()
    local d=E and E.drag
    if not d then return end
    E.drag=nil
    clear()
    if d.moved then
        d.b.note=nil
        if d.b.pending then d.b.pending=nil;repaint(d.b) end
        if d.hx~=0 or d.hy~=0 then d.b.x,d.b.y=inside(d.b,d.b.x,d.b.y) end
        d.b.touched,d.b.default=true,nil
        E.undo[#E.undo+1]=d.from
        draw(d.b);show()
    end
end
function G.boxWheel(x,y,delta)
    local b=boxOf()
    if not b or not delta or delta==0 then return end
    if E.pick~=b then select(b) end
    resize(b,delta>0 and 1 or -1);show()
end
function G.boxOver() local b=boxOf();if b then E.over=b;draw(b) end end
function G.boxOut() local b=E and E.over;if b then E.over=nil;draw(b) end end
local function open(m)
    finish(true)
    G.openPage(m)
end
function G.boxSettings()
    local b=boxOf()
    if b and b.m then open(b.m) elseif b then select(b) end
end
function G.editEmpty() if E then select(nil);focusOn(true) end end
function G.editEscape() if not E then return end if E.pick then select(nil) else finish(true) end end
local arrows={[200]={0,-1},[208]={0,1},[203]={-1,0},[205]={1,0}}
function G.editKey(device,key,down)
    if not E or device~=SystemData.InputDevice.KEYBOARD or down~=1 and down~=true then return end
    local a,b=arrows[key],E.pick
    if not a or not b then return end
    remember(b);hold(b)
    b.x,b.y=inside(b,b.x+a[1]*ui(),b.y+a[2]*ui())
    draw(b);show()
end
local function default(b)
    remember(b)
    if b.m then
        local d=b.m.db
        local keep={anchor=d.anchor,x=d.x,y=d.y,scale=d.scale}
        d.anchor,d.x,d.y,d.scale=G.spot(b.m),nil,nil,100
        apply(b,b.start)
        G.place(b.m)
        d.anchor,d.x,d.y,d.scale=keep.anchor,keep.x,keep.y,keep.scale
    elseif WindowRestoreDefaultSettings then WindowRestoreDefaultSettings(b.src) end
    b.x,b.y=WindowGetScreenPosition(b.src)
    measure(b)
    b.held=nil;hold(b);draw(b)
    b.default=b.m~=nil
end
function G.editClick()
    if not E then return end
    local k=(SystemData.ActiveWindow.name or ""):sub(#bar+1)
    local b=E.pick
    if k~="Reset" then E.sure=false end
    if k=="Done" then finish(true);return
    elseif k=="Cancel" then finish(false);return
    elseif k=="Grid" then E.grid=not E.grid;WarpUISettings.grid=E.grid;grid(E.grid)
    elseif k=="Undo" then local e=table.remove(E.undo);if e then back(e) end
    elseif k=="Reset" then
        if E.sure then E.sure=false;for _,x in ipairs(E.boxes) do if x.m then default(x) end end else E.sure=true end
    elseif b then
        if k=="Less" or k=="More" then resize(b,k=="More" and 1 or -1)
        elseif k=="Default" then default(b)
        elseif k=="Hide" then remember(b);b.hidden=not b.hidden;draw(b)
        elseif k=="Open" and b.m then open(b.m);return end
    end
    show()
    focusOn(true)
end

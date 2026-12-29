-- The Classic style: a round class emblem and a bar with cut corners, close to
-- the game's own frames. Player frame, targets, groups and nameplates share the
-- parts in this file. Clean stays as it is in Frames.lua and Team.lua.
local G=WarpUI
local K={}
G.classic=K
local look=G:NewModule("Look")
look.title,look.icon,look.description="Style","Character","How health frames and nameplates look."
look.template,look.width,look.height,look.fixed,look.plain,look.always="G7Sample",420,96,true,true,true
look.options={
    G.choice("style","Style","Look","clean",{"clean","Clean"},{"classic","Classic"}),
    G.choice("health","Health color","Look","side",{"side","Green and red"},{"class","Class color"},{"health","Green to red"}),
    G.choice("border","Border color","Look","class",{"class","Class"},{"all","Class, bars too"},{"dark","Dark"}),
    G.choice("face","In the ring","Look","icon",{"icon","Class icon"},{"portrait","Portrait"}),
    G.step("ring","Class icon size","Look",70,130,5,100,"%"),
    G.step("power","Action point bar height","Look",0,16,1,6," px"),
    G.color("powerColor","Action point color","Look",1),
    G.flag("level","Level badge","Look",true),G.flag("morale","Morale orb","Look",true),
    G.flag("line","Level and class under the bar","Look",false),
    -- These count for Clean too. Classic leaves the number off a full bar.
    G.flag("full","Numbers at full health","Text",false),G.flag("fullClean","Numbers at full health","Text",true),
    G.choice("place","Where the numbers are","Text","above",{"above","Above the bar"},{"bar","On the bar"}),
    G.step("nameSize","Name size","Text",-4,8,1,0," pt"),G.step("numSize","Number size","Text",-4,8,1,0," pt")}
function look:Initialize() end
function look:Preview(w) WindowSetShowing(w,true) end
function K.on() local d=look.db;return d~=nil and d.style=="classic" end
function K.get(k)
    local v=look.db and look.db[k]
    if v==nil then return look.defaults[k] end
    return v
end
-- Room for text: what the global size and the two sizes here add to a line.
function K.up() return (G.profile().textSize or 0)+math.max(0,K.get("nameSize"),K.get("numSize")) end
function K.names() return K.get("nameSize") end
function K.numbers() return K.get("numSize") end
-- A bar that is full speaks for itself, unless you want the number anyway.
function K.quiet(hp) return hp>=1 and not K.get(K.on() and "full" or "fullClean") end
function K.percent(mode,hp)
    if mode=="off" or K.quiet(hp) then return "" end
    if mode=="missing" then return hp<1 and string.format("-%d%%",math.ceil(100-hp*100)) or "" end
    return string.format("%d%%",math.floor(hp*100+.5))
end
-- One change here is drawn by every frame it concerns, and by nothing else.
local frames={"Player","Friendly","Hostile","Plates","Party","Warband","Scenario","Cast"}
function look:OnEnable()
    local d,sign=self.db,""
    for _,o in ipairs(self.options) do sign=sign..tostring(d[o.key]).." " end
    local before=self.sign
    self.sign=sign
    if before==sign then return end
    for _,k in ipairs(frames) do local m=G.modules[k];if m and m.active then G.restart(m) end end
end
G:Register(look)

local green,red,cream,rose,grey={70,150,68},{186,62,54},{241,234,217},{242,201,189},{138,141,146}
K.cream,K.rose,K.grey,K.number={241,234,217},{242,201,189},grey,{217,211,196}
local soft={}
-- Class colors a shade calmer, so the text on top stays the brightest part.
local function calm(c)
    local v=soft[c]
    if not v then v={math.floor(c[1]*.88),math.floor(c[2]*.88),math.floor(c[3]*.88)};soft[c]=v end
    return v
end
K.calm=calm
function K.color(c,hp,hostile)
    local mode=look.db.health
    if mode=="class" then return calm(c) end
    if mode=="health" then return G.health(hp) end
    return hostile and red or green
end
function K.red() if look.db.health~="class" then return red end end
function K.text(w,value,size,color) G.text(w,value,size,color) end
function K.health(w,value,hp)
    local low=hp and hp>0 and hp<.25
    K.text(w,value,(low and 16 or 14)+K.numbers(),low and G.danger or K.number)
end

local parts={"KBack","KTop","KBottom","KCap","KCapLine","KTip","KSplit","KTipAP","KRing","KFace","KLevel","KNumber","KOrb"}
local function part(w,name,template)
    local n=w..name
    if not DoesWindowExist(n) then G.create(n,template,w) end
    WindowSetShowing(n,true)
    return n
end
function K.hide(w) for _,k in ipairs(parts) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,false) end end end
local function image(n,t,a,b) DynamicImageSetTexture(n,"G26"..t,0,0);DynamicImageSetTextureDimensions(n,a,b) end
local function tone(n,r,g,b) WindowSetTintColor(n,r,g,b) end
-- Bar with cut corners. b: x,y,len,h, ap (0 for none), mirror (ring on the
-- right, health runs toward the left). Sizes are whole pixels at any scale.
function K.bar(w,b)
    local e=G.line(w,1)
    local x,y,len=G.snap(w,b.x),G.snap(w,b.y),G.snap(w,b.len)
    local h=G.line(w,b.h)
    local ap=(b.ap or 0)>0 and G.line(w,b.ap) or 0
    local total=h+(ap>0 and 3*e+ap or 0)
    local cut=G.line(w,math.min(5,b.h*.32+.4))
    local body=len-cut
    local mirror=b.mirror
    local left=mirror and x+cut or x
    part(w,"KBack","G26Back");G.box(w,"KBack",left,y-2*e,body,total+4*e)
    tone(w.."KBack",255,255,255)
    part(w,"KTop","G26Line");part(w,"KBottom","G26Line")
    G.box(w,"KTop",left,y-e,body,e);tone(w.."KTop",58,61,67)
    G.box(w,"KBottom",left,y+total,body,e);tone(w.."KBottom",30,32,36)
    local cap=part(w,"KCap","G26Cap")
    image(cap,ap>0 and "CapP" or mirror and "CapM" or b.h<=10 and "CapS" or "CapL",16,ap<=0 and not mirror and b.h<=10 and 32 or 64)
    G.box(w,"KCap",mirror and x-2*e or x+body,y-2*e,cut+2*e,total+4*e)
    if look.db.border=="all" then
        local kind=ap>0 and "CapPLine" or mirror and "CapMLine" or b.h<=10 and "CapSLine" or "CapLLine"
        image(part(w,"KCapLine","G26Tip"),kind,16,kind=="CapSLine" and 32 or 64)
        G.box(w,"KCapLine",mirror and x-2*e or x+body,y-2*e,cut+2*e,total+4*e)
        K.lines(w)
    elseif DoesWindowExist(w.."KCapLine") then WindowSetShowing(w.."KCapLine",false) end
    local life=w..(b.fill or "Life")
    image(life,"Fill19",16,32)
    if mirror then G.anchor(life,"topleft",w,"topright",x+len,y) else G.anchor(life,"topleft",w,"topleft",x,y) end
    image(part(w,"KTip","G26Tip"),ap>0 and "TipT" or mirror and "TipM" or "TipA",16,32)
    G.box(w,"KTip",mirror and x or x+body,y,cut,h)
    local f={life=life,bar=len,barH=h,body=body,tip=len-cut/2,ap=ap,x=x,y=y,total=total}
    if ap>0 then
        part(w,"KSplit","G26Line");G.box(w,"KSplit",x,y+h+e,len,e);tone(w.."KSplit",38,41,46)
        image(w.."AP","Fill19",16,32)
        G.box(w,"AP",x,y+h+3*e,1,ap)
        image(part(w,"KTipAP","G26Tip"),"TipB",16,16)
        G.box(w,"KTipAP",x+body,y+h+3*e,cut,ap)
    else
        for _,k in ipairs({"KSplit","KTipAP"}) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,false) end end
        if DoesWindowExist(w.."AP") then WindowSetShowing(w.."AP",false) end
    end
    return f
end
local function run(bar,tip,f,value,h,c)
    local px=math.floor(f.bar*G.clamp(value or 0,0,1)+.5)
    if value and value>0 and px<1 then px=1 end
    WindowSetShowing(bar,px>0)
    if px>0 then
        WindowSetDimensions(bar,math.min(px,f.body),h)
        tone(bar,c[1],c[2],c[3])
    end
    local full=px>f.tip
    WindowSetShowing(tip,full)
    if full then tone(tip,c[1],c[2],c[3]) end
end
function K.fill(w,f,value,c) run(f.life,w.."KTip",f,value,f.barH,c) end
function K.fillAP(w,f,value) run(w.."AP",w.."KTipAP",f,value,f.ap,calm(G.tone(look.db.powerColor))) end
-- The emblem: cx,cy its middle and r its radius. The picture has some room
-- around the ring for its shadow.
function K.ring(w,cx,cy,r)
    part(w,"KRing","G26Ring")
    -- Room for the shadow on every side.
    G.box(w,"KRing",cx-1.2*r,cy-1.2*r,2.4*r,2.4*r)
end
-- The ring edge has the class color in the picture itself. On the bar the
-- lines are tinted, and a line over the cut corners joins them.
local lines={}
local function paintLines(w)
    local c=lines[w]
    if not c then return end
    local r,g,b=math.floor(c[1]*.7),math.floor(c[2]*.7),math.floor(c[3]*.7)
    for _,k in ipairs({"KTop","KBottom","KCapLine"}) do WindowSetTintColor(w..k,r,g,b) end
end
K.lines=paintLines
-- A square ability icon in the round window of the ring.
function K.icon(w,cx,cy,r,texture,x,y)
    local n=part(w,"KFace","G26FaceIcon")
    CircleImageSetTexture(n,texture,x+32,y+32)
    G.box(w,"KFace",cx-.86*r,cy-.86*r,1.72*r,1.72*r)
end
function K.face(style,small)
    local dark=look.db.border=="dark"
    if small then return dark and style.small or style.edgeSmall end
    return dark and style.ring or style.edge
end
function K.emblem(w,style,small)
    G.image(w.."KRing",K.face(style,small),small and 64 or 128)
    if look.db.border=="all" and lines[w]~=style then lines[w]=style;paintLines(w) end
end
function K.portrait(w,template,cx,cy,r,on,index)
    if not on then if DoesWindowExist(w.."KFace") then WindowSetShowing(w.."KFace",false) end;return end
    local n=part(w,"KFace",template)
    if index then CircleImageSetTexture(n,"render_scene_group_portrait"..index,40,54) end
    G.box(w,"KFace",cx-.87*r,cy-.87*r,1.74*r,1.74*r)
end

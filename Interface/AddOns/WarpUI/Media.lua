-- Career colors are indexed by the live client constants, never by a guessed numeric order.
WarpUI.styles = {}
local G = WarpUI.styles
local styles = {}
local byId = {}
local function register(key,r,g,b)
    styles[key]={r,g,b,diamond="G5P"..key,ring="G26R"..key,small="G26S"..key,edge="G26E"..key,edgeSmall="G26F"..key}
end
register("ARCHMAGE",50,219,181)
register("WARRIOR_PRIEST",240,172,64)
register("CHOSEN",105,149,255)
register("IRON_BREAKER",140,173,218)
register("SLAYER",255,144,53)
register("RUNE_PRIEST",218,200,143)
register("ENGINEER",218,150,101)
register("KNIGHT",233,200,0)
register("WITCH_HUNTER",204,168,138)
register("BRIGHT_WIZARD",253,109,88)
register("SWORDMASTER",89,196,255)
register("SHADOW_WARRIOR",152,149,255)
register("WHITE_LION",222,222,222)
register("BLACK_ORC",114,177,124)
register("CHOPPA",206,190,58)
register("SHAMAN",149,220,88)
register("SQUIG_HERDER",254,127,53)
register("MARAUDER",235,159,154)
register("MAGUS",25,214,232)
register("ZEALOT",232,148,238)
register("BLACKGUARD",171,154,213)
register("WITCH_ELF",255,118,172)
register("DISCIPLE",214,70,75)
register("SORCERER",181,135,255)
register("UNKNOWN",144,157,174)
local function bind()
    if not GameData or not GameData.CareerLine then return end
    for k,s in pairs(styles) do
        local id = GameData.CareerLine[k]
        if id and id ~= 0 then byId[id] = s end
    end
    local line = GameData.CareerLine
    if not line.WHITE_LION and line.SEER then byId[line.SEER]=styles.WHITE_LION end
    if not line.MARAUDER and line.WARRIOR then byId[line.WARRIOR]=styles.MARAUDER end
    if not line.WITCH_ELF and line.ASSASSIN then byId[line.ASSASSIN]=styles.WITCH_ELF end
    if not line.BLACKGUARD and line.SHADE then byId[line.SHADE]=styles.BLACKGUARD end
    if line.HAMMERER then byId[line.HAMMERER] = styles.SLAYER end
    if line.BLOOD_PRIEST then byId[line.BLOOD_PRIEST] = styles.DISCIPLE end
end
function G.style(id)
    if not next(byId) then bind() end
    return byId[id] or styles.UNKNOWN
end
local function picture(w,t,x,y)
    DynamicImageSetTexture(w,t,0,0)
    DynamicImageSetTextureDimensions(w,x,y)
end
local ally={82,216,121,diamond="G5PALLY",ring="G26RALLY",small="G26SALLY",edge="G26EALLY",edgeSmall="G26FALLY"}
local foe={245,79,80,diamond="G5PFOE",ring="G26RFOE",small="G26SFOE",edge="G26EFOE",edgeSmall="G26FFOE"}
function G.targetStyle(id,unit)
    if unit=="selffriendlytarget" or unit=="selfhostiletarget" or unit=="mouseovertarget" then
        local kind=TargetInfo:UnitType(unit)
        local types=SystemData.TargetObjectType
        if kind==types.ALLY_NON_PLAYER then return ally end
        if kind==types.ENEMY_NON_PLAYER then return foe end
        if kind~=types.ALLY_PLAYER and kind~=types.ENEMY_PLAYER and kind~=types.SELF
            and kind~=types.STATIC and kind~=types.STATIC_ATTACKABLE and TargetInfo:UnitIsNPC(unit) then
            return unit=="selfhostiletarget" and foe or ally
        end
    end
    return G.style(id)
end

local UI=WarpUI
local fontCache={}
local white={252,252,255}
local sizes={12,14,15,16,17,18,20,22,24,28,32}
local game={{14,"font_clear_tiny"},{16,"font_clear_small_bold"},{18,"font_clear_default"},{22,"font_clear_medium_bold"},{99,"font_clear_large_bold"}}
-- Any requested size resolves to the nearest font that ships with the addon.
local resolved={{},{}}
function UI.font(size)
    local p=UI.profile()
    size=size+(p.textSize or 0)
    local set=resolved[p.font==1 and 1 or 2]
    local name=set[size]
    if name then return name end
    if p.font==1 then
        local best=sizes[1]
        for _,s in ipairs(sizes) do if math.abs(s-size)<math.abs(best-size) then best=s end end
        name="G52Hud"..best
    else
        for _,f in ipairs(game) do if size<=f[1] then name=f[2];break end end
    end
    set[size]=name
    return name
end
function UI.text(w,value,size,color,face)
    local font=face or UI.font(size)
    if fontCache[w]~=font then
        LabelSetFont(w,font,WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
        fontCache[w]=font
    end
    local c=color or white
    LabelSetTextColor(w,c[1],c[2],c[3])
    LabelSetText(w,type(value)=="wstring" and value or towstring(value or ""))
end
function UI.image(w,name,size)
    DynamicImageSetTexture(w,name,0,0)
    DynamicImageSetTextureDimensions(w,size,size)
end
function UI.fill(w,value,width,height,c)
    local pct=UI.clamp(value or 0,0,1)
    WindowSetShowing(w,pct>0)
    WindowSetDimensions(w,pct>=1 and width or math.max(1,math.floor(width*pct+.5)),height)
    -- The bar image is a little darker than its top line. Lift the color to match.
    local r,g,b=c[1]*1.1,c[2]*1.1,c[3]*1.1
    WindowSetTintColor(w,r<255 and r-r%1 or 255,g<255 and g-g%1 or 255,b<255 and b-b%1 or 255)
end
function UI.ratio(cur,cap) return cap and cap>0 and UI.clamp((cur or 0)/cap,0,1) or 0 end
UI.gold={72,224,124}
UI.wash={25,43,39}
UI.muted={182,193,207}
UI.blue={107,205,253}
-- Health numbers: quiet until someone is in trouble.
UI.soft,UI.danger={184,194,206},{255,126,110}
function UI.healthText(w,value,hp,more)
    more=more or 0
    if hp and hp>0 and hp<.25 then UI.text(w,value,16+more,UI.danger) else UI.text(w,value,14+more,UI.soft) end
end

function UI.accent()
    local c=UI.tone(UI.profile().accent or 7)
    UI.gold[1],UI.gold[2],UI.gold[3]=c[1],c[2],c[3]
    -- The quiet background of anything picked: a hint of the same color.
    for i,v in ipairs({20,24,30}) do UI.wash[i]=math.floor(v+(c[i]-v)*.1+.5) end
    if UI.paintMarks then UI.paintMarks() end
end
-- The client rounds every edge to a pixel by itself, so a 2 unit border can
-- come out 2 pixels on one side and 3 on the other. Size borders in whole
-- pixels first and they match on all sides at any UI scale.
function UI.snap(w,v) local s=WindowGetScale(w);return math.floor(v*s+.5)/s end
function UI.line(w,v) local s=WindowGetScale(w);return math.max(1,math.floor(v*s+.5))/s end
-- Soft shadow. Its margins stretch with the picture, so size it to keep the
-- inner edge on the frame at any size.
function UI.shade(w,width,height)
    -- Tuck it one pixel under the border so rounding cannot leave a gap.
    local t=1/WindowGetScale(w)
    width,height=UI.snap(w,width)-2*t,UI.snap(w,height)-2*t
    local x,y=width*19/474,height*15/226
    UI.box(w,"Shadow",t-x,t-y,width+2*x,height+2*y)
end
-- A square with an even border: outer part, then the parts inside it.
function UI.framed(w,outer,inner,x,y,size,edge)
    x,y,size=UI.snap(w,x),UI.snap(w,y),UI.snap(w,size)
    local e=UI.line(w,edge)
    UI.box(w,outer,x,y,size,size)
    for _,k in ipairs(inner) do UI.box(w,k,x+e,y+e,size-2*e,size-2*e) end
end
-- 12,480
function UI.sum(n) return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")) end
-- A dark card with a one pixel edge.
function UI.card(w,width,height)
    local e=UI.line(w,1)
    WindowSetDimensions(w,width,height)
    UI.box(w,"Edge",0,0,width,height)
    UI.box(w,"BG",e,e,width-2*e,height-2*e)
end
-- Place and size one part of a template relative to its own window.
function UI.box(w,part,x,y,width,height)
    local n=w..part
    UI.anchor(n,"topleft",w,"topleft",x,y)
    WindowSetDimensions(n,math.max(.1,width),math.max(.1,height))
end
function UI.show(w,on) WindowSetShowing(w,on and true or false) end
-- The client answers 0 where it has no text, such as a monster without a title.
function UI.clean(name) if type(name)=="number" then return L"" end return name and (name:match(L"([^^]+)") or name) or L"" end
function UI.health(p)
    if p>=.5 then local k=(1-p)*2;return {math.floor(96+159*k),math.floor(214-18*k),math.floor(118-40*k)} end
    local k=p*2;return {255,math.floor(70+126*k),math.floor(72+6*k)}
end
function UI.count(n)
    n=math.floor((n or 0)+.5)
    if n>=100000 then return math.floor(n/1000).."k" end
    if n>=10000 then return string.format("%.1fk",n/1000) end
    return tostring(n)
end
-- Small text cards for buffs, map icons and bag tabs.
function UI.tip(w,lines,anchor)
    if not (Tooltips and Tooltips.CreateTextOnlyTooltip) then return end
    Tooltips.CreateTextOnlyTooltip(w,nil)
    for i,line in ipairs(lines) do
        Tooltips.SetTooltipText(i,1,type(line[1])=="wstring" and line[1] or towstring(line[1] or ""))
        local c=line[2]
        if c then Tooltips.SetTooltipColor(i,1,c[1],c[2],c[3]) end
    end
    Tooltips.Finalize()
    Tooltips.AnchorTooltip(anchor or Tooltips.ANCHOR_WINDOW_BOTTOM)
end
function UI.untip() if Tooltips and Tooltips.ClearTooltip then Tooltips.ClearTooltip() end end

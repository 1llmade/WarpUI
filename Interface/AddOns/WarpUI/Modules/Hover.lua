-- The card for whatever is under the cursor, and the dark tooltip skin.
local G=WarpUI
local unit="mouseovertarget"
local m=G:NewModule("Mouseover",{anchor={point="bottomright",own="bottomright",x=-24,y=-70}})
m.title,m.icon,m.description="Mouseover","G7Search","Name, career, rank and health of whatever you point at."
m.template,m.width,m.height="G7Hover",230,64
m.options={G.choice("follow","Position","Layout","fixed",{"fixed","Fixed"},{"cursor","At the cursor"}),
    G.step("cardW","Width","Layout",160,360,10,230," px"),G.step("bg","Background","Layout",0,100,10,90,"%"),
    G.flag("bar","Health bar","Show",true),G.flag("percent","Health number","Show",true),G.flag("line","Rank and class","Show",true),
    G.flag("objects","Doors, chests and objects","Show",true),G.flag("quiet","Hide in combat","Show",false)}
local function lay(self,w)
    local d=self.db
    WindowSetDimensions(w,self.width,self.height)
    G.box(w,"Edge",0,0,self.width,self.height)
    G.box(w,"BG",1,1,self.width-2,self.height-2)
    WindowSetAlpha(w.."Edge",d.bg/100);WindowSetAlpha(w.."BG",d.bg/100)
    G.box(w,"Bar",0,0,3,self.height)
    G.box(w,"Name",14,5,d.cardW-(d.percent and 76 or 24),22)
    G.box(w,"HP",d.cardW-60,5,50,22)
    G.box(w,"Line",14,26,d.cardW-24,18)
    local y=d.line and 48 or 31
    G.box(w,"Track",14,y,d.cardW-24,6)
    G.box(w,"Life",14,y,d.cardW-24,6)
end
function m:Measure()
    local d=self.db
    self.width=d.cardW
    self.height=32+(d.line and 16 or 0)+(d.bar and 14 or 0)
end
local function draw(self,w,name,line,hp,c,living)
    local d=self.db
    G.text(w.."Name",name,18,c)
    G.text(w.."HP",living and d.percent and hp.."%" or "",16)
    G.text(w.."Line",d.line and line or "",14,G.muted)
    WindowSetTintColor(w.."Bar",c[1],c[2],c[3])
    G.show(w.."Track",living and d.bar)
    if living and d.bar then G.fill(w.."Life",hp/100,d.cardW-24,6,c) else WindowSetShowing(w.."Life",false) end
    WindowSetShowing(w,true)
end
function m:Preview(w)
    self:Measure();lay(self,w)
    draw(self,w,L"Varkhul",L"40   Chosen   RvR",62,{255,96,90},true)
end
function m:OnEnable()
    lay(self,self.window)
    self.id=nil
    self:RegisterEvent("PLAYER_TARGET_UPDATED","Changed")
    self:RegisterEvent("LOADING_END","Clear")
    self:Placed()
end
function m:Placed()
    if self.db.follow=="cursor" and DoesWindowExist("CursorWindow") then G.anchor(self.window,"bottomright","CursorWindow","topleft",14,6) end
end
function m:Clear() self.id=nil;if WindowGetShowing(self.window) then WindowSetShowing(self.window,false) end end
function m:Changed(which) if which==unit then self:Refresh() end end
function m:Refresh()
    G.readTargets()
    local types=SystemData.TargetObjectType
    local id,kind=TargetInfo:UnitEntityId(unit),TargetInfo:UnitType(unit)
    local name=TargetInfo:UnitName(unit)
    if not id or id==0 or not name or name==L"" or not kind or kind==types.NONE or (self.db.quiet and GameData.Player.inCombat) then self:Clear();return end
    local object=types.STATIC~=nil and kind==types.STATIC
    if object then
        if not self.db.objects then self:Clear();return end
        draw(self,self.window,G.clean(name),L"",0,{195,204,215},false)
        return
    end
    local player=kind==types.ALLY_PLAYER or kind==types.ENEMY_PLAYER or kind==types.SELF
    local career=G.clean(player and TargetInfo:UnitCareerName(unit) or TargetInfo.UnitNPCTitle and TargetInfo:UnitNPCTitle(unit) or L"")
    local line=towstring(TargetInfo:UnitLevel(unit) or "")..L"   "..career
    if not player and TargetInfo.UnitTier and GameDefs and GameDefs.TIER_NAMES then
        local tier=GameDefs.TIER_NAMES[TargetInfo:UnitTier(unit)]
        if tier and tier~=L"" then line=line..L"   "..tier end
    end
    if TargetInfo.UnitIsPvPFlagged and TargetInfo:UnitIsPvPFlagged(unit) then line=line..L"   RvR" end
    local c
    -- Same two colors as the nameplates: red is an enemy, green is a friend.
    c=(kind==types.ENEMY_PLAYER or kind==types.ENEMY_NON_PLAYER) and {255,96,90} or {96,214,138}
    draw(self,self.window,G.clean(name),line,math.floor(G.clamp(TargetInfo:UnitHealth(unit) or 0,0,100)+.5),c,true)
end
G:Register(m)

-- Tooltips keep every line, comparison and click hint the game puts in them.
-- Only the background, borders and fonts change. The game measures its labels
-- after filling them, so each card fits the new text by itself.
local t=G:NewModule("Tooltips")
t.title,t.icon,t.description="Tooltips","G7Tip","Slim dark cards in the WarpUI font, with item quality color."
t.template,t.width,t.height,t.fixed,t.plain="G7Sample",420,96,true,true
t.options={G.step("size","Text size","Style",12,20,1,15," pt"),G.flag("match","Same font as everything else","Style",true),G.flag("quality","Item quality border","Style",true),G.step("bg","Background","Style",40,100,5,95,"%"),
    G.choice("edge","Border","Style","quiet",{"quiet","Quiet gray"},{"accent","Accent color"},{"none","None"})}
local windows={"DefaultTooltip","ItemTooltip","BrokenItemTooltip","ItemComparisonTooltip","ItemComparisonTooltip2","AppearanceItemTooltip",
    "AbilityTooltip","GlyphTooltip","TwoLineActionTooltip","MoneyTooltip","DefaultListTooltip","MapPointsTooltip","PairingMapCityToolTip",
    "PairingMapZoneToolTip","PairingMapFortToolTip","PairingMapTravelToolTip","PairingMapTierToolTip"}
local function edge(w,item)
    local s=w.."BackgroundG7Skin"
    if not DoesWindowExist(s) then return end
    local c=t.db.edge=="accent" and G.gold or t.db.edge=="none" and {15,18,23} or {58,64,74}
    local q=item and t.db.quality and DataUtils and DataUtils.GetItemRarityColor and DataUtils.GetItemRarityColor(item)
    if q and q.r then c={q.r,q.g,q.b} elseif item and t.db.quality then c={150,150,150} end
    for _,k in ipairs({"Top","Bottom","Left","Right"}) do WindowSetTintColor(s.."Edge"..k,c[1],c[2],c[3]) end
end
-- Runs once when the module starts or a setting changes, never on hover.
local function fonts(w,on)
    for part,i in (G.tipLabels[w] or ""):gmatch("(%w+):(%d+)") do
        local n=w..part
        if DoesWindowExist(n) then
            local f=G.tipFonts[tonumber(i)]
            LabelSetFont(n,on and G.font(t.db.size+(f[2] and 3 or 0)) or f[1],on and math.max(16,t.db.size+3) or WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
        end
    end
end
local function skin(w,on)
    fonts(w,on and t.db.match)
    for _,k in ipairs({"Frame","BrokenFrame","RepairedItemFrame"}) do if DoesWindowExist(w..k) then WindowSetShowing(w..k,not on) end end
    local back=w.."Background"
    if not DoesWindowExist(back) or not DoesWindowExist(back.."Inner") then return end
    local s=back.."G7Skin"
    if on then
        G.create(s,"G7TipSkin",back)
        WindowSetAlpha(s.."Fill",t.db.bg/100)
        edge(w)
    end
    if DoesWindowExist(s) then WindowSetShowing(s,on) end
    WindowSetShowing(back.."Inner",not on)
    if DoesWindowExist(back.."Border") then WindowSetShowing(back.."Border",not on) end
end
function t:Initialize() end
function t:Preview(w)
    G.text(w.."Line1","Warlord Helm of the Lion",self.db.size+3,self.db.quality and {150,90,255} or nil)
    G.text(w.."Line2","Armor 412    Weapon Skill 24",self.db.size)
    G.text(w.."Line3","Right-click to equip",self.db.size,G.muted)
    WindowSetShowing(w,true)
end
function t:Ready() return Tooltips~=nil and DoesWindowExist("ItemTooltip") end
function t:OnEnable()
    self.waiting=not self:Ready()
    for _,w in ipairs(windows) do skin(w,true) end
    if Tooltips and Tooltips.SetItemTooltipData and not self.original then
        local original=Tooltips.SetItemTooltipData
        self.original=original
        self.hook=function(w,item,...)
            local result=original(w,item,...)
            if t.active then pcall(edge,w=="BrokenItemTooltipRepairedItem" and "BrokenItemTooltip" or w,item) end
            return result
        end
        Tooltips.SetItemTooltipData=self.hook
    end
end
function t:Refresh() end
function t:OnDisable()
    for _,w in ipairs(windows) do skin(w,false) end
    if self.original and Tooltips.SetItemTooltipData==self.hook then Tooltips.SetItemTooltipData=self.original;self.original,self.hook=nil,nil end
end
G:Register(t)

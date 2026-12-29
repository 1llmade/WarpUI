-- One look for the game's own windows: mail, merchant, guild, options,
-- dialogs and the rest. Only the frame around them changes. Nothing is
-- moved, no button is replaced, and each window is touched once.
local G=WarpUI
local m=G:NewModule("Skin")
m.title,m.icon,m.description="Game windows","MainMenu","Mail, merchant, guild, options and pop-ups in the same dark glass."
m.template,m.width,m.height,m.fixed,m.plain,m.defaultOn="G7Sample",420,96,true,true,true
m.options={G.step("bg","Background opacity","Look",50,100,5,95,"%"),G.flag("buttons","Buttons too","Look",true),G.flag("corners","Hide the corner pictures","Look",true)}
-- Windows another WarpUI part already draws.
local owned={EA_Window_Backpack="Bags",CharacterWindow="Sheet",AbilitiesWindow="Book",MainMenuWindow="Tweaks",EA_Window_LootRoll="Loot",EA_Window_ScenarioJoinPrompt="Match",EA_Window_CityCaptureJoinPromptWindow="Match",EA_Window_ScenarioStarting="Match"}
-- The game's art is brown. This tint turns it into neutral slate, and the
-- shapes, hover and pressed states stay.
local slate={100,146,214}
local glass={15,19,26}
local parsed={}
local function parts(e)
    local p=parsed[e[1]]
    if p then return p end
    p={}
    for k,list in e[3]:gmatch("(%a):(%S+)") do
        p[k]={}
        for n in list:gmatch("[^,]+") do p[k][#p[k]+1]=(n:gsub("^%$",e[1])) end
    end
    parsed[e[1]]=p
    return p
end
local function exists(n) return DoesWindowExist(n) end
local function hide(s,n)
    if exists(n) and WindowGetShowing(n) then s.hidden[#s.hidden+1]=n;WindowSetShowing(n,false) end
end
local function dye(s,n,c)
    if exists(n) then s.dyed[#s.dyed+1]=n;WindowSetTintColor(n,c[1],c[2],c[3]) end
end
local function pane(s,parent,c,alpha)
    local n=parent.."Glass"
    G.create(n,"G10Glass",parent)
    s.panes[#s.panes+1]=n
    WindowSetTintColor(n.."Edge",58,66,80)
    WindowSetTintColor(n.."Fill",c[1],c[2],c[3])
    WindowSetAlpha(n.."Fill",alpha)
    WindowSetAlpha(n.."Edge",alpha)
    WindowSetShowing(n,true)
end
local function apply(self,e)
    local root,p=e[1],parts(e)
    local s={hidden={},dyed={},panes={},titles={},probe=nil}
    self.done[root]=s
    local alpha=self.db.bg/100
    for _,f in ipairs(p.f or {}) do
        if exists(f) then hide(s,f.."Frame");hide(s,f.."Background");pane(s,f,glass,alpha) end
    end
    for _,t in ipairs(p.t or {}) do
        if exists(t) then
            hide(s,t.."Background")
            pane(s,t,{24,29,38},math.min(1,alpha+.05))
            if exists(t.."Text") then
                s.titles[#s.titles+1]=t.."Text"
                LabelSetFont(t.."Text",G.font(18),WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
                LabelSetTextColor(t.."Text",236,239,244)
            end
        end
    end
    for _,b in ipairs(p.b or {}) do hide(s,b.."ButtonBackgroundFill");hide(s,b.."SeparatorBottom") end
    for _,l in ipairs(p.s or {}) do hide(s,l.."RightSeparator");hide(s,l.."LeftSeparator");dye(s,l.."MiddleSeparator",{60,80,110}) end
    for _,l in ipairs(p.q or {}) do dye(s,l.."Separator",slate);dye(s,l.."LeftSeparator",slate);dye(s,l.."RightSeparator",slate) end
    for _,i in ipairs(p.i or {}) do dye(s,i,{90,110,140}) end
    for _,c in ipairs(p.c or {}) do dye(s,c,slate) end
    if self.db.buttons then
        for _,b in ipairs(p.r or {}) do
            dye(s,b,slate)
        end
    end
    if self.db.corners then for _,k in ipairs(p.k or {}) do hide(s,k) end end
    s.probe=s.panes[1]
end
local function undo(s)
    for _,n in ipairs(s.hidden) do if exists(n) then WindowSetShowing(n,true) end end
    for _,n in ipairs(s.dyed) do if exists(n) then WindowSetTintColor(n,255,255,255) end end
    for _,n in ipairs(s.panes) do if exists(n) then WindowSetShowing(n,false) end end
    for _,n in ipairs(s.titles) do if exists(n) then LabelSetFont(n,"font_default_war_heading",WindowUtils.FONT_DEFAULT_TEXT_LINESPACING);LabelSetTextColor(n,255,255,255) end end
end
local function taken(root)
    local x=G.modules[owned[root] or ""]
    return x~=nil and x.active==true
end
local function check(self,e)
    local root=e[1]
    if not exists(root) then self.done[root]=nil return end
    local s=self.done[root]
    -- The game can destroy a window and build it again.
    if s and (not s.probe or exists(s.probe)) then return end
    if taken(root) then return end
    local ok,err=pcall(apply,self,e)
    if not ok then
        G.fault("Skin "..root,err)
        if self.done[root] then undo(self.done[root]) end
        self.done[root]={hidden={},dyed={},panes={},titles={}}
    end
end
local late
function m:Initialize() end
local makers={"MakeOneButtonDialog","MakeTwoButtonDialog","MakeThreeButtonDialog","MakeTextEntryDialog"}
function m:OnEnable()
    self.done,self.hooks,self.at,self.queue,self.interval={},{},0,1,.05
    if not late then
        late={}
        for _,e in ipairs(G.skins) do if e[2] and not e[1]:match("Dlg%d+$") then late[#late+1]=e end end
    end
    -- Pop-ups are made the moment they are needed. Dress them right there.
    for _,k in ipairs(makers) do
        local original=DialogManager and DialogManager[k]
        if type(original)=="function" then
            local mine=function(...)
                local a,b,c=original(...)
                self:Dialogs()
                return a,b,c
            end
            self.hooks[#self.hooks+1]={k,original,mine}
            DialogManager[k]=mine
        end
    end
    self:RegisterEvent("LOADING_END","Again")
end
function m:Dialogs() for _,e in ipairs(G.skins) do if e[1]:match("Dlg%d+$") then check(self,e) end end end
function m:Again() self.queue=1;self.interval=.05 end
m.interval=.05
-- A few windows at a time after loading, so nothing hitches. After that only
-- a look for the handful of windows the game builds later.
function m:Tick()
    if self.queue then
        for i=self.queue,math.min(#G.skins,self.queue+3) do check(self,G.skins[i]) end
        self.queue=self.queue+4
        if self.queue>#G.skins then self.queue=nil;self.interval=.5 end
        return
    end
    self.at=self.at%#late+1
    check(self,late[self.at])
end
function m:Refresh() end
function m:OnDisable()
    for _,h in ipairs(self.hooks or {}) do if DialogManager and DialogManager[h[1]]==h[3] then DialogManager[h[1]]=h[2] end end
    for _,s in pairs(self.done or {}) do undo(s) end
    self.done,self.hooks={},{}
end
function m:Preview(w)
    G.text(w.."Line1","One style for "..#G.skins.." windows",16)
    G.text(w.."Line2","Frames, titles and buttons only",16,G.muted)
    G.text(w.."Line3","Everything keeps its place and works as before",16,G.muted)
    WindowSetShowing(w,true)
end
G:Register(m)

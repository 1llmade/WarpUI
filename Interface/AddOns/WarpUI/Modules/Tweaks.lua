-- Small fixes for stock windows, from the VinyUI pack. Each one wraps a single
-- function and puts it back when switched off.
local G=WarpUI
local t=G:NewModule("Tweaks")
t.title,t.icon,t.description="Game fixes","MainMenu","Smoother map loading and loot rolls, and windows you can drag."
t.template,t.width,t.height,t.fixed,t.plain="G7Sample",420,96,true,true
t.options={G.flag("map","Skip world map work while closed","Performance",true),G.flag("loot","Calmer loot roll timers","Performance",true),
    G.flag("friends","Turn off friend suggestions","Performance",false),G.flag("menu","Main menu","Windows",true),G.flag("drag","Drag character, bank and pop-ups","Windows",true)}
local hooks={}
local function wrap(owner,name,make)
    if type(owner)~="table" or type(owner[name])~="function" then return end
    local original=owner[name]
    local mine=make(original)
    hooks[#hooks+1]={owner=owner,name=name,original=original,mine=mine}
    owner[name]=mine
end
local windows={"BankWindow","CharacterWindow","ScenarioJoinPromptBox","EA_Window_InteractionSpecialtyTraining"}
local social={{"GROUP_UPDATED","OnPartyUpdated"},{"BATTLEGROUP_UPDATED","OnWarbandUpdated"},{"SCENARIO_POST_MODE","ScenarioFinish"},
    {"CHAT_TEXT_ARRIVED","OnChatText"},{"SOCIAL_YOU_HAVE_BEEN_FRIENDED","OnYouHaveBeenFriended"}}
local function suggester(on)
    if type(FriendSuggester)~="table" then return end
    for _,e in ipairs(social) do
        local id=SystemData.Events[e[1]]
        if id and FriendSuggester[e[2]] then
            if on then RegisterEventHandler(id,"FriendSuggester."..e[2]) else UnregisterEventHandler(id,"FriendSuggester."..e[2]) end
        end
    end
end
function t:Initialize() end
function t:Preview(w)
    G.text(w.."Line1","World map          "..(self.db.map and "only works while open" or "game default"),16,self.db.map and {105,214,174} or G.muted)
    G.text(w.."Line2","Loot rolls          "..(self.db.loot and "updated 4 times a second" or "game default"),16,self.db.loot and {105,214,174} or G.muted)
    G.text(w.."Line3","Windows            "..(self.db.drag and "draggable" or "game default"),16,self.db.drag and {105,214,174} or G.muted)
    WindowSetShowing(w,true)
end
function t:Ready() return EA_Window_WorldMap~=nil and DoesWindowExist("EA_Window_WorldMap") and EA_Window_LootRoll~=nil end

-- Keep the original item windows, localization, keyboard flow and click handlers.
local root="MainMenuWindow"
local entries={{"LogOut","G925Logout"},{"ExitGame","G925Exit"},{"UserSettings","G7Gear"},
    {"KeyMapping","G925Keys"},{"CustomizeInterface","G5CustomizeInterface"},
    {"Macros","G7Quest"},{"AccountEntitlements","G7Trophy"},{"UpgradeNow","G5Coin"}}
local muted,white={180,191,205},{240,243,247}
local function tint(w,c) WindowSetTintColor(w,c[1],c[2],c[3]) end
local function part(s,parent,id,template,x,y,w,h)
    local n=parent.."Glass"..id
    G.create(n,template,parent)
    s.added[n]=true
    G.box(parent,"Glass"..id,x,y,w,h)
    G.show(n,true)
    return n
end
local function hide(s,n)
    if DoesWindowExist(n) then
        s.old[n]=WindowGetShowing(n)
        WindowSetShowing(n,false)
    end
end
local function paint(s,n,on)
    if n==root.."Close" then tint(s.cross,on and G.gold or muted);return end
    local row=s.rows[n]
    if not row then return end
    local c=on and G.gold or white
    LabelSetTextColor(row.name,c[1],c[2],c[3])
    tint(row.icon,on and G.gold or muted)
    G.show(row.line,on)
    G.show(row.hover,on)
end
local function skin(self)
    if G.menuEntry then G.menuEntry() end
    local w,h=WindowGetDimensions(root)
    local s={added={},old={},rows={},alpha=WindowGetAlpha(root),close=WindowGetAlpha(root.."Close")}
    self.menuSkin=s
    local bg=part(s,root,"Body","G925Panel",0,0,w,h)
    tint(bg,{15,19,26});WindowSetAlpha(bg,.94)
    local title=part(s,root,"Title","G7TextL",21,0,w-76,39)
    G.text(title,LabelGetText(root.."TitleBarText"),20,white)
    local rule=part(s,root,"Rule","G7Fill",20,38,w-40,1)
    tint(rule,{67,74,86})
    tint(part(s,root,"Accent","G7Fill",20,37,32,2),G.gold)
    s.cross=part(s,root,"Cross","G7Fill",w-28,9,19,19)
    G.image(s.cross,"G925Cross",64);tint(s.cross,muted)
    for i,e in ipairs(entries) do
        local n=root..e[1].."Item"
        if DoesWindowExist(n) then
            local txt=ButtonGetText(n.."Text")
            if txt and txt~=L"" then
                local r={}
                s.rows[n]=r
                r.hover=part(s,n,"Hover","G925Panel",4,3,332,49)
                tint(r.hover,{45,51,61})
                r.line=part(s,n,"Line","G7Fill",4,12,2,31)
                tint(r.line,G.gold)
                r.icon=part(s,n,"Icon","G7Fill",16,16,23,23)
                G.image(r.icon,e[2],64)
                r.name=part(s,n,"Label","G7TextL",54,0,275,55)
                G.text(r.name,txt,18,white)
                paint(s,n,false)
                for _,p in ipairs({"Background","Icon","Frame","Text","Button"}) do hide(s,n..p) end
            end
        end
    end
    hide(s,root.."Background")
    s.titleAlpha=WindowGetAlpha(root.."TitleBar")
    WindowSetAlpha(root.."TitleBar",0)
    WindowSetFontAlpha(root.."TitleBar",0)
    WindowSetAlpha(root.."Close",0)
    WindowSetAlpha(root,1)
end
local function restore(self)
    local s=self.menuSkin
    if not s then return end
    self.menuSkin=nil
    for n in pairs(s.added) do if DoesWindowExist(n) then G.show(n,false) end end
    for n,v in pairs(s.old) do if DoesWindowExist(n) then G.show(n,v) end end
    if DoesWindowExist(root) then
        WindowSetAlpha(root,s.alpha)
        WindowSetAlpha(root.."Close",s.close)
        if s.titleAlpha then WindowSetAlpha(root.."TitleBar",s.titleAlpha);WindowSetFontAlpha(root.."TitleBar",1) end
    end
end
local function menu(self)
    if not DoesWindowExist(root) then return end
    -- Prepare hidden windows before the first frame of the opening animation.
    if not self.menuSkin then
        if not DoesWindowExist(root.."Close") or not DoesWindowExist(root.."TitleBarText") then return end
        for i=1,7 do
            local w=root..entries[i][1].."ItemText"
            if not DoesWindowExist(w) then return end
            local text=ButtonGetText(w)
            if not text or text==L"" then return end
        end
        local ok,err=pcall(skin,self)
        if not ok then restore(self);self.Tick=nil;G.log("Main menu  "..tostring(err));return end
    end
    if not WindowGetShowing(root) then
        if self.menuSkin and self.menuSkin.over then paint(self.menuSkin,self.menuSkin.over,false);self.menuSkin.over=nil end
        return
    end
    local s=self.menuSkin
    local over=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    if s.over~=over then paint(s,s.over,false);paint(s,over,true);s.over=over end
end

function t:PrepareMenu()
    if self.Tick==menu then menu(self) end
end
function t:OnEnable()
    if self.db.menu then
        self.interval=.08;self.Tick=menu
        self:RegisterEvent("LOADING_END","PrepareMenu")
        menu(self)
    end
    self.waiting=not self:Ready()
    local d=self.db
    if d.map and EA_Window_WorldMap and DoesWindowExist("EA_Window_WorldMap") then
        local stale=false
        local closed=function() return not WindowGetShowing("EA_Window_WorldMap") end
        wrap(EA_Window_WorldMap,"OnPlayerZoneChanged",function(original) return function(...)
            if closed() then stale=true;return end
            return original(...)
        end end)
        wrap(EA_Window_WorldMap,"OnWorldMapPointsLoaded",function(original) return function(display,...)
            if display=="EA_Window_WorldMapZoneViewMapDisplay" and closed() then stale=true;return end
            return original(display,...)
        end end)
        wrap(EA_Window_WorldMap,"OnShown",function(original) return function(...)
            if stale then stale=false;EA_Window_WorldMap.currentMap=0 end
            return original(...)
        end end)
    end
    if d.loot then
        wrap(EA_Window_LootRoll,"Update",function(original)
            local held=0
            return function(dt)
                held=held+(dt or 0)
                if held<.25 then return end
                local all=held
                held=0
                return original(all)
            end
        end)
    end
    if d.friends then suggester(false);self.quiet=true end
    self.moved={}
    if d.drag then
        for _,w in ipairs(windows) do
            if DoesWindowExist(w) and WindowGetMovable and not WindowGetMovable(w) then self.moved[#self.moved+1]=w;WindowSetMovable(w,true) end
        end
    end
end
function t:Refresh() end
function t:OnDisable()
    self.Tick=nil;restore(self)
    for i=#hooks,1,-1 do
        local h=hooks[i]
        if h.owner[h.name]==h.mine then h.owner[h.name]=h.original end
        hooks[i]=nil
    end
    if self.quiet then suggester(true);self.quiet=nil end
    for _,w in ipairs(self.moved or {}) do if DoesWindowExist(w) then WindowSetMovable(w,false) end end
    self.moved={}
end
G:Register(t)

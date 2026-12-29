-- Native button states and frame indices follow the supplied TexturedButtons.
-- Never replace secure actions, timers, overlays, or the action bar settings.
local G=WarpUI
local m=G:NewModule("Actions",{detail=false})
m.title,m.icon,m.description="Action bars","Abilities","Thin dark edges, green hover and clear keybinds."
m.template,m.fixed,m.defaultOn,m.interval="G64Sample",true,true,.45
m.width,m.height,m.plain=384,64,true
m.options={G.flag("range","Red when out of range","Look",true),G.flag("keys","Keybinds","Text",true),G.step("keySize","Keybind size","Text",12,24,2,16," pt"),
    G.step("countSize","Stack count size","Text",12,24,2,16," pt"),G.step("timerSize","Cooldown size","Text",12,32,2,20," pt"),
    G.step("inset","Space around icons","Layout",0,10,1,2," px"),G.flag("compact","Compact spacing","Layout",true),
    G.flag("empties","Hide empty buttons","Layout",true),G.flag("dim","Dim empty bars","Layout",true),G.flag("detail","Page arrows","Layout",false),G.flag("art","Dragon artwork","Layout",false)}
local states={"NORMAL","HIGHLIGHTED","PRESSED","PRESSED_HIGHLIGHTED","DISABLED"}
local stock={"EA_SquareFrame","EA_SquareFrame_Highlight","EA_SquareFrame_Pressed","","EA_SquareFrame"}
local skins={"G64Idle","G64Hover","G64Down","G64Focus","G64Idle"}
local function exists(n) return n and DoesWindowExist(n) end
local function style(n,b,reset)
    if not exists(n) then return end
    local shadow=b.m_Name.."GlassShadow"
    if reset then
        if exists(shadow) then G.show(shadow,false) end
    elseif exists(b.m_Name) then
        G.create(shadow,"G922KeyShadow",b.m_Name)
        G.anchor(shadow,"center",b.m_Name,"center",0,0)
        G.show(shadow,true)
    end
    local frames=b.m_Windows or {}
    local glow=frames[6] and frames[6].m_Name
    if exists(glow) then
        if not reset then
            if m.glows[glow]==nil then m.glows[glow]=WindowGetAlpha and WindowGetAlpha(glow) or 1 end
            WindowSetAlpha(glow,m.glows[glow]*.72)
        elseif m.glows[glow] then WindowSetAlpha(glow,m.glows[glow]) end
    end
    local function part(i,suffix)
        local name=frames[i] and frames[i].m_Name or n..suffix
        if exists(name) then return name end
    end
    for i,k in ipairs(states) do
        local index=Button.ButtonState[k]
        if index~=nil then ButtonSetTexture(n,index,(reset and stock or skins)[i],0,0) end
    end
    local icon,cd=part(0,"Icon"),part(2,"Cooldown")
    if icon then
        WindowClearAnchors(icon)
        local inset=reset and 0 or m.db.inset
        WindowAddAnchor(icon,"topleft",n,"topleft",inset,inset)
        WindowAddAnchor(icon,"bottomright",n,"bottomright",-inset,-inset)
    end
    if cd then
        local size=reset and 60 or 64-2*m.db.inset
        WindowSetDimensions(cd,size,size)
    end
    local function font(w,size)
        local f=reset and "font_chat_text" or G.profile().font==1 and G.font(size) or
            (size>18 and "font_clear_medium_bold" or "font_clear_small_bold")
        LabelSetFont(w,f,WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
    end
    local key,count,timer=part(1,"Text"),part(7,"Count"),part(3,"CooldownTimer")
    local pad=reset and 5 or 6
    if key then
        G.anchor(key,"topright",n,"topright",-pad,5)
        font(key,m.db.keySize)
        if not reset and not b.m_IsBlocked and b.m_IsTargetValid==nil then LabelSetTextColor(key,255,255,255) end
        WindowSetFontAlpha(key,(reset or m.db.keys) and 1 or 0)
    end
    if count then
        G.anchor(count,"bottomright",n,"bottomright",-pad,reset and -5 or -6)
        font(count,m.db.countSize)
    end
    if timer then
        font(timer,m.db.timerSize)
        if reset then LabelSetTextColor(timer,243,243,16)
        else LabelSetTextColor(timer,255,255,255) end
    end
end
function G.dragging() return ActionBars and ActionBars.m_ShowSlotsForEditing==true end
local function dragging() return ActionBars and ActionBars.m_ShowSlotsForEditing==true end
local function hide(self,obj,should)
    local w=obj and obj.m_Name
    if not exists(w) then return end
    if should then
        if WindowGetShowing(w) then
            self.hidden[w]=obj
            WindowSetShowing(w,false)
        end
    elseif self.hidden[w] then
        if self.hidden[w]==obj then WindowSetShowing(w,true) end
        self.hidden[w]=nil
    end
end
-- Preserve per-bar values and never touch slot assignments or bindings.
local function spacing(self,bar,on)
    if not bar.m_Buttons or not bar.m_Buttons[1] or not bar.AnchorButtons or not bar.m_ButtonXSpacing or not bar.m_ButtonYSpacing then return end
    local old=self.gaps[bar]
    if on and not old then
        self.gaps[bar]={bar.m_ButtonXSpacing,bar.m_ButtonYSpacing}
        bar.m_ButtonXSpacing,bar.m_ButtonYSpacing=2,2
        bar:AnchorButtons()
    elseif not on and old then
        self.gaps[bar]=nil
        if bar.m_ButtonXSpacing==2 and bar.m_ButtonYSpacing==2 then
            bar.m_ButtonXSpacing,bar.m_ButtonYSpacing=old[1],old[2]
            bar:AnchorButtons()
        end
    end
end
-- The game can hide empty slots by itself and brings them back while you drag
-- something. Use that rule, and only on the live bar, never in saved settings.
-- The game puts its saved rule back after loading and in its settings window,
-- so check the bar on every pass instead of trusting the first write.
local function empties(self,bar,on)
    if not bar.UpdateShownSlots or not ActionBarConstants then return end
    local hide=ActionBarConstants.HIDE_EMPTY_SLOTS
    local old=self.slotRule[bar]
    if on then
        local stray=false
        if bar.m_ShowEmptySlots~=hide then
            self.slotRule[bar]=bar.m_ShowEmptySlots or false
            bar.m_ShowEmptySlots=hide
            stray=true
        elseif old==nil then self.slotRule[bar]=hide end
        if not stray and not dragging() then
            for _,b in ipairs(bar.m_Buttons or {}) do
                if (b.m_ActionId or 0)==0 and exists(b.m_Name) and WindowGetShowing(b.m_Name) then stray=true break end
            end
        end
        if stray then bar:UpdateShownSlots() end
    elseif old~=nil then
        self.slotRule[bar]=nil
        if bar.m_ShowEmptySlots==hide then bar.m_ShowEmptySlots=old or nil end
        bar:UpdateShownSlots()
    end
end
local function dim(self,name,want)
    if not exists(name) then return end
    local prior=self.dimmed[name]
    if want and not prior then
        prior=WindowGetAlpha and WindowGetAlpha(name) or 1
        self.dimmed[name]=prior
        WindowSetAlpha(name,prior*.18)
    elseif not want and prior then
        WindowSetAlpha(name,prior)
        self.dimmed[name]=nil
    end
end
-- The game only colors the key text when a target is too far away or cannot
-- be hit. Color the whole button, like WoW does.
local function reach(on)
    local class=ActionButton
    if type(class)~="table" then return end
    if on and not m.state and type(class.UpdateEnabledState)=="function" then
        local original=class.UpdateEnabledState
        local mine=function(b,enabled,valid,blocked,...)
            original(b,enabled,valid,blocked,...)
            local icon=b.m_Windows and b.m_Windows[0]
            if not blocked and enabled and icon and icon.SetTintColor and (b.m_ActionId or 0)~=0 then
                if valid==false then icon:SetTintColor(255,96,88);b.glassFar=true
                elseif b.glassFar then icon:SetTintColor(255,255,255);b.glassFar=nil end
            end
        end
        m.state={original,mine}
        class.UpdateEnabledState=mine
    elseif not on and m.state then
        if class.UpdateEnabledState==m.state[2] then class.UpdateEnabledState=m.state[1] end
        m.state=nil
        for _,bar in pairs(ActionBars and ActionBars.m_Bars or {}) do for _,b in ipairs(bar.m_Buttons or {}) do
            if b.glassFar then b.glassFar=nil;b.m_Windows[0]:SetTintColor(255,255,255) end
        end end
    end
end
function m:Initialize() end
function m:OnEnable()
    self.buttons,self.hidden,self.gaps,self.dimmed,self.glows,self.slotRule={},{},{},{},{},{}
    reach(self.db.range and not G.profile().stock)
    self:RegisterEvent("LOADING_END","Reload")
end
function m:Reload()
    self.force=true
    self:Refresh()
end
function m:Refresh()
    if not (ActionBars and ActionBars.m_Bars and Button and Button.ButtonState and ButtonSetTexture) then return end
    local editing=G.layoutOn() or G.profile().stock
    for _,bar in pairs(ActionBars.m_Bars) do
        spacing(self,bar,self.db.compact and not editing)
        empties(self,bar,self.db.empties and not editing)
        local empty=true
        for _,b in ipairs(bar.m_Buttons or {}) do
            if b.m_ActionId~=0 then empty=false end
            local n=b.m_Name and b.m_Name.."Action"
            if n and (self.force or self.buttons[n]~=b) and exists(n) then
                self.buttons[n]=b
                style(n,b,false)
            end
        end
        local name=bar.GetName and bar:GetName() or bar.m_Name
        if name then
            local mouse=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
            dim(self,name,empty and self.db.dim and not editing and not dragging() and mouse~=name and mouse:sub(1,#name+6)~=name.."Action")
        end
        hide(self,bar.m_Background,not editing and not self.db.art)
        hide(self,bar.m_LeftEndcap,not editing and not self.db.art)
        hide(self,bar.m_RightEndcap,not editing and not self.db.art)
        hide(self,bar.m_PageSelectorWindow,not editing and not self.db.detail)
    end
    self.force=false
end
m.Tick=m.Refresh
function m:OnDisable()
    reach(false)
    local live={}
    for _,bar in pairs(ActionBars and ActionBars.m_Bars or {}) do live[bar]=true end
    for bar in pairs(self.slotRule or {}) do if live[bar] then empties(self,bar,false) end end
    for name in pairs(self.dimmed or {}) do dim(self,name,false) end
    for bar in pairs(self.gaps or {}) do
        if not bar.GetName or exists(bar:GetName()) then spacing(self,bar,false) end
    end
    for w in pairs(self.hidden or {}) do if exists(w) then WindowSetShowing(w,true) end end
    for n,b in pairs(self.buttons or {}) do if exists(n) then style(n,b,true) end end
    self.buttons,self.hidden,self.gaps,self.dimmed,self.glows,self.slotRule={},{},{},{},{},{}
end
local fallback={"Abilities","BackPack","Character","ToK","MainMenu","OpenParty"}
function m:Preview(w)
    local icons={}
    for _,bar in pairs(ActionBars and ActionBars.m_Bars or {}) do
        for _,b in ipairs(bar.m_Buttons or {}) do
            if b.m_IconNum and b.m_IconNum>0 then icons[#icons+1]=b.m_IconNum end
            if #icons==6 then break end
        end
        if #icons==6 then break end
    end
    for i=1,6 do
        local n=w.."Icon"..i
        local texture,x,y
        if icons[i] then texture,x,y=GetIconData(icons[i]) end
        if texture then
            DynamicImageSetTexture(n,texture,x,y)
            DynamicImageSetTextureDimensions(n,64,64)
        else G.image(n,"G5"..fallback[i],64) end
        G.text(w.."Key"..i,self.db.keys and tostring(i) or "",self.db.keySize)
    end
    G.text(w.."Time","8",self.db.timerSize)
    WindowSetShowing(w,true)
end
G:Register(m)

-- WarpUI's 0.2.5 TidyChat treatment, using EA's existing tabs, log and input.
local G=WarpUI
local chat=G:NewModule("Chat")
chat.title,chat.icon,chat.description="Chat","Friend","Messages without a window. Scroll over them for history."
chat.template,chat.width,chat.height="G54ChatSample",450,112
chat.fixed,chat.plain,chat.defaultOn=true,true,not TidyChat
chat.options={G.choice("look","Style","Style","edge",{"edge","Edge line"},{"margin","Channel names"},{"game","Game chat"}),
    G.choice("ink","Message color","Style","white",{"white","White"},{"channel","Channel"}),
    G.flag("classes","Names in class colors","Style",true),G.flag("classIcons","Class icons","Style",true),G.flag("fold","Fold repeated lines","Style",true),
    G.step("size","Text size","Text",14,28,2,18," pt"),G.flag("sharp","Sharp text","Text",true),G.step("haze","Shadow behind text","Text",0,100,5,50,"%"),
    G.choice("shape","Shadow shape","Text","line",{"line","Each line"},{"block","One for all"}),G.step("space","Space between messages","Text",2,24,1,10," px"),G.flag("detail","Fade old lines","Text",true),
    G.step("fade","Fade after","Text",5,120,5,15," s"),G.flag("tabs","Always show tabs","Text",false)}
local root="EA_TextEntryGroup"
local box=root.."EntryBox"
local function font(size)
    return G.profile().font==1 and G.font(size) or "font_chat_text_bold"
end
function chat:Initialize() end
function chat:Preview(w)
    G.text(w.."Line0","Chat      Guild      Group      RvR",16,G.muted)
    G.text(w.."Line1","[Group]  Zphos   Ready when you are.",self.db.size,G.blue)
    G.text(w.."Line2","You have entered The Blighted Isle.",self.db.size)
    G.show(w.."Line1",self.db.look=="game");G.show(w.."Line2",self.db.look=="game")
    G.feed.sample(w,self.db)
    WindowSetShowing(w,true)
end
function G.tabLButtonUp() EA_ChatWindow.OnTabLButtonUp() end
function G.tabRButtonUp() EA_ChatWindow.OnTabRButtonUp() end
function G.tabMouseOver() EA_ChatWindow.OnTabMouseOver() end
function G.tabMouseOverEnd() EA_ChatWindow.OnTabMouseOverEnd() end
local function hide(w)
    if not DoesWindowExist(w) then return end
    if not chat.saved[w] then
        chat.saved[w]={visible=WindowGetShowing(w),alpha=WindowGetAlpha(w)}
    end
    WindowStopAlphaAnimation(w)
    WindowSetAlpha(w,0)
    WindowSetShowing(w,false)
end
-- The typing line, in the style of the messages above it: a plain channel
-- name in the same column, then your text where the others have theirs.
local function prompt()
    local now=EA_ChatWindow and EA_ChatWindow.curChannel
    local c=now and ChatSettings and ChatSettings.Channels and ChatSettings.Channels[now]
    if chat.db.look=="game" or not c or not DoesWindowExist(box.."ChannelLabel") then return end
    local label=box.."ChannelLabel"
    local to=EA_ChatWindow.whisperTarget
    local text=c.name or L""
    if SystemData.ChatLogFilters and now==SystemData.ChatLogFilters.TELL_SEND and to then text=L"To "..G.clean(to) end
    local size=math.max(14,chat.db.size-3)
    pcall(LabelSetFont,label,G.feed.font(size),0)
    LabelSetText(label,text)
    local tint=G.feed.tone(now)
    LabelSetTextColor(label,tint[1],tint[2],tint[3])
    if TextEditBoxSetTextColor and chat.db.ink=="white" then TextEditBoxSetTextColor(box.."TextInput",236,239,244) end
    local wide=LabelGetTextDimensions and LabelGetTextDimensions(label) or 0
    local x=chat.db.look=="margin" and math.max(0,G.feed.column(chat.db)-10-wide) or 11
    G.anchor(label,"topleft",box,"topleft",x,8)
    if not EA_ChatWindow.showLanguageButton then
        G.anchor(box.."TextInput","topright",label,"topleft",10,-7)
        WindowAddAnchor(box.."TextInput","bottomright",box,"bottomright",-4,2)
    end
    chat.prompted=true
end
-- The game writes the prompt when the channel changes. Restyle it right after.
local function follow(on)
    if on and not chat.switch and EA_ChatWindow and EA_ChatWindow.SwitchToChatChannel then
        local original=EA_ChatWindow.SwitchToChatChannel
        chat.original=original
        chat.switch=function(...)
            original(...)
            if chat.active then pcall(prompt) end
        end
        EA_ChatWindow.SwitchToChatChannel=chat.switch
        local open=EA_ChatWindow.SetToTab
        if open then
            chat.tabOriginal=open
            chat.tabSwitch=function(...)
                open(...)
                if chat.active then G.feed.swap(chat) end
            end
            EA_ChatWindow.SetToTab=chat.tabSwitch
        end
    elseif not on and chat.switch then
        if EA_ChatWindow and EA_ChatWindow.SwitchToChatChannel==chat.switch then EA_ChatWindow.SwitchToChatChannel=chat.original end
        if chat.tabSwitch and EA_ChatWindow and EA_ChatWindow.SetToTab==chat.tabSwitch then EA_ChatWindow.SetToTab=chat.tabOriginal end
        chat.switch,chat.original,chat.tabSwitch,chat.tabOriginal=nil,nil,nil,nil
        if chat.prompted and DoesWindowExist(box.."ChannelLabel") then
            G.anchor(box.."ChannelLabel","topleft",box,"topleft",12,7)
            if not EA_ChatWindow.showLanguageButton then
                G.anchor(box.."TextInput","topright",box.."ChannelLabel","topleft",2,-5)
                WindowAddAnchor(box.."TextInput","bottomright",box,"bottomright",-4,2)
            end
        end
        chat.prompted=nil
    end
end
local function entry()
    if not DoesWindowExist(box) then return end
    local owner=WindowGetParent(root)
    if not owner or owner=="" then return end
    local typing=WindowGetShowing(box)
    if chat.owner~=owner or (typing and not chat.typing) then
        chat.owner=owner
        chat.entryAlpha=chat.entryAlpha or WindowGetAlpha(root)
        WindowSetAlpha(root,1)
        -- Only change the box inside the native group. Its parent stays docked.
        G.anchor(box,"topleft",root,"topleft",0,0)
        WindowAddAnchor(box,"bottomright",root,"bottomright",0,0)
        if LabelSetFont then pcall(LabelSetFont,box.."ChannelLabel",font(chat.db.size),0) end
        local face=chat.db.look=="game" and font(chat.db.size) or G.feed.font(chat.db.size)
        if TextEditBoxSetFont then pcall(TextEditBoxSetFont,box.."TextInput",face,0) end
        pcall(prompt)
    end
    chat.typing=typing
    hide(root.."ChannelButton")
    hide(box.."BG")
end
local function styleLog(log)
    if not DoesWindowExist(log) then return end
    if not chat.logs[log] then
        chat.logs[log]={font=LogDisplayGetFont(log),fade=(LogDisplayGetTextFadeTime and LogDisplayGetTextFadeTime(log)) or (SystemData.Settings and SystemData.Settings.Chat and SystemData.Settings.Chat.fadeText and SystemData.Settings.Chat.visibleTime) or 300}
    end
    if LogDisplayGetFont(log)~=font(chat.db.size) then LogDisplaySetFont(log,font(chat.db.size)) end
    local fade=chat.db.detail and chat.db.fade or 300
    if not LogDisplayGetTextFadeTime or LogDisplayGetTextFadeTime(log)~=fade then
        LogDisplaySetTextFadeTime(log,fade)
    end
    hide(log.."Scrollbar");hide(log.."ToBottomButton");hide(log.."ToBottomButtonAlert")
end
local function group(g,mouse,dt,audit)
    local n=g.name
    local strip=n.."TabWindow"
    local row=chat.rows[n]
    if not row then row={alpha=0};chat.rows[n]=row;audit=true end
    if audit then
        for _,k in ipairs({"Background","Foreground","CycleLeftButton","CycleRightButton","ResizeButton"}) do hide(n..k) end
    end
    local over=chat.db.tabs or mouse==strip or mouse==strip.."ScrollChild"
    for _,item in ipairs(g.Tabs) do
        local t=EA_ChatTabManager.Tabs[item.tabManagerId]
        if t and (mouse==t.name or mouse==t.name.."G54Hit" or mouse==t.name.."Button") then over=true end
    end
    local prev=row.alpha
    row.alpha=G.clamp(prev+(over and dt/.15 or -dt/.38),0,1)
    if not audit and prev==row.alpha and row.active==g.activeTab and (not over or row.mouse==mouse) then return end
    row.mouse,row.active=mouse,g.activeTab
    if DoesWindowExist(strip) then WindowSetAlpha(strip,1) end
    for i,item in ipairs(g.Tabs) do
        local t=EA_ChatTabManager.Tabs[item.tabManagerId]
        if t and t.used then
            local name=t.name
            local log=name.."TextLog"
            if audit then styleLog(log) end
            if over and prev==0 and LogDisplayResetLineFadeTime and DoesWindowExist(log) then LogDisplayResetLineFadeTime(log) end
            local hit=name.."G54Hit"
            if DoesWindowExist(name.."Button") and not DoesWindowExist(hit) then
                CreateWindowFromTemplate(hit,"G54Tab",name)
            end
            if DoesWindowExist(hit.."Caption") then
                chat.hits[hit]=true
                WindowSetShowing(hit,true)
                WindowSetId(hit,item.tabManagerId)
                local active=i==g.activeTab
                G.text(hit.."Caption",item.tabText or L"",16,mouse==hit and G.gold or not active and G.muted or nil)
                WindowSetFontAlpha(hit.."Caption",row.alpha)
                WindowSetAlpha(hit.."Mark",active and row.alpha or 0)
                WindowSetTintColor(hit.."Mark",G.gold[1],G.gold[2],G.gold[3])
                hide(name.."Background");hide(name.."Button")
            end
        end
    end
end
function chat:OnEnable()
    self.saved,self.logs,self.hits,self.rows={},{},{},{}
    self.audit=1
    G.feed.start(self)
    follow(self.db.look~="game")
    if self.db.look~="game" and self.db.classes then self:RegisterEvent("PLAYER_TARGET_UPDATED","Seen") end
end
function chat:Seen(unit) G.feed.seen(unit) end
function chat:Refresh() self.audit=1;self:Tick(.05) end
function chat:Tick(dt)
    if not EA_ChatWindowGroups or not EA_ChatTabManager or not EA_ChatTabManager.Tabs then return end
    self.audit=self.audit+dt
    local audit=self.audit>=.4
    if audit then self.audit=0 end
    if audit or (DoesWindowExist(box) and self.typing~=WindowGetShowing(box)) then entry() end
    local mouse=SystemData.MouseOverWindow and SystemData.MouseOverWindow.name or ""
    for i,g in ipairs(EA_ChatWindowGroups) do
        if g.used and g.Tabs then
            group(g,mouse,dt,audit)
            G.feed.tick(self,i,g,mouse,dt,audit,self.typing or not self.db.tabs and self.rows[g.name].alpha>0)
            self.ready=true
        end
    end
end
function chat:OnDisable()
    follow(false)
    G.feed.stop()
    for w in pairs(self.hits) do if DoesWindowExist(w) then WindowSetShowing(w,false) end end
    for w,v in pairs(self.saved) do
        if DoesWindowExist(w) then WindowSetAlpha(w,v.alpha);WindowSetShowing(w,v.visible) end
    end
    for w,v in pairs(self.logs) do
        if DoesWindowExist(w) then
            if v.font then LogDisplaySetFont(w,v.font) end
            if v.fade then LogDisplaySetTextFadeTime(w,v.fade) end
        end
    end
    if self.owner and DoesWindowExist(box) then
        G.anchor(box,"topright",root.."ChannelButton","topleft",0,0)
        WindowAddAnchor(box,"bottomright",root,"bottomright",0,0)
        WindowSetAlpha(root,self.entryAlpha or .8)
        if LabelSetFont then pcall(LabelSetFont,box.."ChannelLabel","font_clear_medium",0) end
        if TextEditBoxSetFont then pcall(TextEditBoxSetFont,box.."TextInput","font_clear_medium",0) end
    end
    self.owner,self.typing,self.ready=nil,nil,false
end
G:Register(chat)

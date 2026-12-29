-- Message feed. The lines of the open tab, drawn as plain text on the world.
-- It scrolls through its own list, so history looks the same as new messages.
-- The game's own log stays hidden underneath and returns if anything fails.
local G=WarpUI
local F={feeds={},listening=false}
G.feed=F
local LOGS={"Chat","Combat","System"}
local white={236,239,244}
-- Entries read per log for the newest lines, and once you scroll back.
local LOOK,DEEP,KEEP,AWAY=250,800,300,20
local quiet={196,203,214}
local known,scanned,rolls={},nil,nil

-- Who plays what. The chat line has a name but no career, so remember every
-- player the client has shown us: rosters, guild, friends and targets.
local function learn(name,line)
    if not name or not line or line==0 or G.styles.style(line).diamond=="G5PUNKNOWN" then return end
    local key=tostring(G.clean(name))
    if key=="" or known[key]==line then return end
    known[key]=line
    local p=WarpUISettings.people
    if type(p)~="table" or type(p.list)~="table" or (p.count or 0)>=800 then p={count=0,list={}};WarpUISettings.people=p end
    if not key:find("^%a+$") then return end
    if not p.list[key] then p.count=p.count+1 end
    p.list[key]=line
end
F.learn=learn
local function each(read,field,convert)
    if type(read)~="function" then return end
    local ok,list=pcall(read)
    if ok and type(list)=="table" then for _,u in pairs(list) do if type(u)=="table" then learn(u.name,convert and convert(u[field]) or not convert and u[field] or nil) end end end
end
local function scan()
    local now=G.frameTime or 0
    if scanned and now-scanned<10 then return end
    scanned=now
    local me=GameData.Player
    if me.career then learn(me.name,me.career.line) end
    if PartyUtils then
        each(PartyUtils.GetPartyData,"careerLine")
        local ok,wb=pcall(PartyUtils.GetWarbandData)
        for _,p in ipairs(ok and type(wb)=="table" and wb or {}) do each(function() return p.players end,"careerLine") end
    end
    if G.inScenario() then each(GameData.GetScenarioPlayerGroups,"careerId",G.careerFromId) end
    -- Long lists, so read them rarely.
    if not rolls or now-rolls>=120 then
        rolls=now
        each(GetGuildMemberData,"careerID",G.careerFromId)
        local ok,list=pcall(GetGuildMemberData or function() end)
        if ok and type(list)=="table" and next(list) then
            F.guild={}
            for _,u in pairs(list) do if type(u)=="table" and u.name then F.guild[tostring(G.clean(u.name))]=true end end
        end
        each(GetFriendsList,"careerID",G.careerFromId)
    end
end
local function classOf(name,cacheOnly)
    local key=tostring(G.clean(name))
    local saved=WarpUISettings.people
    local line=known[key] or saved and saved.list and saved.list[key]
    if not line and not cacheOnly then scan();line=known[key] end
    return line and G.styles.style(line) or nil
end
F.scan=scan
F.class=function(name) return classOf(name,true) end
F.guild={}
function F.seen(unit)
    if unit~="selffriendlytarget" and unit~="selfhostiletarget" and unit~="mouseovertarget" then return end
    G.readTargets()
    local kind,t=TargetInfo:UnitType(unit),SystemData.TargetObjectType
    if kind==t.ALLY_PLAYER or kind==t.ENEMY_PLAYER then learn(TargetInfo:UnitName(unit),TargetInfo:UnitCareer(unit)) end
end

-- Your channel color. Very dark ones are lifted until they can be read.
local function tone(id)
    local c=ChatSettings and ChatSettings.ChannelColors and ChatSettings.ChannelColors[id]
    if not c then return G.muted end
    local r,g,b=c.r,c.g,c.b
    local light=.3*r+.59*g+.11*b
    -- A dark color with no real hue is only background noise. Make it gray.
    if light<130 and math.max(r,g,b)-math.min(r,g,b)<70 then return quiet end
    local k=light<100 and (150-light)/(255-light) or 0
    return {math.floor(r+(255-r)*k),math.floor(g+(255-g)*k),math.floor(b+(255-b)*k)}
end
F.tone=tone
local function talk(id)
    local c=ChatSettings and ChatSettings.Channels and ChatSettings.Channels[id]
    return c and c.serverCmd~=nil and c.isOn and true or false
end
-- Split a line into channel tag, speaker and message. Anything that does not
-- look like speech comes back whole and is shown as the game wrote it.
local function speech(raw,id)
    local before,who,rest=raw:match(L"^([^<]-)<LINK data=\"PLAYER:([^\"]+)\"[^>]*>(.*)$")
    if who then
        local middle,body=rest:match(L"^%]?([^:<]-):%s*(.+)$")
        if body and wstring.len(middle)<=14 then return before:match(L"%[([^%]]+)%]"),who,body end
        return
    end
    if not talk(id) then return end
    local tag,name,body=raw:match(L"^%[([^%]]+)%]%s*%[([^%]]+)%][^:<]-:%s*(.+)$")
    if body then return tag,name,body end
    local middle
    name,middle,body=raw:match(L"^%[([^%]]+)%]([^:<%[]-):%s*(.+)$")
    if body and wstring.len(middle)<=14 then return nil,name,body end
end
F.speech=speech
local function link(data,text,c) return CreateHyperLink and towstring(CreateHyperLink(data,text,{c[1],c[2],c[3]},{})) or text end
local function entry(log,id,time,raw)
    return {id=id,time=time,raw=raw,count=1,log=log}
end

-- The client draws a font once at its own size and then stretches it by the UI
-- scale. Rows run at scale 1 instead and do their own sizing in real pixels,
-- so letters and shadows are shown exactly as they were drawn.
local soft,fonts={12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,28,30,32,36,40},{}
local function nearest(size)
    local best=soft[1]
    for _,s in ipairs(soft) do if math.abs(s-size)<math.abs(best-size) then best=s end end
    return best
end
local function sharp(w,db) return db.sharp and G.profile().font==1 and WindowGetScale(w) or nil end
local function px(v,k) return k and math.floor(v*k+.5) or v end
-- Where the text of a message starts, for the typing line to match.
function F.column(db) return db.look=="margin" and math.floor(db.size*4.4+.5)+10 or 11 end
function F.font(size)
    if G.profile().font~=1 then return "font_chat_text_bold" end
    return "G7Soft"..nearest(size+(G.profile().textSize or 0))
end
-- Chat text has a soft shadow instead of the outline used on the HUD.
local function write(w,value,size,c,k)
    if G.profile().font~=1 then G.text(w,value,size,c);fonts[w]=nil;return end
    local best=nearest((size+(G.profile().textSize or 0))*(k or 1))
    if fonts[w]~=best then
        LabelSetFont(w,"G7Soft"..best,k and math.floor(best*1.28+.5) or WindowUtils.FONT_DEFAULT_TEXT_LINESPACING)
        fonts[w]=best
    end
    LabelSetTextColor(w,c[1],c[2],c[3])
    LabelSetText(w,value)
end
-- Shorter wording for the line that floods chat in big fights.
local function brief(raw)
    local who=raw:match(L"^You are not eligible for loot on (.-) because you are too far away")
    return who and L"Too far away for loot on "..who or raw
end
-- Short names for the lines nobody says. The client's own are too long for the
-- side column. Anything not listed keeps the client's name.
local short={LOOT="Loot",LOOT_COIN="Coin",LOOT_ROLL="Roll",RVR="RvR",CITY_ANNOUNCE="City",KILLS_DEATH_YOURS="Kill",KILLS_DEATH_OTHER="Kill",
    RVR_KILLS_ORDER="Kill",RVR_KILLS_DESTRUCTION="Kill",ZONE_AREA="Zone",QUEST="Quest",TRADE="Trade",CRAFTING="Craft",USER_ERROR="Error",
    ABILITY_ERROR="Error",MISC="Info",EXP="XP",RENOWN="Renown",INFL="Influence",TOK="Tome",MONSTER_SAY="NPC",MONSTER_EMOTE="NPC",EMOTE="Emote",
    COMBAT_DEFAULT="Combat",OTHER_HITS="Combat",YOUR_HITS="Hit",YOUR_HEALS="Heal",YOUR_DMG_FROM_PC="Damage",YOUR_DMG_FROM_NPC="Damage",PET_DMG="Pet",PET_HITS="Pet"}
local names
local function channel(e)
    if e.tag then return e.tag end
    if not names then
        names={}
        for k,v in pairs(short) do local id=SystemData.ChatLogFilters and SystemData.ChatLogFilters[k];if id then names[id]=towstring(v) end end
        for _,id in pairs(SystemData.SystemLogFilters or {}) do if type(id)=="number" and not names[id] then names[id]=L"System" end end
    end
    if e.raw and not e.who and wstring.find(e.raw,L"^%S+ rolls? an? %d+") then return L"Roll" end
    local c=ChatSettings and ChatSettings.Channels and ChatSettings.Channels[e.id]
    return not e.who and names[e.id] or c and c.name or L""
end
F.channel=channel
-- One row: an edge line or a channel name, then the text. Returns its height.
local function fill(row,e,width,db,stamp,k)
    if k and WindowGetScale(row)~=1 then WindowSetScale(row,1) end
    if e.raw and not e.read then e.tag,e.who,e.body=speech(e.raw,e.id);e.read=true end
    local c=tone(e.id)
    -- White notices step back so they do not read as someone talking.
    if not e.who and math.max(c[1],c[2],c[3])-math.min(c[1],c[2],c[3])<40 then c=quiet end
    local side=db.look=="margin"
    local size=db.size
    width=px(width,k)
    local column=side and px(math.floor(db.size*4.4+.5),k) or 0
    local x=side and column+px(10,k) or px(11,k)
    local text=e.body or brief(e.raw)
    local start=x
    local career
    if e.who and (db.classes or db.classIcons) then
        career=classOf(e.who)
    elseif db.classIcons and e.raw and e.log~="Combat" then
        -- Known names in roll/loot notices. Leave the original text and links intact.
        local who=e.raw:match(L"^(%S+) rolls? an? %d+") or e.raw:match(L"^(%S+) receives? ")
        if who then career=classOf(who,true) end
    end
    local badge=db.classIcons and career and career.diamond
    local sideLen=px(size+2,k)
    if badge and badge~="G5PUNKNOWN" and width-x>=sideLen+px(5,k)+60 then
        G.box(row,"Career",x,px(1,k),sideLen,sideLen)
        G.image(row.."Career",badge,128)
        WindowSetShowing(row.."Career",true)
        x=x+sideLen+px(5,k)
    else
        WindowSetShowing(row.."Career",false)
    end
    if e.who then
        -- Name and message never share a color, so the speaker stands out.
        local tint=db.classes and career or db.ink=="white" and c or white
        text=link(L"PLAYER:"..e.who,G.clean(e.who),tint)..L"   "..text
    end
    if stamp and e.time then text=link(L"0",towstring(e.time),G.muted)..L" "..text end
    if e.count>1 then text=text..L"  "..link(L"0",towstring("x"..e.count),G.gold) end
    local label=row.."Text"
    local wide=math.max(60,width-x)
    G.box(row,"Text",x,0,wide,900)
    write(label,text,size,e.who and db.ink=="white" and white or c,k)
    local long,high=0,0
    if LabelGetTextDimensions then long,high=LabelGetTextDimensions(label) end
    long=G.clamp(long or 0,40,wide)
    high=math.max(px(size+4,k),math.ceil(high or 0)+1)
    WindowSetDimensions(label,wide,high)
    WindowSetDimensions(row,width,high)
    -- A soft dark bar behind the channel name and the words.
    local from=side and 0 or start
    WindowSetShowing(row.."Haze",db.haze>0 and db.shape=="line")
    G.box(row,"Haze",from-px(22,k),-px(9,k),x-from+long+px(48,k),high+px(18,k))
    WindowSetShowing(row.."Tag",side)
    WindowSetShowing(row.."Line",not side)
    if side then
        G.box(row,"Tag",0,px(2,k),column,px(size+6,k))
        write(row.."Tag",channel(e),math.max(14,size-3),c,k)
    else
        G.box(row,"Line",0,px(2,k),G.line(row,(e.who and 2.4 or 1.6)*(k or 1)),high-px(4,k))
        WindowSetTintColor(row.."Line",c[1],c[2],c[3])
    end
    return high,x+long
end
local function paint(r,a)
    if r.alpha==a then return end
    r.alpha=a
    WindowSetAlpha(r.window.."Career",a)
    WindowSetFontAlpha(r.window.."Text",a);WindowSetFontAlpha(r.window.."Tag",a)
    WindowSetAlpha(r.window.."Line",a);WindowSetAlpha(r.window.."Haze",a*F.db.haze/100)
    if r.shown~=(a>0) then r.shown=a>0;WindowSetShowing(r.window,r.shown) end
end
-- Rows hang from the one below, so a new line moves two anchors, not all rows.
local function trim(f)
    local used=0
    for i,r in ipairs(f.rows) do
        used=used+r.high+(i>1 and px(F.db.space,f.k) or 0)
        r.over=used>px(f.height,f.k)
        if r.over then paint(r,0) end
    end
end
local function clear(f)
    for _,r in ipairs(f.rows) do paint(r,0);f.spare[#f.spare+1]=r end
    f.rows={}
end
local function hang(f,e,db)
    local r
    if #f.rows>=f.limit then r=table.remove(f.rows)
    elseif #f.spare>0 then r=table.remove(f.spare)
    else
        f.made=f.made+1
        r={window=f.window.."Row"..f.made}
        G.create(r.window,"G7ChatRow",f.window,true)
    end
    local top=f.rows[1]
    r.e,r.born,r.over=e,G.frameTime or 0,false
    r.high,r.long=fill(r.window,e,f.width,db,f.stamp,f.k)
    G.anchor(r.window,"bottomleft",f.window,"bottomleft",0,0)
    if top then G.anchor(top.window,"topleft",r.window,"bottomleft",0,-px(db.space,f.k)) end
    table.insert(f.rows,1,r)
    r.alpha,r.shown=nil,nil
    paint(r,1)
end
-- Add to the list, or count up the last entry when the same line repeats.
local function keep(f,e,db)
    local last=f.list[#f.list]
    if last and db.fold and last.id==e.id and last.raw==e.raw then
        last.count,last.time=last.count+e.count,e.time
        return true
    end
    f.list[#f.list+1]=e
    if #f.list>KEEP then table.remove(f.list,1) end
end
local function add(f,e,db)
    local same=keep(f,e,db)
    if f.back>0 then
        -- Reading history. Hold the view still while new lines arrive.
        if not same then f.back=math.min(f.back+1,#f.list-1) end
        return
    end
    local top=f.rows[1]
    if same and top then
        top.born=G.frameTime or 0
        top.high,top.long=fill(top.window,top.e,f.width,db,f.stamp,f.k)
        top.alpha=nil;paint(top,1)
    else hang(f,e,db) end
    trim(f)
end
-- Redraw the rows for the current scroll position.
local function view(f,db)
    clear(f)
    local last=#f.list-f.back
    for i=math.max(1,last-f.limit+1),last do hang(f,f.list[i],db) end
    trim(f)
end
-- One fixed shadow per chat viewport. Sharp rows use physical pixels,
-- but the shadow lives in the feed's own units. Only opacity follows text.
local function shade(f,db)
    local w=f.window.."Shade"
    local a=0
    if db.haze>0 and db.shape=="block" then
        for _,r in ipairs(f.rows) do
            if r.over then break end
            if r.shown and (r.alpha or 0)>a then a=r.alpha end
            if a==1 then break end
        end
    end
    if a<=0 then
        if f.lit then
            WindowSetAlpha(w,0)
            WindowSetShowing(w,false)
            f.lit=nil
        end
        return
    end
    if not DoesWindowExist(w) then
        G.create(w,"G7ChatShade",f.window)
        G.anchor(w,"bottomleft",f.window,"bottomleft",-12,34)
        f.sw,f.sh,f.lit=nil,nil,nil
    end
    if f.width~=f.sw or f.height~=f.sh then
        WindowSetDimensions(w,f.width+44,f.height+68)
        f.sw,f.sh=f.width,f.height
    end
    a=a*db.haze/100
    if f.lit~=a then
        WindowSetAlpha(w,a)
        if not f.lit then WindowSetShowing(w,true) end
        f.lit=a
    end
end
-- Fill the list from the client's logs.
local function load(f,db,depth)
    local found,want={},depth>LOOK and KEEP or f.limit*2
    for order,log in ipairs(LOGS) do
        local n=TextLogGetNumEntries(log) or 0
        local got,read=0,0
        -- Status lines for addons share the chat log. They must not use up the
        -- search, or an evening in RvR would leave nothing to scroll back to.
        local wire=SystemData.ChatLogFilters and SystemData.ChatLogFilters.CHANNEL_9
        for i=n-1,math.max(0,n-depth*6),-1 do
            local time,id,raw=TextLogGetEntry(log,i)
            if id~=wire or id==nil then read=read+1 end
            if read>depth then break end
            if raw and f.filters[id] then
                got=got+1
                found[#found+1]={at=tostring(time),order=order,i=i,e=entry(log,id,time,raw)}
                if got>=want then break end
            end
        end
    end
    table.sort(found,function(a,b)
        if a.at~=b.at then return a.at<b.at end
        if a.order~=b.order then return a.order<b.order end
        return a.i<b.i
    end)
    f.list,f.pending,f.deep={},{},depth>LOOK
    for i=math.max(1,#found-want+1),#found do keep(f,found[i].e,db) end
end
local function rebuild(f,db)
    f.back=0
    load(f,db,LOOK)
    view(f,db)
    shade(f,db)
end
-- A new entry in one of the client's logs. In a big fight the combat log runs
-- hot, so ask the filters first and read only what the open tab shows.
local function arrived(log,updateType,id)
    if updateType~=SystemData.TextLogUpdate.ADDED then return end
    local e
    local notices=G.modules.Notifications
    if notices and notices.active and log~="Combat" and (id==nil or notices.filters[id]) then
        local time,kind,raw=TextLogGetEntry(log,(TextLogGetNumEntries(log) or 0)-1)
        if raw then
            e={kind,time,raw}
            if notices.filters[kind] then G.call(notices,"Log",kind,raw) end
        end
    end
    if not F.chatListening then return end
    for _,f in pairs(F.feeds) do
        if f.ready and (id==nil or f.filters[id]) then
            if not e then
                local time,kind,raw=TextLogGetEntry(log,(TextLogGetNumEntries(log) or 0)-1)
                if not raw then return end
                e={kind,time,raw}
            end
            if f.filters[e[1]] then
                local p=f.pending
                local last=p[#p]
                if last and last.id==e[1] and last.raw==e[3] and F.db.fold then last.count,last.time=last.count+1,e[2]
                else
                    if #p>=f.limit then table.remove(p,1) end
                    p[#p+1]={id=e[1],time=e[2],raw=e[3],count=1,log=log}
                end
            end
        end
    end
end
local function guard(fn,...)
    local ok,err=pcall(fn,...)
    if ok or F.off then return end
    -- Chat must never go missing. Hand it back to the game's own log.
    F.off=true
    G.log("Chat feed stopped, using the game's own chat.  "..tostring(err))
    F.stop()
end
function G.chatLogChat(...) guard(arrived,"Chat",...) end
function G.chatLogCombat(...) guard(arrived,"Combat",...) end
function G.chatLogSystem(...) guard(arrived,"System",...) end
local function listen(on)
    F.chatListening=on
    on=on or F.noticeListening or false
    if F.listening==on or not TextLogGetUpdateEventId then return end
    F.listening=on
    for _,log in ipairs(LOGS) do
        if on then RegisterEventHandler(TextLogGetUpdateEventId(log),"WarpUI.chatLog"..log)
        else UnregisterEventHandler(TextLogGetUpdateEventId(log),"WarpUI.chatLog"..log) end
    end
end

function F.notices(on)
    F.noticeListening=on
    listen(F.chatListening or false)
end
local function native(f,on)
    if f.log and DoesWindowExist(f.log) and WindowGetShowing(f.log)~=on then WindowSetShowing(f.log,on) end
end
local function scroll(f,by)
    local db=F.db
    if by>0 and not f.deep then load(f,db,DEEP) end
    local to=G.clamp(f.back+by,0,math.max(0,#f.list-1))
    f.away=0
    if to==f.back and by<0 then return end
    f.back=to
    view(f,db)
end
local function reveal(f,db)
    local now=G.frameTime or 0
    for _,r in ipairs(f.rows) do if not r.over then r.born=now;paint(r,1) end end
end
local function pass(m,i,g,mouse,dt,audit,up)
    up=up and true or false
    local item=g.Tabs[g.activeTab]
    local t=item and EA_ChatTabManager.Tabs[item.tabManagerId]
    local saved=EA_ChatWindow and EA_ChatWindow.Settings and EA_ChatWindow.Settings.WindowGroups
    saved=saved and saved[i] and saved[i].Tabs and saved[i].Tabs[g.activeTab]
    if not (t and t.name and saved and saved.Filters and DoesWindowExist(t.name.."TextLog")) then return end
    local f,db=F.feeds[i],m.db
    local log=t.name.."TextLog"
    if not f or not DoesWindowExist(f.window) then
        -- A fresh name each time: label fonts are remembered by window name.
        F.serial=(F.serial or 0)+1
        f={window="G7Chat"..F.serial,rows={},spare={},pending={},list={},made=0,back=0,away=0}
        G.create(f.window,"G7ChatFeed",g.name,true)
        G.anchor(f.window,"topleft",g.name.."Foreground","topleft",0,0)
        WindowAddAnchor(f.window,"bottomright",g.name.."Foreground","bottomright",-5,0)
        WindowSetShowing(f.window,true)
        F.feeds[i]=f
    end
    if f.log~=log then
        native(f,false)
        f.log,f.fresh=log,true
        native(f,false)
    end
    if audit or f.fresh or not f.width then
        -- Measure the feed, not the tab: a tab that was never shown reports a
        -- size of its own, and the text would wrap twice on every switch.
        local w,h=WindowGetDimensions(f.window)
        if not w or w<60 or h<20 or w==400 and h==200 then w,h=WindowGetDimensions(g.name) end
        local open=DoesWindowExist("ChatFiltersWindow") and WindowGetShowing("ChatFiltersWindow") or DoesWindowExist("ChatOptionsWindow") and WindowGetShowing("ChatOptionsWindow") or false
        local stamp=item.showTimestamp and true or false
        local k=sharp(f.window,db)
        -- Moving or resizing chat makes the client rescale everything in it.
        local moved=f.k~=k or k and f.rows[1] and WindowGetScale(f.rows[1].window)~=1
        if moved and f.k and not k then for _,s in ipairs({f.rows,f.spare}) do for _,r in ipairs(s) do WindowSetScale(r.window,WindowGetScale(f.window)) end end end
        f.k=k
        if moved or f.fresh or f.width~=w or f.height~=h or f.stamp~=stamp or (f.menu and not open) then
            f.width,f.height,f.stamp,f.filters=w,h,stamp,saved.Filters
            f.limit=G.clamp(math.ceil(h/(db.size+4+db.space))+1,3,24)
            f.ready,f.fresh=true,nil
            rebuild(f,db)
        end
        f.menu,f.filters=open,saved.Filters
    end
    native(f,false)
    if #f.pending>0 then
        local list=f.pending
        f.pending={}
        for _,p in ipairs(list) do
            local e=entry(p.log,p.id,p.time,p.raw)
            e.count=p.count
            add(f,e,db)
        end
    end
    if f.back>0 then
        f.away=mouse:find("^"..f.window) and 0 or f.away+dt
        if f.away>=AWAY then f.back=0;view(f,db) end
        shade(f,db)
        return
    end
    if up~=f.up then f.up=up;if up then reveal(f,db) end end
    if db.detail and not up then
        local now=G.frameTime or 0
        for _,r in ipairs(f.rows) do
            if not r.over and r.alpha~=0 then
                local age=now-r.born-db.fade
                if age>0 then paint(r,math.max(0,1-math.floor(age*10)/12)) end
            end
        end
    end
    shade(f,db)
end
function F.tick(m,i,g,mouse,dt,audit,up)
    if F.off or m.db.look=="game" then return end
    guard(pass,m,i,g,mouse,dt,audit,up)
end
-- A tab was just clicked. Swap in the same frame, before the game's log is seen.
function F.swap(m)
    if F.off or m.db.look=="game" then return end
    for i,g in ipairs(EA_ChatWindowGroups or {}) do
        local f=F.feeds[i]
        if f and g.used and g.Tabs then pcall(pass,m,i,g,"",0,false,f.up) end
    end
end
function F.start(m)
    F.off,F.db=nil,m.db
    listen(m.db.look~="game")
end
function F.stop()
    listen(false)
    for i,f in pairs(F.feeds) do
        if DoesWindowExist(f.window) then DestroyWindow(f.window) end
        native(f,true)
    end
    F.feeds={}
end
-- Sample lines for the settings preview.
function F.sample(w,db)
    local ids=SystemData.ChatLogFilters or {}
    local c=GameData.CareerLine
    for name,line in pairs({Kessa=c.BRIGHT_WIZARD,Darla=c.ARCHMAGE}) do known[name]=known[name] or line end
    local list={{id=ids.ADVICE,tag=L"Advice",who=L"Kessa",body=L"keep your renown high"},{id=ids.LOOT,raw=L"Too far away for loot.",count=4},{id=ids.GROUP,tag=L"Party",who=L"Darla",body=L"two groups north"}}
    local y=28
    for i,e in ipairs(list) do
        local row=w.."Row"..i
        e.count=e.count or 1
        if not DoesWindowExist(row) then G.create(row,"G7ChatRow",w) end
        local high=fill(row,e,430,db)
        G.anchor(row,"topleft",w,"topleft",6,y)
        WindowSetAlpha(row.."Haze",db.haze/100)
        G.show(row.."Haze",db.haze>0)
        y=y+high+math.min(8,db.space)
        WindowSetShowing(row,db.look~="game")
    end
end
local function hovered()
    local name=SystemData.ActiveWindow.name
    local base=name:match("^G7Chat%d+")
    if not base then return end
    for _,f in pairs(F.feeds) do if f.window==base then
        for _,r in ipairs(f.rows) do if r.window.."Text"==name then return f,r end end
        return f
    end end
end
function G.chatWheel(x,y,delta)
    local f=hovered()
    if f and f.ready and delta and delta~=0 then guard(scroll,f,delta>0 and 3 or -3) end
end
function G.chatOver()
    local _,r=hovered()
    if not r or F.db.look~="edge" then return end
    G.tip(r.window,{{channel(r.e),tone(r.e.id)},{r.e.time or L"",G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_RIGHT)
end
function G.chatOut() G.untip() end
function G.chatLink(...) if EA_ChatWindow then EA_ChatWindow.OnHyperLinkLButtonUp(...) end end
function G.chatLinkMenu(...) if EA_ChatWindow then EA_ChatWindow.OnHyperLinkRButtonUp(...) end end

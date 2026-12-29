-- The settings window. The menu lists the plain topics. A topic shows its
-- parts with a switch each, and the few settings people really change. The
-- full list for one part is behind its Settings button.
local G=WarpUI
local panel="G5Panel"
local rowsPerPage,tabsMax,sideRows=8,5,14
local visible,view,confirm=false,nil,false
local tab,page,cur=1,1,nil
local whole
local query,hits,flash="",nil,nil
local undo={}
local dark,quiet,green,faint={26,31,39},{146,158,175},{105,214,174},{82,91,104}
local ink,off={222,228,236},{58,66,80}
local function txt(id,s,size,c) G.text(panel..id,s,size or 16,c) end
local function tint(name,c) WindowSetTintColor(name,c[1],c[2],c[3]) end
local function show(id,on) WindowSetShowing(panel..id,on and true or false) end
local function button(id,s,c,bg)
    txt(id.."Label",s,16,c)
    tint(panel..id.."Bg",bg or dark)
end
-- part: one module with a switch. same: one setting for several modules.
-- act: a button.
local function part(key,about) return {kind="part",key=key,about=about,group="On and off"} end
local function same(label,key,...) return {kind="same",key=key,label=label,mods={...},group="Settings"} end
local function text(...) local o=same(...);o.group="Text";return o end
-- A page about one part has its switch on top of the settings.
local function onoff(...) local o=part(...);o.group="Settings";return o end
local function look(...) local o=same(...);o.group="Look";return o end
local function sized(...) local o=same(...);o.group="Sizes";return o end
local function act(label,about,word,run,sure) return {kind="act",label=label,about=about,word=word,run=run,sure=sure,group="Settings"} end
local home={key="Home",title="Home",icon="G7Gear",description="Start here. These apply to everything.",pseudo=true,options={
    G.step("scale","Size of everything","Look",60,160,5,100,"%"),G.step("textSize","Text size","Look",-4,8,1,0," pt"),
    G.choice("font","Font","Look",1,{1,"WarpUI"},{2,"Game"}),G.color("accent","Accent color","Look",7),
    G.flag("calm","Hide when nothing happens","Look",false),
    G.choice("slot","Saved setup","Look",1,{1,"Main"},{2,"Group"},{3,"RvR"}),
    G.flag("stock","Show the game's own frames too","Look",false),G.flag("every","Show every setting","Look",false)}}
local function word(m) return function() local x=G.modules[m];return x and x.active and "Test" or nil end end
local function try(m) return function() local x=G.modules[m];if x and x.active then G.call(x,"Try") end end end
local topics={home,
    {title="Style",icon="CustomizeInterface",description="How health frames, nameplates and the cast bar look. Nothing moves when you switch.",options={
        look("Style","style","Look"),look("Health color","health","Look"),look("Health color","colorMode","Player","Friendly","Hostile","Party","Warband","Scenario"),look("My color","color","Player","Friendly","Hostile","Party","Warband","Scenario"),
        look("Border color","border","Look"),look("In the ring","face","Look"),look("Action point color","powerColor","Look"),look("Action point color","apColor","Player"),
        look("Level badge","level","Look"),look("Morale orb","morale","Look"),look("Level and class under the bar","line","Look"),look("Level and class under the bar","detail","Player","Friendly","Hostile"),
        sized("Class icon size","ring","Look"),sized("Class icon size","badge","Player","Friendly","Hostile"),
        sized("Your frame and targets: width","cW","Player","Friendly","Hostile"),sized("Your frame and targets: width","barW","Player","Friendly","Hostile"),
        sized("Your frame and targets: height","cH","Player","Friendly","Hostile"),sized("Your frame and targets: height","barH","Player","Friendly","Hostile"),
        sized("Action point bar height","power","Look"),sized("Action point bar height","apH","Player"),
        sized("Nameplates: width","cW","Plates"),sized("Nameplates: width","barW","Plates"),sized("Nameplates: height","cH","Plates"),sized("Nameplates: height","barH","Plates"),
        sized("Group: width","slotW","Party","Warband","Scenario"),sized("Group: height","cH","Party","Warband","Scenario"),sized("Group: height","barH","Party","Warband","Scenario"),
        text("Your health number","hpText","Player"),text("Your action point number","apText","Player"),text("Target health number","hpText","Friendly","Hostile"),
        text("Group health number","hpText","Party","Warband","Scenario"),text("Nameplate health number","detail","Plates"),text("Nameplate number shows","hpText","Plates"),
        text("Numbers at full health","full","Look"),text("Numbers at full health","fullClean","Look"),text("Where the numbers are","place","Look"),
        text("Name size","nameSize","Look"),text("Number size","numSize","Look")}},
    {title="You",icon="Character",description="Your own health, casts and buffs.",options={
        part("Player","Health and action points"),part("Power","Your class mechanic"),part("Cast","What you are casting"),
        part("PlayerBuffs","Buffs and debuffs on you"),part("Control","Stunned, silenced or stuck"),part("Vitals","Small bars under your character"),part("Recap","What killed you"),
        act("Colors, sizes and numbers","All on one page, for every frame","Open Style",function() G.openStyle() end),same("Size of your frame","scale","Player"),same("Size of the class resource","scale","Power"),same("Size of the cast bar","scale","Cast"),
        same("Buff size","size","PlayerBuffs"),same("Buff direction","grow","PlayerBuffs"),same("Which buffs","filter","PlayerBuffs"),same("How many buffs","limit","PlayerBuffs"),
        act("Try the cast bar","Runs for five seconds","Test",function() G.command("testcast") end),act("Try the stun timer","Runs for four seconds",word("Control"),try("Control"))}},
    {title="Targets",icon="Hostile",description="Who you attack and who you help. You can have one of each.",options={
        part("Hostile","The enemy you attack"),part("HostileBuffs","Buffs and debuffs on that enemy"),part("Friendly","The ally you help"),
        part("FriendlyBuffs","Buffs and debuffs on that ally"),part("Mouseover","Whoever you point at"),
        act("Colors, sizes and numbers","All on one page, for every frame","Open Style",function() G.openStyle() end),same("Size of both targets","scale","Friendly","Hostile"),
        same("Buff size","size","FriendlyBuffs","HostileBuffs"),same("Buff direction","grow","FriendlyBuffs","HostileBuffs"),same("Which buffs","filter","FriendlyBuffs","HostileBuffs")}},
    {title="Nameplates",icon="OpenParty",description="Names and health bars above people's heads.",options={
        part("Plates","Your targets and names"),part("Effects","Over your targets and you"),
        act("Colors, sizes and numbers","All on one page, for every frame","Open Style",function() G.openStyle() end),same("Size of the nameplates","scale","Plates"),same("Buffs above your enemy target","hostile","Effects"),same("Buffs above your friendly target","friendly","Effects"),same("Buffs above yourself","personal","Effects"),same("Buff size","size","Effects"),same("Which buffs","filter","Effects"),
        same("Friendly players","ally","Plates"),same("Names over everyone","nameFont","Plates"),
        same("Guild name under the name","guild","Plates"),same("Height above the head","offset","Plates")}},
    {title="Group",icon="Friend",description="Party, warband and scenario groups. Click a member to target them.",options={
        part("Party","Your group of six"),part("Warband","Four groups together"),part("Scenario","Your side in a scenario"),part("Clicks","Cast on them by clicking"),
        act("Colors, sizes and numbers","All on one page, for every frame","Open Style",function() G.openStyle() end),same("Size of all groups","scale","Party","Warband","Scenario"),
        same("Dark background","back","Party","Warband","Scenario"),same("One list in scenarios","join","Scenario"),same("Mark what you can cleanse","cure","Party","Warband","Scenario"),
        act("Click casting","Pick a spell for each mouse button","Set up",function() G.clickBoard() end)}},
    {title="Action bars",icon="Abilities",description="Your abilities, morale and tactics.",options={
        part("Actions","Look of the ability buttons"),part("Morale","Four morale abilities"),part("Tactics","Your tactics and sets"),
        same("Show keys on buttons","keys","Actions","Morale"),same("Size of the keys","keySize","Actions"),same("Red when out of range","range","Actions"),same("Hide empty buttons","empties","Actions"),same("Dragon artwork","art","Actions"),
        act("Key binds","Point at a button, press a key","Start",function() G.keysStart() end),
        act("Drag abilities on the bars","Lock them so you never drag one off",function() return G.slotLocked() and "Unlock" or "Lock" end,function() G.setSlotLock() end)}},
    {title="Bottom bar",icon="Coin",description="The thin bar at the bottom: your ranks, menu buttons, money and the time.",options={
        onoff("Data","The whole bar"),
        same("Career and renown rank","ranks","Data"),same("Percent next to the ranks","percent","Data"),same("Menu buttons","menu","Data"),same("Money","money","Data"),same("Silver and brass","detail","Data"),
        same("Clock","clock","Data"),same("Clock format","hours","Data"),same("Bar height","height","Data"),same("Background","bg","Data"),same("Size","scale","Data")}},
    {title="Tank tools",icon="Lock",description="Guard, assist and protect. Every class can use the assist button.",options={
        part("Link","Line to the ally you guard"),part("Quick","Protect with one click"),
        same("Size of the buttons","scale","Quick"),same("Assist button","assist","Quick"),same("Guard and Link button","link","Quick"),same("Line to your partner","trail","Link"),same("Your class icon on the line","mine","Link"),same("Name of your partner","text","Link"),
        act("Link to your friendly target","The line only, without Guard","Link",function() G.linkTarget() end)}},
    {title="Map and war",icon="G7Flag",description="Where to go: map, keeps, flags and quests.",options={
        part("Map","Minimap with status icons"),part("Front","Keeps and flags of your zone"),part("Quests","What to do next"),
        same("Map width","mapW","Map"),same("Map height","mapH","Map"),same("Battlefield shows","show","Front"),same("Battlefield alerts","alerts","Front"),same("Quests shown","limit","Quests"),same("Quest goals","goals","Quests")}},
    {title="Scenarios",icon="G7Trophy",description="Queue, score and results.",options={
        part("Match","Join or leave when it pops"),part("Score","Score and clock"),part("Board","Everyone's numbers"),
        same("Sound when a match is ready","sound","Match"),same("Size of all three","scale","Match","Score","Board"),same("Show objectives","objectives","Score")}},
    {title="Chat and alerts",icon="G7Horn",description="Messages and announcements.",options={
        part("Chat","Chat without a window"),part("Notifications","Big messages at the top"),part("Hits","Damage and healing numbers"),
        same("Chat style","look","Chat"),same("Chat text size","size","Chat"),same("Shadow behind the text","haze","Chat"),same("Names in class colors","classes","Chat"),same("Chat tabs","tabs","Chat"),same("Loot alerts","loot","Notifications"),same("Out of range and other errors","errors","Notifications"),
        same("Combat text size","size","Hits"),act("Try the combat text","Runs for a few seconds",word("Hits"),try("Hits"))}},
    {title="Windows",icon="BackPack",description="Bags, character, abilities and the game's other windows.",options={
        part("Bags","All bags as one"),part("Sheet","Character and gear"),part("Book","Every ability in one list"),part("Skin","Mail, merchant, guild and more"),
        part("Loot","Need, greed or pass"),part("Tooltips","Dark cards for items"),part("Tweaks","Small fixes and the main menu"),
        same("Bag columns","cols","Bags"),same("Bag slot size","slot","Bags"),same("Junk button at merchants","junk","Bags"),same("Item quality borders","quality","Bags","Sheet"),same("Game window opacity","bg","Skin"),same("Tooltip text size","size","Tooltips")}},
    {key="Help",title="Something wrong?",icon="G7Tip",description="Fixes that are safe to press. Nothing here deletes your setup.",pseudo=true,options={
        act("Bring lost frames back","Moves what is off screen back on it","Fix",function() local n=G.rescue();G.log(n==0 and "Every frame is on your screen." or (n==1 and "One frame is back." or n.." frames are back.")) end),
        act("Put every frame back in place","Positions and sizes only","Put back",function() G.homeAll() end,true),
        act("Restart "..G.brand,"Reloads the interface","Restart",function() if InterfaceCore.ReloadUI then InterfaceCore.ReloadUI() end end),
        act("All settings back to standard",function() return G.profile().beforeFresh and "Your old settings are kept" or "Undo stays here" end,function() return G.profile().beforeFresh and "Undo" or "Standard" end,function() G.fresh() end,true),
        act("Compare with the game's look",function() return G.resting() and G.brand.." is resting" or "Switches "..G.brand.." off for a moment" end,function() return G.resting() and "Back on" or "Switch off" end,function() G.rest() end),
        act("Problems found",function() return G.problems()[1] or "None" end,function() return G.problems()[1] and "Show all" or nil end,function() for _,p in ipairs(G.problems()) do G.log(p) end end)}}}
-- What stays out of the way. These work well as they are, so they show up only
-- with "Show every setting", through the search, or once you changed them.
local function set(s) local t={};for k in s:gmatch("%S+") do t[k]=true end return t end
local buffs=set("scale line gap untimed tips")
local team=set("nameColor bg target burst star tips groups groupGap")
local fine={Home=set("stock slot"),Player=set("apColor apH bg nameColor"),Vitals=set("apH apColor quiet"),Power=set("text quiet warn"),
    Friendly=set("nameColor bg menu"),Hostile=set("nameColor bg mark"),
    Plates=set("nameColor bg friendly hostile foes gameBars lookup showSelf title edges mark lift"),
    Effects=set("scale line gap wide selfLimit untimed"),PlayerBuffs=buffs,FriendlyBuffs=buffs,HostileBuffs=buffs,Cast=set("timeText drain"),
    Party=team,Warband=team,Scenario=team,Score=set("name clock"),Match=set("bar"),Board=set("rowH best"),Book=set("bg dot"),Sheet=set("edge lock"),
    Link=set("thick icon drop out inn"),Actions=set("inset countSize timerSize detail"),Morale=set("scale gap barH ready charge empty"),Tactics=set("scale gap quiet empty sets"),
    Data=set("detail percent"),Map=set("shadow frontIcon queueIcon mailIcon rallyIcon panelIcon"),Chat=set("sharp shape space fold"),
    Bags=set("scale gap free money search sale edge"),Mouseover=set("cardW percent objects line"),Tooltips=set("match"),Quests=set("gap byType empty goalSize"),
    Notifications=set("limit exclusive shadow"),Recap=set("span rows"),Loot=set("gap names shade fit all"),Front=set("quiet bg"),Quick=set("notes"),Hits=set("scale pet life min lift merge"),
    Skin=set("corners buttons"),Tweaks=set("map loot")}
-- A setting that has no effect right now is not shown at all.
local function is(k,v) return function(d) return d[k]==v end end
local function on(k) return function(d) return d[k]~=false and d[k]~=0 end end
local classic=G.classic.on
local function whenClean() return not classic() end
local needs={
    any={color=function(d) return d.colorMode==nil or d.colorMode=="custom" end,cW=classic,cH=classic},
    Look={border=classic,full=classic,fullClean=whenClean,health=classic,face=classic,ring=classic,power=classic,powerColor=function(d) return classic() and d.power>0 end,level=classic,morale=classic,line=classic},
    Friendly={},Hostile={mark=whenClean},
    Power={size=is("style","emblem"),barW=is("style","slim"),barH=is("style","slim")},Vitals={apColor=on("apH")},Player={apH=whenClean,apColor=function(d) return whenClean() and d.apH>0 end},
    Plates={hpText=on("detail"),mark=whenClean,lift=on("hover"),lookup=on("guild")},Cast={timeText=on("detail"),barH=whenClean},Data={percent=on("ranks"),detail=on("money"),hours=on("clock")},
    Party={bg=on("back")},Warband={bg=on("back")},Scenario={bg=on("back")},Chat={fade=on("detail"),shape=on("haze")},
    Bags={edge=on("quality")},Sheet={edge=on("quality")},Link={thick=function(d) return d.trail~="off" end},Quests={goalSize=on("goals")},
    Mouseover={percent=on("bar")},Loot={fit=on("names")}}
-- Classic brings its own colors and sizes. Settings it does not use step aside.
for _,k in ipairs({"Player","Friendly","Hostile","Plates","Party","Warband","Scenario"}) do
    for _,o in ipairs({"barW","barH","colorMode","color","bg"}) do
        local more=needs[k][o] or needs.any[o]
        needs[k][o]=function(d) return whenClean() and (not more or more(d)) end
    end
end
for _,k in ipairs({"Player","Friendly","Hostile","Plates"}) do needs[k].badge=whenClean end
for _,k in ipairs({"Player","Friendly","Hostile"}) do needs[k].detail=whenClean end
for _,k in ipairs({"Party","Warband","Scenario"}) do needs[k].back=whenClean end
-- While the scenario groups hang under your party, the party decides the look.
for _,k in ipairs({"scale","slotW","barH","cH","badge","gap","hpText","nameColor","colorMode","color","back","bg","farAlpha"}) do
    local more=needs.Scenario[k] or needs.any[k]
    needs.Scenario[k]=function(d) return not (d.join and G.modules.Party and G.modules.Party.active) and (not more or more(d)) end
end
local function applies(m,o)
    if not o.key or not m or not m.db then return true end
    local rule=needs[m.key] and needs[m.key][o.key] or needs.any[o.key]
    return not rule or rule(m.db)
end
G.optionApplies=applies
local topicOf={}
topicOf.Look=topics[2]
for _,t in ipairs(topics) do
    t.topic=true
    for _,o in ipairs(t.options) do if o.kind=="part" then topicOf[o.key]=t end end
end
local help=topics[#topics]
local function using(m) return m.active or m.failure~=nil or m.waiting==true end
-- Shared settings copy their range and choices from the first module.
local function ready(t)
    if t.ready then return end
    t.ready=true
    local out={}
    for _,o in ipairs(t.options) do
        if o.kind=="part" then if G.modules[o.key] then o.label=G.modules[o.key].title;out[#out+1]=o end
        elseif o.kind=="same" then
            local list,def={},nil
            for _,k in ipairs(o.mods) do
                local m=G.modules[k]
                for _,x in ipairs(m and m.options or {}) do if x.key==o.key then list[#list+1]=m;def=def or x end end
            end
            if def then
                local n={}
                for k,v in pairs(def) do n[k]=v end
                n.label,n.group,n.mods=o.label,o.group,list
                out[#out+1]=n
            end
        else out[#out+1]=o end
    end
    -- Modules from other addons get a place too.
    if t.title=="Windows" then for _,m in ipairs(G.list) do if not topicOf[m.key] then topicOf[m.key]=t;out[#out+1]={kind="part",key=m.key,label=m.title,about=m.description,group="On and off"} end end end
    t.options=out
    t.tabs={}
    local seen={}
    for _,o in ipairs(out) do if not seen[o.group] then seen[o.group]=true;t.tabs[#t.tabs+1]=o.group end end
end
function G.topics() for _,t in ipairs(topics) do ready(t) end return topics end
local function indexOf(m) for i,x in ipairs(G.list) do if x==m then return i end end return 0 end
local function choose(m,t,p)
    cur,tab,page,whole=m,t or 1,p or 1,nil
    G.selected=indexOf(m)
end
local function selected()
    if not cur then choose(home) end
    if cur==home then home.db=G.profile();home.db.slot=WarpUISettings.index end
    if cur.topic then ready(cur) end
    return cur
end
function G.current() return selected() end
function G.openStyle() choose(topics[2]);G.redraw() end
local function plainly(m,o)
    if o.kind=="part" or o.kind=="act" or flash==o then return true end
    -- A part that is off has nothing to set. Its settings come back with it.
    if o.mods then for _,x in ipairs(o.mods) do if applies(x,o) and (x.always or x.db and x.db.enabled) then return true end end return false end
    if not applies(m,o) then return false end
    if G.profile().every then return true end
    if not (o.key=="alphaIn" or o.key=="alphaOut" or fine[m.key] and fine[m.key][o.key]) then return true end
    local v,d=m.db[o.key],m.defaults and m.defaults[o.key]
    if d==nil then d=o.default end
    return v~=nil and v~=d
end
local function shown(m)
    local out={}
    for _,o in ipairs(m.options) do if plainly(m,o) then out[#out+1]=o end end
    return out
end
-- Search looks at names, tabs and descriptions of every setting at once.
local function search(text)
    local words={}
    for w in text:lower():gmatch("%S+") do words[#words+1]=w end
    if #words==0 then return end
    local function match(s)
        s=s:lower()
        for _,w in ipairs(words) do if not s:find(w,1,true) then return false end end
        return true
    end
    local mods,first,rest={},{},{}
    for _,t in ipairs(G.topics()) do
        if match(t.title) then mods[#mods+1]={m=t} end
        if t.pseudo or t.options then for _,o in ipairs(t.options) do if (t==home or o.kind=="act") and match(o.label) then first[#first+1]={m=t,o=o} end end end
    end
    for _,m in ipairs(G.list) do
        if match(m.title) then mods[#mods+1]={m=m} end
        for _,o in ipairs(m.options) do
            if match(o.label) then first[#first+1]={m=m,o=o}
            elseif match(m.title.." "..o.group.." "..o.label) then rest[#rest+1]={m=m,o=o} end
        end
    end
    for _,l in ipairs({first,rest}) do for _,x in ipairs(l) do mods[#mods+1]=x end end
    return mods
end
local nav={}
local function build()
    nav={}
    if hits then for i=1,math.min(13,#hits) do nav[i]={hit=hits[i],h=40} end return end
    for _,t in ipairs(topics) do nav[#nav+1]={topic=t,h=42} end
end
function G.navRows() if not visible then build() end return nav end
local function tabNames(m)
    local names,seen,list={},{},shown(m)
    -- Everything that fits on one page is on one page.
    -- Decided when the page opens, or it would change shape under the mouse.
    local one=#list<=rowsPerPage and not m.effectList
    if m==cur then if whole==nil then whole=one end;one=whole end
    if one then return {"All"} end
    for _,o in ipairs(list) do if not seen[o.group] then seen[o.group]=true;names[#names+1]=o.group end end
    if m.effectList then names[#names+1]="Effect list" end
    return names
end
local function owner(m,o) return o.mods and o.mods[1] or m end
local function value(m,o)
    m=owner(m,o)
    local v=m.db[o.key]
    if v==nil then v=o.default end
    return v
end
local function standard(m,o)
    m=owner(m,o)
    local d=m.defaults and m.defaults[o.key]
    if d==nil then d=o.default end
    return d
end
local function effectRows()
    local out,listed={},{}
    for _,s in ipairs(G.seenEffects) do out[#out+1]=s;listed[s.id]=true end
    for id in pairs(G.profile().effects or {}) do
        if not listed[id] then
            local ok,name=pcall(GetAbilityName or function() end,id)
            table.insert(out,1,{id=id,name=ok and name or towstring("Effect "..id)})
        end
    end
    return out
end
local function current(m)
    local names=tabNames(m)
    if tab>#names then tab=1 end
    if names[tab]=="Effect list" then return effectRows(),true,names end
    local out={}
    for _,o in ipairs(shown(m)) do if names[tab]=="All" or o.group==names[tab] then out[#out+1]=o end end
    return out,false,names
end
local peek
local function preview(m)
    if view and DoesWindowExist(view) then WindowSetShowing(view,false) end
    view=nil
    if m==home then return end
    if m.topic then
        m=peek or nil
        if not m then for _,o in ipairs(cur.options) do if o.kind=="part" then m=G.modules[o.key] break end end end
        if not m then m=G.modules.Player end
    end
    local ok,err=pcall(G.create,m.view,m.previewTemplate or m.template,panel.."View")
    if not ok then
        m.failure=tostring(err)
        G.log(m.key.." preview  "..m.failure)
        return
    end
    view=m.view
    if not G.call(m,"Preview",view) then return end
    local w,h=m.width,m.height
    if m.previewTemplate then w,h=WindowGetDimensions(view) end
    WindowSetScale(view,G.baseScale()*math.min(G.scale(m),650/w,114/h)*G.panelScale)
    G.anchor(view,"center",panel.."View","center",0,0)
end
-- An on/off switch: a pill with a knob, and the word beside it.
local function switch(id,on,word,wide)
    show(id.."Track",true);show(id.."Knob",true)
    WindowSetAlpha(panel..id.."Bg",0)
    tint(panel..id.."Track",on and {38,104,84} or off)
    tint(panel..id.."Knob",on and {190,246,224} or {170,180,194})
    G.box(panel..id,"Knob",on and wide-22 or wide-42,wide==130 and 9 or 8,16,16)
    G.box(panel..id,"Label",0,0,wide-54,wide==130 and 34 or 32)
    txt(id.."Label",word or (on and "On" or "Off"),16,on and green or quiet)
end
-- Rough width of a label, for laying out tabs and choices around their words.
local function wide(id,s)
    local w=LabelGetTextDimensions and LabelGetTextDimensions(panel..id) or 0
    return w and w>0 and w or #tostring(s)*9
end
local function say(v) if type(v)=="function" then return v() end return v end
local function drawOption(m,i,o,effects)
    local id="Opt"..i
    show(id,o~=nil)
    if not o then return end
    show(id.."Icon",effects and o.icon~=nil)
    G.anchor(panel..id.."Label","topleft",panel..id,"topleft",effects and 46 or 18,0)
    for _,k in ipairs({"Minus","Value","Plus","Slide","Choice","Pill","Dot","Sub","More","Go"}) do show(id..k,false) end
    for k=1,5 do show(id.."Seg"..k,false) end
    for c=1,13 do show(id.."Sw"..c,not effects and o.kind=="color") end
    WindowSetAlpha(panel..id.."Flash",not effects and flash==o and .12 or 0)
    tint(panel..id.."Flash",G.gold)
    if effects then
        if o.icon then
            local tex,x,y=GetIconData(o.icon)
            DynamicImageSetTexture(panel..id.."Icon",tex,x,y)
            DynamicImageSetTextureDimensions(panel..id.."Icon",64,64)
        end
        txt(id.."Label",o.name,16,ink)
        show(id.."Pill",true)
        show(id.."PillTrack",false);show(id.."PillKnob",false)
        G.box(panel..id.."Pill","Label",0,0,130,32)
        local r=G.effectRule(o.id)
        txt(id.."PillLabel",r=="show" and "Always" or r=="hide" and "Never" or "Automatic",16,r=="show" and green or r=="hide" and {255,130,120} or quiet)
        return
    end
    if o.kind=="part" or o.kind=="act" then
        show(id.."Sub",true)
        if o.kind=="part" then
            local x=G.modules[o.key]
            txt(id.."Label",o.label,16,x.failure and {255,130,120} or using(x) and ink or quiet)
            txt(id.."Sub",x.failure and "Stopped after an error" or o.key=="Player" and G.vitalsOnly() and "Hidden, Health under you is on" or o.about,14,quiet)
            show(id.."Pill",true);switch(id.."Pill",x.active and not x.failure,x.failure and "Retry" or nil,140)
            show(id.."More",true);button(id.."More","Details",ink)
            G.box(panel..id,"Sub",206,0,250,35)
        else
            local word=say(o.word)
            txt(id.."Label",o.label,16,ink)
            txt(id.."Sub",say(o.about),14,quiet)
            G.box(panel..id,"Sub",270,0,270,35)
            show(id.."Go",word~=nil)
            if word then button(id.."Go",confirm==o and "Sure?" or word,G.gold,confirm==o and G.wash or nil) end
        end
        return
    end
    txt(id.."Label",o.label,16,ink)
    local v=value(m,o)
    show(id.."Dot",v~=standard(m,o))
    tint(panel..id.."Dot",G.gold)
    if o.kind=="toggle" then show(id.."Pill",true);switch(id.."Pill",v,nil,140)
    elseif o.kind=="step" then
        for _,k in ipairs({"Minus","Value","Plus","Slide"}) do show(id..k,true) end
        G.box(panel..id,"Minus",306,5,26,26);G.box(panel..id,"Plus",554,5,26,26)
        txt(id.."Value",(o.min<0 and v>0 and "+" or "")..v..o.unit,16,ink)
        button(id.."Minus","-",v<=o.min and faint or ink);button(id.."Plus","+",v>=o.max and faint or ink)
        local at=G.clamp((v-o.min)/(o.max-o.min),0,1)
        G.box(panel..id.."Slide","Knob",at*196,11,14,14)
        G.box(panel..id.."Slide","Fill",0,17,math.max(1,at*200),3)
        tint(panel..id.."SlideFill",G.gold);tint(panel..id.."SlideKnob",G.gold)
    elseif o.kind=="choice" then
        -- Show every choice at once when the words fit, arrows when they do not.
        local total,widths=0,{}
        if #o.values<=5 then
            for k,x in ipairs(o.values) do
                txt(id.."Seg"..k.."Label",x[2],16,x[1]==v and G.gold or quiet)
                widths[k]=math.ceil(wide(id.."Seg"..k.."Label",x[2])*1.02)+24
                total=total+widths[k]+4
            end
        end
        if #o.values<=5 and total<=392 then
            local x0=688-total
            for k,x in ipairs(o.values) do
                local seg=id.."Seg"..k
                G.box(panel..id,"Seg"..k,x0,4,widths[k],28)
                for _,part in ipairs({"Bg","Hover"}) do G.box(panel..seg,part,0,0,widths[k],28) end
                G.box(panel..seg,"Label",0,4,widths[k],20)
                G.box(panel..seg,"Mark",0,26,widths[k],2)
                tint(panel..seg.."Bg",x[1]==v and G.wash or dark);tint(panel..seg.."Mark",G.gold)
                show(seg.."Mark",x[1]==v)
                show(seg,true)
                x0=x0+widths[k]+4
            end
        else
            for _,k in ipairs({"Minus","Choice","Plus"}) do show(id..k,true) end
            G.box(panel..id,"Minus",396,5,26,26);G.box(panel..id,"Plus",658,5,26,26)
            local label="?"
            for _,x in ipairs(o.values) do if x[1]==v then label=x[2] end end
            txt(id.."Choice",label,16,G.gold)
            button(id.."Minus","<",ink);button(id.."Plus",">",ink)
        end
    else
        for c=1,13 do
            tint(panel..id.."Sw"..c.."Bg",G.palette[c])
            WindowSetAlpha(panel..id.."Sw"..c.."Ring",c==v and .9 or 0)
        end
    end
end
local function drawOptions(m)
    local rows,effects,names=current(m)
    local x=248
    for i=1,tabsMax do
        local on=names[i]~=nil and #names>1
        show("Tab"..i,on)
        if on then
            txt("Tab"..i.."Label",names[i],16,i==tab and G.gold or quiet)
            local w=math.ceil(wide("Tab"..i.."Label",names[i]))+32
            G.box(panel,"Tab"..i,x,266,w,34)
            G.box(panel.."Tab"..i,"Hover",0,0,w,34);G.box(panel.."Tab"..i,"Label",0,6,w,20)
            G.box(panel.."Tab"..i,"Mark",0,32,w,2)
            show("Tab"..i.."Mark",i==tab)
            tint(panel.."Tab"..i.."Mark",G.gold)
            x=x+w+4
        end
    end
    local pages=math.max(1,math.ceil(#rows/rowsPerPage))
    page=math.min(page,pages)
    for i=1,rowsPerPage do drawOption(m,i,rows[(page-1)*rowsPerPage+i],effects) end
    if effects and #rows==0 then
        show("Opt1",true)
        for _,k in ipairs({"Icon","Minus","Value","Plus","Pill","Slide","Choice","Dot","Sub","More","Go"}) do show("Opt1"..k,false) end
        for k=1,5 do show("Opt1Seg"..k,false) end
        for c=1,13 do show("Opt1Sw"..c,false) end
        G.anchor(panel.."Opt1Label","topleft",panel.."Opt1","topleft",18,0)
        txt("Opt1Label","Effects show up here as you meet them.",16,quiet)
    end
    for _,k in ipairs({"Prev","Page","Next"}) do show(k,pages>1) end
    if pages>1 then button("Prev","<",ink);button("Next",">",ink);txt("Page",page.." / "..pages,14,quiet) end
end
local function picture(name) return name:match("^G%d") and name or "G5"..name end
local function topicFor(m) return m.topic and m or topicOf[m.key] or topics[#topics-1] end
local function drawNav(m)
    build()
    local y=66
    for i=1,sideRows do
        local e,id=nav[i],"Row"..i
        show(id,e~=nil)
        if e then
            local h=e.h
            G.box(panel,id,0,y,224,h)
            for _,part in ipairs({"Bg","Hover"}) do G.box(panel..id,part,0,0,224,h) end
            G.box(panel..id,"Edge",0,0,2,h)
            local on=e.topic~=nil and topicFor(m)==e.topic
            tint(panel..id.."Bg",on and G.wash or {11,13,18})
            tint(panel..id.."Edge",G.gold);show(id.."Edge",on)
            show(id.."Icon",e.topic~=nil);show(id.."Sub",e.hit~=nil);show(id.."Dot",false)
            if e.topic then
                G.box(panel..id,"Icon",18,(h-20)/2,20,20)
                G.image(panel..id.."Icon",picture(e.topic.icon),64)
                tint(panel..id.."Icon",on and G.gold or quiet)
                G.box(panel..id,"Label",52,0,150,h)
                txt(id.."Label",e.topic.title,17,on and G.gold or {190,199,211})
                -- A red dot when something inside needs a look.
                local bad=e.topic==help and G.problems()[1]~=nil
                for _,o in ipairs(e.topic.options) do if o.kind=="part" and G.modules[o.key] and G.modules[o.key].failure then bad=true end end
                if bad then show(id.."Dot",true);tint(panel..id.."Dot",{255,94,90}) end
            else
                local o=e.hit.o
                G.box(panel..id,"Label",16,2,200,20);G.box(panel..id,"Sub",16,20,200,16)
                txt(id.."Label",o and o.label or e.hit.m.title,16,ink)
                txt(id.."Sub",o and e.hit.m.title..(o.kind=="act" and "" or "  /  "..o.group) or "Open this page",14,quiet)
            end
            y=y+h+(e.hit and 2 or 0)
        end
    end
    if hits and #hits==0 then
        show("Row1",true);G.box(panel,"Row1",0,66,224,36)
        for _,k in ipairs({"Icon","Sub","Dot","Edge"}) do show("Row1"..k,false) end
        G.box(panel.."Row1","Label",16,0,200,36);tint(panel.."Row1Bg",{11,13,18})
        txt("Row1Label","Nothing found",16,quiet)
    end
end
local tiles={{"CustomizeInterface","Edit mode","Move, resize or hide","anything on screen"},{"MainMenu","Layouts and style","Where frames are, and","Clean or Classic"},
    {"G925Keys","Key binds","Point at a button,","press a key"},{"G7Tip","Something wrong?","Fixes that are","safe to press"}}
function G.redraw()
    if not visible then return end
    local m=selected()
    local topic,isHome=m.topic,m==home
    tint(panel.."Glow",G.gold)
    txt("Version","v"..G.version,14,quiet)
    tint(panel.."Top",G.gold)
    button("Edit","Edit mode",G.gold)
    button("Close","X",ink)
    show("Undo",#undo>0);button("Undo","Undo",G.gold)
    G.image(panel.."FindIcon","G7Search",64);tint(panel.."FindIcon",quiet)
    show("FindHint",query=="");txt("FindHint","Search settings",16,faint)
    drawNav(m)
    -- A single part has a way back to its topic.
    show("Back",not topic);button("Back","<",ink)
    G.box(panel,"Title",topic and 248 or 288,66,topic and 540 or 500,32)
    G.box(panel,"Desc",topic and 248 or 288,96,topic and 560 or 510,22)
    txt("Title",m.title,24)
    txt("Desc",m.failure and "Something went wrong. Details are in chat." or m.description,16,m.failure and {255,130,120} or quiet)
    show("Enable",not topic)
    if not topic then switch("Enable",m.active and not m.failure,m.failure and "Retry" or nil,130) end
    for i,t in ipairs(tiles) do
        local id="Tile"..i
        show(id,isHome)
        if isHome then
            G.image(panel..id.."Icon",picture(t[1]),64);tint(panel..id.."Icon",G.gold)
            txt(id.."Label",t[2],18,ink);txt(id.."SubA",t[3],14,quiet);txt(id.."SubB",t[4],14,quiet)
        end
    end
    drawOptions(m)
    show("Hint",topic==true)
    txt("Hint",isHome and "Point at a setting and scroll, or right-click it to put it back." or tab==1 and #tabNames(m)>1 and topic and m.title~="Style" and "Switch parts on or off here. Details has everything about one part." or "",14,faint)
    local move=not topic and not m.world and not m.plain and not m.fixed
    show("Move",move);button("Move","Move this",ink)
    show("Reset",not topic);button("Reset",confirm=="reset" and "Confirm" or "Reset",confirm=="reset" and G.gold or quiet)
    show("Copy",false)
    local test=not topic and (m.Try~=nil or m.key=="Cast" or m.key=="Actions" or m.key=="Clicks" or m.key=="Recap")
    show("Try",test)
    button("Try",m.key=="Clicks" and "Set up" or m.key~="Actions" and "Test" or G.slotLocked() and "Unlock" or "Lock",G.gold)
    -- Buttons sit side by side with no holes where one does not apply.
    local x=248
    for _,b in ipairs({{"Move",104,move},{"Reset",96,not topic},{"Try",90,true}}) do
        if b[3] then G.box(panel,b[1],x,614,b[2],32);x=x+b[2]+6 end
    end
    preview(m)
end
function G.openUI()
    for _,w in ipairs({"G5Panel","G5Launcher"}) do CreateWindow(w,false) end
    G.panelScale=1
    if G.freshStart then G.setupOpen() end
end
local function clearFind()
    query,hits="",nil
    local box=panel.."Find"
    if TextEditBoxSetText then TextEditBoxSetText(box,L"") end
    if WindowAssignFocus then WindowAssignFocus(box,false) end
end
function G.toggle()
    if G.layoutOn() and not visible then return end
    if not visible and G.closeAll then G.closeAll() end
    visible=not visible
    confirm,flash,peek=false,nil,nil
    clearFind()
    if visible then
        local x,y=WindowGetDimensions("Root")
        G.panelScale=math.min(1,(x-12)/960,(y-12)/660)
        WindowSetScale(panel,G.baseScale()*G.panelScale)
    end
    WindowSetShowing(panel,visible)
    G.redraw()
end
-- Only one WarpUI window is open at a time.
function G.closeAll()
    if visible then G.toggle() end
    G.setupClose()
    if G.keysOn() then G.keyDone() end
end
function G.openPage(m)
    choose(m)
    if not visible then G.toggle() else G.redraw() end
end
-- Typing searches right away. Enter opens the first result, Escape clears.
function G.findText()
    local text=tostring(TextEditBoxGetText(panel.."Find") or "")
    if text==query then return end
    query=text
    hits=search(query)
    if visible then drawNav(selected());show("FindHint",query=="") end
end
local function openHit(h)
    if not h then return end
    local t,p=1,1
    if h.o then
        flash=h.o
        if h.m==cur then whole=nil end
        local names=tabNames(h.m)
        for i,name in ipairs(names) do if name==h.o.group then t=i end end
        local n=0
        for _,o in ipairs(shown(h.m)) do if names[t]=="All" or o.group==h.o.group then n=n+1;if o==h.o then p=math.ceil(n/rowsPerPage) end end end
    end
    choose(h.m,t,p)
    flash=h.o
    clearFind()
    G.redraw()
end
function G.findEnter() if hits then openHit(hits[1]) end end
function G.findEscape() clearFind();G.redraw() end
-- Both editors put each window back on the screen before EDITING_END. On
-- discard the old anchor returns, so the same read handles both exits.
local function saveLayout(m)
    local point,own,ref,x,y=WindowGetAnchor(m.window,1)
    if ref=="Root" and point and own and x and y then
        m.db.anchor={point=point,own=own,x=x,y=y}
    end
    local scale=WindowGetScale(m.window)
    if scale and scale>0 and math.abs(scale-G.baseScale()*G.scale(m))>.001 then
        m.db.scale=math.floor(10000*scale/(G.baseScale()*G.profile().scale)+.5)
        m.db.scale=math.max(1,m.db.scale)
    end
    if m.Placed then G.call(m,"Placed") end
    G.call(m,"Refresh")
end
function G.layoutChanged(code)
    if code==LayoutEditor.EDITING_BEGIN then
        if visible then G.toggle() end
        for _,m in ipairs(G.list) do
            if m.active and m.inLayout and m.key~="Player" and m.key~="Data" and not WindowGetShowing(m.window) then
                G.call(m,"Preview",m.window)
                m.layoutSample=true
            end
        end
    elseif code==LayoutEditor.EDITING_END then
        if G.untrimEditor then G.untrimEditor() end
        for _,m in ipairs(G.list) do
            if m.active and m.inLayout then
                if m.layoutSample then WindowSetShowing(m.window,false);m.layoutSample=nil end
                local ok,err=pcall(saveLayout,m)
                if not ok then G.log(m.key.." layout: "..tostring(err)) end
            end
        end
    end
    G.combatChanged()
end
local function hoverOf() local n=SystemData.ActiveWindow.name.."Hover";return DoesWindowExist(n) and n end
function G.hover() local n=hoverOf();if n then WindowSetAlpha(n,.09) end end
function G.leaveTip() G.untip() end
function G.leave() local n=hoverOf();if n then WindowSetAlpha(n,0) end;G.untip() end
local function apply(m)
    if m.pseudo then G.accent();G.sweep=true;if m.db.stock then G.restoreBase() end;G.all() else G.restart(m) end
end
-- Every change can be taken back, newest first.
local function note(entry)
    entry.profile=WarpUISettings.index
    undo[#undo+1]=entry
    if #undo>40 then table.remove(undo,1) end
end
-- One setting may belong to several modules. They change together and come
-- back together.
local function each(m,o) return o.mods or {m} end
local function put(m,o,v,quietly)
    G.saveSoon()
    local old={}
    for _,x in ipairs(each(m,o)) do
        old[#old+1]={x,x.db[o.key]}
        x.db[o.key]=v
    end
    if not quietly then note({m=m,key=o.key,olds=old}) end
    for _,x in ipairs(each(m,o)) do apply(x) end
    return old
end
local function set(m,o,v)
    if m==home and o.key=="slot" then if v~=WarpUISettings.index then G.switch(v) end return end
    local same=true
    for _,x in ipairs(each(m,o)) do if x.db[o.key]~=v then same=false end end
    if not same then put(m,o,v) end
end
local function takeBack()
    local e=table.remove(undo)
    while e and e.profile~=WarpUISettings.index do e=table.remove(undo) end
    if not e then return end
    if e.items then
        G.stop(e.m);G.profile().items[e.m.key]=e.items;G.start(e.m)
    elseif e.key then
        for _,x in ipairs(e.olds) do
            if x[1].pseudo then x[1].db=G.profile() end
            x[1].db[e.key]=x[2]
            apply(x[1])
        end
    end
    choose(e.m,selected()==e.m and tab or 1,selected()==e.m and page or 1)
end
local function change(m,o,by)
    local v=value(m,o)
    if o.kind=="step" then set(m,o,G.clamp(v+by*o.step,o.min,o.max))
    elseif o.kind=="choice" then
        local at=1
        for i,x in ipairs(o.values) do if x[1]==v then at=i end end
        set(m,o,o.values[(at-1+by)%#o.values+1][1])
    elseif o.kind=="toggle" then set(m,o,not v) end
end
local function pick(m,i)
    local rows,effects=current(m)
    return rows[(page-1)*rowsPerPage+i],effects
end
local function under() return tonumber(SystemData.ActiveWindow.name:match("^"..panel.."Opt(%d)")) end
local function button3(o) return o.kind=="part" or o.kind=="act" end
function G.wheel(x,y,delta)
    local i=under()
    local m=selected()
    if not i or not delta or delta==0 then return end
    local o,effects=pick(m,i)
    if effects or not o or o.kind=="color" or o.kind=="toggle" or button3(o) then return end
    change(m,o,delta>0 and 1 or -1)
    G.redraw()
end
-- Right-click puts one setting back to its default.
function G.optReset()
    local i=under()
    local m=selected()
    local o,effects=nil,nil
    if i then o,effects=pick(m,i) end
    if not o or effects or button3(o) or o.key=="slot" then return end
    set(m,o,standard(m,o))
    G.untip();G.redraw()
end
local function words(o,v)
    if o.kind=="toggle" then return v and "On" or "Off" end
    if o.kind=="step" then return v..o.unit end
    if o.kind=="choice" then for _,x in ipairs(o.values) do if x[1]==v then return x[2] end end end
end
function G.optOver()
    local i=under()
    local m=selected()
    local o,effects=nil,nil
    if i then o,effects=pick(m,i) end
    if not o or effects then return end
    -- Pointing at a part shows it in the picture above.
    if o.kind=="part" then
        local x=G.modules[o.key]
        if x and peek~=x then peek=x;preview(m) end
        return
    end
    if o.kind=="act" or value(m,o)==standard(m,o) or o.key=="slot" then return end
    local w=words(o,standard(m,o))
    G.tip(SystemData.ActiveWindow.name,{{"Changed from the default",G.gold},{(w and "Right-click for "..w or "Right-click to put it back"),G.muted}},Tooltips and Tooltips.ANCHOR_WINDOW_RIGHT)
end
function G.optOut() G.untip() end
-- Sliders. Drag or click anywhere on the line.
local function slide()
    local s=G.sliding
    local w=s.w
    local mouse=SystemData.MousePosition
    local x=WindowGetScreenPosition(w)
    if not mouse or not mouse.x or not x then return end
    local at=G.clamp(((mouse.x-x)/WindowGetScale(w)-7)/196,0,1)
    local o=s.o
    local v=G.clamp(o.min+math.floor(at*(o.max-o.min)/o.step+.5)*o.step,o.min,o.max)
    if v==value(s.m,o) then return end
    local old=put(s.m,o,v,true)
    s.old=s.old or old
    G.redraw()
end
function G.slideDown()
    local i=under()
    local m=selected()
    local o,effects=nil,nil
    if i then o,effects=pick(m,i) end
    if not o or effects or o.kind~="step" then return end
    G.sliding={w=SystemData.ActiveWindow.name,m=m,o=o,wait=0}
    confirm=false
    local e=SystemData.Events.L_BUTTON_UP_PROCESSED
    if e and not G.slideEvent then G.slideEvent=e;RegisterEventHandler(e,"WarpUI.slideUp") end
    slide()
end
function G.slidePass(dt)
    local s=G.sliding
    s.wait=s.wait+(dt or 0)
    if s.wait<.08 then return end
    s.wait=0
    if not visible then G.slideUp() else slide() end
end
function G.slideUp()
    local s=G.sliding
    if G.slideEvent then UnregisterEventHandler(G.slideEvent,"WarpUI.slideUp");G.slideEvent=nil end
    if not s then return end
    if visible then slide() end
    G.sliding=nil
    if s.old then note({m=s.m,key=s.o.key,olds=s.old}) end
    G.redraw()
end
-- "Something wrong?" ---------------------------------------------------------
function G.problems()
    local out={}
    for _,m in ipairs(G.list) do
        if m.failure or m.lastError then out[#out+1]=m.title..": "..tostring(m.failure or m.lastError):gsub("^.*[/\\]","") end
    end
    return out
end
-- Bring back only what cannot be reached.
function G.rescue()
    local n=0
    local w,h=WindowGetDimensions("Root")
    local s=WindowGetScale("Root")
    w,h=w*s,h*s
    for _,m in ipairs(G.list) do
        if m.inLayout and DoesWindowExist(m.window) then
            local x,y=WindowGetScreenPosition(m.window)
            local a,b=WindowGetDimensions(m.window)
            local k=WindowGetScale(m.window)
            if x+a*k<20 or y+b*k<10 or x>w-20 or y>h-10 then
                m.db.anchor,m.db.x,m.db.y=G.spot(m),nil,nil
                G.place(m);n=n+1
            end
        end
    end
    return n
end
function G.homeAll()
    for _,m in ipairs(G.list) do if m.db then m.db.anchor,m.db.x,m.db.y,m.db.scale=G.spot(m),nil,nil,100 end end
    G.all()
end
function G.fresh()
    local p=G.profile()
    for _,m in ipairs(G.list) do G.stop(m) end
    if p.beforeFresh then WarpUISettings.profiles[WarpUISettings.index]=p.beforeFresh
    else WarpUISettings.profiles[WarpUISettings.index]={items={},scale=100,font=1,beforeFresh=p} end
    undo={}
    G.migrate();G.all()
    if p.beforeFresh==nil and G.suited then G.applyLayout(G.suited()) end
end
function G.resting() return WarpUISettings.resting~=nil end
function G.rest()
    local r=WarpUISettings.resting
    if r then
        WarpUISettings.resting=nil
        for _,m in ipairs(G.list) do if r[m.key] and m.db then m.db.enabled=true end end
        G.all()
    else
        r={}
        for _,m in ipairs(G.list) do if m.db and m.db.enabled then r[m.key]=true;m.db.enabled=false end;G.stop(m) end
        WarpUISettings.resting=r
        G.sweep=true
        if G.restoreBase then G.restoreBase() end
    end
end
function G.click()
    G.saveSoon()
    local id=SystemData.ActiveWindow.name:sub(#panel+1)
    local m=selected()
    local row=tonumber(id:match("^Row(%d+)$"))
    local slot,part,swatch=id:match("^Opt(%d)(%a+)(%d*)$")
    local tile=tonumber(id:match("^Tile(%d)$"))
    local sure=confirm
    if id~="Reset" then confirm=false end
    flash=nil
    if id=="Close" then G.toggle();return
    elseif row then
        local e=nav[row]
        if not e then return end
        if e.hit then openHit(e.hit);return end
        peek=nil
        choose(e.topic)
    elseif tile==1 or id=="Edit" then G.editStart(id=="Edit" and not m.topic and m.inLayout and m or nil);return
    elseif tile==2 then G.setupOpen();return
    elseif tile==3 then G.keysStart();return
    elseif tile==4 then choose(help)
    elseif id=="Back" then peek=nil;choose(topicFor(m))
    elseif id:match("^Tab%d$") then tab,page=tonumber(id:sub(4)),1
    elseif id=="Prev" or id=="Next" then
        local rows=current(m)
        local pages=math.max(1,math.ceil(#rows/rowsPerPage))
        page=(page-1+(id=="Next" and 1 or -1))%pages+1
    elseif slot then
        local o,effects=pick(m,tonumber(slot))
        if not o then return end
        if effects then G.cycleRule(o.id)
        elseif o.kind=="part" then
            local x=G.modules[o.key]
            if part=="More" then choose(x) else x.db.enabled=not x.active;G.restart(x) end
        elseif o.kind=="act" then
            if o.sure and sure~=o then confirm=o
            else o.run();if not visible then return end end
        elseif part=="Sw" then set(m,o,tonumber(swatch))
        elseif part=="Seg" then local x=o.values and o.values[tonumber(swatch)];if x then set(m,o,x[1]) end
        else change(m,o,part=="Minus" and -1 or 1) end
    elseif id=="Undo" then takeBack()
    elseif id=="Move" then G.editStart(m);return
    elseif id=="Enable" then m.db.enabled=not m.active;G.restart(m)
    elseif id=="Reset" then
        if confirm=="reset" then
            note({m=m,items=G.profile().items[m.key]})
            G.reset(m);confirm=false
        else confirm="reset" end
    elseif id=="Try" then
        if m.Try then if m.active then G.call(m,"Try") end return
        elseif m.key=="Clicks" then G.clickBoard();return
        elseif m.key=="Recap" then if m.active then m:Test() end return
        elseif m.key=="Actions" then G.setSlotLock() else G.command("testcast");return end
    end
    G.redraw()
end
function G.command(input)
    G.saveSoon()
    input=tostring(input or "")
    local cmd,arg=(input or ""):match("^%s*(%S*)%s*(%S*)")
    cmd=cmd:lower()
    if cmd=="" then G.toggle();return end
    if G.layoutOn() then return end
    if cmd=="hud" then if not visible then G.toggle() end;return end
    if cmd=="defaults" or cmd=="undo" then G.defaults(cmd=="undo");G.all();G.redraw();return end
    if cmd=="stock" then
        if arg=="show" then G.profile().stock=true;G.restoreBase()
        elseif arg=="auto" then G.profile().stock=false
        else G.log("/warp stock show   /warp stock auto");return end
        G.log(G.profile().stock and "Stock suppression off." or "Hide replaced stock windows.")
        return
    end
    if cmd=="edges" then
        local m=G.modules.Plates
        if arg=="on" or arg=="off" then m.db.edges=arg=="on" end
        G.log(m.db.edges and "Last seen arrows on. /warp edges off" or "Last seen arrows off. /warp edges on")
        return
    end
    if cmd=="wow" or cmd=="old" then G.simple(cmd=="old");undo={};G.redraw();return end
    if cmd=="pick" or cmd=="move" or cmd=="edit" then G.editStart();return end
    if cmd=="keys" then G.keysStart();return end
    if cmd=="layouts" then G.setupOpen();return end
    if cmd=="fix" then G.openPage(help);return end
    if cmd=="link" then G.linkTarget();return end
    if cmd=="testcast" then
        local m=G.modules.Cast
        if visible then G.toggle() end
        if not m.active then m.db.enabled=true;G.restart(m) end
        if m.active then
            if m.kind=="cast" or m.kind=="interaction" then G.log("Wait for the current cast to finish.");return end
            G.place(m)
            if G.call(m,"Demo") then G.log("Cast test started for 5 seconds. Use /warp status after casting.") end
        end
        return
    elseif cmd=="status" then
        local m=G.modules.Cast
        G.log(G.version.." / "..G.slots[WarpUISettings.index].." / updates "..(G.ticks or 0))
        local names={}
        for _,item in ipairs(G.list) do
            if item.active then names[#names+1]=item.key end
            if item.failure then G.log(item.key.." error: "..item.failure..(item.retry and "  Restarting soon." or ""))
            elseif item.lastError then G.log(item.key.." skipped an error: "..item.lastError) end
        end
        G.log("Active: "..(#names>0 and table.concat(names,", ") or "none"))
        G.log("Cast "..(m.active and (m.kind or "idle") or "off").." / starts "..(m.starts or 0).." / instant "..(m.instants or 0).." / interactions "..(m.interactions or 0))
        return
    elseif cmd=="off" then
        for _,m in ipairs(G.list) do m.db.enabled=false;G.stop(m) end
    elseif cmd=="profile" and arg:match("^[123]$") then G.switch(tonumber(arg));return
    elseif cmd=="copyto" and arg:match("^[123]$") and input:match(" confirm%s*$") then G.switch(tonumber(arg),true);return
    elseif cmd=="list" then
        for _,m in ipairs(G.list) do G.log(m.key..(m.active and " on" or " off")) end
    elseif (cmd=="enable" or cmd=="disable") and G.modules[arg] then
        local m=G.modules[arg];m.db.enabled=cmd=="enable";G.restart(m)
    else
        G.log("/warp  Settings")
        G.log("/edit  Move and resize")
        G.log("/warp keys  Key binds")
        G.log("/warp layouts  Ready-made screens")
        G.log("/warp fix  When something is wrong")
    end
    G.redraw()
end

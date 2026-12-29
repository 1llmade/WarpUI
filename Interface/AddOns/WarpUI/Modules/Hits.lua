-- Combat text. Your numbers rise over whoever you hit or heal, what happens to
-- you rises next to your character. The idea comes from WSCT by Grayhoof, the
-- code is new. Nothing runs while no number is on the screen.
local G=WarpUI
local m=G:NewModule("Hits",{anchor={point="center",own="center",x=-190,y=-60}})
m.title,m.icon,m.description="Combat text","Abilities","Damage and healing as clean numbers. Move the ones that hit you in Edit mode."
m.template,m.width,m.height,m.defaultOn="G16Lane",200,170,not WSCT
m.options={G.flag("out","Damage you deal","Show",true),G.flag("mend","Healing you give","Show",true),
    G.flag("hurt","Damage on you","Show",true),G.flag("healed","Healing on you","Show",true),
    G.flag("miss","Blocked, parried and the like","Show",true),G.flag("pet","Your pet too","Show",false),
    G.step("size","Number size","Look",14,28,2,20," pt"),G.step("life","Time on screen","Look",1,3,.25,1.5," s"),
    G.flag("icons","Ability icon","Look",false),G.flag("names","Name what hits you","Look",false),
    G.flag("merge","Add up fast hits","Look",true),G.step("min","Hide numbers below","Look",0,500,25,0),
    G.step("lift","Height over the head","Look",0,120,5,40," px")}
local tone={hit={236,239,244},skill={255,216,138},mend={104,232,150},hurt={255,104,94},healed={104,232,150},miss={176,187,202}}
local bright={255,255,255}
local wideL,highL=260,44
local rise,most,spotMax=74,6,10
local sizes={14,16,18,20,24,28,34}
local E,C,words
local spots,byId,lane,live,ticks={},{},nil,0,60
local icons,names={},{}
local slow=false
-- The game's own numbers. It keeps XP, renown and influence.
local event,stock="WORLD_OBJ_COMBAT_EVENT","EA_System_EventText.AddCombatEventText"
local function takeOver(on)
    if (m.taken or false)==on or not EA_System_EventText then return end
    m.taken=on;(on and UnregisterEventHandler or RegisterEventHandler)(SystemData.Events[event],stock)
end
local function learn()
    E=GameData.CombatEvent
    C={[E.HIT]="hit",[E.CRITICAL]="hit",[E.ABILITY_HIT]="skill",[E.ABILITY_CRITICAL]="skill"}
    words={}
    for _,k in ipairs({"BLOCK","PARRY","EVADE","DISRUPT","ABSORB","IMMUNE"}) do
        local s=StringTables and StringTables.CombatEvents and StringTables.CombatEvents["LABEL_"..k]
        if E[k] then words[E[k]]=s and GetStringFromTable and GetStringFromTable("CombatEvents",s) or towstring(k:sub(1,1)..k:sub(2):lower()) end
    end
end
local function font(size)
    local p=G.profile()
    if p.font~=1 then return G.font(size) end
    size=size+(p.textSize or 0)
    local best=sizes[1]
    for _,s in ipairs(sizes) do if math.abs(s-size)<math.abs(best-size) then best=s end end
    return "G9Num"..best
end
local function color(w,c) LabelSetTextColor(w,c[1],c[2],c[3]) end
local function dress(e,text,size,c)
    local f=font(size)
    if e.font~=f then e.font=f;LabelSetFont(e.w,f,WindowUtils.FONT_DEFAULT_TEXT_LINESPACING) end
    color(e.w,c)
    LabelSetText(e.w,text)
end
local function put(l,e)
    -- Measured from the foot of the number, so big and small ones line up.
    local y=l.y+highL-e.tall-e.y
    WindowSetOffsetFromParent(e.w,l.x,y)
    if e.pic then WindowSetOffsetFromParent(e.icon,l.x+e.pic,y+(e.tall-20)/2) end
end
local function drop(l,i)
    local e=table.remove(l,i)
    WindowSetShowing(e.w,false)
    if e.pic then e.pic=nil;WindowSetShowing(e.icon,false) end
    l.free[#l.free+1]=e
    live=live-1
end
local function empty(l)
    if l.id then
        DetachWindowFromWorldObject(l.w,l.id)
        if byId[l.id]==l then byId[l.id]=nil end
        l.id=nil
    end
    WindowSetShowing(l.w,false)
end
local function clear(l) while l and #l>0 do drop(l,#l) end if l then empty(l) end end
local function take(l)
    local e=table.remove(l.free)
    if not e then
        l.made=l.made+1
        e={w=l.w.."N"..l.made}
        G.create(e.w,"G16Hit",l.w)
    end
    live=live+1
    return e
end
-- A place over the head of one world object. Ten at most. After that the one
-- that was quiet the longest moves on.
local function spot(id)
    local l=byId[id]
    if l then return l end
    local limit=slow and 5 or spotMax
    for i=1,limit do
        local s=spots[i]
        if not s then
            s={w="G16Spot"..i,free={},made=0,x=-wideL/2,age=0}
            G.create(s.w,"G16Spot")
            spots[i]=s
        end
        if not s.id then l=s;break end
        if not l or s.stamp<l.stamp then l=s end
    end
    if l.id then clear(l) end
    WindowSetScale(l.w,G.baseScale()*G.scale(m))
    l.y=-m.db.lift-highL
    l.id=id;byId[id]=l
    AttachWindowToWorldObject(l.w,id)
    WindowSetShowing(l.w,true)
    return l
end
local stamp=0
local function image(id)
    local t=icons[id]
    if t==nil then
        t=false
        local ok,data=pcall(GetAbilityData,id)
        if ok and data and data.iconNum and data.iconNum>0 then
            local good,tex,x,y=pcall(GetIconData,data.iconNum)
            if good and tex and tex~="icon000000" then t={tex,x,y} end
        end
        icons[id]=t
    end
    return t
end
local function picture(l,e,id)
    local t=m.db.icons and id and id>0 and image(id)
    if not t then return end
    if not e.icon then e.icon=e.w.."I";G.create(e.icon,"G16Pic",l.w) end
    DynamicImageSetTexture(e.icon,t[1],t[2],t[3])
    DynamicImageSetTextureDimensions(e.icon,64,64)
    local wide=LabelGetTextDimensions and LabelGetTextDimensions(e.w) or 40
    e.pic=(wideL-wide)/2-25
    WindowStopAlphaAnimation(e.icon);WindowSetAlpha(e.icon,1);WindowSetShowing(e.icon,true)
end
local function named(text,id)
    if not m.db.names or not id or id<=0 then return text end
    local n=names[id]
    if n==nil then
        local ok,s=pcall(GetAbilityName,id)
        n=ok and s and G.clean(s) or false
        if n==L"" then n=false end
        names[id]=n
    end
    return n and text..L"  "..n or text
end
local function say(kind,amount,id)
    local text=towstring((amount>0 and (kind=="mend" or kind=="healed") and "+" or "")..G.sum(math.abs(amount)))
    return (kind=="hurt") and named(text,id) or text
end
local pass
local function push(l,kind,amount,word,crit,id)
    local d=m.db
    stamp=stamp+1;l.stamp=stamp
    local last=l[#l]
    if last and last.kind==kind and last.id==id and not last.fading then
        -- The same word again says nothing new.
        if word then if last.word==word and last.age<.6 then return end
        elseif d.merge and not crit and not last.crit and last.age<.3 and last.sum<.9 then
            -- Fast hits of one ability become one number.
            last.sum=last.sum+last.age;last.amount=last.amount+amount;last.age=0
            LabelSetText(last.w,say(kind,last.amount,id))
            if last.pic then last.pic=(wideL-(LabelGetTextDimensions and LabelGetTextDimensions(last.w) or 40))/2-25 end
            return
        end
    end
    while #l>=(slow and 3 or most) do drop(l,1) end
    local e=take(l)
    e.kind,e.amount,e.word,e.crit,e.id,e.age,e.sum,e.y,e.fading,e.flash=kind,amount,word,crit,id,0,0,0,nil,crit
    local size=word and math.max(14,d.size-4) or crit and d.size+8 or d.size
    e.tall=size+(G.profile().textSize or 0)+5
    WindowSetDimensions(e.w,wideL,e.tall)
    e.life=d.life*(crit and 1.35 or 1)
    WindowStopAlphaAnimation(e.w);WindowSetAlpha(e.w,1);WindowSetFontAlpha(e.w,1)
    dress(e,word or say(kind,amount,id),size,crit and bright or tone[kind])
    l[#l+1]=e
    picture(l,e,not word and id)
    put(l,e)
    WindowSetShowing(e.w,true)
    if l==lane then WindowSetShowing(l.w,true) end
    G.hitsPass=pass
end
-- Newest at the bottom. Each one rises quickly, then slows down, and is never
-- closer to the one below than its own height.
local function step(l,dt)
    local floor=0
    for i=#l,1,-1 do
        local e=l[i]
        e.age=e.age+dt
        if e.age>=e.life then drop(l,i)
        else
            local left=1-e.age/e.life
            local want=rise*(1-left*left*left)
            if want<floor then want=floor end
            e.y=e.y+(want-e.y)*math.min(1,dt*28)
            floor=e.y+e.tall
            put(l,e)
            if e.flash and e.age>.12 then e.flash=nil;color(e.w,tone[e.kind]) end
            if not e.fading and e.life-e.age<=.35 then
                e.fading=true
                WindowStartAlphaAnimation(e.w,Window.AnimationType.EASE_OUT,1,0,.35,false,0,0)
                if e.pic then WindowStartAlphaAnimation(e.icon,Window.AnimationType.EASE_OUT,1,0,.35,false,0,0) end
            end
        end
    end
    if #l==0 then empty(l) end
end
local demo={{0,"hurt",-412},{.35,"hurt",-187},{.7,"healed",634},{1.1,"miss",0},{1.5,"hurt",-1248,true},{2,"healed",310}}
pass=function(dt)
    if dt<=0 then return end
    -- When the game itself struggles, fewer numbers are better numbers.
    ticks=ticks*.95+math.min(120,1/dt)*.05
    slow=ticks<28
    if m.show then
        m.showAge=m.showAge+dt
        while m.show[m.showAt] and m.show[m.showAt][1]<=m.showAge do
            local x=m.show[m.showAt];m.showAt=m.showAt+1
            push(lane,x[2],x[3],x[2]=="miss" and words[E.PARRY] or nil,x[4])
        end
        if not m.show[m.showAt] then m.show=nil end
    end
    if lane and #lane>0 then step(lane,dt) end
    for i=1,#spots do if #spots[i]>0 then step(spots[i],dt) end end
    if live==0 and not m.show then G.hitsPass=nil end
end
function m:Hit(object,amount,kind,id)
    if not object or object==0 or not amount or G.layoutOn() then return end
    local d,p=self.db,GameData.Player
    local mine=object==p.worldObjNum
    if not mine and p.Pet and object==p.Pet.objNum then if not d.pet then return end end
    local word=words[kind]
    local what=C[kind]
    if what then
        if amount==0 or math.abs(amount)<d.min then return end
        if amount>0 then
            what=mine and "healed" or "mend"
            if not d[what] then return end
        elseif mine then
            what="hurt"
            if not d.hurt then return end
        elseif not d.out then return end
    elseif word then
        if not d.miss or not (mine and d.hurt or not mine and d.out) then return end
        what,amount="miss",0
    else return end
    push(mine and lane or spot(object),what,amount,what=="miss" and word or nil,kind==E.CRITICAL or kind==E.ABILITY_CRITICAL,id)
end
local function sample(w,on)
    if not on then for i=1,3 do if DoesWindowExist(w.."S"..i) then WindowSetShowing(w.."S"..i,false) end end return end
    local size=m.db.size
    for i,x in ipairs({{"healed",L"+634",size,12},{"hurt",L"412",size,18+size},{"hurt",L"1,248",size+8,24+2*size}}) do
        local n=w.."S"..i
        G.create(n,"G16Hit",w)
        dress({w=n},x[2],x[3],tone[x[1]])
        WindowSetDimensions(n,wideL,x[3]+5);WindowSetOffsetFromParent(n,(200-wideL)/2,170-x[3]-5-x[4])
        WindowSetShowing(n,true)
    end
end
function m:Initialize()
    G.create(self.window,self.template)
    lane={w=self.window,free={},made=0,x=(200-wideL)/2,y=170-highL,stamp=0}
end
function m:Clear()
    self.show=nil
    clear(lane)
    for _,s in ipairs(spots) do clear(s) end
    G.hitsPass=nil
end
function m:OnEnable()
    learn()
    if WSCT and WSCT.OnCombatEvent then
        -- Two sets of numbers help nobody.
        G.log("WSCT is on, so WarpUI's combat text waits. Turn WSCT off in the addon list to use it.")
        self.waits=true
        return
    end
    self.waits=nil
    takeOver(true)
    self:RegisterEvent(event,"Hit")
    self:RegisterEvent("LOADING_BEGIN","Clear")
    self:RegisterEvent("LOADING_END","Clear")
end
function m:OnDisable()
    self:Clear()
    takeOver(false)
end
function m:Refresh() sample(self.window,false) end
function m:Preview(w) sample(w,true);WindowSetShowing(w,true) end
function m:Try()
    if G.closeAll then G.closeAll() end
    self:Clear()
    self.show,self.showAt,self.showAge=demo,1,0
    G.hitsPass=pass
end
-- For tests.
function G.hitsLive() return live,spots,lane,byId end
G:Register(m)

-- Death recap. Nothing runs during a fight. When you die, read the end of the
-- client's own combat log backwards and add up who hit you.
local G=WarpUI
local m=G:NewModule("Recap",{anchor={point="center",own="center",x=360,y=-40}})
m.title,m.icon,m.description="Death recap","G7War","Who killed you and with what. Appears when you die."
m.template,m.previewTemplate,m.width,m.height="G9Recap","G9Recap",300,190
m.options={G.step("span","Seconds to look back","Layout",5,30,1,12," s"),G.step("rows","Attackers shown","Layout",1,6,1,5,"")}
local LOOK=300
local function seconds(t)
    local h,n,s=tostring(t):match("(%d+):(%d+):(%d+)")
    return h and h*3600+n*60+s or nil
end
-- Newest first, stopping at the time limit, so a long fight costs no more.
local function collect(span)
    local ids=SystemData.ChatLogFilters or {}
    local want={}
    for _,k in ipairs({"YOUR_DMG_FROM_PC","YOUR_DMG_FROM_NPC"}) do if ids[k] then want[ids[k]]=true end end
    local by,list,total,last,start={},{},0,nil,nil
    local n=TextLogGetNumEntries("Combat") or 0
    for i=n-1,math.max(0,n-LOOK),-1 do
        local time,id,raw=TextLogGetEntry("Combat",i)
        if raw and want[id] then
            local who,what,crit,amount=raw:match(L"^(.-)'s (.-) ([critically% ]*)hits you for (%d+)")
            amount=tonumber(amount and tostring(amount))
            if amount then
                local at=seconds(time)
                start=start or at
                if start and at and (start-at)%86400>span then break end
                last=last or {who=who,what=what,amount=amount}
                local key=tostring(who)
                local a=by[key]
                if not a then a={who=who,total=0,hits=0,top=0};by[key]=a;list[#list+1]=a end
                a.total,a.hits=a.total+amount,a.hits+1
                if amount>a.top then a.top,a.what,a.crit=amount,what,tostring(crit):find("crit")~=nil end
                total=total+amount
            end
        end
    end
    table.sort(list,function(a,b) if a.total~=b.total then return a.total>b.total end return tostring(a.who)<tostring(b.who) end)
    return list,total,last
end
m.collect=collect
local function draw(w,list,total,last,span,rows)
    local n=math.min(#list,rows)
    local h=58+n*36+(last and 26 or 4)
    G.card(w,300,h)
    G.text(w.."Title","Death recap",18,G.gold)
    G.text(w.."Total",G.sum(total),20,{255,126,110})
    G.text(w.."Note","Damage taken in the last "..span.." seconds",14,G.muted)
    for i=1,6 do
        local r=w.."Row"..i
        local a=list[i]
        if a and i<=n then
            if not DoesWindowExist(r) then G.create(r,"G9RecapRow",w) end
            G.box(w,"Row"..i,12,56+(i-1)*36,276,34)
            local style=G.feed.class(a.who)
            G.image(r.."Badge",style and style.diamond or "G5PUNKNOWN",128)
            G.text(r.."Name",G.clean(a.who),16,style or nil)
            G.text(r.."Sum",G.sum(a.total),16)
            G.text(r.."Top",(a.what or L"")..L"  "..towstring(G.sum(a.top)..(a.crit and " crit" or "")),14,G.muted)
            WindowSetDimensions(r.."Bar",math.max(2,math.floor(240*a.total/list[1].total)),2)
            local c=style or {150,160,174}
            WindowSetTintColor(r.."Bar",c[1],c[2],c[3])
            G.show(r,true)
        elseif DoesWindowExist(r) then G.show(r,false) end
    end
    G.show(w.."Last",last~=nil)
    if last then
        G.box(w,"Last",12,h-25,276,20)
        G.text(w.."Last",L"Final hit   "..last.what..L"   "..G.clean(last.who),14,{214,220,229})
    end
end
local example={{who=L"Skarz",total=4210,hits=6,top=1240,what=L"Gut Ripper",crit=true},{who=L"Vexia",total=2180,hits=3,top=960,what=L"Infernal Blast"},{who=L"Morgul",total=890,hits=4,top=310,what=L"Bleed"}}
function m:Measure() self.width,self.height=300,58+self.db.rows*36+26 end
function m:Initialize()
    G.create(self.window,self.template,nil,true)
    WindowRegisterCoreEventHandler(self.window,"OnLButtonUp","WarpUI.recapClose")
end
local function cast()
    local c=GameData.CareerLine
    G.feed.learn(L"Skarz",c.CHOPPA);G.feed.learn(L"Vexia",c.SORCERER);G.feed.learn(L"Morgul",c.CHOSEN)
end
function m:Preview(w)
    cast()
    draw(w,example,7280,{who=L"Skarz",what=L"Gut Ripper"},self.db.span,2)
    WindowSetShowing(w,true)
end
function m:OnEnable()
    self:RegisterEvent("PLAYER_DEATH","Died");self:RegisterEvent("PLAYER_DEATH_CLEARED","Clear")
end
-- The last hit can reach the log just after the death event.
m.interval=.3
local function report(self)
    self.Tick=nil
    local list,total,last=collect(self.db.span)
    if total<=0 then return end
    draw(self.window,list,total,last,self.db.span,self.db.rows)
    WindowSetShowing(self.window,true)
end
function m:Died() self.Tick=report end
function m:Clear() self.Tick=nil;WindowSetShowing(self.window,false) end
function m:Refresh() if not G.layoutOn() and not self.Tick and GameData.Player.hitPoints and GameData.Player.hitPoints.current>0 then WindowSetShowing(self.window,false) end end
function m:Test() cast();draw(self.window,example,7280,{who=L"Skarz",what=L"Gut Ripper"},self.db.span,self.db.rows);WindowSetShowing(self.window,true) end
function G.recapClose() if not G.layoutOn() then WindowSetShowing(m.window,false) end end
G:Register(m)

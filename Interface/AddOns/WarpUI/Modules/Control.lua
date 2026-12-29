-- Tells you when you have lost control, what you can still do and for how
-- long. The game does not label these effects, so read the ability text, and
-- check the time in that text against the time that is really left.
local G=WarpUI
local m=G:NewModule("Control")
m.title,m.icon,m.description="Stun timer","G925Cross","Shows when you are stunned, silenced or stuck, and for how long."
m.template,m.width,m.height,m.x,m.y,m.interval,m.defaultOn="G10Control",200,46,.5,.36,.05,true
m.options={G.flag("silence","Silenced and disarmed","Show",true),G.flag("root","Stuck in place","Show",true),G.flag("note","What you can still do","Show",false)}
local info={
    down={"Knocked down","You cannot act. It ends by itself.",{255,94,90},4},
    stagger={"Staggered","You cannot act until someone hits you.",{255,138,64},3},
    silence={"Silenced","No spells. Weapons still work.",{170,120,250},2},
    disarm={"Disarmed","No weapon skills. Spells still work.",{250,221,90},2},
    root={"Stuck","You cannot move. Skills still work.",{107,205,253},1}}
-- Known stagger effects, from the Enemy addon's list.
local known={}
for _,id in ipairs({3031,8349,20189,3707,9606,23065,8541,21655,3032,9396,3027,8571,20461,671,3168,1524,3630,5879,1525,31,383,3034,3149,3167,3030,8038,20249,1613,3028,20480,3029,9139,3035,8304,3033,8094}) do known[id]="stagger" end
local tests={{"down","knock%a* %a*%s?%a*%s?down"},{"down","stunn?[es]"},{"stagger","stagger"},{"silence","silenc"},{"disarm","disarm"},{"root","%f[%a]root"},{"root","cannot move"},{"root","unable to move"}}
-- One sentence at a time, so "immune to" and "removes" do not count.
local function read(text)
    for part in (text.."."):gmatch("[^%.<]*[%.<]") do
        if not (part:find("immun") or part:find("remov") or part:find("no effect")) then
            for _,t in ipairs(tests) do
                local at=part:find(t[2])
                -- "Knocks players back and monsters down."
                if at and not (t[1]=="down" and part:find("monster")) then return t[1],tonumber(part:sub(at):match("(%d+%.?%d*) sec")) end
            end
        end
    end
end
local memory={}
local function classify(e,left)
    local id=e.abilityId
    if known[id] then return known[id] end
    local c=id and memory[id]
    if c==nil then
        local kind,time=read(tostring(e.effectText or ""):lower())
        if not kind and id then
            local ok,text=pcall(GetAbilityDesc or function() end,id)
            if ok and text then kind,time=read(tostring(text):lower()) end
        elseif kind then time=nil end
        c=kind and {kind,time} or false
        if id then memory[id]=c end
    end
    -- An ability can stun for three seconds and burn for fifteen. The burn is
    -- not a stun, so the time has to fit.
    if c and (not c[2] or left<=c[2]*1.5+1) then return c[1] end
    return nil
end
G.controlOf=classify
local missed=0
local function learn(e,left)
    -- Short harmful effects nobody recognised go in the diary, so the next
    -- version can know them.
    if missed>=25 or not e.isDebuff then return end
    missed=missed+1
    G.unknown(e.abilityId,e.name,e.effectText,left)
end
function m:Initialize() G.create(self.window,self.template) end
function m:OnEnable()
    self:RegisterEvent("PLAYER_EFFECTS_UPDATED")
    self:RegisterEvent("LOADING_END")
end
local function best(self)
    local s=G.effects(GameData.BuffTargetType.SELF)
    local pick,kind,score
    for _,e in pairs(s.list) do
        local left=G.timeLeft(e)
        if left and left>0 and left<=12 and not e.castByPlayer then
            local k=classify(e,left)
            if k and (k~="root" or self.db.root) and (k~="silence" and k~="disarm" or self.db.silence) then
                local n=info[k][4]*100+left
                if not score or n>score then pick,kind,score=e,k,n end
            elseif not k and e.abilityId and not e.learned then e.learned=true;learn(e,left) end
        end
    end
    return pick,kind
end
local function paint(self,w,kind,icon,left,total)
    local i=info[kind]
    local c=i[3]
    G.text(w.."Name",i[1],18,c)
    G.text(w.."Note",self.db.note and i[2] or "",14,G.muted)
    WindowSetTintColor(w.."Bar",c[1],c[2],c[3])
    G.text(w.."Time",string.format("%.1f",left),18)
    G.box(w,"Bar",0,25,math.max(1,200*G.clamp(left/total,0,1)),2)
end
function m:Refresh()
    if G.layoutOn() then return end
    local e,kind=best(self)
    if not e then
        if self.now then self.now=nil;self.Tick=nil;WindowSetShowing(self.window,false) end
        return
    end
    local left=G.timeLeft(e)
    if not self.now or self.now.e~=e or self.now.kind~=kind or left>self.now.total then
        self.now={e=e,kind=kind,total=left}
        self.shown=nil
        G.worked("stun timer "..kind)
    end
    self.Tick=self.Count
    paint(self,self.window,kind,e.iconNum,left,self.now.total)
    WindowSetShowing(self.window,true)
end
-- Runs only while something holds you.
function m:Count(dt)
    local n=self.now
    if not n then self.Tick=nil return end
    if n.test then n.test=n.test-dt end
    local left=n.test or G.timeLeft(n.e)
    if not left or left<=0 then
        self.now=nil;self.Tick=nil
        WindowSetShowing(self.window,false)
        if not n.test then self:Refresh() end
        return
    end
    local tenth=math.floor(left*10)
    if tenth~=self.shown then
        self.shown=tenth
        G.text(self.window.."Time",string.format("%.1f",left),18)
        G.box(self.window,"Bar",0,25,math.max(1,200*G.clamp(left/n.total,0,1)),2)
    end
end
function m:Try()
    if G.closeAll then G.closeAll() end
    self.now={test=4,total=4,kind="stagger"};self.shown=nil
    paint(self,self.window,"stagger",23,4,4)
    WindowSetShowing(self.window,true)
    self.Tick=self.Count
end
function m:OnDisable() self.now=nil;self.Tick=nil end
function m:Preview(w) paint(self,w,"stagger",23,2.4,4);WindowSetShowing(w,true) end
G:Register(m)

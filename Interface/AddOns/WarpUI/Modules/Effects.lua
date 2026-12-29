-- BuffHead-style overhead tracking for your character and both selected targets.
-- Own the anchors independently so nameplates can be turned off.
local G=WarpUI
local fx=G:NewModule("Effects")
fx.world,fx.template,fx.interval,fx.effectList=true,"G7Auras",.25,true
fx.title,fx.description,fx.icon="Buffs above heads","Buffs and debuffs over your enemy target. Also over your friendly target and you, if you like.","Abilities"
fx.width,fx.height,fx.detailText=240,45,"Timers and stacks"
fx.options={G.step("offset","Height (+ is lower)","Layout",-160,200,5,0," px"),G.step("size","Icon size","Layout",20,48,2,32," px"),G.flag("line","Time line under icons","Layout",true),G.step("gap","Spacing","Layout",0,12,1,4," px"),
    G.step("wide","Per row","Layout",1,16,1,8),G.flag("detail","Timers and stacks","Layout",true),
    G.flag("hostile","Above your enemy target","Show",true),G.flag("friendly","Above your friendly target","Show",false),G.flag("personal","Above yourself","Show",false),
    G.step("selfLimit","Most on you","Show",1,16,1,8),G.step("limit","Most on targets","Show",1,16,1,5),
    G.choice("filter","Targets show","Filter","smart",unpack(G.filters)),G.choice("selfFilter","You show","Filter","smart",unpack(G.filters)),
    G.flag("untimed","Buffs without a timer","Filter",false)}
function fx:Preview(w)
    local size,tall=G.auraSize(self.db)
    self.width,self.height=3*(size+self.db.gap)-self.db.gap,tall
    WindowSetDimensions(w,self.width,self.height)
    G.auraPlace(w,8,self.db)
    G.auraDraw(self,w,{{preview="Enemy",duration=3,full=10,isDebuff=true,stackCount=2},
        {preview="Abilities",duration=6,full=9,castByPlayer=true},{preview="Friend",duration=2520,full=3600}})
end
local function clear(p)
    if not p.id then return end
    WindowSetShowing(p.anchor,false)
    DetachWindowFromWorldObject(p.anchor,p.id)
    p.id=nil
end
function fx:Initialize()
    self.nodes={}
    for i,unit in ipairs({"selffriendlytarget","selfhostiletarget","self"}) do
        local a=self.window..i
        local p={unit=unit,anchor=a,w=a.."Icons",hostile=i==2,personal=i==3,cache={},kind=i==1 and "friendly" or i==2 and "hostile" or "self"}
        self.nodes[i]=p
        G.create(a,"G5Pin")
        G.create(p.w,self.template,a)
    end
end
function fx:OnEnable()
    G.staleEffects()
    local d=self.db
    for _,p in ipairs(self.nodes) do
        p.pick={kind=p.kind,mode=p.personal and d.selfFilter or d.filter,untimed=d.untimed or p.personal}
        p.limit=p.personal and d.selfLimit or d.limit
        p.scale=nil
        G.auraPlace(p.w,d.wide,d)
    end
    self:RegisterEvent("PLAYER_EFFECTS_UPDATED","Dirty")
    self:RegisterEvent("PLAYER_TARGET_UPDATED","Swap")
    self:RegisterEvent("PLAYER_TARGET_EFFECTS_UPDATED","Dirty")
    self:RegisterEvent("LOADING_END","Reload")
end
function fx:Reload()
    for _,p in ipairs(self.nodes) do clear(p) end
    self:Dirty()
end
function fx:Dirty() self.age=self.interval end
function fx:Swap(unit)
    if unit=="mouseovertarget" then return end
    G.readTargets()
    for _,p in ipairs(self.nodes) do
        if not p.personal and p.id and p.id~=TargetInfo:UnitEntityId(p.unit) then clear(p) end
    end
    self:Dirty()
end
-- Yours first on enemies. Debuffs first on allies and on you.
local function rank(e,opt)
    local score=G.wanted(e,opt)
    return score and score+(e.bad and 2 or 0)+(e.castByPlayer and 1 or 0)
end
local function rankHostile(e,opt)
    local score=G.wanted(e,opt)
    return score and score+(e.bad and 2 or 0)+(e.castByPlayer and 4 or 0)
end
local function rankSelf(e,opt)
    local score=G.wanted(e,opt)
    return score and score+(e.expires and 4 or 0)+(e.bad and 2 or 0)
end
local function collect(p)
    local types=GameData.BuffTargetType
    if p.personal then return G.pickEffects(p.cache,G.effects(types.SELF),p.limit,rankSelf,p.pick) end
    return G.pickEffects(p.cache,G.effects(p.hostile and types.TARGET_HOSTILE or types.TARGET_FRIENDLY),p.limit,
        p.hostile and rankHostile or rank,p.pick)
end
function fx:Refresh()
    G.readTargets()
    local first
    local plates=G.modules.Plates
    for _,p in ipairs(self.nodes) do
        local id
        if p.personal then
            if self.db.personal then id=GameData.Player.worldObjNum end
        else
            id=self.db[p.kind] and TargetInfo:UnitEntityId(p.unit)
            if id==first or id==GameData.Player.worldObjNum or TargetInfo:UnitType(p.unit)==SystemData.TargetObjectType.NONE then id=nil end
        end
        if not id or id<=0 then
            clear(p)
        else
            first=id
            if p.id and id~=p.id then clear(p) end
            local rows=collect(p)
            if #rows==0 then clear(p)
            else
                local fresh=not p.id
                local limit=p.limit
                local count=math.min(limit,#rows)
                local across=math.min(count,self.db.wide)
                local scale=G.scale(self)
                -- Sit just above the nameplate. Without one, take its place. Your own
                -- marker floats higher because the camera is close to you.
                local d=plates.db
                local plated=false
                if plates.active then for _,n in ipairs(plates.nodes or {}) do if n.id==id then plated=true end end end
                -- The game's name and guild lines stand where the plate would be.
                local name=not plated and plates.active and d.ally=="name" and not p.hostile and -45
                local floor=name or plated and d.offset-(plates.height/2+7)*G.scale(plates) or p.personal and 45 or 15
                local rowsHigh=math.ceil(count/self.db.wide)
                local size,cell=G.auraSize(self.db)
                local tall=rowsHigh*(cell+self.db.gap)-self.db.gap
                -- Over a name the row may move up from here, never down onto it.
                local shift=name and math.min(0,self.db.offset) or self.db.offset
                local y=floor+shift-tall*scale
                local s=G.baseScale()*scale
                if p.count~=count or p.height~=y or p.scale~=s then
                    p.count,p.height,p.scale=count,y,s
                    if WindowGetScale(p.w)~=s then WindowSetScale(p.w,s);G.auraPlace(p.w,self.db.wide,self.db) end
                    G.anchor(p.w,"center",p.anchor,"topleft",-math.floor((across*(size+self.db.gap)-self.db.gap)/2*scale),math.floor(y))
                end
                G.auraDraw(self,p.w,rows,limit)
                if fresh then
                    AttachWindowToWorldObject(p.anchor,id)
                    p.id=id
                    WindowSetShowing(p.anchor,true)
                end
            end
        end
    end
end
fx.Tick=fx.Refresh
function fx:OnDisable() for _,p in ipairs(self.nodes or {}) do clear(p) end end
G:Register(fx)

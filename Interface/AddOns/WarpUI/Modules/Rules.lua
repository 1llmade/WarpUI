-- Which effects matter, right-click unit menus, hover cards for effects and
-- target distance. Shared by the frames, auras and BuffHead.
local G=WarpUI
G.filters={{"smart","Smart"},{"all","Everything"},{"list","Important only"},{"mine","Only mine"},{"good","Buffs only"},{"bad","Debuffs only"}}
local function overrides()
    local p=G.profile()
    if not p.effects then p.effects={} end
    return p.effects
end
-- Your own Always/Never choice wins, then the lists from the pack. Higher
-- scores are shown first.
-- What decides a fight on an enemy: who guards them, and whether a stun or a
-- knockdown can land at all. These come before everything else.
local immune={[402]=1,[403]=1,[404]=1,[405]=1,[406]=1,[407]=1,[408]=1,[412]=1,[413]=1,[414]=1}
function G.vital(e) return e.abilityId~=nil and (immune[e.abilityId]~=nil or G.guards~=nil and G.guards[e.abilityId]==true) end
function G.wanted(e,opt)
    local id=e.abilityId
    local rule=id and overrides()[id]
    if rule=="hide" then return end
    if rule=="show" then return 16 end
    if opt.kind=="hostile" and (opt.mode=="smart" or opt.mode=="list") and G.vital(e) then return 14 end
    if not opt.untimed and not e.expires then return end
    local mode=opt.mode
    if mode=="all" then return 0 end
    if mode=="mine" then return e.castByPlayer and 0 or nil end
    if mode=="good" then return not e.bad and 0 or nil end
    if mode=="bad" then return e.bad and 0 or nil end
    local lists=G.lists
    local known=id and (lists[opt.kind][id] or lists.common[id])
    if known then return 8 end
    if mode=="list" or (id and lists.ignore[id]) then return end
    return 0
end
-- Remember recent effects so the panel can offer them by name.
local seen,order={},{}
G.seenEffects=order
function G.noteEffect(e)
    local id=e.abilityId
    if not id or id==0 or not e.name or e.name==L"" then return end
    local s=seen[id]
    if s then s.bad=e.bad;return end
    s={id=id,name=e.name,icon=e.iconNum}
    seen[id]=s
    table.insert(order,1,s)
    if #order>120 then seen[order[121].id]=nil;order[121]=nil end
end
function G.effectRule(id) return overrides()[id] end
function G.cycleRule(id)
    local r=overrides()
    r[id]=r[id]==nil and "show" or r[id]=="show" and "hide" or nil
    G.effectsChanged()
end
-- Hover cards and right-click cancel for the movable aura rows.
local function auraItem()
    local name=SystemData.ActiveWindow.name
    local key,i=name:match("^G5HUD(%a+)Slot(%d+)$")
    local m=key and G.modules[key]
    local rows=m and m.active and m.picked
    return rows and rows[tonumber(i)],m,name
end
function G.auraOver()
    local e,m,w=auraItem()
    if not e or not m.db.tips then return end
    local lines={{e.name or L"",e.isDebuff and {255,130,120} or G.gold}}
    if e.effectText and e.effectText~=L"" then lines[#lines+1]={e.effectText} end
    if m.own and not e.bad then lines[#lines+1]={"Right-click to cancel",G.muted} end
    G.tip(w,lines)
end
function G.auraOut() G.untip() end
function G.auraDrop()
    local e,m=auraItem()
    if e and m.own and not e.bad and e.effectIndex and RemoveEffect then RemoveEffect(e.effectIndex);G.untip() end
end
-- The game's own unit menus, so invite, inspect, trade and the rest are intact.
local function attempt(fn,...) if type(fn)=="function" then pcall(fn,...) end end
function G.unitMenu()
    local name=SystemData.ActiveWindow.name
    if name=="G5HUDPlayer" then attempt(PlayerWindow and PlayerWindow.ShowMenu)
    elseif name=="G5HUDFriendly" then
        if TargetInfo:UnitType("selffriendlytarget")~=SystemData.TargetObjectType.ALLY_PLAYER then return end
        if TargetInfo:UnitEntityId("selffriendlytarget")==GameData.Player.worldObjNum then return end
        attempt(PlayerMenuWindow and PlayerMenuWindow.ShowMenu,TargetInfo:UnitName("selffriendlytarget"))
    end
end
function G.teamMenu()
    local window=SystemData.ActiveWindow.name
    -- This right click was a spell.
    if G.menuHeld==window then G.menuHeld=nil return end
    local raid,i=window:match("^G5HUD(%a+)Slot(%d+)$")
    i=tonumber(i)
    if not i then return end
    if raid=="Scenario" then if ScenarioGroupWindow then attempt(ScenarioGroupWindow.OnRButtonUp) end return end
    if raid=="Party" and i==6 then attempt(PlayerWindow and PlayerWindow.ShowMenu) return end
    local u
    if raid=="Warband" then u=PartyUtils.GetWarbandMember(math.floor((i-1)/6)+1,(i-1)%6+1)
    else u=PartyUtils.GetPartyMember(i) end
    if not u or not u.name or u.name==L"" then return end
    if raid=="Warband" and BattlegroupHUD then
        BattlegroupHUD.contextMenuOpenedFrom=window
        attempt(BattlegroupHUD.ShowMenu,u.name,not u.online)
    elseif GroupWindow then attempt(GroupWindow.ShowMenu,u.name,not u.online) end
end

-- Guild names for the plate on your friendly target. Names over everyone else
-- are the game's own: only the client knows when a player leaves your view, so
-- a name drawn by an addon can stay behind on an empty spot.
local G=WarpUI
local C={clock=0}
G.crowd=C
local F="selffriendlytarget"
local function plates() return G.modules.Plates end
local function key(name) return tostring(G.clean(name)) end

-- Guild names. The client never sends a target's guild, so collect them from
-- your rosters and friends, and ask the game's own player search for the rest,
-- one name at a time. Your realm only: the search does not list enemies.
local guilds,queue,asked,state={},{},{},{wait=0,misses=0}
C.guilds=guilds
local function known(name)
    local g=guilds[name]
    if g then return g end
    if G.feed and G.feed.guild[name] or name==key(GameData.Player.name or L"") then
        local own=GameData.Guild and GameData.Guild.m_GuildName
        if own and own~=L"" then return own end
    end
end
local function store(name,guild)
    if not name then return end
    name=key(name)
    if name=="" then return end
    asked[name]=C.clock
    if not guild or guild==L"" then return end
    guild=G.clean(guild)
    if guilds[name]==guild then return end
    guilds[name]=guild
end
function C.guild(unit,name)
    local m=plates()
    if not m.db.guild then return end
    local raw=TargetInfo.m_Units and TargetInfo.m_Units[unit]
    if raw and raw.guildName and raw.guildName~=L"" then store(name,raw.guildName) end
    return known(key(name))
end
local function ask(name)
    local m=plates()
    if not m.db.guild or not m.db.lookup or state.off or known(name) then return end
    if asked[name] and C.clock-asked[name]<600 then return end
    if not name:find("^%a+$") then return end
    asked[name]=C.clock
    table.insert(queue,1,name)
    -- Only the latest targets are worth asking about.
    queue[6]=nil
end
local function search(dt)
    state.wait=state.wait-dt
    if state.open and state.wait<=0 then
        -- No answer. A server that never answers is left alone after a few.
        state.open=nil
        state.misses=state.misses+1
        if state.misses>=4 then state.off=true end
    end
    if state.open or state.wait>0 or #queue==0 or type(SendPlayerSearchRequest)~="function" then return end
    if (GameData.Player.zone or 0)<=0 or DoesWindowExist("SocialWindow") and WindowGetShowing("SocialWindow") then return end
    local name=table.remove(queue,1)
    if known(name) then return end
    state.open,state.wait=name,6
    G.worked("guild asked")
    SendPlayerSearchRequest(towstring(name),L"",L"",{-1},1,40,false)
end
function C.found()
    state.misses,state.off=0,nil
    if state.open then state.open=nil;state.wait=2.5 end
    local ok,list=pcall(GetSearchList or function() end)
    G.worked("guild answered")
    if ok and type(list)=="table" then for _,u in ipairs(list) do store(u.name,u.guildName) end end
end
local function rosters()
    if G.feed and G.feed.scan then pcall(G.feed.scan) end
    local ok,list=pcall(GetFriendsList or function() end)
    if ok and type(list)=="table" then for _,u in pairs(list) do if type(u)=="table" then store(u.name,u.guildName) end end end
    ok,list=pcall(GetAllianceMemberData or function() end)
    if ok and type(list)=="table" then for _,g in pairs(list) do
        if type(g)=="table" and type(g.players)=="table" then for _,u in pairs(g.players) do store(u.name,g.name) end end
    end end
end

function C.see(unit)
    if not C.on or unit~=F or plates().db.ally=="name" then return end
    G.readTargets()
    if TargetInfo:UnitType(unit)~=SystemData.TargetObjectType.ALLY_PLAYER then return end
    ask(key(TargetInfo:UnitName(unit)))
end
function C.tick(dt)
    if not C.on then return end
    C.wait=(C.wait or 0)+dt
    if C.wait<1 then return end
    local step=C.wait
    C.wait=0
    C.clock=C.clock+step
    if not C.rolls or C.clock-C.rolls>=120 then C.rolls=C.clock;rosters() end
    search(step)
end
function C.start(m)
    C.on=true
    if SystemData.Events.SOCIAL_SEARCH_UPDATED then m:RegisterEvent("SOCIAL_SEARCH_UPDATED","Found") end
    C.see(F)
end
function C.stop() C.on=false end

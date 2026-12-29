local _, FP = ...
local P = {}
local copyItems = unpack or table.unpack
FP.Planner = P

function P.settings(db)
    db.coverage = db.coverage or {minutes=120,pulls=10,wipes=2,fight=180,
        weights={},stock={},mode="Current",sort="Stat",zone=0,dual=0,elemental=0}
    local c=db.coverage
    if c.mode=="Maximum Performance" then c.mode="Maximum" end
    -- Retire the price cap without changing the saved build or its weights.
    c.gold=nil
    if c.mode=="Custom" or c.mode=="Custom Budget" or c.mode=="Selected" then c.mode="Current" end
    if c.mode=="Budget" then c.mode="Economy" end
    if c.sort=="Alphabetical" then c.sort="Stat" end
    c.goals=c.goals or {}
    c.engineering=c.engineering or 0
    c.stock=c.stock or {}
    c.weights=c.weights or {}
    local spec=(db.selectedClass or "PALADIN").."/"..(db.selectedSpec or "ret")
    c.goals[spec]=c.goals[spec] or {}
    if not c.weights[spec] then
        local w={Strength=2, AP=1, Crit=20, Agility=1, Spell=0.5, Holy=0.6,
            Hit=24, Expertise=15, Haste=16, Intellect=0.2, MP5=1, Stamina=0.3,
            Health=0.03, Armor=0.01, Weapon=4, Mana=0.005}
        local role=db.selectedSpec
        if role=="holy" or role=="resto" or role=="disc" then
            w={Healing=1,MP5=5,Intellect=1,Spirit=0.6,Crit=6,Mana=0.04,Stamina=0.2}
        elseif role=="fire" or role=="frost" or role=="arcane" or role=="shadow"
            or role=="balance" or role=="ele" or db.selectedClass=="WARLOCK" then
            w={Spell=1,Hit=16,Crit=10,Haste=10,Intellect=0.3,MP5=1,Mana=0.01,Stamina=0.2}
            local school=({fire="Fire",frost="Frost",shadow="Shadow",balance="Nature",ele="Nature",destro="Fire",affl="Shadow"})[role]
            if school then w[school]=1 end
        elseif role=="prot" then
            w.Armor,w.Health,w.Stamina,w.Spell,w.Holy,w.Crit,w.Strength=0.25,0.5,5,2,2,3,1
            w.Resistance,w.AvoidanceReduction=2,12
        end
        c.weights[spec]=w
    end
    c.ai,c.spirit,c.fort=FP.IsCompAvailable("ai"),FP.IsCompAvailable("spirit"),FP.IsCompAvailable("fort")
    local weights=c.weights[spec]
    weights.Threat=weights.Threat or (db.selectedSpec=="prot" and 1 or 0)
    weights.Mitigation=weights.Mitigation or (db.selectedSpec=="prot" and 1 or 0)
    return c,weights,spec
end

-- Derived priorities are editable separately from raw stat weights.
local threat={Holy=1,Spell=0.5}
local mitigation={Armor=0.05,Health=0.05,Stamina=0.5}
function P.weight(w,stat)
    return (w[stat] or 0)+(threat[stat] or 0)*(w.Threat or 0)
        +(mitigation[stat] or 0)*(w.Mitigation or 0)
end

function P.evaluate(items,w)
    local totals,used,why={}, {}, {}
    local score=0
    local reserved={}
    for _,r in ipairs(items) do
        if not r.block and r.entry.locksSlot then reserved[r.entry.locksSlot]=r.name end
    end
    for _,r in ipairs(items) do
        local conflict=used[r.slot] or reserved[r.slot]
        if conflict or r.block then
            why[r.key]=r.block or ("Exclusive with "..conflict)
        else
            used[r.slot]=r.name
            for stat,ch in pairs(r.channels) do
                local previous=used[ch.id]
                local delta=ch.value
                if previous then
                    delta=math.max(0,ch.value-previous.value)
                    local loser=delta>0 and previous or r
                    why[loser.key]=(why[loser.key] or "").." Shared "..stat.." with "..(delta>0 and r.name or previous.name)
                elseif delta==0 then
                    why[r.key]="Raid buff covers "..stat
                end
                if not previous or delta>0 then used[ch.id]={value=ch.value,key=r.key,name=r.name} end
                totals[stat]=(totals[stat] or 0)+delta
                score=score+delta*P.weight(w,stat)
            end
        end
    end
    return score,totals,why,used
end

-- Enumerate one winner per effect channel, never one per item. Different
-- channels may add only if the contributing items can occupy their slots together.
local function cumulativeTiers(stat,info)
    local channels,order={},{}
    info.icons={}
    for _,r in ipairs(info.options) do
        local family=P.sourceType(r)
        info.icons[family]=info.icons[family] or r.entry.icon
        local id=r.channels[stat].id
        if not channels[id] then
            channels[id]={}
            order[#order+1]=id
        end
        table.insert(channels[id],r)
    end
    local totals,locks,counts={}, {}, {}
    local minimumSlots={}
    local function record(amount)
        local slots=0
        for _,n in pairs(counts) do slots=slots+n end
        minimumSlots[amount]=math.min(minimumSlots[amount] or math.huge,slots)
        local required=totals[amount]
        if not required then
            required={}
            totals[amount]=required
            for source,n in pairs(counts) do if n>0 then required[source]=n end end
        else
            for source,n in pairs(required) do required[source]=math.min(n,counts[source] or 0) end
        end
    end
    local function walk(i,sum)
        if i>#order then record(sum); return end
        walk(i+1,sum)
        for _,r in ipairs(channels[order[i]]) do
            local lock=r.entry.locksSlot
            if not locks[r.slot] and not (lock and locks[lock]) then
                local source=P.sourceType(r)
                locks[r.slot]=true
                if lock then locks[lock]=true end
                counts[source]=(counts[source] or 0)+1
                walk(i+1,sum+r.channels[stat].value)
                counts[source]=counts[source]-1
                locks[r.slot]=nil
                if lock then locks[lock]=nil end
            end
        end
    end
    walk(1,0)
    local levels={}
    for amount in pairs(totals) do levels[#levels+1]=amount end
    table.sort(levels)
    -- Targets are minima. An alternative that overshoots a tier can avoid
    -- spending a resource that all exact matches would otherwise require.
    local higher
    for i=#levels,1,-1 do
        local required=totals[levels[i]]
        if i<#levels then
            minimumSlots[levels[i]]=math.min(minimumSlots[levels[i]],minimumSlots[levels[i+1]])
        end
        for source,n in pairs(required) do
            if higher then n=math.min(n,higher[source] or 0) end
            required[source]=n>0 and n or nil
        end
        higher=required
    end
    info.levels,info.required,info.minimumSlots=levels,totals,minimumSlots
    info.best=levels[#levels]
    return levels
end

function P.sourceType(r)
    if r.slot=="flask" then return "Flask" end
    if r.slot=="food" then return "Food" end
    if r.entry.weaponSlot then return "Weapon" end
    if r.key:match("^elix_") then return "Elixir" end
    if r.key:match("^scroll") then return "Scroll" end
    if r.key:match("^juju") then return "Juju" end
    if r.slot=="alcohol" then return "Drink" end
    if r.slot=="blasted" then return "Blasted Lands" end
    return r.slot
end

-- Compare the current preparation kit with the best compatible total for
-- each stat. Timed combat effects still contribute only to the overall score.
function P.stackedBonuses(rows,items)
    local bonuses,selected={},{}
    for _,r in ipairs(items) do
        if r.entry.kind=="slot" then selected[#selected+1]=r end
    end
    local _,totals=P.evaluate(selected,{})
    for _,r in ipairs(rows) do
        if not r.block and r.entry.kind=="slot" then
            for stat,ch in pairs(r.channels) do
                if ch.value>0 then
                    local info=bonuses[stat] or {current=totals[stat] or 0,options={}}
                    bonuses[stat]=info
                    info.options[#info.options+1]=r
                    if r.cost and (not info.cost or r.cost<info.cost) then info.cost=r.cost end
                end
            end
        end
    end
    for stat,info in pairs(bonuses) do cumulativeTiers(stat,info) end
    return bonuses
end

-- Only effects that a later slot can replace belong in the state key.
-- Within a key, a cheaper state with at least the same score dominates.
local function prune(list)
    table.sort(list,function(a,b)
        if a.cost==b.cost then return a.score>b.score end
        return a.cost<b.cost
    end)
    local out,best={},-math.huge
    for _,v in ipairs(list) do
        if v.score>best then
            out[#out+1]=v
            best=v.score
        end
    end
    return out
end

function P.solve(rows,w,cap)
    cap=cap or math.huge
    local groups,order,last={}, {}, {}
    for _,r in ipairs(rows) do
        if not r.block and r.cost and r.cost>0 and r.cost<=cap and next(r.channels) then
            if not groups[r.slot] then
                groups[r.slot]={}
                order[#order+1]=r.slot
            end
            table.insert(groups[r.slot],r)
        end
    end
    -- Group positions must be computed after collecting non-contiguous slots.
    local position,lockers={},{}
    for i,slot in ipairs(order) do
        position[slot]=i
        for _,r in ipairs(groups[slot]) do
            for _,ch in pairs(r.channels) do last[ch.id]=i end
            if r.entry.locksSlot then lockers[r.entry.locksSlot]=i end
        end
    end
    local states={{items={},cost=0,score=0}}
    for i,slot in ipairs(order) do
        local buckets={}
        local function keep(v)
            local flags={}
            for _,r in ipairs(v.items) do
                for _,ch in pairs(r.channels) do
                    if last[ch.id]>i then flags[ch.id]=math.max(flags[ch.id] or 0,ch.value) end
                end
                local lock=r.entry.locksSlot
                if lock and (position[lock] or 0)>i then flags[lock]=1 end
                if (lockers[r.slot] or 0)>i then flags[r.slot]=1 end
            end
            local parts={}
            for id,value in pairs(flags) do parts[#parts+1]=id.."="..value end
            table.sort(parts)
            local key=table.concat(parts,",")
            buckets[key]=buckets[key] or {}
            table.insert(buckets[key],v)
        end
        for _,v in ipairs(states) do
            keep(v)
            for _,r in ipairs(groups[slot]) do
                local cost=v.cost+r.cost
                if cost<=cap then
                    local items={copyItems(v.items)}
                    items[#items+1]=r
                    local score,_,why=P.evaluate(items,w)
                    local legal=true
                    for _,problem in pairs(why) do
                        if problem:find("Exclusive") then legal=false; break end
                    end
                    if legal and score>v.score then
                        keep({items=items,cost=cost,score=score})
                    end
                end
            end
        end
        states={}
        for _,bucket in pairs(buckets) do
            for _,v in ipairs(prune(bucket)) do states[#states+1]=v end
        end
    end
    return prune(states)
end

function P.quantity(e,c)
    local duration=FP.Duration(e)
    local uses=math.ceil(c.minutes/duration)
    if e.slot~="flask" and c.wipes>0 then
        local segment=c.minutes/(c.wipes+1)
        uses=(c.wipes+1)*math.ceil(segment/duration)
    end
    if e.kind=="combat" then
        local cooldown=e.cooldown or (e.key=="pot_sapper" and 300 or 120)
        local attempts=c.pulls+c.wipes
        local spacing=math.max(c.fight,c.minutes*60/attempts)
        uses=math.ceil(attempts/math.ceil(cooldown/spacing))
        if not e.key:match("^pot_") then uses=FP.GetTarget(e) end
    end
    local charges=FP.ApplicationCount(e)
    return math.ceil(uses/charges)
end

-- Keep quote changes separately from data age reported by the auction API.
local function quote(c,r)
    if not time then return r.buy,"Age unknown" end
    c.history=c.history or {}
    local market=(GetRealmName and GetRealmName() or "local").."/"..(UnitFactionGroup and UnitFactionGroup("player") or "neutral")
    local historyKey=market.."/"..r.name
    local history=c.history[historyKey] or {}
    c.history[historyKey]=history
    local now=time()
    local days=r.source=="auctionator" and FP.QuoteAge(r.entry)
    if days and days>=7 then return nil,"Stale AH scan: "..days.." days" end
    local observed=days and now-days*86400 or now
    local last=history[#history]
    if last and last.at>now then
        history={}
        c.history[historyKey]=history
        last=nil
    end
    if r.buy and (not last or last.price~=r.buy or (days and observed-last.at>=86400)) then
        history[#history+1]={price=r.buy,at=observed}
        if #history>14 then table.remove(history,1) end
        last=history[#history]
    end
    if not last then return nil,"Unknown price" end
    -- A new scan must affect kit totals immediately, even when old quotes disagree.
    if r.buy and days and days<1 then
        return r.buy,"Latest Auctionator price: "..r.buy.."c. Scan age: "..days.."d."
    end
    if r.buy and not days and r.source=="auctionator" and now-last.at<604800 then
        return r.buy,"Latest local Auctionator quote. Scan age unknown."
    end
    local latest=days and ("AH age: "..days.."d") or "Scan age unknown"
    if not r.buy then latest="Cached quote only" end
    local age=math.floor((now-last.at)/3600)
    if age>=168 then return nil,"Stale observation: "..age.."h" end
    local prices={}
    for _,sample in ipairs(history) do
        if now-sample.at<604800 then prices[#prices+1]=sample.price end
    end
    table.sort(prices)
    local mid=math.floor((#prices+1)/2)
    return math.ceil((prices[mid]+prices[#prices-mid+1])/2),
        "Last observed "..last.price.."c, "..age.."h ago. "..latest
end

-- Generic food auras do not identify which meal was consumed.
local generic={["well fed"]=true,["well nourished"]=true,["food"]=true,["mana regeneration"]=true}
function P.collect(c,db)
    local rows,selected={},{}
    for _,e in ipairs(FP.CATALOG) do
        local k=e.key
        local enabled=e.kind=="combat" and FP.IsCombatEnabled(k)
        if e.kind=="slot" or (e.kind=="combat" and (enabled or FP.effects[k]) and not e.targetUnit) then
            local r={key=k,name=e.name,entry=e,slot=e.slot or k,channels=FP.Channels(e,c)}
            if k:match("^flask_nat") and c.zone==0 then r.block="Requires Hyjal / Barrow" end
            if e.weaponSlot=="OH" and c.dual==0 then r.block="Off-hand disabled" end
            if e.classReq and e.classReq~=db.selectedClass then r.block="Class restriction" end
            if k=="pot_elempurge" and c.elemental==0 then r.block="Requires Elementals" end
            if k:find("_poison") and db.selectedClass~="ROGUE" then r.block="Rogue only" end
            if k=="pot_thistle" and db.selectedClass~="ROGUE" then r.block="Rogue only" end
            if k=="pot_mrage" and db.selectedClass~="WARRIOR" then r.block="Warrior only" end
            if k=="pot_sapper" and c.engineering~=1 then r.block="Requires Engineering" end
            if k:match("^pot_") and k~="pot_thistle" then
                r.slot=k:find("rune") and "Rune CD" or k=="pot_sapper" and "Explosive CD" or "Potion CD"
            end
            r.have=FP.GetBagCount(e)
            r.owned=c.stock[e.name] or r.have
            r.bagSource=c.stock[e.name] and "Manual" or "Bags"
            r.qty=P.quantity(e,c)
            if e.kind=="combat" then
                local seconds=tonumber((e.note or ""):match("(%d+)s")) or FP.Duration(e)*60
                for _,ch in pairs(r.channels) do ch.value=ch.value*math.min(1,seconds/c.fight)*math.min(1,r.qty/(c.pulls+c.wipes)) end
            end
            r.target,r.missing=r.qty,math.max(0,r.qty-r.have)
            local eco=FP.ComputeRowEconomics(r)
            r.buy,r.craft=eco.buyUnit,eco.craftUnit
            r.source=eco.priceSource or e.acquisition
            r.recipe=e.turnin or eco.recipe
            r.live=eco.liveRecipe
            if r.buy and r.buy<=0 then r.buy=nil end
            if r.craft and r.recipe and r.recipe.mats then
                for _,mat in ipairs(r.recipe.mats) do
                    local days=not FP.VENDOR_MATS[mat.name:lower()] and FP.QuoteAge(mat)
                    if days and days>=7 then r.craft=nil; break end
                end
            end
            if e.acquisition=="farm" then
                r.freshness="Farm only, no market price"
            elseif e.turnin then
                r.freshness="Quest turn-in, material cost"
            elseif e.acquisition=="vendor" then
                r.unit,r.freshness=r.buy,"Vendor price"
            else
                r.unit,r.freshness=quote(c,r)
            end
            if r.buy and not r.unit then r.buy=nil end
            r.direct=r.unit
            if r.craft and r.craft<=0 then r.craft=nil end
            if r.craft and r.craft>0 and (not r.unit or r.craft<r.unit) then
                r.unit=r.craft
                r.method=e.turnin and "Turn-in" or "Craft"
            else
                r.method=e.acquisition
            end
            if r.unit then
                r.cost=math.ceil(r.unit*r.qty)
                if r.recipe and r.craft then
                    local batch=math.max(1,r.recipe.yield or 1)
                    local batchCost=math.ceil(r.qty/batch)*batch*r.craft
                    r.cost=math.ceil(math.min(batchCost,r.direct and r.direct*r.qty or math.huge))
                    if r.direct and r.cost==r.qty*r.direct then r.method=e.acquisition end
                end
            end
            r.active=FP.playerAuras[e.name:lower()]
            for _,name in ipairs(e.buffs or {}) do
                if not generic[name:lower()] then r.active=r.active or FP.playerAuras[name:lower()] end
            end
            if e.weaponSlot and FP.weaponEnch then
                r.active=FP.weaponEnch[e.weaponSlot:lower()] or nil
            end
            rows[#rows+1]=r
            if ((db.slotChoices or {})[r.slot]==k and not (FP.IsSlotLocked and FP.IsSlotLocked(r.slot))) or enabled then
                selected[#selected+1]=r
                r.selected=true
            end
        end
    end
    return rows,selected
end

-- Aggregate both hands before subtracting inventory or rounding recipe batches.
function P.shopping(items,c,totalsOnly)
    local needs,source,orders={}, {}, {}
    local kit,unknown=0,false
    local _,_,why=P.evaluate(items,{})
    for _,r in ipairs(items) do
        if not r.block and not (why[r.key] or ""):find("Exclusive") then
            needs[r.name]=(needs[r.name] or 0)+r.qty
            source[r.name]=r
        end
    end
    local function request(name,qty,price,method,note)
        local line=orders[name] or {name=name,qty=0,unit=price,method=method,note=note or name}
        orders[name]=line
        line.qty=line.qty+qty
    end
    for name,qty in pairs(needs) do
        local r=source[name]
        local gap=math.max(0,qty-(c.stock[name] or r.have))
        local recipe=r.recipe
        local batch=recipe and math.max(1,recipe.yield or 1) or 1
        local function estimate(n)
            return r.craft and math.ceil(n/batch)*batch*r.craft
        end
        local full=estimate(qty)
        if r.direct then full=math.min(full or math.huge,qty*r.direct) end
        if full then kit=kit+math.ceil(full) else unknown=true end
        if gap>0 and not totalsOnly then
            local craft=estimate(gap)
            if recipe and craft and (not r.direct or craft<gap*r.direct) then
                for _,mat in ipairs(recipe.mats) do
                    local price,kind=FP.GetUnitMarketPrice(mat.name,mat.itemID)
                    if price and price<=0 then price=nil end
                    request(mat.name,math.ceil(gap/batch)*(mat.qty or 1),price,
                        kind=="vendor" and "vendor" or "ah","Material for "..name)
                end
            else
                request(name,gap,r.direct,r.entry.acquisition,r.entry.note)
            end
        end
    end
    local cost,incomplete,searches=0,false,{}
    for name,line in pairs(orders) do
        if not needs[name] then
            local have=c.stock[name] or FP.GetItemBagCountByName(name)
            line.qty=math.max(0,line.qty-have)
        end
        if line.qty>0 then
            if line.unit then cost=cost+line.unit*line.qty else incomplete=true end
            if line.method=="ah" then searches[name]=line.qty end
        end
    end
    return orders,searches,kit,cost,unknown,incomplete
end

-- Compare the original kit with a compatible swap, including cross-slot locks.
function P.swap(items,r,w)
    local others,removed={},0
    local priced=true
    for _,v in ipairs(items) do
        if v.slot==r.slot or v.entry.locksSlot==r.slot or r.entry.locksSlot==v.slot then
            if v.cost then removed=removed+v.cost else priced=false end
        else
            others[#others+1]=v
        end
    end
    local before=P.evaluate(others,w)
    others[#others+1]=r
    local after,_,why=P.evaluate(others,w)
    return after-before,after,priced and r.cost and removed-r.cost,why[r.key]
end

-- A preview follows item keys rather than a price. Reprice the same choices
-- after a scan and show unknown totals if a quote disappears.
function P.preview(keys,rows)
    local items={}
    for _,r in ipairs(rows) do
        if keys[r.key] then items[#items+1]=r end
    end
    return items
end

function P.recommend(front,mode)
    local top=front[#front]
    if mode=="Maximum" then return top end
    local threshold=top.score*(mode=="Economy" and 0.6 or 0.9)
    for _,v in ipairs(front) do
        if v.score>=threshold then return v end
    end
    return top
end

function P.tiers(stat,info)
    return info.levels or cumulativeTiers(stat,info)
end

-- One application of each selected preparation item, before inventory.
-- Compare whole vendor/AH units with complete recipe or turn-in batches.
local function applicationPrice(r,uses)
    local quantity=math.ceil(uses/FP.ApplicationCount(r.entry))
    local price=r.direct and quantity*r.direct
    if r.craft and r.recipe and r.craft>0 then
        local batch=math.max(1,r.recipe.yield or 1)
        local batches=math.ceil(quantity/batch)
        price=math.min(price or math.huge,batches*batch*r.craft)
    end
    if price and price>0 then return math.ceil(price) end
end

-- Price one pull independently of raid duration, bag stock and wipe count.
function P.pullKit(rows,weights,cap)
    local candidates,missing={},0
    for _,row in ipairs(rows) do
        local family=P.sourceType(row)
        if row.entry.kind=="slot" and not row.block and (family=="Food" or family=="Elixir") and next(row.channels) then
            local cost=applicationPrice(row,1)
            if cost then
                local option={}
                for key,value in pairs(row) do option[key]=value end
                option.cost,option.qty=cost,1
                candidates[#candidates+1]=option
            else
                missing=missing+1
            end
        end
    end
    local plans=P.solve(candidates,weights,cap)
    local best=plans[#plans]
    best.partial=missing>0
    best.pull=true
    return best
end

-- Check structural feasibility separately when price data is incomplete.
local function solveTargets(goals,targets,options,prices,unpriced,penalties)
    local items,locks,uses={},{},{}
    local best,bestCost=nil,math.huge
    local seen={}
    local function search(cost,allowUnknown)
        if not allowUnknown and best and (cost>bestCost or (cost==bestCost and #items>=#best)) then return false end
        local pending,minimum=nil,math.huge
        local state={}
        local _,totals,_,active=P.evaluate(items,{})
        for _,stat in ipairs(goals) do
            local gap=targets[stat]-(totals[stat] or 0)
            -- A later drink can carry a negative secondary bonus.
            if gap>0 or penalties[stat] then
                local choices,maximum={},{}
                state[#state+1]=stat..":"..gap
                for _,r in ipairs(options[stat]) do
                    local lock=r.entry.locksSlot
                    local ch=r.channels[stat]
                    local previous=active[ch.id]
                    local delta=ch.value-(previous and previous.value or 0)
                    if delta>0 and (allowUnknown or prices[r]) and not locks[r.slot] and not (lock and locks[lock]) then
                        choices[#choices+1]=r
                        state[#state+1]=r.key.."="..(uses[r.name] or 0).."/"..delta
                        maximum[ch.id]=math.max(maximum[ch.id] or 0,delta)
                    end
                end
                if gap>0 then
                    local ceiling=0
                    for _,amount in pairs(maximum) do ceiling=ceiling+amount end
                    if ceiling<gap then return false end
                    if #choices<minimum then pending,minimum=choices,#choices end
                end
            end
        end
        -- Equivalent remaining choices have identical future costs, including
        -- applications from the same container. Keep the cheapest prefix.
        local signature=table.concat(state,",")
        local old=seen[signature]
        if old and (old.cost<cost or (old.cost==cost and old.size<=#items)) then return false end
        seen[signature]={cost=cost,size=#items}
        if not pending then
            if allowUnknown then return true end
            best,bestCost={copyItems(items)},cost
            return false
        end
        for _,r in ipairs(pending) do
            local lock=r.entry.locksSlot
            local n=uses[r.name] or 0
            local extra=0
            if not allowUnknown then
                extra=n==0 and prices[r] or applicationPrice(r,n+1)-applicationPrice(r,n)
            end
            locks[r.slot]=true
            if lock then locks[lock]=true end
            uses[r.name]=n+1
            items[#items+1]=r
            local found=search(cost+extra,allowUnknown)
            items[#items]=nil
            uses[r.name]=n
            locks[r.slot]=nil
            if lock then locks[lock]=nil end
            if found then return true end
        end
        return false
    end
    search(0,false)
    if not best then
        seen={}
        if unpriced and search(0,true) then
            return nil,"Missing prices. Scan all in Auctionator, then Refresh. Kit unchanged."
        end
        return nil,"Conflicting targets: "..table.concat(goals,", ")..". Kit unchanged."
    end
    return {items=best,cost=bestCost,partial=unpriced}
end

-- Explore the most constrained unmet target first, allowing compatible partial bonuses.
-- A second effect on a chosen item can cover another target at no extra cost.
function P.targetKit(rows,targets)
    local goals,options,prices,penalties={},{},{},{}
    local unpriced=false
    for stat,target in pairs(targets) do
        if target>0 then
            goals[#goals+1]=stat
            options[stat]={}
        end
    end
    if #goals==0 then return {items={},cost=0} end
    table.sort(goals)
    for _,r in ipairs(rows) do
        if r.entry.kind=="slot" and not r.block then
            for _,stat in ipairs(goals) do
                local ch=r.channels[stat]
                if ch and ch.value<0 then penalties[stat]=true end
                if ch and ch.value>0 then
                    table.insert(options[stat],r)
                    prices[r]=applicationPrice(r,1)
                    if not prices[r] then unpriced=true end
                end
            end
        end
    end
    for _,stat in ipairs(goals) do
        if #options[stat]==0 then return nil,stat.." unavailable. Check conditions or clear targets." end
        table.sort(options[stat],function(a,b)
            if prices[a]~=prices[b] then return (prices[a] or math.huge)<(prices[b] or math.huge) end
            return a.key<b.key
        end)
    end
    return solveTargets(goals,targets,options,prices,unpriced,penalties)
end

-- Preserve saved profiles and combat settings. Only the editable kit changes.
function P.applyTargets(db,plan)
    if not plan or #plan.items==0 or InCombatLockdown() then return end
    local choices={}
    for _,r in ipairs(plan.items) do
        if not FP.SLOTS_BY_ID[r.slot] or r.block or r.entry.kind~="slot" then return end
        choices[r.slot]=r.key
    end
    local previous=db.slotChoices
    for _,slot in ipairs(FP.SLOTS) do
        local old=previous[slot.id]
        local entry=old and FP.CATALOG_BY_KEY[old]
        local preserve=entry and not FP.effects[old]
        if plan.pull and entry then
            local family=P.sourceType({entry=entry,key=old,slot=slot.id})
            preserve=family~="Food" and family~="Elixir"
        end
        if not choices[slot.id] and preserve then choices[slot.id]=old end
    end
    db.slotChoices=choices
    FP.MarkProfileDirty()
    return {previous=previous,applied=choices}
end

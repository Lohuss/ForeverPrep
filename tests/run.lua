unpack=unpack or table.unpack
local F={}
for file in io.lines("ForeverPrep.toc") do
    file=file:gsub("\r",""):gsub("\\","/")
    if file:match("%.lua$") then assert(loadfile(file)) end
end
for _,file in ipairs({"Data","Recipes","Rules","Planner","Auctionator","Coverage"}) do
    assert(loadfile(file..".lua"))("ForeverPrep",F)
end
local P=F.Planner
local db={selectedClass="PALADIN",selectedSpec="ret",slotChoices={str="elix_grizzly"},profiles={old=true},ahOverrides={}}
ForeverPrepCharDB=db
F.IsCompAvailable=function() return false end
F.ScanBags=function() end
F.GetBagCount=function() return 0 end
F.GetItemBagCountByName=function() return 0 end
F.IsCombatEnabled=function() return false end
F.playerAuras={}
F.ResolveItemID=function() end
local c,w=P.settings(db)
local rows,chosen=P.collect(c,db)
assert(#chosen==1 and chosen[1].cost==nil and db.profiles.old)
local by={}
for _,r in ipairs(rows) do by[r.key]=r end
local function check(...)
    local items={}
    for _,k in ipairs({...}) do items[#items+1]=assert(by[k],k) end
    local _,stats,why=P.evaluate(items,w)
    return stats,why
end
assert(check("elix_grizzly","juju_power").Strength==25)
assert(check("elix_grizzly","elix_mongoose").Crit==2)
assert(check("elix_phalanx","elix_gdef").Armor==500)
assert(check("elix_gdef","elix_phalanx").Health==400)
assert(check("elix_garcane","elix_holy").Holy==40)
assert(check("elix_garcane","elix_holy").Spell==35)
c.ai=true
local owl=F.Channels(F.CATALOG_BY_KEY.elix_owl,c)
assert(owl.Intellect.value==0 and owl.Crit.value==2)
assert(P.quantity(by.flask_titans.entry,c)==1)
assert(P.quantity(by.elix_phalanx.entry,c)==3)
assert(#P.solve(rows,w,10000)[1].items==0)
by.elix_grizzly.cost=10
by.elix_mongoose.cost=10
by.juju_power.cost=12
local function best(cap)
    local f=P.solve(rows,w,cap)
    return f[#f]
end
assert(best(10).cost==10 and best(22).cost==22)
db.selectedSpec="prot"
local _,tank=P.settings(db)
assert(tank.Armor>w.Armor and db.slotChoices.str=="elix_grizzly")
print("OK",#rows)
local controls={}
local stub=setmetatable({},{__index=function() return function() end end})
function CreateFrame() return setmetatable({CreateFontString=function() return stub end,CreateTexture=function() return stub end},{__index=stub}) end
function InCombatLockdown() return false end
local function button(_,_,_,name,action) controls[name]=action; return stub end
local panel=F.BuildCoverage(stub,button)
panel.Refresh()
for _,key in ipairs({"Stats","Items","Alternatives","Plans","Settings","Weights","Shopping","Current","Refresh","Next","Prev"}) do
    controls[key]()
end
F.GetUnitMarketPrice=function(name) return #name*123,"auctionator" end
panel.Refresh(true)
controls.Items()
controls.Shopping()
print("Panel OK")
local now=1000000
time=function() return now end
local price=100
F.GetUnitMarketPrice=function() return price,"auctionator" end
local function sample()
    local all=P.collect(c,db)
    for _,r in ipairs(all) do if r.key=="elix_grizzly" then return r.unit end end
end
assert(sample()==100)
now=now+3600
price=200
assert(sample()==200)
price=nil
assert(sample()==150)
now=now+604801
assert(sample()==nil)
assert(check("elix_ferocity","elix_mongoose").Agility==25)
assert(check("elix_phalanx","elix_gfort").Health==400)
local sent
Auctionator={API={v1={CreateShoppingList=function(_,_,searches) sent=searches end}}}
F.Print=function() end
F.ExportCoverage({["Elixir of the Grizzly"]=3,["Juju Power"]=0})
assert(#sent==1)
print("History, overlaps and export OK")

-- Exercise the real snapshot loader with an older character database.
local G={}
C_Timer={NewTicker=function() end}
SlashCmdList={}
strtrim=function(s) return s:match("^%s*(.-)%s*$") end
for _,file in ipairs({"Data","Core","Rules","Planner"}) do
    assert(loadfile(file..".lua"))("ForeverPrep",G)
end
G.Print=function() end
G.RefreshAll=function() end
local legacy={selectedClass="PALADIN",selectedSpec="ret",slotChoices={str="elix_grizzly"},
    raidComp={ai=false},combatEnabled={},buffEnabled={},targets={},ahOverrides={}}
ForeverPrepCharDB=legacy
assert(G.SaveProfile("Raid"))
local saved=legacy.savedProfiles.Raid
local config,offense=G.Planner.settings(legacy)
offense.Strength=9
legacy.slotChoices.str=nil
legacy.selectedSpec="prot"
assert(G.LoadProfile("Raid"))
assert(legacy.selectedSpec=="ret" and legacy.slotChoices.str=="elix_grizzly")
assert(legacy.coverage==config and saved.slotChoices~=legacy.slotChoices)
assert(select(2,G.Planner.settings(legacy)).Strength==9)
ForeverPrepCharDB=db
print("Core profile round trip OK")

-- Compare every copper cap with an exhaustive search, including reversed slot order.
local subset={by.elix_gdef,by.elix_phalanx,by.elix_gfort,by.elix_grizzly,
    by.elix_mongoose,by.juju_power,by.elix_ferocity,by.elix_owl}
local oracle={}
for i,r in ipairs(subset) do r.cost=i*3+1 end
for mask=0,2^#subset-1 do
    local items,cost={},0
    for i,r in ipairs(subset) do
        if math.floor(mask/2^(i-1))%2==1 then
            items[#items+1]=r
            cost=cost+r.cost
        end
    end
    local score,_,reasons=P.evaluate(items,w)
    local valid=true
    for _,msg in pairs(reasons) do if msg:find("Exclusive") then valid=false end end
    if valid then oracle[cost]=math.max(oracle[cost] or 0,score) end
end
local high=0
for cap=0,120 do
    high=math.max(high,oracle[cap] or 0)
    local frontier=P.solve(subset,w,cap)
    assert(frontier[#frontier].cost<=cap)
    assert(math.abs(frontier[#frontier].score-high)<0.00001,"Budget "..cap)
end
print("121 budgets match exhaustive search")

local item={name="Oil",key="main",slot="main",channels={},qty=2,have=1,direct=250,entry={acquisition="ah"}}
local offhand=setmetatable({key="off",slot="off"},{__index=item})
local orders,list,kit,missing=P.shopping({item,offhand},{stock={}})
assert(kit==1000 and missing==750 and list.Oil==3)
local recipe={yield=2,mats={{name="Herb",qty=3},{name="Vial",qty=1}}}
item.recipe=recipe
item.craft=40
F.GetUnitMarketPrice=function(name)
    if name=="Vial" then return 20,"vendor" end
    return 20,"auctionator"
end
orders,list,kit,missing=P.shopping({item,offhand},{stock={Herb=2}})
assert(list.Oil==nil and list.Herb==4 and not list.Vial and missing==120 and kit==160)
item.craft=nil
item.direct=nil
local _,_,_,_,unknown,incomplete=P.shopping({item},{stock={}})
assert(unknown and incomplete)
assert(select(4,P.shopping({item},{stock={Oil=2}}))==0)
assert(P.quantity({kind="slot",slot="food",key="custom",charges=2},c)==5)
assert(P.quantity({kind="combat",key="pot_sapper",note="Instant"},
    {minutes=10,pulls=10,wipes=0,fight=30})==2)
print("Shared inventory, material batches, charges and cooldowns OK")

local market=F.GetUnitMarketPrice
F.GetUnitMarketPrice=function() return 500,"auctionator" end
F.ResolveItemID=function() return 42 end
Auctionator.API.v1.GetAuctionAgeByItemID=function(_,id) assert(id==42); return 8 end
assert(sample()==nil)
Auctionator.API.v1.GetAuctionAgeByItemID=function() error("Unsupported") end
assert(sample()==500)
F.GetUnitMarketPrice=market
print("Auctionator age and API fallback OK")

-- Exercise all modes with a complete simulated market and a real sort change.
time=nil
F.GetUnitMarketPrice=function(name) return #name*97,"auctionator" end
F.GetItemBagCountByName=function() return 0 end
db.selectedSpec="ret"
db.coverage.dual=1
db.coverage.zone=1
db.coverage.elemental=1
db.coverage.mode="Current"
for _,mode in ipairs({"Current","Economy","Balanced","Maximum"}) do
    assert(db.coverage.mode==mode)
    panel.Refresh(true)
    controls.Items()
    controls.Shopping()
    controls.Alternatives()
    controls.Stat()
    controls.Current()
end
assert(db.coverage.mode=="Current" and db.coverage.sort=="Stat")
local full=P.collect(c,db)
local started=os.clock()
local plans=P.solve(full,w,math.huge)
local lastCost,lastScore=-1,-1
for _,plan in ipairs(plans) do
    assert(plan.score>lastScore and plan.cost>lastCost)
    assert(P.evaluate(plan.items,w)==plan.score)
    lastCost,lastScore=plan.cost,plan.score
end
print("Full catalog frontier",#plans,"seconds",os.clock()-started)

-- Check actual frame callbacks instead of relying on no-op frame methods.
local boxes,buttons,sliders,frames={},{},{},{}
local function widget()
    local obj={handlers={},text="",shown=true,fonts={}}
    function obj:SetScript(key,fn) self.handlers[key]=fn end
    function obj:SetText(text) self.text=text end
    function obj:GetText() return self.text end
    function obj:SetShown(show) self.shown=show end
    function obj:CreateFontString()
        local font=widget()
        self.fonts=self.fonts or {}
        self.fonts[#self.fonts+1]=font
        return font
    end
    function obj:CreateTexture() return widget() end
    function obj:GetEffectiveScale() return 1 end
    function obj:GetCenter() return 250,300 end
    function obj:GetWidth() return 1440 end
    function obj:GetHeight() return 900 end
    function obj:SetTextColor(r,g,b) self.color={r,g,b} end
    function obj:Show() self.shown=true end
    function obj:Hide() self.shown=false end
    function obj:SetMinMaxValues(min,max) self.minimum=min; self.maximum=max end
    function obj:SetValue(v)
        self.value=math.min(self.maximum,math.max(self.minimum,v))
        if self.handlers.OnValueChanged then self.handlers.OnValueChanged(self,self.value) end
    end
    return setmetatable(obj,{__index=function(_,k) if k~="data" then return stub[k] end end})
end
function CreateFrame(kind)
    local f=widget()
    if kind=="Frame" then frames[#frames+1]=f end
    if kind=="Slider" then sliders[#sliders+1]=f end
    if kind=="EditBox" then boxes[#boxes+1]=f end
    if kind=="Button" then buttons[#buttons+1]=f end
    return f
end
UIParent=widget()
local live=F.BuildCoverage(stub,button)
live.Refresh(true)
controls.Settings()
local function edit(i,input)
    boxes[i]:SetText(input)
    boxes[i].handlers.OnEnterPressed(boxes[i])
end
assert(not buttons[9].data)
for i=1,8 do assert(not buttons[i].data.title:lower():find("budget")) end
edit(5,"1")
assert(c.zone==1 and not c.gold)
edit(1,"0")
assert(c.minutes==1)
edit(1,"120")
edit(2,"15")
assert(c.pulls==15 and c.minutes==120)
controls.Items()
local first=buttons[1].data
assert(first and first.action)
edit(1,"12")
assert(c.stock[by.elix_grizzly.name]==12)
edit(1,"")
assert(c.stock[by.elix_grizzly.name]==nil)
controls.Weights()
local stat=buttons[1].data.title:match("^(%S+)")
edit(1,"1.25")
assert(c.weights["PALADIN/ret"][stat]==1.25)
controls.Plans()
assert(buttons[1].data.title:find("Current") and buttons[1].data.title:find("Total"))
assert(buttons[2].data.title:find("Total"))
assert(buttons[2].data.title:find("Economy"))
assert(buttons[3].data.title:find("Balanced") and buttons[4].data.title:find("Maximum"))
assert(buttons[2].data.cost<buttons[3].data.cost and buttons[3].data.cost<buttons[4].data.cost)
local previewItems=buttons[2].data.items
buttons[2].handlers.OnClick(buttons[2])
assert(c.mode=="Current" and not c.gold)
local selectedNames={}
for _,item in ipairs(previewItems) do selectedNames[item.name]=true end
assert(buttons[1].data and selectedNames[buttons[1].data.items[1].name])
assert(db.slotChoices.str=="elix_grizzly")
controls.Current()
controls.Settings()
local minutes=c.minutes
function InCombatLockdown() return true end
controls.Settings()
edit(1,"999")
assert(c.minutes==minutes and not c.stock[by.elix_grizzly.name])
function InCombatLockdown() return false end
print("Settings, kit selection, weight, inventory and combat callbacks OK")

F.IsCombatEnabled=function(key) return key:match("^pot_")~=nil end
F.GetTarget=function(entry) return entry.defaultTarget end
c.engineering=1
local all,current=P.collect(c,db)
local lookup={}
for _,r in ipairs(all) do lookup[r.key]=r end
assert(lookup.pot_darkrune.slot==lookup.pot_demrune.slot)
assert(lookup.pot_darkrune.slot~=lookup.pot_frenzy.slot)
assert(lookup.pot_sapper.slot~=lookup.pot_frenzy.slot)
local _,_,cd=P.evaluate(current,w)
assert(cd.pot_demrune and cd.pot_demrune:find("Exclusive"))
assert(lookup.pot_mrage.block)
local locked=F.CATALOG_BY_KEY.elix_phalanx
assert(locked.locksSlot==by.elix_gdef.slot)
assert(F.GetRecipe(by.elix_grizzly.name).mats[2].qty==2)
print("Combat groups, class checks and hotfix recipes OK")

-- Verify quantities and the exact-match contract of the public shopping adapter.
local captured
Auctionator.API.v1.ConvertToSearchString=function(_,query)
    captured=query
    return query.searchString.." x"..query.quantity
end
F.ExportCoverage({Oil=2,Stone=0})
assert(captured.quantity==2 and captured.isExact==true and sent[1]=="Oil x2")
local old=sent
function InCombatLockdown() return true end
F.ExportCoverage({Oil=4})
assert(old==sent)
function InCombatLockdown() return false end
assert(P.quantity(by.mh_wiz.entry,{minutes=120,wipes=0})==1)
assert(P.quantity(by.mh_wiz.entry,{minutes=180,wipes=0})==2)
local catalogCount=0
for _,e in ipairs(F.CATALOG) do
    if e.kind=="slot" then
        catalogCount=catalogCount+1
        assert(F.effects[e.key] or e.key:match("_poison"),e.key)
    end
end
for key in pairs(F.effects) do assert(F.CATALOG_BY_KEY[key],key) end
assert(catalogCount>70)
print("Catalog, charges, exact quantities and combat export OK")

-- A full scan must work even when no preset is loaded and bags are full.
local previousCustom=db.customItems
db.customItems={
    {kind="custom",key="test_a",name="Test Draught",enabled=false,acquisition="ah"},
    {kind="custom",key="test_b",name="TEST DRAUGHT",enabled=true,acquisition="ah"},
    {kind="custom",key="test_c",name="Test Aura",isBuffOnly=true},
}
ForeverPrepDB={learnedRecipes={["test draught"]={mats={{name="Test Leaf",qty=1},{name="Crystal Vial",qty=1}}}}}
local original=F.GetActiveConsumablesDeduplicated
F.GetActiveConsumablesDeduplicated=function() error("Full pricing must not depend on tracked rows") end
local names=F.PriceCheckNames()
local found={}
for i,name in ipairs(names) do
    assert(not found[name:lower()] and not F.VENDOR_MATS[name:lower()])
    found[name:lower()]=true
    if i>1 then assert(names[i-1]<name) end
end
assert(found["test draught"] and found["test leaf"] and not found["test aura"])
local function included(name) assert(found[name:lower()],name) end
for _,e in ipairs(F.CATALOG) do
    if e.kind~="buff" and not e.isBuffOnly then
        local recipe=e.turnin
        if e.acquisition=="ah" then
            included(e.name)
            recipe=F.GetRecipe(e.name)
        elseif e.acquisition=="vendor" or e.acquisition=="farm" then
            assert(not found[e.name:lower()],e.name)
        end
        for _,m in ipairs(recipe and recipe.mats or {}) do
            if not F.VENDOR_MATS[m.name:lower()] then included(m.name) end
        end
    end
end
local seen={}
for _,row in ipairs(F.CatalogPriceRows()) do
    assert(not seen[row.name:lower()] and row.missing==0)
    seen[row.name:lower()]=true
end
assert(seen["test draught"] and not seen["test aura"])
local listName,queries
Auctionator.API.v1.ConvertToSearchString=function(_,q)
    assert(q.isExact and not q.quantity)
    return q.searchString
end
Auctionator.API.v1.CreateShoppingList=function(_,name,items) listName=name; queries=items end
assert(F.RunPriceCheckScan() and listName:find("Full Catalog") and #queries==#names)
for i,name in ipairs(names) do assert(queries[i]==name) end
F.GetActiveConsumablesDeduplicated=function() return {{entry=by.elix_grizzly.entry}} end
assert(F.RunPriceCheckScan(true) and not listName:find("Full Catalog") and #queries<#names)
F.GetActiveConsumablesDeduplicated=original
db.customItems=previousCustom
print("Catalog scan, recipes, turn-ins, deduplication and preset scan OK",#names)
print("Built-in shopping searches",#F.PriceCheckNames())

local legacyConfig={coverage={mode="Custom",gold=100,stock={Oil=5},weights={},sort="Stat"}}
local migrated=P.settings(legacyConfig)
assert(migrated.mode=="Current" and migrated.gold==nil and migrated.stock.Oil==5)
local tiers={{items={},score=0},{items={by.elix_grizzly},score=61},
    {items={by.elix_mongoose},score=91},{items={by.elix_owl},score=100}}
assert(P.recommend(tiers,"Economy")==tiers[2])
assert(P.recommend(tiers,"Balanced")==tiers[3])
assert(P.recommend(tiers,"Maximum")==tiers[4])
local chosenKey=by.elix_grizzly.key
local selection={[chosenKey]=true}
local function reprice(unit)
    return P.preview(selection,{{key=chosenKey,name="Kit",qty=2,direct=unit,have=0,
        slot="str",entry={acquisition="ah"},channels={}}})
end
assert(select(3,P.shopping(reprice(300),c))==600)
assert(select(3,P.shopping(reprice(700),c))==1400)
assert(select(5,P.shopping(reprice(nil),c)))
print("Legacy mode migration and kit repricing OK")

-- Simulate two successive scans of the same item on the same day.
time=function() return 5000000 end
Auctionator.API.v1.GetAuctionAgeByItemID=function() return 0 end
local latest=1234
F.GetUnitMarketPrice=function() return latest,"auctionator" end
assert(sample()==1234)
latest=9000
assert(sample()==9000)
assert(not c.gold)
print("Latest scan wins over local price history OK")

-- Freeze the per-item reference independently of the optimizer and UI.
local maxima={
    AP=40,Agility=25,Armor=500,AvoidanceReduction=2,Crit=2,Fire=40,Frost=15,
    HP5=20,Haste=2,Healing=44,Health=1200,Hit=2,Holy=40,Intellect=30,
    MP5=20,Mana=2000,Nature=40,Resistance=25,Shadow=40,Spell=150,Spirit=25,
    Stamina=30,Strength=30,Weapon=8,
}
local function summarize(candidates,items)
    local _,_,why=P.evaluate(items,w)
    return P.singleItemBonuses(candidates,items,why)
end
local selected={by.elix_grizzly,by.elix_mongoose,by.food_squid,by.mh_elem_stone}
local reference=summarize(full,selected)
local expectedCount=0
for stat,amount in pairs(maxima) do
    expectedCount=expectedCount+1
    assert(reference[stat] and reference[stat].best==amount,stat)
    local verified=false
    for _,r in ipairs(reference[stat].options) do
        if F.effects[r.key][stat]==amount then verified=true end
    end
    assert(verified,stat)
end
for stat in pairs(reference) do assert(maxima[stat],stat) end
assert(reference.Crit.current==2 and reference.Crit.best==2)
assert(reference.Agility.current==25 and reference.Strength.current==25)
assert(reference.AP.current==0 and reference.Expertise==nil)
assert(select(2,P.evaluate(selected,w)).Crit==5)
local raid=summarize(all,{lookup.pot_stoneshield,lookup.elix_phalanx,lookup.pot_frenzy})
assert(raid.Armor.current==500 and raid.Armor.best==500)
assert(raid.AP.current==0 and raid.AP.best==40)
local limited=summarize(rows,{by.food_squid})
assert(limited.Crit.current==1 and limited.Crit.best==2)
assert(limited.Stamina.best==25 and not limited.Haste and not limited.Hit)
assert(summarize(rows,{by.elix_gdef}).Armor.current==450)

-- Test all 24 displayed cells and the return to a single-column editable tab.
db.slotChoices={str="elix_grizzly",agi="elix_mongoose",food="food_squid",mh_temp="mh_elem_stone"}
F.IsCombatEnabled=function() return false end
db.coverage.mode="Current"
db.coverage.sort="Stat"
db.coverage.zone=1
local view=F.BuildCoverage(stub,button)
view.Refresh(true)
local offset=#buttons-24
local seenStats={}
for i=1,24 do
    local b=buttons[offset+i]
    assert(b.shown and b.data and b.data.amount,i)
    assert(not b.data.title:find("Weight") and not b.data.title:find("Expertise"))
    assert(not b.data.amount:match("/ 0%%?$"))
    assert(not boxes[offset+i].shown)
    seenStats[b.data.title]=b.data
end
assert(seenStats.Crit.amount=="2% / 2%" and seenStats.Crit.state=="Covered")
assert(seenStats.AP.amount=="0 / 40" and seenStats.Agility.amount=="25 / 25")
assert(seenStats.Armor.amount=="0 / 500")
assert(seenStats.Crit.focus=="Crit" and #seenStats.Crit.items>=2)
controls.Weights()
for i=13,24 do assert(not buttons[offset+i].shown) end
assert(boxes[offset+1].shown)
controls.Stats()
assert(buttons[offset+24].shown and not boxes[offset+1].shown)
print("Single-item maxima, 24 visible stats, hidden empty stats and unchanged kit totals OK")

-- Match every numeric preparation effect to an amount in its catalog tooltip.
local checkedEffects=0
for _,entry in ipairs(F.CATALOG) do
    if entry.kind=="slot" and F.effects[entry.key] then
        local note=(entry.note or ""):gsub(",","")
        for stat,value in pairs(F.effects[entry.key]) do
            local expected=stat=="AvoidanceReduction" and -value or value
            local found=false
            for number in note:gmatch("[+-]?%d+") do
                if tonumber(number)==expected then found=true; break end
            end
            assert(found,entry.name.." / "..stat)
            checkedEffects=checkedEffects+1
        end
    end
end
print("Preparation bonuses checked against catalog notes",checkedEffects)

-- Compare actual unit prices and bag counts, independent of planning overrides.
local function pricedItem(row,price,have)
    local result={}
    for k,v in pairs(row) do result[k]=v end
    result.have=have or 0
    result.owned=999
    result.direct,result.unit,result.qty,result.cost=price,price,1,price
    result.recipe,result.craft=nil,nil
    return result
end
local small=pricedItem(by.food_squid,20,0)
local strong=pricedItem(by.elix_grizzly,12345,1)
local cheap=pricedItem(by.elix_mongoose,120,0)
local unknown=pricedItem(by.elix_owl,nil,1)
local ranking=F.CoverageComparison({small,strong,unknown,cheap},"Crit")
assert(#ranking==4 and ranking[1].name==cheap.name)
assert(ranking[1].bonus==2 and ranking[1].strength==1 and not ranking[1].inBags)
assert(ranking[2].inBags and ranking[2].price=="1g 23s 45c" and ranking[2].expense==1)
assert(ranking[3].price=="?" and not ranking[3].expense)
assert(ranking[4].bonus==1 and ranking[4].strength==0 and ranking[4].expense==0)
assert(ranking[1].effect:find("+2% Crit",1,true) and ranking[1].effect:find("+25 Agi",1,true))
assert(F.CoverageComparison({by.elix_phalanx})[1].effect:find("+500 Armor",1,true))
local critButton,armorButton
for i=1,24 do
    local b=buttons[offset+i]
    if b.data.focus=="Crit" then critButton=b end
    if b.data.focus=="Armor" then armorButton=b end
end
local oldFrames=#frames
critButton.handlers.OnEnter(critButton)
local tip=frames[#frames]
assert(#frames==oldFrames+1 and tip.shown and tip.fonts[4].text=="Unit price")
assert(tip.fonts[7].text:find("+2% Crit",1,true) and tip.fonts[6].text~="")
assert(tip.fonts[7].color[2]>tip.fonts[#seenStats.Crit.items*4+3].color[2])
critButton.handlers.OnLeave(critButton)
assert(not tip.shown)
armorButton.handlers.OnEnter(armorButton)
assert(#frames==oldFrames+1 and tip.shown and not tip.fonts[13].shown)
armorButton.handlers.OnLeave(armorButton)
print("Tooltip table, sorting, bag indicators, gradients and frame reuse OK")

-- Check the discrete tier model and cross-slot optimization.
assert(table.concat(P.tiers("Crit",reference.Crit),",")=="0,1,2")
assert(table.concat(P.tiers("Armor",reference.Armor),",")=="0,450,500")
local function optimize(pool,targets)
    return P.targetKit(pool,targets,c)
end
local function kitCost(pool,targets,price)
    local plan,errorText=optimize(pool,targets)
    assert(plan,errorText)
    assert(plan.cost==price,plan.cost)
    local result=summarize(pool,plan.items)
    for stat,target in pairs(targets) do assert(result[stat].current>=target) end
    return plan
end
local lion=pricedItem(by.elix_grizzly,140)
local power=pricedItem(by.juju_power,50)
local stone=pricedItem(by.mh_elem_stone,120)
local options={lion,power,stone,small}
assert(#kitCost(options,{Strength=25,Crit=2},140).items==1)
assert(#kitCost(options,{Strength=30,Crit=2},170).items==2)
assert(kitCost(options,{Crit=1},20).items[1]==small)
local fourGold=pricedItem(by.elix_grizzly,40000)
local oneGold=pricedItem(by.elix_mongoose,10000)
local twoGold=pricedItem(by.elix_arcane,20000)
fourGold.qty,oneGold.qty,twoGold.qty=8,10,7
local cheapCombo={fourGold,oneGold,twoGold}
assert(kitCost(cheapCombo,{Crit=2},10000).items[1]==oneGold)
assert(#kitCost(cheapCombo,{Crit=2,Spell=20},30000).items==2)
local hybrid=pricedItem(by.elix_grizzly,24000)
hybrid.channels.Spell={id="test/Spell",value=20}
cheapCombo[#cheapCombo+1]=hybrid
assert(#kitCost(cheapCombo,{Crit=2,Spell=20},24000).items==1)
assert(kitCost(cheapCombo,{Crit=2},10000).items[1]==oneGold)
assert(optimize(cheapCombo,{Crit=0,Spell=0}).cost==0)
assert(not optimize({small,pricedItem(by.food_raptor,99)},{Crit=1,Intellect=20}))
assert(kitCost(options,{Strength=25},50).items[1]==power)
assert(optimize(options,{}).cost==0)
assert(not optimize({small,pricedItem(by.oh_elem_stone,nil)},{Crit=2}))
assert(not optimize({pricedItem(by.elix_gfire,31),pricedItem(by.elix_holy,24)},{Holy=40,Fire=40}))
local blocked=pricedItem(by.elix_phalanx,1)
blocked.block="Unavailable"
assert(not optimize({blocked},{Armor=500}))
local tankChoices={pricedItem(by.elix_gdef,20),pricedItem(by.elix_gfort,15),pricedItem(by.elix_phalanx,40)}
assert(#kitCost(tankChoices,{Armor=450,Health=400},35).items==2)
assert(#kitCost(tankChoices,{Armor=500,Health=400},40).items==1)
local noPrices,reason=optimize({unknown},{Crit=2})
assert(not noPrices and reason:find("Missing prices"))
assert(kitCost({unknown,cheap},{Crit=2},120).partial)
assert(not optimize({by.pot_frenzy or lookup.pot_frenzy},{AP=80}))
print("Discrete tier search, joint bonuses, unavailable items, missing prices and locks OK")

-- Sliders must use integer positions, even on a fractional drag.
F.MarkProfileDirty=G.MarkProfileDirty
F.RefreshAll=function() view.Refresh(true) end
F.GetUnitMarketPrice=function(name) return name==strong.name and 123 or 100000,"auctionator" end
db.activeProfile="Raid"
local savedSlots=db.slotChoices
local function getSlider(stat)
    for i=1,24 do
        local b=buttons[offset+i]
        if b.data and b.data.focus==stat then return b.slider end
    end
    error(stat)
end
controls.Stats()
view.Refresh(true)
controls.Clear()
assert(view.summary.text:find("Minimum: 0g",1,true))
local slider=getSlider("Crit")
assert(slider.minimum==0 and slider.maximum==2 and slider.value==0)
slider.handlers.OnMouseWheel(slider,1)
assert(slider.value==1)
slider:SetValue(1.7)
assert(slider.value==2)
slider.handlers.OnMouseWheel(slider,1)
assert(slider.value==2)
local strengthSlider=getSlider("Strength")
local idx
for i,value in ipairs(strengthSlider.levels) do if value==25 then idx=i-1 end end
assert(idx)
strengthSlider:SetValue(idx)
local goals=c.goals["PALADIN/ret"]
assert(goals.Strength==25 and goals.Crit==2)
assert(view.summary.text:find("Minimum: 1s 23c",1,true),view.summary.text)
assert(db.slotChoices==savedSlots)
controls["Apply kit"]()
assert(db.slotChoices~=savedSlots and db.slotChoices.str==strong.key)
assert(db.profileDirty and db.slotChoices.agi==nil and db.slotChoices.food==nil)
assert(#select(2,P.collect(c,db))==1)
controls.Undo()
assert(db.slotChoices==savedSlots and db.slotChoices.agi==by.elix_mongoose.key)
controls.Clear()
assert(getSlider("Crit").value==0 and not next(goals))
controls["Apply kit"]()
assert(savedSlots==db.slotChoices)
getSlider("Holy"):SetValue(1)
getSlider("Fire"):SetValue(1)
controls["Apply kit"]()
assert(savedSlots==db.slotChoices)
db.selectedSpec="prot"
view.Refresh(true)
assert(getSlider("Fire").value==0)
db.selectedSpec="ret"
view.Refresh(true)
assert(getSlider("Fire").value==1)
controls.Clear()
print("Mouse wheel, snapping, per-spec goals, application, conflict protection and undo OK")

-- Live quote: one application, with the original build kept until Apply kit.
local quoteByName={[fourGold.name]=40000,[oneGold.name]=10000,[twoGold.name]=20000}
F.GetUnitMarketPrice=function(name) return quoteByName[name] or 150000,"auctionator" end
local function summaryHas(value)
    assert(view.summary.text:find("Minimum: "..value.."|r",1,true),view.summary.text)
end
view.Refresh(true)
summaryHas("0g")
getSlider("Crit"):SetValue(2)
summaryHas("1g")
getSlider("Spell"):SetValue(1)
summaryHas("3g")
assert(db.slotChoices==savedSlots)
quoteByName[fourGold.name]=5000
view.Refresh(true)
summaryHas("2g 50s")
assert(db.slotChoices==savedSlots)
controls.Clear()
summaryHas("0g")
assert(db.slotChoices==savedSlots)
local crude=pricedItem(by.elix_grizzly,52000)
crude.recipe={yield=3}
crude.craft=12000
assert(kitCost({crude},{Crit=2},36000))
crude.direct=20000
assert(kitCost({crude},{Crit=2},20000))
local oneProvider=kitCost({strong},{Strength=25,Crit=2},12345)
assert(#oneProvider.items==1)
local gameCombat=InCombatLockdown
InCombatLockdown=function() return true end
assert(not P.applyTargets(db,oneProvider) and db.slotChoices==savedSlots)
InCombatLockdown=gameCombat
print("Live single-application minimum: 0g, 1g, 3g, 2g 50s, 0g. Batch and combat checks OK")

-- Cross-check the minimum against every subset of an independently priced pool.
local benchmark={fourGold,oneGold,twoGold,hybrid,small,power,stone,pricedItem(by.food_raptor,6000)}
local feasible={}
for mask=0,2^#benchmark-1 do
    local bonus,slots,cost={}, {},0
    local valid=true
    for i,r in ipairs(benchmark) do
        if math.floor(mask/2^(i-1))%2==1 then
            if slots[r.slot] then valid=false; break end
            slots[r.slot]=true
            cost=cost+r.direct
            for stat,ch in pairs(r.channels) do bonus[stat]=math.max(bonus[stat] or 0,ch.value) end
        end
    end
    if valid then feasible[#feasible+1]={cost=cost,stats=bonus} end
end
local goalCount=0
for _,crit in ipairs({0,1,2}) do
    for _,strength in ipairs({0,25,30}) do
        for _,spell in ipairs({0,20}) do
            for _,int in ipairs({0,20}) do
                local target={Crit=crit,Strength=strength,Spell=spell,Intellect=int}
                local best=math.huge
                for _,v in ipairs(feasible) do
                    local meets=true
                    for k,n in pairs(target) do if (v.stats[k] or 0)<n then meets=false end end
                    if meets then best=math.min(best,v.cost) end
                end
                local match=optimize(benchmark,target)
                assert((match and match.cost or math.huge)==best)
                goalCount=goalCount+1
            end
        end
    end
end
print("Slider combinations match exhaustive single-set pricing",goalCount)

-- Without a market, an unknown price must never appear as a free kit.
F.GetUnitMarketPrice=function() return nil,"none" end
db.coverage.history={}
view.Refresh(true)
getSlider("Crit"):SetValue(2)
assert(view.summary.text:find("Missing prices",1,true))
controls["Apply kit"]()
assert(db.slotChoices==savedSlots)
controls.Clear()
summaryHas("0g")
print("Unknown-price preview and unchanged preset OK")

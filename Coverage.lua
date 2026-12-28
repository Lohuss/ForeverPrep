local _, FP = ...
local P=FP.Planner
local function money(v)
    if not v then return "?" end
    if v<100 then return string.format("%dc",math.ceil(v)) end
    if v<10000 then return string.format("%.2fs",v/100) end
    return string.format("%.2fg",v/10000)
end
local function totalPrice(cost,partial)
    if partial and cost==0 then return "Unknown" end
    cost=math.ceil(cost)
    local gold=math.floor(cost/10000)
    local silver=math.floor(cost/100)%100
    local copper=cost%100
    return string.format("%dg %02ds %02dc",gold,silver,copper)..(partial and " + ?" or "")
end

local function label(parent,x,y,width)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f:SetPoint("TOPLEFT",x,y)
    f:SetSize(width,18)
    f:SetJustifyH("LEFT")
    f:SetWordWrap(false)
    return f
end

function FP.BuildCoverage(parent,button)
    local p=CreateFrame("Frame",nil,parent)
    p:SetPoint("TOPLEFT",14,-186)
    p:SetPoint("BOTTOMRIGHT",-14,52)
    local filter="All"
    local page,index,lines,inputs,shopping="Stats",1,{},{},{}
    local c,w,spec,rows,chosen,front
    local preview
    local function draw()
        local items
        if preview then items=P.preview(preview,rows)
        elseif c.mode=="Current" then items=chosen
        else items=P.recommend(front,c.mode).items end
        local score,stats,why=P.evaluate(items,w)
        local activeItems={}
        for _,r in ipairs(rows) do
            if r.active and not r.entry.weaponSlot then activeItems[#activeItems+1]=r end
        end
        local _,activeStats=P.evaluate(activeItems,w)
        local orders,searches,kit,left,unknown,missingPrice=P.shopping(items,c)
        local count,excluded=0,0
        for _,candidate in ipairs(rows) do
            if not candidate.block and not candidate.cost and next(candidate.channels) then excluded=excluded+1 end
        end
        shopping=searches
        local list={}
        local function add(title,tip,action,cost,gain)
            if page=="Stats" and filter~="All" and not title:find(filter,1,true) then return end
            list[#list+1]={title=title,tip=tip,action=action,cost=cost,gain=gain or 0}
        end
        for _,r in ipairs(items) do
            if why[r.key] then count=count+1 end
        end
        if page=="Shopping" then
            for name,line in pairs(orders) do
                if line.qty>0 then
                    local cost=line.unit and line.qty*line.unit
                    add(name.."   x"..line.qty.."    "..money(cost).."    "..line.method,line.note,nil,cost)
                end
            end
            if not next(list) then add("No missing items","All planned quantities are available.") end
        end
        local statNames={}
        for _,r in ipairs(rows) do for stat in pairs(r.channels) do statNames[stat]=true end end
        for stat in pairs(w) do statNames[stat]=true end
        local covered,total=0,0
        for stat in pairs(statNames) do
            local best,names,options=0,{},{}
            local price,priority=nil,P.weight(w,stat)
            local active,contributors={},{}
            local maxima={}
            for _,r in ipairs(rows) do
                local ch=r.channels[stat]
                if ch and r.active then active[#active+1]=r.name end
                if ch and not r.block and ch.value>0 then
                    local group=r.slot=="armor" and "armor" or r.entry.kind=="combat" and r.slot or ch.id
                    local old=maxima[group] or 0
                    if ch.value>old then
                        best=best+ch.value-old
                        maxima[group]=ch.value
                        names[group]=r.name
                    end
                    if r.cost and (not price or r.cost<price) then price=r.cost end
                    local status=r.active and "Active" or "Inactive"
                    options[#options+1]=string.format("%s +%.2f    %s    %s/h    Owned %d    %s",
                        r.name,ch.value,money(r.unit),money(r.cost and r.cost*60/c.minutes),r.owned,status)
                end
            end
            for _,item in ipairs(items) do
                local ch=item.channels[stat]
                if ch and ch.value~=0 and not item.block and not (why[item.key] or ""):find("Exclusive") and not (why[item.key] or ""):find("Shared "..stat.." ") then
                    contributors[#contributors+1]=item.name
                end
            end
            local current=stats[stat] or 0
            local state="Not applicable"
            if best>0 then
                if P.weight(w,stat)>0 then total=total+1 end
                state="Missing"
                if current>=best then state="Covered"; if P.weight(w,stat)>0 then covered=covered+1 end
                elseif current>0 then state="Partial" end
            end
            if page=="Stats" or page=="Weights" then
                local providers={}
                for _,name in pairs(names) do providers[#providers+1]=name end
                local title=string.format("%-18s   %.1f / %.1f    %s    %s    Weight %g",stat,current,best,
                    best>0 and math.floor(current*100/best).."%" or "-",state,w[stat] or 0)
                local detail="Selected: "..table.concat(contributors,", ")..
                    "\nDetected bonus: "..(activeStats[stat] or 0).."    Active: "..table.concat(active,", ")
                if #active>0 then title=title.."   Active" end
                if stat=="Threat" or stat=="Mitigation" then
                    detail=stat=="Threat" and "Extra weight for Holy and general spell damage." or "Extra weight for armor, health and stamina."
                end
                add(title,detail.."\nBest: "..table.concat(providers,", ").."\n"..table.concat(options,"\n"),
                    page=="Weights" and function(value) w[stat]=value end or nil,price,priority)
            end
        end
        if page=="Items" and #items==0 then
            add("No items in this kit",c.mode=="Current" and "Select consumables or load a preset." or "Check prices, restrictions and stat weights.")
        end
        if page=="Items" or page=="Alternatives" then
            for _,r in ipairs(page=="Items" and items or rows) do
                local gain,value,saving,reason=P.swap(items,r,w)
                if page=="Items" then
                    local without={}
                    for _,other in ipairs(items) do
                        if other.key~=r.key then without[#without+1]=other end
                    end
                    gain=score-P.evaluate(without,w)
                    value=score
                    saving=nil
                end
                local have=r.owned
                local status=(why[r.key] or reason) and "Overlap" or ""
                if not next(r.channels) or r.block then status="Not applicable"
                elseif gain<=0 then status="Redundant" end
                if have==0 and page=="Items" then status=status.." Out of stock" end
                if r.block then status=r.block end
                if saving and saving>0 and value>=score then status="Save "..money(saving).." "..status end
                local hourly=r.cost and r.cost*60/c.minutes
                local replacement=r.slot=="flask" or r.entry.bagOnly
                local wipeCost=replacement and 0 or r.unit and r.unit/FP.ApplicationCount(r.entry)
                local aura=r.active and "Active" or "Inactive"
                if type(r.active)=="number" and r.active>=0 then
                    aura=aura.." ("..math.ceil(r.active).."s remaining)"
                end
                if r.entry.weaponSlot then aura=r.active and "Weapon enchanted, type unknown" or "Weapon unenchanted" end
                local tip=(r.entry.note or r.name).."\n"..aura.."\n"..(why[r.key] or reason or "Independent contribution")..
                    "\nBuy "..money(r.buy).." ("..r.source..")   Craft / turn-in "..money(r.craft).."   "..r.freshness..
                    "\nKit unit: "..money(r.unit).."   Method: "..r.method.."   Swap score: "..string.format("%+.2f",value-score)..
                    "\nReplacement: "..money(wipeCost).."   Source: "..r.entry.acquisition..
                    "\nScore per gold: "..(r.cost and r.cost>0 and string.format("%.2f",gain*10000/r.cost) or "?")..
                    "\nStock: "..r.bagSource..". Enter owned quantity or clear to use bags."
                add(string.format("%s   %d/%d   %s   %s/h   +%.1f   %s %s",r.name,have,r.qty,money(r.unit),money(hourly),gain,status,r.active and (r.entry.weaponSlot and "Enchanted" or "Active") or ""),
                    tip,function(v) c.stock[r.name]=v and math.floor(v) end,r.cost,gain)
            end
        elseif page=="Plans" then
            local function showPlan(label,combo)
                local names,keys={},{}
                for _,r in ipairs(combo) do
                    keys[r.key]=true
                    names[#names+1]=r.qty.."x "..r.name
                end
                local _,_,cost,_,partial=P.shopping(combo,c,true)
                local points=P.evaluate(combo,w)
                local title=string.format("%-15s   Total %s    Score %.1f    %s",
                    label,totalPrice(cost,partial),points,table.concat(names,", "))
                add(title,table.concat(names,"\n"),function()
                    preview=label~="Current" and keys or nil
                    c.mode="Current"
                    page="Items"
                    index=1
                end,not partial and cost or nil,points)
            end
            if #chosen>0 then showPlan("Current",chosen) end
            local tiers={}
            for _,mode in ipairs({"Economy","Balanced","Maximum"}) do
                local v=P.recommend(front,mode)
                if #v.items>0 and not tiers[v] then
                    tiers[v]=true
                    showPlan(mode,v.items)
                end
            end
            for _,v in ipairs(front) do
                if #v.items>0 and not tiers[v] then showPlan("Alternative",v.items) end
            end
            if #front==1 and #front[1].items==0 then
                add("No priced recommendations. Use Scan all, run the list in Auctionator, then Refresh.",
                    "Check item prices, conditions and stat weights.")
            end
        elseif page=="Settings" then
            for _,field in ipairs({"minutes","pulls","wipes","fight","zone","dual","elemental","engineering"}) do
                local titles={minutes="Raid minutes",pulls="Pulls",wipes="Wipes",fight="Fight seconds",
                    zone="Hyjal / Barrow (1 = yes)",dual="Off-hand weapon (1 = yes)",elemental="Elementals (1 = yes)",engineering="Engineering available (1 = yes)"}
                add(titles[field].."     "..c[field],"Enter a number and press Enter.",function(v)
                    if v then
                        local min=(field=="minutes" or field=="fight" or field=="pulls") and 1 or 0
                        if field=="zone" or field=="dual" or field=="elemental" or field=="engineering" then c[field]=math.min(1,math.floor(v))
                        else c[field]=math.max(min,math.floor(v)) end
                    end
                end)
            end
        end
        if page~="Settings" and (page~="Plans" or c.sort~="Stat") then
            local function metric(a)
                if c.sort=="Cost" then return -(a.cost or math.huge) end
                if c.sort=="Priority" then return a.gain end
                if c.sort=="Efficiency" then return a.gain/math.max(1,a.cost or math.huge) end
                return 0
            end
            table.sort(list,function(a,b)
                if metric(a)==metric(b) then return a.title<b.title end
                return metric(a)>metric(b)
            end)
        end
        p.summary:SetText(string.format("%s   %d/%d covered    Kit %s    Missing %s    Score %.1f    Conflicts %d",
            spec,covered,total,totalPrice(kit,unknown),totalPrice(left,missingPrice),score,count))
        p.mode:SetText(preview and "Selected plan" or c.mode)
        p.sort:SetText(c.sort)
        index=math.max(1,math.min(index,math.max(1,math.ceil(#list/12))))
        local hint=page=="Items" and "Owned / need   Unit   Hourly   Marginal score" or
            page=="Stats" and "Selected / best   Coverage   Status   Weight" or
            page=="Plans" and "Click to preview. Estimated prices." or
            page=="Shopping" and "After inventory and material deductions" or "Hover for details"
        if (page=="Plans" or c.mode~="Current") and excluded>0 then
            hint=excluded.." unpriced candidates excluded. "..hint
        end
        p.counter:SetText(page.."   "..index.." / "..math.max(1,math.ceil(#list/12)).."     "..hint)
        for i,b in ipairs(lines) do
            local a=list[(index-1)*12+i]
            b.data=a
            b:SetShown(a~=nil)
            if a then
                b.label:SetText(a.title)
                b.label:SetTextColor(1,1,1)
                if a.title:find("Out of stock") or a.title:find("Missing") then
                    b.label:SetTextColor(1,0.42,0.46)
                elseif a.title:find("Partial") or a.title:find("Overlap") then
                    b.label:SetTextColor(1,0.76,0.25)
                elseif a.title:find("Covered") or a.title:find("Save ") then
                    b.label:SetTextColor(0.35,0.90,0.64)
                end
                inputs[i]:SetShown(a.action~=nil and page~="Plans")
                if not inputs[i]:HasFocus() then inputs[i]:SetText("") end
            end
        end
    end
    local previous
    function p.Refresh(force)
        if InCombatLockdown() then return end
        if force~=true then
            for _,box in ipairs(inputs) do if box:HasFocus()==true then return end end
        end
        if force==true then
            FP.ScanBags()
            if FP.ScanAuras then FP.ScanAuras() end
        end
        c,w,spec=P.settings(ForeverPrepCharDB)
        rows,chosen=P.collect(c,ForeverPrepCharDB)
        local fingerprint={spec,c.mode,tostring(c.ai),tostring(c.fort),tostring(c.spirit),c.fight}
        for _,r in ipairs(rows) do
            fingerprint[#fingerprint+1]=r.key..tostring(r.cost)..tostring(r.block)..r.qty
        end
        for stat,value in pairs(w) do fingerprint[#fingerprint+1]=stat..value end
        local key=table.concat(fingerprint,",")
        if c.mode=="Current" and page~="Plans" then
            front={{items=chosen}}
            previous=nil
        elseif force==true or previous~=key then
            front=P.solve(rows,w)
            previous=key
        end
        draw()
    end
    local function control(x,y,width,title,fn)
        local b=button(p,width,23,title,function()
            if c and not InCombatLockdown() then fn() end
        end)
        b:SetPoint("TOPLEFT",x,y)
        return b
    end
    for i,name in ipairs({"Stats","Items","Alternatives","Plans","Settings","Weights","Shopping"}) do
        control((i-1)*105,0,101,name,function() page=name; index=1; if page=="Plans" then p.Refresh(true) else draw() end end)
    end
    local function cycle(key,values)
        for i,v in ipairs(values) do if c[key]==v then c[key]=values[i%#values+1]; break end end
        index=1
        p.Refresh()
    end
    p.mode=control(0,-28,152,"Current",function()
        if preview then
            preview=nil
            p.Refresh(true)
        else
            cycle("mode",{"Current","Economy","Balanced","Maximum"})
        end
    end)
    p.sort=control(158,-28,105,"Stat",function() cycle("sort",{"Stat","Cost","Priority","Efficiency"}) end)
    control(269,-28,90,"Refresh",function() p.Refresh(true) end)
    control(365,-28,73,"Scan all",function() FP.RunPriceCheckScan() end)
    control(442,-28,67,"Buy list",function() FP.ExportCoverage(shopping) end)
    control(515,-28,65,"Prev",function() index=index-1; draw() end)
    control(585,-28,65,"Next",function() index=index+1; draw() end)
    control(656,-28,78,"Reset bags",function() c.stock={}; p.Refresh(true) end)
    p.summary=label(p,3,-54,736)
    p.counter=label(p,3,-74,730)
    local filterButton
    filterButton=control(530,-71,202,"Filter: All",function()
        local nextFilter={All="Missing",Missing="Partial",Partial="Covered",Covered="All"}
        filter=nextFilter[filter]
        filterButton:SetText("Filter: "..filter)
        page="Stats"
        index=1
        draw()
    end)
    for i=1,12 do
        local b=CreateFrame("Button",nil,p)
        lines[i]=b
        b:SetPoint("TOPLEFT",0,-94-(i-1)*26)
        b:SetSize(734,25)
        b.label=label(b,5,-3,655)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b:SetScript("OnEnter",function(self)
            if not self.data then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:AddLine(self.data.title,1,0.82,0,true)
            GameTooltip:AddLine(self.data.tip or self.data.title,1,1,1,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        b:SetScript("OnClick",function(self)
            if page=="Plans" and self.data and self.data.action and not InCombatLockdown() then
                self.data.action()
                p.Refresh(true)
            end
        end)
        local box=CreateFrame("EditBox",nil,b,"InputBoxTemplate")
        inputs[i]=box
        box:SetAutoFocus(false)
        box:SetSize(62,21)
        box:SetPoint("RIGHT",-4,0)
        box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed",function(self)
            local v=tonumber(self:GetText())
            self:ClearFocus()
            if b.data and b.data.action and not InCombatLockdown() and self:GetText()=="" and (page=="Items" or page=="Alternatives") then
                b.data.action(nil)
                p.Refresh(true)
            elseif b.data and b.data.action and not InCombatLockdown() and v and v>=0 and v<=1000000 then b.data.action(v); p.Refresh(true) end
        end)
    end
    return p
end

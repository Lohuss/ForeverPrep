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

local percentStats={Crit=true,Hit=true,Haste=true,AvoidanceReduction=true}
local statLabels={AvoidanceReduction="Dodge / parry reduction",Spell="Spell Damage",
    Weapon="Weapon Damage",Healing="Healing Power"}
local function statValue(stat,value)
    return string.format("%g",value)..(percentStats[stat] and "%" or "")
end

-- Each column is a font region, so alignment is independent of glyph widths.
local effectNames={Spell="Spell dmg",Weapon="Weapon dmg",AvoidanceReduction="Dodge/parry",
    Healing="Healing",Strength="Str",Agility="Agi",Intellect="Int",Stamina="Sta",Spirit="Spi",
    Shadow="Shadow dmg",Fire="Fire dmg",Nature="Nature dmg",Frost="Frost dmg",Holy="Holy dmg"}
local function effectText(r,focus)
    local effects=FP.effects[r.key] or {}
    local parts,other={},{}
    local function append(stat,n)
        if stat=="AvoidanceReduction" then n=-n end
        local sign=n>0 and "+" or ""
        parts[#parts+1]=sign..statValue(stat,n).." "..(effectNames[stat] or stat)
    end
    if focus then append(focus,r.channels[focus].value) end
    for stat in pairs(effects) do
        if stat~=focus then other[#other+1]=stat end
    end
    table.sort(other)
    for _,stat in ipairs(other) do append(stat,effects[stat]) end
    if #parts>0 then return table.concat(parts,"   ") end
    return ((r.entry.note or "Unknown"):gsub("%s*%b()",""))
end

local function priceText(price)
    if not price or price<=0 then return "?" end
    local copper=math.ceil(price)
    local parts={}
    if copper>=10000 then parts[#parts+1]=math.floor(copper/10000).."g" end
    if copper%10000>=100 then parts[#parts+1]=(math.floor(copper/100)%100).."s" end
    if copper%100>0 then parts[#parts+1]=(copper%100).."c" end
    return table.concat(parts," ")
end

-- Compare strength only within the same stat and prices only within this table.
function FP.CoverageComparison(items,focus)
    local result={}
    local low,high=math.huge,0
    local minBonus,maxBonus=math.huge,0
    for _,r in ipairs(items) do
        local bonus=focus and r.channels[focus].value
        local price=r.unit and r.unit>0 and r.unit or nil
        local name=r.entry.weaponSlot and (r.name.." ("..r.entry.weaponSlot..")") or r.name
        result[#result+1]={name=name,effect=effectText(r,focus),unit=price,price=priceText(price),
            inBags=(r.have or 0)>0,bonus=bonus}
        if price then low=math.min(low,price); high=math.max(high,price) end
        if bonus then minBonus=math.min(minBonus,bonus); maxBonus=math.max(maxBonus,bonus) end
    end
    if focus then
        table.sort(result,function(a,b)
            if a.bonus~=b.bonus then return a.bonus>b.bonus end
            if a.unit~=b.unit then return (a.unit or math.huge)<(b.unit or math.huge) end
            return a.name<b.name
        end)
    end
    for _,line in ipairs(result) do
        if line.bonus then
            line.strength=maxBonus==minBonus and 1 or (line.bonus-minBonus)/(maxBonus-minBonus)
        end
        if line.unit then
            line.expense=high==low and 0 or (line.unit-low)/(high-low)
        end
    end
    return result
end

local function comparisonFrame(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:EnableMouse(false)
    f:Hide()
    local function fill(y,height,red,green,blue,alpha)
        local texture=f:CreateTexture(nil,"BACKGROUND")
        texture:SetPoint("TOPLEFT",0,y)
        texture:SetPoint("TOPRIGHT",0,y)
        texture:SetHeight(height)
        texture:SetColorTexture(red,green,blue,alpha)
    end
    local pool={}
    local function cells(i)
        local y=-6-i*21
        local row={}
        row.bag=label(f,8,y,25)
        row.name=label(f,38,y,238)
        row.effect=label(f,284,y,194)
        row.price=label(f,488,y,114)
        row.price:SetJustifyH("RIGHT")
        pool[i]=row
        return row
    end
    local header=cells(0)
    header.bag:SetText("Bag")
    header.name:SetText("Name")
    header.effect:SetText("Effect")
    header.price:SetText("Unit price")
    for _,field in pairs(header) do field:SetTextColor(1,0.82,0.44) end
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.048,0.055,0.073,0.99)
    fill(0,2,0.89,0.72,0.35,1)
    fill(-26,1,0.37,0.33,0.23,1)
    local ready="|TInterface\\RaidFrame\\ReadyCheck-Ready:15:15|t"
    local absent="|TInterface\\RaidFrame\\ReadyCheck-NotReady:15:15|t"
    f.requirements=label(f,8,0,598)
    f.requirements:SetTextColor(0.94,0.93,0.87)
    function f:Display(owner,rows,requirements)
        self:ClearAllPoints()
        local lines=requirements and (requirements:find("\n",1,true) and 2 or 1) or 0
        self.requirements:SetHeight(18*lines)
        local height=32+#rows*21+(requirements and 5+18*lines or 0)
        self.requirements:SetShown(requirements~=nil)
        self.requirements:ClearAllPoints()
        self.requirements:SetPoint("BOTTOMLEFT",self,"BOTTOMLEFT",8,5)
        self.requirements:SetText(requirements or "")
        self:SetSize(614,height)
        local scale=UIParent:GetEffectiveScale()/parent:GetEffectiveScale()
        self:SetScale(scale*math.min(1,(UIParent:GetHeight()-12)/height,(UIParent:GetWidth()-12)/614))
        local x=owner:GetCenter()
        if x and x*owner:GetEffectiveScale()>UIParent:GetWidth()*UIParent:GetEffectiveScale()/2 then
            self:SetPoint("TOPRIGHT",owner,"TOPLEFT",-6,0)
        else
            self:SetPoint("TOPLEFT",owner,"TOPRIGHT",6,0)
        end
        for i,data in ipairs(rows) do
            local row=pool[i] or cells(i)
            row.bag:SetText(data.inBags and ready or absent)
            row.name:SetText(data.name)
            row.effect:SetText(data.effect)
            row.price:SetText(data.price)
            local power=data.strength
            if power then row.effect:SetTextColor(0.55-0.21*power,0.70+0.30*power,0.87-0.25*power)
            else row.effect:SetTextColor(0.53,0.91,0.76) end
            local cost=data.expense
            if cost then row.price:SetTextColor(1,0.84-0.51*cost,0.70-0.38*cost)
            else row.price:SetTextColor(0.63,0.67,0.73) end
            for _,field in pairs(row) do field:Show() end
        end
        for i=#rows+1,#pool do
            for _,field in pairs(pool[i]) do field:Hide() end
        end
        self:Show()
    end
    return f
end

-- Store a tier index in the slider and the actual bonus in the character settings.
local function createTierSlider(parent,onChange,onHover,onLeave)
    local slider=CreateFrame("Slider",nil,parent)
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(78,20)
    slider:SetPoint("LEFT",parent,"LEFT",170,0)
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:EnableMouse(true)
    slider:EnableMouseWheel(true)
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("LEFT",0,0)
    track:SetPoint("RIGHT",0,0)
    track:SetHeight(3)
    track:SetColorTexture(0.26,0.31,0.38,1)
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetSize(9,15)
    thumb:SetColorTexture(0.31,0.93,0.69,1)
    slider:SetThumbTexture(thumb)
    local ticks={}
    local function step(self,value)
        if self.syncing or not self.levels then return end
        local pos=math.max(0,math.min(#self.levels-1,math.floor(value+0.5)))
        if pos~=value or InCombatLockdown() then
            self.syncing=true
            self:SetValue(InCombatLockdown() and self.position or pos)
            self.syncing=false
        end
        if not InCombatLockdown() and self.position~=pos then
            self.position=pos
            onChange(parent.data,self.levels[pos+1])
        end
    end
    slider:SetScript("OnValueChanged",step)
    local function wheel(self,direction)
        if not self.levels or direction==0 or InCombatLockdown() then return end
        local v=math.min(#self.levels-1,math.max(0,self.position+(direction>0 and 1 or -1)))
        self:SetValue(v)
    end
    slider:SetScript("OnMouseWheel",wheel)
    parent:SetScript("OnMouseWheel",function(_,direction)
        if parent.data and parent.data.focus then wheel(slider,direction) end
    end)
    slider:SetScript("OnEnter",function() onHover(parent) end)
    slider:SetScript("OnLeave",onLeave)
    function slider:Bind(levels,target)
        self.syncing=true
        self.levels=levels
        self.position=0
        local last=#levels-1
        self:SetMinMaxValues(0,last)
        for i,v in ipairs(levels) do
            if target==v then self.position=i-1 end
            if last<=40 then
                local mark=ticks[i]
                if not mark then
                    mark=self:CreateTexture(nil,"ARTWORK")
                    mark:SetHeight(7)
                    mark:SetColorTexture(0.69,0.74,0.80,1)
                    ticks[i]=mark
                end
                mark:SetWidth(last>20 and 1 or 2)
                mark:ClearAllPoints()
                mark:SetPoint("CENTER",self,"LEFT",5+68*(i-1)/last,0)
                mark:Show()
            end
        end
        for i=#levels+1,#ticks do ticks[i]:Hide() end
        self:SetValue(self.position)
        self.syncing=false
    end
    return slider
end

-- Marks show unavoidable resource families, independent of price or bag stock.
local resourceTypes={"Flask","Elixir","Food","Weapon","Drink","Juju","Scroll","Blasted Lands"}
local function resourceHint(data,value)
    local current=data.bonuses.required[value] or {}
    local function namesFor(required,prior)
        local labels,icons={},{}
        for _,name in ipairs(resourceTypes) do
            local amount=required[name] or 0
            if amount>(prior[name] or 0) then
                labels[#labels+1]=amount>1 and (amount.."x "..name) or name
                local icon=data.bonuses.icons[name]
                if icon then
                    for i=1,amount do icons[#icons+1]="|T"..icon..":11:11|t" end
                end
            end
        end
        return table.concat(labels," + "),table.concat(icons)
    end
    local names,icons=namesFor(current,{})
    local fixed=0
    for _,count in pairs(current) do fixed=fixed+count end
    local extra=(data.bonuses.minimumSlots[value] or 0)-fixed
    if extra>0 and fixed>0 then
        local other=extra==1 and "1 more slot" or extra.." other slots"
        names=names=="" and other or names.." + "..other
    end
    local minSlots=data.bonuses.minimumSlots[value] or 1
    local fallback=value==0 and "None" or (minSlots==1 and "1 flexible slot" or minSlots.." flexible slots")
    local tip="Required at "..statValue(data.focus,value)..": "..(names~="" and names or fallback)
    for _,tier in ipairs(data.bonuses.levels) do
        if tier>value then
            local additional=namesFor(data.bonuses.required[tier],current)
            if additional~="" then
                tip=tip.."     |cffffd26aAt "..statValue(data.focus,tier)..": "..additional.." required|r"
                break
            end
        end
    end
    return tip,icons
end

function FP.BuildCoverage(parent,button)
    local p=CreateFrame("Frame",nil,parent)
    p:SetPoint("TOPLEFT",14,-186)
    p:SetPoint("BOTTOMRIGHT",-14,52)
    local filter="All"
    local page,index,lines,inputs,shopping="Stats",1,{},{},{}
    local c,w,spec,rows,chosen,front
    local preview,comparison,hovered
    local goals,notice,undo
    local clearButton,applyButton,undoButton
    local estimate,pullSlider,pullLabel,calculate
    local pullMode=false
    local caps={}
    for i=0,200 do caps[i+1]=i*2500 end
    local function showCap()
        pullLabel:SetText(string.format("Pull %.2fg",c.pullCap/10000))
    end
    local function targetScore()
        local points=P.evaluate(estimate.items,w)
        return string.format("%s: %.1f pts",spec,points)
    end
    local function updateSummary()
        local issue
        applyButton:SetText(pullMode and "Apply elixirs + food" or "Apply kit")
        if pullMode then
            estimate=P.pullKit(rows,w,c.pullCap)
        else
            estimate,issue=P.targetKit(rows,goals)
        end
        if not estimate then
            p.summary:SetText("|cffffa388"..issue.."|r")
            return
        end
        local price=estimate.cost==0 and "0g" or priceText(estimate.cost)
        local message="|cffffd26aMinimum: "..price.."|r   One set"
        if pullMode then
            message="|cffffd26aElixirs + food: "..price.."|r   "..targetScore()
            if #estimate.items==0 then message=message.."   No gain within cap" end
        elseif not notice and #estimate.items>0 then
            message=message.."   "..targetScore()
        end
        if estimate.partial then message=message.."   Priced options only" end
        if notice then message=message.."   "..notice end
        if not notice then message=message.."    Selected / max   |cffffd26aTarget|r" end
        p.summary:SetText(message)
    end
    local function updateCommitment(owner)
        local data=owner.data
        local goal=goals[data.focus] or 0
        data.requirement,data.icons=resourceHint(data,goal)
        data.requirement=data.requirement..string.format("\n%s: %g pts/unit x %g = %.1f pts",spec,data.gain,goal,data.gain*goal)
        owner.sources:SetText(data.icons)
        if hovered==owner and comparison then
            comparison:Display(owner,FP.CoverageComparison(data.items,data.focus),data.requirement)
        end
    end
    local function setGoal(data,value)
        if not data or not data.focus or not goals then return end
        pullMode=false
        goals[data.focus]=value>0 and value or nil
        notice=nil
        updateSummary()
    end
    local function hideComparison()
        if comparison then comparison:Hide() end
        hovered=nil
    end
    local function hover(owner)
        local data=owner.data
        if not data then return end
        if data.items and #data.items>0 then
            comparison=comparison or comparisonFrame(p)
            comparison:Display(owner,FP.CoverageComparison(data.items,data.focus),data.requirement)
            hovered=owner
            return
        end
        GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
        GameTooltip:AddLine(data.title,1,0.82,0,true)
        GameTooltip:AddLine(data.tip or data.title,1,1,1,true)
        GameTooltip:Show()
    end
    local function draw()
        if hovered and hovered==applyButton then hideComparison() end
        local items
        if preview then items=P.preview(preview,rows)
        elseif c.mode=="Current" then items=chosen
        else items=P.recommend(front,c.mode).items end
        local score,_,why=P.evaluate(items,w)
        local orders,searches,kit,left,unknown,missingPrice=P.shopping(items,c)
        local count,excluded=0,0
        for _,candidate in ipairs(rows) do
            if not candidate.block and not candidate.cost and next(candidate.channels) then excluded=excluded+1 end
        end
        shopping=searches
        local list={}
        local function add(title,tip,action,cost,gain,state,amount,choices,focus,info)
            if page=="Stats" and filter~="All" and state~=filter then return end
            list[#list+1]={title=title,tip=tip,action=action,cost=cost,gain=gain or 0,state=state,amount=amount,items=choices,focus=focus,bonuses=info}
        end
        for _,r in ipairs(items) do
            if why[r.key] then count=count+1 end
        end
        if page=="Shopping" then
            for name,line in pairs(orders) do
                if line.qty>0 then
                    local cost=line.unit and line.qty*line.unit
                    local material={name=name,entry={note=line.note},unit=line.unit,have=FP.GetItemBagCountByName(name)}
                    for _,r in ipairs(items) do
                        if r.name==name then material=r; break end
                    end
                    add(name.."   x"..line.qty.."    "..money(cost).."    "..line.method,nil,nil,cost,nil,nil,nil,{material})
                end
            end
            if not next(list) then add("No missing items","All planned quantities are available.") end
        end
        local bonuses=P.stackedBonuses(rows,items)
        local covered,total=0,0
        for stat,info in pairs(bonuses) do
            local state="Missing"
            if info.current>=info.best then state="Covered"
            elseif info.current>0 then state="Partial" end
            local priority=P.weight(w,stat)
            if priority>0 then
                total=total+1
                if state=="Covered" then covered=covered+1 end
            end
            if page=="Stats" then
                local title=statLabels[stat] or stat
                local amount=statValue(stat,info.current).." / "..statValue(stat,info.best)
                add(title,nil,nil,info.cost,priority,state,amount,info.options,stat,info)
            end
        end
        if page=="Weights" then
            local fields={}
            for stat in pairs(w) do fields[stat]=true end
            for _,r in ipairs(rows) do for stat in pairs(r.channels) do fields[stat]=true end end
            for stat in pairs(fields) do
                local detail="Enter a weight per stat point or percentage point."
                if stat=="Threat" then detail="Extra weight for Holy and general spell damage."
                elseif stat=="Mitigation" then detail="Extra weight for armor, health and stamina." end
                add(stat.."    Weight "..(w[stat] or 0),detail,function(value) w[stat]=value end,
                    bonuses[stat] and bonuses[stat].cost,P.weight(w,stat))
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
                local active=r.active and (r.entry.weaponSlot and "Enchanted" or "Active") or ""
                local title=string.format("%s   %d/%d   %s   %+.1f   %s %s",
                    r.name,have,r.qty,money(r.unit),gain,status,active)
                add(title,nil,function(v) c.stock[r.name]=v and math.floor(v) end,r.cost,gain,nil,nil,{r})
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
                local best=front[#front].score
                local relative=best>0 and string.format(" (%.1f%%)",100*points/best) or ""
                local title=string.format("%-12s Total %s   Score %.1f%s   %s",
                    label,totalPrice(cost,partial),points,relative,table.concat(names,", "))
                add(title,nil,function()
                    preview=label~="Current" and keys or nil
                    c.mode="Current"
                    page="Items"
                    index=1
                end,not partial and cost or nil,points,nil,nil,combo)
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
            local manual=P.targetKit(rows,goals)
            if manual and #manual.items>0 then showPlan("Slider kit",manual.items) end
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
        if page=="Stats" then
            updateSummary()
        else
            p.summary:SetText(string.format("%s   %d/%d covered    Kit %s    Missing %s    Score %.1f    Conflicts %d",
                spec,covered,total,totalPrice(kit,unknown),totalPrice(left,missingPrice),score,count))
        end
        p.mode:SetText(preview and "Selected plan" or c.mode)
        p.sort:SetText(c.sort)
        local compact=page=="Stats"
        pullSlider:SetShown(compact)
        pullLabel:SetShown(compact)
        calculate:SetShown(compact)
        p.counter:SetShown(not compact)
        if compact then
            pullSlider:Bind(caps,c.pullCap)
            showCap()
        end
        clearButton:SetShown(compact)
        applyButton:SetShown(compact)
        undoButton:SetShown(compact and undo~=nil and undo.applied==ForeverPrepCharDB.slotChoices)
        if compact and undo and undo.applied~=ForeverPrepCharDB.slotChoices then undo=nil end
        local perPage=compact and 24 or 12
        local pages=math.max(1,math.ceil(#list/perPage))
        index=math.max(1,math.min(index,pages))
        local hint=page=="Items" and "Owned / need   Unit price   Marginal score" or
            page=="Stats" and "Icons: required slots. Hover for details." or
            page=="Plans" and "100% = best priced score including combat. Slider kit uses prep only." or
            page=="Shopping" and "After inventory and material deductions" or "Hover for details"
        if not compact and (page=="Plans" or c.mode~="Current") and excluded>0 then
            hint=excluded.." unpriced candidates excluded. "..hint
        end
        p.counter:SetWidth(compact and 252 or 730)
        p.counter:SetText(page.."   "..index.." / "..pages.."     "..hint)
        for i,b in ipairs(lines) do
            local a=i<=perPage and list[(index-1)*perPage+i] or nil
            b.data=a
            if hovered==b and (not a or not a.items or #a.items==0) then hideComparison() end
            b:SetShown(a~=nil)
            if a then
                if b.compact~=compact then
                    b.compact=compact
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT",i>12 and 374 or 0,-94-((i-1)%12)*26)
                    b:SetWidth(compact and 360 or 734)
                    b.label:SetWidth(compact and 92 or 655)
                    b:EnableMouseWheel(compact)
                end
                b.label:SetText(a.title)
                b.amount:SetShown(compact)
                b.goal:SetShown(compact)
                b.slider:SetShown(compact)
                b.sources:SetShown(compact)
                if compact then
                    local steps=a.bonuses.levels
                    b.slider:Bind(steps,goals[a.focus])
                    b.goal:SetText(statValue(a.focus,goals[a.focus] or 0))
                    updateCommitment(b)
                elseif hovered==b then hover(b) end
                b.amount:SetText(a.amount or "")
                if a.state=="Covered" then b.amount:SetTextColor(0.35,0.90,0.64)
                elseif a.state=="Partial" then b.amount:SetTextColor(1,0.76,0.25)
                else b.amount:SetTextColor(0.85,0.85,0.85) end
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
        local lastSpec=spec
        c,w,spec=P.settings(ForeverPrepCharDB)
        goals=c.goals[spec]
        c.pullCap=c.pullCap or 70000
        if spec~=lastSpec then notice=nil; undo=nil; pullMode=false end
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
    pullLabel=label(p,3,-74,78)
    pullLabel:SetTextColor(1,0.82,0.44)
    local function pullHelp()
        GameTooltip:SetOwner(pullSlider,"ANCHOR_RIGHT")
        GameTooltip:AddLine("Maximum per pull: elixirs and food only")
        GameTooltip:AddLine("Scroll by 25 silver. Calculate maximizes your weighted score using known prices.",1,1,1,true)
        GameTooltip:AddLine("Apply kit replaces only food and elixirs. Flasks and other slots stay equipped.",1,1,1,true)
        GameTooltip:Show()
    end
    pullSlider=createTierSlider(p,function(_,value)
        c.pullCap=value
        showCap()
        pullMode=false
        notice=nil
        updateSummary()
    end,pullHelp,function() GameTooltip:Hide() end)
    pullSlider:ClearAllPoints()
    pullSlider:SetPoint("TOPLEFT",p,"TOPLEFT",81,-72)
    calculate=control(166,-71,86,"Calculate",function()
        pullMode=true
        notice=nil
        p.Refresh(true)
    end)
    clearButton=control(258,-71,62,"Clear",function()
        pullMode=false
        for stat in pairs(goals) do goals[stat]=nil end
        notice=nil
        draw()
    end)
    undoButton=control(324,-71,58,"Undo",function()
        if not undo or ForeverPrepCharDB.slotChoices~=undo.applied then return end
        ForeverPrepCharDB.slotChoices=undo.previous
        undo=nil
        preview=nil
        c.mode="Current"
        FP.MarkProfileDirty()
        notice="Previous consumables restored."
        FP.RefreshAll()
    end)
    applyButton=control(386,-71,139,"Apply kit",function()
        p.Refresh(true)
        if not estimate then return end
        if #estimate.items==0 then
            notice=pullMode and "Selection unchanged." or "Set a target first. Selection unchanged."
            updateSummary()
            return
        end
        local saved=P.applyTargets(ForeverPrepCharDB,estimate)
        if not saved then
            notice="Could not apply this kit. Selection unchanged."
            updateSummary()
            return
        end
        undo=saved
        preview=nil
        c.mode="Current"
        notice="Applied to Consumables."
        FP.RefreshAll()
    end)
    applyButton:SetScript("OnEnter",function(self)
        if not estimate or #estimate.items==0 then return end
        comparison=comparison or comparisonFrame(p)
        comparison:Display(self,FP.CoverageComparison(estimate.items),targetScore())
        hovered=self
    end)
    applyButton:SetScript("OnLeave",hideComparison)
    local filterButton
    filterButton=control(530,-71,202,"Filter: All",function()
        local nextFilter={All="Missing",Missing="Partial",Partial="Covered",Covered="All"}
        filter=nextFilter[filter]
        filterButton:SetText("Filter: "..filter)
        page="Stats"
        index=1
        draw()
    end)
    for i=1,24 do
        local b=CreateFrame("Button",nil,p)
        lines[i]=b
        b:SetSize(734,25)
        b.label=label(b,5,-3,655)
        b.amount=label(b,96,-3,70)
        b.amount:SetJustifyH("RIGHT")
        b.sources=label(b,300,-2,59)
        b.sources:SetJustifyH("RIGHT")
        b.goal=label(b,252,-3,45)
        b.goal:SetJustifyH("RIGHT")
        b.goal:SetTextColor(1,0.82,0.44)
        b.slider=createTierSlider(b,function(data,value)
            setGoal(data,value)
            b.goal:SetText(statValue(data.focus,value))
            updateCommitment(b)
        end,hover,hideComparison)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b:SetScript("OnEnter",hover)
        b:SetScript("OnLeave",function(self)
            if hovered==self then hideComparison()
            elseif GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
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

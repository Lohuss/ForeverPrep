local _, FP = ...
FP.effects = {
    flask_wisdom = { Mana=2000 },
    flask_supreme = { Spell=150 },
    flask_titans = { Health=1200 },
    flask_chromatic = { Resistance=25 },
    flask_nat_agg = { Stamina=30, Crit=2 },
    flask_nat_prec = { Stamina=30, AvoidanceReduction=2 },
    flask_nat_acc = { Stamina=30, Hit=2 },
    flask_nat_swift = { Stamina=30, Haste=2 },
    elix_fort = { Health=200 },
    elix_int = { Intellect=10 },
    elix_spi = { Spirit=10 },
    elix_str = { Strength=10 },
    elix_def = { Armor=250 },
    elix_agi = { Agility=15 },
    elix_blood = { HP5=12 },
    elix_lfort = { Health=120 },
    elix_ogre = { Strength=8 },
    elix_fire = { Fire=10 },
    elix_lagi = { Agility=8 },
    elix_ldef = { Armor=150 },
    elix_lint = { Intellect=6 },
    elix_lspi = { Spirit=6 },
    elix_larcane = { Spell=15 },
    elix_lcleric = { Healing=20 },
    elix_lmageblood = { MP5=6 },
    elix_lblood = { HP5=6 },
    elix_wisdom = { Intellect=3 },
    elix_magi = { Agility=4 },
    elix_mfort = { Health=27 },
    elix_mblood = { HP5=2 },
    elix_mdef = { Armor=50 },
    elix_mspi = { Spirit=3 },
    elix_mstr = { Strength=4 },
    elix_marcane = { Spell=5 },
    elix_mcleric = { Healing=10 },
    elix_mmageblood = { MP5=3 },
    elix_garcane = { Spell=35 },
    elix_arcane = { Spell=20 },
    elix_shadow = { Shadow=40 },
    elix_gfire = { Fire=40 },
    elix_nature = { Nature=40 },
    elix_holy = { Holy=40 },
    elix_frost = { Frost=15 },
    elix_gcleric = { Healing=40 },
    elix_cleric = { Healing=30 },
    elix_gmageblood = { MP5=20 },
    elix_mageblood = { MP5=12 },
    elix_wicked_regen = { HP5=9, MP5=10 },
    elix_troll = { HP5=20 },
    juju_power = { Strength=30 },
    elix_grizzly = { Strength=25, Crit=2 },
    elix_gstr = { Strength=25 },
    elix_ferocity = { Strength=18, Agility=18 },
    elix_brute = { Strength=18, Stamina=18 },
    elix_mongoose = { Agility=25, Crit=2 },
    elix_cunning = { Agility=25, Intellect=25 },
    elix_gagi = { Agility=25 },
    juju_might = { AP=40 },
    elix_dfirewater = { AP=35 },
    elix_wfirewater = { AP=35 },
    elix_owl = { Intellect=25, Crit=2 },
    juju_guile = { Intellect=30 },
    elix_gint = { Intellect=25 },
    scroll_int = { Intellect=16 },
    elix_whale = { Spirit=25, Crit=2 },
    elix_sages = { Spirit=25, Crit=2 },
    elix_gspi = { Spirit=18 },
    scroll_spi = { Spirit=16 },
    elix_phalanx = { Health=400, Armor=500 },
    elix_gfort = { Health=400 },
    scroll_sta = { Stamina=16 },
    elix_gdef = { Armor=450 },
    food_sagetea = { Healing=44 },
    food_wickedsmoothie = { Spirit=20 },
    food_lobsterstew = { Spell=28 },
    food_bakedsalmon = { Spell=28 },
    food_nightfin = { Spell=22 },
    food_raptor = { Intellect=20 },
    food_squid = { Crit=1 },
    food_swiftstrike = { Agility=20 },
    food_stagsteak = { Strength=20 },
    food_dumplings = { Strength=20 },
    food_sunscale = { AP=40 },
    food_turtlestew = { Stamina=20 },
    food_clamlinguine = { Stamina=20 },
    alc_rumsey = { Stamina=15 },
    alc_kreeg = { Spirit=25, Intellect=-5 },
    alc_gordok = { Stamina=10 },
    bl_roids = { Strength=25 },
    bl_scorpok = { Agility=25 },
    bl_lung = { Stamina=25 },
    bl_cerebral = { Intellect=25 },
    bl_gizzard = { Spirit=25 },
    mh_lmana = { MP5=10, Healing=20 },
    mh_wiz = { Spell=24, Healing=24 },
    mh_elem_stone = { Crit=2 },
    mh_dense_stone = { Weapon=8 },
    mh_dense_weight = { Weapon=8 },
    oh_elem_stone = { Crit=2 },
    oh_dense_stone = { Weapon=8 },
    oh_dense_weight = { Weapon=8 },
}

local shared = {Crit="crit2", Agility="agi", Intellect="int", Spirit="spi", HP5="hp5"}
function FP.Channels(e, config)
    local channels = {}
    local slot = e.slot or e.key
    for stat,value in pairs(FP.effects[e.key] or {}) do
        local group = slot
        if e.key:match("^elix_") or e.key:match("^scroll") or e.key:match("^juju") then
            group = shared[stat] or slot
            if (group=="int" and config.ai) or (group=="spi" and config.spirit) or
               (slot=="sta_cover" and config.fort) then value=0 end
        end
        if e.key=="elix_phalanx" and stat=="Armor" then group="armor" end
        channels[stat]={id=group.."/"..stat, value=value}
    end
    return channels
end

function FP.ApplicationCount(e)
    if e.charges then return math.max(1,e.charges) end
    if e.key:find("_wiz") or e.key:find("_lmana") then return 5 end
    return 1
end

function FP.Duration(e)
    if e.key:match("^elix_") then return 60 end
    if e.weaponSlot then return 30 end
    if e.slot=="flask" then return 120 end
    if e.slot=="food" or e.slot=="alcohol" then return 15 end
    return tonumber((e.note or ""):match("(%d+)m")) or 60
end

FP.effects.pot_frenzy={AP=80}
FP.effects.pot_spellblast={Spell=47}
FP.effects.pot_mrage={Strength=60}
FP.effects.pot_stoneshield={Armor=2000}
FP.effects.pot_elempurge={Spell=105}

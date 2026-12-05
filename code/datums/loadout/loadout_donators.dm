//Donator Section
//All these items are stored in the donator_fluff.dm in the azure modular folder for simplicity.
//All should be subtypes of existing weapons/clothes/armor/gear, whatever, to avoid balance issues I guess. Idk, I'm not your boss.
//Please make sure to NOT create a subtype of donator_x/item unless there's a parent type, else it will show up as parent loadout datum due to the implicitly defined parent

/datum/loadout_item/donator
	sort_category = "Donator"

/////////////////////////////
// ! Unlocked Donor Kits ! //
/////////////////////////////
//Anything that can be accessed by anyone listed as a Donator, regardless of their CKEY. Could add some of these as higher-end Triumph purchases, down the line.

/datum/loadout_item/donator/universal
	donator_unlocked = TRUE


// Hi. Charopos, here - working on the Loadout Update for Surrealis. Figuring out what to do with all the Azure Peak Donation stuff has been... interesting. Truthfully, I'm still not terribly sure what to do with all of AP's ckey-specific donator stuff!
// So... I'm probably just gonna comment it all out, since that's for a specific server, and for specific people. The universal stuff will stay, of course.
// Weapon cosmetics, though... - if it's universal, I'll be shipping it all around the place.

/*
/datum/loadout_item/donator/universal/azurosa
	name = "Azurosa Flower"
	path = /obj/item/alch/rosa/azure
	sub_category = "General"

/datum/loadout_item/donator/universal/azurosa_seeds
	name = "Azurosa Flower, Seeds"
	path = /obj/item/storage/belt/rogue/pouch/azurosa_seeds
	sub_category = "General"

/datum/loadout_item/donator/universal/azurosa_crown
	name = "Azurosa Flowers, Crown"
	path = /obj/item/flowercrown/rosa/azure
	sub_category = "General"

/datum/loadout_item/donator/universal/azurosa_bouquet
	name = "Azurosa Flowers, Bouquet"
	path = /obj/item/bouquet/rosa/azure
	sub_category = "General"
*/

/datum/loadout_item/donator/universal/cackledagger
	name = "Weapon Cosmetic - Cackledagger"
	path = /obj/item/enchantingkit/cackledagger
	sub_category = "Kits"

/datum/loadout_item/donator/universal/longsword
	name = "Weapon Cosmetic - Elegant Longsword"
	path = /obj/item/enchantingkit/weapon/donator_longsword
	sub_category = "Kits"

/datum/loadout_item/donator/universal/longsword_imbued
	name = "Weapon Cosmetic - Imbued Longsword"
	path = /obj/item/enchantingkit/weapon/donator_imbuedlongsword
	sub_category = "Kits"

/datum/loadout_item/donator/universal/maille_chainkini
	name = "Armor Cosmetic - Maillekini"
	path = /obj/item/enchantingkit/maillekini
	sub_category = "Kits"

/datum/loadout_item/donator/universal/elegant_armory
	name = "Weapon Cosmetic - Elegant Armory"
	path = /obj/item/enchantingkit/donator_universal_armory
	sub_category = "Kits"

/datum/loadout_item/donator/universal/elegant_whip
	name = "Weapon Cosmetic - Elegant Whip"
	path = /obj/item/enchantingkit/weapon/donator_universal_whips
	sub_category = "Kits"

/datum/loadout_item/donator/universal/elegant_urumi
	name = "Weapon Cosmetic - Elegant Urumi"
	path = /obj/item/enchantingkit/weapon/donator_universal_urumi
	sub_category = "Kits"

/datum/loadout_item/donator/universal/elegant_shield
	name = "Weapon Cosmetic - Elegant Shield"
	path = /obj/item/enchantingkit/donator_universal_shield
	sub_category = "Kits"

/datum/loadout_item/donator/universal/grenzshortsword
	name = "Weapon Cosmetic - Katzbalger Shortsword"
	path = /obj/item/enchantingkit/weapon/donator_universal_grenzshortsword
	sub_category = "Kits"

/datum/loadout_item/donator/universal/grenzrapier
	name = "Weapon Cosmetic - Smallsword-Style Rapier"
	path = /obj/item/enchantingkit/donator_universal_grenzrapier
	sub_category = "Kits"

/datum/loadout_item/donator/universal/cuirassplackart
	name = "Armor Cosmetic - Armored Plackart"
	path = /obj/item/enchantingkit/plackart
	sub_category = "Kits"

/datum/loadout_item/donator/universal/jadehalfmask_donator
	name = "Armor Cosmetic - Jade Halfmask"
	path = /obj/item/enchantingkit/jadehalfmask
	sub_category = "Kits"

/datum/loadout_item/donator/universal/maille_cropped
	name = "Armor Cosmetic - Cropped Haubergeon"
	path = /obj/item/enchantingkit/croppedhaubergeon
	sub_category = "Kits"

/datum/loadout_item/donator/universal/maille_throwback
	name = "Armor Cosmetic - Elven Haubergeon"
	path = /obj/item/enchantingkit/elvenchainmail
	sub_category = "Kits"

/datum/loadout_item/donator/universal/cuirass_heartplate
	name = "Armor Cosmetic - Heartplate"
	path = /obj/item/enchantingkit/heartplate
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_iron
	name = "Armor Cosmetic - Gothic Iron Armor"
	path = /obj/item/enchantingkit/gothicironarmor
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_steel
	name = "Armor Cosmetic - Gothic Steel Armor"
	path = /obj/item/enchantingkit/gothicsteelarmor
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_burgeonet
	name = "Armor Cosmetic - Gothic Burgeonet"
	path = /obj/item/enchantingkit/gothicburgeonet
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_ornate
	name = "Armor Cosmetic - Gothic Fluted Armor"
	path = /obj/item/enchantingkit/gothicornatecuirass
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_psydonic
	name = "Armor Cosmetic - Gothic Psydonic Cuirass"
	path = /obj/item/enchantingkit/gothicpsydoniccuirass
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_gothic_sallet
	name = "Armor Cosmetic - Gothic Sallet"
	path = /obj/item/enchantingkit/gothicsallet
	sub_category = "Kits"

/datum/loadout_item/donator/universal/cuirass_throwback
	name = "Armor Cosmetic - Heroic Leather Cuirass"
	path = /obj/item/enchantingkit/heroicleathercuirass
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armor_triheartfelt
	name = "Armor Cosmetic - Azurian Plate Armor"
	path = /obj/item/enchantingkit/triheartfelt
	sub_category = "Kits"

/datum/loadout_item/donator/universal/beltedbackpackkit
	name = "Gear Cosmetic - Belted Backpack"
	path = /obj/item/enchantingkit/beltedbackpack
	sub_category = "Kits"

/datum/loadout_item/donator/universal/donator_cropped_gambeson
	name = "Armor Cosmetic - Cropped Gambeson"
	path = /obj/item/enchantingkit/donator_cropped_gambeson
	sub_category = "Kits"

/datum/loadout_item/donator/universal/donator_jacketed_gambeson_short
	name = "Armor Cosmetic - Short Jacketed Gambeson"
	path = /obj/item/enchantingkit/donator_jacketed_gambeson_short
	sub_category = "Kits"

/datum/loadout_item/donator/universal/donator_jacketed_gambeson_long
	name = "Armor Cosmetic - Long Jacketed Gambeson"
	path = /obj/item/enchantingkit/donator_jacketed_gambeson_long
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armorpiece_decapauldron
	name = "Armor Cosmetic - Decablessed Pauldrons"
	path = /obj/item/enchantingkit/donator_universal_decapauldron
	sub_category = "Kits"

/datum/loadout_item/donator/universal/armorpiece_steelpauldron
	name = "Armor Cosmetic - Steel Pauldrons"
	path = /obj/item/enchantingkit/donator_universal_steelpauldron
	sub_category = "Kits"

/datum/loadout_item/donator/universal/donator_avantynehelm
	name = "Armor Cosmetic - Avantyne-Threaded Barbute"
	path = /obj/item/enchantingkit/donator_avantynehelm
	sub_category = "Kits"

/datum/loadout_item/donator/universal/celestialstaff
	name = "Weapon Cosmetic - Celestial Staff"
	path = /obj/item/enchantingkit/rhynnrhynn_staff
	sub_category = "Kits"

// Solar Dominion Items
/datum/loadout_item/donator/universal/dominion_sword
	name = "Weapon Cosmetic - Dominion Sword"
	path = /obj/item/enchantingkit/weapon/dominion_sword
	sub_category = "Kits"

/datum/loadout_item/donator/universal/dominion_knife
	name = "Weapon Cosmetic - Dominion Knife"
	path = /obj/item/enchantingkit/weapon/dominion_knife
	sub_category = "Kits"

/datum/loadout_item/donator/universal/dominion_greatsword
	name = "Weapon Cosmetic - Dominion Greatsword"
	path = /obj/item/enchantingkit/weapon/dominion_greatsword
	sub_category = "Kits"

/datum/loadout_item/donator/universal/dominion_shotel
	name = "Weapon Cosmetic - Dominion Shotel"
	path = /obj/item/enchantingkit/weapon/dominion_shotel
	sub_category = "Kits"

/datum/loadout_item/donator/universal/dominion_shield
	name = "Weapon Cosmetic - Dominion Shield"
	path = /obj/item/enchantingkit/weapon/dominion_shield
	sub_category = "Kits"

/datum/loadout_item/donator/universal/dominion_cestus
	name = "Armor Cosmetic - Dominion Cestus"
	path = /obj/item/enchantingkit/dominion_cestus
	sub_category = "Kits"


/////////////////////////////
// ! Player / Donor Kits ! //
/////////////////////////////
//Anything that's locked behind the CKEY(s) of another. Only those in the 'ckeywhitelist' field'll be able to see-and-take these from the Loadout.
// SURREALIS EDIT: Commenting all these out, since... well, it's not our server, and not our stuff!
/*
/datum/loadout_item/donator/plex
	name = "Weapon Cosmetic - Rapier di Aliseo"
	path = /obj/item/enchantingkit/plexiant
	ckeywhitelist = list("plexiant")
	sub_category = "Kits"

/datum/loadout_item/donator/sru
	name = "Armor Cosmetic - Emerald Dress"
	path = /obj/item/enchantingkit/srusu
	ckeywhitelist = list("cheekycrenando")
	sub_category = "Kits"

/datum/loadout_item/donator/funky
	name = "Trimmed Down Padded Dress"
	path = /obj/item/clothing/suit/roguetown/shirt/dress/funkydress
	ckeywhitelist = list("funkemonke", "droolingcowboy")
	sub_category = "Attire"

/datum/loadout_item/donator/fregian_mage
	name = "Violet Silk Gown"
	path = /obj/item/clothing/suit/roguetown/shirt/dress/silkdress/steward/donator_fregian_mage
	ckeywhitelist = list("lucine")
	sub_category = "Attire"

/datum/loadout_item/donator/eekasqueak
	name = "Saffira Encrusted Tiara"
	path = /obj/item/clothing/head/roguetown/circlet/saffiratiara
	ckeywhitelist = list("eekasqueak")
	sub_category = "Attire"

/datum/loadout_item/donator/ketrai
	name = "Octopus Hat"
	path = /obj/item/clothing/head/roguetown/octopus
	ckeywhitelist = list("ketrai", "alfalah")
	sub_category = "Attire"

/datum/loadout_item/donator/strudel1
	name = "Armor Cosmetic - Grenzelhoftian Mage Vest"
	path = /obj/item/enchantingkit/strudel1
	ckeywhitelist = list("toasterstrudes")
	sub_category = "Kits"

/datum/loadout_item/donator/strudel2
	name = "Armor Cosmetic - Xylixian Fasching Leotard"
	path = /obj/item/enchantingkit/strudel2
	ckeywhitelist = list("toasterstrudes")
	sub_category = "Kits"

/datum/loadout_item/donator/strudel3
	name = "Armor Cosmetic - Etruscan Design Cloak"
	path = /obj/item/enchantingkit/strudel3
	ckeywhitelist = list("toasterstrudes")
	sub_category = "Kits"

/datum/loadout_item/donator/strudel4
	name = "Armor Cosmetic - Form-Fitting Padded Gambeson"
	path = /obj/item/enchantingkit/strudel4
	ckeywhitelist = list("toasterstrudes")
	sub_category = "Kits"

/datum/loadout_item/donator/bat
	name = "Gear Cosmetic - Handcarved Harp"
	path = /obj/item/enchantingkit/bat
	ckeywhitelist = list("kitchifox")
	sub_category = "Kits"

/datum/loadout_item/donator/mansa
	name = "Weapon Cosmetic - Wortträger"
	path = /obj/item/enchantingkit/ryebread
	ckeywhitelist = list("pepperoniplayboy")	//Byond maybe doesn't like spaces. If a name has a space, do it as one continious name.
	sub_category = "Kits"

/datum/loadout_item/donator/rebel
	name = "Armor Cosmetic - Gilded Sallet"
	path = /obj/item/enchantingkit/rebel
	ckeywhitelist = list("rebel0")
	sub_category = "Kits"

/datum/loadout_item/donator/bigfoot
	name = "Armor Cosmetic - Gilded Knight Helm"
	path = /obj/item/enchantingkit/bigfoot
	ckeywhitelist = list("bigfoot02")
	sub_category = "Kits"

/datum/loadout_item/donator/bigfoot_axe
	name = "Weapon Cosmetic - Aureline"
	path = /obj/item/enchantingkit/bigfoot_axe
	ckeywhitelist = list("bigfoot02")
	sub_category = "Kits"

/datum/loadout_item/donator/zydrasiconocrown
	name = "Armor Cosmetic - Iron Gardbrace & Fauld"
	path = /obj/item/enchantingkit/zydrashauberk
	ckeywhitelist = list("1ceres")
	sub_category = "Kits"

/datum/loadout_item/donator/zydrasgreataxe
	name = "Weapon Cosmetic - Bourreau"
	path = /obj/item/enchantingkit/zydrasgreataxe
	ckeywhitelist = list("1ceres")
	sub_category = "Kits"

/datum/loadout_item/donator/eiren4
	name = "Donator Kit - Darkwood's Embrace"
	path = /obj/item/clothing/suit/roguetown/armor/longcoat/eiren
	ckeywhitelist = list("eirenxiv")
	sub_category = "Attire"

/datum/loadout_item/donator/eiren5
	name = "Weapon Cosmetic - Glintstone Longsword"
	path = /obj/item/enchantingkit/weapon/eiren_m
	ckeywhitelist = list("eirenxiv", "magicalbard", "naorgteine")
	sub_category = "Kits"

/datum/loadout_item/donator/waff
	name = "Weapon Cosmetic - Weeper's Lathe"
	path = /obj/item/enchantingkit/weapon/waff
	ckeywhitelist = list("waffai")
	sub_category = "Kits"

/datum/loadout_item/donator/waff2
	name = "Donator Item - Graverobber's Hat"
	path = /obj/item/clothing/head/roguetown/duelhat/pretzel
	ckeywhitelist = list("waffai")
	sub_category = "Attire"

/datum/loadout_item/donator/waff3
	name = "Weapon Cosmetic - Xenolalia"
	path = /obj/item/enchantingkit/weapon/wafflamberge
	ckeywhitelist = list("waffai")
	sub_category = "Kits"

/datum/loadout_item/donator/inverserun
	name = "Weapon Cosmetic - Votive Thorns"
	path = /obj/item/enchantingkit/weapon/inverserun
	ckeywhitelist = list("inverserun")
	sub_category = "Kits"

/datum/loadout_item/donator/inverserun/amdir
	name = "Weapon Cosmetic - Amdir"
	path = /obj/item/enchantingkit/weapon/arra_amdir
	ckeywhitelist = list("inverserun","vakiova","maesune","koruu","rezathedwarf","theneogamer42")
	sub_category = "Kits"

/datum/loadout_item/donator/zoe
	name = "Armor Cosmetic - Shroud of the Undermaiden"
	path = /obj/item/enchantingkit/zoe
	ckeywhitelist = list("zoetheorc")
	sub_category = "Kits"

/datum/loadout_item/donator/zoe_shovel
	name = "Weapon Cosmetic - Silence"
	path = /obj/item/enchantingkit/zoe_shovel
	ckeywhitelist = list("zoetheorc")
	sub_category = "Kits"

/datum/loadout_item/donator/willmbrink
	name = "Donator Item - Royal Gown"
	path = /obj/item/clothing/suit/roguetown/shirt/dress/royal
	ckeywhitelist = list("willmbrink")
	sub_category = "Attire"

/datum/loadout_item/donator/willmbrink/sleeves
	name = "Donator Item - Royal Sleeves"
	path = /obj/item/clothing/wrists/roguetown/royalsleeves
	sub_category = "Attire"

/datum/loadout_item/donator/willmbrink/padded_dress
	name = "Donator Item - Padded Dress"
	path = /obj/item/clothing/suit/roguetown/shirt/dress/willmbrink
	sub_category = "Attire"

/datum/loadout_item/donator/dasfox
	ckeywhitelist = list("dasfox")

/datum/loadout_item/donator/dasfox/lance
	name = "Weapon Cosmetic - Decorated Lance"
	path = /obj/item/enchantingkit/dasfox_lance
	ckeywhitelist = list("dasfox", "cre77") // on request by dasfox
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/tyesca_brigandine
	name = "Armor Cosmetic - Fencer's Brigandine"
	path = /obj/item/enchantingkit/tyesca_brigandine
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/tyesca_montante
	name = "Weapon Cosmetic - Tyesca's Montante"
	path = /obj/item/enchantingkit/weapon/tyesca_sword
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/tyesca_cloak
	name = "Donator Item - Tyesca's Cloak"
	path = /obj/item/clothing/cloak/raincloak/tyesca
	sub_category = "Attire"

/datum/loadout_item/donator/dasfox/tyesca_scabbard
	name = "Donator Item - Tyesca's Scabbard"
	path = /obj/item/rogueweapon/scabbard/sword/tyesca
	sub_category = "Gear"

/datum/loadout_item/donator/dasfox/ranger_woadsleeve
	name = "Armor Cosmetic - Ranger's Woadmaille Bodysleeve"
	path = /obj/item/enchantingkit/dasfox_ranger_woadsleeve
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/ranger_undersuit
	name = "Armor Cosmetic - Ranger's Undersuit"
	path = /obj/item/enchantingkit/dasfox_ranger_undersuit
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/ranger_demigaunts
	name = "Armor Cosmetic - Ranger's Woadwoven Demigaunts"
	path = /obj/item/enchantingkit/dasfox_ranger_demigaunts
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/ranger_schynbalds
	name = "Armor Cosmetic - Ranger's Woadwoven Stirruped Schynbalds"
	path = /obj/item/enchantingkit/dasfox_ranger_schynbalds
	sub_category = "Kits"

/datum/loadout_item/donator/dasfox/ranger_mantle
	name = "Donator Item - Black Oak Ranger's Mantle"
	path = /obj/item/clothing/cloak/dasfox_ranger
	sub_category = "Attire"

/datum/loadout_item/donator/ryan
	name = "Donator Item - Western Estates Caparison"
	path = /obj/item/caparison/ryan
	ckeywhitelist = list("ryan180602")
	sub_category = "Gear"

/datum/loadout_item/donator/ryan/psy_helm
	name = "Donator Kit - Unorthodoxist Psydonite Helm"
	path = /obj/item/enchantingkit/ryan_psyhelm
	sub_category = "Kits"

/datum/loadout_item/donator/ryan/naginata
	name = "Weapon Cosmetic - +5 Common Profane Naginata"
	path = /obj/item/enchantingkit/weapon/ryan_naginata
	sub_category = "Kits"

/datum/loadout_item/donator/koruu
	name = "Donator Item - Well-Worn Bamboo Hat"
	path = /obj/item/clothing/head/roguetown/mentorhat/koruu
	ckeywhitelist = list("koruu", "painfeeler", "poots13", "vakiova", "maesune")
	sub_category = "Attire"

/datum/loadout_item/donator/koruu/glaive
	name = "Weapon Cosmetic - Glaive"
	path = /obj/item/enchantingkit/koruu_glaive
	sub_category = "Kits"

/datum/loadout_item/donator/koruu/kukri
	name = "Weapon Cosmetic - Leachwhacker"
	path = /obj/item/enchantingkit/weapon/koruu_kukri
	ckeywhitelist = list("koruu", "pneumothorax", "ryan180602", "vakiova", "maesune", "nooriginality")
	sub_category = "Kits"

/datum/loadout_item/donator/koruu/kukri/warden
	name = "Weapon Cosmetic - Warden Leachwhacker"
	path = /obj/item/enchantingkit/weapon/koruu_kukri/warden
	ckeywhitelist = list("koruu", "pneumothorax", "ryan180602", "vakiova", "maesune", "dakken12", "nooriginality")
	sub_category = "Kits"

/datum/loadout_item/donator/dakken
	name = "Armor Cosmetic - Armoured Avantyne Barbute"
	path = /obj/item/enchantingkit/dakken_zizhelm
	ckeywhitelist = list("dakken12")
	sub_category = "Kits"

/datum/loadout_item/donator/dakken/sword
	name = "Weapon Cosmetic - Avantyne Threaded Sword"
	path = /obj/item/enchantingkit/dakken_alloybsword
	ckeywhitelist = list("dakken12")
	sub_category = "Kits"

/datum/loadout_item/donator/stinketh
	name = "Weapon Cosmetic - Silver Shashka"
	path = /obj/item/enchantingkit/stinketh_shashka
	ckeywhitelist = list("stinkethstonketh")
	sub_category = "Kits"

/datum/loadout_item/donator/stinketh/pike
	name = "Weapon Cosmetic - Pike"
	path = /obj/item/enchantingkit/stinketh_pike
	ckeywhitelist = list("stinkethstonketh")
	sub_category = "Kits"

/datum/loadout_item/donator/drd
	name = "Weapon Cosmetic - Ornate Longsword"
	path = /obj/item/enchantingkit/drd_lsword
	ckeywhitelist = list("drd2021")
	sub_category = "Kits"

/datum/loadout_item/donator/drd/tiara
	name = "Donator Item - Ornate Coronet"
	path = /obj/item/clothing/head/roguetown/nyle/consortcrown/drd
	sub_category = "Attire"

/datum/loadout_item/donator/drd/smallsword
	name = "Weapon Cosmetic - 'Mære'"
	path = /obj/item/enchantingkit/drd_rapier
	sub_category = "Kits"

/datum/loadout_item/donator/drd/caparison
	name = "Donator Item - House Woerden Caparison"
	path = /obj/item/caparison/drd
	sub_category = "Gear"

/datum/loadout_item/donator/drd/shield
	name = "Weapon Cosmetic - House Woerden Shield"
	path = /obj/item/enchantingkit/weapon/drd_shield
	sub_category = "Kits"

/datum/loadout_item/donator/lmwevil/brassbeak
	name = "Armor Cosmetic - Brass Beak Mask"
	path = /obj/item/enchantingkit/lmwevil_brassbeak
	ckeywhitelist = list("lmwevil", "theeternalflame")
	sub_category = "Kits"

/datum/loadout_item/donator/shudderfly/eoranspike
	name = "Weapon Cosmetic - Eoran Spike"
	path = /obj/item/enchantingkit/shudderfly_dagger
	ckeywhitelist = list("shudderfly")
	sub_category = "Kits"

/datum/loadout_item/donator/maesune
	name = "Donator Item - Mercantile Union's Garb"
	path = /obj/item/clothing/suit/roguetown/shirt/maesune
	ckeywhitelist = list("maesune", "koruu", "inverserun", "vakiova", "ryan180602")
	sub_category = "Attire"

/datum/loadout_item/donator/maesune/shield
	name = "Weapon Cosmetic - Silver Shield"
	path = /obj/item/enchantingkit/weapon/maesune_shield
	sub_category = "Kits"

/datum/loadout_item/donator/maesune/sabre
	name = "Weapon Cosmetic - Decorated Sabre"
	path = /obj/item/enchantingkit/weapon/maesune_sabre
	sub_category = "Kits"

/datum/loadout_item/donator/walkthewaste
	name = "Donator Item - Worn Bamboo Hat"
	path = /obj/item/clothing/head/roguetown/mentorhat/walkthewaste
	ckeywhitelist = list("walkthewaste")
	sub_category = "Attire"

/datum/loadout_item/donator/sci_flamesword
	name = "Weapon Cosmetic - Flametongue"
	path = /obj/item/enchantingkit/sci_flame
	ckeywhitelist = list("scidragon")
	sub_category = "Kits"

/datum/loadout_item/donator/sci_sandsword
	name = "Weapon Cosmetic - Sandlash"
	path = /obj/item/enchantingkit/sci_sand
	ckeywhitelist = list("scidragon")
	sub_category = "Kits"

/datum/loadout_item/donator/regnum
	name = "Weapon Cosmetic - Regnum"
	path = /obj/item/enchantingkit/weapon/regnum
	ckeywhitelist = list("nauticall")
	sub_category = "Kits"

/datum/loadout_item/donator/aeternum
	name = "Weapon Cosmetic - Aeternum"
	path = /obj/item/enchantingkit/weapon/aeternum
	ckeywhitelist = list("nauticall")
	sub_category = "Kits"

/datum/loadout_item/donator/crown_hat
	name = "Donator Item - Crown Hat"
	path = /obj/item/clothing/head/roguetown/crown_hat
	ckeywhitelist = list("nauticall")
	sub_category = "Attire"

/datum/loadout_item/donator/porcelainmask
	name = "Donator Item - Porcelain Mask"
	path = /obj/item/clothing/mask/rogue/iamcrystalclear
	ckeywhitelist = list("iamcrystalclear")
	sub_category = "Attire"

/datum/loadout_item/donator/darling
	name = "Weapon Cosmetic - Darling"
	path = /obj/item/enchantingkit/weapon/darling
	ckeywhitelist = list("castortroy23")
	sub_category = "Kits"

/datum/loadout_item/donator/sumquoderis
	name = "Weapon Cosmetic - Sum Quod Eris"
	path = /obj/item/enchantingkit/weapon/sumquoderis
	ckeywhitelist = list("rivercadaver")
	sub_category = "Kits"

/datum/loadout_item/donator/euthanasia
	name = "Weapon Cosmetic - Euthanasia"
	path = /obj/item/enchantingkit/weapon/euthanasia
	ckeywhitelist = list("rivercadaver")
	sub_category = "Kits"

/datum/loadout_item/donator/wyrd_cloak
	name = "Donator Item - Wyrd Cloak"
	path = /obj/item/clothing/suit/roguetown/armor/longcoat/wyrd_cloak
	ckeywhitelist = list("nekosam")
	sub_category = "Attire"

/datum/loadout_item/donator/dark_delight
	name = "Weapon Cosmetic - Dark Delight"
	path = /obj/item/enchantingkit/weapon/nicksonessang
	ckeywhitelist = list("nicksone")
	sub_category = "Kits"

/datum/loadout_item/donator/koruu_silver_kukri
	name = "Weapon Cosmetic - Psydonic Leachwhacker"
	path = /obj/item/enchantingkit/weapon/koruu_kukri_silver
	ckeywhitelist = list("koruu", "pepperoniplayboy", "nooriginality")
	sub_category = "Kits"

/datum/loadout_item/donator/koruu_longsword
	name = "Weapon Cosmetic - Excaliber"
	path = /obj/item/enchantingkit/weapon/koruu_longsword
	ckeywhitelist = list("koruu", "pneumothorax")
	sub_category = "Kits"

/datum/loadout_item/donator/koruu_etrusc
	name = "Weapon Cosmetic - Colada"
	path = /obj/item/enchantingkit/weapon/koruu_etrusc
	ckeywhitelist = list("koruu", "pneumothorax")
	sub_category = "Kits"

/datum/loadout_item/donator/koruu_judgement
	name = "Weapon Cosmetic - A Durthurian Tale"
	path = /obj/item/enchantingkit/weapon/koruu_judgement
	ckeywhitelist = list("koruu", "pneumothorax")
	sub_category = "Kits"

/datum/loadout_item/donator/magi1138
	name = "Donator Kit - Stolen Xylix Cloak"
	path = /obj/item/clothing/cloak/magi1138
	ckeywhitelist = list("magi1138")
	sub_category = "Attire"

/datum/loadout_item/donator/magi1138/specs
	name = "Donator Kit - Modified Nocshade Lens-Pair"
	path = /obj/item/clothing/mask/rogue/spectacles/magi1138
	sub_category = "Attire"

/datum/loadout_item/donator/nero_sword
	name = "Weapon Cosmetic - Sylvan Longsword"
	path = /obj/item/enchantingkit/weapon/nero_lsword
	ckeywhitelist = list("nerocavalier","yeeteryieter","irlcatgirl","wickedcybs","spartanbobby","eirenxiv","freestylalt","lagomorphica","purplepineapple","stalkerino","shadowradar1212","omicega","revennui","mattatlas","gabopwn")
	sub_category = "Kits"

/datum/loadout_item/donator/nero_dagger
	name = "Weapon Cosmetic - Sylvan Dagger"
	path = /obj/item/enchantingkit/weapon/nero_dagger
	ckeywhitelist = list("nerocavalier","yeeteryieter","irlcatgirl","wickedcybs","spartanbobby","eirenxiv","freestylalt","lagomorphica","purplepineapple","stalkerino","shadowradar1212","omicega","revennui","mattatlas","gabopwn")
	sub_category = "Kits"

/datum/loadout_item/donator/nero_sabre
	name = "Weapon Cosmetic - Sylvan Sabre"
	path = /obj/item/enchantingkit/weapon/nero_sabre
	ckeywhitelist = list("nerocavalier","yeeteryieter","irlcatgirl","wickedcybs","spartanbobby","eirenxiv","freestylalt","lagomorphica","purplepineapple","stalkerino","shadowradar1212","omicega","revennui","mattatlas","gabopwn")
	sub_category = "Kits"

/datum/loadout_item/donator/des_gaebolg
	name = "Weapon Cosmetic - Dontaor Kit - Gae Bolg"
	path = /obj/item/enchantingkit/weapon/des_gaebolg
	ckeywhitelist = list("desminus")
	sub_category = "Kits"

/datum/loadout_item/donator/pes_guitar
	name = "Donator Item - Red-Stained Guitar"
	path = /obj/item/rogue/instrument/guitar/pes_guitar
	ckeywhitelist = list("pessime959")
	sub_category = "Gear"

/datum/loadout_item/donator/vakiova
	name = "Donator Item - Gravetender Coat"
	path = /obj/item/clothing/cloak/vaki_gravetender
	ckeywhitelist = list("vakiova", "maesune", "astartee")
	sub_category = "Attire"

/datum/loadout_item/donator/sakuyzo
	name = "Weapon Cosmetic - Hævatein"
	path = /obj/item/enchantingkit/weapon/sakuyzo
	ckeywhitelist = list("sakuzyo")
	sub_category = "Kits"

/datum/loadout_item/donator/ollanius_maille
	name = "Armor Cosmetic - Shoulderless Haubergeon"
	path = /obj/item/enchantingkit/ollanius_maille
	ckeywhitelist = list("ollanius")
	sub_category = "Kits"

/datum/loadout_item/donator/jade_guitar
	name = "Donator Item - Gilbranzed Guitar"
	path = /obj/item/rogue/instrument/guitar/jade_guitar
	ckeywhitelist = list("jademanique")
	sub_category = "Gear"

/datum/loadout_item/donator/olygsword
	name = "Weapon Cosmetic - Gre'as'anto d'Shar"
	path = /obj/item/enchantingkit/olygsword
	ckeywhitelist = list("olympus7")
	sub_category = "Kits"

/datum/loadout_item/donator/bobby
	name = "Armor Cosmetic - Holy Astratan Bascinet"
	path = /obj/item/enchantingkit/bobby_helm
	ckeywhitelist = list("spartanbobby")
	sub_category = "Kits"

/datum/loadout_item/donator/ollanius_sword
	name = "Weapon Cosmetic - Azurosa-Wrapped Sword"
	path = /obj/item/enchantingkit/weapon/ollanius
	ckeywhitelist = list("ollanius")
	sub_category = "Kits"

/datum/loadout_item/donator/spaz_helm
	name = "Armor Cosmetic - Hound-Nosed Bascinet"
	path = /obj/item/enchantingkit/spaz_helm
	ckeywhitelist = list("seniorspaz")
	sub_category = "Kits"

/datum/loadout_item/donator/lime_helm
	name = "Armor Cosmetic - Serpentine Bascinet"
	path = /obj/item/enchantingkit/limetease
	ckeywhitelist = list("limetease", "simplypoodle")
	sub_category = "Kits"

/datum/loadout_item/donator/lime_dress
	name = "Donator Item - Noviciate Robe"
	path = /obj/item/clothing/suit/roguetown/shirt/robe/limetease
	ckeywhitelist = list("limetease", "simplypoodle", "ketrai", "shiroseschnee", "kimmieweeb")
	sub_category = "Attire"

/datum/loadout_item/donator/lime_dress_color
	name = "Donator Item - Colorable Noviciate Robe"
	path = /obj/item/clothing/suit/roguetown/shirt/robe/limetease/color
	ckeywhitelist = list("limetease", "simplypoodle", "ketrai", "shiroseschnee", "kimmieweeb")
	sub_category = "Attire"

/datum/loadout_item/donator/lime_swordspear
	name = "Weapon Cosmetic - Ornate Swordspear"
	path = /obj/item/enchantingkit/limetease_swordspear
	ckeywhitelist = list("limetease")
	sub_category = "Kits"

/datum/loadout_item/donator/gazelleskull
	name = "Donator Item - Gazelle Skull"
	path = /obj/item/clothing/head/roguetown/decoration/gazelleskull
	ckeywhitelist = list("shiroseschnee")
	sub_category = "Attire"

/datum/loadout_item/donator/racobio_staff
	name = "Weapon Cosmetic - Obsidian Tower"
	path = /obj/item/enchantingkit/racobio_staff
	ckeywhitelist = list("racobio")
	sub_category = "Kits"

/datum/loadout_item/donator/cobb_conviction
	name = "Weapon Cosmetic - Conviction"
	path = /obj/item/enchantingkit/weapon/cobb_conviction
	ckeywhitelist = list("cobbantichrist")
	sub_category = "Kits"

/datum/loadout_item/donator/athena_solace
	name = "Weapon Cosmetic - Solace"
	path = /obj/item/enchantingkit/weapon/athena_solace
	ckeywhitelist = list("athena14")
	sub_category = "Kits"

/datum/loadout_item/donator/longest_night
	name = "Donator Item - Longest Night Cloak"
	path = /obj/item/clothing/cloak/longest_night
	ckeywhitelist = list("shiroseschnee")
	sub_category = "Attire"

/datum/loadout_item/donator/moonlightdussack
	name = "Weapon Cosmetic - Moonlight Dussack"
	path = /obj/item/enchantingkit/weapon/moonlightdussack
	ckeywhitelist = list("shiroseschnee")
	sub_category = "Kits"

/datum/loadout_item/donator/kadeguandao
	name = "Weapon Cosmetic - Dawn Cometh"
	path = /obj/item/enchantingkit/weapon/kadeguandao
	ckeywhitelist = list("shiroseschnee", "Zerantio", "elox2000")
	sub_category = "Kits"

/datum/loadout_item/donator/kadedao
	name = "Weapon Cosmetic - Spring Cometh"
	path = /obj/item/enchantingkit/weapon/kadedao
	ckeywhitelist = list("shiroseschnee", "Zerantio", "elox2000")
	sub_category = "Kits"

/datum/loadout_item/donator/forgefiend_wrench
	name = "Weapon Cosmetic - Forgefiend Wrench"
	path = /obj/item/enchantingkit/weapon/forgefiend_wrench
	ckeywhitelist = list("tamaya")
	sub_category = "Kits"

/datum/loadout_item/donator/falling_star
	name = "Weapon Cosmetic - Falling Star"
	path = /obj/item/enchantingkit/weapon/falling_star
	ckeywhitelist = list("octus")
	sub_category = "Kits"

/datum/loadout_item/donator/aticius_fls
	name = "Weapon Cosmetic - For Love's Sake"
	path = /obj/item/enchantingkit/aticius_fls
	ckeywhitelist = list("aticius")
	sub_category = "Kits"

/datum/loadout_item/donator/chivalre_aasimar
	name = "Armor Cosmetic - Aasimari Equipment"
	path = /obj/item/enchantingkit/chivalre_aasimar
	ckeywhitelist = list("oddbomber3768")
	sub_category = "Kits"

/datum/loadout_item/donator/chivalre_aasimar_sack
	name = "Donator Kit - Aasimari Equipment, Sackful"
	path = /obj/item/storage/roguebag/donator_chivalre_elixirs
	ckeywhitelist = list("oddbomber3768")
	sub_category = "General"

/datum/loadout_item/donator/truill_flowerblade
	name = "Weapon Cosmetic - Beflowered Longsword"
	path = /obj/item/enchantingkit/truill_flowerblade
	ckeywhitelist = list("truill")
	sub_category = "Kits"

/datum/loadout_item/donator/rhynnrhynn_brigandine
	name = "Armor Cosmetic - Jacketed Brigandine"
	path = /obj/item/enchantingkit/rhynnrhynn_brigandine
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Kits"

/datum/loadout_item/donator/rhynnrhynn_longcloak
	name = "Donator Item - Ladylike Longcloak"
	path = /obj/item/clothing/cloak/donator_rhynn
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Attire"

/datum/loadout_item/donator/rhynnrhynn_longcloak_broche
	name = "Donator Item - Ladylike Longcloak's Broche"
	path = /obj/item/clothing/head/roguetown/decoration/broche
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Attire"

/datum/loadout_item/donator/rhynnrhynn_staff_glow
	name = "Weapon Cosmetic - Celestial Staff, Glowing"
	path = /obj/item/enchantingkit/rhynnrhynn_staff_glow
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Kits"

/datum/loadout_item/donator/rhynnrhynn_staff_crested
	name = "Weapon Cosmetic - Celestial Staff, Crested"
	path = /obj/item/enchantingkit/rhynnrhynn_staff_crested
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Kits"

/datum/loadout_item/donator/rhynnrhynn_staff_winged
	name = "Weapon Cosmetic - Celestial Staff, Winged"
	path = /obj/item/enchantingkit/rhynnrhynn_staff_winged
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Kits"

/datum/loadout_item/donator/rhynnrhynn_staff_solar
	name = "Weapon Cosmetic - Celestial Staff, Solar"
	path = /obj/item/enchantingkit/rhynnrhynn_staff_solar
	ckeywhitelist = list("rhynnrhynn")
	sub_category = "Kits"

/datum/loadout_item/donator/lamprey_stechhelm
	name = "Armor Cosmetic - Stechhelm"
	path = /obj/item/enchantingkit/lamprey_stechhelm
	ckeywhitelist = list("derpi559")
	sub_category = "Kits"

/datum/loadout_item/donator/squidqueen_longcoat
	name = "Armor Cosmetic - Ragged Longcoat"
	path = /obj/item/enchantingkit/squidqueen_longcoat
	ckeywhitelist = list("lmwevil")
	sub_category = "Kits"

/datum/loadout_item/donator/squidqueen_longcoat_alt
	name = "Armor Cosmetic - Frayed Longcoat"
	path = /obj/item/enchantingkit/squidqueen_longcoat_alt
	ckeywhitelist = list("lmwevil")
	sub_category = "Kits"

/datum/loadout_item/donator/squidqueen_harlottoga
	name = "Donator Item - Harlotous Toga"
	path = /obj/item/clothing/cloak/tabard/donator_squidqueen_harlottoga
	ckeywhitelist = list("lmwevil")
	sub_category = "Attire"

/datum/loadout_item/donator/hellpossum_apostle_armor
	name = "Armor Cosmetic - Apostle's Armor"
	path = /obj/item/enchantingkit/hellpossum_apostle_armor
	ckeywhitelist = list("dasfox", "purplepineapple", "bigfoot02", "ryan180602", "oddbomber3768", "yeeteryieter")
	sub_category = "Kits"

/datum/loadout_item/donator/hellpossum_robed_apostle_armor
	name = "Armor Cosmetic - Apostle's Armor, Robed"
	path = /obj/item/enchantingkit/hellpossum_robed_apostle_armor
	ckeywhitelist = list("dasfox", "purplepineapple", "bigfoot02", "ryan180602", "oddbomber3768", "yeeteryieter")
	sub_category = "Kits"

/datum/loadout_item/donator/hellpossum_apostle_helm
	name = "Armor Cosmetic - Apostle's Burgeonet"
	path = /obj/item/enchantingkit/hellpossum_apostle_helm
	ckeywhitelist = list("dasfox", "purplepineapple", "bigfoot02", "ryan180602", "oddbomber3768", "yeeteryieter")
	sub_category = "Kits"

/datum/loadout_item/donator/hellpossum_apostle_winghelm
	name = "Armor Cosmetic - Apostle's Burgeonet, Winged"
	path = /obj/item/enchantingkit/hellpossum_apostle_winghelm
	ckeywhitelist = list("dasfox", "purplepineapple", "bigfoot02", "ryan180602", "oddbomber3768", "yeeteryieter")
	sub_category = "Kits"

/datum/loadout_item/donator/hellpossum_apostle_wingsallet
	name = "Armor Cosmetic - Apostle's Sallet, Winged"
	path = /obj/item/enchantingkit/hellpossum_apostle_wingsallet
	ckeywhitelist = list("dasfox", "purplepineapple", "bigfoot02", "ryan180602", "oddbomber3768", "yeeteryieter")
	sub_category = "Kits"

/datum/loadout_item/donator/rosy/birdmask
	name = "Armor Cosmetic - Beaked Mask"
	path = /obj/item/enchantingkit/rosy/birdmask
	ckeywhitelist = list("rosysaturniidae")
	sub_category = "Kits"

/datum/loadout_item/donator/nero_woodlandhood
	name = "Woodland Shawl"
	path = /obj/item/clothing/head/roguetown/roguehood/shawlhood/woodland
	ckeywhitelist = list("nerocavalier","yeeteryieter","irlcatgirl","wickedcybs","spartanbobby","eirenxiv","freestylalt","lagomorphica","purplepineapple","stalkerino","shadowradar1212","omicega","revennui","mattatlas","gabopwn")
	sort_category = "Headwear"
	sub_category = "Hoods"

/datum/loadout_item/donator/nero_woodlandbrigplackart
	name = "Armor Cosmetic - Woodland Brigandine"
	path = /obj/item/enchantingkit/nero_woodlandbrigplackart
	ckeywhitelist = list("nerocavalier","yeeteryieter","irlcatgirl","wickedcybs","spartanbobby","eirenxiv","freestylalt","lagomorphica","purplepineapple","stalkerino","shadowradar1212","omicega","revennui","mattatlas","gabopwn")
	sub_category = "Kits"

/datum/loadout_item/donator/lagomorphica_obligatoire
	name = "Weapon Cosmetic - Obligatoire"
	path = /obj/item/enchantingkit/weapon/donator_lagomorphica_obligatoire
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/lagomorphica_delirante
	name = "Weapon Cosmetic - Delirante"
	path = /obj/item/enchantingkit/weapon/donator_lagomorphica_delirante
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/lagomorphica_traitresse
	name = "Weapon Cosmetic - Traitresse"
	path = /obj/item/enchantingkit/weapon/donator_lagomorphica_traitresse
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/stalkerino_drowsword
	name = "Weapon Cosmetic - Skikuldic Sword"
	path = /obj/item/enchantingkit/weapon/donator_stalkerino_drowsword
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/stalkerino_drowcrossbow
	name = "Weapon Cosmetic - Skikuldic Crossbow"
	path = /obj/item/enchantingkit/donator_stalkerino_drowcrossbow
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/stalkerino_drowhelmet
	name = "Armor Cosmetic - Skikudic Savoyard"
	path = /obj/item/enchantingkit/donator_stalkerino_drowhelmet
	ckeywhitelist = list("lagomorphica","stalkerino")
	sub_category = "Kits"

/datum/loadout_item/donator/chivalre_drowmantle
	name = "Armor Cosmetic - Scourge Mantle"
	path = /obj/item/enchantingkit/donator_chivalre_drowmantle
	ckeywhitelist = list("oddbomber3768", "wickedcybs")
	sub_category = "Kits"

/datum/loadout_item/donator/chivalre_drowgreatflail
	name = "Weapon Cosmetic - Jagged Skikuldic Greatflail"
	path = /obj/item/enchantingkit/donator_chivalre_drowgreatflail
	ckeywhitelist = list("oddbomber3768")
	sub_category = "Kits"

/datum/loadout_item/donator/chivalre_drowgreatflailalt
	name = "Weapon Cosmetic - Smooth Skikuldic Greatflail"
	path = /obj/item/enchantingkit/donator_chivalre_drowgreatflailalt
	ckeywhitelist = list("oddbomber3768")
	sub_category = "Kits"

/datum/loadout_item/donator/rivercadaver_tabis
	name = "Armor Cosmetic - Tabis"
	path = /obj/item/enchantingkit/donator_rivercadaver_tabis
	ckeywhitelist = list("rivercadaver","poots13","nooriginality","helenmoder","oddbomber3768","waffai","castortroy23","persephoneq")
	sub_category = "Kits"

/datum/loadout_item/donator/flybrokenwings_drowparasol
	name = "Donator Item - Skikuldic Parasol"
	path = /obj/item/rogueweapon/mace/donator_flybrokenwings_parasol
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Gear"

/datum/loadout_item/donator/flybrokenwings_drowpants
	name = "Donator Item - Underdweller's Trousers"
	path =/obj/item/clothing/under/roguetown/trou/artipants/donator_thistle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_drowshirt
	name = "Donator Item - Underdweller's Shirt"
	path = /obj/item/clothing/suit/roguetown/shirt/undershirt/artificer/donator_thistle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_drowgloves
	name = "Donator Item - Underdweller's Gloves"
	path = /obj/item/clothing/gloves/roguetown/cloth/donator_thistle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_drowboots
	name = "Donator Item - Underdweller's Shoes"
	path = /obj/item/clothing/shoes/roguetown/boots/leather/donator_thistle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_drowapron
	name = "Donator Item - Underdweller's Apron"
	path = /obj/item/clothing/cloak/apron/blacksmith/donator_thistle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_drowcloak
	name = "Donator Item - Underdweller's Cloak"
	path = /obj/item/clothing/cloak/poncho/donator_thisle
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Attire"

/datum/loadout_item/donator/flybrokenwings_case
	name = "Gear Cosmetic - Cased Satchel"
	path = /obj/item/enchantingkit/donator_case
	ckeywhitelist = list("flybrokenwings")
	sub_category = "Kits"

/datum/loadout_item/donator/naman_lance
	name = "Weapon Cosmetic - Noble Lance"
	path = /obj/item/enchantingkit/donator_naman_lance
	ckeywhitelist = list("copperwilson")
	sub_category = "Kits"

/datum/loadout_item/donator/naman_sabre
	name = "Weapon Cosmetic - Noble Sabre"
	path = /obj/item/enchantingkit/donator_naman_sabre
	ckeywhitelist = list("copperwilson")
	sub_category = "Kits"

/datum/loadout_item/donator/naman_tassetedbeltpack
	name = "Gear Cosmetic - Tasseted Beltpack"
	path = /obj/item/enchantingkit/donator_naman_tassetedbeltpack
	ckeywhitelist = list("copperwilson")
	sub_category = "Kits"

/datum/loadout_item/donator/naman_triumph_tassetedbeltpack
	name = "Donator Item - Tasseted Beltpack"
	path = /obj/item/storage/backpack/rogue/satchel/beltpack/donator_naman
	triumph_cost = 7 //Player-requested alternative.
	ckeywhitelist = list("copperwilson")
	sub_category = "Gear"

/datum/loadout_item/donator/naman_deccoatofplates
	name = "Armor Cosmetic - Decorated Coat Of Plates"
	path = /obj/item/enchantingkit/donator_naman_deccoatofplates
	ckeywhitelist = list("copperwilson")
	sub_category = "Kits"

/datum/loadout_item/donator/naman_scarfedridercloak
	name = "Donator Item - Rider's Scarfed Cloak"
	path = /obj/item/clothing/cloak/half/rider/donator_naman
	ckeywhitelist = list("copperwilson","nooriginality","maesune","koruu","ghostinthetoaster")
	sub_category = "Attire"

/datum/loadout_item/donator/sanshoom_prowlerrobe
	name = "Armor Cosmetic - Prowler Robe"
	path = /obj/item/enchantingkit/donator_sanshoom_prowlerrobe
	ckeywhitelist = list("sanshoom")
	sub_category = "Kits"

/datum/loadout_item/donator/sanshoom_prowlermask
	name = "Armor Cosmetic - Prowler Mask"
	path = /obj/item/enchantingkit/donator_sanshoom_prowlermask
	ckeywhitelist = list("sanshoom")
	sub_category = "Kits"

/datum/loadout_item/donator/trueterrydactyl_shibari
	name = "Donator Item - Smallclothes, Shibari"
	path = /obj/item/undies/bikini/shibari
	ckeywhitelist = list("trueterrydactyl")
	sub_category = "Attire"

/datum/loadout_item/donator/guidesa_bonebuckler
	name = "Weapon Cosmetic - Bone Buckler"
	path = /obj/item/enchantingkit/weapon/guidesa_bonebuckler
	ckeywhitelist = list("guidesu")
	sub_category = "Kits"

/datum/loadout_item/donator/guidesa_bonesickle
	name = "Weapon Cosmetic - Bone Sickle"
	path = /obj/item/enchantingkit/weapon/guidesa_bonesickle
	ckeywhitelist = list("guidesu")
	sub_category = "Kits"

/datum/loadout_item/donator/glassfeddockterr_bighat
	name = "Donator Item - Eryn's Archwyzardry Hat"
	path = /obj/item/clothing/head/roguetown/wizhat/bighat
	ckeywhitelist = list("glassfeddockterr")
	sub_category = "Attire"

/datum/loadout_item/donator/koruu_cadwyncloak_ravox
	name = "Donator Item - Sefirot's Cloak"
	path = /obj/item/clothing/cloak/templar/ravoxcleric/koruu
	ckeywhitelist = list("koruu", "oddbomber3768", "nooriginality", "vakiova", "maesune")
	sub_category = "Attire"

/datum/loadout_item/donator/koruu_cadwynhelm_ravox
	name = "Armor Cosmetic - Gebura"
	path = /obj/item/enchantingkit/donator_koruu_ravoxclerichelm
	ckeywhitelist = list("koruu", "oddbomber3768", "nooriginality", "vakiova", "maesune")
	sub_category = "Kits"

/datum/loadout_item/donator/bloom_coat
	name = "Donator Item - Royal Coat"
	path = /obj/item/clothing/suit/roguetown/shirt/tunic/rosacoat/three
	ckeywhitelist = list("bloom77")
	sub_category = "Attire"

/datum/loadout_item/donator/koruu_cadwyncloak_astrata
	name = "Donator Item - Cloak of the Order of the Sun"
	path = /obj/item/clothing/cloak/templar/astratancleric/koruu
	ckeywhitelist = list("koruu", "oddbomber3768", "nooriginality", "vakiova", "maesune")
	sub_category = "Attire"

/datum/loadout_item/donator/koruu_cadwynhelm_astrata
	name = "Armor Cosmetic - Lux In Tenebris"
	path = /obj/item/enchantingkit/donator_koruu_astrataclerichelm
	ckeywhitelist = list("koruu", "oddbomber3768", "nooriginality", "vakiova", "maesune")
	sub_category = "Kits"

/datum/loadout_item/donator/lief_friend
	name = "Donator Item - Aurum's Amulets"
	path = /obj/item/clothing/neck/roguetown/psicross/liefdonator
	ckeywhitelist = list("linxsysart", "pessime959")
	sub_category = "Jewelry"

/datum/loadout_item/donator/rezathedwarf
	name = "Donator Item - Noah's Glimmering Cloak"
	path = /obj/item/clothing/cloak/half/donator_rezathedwarf
	ckeywhitelist = list("rezathedwarf", "maesune")
	sub_category = "Attire"

/datum/loadout_item/donator/rezathedwarf/blade
	name = "Weapon Cosmetic - The Enclave Blade"
	path = /obj/item/enchantingkit/weapon/donator_rezathedwarf_blade
	sub_category = "Kits"

/datum/loadout_item/donator/lime_saber
	name = "Weapon Cosmetic - Malignant Blade"
	path = /obj/item/enchantingkit/weapon/limesaber
	ckeywhitelist = list("limetease")
	sub_category = "Kits"

/datum/loadout_item/donator/rosa_silveredguitar
	name = "Donator Item - Silvered Rosa Guitar"
	path = /obj/item/rogue/instrument/guitar/rosa_silveredguitar
	ckeywhitelist = list("limetease", "simplypoodle", "gentlemanlyheadcrab")
	sub_category = "Gear"

/datum/loadout_item/donator/silvered_guitar
	name = "Donator Item - Silvered Guitar"
	path = /obj/item/rogue/instrument/guitar/silveredguitar
	ckeywhitelist = list("limetease", "simplypoodle", "gentlemanlyheadcrab")
	sub_category = "Gear"

/datum/loadout_item/donator/mystogan_radiantmask
	name = "Donator Item - Radiant Golden Mask"
	path = /obj/item/clothing/mask/rogue/facemask/goldmask/radiant
	ckeywhitelist = list("mystoganzi")
	sub_category = "Attire"

/datum/loadout_item/donator/lief_ring
	name = "Donator Item - Blortz Incrusted Blacksteel Ring"
	path = /obj/item/clothing/ring/lief_ring
	ckeywhitelist = list("linxsysart", "pessime959")
	sub_category = "Jewelry"

/datum/loadout_item/donator/boemanerds
	name = "Armor Cosmetic - Plate Corslet Morphkit"
	path = /obj/item/enchantingkit/triumph_armorkini_steel
	ckeywhitelist = list("boemanerds", "bulaven")
	sub_category = "Kits"

/datum/loadout_item/donator/boemanerds/iron
	name = "Armor Cosmetic - Iron Plate Corslet Morphkit"
	path = /obj/item/enchantingkit/triumph_armorkini_iron
	ckeywhitelist = list("boemanerds", "bulaven")
	sub_category = "Kits"

/datum/loadout_item/donator/yoshi_estoc
	name = "Weapon Cosmetic - Xylixian Estoc"
	path = /obj/item/enchantingkit/weapon/yoshi_estoc
	ckeywhitelist = list("limetease", "yosheh3") //yosheh3's ckey is Yosheh_3, but in the logic check its checking against yosheh3 so this is a workaround.
	sub_category = "Kits"

/datum/loadout_item/donator/limeastratatabard
	name = "Donator Item - Astratan Tabard"
	path = /obj/item/clothing/cloak/tabard/limeastratatabard
	ckeywhitelist = list("limetease")
	sub_category = "Attire"

/datum/loadout_item/donator/limeastratahelm
	name = "Armor Cosmetic - Astratan Helmet"
	path = /obj/item/enchantingkit/limeastratahelm
	ckeywhitelist = list("limetease")
	sub_category = "Kits"

/datum/loadout_item/donator/guidress
	name = "Donator Item - Gilded Dress"
	path = /obj/item/clothing/cloak/poncho/guidress
	ckeywhitelist = list("guimontag", "limetease")
	sub_category = "Attire"

/datum/loadout_item/donator/ulqbelt
	name = "Donator Item - Potionkeeper's Belt"
	path = /obj/item/storage/belt/rogue/leather/ulqbelt
	ckeywhitelist = list("seraphlemonade")
	sub_category = "Gear"

/datum/loadout_item/donator/ulqsusbelt
	name = "Donator Item - Potionkeeper's Messy Belt"
	path = /obj/item/storage/belt/rogue/leather/ulqsusbelt
	ckeywhitelist = list("seraphlemonade")
	sub_category = "Gear"

/datum/loadout_item/donator/saxyman
	name = "Donator Item - Prototype Strange Mask"
	path = /obj/item/clothing/mask/rogue/facemask/steel/confessor/mrsaxyman
	ckeywhitelist = list("mrsaxyman")
	sub_category = "Attire"

/datum/loadout_item/donator/lockwoodcloak
	name = "Donator Item - Courtly Cloak"
	path = /obj/item/clothing/cloak/rosa/two
	ckeywhitelist = list("XLockwoodx")
	sub_category = "Attire"

/datum/loadout_item/donator/lockwoodjacket
	name = "Donator Item - Sanguine Jacket"
	path = /obj/item/clothing/suit/roguetown/armor/leather/heavy/jacket/courtphysician/female/lockwood
	ckeywhitelist = list("XLockwoodx")
	sub_category = "Attire"
*/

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

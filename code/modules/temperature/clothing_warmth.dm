/obj/item/clothing
	var/insulation = 0

/obj/item/clothing/Initialize(mapload)
	. = ..()
	warmth = insulation * get_material_warmth()

/obj/item/clothing/proc/get_material_warmth()
	switch(armor_material || guess_armor_material())
		if("fur")
			return 1.6
		if("leather")
			return 0.9
		if("padded")
			if(ispath(salvage_result, /obj/item/natural/silk))
				return 0.6
			return has_armor_value() ? 1.3 : 1
	return (sewrepair && !anvilrepair) ? 1 : 0.4

/obj/item/clothing/cloak
	insulation = 10

/obj/item/clothing/suit/roguetown/armor
	insulation = 6

/obj/item/clothing/suit/roguetown/shirt
	insulation = 3.5

/obj/item/clothing/under/roguetown
	insulation = 3

/obj/item/clothing/shoes
	insulation = 2

/obj/item/clothing/gloves
	insulation = 1

/obj/item/clothing/head
	insulation = 1.5

/obj/item/clothing/neck
	insulation = 0.8

/obj/item/clothing/mask
	insulation = 0.3

/obj/item/clothing/wrists
	insulation = 0.3

/obj/item/clothing/cloak/apron
	insulation = 1.5

/obj/item/clothing/cloak/bandolier
	insulation = 0

/obj/item/clothing/cloak/battlenun
	insulation = 3

/obj/item/clothing/cloak/cape
	insulation = 8

/obj/item/clothing/cloak/cape/archivist
	insulation = 10

/obj/item/clothing/cloak/cape/puritan
	insulation = 13

/obj/item/clothing/cloak/cape/crusader
	insulation = 7

/obj/item/clothing/cloak/cape/inquisitorgold
	insulation = 4

/obj/item/clothing/cloak/cape/inquisitorsilver
	insulation = 4

/obj/item/clothing/cloak/cape/fur
	insulation = 10

/obj/item/clothing/cloak/black_cloak
	insulation = 11

/obj/item/clothing/cloak/absolutionistrobe
	insulation = 9

/obj/item/clothing/cloak/banneret
	insulation = 8

/obj/item/clothing/cloak/chasuble
	insulation = 4

/obj/item/clothing/cloak/cotehardie
	insulation = 6

/obj/item/clothing/cloak/darkcloak
	insulation = 11

/obj/item/clothing/cloak/darkcloak/bear
	insulation = 20

/obj/item/clothing/cloak/darkcloak/minotaur
	insulation = 9

/obj/item/clothing/cloak/donator_goldmaillekini
	insulation = 0

/obj/item/clothing/cloak/donator_greatcoat
	insulation = 12

/obj/item/clothing/cloak/eastcloak1
	insulation = 7

/obj/item/clothing/cloak/eastcloak2
	insulation = 7

/obj/item/clothing/cloak/forrestercloak
	insulation = 11

/obj/item/clothing/cloak/forrestercloak/snow
	insulation = 15

/obj/item/clothing/cloak/furcloak
	insulation = 15

/obj/item/clothing/cloak/graggar
	insulation = 8

/obj/item/clothing/cloak/graggar/heavy
	insulation = 1

/obj/item/clothing/cloak/half
	insulation = 5

/obj/item/clothing/cloak/half/rider
	insulation = 4

/obj/item/clothing/cloak/half/shadowcloak
	insulation = 8

/obj/item/clothing/cloak/hierophant
	insulation = 2

/obj/item/clothing/cloak/holysee
	insulation = 4

/obj/item/clothing/cloak/kazengun
	insulation = 2

/obj/item/clothing/cloak/longest_night
	insulation = 5

/obj/item/clothing/cloak/lordcloak
	insulation = 13

/obj/item/clothing/cloak/lordcloak/ladycloak
	insulation = 6

/obj/item/clothing/cloak/martyr
	insulation = 5

/obj/item/clothing/cloak/matron
	insulation = 12

/obj/item/clothing/cloak/ordinatorcape
	insulation = 3

/obj/item/clothing/cloak/poncho
	insulation = 4

/obj/item/clothing/cloak/poncho/fancycoat
	insulation = 8

/obj/item/clothing/cloak/psyaltrist
	insulation = 1.5

/obj/item/clothing/cloak/raincloak
	insulation = 9

/obj/item/clothing/cloak/raincloak/feather_cloak
	insulation = 15

/obj/item/clothing/cloak/raincloak/furcloak
	insulation = 10

/obj/item/clothing/cloak/raincloak/tyesca
	insulation = 4

/obj/item/clothing/cloak/rangercloak
	insulation = 8

/obj/item/clothing/cloak/rosa
	insulation = 11

/obj/item/clothing/cloak/sash
	insulation = 0.5

/obj/item/clothing/cloak/scaledcloak
	insulation = 5

/obj/item/clothing/cloak/scout
	insulation = 11

/obj/item/clothing/cloak/sleevedtabard
	insulation = 4

/obj/item/clothing/cloak/stole
	insulation = 0.5

/obj/item/clothing/cloak/suspenders
	insulation = 0

/obj/item/clothing/cloak/tabard
	insulation = 3

/obj/item/clothing/cloak/tabard/abyssorite
	insulation = 5

/obj/item/clothing/cloak/tabard/blkknight
	insulation = 1

/obj/item/clothing/cloak/templar
	insulation = 5

/obj/item/clothing/cloak/templar/necrancleric
	insulation = 8

/obj/item/clothing/cloak/templar/ravoxcleric
	insulation = 11

/obj/item/clothing/cloak/thief_cloak
	insulation = 2

/obj/item/clothing/cloak/tribal
	insulation = 5

/obj/item/clothing/cloak/vaki_gravetender
	insulation = 14

/obj/item/clothing/cloak/volfmantle
	insulation = 8

/obj/item/clothing/cloak/wardencloak
	insulation = 13

/obj/item/clothing/cloak/wickercloak
	insulation = 9

/obj/item/clothing/cloak/tabard/stabard
	insulation = 3

/obj/item/clothing/cloak/tabard/stabard/crusader
	insulation = 5

/obj/item/clothing/cloak/tabard/stabard/grenzelmage
	insulation = 1

/obj/item/clothing/suit/roguetown/armor/plate/full
	insulation = 8

/obj/item/clothing/suit/roguetown/armor/leather/bikini
	insulation = 1

/obj/item/clothing/suit/roguetown/armor/leather/hide/bikini
	insulation = 1

/obj/item/clothing/suit/roguetown/armor/leather/studded/bikini
	insulation = 2

/obj/item/clothing/suit/roguetown/armor/chainmail/bikini
	insulation = 1

/obj/item/clothing/suit/roguetown/armor/plate/bikini
	insulation = 1.5

/obj/item/clothing/suit/roguetown/armor/plate/full/bikini
	insulation = 3

/obj/item/clothing/suit/roguetown/armor/plate/iron/bikini
	insulation = 1.5

/obj/item/clothing/suit/roguetown/armor/plate/full/iron/bikini
	insulation = 3

/obj/item/clothing/suit/roguetown/armor/leather/hide/goblin
	insulation = 0.5

/obj/item/clothing/suit/roguetown/armor/leather/heartplate
	insulation = 0.5

/obj/item/clothing/suit/roguetown/armor/leather/donator_girdle
	insulation = 0.5

/obj/item/clothing/suit/roguetown/armor/corset
	insulation = 1.5

/obj/item/clothing/suit/roguetown/armor/heartfelt
	insulation = 22

/obj/item/clothing/suit/roguetown/armor/longcoat
	insulation = 10

/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat
	insulation = 9

/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/steppe
	insulation = 15

/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/elven
	insulation = 16

/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/lamplighter
	insulation = 11

/obj/item/clothing/suit/roguetown/armor/leather/vest
	insulation = 4

/obj/item/clothing/suit/roguetown/armor/leather/vest/winterjacket
	insulation = 11

/obj/item/clothing/suit/roguetown/armor/gambeson
	insulation = 7

/obj/item/clothing/suit/roguetown/armor/gambeson/heavy
	insulation = 9

/obj/item/clothing/suit/roguetown/armor/gambeson/heavy/pontifex
	insulation = 4

/obj/item/clothing/suit/roguetown/armor/gambeson/heavy/donator_cropped
	insulation = 4

/obj/item/clothing/suit/roguetown/armor/gambeson/donator_cropped
	insulation = 4

/obj/item/clothing/suit/roguetown/armor/armordress
	insulation = 7

/obj/item/clothing/suit/roguetown/armor/armordress/winterdress
	insulation = 19

/obj/item/clothing/suit/roguetown/armor/manual
	insulation = 0

/obj/item/clothing/suit/roguetown/armor/regenerating/skin
	insulation = 0

/obj/item/clothing/suit/roguetown/armor/regenerating/skin/werewolf_skin
	insulation = 20

/obj/item/clothing/suit/roguetown/armor/skin_armor
	insulation = 0

/obj/item/clothing/suit/roguetown/armor/skin_armor/bear_skin
	insulation = 20

/obj/item/clothing/suit/roguetown/armor/skin_armor/direvolf_skin
	insulation = 20

/obj/item/clothing/suit/roguetown/armor/skin_armor/wolf_skin
	insulation = 18

/obj/item/clothing/suit/roguetown/armor/leather/druid
	insulation = 9

/obj/item/clothing/suit/roguetown/armor/workervest
	insulation = 2

/obj/item/clothing/suit/roguetown/armor/plate/scale/inqcoat
	insulation = 16

/obj/item/clothing/suit/roguetown/shirt/robe
	insulation = 7

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor
	insulation = 9

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_leader
	insulation = 10

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter
	insulation = 9

/obj/item/clothing/suit/roguetown/shirt/robe/bared
	insulation = 5

/obj/item/clothing/suit/roguetown/shirt/robe/pointfex
	insulation = 3

/obj/item/clothing/suit/roguetown/shirt/robe/leopard
	insulation = 5

/obj/item/clothing/suit/roguetown/shirt/robe/necromancer
	insulation = 9

/obj/item/clothing/suit/roguetown/shirt/robe/priest
	insulation = 9

/obj/item/clothing/suit/roguetown/shirt/robe/physician
	insulation = 8

/obj/item/clothing/suit/roguetown/shirt/dress
	insulation = 5

/obj/item/clothing/suit/roguetown/shirt/dress/gen
	insulation = 4

/obj/item/clothing/suit/roguetown/shirt/dress/gen/sexy
	insulation = 1.5

/obj/item/clothing/suit/roguetown/shirt/dress/gen/strapless
	insulation = 1

/obj/item/clothing/suit/roguetown/shirt/dress/blue
	insulation = 3

/obj/item/clothing/suit/roguetown/shirt/dress/slit
	insulation = 3

/obj/item/clothing/suit/roguetown/shirt/dress/tavern
	insulation = 3

/obj/item/clothing/suit/roguetown/shirt/dress/nightgown
	insulation = 2.5

/obj/item/clothing/suit/roguetown/shirt/dress/gown
	insulation = 9

/obj/item/clothing/suit/roguetown/shirt/dress/gown/summergown
	insulation = 5

/obj/item/clothing/suit/roguetown/shirt/dress/gown/wintergown
	insulation = 18

/obj/item/clothing/suit/roguetown/shirt/dress/velvetdress
	insulation = 8

/obj/item/clothing/suit/roguetown/shirt/dress/funkydress
	insulation = 6

/obj/item/clothing/suit/roguetown/shirt/dress/willmbrink
	insulation = 6

/obj/item/clothing/suit/roguetown/shirt/dress/royal
	insulation = 7

/obj/item/clothing/suit/roguetown/shirt/desertbra
	insulation = 0.3

/obj/item/clothing/suit/roguetown/shirt/silkbra
	insulation = 0.3

/obj/item/clothing/suit/roguetown/shirt/explorer
	insulation = 2.5

/obj/item/clothing/suit/roguetown/shirt/rags
	insulation = 2

/obj/item/clothing/suit/roguetown/shirt/tribalrag
	insulation = 1

/obj/item/clothing/suit/roguetown/shirt/shortshirt
	insulation = 2.5

/obj/item/clothing/suit/roguetown/shirt/undershirt/webs
	insulation = 0.5

/obj/item/clothing/suit/roguetown/shirt/undershirt/lowcut
	insulation = 2

/obj/item/clothing/suit/roguetown/shirt/tunic
	insulation = 5

/obj/item/clothing/suit/roguetown/shirt/tunic/winter
	insulation = 15

/obj/item/clothing/suit/roguetown/shirt/tunic/thinwinterdress
	insulation = 13

/obj/item/clothing/suit/roguetown/shirt/tunic/noblecoat
	insulation = 7

/obj/item/clothing/suit/roguetown/shirt/tunic/rosacoat
	insulation = 7

/obj/item/clothing/suit/roguetown/shirt/fancyjacket
	insulation = 6

/obj/item/clothing/under/roguetown/loincloth
	insulation = 0.5

/obj/item/clothing/under/roguetown/brayette
	insulation = 0.5

/obj/item/clothing/under/roguetown/heavy_leather_pants/shorts
	insulation = 0.7

/obj/item/clothing/under/roguetown/tights
	insulation = 2

/obj/item/clothing/under/roguetown/tights/shorts
	insulation = 0.8

/obj/item/clothing/under/roguetown/tights/sailor
	insulation = 1

/obj/item/clothing/under/roguetown/tights/clothlegs
	insulation = 4

/obj/item/clothing/under/roguetown/skirt/short
	insulation = 0.8

/obj/item/clothing/under/roguetown/skirt/desert
	insulation = 1

/obj/item/clothing/under/roguetown/skirt/formal
	insulation = 1.2

/obj/item/clothing/under/roguetown/skirt/gambeson
	insulation = 3.5

/obj/item/clothing/under/roguetown/webs
	insulation = 0.3

/obj/item/clothing/under/roguetown/trou/leather
	insulation = 3.5

/obj/item/clothing/under/roguetown/trou/leather/atgervi
	insulation = 8

/obj/item/clothing/under/roguetown/trou/leather/gronn
	insulation = 7

/obj/item/clothing/shoes/roguetown/sandals
	insulation = 0.4

/obj/item/clothing/shoes/roguetown/anklets
	insulation = 0

/obj/item/clothing/shoes/roguetown/boots
	insulation = 2.5

/obj/item/clothing/shoes/roguetown/boots/furlinedboots
	insulation = 3.5

/obj/item/clothing/shoes/roguetown/boots/furlinedanklets
	insulation = 1.5

/obj/item/clothing/shoes/roguetown/footwraps
	insulation = 1

/obj/item/clothing/shoes/roguetown/gladiator
	insulation = 0.4

/obj/item/clothing/shoes/roguetown/horseshoes
	insulation = 0

/obj/item/clothing/gloves/roguetown/bandages
	insulation = 0.4

/obj/item/clothing/gloves/roguetown/fingerless
	insulation = 0.4

/obj/item/clothing/gloves/roguetown/fingerless_leather
	insulation = 0.5

/obj/item/clothing/gloves/roguetown/cloth
	insulation = 1.6

/obj/item/clothing/gloves/roguetown/knuckles
	insulation = 0

/obj/item/clothing/head/hooded/rainhood
	insulation = 2.5

/obj/item/clothing/head/hooded/rainhood/furhood
	insulation = 4

/obj/item/clothing/head/hooded/rainhood/feather_hood
	insulation = 3.5

/obj/item/clothing/head/roguetown/circlet
	insulation = 0

/obj/item/clothing/head/roguetown/halo
	insulation = 0

/obj/item/clothing/head/roguetown/decoration
	insulation = 0

/obj/item/clothing/head/roguetown/headband
	insulation = 0.3

/obj/item/clothing/head/roguetown/headband/fur
	insulation = 1.5

/obj/item/clothing/head/roguetown/hatfur
	insulation = 3.5

/obj/item/clothing/head/roguetown/hatblu
	insulation = 3.5

/obj/item/clothing/head/roguetown/papakha
	insulation = 2.8

/obj/item/clothing/head/roguetown/roguehood
	insulation = 2.5

/obj/item/clothing/head/roguetown/roguehood/shawlhood
	insulation = 3.5

/obj/item/clothing/head/roguetown/armingcap
	insulation = 1

/obj/item/clothing/head/roguetown/armingcap/padded
	insulation = 1.5

/obj/item/clothing/head/roguetown/maidhead
	insulation = 0.1

/obj/item/clothing/head/roguetown/dendormask
	insulation = 0.2

/obj/item/clothing/head/roguetown/eoramask
	insulation = 0.2

/obj/item/clothing/head/roguetown/veiled
	insulation = 0.5

/obj/item/clothing/head/roguetown/helmet/leather/saiga/atgervi
	insulation = 4

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood
	insulation = 4

/obj/item/clothing/head/roguetown/helmet/leather/volfhelm
	insulation = 3.5

/obj/item/clothing/head/roguetown/helmet/sallet/warden
	insulation = 4

/obj/item/clothing/head/roguetown/roguehood/shadedhat
	insulation = 1

/obj/item/clothing/neck/roguetown/coif
	insulation = 2

/obj/item/clothing/neck/roguetown/coif/heavypadding
	insulation = 2.5

/obj/item/clothing/neck/roguetown/collar
	insulation = 0

/obj/item/clothing/neck/roguetown/collar/fur
	insulation = 2

/obj/item/clothing/neck/roguetown/collar/woolen
	insulation = 2

/obj/item/clothing/neck/roguetown/luckcharm
	insulation = 0

/obj/item/clothing/neck/roguetown/psicross
	insulation = 0

/obj/item/clothing/neck/roguetown/skullamulet
	insulation = 0

/obj/item/clothing/neck/roguetown/ornateamulet
	insulation = 0

/obj/item/clothing/neck/roguetown/carved
	insulation = 0

/obj/item/clothing/neck/roguetown/horus
	insulation = 0

/obj/item/clothing/neck/roguetown/talkstone
	insulation = 0

/obj/item/clothing/neck/roguetown/cravat
	insulation = 0.5

/obj/item/clothing/neck/scarf
	insulation = 2

/obj/item/clothing/neck/necklace
	insulation = 0

/obj/item/clothing/mask/cigarette
	insulation = 0

/obj/item/clothing/mask/rogue/spectacles
	insulation = 0

/obj/item/clothing/mask/rogue/eyepatch
	insulation = 0

/obj/item/clothing/mask/rogue/sack
	insulation = 1

/obj/item/clothing/mask/rogue/physician
	insulation = 0.8

/obj/item/clothing/mask/rogue/ragmask
	insulation = 0.6

/obj/item/clothing/wrists/roguetown/gem
	insulation = 0

/obj/item/clothing/wrists/roguetown/royalsleeves
	insulation = 1

GLOBAL_LIST_INIT(liquid_types, init_liquid_types())
GLOBAL_LIST_INIT(liquid_by_reagent, init_liquid_reagent_map())
GLOBAL_LIST_INIT(liquid_mat_paths, subtypesof(/datum/liquid))
GLOBAL_LIST_INIT(liquid_mat_ids, init_liquid_mat_ids())

/proc/init_liquid_types()
	var/list/types = list()
	for(var/path in subtypesof(/datum/liquid))
		var/datum/liquid/fluid = new path
		fluid.key = path
		if(!fluid.color && fluid.reagent)
			fluid.color = initial(fluid.reagent:color)
		types[path] = fluid
	return types

/proc/init_liquid_mat_ids()
	var/list/ids = list()
	var/list/paths = subtypesof(/datum/liquid)
	for(var/i in 1 to length(paths))
		ids[paths[i]] = i
	return ids

/proc/init_liquid_reagent_map()
	var/list/map = list()
	for(var/datum/liquid/path as anything in subtypesof(/datum/liquid))
		var/reagent = initial(path.reagent)
		if(reagent)
			map[reagent] = path
	return map

/proc/get_liquid(path)
	return GLOB.liquid_types[path]

/datum/liquid
	var/key
	var/name
	var/color
	var/reagent
	var/fluid_flags = NONE
	var/flow_permille = 1000
	var/douses = TRUE
	var/swimmable = TRUE
	var/sheet_icon
	var/sheet_state
	var/sheet_opaque = FALSE
	var/glow_range = 0
	var/glow_power = 0
	var/glow_color

/datum/liquid/water
	name = "Water"
	reagent = /datum/reagent/water
	fluid_flags = FLUID_CONDUCTIVE | FLUID_PERMEATING

/datum/liquid/lava
	name = "Lava"
	color = "#e25822"
	flow_permille = 250
	douses = FALSE
	swimmable = FALSE
	sheet_icon = 'icons/turf/roguefloor.dmi'
	sheet_state = "lava"
	sheet_opaque = TRUE
	glow_range = 4
	glow_power = 0.75
	glow_color = LIGHT_COLOR_LAVA

/datum/liquid/acid
	name = "Acid"
	color = "#56ff0d"
	fluid_flags = FLUID_CORROSIVE
	douses = FALSE
	swimmable = FALSE
	sheet_icon = 'icons/turf/roguefloor.dmi'
	sheet_state = "acid"
	glow_range = 4
	glow_power = 1
	glow_color = "#56ff0d"

/datum/liquid/blood
	name = "Blood"
	reagent = /datum/reagent/blood
	fluid_flags = FLUID_PERMEATING

/datum/liquid/murk
	name = "Murk"
	color = "#705a43"
	reagent = /datum/reagent/water/gross
	fluid_flags = FLUID_PERMEATING

/datum/liquid/bathwater
	name = "Bath Water"
	color = "#FFFFFF"
	reagent = /datum/reagent/water/bathwater
	fluid_flags = FLUID_CONDUCTIVE | FLUID_PERMEATING

/datum/liquid/sewage
	name = "Sewage"
	color = "#705a43"
	reagent = /datum/reagent/water/gross/sewage
	fluid_flags = FLUID_CONDUCTIVE | FLUID_PERMEATING

/datum/liquid/salt_water
	name = "Salt Water"
	color = "#3e7459"
	reagent = /datum/reagent/water/salty
	fluid_flags = FLUID_CONDUCTIVE | FLUID_PERMEATING

/datum/liquid/foul_blood
	name = "Foul Blood"
	color = "#941010"
	reagent = /datum/reagent/blood/shitty
	fluid_flags = FLUID_PERMEATING

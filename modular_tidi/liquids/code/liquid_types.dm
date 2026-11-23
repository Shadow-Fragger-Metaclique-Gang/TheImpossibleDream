GLOBAL_LIST_INIT(liquid_types, init_liquid_types())
GLOBAL_LIST_INIT(liquid_by_reagent, init_liquid_reagent_map())
GLOBAL_LIST_EMPTY(liquid_mat_ids)
GLOBAL_LIST_EMPTY(liquid_mat_paths)

/proc/init_liquid_types()
	var/list/types = list()
	for(var/path in subtypesof(/datum/liquid))
		var/datum/liquid/fluid = new path
		if(!fluid.color && fluid.reagent)
			fluid.color = initial(fluid.reagent:color)
		types[path] = fluid
	return types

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
	var/name
	var/color
	var/reagent
	var/fluid_flags = NONE
	var/flow_permille = 1000
	var/douses = TRUE

/datum/liquid/water
	name = "Water"
	reagent = /datum/reagent/water
	fluid_flags = FLUID_CONDUCTIVE | FLUID_PERMEATING

/datum/liquid/lava
	name = "Lava"
	color = "#e25822"
	flow_permille = 250
	douses = FALSE

/datum/liquid/acid
	name = "Acid"
	color = "#56ff0d"
	fluid_flags = FLUID_CORROSIVE

/datum/liquid/blood
	name = "Blood"
	reagent = /datum/reagent/blood
	fluid_flags = FLUID_PERMEATING

/datum/liquid/murk
	name = "Murk"
	color = "#705a43"
	reagent = /datum/reagent/water/gross
	fluid_flags = FLUID_PERMEATING

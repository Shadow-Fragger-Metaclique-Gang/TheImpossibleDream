SUBSYSTEM_DEF(forestgen)
	name = "Forest Generation"
	init_order = INIT_ORDER_FORESTGEN
	flags = SS_NO_FIRE

/datum/controller/subsystem/forestgen/Initialize(timeofday)
	for(var/area/rogue/outdoors/woods/procedural/forest in world)
		forest.generate_forest()
	return ..()

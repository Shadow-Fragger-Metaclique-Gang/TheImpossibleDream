SUBSYSTEM_DEF(oregen)
	name = "Ore Generation"
	init_order = INIT_ORDER_OREGEN
	flags = SS_NO_FIRE

/datum/controller/subsystem/oregen/Initialize(timeofday)
	for(var/area/rogue/under/strata/strata in world)
		strata.generate_caves()
		strata.generate_ores()
	return ..()

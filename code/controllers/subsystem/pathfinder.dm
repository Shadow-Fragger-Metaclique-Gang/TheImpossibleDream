SUBSYSTEM_DEF(pathfinder)
	name = "Pathfinder"
	init_order = INIT_ORDER_PATH
	flags = SS_NO_FIRE
	var/datum/flowcache/mobs
	var/datum/flowcache/circuits

/datum/controller/subsystem/pathfinder/Initialize(mapload)
	mobs = new(20)
	circuits = new(3)
	return ..()

/datum/flowcache
	var/lcount
	var/run
	var/free
	var/list/flow
	var/list/owners

/datum/flowcache/New(n)
	. = ..()
	lcount = n
	run = 0
	free = 1
	flow = new/list(lcount)
	owners = new/list(lcount)

/datum/flowcache/proc/getfree(atom/M)
	if(run < lcount)
		run += 1
		while(flow[free])
			CHECK_TICK
			free = (free % lcount) + 1
		var/t = addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/flowcache, toolong), free), 150, TIMER_STOPPABLE)
		flow[free] = t
		owners[free] = M
		return free
	else
		return 0

/datum/flowcache/proc/slot_token(l)
	return flow[l]

/datum/flowcache/proc/toolong(l)
	log_game("Pathfinder route took longer than 150 ticks, src bot [owners[l]]")
	found(l, flow[l])

// Don't free a slot a timed-out search no longer owns
/datum/flowcache/proc/found(l, token)
	if(!token || flow[l] != token)
		return
	deltimer(token)
	flow[l] = null
	owners[l] = null
	run -= 1

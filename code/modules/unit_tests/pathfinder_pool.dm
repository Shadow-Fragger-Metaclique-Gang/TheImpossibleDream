/datum/unit_test/pathfinder_stale_release_keeps_new_owner

/datum/unit_test/pathfinder_stale_release_keeps_new_owner/Run()
	var/datum/flowcache/pool = SSpathfinder.mobs
	var/slow_slot = pool.getfree(src)
	TEST_ASSERT(slow_slot, "no free pathfinder slot")
	var/slow_token = pool.flow[slow_slot]
	pool.toolong(slow_slot)
	var/list/extra_slots = list()
	var/list/extra_tokens = list()
	var/owner_slot = pool.getfree(src)
	while(owner_slot && owner_slot != slow_slot)
		extra_slots += owner_slot
		extra_tokens += pool.flow[owner_slot]
		owner_slot = pool.getfree(src)
	var/owner_token = owner_slot ? pool.flow[owner_slot] : null
	var/run_before = pool.run
	if(owner_slot)
		pool.found(slow_slot, slow_token)
		TEST_ASSERT_EQUAL(pool.flow[slow_slot], owner_token, "the slow search's late release freed a slot another search now owns")
		TEST_ASSERT_EQUAL(pool.run, run_before, "the late release changed the in-use count")
		pool.found(owner_slot, owner_token)
	else
		TEST_FAIL("could not retake the slot toolong() freed")
	for(var/i in 1 to length(extra_slots))
		pool.found(extra_slots[i], extra_tokens[i])

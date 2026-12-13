GLOBAL_VAR_INIT(bt_vm_native, FALSE)
GLOBAL_VAR_INIT(bt_vm_available, null)
GLOBAL_LIST_EMPTY(bt_vm_tree_ids)

/datum/behavior_tree/node/parallel/root
	var/bt_vm_id = 0
	var/bt_vm_disabled = FALSE
	var/list/bt_vm_nodes
	var/datum/weakref/bt_vm_watched
	var/bt_vm_target_token = 0
	var/bt_vm_target_serial = 0

/datum/controller/subsystem/processing/ai
	var/bt_vm_next_id = 0
	var/alist/bt_vm_mobs
	var/list/bt_vm_signals = list()
	var/bt_vm_steps = 0
	var/list/bt_vm_batch_sync = list()

/proc/bt_vm_ready()
	if(!isnull(GLOB.bt_vm_available))
		return GLOB.bt_vm_available
	GLOB.bt_vm_available = FALSE
	if(!impossible_ai_load())
		return FALSE
	var/result
	try
		result = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_reset")()
	catch(var/exception/missing_export)
		log_world("ImpossibleRust: bt_vm_reset unavailable ([missing_export.name]), native behavior trees disabled")
		return FALSE
	if(!impossible_ai_check(result, "bt_vm_reset"))
		return FALSE
	GLOB.bt_vm_available = TRUE
	return TRUE

/proc/bt_vm_live()
	return GLOB.bt_vm_native && SSnav?.live && SSnav.mirror_loaded && bt_vm_ready()

/proc/bt_vm_export_node(datum/behavior_tree/node/node, list/export, list/nodes)
	if(!istype(node))
		return FALSE
	nodes += node
	var/kind = 0
	var/first_param = 0
	var/second_param = 0
	var/third_param = 0
	var/list/children

	if(istype(node, /datum/behavior_tree/node/action))
		var/datum/behavior_tree/node/action/action_node = node
		if(!action_node.my_action)
			return FALSE
		kind = BT_VM_ACTION
		switch(action_node.my_action.type)
			if(/bt_action/has_current_target)
				kind = BT_VM_CONDITION
				first_param = BT_VM_CONDITION_HAS_TARGET
				second_param = action_node.invert ? 1 : 0
			if(/bt_action/fleeing)
				kind = BT_VM_CONDITION
				first_param = BT_VM_CONDITION_FLEEING
				second_param = action_node.invert ? 1 : 0
	else if(istype(node, /datum/behavior_tree/node/selector))
		var/datum/behavior_tree/node/selector/selector = node
		kind = BT_VM_SELECTOR
		children = selector.my_nodes
	else if(istype(node, /datum/behavior_tree/node/parallel/root))
		return FALSE
	else if(istype(node, /datum/behavior_tree/node/parallel/fail_early))
		var/datum/behavior_tree/node/parallel/fail_early/fail_early = node
		kind = BT_VM_PARALLEL_FAIL_EARLY
		children = fail_early.my_nodes
	else if(istype(node, /datum/behavior_tree/node/parallel))
		var/datum/behavior_tree/node/parallel/parallel = node
		kind = BT_VM_PARALLEL
		children = parallel.my_nodes
	else if(istype(node, /datum/behavior_tree/node/sequence))
		var/datum/behavior_tree/node/sequence/sequence = node
		kind = BT_VM_SEQUENCE
		children = sequence.my_nodes
	else if(istype(node, /datum/behavior_tree/node/decorator))
		var/datum/behavior_tree/node/decorator/decorator = node
		if(!decorator.child)
			return FALSE
		children = list(decorator.child)
		if(istype(node, /datum/behavior_tree/node/decorator/timeout/pursue_timeout))
			return FALSE
		else if(istype(node, /datum/behavior_tree/node/decorator/timeout))
			var/datum/behavior_tree/node/decorator/timeout/timeout = node
			kind = BT_VM_TIMEOUT
			first_param = timeout.limit
		else if(istype(node, /datum/behavior_tree/node/decorator/progress_validator/stuck_sensor))
			var/datum/behavior_tree/node/decorator/progress_validator/stuck_sensor/stuck_sensor = node
			kind = BT_VM_STUCK_SENSOR
			first_param = stuck_sensor.stuck_limit
		else if(istype(node, /datum/behavior_tree/node/decorator/progress_validator/target_persistence))
			var/datum/behavior_tree/node/decorator/progress_validator/target_persistence/persistence = node
			kind = BT_VM_TARGET_PERSISTENCE
			first_param = persistence.persistence_time
		else if(istype(node, /datum/behavior_tree/node/decorator/progress_validator))
			if(node.type != /datum/behavior_tree/node/decorator/progress_validator)
				return FALSE
			kind = BT_VM_PROGRESS_PASS
		else if(istype(node, /datum/behavior_tree/node/decorator/retry/movement))
			return FALSE
		else if(istype(node, /datum/behavior_tree/node/decorator/retry))
			var/datum/behavior_tree/node/decorator/retry/retry = node
			kind = BT_VM_RETRY
			first_param = retry.cooldown
			second_param = retry.max_failures
		else if(istype(node, /datum/behavior_tree/node/decorator/cooldown))
			var/datum/behavior_tree/node/decorator/cooldown/cooldown = node
			kind = BT_VM_COOLDOWN
			first_param = cooldown.cooldown_time
		else if(istype(node, /datum/behavior_tree/node/decorator/observer))
			var/datum/behavior_tree/node/decorator/observer/observer = node
			kind = BT_VM_OBSERVER
			second_param = observer.reaction ? 1 : 0
			if(istype(node, /datum/behavior_tree/node/decorator/observer/target_lost))
				first_param = BT_VM_SIGNAL_TARGET_LOST
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/self_preservation))
				first_param = BT_VM_SIGNAL_LOW_HEALTH
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/squad_update))
				first_param = BT_VM_SIGNAL_SQUAD_CHANGED
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/pain_crit))
				first_param = BT_VM_SIGNAL_PAIN_CRITICAL
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/hungry))
				first_param = BT_VM_SIGNAL_HUNGRY
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/target_death))
				first_param = BT_VM_SIGNAL_TARGET_DEATH
			else if(istype(node, /datum/behavior_tree/node/decorator/observer/path_blocked))
				first_param = BT_VM_SIGNAL_PATH_BLOCKED
			else
				return FALSE
		else if(istype(node, /datum/behavior_tree/node/decorator/service))
			var/datum/behavior_tree/node/decorator/service/service = node
			first_param = service.interval
			if(istype(node, /datum/behavior_tree/node/decorator/service/health_monitor))
				var/datum/behavior_tree/node/decorator/service/health_monitor/health_monitor = node
				kind = BT_VM_SERVICE_NATIVE
				second_param = BT_VM_MONITOR_HEALTH
				third_param = round(health_monitor.threshold * 1000)
			else if(istype(node, /datum/behavior_tree/node/decorator/service/pain_monitor))
				kind = BT_VM_SERVICE_NATIVE
				second_param = BT_VM_MONITOR_PAIN
			else if(istype(node, /datum/behavior_tree/node/decorator/service/hunger_monitor))
				kind = BT_VM_SERVICE_NATIVE
				second_param = BT_VM_MONITOR_HUNGER
				third_param = 20
			else
				kind = BT_VM_SERVICE_INTENT
		else
			return FALSE
	else
		return FALSE

	export.Add(kind, first_param, second_param, third_param, length(children))
	for(var/datum/behavior_tree/node/child as anything in children)
		if(!bt_vm_export_node(child, export, nodes))
			return FALSE
	return TRUE

/datum/behavior_tree/node/parallel/root/proc/bt_vm_register(mob/living/owner)
	var/datum/behavior_tree/node/sequence/main/main_sequence = main_node
	if(!istype(main_sequence) || length(main_sequence.my_nodes) < 2)
		bt_vm_disabled = TRUE
		return FALSE
	var/datum/behavior_tree/node/tree_root = main_sequence.my_nodes[2]
	var/list/export = list()
	var/list/nodes = list()
	if(!bt_vm_export_node(tree_root, export, nodes))
		bt_vm_disabled = TRUE
		var/type_key = "[tree_root.type]"
		if(isnull(GLOB.bt_vm_tree_ids[type_key]))
			GLOB.bt_vm_tree_ids[type_key] = 0
			log_world("ImpossibleRust: behavior tree [type_key] has unsupported nodes, staying on DM")
		return FALSE
	var/signature = "[tree_root.type]|[jointext(export, ",")]"
	var/tree_id = GLOB.bt_vm_tree_ids[signature]
	if(!tree_id)
		var/result = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_load_tree")(export)
		if(!isnum(result))
			impossible_ai_check(result, "bt_vm_load_tree")
			bt_vm_disabled = TRUE
			return FALSE
		tree_id = result
		GLOB.bt_vm_tree_ids[signature] = tree_id
		log_world("ImpossibleRust: behavior tree [tree_root.type] loaded natively as [tree_id] ([length(nodes)] nodes)")
	var/new_id = ++SSai.bt_vm_next_id
	if(!impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_add_mob")(new_id, tree_id), "bt_vm_add_mob"))
		bt_vm_disabled = TRUE
		return FALSE
	bt_vm_id = new_id
	bt_vm_nodes = nodes
	running_node = null
	if(!SSai.bt_vm_mobs)
		SSai.bt_vm_mobs = alist()
	SSai.bt_vm_mobs[new_id] = owner
	RegisterSignal(owner, COMSIG_AI_TARGET_CHANGED, PROC_REF(bt_vm_on_target_changed))
	RegisterSignal(owner, COMSIG_AI_LOW_HEALTH, PROC_REF(bt_vm_on_low_health))
	RegisterSignal(owner, COMSIG_AI_SQUAD_CHANGED, PROC_REF(bt_vm_on_squad_changed))
	RegisterSignal(owner, COMSIG_AI_PAIN_CRIT, PROC_REF(bt_vm_on_pain_critical))
	RegisterSignal(owner, COMSIG_AI_HUNGRY, PROC_REF(bt_vm_on_hungry))
	RegisterSignal(owner, COMSIG_AI_ATTACKED, PROC_REF(bt_vm_on_attacked))
	RegisterSignal(owner, COMSIG_AI_PATH_BLOCKED, PROC_REF(bt_vm_on_path_blocked))
	return TRUE

/datum/behavior_tree/node/parallel/root/proc/bt_vm_forget()
	if(!bt_vm_id)
		return
	SSai.bt_vm_mobs -= bt_vm_id
	if(GLOB.bt_vm_available)
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_remove_mob")(bt_vm_id), "bt_vm_remove_mob")
	bt_vm_id = 0
	bt_vm_nodes = null

/datum/behavior_tree/node/parallel/root/Destroy()
	bt_vm_forget()
	return ..()

/datum/behavior_tree/node/parallel/root/proc/bt_vm_watch_target()
	var/atom/current = QDELETED(target) ? null : target
	var/atom/watched = bt_vm_watched?.resolve()
	if(current == watched && (watched || !bt_vm_target_token))
		return
	if(isliving(watched))
		UnregisterSignal(watched, COMSIG_LIVING_DEATH)
	bt_vm_watched = null
	bt_vm_target_token = 0
	if(!current)
		return
	bt_vm_target_token = ++bt_vm_target_serial
	bt_vm_watched = WEAKREF(current)
	if(isliving(current))
		RegisterSignal(current, COMSIG_LIVING_DEATH, PROC_REF(bt_vm_on_target_death))

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_target_death(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_TARGET_DEATH)
	UnregisterSignal(source, COMSIG_LIVING_DEATH)
	bt_vm_watched = null
	bt_vm_target_token = 0
	if(target == source)
		target = null

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_target_changed(datum/source, atom/new_target)
	SIGNAL_HANDLER
	if(!new_target)
		SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_TARGET_LOST)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_low_health(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_LOW_HEALTH)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_squad_changed(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_SQUAD_CHANGED)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_pain_critical(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_PAIN_CRITICAL)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_hungry(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_HUNGRY)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_attacked(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_ATTACKED)

/datum/behavior_tree/node/parallel/root/proc/bt_vm_on_path_blocked(datum/source)
	SIGNAL_HANDLER
	SSai.bt_vm_queue_signal(bt_vm_id, BT_VM_SIGNAL_PATH_BLOCKED)

/datum/controller/subsystem/processing/ai/proc/bt_vm_queue_signal(mob_id, slot)
	if(mob_id && GLOB.bt_vm_available)
		bt_vm_signals.Add(mob_id, slot)

/datum/controller/subsystem/processing/ai/proc/bt_vm_flush_signals()
	if(!length(bt_vm_signals) || !GLOB.bt_vm_available)
		return
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_signal")(bt_vm_signals), "bt_vm_signal")
	bt_vm_signals.Cut()

/datum/behavior_tree/node/parallel/root/proc/bt_vm_sync_fields(mob/living/owner)
	var/turf/owner_turf = get_turf(owner)
	var/turf/target_turf = target ? get_turf(target) : null
	var/pain = 0
	if(iscarbon(owner))
		var/mob/living/carbon/carbon_owner = owner
		pain = round(1000 * carbon_owner.get_complex_pain() / max(1, carbon_owner.STAWIL * 10))
	var/food = 100
	if(isanimal(owner))
		var/mob/living/simple_animal/animal = owner
		food = animal.food
	return list(owner_turf.x, owner_turf.y, owner_turf.z, round(1000 * owner.health / max(1, owner.maxHealth)), pain, food, bt_vm_target_token, target_turf ? target_turf.x : 0, target_turf ? target_turf.y : 0, target_turf ? target_turf.z : 0, bt_vm_flags())

/datum/behavior_tree/node/parallel/root/proc/bt_vm_flags()
	. = 0
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!QDELETED(current_target))
		. |= BT_VM_FLAG_TARGET_LIVE
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		. |= BT_VM_FLAG_TARGET_UNTHOUGHT
	if(blackboard[AIBLK_BASIC_MOB_FLEEING])
		. |= BT_VM_FLAG_FLEEING

/datum/behavior_tree/node/parallel/root/run_main_pass(mob/living/npc, atom/pass_target, list/pass_blackboard)
	if(bt_vm_disabled || !bt_vm_live() || !get_turf(npc))
		return ..()
	if(!bt_vm_id && !bt_vm_register(npc))
		return ..()
	var/datum/behavior_tree/node/sequence/main/main_sequence = main_node
	var/datum/behavior_tree/node/think_gate = main_sequence.my_nodes[1]
	if(think_gate.evaluate(npc, pass_target, pass_blackboard) != NODE_SUCCESS)
		return
	if(sync_dispatch)
		bt_vm_watch_target()
		SSai.bt_vm_batch_sync += bt_vm_id
		SSai.bt_vm_batch_sync += bt_vm_sync_fields(npc)
		return BT_PASS_DEFERRED
	SSai.bt_vm_flush_signals()
	bt_vm_watch_target()
	var/mob_id = bt_vm_id
	var/list/step = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_begin")(mob_id, world.time, bt_vm_sync_fields(npc))
	SSai.bt_vm_steps++
	while(islist(step))
		var/awaited_node = -1
		var/result = NODE_FAILURE
		for(var/index = 1, index + 2 <= length(step), index += 3)
			var/node_id = step[index]
			switch(step[index + 1])
				if(BT_VM_INTENT_DONE)
					blackboard -= AIBLK_TARGET_UNTHOUGHT
					return
				if(BT_VM_INTENT_CLEAR_PATH)
					npc.clear_ai_path()
				if(BT_VM_INTENT_CLEAR_TARGET)
					target = null
				if(BT_VM_INTENT_ACTION)
					var/datum/behavior_tree/node/action/action_node = bt_vm_nodes[node_id + 1]
					awaited_node = node_id
					result = action_node.evaluate(npc, target, blackboard)
				if(BT_VM_INTENT_SERVICE)
					var/datum/behavior_tree/node/decorator/service/service = bt_vm_nodes[node_id + 1]
					awaited_node = node_id
					result = service.vm_service_enter(npc, blackboard)
		if(QDELETED(npc) || npc.ai_root != src || bt_vm_id != mob_id)
			return
		if(awaited_node < 0)
			break
		step = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_resume")(mob_id, world.time, awaited_node, result, bt_vm_flags())
		SSai.bt_vm_steps++
	blackboard -= AIBLK_TARGET_UNTHOUGHT
	impossible_ai_check(step, "bt_vm_pass")
	bt_vm_disabled = TRUE
	bt_vm_forget()

/datum/behavior_tree/node/decorator/service/proc/vm_service_enter(mob/living/npc, list/blackboard)
	service_tick(npc, blackboard)
	return BT_VM_SERVICE_CONTINUE

/datum/behavior_tree/node/decorator/service/aggro_scan/vm_service_enter(mob/living/npc, list/blackboard)
	var/atom/previous_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(service_tick(npc, blackboard))
		return BT_VM_SERVICE_SUCCESS
	var/atom/new_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(new_target && new_target != previous_target)
		blackboard[AIBLK_TARGET_UNTHOUGHT] = TRUE
	return BT_VM_SERVICE_CONTINUE

/datum/controller/subsystem/processing/ai/run_deferred_passes()
	if(!length(bt_vm_batch_sync))
		return
	bt_vm_flush_signals()
	var/now = world.time
	var/list/step = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_begin_many")(now, bt_vm_batch_sync)
	bt_vm_batch_sync.Cut()
	bt_vm_steps++
	while(islist(step) && length(step))
		var/list/results = list()
		for(var/index = 1, index + 3 <= length(step), index += 4)
			var/mob_id = step[index]
			var/mob/living/owner = bt_vm_mobs?[mob_id]
			var/datum/behavior_tree/node/parallel/root/root = owner?.ai_root
			if(QDELETED(owner) || !root || root.bt_vm_id != mob_id)
				continue
			var/node_id = step[index + 1]
			switch(step[index + 2])
				if(BT_VM_INTENT_DONE)
					root.blackboard -= AIBLK_TARGET_UNTHOUGHT
					root.finish_main_pass(root.deferred_previous)
				if(BT_VM_INTENT_ERROR)
					root.blackboard -= AIBLK_TARGET_UNTHOUGHT
					root.bt_vm_disabled = TRUE
					root.bt_vm_forget()
					root.finish_main_pass(root.deferred_previous)
				if(BT_VM_INTENT_CLEAR_PATH)
					owner.clear_ai_path()
				if(BT_VM_INTENT_CLEAR_TARGET)
					root.target = null
				if(BT_VM_INTENT_ACTION)
					var/datum/behavior_tree/node/action/action_node = root.bt_vm_nodes[node_id + 1]
					var/result = bt_vm_evaluate_action(action_node, owner, root)
					if(!QDELETED(owner) && owner.ai_root == root && root.bt_vm_id == mob_id)
						results.Add(mob_id, node_id, result, root.bt_vm_flags())
				if(BT_VM_INTENT_SERVICE)
					var/datum/behavior_tree/node/decorator/service/service = root.bt_vm_nodes[node_id + 1]
					var/service_result = service.vm_service_enter(owner, root.blackboard)
					if(!QDELETED(owner) && owner.ai_root == root && root.bt_vm_id == mob_id)
						results.Add(mob_id, node_id, service_result, root.bt_vm_flags())
		if(!length(results))
			return
		step = call_ext(IMPOSSIBLE_RUST, "byond:bt_vm_resume_many")(now, results)
		bt_vm_steps++
	impossible_ai_check(step, "bt_vm_resume_many")

/proc/bt_vm_evaluate_action(datum/behavior_tree/node/action/action_node, mob/living/owner, datum/behavior_tree/node/parallel/root/root)
	set waitfor = FALSE
	. = NODE_RUNNING
	. = action_node.evaluate(owner, root.target, root.blackboard)

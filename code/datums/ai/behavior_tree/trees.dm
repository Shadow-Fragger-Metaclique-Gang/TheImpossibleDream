// ==============================================================================
// BEHAVIOR TREES AND ACTION NODES
// ==============================================================================

// == // Actions Nodes // == //
//=============================
// Please keep alphabetical
// ACTION NODES //

// movement actions
/datum/behavior_tree/node/action/check_move_valid
	my_action = /bt_action/check_move_valid

/datum/behavior_tree/node/action/check_has_path
	my_action = /bt_action/check_has_path

/datum/behavior_tree/node/action/process_movement
	my_action = /bt_action/process_movement

// STUCK SENSOR FOR MOVEMENT
/datum/behavior_tree/node/decorator/progress_validator/stuck_sensor/movement
	child = /datum/behavior_tree/node/action/process_movement
	stuck_limit = 5 SECONDS

// RETRY WRAPPER FOR MOVEMENT
/datum/behavior_tree/node/decorator/retry/movement
	child = /datum/behavior_tree/node/decorator/progress_validator/stuck_sensor/movement
	cooldown = 5 SECONDS
	max_failures = 3

/datum/behavior_tree/node/decorator/retry/movement/evaluate(mob/living/npc, atom/target, list/blackboard)
	var/result = ..()
	
	if(result == NODE_FAILURE && npc.ai_root)
		npc.clear_ai_path()
		SEND_SIGNAL(npc, COMSIG_AI_MOVEMENT_FAILED)
		
	return result

/datum/behavior_tree/node/sequence/movement_tree
	my_nodes = list(
		/datum/behavior_tree/node/action/check_move_valid,
		/datum/behavior_tree/node/action/check_has_path,
		/datum/behavior_tree/node/action/process_movement,
	)

/datum/behavior_tree/node/parallel/root // parallel node wrapper for the main + movement sequences

/datum/behavior_tree/node/parallel/root/New(typepath, mob/owner)

	tree_typepath = typepath
	main_node = new /datum/behavior_tree/node/sequence/main(typepath)
	var/datum/behavior_tree/node/tree_type = typepath
	var/movement_type = initial(tree_type.movement_tree_type)
	move_node = new movement_type()
	my_nodes = list(main_node, move_node)

// Runs the main AI tree when check_think_valid succeeds
/datum/behavior_tree/node/sequence/main
	my_nodes = list(/datum/behavior_tree/node/action/check_think_valid)

/datum/behavior_tree/node/sequence/main/New(typepath)
	my_nodes += typepath
	..()

/datum/behavior_tree/node/action/check_think_valid
	my_action = /bt_action/check_think_valid

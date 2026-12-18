/datum/behavior_tree/node/decorator/observer/pain_crit

/datum/behavior_tree/node/sequence/combat_volf
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/call_reinforcements,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/circler,
	)

// DEEPONE MELEE
/datum/behavior_tree/node/selector/deepone_melee_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/deepone_melee_logic
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/deepone_melee_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_bash_melee,
		/datum/behavior_tree/node/selector/appended_tails,
	)

// VOLF
/datum/behavior_tree/node/selector/volf_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/volf_logic
	sync_dispatch = TRUE
	interesting_dist = AI_DEFAULT_INTERESTING_DIST
	max_target_distance = 14
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/volf_tree/scan_blocked(mob/living/owner, list/blackboard)
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	return blackboard[AIBLK_BASIC_MOB_FLEEING] && !QDELETED(current_target)

/datum/behavior_tree/node/selector/volf_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/sequence/combat_volf,
		/datum/behavior_tree/node/sequence/corpse_scavenge,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/appended_tails
	my_nodes = list(
		/datum/behavior_tree/node/action/pursue_search,
		/datum/behavior_tree/node/sequence/appended_travel,
		/datum/behavior_tree/node/sequence/appended_travel/and_clear_target,
		/datum/behavior_tree/node/sequence/appended_travel/reinforce,
		/datum/behavior_tree/node/sequence/appended_travel/wander,
		/datum/behavior_tree/node/sequence/appended_deadite_migration,
	)

/datum/behavior_tree/node/sequence/combat_bash_melee
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/combat_melee
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/combat_circling
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee/circler,
	)

/datum/behavior_tree/node/selector/goat_tough_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/goat_tough_logic
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/goat_tough_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_circling,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/spider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/spider_logic
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		AIBLK_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/spider_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_melee,
		/datum/behavior_tree/node/sequence/corpse_scavenge,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mole_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/mole_logic
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/mole_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_bash_melee,
		/datum/behavior_tree/node/sequence/corpse_scavenge/mole,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mudcrab_tree
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)
	my_nodes = list(
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/decorator/fall_through

/datum/behavior_tree/node/decorator/fall_through/evaluate(mob/living/npc, atom/target, list/blackboard)
	child.evaluate(npc, target, blackboard)
	return NODE_FAILURE

/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_after_1
	child = /datum/behavior_tree/node/selector/assassin_after_1_logic

/datum/behavior_tree/node/sequence/assassin_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/abyssal,
	)

/datum/behavior_tree/node/selector/assassin_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/assassin_after_1_x_bash_combat,
	)

/datum/behavior_tree/node/selector/assassin_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/assassin_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/assassin_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_RETALIATE_ATTACKS_LEFT = 0,
		AIBLK_BASIC_MOB_RETALIATE_LIST = list(),
		AIBLK_RETALIATE_COOLDOWN = 0,
		AIBLK_MAIN_TARGET = null,
	)

/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_ancient_after_1
	child = /datum/behavior_tree/node/selector/assassin_ancient_after_1_logic

/datum/behavior_tree/node/sequence/assassin_ancient_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/abyssal,
	)

/datum/behavior_tree/node/selector/assassin_ancient_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/assassin_ancient_after_1_x_bash_combat,
		/datum/behavior_tree/node/action/kick,
	)

/datum/behavior_tree/node/selector/assassin_ancient_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_ancient_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/assassin_ancient_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/assassin_ancient_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_RETALIATE_ATTACKS_LEFT = 0,
		AIBLK_BASIC_MOB_RETALIATE_LIST = list(),
		AIBLK_RETALIATE_COOLDOWN = 0,
		AIBLK_MAIN_TARGET = null,
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_after_2
	child = /datum/behavior_tree/node/selector/dreamfiend_unbound_after_2_logic

/datum/behavior_tree/node/sequence/dreamfiend_unbound_after_2_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_after_2_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/dreamfiend_unbound_after_2_x_combat_0,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_after_2,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/dreamfiend_unbound_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_BASIC_MOB_RETALIATE_LIST = list(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_ancient_after_2
	child = /datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_after_2_logic

/datum/behavior_tree/node/sequence/dreamfiend_unbound_ancient_after_2_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_after_2_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/dreamfiend_unbound_ancient_after_2_x_combat_0,
		/datum/behavior_tree/node/action/kick,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_ancient_after_2,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_BASIC_MOB_RETALIATE_LIST = list(),
	)

/datum/behavior_tree/node/sequence/boar_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/boar_food_3
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/boar_lead_1
	child = /datum/behavior_tree/node/selector/boar_inner

/datum/behavior_tree/node/selector/boar_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/boar_combat_2,
		/datum/behavior_tree/node/sequence/boar_food_3,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/boar_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/boar_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/boar_undead_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/boar_undead_lead_1
	child = /datum/behavior_tree/node/selector/boar_undead_inner

/datum/behavior_tree/node/selector/boar_undead_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/boar_undead_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/boar_undead_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/boar_undead_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/reiver_rider_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_rider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/reiver_rider_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/reiver_rider_lance_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_rider_lance_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/reiver_rider_lance_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/reiver_crossbow_after_1
	child = /datum/behavior_tree/node/selector/reiver_crossbow_after_1_logic

/datum/behavior_tree/node/selector/reiver_crossbow_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
	)

/datum/behavior_tree/node/selector/reiver_crossbow_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/reiver_crossbow_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_crossbow_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/reiver_crossbow_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/deepone_ranged_inner
	my_nodes = list(
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/ranged,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/deepone_ranged_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/deepone_ranged_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/deepone_hound_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/deepone_hound_lead_1
	child = /datum/behavior_tree/node/selector/deepone_hound_inner

/datum/behavior_tree/node/selector/deepone_hound_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/deepone_hound_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/deepone_hound_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/deepone_hound_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/direbear_combat_4
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/direbear_dead_bodies_6
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/direbear_food_7
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/direbear_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/direbear_combat_4,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/sequence/direbear_dead_bodies_6,
		/datum/behavior_tree/node/sequence/direbear_food_7,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/direbear_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/direbear_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/dragon_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dragon_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/dragon_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/elemental_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/elemental_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/elemental_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/elemental_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/elemental_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/fae_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/fae_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/fae_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/fae_skirmisher_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_skirmisher_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_skirmisher_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/fae_skirmisher_melee_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/circling_melee,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_skirmisher_melee_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_skirmisher_melee_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/rat/fretensis_after_1
	child = /datum/behavior_tree/node/selector/fretensis_after_1_logic

/datum/behavior_tree/node/sequence/fretensis_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/fretensis_after_1_x_dead_bodies_eat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_dead_bodies_find_2
	child = /datum/behavior_tree/node/action/find/dead_bodies

/datum/behavior_tree/node/sequence/fretensis_after_1_x_food_eat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_food_find_4
	child = /datum/behavior_tree/node/action/find/food/rat

/datum/behavior_tree/node/selector/fretensis_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_combat_0,
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_dead_bodies_eat_1,
		/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_dead_bodies_find_2,
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_food_eat_3,
		/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_food_find_4,
	)

/datum/behavior_tree/node/selector/fretensis_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/rat/fretensis_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fretensis_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/fretensis_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/haunt_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/haunt_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/haunt_bash_combat,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/haunt_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/haunt_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/headless_after_1
	child = /datum/behavior_tree/node/selector/headless_after_1_logic

/datum/behavior_tree/node/decorator/fall_through/headless_after_1_x_food_find
	child = /datum/behavior_tree/node/action/find/food

/datum/behavior_tree/node/sequence/headless_after_1_x_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/headless_after_1_x_dead_bodies_3
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/selector/headless_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/decorator/fall_through/headless_after_1_x_food_find,
		/datum/behavior_tree/node/sequence/headless_after_1_x_combat_2,
		/datum/behavior_tree/node/sequence/headless_after_1_x_dead_bodies_3,
	)

/datum/behavior_tree/node/selector/headless_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/headless_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/headless_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/headless_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/infernal_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/infernal_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/infernal_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/infernal_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/infernal_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/infernal_harasser_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/infernal_harasser_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/infernal_harasser_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mimic_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/mimic,
	)

/datum/behavior_tree/node/sequence/mimic_dead_bodies_1
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies/mimic,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body/mimic,
	)

/datum/behavior_tree/node/selector/mimic_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mimic_bash_combat,
		/datum/behavior_tree/node/sequence/mimic_dead_bodies_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mimic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/mimic
	child = /datum/behavior_tree/node/selector/mimic_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/minotaur_food_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/minotaur_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/minotaur_food_5,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/minotaur_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/minotaur_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mirespider_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/mirespider_food_2
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/mirespider_lead_1
	child = /datum/behavior_tree/node/selector/mirespider_inner

/datum/behavior_tree/node/selector/mirespider_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mirespider_bash_combat,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/mirespider_food_2,
		/datum/behavior_tree/node/action/minion/mirespider,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan
	child = /datum/behavior_tree/node/decorator/service/aggro_scan/mirespider_lead_1
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_lurker_after_3
	child = /datum/behavior_tree/node/selector/mirespider_lurker_after_3_logic

/datum/behavior_tree/node/sequence/mirespider_lurker_after_3_x_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_after_3_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/cocoon_target,
		/datum/behavior_tree/node/sequence/mirespider_lurker_after_3_x_combat_1,
		/datum/behavior_tree/node/action/self_recovery,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ranged/opportunistic/mirespider_lurker,
		/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_lurker_after_3,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/mirespider_lurker_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mirespider_paralytic_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_paralytic_lead_1
	child = /datum/behavior_tree/node/selector/mirespider_paralytic_inner

/datum/behavior_tree/node/selector/mirespider_paralytic_inner
	my_nodes = list(
		/datum/behavior_tree/node/action/cocoon_target,
		/datum/behavior_tree/node/sequence/mirespider_paralytic_combat_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_paralytic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_paralytic_lead_1
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/mossback_after_1
	child = /datum/behavior_tree/node/selector/mossback_after_1_logic

/datum/behavior_tree/node/sequence/mossback_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/mossback_after_1_x_food_1
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/mossback_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mossback_after_1_x_bash_combat,
		/datum/behavior_tree/node/sequence/mossback_after_1_x_food_1,
	)

/datum/behavior_tree/node/selector/mossback_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/mossback_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mossback_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/mossback_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/primordial_after_1
	child = /datum/behavior_tree/node/selector/primordial_after_1_logic

/datum/behavior_tree/node/sequence/primordial_after_1_x_combat_4
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/primordial_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ranged/opportunistic,
		/datum/behavior_tree/node/sequence/primordial_after_1_x_combat_4,
		/datum/behavior_tree/node/action/self_recovery,
	)

/datum/behavior_tree/node/selector/primordial_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/primordial_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/primordial_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/primordial_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/rat_undead_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_lead_1
	child = /datum/behavior_tree/node/selector/rat_undead_inner

/datum/behavior_tree/node/selector/rat_undead_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/summon_rat,
		/datum/behavior_tree/node/sequence/rat_undead_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/rat_undead_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		AIBLK_RAT_SUMMON_READY = TRUE,
	)

/datum/behavior_tree/node/sequence/rat_undead_summoned_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_summoned_lead_1
	child = /datum/behavior_tree/node/selector/rat_undead_summoned_inner

/datum/behavior_tree/node/selector/rat_undead_summoned_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/rat_undead_summoned_bash_combat,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/rat_undead_summoned_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_summoned_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		AIBLK_RAT_SUMMON_READY = TRUE,
	)

/datum/behavior_tree/node/decorator/service/target_scan/rat/big_rat_after_1
	child = /datum/behavior_tree/node/selector/big_rat_after_1_logic

/datum/behavior_tree/node/sequence/big_rat_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/big_rat_after_1_x_dead_bodies_eat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_dead_bodies_find_2
	child = /datum/behavior_tree/node/action/find/dead_bodies

/datum/behavior_tree/node/sequence/big_rat_after_1_x_food_eat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_food_find_4
	child = /datum/behavior_tree/node/action/find/food/rat

/datum/behavior_tree/node/selector/big_rat_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_combat_0,
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_dead_bodies_eat_1,
		/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_dead_bodies_find_2,
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_food_eat_3,
		/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_food_find_4,
	)

/datum/behavior_tree/node/selector/big_rat_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/rat/big_rat_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/big_rat_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/big_rat_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/simple_skeleton_after_1
	child = /datum/behavior_tree/node/selector/simple_skeleton_after_1_logic

/datum/behavior_tree/node/sequence/simple_skeleton_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/simple_skeleton_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/simple_skeleton_after_1_x_combat_0,
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
	)

/datum/behavior_tree/node/selector/simple_skeleton_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/simple_skeleton_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/simple_skeleton_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/simple_skeleton_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_spear_after_1
	child = /datum/behavior_tree/node/selector/skeleton_spear_after_1_logic

/datum/behavior_tree/node/selector/skeleton_spear_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/action/melee/static,
	)

/datum/behavior_tree/node/selector/skeleton_spear_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_spear_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_spear_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_spear_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_ranged_after_1
	child = /datum/behavior_tree/node/selector/skeleton_ranged_after_1_logic

/datum/behavior_tree/node/selector/skeleton_ranged_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_ranged_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_ranged_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/simple_skeleton_event_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/simple_skeleton_event_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/simple_skeleton_event_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/skeleton_spear_event_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_spear_event_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/skeleton_spear_event_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/skeleton_ranged_event_after_1
	child = /datum/behavior_tree/node/selector/skeleton_ranged_event_after_1_logic

/datum/behavior_tree/node/selector/skeleton_ranged_event_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/ranged,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_event_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/skeleton_ranged_event_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_event_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_ranged_event_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/spirit_vengeance_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/spirit_vengeance_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/sequence/spirit_vengeance_combat_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/spirit_vengeance_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/spirit_vengeance_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/troll_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/troll_dead_bodies_4
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/troll_food_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/troll_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/sequence/troll_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/troll_dead_bodies_4,
		/datum/behavior_tree/node/sequence/troll_food_5,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/troll_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/troll_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/troll_cave_combat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/troll_cave_dead_bodies_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/troll_cave_food_6
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/troll_cave_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/troll_cave_combat_3,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/troll_cave_dead_bodies_5,
		/datum/behavior_tree/node/sequence/troll_cave_food_6,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/troll_cave_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/troll_cave_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/undead_troll_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_troll_lead_1
	child = /datum/behavior_tree/node/selector/undead_troll_inner

/datum/behavior_tree/node/selector/undead_troll_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/undead_troll_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/undead_troll_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/undead_troll_lead_1
	sync_dispatch = TRUE
	idle_walk_chance = 10
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_after_1
	child = /datum/behavior_tree/node/selector/undead_after_1_logic

/datum/behavior_tree/node/sequence/undead_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/undead_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/undead_after_1_x_bash_combat,
	)

/datum/behavior_tree/node/selector/undead_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/undead_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_wolf_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_fox_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_cabbit_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/fall_through/obstruction_bash
	child = /datum/behavior_tree/node/sequence/obstruction_bash

/datum/behavior_tree/node/sequence/obstruction_bash
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
	)

/bt_action/find/food/rat
	search_range = 3

/datum/behavior_tree/node/action/find/food/rat
	my_action = /bt_action/find/food/rat

/datum/behavior_tree/node/selector/dragger_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/haunt_inner
	sync_dispatch = TRUE
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan/nearest
	child = /datum/behavior_tree/node/selector/generic_logic
	sync_dispatch = TRUE
	passive = TRUE
	can_climb_structures = FALSE
	idle_walk_chance = 5
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/generic_goat_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan
	child = /datum/behavior_tree/node/selector/generic_goat_logic
	sync_dispatch = TRUE
	passive = TRUE
	idle_walk_chance = 5
	initial_blackboard = alist(
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_goat_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

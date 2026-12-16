/mob/living/carbon/human/proc/unarmed_bash_obstacle(obj/target)
	if(next_move > world.time || incapacitated() || !get_num_arms())
		return
	face_atom(target)
	do_attack_animation(target, used_intent?.animname)
	changeNext_move(CLICK_CD_MELEE)
	var/verb_used = length(used_intent?.attack_verb) ? pick(used_intent.attack_verb) : "bashes"
	visible_message(span_danger("[src] [verb_used] [target]!"))
	target.take_damage(get_punch_dmg() * NPC_UNARMED_OBSTACLE_MULT, BRUTE, "blunt", TRUE, get_dir(target, src))

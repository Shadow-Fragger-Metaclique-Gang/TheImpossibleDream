/mob/living/carbon/human/init_ai_brain()
	if(bt_tree)
		init_ai_root(bt_tree)
		return
	return ..()

/mob/living/carbon/human/Destroy()
	if(ai_root)
		SSai.Unregister(src)
	return ..()

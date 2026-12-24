extends Node

## Central signal hub for 2499 อันธพาลครองเมือง.
## Keeps UI, SaveManager, ApiClient, and gameplay scenes decoupled.

@warning_ignore("unused_signal")
signal currency_changed(cash: int, gems: int)
@warning_ignore("unused_signal")
signal exp_changed(exp: float, tier: int)
@warning_ignore("unused_signal")
signal stats_recalculated(stats_dict: Dictionary)
signal auto_log_posted(message: String, category: String)
signal auto_log_entry_posted(entry: Dictionary)
@warning_ignore("unused_signal")
signal tier_upgraded(new_tier: int)
@warning_ignore("unused_signal")
signal item_dropped(item_data: Dictionary)
@warning_ignore("unused_signal")
signal body_parts_changed(body_parts: Dictionary)
@warning_ignore("unused_signal")
signal equipment_changed(equipment: Dictionary)
@warning_ignore("unused_signal")
signal inventory_changed(inventory: Array)
@warning_ignore("unused_signal")
signal stamina_changed(steal_current: int, steal_max: int, brawl_current: int, brawl_max: int)
@warning_ignore("unused_signal")
signal steal_completed(result: Dictionary)
@warning_ignore("unused_signal")
signal pending_counter_created(record: Dictionary)
@warning_ignore("unused_signal")
signal flash_hot_time_changed(event_data: Dictionary, remaining_sec: float)
@warning_ignore("unused_signal")
signal activity_completed(result: Dictionary)
@warning_ignore("unused_signal")
signal occupation_changed(occupation_data: Dictionary, is_secret: bool)
@warning_ignore("unused_signal")
signal secret_occupation_unlocked(occupation_data: Dictionary)
@warning_ignore("unused_signal")
signal free_envelope_claimed(reward: Dictionary)
@warning_ignore("unused_signal")
signal soi_roll_call_claimed(reward: Dictionary)
@warning_ignore("unused_signal")
signal skills_changed(skills: Array, active_combos: Array)
@warning_ignore("unused_signal")
signal skill_draft_requested(reason: String, tier: int)
@warning_ignore("unused_signal")
signal combos_updated(active_combos: Array)
@warning_ignore("unused_signal")
signal battle_replay_completed(result: Dictionary)
@warning_ignore("unused_signal")
signal bidding_requested(target_player: Dictionary)
@warning_ignore("unused_signal")
signal chat_feed_updated()
@warning_ignore("unused_signal")
signal bidding_updated()
@warning_ignore("unused_signal")
signal revenge_list_updated()
@warning_ignore("unused_signal")
signal custom_face_updated(enabled: bool, face_path: String, hidden_by_mod: bool)
@warning_ignore("unused_signal")
signal open_tab_requested(tab_id: String)
@warning_ignore("unused_signal")
signal open_shop_requested(focus_section: String)
@warning_ignore("unused_signal")
signal shop_purchase_completed(receipt: Dictionary)
@warning_ignore("unused_signal")
signal telegram_ready(user_info: Dictionary)
@warning_ignore("unused_signal")
signal telegram_share_completed(result: Dictionary)
@warning_ignore("unused_signal")
signal level_changed(level: int, exp: int, exp_to_next: int)
@warning_ignore("unused_signal")
signal gender_changed(new_gender: String)
@warning_ignore("unused_signal")
signal shards_changed(shards: Dictionary)
@warning_ignore("unused_signal")
signal idle_reward_ready(summary: Dictionary)
@warning_ignore("unused_signal")
signal idle_reward_claimed(summary: Dictionary, doubled: bool)


func post_auto_log(message: String, category: String = "system", action_meta: Dictionary = {}) -> void:
	var entry: Dictionary = {
		"id": "log_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 100000],
		"type": "auto_log",
		"category": category,
		"sender": "ประกาศซอย 2499",
		"text": message,
		"timestamp": int(Time.get_unix_time_from_system()),
		"action_type": str(action_meta.get("action_type", "")),
		"action_label": str(action_meta.get("action_label", "")),
		"target_data": action_meta.get("target_data", {}),
		"resolved": false,
	}
	auto_log_entry_posted.emit(entry)
	auto_log_posted.emit(message, category)

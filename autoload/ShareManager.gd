extends Node

## ShareManager — Autoload for Facebook & Telegram sharing (Patch C).
## Supports:
##  - Facebook sharer URL: https://www.facebook.com/sharer/sharer.php?u=<encoded_url>&quote=<encoded_text>
##  - Telegram share via TelegramBridge (safe get_node_or_null lookup)
## Always records daily quest progress (dq_share) when sharing succeeds.

signal share_completed(channel: String, result: Dictionary)

const DEFAULT_INVITE_URL := "https://gangster2499.pages.dev"


func get_invite_url() -> String:
	var save_node: Node = get_node_or_null("/root/SaveManager")
	var player_id: String = "2499"
	if save_node != null and save_node.get("state") is Dictionary:
		var st: Dictionary = save_node.get("state")
		var tg: Node = get_node_or_null("/root/TelegramBridge")
		if tg != null and tg.has_method("get_user_id"):
			player_id = str(tg.call("get_user_id"))
		elif st.has("player_name"):
			player_id = str(st.get("player_name", "2499")).uri_encode()
	return "%s/?ref=%s" % [DEFAULT_INVITE_URL, player_id]


func build_facebook_share_url(quote_text: String, invite_url: String = "") -> String:
	var url_to_share: String = invite_url if not invite_url.is_empty() else get_invite_url()
	return "https://www.facebook.com/sharer/sharer.php?u=%s&quote=%s" % [
		url_to_share.uri_encode(),
		quote_text.uri_encode(),
	]


func share_to_facebook(quote_text: String, source: String = "general", invite_url: String = "") -> Dictionary:
	var share_url: String = build_facebook_share_url(quote_text, invite_url)
	var opened_browser: bool = false
	if OS.has_feature("web"):
		OS.shell_open(share_url)
		opened_browser = true
	else:
		DisplayServer.clipboard_set(share_url)

	_mark_daily_share_progress(source)
	var result: Dictionary = {
		"ok": true,
		"channel": "facebook",
		"source": source,
		"url": share_url,
		"quote": quote_text,
		"opened_browser": opened_browser,
	}
	share_completed.emit("facebook", result)
	return result


func share_to_telegram(message_text: String, source: String = "general") -> Dictionary:
	var tg: Node = get_node_or_null("/root/TelegramBridge")
	var mode_str: String = "clipboard_fallback"
	if tg != null and tg.has_method("share_game_link"):
		var tg_res: Variant = tg.call("share_game_link", message_text)
		if tg_res is Dictionary:
			mode_str = str((tg_res as Dictionary).get("mode", "telegram_bridge"))
	else:
		DisplayServer.clipboard_set("%s\n%s" % [message_text, get_invite_url()])

	_mark_daily_share_progress(source)
	var result: Dictionary = {
		"ok": true,
		"channel": "telegram",
		"source": source,
		"mode": mode_str,
		"text": message_text,
	}
	share_completed.emit("telegram", result)
	return result


func _mark_daily_share_progress(source: String) -> void:
	var save_node: Node = get_node_or_null("/root/SaveManager")
	if save_node != null and save_node.has_method("progress_daily_quest"):
		save_node.call("progress_daily_quest", "dq_share", 1)
	var bus_node: Node = get_node_or_null("/root/EventBus")
	if bus_node != null and bus_node.has_method("post_auto_log"):
		bus_node.call("post_auto_log", "📤 แชร์เกมจากหน้า %s แล้ว (นับภารกิจรายวัน dq_share)" % source, "share")

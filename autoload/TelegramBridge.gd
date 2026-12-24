extends Node

## Telegram Mini App JS Bridge for 2499 อันธพาลครองเมือง (Day 7).
## Uses Godot 4 JavaScriptBridge to interact with window.Telegram.WebApp on Web builds,
## with safe Editor / Desktop / Headless fallback.

signal webapp_initialized(user_info: Dictionary)
signal invoice_closed(invoice_url: String, status: String)
signal share_dispatched(result: Dictionary)

var is_web_platform: bool = false
var is_telegram_env: bool = false
var init_data_raw: String = ""
var start_param: String = ""
var platform_name: String = "editor"
var color_scheme: String = "light"
var telegram_user: Dictionary = {
	"id": 24990001,
	"username": "gangster_2499_editor",
	"first_name": "นักเลง",
	"last_name": "2499",
	"display_name": "นักเลง 2499",
}

var _pending_invoice_callback: Callable = Callable()
var _pending_invoice_url: String = ""
var _js_invoice_cb: Variant = null


func _ready() -> void:
	initialize_webapp()


func initialize_webapp() -> Dictionary:
	is_web_platform = OS.has_feature("web")
	is_telegram_env = false

	if is_web_platform:
		var has_tg: Variant = JavaScriptBridge.eval(
			"typeof window !== 'undefined' && typeof window.Telegram !== 'undefined' && typeof window.Telegram.WebApp !== 'undefined'",
			true
		)
		if bool(has_tg):
			is_telegram_env = true
			_read_telegram_webapp_context()
		else:
			platform_name = "web_browser"
			_apply_fallback_context("web_browser")
	else:
		platform_name = OS.get_name().to_lower()
		_apply_fallback_context(platform_name)

	# Authenticate with ApiClient (mock or live backend)
	if has_node("/root/ApiClient"):
		ApiClient.auth_telegram(init_data_raw)

	var summary: Dictionary = get_user_summary()
	webapp_initialized.emit(summary)
	if has_node("/root/EventBus"):
		EventBus.telegram_ready.emit(summary)
	return summary


func _read_telegram_webapp_context() -> void:
	# Call WebApp.ready() & WebApp.expand() and set 2499 crimson-gold theme header
	JavaScriptBridge.eval(
		"""
		(function() {
			try {
				var wa = window.Telegram.WebApp;
				if (typeof wa.ready === 'function') wa.ready();
				if (typeof wa.expand === 'function') wa.expand();
				if (typeof wa.setHeaderColor === 'function') wa.setHeaderColor('#8b1e24');
				if (typeof wa.setBackgroundColor === 'function') wa.setBackgroundColor('#faf6ef');
			} catch (e) {}
		})();
		""",
		true
	)

	var raw_json: Variant = JavaScriptBridge.eval(
		"""
		(function() {
			try {
				var wa = window.Telegram.WebApp;
				var u = (wa.initDataUnsafe && wa.initDataUnsafe.user) ? wa.initDataUnsafe.user : {};
				return JSON.stringify({
					initData: wa.initData || '',
					start_param: (wa.initDataUnsafe && wa.initDataUnsafe.start_param) ? String(wa.initDataUnsafe.start_param) : '',
					platform: wa.platform || 'telegram_web',
					colorScheme: wa.colorScheme || 'light',
					user: {
						id: u.id || 0,
						username: u.username || '',
						first_name: u.first_name || '',
						last_name: u.last_name || ''
					}
				});
			} catch (e) {
				return '{}';
			}
		})();
		""",
		true
	)

	var parsed_val: Variant = JSON.parse_string(str(raw_json))
	if parsed_val is Dictionary:
		var data: Dictionary = parsed_val as Dictionary
		init_data_raw = str(data.get("initData", ""))
		start_param = str(data.get("start_param", ""))
		platform_name = str(data.get("platform", "telegram_web"))
		color_scheme = str(data.get("colorScheme", "light"))
		var u_dict: Dictionary = data.get("user", {}) as Dictionary
		var uid: int = int(u_dict.get("id", 0))
		if uid > 0:
			var fname: String = str(u_dict.get("first_name", "")).strip_edges()
			var lname: String = str(u_dict.get("last_name", "")).strip_edges()
			var uname: String = str(u_dict.get("username", "")).strip_edges()
			var disp: String = (fname + " " + lname).strip_edges()
			if disp.is_empty():
				disp = ("@" + uname) if not uname.is_empty() else ("นักเลง #%d" % uid)
			telegram_user = {
				"id": uid,
				"username": uname,
				"first_name": fname,
				"last_name": lname,
				"display_name": disp,
			}
		else:
			_apply_fallback_context(platform_name)
	else:
		_apply_fallback_context("telegram_web")


func _apply_fallback_context(mode_label: String) -> void:
	init_data_raw = "mock_init_data_%s_2499" % mode_label
	var fallback_name: String = "ไอ้หนุ่มซอย 1"
	if has_node("/root/SaveManager"):
		fallback_name = str(SaveManager.state.get("player_name", fallback_name))
	telegram_user = {
		"id": 24990001,
		"username": "gangster_2499",
		"first_name": fallback_name,
		"last_name": "",
		"display_name": fallback_name,
	}


func get_user_summary() -> Dictionary:
	return {
		"is_web": is_web_platform,
		"is_telegram": is_telegram_env,
		"platform": platform_name,
		"color_scheme": color_scheme,
		"start_param": start_param,
		"init_data": init_data_raw,
		"user_id": int(telegram_user.get("id", 0)),
		"username": str(telegram_user.get("username", "")),
		"display_name": str(telegram_user.get("display_name", "")),
	}


func get_user_id() -> int:
	return int(telegram_user.get("id", 0))


func get_username() -> String:
	return str(telegram_user.get("username", ""))


func get_start_param() -> String:
	return start_param


## Opens a Telegram Stars invoice via window.Telegram.WebApp.openInvoice().
## In Editor / non-Telegram browser fallback, resolves safely as "paid" (in ApiClient.MOCK_MODE)
## or "fallback_external" so the UI can handle it gracefully.
func open_invoice(invoice_url: String, callback: Callable = Callable()) -> void:
	_pending_invoice_url = invoice_url
	_pending_invoice_callback = callback

	if is_web_platform and is_telegram_env:
		var has_open_invoice: Variant = JavaScriptBridge.eval(
			"typeof window.Telegram.WebApp.openInvoice === 'function'",
			true
		)
		if bool(has_open_invoice):
			_js_invoice_cb = JavaScriptBridge.create_callback(_on_js_invoice_closed)
			var tg_wa: Variant = JavaScriptBridge.get_interface("Telegram")
			if tg_wa != null:
				tg_wa.WebApp.openInvoice(invoice_url, _js_invoice_cb)
				return

	# Safe fallback for Editor / Desktop / Standalone Browser
	var simulated_status: String = "paid" if (has_node("/root/ApiClient") and ApiClient.MOCK_MODE) else "fallback_external"
	call_deferred("_complete_invoice", invoice_url, simulated_status)


func _on_js_invoice_closed(args: Array) -> void:
	var status: String = str(args[0]) if not args.is_empty() else "cancelled"
	_complete_invoice(_pending_invoice_url, status)


func _complete_invoice(invoice_url: String, status: String) -> void:
	invoice_closed.emit(invoice_url, status)
	var cb: Callable = _pending_invoice_callback
	_pending_invoice_callback = Callable()
	_pending_invoice_url = ""
	if cb.is_valid():
		cb.call(status)


## Opens an external Web Checkout URL (e.g. PromptPay QR checkout page).
func open_external_checkout(checkout_url: String) -> Dictionary:
	if checkout_url.is_empty():
		return {"ok": false, "mode": "empty_url", "url": ""}

	if is_web_platform and is_telegram_env:
		var safe_url: String = checkout_url.replace("\\", "\\\\").replace("'", "\\'")
		JavaScriptBridge.eval(
			"if (window.Telegram && window.Telegram.WebApp && window.Telegram.WebApp.openLink) { window.Telegram.WebApp.openLink('%s'); }" % safe_url,
			true
		)
		return {"ok": true, "mode": "telegram_open_link", "url": checkout_url}

	if is_web_platform:
		var safe_web_url: String = checkout_url.replace("\\", "\\\\").replace("'", "\\'")
		JavaScriptBridge.eval("window.open('%s', '_blank', 'noopener,noreferrer');" % safe_web_url, true)
		return {"ok": true, "mode": "browser_window_open", "url": checkout_url}

	# Editor / Headless fallback: copy link to clipboard rather than popping OS browser during automated tests
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(checkout_url)
	return {"ok": true, "mode": "editor_mock_checkout", "url": checkout_url}


## Shares a battle victory card to Telegram groups via WebApp.switchInlineQuery / Web Share / clipboard fallback.
func share_victory_card(replay_data: Dictionary) -> Dictionary:
	var player_name: String = str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")) if has_node("/root/SaveManager") else "ไอ้หนุ่มซอย 1"
	var won: bool = bool(replay_data.get("player_won", false))
	var rival_name: String = str(replay_data.get("rival_soi_name", "ซอยคู่แข่ง"))
	var a_pwr: int = int(replay_data.get("team_a_power", 0))
	var b_pwr: int = int(replay_data.get("team_b_power", 0))
	var sp_cnt: int = int(replay_data.get("spotlight_count", 0))
	var headline: String = "🏆 ชนะศึกยกพวกตี!" if won else "💥 ลุยศึกยกพวกตีเดือด!"
	var share_text: String = "[2499 อันธพาลครองเมือง] %s %s ปะทะ %s! พลังรวม %d vs %d (ช็อตขิงอาวุธแรร์ %d ช็อต) มาซัดกันใน Telegram Mini App!" % [
		headline,
		player_name,
		rival_name,
		a_pwr,
		b_pwr,
		sp_cnt,
	]
	return share_to_telegram_group(share_text, "battle_victory")


## Shares a Rare Weapon Spotlight moment (S / LEGEND / MYTHIC) to Telegram groups.
func share_rare_weapon_spotlight(item_name: String, rarity: String, owner_name: String = "", quote: String = "") -> Dictionary:
	var who: String = owner_name
	if who.is_empty() and has_node("/root/SaveManager"):
		who = str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var quote_part: String = (" \"%s\"" % quote) if not quote.is_empty() else ""
	var share_text: String = "[2499 อันธพาลครองเมือง] ✨ ช็อตซูมขิงอาวุธแรร์! %s ชู [%s] %s กลางศึกยกพวกตี!%s เข้าซอยมาวัดฝีมือเลย!" % [
		who,
		rarity.to_upper(),
		item_name,
		quote_part,
	]
	return share_to_telegram_group(share_text, "rare_weapon_%s" % rarity.to_lower())


func share_game_link(share_text: String, deep_link_param: String = "idle_x2") -> Dictionary:
	return share_to_telegram_group(share_text, deep_link_param)


func share_to_telegram_group(share_text: String, deep_link_param: String = "") -> Dictionary:
	var dispatch_mode: String = "clipboard_fallback"
	var safe_text: String = share_text.replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ")

	if is_web_platform and is_telegram_env:
		var switched: Variant = JavaScriptBridge.eval(
			"""
			(function() {
				try {
					var wa = window.Telegram.WebApp;
					if (typeof wa.switchInlineQuery === 'function') {
						wa.switchInlineQuery('%s', ['users', 'groups', 'channels']);
						return 'telegram_inline_share';
					}
				} catch (e) {}
				return '';
			})();
			""" % safe_text,
			true
		)
		if not str(switched).is_empty():
			dispatch_mode = str(switched)
	elif is_web_platform:
		var web_shared: Variant = JavaScriptBridge.eval(
			"""
			(function() {
				try {
					if (navigator.share) {
						navigator.share({ title: '2499 อันธพาลครองเมือง', text: '%s' });
						return 'web_navigator_share';
					}
				} catch (e) {}
				return '';
			})();
			""" % safe_text,
			true
		)
		if not str(web_shared).is_empty():
			dispatch_mode = str(web_shared)

	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(share_text)

	var result: Dictionary = {
		"ok": true,
		"mode": dispatch_mode,
		"text": share_text,
		"deep_link_param": deep_link_param,
	}
	share_dispatched.emit(result)
	if has_node("/root/EventBus"):
		EventBus.telegram_share_completed.emit(result)
	return result

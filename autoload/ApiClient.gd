extends Node

## Backend API Client for 2499 อันธพาลครองเมือง (Day 6).
## Supports switching MOCK_MODE = true (offline testing) / false (live HTTPRequest backend).
## Standard Endpoints:
##   POST /auth/telegram
##   GET  /soi/snapshot
##   POST /steal/attempt
##   POST /steal/counter
##   POST /activity/claim
##   POST /bidding/offer
##   GET/POST /chat/messages
##   POST /avatar/upload-face

signal request_completed(endpoint: String, ok: bool, response: Dictionary)
signal mock_mode_changed(is_mock: bool)

const ENDPOINT_AUTH_TELEGRAM := "/auth/telegram"
const ENDPOINT_SOI_SNAPSHOT := "/soi/snapshot"
const ENDPOINT_STEAL_ATTEMPT := "/steal/attempt"
const ENDPOINT_STEAL_COUNTER := "/steal/counter"
const ENDPOINT_ACTIVITY_CLAIM := "/activity/claim"
const ENDPOINT_BIDDING_OFFER := "/bidding/offer"
const ENDPOINT_CHAT_MESSAGES := "/chat/messages"
const ENDPOINT_AVATAR_UPLOAD_FACE := "/avatar/upload-face"
const ENDPOINT_SHOP_CREATE_INVOICE := "/shop/create-invoice"
const ENDPOINT_SHOP_VERIFY_RECEIPT := "/shop/verify-receipt"

var MOCK_MODE: bool = true
var base_url: String = "https://api.gangster2499.example/v1"
var auth_token: String = ""
var request_timeout_sec: float = 12.0


func set_mock_mode(enabled: bool) -> void:
	MOCK_MODE = enabled
	mock_mode_changed.emit(MOCK_MODE)


func set_base_url(url: String) -> void:
	base_url = url.trim_suffix("/")


func auth_telegram(init_data: String, callback: Callable = Callable()) -> void:
	var payload: Dictionary = {
		"init_data": init_data,
		"client_version": str(ConfigManager.get_meta_info().get("version", "1.0.0-mvp")),
		"platform": "web" if OS.has_feature("web") else OS.get_name().to_lower(),
	}
	_send_request(ENDPOINT_AUTH_TELEGRAM, HTTPClient.METHOD_POST, payload, callback)


func get_soi_snapshot(soi_id: String = "", callback: Callable = Callable()) -> void:
	var sid: String = soi_id if not soi_id.is_empty() else str(SaveManager.state.get("soi_id", "ซอย 1"))
	var payload: Dictionary = {"soi_id": sid}
	_send_request(ENDPOINT_SOI_SNAPSHOT, HTTPClient.METHOD_GET, payload, callback)


func attempt_steal(target_id: String, extra: Dictionary = {}, callback: Callable = Callable()) -> void:
	var payload: Dictionary = extra.duplicate(true)
	payload["target_id"] = target_id
	payload["soi_id"] = str(SaveManager.state.get("soi_id", "ซอย 1"))
	_send_request(ENDPOINT_STEAL_ATTEMPT, HTTPClient.METHOD_POST, payload, callback)


func counter_steal(record_id: String, extra: Dictionary = {}, callback: Callable = Callable()) -> void:
	var payload: Dictionary = extra.duplicate(true)
	payload["record_id"] = record_id
	_send_request(ENDPOINT_STEAL_COUNTER, HTTPClient.METHOD_POST, payload, callback)


func claim_activity(activity_id: String, extra: Dictionary = {}, callback: Callable = Callable()) -> void:
	var payload: Dictionary = extra.duplicate(true)
	payload["activity_id"] = activity_id
	_send_request(ENDPOINT_ACTIVITY_CLAIM, HTTPClient.METHOD_POST, payload, callback)


func submit_bidding_offer(offer_payload: Dictionary, callback: Callable = Callable()) -> void:
	var payload: Dictionary = offer_payload.duplicate(true)
	payload["bidding_window_min"] = int(ConfigManager.get_constant("bidding_window_min", 60))
	_send_request(ENDPOINT_BIDDING_OFFER, HTTPClient.METHOD_POST, payload, callback)


func fetch_chat_messages(soi_id: String = "", limit: int = 40, callback: Callable = Callable()) -> void:
	var sid: String = soi_id if not soi_id.is_empty() else str(SaveManager.state.get("soi_id", "ซอย 1"))
	var payload: Dictionary = {"soi_id": sid, "limit": limit}
	_send_request(ENDPOINT_CHAT_MESSAGES, HTTPClient.METHOD_GET, payload, callback)


func post_chat_message(text: String, category: String = "player", callback: Callable = Callable()) -> void:
	var payload: Dictionary = {
		"soi_id": str(SaveManager.state.get("soi_id", "ซอย 1")),
		"sender": str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"text": text,
		"category": category,
	}
	_send_request(ENDPOINT_CHAT_MESSAGES, HTTPClient.METHOD_POST, payload, callback)


func upload_custom_face(image_base64: String, crop_meta: Dictionary, callback: Callable = Callable()) -> void:
	var payload: Dictionary = {
		"player_name": str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"image_base64": image_base64,
		"crop": crop_meta.duplicate(true),
		"filter": "sepia_halftone_2499",
	}
	_send_request(ENDPOINT_AVATAR_UPLOAD_FACE, HTTPClient.METHOD_POST, payload, callback)


func create_shop_invoice(product_id: String, payment_method: String, callback: Callable = Callable()) -> void:
	var item_cfg: Dictionary = ConfigManager.get_shop_item_by_id(product_id)
	var payload: Dictionary = {
		"product_id": product_id,
		"payment_method": payment_method,
		"stars_price": int(item_cfg.get("stars_price", 0)),
		"thb_price": int(item_cfg.get("thb_price", 0)),
		"player_name": str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"soi_id": str(SaveManager.state.get("soi_id", "ซอย 1")),
	}
	_send_request(ENDPOINT_SHOP_CREATE_INVOICE, HTTPClient.METHOD_POST, payload, callback)


func verify_shop_receipt(product_id: String, receipt_id: String, payment_method: String, invoice_status: String = "paid", callback: Callable = Callable()) -> void:
	var payload: Dictionary = {
		"product_id": product_id,
		"receipt_id": receipt_id,
		"payment_method": payment_method,
		"invoice_status": invoice_status,
		"player_name": str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
	}
	_send_request(ENDPOINT_SHOP_VERIFY_RECEIPT, HTTPClient.METHOD_POST, payload, callback)


func _send_request(endpoint: String, method: int, payload: Dictionary, callback: Callable) -> void:
	if MOCK_MODE:
		var mock_res: Dictionary = _build_mock_response(endpoint, method, payload)
		_emit_result(endpoint, true, mock_res, callback)
		return

	var http := HTTPRequest.new()
	http.timeout = request_timeout_sec
	add_child(http)

	var url: String = base_url + endpoint
	var headers: PackedStringArray = PackedStringArray([
		"Content-Type: application/json",
		"Accept: application/json",
	])
	if not auth_token.is_empty():
		headers.append("Authorization: Bearer %s" % auth_token)

	var body: String = ""
	if method == HTTPClient.METHOD_GET and not payload.is_empty():
		var query_parts: PackedStringArray = PackedStringArray()
		for k in payload.keys():
			query_parts.append("%s=%s" % [str(k).uri_encode(), str(payload[k]).uri_encode()])
		url += "?" + "&".join(query_parts)
	elif method != HTTPClient.METHOD_GET:
		body = JSON.stringify(payload)

	http.request_completed.connect(
		_on_http_request_completed.bind(http, endpoint, callback),
		CONNECT_ONE_SHOT
	)

	var err: Error = http.request(url, headers, method, body)
	if err != OK:
		http.queue_free()
		var err_res: Dictionary = {
			"ok": false,
			"error": "request_start_failed",
			"error_code": int(err),
		}
		_emit_result(endpoint, false, err_res, callback)


func _on_http_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	http: HTTPRequest,
	endpoint: String,
	callback: Callable
) -> void:
	if is_instance_valid(http):
		http.queue_free()

	var ok: bool = result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300
	var parsed: Dictionary = {}
	var body_text: String = body.get_string_from_utf8()
	if not body_text.is_empty():
		var json_val: Variant = JSON.parse_string(body_text)
		if json_val is Dictionary:
			parsed = json_val as Dictionary
		else:
			parsed = {"raw": body_text}

	parsed["http_status"] = response_code
	parsed["ok"] = ok
	if endpoint == ENDPOINT_AUTH_TELEGRAM and ok and parsed.has("token"):
		auth_token = str(parsed.get("token", ""))

	_emit_result(endpoint, ok, parsed, callback)


func _emit_result(endpoint: String, ok: bool, response: Dictionary, callback: Callable) -> void:
	request_completed.emit(endpoint, ok, response)
	if callback.is_valid():
		callback.call(ok, response)


func _build_mock_response(endpoint: String, method: int, payload: Dictionary) -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	match endpoint:
		ENDPOINT_AUTH_TELEGRAM:
			auth_token = "mock_jwt_2499_%d" % now_ts
			return {
				"ok": true,
				"mock": true,
				"token": auth_token,
				"telegram_user": {
					"id": 24990001,
					"username": "gangster_2499",
					"display_name": str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
				},
				"server_ts": now_ts,
			}
		ENDPOINT_SOI_SNAPSHOT:
			return {
				"ok": true,
				"mock": true,
				"soi_id": str(payload.get("soi_id", SaveManager.state.get("soi_id", "ซอย 1"))),
				"member_count": int(ConfigManager.get_constant("soi_max_members", 100)),
				"max_members": int(ConfigManager.get_constant("soi_max_members", 100)),
				"top_rich_bounties": SaveManager.get_top_bounty_targets(),
				"server_ts": now_ts,
			}
		ENDPOINT_STEAL_ATTEMPT:
			return {
				"ok": true,
				"mock": true,
				"target_id": str(payload.get("target_id", "")),
				"counter_window_sec": int(ConfigManager.get_constant("counter_steal_window_sec", 300)),
				"server_ts": now_ts,
			}
		ENDPOINT_STEAL_COUNTER:
			return {
				"ok": true,
				"mock": true,
				"record_id": str(payload.get("record_id", "")),
				"status": "caught_red_handed",
				"server_ts": now_ts,
			}
		ENDPOINT_ACTIVITY_CLAIM:
			return {
				"ok": true,
				"mock": true,
				"activity_id": str(payload.get("activity_id", "")),
				"claimed_ts": now_ts,
			}
		ENDPOINT_BIDDING_OFFER:
			return {
				"ok": true,
				"mock": true,
				"auction_id": str(payload.get("auction_id", "bid_%d" % now_ts)),
				"window_min": int(ConfigManager.get_constant("bidding_window_min", 60)),
				"expires_ts": now_ts + int(ConfigManager.get_constant("bidding_window_min", 60)) * 60,
				"telegram_notified": true,
			}
		ENDPOINT_CHAT_MESSAGES:
			if method == HTTPClient.METHOD_POST:
				return {
					"ok": true,
					"mock": true,
					"posted": true,
					"text": str(payload.get("text", "")),
					"server_ts": now_ts,
				}
			return {
				"ok": true,
				"mock": true,
				"messages": SaveManager.get_social_chat_feed(),
				"server_ts": now_ts,
			}
		ENDPOINT_AVATAR_UPLOAD_FACE:
			return {
				"ok": true,
				"mock": true,
				"uploaded": true,
				"moderation_flag": false,
				"hide_custom_face": false,
				"filter": "sepia_halftone_2499",
				"server_ts": now_ts,
			}
		ENDPOINT_SHOP_CREATE_INVOICE:
			var pid: String = str(payload.get("product_id", ""))
			var pmethod: String = str(payload.get("payment_method", "telegram_stars"))
			var inv_id: String = "inv_%s_%d_%d" % [pid, now_ts, randi_range(100, 999)]
			var shop_cfg: Dictionary = ConfigManager.get_shop_config()
			var checkout_path: String = str(shop_cfg.get("promptpay_checkout_path", "/shop/checkout/promptpay"))
			return {
				"ok": true,
				"mock": true,
				"invoice_id": inv_id,
				"product_id": pid,
				"payment_method": pmethod,
				"invoice_url": base_url + "/shop/stars-invoice/" + inv_id,
				"checkout_url": base_url + checkout_path + "?invoice=" + inv_id,
				"amount": int(payload.get("stars_price", 0)) if pmethod == "telegram_stars" else int(payload.get("thb_price", 0)),
				"currency": "XTR" if pmethod == "telegram_stars" else "THB",
				"server_ts": now_ts,
			}
		ENDPOINT_SHOP_VERIFY_RECEIPT:
			var status_str: String = str(payload.get("invoice_status", "paid")).to_lower()
			var is_verified: bool = status_str == "paid" or status_str == "completed"
			var item_cfg: Dictionary = ConfigManager.get_shop_item_by_id(str(payload.get("product_id", "")))
			return {
				"ok": is_verified,
				"mock": true,
				"verified": is_verified,
				"receipt_id": str(payload.get("receipt_id", "rcpt_%d" % now_ts)),
				"product_id": str(payload.get("product_id", "")),
				"payment_method": str(payload.get("payment_method", "telegram_stars")),
				"grants": item_cfg.get("grants", {}),
				"server_ts": now_ts,
			}
		_:
			return {
				"ok": true,
				"mock": true,
				"endpoint": endpoint,
				"server_ts": now_ts,
			}

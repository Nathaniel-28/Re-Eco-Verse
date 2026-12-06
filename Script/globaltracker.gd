extends Node

signal quest_stack_updated

# --- PLAYER IDENTITY ---
var player_name: String = "Eco-Scout"
var player_gender: String = "male"

# --- CORE INVENTORY & CHAPTER ---
var inventory: Dictionary = {}
var current_chapter: int = 1

# --- ASSESSMENT, REWARDS, & TELEMETRY ---
var eco_points: int = 0
var eco_meter: int = 0
var eco_rank: int = 1
var minigame_retries: int = 0
var quiz_wrong_attempts: int = 0
var quiz_missed_questions: int = 0
var quiz_first_try_correct: int = 0
var chapter_1_boss_defeated: bool = false
var chapter_1_quiz_completed: bool = false

# --- STRICT CHRONOLOGICAL MILESTONE FLAGS ---
# Order: 1. Mother -> 2. Father -> 3. Lola There -> 4. Leo -> 5. Mang Ador (Eco-Station & Erosion) -> 6. Boss -> 7. Quiz
var mother_task_done: bool = false
var father_task_done: bool = false
var lola_task_done: bool = false
var leo_task_done: bool = false
var canal_cleared: bool = false
var public_bin_built: bool = false
var water_filtered: bool = false
var erosion_fixed: bool = false

# --- TIME, PERSISTENT TRASH, & QUESTS ---
var current_hour: int = 8
var current_minute: int = 0
var current_day: int = 1
var minutes_until_spawn: int = 60
var days_of_week: Array = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
var active_trash_zones: Dictionary = {}

var current_quest: String = "- Help Mother in the kitchen\nbefore walking to Sinalhan\nHigh School."
var quest_history: Array[String] = ["q1_home_kitchen"]
var has_unread_quest: bool = true

const SAVE_PATH = "user://ecoverse_save.json"

const QUEST_CATALOG: Dictionary = {
	"q1_home_kitchen": {
		"title": "1. Morning Kitchen Duty",
		"description": "Before leaving for Sinalhan High School, help Mother clear the breakfast dishes.\n\nProperly contain used cooking oil (Fats, Oils, and Grease) and compost food scraps so they do not solidify inside household pipes and barangay drainage canals.",
		"npc_name": "Mother",
		"npc_portrait": "res://Assets/Icons/mother_portrait.png",
		"rewards": [
			{"id": "fruit_peels", "qty": 2},
			{"id": "charcoal", "qty": 2},
			{"id": "eco_points", "qty": 25}
		]
	},
	"q2_yard_segregation": {
		"title": "2. Yard Segregation (RA 9003)",
		"description": "Speak with Father in the yard, then visit Lola There before heading out the gate.\n\nSegregate swept yard leaves and plastic sachets under Republic Act 9003 instead of open burning, and learn how topsoil erosion ('banlik') shallowed Sinalhan's river.",
		"npc_name": "Father & Lola There",
		"npc_portrait": "res://Assets/Icons/father_portrait.png",
		"rewards": [
			{"id": "dried_leaves", "qty": 6},
			{"id": "bamboo_pole", "qty": 2},
			{"id": "fine_sand", "qty": 2}
		]
	},
	"q3_street_canal": {
		"title": "3. Commute & Canal Inspection",
		"description": "Walk down the barangay road toward school, collect unsegregated street litter, and meet your classmate and fellow YES-O officer Leo by the clogged drainage grate.\n\nAnalyze how silt, grease, and plastics block floodwater runoff.",
		"npc_name": "Leo",
		"npc_portrait": "res://Assets/Icons/leo_portrait.png",
		"rewards": [
			{"id": "old_fishing_net", "qty": 1},
			{"id": "eco_points", "qty": 25}
		]
	},
	"q4_eco_station": {
		"title": "4. Nursery & Eco-Station Practicum",
		"description": "Visit Mang Ador at the Barangay and School Gulayan Nursery. Use the Eco-Station to craft Organic Compost and stabilize the bare Erosion Zone nearby so you are ready for the riverbank storm.",
		"npc_name": "Mang Ador",
		"npc_portrait": "res://Assets/Icons/mang_ador_portrait.png",
		"rewards": [
			{"id": "compost", "qty": 1},
			{"id": "eco_points", "qty": 50}
		]
	},
	"q5_riverbank_boss": {
		"title": "5. Riverbank Storm Defense",
		"description": "Heavy monsoon rain is approaching Santa Rosa. Return to Mang Ador and select 'Fix Riverbank'.\n\nPlant, water, and fertilize 10 deep-rooted native seedlings across the vulnerable riverbank grid before the downpour washes the topsoil into the canal.",
		"npc_name": "Mang Ador",
		"npc_portrait": "res://Assets/Icons/mang_ador_portrait.png",
		"rewards": [
			{"id": "eco_points", "qty": 100}
		]
	},
	"q6_chapter_quiz": {
		"title": "6. YES-O Field Assessment",
		"description": "The riverbank is secured. Speak with Mang Ador and select 'Take Quiz' to complete your 6-question Chapter 1 Environmental Assessment covering liquid waste, RA 9003 segregation, canal desilting, composting, and vegetative bioengineering.",
		"npc_name": "Mang Ador",
		"npc_portrait": "res://Assets/Icons/mang_ador_portrait.png",
		"rewards": [
			{"id": "eco_points", "qty": 300}
		]
	},
	"q7_chapter_complete": {
		"title": "7. Chapter 1 Completed",
		"description": "You have completed all household, street, Eco-Station, riverbank, and assessment objectives for Chapter 1 in Barangay Sinalhan.",
		"npc_name": "Mang Ador",
		"npc_portrait": "res://Assets/Icons/mang_ador_portrait.png",
		"rewards": [
			{"id": "eco_points", "qty": 100}
		]
	}
}

const CRAFTING_FAQS: Dictionary = {
	"general": "Welcome to the Eco-Station.",
	"recycle": "RECYCLING converts biodegradable or recyclable waste into raw resources.",
	"upcycle": "UPCYCLING transforms discarded materials into higher-value environmental tools.",
	"how_to_use": "1. Select a recipe on the left.\n2. Check your possessed/required materials.\n3. Click Craft Item on the bottom-right."
}

const CRAFTING_RECIPES: Dictionary = {
	"recycle": {
		"organic_compost": {
			"name": "Organic Compost",
			"output_item": "compost",
			"output_qty": 1,
			"materials": {
				"dried_leaves": 3,
				"fruit_peels": 2
			},
			"description": "FIELD APPLICATION: Interact with bare Erosion Zones on the map to plant Seedlings with Organic Compost.\n\nENVIRONMENTAL IMPACT: Restores depleted soil nutrients and increases water infiltration so rainwater soaks into the earth instead of washing silt ('banlik') into Barangay Sinalhan's canals.",
			"eco_meter_reward": 5
		},
		"eco_brick": {
			"name": "Eco-Brick",
			"output_item": "eco_brick",
			"output_qty": 1,
			"materials": {
				"plastic_bottle": 1,
				"plastic_wrapper": 5
			},
			"description": "REQUIRES CLEAN PLASTIC: Wash dirty plastics at the Washing Station first!\n\nFIELD APPLICATION: Use at a Public Bin Spot to build a Designated 3-Bin Public Segregation Station.\n\nENVIRONMENTAL IMPACT: Compacts non-recyclable residual wrappers inside a PET bottle so they cannot clog street drains.",
			"eco_meter_reward": 10
		}
	},
	"upcycle": {
		"garbage_bag": {
			"name": "Heavy-Duty Garbage Bag",
			"output_item": "garbage_bag",
			"output_qty": 1,
			"materials": {
				"dirty_plastic_wrapper": 5
			},
			"description": "PASSIVE UPGRADE: Automatically increases your total trash carrying capacity from 5 to 15 items!\n\nENVIRONMENTAL IMPACT: Repurposes contaminated residual wrappers into durable collection bags for your street sweeps.",
			"eco_meter_reward": 10
		},
		"improvised_water_filter": {
			"name": "Improvised Water Filter",
			"output_item": "water_filter",
			"output_qty": 1,
			"materials": {
				"plastic_bottle": 2,
				"charcoal": 2,
				"fine_sand": 2
			},
			"description": "REQUIRES CLEAN PLASTIC: Wash dirty bottles at the Washing Station first!\n\nFIELD APPLICATION: Install on Contaminated Water Runoff Spots near the canal outflow.\n\nENVIRONMENTAL IMPACT: Uses fine sand and activated charcoal layers to trap suspended silt, oil residue, and odor.",
			"eco_meter_reward": 15
		},
		"trash_scoop_net": {
			"name": "Heavy-Duty Trash Scoop",
			"output_item": "trash_scoop",
			"output_qty": 1,
			"materials": {
				"bamboo_pole": 2,
				"old_fishing_net": 1,
				"plastic_bottle": 2
			},
			"description": "REQUIRES CLEAN PLASTIC: Wash dirty bottles at the Washing Station first!\n\nFIELD APPLICATION: Interact with the Clogged Drainage Canal Grate to dredge out the blockage.\n\nENVIRONMENTAL IMPACT: Combines bamboo poles, reclaimed netting, and plastic bottle floats to safely remove heavy silt and tangled plastics.",
			"eco_meter_reward": 15
		}
	}
}

const QUIZ_DATABASE: Dictionary = {
	1: [
		{
			"question": "Why should used cooking oil and food scraps NEVER be poured down the kitchen sink?",
			"options": [
				"A) Oil solidifies in pipes and binds with mud and plastic to clog drainage canals",
				"B) Cooking oil evaporates immediately into the air",
				"C) Oil cleans the inside of drainage pipes",
				"D) Food scraps make canal water clearer"
			],
			"correct_index": 0,
			"points": 50,
			"fact": "Fats, Oils, and Grease (FOG) cool and solidify inside drains and barangay canals, cementing silt and plastic together into severe flood blockages."
		},
		{
			"question": "Under RA 9003 (Ecological Solid Waste Management Act), how should dried leaves/fruit peels and plastic sachets be segregated at home?",
			"options": [
				"A) Burn both together in the backyard",
				"B) Leaves/peels -> Biodegradable (Compost); Plastic sachets -> Residual (Eco-Bricks)",
				"C) Throw both into the nearest drainage canal",
				"D) Bury plastic sachets under farm soil"
			],
			"correct_index": 1,
			"points": 50,
			"fact": "Segregating at the source allows biodegradable waste to become soil-enriching compost while keeping non-recyclable residual wrappers locked safely inside Eco-Bricks."
		},
		{
			"question": "Why do streets without designated, labeled public trash bins suffer from heavier flooding during the rainy season?",
			"options": [
				"A) Trash bins absorb rainwater like sponges",
				"B) Uncollected litter thrown on the ground washes into grates and blocks floodwater",
				"C) Plastic wrappers help water flow faster",
				"D) Public bins stop rain clouds from forming"
			],
			"correct_index": 1,
			"points": 50,
			"fact": "Providing accessible, clearly labeled public segregation bins deters careless littering and stops single-use plastics from washing into street drains."
		},
		{
			"question": "What happens when eroded topsoil ('banlik' or silt) washes into Barangay Sinalhan's river and drainage canals?",
			"options": [
				"A) It makes the river deeper and clearer for bathing",
				"B) It settles at the bottom (siltation), making waterways shallow and easily flooded",
				"C) It purifies household wastewater automatically",
				"D) It increases fish populations immediately"
			],
			"correct_index": 1,
			"points": 50,
			"fact": "Siltation fills up the bottom of canals and rivers with mud, drastically reducing how much rainwater they can hold before overflowing into streets and homes."
		},
		{
			"question": "Why did converting Sinalhan's farmlands into solid concrete lots make both crop harvests and flooding worse?",
			"options": [
				"A) Concrete absorbs 100% of rainwater",
				"B) Concrete blocks water infiltration, creating fast surface runoff that strips fertile topsoil",
				"C) Concrete adds organic nutrients to nearby farms",
				"D) Concrete cools down the soil"
			],
			"correct_index": 1,
			"points": 50,
			"fact": "Unlike healthy soil enriched with Organic Compost, impermeable concrete prevents rainwater from soaking into the ground, increasing flood runoff and soil erosion."
		},
		{
			"question": "How do deep-rooted native seedlings and bamboo protect Barangay Sinalhan's riverbanks during heavy storms?",
			"options": [
				"A) Their fibrous root networks bind soil particles together like a natural net",
				"B) They push soil into the middle of the river",
				"C) They dry up the river completely",
				"D) They replace the need for waste segregation"
			],
			"correct_index": 0,
			"points": 50,
			"fact": "Vegetative bioengineering uses deep root cohesion to anchor steep riverbanks, preventing landslides and keeping mud out of the water."
		}
	]
}

var _fallback_icon_cache: Dictionary = {}
var _ui_style_cache: Dictionary = {}
var _ui_icon_cache: Dictionary = {}
var _last_sfx_msec: int = 0

func _ready() -> void:
	inventory["seedling"] = 10

func play_ui_click_safe() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_sfx_msec < 140:
		return
	_last_sfx_msec = now
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("click")

# ==============================================================================
# PROCEDURAL 16-BIT RPG MAKER MV/MZ PIXEL-ART UI & ICON ENGINE
# ==============================================================================
func get_ui_icon(icon_name: String) -> Texture2D:
	if _ui_icon_cache.has(icon_name):
		return _ui_icon_cache[icon_name]
		
	var img: Image
	match icon_name:
		"arrow_right":
			img = Image.create(14, 16, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var fill_col := Color(0.98, 0.94, 0.82, 1.0)
			var hi_col := Color(1.0, 0.98, 0.90, 1.0)
			for col_idx in range(6):
				var half_h: int = 5 - col_idx
				var x: int = 3 + col_idx
				var y_start: int = 8 - half_h
				var h: int = half_h * 2 + 1
				img.fill_rect(Rect2i(x, y_start, 1, h), fill_col)
				img.set_pixel(x, y_start, hi_col)
			_apply_custom_outline(img, 14, 16)
		"checkbox_unchecked":
			img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			img.fill_rect(Rect2i(2, 2, 14, 14), Color(0.08, 0.09, 0.08, 0.98))
			img.fill_rect(Rect2i(3, 3, 12, 12), Color(0.68, 0.56, 0.34, 1.0))
			img.fill_rect(Rect2i(4, 4, 10, 10), Color(0.12, 0.15, 0.13, 0.98))
		"checkbox_checked":
			img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			img.fill_rect(Rect2i(2, 2, 14, 14), Color(0.08, 0.09, 0.08, 0.98))
			img.fill_rect(Rect2i(3, 3, 12, 12), Color(0.88, 0.74, 0.38, 1.0))
			img.fill_rect(Rect2i(4, 4, 10, 10), Color(0.14, 0.24, 0.16, 0.98))
			var chk := Color(0.58, 0.98, 0.52, 1.0)
			img.fill_rect(Rect2i(5, 9, 2, 2), chk)
			img.fill_rect(Rect2i(7, 11, 2, 2), chk)
			img.fill_rect(Rect2i(9, 9, 2, 2), chk)
			img.fill_rect(Rect2i(11, 7, 2, 2), chk)
			img.fill_rect(Rect2i(12, 5, 2, 2), chk)
		"palm_hand", "grab_hand":
			img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var palm_light := Color(0.98, 0.94, 0.84, 1.0)
			var palm_shade := Color(0.84, 0.76, 0.62, 1.0)
			img.fill_rect(Rect2i(7, 5, 2, 7), palm_light)
			img.fill_rect(Rect2i(10, 4, 2, 8), palm_light)
			img.fill_rect(Rect2i(13, 5, 2, 7), palm_light)
			img.fill_rect(Rect2i(16, 7, 2, 6), palm_light)
			img.fill_rect(Rect2i(4, 11, 3, 3), palm_light)
			img.fill_rect(Rect2i(5, 13, 3, 3), palm_light)
			img.fill_rect(Rect2i(7, 11, 11, 7), palm_light)
			img.fill_rect(Rect2i(8, 16, 9, 3), palm_shade)
			_apply_custom_outline(img, 24, 24)
		"talk_bubble":
			img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var white := Color(0.98, 0.95, 0.86, 1.0)
			var dot_col := Color(0.24, 0.18, 0.12, 1.0)
			img.fill_rect(Rect2i(4, 5, 16, 11), white)
			img.fill_rect(Rect2i(3, 6, 18, 9), white)
			img.fill_rect(Rect2i(6, 16, 4, 2), white)
			img.fill_rect(Rect2i(5, 18, 2, 2), white)
			img.fill_rect(Rect2i(7, 10, 2, 2), dot_col)
			img.fill_rect(Rect2i(11, 10, 2, 2), dot_col)
			img.fill_rect(Rect2i(15, 10, 2, 2), dot_col)
			_apply_custom_outline(img, 24, 24)
		"door":
			img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var wood = Color(0.65, 0.45, 0.25, 1.0)
			var frame = Color(0.35, 0.22, 0.14, 1.0)
			var knob = Color(0.95, 0.85, 0.45, 1.0)
			img.fill_rect(Rect2i(4, 2, 16, 20), frame)
			img.fill_rect(Rect2i(6, 4, 12, 18), wood)
			img.fill_rect(Rect2i(8, 6, 8, 7), frame)
			img.fill_rect(Rect2i(8, 14, 8, 7), frame)
			img.fill_rect(Rect2i(15, 13, 2, 2), knob)
			_apply_custom_outline(img, 24, 24)
		"red_warning":
			img = Image.create(20, 20, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var red_fill := Color(0.92, 0.20, 0.20, 1.0)
			var red_hi := Color(1.0, 0.42, 0.38, 1.0)
			var white := Color(1.0, 0.98, 0.92, 1.0)
			for row in range(14):
				var y: int = 3 + row
				var half_w: int = int(floor(row * 0.55)) + 1
				var x_start: int = 10 - half_w
				var w: int = half_w * 2
				img.fill_rect(Rect2i(x_start, y, w, 1), red_fill)
				img.set_pixel(x_start, y, red_hi)
			img.fill_rect(Rect2i(9, 7, 2, 5), white)
			img.fill_rect(Rect2i(9, 14, 2, 2), white)
			_apply_custom_outline(img, 20, 20)
		_:
			img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			
	var tex := ImageTexture.create_from_image(img)
	_ui_icon_cache[icon_name] = tex
	return tex

func _apply_custom_outline(img: Image, w: int, h: int) -> void:
	var copy = img.duplicate()
	var out_col := Color(0.08, 0.07, 0.06, 0.96)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if copy.get_pixel(x, y).a == 0.0:
				if copy.get_pixel(x - 1, y).a > 0.5 or copy.get_pixel(x + 1, y).a > 0.5 or copy.get_pixel(x, y - 1).a > 0.5 or copy.get_pixel(x, y + 1).a > 0.5:
					img.set_pixel(x, y, out_col)

# 100% Uniform Circular Button Style (No dark bottom-quarter slice!)
func get_circle_button_style(state: String = "normal") -> StyleBoxTexture:
	var cache_key: String = "circle_btn_80_" + state # CHANGED: Updated cache key to prevent old 60px overlap
	if _ui_style_cache.has(cache_key):
		return _ui_style_cache[cache_key].duplicate()
		
	var size: int = 80 # CHANGED: Increased from 60 to 80
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	var outline := Color(0.07, 0.06, 0.05, 0.98)
	var border_gold := Color(0.82, 0.66, 0.36, 1.0)
	var body_col := Color(0.32, 0.23, 0.15, 0.98)
	
	if state == "hover":
		border_gold = Color(1.0, 0.88, 0.46, 1.0)
		body_col = Color(0.46, 0.34, 0.22, 1.0)
	elif state == "pressed":
		border_gold = Color(0.72, 0.56, 0.28, 1.0)
		body_col = Color(0.24, 0.17, 0.11, 1.0)
		
	var center := Vector2(size * 0.5 - 0.5, size * 0.5 - 0.5)
	var r_outer: float = size * 0.5 - 1.5
	var r_gold: float = r_outer - 2.0
	var r_inner: float = r_gold - 2.5
	
	for y in range(size):
		for x in range(size):
			var d: float = Vector2(x, y).distance_to(center)
			if d <= r_inner:
				img.set_pixel(x, y, body_col)
			elif d <= r_gold:
				img.set_pixel(x, y, border_gold)
			elif d <= r_outer:
				img.set_pixel(x, y, outline)
				
	var tex := ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	_ui_style_cache[cache_key] = sb
	return sb.duplicate()

func get_pixel_window_style(variant: String = "default") -> StyleBoxTexture:
	var cache_key: String = "win_" + variant
	if _ui_style_cache.has(cache_key):
		return _ui_style_cache[cache_key].duplicate()
		
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	var outer_dark := Color(0.07, 0.05, 0.04, 0.98)
	var wood_mid := Color(0.28, 0.18, 0.11, 0.98)
	var trim_bright := Color(0.82, 0.66, 0.36, 1.0)
	var trim_shadow := Color(0.48, 0.35, 0.18, 1.0)
	var bg_main := Color(0.11, 0.15, 0.13, 0.97)
	var bg_dither := Color(0.13, 0.18, 0.15, 0.97)
	var rivet_col := Color(0.95, 0.84, 0.52, 1.0)
	
	# 1. DIALOGUE BOX STYLE: Top border ONLY (No left, bottom, or right borders!)
	if variant == "dialogue_top_only":
		for y in range(24):
			for x in range(24):
				if y == 0 or y == 4:
					img.set_pixel(x, y, outer_dark)
				elif y == 1:
					img.set_pixel(x, y, wood_mid)
				elif y == 2:
					img.set_pixel(x, y, trim_bright)
				elif y == 3:
					img.set_pixel(x, y, trim_shadow)
				else:
					img.set_pixel(x, y, bg_main if ((x + y) % 2 == 0) else bg_dither)
		var dlg_tex := ImageTexture.create_from_image(img)
		var dlg_sb := StyleBoxTexture.new()
		dlg_sb.texture = dlg_tex
		dlg_sb.texture_margin_left = 0
		dlg_sb.texture_margin_right = 0
		dlg_sb.texture_margin_bottom = 0
		dlg_sb.texture_margin_top = 5
		dlg_sb.content_margin_left = 16
		dlg_sb.content_margin_right = 16
		dlg_sb.content_margin_top = 8
		dlg_sb.content_margin_bottom = 8
		_ui_style_cache[cache_key] = dlg_sb
		return dlg_sb.duplicate()
		
	# 2. CHARACTER SELECT TEXTBOX STYLE: Smooth dark-wood field (no checkerboard dither)
	if variant in ["name_input_normal", "name_input_focus"]:
		var is_foc: bool = (variant == "name_input_focus")
		var b_col := Color(0.92, 0.78, 0.42, 1.0) if is_foc else Color(0.58, 0.45, 0.28, 1.0)
		var fill_col := Color(0.09, 0.12, 0.11, 0.96) if is_foc else Color(0.08, 0.10, 0.09, 0.94)
		img.fill_rect(Rect2i(1, 0, 22, 24), outer_dark)
		img.fill_rect(Rect2i(0, 1, 24, 22), outer_dark)
		img.fill_rect(Rect2i(1, 1, 22, 22), b_col)
		img.fill_rect(Rect2i(2, 2, 20, 20), Color(0.05, 0.07, 0.06, 1.0))
		img.fill_rect(Rect2i(3, 3, 18, 18), fill_col)
		var inp_tex := ImageTexture.create_from_image(img)
		var inp_sb := StyleBoxTexture.new()
		inp_sb.texture = inp_tex
		inp_sb.texture_margin_left = 5
		inp_sb.texture_margin_top = 5
		inp_sb.texture_margin_right = 5
		inp_sb.texture_margin_bottom = 5
		inp_sb.content_margin_left = 10
		inp_sb.content_margin_right = 10
		inp_sb.content_margin_top = 4
		inp_sb.content_margin_bottom = 4
		_ui_style_cache[cache_key] = inp_sb
		return inp_sb.duplicate()
	
	if variant == "portrait_frame_top":
		img.fill_rect(Rect2i(2, 0, 20, 24), outer_dark)
		img.fill_rect(Rect2i(0, 2, 24, 20), outer_dark)
		img.fill_rect(Rect2i(1, 1, 22, 22), outer_dark)
		img.fill_rect(Rect2i(2, 2, 20, 20), wood_mid)
		img.fill_rect(Rect2i(3, 3, 18, 18), trim_shadow)
		img.fill_rect(Rect2i(3, 3, 17, 1), trim_bright)
		img.fill_rect(Rect2i(3, 3, 1, 17), trim_bright)
		img.fill_rect(Rect2i(4, 4, 16, 16), outer_dark)
		img.fill_rect(Rect2i(5, 5, 14, 14), Color(0, 0, 0, 0))
		for pt in [Vector2i(3, 3), Vector2i(20, 3), Vector2i(3, 20), Vector2i(20, 20)]:
			img.set_pixel(pt.x, pt.y, rivet_col)
		var top_tex := ImageTexture.create_from_image(img)
		var top_sb := StyleBoxTexture.new()
		top_sb.texture = top_tex
		top_sb.texture_margin_left = 7
		top_sb.texture_margin_top = 7
		top_sb.texture_margin_right = 7
		top_sb.texture_margin_bottom = 7
		_ui_style_cache[cache_key] = top_sb
		return top_sb.duplicate()
		
	match variant:
		"portrait_bg":
			wood_mid = Color(0.18, 0.12, 0.08, 0.98)
			trim_bright = Color(0.45, 0.36, 0.22, 1.0)
			trim_shadow = Color(0.12, 0.09, 0.06, 1.0)
			bg_main = Color(0.14, 0.20, 0.17, 0.98)
			bg_dither = Color(0.17, 0.24, 0.20, 0.98)
		"book_cover":
			wood_mid = Color(0.32, 0.19, 0.11, 0.99)
			trim_bright = Color(0.76, 0.56, 0.28, 1.0)
			bg_main = Color(0.22, 0.14, 0.09, 0.99)
			bg_dither = Color(0.25, 0.16, 0.10, 0.99)
		"book_page":
			wood_mid = Color(0.24, 0.18, 0.13, 0.98)
			trim_bright = Color(0.58, 0.48, 0.34, 1.0)
			trim_shadow = Color(0.34, 0.28, 0.20, 1.0)
			bg_main = Color(0.14, 0.15, 0.14, 0.98)
			bg_dither = Color(0.16, 0.17, 0.16, 0.98)
		"inset":
			wood_mid = Color(0.08, 0.10, 0.09, 0.98)
			trim_bright = Color(0.32, 0.46, 0.36, 1.0)
			trim_shadow = Color(0.06, 0.08, 0.07, 1.0)
			bg_main = Color(0.08, 0.11, 0.10, 0.96)
			bg_dither = Color(0.09, 0.12, 0.11, 0.96)
		"slot_normal":
			wood_mid = Color(0.07, 0.09, 0.08, 0.98)
			trim_bright = Color(0.28, 0.38, 0.32, 1.0)
			trim_shadow = Color(0.05, 0.06, 0.06, 1.0)
			bg_main = Color(0.07, 0.09, 0.08, 0.96)
			bg_dither = Color(0.08, 0.11, 0.10, 0.96)
		"slot_selected":
			wood_mid = Color(0.24, 0.18, 0.08, 0.98)
			trim_bright = Color(0.96, 0.82, 0.38, 1.0)
			trim_shadow = Color(0.68, 0.52, 0.18, 1.0)
			bg_main = Color(0.14, 0.20, 0.15, 0.98)
			bg_dither = Color(0.17, 0.24, 0.18, 0.98)
		"badge_gold":
			wood_mid = Color(0.22, 0.15, 0.09, 0.98)
			trim_bright = Color(0.88, 0.72, 0.38, 1.0)
			trim_shadow = Color(0.52, 0.38, 0.18, 1.0)
			bg_main = Color(0.14, 0.11, 0.09, 0.95)
			bg_dither = Color(0.16, 0.13, 0.10, 0.95)
		"toast":
			wood_mid = Color(0.16, 0.24, 0.18, 0.96)
			trim_bright = Color(0.52, 0.86, 0.52, 1.0)
			trim_shadow = Color(0.24, 0.48, 0.26, 1.0)
			bg_main = Color(0.09, 0.13, 0.11, 0.94)
			bg_dither = Color(0.11, 0.15, 0.13, 0.94)
			
	img.fill_rect(Rect2i(2, 0, 20, 24), outer_dark)
	img.fill_rect(Rect2i(0, 2, 24, 20), outer_dark)
	img.fill_rect(Rect2i(1, 1, 22, 22), outer_dark)
	img.fill_rect(Rect2i(2, 2, 20, 20), wood_mid)
	img.fill_rect(Rect2i(3, 3, 18, 18), trim_shadow)
	img.fill_rect(Rect2i(3, 3, 17, 1), trim_bright)
	img.fill_rect(Rect2i(3, 3, 1, 17), trim_bright)
	img.fill_rect(Rect2i(4, 4, 16, 16), outer_dark)
	for y in range(5, 19):
		for x in range(5, 19):
			img.set_pixel(x, y, bg_main if ((x + y) % 2 == 0) else bg_dither)
			
	if variant in ["default", "book_cover", "slot_selected"]:
		for pt in [Vector2i(3, 3), Vector2i(20, 3), Vector2i(3, 20), Vector2i(20, 20)]:
			img.set_pixel(pt.x, pt.y, rivet_col)
			
	var tex := ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 7
	sb.texture_margin_top = 7
	sb.texture_margin_right = 7
	sb.texture_margin_bottom = 7
	sb.content_margin_left = 10
	sb.content_margin_top = 8
	sb.content_margin_right = 10
	sb.content_margin_bottom = 8
	
	_ui_style_cache[cache_key] = sb
	return sb.duplicate()

func get_pixel_button_style(state: String = "normal", accent: String = "green") -> StyleBoxTexture:
	var cache_key: String = "btn_" + state + "_" + accent
	if _ui_style_cache.has(cache_key):
		return _ui_style_cache[cache_key].duplicate()
		
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	var outline := Color(0.06, 0.08, 0.07, 0.98)
	var top_hi := Color(0.46, 0.78, 0.44, 1.0)
	var body_col := Color(0.20, 0.44, 0.24, 0.98)
	var bot_bevel := Color(0.10, 0.24, 0.13, 1.0)
	
	if accent == "wood":
		top_hi = Color(0.78, 0.62, 0.36, 1.0)
		body_col = Color(0.32, 0.23, 0.15, 0.98)
		bot_bevel = Color(0.18, 0.12, 0.08, 1.0)
	elif accent == "danger":
		top_hi = Color(0.88, 0.42, 0.38, 1.0)
		body_col = Color(0.52, 0.18, 0.18, 0.98)
		bot_bevel = Color(0.28, 0.09, 0.09, 1.0)
		
	if state == "hover":
		top_hi = top_hi.lightened(0.18)
		body_col = body_col.lightened(0.14)
	elif state == "pressed":
		body_col = body_col.darkened(0.12)
		top_hi = bot_bevel
	elif state == "disabled":
		top_hi = Color(0.38, 0.40, 0.39, 1.0)
		body_col = Color(0.22, 0.24, 0.23, 0.95)
		bot_bevel = Color(0.13, 0.14, 0.14, 1.0)
		
	img.fill_rect(Rect2i(1, 0, 18, 20), outline)
	img.fill_rect(Rect2i(0, 1, 20, 18), outline)
	img.fill_rect(Rect2i(1, 1, 18, 18), bot_bevel)
	var body_h: int = 16 if state != "pressed" else 17
	var body_y: int = 1 if state != "pressed" else 2
	img.fill_rect(Rect2i(2, body_y, 16, body_h), body_col)
	img.fill_rect(Rect2i(2, body_y, 16, 1), top_hi)
	img.fill_rect(Rect2i(2, body_y, 1, body_h - 1), top_hi)
	
	var tex := ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 6
	sb.texture_margin_top = 6
	sb.texture_margin_right = 6
	sb.texture_margin_bottom = 6
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6 if state != "pressed" else 8
	sb.content_margin_bottom = 8 if state != "pressed" else 6
	
	_ui_style_cache[cache_key] = sb
	return sb.duplicate()

func apply_pixel_button(btn: Button, accent: String = "green") -> void:
	if not is_instance_valid(btn):
		return
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", get_pixel_button_style("normal", accent))
	btn.add_theme_stylebox_override("hover", get_pixel_button_style("hover", accent))
	btn.add_theme_stylebox_override("pressed", get_pixel_button_style("pressed", accent))
	btn.add_theme_stylebox_override("disabled", get_pixel_button_style("disabled", accent))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.72))
	btn.add_theme_color_override("font_pressed_color", Color(0.85, 0.85, 0.78))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.56))
	btn.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.06))
	btn.add_theme_constant_override("outline_size", 3)

func reset_for_new_game(selected_gender: String = "male") -> void:
	player_name = "Eco-Scout"
	player_gender = selected_gender
	inventory.clear()
	inventory["seedling"] = 10
	current_chapter = 1
	eco_points = 0
	eco_meter = 0
	eco_rank = 1
	minigame_retries = 0
	quiz_wrong_attempts = 0
	quiz_missed_questions = 0
	quiz_first_try_correct = 0
	chapter_1_boss_defeated = false
	chapter_1_quiz_completed = false
	
	mother_task_done = false
	father_task_done = false
	lola_task_done = false
	leo_task_done = false
	canal_cleared = false
	public_bin_built = false
	water_filtered = false
	erosion_fixed = false
	
	current_hour = 8
	current_minute = 0
	current_day = 1
	minutes_until_spawn = 60
	active_trash_zones.clear()
	
	current_quest = "- Help Mother in the kitchen\nbefore walking to Sinalhan\nHigh School."
	quest_history = ["q1_home_kitchen"]
	has_unread_quest = true
	save_game()

# Enforces Strict Chronological Progression:
# 1. Mother -> 2. Father -> 3. Lola There -> 4. Leo -> 5. Mang Ador (Eco-Station & Erosion) -> 6. Riverbank Boss -> 7. Quiz
func check_and_advance_quest_progression() -> void:
	if chapter_1_quiz_completed:
		update_quest("Chapter 1 Complete.\nThank you for playing the\nRe:Eco-Verse Beta.")
		return
	if chapter_1_boss_defeated:
		update_quest("- Return to Mang Ador for your\nChapter 1 Assessment Quiz.")
		return
	if erosion_fixed or canal_cleared or public_bin_built:
		update_quest("- Return to Mang Ador.\n- Select 'Fix Riverbank'\nto face the storm.")
		return
	if leo_task_done:
		update_quest("- Craft tools at Mang Ador's\nEco-Station and restore the\nbare Erosion Zone.")
		return
	if lola_task_done:
		update_quest("- Walk into town and find Leo\nnear the clogged canal.\n- Collect litter on the streets.")
		return
	if father_task_done:
		update_quest("- Speak with Lola There at home\nto hear her riverbank memory.")
		return
	if mother_task_done:
		update_quest("- Speak with Father in the yard\nto finish RA 9003 segregation.")
		return
	update_quest("- Help Mother in the kitchen\nbefore walking to Sinalhan\nHigh School.")

func get_item_icon(item_id: String, variant: int = 1) -> Texture2D:
	var candidates: Array[String] = [
		"res://Assets/Icons/" + item_id + ".png",
		"res://Assets/Icons/" + item_id + "_" + str(variant) + ".png",
		"res://Assets/Icons/" + item_id + "_1.png"
	]
	if item_id in ["compost", "organic_compost"]:
		candidates.insert(0, "res://Assets/Icons/organic_compost.png")
		candidates.append("res://Assets/Icons/compost.png")
	elif item_id in ["water_filter", "improvised_water_filter"]:
		candidates.insert(0, "res://Assets/Icons/improvised_water_filter.png")
		candidates.append("res://Assets/Icons/water_filter.png")
	elif item_id in ["trash_scoop", "trash_scoop_net", "heavy_duty_trash_scoop"]:
		candidates.insert(0, "res://Assets/Icons/heavy_duty_trash_scoop.png")
		candidates.append("res://Assets/Icons/trash_scoop_net.png")
		candidates.append("res://Assets/Icons/trash_scoop.png")
	elif item_id == "eco_brick":
		candidates.insert(0, "res://Assets/Icons/eco_brick.png")
	elif item_id == "quest_book":
		candidates.insert(0, "res://Assets/Icons/quest_book.png")
		candidates.append("res://Assets/Icons/book.png")
	elif item_id == "watering_can":
		candidates.insert(0, "res://Assets/Icons/watering_can.png")
	elif item_id == "seed_packet":
		candidates.insert(0, "res://Assets/Icons/seedling.png")
		
	for path in candidates:
		if ResourceLoader.exists(path):
			var tex = load(path)
			if tex is Texture2D:
				return tex
				
	if _fallback_icon_cache.has(item_id):
		return _fallback_icon_cache[item_id]
		
	var generated = _create_detailed_48x48_pixel_icon(item_id)
	_fallback_icon_cache[item_id] = generated
	return generated

func _create_detailed_48x48_pixel_icon(item_id: String) -> ImageTexture:
	var img = Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	match item_id:
		"watering_can":
			img.fill_rect(Rect2i(14, 18, 18, 18), Color(0.28, 0.58, 0.86))
			img.fill_rect(Rect2i(16, 20, 14, 6), Color(0.45, 0.75, 0.96))
			img.fill_rect(Rect2i(16, 12, 12, 3), Color(0.22, 0.44, 0.68))
			img.fill_rect(Rect2i(9, 16, 5, 14), Color(0.22, 0.44, 0.68))
			img.fill_rect(Rect2i(11, 18, 3, 10), Color(0, 0, 0, 0))
			img.fill_rect(Rect2i(32, 22, 6, 4), Color(0.28, 0.58, 0.86))
			img.fill_rect(Rect2i(36, 16, 5, 6), Color(0.88, 0.72, 0.34))
			img.fill_rect(Rect2i(41, 24, 3, 4), Color(0.45, 0.85, 1.0))
			img.fill_rect(Rect2i(38, 30, 3, 4), Color(0.45, 0.85, 1.0))
		"bamboo_pole":
			for y in range(6, 42):
				img.fill_rect(Rect2i(13, y, 8, 1), Color(0.38, 0.65, 0.24))
				img.fill_rect(Rect2i(15, y, 3, 1), Color(0.62, 0.88, 0.42))
				img.fill_rect(Rect2i(26, y, 8, 1), Color(0.32, 0.58, 0.20))
				img.fill_rect(Rect2i(28, y, 3, 1), Color(0.54, 0.80, 0.36))
			for node_y in [14, 24, 34]:
				img.fill_rect(Rect2i(12, node_y, 10, 2), Color(0.20, 0.38, 0.12))
				img.fill_rect(Rect2i(25, node_y, 10, 2), Color(0.20, 0.38, 0.12))
		"fruit_peels":
			img.fill_rect(Rect2i(10, 22, 28, 12), Color(0.92, 0.74, 0.16))
			img.fill_rect(Rect2i(14, 14, 18, 10), Color(0.98, 0.88, 0.28))
			img.fill_rect(Rect2i(20, 9, 6, 5), Color(0.42, 0.26, 0.12))
			img.fill_rect(Rect2i(8, 30, 10, 6), Color(0.78, 0.56, 0.12))
			img.fill_rect(Rect2i(30, 30, 10, 6), Color(0.78, 0.56, 0.12))
		"charcoal":
			img.fill_rect(Rect2i(9, 22, 17, 15), Color(0.15, 0.15, 0.18))
			img.fill_rect(Rect2i(22, 18, 17, 17), Color(0.21, 0.21, 0.25))
			img.fill_rect(Rect2i(15, 11, 16, 13), Color(0.28, 0.28, 0.33))
			img.fill_rect(Rect2i(18, 13, 7, 4), Color(0.46, 0.46, 0.52))
			img.fill_rect(Rect2i(26, 22, 6, 5), Color(0.40, 0.40, 0.45))
		"fine_sand":
			img.fill_rect(Rect2i(8, 28, 32, 12), Color(0.78, 0.66, 0.38))
			img.fill_rect(Rect2i(12, 20, 24, 10), Color(0.88, 0.78, 0.48))
			img.fill_rect(Rect2i(17, 15, 14, 7), Color(0.95, 0.86, 0.58))
		"old_fishing_net":
			for x in range(10, 39, 5):
				img.fill_rect(Rect2i(x, 10, 2, 28), Color(0.58, 0.70, 0.72))
			for y in range(10, 39, 5):
				img.fill_rect(Rect2i(10, y, 28, 2), Color(0.72, 0.82, 0.84))
			img.fill_rect(Rect2i(8, 8, 6, 6), Color(0.76, 0.52, 0.28))
			img.fill_rect(Rect2i(34, 8, 6, 6), Color(0.76, 0.52, 0.28))
		"eco_points":
			img.fill_rect(Rect2i(10, 10, 28, 28), Color(0.94, 0.78, 0.20))
			img.fill_rect(Rect2i(14, 14, 20, 20), Color(0.28, 0.74, 0.36))
			img.fill_rect(Rect2i(19, 19, 10, 10), Color(0.72, 0.98, 0.68))
		_:
			img.fill_rect(Rect2i(10, 10, 28, 28), Color(0.42, 0.78, 0.42))
			img.fill_rect(Rect2i(15, 15, 18, 18), Color(0.72, 0.94, 0.72))
			
	_apply_pixel_outline(img)
	return ImageTexture.create_from_image(img)

func _apply_pixel_outline(img: Image) -> void:
	var copy = img.duplicate()
	var outline_col := Color(0.08, 0.09, 0.10, 0.98)
	for y in range(1, 47):
		for x in range(1, 47):
			if copy.get_pixel(x, y).a == 0.0:
				if copy.get_pixel(x - 1, y).a > 0.5 or copy.get_pixel(x + 1, y).a > 0.5 or copy.get_pixel(x, y - 1).a > 0.5 or copy.get_pixel(x, y + 1).a > 0.5:
					img.set_pixel(x, y, outline_col)

func get_time_string() -> String:
	var am_pm = "AM"
	var display_hour = current_hour
	if current_hour >= 12:
		am_pm = "PM"
		if current_hour > 12:
			display_hour -= 12
	if display_hour == 0:
		display_hour = 12
	var min_str = "%02d" % current_minute
	return days_of_week[current_day - 1] + "  |  " + str(display_hour) + ":" + min_str + " " + am_pm

func _resolve_quest_id_from_text(text: String) -> String:
	var lower = text.to_lower()
	if "help mother" in lower or "kitchen" in lower:
		return "q1_home_kitchen"
	elif "father" in lower or "lola" in lower or "yard" in lower:
		return "q2_yard_segregation"
	elif "walk into town" in lower or "find leo" in lower:
		return "q3_street_canal"
	elif "inspect the clogged" in lower or "craft" in lower or "eco-station" in lower:
		return "q4_eco_station"
	elif "fix riverbank" in lower:
		return "q5_riverbank_boss"
	elif "assessment quiz" in lower:
		return "q6_chapter_quiz"
	elif "chapter 1 complete" in lower:
		return "q7_chapter_complete"
	return "q1_home_kitchen"

func update_quest(new_text: String) -> void:
	current_quest = new_text
	var q_id: String = _resolve_quest_id_from_text(new_text)
	if not quest_history.has(q_id):
		quest_history.append(q_id)
		has_unread_quest = true
	quest_stack_updated.emit()
	
	if has_node("/root/HUDManager") and HUDManager.has_method("update_quest_ui"):
		HUDManager.update_quest_ui()
	save_game()

func save_game() -> void:
	var save_data = {
		"inventory": inventory,
		"current_chapter": current_chapter,
		"eco_points": eco_points,
		"eco_meter": eco_meter,
		"eco_rank": eco_rank,
		"telemetry_retries": minigame_retries,
		"quiz_wrong_attempts": quiz_wrong_attempts,
		"quiz_missed_questions": quiz_missed_questions,
		"quiz_first_try_correct": quiz_first_try_correct,
		"chapter_1_boss_defeated": chapter_1_boss_defeated,
		"chapter_1_quiz_completed": chapter_1_quiz_completed,
		"mother_task_done": mother_task_done,
		"father_task_done": father_task_done,
		"lola_task_done": lola_task_done,
		"leo_task_done": leo_task_done,
		"canal_cleared": canal_cleared,
		"public_bin_built": public_bin_built,
		"water_filtered": water_filtered,
		"erosion_fixed": erosion_fixed,
		"current_hour": current_hour,
		"current_minute": current_minute,
		"current_day": current_day,
		"minutes_until_spawn": minutes_until_spawn,
		"active_trash_zones": active_trash_zones,
		"player_name": player_name,
		"player_gender": player_gender,
		"current_quest": current_quest,
		"quest_history": quest_history
	}
	var json_string = JSON.stringify(save_data, "\t")
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var saved_data = JSON.parse_string(json_string)
		if typeof(saved_data) == TYPE_DICTIONARY:
			inventory = saved_data.get("inventory", {})
			current_chapter = int(saved_data.get("current_chapter", 1))
			eco_points = int(saved_data.get("eco_points", 0))
			eco_meter = int(saved_data.get("eco_meter", 0))
			eco_rank = int(saved_data.get("eco_rank", 1))
			minigame_retries = int(saved_data.get("telemetry_retries", 0))
			quiz_wrong_attempts = int(saved_data.get("quiz_wrong_attempts", 0))
			quiz_missed_questions = int(saved_data.get("quiz_missed_questions", 0))
			quiz_first_try_correct = int(saved_data.get("quiz_first_try_correct", 0))
			chapter_1_boss_defeated = bool(saved_data.get("chapter_1_boss_defeated", false))
			chapter_1_quiz_completed = bool(saved_data.get("chapter_1_quiz_completed", false))
			
			mother_task_done = bool(saved_data.get("mother_task_done", false))
			father_task_done = bool(saved_data.get("father_task_done", false))
			lola_task_done = bool(saved_data.get("lola_task_done", false))
			leo_task_done = bool(saved_data.get("leo_task_done", false))
			canal_cleared = bool(saved_data.get("canal_cleared", false))
			public_bin_built = bool(saved_data.get("public_bin_built", false))
			water_filtered = bool(saved_data.get("water_filtered", false))
			erosion_fixed = bool(saved_data.get("erosion_fixed", false))
			
			current_hour = int(saved_data.get("current_hour", 8))
			current_minute = int(saved_data.get("current_minute", 0))
			current_day = int(saved_data.get("current_day", 1))
			minutes_until_spawn = int(saved_data.get("minutes_until_spawn", 60))
			active_trash_zones = saved_data.get("active_trash_zones", {})
			player_name = str(saved_data.get("player_name", "Eco-Scout"))
			player_gender = str(saved_data.get("player_gender", "male"))
			current_quest = saved_data.get("current_quest", "- Help Mother in the kitchen\nbefore walking to Sinalhan\nHigh School.")
			var saved_hist = saved_data.get("quest_history", ["q1_home_kitchen"])
			quest_history.clear()
			for item in saved_hist:
				quest_history.append(str(item))
			if quest_history.is_empty():
				quest_history.append("q1_home_kitchen")
			quest_stack_updated.emit()

func add_item(item_name: String, amount: int = 1) -> void:
	if inventory.has(item_name):
		inventory[item_name] += amount
	else:
		inventory[item_name] = amount

func can_craft(mode: String, recipe_id: String) -> bool:
	if not CRAFTING_RECIPES.has(mode) or not CRAFTING_RECIPES[mode].has(recipe_id): return false
	var recipe = CRAFTING_RECIPES[mode][recipe_id]
	var required_materials: Dictionary = recipe["materials"]
	for mat_name in required_materials.keys():
		var needed_qty: int = required_materials[mat_name]
		var player_qty: int = int(inventory.get(mat_name, 0))
		if player_qty < needed_qty:
			return false
	return true

func get_recipe_info(mode: String, recipe_id: String) -> Dictionary:
	if not CRAFTING_RECIPES.has(mode) or not CRAFTING_RECIPES[mode].has(recipe_id): return {}
	var recipe = CRAFTING_RECIPES[mode][recipe_id]
	var material_status: Array = []
	for mat_name in recipe["materials"].keys():
		var needed: int = recipe["materials"][mat_name]
		var owned: int = int(inventory.get(mat_name, 0))
		material_status.append({
			"material": mat_name,
			"owned": owned,
			"needed": needed,
			"has_enough": owned >= needed
		})
	return {
		"name": recipe["name"],
		"description": recipe["description"],
		"output_item": recipe["output_item"],
		"output_qty": recipe["output_qty"],
		"materials_list": material_status,
		"can_craft": can_craft(mode, recipe_id)
	}

func execute_craft(mode: String, recipe_id: String) -> bool:
	if not can_craft(mode, recipe_id): return false
	var recipe = CRAFTING_RECIPES[mode][recipe_id]
	var required_materials: Dictionary = recipe["materials"]
	for mat_name in required_materials.keys():
		var needed_qty: int = required_materials[mat_name]
		inventory[mat_name] -= needed_qty
		if inventory[mat_name] <= 0:
			inventory.erase(mat_name)
	add_item(recipe["output_item"], recipe["output_qty"])
	eco_meter += recipe.get("eco_meter_reward", 5)
	save_game()
	return true

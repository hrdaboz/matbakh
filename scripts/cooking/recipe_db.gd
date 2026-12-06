extends Node
## RecipeDB Autoload
## Holds the authentic Adeni Zurbian (الزربيان العدني) vertical slice definition,
## ingredient catalog, cookware specs, and station camera presets ported from MATBAKH.

enum PrepState {
	RAW,
	MEASURED,
	WASHED,
	SOAKED,
	SLICED,
	DICED,
	MINCED,
	MIXED,
	CARAMELIZED,
	COOKED,
}

const HEAT_SPECS: Dictionary = {
	0: {"key": "off", "label_ar": "مطفأة", "watts": 0.0, "target_c": 24.0, "flame_scale": 0.0},
	1: {"key": "very-low", "label_ar": "هادئة جداً", "watts": 350.0, "target_c": 115.0, "flame_scale": 0.34},
	2: {"key": "low", "label_ar": "هادئة", "watts": 750.0, "target_c": 150.0, "flame_scale": 0.54},
	3: {"key": "medium", "label_ar": "متوسطة", "watts": 1450.0, "target_c": 172.0, "flame_scale": 0.76},
	4: {"key": "medium-high", "label_ar": "فوق المتوسطة", "watts": 2200.0, "target_c": 230.0, "flame_scale": 0.96},
	5: {"key": "high", "label_ar": "عالية", "watts": 3100.0, "target_c": 290.0, "flame_scale": 1.20},
}

const BURNER_SLOTS: Dictionary = {
	"front-left": {"label_ar": "الشعلة الأمامية اليسرى", "pos": Vector3(-1.08, 0.955, -1.54)},
	"front-right": {"label_ar": "الشعلة الأمامية اليمنى", "pos": Vector3(-0.64, 0.955, -1.54)},
	"back-left": {"label_ar": "الشعلة الخلفية اليسرى", "pos": Vector3(-1.08, 0.955, -1.83)},
	"back-right": {"label_ar": "الشعلة الخلفية اليمنى", "pos": Vector3(-0.64, 0.955, -1.83)},
}

const CAMERA_STATIONS: Dictionary = {
	"overview": {
		"label_ar": "نظرة عامة",
		"pos": Vector3(1.18, 2.02, 1.82),
		"target": Vector3(-0.02, 0.96, -0.45),
		"fov": 48.0,
	},
	"stove": {
		"label_ar": "الموقد",
		"pos": Vector3(-0.42, 1.66, -0.18),
		"target": Vector3(-0.88, 1.00, -1.62),
		"fov": 40.0,
	},
	"prep": {
		"label_ar": "التحضير",
		"pos": Vector3(0.06, 1.60, 1.68),
		"target": Vector3(0.08, 0.91, 0.46),
		"fov": 42.0,
	},
	"spices": {
		"label_ar": "البهارات",
		"pos": Vector3(0.76, 1.66, -1.16),
		"target": Vector3(0.76, 1.59, -1.91),
		"fov": 36.0,
	},
	"serving": {
		"label_ar": "التقديم",
		"pos": Vector3(1.72, 1.56, -0.24),
		"target": Vector3(1.72, 1.05, -1.62),
		"fov": 40.0,
	},
}

const INGREDIENTS: Dictionary = {
	"basmati-rice": {
		"name_ar": "أرز بسمتي",
		"name_en": "Basmati Rice",
		"default_grams": 450.0,
		"is_liquid": false,
		"cuttable": false,
		"washable": true,
		"color": Color("#F3EDE0"),
	},
	"yellow-onion": {
		"name_ar": "بصل أصفر",
		"name_en": "Yellow Onion",
		"default_grams": 180.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.SLICED,
		"washable": false,
		"color": Color("#E2B96E"),
	},
	"tomato": {
		"name_ar": "طماطم طازجة",
		"name_en": "Tomato",
		"default_grams": 160.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.DICED,
		"washable": true,
		"color": Color("#C9442E"),
	},
	"garlic": {
		"name_ar": "ثوم طازج",
		"name_en": "Garlic",
		"default_grams": 30.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.MINCED,
		"washable": false,
		"color": Color("#EFE7D6"),
	},
	"fresh-ginger": {
		"name_ar": "زنجبيل طازج",
		"name_en": "Fresh Ginger",
		"default_grams": 25.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.MINCED,
		"washable": true,
		"color": Color("#D2B078"),
	},
	"lamb-chunks": {
		"name_ar": "قطع لحم الضأن",
		"name_en": "Lamb Chunks",
		"default_grams": 650.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.DICED,
		"washable": true,
		"color": Color("#962E2A"),
	},
	"potato": {
		"name_ar": "بطاطس مقشرة",
		"name_en": "Potato",
		"default_grams": 260.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.DICED,
		"washable": true,
		"color": Color("#C9A56B"),
	},
	"lemon": {
		"name_ar": "ليمون طازج",
		"name_en": "Lemon",
		"default_grams": 80.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.SLICED,
		"washable": true,
		"color": Color("#E8CA43"),
	},
	"green-chili": {
		"name_ar": "فلفل أخضر حار",
		"name_en": "Green Chili",
		"default_grams": 20.0,
		"is_liquid": false,
		"cuttable": true,
		"cut_target_state": PrepState.SLICED,
		"washable": true,
		"color": Color("#3A7E2E"),
	},
	"water": {
		"name_ar": "ماء نقي",
		"name_en": "Water",
		"default_ml": 400.0,
		"is_liquid": true,
		"cuttable": false,
		"washable": false,
		"color": Color("#8BD4EA"),
	},
	"cooking-oil": {
		"name_ar": "سمن / زيت طبخ",
		"name_en": "Ghee / Cooking Oil",
		"default_ml": 75.0,
		"is_liquid": true,
		"cuttable": false,
		"washable": false,
		"color": Color("#E0B348"),
	},
	"yogurt": {
		"name_ar": "لبن زبادي",
		"name_en": "Yogurt",
		"default_ml": 160.0,
		"is_liquid": true,
		"cuttable": false,
		"washable": false,
		"color": Color("#F2ECE1"),
	},
	"zurbian-spices": {
		"name_ar": "بهارات الزربيان العدني",
		"name_en": "Adeni Zurbian Spices",
		"default_grams": 24.0,
		"is_liquid": false,
		"cuttable": false,
		"washable": false,
		"color": Color("#8C4B24"),
	},
	"saffron": {
		"name_ar": "زعفران منقوع",
		"name_en": "Saffron Infusion",
		"default_ml": 60.0,
		"is_liquid": true,
		"cuttable": false,
		"washable": false,
		"color": Color("#E27D1A"),
	},
	"turmeric-cardamom": {
		"name_ar": "كركم وهيل",
		"name_en": "Turmeric & Cardamom",
		"default_grams": 18.0,
		"is_liquid": false,
		"cuttable": false,
		"washable": false,
		"color": Color("#D4981C"),
	},
}

const EQUIPMENT_SPECS: Dictionary = {
	"brass-pot-large": {
		"name_ar": "القدر النحاسي الكبير",
		"is_heat_vessel": true,
		"capacity_ml": 6500.0,
		"capacity_grams": 6000.0,
		"conductivity": 0.95,
		"thermal_mass": 1.6,
		"cooling_rate": 0.022,
		"max_safe_c": 205.0,
		"burn_temp_c": 225.0,
		"boil_temp_c": 100.0,
		"home_pos": Vector3(-1.08, 0.955, -1.54),
		"default_burner": "front-left",
	},
	"brass-pan": {
		"name_ar": "المقلاة النحاسية",
		"is_heat_vessel": true,
		"capacity_ml": 1800.0,
		"capacity_grams": 1400.0,
		"conductivity": 1.08,
		"thermal_mass": 0.95,
		"cooling_rate": 0.036,
		"max_safe_c": 195.0,
		"burn_temp_c": 215.0,
		"boil_temp_c": 100.0,
		"home_pos": Vector3(-0.64, 0.955, -1.54),
		"default_burner": "front-right",
	},
	"enamel-pot": {
		"name_ar": "قدر المرق المطلي",
		"is_heat_vessel": true,
		"capacity_ml": 5000.0,
		"capacity_grams": 4500.0,
		"conductivity": 0.82,
		"thermal_mass": 1.45,
		"cooling_rate": 0.020,
		"max_safe_c": 200.0,
		"burn_temp_c": 220.0,
		"boil_temp_c": 100.0,
		"home_pos": Vector3(-1.08, 0.955, -1.83),
		"default_burner": "back-left",
	},
	"clay-haradah": {
		"name_ar": "الحرضة الفخارية اليمنية",
		"is_heat_vessel": true,
		"capacity_ml": 4500.0,
		"capacity_grams": 4200.0,
		"conductivity": 0.92,
		"thermal_mass": 1.4,
		"cooling_rate": 0.009,
		"max_safe_c": 210.0,
		"burn_temp_c": 230.0,
		"boil_temp_c": 100.0,
		"home_pos": Vector3(0.30, 0.90, -1.62),
		"default_burner": "",
	},
	"mixing-bowl": {
		"name_ar": "وعاء الخلط الخشبي",
		"is_heat_vessel": false,
		"capacity_ml": 3200.0,
		"capacity_grams": 2800.0,
		"home_pos": Vector3(0.80, 0.90, 0.36),
	},
	"serving-dish": {
		"name_ar": "طبق التقديم المحفور",
		"is_heat_vessel": false,
		"capacity_ml": 3500.0,
		"capacity_grams": 3200.0,
		"home_pos": Vector3(2.02, 0.90, -1.56),
	},
}

## Easy, complete 5-step Adeni Zurbian playable dish optimized for smooth touch & desktop play
const ZURBIAN_STAGES: Array[Dictionary] = [
	{
		"id": "wash_and_chop",
		"title_ar": "الخطوة ١/٥ · غسل الأرز وتقطيع البصل",
		"instruction_ar": "اسحب وعاء الأرز إلى حوض الماء، ثم اسحب البصل إلى اللوح وحرّك السكين فوقه.",
		"focus_station": "prep",
		"checks": ["rice_washed", "onion_cut"],
	},
	{
		"id": "add_base_to_pot",
		"title_ar": "الخطوة ٢/٥ · وضع البصل واللحم في القدر",
		"instruction_ar": "اسحب البصل المقطع وقطع اللحم وأفلتها داخل القدر النحاسي على الموقد.",
		"focus_station": "overview",
		"checks": ["pot_has_onion", "pot_has_protein"],
	},
	{
		"id": "pour_water",
		"title_ar": "الخطوة ٣/٥ · سكب الماء من الإبريق",
		"instruction_ar": "اسحب إبريق الماء فوق القدر وثبّته قليلاً حتى يمتلئ بالماء ثم أعده للطاولة.",
		"focus_station": "stove",
		"checks": ["pot_has_liquid"],
	},
	{
		"id": "heat_and_stir",
		"title_ar": "الخطوة ٤/٥ · إشعال الموقد والتحريك",
		"instruction_ar": "أدر مفتاح الشعلة الأمامي بالسحب أو اللمس، ثم اسحب الملعقة وحرّك داخل القدر.",
		"focus_station": "stove",
		"checks": ["burner_lit", "pot_stirred", "pot_hot"],
	},
	{
		"id": "rice_cover_serve",
		"title_ar": "الخطوة ٥/٥ · الأرز والتغطية والتقديم",
		"instruction_ar": "اسحب الأرز للقدر، ثم اسحب الغطاء النحاسي فوق القدر، وعند النضج اسحب القدر لطبق التقديم!",
		"focus_station": "overview",
		"checks": ["pot_has_rice", "pot_cooked", "dish_served"],
	},
]


static func get_prep_label_ar(state: int) -> String:
	match state:
		PrepState.RAW: return "طازج"
		PrepState.MEASURED: return "مقاس"
		PrepState.WASHED: return "مغسول"
		PrepState.SOAKED: return "منقوع"
		PrepState.SLICED: return "شرائح"
		PrepState.DICED: return "مقطع مكعبات"
		PrepState.MINCED: return "مفروم"
		PrepState.MIXED: return "مخلوط"
		PrepState.CARAMELIZED: return "مكرمل"
		PrepState.COOKED: return "ناضج"
	return "طازج"

extends Node3D
# one night shift

const Lib := preload("res://lib.gd")
const Player := preload("res://player.gd")
const World := preload("res://world.gd")
const Jobs := preload("res://jobs.gd")
const People := preload("res://people.gd")
const Sword := preload("res://sword.gd")
const Tools := preload("res://tools.gd")
const Monsters := preload("res://monsters.gd")
const Scare := preload("res://scare.gd")
const FX := preload("res://fx.gd")
const Night6 := preload("res://night6.gd")
const Blink := preload("res://blink.gd")
const Haunt := preload("res://haunt.gd")
const Store := preload("res://store.gd")
const Mind := preload("res://mind.gd")
const Guide := preload("res://guide.gd")
const Cutscene := preload("res://cutscene.gd")
const Events := preload("res://events.gd")
const Office := preload("res://office.gd")
const Scenery := preload("res://scenery.gd")
const Activities := preload("res://activities.gd")
const MOODS := {"hurry": "I'm in a rush. ", "grumpy": "Ugh. Finally. ", "generous": "Lovely night, isn't it? ", "chill": ""}

const NIGHTS := [
	{"quota": 5, "mimics": 2, "tells": 1, "pool": ["teeth", "eye", "photo", "expired"], "trash": 2, "lights": 1, "fuses": 3, "stock": 0, "thieves": 0, "long": 0.0, "biter": 0, "fuel": 0, "crawler": 0.0, "static": 0.0, "beams": 0, "patience": 160.0, "chase": 2.3, "listener": 0.0, "moth": 0.0, "bait": 0},
	{"quota": 5, "mimics": 3, "tells": 1, "pool": ["teeth", "eye", "black", "photo", "expired", "name"], "trash": 3, "lights": 2, "fuses": 4, "stock": 2, "thieves": 0, "long": 80.0, "biter": 1, "fuel": 0, "crawler": 0.0, "static": 0.0, "beams": 0, "patience": 140.0, "chase": 2.7, "listener": 0.0, "moth": 0.0, "bait": 0},
	{"quota": 5, "mimics": 3, "tells": 1, "pool": ["black", "expired", "name", "item", "car", "job"], "trash": 3, "lights": 2, "fuses": 4, "stock": 3, "thieves": 0, "long": 65.0, "biter": 1, "fuel": 1, "crawler": 55.0, "static": 0.0, "beams": 0, "patience": 120.0, "chase": 2.9, "listener": 80.0, "moth": 0.0, "bait": 0},
	{"quota": 5, "mimics": 3, "tells": 1, "pool": ["name", "number", "birth", "item", "car", "job", "place"], "trash": 4, "lights": 3, "fuses": 5, "stock": 3, "thieves": 2, "long": 55.0, "biter": 1, "fuel": 1, "crawler": 50.0, "static": 60.0, "beams": 0, "patience": 105.0, "chase": 3.1, "listener": 70.0, "moth": 55.0, "bait": 1},
	{"quota": 5, "mimics": 4, "tells": 1, "pool": ["name", "number", "item", "car", "job", "place", "echo"], "trash": 4, "lights": 3, "fuses": 5, "stock": 3, "thieves": 2, "long": 50.0, "biter": 1, "fuel": 1, "crawler": 45.0, "static": 55.0, "beams": 1, "patience": 95.0, "chase": 3.3, "listener": 62.0, "moth": 50.0, "bait": 2},
	{"quota": 3, "mimics": 1, "tells": 1, "pool": ["name", "number", "item", "car", "echo"], "trash": 3, "lights": 0, "fuses": 5, "stock": 2, "thieves": 0, "long": 0.0, "biter": 0, "fuel": 1, "crawler": 0.0, "static": 0.0, "beams": 0, "patience": 200.0, "chase": 3.0, "listener": 0.0, "moth": 0.0, "bait": 0},
]
const CAR_COLORS := {"green": Color(0.3, 0.6, 0.35), "red": Color(0.75, 0.2, 0.2), "yellow": Color(0.9, 0.75, 0.2), "blue": Color(0.2, 0.35, 0.7), "white": Color(0.85, 0.85, 0.85), "black": Color(0.12, 0.12, 0.14), "purple": Color(0.45, 0.25, 0.6), "orange": Color(0.95, 0.5, 0.12), "grey": Color(0.45, 0.47, 0.5), "brown": Color(0.42, 0.26, 0.14), "pink": Color(0.95, 0.5, 0.65)}
const COUNTER_SPOT := Vector3(3.0, 0, 1.2)
const WINDOW_SPOT := Vector3(7.75, 0, 1.0)
const HINTS := ["Check every ID. Ask your questions. R draws the sword.", "Something tall is out tonight. Your camera is loaded: press 2.", "Stay quiet for the blind one. Flares for the winged one (3).", "Listen for the office screen.", "The manager is coming tonight. There is a time clock by the storage door.", "Something is very wrong with the station tonight. Read your book (B). The night dog is hiding somewhere."]

var ui                      # main.gd
var night := 1
var cfg: Dictionary
var player: Player
var env: Environment
var lamps: Array = []
var uses: Array = []        # things you can press E on
# these belong to whichever player is acting right now
var current_use:
	get: return player.current_use
	set(v): player.current_use = v
var health := 3
var strikes := 0
var money := 15
var whip_owned := false
var activities = null
var bay := 0                 # which parking space the next customer takes
var events = null              # random surprises
var office = null
var change_chance := 0.4       # how often someone pays with too much
var deals := {}               # haggling: what the shopkeeper will accept tonight
var dropped: Array = []        # things put down on the floor
var guide_data: Array = []     # where the blue arrow points: [place, words]
var guide_wait := 0.0
var mind = null
var handled := 0
var elapsed := 0.0
var over := false
var power := true
var queue: Array = []
var customer = null
var next_customer := 6.0
var carry: String:
	get: return player.carry
	set(v): player.carry = v
var jobs
var light_times: Array = []
var thieves_left := 0
var next_thief := 50.0
var thief = null
var monsters: Array = []
var long_timer := 0.0
var crawl_timer := 0.0
var static_timer := 0.0
var static_left := 0.0
var beams_done := false
var finale := false
var scaring := false
var spraying := 0.0
var amb_timer := 12.0
var sword_out: bool:
	get: return player.tool == "sword"
var swinging: bool:
	get: return player.swinging
	set(v): player.swinging = v
var slain := 0
var let_in := 0
var thieves_stopped := 0
var thieves_lost := 0
var scares := 0
var holding: bool:           # the friend's E key, or the test bot
	get: return player.holding
	set(v): player.holding = v
var host: Player             # in co-op `player` is swapped to the friend while they act
var partners: Array = []     # co-op: everyone except the host (up to 3)
var puppet := false          # true on the friend's computer: it only shows the host's game
var puppets_near_door: Array = []
var listener_timer := 0.0
var moth_timer := 0.0
var baits := 0
var flares := 3
var sauce := 3
var flare := {}
var clock_wait := 0.0
var coffee_used := false
var album: Array = []        # monsters you caught on camera
var beaten: Array = []
var heart_timer := 0.0
var fx: FX
var hum: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var n6 = null                # night six only
var haunt = null
var cutscene = null
var escaping := false

# ------------------------------------------------------------------ world
func _ready() -> void:
	rng.randomize()
	cfg = NIGHTS[night - 1]
	build_world()
	build_station()
	World.build(self)
	Store.build(self)
	Office.build(self)
	Events.build(self)
	var scenery := Scenery.new()
	scenery.set_meta("static", true)
	add_child(scenery)
	scenery.setup(self)
	player = Player.new()
	player.game = self
	add_child(player)
	host = player
	player.position = Vector3(5.4, 0.05, 1.2) if not puppet else Vector3(5.4, 0.05, 2.6)
	player.rotation.y = PI / 2
	player.sensitivity = ui.settings.sensitivity
	Monsters.setup(self)
	fx = FX.new()
	fx.game = self
	add_child(fx)
	for c in get_children():      # everything so far exists on both computers
		c.set_meta("static", true)
	if not puppet:
		setup_tasks()
	elif night >= 6:
		var dim := Haunt.new()
		dim.g = self
		dim.mood()
		dim.free()
	mind = Mind.new()
	mind.g = self
	mind.set_meta("static", true)
	add_child(mind)
	var guide := Guide.new()
	guide.g = self
	guide.set_meta("static", true)
	add_child(guide)
	Lib.loop(self, "ambient", -16.0)
	hum = Lib.loop(self, "hum", -26.0)
	ui.banner("NIGHT %d\n12:00 AM" % night, 3.0)
	ui.hint(HINTS[night - 1], 9.0)
	if events:
		ui.hint("TONIGHT: " + events.RULES[events.rule] + "\n" + HINTS[night - 1], 10.0)

func build_world() -> void:
	(func(): load("res://optimize.gd").world(self, load("res://mesher.gd").line_range)).call_deferred()
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://sky.gdshader")
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.48, 0.72)
	env.ambient_light_energy = 1.05
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 16.0
	env.fog_depth_end = 95.0
	env.fog_light_color = Color(0.015, 0.02, 0.045)
	env.glow_enabled = ui.settings.quality > 0
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.9, 0.5, 0)
	moon.light_color = Color(0.45, 0.55, 0.9)
	moon.light_energy = 0.6
	moon.shadow_enabled = ui.settings.quality > 0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 30.0
	add_child(moon)
	for ix in 7:
		for iz in 7:
			Lib.box(self, Vector3(-30 + ix * 10, -0.55, -20 + iz * 10), Vector3(10, 1, 10), Color(0.23, 0.18, 0.16))
	for i in 30:
		var p := Vector3(rng.randf_range(-29, 29), 0, rng.randf_range(-21, 29))
		if absf(p.x) > 26 or p.z < -16.0:
			Lib.model("cactus", self, p, rng.randf() * TAU, rng.randf_range(0.7, 1.4))
	for i in 60:
		Lib.ball(self, Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-15, 23)), rng.randf_range(0.04, 0.16), Color(0.3, 0.25, 0.22), false, Vector3(1, 0.5, 1))

func lamp(pos: Vector3, color: Color, energy: float, reach: float, powered := true) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.8
	add_child(l)
	if powered:
		lamps.append([l, energy])
		Lib.box(self, pos + Vector3(0, 0.22, 0), Vector3(1.2, 0.08, 0.35), color, false, true)

func wall(x: float, z: float, w: float, d: float, y := 1.6, h := 3.2, color := Color(0.62, 0.55, 0.45)) -> void:
	Lib.box(self, Vector3(x, y, z), Vector3(w, h, d), color)

func build_station() -> void:
	for ix in 7:
		for iz in 5:
			Lib.box(self, Vector3(-6 + ix * 2, 0.0, -4 + iz * 2), Vector3(2, 0.04, 2), Color(0.5, 0.48, 0.5) if (ix + iz) % 2 else Color(0.33, 0.31, 0.36), false)
	Lib.box(self, Vector3(0, 3.3, 0), Vector3(14.4, 0.2, 10.4), Color(0.2, 0.19, 0.24), false)
	wall(-0.925, -5, 12.55, 0.25)          # back wall, with the door to the office
	wall(7.025, -5, 0.35, 0.25)
	wall(6.1, -5, 1.5, 0.25, 2.8, 0.8)
	wall(-7, -1.9, 0.25, 6.2)
	wall(-7, 4.35, 0.25, 1.3)
	wall(-7, 2.45, 0.25, 2.5, 2.9, 0.6)
	var trim := Color(0.6, 0.15, 0.15)
	var frame := Color(0.2, 0.2, 0.26)
	for s in [-1, 1]:                      # front windows and door
		wall(s * 4.1, 5, 6.2, 0.25, 0.5, 1.0)
		wall(s * 4.1, 5, 6.2, 0.25, 2.9, 0.6, trim)
		for x in [1.1, 4.1, 7.0]:
			wall(s * x, 5, 0.2, 0.3, 1.8, 1.7, frame)
		Lib.collider(self, Vector3(s * 4.1, 1.8, 5), Vector3(6.2, 1.6, 0.2))
	wall(0, 5, 2.2, 0.25, 2.9, 0.6, trim)
	wall(7, -2.55, 0.25, 4.9)              # east wall with drive-thru window
	wall(7, 3.55, 0.25, 2.9)
	wall(7, 1.0, 0.25, 2.2, 0.5, 1.0)
	wall(7, 1.0, 0.25, 2.2, 2.8, 0.8, trim)
	Lib.collider(self, Vector3(7, 1.7, 1), Vector3(0.2, 1.4, 2.2))
	wall(-5.75, -2.2, 2.5, 0.2)            # storage (left) and office (right)
	wall(-2.8, -2.2, 0.6, 0.2)
	wall(-2.5, -3.6, 0.2, 2.8)
	wall(-3.8, -2.2, 1.4, 0.2, 2.8, 0.8)
	wall(3.05, -2.2, 1.1, 0.2)
	wall(6.0, -2.2, 2.0, 0.2)
	wall(2.5, -3.6, 0.2, 2.8)
	wall(4.3, -2.2, 1.4, 0.2, 2.8, 0.8)
	Lib.model("counter_long", self, Vector3(3.8, 0, 1.3), -PI / 2)
	Lib.collider(self, Vector3(3.8, 0.5, 1.3), Vector3(0.7, 1.0, 3.8))
	Lib.model("coffee", self, Vector3(3.8, 1.08, -0.2), PI / 2, 0.7)
	for x in [-4.6, -1.3]:
		Lib.model("snack_shelf", self, Vector3(x, 0, 0.48), 0.0).scale = Vector3(0.9, 0.92, 0.65)
		Lib.model("snack_shelf", self, Vector3(x, 0, 0.17), PI).scale = Vector3(0.9, 0.92, 0.65)
		Lib.collider(self, Vector3(x, 1.0, 0.33), Vector3(1.9, 1.8, 0.7))
	Lib.model("lockers", self, Vector3(-6.55, 0, -3.3), PI / 2)
	Lib.collider(self, Vector3(-6.55, 1.0, -3.3), Vector3(0.6, 2.0, 1.9))
	Lib.box(self, Vector3(4.2, 0.82, -4.5), Vector3(1.8, 0.08, 0.8), Color(0.4, 0.28, 0.2), false)
	Lib.collider(self, Vector3(4.2, 0.45, -4.5), Vector3(1.8, 0.9, 0.8))
	Lib.model("security_monitor", self, Vector3(3.8, 0.86, -4.55), 0.0, 0.8)
	Lib.model("radio", self, Vector3(4.8, 0.86, -4.55), -0.2, 0.55)
	Lib.model("security_camera", self, Vector3(-6.7, 2.4, 4.7), PI * 0.8, 0.6)
	Lib.model("fuse_box", self, Vector3(-4.6, 1.4, -4.78), 0.0)
	Lib.model("alarm", self, Vector3(6.72, 0.7, -1.7), -PI / 2, 0.7)
	Lib.model("canopy", self, Vector3(0, 0, 12), 0.0, 1.05)
	for x in [-2.6, 2.6]:
		Lib.model("fuel_pump", self, Vector3(x, 0, 12), 0.0)
		Lib.collider(self, Vector3(x, 1, 12), Vector3(1.0, 2, 0.6))
	Lib.model("dumpster", self, Vector3(-10, 0, 7), 0.3)
	Lib.collider(self, Vector3(-10, 0.7, 7), Vector3(2.1, 1.4, 1.3))
	Lib.model("generator", self, Vector3(9.5, 0, -7.5), 0.0, 1.2)
	Lib.collider(self, Vector3(9.5, 0.6, -7.5), Vector3(1.5, 1.2, 1.0))
	Lib.model("gas_sign", self, Vector3(11, 0, 8), 0.0)
	lamp(Vector3(-3.2, 2.9, 1.6), Color(1.0, 0.9, 0.72), 1.1, 8.0)
	lamp(Vector3(3.6, 2.9, 1.2), Color(1.0, 0.9, 0.72), 1.0, 7.0)
	lamp(Vector3(-4.7, 2.8, -3.6), Color(0.8, 0.85, 1.0), 0.7, 4.5)
	lamp(Vector3(4.6, 2.8, -3.6), Color(0.8, 0.85, 1.0), 0.6, 4.5)
	lamp(Vector3(0, 3.0, 12), Color(1.0, 0.95, 0.75), 1.4, 9.0)
	lamp(Vector3(9, 2.8, 1), Color(1.0, 0.75, 0.45), 1.0, 6.0, false)
	lamp(Vector3(-9.5, 2.8, 7), Color(0.55, 0.65, 1.0), 0.7, 8.0, false)
	lamp(Vector3(-10.5, 2.9, 1.8), Color(1.0, 0.9, 0.75), 1.1, 8.0)
	lamp(Vector3(-17.5, 2.9, 1.0), Color(1.0, 0.7, 0.6), 1.0, 7.5)
	lamp(Vector3(-11.0, 2.9, -8.8), Color(0.8, 0.85, 1.0), 0.8, 7.0)
	lamp(Vector3(-18.6, 2.9, -9.5), Color(0.65, 0.95, 0.85), 0.6, 5.0)
	lamp(Vector3(17, 2.7, -1.5), Color(1.0, 0.85, 0.55), 0.9, 6.0, false)

# ------------------------------------------------------------------ interaction
func add_use(pos: Vector3, prompt: Callable, act: Callable, reach := 2.4) -> void:
	uses.append({"pos": pos, "prompt": prompt, "act": act, "reach": reach})

func update_use() -> void:
	current_use = null
	var best := 0.72
	var from := player.camera.global_position
	var forward := -player.camera.global_basis.z
	for u in uses:
		var to: Vector3 = u.pos - from
		if Vector2(to.x, to.z).length() > u.reach or u.prompt.call() == "":
			continue
		var d: float = forward.dot(to.normalized()) + (0.72 - u.get("cone", 0.72))
		if d > best:
			best = d
			current_use = u
	if not current_use:
		ui.set_prompt("")
	elif current_use.has("hold"):
		var p := int(current_use.progress / current_use.hold * 14.0)
		ui.set_prompt("[HOLD E]  %s\n%s" % [current_use.prompt.call().trim_prefix("Hold: "), "■".repeat(p) + "·".repeat(14 - p)])
	else:
		ui.set_prompt("[E]  " + current_use.prompt.call())

func interact() -> void:
	if current_use and not over and not player.frozen and not current_use.has("hold"):
		current_use.act.call()

func update_hold(delta: float) -> void:
	var u = current_use
	if not u or not u.has("hold") or player.frozen:
		return
	if not (holding or Input.is_physical_key_pressed(KEY_E)):
		u.progress = maxf(u.progress - delta * 2.0, 0.0)
		return
	var before: int = int(u.progress / 0.6)
	u.progress += delta
	if int(u.progress / 0.6) != before:
		Lib.play(self, "paper" if before % 2 else "switch", -10.0, randf_range(0.7, 1.1))
	if u.get("place", false):
		u.mess.visible = u.progress > u.hold * 0.5
	else:
		u.mess.scale = Vector3.ONE * (1.0 - 0.6 * u.progress / u.hold)
	if u.progress >= u.hold:
		u.act.call()

# ------------------------------------------------------------------ tasks
func setup_tasks() -> void:
	thieves_left = cfg.thieves
	long_timer = cfg.long
	listener_timer = cfg.listener * 0.7
	moth_timer = cfg.moth * 0.8
	baits = cfg.bait
	health = 4 if ui.coop() else 3
	crawl_timer = rng.randf_range(6.0, 30.0)
	static_timer = cfg.static * rng.randf_range(0.4, 1.6)
	long_timer *= rng.randf_range(0.4, 1.6)
	listener_timer *= rng.randf_range(0.4, 2.0)
	moth_timer *= rng.randf_range(0.4, 1.8)
	next_customer = rng.randf_range(3.0, 16.0)
	next_thief = rng.randf_range(25.0, 120.0)
	office = Office.new()
	office.g = self
	office.setup()
	events = Events.new()
	events.g = self
	add_child(events)
	events.setup()
	activities = Activities.new()
	activities.g = self
	add_child(activities)
	activities.setup()
	for i in (maxi(cfg.lights + rng.randi_range(-1, 1), 0) if night < 6 else 0):
		light_times.append(rng.randf_range(30.0, 270.0))
	light_times.sort()
	jobs = Jobs.new()
	jobs.game = self
	add_child(jobs)
	jobs.setup()
	add_use(Vector3(-4.6, 1.4, -4.7), func(): return "Fix the lights" if not power else "", func(): ui.open_fuses(cfg.fuses, night >= 3))
	add_use(Vector3(6.6, 1.3, -1.7), func(): return "Hit the panic alarm", press_alarm)
	add_use(Vector3(3.8, 1.3, -4.5), func(): return "Tune the static out" if static_left > 0.0 else "", func(): ui.open_tuner())
	setup_props()
	add_use(Store.USE_AT, func(): return "Buy food and drinks", func(): ui.open_shop(), 2.8)
	if night >= 6:
		haunt = Haunt.new()
		haunt.g = self
		add_child(haunt)
		haunt.setup()
		n6 = Night6.new()
		n6.g = self
		add_child(n6)
		n6.setup()
	var ext := Lib.model("extinguisher", self, Vector3(6.6, 0, 3.9))
	add_use(Vector3(6.6, 0.6, 3.9), func(): return "Take the extinguisher" if carry == "" else ("Put the extinguisher back" if carry == "extinguisher" else ""), func():
		if carry == "":
			carry = "extinguisher"
			ext.visible = false
			player.hold("extinguisher", 0.55, Vector3(0, -0.3, 0))
			ui.hint("Left click to spray.", 3.0)
		else:
			carry = ""
			ext.visible = true
			player.hold(""))
	add_use(COUNTER_SPOT + Vector3(0, 1.3, 0), func(): return ("Give the customer their change" if customer.has("due") else "Check the customer") if customer and customer.ready and customer.channel == "counter" else "", func(): serve_or_check(), 2.8)
	add_use(WINDOW_SPOT + Vector3(0, 1.4, 0), func(): return ("Give the driver their change" if customer.has("due") else "Check the driver") if customer and customer.ready and customer.channel == "drive" else "", func(): serve_or_check(), 2.8)
	# tonight's line-up: nobody can tell you how many, or in what order
	var total: int = cfg.quota + cfg.mimics
	var mimics: int = clampi(cfg.mimics + (rng.randi_range(-1, 1) if night < 6 else 0), 1, total - 1)
	var flags: Array = []
	for i in cfg.quota:
		flags.append(false)
	for i in mimics:
		flags.insert(rng.randi_range(0, flags.size()), true)
	for i in flags.size():
		queue.append({"mimic": flags[i], "channel": "drive" if rng.randf() < 0.33 else "counter"})
	add_use(Office.USE_AT, func(): return "Use the computer", func(): ui.open_pc(), Office.PC_REACH)

func serve_or_check() -> void:
	if customer.has("due"):
		ui.open_register()
	else:
		ui.open_inspect(customer)

func setup_props() -> void:
	var cup := Lib.model("coffee", self, Vector3(3.8, 1.08, 0.25), PI / 2, 0.35)
	add_use(Vector3(3.8, 1.3, 0.1), func(): return "Drink a coffee (+1 nerve)" if not coffee_used and health < max_health() else "", func():
		coffee_used = true
		health += 1
		FX.squash(cup)
		Lib.play(self, "gulp", 2.0)
		ui.hint("Hot, bitter, wonderful. Your hands stop shaking.", 4.0))
	for i in 3:
		Lib.model("hot_sauce", self, Vector3(3.62, 1.07, 2.15 + i * 0.2), 0, 0.85)
	add_use(Vector3(3.7, 1.25, 2.3), func(): return "Grab hot sauce (%d/3)" % sauce if sauce < 3 and carry == "" else "", func():
		sauce = 3
		Lib.play(self, "pickup", 0.0, 0.8)
		ui.hint("Three bottles. Extra hot.", 2.0))
	var crate := Lib.model("crate", self, Vector3(-6.5, 0, -4.55), 0.3, 0.8)
	Lib.label(self, Vector3(-6.5, 0.75, -4.55), "FLARES", 0.0028, Color(1.0, 0.5, 0.2), 0.0, true)
	add_use(Vector3(-6.5, 0.4, -4.5), func(): return "Take flares (%d/3)" % flares if flares < 3 and carry == "" else "", func():
		flares = 3
		FX.squash(crate)
		Lib.play(self, "pickup", 0.0, 0.7)
		ui.hint("Flare gun reloaded.", 2.0))

# someone you haven't met yet (the first five live down the road)
var elsie_done := false

func next_person() -> int:
	if night == 3 and not elsie_done:
		elsie_done = true
		var her = People.find("Elsie Munro")
		if her:
			ui.settings.seen.append(her.id)
			ui.save()
			return her.id
	var seen: Array = ui.settings.seen
	var pool: Array = range(5, People.all().size()).filter(func(i): return not seen.has(i))
	if pool.is_empty():
		seen.clear()
		pool = range(5, People.all().size())
	var id: int = pool[rng.randi() % pool.size()]
	seen.append(id)
	ui.save()
	return id

func tasks_done() -> bool:
	return handled >= cfg.quota and jobs.all_done() and power and light_times.is_empty()

func task_text() -> String:
	if finale:
		return "ESCAPE!\nTake the fuel can (storage)\nto the truck"
	var t := "NIGHT %d    jobs %d/%d\n" % [night, jobs.count() - jobs.left(), jobs.count()]
	t += ("[x] " if handled >= cfg.quota else "[  ] ") + "Serve customers %d/%d\n" % [handled, cfg.quota]
	t += jobs.list_text()
	if not power:
		t += "!! FIX THE LIGHTS (storage room)\n"
	if static_left > 0.0:
		t += "!! The office screen: %d\n" % ceili(static_left)
	return t

func clock_text() -> String:
	if n6 and n6.here("grim_reaper"):
		var back := 359 - int(elapsed * 4.0) % 360
		return "%d:%02d AM" % [12 if back < 60 else back / 60, back % 60]
	var total: float = cfg.quota + jobs.count()
	var done: float = mini(handled, cfg.quota) + jobs.count() - jobs.left()
	var minutes := int(clampf(done / total, 0.0, 1.0) * 360.0)
	var h := int(minutes / 60.0)
	return "%d:%02d AM" % [12 if h == 0 else h, minutes % 60]

func set_power(on: bool) -> void:
	power = on
	for l in lamps:
		var light: OmniLight3D = l[0]
		var want: float = l[1] if on else 0.0
		var t := light.create_tween()          # a stutter before it settles
		t.tween_property(light, "light_energy", l[1] * 0.9 if not on else l[1] * 0.6, 0.05)
		t.tween_property(light, "light_energy", 0.0 if not on else 0.1, 0.07)
		t.tween_property(light, "light_energy", l[1] * 0.5, 0.05)
		t.tween_property(light, "light_energy", want, 0.12)
	env.ambient_light_energy = 1.05 if on else 0.28
	hum.stream_paused = not on
	Lib.play(self, "switch" if on else "bang", 2.0)
	if not on:
		ui.hint("The power is out! Fix the fuse box in storage. [F] flashlight.", 6.0)

# ------------------------------------------------------------------ visitors
func make_customer(entry: Dictionary, who := -1) -> Dictionary:
	var people := People.all()
	var id: int = who if who >= 0 else next_person()
	var p: Dictionary = people[id]
	var tells: Array = []
	if entry.mimic:
		var pool: Array = cfg.pool.duplicate()
		pool.shuffle()
		tells = pool.slice(0, cfg.tells)
	var card := {"name": p.name, "born": p.born, "expires": "%02d %s %d" % [rng.randi_range(1, 28), ["FEB", "MAY", "AUG", "NOV"][rng.randi() % 4], rng.randi_range(2027, 2031)], "number": "NV-%05d" % rng.randi_range(10000, 99999), "photo": id}
	var says := {"item": p.item, "car": p.car, "job": p.job, "place": p.place}
	var line: String = p.hello
	for t in tells:
		match t:
			"name":
				var full: String = p.name
				var at := full.find(" ") + 2
				card.name = full.substr(0, at) + full.substr(at, 1) + full.substr(at)
			"expired": card.expires = "%02d %s 2026" % [rng.randi_range(1, 20), ["SEP", "OCT", "NOV", "DEC"][rng.randi() % 4]]      # only just
			"number": card.number = card.number.replace("NV-", ["NW-", "MV-", "NY-"][rng.randi() % 3])
			"birth": card.born = "%s FEB %s" % [["30", "31"][rng.randi() % 2], card.born.get_slice(" ", 2)]      # no such day
			"photo":                                  # someone who looks a lot like them
				var alike: Array = range(people.size()).filter(func(i): return i != id and people[i].look == p.look and absi(int(people[i].born.get_slice(" ", 2)) - int(p.born.get_slice(" ", 2))) < 15)
				card.photo = alike[rng.randi() % alike.size()] if not alike.is_empty() else (id + 1) % people.size()
			"item", "job", "place":
				while says[t] == p[t]:
					says[t] = people[rng.randi() % people.size()][t]
			"car":
				while says.car == p.car:
					says.car = CAR_COLORS.keys()[rng.randi() % CAR_COLORS.size()]
			"echo": line = "I am a normal customer. I am a normal customer."
	if not "echo" in tells and rng.randf() < 0.35:      # honest people are odd too
		line = ["Sorry, long night. ", "Uh... hi. ", "Don't stare, I barely slept. ", "Quick, please. It's strange out there. "][rng.randi() % 4] + line
	var answers: Array = []
	for a in p.answers:
		var s: String = a
		for k in says:
			s = s.replace("{%s}" % k, says[k])
		answers.append(s.left(1).to_upper() + s.substr(1))
	var drive: bool = entry.channel == "drive"
	var node := Node3D.new()
	add_child(node)
	var body := People.build(p, node)
	add_tells(body, tells)
	var c := {"person": p, "mimic": entry.mimic, "tells": tells, "card": card, "answers": answers, "line": line,
		"node": node, "body": body, "channel": entry.channel, "ready": false, "patience": cfg.patience, "vehicle": null}
	if entry.channel == "house":
		return c
	c.mood = ["chill", "chill", "hurry", "grumpy", "generous"][rng.randi() % 5]
	c.line = MOODS[c.mood] + c.line
	if c.mood == "hurry":
		c.patience *= 0.6
	elif events and events.rule == "slow":
		c.patience *= 1.4
	customer = c
	if drive:
		node.position = WINDOW_SPOT
		node.rotation.y = -PI / 2
		node.visible = false
		var car := Lib.model("car", self, Vector3(9.5, 0, 22), PI, 1.0, [[Color(0.996, 0.996, 0.996), CAR_COLORS[p.car]]])  # the car shows the truth
		c.vehicle = car
		Lib.play_at(self, WINDOW_SPOT, "car", 2.0)
		var t := car.create_tween()
		t.tween_property(car, "position:z", 1.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_callback(func():
			node.visible = true
			node.position = Vector3(8.6, 0, 1.0)
			var step := node.create_tween()
			step.tween_property(node, "position", WINDOW_SPOT, 0.6)
			step.tween_callback(func():
				c.ready = true
				Lib.play(self, "bell", -4.0, 1.3)
				ui.hint("Someone is at the DRIVE-THRU.", 4.0)))
	else:
		bay = 1 - bay
		var x := 6.65 if bay == 0 else -6.65
		node.visible = false
		var car := Lib.model("car", self, Vector3(-34, 0, 22), PI / 2, 1.0, [[Color(0.996, 0.996, 0.996), CAR_COLORS[p.car]]])
		c.vehicle = car
		c.park = Vector3(x, 0, 11.2)
		c.door = Vector3(x - 1.5 * signf(x), 0, 11.0)
		Lib.play_at(self, c.park, "car", 2.0)
		var drive_in := car.create_tween()
		drive_in.tween_property(car, "position", Vector3(x - 2.0, 0, 22), 2.3)
		drive_in.tween_property(car, "rotation:y", PI, 0.45)
		drive_in.parallel().tween_property(car, "position", Vector3(x, 0, 20), 0.45)
		drive_in.tween_property(car, "position", c.park, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		drive_in.tween_property(car, "rotation:x", 0.05, 0.12)      # brakes, rocks back
		drive_in.tween_property(car, "rotation:x", 0.0, 0.2)
		drive_in.tween_callback(func():
			if not is_instance_valid(node) or customer != c:
				return
			node.position = c.door
			node.visible = true
			Lib.play_at(self, c.door, "door", -6.0, 1.4)
			var t := walk_path(node, [Vector3(signf(x) * 1.0, 0, 7.6), Vector3(0, 0, 5.8), Vector3(0, 0, 3.6), COUNTER_SPOT], 3.0)
			t.tween_property(node, "rotation:y", node_yaw(node, PI / 2, t), 0.2)
			t.tween_callback(func():
				node.rotation.y = PI / 2
				c.ready = true
				Lib.play(self, "bell", -4.0)
				Lib.play_at(self, COUNTER_SPOT, ["human1", "human2", "human3"][rng.randi() % 3])
				FX.wave(node)))
	return c

# walk a chain of points, turning smoothly at each corner
func walk_path(node: Node3D, points: Array, speed: float) -> Tween:
	var t := node.create_tween()
	var at := node.position
	var yaw := node.rotation.y
	for q in points:
		yaw += angle_difference(yaw, atan2(q.x - at.x, q.z - at.z))
		t.tween_property(node, "rotation:y", yaw, 0.16)
		t.tween_property(node, "position", q, at.distance_to(q) / speed)
		at = q
	t.set_meta("yaw", yaw)
	return t

func node_yaw(_node: Node3D, want: float, t: Tween) -> float:
	var yaw: float = t.get_meta("yaw")
	return yaw + angle_difference(yaw, want)

# the visible mistakes a mimic makes
func add_tells(body: Node3D, tells: Array) -> void:
	if body.has_meta("mk"):
		body.set_meta("mk", ["person", body.get_meta("mk")[1], tells])
	var f := People.face()
	for t in tells:
		if not t in ["teeth", "eye", "black"]:
			continue
		var glimpse := Blink.new()           # it only slips now and then
		glimpse.phase = rng.randf() * 4.0
		body.add_child(glimpse)
		match t:
			"teeth":
				var m: Vector3 = f.mouth + Vector3(0, -0.005, 0.012)
				Lib.ball(glimpse, m, 0.06, Color(0.3, 0.02, 0.08), true, Vector3(1.9, 0.62, 0.35))
				for i in 8:
					for s in [-1, 1]:
						Lib.box(glimpse, m + Vector3(-0.091 + i * 0.026, s * 0.018, 0.022), Vector3(0.015, 0.025, 0.008), Color(0.95, 0.95, 0.9), false, true)
			"eye":
				var at := Vector3(0, 1.69, 0.215)
				Lib.ball(glimpse, at, 0.033, Color.WHITE, true, Vector3(1, 1, 0.5))
				Lib.ball(glimpse, at + Vector3(0, 0, 0.018), 0.017, Color(0.05, 0.0, 0.02), true)
			"black":
				for e in f.eyes:
					Lib.ball(glimpse, e + Vector3(0, 0, 0.008), 0.046, Color(0.01, 0.0, 0.02), true, Vector3(1.1, 0.95, 0.5))
					Lib.ball(glimpse, e + Vector3(0, 0, 0.035), 0.007, Color(1.0, 0.15, 0.1), true)

func decide(serve: bool, v = null) -> void:
	if v != null and v.channel == "house":
		if v == jobs.door_visit and not over:
			jobs.answer_door(serve)
		return
	if not customer or not customer.ready or over:
		return
	if not serve:
		return
	var c: Dictionary = customer
	if c.has("due"):              # they are still waiting for their change
		ui.open_register()
		return
	if not c.mimic:
		var price := rng.randi_range(3, 18)
		var note: int = [5, 10, 20, 50].filter(func(n): return n > price)[0]
		if rng.randf() < 0.35:
			note = 20 if price < 20 and note < 20 else 50
		if rng.randf() < change_chance:
			c.price = price
			c.paid = note
			c.due = note - price
			money += price
			Lib.play(self, "register", -6.0)
			ui.open_register()
			return
		money += price
		finish_sale(c, "\"Exact money. Have a good night!\"", true)
		return
	customer = null
	next_customer = events.gap() if events else 8.0
	strikes += 1
	let_in += 1
	Lib.play(self, "error")
	ui.hint("THAT WAS A MIMIC. IT'S GETTING IN!", 6.0)
	var start: Vector3 = COUNTER_SPOT if c.channel == "counter" else Vector3(5.8, 0, 3.6)
	c.node.queue_free()
	if c.vehicle:
		c.vehicle.queue_free()
	spawn_chaser("mimic_true", start, cfg.chase, 2.5)
	if strikes >= 3:
		fail("YOU'RE FIRED\nThree strikes.")

func finish_sale(c: Dictionary, line: String, happy: bool) -> void:
	customer = null
	next_customer = events.gap() if events else 8.0
	handled += 1
	var tip := 0
	if happy:
		tip = {"chill": rng.randi_range(2, 6), "hurry": rng.randi_range(6, 12), "grumpy": rng.randi_range(1, 3), "generous": rng.randi_range(8, 16)}[c.get("mood", "chill")]
		if events and (events.rule == "tips" or events.rush > 0):
			tip *= 2
		if c.get("patience", 0.0) < cfg.patience * 0.25:
			tip = maxi(1, tip / 2)
		money += tip
	Lib.play(self, "register" if happy else "error")
	ui.hint(line + ("  (+$%d tip)" % tip if tip > 0 else ""), 4.0)
	leave(c)

# what you hand back from the till
func give_change(amount: int) -> void:
	if not customer or not customer.has("due") or over:
		return
	var c: Dictionary = customer
	var due: int = c.due
	if amount == due:
		finish_sale(c, "\"Right change. Thank you!\"", true)
	elif amount < due:
		money = maxi(money - 5, 0)
		finish_sale(c, "\"You shorted me $%d!\" They complain to your boss.  (-$5)" % (due - amount), false)
	else:
		money = maxi(money - amount, 0)
		money += due
		finish_sale(c, "They pocket the extra $%d and leave very quickly." % (amount - due), false)

func leave(c: Dictionary) -> void:
	var node: Node3D = c.node
	var car: Node3D = c.vehicle
	if c.channel == "drive":
		var go := func():
			node.queue_free()
			drive_off(car, [Vector3(9.5, 0, -15)])
		if not node.visible:
			go.call()
			return
		var t := walk_path(node, [Vector3(8.6, 0, 1.0)], 1.6)
		t.tween_callback(go)
		return
	if not node.visible:        # they never got out of the car
		node.queue_free()
		if car:
			car.queue_free()
		return
	var side := signf(c.park.x)
	var t := walk_path(node, [Vector3(0, 0, 3.6), Vector3(0, 0, 5.8), Vector3(side * 1.0, 0, 7.6), c.door], 3.0)
	t.tween_callback(func():
		Lib.play_at(self, c.door, "door", -6.0, 1.3)
		node.queue_free()
		drive_off(car, [Vector3(c.park.x, 0, 20), Vector3(c.park.x + 2.5, 0, 22), Vector3(60, 0, 22)]))

func drive_off(car: Node3D, points: Array) -> void:
	if not is_instance_valid(car):
		return
	Lib.play_at(self, car.position, "car", 0.0, 1.15)
	var t := car.create_tween()
	t.tween_property(car, "scale:y", 0.93, 0.12)           # someone drops into the seat
	t.tween_property(car, "scale:y", 1.0, 0.18)
	var at := car.position
	var yaw := car.rotation.y
	for q in points:
		var reversing: bool = car.rotation.y == PI and q.z > at.z and absf(q.x - at.x) < 0.1
		if not reversing:
			yaw += angle_difference(yaw, atan2(q.x - at.x, q.z - at.z))
		t.tween_property(car, "rotation:y", yaw, 0.35)
		t.tween_property(car, "position", q, clampf(at.distance_to(q) / 11.0, 0.4, 4.0))
		at = q
	t.tween_callback(car.queue_free)

# ------------------------------------------------------------------ thieves
func spawn_thief() -> void:
	var node := Lib.model("thief", self, Vector3(0, 0, 9), PI)
	thief = {"node": node, "path": [Vector3(0, 0, 3.6), Vector3(-2.9, 0, 2.4), Vector3(-2.9, 0, 1.5)], "stage": "in", "wait": 0.0, "loot": null}
	ui.hint("The door chimes...", 2.5)
	Lib.play(self, "bell", -8.0, 0.8)

func thief_near() -> bool:
	return thief != null and is_instance_valid(thief.node) and thief.stage != "caught" and flat_dist(thief.node.position, player.position) < 2.0

func update_thief(delta: float) -> void:
	if not thief:
		return
	var node: Node3D = thief.node
	var speed := 1.9
	if thief.stage == "run":
		speed = 3.0 + night * 0.15
	if not thief.path.is_empty():
		if step_to(node, thief.path[0], speed, delta):
			thief.path.pop_front()
	elif thief.stage == "in":
		thief.stage = "grab"
		thief.wait = 4.0
	elif thief.stage == "grab":
		thief.wait -= delta
		node.rotation.z = sin(thief.wait * 14.0) * 0.08
		if thief.wait <= 0.0:
			thief.loot = Lib.model("crate", node, Vector3(0, 0.75, 0.42), 0, 0.6)
			thief.stage = "run"
			thief.path = [Vector3(-2.9, 0, 3.0), Vector3(0, 0, 3.8), Vector3(0, 0, 6.5), Vector3(-6, 0, 21)]
			Lib.play_at(self, node.position, "glass", 4.0)
			ui.hint("THIEF! Get close and press E to stop them!", 4.0)
	else:
		if thief.stage == "run":
			thieves_lost += 1
			money -= 15
			if night >= 3:
				strikes += 1
			ui.hint("The thief got away. (-money%s)" % (", strike" if night >= 3 else ""), 4.0)
			if strikes >= 3:
				fail("YOU'RE FIRED\nThree strikes.")
		node.queue_free()
		thief = null

func stop_thief() -> void:
	if thief and thief.stage != "caught":
		thief.stage = "caught"
		var th: Node3D = thief.node
		var hop := th.create_tween()
		hop.tween_property(th, "rotation:x", -0.7, 0.12)
		hop.tween_property(th, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		FX.burst(self, th.position + Vector3(0, 1.8, 0), Color(1.0, 0.85, 0.2), 10, 0.6)
		thieves_stopped += 1
		if thief.loot:
			thief.loot.queue_free()
		thief.path = [Vector3(0, 0, 3.8), Vector3(0, 0, 6.5), Vector3(8, 0, 21)]
		if thief.node.position.z > 4.5:
			thief.path = [Vector3(8, 0, 21)]
		money += 20
		Lib.play_at(self, thief.node.position, "hurt", 2.0)
		ui.hint("\"Okay, okay! Take it!\"  Thief stopped. (+reward)", 4.0)

# ------------------------------------------------------------------ monsters
func zone(p: Vector3) -> String:
	if Store.inside(p):
		return "grocer"
	if p.z < -2.2 and p.z > -5.0 and p.x < -2.5 and p.x > -7.0:
		return "storage"
	if p.z < -2.2 and p.z > -5.0 and p.x > 2.5 and p.x < 7.0:
		return "office"
	if p.z <= -5.0 and p.z > -11.5 and p.x > 0.6 and p.x < 7.4:
		return "boss"
	if absf(p.x) < 7.0 and p.z < 5.0 and p.z > -5.0:
		return "main"
	if p.x <= -7.0 and p.x > -21.0 and p.z < 5.0 and p.z > -5.0:
		return "market"
	if p.x <= -7.0 and p.x > -21.0 and p.z <= -5.0 and p.z > -13.0:
		return "warehouse"
	return "out"

# zone -> {neighbour: [door point on this side, door point on the other side]}
const DOORS := {
	"main": {"storage": [Vector3(-3.8, 0, -1.5), Vector3(-3.8, 0, -2.9)], "office": [Vector3(4.3, 0, -1.5), Vector3(4.3, 0, -2.9)], "out": [Vector3(0, 0, 4.3), Vector3(0, 0, 5.8)], "market": [Vector3(-6.3, 0, 2.5), Vector3(-7.7, 0, 2.5)]},
	"storage": {"main": [Vector3(-3.8, 0, -2.9), Vector3(-3.8, 0, -1.5)]},
	"office": {"main": [Vector3(4.3, 0, -2.9), Vector3(4.3, 0, -1.5)], "boss": [Vector3(6.1, 0, -4.3), Vector3(6.1, 0, -5.8)]},
	"boss": {"office": [Vector3(6.1, 0, -5.8), Vector3(6.1, 0, -4.3)]},
	"grocer": {"out": [Vector3(-6, 0, 31.8), Vector3(-6, 0, 30.2)]},
	"out": {"grocer": [Vector3(-6, 0, 30.2), Vector3(-6, 0, 31.8)], "main": [Vector3(0, 0, 5.8), Vector3(0, 0, 4.3)], "market": [Vector3(-14, 0, 5.8), Vector3(-14, 0, 4.3)]},
	"market": {"main": [Vector3(-7.7, 0, 2.5), Vector3(-6.3, 0, 2.5)], "out": [Vector3(-14, 0, 4.3), Vector3(-14, 0, 5.8)], "warehouse": [Vector3(-13.9, 0, -4.3), Vector3(-13.9, 0, -5.8)]},
	"warehouse": {"market": [Vector3(-13.9, 0, -5.8), Vector3(-13.9, 0, -4.3)]},
}

# next point to walk to, so things use the doors instead of walls
func route(from: Vector3, to: Vector3) -> Vector3:
	var a := zone(from)
	var b := zone(to)
	# outside: walk around the building instead of through its back walls
	var behind := func(p: Vector3): return p.z < 5.2 and (p.x < -21.2 or p.x > 7.2 or p.z < -5.2)
	if a == "out" and behind.call(from) and (b != "out" or to.z > 5.0):
		var corner := -22.5 if from.x < -7.0 else 8.5
		return Vector3(corner, 0, 6.5) if absf(from.x - corner) < 0.6 else Vector3(corner, 0, from.z)
	if a == "out" and b == "out" and behind.call(to) and not behind.call(from):
		var corner := -22.5 if to.x < -7.0 else 8.5
		return Vector3(corner, 0, 4.0) if absf(from.x - corner) < 0.6 else Vector3(corner, 0, 6.5)
	if a == b:
		return to
	var came := {a: ""}
	var todo: Array = [a]
	while not todo.is_empty():
		var z: String = todo.pop_front()
		for n in DOORS[z]:
			if not came.has(n):
				came[n] = z
				todo.append(n)
	var step := b
	while came[step] != a:
		step = came[step]
	var d: Array = DOORS[a][step]
	var in_door := Geometry2D.get_closest_point_to_segment(Vector2(from.x, from.z), Vector2(d[0].x, d[0].z), Vector2(d[1].x, d[1].z)).distance_to(Vector2(from.x, from.z)) < 0.35
	return d[1] if in_door else d[0]

func step_to(node: Node3D, target: Vector3, speed: float, delta: float) -> bool:
	var d := target - node.position
	d.y = 0
	var dist := d.length()
	if dist < 0.08:
		return true
	node.position += d / dist * minf(speed * delta, dist)
	node.rotation.y = atan2(d.x, d.z)
	node.rotation.z = 0.0
	return false

func has_monster(type: String) -> bool:
	for m in monsters:
		if m.type == type:
			return true
	return false

func drop_monster(m: Dictionary) -> void:
	if m.type != "biter" and is_instance_valid(m.node):
		m.node.queue_free()
	monsters.erase(m)

func clear_monster(type: String) -> void:
	for m in monsters.duplicate():
		if m.type == type:
			drop_monster(m)

func spawn_chaser(file: String, pos: Vector3, speed: float, delay: float) -> void:
	var node := Lib.model(file, self, Vector3(pos.x, 0, pos.z), 0, 1.0 if file == "mimic_true" else 1.05)
	monsters.append({"type": "chaser", "node": node, "speed": speed, "stun": delay, "file": file, "noise": 0.0})
	FX.rise(node, node.scale.x)
	Lib.play_at(self, pos, "roar", 6.0)

func press_alarm() -> void:
	Lib.play(self, "gong", 2.0, 1.4)
	if thief and thief.stage != "caught":
		ui.hint("The alarm blares! The thief drops everything.", 3.0)
		stop_thief()
	else:
		ui.hint("The alarm blares into the empty desert.", 3.0)

func spray() -> void:
	if carry != "extinguisher" or spraying > 0.0:
		return
	spraying = 0.5
	Lib.play(self, "spray", 0.0)
	player.motion = 0.6
	var kick: Tween = player.hands.create_tween()
	kick.tween_property(player.hands, "position:z", player.hands_home.z + 0.1, 0.06)
	kick.tween_property(player.hands, "position:z", player.hands_home.z, 0.3)
	var fwd := -player.camera.global_basis.z
	for i in 8:
		var puff := Lib.ball(self, player.camera.global_position + fwd * 0.6 + Vector3(0, -0.3, 0), 0.08, Color(0.9, 0.92, 0.95), true)
		var t := puff.create_tween().set_parallel()
		t.tween_property(puff, "position", puff.position + (fwd + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.5) * 3.5, 0.45)
		t.tween_property(puff, "scale", Vector3.ONE * 3.0, 0.45)
		t.chain().tween_callback(puff.queue_free)
	for m in monsters:
		if m.type in ["chaser", "crawler", "long", "listener", "moth"] and flat_dist(m.node.position, player.position) < 4.5 and fwd.dot((m.node.position + Vector3(0, 1.2, 0) - player.camera.global_position).normalized()) > 0.6:
			m["stun"] = 4.0
			Lib.play_at(self, m.node.position, "monster2", 4.0)

func looking_at(pos: Vector3, cone := 0.82, p = null) -> bool:
	if p == null:
		p = player
	var to: Vector3 = pos - p.camera.global_position
	if to.length() > 18.0 or (-p.camera.global_basis.z).dot(to.normalized()) < cone:
		return false
	var q := PhysicsRayQueryParameters3D.create(p.camera.global_position, pos)
	q.exclude = [host.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ------------------------------------------------------------------ co-op helpers
func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func crew() -> Array:
	return [host] + partners

# nerve is shared, so bigger groups get more of it
func max_health() -> int:
	return (3 + clampi(partners.size(), 1, 3)) if ui.coop() else 3

# run something as if that player had done it
func act_as(who: Player, what: Callable) -> void:
	var before := player
	player = who
	what.call()
	player = before

func noise_of(p: Player) -> float:
	return maxf(p.motion, p.mic)

func flare_pos():
	return flare.at if not flare.is_empty() else null

func beat(type: String) -> void:
	if not beaten.has(type):
		beaten.append(type)

func album_add(type: String) -> void:
	if type in ["static", "biter"] or album.has(type):
		return
	album.append(type)
	money += 10
	ui.hint("Added to your photo album. (+$10)", 2.5)

# ------------------------------------------------------------------ scares and endings
func jumpscare(file: String, damage: int, victim: Player = null) -> void:
	if over or scaring:
		return
	if victim == null:
		victim = player
	scaring = true
	scares += 1
	victim.sanity = maxf(0.0, victim.sanity - 25.0)
	health -= damage
	var mine := victim == host
	victim.frozen = true
	if mine:
		ui.close_panels()
		victim.frozen = true
		play_scare(file)
	else:
		ui.scare_friend(file, victim)
	await get_tree().create_timer(1.75, false).timeout
	scaring = false
	if health <= 0:
		fail("IT GOT YOU")
	else:
		victim.frozen = false

# the picture and the noise, on this computer
func play_scare(file: String) -> void:
	var s := Scare.new()
	s.kind = {"high_beams": "high_beams", "mimic_true": "mimic_true"}.get(file, file)
	s.calm = ui.settings.calm
	add_child(s)
	player.shake = 0.0 if ui.settings.calm else 0.8

func fail(text: String) -> void:
	if over:
		return
	over = true
	player.frozen = true
	ui.end_screen(text, false, night, summary())

func summary() -> String:
	var secs := int(elapsed)
	var t := "Customers served        %d / %d\n" % [handled, cfg.quota]
	t += "Mimics cut down         %d\n" % slain
	t += "Mimics you let in       %d\n" % let_in
	t += "Jobs finished           %d / %d\n" % [jobs.count() - jobs.left(), jobs.count()]
	for j in jobs.jobs:
		t += "      %s %s\n" % ["✓" if j.done else "✗", j.t]
	t += "Thieves stopped %d    got away %d\n" % [thieves_stopped, thieves_lost]
	t += "Monsters beaten %d    Photos %d\n" % [beaten.size(), album.size()]
	t += "Times scared %d    Strikes %d    Shift %d:%02d\n" % [scares, strikes, secs / 60, secs % 60]
	return t

func win() -> void:
	if over:
		return
	over = true
	player.frozen = true
	Lib.play(self, "bell", 0.0, 0.8)
	money += night * 40
	var points := strikes * 2 + thieves_lost + scares
	var grade: String = "A" if points == 0 else ("B" if points <= 2 else ("C" if points <= 4 else "D"))
	if night == 5 and not escaping:     # the drive home, then the summary
		escaping = true
		over = false
		ui.net.send("ending", [])
		play_film("ending", func():
			over = false
			win())
		return
	var head := "6:00 AM  -  NIGHT %d SURVIVED" % night
	if night == 5:
		head = "YOU ESCAPED."
	elif night == 6:
		head = "DAWN. The station is just a station again."
	ui.end_screen(head, true, night, summary() + "Pay $%d    Grade %s" % [money, grade])

func play_film(kind: String, after := Callable()) -> void:
	ui.close_panels()
	var film := Cutscene.new()
	film.g = self
	film.kind = kind
	film.done = after
	add_child(film)

func start_finale() -> void:
	finale = true
	if customer:
		leave(customer)
		customer = null
	for m in monsters.duplicate():
		drop_monster(m)
	static_left = 0.0
	for p in partners:
		act_as(p, func():
			carry = ""
			player.hold(""))
	set_power(false)
	jobs.park_at_home()
	carry = ""
	player.hold("")
	var can := Lib.model("fuel_can", self, Vector3(-3.1, 0, -4.4))
	add_use(Vector3(-3.1, 0.5, -4.4), func(): return "Take the fuel can" if carry == "" else "", func():
		carry = "fuel"
		can.visible = false
		player.undo = func(): can.visible = true
		player.hold("fuel_can", 0.55, Vector3(0, -0.25, 0))
		Lib.play(self, "metal"))
	ui.banner("THE MANAGER IS HERE\n\"You never clocked out.\"", 4.0)
	spawn_chaser("manager", Vector3(0, 0, 9), cfg.chase - 0.6, 5.0)

# ------------------------------------------------------------------ loop
func _physics_process(delta: float) -> void:
	if puppet:
		ui.net.puppet_tick(self, delta)
		return
	if over or cutscene:
		return
	if player.frozen and ui.panel_kind == "" and not scaring:
		player.frozen = false
	update_flare(delta)
	if haunt:
		haunt.update(delta)
	for p in partners:
		partner_tick(p, delta)
	if scaring:
		return
	host.mic = ui.mic_level()
	if sword_out and (carry != "" or jobs.driving):
		Sword.sheathe(self)
	elif player.tool != "" and (carry != "" or jobs.driving):
		Tools.equip(player, "")
	elapsed += delta
	spraying -= delta
	if jobs.driving:
		jobs.update(delta)
		current_use = null
		ui.set_prompt(jobs.prompt_while_driving())
		update_hud()
		if not partners.is_empty():      # the station carries on for the others
			run_world(delta)
		return
	update_use()
	update_hold(delta)
	if thief_near():
		ui.set_prompt("[E]  Stop the thief!")
	update_hud()
	if player.position.x > 30.0 and partners.is_empty():      # the station waits while you are out on a delivery
		update_thief(delta)
		Monsters.update(self, delta)
		return
	run_world(delta)

func update_hud() -> void:
	var belt := ""
	var names := {"sword": "1 Sword", "camera": "2 Camera", "flare": "3 Flare x%d" % flares, "sauce": "4 Sauce x%d" % sauce}
	if whip_owned:
		names["whip"] = "5 Whip"
	for k in names:
		belt += ("[%s]   " if player.tool == k else " %s    ") % names[k]
	ui.hud(task_text(), clock_text(), health, strikes, money, player.stamina, belt, host.mic if has_monster("listener") else -1.0)
	if has_monster("listener"):
		ui.noise(noise_of(host))

# the closer something is, the harder your heart goes
func heartbeat(delta: float) -> void:
	var close := 99.0
	for m in monsters:
		if m.type in Monsters.threat_types() and m.type != "static" and is_instance_valid(m.node):
			close = minf(close, flat_dist(m.node.global_position, host.position))
	heart_timer -= delta
	if close < 11.0 and heart_timer <= 0.0:
		var near := 1.0 - close / 11.0
		heart_timer = lerpf(1.15, 0.42, near)
		Lib.play(ui, "heart", lerpf(-14.0, 2.0, near))
		ui.pulse(near)

func update_flare(delta: float) -> void:
	if flare.is_empty():
		return
	flare.left -= delta
	flare.spark -= delta
	if flare.spark <= 0.0 and is_instance_valid(flare.node):
		flare.spark = 0.12
		var bit := Lib.ball(self, flare.node.position, 0.03, Color(1.0, 0.6, 0.2), true)
		var t := bit.create_tween()
		t.tween_property(bit, "position", bit.position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.9), randf_range(-0.4, 0.4)), 0.4)
		t.parallel().tween_property(bit, "scale", Vector3.ONE * 0.1, 0.4)
		t.tween_callback(bit.queue_free)
	if flare.left <= 0.0:
		if is_instance_valid(flare.node):
			flare.node.queue_free()
		flare = {}

# the friend's prompt and hold-to-work, done on this computer
func partner_tick(who: Player, delta: float) -> void:
	act_as(who, func():
		update_use()
		update_hold(delta)
		if thief_near():
			ui.set_prompt("[E]  Stop the thief!"))

func run_world(delta: float) -> void:
	guide_wait -= delta
	for p in crew():
		Mind.drain(self, p, delta)
		Store.guard(self, p)
	if guide_wait <= 0.0:
		guide_wait = 0.25
		guide_data = Guide.target(self, host)
	update_thief(delta)
	Monsters.update(self, delta)
	heartbeat(delta)
	if activities and not over:
		activities.update(delta)
	if events and not over:
		events.update(delta)
	if finale or over:
		return
	Monsters.schedule(self, delta)
	if n6:
		n6.update(delta)
	if customer:
		if customer.ready:
			customer.patience -= delta
			customer.body.position.y = absf(sin(elapsed * 2.0)) * 0.02
			customer.body.rotation.z = sin(elapsed * 60.0) * 0.05 if customer.mimic and fmod(elapsed, 7.0) < 0.25 else 0.0
			if customer.patience <= 0.0:
				var c: Dictionary = customer
				if c.has("due"):
					ui.close_panels()
					money = maxi(money - c.due, 0)
					finish_sale(c, "\"Keep it, then.\" They report you for the missing change.", false)
					return
				customer = null
				queue.append({"mimic": c.mimic, "channel": c.channel})
				ui.close_panels()
				ui.hint("The customer got tired of waiting and left.", 4.0)
				leave(c)
				next_customer = 8.0
	elif handled < cfg.quota and not queue.is_empty():
		next_customer -= delta
		if next_customer <= 0.0 and not has_monster("beams"):
			make_customer(queue.pop_front())
	if thieves_left > 0 and not thief:
		next_thief -= delta
		if next_thief <= 0.0:
			thieves_left -= 1
			next_thief = rng.randf_range(60, 100)
			spawn_thief()
	if not light_times.is_empty() and power and elapsed > light_times[0]:
		light_times.pop_front()
		set_power(false)
	amb_timer -= delta
	if amb_timer <= 0.0:
		amb_timer = rng.randf_range(14, 30) / (1.0 + night * 0.15)
		var p := player.position + Vector3(rng.randf_range(-9, 9), 1.5, rng.randf_range(-9, 9))
		var noises := ["metal", "thunder", "howl", "door", "breath", "weird"]
		Lib.play_at(self, p, noises[rng.randi() % (3 if night == 1 else 6)], -2.0, rng.randf_range(0.6, 0.9))
	if tasks_done() and not has_monster("chaser") and (not n6 or n6.finished()):
		if night == 5:
			start_finale()
		elif not customer:
			win()

func press_use() -> void:
	if jobs.driving and player == host:
		if absf(jobs.speed) < 1.5:
			jobs.leave_truck()
	elif thief_near():
		stop_thief()
	else:
		interact()

# G: put down what you are holding (or put your tool away)
func drop_item() -> void:
	var p := player
	if over or p.frozen or (jobs.driving and p == host):
		return
	if p.carry == "":
		if p.tool != "":
			Tools.select(self, p.tool)
		return
	var item := {"carry": p.carry, "held": p.held, "undo": p.undo}
	var ahead := -p.global_basis.z
	var node := Node3D.new()
	add_child(node)
	node.position = Vector3(p.position.x + ahead.x * 0.55, maxf(p.position.y, 0.0), p.position.z + ahead.z * 0.55)
	if not item.held.is_empty():
		var file: String = item.held[0]
		if file.begins_with("item:"):
			jobs.item_node(file.trim_prefix("item:"), Vector3(0, 0.1, 0), node)
		else:
			Lib.model(file, node, Vector3.ZERO, 0.0, item.held[1])
	item.node = node
	p.hold("")
	p.carry = ""
	p.undo = Callable()
	dropped.append(item)
	var use := {"pos": node.position + Vector3(0, 0.3, 0), "reach": 2.4}
	use.prompt = func(): return "Pick it up" if carry == "" else ""
	use.act = func():
		uses.erase(use)
		dropped.erase(item)
		node.queue_free()
		carry = item.carry
		player.undo = item.undo
		var held: Array = item.held
		if not held.is_empty():
			if String(held[0]).begins_with("item:"):
				jobs.hold_item(String(held[0]).trim_prefix("item:"))
			else:
				player.hold(held[0], held[1], held[2])
		Lib.play(self, "pickup")
	uses.append(use)
	Lib.play_at(self, node.position, "pickup", 0.0, 0.6)

func click() -> void:
	if carry == "extinguisher":
		spray()
	else:
		Tools.use(self)

func toggle_torch() -> void:
	player.torch.visible = not player.torch.visible
	Lib.play(self, "switch", -8.0, 1.5)
	if player.torch.visible and not puppet:
		Monsters.blink(self)

func _unhandled_input(event: InputEvent) -> void:
	if over:
		return
	if player.frozen and ui.panel_kind == "" and not cutscene and not scaring:
		player.frozen = false   # a freeze with nothing causing it must never stick
	if player.frozen:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_T:
			ui.toggle_chat()
			return
		if ui.chat_open and key >= KEY_1 and key <= KEY_6:
			ui.send_chat(key - KEY_1)
			return
		var pick := {KEY_R: "sword", KEY_1: "sword", KEY_2: "camera", KEY_3: "flare", KEY_4: "sauce", KEY_5: "whip"}
		if key == KEY_E:
			if puppet:
				ui.net.act("use")
			else:
				press_use()
		elif pick.has(key):
			if puppet:
				ui.net.act("select", pick[key])
			else:
				Tools.select(self, pick[key])
		elif key == KEY_G:
			if puppet:
				ui.net.act("drop")
			else:
				drop_item()
		elif key == KEY_F and not (jobs and jobs.driving):
			toggle_torch()
			if puppet:
				ui.net.act("torch", player.torch.visible)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if puppet:
			ui.net.act("click")
		else:
			click()

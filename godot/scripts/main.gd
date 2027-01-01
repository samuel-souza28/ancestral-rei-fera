# Protótipo do Rei Fera no Godot: o Bosque de Âmbar (área base 3000 x 2300 da v508),
# com o chão, as árvores e as plantas do jogo, e o Jin andando com o analógico.
extends Node2D

const MAP_W := 7835           # mapa da v508 (a base de 3000 x 2300 fica no canto de cima)
const MAP_H := 4600
const WORLD_W := 44835         # MAP_W + HILL_SPAN da v508
const WORLD_H := 4600
const SPAWN := Vector2(1500, 1150)
const GCHUNK := 512            # blocos do chão (GROUND_CHUNK)
const GROUND_KEEP := 28        # GROUND_CACHE_MAX
const PCHUNK := 500            # blocos de plantas (CHUNK_SIZE)
const AMBER_V0 := 8
const TREE_FRAME_FPS := 2.6
const PLANT_FPS := 5.0         # PLANT_MOTION_FPS

var world: Dictionary
var hud_node: CanvasLayer
var game: Node = null          # game.gd (raiz), quando o mundo roda dentro da SubViewport
var baker: GroundBaker
var _trees: Array = []
var _ground_spr := {}          # Vector2i -> Sprite2D
var _ground_used := {}         # Vector2i -> último uso
var _use_clock := 0
var _plant_index := {}         # Vector2i -> [índices em world.plants]
var _plant_nodes := {}         # Vector2i -> [Sprite2D]
var _flora_mat: ShaderMaterial
var _cover_mat: ShaderMaterial
var _flora_tex: Texture2D
var _cover_tex: Texture2D
var _ground_root: Node2D
var _ysort: Node2D
var river: River
var tall_grass: TallGrass
var solar: Solar
var atmosphere: Atmosphere
var shadows: ShadowPass
var fruit: FruitTrees


# Montagem em pedaços (game.gd liga `etapas`): entre uma parte e outra a tela de abertura desenha um quadro. Sem etapas (testes), tudo de uma vez.
signal pronto
var etapas := false
var montado := false
var parte := 0
const PARTES := 52
var _ultimo := 0


func _respira() -> void:
	parte += 1
	if etapas and Time.get_ticks_msec() - _ultimo > 9:
		await get_tree().process_frame
		_ultimo = Time.get_ticks_msec()


func _ready() -> void:
	var f := FileAccess.open("res://data/world.json", FileAccess.READ)
	world = JSON.parse_string(f.get_as_text())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chaofoto="):
			var cf: Node = load("res://scripts/chaofoto.gd").new()
			cf.out_dir = a.trim_prefix("--chaofoto=")
			add_child(cf)
			return
		if a.begins_with("--catchao="):
			var cc: Node = load("res://scripts/catchao.gd").new()
			cc.out_dir = a.trim_prefix("--catchao=")
			add_child(cc)
			return
		if a.begins_with("--groundtest="):
			var gt: Node = load("res://scripts/groundtest.gd").new()
			gt.out_dir = a.substr(13)
			add_child(gt)
			return
	baker = GroundBaker.new()
	baker.name = "GroundBaker"
	add_child(baker)
	await _respira()
	baker.setup(world)
	await _respira()
	baker.chunk_ready.connect(_on_ground_chunk)
	_ground_root = Node2D.new()
	_ground_root.name = "Ground"
	_ground_root.z_index = -20
	add_child(_ground_root)
	await _respira()
	river = River.new()
	river.name = "River"
	add_child(river)
	await _respira()
	_setup_plants()
	await _respira()
	_ysort = Node2D.new()
	_ysort.name = "YSort"
	_ysort.y_sort_enabled = true
	add_child(_ysort)
	await _respira()
	nests = NestsHives.new()
	nests.name = "NestsHives"
	nests.ysort = _ysort
	add_child(nests)
	await _respira()
	var i := 0
	for t in world.trees:
		t["i"] = i
		_trees.append(t)
		var tn := _make_tree(t)
		_tree_nodes.append(tn)
		_ysort.add_child(tn)
		nests.add_tree_nests(t)
		i += 1
	nests.setup_hives()
	await _respira()
	var player: CharacterBody2D = preload("res://scripts/player.gd").new()
	player.name = "Jin"
	player.position = SPAWN
	player.map_size = Vector2(WORLD_W, WORLD_H)
	player.world_size = Vector2(WORLD_W, WORLD_H)
	player.trees = world.trees
	player.hives = nests
	_ysort.add_child(player)
	await _respira()
	canopy = CanopyFade.new()
	canopy.name = "CanopyFade"
	canopy.trees = _trees
	canopy.nodes = _tree_nodes
	canopy.player = player
	add_child(canopy)
	await _respira()
	var hud: CanvasLayer = preload("res://scripts/hud.gd").new()
	hud.name = "HUD"
	hud.jin = player
	hud_node = hud
	hud.game = game
	if game:
		if not etapas:
			game.add_child.call_deferred(hud)   # interface na resolução do aparelho, fora do mundo
	else:
		add_child(hud)
	player.hud = hud
	player.river = river
	solar = Solar.new()
	solar.name = "Solar"
	add_child(solar)
	await _respira()
	hud.solar = solar
	hud.main = self
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solar="):
			solar.mode = a.substr(8)
	weather = Weather.new()
	weather.name = "Weather"
	weather.solar = solar
	add_child(weather)
	await _respira()
	atmosphere = Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.solar = solar
	atmosphere.player = player
	add_child(atmosphere)
	await _respira()
	fruit = FruitTrees.new()
	fruit.name = "FruitTrees"
	fruit.ysort = _ysort
	add_child(fruit)
	await _respira()
	player.fruit = fruit
	fruit.player = player
	for e in fruit._live:
		canopy.junta(e.t, e.node)
	giant = GiantTree.new()
	giant.name = "GiantTree"
	giant.ysort = _ysort
	giant.player = player
	giant.solar = solar
	add_child(giant)
	await _respira()
	player.giant = giant
	runes = RuneStones.new()
	runes.name = "RuneStones"
	runes.ysort = _ysort
	add_child(runes)
	await _respira()
	player.runes = runes
	shadows = ShadowPass.new()
	shadows.name = "Shadows"
	shadows.solar = solar
	shadows.player = player
	shadows.trees = world.trees
	add_child(shadows)
	await _respira()
	giant.register_shadows(shadows)
	await _respira()
	hill = Hill.new()
	hill.name = "Colina"
	hill.ysort = _ysort
	hill.player = player
	hill.shadows = shadows
	add_child(hill)
	await _respira()
	player.hill = hill
	mountains = Mountains.new()
	mountains.name = "Montanhas"
	mountains.player = player
	add_child(mountains)
	await _respira()
	player.mountains = mountains
	critters = BushesRabbits.new()
	critters.name = "BushesRabbits"
	critters.ysort = _ysort
	critters.player = player
	critters.river = river
	critters.solar = solar
	critters.trees = world.trees
	critters.fruit = fruit
	critters.hill = hill
	critters.mountains = mountains
	add_child(critters)
	await _respira()
	insects = Insects.new()
	insects.name = "Insects"
	insects.ysort = _ysort
	insects.player = player
	insects.solar = solar
	add_child(insects)
	await _respira()
	var gl := CanvasLayer.new()
	_glow_layer = gl
	gl.layer = 2
	gl.follow_viewport_enabled = true
	add_child(gl)
	await _respira()
	var gd: Node2D = load("res://scripts/glow_draw.gd").new()
	gd.insects = insects
	gl.add_child(gd)
	await _respira()
	_firefly_glow = gd
	insects.glow_layer = gd
	small = SmallLife.new()
	small.name = "SmallLife"
	small.ysort = _ysort
	small.player = player
	small.solar = solar
	small.critters = critters
	small.visible_trees = visible_trees
	add_child(small)
	await _respira()
	squirrels = Squirrels.new()
	squirrels.name = "Squirrels"
	squirrels.ysort = _ysort
	squirrels.player = player
	squirrels.solar = solar
	squirrels.critters = critters
	squirrels.fruit = fruit
	squirrels.trees = world.trees
	add_child(squirrels)
	await _respira()
	jupiter = Jupiter.new()
	jupiter.name = "Jupiter"
	jupiter.player = player
	jupiter.solar = solar
	_ysort.add_child(jupiter)
	await _respira()
	# quem projeta sombra no chão além das árvores (GSH.recLast da v508)
	shadows.providers = [jupiter, small, squirrels, critters, nests, fruit]
	player.jupiter = jupiter
	vfx = Vfx.new()
	vfx.name = "Vfx"
	vfx.ysort = _ysort
	vfx.player = player
	add_child(vfx)
	await _respira()
	fire = FireMagic.new()
	fire.name = "Fire"
	fire.player = player
	fire.hud = hud
	fire.ysort = _ysort
	add_child(fire)
	await _respira()
	# combate: nível/XP, textos flutuantes e monstros (MON da v508)
	if hud.vitals == null:   # o HUD só entra na árvore depois; a vida já existe para o combate ligar nela
		hud.vitals = Vitals.new()
	floats = FloatText.new()
	floats.name = "FloatText"
	floats.player = player
	add_child(floats)
	await _respira()
	levels = Levels.new()
	levels.name = "Levels"
	levels.vitals = hud.vitals
	levels.player = player
	levels.floats = floats
	add_child(levels)
	await _respira()
	hud.vitals.dmg_in = levels.dmg_in
	monsters = Monsters.new()
	monsters.name = "Monsters"
	monsters.player = player
	monsters.hud = hud
	monsters.vitals = hud.vitals
	monsters.levels = levels
	monsters.floats = floats
	monsters.solar = solar
	monsters.river = river
	monsters.hill = hill
	monsters.hives = nests
	monsters.jupiter = jupiter
	monsters.ysort = _ysort
	monsters.main = self
	desmaio = Desmaio.new()
	desmaio.name = "Desmaio"
	desmaio.main = self
	desmaio.player = player
	desmaio.vitals = hud.vitals
	player.desmaio = desmaio
	add_child(desmaio)
	monsters.gelo = Gelo.new()
	monsters.gelo.mon = monsters
	monsters.gelo.name = "Gelo"
	add_child(monsters.gelo)
	add_child(monsters)
	await _respira()
	levels.monsters = monsters
	# onças de Âmbar em volta do angelim (noite e céu fechado)
	onca = Onca.new()
	onca.name = "Onca"
	onca.player = player
	onca.monsters = monsters
	onca.levels = levels
	onca.floats = floats
	onca.solar = solar
	onca.giant = giant
	onca.critters = critters
	onca.ysort = _ysort
	add_child(onca)
	await _respira()
	monsters.onca = onca
	if critters:
		critters.onca = onca
	shadows.providers.append(onca)
	# itens que caem dos monstros, mochila e equipamento (__loot)
	loot = Loot.new()
	loot.name = "Loot"
	loot.player = player
	loot.monsters = monsters
	loot.floats = floats
	add_child(loot)
	await _respira()
	hud.loot = loot
	hud.levels = levels
	fire.hit_monster = monsters.fire_hit
	shadows.providers.append(monsters)
	feral = Feral.new()
	feral.name = "Feral"
	feral.player = player
	feral.fire = fire
	feral.monsters = monsters
	feral.vitals = hud.vitals
	add_child(feral)
	await _respira()
	player.feral = feral
	atmosphere.fire = fire
	atmosphere.feral = feral
	hud.feral = feral
	passivas = Passivas.new()
	passivas.name = "Passivas"
	passivas.main = self
	passivas.player = player
	passivas.levels = levels
	passivas.fire = fire
	passivas.monsters = monsters
	passivas.vitals = hud.vitals
	passivas.feral = feral
	add_child(passivas)
	var pod = load("res://scripts/poderes.gd").new()        # Árvore Elemental: regras e poderes
	pod.name = "Poderes"
	pod.el = load("res://scripts/elemental.gd").new()
	pod.pas = passivas
	pod.main = self
	pod.player = player
	pod.levels = levels
	pod.monsters = monsters
	pod.vitals = hud.vitals
	pod.fire = fire
	add_child(pod)
	passivas.el = pod
	levels._recalc.call_deferred()
	var anc = load("res://scripts/ancestrais.gd").new()     # as feras Ancestrais e os botões delas
	anc.name = "Ancestrais"
	anc.pod = pod
	anc.player = player
	anc.monsters = monsters
	add_child(anc)
	pod.anc = anc
	var lut = load("res://scripts/lutas.gd").new()          # os poderes de luta
	lut.name = "Lutas"
	lut.pod = pod
	lut.player = player
	lut.monsters = monsters
	add_child(lut)
	pod.lut = lut
	await _respira()
	ripples = WaterRipples.new()
	ripples.name = "WaterRipples"
	add_child(ripples)
	await _respira()
	player.ripples = ripples
	sky_fx = SkyFx.new()
	sky_fx.name = "SkyFx"
	sky_fx.solar = solar
	add_child(sky_fx)
	await _respira()
	add_child(sky_fx.moon_layer)
	move_child(sky_fx.moon_layer, atmosphere.get_index())
	atmosphere.sky_fx = sky_fx
	weather_fx = WeatherFx.new()
	weather_fx.name = "WeatherFx"
	weather_fx.solar = solar
	weather_fx.player = player
	weather_fx.game = game
	add_child(weather_fx)
	await _respira()
	ducks = Ducks.new()
	ducks.name = "Ducks"
	ducks.ysort = _ysort
	ducks.player = player
	ducks.river = river
	ducks.solar = solar
	ducks.trees = world.trees
	ducks.ripples = ripples
	add_child(ducks)
	await _respira()
	river_life = RiverLife.new()
	river_life.name = "RiverLife"
	river_life.player = player
	river_life.solar = solar
	river_life.ducks = ducks
	add_child(river_life)
	await _respira()
	flyers = FlyingWildlife.new()
	flyers.name = "FlyingWildlife"
	flyers.ysort = _ysort
	flyers.player = player
	flyers.solar = solar
	flyers.river = river
	flyers.visible_trees = visible_trees
	flyers.fruit = fruit
	add_child(flyers)
	await _respira()
	reflections = WaterReflections.new()
	reflections.name = "WaterReflections"
	reflections.main = self
	reflections.river = river
	reflections.solar = solar
	reflections.player = player
	reflections.game = game
	reflections.process_priority = 100
	add_child(reflections)
	await _respira()
	night_lights = NightLights.new()
	night_lights.name = "NightLights"
	night_lights.solar = solar
	night_lights.player = player
	night_lights.canopy = canopy
	night_lights.river = river
	night_lights.visible_trees = visible_trees
	night_lights.giant = giant
	night_lights.ducks = ducks
	gl.add_child(night_lights)
	await _respira()
	night_lights.build_depth(_tree_nodes, giant)
	vfx.attach_glow(gl)
	night_lights.providers.append(fire)
	night_lights.providers.append(player.roupa)
	leao = Leao.new()                              # Ressonância do Leão e aura do corpo
	leao.name = "Leao"
	leao.jin = player
	leao.monsters = monsters
	leao.fire = fire
	player.add_child(leao)
	player.move_child(leao, 0)
	duplicata = Duplicata.new()                    # Núcleo de Cristal
	duplicata.name = "Duplicata"
	duplicata.jin = player
	duplicata.vitals = hud.vitals
	duplicata.monsters = monsters
	_ysort.add_child(duplicata)
	loot.main = self
	var poc := Pocoes.new()                        # poções da coruja
	poc.name = "Pocoes"
	poc.player = player
	poc.vitals = hud.vitals
	poc.loot = loot
	player.add_child(poc)
	efeitos = load("res://scripts/efeitos.gd").new()      # itens das lojas
	efeitos.name = "Efeitos"
	efeitos.main = self
	efeitos.player = player
	efeitos.loot = loot
	efeitos.vitals = hud.vitals
	Loot.efe = efeitos
	player.add_child(efeitos)
	missoes = MissoesJogo.new()                    # missões do Reino (scripts/missoes.gd)
	missoes.name = "Missoes"
	missoes.main = self
	missoes.player = player
	missoes.loot = loot
	add_child(missoes)
	captura = Captura.new()                        # rede e vara de pesca (scripts/captura.gd)
	captura.name = "Captura"
	captura.main = self
	captura.player = player
	captura.ms = missoes
	add_child(captura)
	night_lights.providers.append(poc)
	night_lights.providers.append(efeitos)
	night_lights.providers.append(loot)
	atmosphere.leao = leao
	atmosphere.duplicata = duplicata
	if passivas.el != null:
		atmosphere.anc = passivas.el.anc
		night_lights.providers.append(passivas.el.anc)
		atmosphere.lut = passivas.el.lut
		night_lights.providers.append(passivas.el.lut)
	night_lights.providers.append(leao)
	night_lights.providers.append(duplicata)
	fire.liga_brilho(_glow_layer, night_lights)
	vfx.night_fn = func(): return clampf(float(solar.state.get("nightness", 0.0)), 0.0, 1.0) if (light and solar) else 0.0
	feral.attach_glow(gl, vfx.night_fn)
	lobo = Lobo.new()
	lobo.name = "Lobo"
	lobo.player = player
	lobo.hill = hill
	lobo.solar = solar
	lobo.night_lights = night_lights
	lobo.main = self
	lobo.on_toast = hud.toast
	_ysort.add_child(lobo)
	await _respira()
	wolves = Wolves.new()
	wolves.name = "Wolves"
	wolves.player = player
	wolves.solar = solar
	wolves.critters = critters
	wolves.ysort = _ysort
	wolves.night_lights = night_lights
	add_child(wolves)
	await _respira()
	# treino com o Lobo e o despertar do Sangue Feral (TRAIN)
	train = LoboTrain.new()
	train.name = "LoboTrain"
	train.lobo = lobo
	train.player = player
	train.fire = fire
	train.feral = feral
	train.vitals = hud.vitals
	train.jupiter = jupiter
	train.solar = solar
	add_child(train)
	await _respira()
	player.train = train
	hud.train = train
	feral.hit_wolf = train.hit_wolf
	feral.lobo_target = train.lobo_target
	fire.hit_lobo = train.fire_hit
	fire.on_wild = train.wild_cast
	if night_lights:
		night_lights.providers.append(train)
	boss = Besouro.new()
	boss.name = "Besouro"
	boss.monsters = monsters
	boss.player = player
	boss.runes = runes
	boss.night_lights = night_lights
	boss.main = self
	boss.onca = onca
	add_child(boss)
	await _respira()
	monsters.boss = boss
	albi = load("res://scripts/albi.gd").new()        # companheira do Jin
	albi.name = "Albi"
	albi.main = self
	monsters.ysort.add_child(albi)
	runes.boss = boss
	if GameAudio.current:
		GameAudio.current.fight_check = func(): return train.fighting() or boss.eng or monsters.gelo.em_luta()
	if feral.feral:
		train.relocate_jupiter()   # start(): if(FERAL) jupRelocateToHill()
	dapples = Dapples.new()
	dapples.name = "Dapples"
	dapples.shadows = shadows
	dapples.solar = solar
	dapples.trees = visible_trees
	add_child(dapples)
	await _respira()
	tall_grass = TallGrass.new()
	tall_grass.name = "TallGrass"
	tall_grass.ysort = _ysort
	tall_grass.player = player
	add_child(tall_grass)
	await _respira()
	torre = Torre.new()
	torre.name = "Torre"
	torre.main = self
	torre.player = player
	torre.ysort = _ysort
	torre.solar = solar
	add_child(torre)
	while not torre.montada:
		await get_tree().process_frame
	await _respira()
	player.torre = torre
	fire.vazio = torre.vazio
	night_lights.providers.append(torre)
	_make_borders()
	var pw := Prewarm.new()
	pw.name = "Prewarm"
	pw.target = player
	add_child(pw)
	await _respira()
	for a in OS.get_cmdline_user_args():
		if a == "--noshadow":
			shadows.visible = false
		elif a == "--noatmo" and atmosphere:
			atmosphere.visible = false
		elif a.begins_with("--autotest="):
			var at: Node = load("res://scripts/autotest.gd").new()
			at.out_dir = a.substr(11)
			add_child(at)
		elif a == "--colltest":
			add_child(load("res://scripts/colltest.gd").new())
		elif a.begins_with("--mtntest="):
			var mt: Node = load("res://scripts/mtntest.gd").new()
			mt.out = a.substr(10)
			add_child(mt)
		elif a.begins_with("--hilltest="):
			var ht: Node = load("res://scripts/hilltest.gd").new()
			ht.out = a.substr(11)
			add_child(ht)
		elif a.begins_with("--shot="):
			var ls: Node = load("res://scripts/logshot.gd").new()
			var parts := a.substr(7).split(",")
			ls.out = parts[0]
			if parts.size() >= 3:
				ls.pos = Vector2(float(parts[1]), float(parts[2]))
			add_child(ls)
		elif a.begins_with("--firetest="):
			var ft: Node = load("res://scripts/firetest.gd").new()
			ft.out = a.substr(11)
			add_child(ft)
		elif a.begins_with("--skilltest="):
			var skt: Node = load("res://scripts/skilltest.gd").new()
			skt.out = a.substr(12)
			add_child(skt)
		elif a.begins_with("--montest="):
			var mt: Node = load("res://scripts/montest.gd").new()
			mt.out = a.substr(10)
			add_child(mt)
		elif a.begins_with("--stuttertest="):
			var stt: Node = load("res://scripts/stuttertest.gd").new()
			stt.out = a.substr(14)
			add_child(stt)
		elif a.begins_with("--cachetest="):
			var cct: Node = load("res://scripts/cachetest.gd").new()
			cct.dir = a.trim_prefix("--cachetest=")
			add_child(cct)
		elif a.begins_with("--fogotest="):
			var fgt: Node = load("res://scripts/fogotest.gd").new()
			fgt.dir = a.trim_prefix("--fogotest=")
			add_child(fgt)
		elif a.begins_with("--dragaotest="):
			var drt: Node = load("res://scripts/dragaotest.gd").new()
			drt.out = a.trim_prefix("--dragaotest=")
			add_child(drt)
		elif a.begins_with("--lojatest="):
			var lt: Node = load("res://scripts/lojatest.gd").new()
			lt.out = a.trim_prefix("--lojatest=")
			add_child(lt)
		elif a.begins_with("--invtest="):
			var it: Node = load("res://scripts/invtest.gd").new()
			it.out = a.substr(10)
			add_child(it)
		elif a.begins_with("--traintest="):
			var tt: Node = load("res://scripts/traintest.gd").new()
			tt.out = a.substr(12)
			add_child(tt)
		elif a.begins_with("--mundotest="):
			var mu: Node = load("res://scripts/mundotest.gd").new()
			mu.out = a.substr(12)
			add_child(mu)
		elif a.begins_with("--arvoretest="):
			var av: Node = load("res://scripts/arvoretest.gd").new()
			av.out = a.substr(13)
			add_child(av)
		elif a.begins_with("--troncotest="):
			var tt2: Node = load("res://scripts/troncotest.gd").new()
			tt2.out = a.substr(13)
			add_child(tt2)
		elif a.begins_with("--troncotest2="):
			var tt3: Node = load("res://scripts/troncotest2.gd").new()
			tt3.out = a.substr(14)
			add_child(tt3)
		elif a.begins_with("--ordemtest="):
			var ot: Node = load("res://scripts/ordemtest.gd").new()
			ot.out = a.substr(12)
			add_child(ot)
		elif a.begins_with("--bordatest="):
			var bt: Node = load("res://scripts/bordatest.gd").new()
			bt.out = a.substr(12)
			add_child(bt)
		elif a == "--passostest":
			add_child(load("res://scripts/passostest.gd").new())
		elif a.begins_with("--desmaiotest="):
			var dt_: Node = load("res://scripts/desmaiotest.gd").new()
			dt_.out = a.substr(14)
			add_child(dt_)
		elif a.begins_with("--chefetest="):
			var ct_: Node = load("res://scripts/chefetest.gd").new()
			ct_.dir = a.substr(12)
			ct_.m = self
			add_child(ct_)
		elif a.begins_with("--besourotest="):
			var bs_: Node = load("res://scripts/besourotest.gd").new()
			bs_.dir = a.substr(14)
			bs_.m = self
			add_child(bs_)
		elif a.begins_with("--leaotest="):
			var le_: Node = load("res://scripts/leaotest.gd").new()
			le_.dir = a.substr(11)
			le_.m = self
			add_child(le_)
		elif a.begins_with("--ambartest="):
			var am_: Node = load("res://scripts/ambartest.gd").new()
			am_.dir = a.substr(12)
			am_.m = self
			add_child(am_)
		elif a == "--raiztest":
			add_child(load("res://scripts/raiztest.gd").new())
		elif a.begins_with("--reinotest="):
			var rt: Node = load("res://scripts/reinotest.gd").new()
			rt.out = a.trim_prefix("--reinotest=")
			add_child(rt)
		elif a.begins_with("--trechofoto="):
			var tf: Node = load("res://scripts/trechofoto.gd").new()
			tf.out = a.substr(13)
			add_child(tf)
		elif a.begins_with("--riotest="):
			var rq: Node = load("res://scripts/riotest.gd").new()
			rq.out = a.substr(10)
			add_child(rq)
		elif a.begins_with("--passivatest="):
			var ps: Node = load("res://scripts/passivatest.gd").new()
			ps.out = a.substr(14)
			add_child(ps)
		elif a.begins_with("--molduratest="):
			var mt: Node = load("res://scripts/molduratest.gd").new()
			mt.pasta = a.substr(14)
			mt.m = self
			add_child(mt)
		elif a.begins_with("--cattest="):
			var cs: Node = load("res://scripts/cattest.gd").new()
			cs.out = a.substr(10)
			add_child(cs)
		elif a.begins_with("--jardimtest="):
			var jt: Node = load("res://scripts/jardimtest.gd").new()
			jt.out = a.substr(13)
			add_child(jt)
		elif a.begins_with("--ignistest="):
			var ig: Node = load("res://scripts/ignistest.gd").new()
			ig.out = a.substr(12)
			add_child(ig)
		elif a.begins_with("--viagemtest="):
			var vt: Node = load("res://scripts/viagemtest.gd").new()
			vt.out = a.substr(13)
			add_child(vt)
		elif a.begins_with("--portaltest="):
			var pt: Node = load("res://scripts/portaltest.gd").new()
			pt.out = a.substr(13)
			add_child(pt)
		elif a.begins_with("--portatest="):
			var po: Node = load("res://scripts/portatest.gd").new()
			po.out = a.substr(12)
			add_child(po)
		elif a.begins_with("--interiortest="):
			var it: Node = load("res://scripts/interiortest.gd").new()
			it.out = a.substr(15)
			add_child(it)
		elif a.begins_with("--picotest="):
			var pq: Node = load("res://scripts/picotest.gd").new()
			pq.out = a.substr(11)
			add_child(pq)
		elif a == "--musicatest":
			add_child(load("res://scripts/musicatest.gd").new())
		elif a.begins_with("--arcotest="):
			var at: Node = load("res://scripts/arcotest.gd").new()
			at.out = a.substr(11)
			add_child(at)
		elif a.begins_with("--mapafoto="):
			var mf: Node = load("res://scripts/mapafoto.gd").new()
			mf.out = a.substr(11)
			add_child(mf)
		elif a.begins_with("--torretest="):
			var to: Node = load("res://scripts/torretest.gd").new()
			to.out = a.substr(12)
			add_child(to)
		elif a.begins_with("--cordtest="):
			var ct: Node = load("res://scripts/cordtest.gd").new()
			ct.out = a.substr(11)
			add_child(ct)
		elif a.begins_with("--panoramatest="):
			var pt: Node = load("res://scripts/panoramatest.gd").new()
			pt.out = a.substr(15)
			add_child(pt)
		elif a.begins_with("--maptest="):
			var mt: Node = load("res://scripts/maptest.gd").new()
			mt.out = a.substr(10)
			add_child(mt)
		elif a.begins_with("--skytest="):
			var sk: Node = load("res://scripts/skytest.gd").new()
			sk.out = a.substr(10)
			add_child(sk)
		elif a.begins_with("--skvtest="):
			var sv: Node = load("res://scripts/skvtest.gd").new()
			sv.out = a.substr(10)
			add_child(sv)
		elif a.begins_with("--talktest="):
			var tk: Node = load("res://scripts/talktest.gd").new()
			tk.out = a.substr(11)
			add_child(tk)
		elif a.begins_with("--trashtest="):
			var tt2: Node = load("res://scripts/trashtest.gd").new()
			tt2.out = a.substr(12)
			add_child(tt2)
		elif a.begins_with("--olhartest="):
			var ol: Node = load("res://scripts/olhartest.gd").new()
			ol.out = a.substr(12)
			add_child(ol)
		elif a.begins_with("--bosstest="):
			var bt: Node = load("res://scripts/bosstest.gd").new()
			bt.out = a.substr(11)
			add_child(bt)
		elif a.begins_with("--wolftest="):
			var wt: Node = load("res://scripts/wolftest.gd").new()
			wt.out = a.substr(11)
			add_child(wt)
		elif a.begins_with("--bichotest="):
			var bt: Node = load("res://scripts/bichotest.gd").new()
			bt.out = a.substr(12)
			add_child(bt)
		elif a.begins_with("--oncatest="):
			var ot: Node = load("res://scripts/oncatest.gd").new()
			ot.out = a.substr(11)
			add_child(ot)
		elif a.begins_with("--runtest="):
			var rt: Node = load("res://scripts/runtest.gd").new()
			rt.out_dir = a.substr(10)
			add_child(rt)
	if etapas and game:
		game.add_child(hud)
	montado = true
	pronto.emit()


func _notification(what: int) -> void:
	# o Android pode apagar as texturas pintadas quando o app vai para o fundo
	if what == NOTIFICATION_APPLICATION_RESUMED and baker:
		for k in baker.repaint_all():
			if _ground_spr.has(k):
				if is_instance_valid(_ground_spr[k]):
					_ground_spr[k].queue_free()
				_ground_spr.erase(k)
				_ground_used.erase(k)
		if torre and torre.interior and torre.interior.cidade and torre.interior.cidade.pronta:
			torre.interior.cidade.repinta()


func _view_rect() -> Rect2:
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var vs := get_viewport().get_visible_rect().size
	var a := inv * Vector2.ZERO
	var b := inv * vs
	return Rect2(a, b - a)


func _process(dt: float) -> void:
	if baker == null:
		return
	if prof_on: _pt0 = Time.get_ticks_usec()
	# foliageAnimationClock da v508: a copa balança mais devagar à noite
	if prof_on: _mark(0)
	if tree_anim:
		foliage_clock += dt * (1.0 - 0.45 * (float(solar.state.get("nightness", 0.0)) if solar else 0.0))
	if prof_on: _mark(1)
	RenderingServer.global_shader_parameter_set("foliage_clock", foliage_clock)
	if prof_on: _mark(2)
	var view := _view_rect()
	if prof_on: _mark(3)
	if torre:
		torre.update(view, dt)
		torre._branco.visible = torre._branco.color.a > 0.002      # uma folha transparente do tamanho da tela também custa
		if missoes:
			missoes.update(dt)
			captura.update(dt)
		if torre.interior and torre.interior._preto:
			torre.interior._preto.visible = torre.interior._preto.color.a > 0.002
		atmosphere.lugar_de_nevoa = not torre.ativo or (torre.interior != null and torre.interior.sala in ["reino", "catarata"])
		_bosque_dorme(dorme_liga and torre.ativo and torre.interior != null and (torre.interior.sala in ["reino", "loja", "cabana"] or torre.interior.sala.begins_with("gruta")), dt)
		if torre.ativo:
			_quadro_torre(_view_rect(), dt)
			return
	if tall_grass:
		tall_grass.update(view, dt)
	if prof_on: _mark(4)
	_stream_ground(view)
	if prof_on: _mark(5)
	_stream_plants(view)
	if prof_on: _mark(6)
	river.stream(view)
	if prof_on: _mark(7)
	if shadows:
		shadows.clock = foliage_clock
		shadows.update(view, dt)
		_jin_shade()
		if dapples:
			dapples.update(view)
	if prof_on: _mark(8)
	if fruit:
		fruit.update(view)
	if prof_on: _mark(9)
	if giant:
		giant.update(view)
	if prof_on: _mark(10)
	if runes:
		runes.update(view)
	if prof_on: _mark(11)
	if hill:
		hill.update(view)
	if lobo:
		lobo.update(dt, view)
	if wolves:
		wolves.update(view, dt)
	if train:
		train.update(dt)
	if prof_on: _mark(12)
	if mountains:
		mountains.update(view)
	if prof_on: _mark(13)
	_cull_trees(view)
	_sort_trees_jin()
	if prof_on: _mark(14)
	if canopy:
		canopy.update(view, dt)
	if prof_on: _mark(15)
	if critters:
		critters.update(view, dt)
	if prof_on: _mark(16)
	if nests:
		nests.update(view)
	if prof_on: _mark(17)
	if insects:
		insects.foliage_clock = foliage_clock
		insects.update(view)
	if prof_on: _mark(18)
	if flyers:
		flyers.update(view)
	if prof_on: _mark(19)
	if ducks:
		ducks.update(view)
	if prof_on: _mark(20)
	if river_life:
		river_life.update(view)
	if prof_on: _mark(21)
	if jupiter:
		jupiter.update()
	if monsters:
		monsters.gelo.vigia(dt)
		monsters.update(dt)
	if loot:
		loot.update(dt)
	if onca:
		onca.update(dt)
	if feral:
		feral.update(dt)
		feral.update_beams()
		fire.feral = feral.feral
	if prof_on: _mark(22)
	if small:
		small.update(view)
	if prof_on: _mark(23)
	if squirrels:
		squirrels.update(view)
	if prof_on: _mark(24)
	if ripples:
		ripples.update(view)
	if prof_on: _mark(25)
	if atmosphere:
		atmosphere.view = view
	if prof_on: _mark(26)
	if weather_fx:
		weather_fx.update(view)
	if prof_on: _mark(27)
	if sky_fx:
		sky_fx.wind_speed = solar.wind_speed
		sky_fx.wind_direction = solar.wind_direction
		sky_fx.update(view, dt)
	# vento (windSpeed / 30): copas, sombras e luzes entre as folhas
	if prof_on: _mark(28)
	var ws := clampf(solar.wind_speed / 30.0, 0.0, 1.0)
	if prof_on: _mark(29)
	RenderingServer.global_shader_parameter_set("foliage_wind", ws if tree_anim else 0.0)
	vento_folha = ws if tree_anim else 0.0
	if prof_on: _mark(30)
	if shadows:
		shadows.wind = ws
	if prof_on: _mark(31)
	if dapples:
		dapples.wind = ws
	if prof_on: _mark(32)
	if small:
		small.wind_speed = solar.wind_speed
		small.wind_direction = solar.wind_direction
	if prof_on: _mark(33)
	if night_lights:
		night_lights.update(view)
	if prof_on: _mark(34)
	if solar:
		river.night = solar.state.get("nightness", 0.0)
	if prof_on: _mark(35)


# no pico da Torre só roda o que existe lá: luz, sombra do Jin, paredões, magia e o clima acima das nuvens
# com o Jin no Reino Nobre, o Bosque fica a dezenas de milhares de passos: chão, rio, árvores e plantas (uns 2.500 desenhos) saem da lista de desenho e voltam na saída
var _dormindo := []
var dorme_liga := true           # reinotest SO=peso compara com e sem
var _dorme_t := 0.0
func _bosque_dorme(sim: bool, dt: float) -> void:
	if sim == _dormindo.is_empty():
		if sim:
			var longe: float = torre.interior.cidade.o.x - 3000.0
			for n in [get_node_or_null("Ground"), river, river_life]:
				if n and n.visible:
					n.visible = false
					_dormindo.append(n)
			for n in _ysort.get_children():
				if n is CanvasItem and n.visible and n.get_script() == null and n.global_position.x < longe:
					n.visible = false
					_dormindo.append(n)
		else:
			for n in _dormindo:
				if is_instance_valid(n):
					n.visible = true
			_dormindo.clear()
		return
	if not sim:
		return
	_dorme_t -= dt
	if _dorme_t > 0.0:
		return
	_dorme_t = 0.25
	var x0: float = torre.interior.cidade.o.x - 3000.0      # um efeito reaproveitado na cidade volta a aparecer
	for i in range(_dormindo.size() - 1, 2, -1):
		var n = _dormindo[i]
		if not is_instance_valid(n):
			_dormindo.remove_at(i)
		elif not n is Sprite2D and n.global_position.x > x0:
			n.visible = true
			_dormindo.remove_at(i)


func _quadro_torre(view: Rect2, dt: float) -> void:
	if shadows:
		shadows.clock = foliage_clock
		shadows.update(view, dt)
		_jin_shade()
	mountains.update(view)
	if monsters:
		monsters.gelo.vigia(dt)
		if monsters.gelo.sala != "" and not monsters.gelo.pausa:
			monsters.update(dt)
			if loot:
				loot.update(dt)
	if feral:
		feral.update(dt)
		feral.update_beams()
		fire.feral = feral.feral
	atmosphere.view = view
	weather_fx.update(view)
	sky_fx.update(view, dt)
	night_lights.update(view)


# o Jin passou do Bosque para o pico da Torre (ou voltou)
func troca_regiao(pico: bool) -> void:
	var jin = shadows.player
	jin.poe_area(Torre.AREA if pico else null)
	mountains.level = 0
	mountains.level_update()
	if hill:
		hill.level = -1
	visible_trees.clear()
	weather_fx.seco = pico
	atmosphere.acima = pico
	sky_fx.visible = not pico
	for n in [reflections, dapples, small, insects, critters, squirrels, flyers, ducks, river_life, wolves, onca, monsters, boss]:
		if n:
			n.process_mode = Node.PROCESS_MODE_DISABLED if pico else Node.PROCESS_MODE_INHERIT
	if _firefly_glow:
		_firefly_glow.visible = light and not pico
	if GameAudio.current:
		GameAudio.current.no_pico = pico


# onde o Jin está agora, lido na hora: lugar e ponto do mapa visto de cima (o Bosque, o pico, a Catarata ou a planta de cada sala), região e ponto no Mapa de Gaia.
# Em Gaia, quem está dentro da Torre ou da caverna aparece no prédio ou na boca da caverna. As coordenadas são as do Mapa de Gaia.
const REGIOES := {"gruta1": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 1180], "gruta2": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 1110], "gruta3": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 1040], "gruta4": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 970], "gruta5": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 900], "bosque": ["R088", Vector2(981.2, 280.5), 42.7, 0.8, 1245], "torre": ["R054", Vector2(1286.0, 148.5), 44.3, 4.7, 3401], "catarata": ["R154", Vector2(1171.7, 511.5), 40.0, 3.3, 2968], "reino": ["R128", Vector2(676.4, 412.5), 41.2, -3.2, 718]}
const DENTRO := {"salao": "No Salão da Torre", "lab": "No Laboratório de Júpiter", "jardim": "No Jardim Escondido", "colina": "Na Colina do Jardim", "caverna": "Na Caverna dos Cristais"}
func onde_jin() -> Dictionary:
	var j = shadows.player
	var s: String = torre.interior.sala if torre.ativo else ""
	var fora := "bosque" if not torre.ativo else ("catarata" if s == "catarata" or s == "caverna" else ("reino" if s == "reino" else "torre"))
	var p: Vector2 = j.global_position
	var casa := ""
	if s == "loja":                          # no mapa, quem está numa casa aparece na porta dela
		fora = "reino"
		casa = Loja.CASAS[torre.interior.loja.nome][3]
		p = torre.interior.loja.saida()
	if s == "cabana":                        # no mapa, quem está na cabana aparece na porta dela
		s = "gruta4"
		p = Interior.SALAS["gruta4"][0] + torre.interior.gruta.campo._campo()
	if s.begins_with("gruta"):              # nas cavernas não há planta: aparece na boca de pedra
		if MapaLugar.LUGARES.has(s) and loot.tem("emp_mapa1"):      # Mapa das Galerias
			fora = s
		else:
			fora = "bosque"
			casa = "Nas Cavernas de Âmbar"
			p = torre.interior.gruta.BOCA
	var o := {"lugar": fora, "ponto": p, "dentro": DENTRO.get(s, ""), "dir": (j.dir - 2) * PI / 4.0}
	if o.dentro != "":
		o.lugar = s
		o.ponto = MapaLugar.no_mapa(s, p)
		p = Interior.mundo("catarata", Catarata.BOCA) if s == "caverna" else Torre.ORIGEM + Vector2(2560, 1800)
	if casa != "":
		o.dentro = casa
	var r: Rect2 = MapaLugar.LUGARES[fora].rect
	var g: Array = REGIOES[fora]
	var f: Vector2 = ((p - r.position) / r.size).clamp(Vector2.ZERO, Vector2.ONE) - Vector2(0.5, 0.5)
	o.regiao_nome = MapaLugar.LUGARES[fora].nome
	o.regiao = g[0]
	o.no_mundo = f * Vector2(74, 64)
	o.lat = g[2] - o.no_mundo.y * 0.0121
	o.lon = g[3] + o.no_mundo.x * 0.0128
	o.alt = g[4]
	return o


# perfil por trecho do _process (só em teste): tempo em microssegundos de cada bloco no quadro atual
var prof_on := false
var prof_frame := {}
var _pt0 := 0
func _mark(k: int) -> void:
	var t := Time.get_ticks_usec()
	prof_frame[k] = t - _pt0
	_pt0 = t


# visibleTrees da v508: a árvore só é desenhada se a base estiver dentro do raio de visão do Jin
# (viewDistanceRadius, 'sem-nevoa' = meia diagonal + 48) e perto da tela
var visible_trees: Array = []
func _cull_trees(view: Rect2) -> void:
	var jin: Node2D = shadows.player if shadows else null
	if jin == null:
		return
	var px := jin.global_position.x
	var py := jin.global_position.y
	var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
	var vr2 := vr * vr
	visible_trees.clear()
	for i in range(_trees.size()):
		var t: Dictionary = _trees[i]
		var tx: float = t.x
		var ty: float = t.y
		var tw: float = t.w
		var pad := maxf(tw / 2.0 + 16.0, 416.0 - tw / 2.0)
		var top: float = ty - float(t.h)
		var vis := tx + pad > view.position.x and tx - pad < view.end.x and ty + 8.0 > view.position.y \
			and top < view.end.y and (tx - px) * (tx - px) + (ty - py) * (ty - py) <= vr2
		var n: Node2D = _tree_nodes[i]
		if n.visible != vis:
			n.visible = vis
			if nests:
				nests.set_tree_visible(t, vis)
		if vis:
			visible_trees.append(t)


# ---------- ordem do Jin com as árvores (como o giantSortY do angelim, para todas) ----------
# A ordem normal usa uma linha fixa no pé da árvore. Rente ao tronco isso falha: vindo por trás, o pé do
# Jin passa da linha ainda encostado nas costas do tronco e ele aparece por cima da madeira. Aqui, para
# as árvores perto dele, a coluna em que o Jin está decide: acima da borda de trás do polígono do tronco
# ele fica atrás; abaixo da borda da frente, na frente. A árvore muda de lugar na fila e os desenhos dela
# voltam o mesmo tanto, então nada se move na tela.
var _sort_mov := {}          # índice da árvore -> deslocamento atual


static func _poly_col(poly: PackedVector2Array, x: float) -> Vector2:
	# borda de trás (menor y) e da frente (maior y) do polígono na coluna x; x = INF se a coluna não corta
	var lo := INF
	var hi := -INF
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		if (a.x <= x and b.x >= x) or (b.x <= x and a.x >= x):
			var y := a.y if absf(b.x - a.x) < 1e-6 else a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return Vector2(lo, hi)


func jin_tree_side(t: Dictionary, px: float, py: float) -> int:
	# -1 = Jin atrás da árvore, 1 = na frente, 0 = deixa a ordem normal
	if not t.has("_poly"):
		var pts := PackedVector2Array()
		for q in t.poly:
			pts.append(Vector2(q[0], q[1]))
		t["_poly"] = pts
	var poly: PackedVector2Array = t["_poly"]
	var atras := false
	var frente := 0
	var cols := 0
	for dx in [-6.0, 0.0, 6.0]:
		var c := _poly_col(poly, px + dx)
		if c.x == INF:
			continue
		cols += 1
		if py <= c.x + 1.0:
			atras = true
		elif py >= c.y - 1.0:
			frente += 1
		elif py < (c.x + c.y) * 0.5:
			atras = true
		else:
			frente += 1
	if atras:
		return -1
	if cols > 0 and frente == cols:
		return 1
	return 0


var ordem_por_coluna := true     # testes: false volta à linha fixa antiga


func _sort_trees_jin() -> void:
	if not ordem_por_coluna:
		for i in _sort_mov.keys():
			_mover_ordem(i, 0.0)
		_sort_mov = {}
		return
	var jin: Node2D = get_node_or_null("YSort/Jin")
	if jin == null:
		return
	var px := jin.global_position.x
	var py := jin.global_position.y
	var vistas := {}
	for t in visible_trees:
		var i: int = t.i
		if absf(px - float(t.x)) > float(t.w) / 2.0 + 40.0 or py < float(t.y) - float(t.h) - 10.0 or py > float(t.y) + 40.0:
			continue
		var base: float = t.sy
		var d := 0.0
		match jin_tree_side(t, px, py):
			-1:
				d = maxf(0.0, py + 0.5 - base)
			1:
				d = minf(0.0, py - 0.5 - base)
		if d != 0.0:
			vistas[i] = d
	for i in _sort_mov.keys():
		if not vistas.has(i):
			_mover_ordem(i, 0.0)
	for i in vistas:
		_mover_ordem(i, vistas[i])
	_sort_mov = vistas


func _mover_ordem(i: int, d: float) -> void:
	var n: Node2D = _tree_nodes[i].get_meta("meio")
	var antes: float = n.position.y
	if absf(antes - d) < 0.01:
		return
	n.position.y = d
	for c in n.get_children():
		(c as Node2D).position.y -= d - antes


func _jin_shade() -> void:
	var jin: Node2D = shadows.player
	if jin == null:
		return
	var spr: Sprite2D = jin.get("_spr")
	if spr == null:
		return
	if _jin_mat == null:
		_jin_mat = ShaderMaterial.new()
		_jin_mat.shader = load("res://scripts/jin_shade.gdshader")
		spr.material = _jin_mat
	var a: float = shadows.shade
	if river and river.foot_zone(jin.global_position.x, jin.global_position.y) == 3:
		a = 0.0
	if hill and hill.footprint_hit(jin.global_position.x, jin.global_position.y, 160.0):
		a = 0.0   # drawJinShade: perto da colina o Jin não escurece pela sombra
	_jin_mat.set_shader_parameter("shade", minf(0.7, a) if a > 0.01 else 0.0)


# ---------- chão: blocos de 512 pintados pelo shader da v508, os mais perto primeiro ----------
func _stream_ground(view: Rect2) -> void:
	baker.vista = view
	var m := float(GCHUNK)
	var x0 := maxi(0, int(floor((view.position.x - m) / GCHUNK)))
	var x1 := int(floor(minf(WORLD_W - 1, view.end.x + m) / GCHUNK))
	var y0 := maxi(0, int(floor((view.position.y - m) / GCHUNK)))
	var y1 := int(floor(minf(WORLD_H - 1, view.end.y + m) / GCHUNK))
	var center := view.get_center()
	var want: Array = []
	_use_clock += 1
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key := Vector2i(cx * GCHUNK, cy * GCHUNK)
			if _ground_spr.has(key):
				_ground_used[key] = _use_clock
				continue
			var r := Rect2(Vector2(key), Vector2(GCHUNK, GCHUNK))
			var d := (r.get_center() - center).length_squared() + (0.0 if r.intersects(view) else 16.0 * GCHUNK * GCHUNK)
			want.append([d, key])
	want.sort_custom(func(a, b): return a[0] < b[0])
	baker.cancel_all()
	for w in want:
		baker.request(w[1])
	var cap := maxi(GROUND_KEEP, (x1 - x0 + 1) * (y1 - y0 + 1) + 6)
	if _ground_spr.size() > cap:
		var keys := _ground_spr.keys()
		keys.sort_custom(func(a, b): return _ground_used.get(a, 0) < _ground_used.get(b, 0))
		for k in keys.slice(0, _ground_spr.size() - cap):
			if is_instance_valid(_ground_spr[k]):
				_ground_spr[k].queue_free()
			_ground_spr.erase(k)
			_ground_used.erase(k)
			baker.release(k)


# progresso do chão em volta da câmera (barra "Preparando o mundo")
func ground_progress() -> float:
	if baker == null:
		return 1.0
	var view := _view_rect()
	var mt := mountains.progresso(view) if mountains else 1.0
	if torre and torre.ativo:
		return mt
	var x0 := maxi(0, int(floor(view.position.x / GCHUNK)))
	var x1 := int(floor(minf(WORLD_W - 1, view.end.x) / GCHUNK))
	var y0 := maxi(0, int(floor(view.position.y / GCHUNK)))
	var y1 := int(floor(minf(WORLD_H - 1, view.end.y) / GCHUNK))
	var n := 0
	var ok := 0
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			n += 1
			if _ground_spr.has(Vector2i(cx * GCHUNK, cy * GCHUNK)):
				ok += 1
	return minf(mt, float(ok) / n) if n > 0 else mt      # na cordilheira do norte a vista não tem bloco de chão nenhum


func set_zoom(z: float) -> void:
	var p := _ysort.get_node_or_null("Jin")
	if p and p.get("_cam"):
		p._cam.zoom = Vector2(z, z)
	for n in [atmosphere, sky_fx, weather_fx]:
		if n:
			n.cam_zoom = z


# Qualidade árvores / movimento / água da engrenagem (qualityPrefs)
var q_motion := "auto"
func set_quality_prefs(trees: String, motion: String, water: String) -> void:
	river.water_fps = 3.0 if water == "baixa" else (12.0 if water == "alta" else 6.0)
	if reflections:
		reflections.water_low = water == "baixa"
	if night_lights:
		night_lights.water_low = water == "baixa"
	q_motion = motion
	_apply_sway_band()
	# motionFpsScale: com Movimento em Baixa as plantas do chão trocam de quadro na metade do ritmo
	var pf := PLANT_FPS * (0.5 if motion == "baixa" else 1.0)
	for m in [_flora_mat, _cover_mat]:
		if m:
			m.set_shader_parameter("fps", pf)


# swayBand: Baixa 12 linhas, Alta metade (mínimo 2), Média/Automático a normal (12 se o jogo baixou a qualidade)
func _apply_sway_band() -> void:
	var low_auto: bool = game != null and game.adaptive_low
	for v in _sway_mats:
		var m: ShaderMaterial = _sway_mats[v]
		var normal := 7.0 if v is int and v >= AMBER_V0 else 6.0
		var b := normal
		match q_motion:
			"baixa":
				b = 12.0
			"alta":
				b = maxf(2.0, roundf(normal / 2.0))
			"auto":
				b = 12.0 if low_auto else normal
		m.set_shader_parameter("band", b)


# v510 plantAnimationEnabled: plantas do chão no quadro 0, capim alto e arbustos parados (o tremor do coelho continua)
func set_plant_anim(on: bool) -> void:
	plant_anim = on
	for m in [_flora_mat, _cover_mat]:
		if m:
			m.set_shader_parameter("animate", on)
	if tall_grass:
		tall_grass.anim = on
	if critters:
		critters.anim = on


# v510 waterAnimationEnabled: água, espuma, leito, reflexos e estrelas no quadro parado; sem estrela cadente
func set_water_anim(on: bool) -> void:
	if river:
		river.anim = on
	if river_life:
		river_life.water_anim = on
	if reflections:
		reflections.anim = on
	if night_lights:
		night_lights.water_anim = on


# v510 treeAnimationEnabled: copas paradas no quadro 0 e nenhuma folha caindo
func set_tree_anim(on: bool) -> void:
	tree_anim = on
	if small:
		small.leaves_on = on


func set_light(on: bool) -> void:
	light = on
	Solar.lighting = on
	if shadows:
		shadows.enabled = on
	if dapples:
		dapples.visible = on
	if _firefly_glow:
		_firefly_glow.visible = on   # luz dos vaga-lumes (estrelas, âmbar, olhos e brilho do Ignis checam Solar.lighting)
	if sky_fx and sky_fx.moon_layer:
		sky_fx.moon_layer.visible = on   # raios de luar
	if reflections:
		reflections.visible = on     # reflexos e brilhos da água


func _on_ground_chunk(key: Vector2i, tex: Texture2D) -> void:
	if _ground_spr.has(key):
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2(key)
	_ground_root.add_child(s)
	_ground_spr[key] = s
	_ground_used[key] = _use_clock


# ---------- plantas do chão (mesmas posições, tipos, escalas e fases da v508) ----------
func _setup_plants() -> void:
	_flora_tex = load("res://assets/deco/flora.webp")
	_cover_tex = load("res://assets/deco/cover.webp")
	var sh: Shader = load("res://scripts/plant.gdshader")
	_flora_mat = ShaderMaterial.new()
	_flora_mat.shader = sh
	_flora_mat.set_shader_parameter("cols", 4)
	_flora_mat.set_shader_parameter("cell", Vector2(48, 32))
	_flora_mat.set_shader_parameter("amp", 0.95)
	_flora_mat.set_shader_parameter("fps", PLANT_FPS)
	_cover_mat = ShaderMaterial.new()
	_cover_mat.shader = sh
	_cover_mat.set_shader_parameter("cols", 8)
	_cover_mat.set_shader_parameter("cell", Vector2(48, 24))
	_cover_mat.set_shader_parameter("amp", 0.72)
	_cover_mat.set_shader_parameter("fps", PLANT_FPS)
	var plants: Array = world.plants
	for i in plants.size():
		var p: Array = plants[i]
		if Torre.no_circulo(Vector2(p[0], p[1])):       # nada nasce dentro do círculo do teleporte
			continue
		var key := Vector2i(int(floor(p[0] / PCHUNK)), int(floor(p[1] / PCHUNK)))
		if not _plant_index.has(key):
			_plant_index[key] = []
		_plant_index[key].append(i)


func _stream_plants(view: Rect2) -> void:
	var m := PCHUNK * 0.5
	var x0 := int(floor((view.position.x - m) / PCHUNK))
	var x1 := int(floor((view.end.x + m) / PCHUNK))
	var y0 := int(floor((view.position.y - m) / PCHUNK))
	var y1 := int(floor((view.end.y + m) / PCHUNK))
	for key in _plant_nodes.keys():
		if key.x < x0 - 1 or key.x > x1 + 1 or key.y < y0 - 1 or key.y > y1 + 1:
			for n in _plant_nodes[key]:
				if is_instance_valid(n):
					n.queue_free()
			_plant_nodes.erase(key)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key := Vector2i(cx, cy)
			if _plant_nodes.has(key) or not _plant_index.has(key):
				continue
			var list := []
			for i in _plant_index[key]:
				list.append(_make_plant(world.plants[i]))
			_plant_nodes[key] = list


func _make_plant(p: Array) -> Sprite2D:
	# p = x, y, tipo, capim?, escala, fase, ritmo, espelhada?, família
	var cover: bool = int(p[3]) == 1
	var base_h := 24.0 if cover else 32.0
	var sc: float = p[4]
	var w := roundf(50.0 * sc)
	var h := roundf(base_h * sc)
	var sx := roundf(p[0] - w * 0.5)
	var sy := roundf(p[1] - (h - 1.0))
	var s := Sprite2D.new()
	s.texture = _cover_tex if cover else _flora_tex
	s.material = _cover_mat if cover else _flora_mat
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 50, base_h)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k := Vector2(w / 50.0, h / base_h)
	s.scale = k
	s.position = Vector2(p[0], p[1])
	s.offset = Vector2((sx - p[0]) / k.x, (sy - p[1]) / k.y)
	s.flip_h = int(p[7]) == 1
	s.set_meta("nw", river.zone_at(p[0], p[1] + 14) <= 3 or river.zone_at(p[0], p[1] + 34) <= 3 or river.zone_at(p[0], p[1] + 54) <= 3)
	s.self_modulate = Color(clampf(p[5] / 16.0, 0.0, 1.0), clampf(p[6] / 2.0, 0.0, 1.0), int(p[2]) / 255.0, 1.0)
	_ysort.add_child(s)
	return s


# ---------- árvores: posições, tamanhos e polígonos de colisão exportados da v508 ----------
var _sway_mats := {}
var _glow_mats := {}
var _plain_mat: ShaderMaterial
var _tree_nodes: Array = []
var canopy: CanopyFade
var _jin_mat: ShaderMaterial
var foliage_clock := 0.0
var vento_folha := 0.0
var dapples: Dapples
var critters: BushesRabbits
var nests: NestsHives
var insects: Insects
var night_lights: NightLights
var flyers: FlyingWildlife
var ducks: Ducks
var jupiter: Jupiter
var small: SmallLife
var squirrels: Squirrels
var ripples: WaterRipples
var reflections: WaterReflections
var river_life: RiverLife
var sky_fx: SkyFx
var floats: FloatText
var levels: Levels
var monsters: Monsters
var desmaio: Desmaio
var feral: Feral
var lobo: Lobo
const MissoesJogo := preload("res://scripts/missoes.gd")
var missoes: Node
const Captura := preload("res://scripts/captura.gd")
var captura: Node
var passivas: Passivas
var wolves: Wolves
var loot: Loot
var efeitos: Node2D            # efeitos.gd
var albi: Node2D               # albi.gd: a slime albina que acompanha o Jin
var leao: Leao
var duplicata: Duplicata
var train: LoboTrain
var onca: Onca
var boss: Besouro
var weather: Weather
var torre: Torre
var weather_fx: WeatherFx
var giant: GiantTree
var runes: RuneStones
var hill: Hill
var mountains: Mountains
var tree_anim := true
var plant_anim := true
var vfx: Vfx
var fire: FireMagic
var light := true
var _glow_layer: CanvasLayer
var _firefly_glow: Node2D


var _solid_mat: ShaderMaterial


func _layer(tex: Texture2D, left: float, top: float, k: Vector2, solido := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2(left, top)
	s.scale = k
	if _plain_mat == null:
		_plain_mat = ShaderMaterial.new()
		_plain_mat.shader = load("res://scripts/tree_plain.gdshader")
	s.material = _plain_mat
	if solido:
		if _solid_mat == null:
			_solid_mat = ShaderMaterial.new()
			_solid_mat.shader = load("res://scripts/tree_solid.gdshader")
		s.material = _solid_mat
	return s


# ---------- árvores do Bosque ----------
# Desenho em 3/4 (tools/arte_arvores.py), em camadas: terra remexida no chão, tronco com a raiz enterrada,
# gemas que respiram, copa parada e a mesma copa balançando por cima. O nó fica no pé do tronco.
const ARVORES := {0: "pinheiro", 2: "pinheiro_fino", 4: "salgueiro", 5: "carvalho", 6: "torta", 8: "ambar1", 9: "ambar2", 10: "ambar3"}
var _arvores := {}


func _make_tree(t: Dictionary) -> Node2D:
	return arvore(ARVORES[int(t.v)], t)


# t: x, y (beira de baixo do desenho), h, lp, lwp; devolve o nó e anota o pé em t.sy
func arvore(nome: String, t: Dictionary) -> Node2D:
	if _arvores.is_empty():
		_arvores = JSON.parse_string(FileAccess.get_file_as_string("res://data/arvores.json"))
	var i: Dictionary = _arvores[nome]
	var e := float(t.h) / float(i.h)
	var fora := Node2D.new()             # a árvore toda; dentro dela o tronco e cada faixa de raiz entram na fila por conta própria
	fora.y_sort_enabled = true
	fora.position = Vector2(roundf(t.x), roundf(t.y - (float(i.h) - float(i.pe[1])) * e))
	t["sy"] = fora.position.y
	t["rz"] = [nome, Vector2(i.pe[0], i.pe[1]), e]
	var node := Node2D.new()             # tronco e copa, no pé
	fora.add_child(node)
	fora.set_meta("meio", node)
	var tl := -Vector2(i.pe[0], i.pe[1]) * e
	var k := Vector2(e, e)
	var c := "res://assets/arvores/%s_" % nome
	var b := _layer(load(c + "base.png"), tl.x + float(i.base[0]) * e, tl.y + float(i.base[1]) * e, k)
	b.z_index = -4
	b.set_meta("chao", true)
	node.add_child(b)
	node.add_child(_layer(load(c + "tronco.png"), tl.x, tl.y, k, true))
	if ResourceLoader.exists(c + "gemas.png"):
		var g := _layer(load(c + "gemas.png"), tl.x, tl.y, k)
		if not _glow_mats.has(nome):
			var gm := ShaderMaterial.new()
			gm.shader = load("res://scripts/gemas.gdshader")
			_glow_mats[nome] = gm
		g.material = _glow_mats[nome]
		g.self_modulate = Color(clampf(float(t.get("lp", 0.0)), 0.0, 1.0), 0, 0, 1)
		g.set_meta("brilho", true)
		node.add_child(g)
	node.add_child(_layer(load(c + "copa.png"), tl.x, tl.y, k))
	var sw := _layer(load(c + "copa.png"), tl.x, tl.y, k)
	if not _sway_mats.has(nome):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/tree_sway.gdshader")
		m.set_shader_parameter("fy0", 0.0)
		m.set_shader_parameter("fy1", float(i.h))
		m.set_shader_parameter("art_h", float(i.h))
		m.set_shader_parameter("art_w", float(i.w))
		_sway_mats[nome] = m
	sw.material = _sway_mats[nome]
	sw.self_modulate = Color(clampf(float(t.get("lwp", 0.0)), 0.0, 1.0), 1.5 / 4.0, 0, 1)
	node.add_child(sw)
	Raizes.monta(nome, Vector2(i.pe[0], i.pe[1]), e, fora, _layer, _glow_mats.get(nome), clampf(float(t.get("lp", 0.0)), 0.0, 1.0))
	return fora


# ---------- bordas do mapa ----------
func _make_borders() -> void:
	var body := StaticBody2D.new()
	for rect in [Rect2(-100, Mountains.TOPO - 100, WORLD_W + 200, 100), Rect2(-100, WORLD_H, WORLD_W + 200, 100), Rect2(-100, -100, 100, WORLD_H + 200), Rect2(WORLD_W, -100, 100, WORLD_H + 200)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = rect.size
		cs.shape = sh
		cs.position = rect.position + rect.size / 2.0
		body.add_child(cs)
	add_child(body)

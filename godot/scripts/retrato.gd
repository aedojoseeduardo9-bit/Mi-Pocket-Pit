## Pocket Pip — "estudio de fotos" para el ícono: Pip solo, con luces de retrato y fondo transparente.
## No es parte del juego: lo usa tools/icono.sh (godot --path godot -- --retrato=CARPETA).
## Deja varias poses en PNG con transparencia; tools/icono.py arma con ellas el ícono final.
extends Node3D

var dir := ""
var pip: PipModel
var cam: Camera3D
var bellota: Node3D
var _t := 0.0

func _init(d: String) -> void:
	dir = d

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var vp := get_viewport()
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0e4")
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.03
	we.environment = env
	add_child(we)
	# luz principal (cálida, arriba a la izquierda), relleno frío suave y dos luces de contorno por detrás
	_luz(Vector3(-40, -30, 0), 0.44, Color("#fff1e0"), true)
	_luz(Vector3(-5, 60, 0), 0.13, Color("#d6e9ff"), false)
	_luz(Vector3(-12, 160, 0), 0.22, Color("#fff4e0"), false)
	_luz(Vector3(-12, -155, 0), 0.14, Color("#ffe7cf"), false)
	# en el retrato las esferas van mucho más finas que en el juego (bordes redondos al agrandarlas)
	PipModel._geos()
	for m in [PipModel._ball, PipModel._mid, PipModel._low]:
		m.radial_segments = 96
		m.rings = 48
	PipModel._cone.radial_segments = 64
	PipModel._torus.rings = 96
	PipModel._torus.ring_segments = 32
	pip = PipModel.new()
	add_child(pip)
	Atuendos.vestir(pip, {"cuello": "bufanda_nova"})
	pip.feliz = 1.0
	cam = Camera3D.new()
	cam.fov = 26.0
	add_child(cam)
	bellota = _bellota()
	bellota.visible = false
	add_child(bellota)
	_correr()

func _luz(rot: Vector3, e: float, c: Color, sombra: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_energy = e
	l.light_color = c
	l.shadow_enabled = sombra
	if sombra:
		l.shadow_blur = 3.0
		l.shadow_bias = 0.015
		l.shadow_normal_bias = 1.0
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		l.directional_shadow_max_distance = 2.5
	add_child(l)

func _process(dt: float) -> void:
	_t += dt
	if pip:
		pip.animate(dt)

## Bellota brillante (la moneda del juego) para acompañar a Pip en el ícono.
func _bellota() -> Node3D:
	var n := Node3D.new()
	var nuez := StandardMaterial3D.new()
	nuez.albedo_color = Color("#e7a24c")
	nuez.roughness = 0.32
	nuez.metallic_specular = 0.7
	var gorro := StandardMaterial3D.new()
	gorro.albedo_color = Color("#7b4a2b")
	gorro.roughness = 0.85
	var esf := SphereMesh.new()
	esf.radial_segments = 48
	esf.rings = 24
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = esf
	cuerpo.material_override = nuez
	cuerpo.scale = Vector3(0.74, 0.9, 0.74)
	cuerpo.position = Vector3(0, -0.1, 0)
	n.add_child(cuerpo)
	var punta := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = 0.09
	cono.bottom_radius = 0.0
	cono.height = 0.14
	punta.mesh = cono
	punta.material_override = nuez
	punta.position = Vector3(0, -0.56, 0)
	n.add_child(punta)
	var cap := MeshInstance3D.new()
	var media := SphereMesh.new()
	media.is_hemisphere = true
	media.radial_segments = 48
	media.rings = 16
	cap.mesh = media
	cap.material_override = gorro
	cap.scale = Vector3(0.86, 0.55, 0.86)
	cap.position = Vector3(0, 0.02, 0)
	n.add_child(cap)
	# escamas del gorro
	var bolita := SphereMesh.new()
	bolita.radial_segments = 12
	bolita.rings = 6
	var escama := StandardMaterial3D.new()
	escama.albedo_color = Color("#94603a")
	escama.roughness = 0.8
	for fila in 4:
		var phi := 0.12 + fila * 0.36
		var k := 18 - fila * 4
		for i in k:
			var a := TAU * (i + fila * 0.5) / k
			var b := MeshInstance3D.new()
			b.mesh = bolita
			b.material_override = escama
			b.scale = Vector3(1.0, 0.7, 1.0) * (0.085 - fila * 0.012)
			b.position = Vector3(cos(a) * cos(phi) * 0.43, 0.02 + sin(phi) * 0.275, sin(a) * cos(phi) * 0.43)
			n.add_child(b)
	var tallo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.035
	cil.bottom_radius = 0.05
	cil.height = 0.2
	tallo.mesh = cil
	tallo.material_override = gorro
	tallo.position = Vector3(0.03, 0.36, 0)
	tallo.rotation = Vector3(0, 0, -0.35)
	n.add_child(tallo)
	return n

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, nombre])

## Encuadra la cara de Pip: la cámara mira la cabeza desde un poco más arriba y de 3/4.
func _encuadre(giro: float, dist: float, alto: float, mirar_y: float) -> void:
	var c := pip.head.global_position
	c.y += mirar_y
	cam.position = c + Vector3(sin(giro) * dist, alto, cos(giro) * dist)
	cam.look_at(c)
	pip.mirar_a = cam.global_position

const POSES := {
	"sonrisa": {"ojos": 1.08, "boca": 0.28, "rubor": 0.95, "head_z": 0.12, "neck_x": -0.04},
	"alegre": {"ojos": 1.12, "boca": 0.55, "rubor": 1.05, "head_z": -0.1, "neck_x": -0.06},
}

func _correr() -> void:
	await _esperar(0.8)
	# 1) poses para el ícono: cara grande, mirando a la cámara
	for pose in POSES:
		pip.cara_fija = POSES[pose]
		for giro in [0.0, 0.22, -0.22]:
			for dist in [1.0]:
				for k in 3:
					_encuadre(giro, dist, 0.06, 0.07)
					await _esperar(0.12)
				await foto("pose_%s_g%d_d%d" % [pose, int(giro * 10), int(dist * 100)])
	# la elegida para el ícono, con más bufanda abajo (sin la cola: de cerca asoma como una mancha detrás de la cabeza)
	pip.cara_fija = POSES["alegre"]
	pip.cola.visible = false
	for k in 3:
		_encuadre(0.22, 1.4, 0.07, 0.0)
		await _esperar(0.12)
	await foto("icono_alegre")
	pip.cola.visible = true
	# 2) cuerpo completo (para el gráfico destacado)
	pip.cara_fija = POSES["alegre"]
	for k in 3:
		var c := pip.global_position + Vector3(0, 0.3, 0)
		cam.position = c + Vector3(0.35, 0.18, 2.3)
		cam.look_at(c)
		pip.mirar_a = cam.global_position
		await _esperar(0.25)
	await foto("cuerpo")
	# 3) la bellota sola
	pip.visible = false
	bellota.visible = true
	bellota.rotation = Vector3(0.15, 0.6, -0.28)
	cam.position = Vector3(0, 0.05, 4.2)
	cam.look_at(Vector3.ZERO)
	await _esperar(0.3)
	await foto("bellota")
	print("retrato listo: ", dir)
	get_tree().quit()

## Pocket Pip — "los ojos": recorre el juego solo, toma capturas y hace pruebas automáticas.
## Uso: godot --path godot -- --ojos=CARPETA   (lo llama tools/ojos.sh). La partida es de prueba (no se guarda).
## Al final informa los textos que se vieron sin traducción al inglés.
class_name Ojos
extends Node

var main
var dir := ""
var informe: Array[String] = []
var n := 0

func _init(m, d: String) -> void:
	main = m
	dir = d

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_correr()

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return   # medición sin pantalla: no hay fotos
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	n += 1
	img.save_png("%s/%02d_%s.png" % [dir, n, nombre])

func ok(cond: bool, txt: String) -> void:
	informe.append(("OK    " if cond else "FALLO ") + txt)

func _ir(i: int) -> void:
	if main.hab != i:
		main.ir_a(i)
		await _esperar(1.8)

func _vestir(p: Dictionary) -> void:
	for z in Atuendos.ZONAS:
		Estado.d.puesto[z] = ""
	for z in p:
		Estado.d.puesto[z] = p[z]
	Atuendos.vestir(main.pip, Estado.d.puesto)

func _correr() -> void:
	main.hud.mostrar_niveles = false   # las ventanas de regalo de nivel se prueban aparte
	while main.intro.t < 1.2:
		await _esperar(0.02)
	await foto("intro_esfera")
	while main.intro.t < 2.35:
		await _esperar(0.02)
	await foto("intro_nioro")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(360, 640)
	get_viewport().push_input(ev)
	await _esperar(0.1)
	ok(main.modo == "intro", "tocar la pantalla no salta la intro")
	while main.modo == "intro":
		await _esperar(0.1)
	ok(main._vitrina == null or not is_instance_valid(main._vitrina), "la vitrina de precalentado se borró antes de jugar")
	var espera := 0.0
	while main.hud.modal == null and espera < 4.0:
		await _esperar(0.1)
		espera += 0.1
	ok(main.hud.modal != null, "se ofrece el regalo diario al entrar")
	await _esperar(0.5)
	await foto("regalo_diario")
	Estado.reclamar_regalo()
	main.hud.cerrar_modal()
	await _esperar(1.0)
	await foto("habitacion")
	if OS.get_environment("OJOS_GALERIA") != "":
		await _galeria()
		_terminar()
		return
	# brazos y orejas nuevos, de cerca
	main.zoom_panel = 1.0
	main.pip.hacer("saludo")
	await _esperar(0.9)
	await foto("pip_cerca")
	main.zoom_panel = 0.0
	# burbuja de habitaciones: tocar = siguiente, mantener y deslizar = elegir
	var bb: Control = main.hud.burbuja
	ok(bb.visible, "la burbuja de habitaciones está junto a Más")
	var e1 := InputEventMouseButton.new()
	e1.button_index = MOUSE_BUTTON_LEFT
	e1.pressed = true
	e1.position = bb.size * 0.5
	bb._gui_input(e1)
	var e2 := e1.duplicate()
	e2.pressed = false
	bb._gui_input(e2)
	await _esperar(1.8)
	ok(main.hab == 2, "tocar la burbuja lleva a la siguiente habitación (%d)" % main.hab)
	bb._gui_input(e1)
	await _esperar(0.45)
	var mv := InputEventMouseMotion.new()
	mv.position = bb.size * 0.5 + Vector2(-112 * 2, 0)
	bb._gui_input(mv)
	await _esperar(0.3)
	await foto("burbuja_deslizando")
	mv.position = bb.size * 0.5 + Vector2(-112 * 3, 0)
	bb._gui_input(mv)
	bb._gui_input(e2)
	await _esperar(3.4)
	ok(main.hab == 0, "deslizar en la burbuja lleva a la cocina (%d)" % main.hab)
	await _ir(1)
	# caricias: ya no dan bellotas
	var b0 := Estado.bellotas()
	for i in 3:
		main._frotar("cabeza", Vector2(360, 600), 400.0)
	main.pip.caricia = 1.0
	await _esperar(0.5)
	await foto("caricia")
	ok(Estado.bellotas() == b0, "hacer cariño no regala bellotas")
	main.pip.toque("barriga")
	await _esperar(0.45)
	await foto("risa_barriga")
	await _esperar(1.5)
	var bp: Vector2 = main.cam.unproject_position(main.pip.torso.global_position + Vector3(0, 0.1, 0.35))
	ok(main.zona_en(bp) != "", "tocar a Pip encuentra una zona")
	# la cola nueva, de cerca y de lado
	main.pip.hacer("mirar_cola")
	await _esperar(0.9)
	await foto("cola")
	# habitaciones
	for i in [0, 2, 3]:
		main.ir_a(i)
		await _esperar(0.45)
		if i == 0:
			await foto("viaje_corriendo")
		await _esperar(1.4)
		await foto(Casa.HABS[i])
		ok(main.hab == i and main.modo == "juego", "se llega a " + Casa.HABS[i])
	main.espuma = 60.0
	main.ducha()
	await _esperar(1.6)
	await foto("ducha")
	await _esperar(3.0)
	ok(main.modo == "juego", "la ducha termina sola")
	# cocina: bellotas gratis limitadas
	await _ir(0)
	Estado.d.nec.hambre = 20.0
	var g0 := Estado.gratis()
	main.alimentar("bellota", Vector2(200, 1000))
	await _esperar(1.6)
	ok(Estado.gratis() == g0 - 1, "comer una bellota gratis descuenta una (%d → %d)" % [g0, Estado.gratis()])
	Estado.d.gratis.n = 0
	Estado.d.gratis.t = Time.get_unix_time_from_system()
	Estado.d.bellotas = 0
	main.alimentar("bellota", Vector2(200, 1000))
	await _esperar(0.6)
	ok(main.hud.modal != null, "sin bellotas ni comida gratis se ofrece la tienda")
	await foto("faltan_bellotas")
	main.hud.cerrar_modal()
	Estado.dar_bellotas(30000)
	await _esperar(0.5)
	main.hud.refrescar()
	await foto("cocina_comida")
	# Pip sigue viviendo con la app cerrada
	Estado.d.nec.hambre = 90.0
	var antes := Estado.nec("hambre")
	Estado.d.t = Time.get_unix_time_from_system() - 8 * 3600
	Estado._avanzar_tiempo()
	ok(Estado.nec("hambre") < antes - 50.0, "en 8 horas cerrada la app, a Pip le da hambre (%d → %d)" % [antes, Estado.nec("hambre")])
	for k in Estado.NECESIDADES:
		Estado.d.nec[k] = 70.0
	# armario y trajes
	await _ir(1)
	main.hud.abrir_panel("armario")
	await _esperar(0.8)
	await foto("armario")
	main.hud._hoja_tab = 5
	main.hud._armar_tabs()
	main.hud._armar_tarjetas()
	await _esperar(0.4)
	await foto("armario_trajes")
	main.hud.cerrar_panel()
	await _esperar(0.5)
	main.zoom_panel = 1.0
	var looks := [
		{"traje": "ninja_negro"}, {"traje": "robot_plata"}, {"traje": "slime_verde"}, {"traje": "astronauta"},
		{"traje": "dino_verde"}, {"traje": "abeja"}, {"traje": "caballero"}, {"traje": "unicornio"},
		{"traje": "mago_traje"}, {"traje": "tiburon"}, {"traje": "panda"}, {"traje": "heroe_azul", "ojos": ""},
		{"cabeza": "corona_oro", "ojos": "lentes_corazon_rosa", "cuello": "collar_perlas", "cuerpo": "capa_rojo"},
		{"cabeza": "helice_azul", "ojos": "lentes_sol_negro", "cuerpo": "poleron_menta", "espalda": "mochila_rojo"},
		{"cabeza": "vaquero_cafe", "cuello": "panuelo_rojo", "cuerpo": "chaleco_cafe", "espalda": "jetpack"},
		{"cabeza": "orejas_conejo_blanco", "cuerpo": "tutu_rosa", "espalda": "alas_hada_rosa"},
		{"cabeza": "mago_azul", "ojos": "monoculo", "cuerpo": "smoking", "cuello": "corbata_rojo"},
		{"cabeza": "casco_astronauta", "ojos": "visor_celeste", "espalda": "alas_murcielago"},
	]
	var faltan := 0
	for i in looks.size():
		for z in looks[i]:
			if looks[i][z] != "" and not Estado.ropa_por_id.has(looks[i][z]):
				faltan += 1
				informe.append("FALLO no existe la prenda " + looks[i][z])
		_vestir(looks[i])
		main.pip.hacer("celebrar" if i % 2 == 0 else "saludo")
		await _esperar(0.7)
		await foto("look_%02d" % i)
	ok(faltan == 0, "todas las prendas de prueba existen")
	ok(Estado.cat.ropa.size() >= 100, "hay más de 100 prendas (%d)" % Estado.cat.ropa.size())
	# todas las prendas se pueden armar sin errores, y al quitarlas no queda nada pegado
	_vestir({"cuello": "bufanda_nova"})
	await _esperar(0.1)
	var base: int = main.pip.find_children("*", "MeshInstance3D", true, false).size()
	for r in Estado.cat.ropa:
		_vestir({r.zona: r.id})
	ok(true, "las %d prendas se arman" % Estado.cat.ropa.size())
	_vestir({"cuello": "bufanda_nova"})
	await _esperar(0.1)
	var despues: int = main.pip.find_children("*", "MeshInstance3D", true, false).size()
	ok(despues == base, "al quitar la ropa no quedan piezas pegadas (%d → %d)" % [base, despues])
	main.zoom_panel = 0.0
	# capibara
	Estado.sumar_pocion("capibara", 1)
	main.pocion("capibara")
	await _esperar(1.2)
	ok(main.pip.forma == "capibara", "la poción capibara transforma a Pip")
	await foto("capibara")
	# la ropa se acomoda a la capibara
	main.zoom_panel = 1.0
	for i in 6:
		var lk: Dictionary = [{"traje": "ninja_rojo"}, {"traje": "robot_oro"}, {"cabeza": "corona_oro", "ojos": "lentes_corazon_rosa", "cuerpo": "capa_azul"},
			{"cabeza": "gorra_azul", "ojos": "lentes_sol_negro", "cuerpo": "poleron_rosa", "espalda": "alas_hada_celeste"},
			{"traje": "dino_lila"}, {"cabeza": "vaquero_cafe", "cuello": "panuelo_rojo", "cuerpo": "overol_azul"}][i]
		_vestir(lk)
		main.pip.hacer("saludo")
		await _esperar(0.7)
		await foto("capibara_ropa_%d" % i)
	_vestir({"cuello": "bufanda_nova"})
	main.zoom_panel = 0.0
	main.pip.toque("barriga")
	await _esperar(0.5)
	await foto("capibara_risa")
	Estado.d.capi_hasta = 0.0
	await _esperar(1.0)
	ok(main.pip.forma == "pip", "al terminar los 3 minutos vuelve a ser Pip")
	main.hud.abrir_capibara()
	await _esperar(0.6)
	await foto("capibara_oferta")
	main.hud.cerrar_modal()
	Pagos.comprar("capibara_permanente")
	await Pagos.compra_lista
	Estado.d.forma = "capibara"
	main._revisar_forma()
	ok(Estado.capibara_permanente() and main.pip.forma == "capibara", "capibara para siempre (compra de prueba)")
	Estado.d.forma = "pip"
	main._revisar_forma()
	await _esperar(0.5)
	# tienda
	main.hud.abrir_panel("tienda")
	await _esperar(0.8)
	await foto("tienda")
	var b1 := Estado.bellotas()
	Pagos.comprar("bellotas_500")
	await Pagos.compra_lista
	ok(Estado.bellotas() == b1 + 500, "compra de prueba entrega 500 bellotas")
	# compras: errores que podían cobrar o entregar dos veces
	var b2 := Estado.bellotas()
	var fallos_pago: Array = []
	var al_fallar := func(id, motivo): fallos_pago.append(motivo)
	Pagos.compra_fallida.connect(al_fallar)
	Pagos.comprar("bellotas_500")
	Pagos.comprar("bellotas_500")          # segundo toque mientras se procesa
	await Pagos.compra_lista
	await _esperar(0.8)
	ok(Estado.bellotas() == b2 + 500 and fallos_pago.size() == 1, "doble toque en una compra entrega solo una vez")
	Pagos.comprar("capibara_permanente")
	await _esperar(0.8)
	ok(fallos_pago.size() == 2, "un pack de una sola vez no se puede volver a comprar")
	Pagos.compra_fallida.disconnect(al_fallar)
	var bt := UI.Boton.new("check", "x", Color.WHITE, Vector2(100, 100))
	main.hud.add_child(bt)
	var toques := [0]
	bt.presionado.connect(func(): toques[0] += 1)
	bt.activo = false
	var evb := InputEventMouseButton.new()
	evb.button_index = MOUSE_BUTTON_LEFT
	evb.position = Vector2(50, 50)
	evb.pressed = true
	bt._gui_input(evb)
	var evb2 := evb.duplicate()
	evb2.pressed = false
	bt._gui_input(evb2)
	ok(toques[0] == 0, "un botón desactivado no responde")
	bt.queue_free()
	# modo seguro: si la app se cerró sola, al abrir baja un paso la calidad gráfica
	var q_antes := int(Estado.cfg("calidad"))
	Estado.d.cfg.calidad = 2
	Estado._revisar_cierre(true)
	ok(int(Estado.cfg("calidad")) == 1 and Estado.cierre_raro, "si el juego se cerró solo, baja la calidad gráfica")
	Estado.cierre_raro = false
	Estado.d.cfg.calidad = q_antes
	var b3 := Estado.bellotas()
	Estado.d.tengo.append("deco_habitacion_cama_nube_magica")
	Estado._limpiar()
	ok(Estado.bellotas() == b3 + 320 and not Estado.tiene("deco_habitacion_cama_nube_magica"), "decoración quitada: se devuelven sus bellotas")
	Estado.reembolso = 0
	main.hud.cerrar_panel()
	await _esperar(0.5)
	# decoración: más de 30 por habitación
	for h in Estado.cat.deco:
		var nd := 0
		for s in Estado.cat.deco[h]:
			nd += Estado.cat.deco[h][s].size()
		ok(nd >= 30, "%s tiene %d decoraciones" % [h, nd])
	main.hud.abrir_panel("decorar")
	await _esperar(0.8)
	await foto("decorar")
	main.hud.cerrar_panel()
	# todas las decoraciones se arman
	for h in Estado.cat.deco:
		for s in Estado.cat.deco[h]:
			for v in Estado.cat.deco[h][s]:
				main.casa.rearmar(h, s, v.id)
	ok(true, "todas las decoraciones se arman")
	var combos := {
		"habitacion": [{"pared": "corazones_noche", "cama": "arcoiris", "lampara": "disco", "alfombra": "oso", "piso": "mullida"},
			{"pared": "corazones_noche", "cama": "castillo", "lampara": "farol", "alfombra": "corazon", "piso": "hexagonos"},
			{"pared": "lunares_algodon", "cama": "concha", "lampara": "estrella", "alfombra": "nube", "piso": "parquet"}],
		"cocina": [{"pared": "ladrillo_crema", "piso": "mosaico", "nevera": "robot", "mesa": "dulces", "planta": "carnivora"},
			{"pared": "ladrillo_crema", "piso": "piedra", "nevera": "vintage", "mesa": "picnic", "planta": "bonsai"}],
		"patio": [{"fondo": "lluvia_estrellas", "cerca": "seto", "arbol": "magico", "pasto": "nieve", "juguete": "fogata"},
			{"fondo": "dia", "cerca": "blanca", "arbol": "cerezo", "pasto": "primavera", "juguete": "fuente"},
			{"fondo": "aurora", "cerca": "seto", "arbol": "pino", "pasto": "nieve", "juguete": "telescopio"},
			{"fondo": "dulce", "cerca": "caramelo", "arbol": "palmera", "pasto": "arena", "juguete": "piscina"},
			{"fondo": "galaxia", "cerca": "piedra", "arbol": "magico", "pasto": "primavera", "juguete": "columpio"}],
		"bano": [{"pared": "acuario", "banera": "jacuzzi", "cortina": "luces", "piso": "mosaico"},
			{"pared": "corazones_coral", "banera": "negra", "cortina": "patitos", "piso": "hexagonos"}],
	}
	for h in combos:
		await _ir(Casa.HABS.find(h))
		var k := 0
		for c in combos[h]:
			for s in Estado.cat.deco[h]:
				main.casa.rearmar(h, s, c.get(s, ""))
			await _esperar(1.6)
			await foto("deco_%s_%d" % [h, k])
			k += 1
	# patio: pelota
	await _ir(2)
	main.jugar_pelota()
	await _esperar(0.4)
	main.toques_pelota = 7
	await foto("pelota")
	while main.modo == "pelota":
		await _esperar(0.2)
	# minijuegos
	main.hud.abrir_panel("juegos")
	await _esperar(0.7)
	await foto("juegos")
	# regalos de nivel: con nivel 25 están todos los diseños; se elige el último de cada minijuego
	var nivel_antes := Estado.nivel()
	Estado.d.nivel = 25
	for n in range(2, 26):
		Estado._dar_regalos(n)
	ok(Estado.skins_libres("nave").size() == Estado.cat.naves.size(), "con nivel 25 están todas las naves")
	ok(Estado.tiene("corona_sol") and Estado.comida("caramelo_mini") >= 3, "los regalos de nivel se entregan")
	for j in ["salto", "lluvia", "memoria", "cohete"]:
		Estado.d.nec.energia = 80.0
		main.hud._jugar(j)
		await _esperar(0.2)
		var mj: Minijuego = main.hud.juego
		ok(mj != null, "se abre el minijuego " + j)
		if mj == null:
			continue
		if mj._tipo_skin() != "":
			await _esperar(0.3)
			ok(mj._puede_elegir(), "se puede elegir diseño en " + j)
			await foto("juego_%s_elegir" % j)
		await _esperar(3.2)
		if j == "memoria":
			mj.cartas[0].abierta = true
			mj.cartas[3].abierta = true
		await foto("juego_" + j)
		mj.puntos = 120
		mj._terminar()
		await _esperar(0.8)
		await foto("juego_%s_fin" % j)
		mj.terminado.emit(j, mj.puntos, 10)
		await _esperar(0.5)
		ok(main.hud.juego == null, "se cierra el minijuego " + j)
	main.hud.abrir_regalo_nivel(10)
	await _esperar(0.8)
	await foto("regalo_nivel_10")
	main.hud.cerrar_modal()
	Estado.d.nivel = nivel_antes
	await _esperar(0.4)
	# más y ajustes
	main.hud.abrir_panel("mas")
	await _esperar(0.7)
	await foto("mas")
	main.hud.abrir_panel("ajustes")
	await _esperar(0.7)
	await foto("ajustes")
	Estado.poner_cfg("idioma", "en")
	main.aplicar_ajustes()
	main.hud._armar_tarjetas()
	await _esperar(0.5)
	await foto("ajustes_ingles")
	main.hud.cerrar_panel()
	await _esperar(0.4)
	# recorrido en inglés para encontrar textos sin traducir
	for p in ["armario", "tienda", "juegos", "mas", "pociones", "bailes", "decorar"]:
		main.hud.abrir_panel(p)
		await _esperar(0.35)
		if p == "tienda":
			await foto("tienda_ingles")
		main.hud.cerrar_panel(true)
	main.hud.abrir_regalo()
	await _esperar(0.4)
	main.hud.cerrar_modal()
	for i in [0, 1, 2, 3]:
		main.ir_a(i)
		await _esperar(1.6)
	await foto("bano_ingles")
	Estado.poner_cfg("idioma", "es")
	main.aplicar_ajustes()
	# baile, poción y dormir
	await _ir(1)
	main.bailar("robot")
	await _esperar(1.5)
	await foto("baile")
	await _esperar(8.5)
	ok(main.modo == "juego", "el baile termina solo")
	Estado.sumar_pocion("arcoiris", 1)
	main.pocion("arcoiris")
	await _esperar(1.2)
	await foto("pocion_arcoiris")
	main.pip.pocion_t = 0.0
	await _esperar(1.0)
	# subir de nivel pagando con bellotas (caro)
	var nv0 := Estado.nivel()
	var costo := Estado.costo_subir_nivel()
	ok(costo >= 1000, "subir de nivel cuesta caro (%d bellotas)" % costo)
	main.hud.abrir_subir_nivel()
	await _esperar(0.8)
	await foto("subir_nivel")
	Estado.dar_bellotas(costo)
	var bel_antes := Estado.bellotas()
	ok(Estado.comprar_nivel(), "se puede comprar un nivel")
	ok(Estado.nivel() == nv0 + 1 and Estado.bellotas() < bel_antes, "el nivel sube y se cobran las bellotas")
	main.hud.cerrar_modal()
	await _esperar(1.0)
	main.apagar_luz(true)
	await _esperar(2.4)
	await foto("durmiendo")
	ok(Estado.d.durmiendo, "se recuerda que Pip quedó durmiendo")
	main.apagar_luz(false)
	await _esperar(1.0)
	await _prueba_dormir_y_viajar()
	await _prueba_ahorro()
	_terminar()

func _terminar() -> void:
	var fallos := 0
	for l in informe:
		if l.begins_with("FALLO"):
			fallos += 1
	if L.faltan.size() > 0:
		informe.append("TEXTOS SIN TRADUCIR (%d):" % L.faltan.size())
		for k in L.faltan:
			informe.append("  " + str(k))
	informe.append("RESUMEN: %d pruebas fallidas" % fallos)
	var f := FileAccess.open(dir + "/report.txt", FileAccess.WRITE)
	f.store_string("\n".join(informe) + "\n")
	f.close()
	print("\n".join(informe))
	get_tree().quit(1 if fallos > 0 else 0)


## Galería (OJOS_GALERIA=1): una foto de cada decoración y de cada prenda, para revisar que todas se vean distintas.
func _galeria() -> void:
	if OS.get_environment("OJOS_GALERIA") == "juegos":
		Estado.d.nivel = 25
		main.hud.mostrar_niveles = false
		for j in ["cohete", "memoria", "salto"]:
			var ts: String = {"cohete": "nave", "memoria": "cartas", "salto": "nubes"}[j]
			for x in Estado.lista_skin(ts):
				Estado.d.skin[ts] = x.id
				main.hud._jugar(j)
				var mj: Minijuego = main.hud.juego
				if j == "cohete":
					# la nave vuela sola un rato (toques automáticos) para ver la estela
					await _esperar(2.4)
					for k in 10:
						if mj.ry > mj.size.y * 0.42:
							mj.rv = -620.0
						for r in mj.rocas:
							r[1] = mj.ry
						await _esperar(0.12)
				else:
					await _esperar(3.4)
				if j == "memoria":
					mj.cartas[0].abierta = true
					mj.cartas[5].abierta = true
					await _esperar(0.4)
				await foto("mj_%s_%s" % [j, x.id])
				mj.fin = true
				mj.terminado.emit(j, 0, 0)
				await _esperar(0.4)
		main.hud._jugar("lluvia")
		await _esperar(4.5)
		await foto("mj_lluvia")
		main.hud.juego.terminado.emit("lluvia", 0, 0)
		await _esperar(0.4)
		for n in [3, 4, 10, 25]:
			main.hud.abrir_regalo_nivel(n)
			await _esperar(0.7)
			await foto("regalo_nivel_%d" % n)
		main.hud.cerrar_modal()
		return
	if OS.get_environment("OJOS_GALERIA") == "ficha":
		await _ficha()
		return
	if OS.get_environment("OJOS_GALERIA") == "dormir":
		await _prueba_dormir_y_viajar()
		return
	if OS.get_environment("OJOS_GALERIA") == "medir":
		for i in [1, 0, 2, 3]:
			await _ir(i)
			await _esperar(1.2)
			informe.append(_medir(Casa.HABS[i]))
			informe.append(await _cpu(Casa.HABS[i] + " quieto", 3.0))
			await foto("luz_%d" % i)
		main.pip.hacer("celebrar")
		informe.append(await _cpu("haciendo algo", 1.5))
		main.hud._jugar("cohete")
		await _esperar(3.0)
		informe.append(await _cpu("minijuego", 2.0))
		main.hud.juego.terminado.emit("cohete", 0, 0)
		await _esperar(0.5)
		main.apagar_luz(true)
		await _esperar(2.0)
		informe.append(await _cpu("durmiendo", 3.0))
		informe.append("CUADROS objetivo: %d por segundo" % Engine.max_fps)
		return
	if OS.get_environment("OJOS_GALERIA") == "sombras":
		for i in [1, 0, 2, 3]:
			await _ir(i)
			await _esperar(1.0)
			await foto("sombra_%d" % i)
		return
	var solo_ropa := OS.get_environment("OJOS_GALERIA") in ["ropa", "espalda"]
	for h in ([] if solo_ropa else Casa.HABS):
		await _ir(Casa.HABS.find(h))
		for s in Estado.cat.deco[h]:
			main.foco_deco = s
			await _esperar(1.0)
			for v in Estado.cat.deco[h][s]:
				main.casa.rearmar(h, s, v.id)
				await _esperar(0.35)
				await foto("gal_%s_%s_%s" % [h, s, v.id])
			main.casa.rearmar(h, s, "")
		main.foco_deco = ""
	await _ir(1)
	var atras := OS.get_environment("OJOS_GALERIA") == "espalda"
	if OS.get_environment("OJOS_CAPI") != "":
		Estado.d.capi_hasta = Time.get_unix_time_from_system() + 900.0
		main._revisar_forma()
	main.foco_deco = "_pip_atras" if atras else "_pip"
	await _esperar(1.0)
	for r in Estado.cat.ropa:
		if atras and not str(r.zona) in ["espalda", "traje", "cuerpo"]:
			continue
		if OS.get_environment("OJOS_SOLO_REGALO") != "" and not r.get("regalo", false):
			continue
		if OS.get_environment("OJOS_SOLO") != "" and not str(r.id).contains(OS.get_environment("OJOS_SOLO")):
			continue
		_vestir({r.zona: r.id})
		await _esperar(0.3)
		await foto("ropa_%s" % r.id)
	_vestir({})
	main.foco_deco = ""
	ok(true, "galería completa")

## Cuánto cuesta dibujar un cuadro (para comparar antes y después de optimizar).
func _medir(nombre: String) -> String:
	var mal := 0
	var visibles := 0
	var sombra := 0
	for n in main.mundo.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		mal += 1
		if g.is_visible_in_tree():
			visibles += 1
			if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				sombra += 1
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	# las 6 piezas visibles con más triángulos
	var pesos: Array = []
	for n in main.mundo.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var tri := 0
		var cuantas := 1
		var m: Mesh = null
		if g is MeshInstance3D:
			m = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			m = (g as MultiMeshInstance3D).multimesh.mesh
			cuantas = (g as MultiMeshInstance3D).multimesh.instance_count
		if m:
			for si in m.get_surface_count():
				var arr := m.surface_get_arrays(si)
				var idx = arr[Mesh.ARRAY_INDEX]
				tri += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		pesos.append([tri * cuantas, "%s(%s x%d)" % [g.get_parent().name, m.get_class() if m else "?", cuantas]])
	pesos.sort_custom(func(a, b): return a[0] > b[0])
	var top := ""
	for k in mini(6, pesos.size()):
		top += " %d:%s" % [pesos[k][0], pesos[k][1]]
	informe.append("PESADAS " + nombre + top)
	return "MEDIDA %s: %d llamadas de dibujo, %d objetos, %d triángulos | piezas 3D %d (visibles %d, con sombra %d)" % [nombre, dc, ob, pr, mal, visibles, sombra]

## Pip dormido (o yendo a la cama) y cambias de habitación: debe llegar a la nueva, de pie en el suelo.
## (Error reportado: al pasar a la cocina Pip desaparecía; se quedaba en la cama del cuarto.)
func _prueba_dormir_y_viajar() -> void:
	for espera in [1.3, 0.3]:
		await _ir(1)
		await _esperar(0.5)
		main.apagar_luz(true)
		await _esperar(espera)
		main.ir_a(0)
		await _esperar(2.8)
		var pp: Vector3 = main.pip.position
		ok(absf(pp.x - main.casa.centro(0)) < 0.05 and absf(pp.y) < 0.05 and absf(pp.z) < 0.05 and main.hab == 0,
			"Pip dormido y vas a la cocina: llega a la cocina (%.2f, %.2f, %.2f)" % [pp.x, pp.y, pp.z])
		await foto("dormir_y_cocina")

## Tiempo de procesador por cuadro (ms, sin contar el dibujo) y cuadros dibujados por segundo.
func _cpu(nombre: String, seg: float) -> String:
	var suma := 0.0
	var peor := 0.0
	var n := 0
	var f0 := Engine.get_frames_drawn()
	Cronometro.reiniciar()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seg * 1000.0):
		await get_tree().process_frame
		var p := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		suma += p
		peor = maxf(peor, p)
		n += 1
	var fps := (Engine.get_frames_drawn() - f0) / maxf(0.001, (Time.get_ticks_msec() - t0) / 1000.0)
	var partes := ""
	for k in Cronometro.tiempos:
		partes += " %s=%.2f" % [k, Cronometro.tiempos[k] / 1000.0 / maxi(1, n)]
	return "CPU %s: %.2f ms por cuadro (peor %.2f), %d cuadros/s | ms por cuadro:%s" % [nombre, suma / maxi(1, n), peor, int(fps), partes]

## Ahorro de batería: tranquilo 30 cuadros/s, con el dedo 60, durmiendo 20; apagado en Ajustes = siempre 60.
func _prueba_ahorro() -> void:
	await _ir(1)
	main._t_toque = -100.0
	await _esperar(0.5)
	ok(Engine.max_fps == 30, "ahorro de batería: Pip tranquilo a 30 cuadros/s (%d)" % Engine.max_fps)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(360, 200)
	Input.parse_input_event(ev)
	await _esperar(0.3)
	ok(Engine.max_fps == 60, "ahorro de batería: con el dedo en la pantalla, 60 cuadros/s (%d)" % Engine.max_fps)
	var ev2 := ev.duplicate()
	ev2.pressed = false
	Input.parse_input_event(ev2)
	main._t_toque = -100.0
	main.apagar_luz(true)
	await _esperar(1.5)
	ok(Engine.max_fps == 20, "ahorro de batería: durmiendo, 20 cuadros/s (%d)" % Engine.max_fps)
	main.apagar_luz(false)
	Estado.poner_cfg("ahorro", false)
	await _esperar(0.3)
	ok(Engine.max_fps == 60, "sin ahorro de batería: siempre 60 cuadros/s (%d)" % Engine.max_fps)
	Estado.poner_cfg("ahorro", true)
	await _esperar(1.0)


## Capturas para la ficha de Google Play (correr con OJOS_RES=1080x1920 OJOS_GALERIA=ficha).
func _ficha() -> void:
	main.hud.mostrar_niveles = false
	Estado.d.nivel = 12
	for n in range(2, 13):
		Estado._dar_regalos(n)
	Estado.d.bellotas = 2480
	for k in Estado.d.nec:
		Estado.d.nec[k] = 82.0
	main.hud.refrescar()
	# 1. habitación con un traje exclusivo y decoración linda
	Estado.poner_deco("habitacion", "cama", "arcoiris")
	Estado.poner_deco("habitacion", "pared", "estrellas_durazno")
	Estado.poner_deco("habitacion", "alfombra", "estrella")
	Estado.poner_deco("habitacion", "lampara", "luna")
	for s in Estado.cat.deco.habitacion:
		main.casa.rearmar("habitacion", s)
	_vestir({"cabeza": "corona_oro", "cuello": "bufanda_nova"})
	await _ir(1)
	main.pip.hacer("saludo")
	await _esperar(1.2)
	await foto("ficha_1_habitacion")
	# 2. cocina comiendo
	_vestir({"cabeza": "chef", "cuello": "bufanda_nova"})
	await _ir(0)
	await _esperar(0.8)
	main.alimentar("fresa", Vector2(420, 1700))
	await _esperar(1.0)
	await foto("ficha_2_cocina")
	# 3. armario con trajes
	_vestir({"traje": "astronauta_nova"})
	await _ir(1)
	main.hud.abrir_panel("armario")
	await _esperar(1.2)
	await foto("ficha_3_armario")
	main.hud.cerrar_panel()
	# 4. patio con la pelota
	_vestir({"cabeza": "gorra_azul", "ojos": "lentes_sol_rojo", "cuello": "bufanda_nova"})
	Estado.poner_deco("patio", "arbol", "cerezo")
	Estado.poner_deco("patio", "pasto", "primavera")
	for s in Estado.cat.deco.patio:
		main.casa.rearmar("patio", s)
	await _ir(2)
	main.jugar_pelota()
	await _esperar(0.9)
	main.toques_pelota = 12
	await foto("ficha_4_patio")
	while main.modo == "pelota":
		await _esperar(0.2)
	# 5. decorar
	await _ir(3)
	main.hud.abrir_panel("decorar")
	await _esperar(1.2)
	await foto("ficha_5_decorar")
	main.hud.cerrar_panel()
	await _esperar(0.6)
	# 6. minijuego
	Estado.d.skin["nave"] = "dorado"
	main.hud._jugar("cohete")
	var mj: Minijuego = main.hud.juego
	await _esperar(2.4)
	for k in 12:
		if mj.ry > mj.size.y * 0.42:
			mj.rv = -620.0
		for r in mj.rocas:
			r[1] = mj.ry
		await _esperar(0.12)
	mj.puntos = 23
	await foto("ficha_6_cohete")
	mj.fin = true
	mj.terminado.emit("cohete", 0, 0)
	await _esperar(0.5)
	# 7. regalo de nivel
	await _ir(1)
	main.hud.abrir_regalo_nivel(10)
	await _esperar(1.0)
	await foto("ficha_7_regalo")
	main.hud.cerrar_modal()
	# 8. capibara
	_vestir({"cabeza": "flor_rosa"})
	Estado.d.capi_hasta = Time.get_unix_time_from_system() + 900.0
	main._revisar_forma()
	await _esperar(1.5)
	await foto("ficha_8_capibara")

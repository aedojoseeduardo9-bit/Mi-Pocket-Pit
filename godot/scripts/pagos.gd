## Pocket Pip — compras con dinero real (autoload "Pagos"). Sin anuncios: el juego nunca muestra publicidad.
##
## Dos modos:
##  - **Google Play** (paquete de Play, preset "Android Play" con la marca "play" + complemento oficial
##    GodotGooglePlayBilling 3.3 en addons/): cobra de verdad. Al abrir se conecta, trae el precio local de cada
##    paquete y revisa compras sin entregar (por si la app se cerró a mitad). Cada compra se entrega UNA sola vez
##    (se anota su comprobante) y luego se "consume" (paquetes de bellotas, para poder volver a comprarlos) o se
##    "reconoce" (packs de una sola vez). Compras pendientes (pago en efectivo, etc.): se entregan cuando Google
##    las confirma.
##  - **Prueba** (APK de GitHub, ojos, PC): entrega todo gratis y no se conecta a nada.
## Ver docs/PAGOS.md y docs/google_play.md.
extends Node

signal compra_lista(id: String, bellotas: int)
signal compra_fallida(id: String, motivo: String)
signal precios_listos

const RUTA_CLIENTE := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
# valores del complemento (BillingClient.gd)
const OK := 0
const CANCELADA := 1
const YA_ES_TUYO := 7
const COMPRADA := 1
const PENDIENTE := 2
const INAPP := 0

var MODO_PRUEBA := true            ## true fuera del paquete de Play
var _cliente: Node = null
var _en_curso := ""                ## compra que se está procesando (solo una a la vez)
var _precios := {}                 ## id → precio local formateado que entrega Google ("$990", "US$ 1.29"…)
var _consumir := {}                ## comprobante → id (esperando respuesta de consumir/reconocer)

func _ready() -> void:
	if OS.has_feature("play") and ResourceLoader.exists(RUTA_CLIENTE) and Engine.has_singleton("GodotGooglePlayBilling"):
		MODO_PRUEBA = false
		_cliente = load(RUTA_CLIENTE).new()
		add_child(_cliente)
		_cliente.connected.connect(_al_conectar)
		_cliente.disconnected.connect(func(): get_tree().create_timer(5.0).timeout.connect(_conectar))
		_cliente.connect_error.connect(func(_c, _m): get_tree().create_timer(10.0).timeout.connect(_conectar))
		_cliente.query_product_details_response.connect(_al_recibir_precios)
		_cliente.query_purchases_response.connect(_al_recibir_compras)
		_cliente.on_purchase_updated.connect(_al_actualizar_compra)
		_cliente.consume_purchase_response.connect(_al_consumir)
		_cliente.acknowledge_purchase_response.connect(_al_consumir)
		_conectar()

func _conectar() -> void:
	if _cliente and not _cliente.is_ready():
		_cliente.start_connection()

func listo() -> bool:
	return MODO_PRUEBA or (_cliente != null and _cliente.is_ready())

func en_curso() -> bool:
	return _en_curso != ""

## Precio que se muestra en la tienda: el de Google (moneda local) o el del catálogo mientras no llega.
func precio(id: String) -> String:
	if _precios.has(id):
		return str(_precios[id])
	var p := _paquete(id)
	return str(p.get("precio", ""))

func _paquete(id: String) -> Dictionary:
	var p: Dictionary = Estado.busca(Estado.cat.paquetes, id)
	if p.is_empty():
		p = Estado.busca(Estado.cat.especiales, id)
	return p

func _ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for p in Estado.cat.paquetes + Estado.cat.especiales:
		ids.append(str(p.id))
	return ids

func comprar(id: String) -> void:
	if _en_curso != "":
		compra_fallida.emit(id, "Espera: hay otra compra en curso")
		return
	var p := _paquete(id)
	if p.is_empty():
		compra_fallida.emit(id, "Ese paquete no existe")
		return
	if p.get("una_vez", false) and Estado.d.compras.get(id, false):
		compra_fallida.emit(id, "Ya lo compraste")
		return
	_en_curso = id
	if MODO_PRUEBA:
		# simula la espera de la tienda para que la animación se sienta real
		await get_tree().create_timer(0.6).timeout
		_en_curso = ""
		_entregar(p)
		return
	if not _cliente.is_ready():
		_en_curso = ""
		_conectar()
		compra_fallida.emit(id, "Sin conexión con Google Play: inténtalo de nuevo")
		return
	var r: Dictionary = _cliente.purchase(id)
	if int(r.get("response_code", OK)) != OK:
		_en_curso = ""
		compra_fallida.emit(id, _motivo(int(r.get("response_code", -99))))
	# el resultado llega por on_purchase_updated

# ---------------- respuestas de Google Play ----------------
func _al_conectar() -> void:
	_cliente.query_product_details(_ids(), INAPP)
	_cliente.query_purchases(INAPP)

func _al_recibir_precios(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		return
	for det in _lista(r, ["product_details", "product_details_list", "details"]):
		var pid := _id_producto(det)
		var pr := _buscar(det, "formatted_price")
		if pid != "" and pr != "":
			_precios[pid] = pr
	precios_listos.emit()

func _al_recibir_compras(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		return
	for c in _lista(r, ["purchases", "purchase_list"]):
		_procesar(c)

func _al_actualizar_compra(r: Dictionary) -> void:
	var cod := int(r.get("response_code", -1))
	if cod == OK:
		for c in _lista(r, ["purchases", "purchase_list"]):
			_procesar(c)
		return
	var id := _en_curso
	_en_curso = ""
	if cod == YA_ES_TUYO:
		# quedó una compra sin terminar: se busca y se entrega
		_cliente.query_purchases(INAPP)
	if id != "":
		compra_fallida.emit(id, _motivo(cod))

## Una compra de Google: se entrega una sola vez (por su comprobante) y después se consume o reconoce.
func _procesar(c: Dictionary) -> void:
	var id := _id_producto(c)
	var token := str(c.get("purchase_token", c.get("token", "")))
	if id == "" or token == "":
		return
	var p := _paquete(id)
	if p.is_empty():
		return
	var estado := int(c.get("purchase_state", COMPRADA))
	if estado == PENDIENTE:
		if _en_curso == id:
			_en_curso = ""
			compra_fallida.emit(id, "Pago pendiente: las bellotas llegan cuando Google lo confirme")
		return
	if estado != COMPRADA:
		return
	var hechos: Array = Estado.d.compras.get("comprobantes", [])
	if not hechos.has(token):
		hechos.append(token)
		Estado.d.compras["comprobantes"] = hechos
		if _en_curso == id:
			_en_curso = ""
		_entregar(p)
	if p.get("una_vez", false):
		if not bool(c.get("is_acknowledged", false)):
			_consumir[token] = id
			_cliente.acknowledge_purchase(token)
	else:
		_consumir[token] = id
		_cliente.consume_purchase(token)

func _al_consumir(r: Dictionary) -> void:
	var token := str(r.get("purchase_token", r.get("token", "")))
	_consumir.erase(token)

func _entregar(p: Dictionary) -> void:
	var n := int(p.get("bellotas", 0))
	if n > 0:
		Estado.dar_bellotas(n)
	var po: Dictionary = p.get("pociones", {})
	for k in po:
		Estado.sumar_pocion(str(k), int(po[k]))
	if p.get("una_vez", false):
		Estado.d.compras[str(p.id)] = true
		Estado.marcar()
	Estado.guardar()
	compra_lista.emit(str(p.id), n)

static func _motivo(cod: int) -> String:
	match cod:
		CANCELADA: return "Compra cancelada"
		2, 12, -1, -3: return "Sin conexión con Google Play: inténtalo de nuevo"
		3: return "Google Play no puede cobrar en este teléfono"
		4: return "Ese paquete no está disponible"
		YA_ES_TUYO: return "Ya lo compraste"
	return "No se pudo completar la compra"

# ---------------- lectura flexible de las respuestas ----------------
static func _lista(r: Dictionary, claves: Array) -> Array:
	for k in claves:
		if r.get(k) is Array:
			return r[k]
	return []

static func _id_producto(d: Dictionary) -> String:
	for k in ["product_id", "productId", "sku"]:
		if d.has(k):
			return str(d[k])
	for k in ["product_ids", "products", "skus"]:
		if d.get(k) is Array and (d[k] as Array).size() > 0:
			return str(d[k][0])
	return ""

## Busca una clave en cualquier nivel (los detalles del precio vienen anidados).
static func _buscar(v, clave: String) -> String:
	if v is Dictionary:
		if v.has(clave):
			return str(v[clave])
		for k in v:
			var r := _buscar(v[k], clave)
			if r != "":
				return r
	elif v is Array:
		for x in v:
			var r := _buscar(x, clave)
			if r != "":
				return r
	return ""

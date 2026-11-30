## Cronómetro para medir cuánto tarda cada parte del juego por cuadro (lo usan los "ojos" al medir).
class_name Cronometro

static var tiempos := {}

static func sumar(k: String, us: int) -> void:
	tiempos[k] = int(tiempos.get(k, 0)) + us

static func reiniciar() -> void:
	tiempos.clear()

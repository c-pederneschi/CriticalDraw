extends Control
## Mostra um desenho na tela: o d20, o título ou o emblema de uma cor.

const Desenho := preload("res://scripts/desenho.gd")

var tipo := "dado"
var texto := ""
var letra := 1.0  # aumenta o número em um dado pequeno
var cor := 0
var cores: Array = []  # as 10 faces do dado
var sentido := 0  # setas em volta do dado: 1, -1 ou 0 para nenhuma
var giro := 0.0:  # gira as setas em volta do dado
	set(novo):
		giro = novo
		queue_redraw()
var virada: Tween = null


func _init(novo_tipo := "dado", tamanho := Vector2.ZERO) -> void:
	tipo = novo_tipo
	custom_minimum_size = tamanho
	size = tamanho
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Pinta o dado; com animação, as faces acendem uma depois da outra.
func pintar(nova: Color, animar := false) -> void:
	if virada != null:
		virada.kill()
	if not animar or cores.is_empty():
		cores = []
		for i in 10:
			cores.append(nova)
		queue_redraw()
		return
	virada = create_tween()
	for i in 10:
		virada.tween_callback(_acender.bind(i, Desenho.LUZ))
		virada.tween_interval(0.035)
		virada.tween_callback(_acender.bind(i, nova))


func _acender(face: int, nova: Color) -> void:
	cores[face] = nova
	queue_redraw()


func _draw() -> void:
	var centro := size / 2
	match tipo:
		"titulo":
			var altura := size.y * 0.72
			var grossura := altura * 0.15
			Desenho.talhado(self, texto, centro + Vector2(0, 5), altura, Desenho.NOITE, grossura)
			Desenho.talhado(self, texto, centro, altura, Desenho.OSSO, grossura)
		"emblema":
			Desenho.emblema(self, cor, centro, minf(size.x, size.y) * 0.44, Desenho.OSSO)
		_:
			var raio := size.y * 0.47
			Desenho.dado(self, centro, raio, cores, Desenho.NOITE, maxf(2.0, raio * 0.018))
			if texto != "":
				var lugar := centro + Vector2(0, raio * 0.05)
				var altura := raio * 0.27 * letra
				Desenho.talhado(self, texto, lugar + Vector2(0, 3 if letra == 1.0 else 1), altura, Desenho.NOITE, altura * 0.28)
				Desenho.talhado(self, texto, lugar, altura, Desenho.OSSO, altura * 0.22)
			if sentido != 0:
				for i in 6:
					var angulo := deg_to_rad(60.0 * i) + giro
					var frente := Vector2.from_angle(angulo + PI / 2 * sentido)
					var lado := frente.orthogonal() * 9
					var ponto := centro + Vector2.from_angle(angulo) * (raio * 0.87 + 18)
					draw_polyline(PackedVector2Array([ponto - frente * 6 + lado, ponto + frente * 6, ponto - frente * 6 - lado]), Desenho.ESTANHO, 4, true)

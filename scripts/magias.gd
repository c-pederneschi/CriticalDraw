extends Control
## Os efeitos das cartas nos quadros dos jogadores: o golpe que voa de um quadro para o outro, a proteção que se fecha
## em volta e as luzes que sobem. Cada desenho é feito uma vez só e a animação apenas o move, para não pesar no celular.

const Tela := preload("res://scripts/main.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const CORTE := 14
const SUBIDA := 1.0  # segundos de cada luzinha

var tela: Tela


## Um desenho que só se move, cresce ou some.
class Peca extends Node2D:
	var desenho: Callable

	func _init(como: Callable) -> void:
		desenho = como

	func _draw() -> void:
		desenho.call(self)


func _init(dona: Tela) -> void:
	tela = dona
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3  # junto dos avisos


func limpar() -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()


## O golpe sai de um quadro quando o dado para e acerta o outro depois de Ritmo.GOLPE.
func atacar(quem: int, alvo: int, luz: Color, espera: float) -> void:
	_depois(espera, _lancar.bind(quem, alvo, luz))


## A borda acende e luzinhas sobem em volta do quadro. "forca" 1 é o comum.
func iluminar(jogador: int, luz: Color, espera: float, forca := 1.0) -> void:
	_depois(espera, _acender.bind(jogador, luz, forca))


## Uma proteção se fecha em volta do quadro.
func proteger(jogador: int, luz: Color, espera: float) -> void:
	_depois(espera, _fechar.bind(jogador, luz))


## O relógio é um nó daqui: se a partida acabar antes, "limpar" leva o efeito junto.
func _depois(espera: float, fazer: Callable) -> void:
	var relogio := Node.new()
	add_child(relogio)
	var conta := relogio.create_tween()
	conta.tween_interval(maxf(espera, 0.001))
	conta.tween_callback(fazer)
	conta.tween_callback(relogio.queue_free)


func _quadro(jogador: int) -> Rect2:
	return tela.placa_voce.get_rect() if jogador == tela.HUMANO and not tela.sou_mesa() else tela.placas.lugar_de(jogador)


func _acender(jogador: int, luz: Color, forca: float) -> void:
	var lugar := _quadro(jogador)
	_por(lugar, _pintar_borda.bind(lugar.size, luz, forca), 0.9)
	var luzes := _luzes(int(20 * forca * lugar.size.x / 250), SUBIDA, luz.lightened(0.15))
	luzes.position = Vector2(lugar.get_center().x, lugar.end.y)
	luzes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	luzes.emission_rect_extents = Vector2(lugar.size.x / 2, 6)
	luzes.direction = Vector2.UP
	luzes.spread = 3
	luzes.initial_velocity_min = lugar.size.y
	luzes.initial_velocity_max = lugar.size.y + 60
	luzes.emitting = true
	var fim := luzes.create_tween()
	fim.tween_interval(Ritmo.LUZES)
	fim.tween_callback(luzes.set_emitting.bind(false))
	fim.tween_interval(SUBIDA + 0.1)
	fim.tween_callback(luzes.queue_free)


func _fechar(jogador: int, luz: Color) -> void:
	var lugar := _quadro(jogador)
	_por(lugar, _pintar_protecao.bind(lugar.size, luz), 1.3)


## Põe um desenho em volta do quadro. Ele chega do tamanho "de" até o certo, fica um pouco e se apaga.
func _por(lugar: Rect2, como: Callable, de: float) -> void:
	var peca := Peca.new(como)
	peca.position = lugar.get_center()
	peca.modulate.a = 0.0
	add_child(peca)
	var vida := peca.create_tween()
	vida.tween_property(peca, "scale", Vector2.ONE, 0.35).from(Vector2(de, de)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	vida.parallel().tween_property(peca, "modulate:a", 1.0, 0.2)
	vida.tween_interval(Ritmo.LUZES - 0.35)
	vida.tween_property(peca, "modulate:a", 0.0, 0.45)
	vida.tween_callback(peca.queue_free)


## Três contornos, cada vez mais fracos para fora: parece luz.
func _pintar_borda(peca: Node2D, tamanho: Vector2, luz: Color, forca: float) -> void:
	var area := Rect2(-tamanho / 2, tamanho)
	for camada in [[14, 9, 0.16], [8, 7, 0.35], [2, 5, 1.0]]:
		peca.draw_style_box(Desenho.placa(Color(luz, 0), CORTE + camada[0] / 2, Color(luz, camada[2] * minf(forca, 1.0)), camada[1]), area.grow(camada[0]))


func _pintar_protecao(peca: Node2D, tamanho: Vector2, luz: Color) -> void:
	var area := Rect2(-tamanho / 2, tamanho).grow(10)
	peca.draw_style_box(Desenho.placa(Color(luz, 0.2), CORTE + 6, luz, 6), area)
	peca.draw_style_box(Desenho.placa(Color(luz, 0), CORTE + 2, Color(luz.lightened(0.4), 0.7), 2), area.grow(-9))
	# O reflexo, como em um vidro.
	for risco in [[0.58, 12, 0.45], [0.66, 5, 0.3]]:
		var x: float = area.position.x + area.size.x * risco[0]
		peca.draw_line(Vector2(x, area.end.y - 12), Vector2(x + area.size.y * 0.45, area.position.y + 12), Color(Desenho.OSSO, risco[2]), risco[1], true)


func _lancar(quem: int, alvo: int, luz: Color) -> void:
	var de := _quadro(quem).get_center()
	var ate := _quadro(alvo).get_center()
	# A chama do emblema da carta vermelha, com a ponta para trás.
	var fogo := Peca.new(func(p):
		Desenho.emblema(p, 0, Vector2.ZERO, 34, luz)
		Desenho.emblema(p, 0, Vector2(0, 8), 18, Desenho.LUZ))
	fogo.position = de
	fogo.rotation = (ate - de).angle() - PI / 2
	add_child(fogo)
	var rastro := _luzes(18, 0.35, luz.lightened(0.2), fogo)
	rastro.local_coords = false
	rastro.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	rastro.emission_sphere_radius = 12
	rastro.emitting = true
	var voo := fogo.create_tween()
	voo.tween_property(fogo, "scale", Vector2.ONE, Ritmo.GOLPE * 0.3).from(Vector2(0.4, 0.4))
	voo.parallel().tween_property(fogo, "position", ate, Ritmo.GOLPE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	voo.tween_callback(_estourar.bind(alvo, luz))
	voo.tween_callback(fogo.queue_free)


func _estourar(alvo: int, luz: Color) -> void:
	var lugar := _quadro(alvo)
	_por(lugar, _pintar_borda.bind(lugar.size, luz, 1.0), 1.1)
	for dados in [[20, luz.lightened(0.15)], [10, Desenho.LUZ]]:
		var cacos := _luzes(dados[0], 0.6, dados[1])
		cacos.position = lugar.get_center()
		cacos.one_shot = true
		cacos.explosiveness = 1.0
		cacos.spread = 180
		cacos.initial_velocity_min = 140
		cacos.initial_velocity_max = 320
		cacos.finished.connect(cacos.queue_free)
		cacos.emitting = true


## Losangos de luz que se apagam no caminho.
func _luzes(quantas: int, vida: float, luz: Color, pai: Node = self) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = maxi(quantas, 1)
	p.lifetime = vida
	p.color = luz
	p.gravity = Vector2.ZERO
	p.angle_min = 45
	p.angle_max = 45
	p.scale_amount_min = 6
	p.scale_amount_max = 11
	var some := Gradient.new()
	some.set_color(0, Color.WHITE)
	some.set_color(1, Color(Color.WHITE, 0))
	p.color_ramp = some
	pai.add_child(p)
	return p

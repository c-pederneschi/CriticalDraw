extends Control
## Avisos flutuantes e animações que passam por cima da mesa. Nada aqui recebe toques.

const Desenho := preload("res://scripts/desenho.gd")
const LINHA := 112.0  # distância entre avisos que aparecem juntos

var avisos: Array = []
var esperando: Array = []


## Faixa com uma palavra grande e uma frase pequena embaixo.
class Faixa extends Control:
	var texto := ""
	var detalhe := ""
	var cor := Color.WHITE
	var movimento: Tween = null
	var dado := 0  # resultado do D20, ou 0 quando o aviso não tem dado
	var face := 20  # número que aparece no dado enquanto ele rola
	var giro := 1.0  # chega a 0 quando o dado para
	var espera := 0.0  # segundos antes de aparecer

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0
		scale = Vector2(0.4, 0.4)
		movimento = create_tween()
		movimento.tween_interval(espera)
		movimento.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 1.0, 0.1)
		if dado > 0:
			movimento.tween_method(_rolar, 0.0, 1.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		movimento.tween_interval(0.65 if dado == 0 else 0.9)
		movimento.tween_property(self, "position:y", position.y - 30, 0.2)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
		movimento.tween_callback(queue_free)

	## Sai depressa, para dar lugar a um aviso mais novo.
	func sair() -> void:
		movimento.kill()
		movimento = create_tween()
		movimento.tween_property(self, "modulate:a", 0.0, 0.08)
		movimento.tween_callback(queue_free)

	func _rolar(quanto: float) -> void:
		face = dado if quanto >= 1.0 else randi_range(1, 20)
		giro = (1.0 - quanto) * TAU * 1.5
		queue_redraw()

	func _draw() -> void:
		var fonte := get_theme_default_font()
		var largura := fonte.get_string_size(detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		if dado > 0:
			_desenhar_dado(fonte, largura)
			return
		var x := maxf(Desenho.largura_talhada(texto, 50), largura) / 2 + 64
		var pontos := PackedVector2Array([Vector2(-x + 26, -52), Vector2(x - 26, -52), Vector2(x, 0),
			Vector2(x - 26, 52), Vector2(-x + 26, 52), Vector2(-x, 0)])
		draw_colored_polygon(pontos, Color(cor.darkened(0.7), 0.94))
		pontos.append(pontos[0])
		draw_polyline(pontos, cor, 5, true)
		Desenho.talhado(self, texto, Vector2(0, -11), 50, Desenho.NOITE, 13)
		Desenho.talhado(self, texto, Vector2(0, -14), 50, Desenho.OSSO, 8)
		draw_string(fonte, Vector2(-largura / 2, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Desenho.OSSO)

	## O D20 rola à esquerda. A conta e o resultado só aparecem quando ele para.
	func _desenhar_dado(fonte: Font, largura: float) -> void:
		var x := maxf(Desenho.largura_talhada(texto, 40), largura) / 2 + 84
		var area := PackedVector2Array([Vector2(-x + 20, -52), Vector2(x - 26, -52), Vector2(x, 0),
			Vector2(x - 26, 52), Vector2(-x + 20, 52)])
		draw_colored_polygon(area, Color(cor.darkened(0.7), 0.94))
		area.append(area[0])
		draw_polyline(area, cor, 5, true)
		draw_set_transform(Vector2(-x + 22, 0), giro)
		Desenho.dado(self, Vector2.ZERO, 66, [cor], Desenho.NOITE, 2.5)
		Desenho.talhado(self, str(face), Vector2(0, 3), 28, Desenho.NOITE, 9)
		Desenho.talhado(self, str(face), Vector2(0, 1), 28, Desenho.OSSO, 5)
		draw_set_transform(Vector2.ZERO)
		if giro == 0.0:
			Desenho.talhado(self, texto, Vector2(38, -14), 40, Desenho.OSSO, 6)
			draw_string(fonte, Vector2(38 - largura / 2, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Desenho.OSSO)


## Contorno do dado que cresce e some quando a carta bate na mesa.
class Onda extends Control:
	var cor := Color.WHITE
	var raio := 140.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var movimento := create_tween()
		movimento.tween_method(_crescer, 140.0, 250.0, 0.35).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
		movimento.tween_callback(queue_free)

	func _crescer(novo: float) -> void:
		raio = novo
		queue_redraw()

	func _draw() -> void:
		var pontos := PackedVector2Array()
		for i in 7:
			pontos.append(Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * raio)
		draw_polyline(pontos, cor, 6, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3  # acima das cartas e abaixo das janelas


## Avisos pedidos no mesmo instante aparecem juntos, um embaixo do outro.
## Com "dado", um D20 rola antes de mostrar o texto.
func avisar(texto: String, detalhe: String, cor: Color, dado := 0, espera := 0.0) -> void:
	esperando.append([texto, detalhe, cor, dado, espera])
	if esperando.size() == 1:
		_lancar.call_deferred()


func _lancar() -> void:
	if esperando.is_empty():
		return
	for velho in avisos:
		if is_instance_valid(velho):
			velho.sair()
	avisos = []
	for i in esperando.size():
		var faixa := Faixa.new()
		faixa.texto = esperando[i][0]
		faixa.detalhe = esperando[i][1]
		faixa.cor = esperando[i][2]
		faixa.dado = esperando[i][3]
		faixa.espera = esperando[i][4]
		faixa.position = Vector2(size.x / 2, 285 + (i - (esperando.size() - 1) / 2.0) * LINHA)
		add_child(faixa)
		avisos.append(faixa)
	esperando = []


func bater(centro: Vector2, cor: Color, especial: bool) -> void:
	var onda := Onda.new()
	onda.cor = cor
	onda.position = centro
	add_child(onda)
	if especial:
		var faiscas := _particulas(26, 0.6, cor.lightened(0.25))
		faiscas.position = centro
		faiscas.explosiveness = 1.0
		faiscas.spread = 180
		faiscas.initial_velocity_min = 220
		faiscas.initial_velocity_max = 460
		faiscas.gravity = Vector2(0, 500)
		faiscas.emitting = true


## Papel picado nas quatro cores, por cima da janela de vitória.
func festejar() -> void:
	for cor in 4:
		var papel := _particulas(30, 2.6, Desenho.CORES[cor])
		papel.z_index = 3
		papel.position = Vector2(size.x / 2, -30)
		papel.explosiveness = 0.3
		papel.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		papel.emission_rect_extents = Vector2(size.x / 2, 10)
		papel.direction = Vector2.DOWN
		papel.spread = 25
		papel.initial_velocity_min = 80
		papel.initial_velocity_max = 220
		papel.gravity = Vector2(0, 180)
		papel.emitting = true


func _particulas(quantidade: int, duracao: float, cor: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = quantidade
	p.lifetime = duracao
	p.color = cor
	p.scale_amount_min = 6
	p.scale_amount_max = 13
	p.angle_max = 90
	p.angular_velocity_min = -300
	p.angular_velocity_max = 300
	p.finished.connect(p.queue_free)
	add_child(p)
	return p


## Balança quem foi atingido.
func sacudir(no: Control) -> void:
	no.pivot_offset = no.size / 2 if no.size.y > 0 else no.pivot_offset
	var movimento := no.create_tween()
	for graus in [5, -5, 4, -3, 2, 0]:
		movimento.tween_property(no, "rotation_degrees", float(graus), 0.06)


## Treme a tela toda, bem de leve.
func tremer(tela: Control) -> void:
	var movimento := create_tween()
	for lugar in [Vector2(9, -5), Vector2(-8, 5), Vector2(6, 4), Vector2(-4, -3), Vector2.ZERO]:
		movimento.tween_property(tela, "position", lugar, 0.05)


func limpar() -> void:
	esperando = []
	avisos = []
	for filho in get_children():
		filho.queue_free()

extends Control
## Avisos flutuantes e animações que passam por cima da mesa. Nada aqui recebe toques.

const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const Numeros := preload("res://scripts/numeros.gd")
const LINHA := 112.0  # distância entre avisos que aparecem juntos

var meio := 285.0  # altura dos avisos no meio da mesa
var avisos: Array = []
var esperando: Array = []


## Conta no lugar de cada um o que ele ganhou ou perdeu, com o emblema da barra ou uma carta.
class Saldo extends Control:
	var texto := ""
	var cor := Color.WHITE
	var emblema := -1  # -1 é uma carta
	var espera := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1  # na frente dos avisos
		modulate.a = 0
		var subida := create_tween()
		subida.tween_interval(espera)
		subida.tween_property(self, "modulate:a", 1.0, 0.2)
		subida.parallel().tween_property(self, "position:y", position.y - 14, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		subida.tween_interval(Ritmo.LER)
		subida.tween_property(self, "modulate:a", 0.0, 0.4)
		subida.tween_callback(queue_free)

	func _draw() -> void:
		var largura := Desenho.largura_talhada(texto, 26) + 34
		var area := Rect2(-largura / 2 - 12, -21, largura + 24, 42)
		draw_style_box(Desenho.placa(Color(cor.darkened(0.65), 0.96), 10, cor, 3), area)
		var lugar := Vector2(area.position.x + 25, 0)
		if emblema < 0:
			draw_style_box(Desenho.placa(Desenho.AMEIXA, 4, Desenho.LATAO, 2), Rect2(lugar - Vector2(8, 12), Vector2(17, 24)))
		else:
			Desenho.emblema(self, emblema, lugar, 11, cor.lightened(0.35))
		Desenho.talhado(self, texto, Vector2(15, 0), 26, Desenho.OSSO, 5)


## O D20 pequeno que recupera a energia, ao lado de quem começa a vez.
class Dadinho extends Control:
	var dado := 1
	var face := 20
	var giro := TAU
	var trocou := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1
		modulate.a = 0
		var movimento := create_tween()
		movimento.tween_property(self, "modulate:a", 1.0, 0.15)
		movimento.parallel().tween_method(_rolar, 0.0, 1.0, Ritmo.ROLAR_VEZ).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		movimento.tween_property(self, "scale", Vector2.ONE, 0.35).from(Vector2(1.3, 1.3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		movimento.tween_interval(0.8)
		movimento.tween_property(self, "modulate:a", 0.0, Ritmo.SAIR)
		movimento.tween_callback(queue_free)

	func _rolar(quanto: float) -> void:
		if quanto >= 1.0:
			face = dado
		elif Time.get_ticks_msec() - trocou > 70:
			face = randi_range(1, 20)
			trocou = Time.get_ticks_msec()
		giro = (1.0 - quanto) * TAU
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, giro)
		Desenho.dado(self, Vector2.ZERO, 34, [Desenho.CORES[1].lightened(0.1)], Desenho.NOITE, 2.0)
		Desenho.talhado(self, str(face), Vector2.ZERO, 17, Desenho.NOITE, 7)
		Desenho.talhado(self, str(face), Vector2.ZERO, 17, Desenho.OSSO, 3.5)


## Faixa com uma palavra grande e uma frase pequena embaixo.
class Faixa extends Control:
	signal virou  # o dado parou e mostrou o que aconteceu

	var texto := ""
	var detalhe := ""
	var cor := Color.WHITE
	var cor_final := Color.WHITE  # a cor depois do resultado: muda no Sucesso e na Falha
	var mostrou := false  # antes disso, nada na faixa conta o resultado
	var abertura := 0.0  # a faixa do dado abre junto com o resultado
	var clarao := 0.0  # pisca e pulsa quando o dado se transforma
	var movimento: Tween = null
	var dado := 0  # resultado do D20, ou 0 quando o aviso não tem dado
	var face := 20  # número que aparece no dado enquanto ele rola
	var trocou := 0
	var giro := 1.0  # chega a 0 quando o dado para
	var espera := 0.0  # segundos antes de aparecer

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0
		scale = Vector2(0.75, 0.75)
		movimento = create_tween()
		movimento.tween_interval(espera)
		movimento.tween_property(self, "scale", Vector2.ONE, Ritmo.ENTRAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 1.0, Ritmo.ENTRAR)
		if dado > 0:
			movimento.tween_method(_rolar, 0.0, 1.0, Ritmo.DADO).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			if _especial():
				movimento.tween_interval(Ritmo.VIRADA)
			movimento.tween_callback(_virar)
		movimento.tween_interval(Ritmo.LER if dado == 0 else Ritmo.LER_DADO)
		movimento.tween_property(self, "position:y", position.y - 20, Ritmo.SAIR).set_trans(Tween.TRANS_SINE)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, Ritmo.SAIR)
		movimento.tween_callback(queue_free)

	## Sai depressa, para dar lugar a um aviso mais novo.
	func sair() -> void:
		movimento.kill()
		movimento = create_tween()
		movimento.tween_property(self, "modulate:a", 0.0, 0.15)
		movimento.tween_callback(queue_free)

	func _especial() -> bool:
		return dado in [Numeros.SUCESSO, Numeros.FALHA]

	## O número já apareceu: o dado especial se transforma no lugar, e a faixa abre.
	func _virar() -> void:
		mostrou = true
		cor = cor_final
		var virada := create_tween().set_parallel()
		virada.tween_property(self, "abertura", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.3 if _especial() else 0.0)
		if _especial():
			virada.tween_property(self, "clarao", 0.0, 0.7).from(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		virada.tween_method(func(_t): queue_redraw(), 0.0, 1.0, 0.75)
		virou.emit()

	func _rolar(quanto: float) -> void:
		if quanto >= 1.0:
			face = dado
		elif Time.get_ticks_msec() - trocou > 70:  # devagar o bastante para ler os números passando
			face = randi_range(1, 20)
			trocou = Time.get_ticks_msec()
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

	## O D20 rola à esquerda. A faixa com a conta e o resultado só abre quando ele para.
	func _desenhar_dado(fonte: Font, largura: float) -> void:
		var x := lerpf(84.0, maxf(Desenho.largura_talhada(texto, 40), largura) / 2 + 84, abertura)
		if abertura > 0:
			var area := PackedVector2Array([Vector2(-x + 20, -52), Vector2(x - 26, -52), Vector2(x, 0),
				Vector2(x - 26, 52), Vector2(-x + 20, 52)])
			draw_colored_polygon(area, Color(cor.darkened(0.7), 0.94 * abertura))
			area.append(area[0])
			draw_polyline(area, Color(cor, abertura), 5, true)
		# Fechada, o dado fica no meio; ao abrir, ele vai para a ponta esquerda.
		var centro := Vector2(lerpf(0.0, -x + 22, abertura), 0)
		var falhou := mostrou and dado == Numeros.FALHA
		if falhou:
			centro.x += sin(clarao * 40.0) * 9.0 * clarao
		draw_set_transform(centro, giro, Vector2.ONE * (1.0 + 0.35 * clarao))
		Desenho.dado(self, Vector2.ZERO, 66, [cor], Desenho.NOITE, 2.5)
		if falhou:  # rachado
			draw_polyline(PackedVector2Array([Vector2(-20, -58), Vector2(-30, -34), Vector2(-14, -22), Vector2(-34, 4), Vector2(-22, 22), Vector2(-36, 44)]), Desenho.NOITE, 4)
			draw_polyline(PackedVector2Array([Vector2(52, -22), Vector2(32, -8), Vector2(42, 10), Vector2(24, 30)]), Desenho.NOITE, 3)
		if clarao > 0:
			var luz := PackedVector2Array()
			for i in 6:
				luz.append(Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * 67)
			draw_colored_polygon(luz, Color(Color.WHITE, clarao * 0.85))
		Desenho.talhado(self, str(face), Vector2(0, 3), 28, Desenho.NOITE, 9)
		Desenho.talhado(self, str(face), Vector2(0, 1), 28, Desenho.OSSO, 5)
		draw_set_transform(Vector2.ZERO)
		if mostrou:
			Desenho.talhado(self, texto, Vector2(38, -14), 40, Color(Desenho.OSSO, abertura), 6)
			draw_string(fonte, Vector2(38 - largura / 2, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Desenho.OSSO, abertura))


## Contorno do dado que cresce e some quando a carta bate na mesa.
class Onda extends Control:
	var cor := Color.WHITE
	var raio := 140.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var movimento := create_tween()
		movimento.tween_method(_crescer, 140.0, 250.0, 0.6).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, 0.6)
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
## Com "dado", um D20 rola na cor da carta antes de mostrar o texto e a cor final.
func avisar(texto: String, detalhe: String, cor: Color, dado := 0, espera := 0.0, cor_final := cor) -> void:
	esperando.append([texto, detalhe, cor, dado, espera, cor_final])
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
		faixa.cor_final = esperando[i][5]
		faixa.position = Vector2(size.x / 2, meio + (i - (esperando.size() - 1) / 2.0) * LINHA)
		if faixa.dado == Numeros.SUCESSO:
			faixa.virou.connect(_faiscas.bind(faixa.position, Desenho.LUZ))
		elif faixa.dado == Numeros.FALHA:
			faixa.virou.connect(_cacos.bind(faixa.position))
		add_child(faixa)
		avisos.append(faixa)
	esperando = []


func bater(centro: Vector2, cor: Color, especial: bool) -> void:
	var onda := Onda.new()
	onda.cor = cor
	onda.position = centro
	add_child(onda)
	if especial:
		_faiscas(centro, cor.lightened(0.25))


func _faiscas(centro: Vector2, cor: Color) -> void:
	var faiscas := _particulas(26, 0.8, cor)
	faiscas.position = centro
	faiscas.explosiveness = 1.0
	faiscas.spread = 180
	faiscas.initial_velocity_min = 200
	faiscas.initial_velocity_max = 420
	faiscas.gravity = Vector2(0, 400)
	faiscas.emitting = true


func rolar_vez(numero: int, lugar: Vector2) -> void:
	var dadinho := Dadinho.new()
	dadinho.dado = numero
	dadinho.position = lugar
	add_child(dadinho)


## Pedaços do dado rachado, que caem.
func _cacos(centro: Vector2) -> void:
	var cacos := _particulas(18, 0.9, Desenho.ESTANHO)
	cacos.position = centro
	cacos.explosiveness = 1.0
	cacos.direction = Vector2.UP
	cacos.spread = 80
	cacos.initial_velocity_min = 90
	cacos.initial_velocity_max = 260
	cacos.gravity = Vector2(0, 900)
	cacos.emitting = true


func contar(texto: String, cor: Color, emblema: int, lugar: Vector2, espera: float) -> void:
	var saldo := Saldo.new()
	saldo.texto = texto
	saldo.cor = cor
	saldo.emblema = emblema
	saldo.espera = espera
	saldo.position = lugar
	add_child(saldo)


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
func sacudir(no: Control, espera := 0.0) -> void:
	no.pivot_offset = no.size / 2 if no.size.y > 0 else no.pivot_offset
	var movimento := no.create_tween()
	movimento.tween_interval(espera)
	for graus in [5, -5, 4, -3, 2, 0]:
		movimento.tween_property(no, "rotation_degrees", float(graus), 0.09).set_trans(Tween.TRANS_SINE)


## Treme a tela toda, bem de leve.
func tremer(tela: Control, espera := 0.0) -> void:
	var movimento := create_tween()
	movimento.tween_interval(espera)
	for lugar in [Vector2(9, -5), Vector2(-8, 5), Vector2(6, 4), Vector2(-4, -3), Vector2.ZERO]:
		movimento.tween_property(tela, "position", lugar, 0.07)


func limpar() -> void:
	esperando = []
	avisos = []
	for filho in get_children():
		filho.queue_free()

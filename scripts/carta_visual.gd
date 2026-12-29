extends Button
## Desenha uma carta. Tudo é feito em código, sem imagens.

const Carta := preload("res://scripts/carta.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const TAMANHO := Vector2(112, 160)
const CORTE := 14

var carta: Carta
var virada := false
var sombra := 0.0  # 0 é acesa; perto de 1 é quase apagada
var pilha := 0  # cartas que aparecem embaixo desta
var destaque := false  # contorno aceso: esta carta pode ser usada
var com_efeito := false  # brilho azul: há energia para usar o efeito dela agora


## O brilho azul: pulsa devagar, com duas luzes correndo em volta. Só ele é redesenhado, e não a carta.
class Brilho extends Control:
	const PEDACOS := 72
	var caminho := PackedVector2Array()
	var andado := PackedFloat32Array()  # de 0 a 1, quanto da volta já passou em cada ponto

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		var a := Rect2(Vector2.ZERO, TAMANHO).grow(6)
		var c := CORTE + 3.0
		var cantos := [Vector2(a.position.x + c, a.position.y), Vector2(a.end.x - c, a.position.y), Vector2(a.end.x, a.position.y + c), Vector2(a.end.x, a.end.y - c),
			Vector2(a.end.x - c, a.end.y), Vector2(a.position.x + c, a.end.y), Vector2(a.position.x, a.end.y - c), Vector2(a.position.x, a.position.y + c)]
		var curva := Curve2D.new()
		for canto in cantos + [cantos[0]]:
			curva.add_point(canto)
		for i in PEDACOS + 1:
			andado.append(float(i) / PEDACOS)
			caminho.append(curva.sample_baked(curva.get_baked_length() * i / PEDACOS))

	func _process(_tempo: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	## O relógio é o mesmo para todas as cartas, para a luz não pular quando a mão muda.
	func _draw() -> void:
		var agora := Time.get_ticks_msec() / 1000.0
		var pulso := 0.5 + 0.5 * sin(agora * TAU / Ritmo.PULSO)
		var area := Rect2(Vector2.ZERO, TAMANHO)
		for i in 5:  # mais forte perto da carta
			var forca := (0.17 + i * 0.07) * lerpf(0.65, 1.15, pulso)
			draw_style_box(Desenho.placa(Color(Desenho.MANA, forca), CORTE + 8 - i), area.grow(lerpf(15, 20, pulso) - i * 2.8))
		draw_style_box(Desenho.placa(Desenho.MANA, CORTE + 1), area.grow(5))
		var largas := PackedColorArray()
		var finas := PackedColorArray()
		for ponto in andado:
			var atras := fposmod(agora / Ritmo.VOLTA - ponto, 0.5) * 2  # 0 é a ponta da luz; depois vem a cauda
			var luz := pow(1.0 - atras, 4)
			largas.append(Color(Desenho.MANA.lightened(0.4), luz * 0.55))
			finas.append(Color(Color.WHITE, luz))
		draw_polyline_colors(caminho, largas, 13)
		draw_polyline_colors(caminho, finas, 4.5, true)


func _ready() -> void:
	if com_efeito:
		add_child(Brilho.new())


func configurar(nova_carta: Carta, esta_virada := false, nova_sombra := 0.0) -> void:
	carta = nova_carta
	virada = esta_virada
	sombra = nova_sombra
	custom_minimum_size = TAMANHO
	size = TAMANHO
	pivot_offset = TAMANHO / 2
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, TAMANHO)
	for i in range(pilha, 0, -1):
		_placa(Rect2(Vector2(-4, 4) * i, TAMANHO), Desenho.NOITE, CORTE)
		_placa(Rect2(Vector2(-4, 4) * i, TAMANHO).grow(-2), Desenho.LATAO.darkened(0.35), CORTE - 1)
	if pilha == 0:
		_placa(Rect2(Vector2(0, 5), TAMANHO), Color(0, 0, 0, 0.35), CORTE)
	if has_focus(true):
		_placa(area.grow(6), Color.WHITE, CORTE + 3)
		_placa(area.grow(2), Desenho.NOITE, CORTE + 1)
	elif destaque and not com_efeito:
		_placa(area.grow(3), Desenho.LUZ, CORTE + 1)
	_placa(area, Desenho.LATAO if virada else Desenho.OSSO, CORTE)
	if virada:
		_verso(area.grow(-4))
	else:
		_frente(area.grow(-5))
	if sombra > 0:
		_placa(area, Color(Desenho.NOITE, sombra), CORTE)


func _verso(area: Rect2) -> void:
	_placa(area, Desenho.AMEIXA, CORTE - 3)
	var centro := TAMANHO / 2
	# Riscos que saem do dado até a borda, como uma pedra lapidada.
	for ponta in [Vector2(10, 18), Vector2(102, 18), Vector2(10, 142), Vector2(102, 142), Vector2(56, 8), Vector2(56, 152)]:
		draw_line(centro, ponta, Desenho.LATAO.darkened(0.45), 2, true)
	Desenho.dado(self, centro, 42, [Desenho.AMEIXA.lightened(0.1)], Desenho.LATAO, 2.5)


func _frente(area: Rect2) -> void:
	var cor: Color = Desenho.CORES[carta.cor]
	var funda: Color = Desenho.FUNDAS[carta.cor]
	var centro := Vector2(62, 88)
	_placa(area, cor, CORTE - 3)
	_textura(cor.darkened(0.16))
	if carta.eh_coringa():
		Desenho.emblema(self, 4, centro, 44, Desenho.OSSO)
	else:
		Desenho.dado(self, centro, 44, [funda], cor.darkened(0.25), 1.5)
	# Etiqueta do canto: é o que se vê quando as cartas ficam juntas.
	_placa(Rect2(5, 5, 34, 66), funda, CORTE - 3)
	if carta.tipo == Carta.Tipo.CORINGA:
		_simbolo(Vector2(22, 38), 28, 3.4)
	else:
		_simbolo(Vector2(22, 24), 21, 3.4)
		Desenho.emblema(self, carta.cor, Vector2(22, 53), 11, Desenho.OSSO)
	if carta.tipo == Carta.Tipo.MAIS_QUATRO:
		Desenho.talhado(self, "+4", centro, 42, Desenho.NOITE, 15)
	if carta.tipo != Carta.Tipo.CORINGA:
		_simbolo(centro, 42 if carta.tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO] else 48, 7.5)


## Número ou símbolo da carta, no tamanho pedido.
func _simbolo(c: Vector2, altura: float, grossura: float) -> void:
	var h := altura / 2
	match carta.tipo:
		Carta.Tipo.NUMERO:
			Desenho.talhado(self, str(carta.numero), c, altura, Desenho.OSSO, grossura)
			# Traço embaixo do 6 e do 9, para não confundir.
			if carta.numero in [6, 9] and altura > 30:
				draw_line(c + Vector2(-13, h + 9), c + Vector2(13, h + 9), Desenho.OSSO, 4, true)
		Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO:
			var texto := "+2" if carta.tipo == Carta.Tipo.MAIS_DOIS else "+4"
			var cabe := altura if altura > 30 else 17.0
			Desenho.talhado(self, texto, c, cabe, Desenho.OSSO, grossura if altura > 30 else 3.0)
		Carta.Tipo.BLOQUEIO:
			# Escudo atravessado por um corte.
			Desenho.poligono(self, PackedVector2Array([c + Vector2(-0.85, -0.85) * h, c + Vector2(0, -1.05) * h, c + Vector2(0.85, -0.85) * h,
				c + Vector2(0.8, 0.2) * h, c + Vector2(0, 1.05) * h, c + Vector2(-0.8, 0.2) * h]), Desenho.OSSO)
			draw_line(c + Vector2(-0.62, 0.45) * h, c + Vector2(0.62, -0.55) * h, Desenho.FUNDAS[carta.cor], grossura, true)
		Carta.Tipo.INVERTER:
			_seta(c + Vector2(-0.42, 0) * h, h, -1, grossura)
			_seta(c + Vector2(0.42, 0) * h, h, 1, grossura)
		_:
			Desenho.emblema(self, 4, c, h + 1, Desenho.OSSO)


func _seta(c: Vector2, h: float, lado: int, grossura: float) -> void:
	draw_line(c - Vector2(0, h * lado), c + Vector2(0, h * 0.4 * lado), Desenho.OSSO, grossura * 0.9, true)
	Desenho.poligono(self, PackedVector2Array([c + Vector2(0, h * lado), c + Vector2(h * 0.4, h * 0.25 * lado), c + Vector2(-h * 0.4, h * 0.25 * lado)]), Desenho.OSSO)


## Cada cor tem um relevo: labaredas, ondas, nervuras ou raios.
func _textura(cor: Color) -> void:
	match carta.cor:
		0:
			for i in 5:
				var x := 16.0 + i * 20
				var topo := 112.0 - (i % 2) * 34 - i * 8
				Desenho.poligono(self, PackedVector2Array([Vector2(x - 9, 152), Vector2(x + 3, topo), Vector2(x + 9, 152)]), cor)
		1:
			for i in 5:
				draw_arc(Vector2(106, 10), 24.0 + i * 16, PI / 2, PI, 24, cor, 4, true)
		2:
			draw_line(Vector2(62, 10), Vector2(62, 152), cor, 4, true)
			for i in 5:
				var y := 46.0 + i * 25
				draw_line(Vector2(62, y), Vector2(104, y - 28), cor, 3, true)
				draw_line(Vector2(62, y), Vector2(20, y - 28), cor, 3, true)
		3:
			for i in 4:
				var x := 46.0 + i * 17
				draw_polyline(PackedVector2Array([Vector2(x, 8), Vector2(x - 14, 60), Vector2(x + 2, 60), Vector2(x - 26, 150)]), cor, 4, true)


func _placa(area: Rect2, cor: Color, corte: int) -> void:
	draw_style_box(Desenho.placa(cor, corte), area)

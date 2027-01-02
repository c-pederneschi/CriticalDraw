extends Button
## Desenha uma carta. Tudo é feito em código, sem imagens.

const Carta := preload("res://scripts/carta.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Brilho := preload("res://scripts/brilho.gd")
const Retratos := preload("res://scripts/retratos.gd")
const TAMANHO := Vector2(112, 160)
const CORTE := 14
# O contorno da carta, um pouco para dentro da borda lisa.
const CONTORNO := [Vector2(14, 1), Vector2(98, 1), Vector2(111, 14), Vector2(111, 146), Vector2(98, 159), Vector2(14, 159), Vector2(1, 146), Vector2(1, 14)]
const COM_SINAL := {Carta.Tipo.MAIS_DOIS: "+2", Carta.Tipo.MAIS_QUATRO: "+4", Carta.Tipo.MENOS_DOIS: "-2", Carta.Tipo.MENOS_QUATRO: "-4"}

var carta: Carta
var virada := false
var sombra := 0.0  # 0 é acesa; perto de 1 é quase apagada
var pilha := 0  # cartas que aparecem embaixo desta
var destaque := false  # contorno aceso: esta carta pode ser usada
var molde := false  # é o modelo que Retratos pinta na folha
var com_efeito := false  # brilho azul: há energia para usar o efeito dela agora
var so_mana := false  # brilho azul apagado: a energia paga o efeito, mas a carta não serve agora
var com_combo := false  # brilho roxo: ela forma um combo com outra carta da mão


func _ready() -> void:
	if not molde:
		add_to_group("cartas")  # Retratos avisa quando a folha muda
	if com_combo:
		add_child(Brilho.new(Desenho.ROXO))
	elif com_efeito:
		add_child(Brilho.new())
	elif so_mana:
		add_child(Brilho.new(Desenho.MANA, true))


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
	if molde:
		draw_rect(area.grow(2), Desenho.LATAO if virada else Desenho.OSSO)
		_pintar(area)
		return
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
	if Retratos.folha != null:
		_copiar()
	else:
		_pintar(area)
	if sombra > 0:
		_placa(area, Color(Desenho.NOITE, sombra), CORTE)


func _pintar(area: Rect2) -> void:
	if virada:
		_verso(area.grow(-4))
	else:
		_frente(area.grow(-5))


## Copia a carta pronta da folha, em um desenho só.
func _copiar() -> void:
	var qual := _lugar_na_folha()
	var canto := Vector2(qual % Retratos.COLUNAS, qual / Retratos.COLUNAS) * Retratos.CASA + Vector2(2, 2)
	var pedacos := PackedVector2Array()
	for ponto in CONTORNO:
		pedacos.append((canto + ponto) / Retratos.medida)
	draw_colored_polygon(PackedVector2Array(CONTORNO), Color.WHITE, pedacos, Retratos.folha)


func _lugar_na_folha() -> int:
	if virada:
		return Retratos.TOTAL - 1
	match carta.tipo:
		Carta.Tipo.CORINGA: return 52
		Carta.Tipo.MAIS_QUATRO: return 53
		Carta.Tipo.MENOS_DOIS: return 54 + carta.cor
		Carta.Tipo.MENOS_QUATRO: return 58
		Carta.Tipo.MAIS_DOIS: return carta.cor * 13 + 10
		Carta.Tipo.BLOQUEIO: return carta.cor * 13 + 11
		Carta.Tipo.INVERTER: return carta.cor * 13 + 12
	return carta.cor * 13 + carta.numero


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
	if carta.tipo == Carta.Tipo.MENOS_QUATRO:
		# Dado escuro: não se confunde com o +4, e o sinal de menos aparece bem.
		var apagadas := [0, 1, 1, 1, 2, 2, 2, 3, 3, 0].map(func(c): return Desenho.CORES[c].darkened(0.62))
		Desenho.dado(self, centro, 44, apagadas, Desenho.ESTANHO, 1.0)
	elif carta.eh_coringa():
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
		_simbolo(centro, 42 if COM_SINAL.has(carta.tipo) else 48, 7.5)


## Número ou símbolo da carta, no tamanho pedido.
func _simbolo(c: Vector2, altura: float, grossura: float) -> void:
	var h := altura / 2
	match carta.tipo:
		Carta.Tipo.NUMERO:
			Desenho.talhado(self, str(carta.numero), c, altura, Desenho.OSSO, grossura)
			# Traço embaixo do 6 e do 9, para não confundir.
			if carta.numero in [6, 9] and altura > 30:
				draw_line(c + Vector2(-13, h + 9), c + Vector2(13, h + 9), Desenho.OSSO, 4, true)
		Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO, Carta.Tipo.MENOS_DOIS, Carta.Tipo.MENOS_QUATRO:
			var cabe := altura if altura > 30 else 17.0
			Desenho.talhado(self, COM_SINAL[carta.tipo], c, cabe, Desenho.OSSO, grossura if altura > 30 else 3.0)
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

extends Control
## Os quadros dos jogadores na partida: o símbolo de cartas com o número à esquerda, e ao lado o nome, com as barras embaixo.
## Com um adversário, o quadro fica em cima, no meio. Com vários, fica uma lista na direita com quem jogou por último,
## quem joga agora e o próximo; o botão "Ver todos" mostra a lista inteira. A tela de mesa tem espaço e mostra todos.

const Tela := preload("res://scripts/main.gd")
const Regras := preload("res://scripts/regras.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Pecas := preload("res://scripts/pecas.gd")
const Barras := preload("res://scripts/barras.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const LARGURA := 250.0
const LARGURA_SOZINHO := 330.0
const LARGURA_LINHA := 440.0  # na lista inteira
const ALTO_LINHA := 44.0
const TOPO := 92.0  # da lista: embaixo do "Desistir"
const ALTO_BOTAO := 48.0
const LINHAS_POR_COLUNA := 11
const TOQUE_CURTO := 300  # milésimos: um toque deixa a lista aberta; segurar mostra só enquanto segura
const PASSAR := 0.35  # os quadros sobem na lista quando a vez passa

var tela: Tela
var linha := Control.new()  # os quadros à vista, na ordem de "a_vista"
var toque := Control.new()  # segurar em cima dos quadros também abre a lista inteira
var botao := Button.new()
var painel := Panel.new()  # a lista inteira
var aberta := false
var anterior := -1  # quem jogou por último
var a_vista := []
var lugares := {}  # jogador -> Rect2 do quadro dele: na lista inteira, se ela estiver à vista
var _todos := {}  # jogador -> quadro dele na lista inteira
var _antes := {}  # [jogador, na lista inteira] -> onde o quadro dele estava
var _apertou_em := 0
var _estava_aberta := false


func _init(dona: Tela) -> void:
	tela = dona
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for no in [linha, toque, botao, painel]:
		add_child(no)
	Pecas.estilizar(botao, "")
	botao.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	botao.add_theme_font_size_override("font_size", 20)
	botao.button_down.connect(_apertar)
	botao.button_up.connect(_soltar)
	toque.gui_input.connect(_tocar.bind(false))
	painel.gui_input.connect(_tocar.bind(true))
	painel.add_theme_stylebox_override("panel", Desenho.placa(Desenho.PEDRA_ESCURA, 16, Desenho.LATAO, 3))
	painel.z_index = 2  # acima de uma carta que levanta
	limpar()


func limpar() -> void:
	aberta = false
	anterior = -1
	a_vista = []
	lugares = {}
	_antes = {}
	_tirar_quadros()
	visible = false


func _tirar_quadros() -> void:
	for pai in [linha, painel]:
		for quadro in pai.get_children():
			pai.remove_child(quadro)
			quadro.queue_free()
	_todos = {}


# --- Quem aparece, e onde ---

## Nas ondas, sempre: lá os bots chegam e saem, e os quadros não podem ficar trocando de lugar.
func em_lista() -> bool:
	return tela.regras != null and not tela.sou_mesa() and (tela.regras.tem_ondas() or tela.nesta_linha().size() > 1)


## A lista inteira está à vista: a pessoa abriu, ou os dados da ordem estão rolando para todos.
func mostra_todos() -> bool:
	return em_lista() and (aberta or _na_ordem())


func _na_ordem() -> bool:
	return tela.regras.falta_ordem or tela.avisos.eventos.any(func(e): return e[0] == "ordem")


## Chamada antes de desenhar: a carta jogada já sai do lugar novo de quem jogou.
func arrumar() -> void:
	var vez_antes := tela.vez_mostrada
	if vez_antes >= 0 and vez_antes != tela.regras.vez:
		anterior = vez_antes
	a_vista = _quem_aparece()
	lugares = {}
	for i in a_vista.size():
		lugares[a_vista[i]] = _lugar(i)
	if mostra_todos():
		var gente := _gente()
		for i in gente.size():
			lugares[gente[i]] = Rect2(_lugar_do_painel().position + _lugar_na_lista(i).position, _lugar_na_lista(i).size)


func _gente() -> Array:
	return [tela.HUMANO] + tela.nesta_linha()


func _quem_aparece() -> Array:
	if not em_lista():
		return tela.nesta_linha()
	var regras := tela.regras
	var depois := regras.proximo()
	var antes := anterior
	if antes == regras.vez or antes < 0 or antes >= regras.maos.size() or not regras.vivo(antes):
		antes = _antes_da_vez()
	var quem := []
	for jogador in [antes, regras.vez, depois]:
		if not quem.has(jogador) and regras.vivo(jogador) and not (jogador == antes and antes == depois and quem.is_empty()):
			quem.append(jogador)
	# Alguém de fora da lista levou ou respondeu um efeito: aparece também, até a cena acabar.
	var citados := tela.avisos.eventos.map(func(e): return e[1])
	if not regras.pendente.is_empty():
		citados.push_front(regras.pendente.respondendo)
	for jogador in citados:
		if jogador != tela.HUMANO and not quem.has(jogador) and tela.nesta_linha().has(jogador):
			quem.append(jogador)
			break
	return quem


## Quem está atrás na roda. No começo da partida, ninguém jogou ainda.
func _antes_da_vez() -> int:
	var roda := tela.regras.roda()
	var eu := roda.find(tela.regras.vez)
	for passo in range(1, roda.size()):
		var jogador: int = roda[posmod(eu - passo * tela.regras.sentido, roda.size())]
		if tela.regras.vivo(jogador):
			return jogador
	return tela.regras.vez


func _alto() -> float:
	return 76.0 if tela.regras.tem_vida() else 58.0


func _lugar(i: int) -> Rect2:
	var quantos := a_vista.size()
	if em_lista():
		var y := TOPO + i * (_alto() + 6)
		if i >= 3:  # o quadro a mais fica embaixo do botão
			y += ALTO_BOTAO + 6
		return Rect2(_esquerda(), y, LARGURA, _alto())
	if not tela.sou_mesa():
		return Rect2((size.x - LARGURA_SOZINHO) / 2, 14, LARGURA_SOZINHO, 104 if tela.regras.tem_vida() else 76)
	# A mesa: até 8, quatro em cada fileira; com mais, três fileiras.
	var fileiras := ceili(quantos / 4.0) if quantos <= 8 else 3
	var cabem := ceili(float(quantos) / fileiras)
	var nesta := mini(cabem, quantos - i / cabem * cabem)
	var largura := minf(LARGURA + 20, floorf((size.x - tela._margem() * 2 - 12 * (cabem - 1)) / cabem))
	var x := size.x / 2 + (i % cabem - nesta / 2.0) * (largura + 12) + 6
	var alto := _alto() if fileiras < 3 else _alto() - 4
	return Rect2(x, 14 + i / cabem * (alto + 8), largura, alto)


func _esquerda() -> float:
	return size.x - tela._margem() - LARGURA


func _colunas() -> int:
	return 1 if _gente().size() <= LINHAS_POR_COLUNA else 2


func _linhas() -> int:
	return ceili(float(_gente().size()) / _colunas())


func _alto_da_linha() -> float:
	return minf(ALTO_LINHA, floorf((size.y - TOPO - 40) / _linhas()) - 4)


func _lugar_do_painel() -> Rect2:
	var tamanho := Vector2(_colunas() * (LARGURA_LINHA + 6) + 14, _linhas() * (_alto_da_linha() + 4) + 16)
	return Rect2(Vector2(size.x - tela._margem() - tamanho.x, TOPO), tamanho)


func _lugar_na_lista(i: int) -> Rect2:
	return Rect2(10 + i / _linhas() * (LARGURA_LINHA + 6), 10 + i % _linhas() * (_alto_da_linha() + 4), LARGURA_LINHA, _alto_da_linha())


## Onde está um jogador na tela. Quem não está à vista fica no botão que mostra todos.
func lugar_de(jogador: int) -> Rect2:
	return lugares.get(jogador, botao.get_rect())


## De onde sai a carta jogada: ao lado do quadro, para não cobrir as barras.
func saida_da_carta(jogador: int) -> Vector2:
	var lugar := lugar_de(jogador)
	return Vector2(lugar.position.x - 50, lugar.get_center().y) if em_lista() else Vector2(lugar.get_center().x, lugar.end.y + 74)


func lugar_do_saldo(jogador: int) -> Vector2:
	var lugar := lugar_de(jogador)
	return Vector2(lugar.position.x - 44, lugar.get_center().y) if em_lista() else Vector2(lugar.get_center().x, lugar.end.y + 50)


func raio_do_dado(jogador: int) -> float:
	return minf(34, (_alto_da_linha() + 4) / 2) if mostra_todos() and jogador != tela.HUMANO else 34.0


## O quadro para tremer, ou null se ele não está à vista.
func quadro_de(jogador: int) -> Control:
	if painel.visible and _todos.has(jogador):
		return _todos[jogador]
	var qual := a_vista.find(jogador)
	return linha.get_child(qual) if qual >= 0 and qual < linha.get_child_count() else null


# --- Desenho ---

func mostrar(mudou_vez: bool) -> void:
	_tirar_quadros()
	visible = true
	var lista := em_lista()
	painel.visible = mostra_todos()
	linha.visible = not painel.visible
	botao.visible = lista and not _na_ordem()
	toque.visible = botao.visible
	if lista:
		var em_cima := mini(a_vista.size(), 3)
		botao.text = Idiomas.texto("VER_TODOS", {"total": _gente().size()})
		botao.position = Vector2(_esquerda(), TOPO + em_cima * (_alto() + 6))
		botao.size = Vector2(LARGURA, ALTO_BOTAO)
		toque.position = Vector2(_esquerda(), TOPO)
		toque.size = Vector2(LARGURA, em_cima * (_alto() + 6))
		painel.position = _lugar_do_painel().position
		painel.size = _lugar_do_painel().size
		var gente := _gente()
		for i in gente.size():
			var quadro := _criar_quadro(gente[i], _lugar_na_lista(i), true, painel.visible)
			_todos[gente[i]] = quadro
			_deslizar(quadro, [gente[i], true], painel.visible)
	else:
		aberta = false
	for i in a_vista.size():
		var jogador: int = a_vista[i]
		var quadro := _criar_quadro(jogador, _lugar(i), false, not painel.visible)
		_deslizar(quadro, [jogador, false], mudou_vez)
		if mudou_vez and jogador == tela.regras.vez:
			tela._pulsar(quadro)


## Quem já estava na tela sai do lugar antigo. Quem acabou de entrar na lista vem de onde está o botão.
func _deslizar(quadro: Control, chave: Array, anda: bool) -> void:
	var de: Vector2 = _antes.get(chave, quadro.position if quadro.get_parent() == painel or _antes.is_empty() or not em_lista() else botao.position)
	_antes[chave] = quadro.position
	if anda and de != quadro.position:
		quadro.create_tween().tween_property(quadro, "position", quadro.position, Ritmo.TROCAR if _na_ordem() else PASSAR).from(de).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## "compacto": tudo em uma linha só, para a lista inteira. Com "voam", é daqui que saem os cristais.
func _criar_quadro(jogador: int, lugar: Rect2, compacto: bool, voam: bool) -> PanelContainer:
	var regras := tela.regras
	var quantidade: int = regras.maos[jogador].size()
	var da_vez: bool = regras.vez == jogador and regras.vencedor < 0 and not regras.falta_ordem
	var amigo: bool = jogador != tela.HUMANO and regras.amigos(tela.HUMANO, jogador)  # o quadro dele é verde
	var critical := regras.tem_vida()
	var vivo := regras.vivo(jogador)
	var grande := lugar.size.x >= LARGURA_SOZINHO and not compacto
	var quadro := PanelContainer.new()
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE if not amigo else Desenho.FUNDAS[2], 14 if not compacto else 10, tela._borda(quantidade, da_vez) if da_vez or not amigo else Desenho.CORES[2], 4 if da_vez or quantidade == 1 else 3, 12, 4))
	quadro.position = lugar.position
	quadro.size = lugar.size
	quadro.pivot_offset = lugar.size / 2
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 10)
	quadro.add_child(lados)
	var letra := 44 if grande else (22 if compacto else 34)
	if vivo:
		lados.add_child(criar_cartas(str(quantidade), letra, Desenho.CORES[0].lightened(0.35) if quantidade == 1 and regras.zerar_vence() else Desenho.OSSO))
	var nome := Label.new()
	nome.text = regras.nomes[jogador] if vivo else Idiomas.texto("MAO_FORA", {"jogador": regras.nomes[jogador]})
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var largura := lugar.size.x - 34 - (largura_das_cartas(letra) if vivo else 0.0)
	if compacto and critical:
		largura = 150
		nome.size_flags_horizontal = Control.SIZE_FILL
		nome.custom_minimum_size.x = largura
	nome.custom_minimum_size.y = 26 if critical and not compacto and not grande else 0
	tela.caber(nome, 28 if grande else 20 if critical or compacto else 24, largura)
	if da_vez:
		nome.add_theme_color_override("font_color", Desenho.LUZ)
	var barras: Barras = null
	if critical:
		barras = Barras.new(38.0 if grande else (26.0 if compacto else 33.0))
		barras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barras.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if compacto:
		lados.add_child(nome)
		if critical:
			lados.add_child(barras)
	else:
		var coluna := VBoxContainer.new()
		coluna.alignment = BoxContainer.ALIGNMENT_CENTER
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coluna.add_theme_constant_override("separation", 3)
		lados.add_child(coluna)
		coluna.add_child(nome)
		if critical:
			coluna.add_child(barras)
	(painel if compacto else linha).add_child(quadro)
	if critical:
		tela._encher(barras, jogador, voam and jogador != tela.HUMANO)
	_apagar(quadro, jogador)
	return quadro


## Só na primeira vez o quadro de quem morreu espera o dado parar. Depois, ele não volta a acender.
func _apagar(quadro: Control, jogador: int) -> void:
	if tela.regras.vivo(jogador):
		tela.apagados.erase(jogador)
	elif tela.apagados.has(jogador):
		quadro.modulate.a = 0.45
	else:
		var apagar := quadro.create_tween()
		apagar.tween_interval(tela.avisos.espera_do_dado() + tela.avisos.tempo_do_golpe(jogador))
		apagar.tween_property(quadro, "modulate:a", 0.45, 0.01)
		apagar.tween_callback(func(): tela.apagados[jogador] = true)


static func largura_das_cartas(letra: int) -> float:
	return roundf(letra * 0.95) + 6 + roundf(letra * 1.3)


## O símbolo de cartas, duas viradas, e quantas são.
static func criar_cartas(numero: String, letra: int, cor: Color) -> HBoxContainer:
	var bloco := HBoxContainer.new()
	bloco.add_theme_constant_override("separation", 6)
	var simbolo := Control.new()
	simbolo.custom_minimum_size = Vector2(roundf(letra * 0.95), letra)
	simbolo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	simbolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var verso := Panel.new()
		verso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		verso.add_theme_stylebox_override("panel", Desenho.placa(Desenho.AMEIXA, 4, Desenho.LATAO, 2))
		verso.size = Vector2(roundf(letra * 0.6), roundf(letra * 0.86))
		verso.position = Vector2(roundf(letra * 0.33) * i, roundf(letra * 0.12) * (1 - i))
		simbolo.add_child(verso)
	bloco.add_child(simbolo)
	var total := Pecas.criar_texto(numero, letra)
	total.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	total.custom_minimum_size.x = roundf(letra * 1.3)  # dois algarismos: os nomes ficam alinhados
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_color_override("font_color", cor)
	bloco.add_child(total)
	return bloco


# --- Abrir e fechar a lista inteira ---

func _tocar(evento: InputEvent, na_lista: bool) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if na_lista:
			if evento.pressed:
				abrir(false)
		elif evento.pressed:
			_apertar()
		else:
			_soltar()


func _apertar() -> void:
	_estava_aberta = aberta
	_apertou_em = Time.get_ticks_msec()
	abrir(true)


func _soltar() -> void:
	if _estava_aberta or Time.get_ticks_msec() - _apertou_em > TOQUE_CURTO:
		abrir(false)


func abrir(valor: bool) -> void:
	aberta = valor and em_lista()
	painel.visible = tela.regras != null and mostra_todos()
	linha.visible = not painel.visible
	if tela.regras != null:
		arrumar_lugares()


## Os próximos avisos apontam para o que está à vista.
func arrumar_lugares() -> void:
	var antes := anterior
	arrumar()
	anterior = antes

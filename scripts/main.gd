extends Control
## Tela do jogo: mostra a partida e recebe os toques. As regras ficam em regras.gd.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Robo := preload("res://scripts/robo.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Leque := preload("res://scripts/leque.gd")
const Efeitos := preload("res://scripts/efeitos.gd")
const Menu := preload("res://scripts/menu.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const HUMANO := 0
const LARGURA_PAINEL := 250.0
const ESPACO_PAINEL := 16.0
const DESCANSO := 250  # milésimos sem aceitar outro toque depois de uma jogada

var regras: Regras = null
var partida := 0  # muda a cada partida, para cancelar jogadas atrasadas
var adversarios := 1
var modo := Regras.CLASSICO
var pausa := 1.1  # segundos entre as jogadas do computador
var automatico := false  # nos testes, o computador também joga por você
var historico: Array = []
var eventos: Array = []  # avisos grandes que ainda vão aparecer
var ultima_mostrada: Carta = null
var vez_mostrada := -1
var cor_mostrada := -1
var quantidades: Array = []  # cartas de cada jogador na última vez que a tela mudou
var teclado := false  # mostra a seleção só para quem usa o teclado
var comprando := false  # o jogo está comprando por você
var livre_em := 0  # quando os toques voltam a valer, contra toque duplo

var dado := Arte.new("dado", Vector2(320, 320))
var mesa := Control.new()
var mao := Leque.new()
var linha_adversarios := HBoxContainer.new()
var aviso := Label.new()
var registro := Label.new()
var info := Label.new()
var contagem := Label.new()
var emblema := Arte.new("emblema", Vector2(52, 52))
var placa_voce := PanelContainer.new()
var nome_voce := Label.new()
var efeitos := Efeitos.new()
var gire := Label.new()
var botao_passar := Button.new()
var botao_menu := Button.new()
var camada: Control = null
var som := AudioStreamPlayer.new()


func _ready() -> void:
	Idiomas.carregar()
	theme = Theme.new()
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", Desenho.OSSO)
	for no in [linha_adversarios, dado, mesa, registro, info, contagem, emblema, placa_voce, aviso, mao, botao_passar, botao_menu, efeitos, som, gire]:
		add_child(no)
	for no in [mesa, linha_adversarios, placa_voce]:
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_adversarios.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_adversarios.add_theme_constant_override("separation", int(ESPACO_PAINEL))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 26)
	contagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contagem.add_theme_font_size_override("font_size", 22)
	registro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	registro.add_theme_font_size_override("font_size", 20)
	registro.add_theme_color_override("font_color", Desenho.ESTANHO.lightened(0.3))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 0)
	coluna.add_child(nome_voce)
	coluna.add_child(_lugar_da_vida())
	placa_voce.add_child(coluna)
	mao.escolhida.connect(_clicar_carta)
	_estilizar(botao_passar, "", true)
	botao_passar.pressed.connect(func(): _agir(regras.comprar if regras.acumulado > 0 else regras.passar))
	_estilizar(botao_menu, "MENU")
	botao_menu.pressed.connect(_abrir_menu)
	# Com o aparelho em pé, este aviso cobre tudo.
	gire.text = "GIRE"
	gire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gire.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gire.add_theme_font_size_override("font_size", 96)
	gire.add_theme_stylebox_override("normal", Desenho.placa(Desenho.PEDRA_ESCURA, 0))
	gire.mouse_filter = Control.MOUSE_FILTER_STOP
	gire.z_index = 6
	gire.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	som.stream = _criar_som()
	resized.connect(_ajustar_tela)
	_abrir_menu()
	_ajustar_tela()


func _ajustar_tela() -> void:
	gire.visible = size.y > size.x
	if camada != null and camada.has_meta("voltar"):
		_fechar_camada()  # a escolha de cor depende da altura da tela
	_atualizar()


## O tampo é uma pedra lapidada: as faces saem do dado e vão até as bordas.
func _draw() -> void:
	var longe := size.length() * 1.3
	var tons := [Desenho.PEDRA, Desenho.PEDRA_ESCURA, Desenho.PEDRA.darkened(0.1), Desenho.PEDRA_ESCURA, Desenho.PEDRA, Desenho.PEDRA_CLARA]
	for i in 6:
		var de := Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * longe
		var ate := Vector2.from_angle(deg_to_rad(-30 + 60 * i)) * longe
		draw_colored_polygon(PackedVector2Array([_centro(), _centro() + de, _centro() + ate]), tons[i])


func _centro() -> Vector2:
	return Vector2(size.x / 2, 292)


## Celulares compridos têm câmera e cantos redondos nas pontas.
func _margem() -> float:
	return 60.0 if size.x > size.y * 1.9 else 24.0


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton or evento is InputEventScreenTouch:
		teclado = false
	elif evento is InputEventKey and evento.pressed:
		teclado = true
		if evento.is_action("ui_cancel") and camada != null and camada.has_meta("voltar"):
			_voltar()
			get_viewport().set_input_as_handled()


## Deixa o teclado pronto na primeira opção útil: botão da janela, carta que serve ou monte.
## A seleção só aparece para quem está usando o teclado.
func _focar() -> void:
	if camada != null:
		camada.get_meta("primeiro").grab_focus(not teclado)
		return
	if not _minha_vez():
		return
	for visual in mao.get_children():
		if visual.focus_mode == Control.FOCUS_ALL:
			visual.grab_focus(not teclado)
			return
	mesa.get_child(0).grab_focus(not teclado)


# --- Partida ---

func nova_partida(quantidade: int, novo_modo := Regras.CLASSICO) -> void:
	partida += 1
	adversarios = quantidade
	modo = novo_modo
	historico.clear()
	eventos.clear()
	efeitos.limpar()
	ultima_mostrada = null
	vez_mostrada = -1
	cor_mostrada = -1
	quantidades = []
	comprando = false
	livre_em = 0
	regras = Regras.new()
	regras.modo = modo
	regras.aconteceu.connect(func(texto): historico.append(texto))
	regras.destaque.connect(func(nome, jogador, total): eventos.append([nome, jogador, total]))
	regras.iniciar(quantidade + 1)
	_fechar_camada()
	_seguir()


func _seguir() -> void:
	comprando = _minha_vez() and regras.comprada == null and regras.cartas_jogaveis().is_empty()
	if comprando:
		eventos.append(["DRAW", HUMANO, 1])
	_atualizar()
	_mostrar_eventos()
	if regras.vencedor >= 0:
		_abrir_fim()
		return
	if _minha_vez() and not comprando:
		return
	var esta_partida := partida
	await get_tree().create_timer(pausa).timeout
	if esta_partida != partida:
		return
	if comprando:
		regras.comprar()
	else:
		Robo.jogar(regras)
	_seguir()


func _minha_vez() -> bool:
	return regras != null and regras.vencedor < 0 and regras.vez == HUMANO and not automatico


func _agir(acao: Callable) -> void:
	if camada == null and not comprando and _minha_vez() and acao.call():
		livre_em = Time.get_ticks_msec() + DESCANSO
		_seguir()


## Logo depois de uma jogada as cartas mudam de lugar: um toque duplo não pode jogar outra.
func _em_descanso() -> bool:
	return Time.get_ticks_msec() < livre_em


func _clicar_carta(carta: Carta) -> void:
	if camada != null or _em_descanso() or not _minha_vez() or not regras.pode_jogar(carta):
		return
	if carta.eh_coringa():
		_abrir_cores(carta)
	else:
		_agir(regras.jogar.bind(carta))


# --- Avisos no meio da tela ---

func _mostrar_eventos() -> void:
	for evento in eventos:
		var nome: String = evento[0]
		var jogador: int = evento[1]
		var cor: Color = Desenho.CORES[regras.cor_ativa]
		var detalhe := Idiomas.texto("SENTIDO_MUDOU")
		match nome:
			"DRAW":
				detalhe = Idiomas.texto("NENHUMA_SERVE")
				cor = Desenho.LATAO
			"CRITICAL":
				detalhe = _frase("ULTIMA_CARTA", jogador)
				cor = Desenho.LUZ
				efeitos.tremer(self)
			"+2", "+4":
				detalhe = _frase("CARTAS_PARA", jogador, {"total": evento[2]})
			"BLOCK", "REVERSE" when jogador >= 0:
				detalhe = _frase("PERDEU_VEZ", jogador)
		if nome == "REVERSE":
			dado.create_tween().tween_property(dado, "giro", 0.0, 0.6).from(-PI * regras.sentido).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if jogador >= 0 and nome != "DRAW":
			efeitos.sacudir(placa_voce if jogador == HUMANO else linha_adversarios.get_child(jogador - 1))
		efeitos.avisar(nome, detalhe, cor)
	eventos.clear()


func _frase(chave: String, jogador: int, dados := {}) -> String:
	return Idiomas.frase(chave, jogador, regras.nomes[jogador], dados)


# --- Desenho da partida ---

func _atualizar() -> void:
	queue_redraw()
	# De onde sai a carta jogada: do lugar dela na mão ou do painel do adversário.
	var origem := _assento(maxi(vez_mostrada, 0)) - CartaVisual.TAMANHO / 2
	if regras != null:
		for visual in mao.get_children():
			if visual.carta == regras.topo():
				origem = visual.position
	for no in [linha_adversarios, mesa]:
		for filho in no.get_children():
			no.remove_child(filho)
			filho.queue_free()
	for no in [dado, mao, aviso, registro, info, contagem, emblema, placa_voce, botao_menu]:
		no.visible = regras != null
	botao_passar.visible = _minha_vez() and (regras.comprada != null or regras.acumulado > 0)
	efeitos.size = size
	if regras == null:
		efeitos.limpar()
		return
	botao_passar.text = Idiomas.texto("COMPRAR_TOTAL", {"total": regras.acumulado}) if regras.acumulado > 0 else Idiomas.texto("PASSAR")
	var mudou_vez := vez_mostrada != regras.vez
	_mostrar_adversarios(mudou_vez)
	_mostrar_mesa(origem)
	_mostrar_mao()
	_mostrar_textos(mudou_vez)
	_mostrar_compras()
	vez_mostrada = regras.vez
	_focar()


func _mostrar_textos(mudou_vez: bool) -> void:
	var margem := _margem()
	var minha := _minha_vez()
	aviso.text = _texto_aviso()
	aviso.add_theme_color_override("font_color", Desenho.NOITE if minha else Desenho.OSSO)
	aviso.add_theme_stylebox_override("normal", _placa(Desenho.LUZ if minha else Desenho.NOITE, 12, Desenho.NOITE, 3, 24, 4))
	aviso.size = aviso.get_combined_minimum_size()
	aviso.position = Vector2((size.x - aviso.size.x) / 2, 410)
	aviso.pivot_offset = aviso.size / 2
	if mudou_vez and minha:
		_pulsar(aviso)
	registro.text = "\n".join(historico.slice(-4))
	registro.position = Vector2(margem, 148)
	registro.size = Vector2(size.x / 2 - 306 - margem, 236)
	registro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	registro.clip_text = true
	var quantidade: int = regras.maos[HUMANO].size()
	nome_voce.text = Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[HUMANO]})
	placa_voce.add_theme_stylebox_override("panel", _placa(Desenho.NOITE, 12, _borda(quantidade, minha), 3, 16, 8))
	placa_voce.position = Vector2(margem, 404)
	placa_voce.size = Vector2(210, 62)
	emblema.cor = regras.cor_ativa
	emblema.position = _centro() + Vector2(180, -92)
	emblema.queue_redraw()
	info.text = Carta.nome_da_cor(regras.cor_ativa).capitalize()
	if regras.maos.size() > 2:
		info.text += "\n" + Idiomas.texto("SENTIDO_DIREITA" if regras.sentido == 1 else "SENTIDO_ESQUERDA")
	info.position = _centro() + Vector2(180, -36)
	contagem.text = Idiomas.contar("CARTAS", regras.monte.size())
	contagem.position = _centro() + Vector2(-292, 88)
	contagem.size = Vector2(130, 30)
	botao_passar.position = _centro() + Vector2(180, 38)
	botao_passar.size = Vector2(190, 66)
	botao_menu.size = Vector2(112, 66)
	botao_menu.position = Vector2(size.x - margem - 112, 14)


## Acesa para quem está na vez; vermelha para quem está com 1 carta.
func _borda(quantidade: int, da_vez: bool) -> Color:
	if quantidade == 1:
		return Desenho.CORES[0]
	return Desenho.LUZ if da_vez else Desenho.PEDRA_CLARA


## Meio do lugar de cada jogador na tela.
func _assento(jogador: int) -> Vector2:
	if jogador == HUMANO:
		return Vector2(size.x / 2, size.y - 90)
	return Vector2(size.x / 2 + (jogador - (adversarios + 1) / 2.0) * (LARGURA_PAINEL + ESPACO_PAINEL), 76)


## Os adversários recebem cartas viradas saindo do monte. As suas são animadas em leque.gd.
func _mostrar_compras() -> void:
	var novas := []
	for jogador in regras.maos.size():
		novas.append(regras.maos[jogador].size())
		if jogador == HUMANO:
			continue
		var tinha: int = 0 if quantidades.is_empty() else quantidades[jogador]
		for i in clampi(novas[jogador] - tinha, 0, 4):
			var verso := CartaVisual.new()
			verso.configurar(null, true)
			verso.mouse_filter = Control.MOUSE_FILTER_IGNORE
			verso.focus_mode = Control.FOCUS_NONE
			verso.position = _lugar_do_monte()
			efeitos.add_child(verso)
			var destino := _assento(jogador) - CartaVisual.TAMANHO / 2 + Vector2(i * 24, 0)
			var voo := verso.create_tween()
			voo.tween_interval(i * 0.06)
			voo.tween_property(verso, "position", destino, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			voo.parallel().tween_property(verso, "scale", Vector2(0.45, 0.45), 0.26)
			voo.tween_property(verso, "modulate:a", 0.0, 0.08)
			voo.tween_callback(verso.queue_free)
	quantidades = novas


func _lugar_do_monte() -> Vector2:
	return _centro() + Vector2(-226, 0) - CartaVisual.TAMANHO / 2


func _pulsar(no: Control) -> void:
	no.create_tween().tween_property(no, "scale", Vector2.ONE, 0.22).from(Vector2(1.08, 1.08)).set_ease(Tween.EASE_OUT)


## Espaço vazio reservado para a futura barra de vida.
func _lugar_da_vida() -> Control:
	var lugar := Control.new()
	lugar.name = "LugarDaVida"
	lugar.custom_minimum_size.y = 12
	return lugar


func _texto_aviso() -> String:
	if regras.vencedor >= 0:
		return Idiomas.texto("FIM_DE_JOGO")
	if not _minha_vez():
		return Idiomas.texto("VEZ_DE", {"jogador": regras.nomes[regras.vez]})
	if comprando:
		return Idiomas.texto("COMPRANDO")
	if regras.acumulado > 0:
		return Idiomas.texto("RESPONDA", {"total": regras.acumulado})
	if regras.comprada != null:
		return Idiomas.texto("COMPRADA_SERVE")
	return Idiomas.texto("SUA_VEZ")


func _mostrar_adversarios(mudou_vez: bool) -> void:
	linha_adversarios.position = Vector2(0, 14)
	linha_adversarios.size = Vector2(size.x, 0)
	for jogador in range(1, regras.maos.size()):
		var quantidade: int = regras.maos[jogador].size()
		var da_vez: bool = regras.vez == jogador and regras.vencedor < 0
		var painel := PanelContainer.new()
		painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_theme_stylebox_override("panel", _placa(Desenho.NOITE, 14, _borda(quantidade, da_vez), 4 if da_vez or quantidade == 1 else 3, 14, 8))
		painel.custom_minimum_size.x = LARGURA_PAINEL
		painel.pivot_offset = Vector2(LARGURA_PAINEL / 2, 55)
		var coluna := VBoxContainer.new()
		coluna.add_theme_constant_override("separation", 2)
		var nome := Label.new()
		nome.text = Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[jogador]})
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if da_vez:
			nome.add_theme_color_override("font_color", Desenho.LUZ)
		var cartas := HBoxContainer.new()
		cartas.alignment = BoxContainer.ALIGNMENT_CENTER
		cartas.add_theme_constant_override("separation", -10)
		for i in mini(quantidade, 14):
			var verso := Panel.new()
			verso.custom_minimum_size = Vector2(25, 36)
			verso.add_theme_stylebox_override("panel", Desenho.placa(Desenho.AMEIXA, 5, Desenho.LATAO, 2))
			cartas.add_child(verso)
		coluna.add_child(nome)
		coluna.add_child(cartas)
		coluna.add_child(_lugar_da_vida())
		painel.add_child(coluna)
		linha_adversarios.add_child(painel)
		if da_vez and mudou_vez:
			_pulsar(painel)


func _mostrar_mesa(origem: Vector2) -> void:
	dado.position = _centro() - dado.size / 2
	dado.sentido = regras.sentido if regras.maos.size() > 2 else 0
	dado.queue_redraw()
	if cor_mostrada != regras.cor_ativa:
		dado.pintar(Desenho.CORES[regras.cor_ativa], cor_mostrada >= 0)
		cor_mostrada = regras.cor_ativa
	var pode_comprar := _minha_vez() and regras.comprada == null
	var monte := CartaVisual.new()
	monte.configurar(null, true)
	monte.pilha = 2
	monte.destaque = pode_comprar and regras.cartas_jogaveis().is_empty()
	monte.position = _lugar_do_monte()
	monte.focus_mode = Control.FOCUS_ALL if pode_comprar else Control.FOCUS_NONE
	monte.pressed.connect(_clicar_monte)
	mesa.add_child(monte)
	# A carta de baixo aparece torta, para a mesa parecer um monte de verdade.
	var total := regras.descarte.size()
	if total > 1:
		var anterior := _carta_da_mesa(regras.descarte[total - 2])
		anterior.rotation_degrees = 7 if total % 2 == 0 else -7
	var topo := _carta_da_mesa(regras.topo())
	if ultima_mostrada != regras.topo():
		if ultima_mostrada != null:
			som.play()
			var destino := topo.position
			topo.position = origem
			topo.scale = Vector2(1.25, 1.25)
			topo.rotation_degrees = -12
			var voo := topo.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			voo.tween_property(topo, "position", destino, 0.22)
			voo.tween_property(topo, "rotation", 0.0, 0.22)
			voo.tween_property(topo, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_IN)
			var especial: bool = regras.topo().tipo != Carta.Tipo.NUMERO
			voo.chain().tween_callback(efeitos.bater.bind(_centro(), Desenho.CORES[regras.cor_ativa], especial))
		ultima_mostrada = regras.topo()


func _clicar_monte() -> void:
	if not _em_descanso():
		_agir(regras.comprar)


func _carta_da_mesa(carta: Carta) -> CartaVisual:
	var visual := CartaVisual.new()
	visual.configurar(carta)
	visual.position = _centro() - CartaVisual.TAMANHO / 2
	visual.focus_mode = Control.FOCUS_NONE
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mesa.add_child(visual)
	return visual


func _mostrar_mao() -> void:
	var cartas: Array = regras.maos[HUMANO].duplicate()
	cartas.sort_custom(func(a, b): return a.cor * 100 + a.tipo * 20 + a.numero < b.cor * 100 + b.tipo * 20 + b.numero)
	mao.size = size
	mao.mostrar(cartas, func(carta): return _minha_vez() and regras.pode_jogar(carta), 0.62 if _minha_vez() else 0.3, _margem(), _lugar_do_monte())


# --- Janelas: menu, escolha de cor e fim ---

func _abrir_menu() -> void:
	partida += 1
	regras = null
	_atualizar()
	_fechar_camada()
	_permitir_selecao(false)
	camada = Menu.new()
	camada.z_index = 5
	camada.jogar.connect(nova_partida)
	add_child(camada)
	gire.move_to_front()
	_focar()


## Vitória é um 20 no dado; derrota é um 1.
func _abrir_fim() -> void:
	var venceu := regras.vencedor == HUMANO
	var arte := Arte.new("dado", Vector2(300, 300))
	arte.texto = "20" if venceu else "1"
	arte.pintar(Desenho.CORES[regras.cor_ativa] if venceu else Desenho.AMEIXA)
	var sobraram: int = regras.maos[HUMANO].size()
	_abrir_camada(_frase("VENCEU", regras.vencedor),
		Idiomas.texto("VITORIA") if venceu else Idiomas.contar("SOBRARAM", sobraram), [
		["JOGAR_DE_NOVO", nova_partida.bind(adversarios, modo), true],
		["MENU", _abrir_menu, false],
	], arte, Color(Desenho.NOITE, 0.8))
	# O dado rola antes de parar no resultado.
	arte.pivot_offset = arte.size / 2
	arte.create_tween().tween_property(arte, "rotation", 0.0, 0.7).from(-TAU).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if venceu:
		efeitos.festejar()


## A mão continua à vista, para ajudar a escolher a cor.
func _abrir_cores(carta: Carta) -> void:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.45), size.y - 470)
	camada.set_meta("voltar", true)
	var titulo := _criar_titulo("ESCOLHA_COR", 36)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var linha := _criar_linha(coluna)
	for cor in 4:
		var botao := Button.new()
		_pintar_botao(botao, Desenho.CORES[cor], Desenho.FUNDAS[cor], Desenho.OSSO)
		botao.custom_minimum_size = Vector2(164, 164)
		botao.pressed.connect(_jogar_coringa.bind(carta, cor))
		var figura := Arte.new("emblema", Vector2(84, 84))
		figura.cor = cor
		figura.position = Vector2(40, 18)
		botao.add_child(figura)
		# O nome fica sobre a cor funda, para ler bem até no amarelo.
		var nome := Label.new()
		nome.text = Carta.nome_da_cor(cor).capitalize()
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.add_theme_stylebox_override("normal", Desenho.placa(Desenho.FUNDAS[cor], 8))
		nome.position = Vector2(12, 114)
		nome.size = Vector2(140, 38)
		botao.add_child(nome)
		linha.add_child(botao)
	var voltar := Button.new()
	_estilizar(voltar, "VOLTAR")
	voltar.custom_minimum_size = Vector2(164, 66)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	voltar.pressed.connect(_voltar)
	coluna.add_child(voltar)
	camada.set_meta("primeiro", linha.get_child(0))
	_focar()


func _jogar_coringa(carta: Carta, cor: int) -> void:
	_fechar_camada()
	_agir(regras.jogar.bind(carta, cor))


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_voltar()


## Botão Voltar do Android e da escolha de cor.
func _voltar() -> void:
	if regras == null:
		if not camada.voltar():
			get_tree().quit()
	elif camada != null and regras.vencedor < 0:
		_fechar_camada()
		_atualizar()
	else:
		_abrir_menu()


func _fechar_camada() -> void:
	if camada != null:
		camada.queue_free()
		camada = null
		_permitir_selecao(true)


## Com uma janela aberta, o teclado não alcança o que está atrás dela.
func _permitir_selecao(pode: bool) -> void:
	for no in [mesa, mao, botao_passar, botao_menu]:
		no.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if pode else Control.FOCUS_BEHAVIOR_DISABLED


## Janela com o dado à esquerda e o texto à direita (fim da partida).
func _abrir_camada(titulo: String, texto: String, botoes: Array, arte: Control, fundo: Color) -> void:
	var fora := _criar_camada(fundo, 0)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 56)
	fora.add_child(lados)
	lados.add_child(arte)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 24)
	lados.add_child(coluna)
	coluna.add_child(_criar_titulo(titulo, 52))
	var corpo := Label.new()
	corpo.text = texto
	coluna.add_child(corpo)
	var linha := _criar_linha(coluna)
	linha.alignment = BoxContainer.ALIGNMENT_BEGIN
	for dados in botoes:
		var botao := Button.new()
		_estilizar(botao, dados[0], dados[2])
		botao.custom_minimum_size = Vector2(130, 76)
		botao.add_theme_font_size_override("font_size", 26)
		botao.pressed.connect(dados[1])
		linha.add_child(botao)
	camada.set_meta("primeiro", linha.get_child(0))
	_focar()


## Cobre a tela e devolve a coluna onde entra o conteúdo. "embaixo" é a parte que fica livre.
func _criar_camada(fundo: Color, embaixo: float) -> VBoxContainer:
	_fechar_camada()
	_permitir_selecao(false)
	get_viewport().gui_release_focus()
	camada = ColorRect.new()
	camada.color = fundo
	camada.z_index = 5  # acima da carta levantada da mão
	add_child(camada)
	gire.move_to_front()
	camada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meio := CenterContainer.new()
	camada.add_child(meio)
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meio.offset_bottom = -embaixo
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _placa(Desenho.PEDRA_ESCURA, 28, Desenho.LATAO, 3, 36, 24))
	meio.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 18)
	painel.add_child(coluna)
	return coluna


func _criar_titulo(texto: String, tamanho: int) -> Label:
	var titulo := Label.new()
	titulo.text = texto
	titulo.add_theme_font_size_override("font_size", tamanho)
	return titulo


func _criar_linha(coluna: VBoxContainer) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	return linha


# --- Aparência ---

func _estilizar(botao: Button, texto: String, principal := false) -> void:
	botao.text = texto
	if principal:
		_pintar_botao(botao, Desenho.LATAO, Desenho.LATAO.darkened(0.45), Desenho.NOITE)
	else:
		_pintar_botao(botao, Desenho.PEDRA_CLARA.lightened(0.06), Desenho.NOITE, Desenho.OSSO)


func _pintar_botao(botao: Button, cor: Color, borda: Color, letra: Color) -> void:
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		botao.add_theme_color_override(estado, letra)
	for estado in [["normal", cor], ["hover", cor.lightened(0.12)], ["pressed", cor.darkened(0.15)]]:
		var estilo := _placa(estado[1], 12, borda, 3, 16, 8)
		# A borda de baixo grossa dá altura à peça; apertada, ela afunda.
		estilo.border_width_bottom = 3 if estado[0] == "pressed" else 7
		botao.add_theme_stylebox_override(estado[0], estilo)
	var foco := _placa(Color.TRANSPARENT, 15, Color.WHITE, 4, 0, 0)
	foco.set_expand_margin_all(6)
	foco.draw_center = false
	botao.add_theme_stylebox_override("focus", foco)


func _placa(fundo: Color, corte: int, borda: Color, grossura: int, lados: int, alto: int) -> StyleBoxFlat:
	var estilo := Desenho.placa(fundo, corte, borda, grossura, lados)
	estilo.content_margin_top = alto
	estilo.content_margin_bottom = alto
	return estilo


## Um toque curto, feito em código.
func _criar_som() -> AudioStreamWAV:
	var taxa := 22050
	var amostras := taxa / 9
	var dados := PackedByteArray()
	dados.resize(amostras * 2)
	for i in amostras:
		var t := float(i) / taxa
		var forca := pow(1.0 - float(i) / amostras, 3)
		dados.encode_s16(i * 2, int(sin(TAU * 420.0 * t) * forca * 9000))
	var onda := AudioStreamWAV.new()
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	onda.mix_rate = taxa
	onda.data = dados
	return onda

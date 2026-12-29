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
const Barras := preload("res://scripts/barras.gd")
const Numeros := preload("res://scripts/numeros.gd")
const CORES_DO_DADO := {"dano": 0, "energia": 1, "vida": 2, "escudo": 3}
const HUMANO := 0
const LARGURA_PAINEL := 250.0
const ESPACO_PAINEL := 16.0
const DESCANSO := 250  # milésimos sem aceitar outro toque depois de uma jogada

var regras: Regras = null
var partida := 0  # muda a cada partida, para cancelar jogadas atrasadas
var adversarios := 1
var modo := Regras.CLASSICO
var escolhas := {}  # opções do Critical escolhidas no menu: ajudar_outros e alvo_livre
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
var barras_antes: Array = []  # as três barras de cada jogador na última vez que a tela mudou
var dado_rolou := false  # dá mais tempo para ver o resultado
var escrita: Tween = null  # espera o dado parar para contar o que aconteceu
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
var barras_voce := Barras.new(11.0)
var espaco_voce := Control.new()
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
	espaco_voce.custom_minimum_size.y = 12
	coluna.add_child(espaco_voce)
	coluna.add_child(barras_voce)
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

func nova_partida(quantidade: int, novo_modo := Regras.CLASSICO, novas_escolhas := {}) -> void:
	partida += 1
	adversarios = quantidade
	modo = novo_modo
	escolhas = novas_escolhas
	barras_antes = []
	dado_rolou = false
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
	regras.ajudar_outros = escolhas.get("ajudar_outros", true)
	regras.alvo_livre = escolhas.get("alvo_livre", true)
	regras.aconteceu.connect(func(texto): historico.append(texto))
	regras.destaque.connect(func(nome, jogador, total): eventos.append([nome, jogador, total]))
	regras.rolou.connect(func(d20, bonus, tipo, jogador): eventos.append([tipo, jogador, bonus, d20]))
	regras.iniciar(quantidade + 1)
	_fechar_camada()
	_seguir()


func _seguir() -> void:
	comprando = _minha_vez() and regras.comprada == null and regras.cartas_jogaveis().is_empty()
	if comprando:
		eventos.append(["DRAW", HUMANO, 1])
	_atualizar()
	_mostrar_eventos()
	var acabou := regras.vencedor >= 0 or not regras.vivo(HUMANO)
	if acabou and not dado_rolou:
		_abrir_fim()
		return
	if _minha_resposta():
		_abrir_resposta()
		return
	if _minha_vez() and not comprando:
		dado_rolou = false
		return
	var esta_partida := partida
	var espera := pausa * (1.7 if dado_rolou else 1.0)
	dado_rolou = false
	await get_tree().create_timer(espera).timeout
	if esta_partida != partida:
		return
	if acabou:
		_abrir_fim()
		return
	if comprando:
		regras.comprar()
	else:
		Robo.jogar(regras)
	_seguir()


func _minha_vez() -> bool:
	return regras != null and regras.vencedor < 0 and regras.vez == HUMANO and regras.pendente.is_empty() and regras.vivo(HUMANO) and not automatico


## Alguém usou um efeito em você, e você tem como responder.
func _minha_resposta() -> bool:
	return regras != null and not regras.pendente.is_empty() and regras.pendente.respondendo == HUMANO and not automatico


func _agir(acao: Callable) -> void:
	if camada == null and not comprando and _minha_vez() and acao.call():
		_descansar()
		_seguir()


## Logo depois de uma jogada as cartas mudam de lugar: um toque duplo não pode jogar outra.
func _descansar() -> void:
	livre_em = Time.get_ticks_msec() + DESCANSO


func _em_descanso() -> bool:
	return Time.get_ticks_msec() < livre_em


func _clicar_carta(carta: Carta) -> void:
	if camada != null or _em_descanso() or not _minha_vez() or not regras.pode_jogar(carta):
		return
	if carta.eh_coringa():
		_abrir_cores(carta)
	else:
		_oferecer_efeito(carta, -1)


# --- Avisos no meio da tela ---

func _mostrar_eventos() -> void:
	for evento in eventos:
		var nome: String = evento[0]
		var jogador: int = evento[1]
		var cor: Color = Desenho.CORES[regras.cor_ativa]
		var detalhe := Idiomas.texto("SENTIDO_MUDOU")
		if CORES_DO_DADO.has(nome):
			_mostrar_dado(evento)
			continue
		var resposta: bool = nome in ["BLOCK", "REVERSE"] and evento[2] == 1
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
			"BREAK":
				detalhe = _frase("ESCUDO_QUEBROU", jogador)
				cor = Desenho.CORES[3]
			"KO":
				detalhe = _frase("ELIMINADO", jogador)
				cor = Desenho.CORES[0]
				efeitos.tremer(self)
			"BLOCK", "REVERSE" when resposta:
				detalhe = _frase("BLOQUEOU" if nome == "BLOCK" else "DEVOLVEU", jogador)
				cor = Desenho.LUZ
			"BLOCK", "REVERSE" when jogador >= 0:
				detalhe = _frase("PERDEU_VEZ", jogador)
		if nome == "REVERSE" and not resposta:
			dado.create_tween().tween_property(dado, "giro", 0.0, 0.6).from(-PI * regras.sentido).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if jogador >= 0 and nome != "DRAW" and not resposta:
			_sacudir(jogador)
		efeitos.avisar(nome, detalhe, cor, 0, _espera_do_dado() if nome == "KO" else 0.0)
	eventos.clear()


func _sacudir(jogador: int) -> void:
	efeitos.sacudir(placa_voce if jogador == HUMANO else linha_adversarios.get_child(jogador - 1))


## Segundos até o dado parar, ou 0 quando nenhum está rolando. O resultado só aparece depois.
func _espera_do_dado() -> float:
	return 0.7 if eventos.any(func(e): return CORES_DO_DADO.has(e[0])) else 0.0


## O aviso com o D20: mostra o número que saiu mais o número da carta.
func _mostrar_dado(evento: Array) -> void:
	var tipo: String = evento[0]
	var bonus: int = evento[2]
	var d20: int = evento[3]
	dado_rolou = true
	if tipo == "dano":
		_sacudir(evento[1])
	var conta := str(d20) + ("+" + str(bonus) if bonus > 0 else "")
	efeitos.avisar(conta, _frase("ROLOU_" + tipo.to_upper(), evento[1], {"total": d20 + bonus}), Desenho.CORES[CORES_DO_DADO[tipo]], d20)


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
	if modo == Regras.CRITICAL:
		barras_antes = range(regras.maos.size()).map(func(j): return Barras.ler(regras, j))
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
	if escrita != null:
		escrita.kill()
	escrita = create_tween()
	var espera := _espera_do_dado()
	var texto := "\n".join(historico.slice(-4))
	if espera > 0:
		escrita.tween_interval(espera)
		escrita.tween_callback(registro.set_text.bind(texto))
	else:
		escrita.kill()
		registro.text = texto
	registro.position = Vector2(margem, 148)
	registro.size = Vector2(size.x / 2 - 306 - margem, 236)
	registro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	registro.clip_text = true
	var quantidade: int = regras.maos[HUMANO].size()
	nome_voce.text = Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[HUMANO]})
	placa_voce.add_theme_stylebox_override("panel", _placa(Desenho.NOITE, 12, _borda(quantidade, minha), 3, 16, 8))
	var critical := modo == Regras.CRITICAL
	espaco_voce.visible = not critical
	barras_voce.visible = critical
	if critical:
		_encher(barras_voce, HUMANO)
	# Com as barras a placa é mais alta: sobe um pouco para não encostar na carta levantada.
	placa_voce.position = Vector2(margem, 386 if critical else 404)
	placa_voce.size = Vector2(210, 95 if critical else 62)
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


func _encher(barras: Barras, jogador: int) -> void:
	barras.mostrar(Barras.ler(regras, jogador), [] if barras_antes.is_empty() else barras_antes[jogador], _espera_do_dado())


func _texto_aviso() -> String:
	if regras.vencedor >= 0:
		return Idiomas.texto("FIM_DE_JOGO")
	if _minha_resposta():
		return Idiomas.texto("RESPONDA_EFEITO")
	if not regras.pendente.is_empty():
		return Idiomas.texto("ESPERA_RESPOSTA", {"jogador": regras.nomes[regras.pendente.respondendo]})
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
		var critical := modo == Regras.CRITICAL
		var baixo: Control = Barras.new() if critical else Control.new()
		if not critical:
			baixo.custom_minimum_size.y = 12
		coluna.add_child(baixo)
		if not regras.vivo(jogador):
			nome.text = Idiomas.texto("MAO_FORA", {"jogador": regras.nomes[jogador]})
			cartas.custom_minimum_size.y = 36
		painel.add_child(coluna)
		linha_adversarios.add_child(painel)
		if critical:
			_encher(baixo, jogador)
		if not regras.vivo(jogador):
			var apagar := painel.create_tween()
			apagar.tween_interval(_espera_do_dado())
			apagar.tween_property(painel, "modulate:a", 0.45, 0.01)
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
	var titulo := ""
	var texto := ""
	if not regras.vivo(HUMANO):
		# A partida acaba para você, mesmo que os outros ainda estejam jogando.
		titulo = _frase("ELIMINADO", HUMANO)
		texto = Idiomas.texto("FIM_ELIMINADO_FRASE")
	else:
		titulo = _frase("VENCEU", regras.vencedor)
		texto = Idiomas.contar("SOBRARAM", sobraram)
		if venceu:
			texto = Idiomas.texto("VITORIA" if sobraram == 0 else "VITORIA_ELIMINOU")
	_abrir_camada(titulo, texto, [
		["JOGAR_DE_NOVO", nova_partida.bind(adversarios, modo, escolhas), true],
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
	_descansar()  # um toque duplo na cor não pode escolher também o alvo
	_oferecer_efeito(carta, cor)


# --- Efeitos do modo Critical ---

## Pergunta se você quer gastar energia. Sem energia ou sem efeito, a carta é jogada direto.
func _oferecer_efeito(carta: Carta, cor: int) -> void:
	var alvos := []
	if _minha_vez() and regras.maos[HUMANO].size() > 1 and regras.pode_ativar(carta):
		alvos = regras.alvos(carta)
		if carta.tipo == Carta.Tipo.CORINGA:
			alvos = alvos.filter(func(j): return regras.escudo[j] > 0)
	if alvos.is_empty():
		_agir(regras.jogar.bind(carta, cor))
		return
	var chave := "USAR_QUEBRAR"
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		chave = "USAR_COMPRAR"
	elif carta.tipo == Carta.Tipo.NUMERO:
		chave = {Carta.Cor.VERMELHO: "USAR_DANO", Carta.Cor.VERDE: "USAR_VIDA", Carta.Cor.AMARELO: "USAR_ESCUDO"}[carta.cor]
	var linha := _abrir_escolha(chave)
	for alvo in alvos:
		var texto: String = regras.nomes[alvo]
		if carta.tipo == Carta.Tipo.MAIS_DOIS:
			texto = Idiomas.texto("COMPRAR_TOTAL", {"total": regras.acumulado + 2})
		var acao := _jogar_com_efeito.bind(carta, cor, alvo, false)
		if carta.tipo == Carta.Tipo.MAIS_QUATRO:
			acao = _abrir_quem_compra.bind(carta, cor, alvo)
		var botao := _criar_escolha(linha, texto, acao)
		if carta.tipo != Carta.Tipo.MAIS_DOIS:
			_por_barras(botao, alvo)
	_terminar_escolha(linha, "SEM_EFEITO", _jogar_com_efeito.bind(carta, cor, -1, false))
	# A parte clara da sua barra azul é o que o efeito vai gastar.
	barras_voce.gasto = float(regras.custo(carta)) / Numeros.ENERGIA_MAXIMA
	barras_voce.queue_redraw()


## Segunda pergunta do +4 com efeito.
func _abrir_quem_compra(carta: Carta, cor: int, alvo: int) -> void:
	if _em_descanso():
		return
	_descansar()
	var linha := _abrir_escolha("QUEM_COMPRA")
	_criar_escolha(linha, regras.nomes[regras.proximo()], _jogar_com_efeito.bind(carta, cor, alvo, false))
	_criar_escolha(linha, regras.nomes[HUMANO], _jogar_com_efeito.bind(carta, cor, alvo, true))
	_terminar_escolha(linha)


func _jogar_com_efeito(carta: Carta, cor: int, alvo: int, eu_compro: bool) -> void:
	if _em_descanso():
		return
	_fechar_camada()
	_agir(regras.jogar.bind(carta, cor, alvo, eu_compro))


## Fora da sua vez: escolha um Block ou Reverse da mão, ou receba o efeito.
func _abrir_resposta() -> void:
	_descansar()  # a janela abre de surpresa: um toque que já vinha não pode responder
	var devolvido: bool = regras.pendente.devolvido
	var autor: int = regras.pendente.primeiro if devolvido else regras.vez
	var titulo := Idiomas.texto("DEVOLVIDO" if devolvido else "ATACADO", {"jogador": regras.nomes[autor], "carta": regras.pendente.carta.nome()})
	var linha := _abrir_escolha(titulo, false)
	var frase := Label.new()
	frase.text = Idiomas.texto("RESPONDER_FRASE")
	frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_sibling(frase)
	linha.get_parent().move_child(frase, 1)
	for carta in regras.respostas():
		var visual := CartaVisual.new()
		visual.configurar(carta)
		visual.destaque = true
		visual.focus_mode = Control.FOCUS_ALL
		visual.pressed.connect(_responder.bind(carta))
		linha.add_child(visual)
	_terminar_escolha(linha, "RECEBER", _responder.bind(null))


func _responder(carta: Carta) -> void:
	if not _minha_resposta() or _em_descanso():
		return
	_fechar_camada()
	if carta == null:
		regras.nao_responder()
	else:
		regras.responder(carta)
	_descansar()
	_seguir()


## Janela com um título e uma linha de opções. A sua mão continua à vista.
func _abrir_escolha(titulo: String, pode_voltar := true) -> HBoxContainer:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.45), size.y - 470)
	if pode_voltar:
		camada.set_meta("voltar", true)
	var letreiro := _criar_titulo(titulo, 32)
	letreiro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(letreiro)
	return _criar_linha(coluna)


func _criar_escolha(linha: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	_estilizar(botao, texto, true)
	botao.custom_minimum_size = Vector2(190, 110)
	botao.add_theme_font_size_override("font_size", 28)
	botao.pressed.connect(acao)
	linha.add_child(botao)
	return botao


## Mostra as barras do alvo dentro do botão, para ajudar a escolher.
func _por_barras(botao: Button, jogador: int) -> void:
	for estado in ["normal", "hover", "pressed"]:
		botao.get_theme_stylebox(estado).content_margin_bottom = 56
	var fundo := Panel.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE, 8))
	fundo.position = Vector2(14, 50)
	fundo.size = Vector2(162, 46)
	botao.add_child(fundo)
	var barras := Barras.new()
	barras.position = Vector2(8, 7)
	barras.size = Vector2(146, 33)
	barras.mostrar(Barras.ler(regras, jogador))
	fundo.add_child(barras)


## Linha de baixo: a opção sem efeito e, quando dá para desistir, o Voltar.
func _terminar_escolha(linha: Control, texto := "", acao := Callable()) -> void:
	var baixo := _criar_linha(linha.get_parent())
	if texto != "":
		var botao := Button.new()
		_estilizar(botao, texto)
		botao.custom_minimum_size = Vector2(260, 66)
		botao.pressed.connect(acao)
		baixo.add_child(botao)
	if camada.has_meta("voltar"):
		var voltar := Button.new()
		_estilizar(voltar, "VOLTAR")
		voltar.custom_minimum_size = Vector2(164, 66)
		voltar.pressed.connect(_voltar)
		baixo.add_child(voltar)
	camada.set_meta("primeiro", linha.get_child(0))
	_focar()


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_voltar()


## Botão Voltar do Android e da escolha de cor.
func _voltar() -> void:
	if regras == null:
		if not camada.voltar():
			get_tree().quit()
	elif camada != null and _minha_resposta():
		_responder(null)
	elif camada != null and camada.has_meta("voltar"):
		_fechar_camada()
		_atualizar()
	else:
		_abrir_menu()


func _fechar_camada() -> void:
	if camada != null:
		camada.queue_free()
		camada = null
		barras_voce.gasto = 0.0
		barras_voce.queue_redraw()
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

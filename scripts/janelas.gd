extends Node
## As janelas da partida: cor, alvo, combo, resposta, desistir e fim. Cada uma fica em "tela.camada".

const Tela := preload("res://scripts/main.gd")
const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Barras := preload("res://scripts/barras.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Pecas := preload("res://scripts/pecas.gd")

var tela: Tela


func _init(dona: Tela) -> void:
	tela = dona


## Sair no meio da partida precisa de confirmação. Os outros continuam jogando enquanto isso.
func perguntar_desistir() -> void:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.6), 0)
	tela.camada.set_meta("voltar", true)
	tela.camada.set_meta("desistir", true)
	var titulo := Pecas.criar_texto("DESISTIR_PERGUNTA" if not tela.sou_mesa() else "MESA_SAIR", 40)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var frase := Pecas.criar_texto("DESISTIR_FRASE", 24)
	if tela.salas.rede.ligada:
		frase.text = "DESISTIR_FRASE_DONO" if tela.salas.rede.dono else ("DESISTIR_FRASE_MESA" if tela.sou_mesa() else "DESISTIR_FRASE_SALA")
	frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(frase)
	var linha := _criar_linha(coluna)
	for dados in [["CONTINUAR", tela.voltar, true], ["DESISTIR" if not tela.sou_mesa() else "MENU_SAIR", tela.abrir_menu, false]]:
		var botao := Button.new()
		Pecas.estilizar(botao, dados[0], dados[2])
		botao.custom_minimum_size = Vector2(260, 76)
		botao.pressed.connect(dados[1])
		linha.add_child(botao)
	tela.camada.set_meta("primeiro", linha.get_child(0))
	tela.focar()


## Vitória é um 20 no dado; derrota é um 1.
func abrir_fim() -> void:
	var venceu := tela.regras.vencedor == tela.HUMANO or (tela.sou_mesa() and not tela.regras.tem_ondas()) or tela.tutorial != null  # a mesa comemora com quem ganhou
	var arte := Arte.new("dado", Vector2(300, 300))
	arte.texto = "20" if venceu else "1"
	arte.pintar(Desenho.CORES[tela.regras.cor_ativa] if venceu else Desenho.AMEIXA)
	var sobraram: int = tela.regras.maos[tela.HUMANO].size()
	var titulo := ""
	var texto := ""
	if tela.sou_mesa() and not tela.regras.tem_ondas():
		titulo = tela.frase("VENCEU", tela.regras.vencedor)
		texto = Idiomas.texto("MESA_FIM")
	elif tela.regras.tem_ondas() and tela.tutorial == null:
		# Ninguém vence as ondas: o que conta é até onde deu para chegar.
		var juntas: bool = tela.sou_mesa() or tela.regras.times.count(tela.regras.PESSOAS) - tela.regras.mesas.size() > 1
		arte.texto = str(tela.regras.onda)
		titulo = Idiomas.texto("FIM_ONDA_JUNTOS" if juntas else "FIM_ONDA", {"onda": tela.regras.onda})
		texto = Idiomas.contar("FIM_DERROTADOS", tela.regras.derrotados)
	elif not tela.regras.vivo(tela.HUMANO) and tela.salas.rede.ligada:
		titulo = tela.frase("VENCEU", tela.regras.vencedor)
		texto = tela.frase("ELIMINADO", tela.HUMANO)
	elif not tela.regras.vivo(tela.HUMANO):
		# A partida acaba para você, mesmo que os outros ainda estejam jogando.
		titulo = tela.frase("ELIMINADO", tela.HUMANO)
		texto = Idiomas.texto("FIM_ELIMINADO_FRASE")
	else:
		titulo = tela.frase("VENCEU", tela.regras.vencedor)
		texto = Idiomas.contar("SOBRARAM", sobraram)
		if venceu:
			texto = Idiomas.texto("VITORIA" if sobraram == 0 and tela.regras.zerar_vence() else "VITORIA_ELIMINOU")
	var botoes := [["JOGAR_DE_NOVO", tela.nova_partida.bind(tela.adversarios, tela.modo, tela.escolhas), true], ["MENU", tela.abrir_menu, false], ["HISTORICO", tela.abrir_historico, false]]
	if tela.salas.rede.ligada:
		botoes[0][1] = tela.salas.jogar_outra
	if tela.tutorial != null:
		titulo = "TUTORIAL_FIM"
		texto = "TUTORIAL_%s_FIM" % tela.tutorial.nome.to_upper()
		var seguinte := tela.tutorial.seguinte()
		botoes = [["TUTORIAL_JOGAR", tela.sair_do_tutorial.bind(true), true] if seguinte == "" else ["TUTORIAL_SEGUINTE", tela.iniciar_tutorial.bind(seguinte), true], ["VOLTAR", tela.sair_do_tutorial, false]]
		tela.botao_menu.visible = false
	abrir_camada(titulo, texto, botoes, arte, Color(Desenho.NOITE, 0.8))
	# O dado rola antes de parar no resultado.
	arte.pivot_offset = arte.size / 2
	arte.create_tween().tween_property(arte, "rotation", 0.0, 0.7).from(-TAU).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if venceu:
		tela.efeitos.festejar()


## A mão continua à vista, para ajudar a escolher a cor.
func abrir_cores(carta: Carta) -> void:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.45), tela.size.y - 470)
	tela.camada.set_meta("voltar", true)
	var titulo := Pecas.criar_texto("ESCOLHA_COR", 36)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var linha := _criar_linha(coluna)
	for cor in 4:
		var botao := Button.new()
		Pecas.pintar_com_cores(botao, Desenho.CORES[cor], Desenho.FUNDAS[cor], Desenho.OSSO)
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
		if tela.tutorial != null and cor != tela.tutorial.cor():
			botao.disabled = true
			botao.add_theme_stylebox_override("disabled", botao.get_theme_stylebox("normal"))
			botao.modulate.a = 0.3
	var voltar := Button.new()
	Pecas.estilizar(voltar, "VOLTAR")
	voltar.custom_minimum_size = Vector2(164, 66)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	voltar.pressed.connect(tela.voltar)
	coluna.add_child(voltar)
	tela.camada.set_meta("primeiro", linha.get_child(tela.tutorial.cor() if tela.tutorial != null else 0))
	if tela.tutorial != null:
		tela.tutorial.orientar(tela.tutorial.texto_da_escolha("_COR"), tela.camada.get_meta("primeiro"), false)
	tela.focar()


func _jogar_coringa(carta: Carta, cor: int) -> void:
	fechar_camada()
	tela.descansar()  # um toque duplo na cor não pode escolher também o alvo
	oferecer_efeito(carta, cor)


# --- Efeitos do Critical e da Arena ---

## Pergunta se você quer gastar energia. Sem energia ou sem efeito, a carta é jogada direto.
func oferecer_efeito(carta: Carta, cor: int) -> void:
	var alvos := []
	if tela.minha_vez() and (tela.regras.maos[tela.HUMANO].size() > 1 or not tela.regras.zerar_vence()) and tela.regras.pode_ativar(carta):
		alvos = tela.regras.alvos(carta)
		if carta.tipo == Carta.Tipo.CORINGA or tela.regras.eu_que_compro(carta):
			alvos = alvos.filter(func(j): return tela.regras.escudo[j] > 0)
	if alvos.is_empty():
		tela.agir(tela.regras.jogar.bind(carta, cor))
		return
	_abrir_alvos(carta, alvos, func(alvo):
		if carta.tipo == Carta.Tipo.MAIS_QUATRO and not tela.regras.eu_que_compro(carta):
			_abrir_quem_compra(carta, cor, alvo)
		elif not tela.regras.pares(carta).is_empty():
			_oferecer_combo(carta, alvo)
		else:
			_jogar_com_efeito(carta, cor, alvo, false), "SEM_EFEITO" if tela.tutorial == null else "", _jogar_com_efeito.bind(carta, cor, -1, false))
	_marcar_gasto(tela.regras.custo(carta))


## A janela com os alvos do efeito. "escolher" recebe o jogador; "outra" é a opção de baixo.
func _abrir_alvos(carta: Carta, alvos: Array, escolher: Callable, outra := "", acao_da_outra := Callable()) -> void:
	# Como na mesa: você e depois os quadros, da esquerda para a direita.
	var linha_da_mesa := tela.nesta_linha()
	alvos.sort_custom(func(a, b): return linha_da_mesa.find(a) < linha_da_mesa.find(b))
	var chave := "USAR_QUEBRAR"
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		chave = "USAR_COMPRAR"
	elif carta.tipo == Carta.Tipo.NUMERO:
		chave = {Carta.Cor.VERMELHO: "USAR_DANO", Carta.Cor.VERDE: "USAR_VIDA", Carta.Cor.AMARELO: "USAR_ESCUDO"}[carta.cor]
	var linha := _abrir_escolha(chave)
	# Com muitos alvos, os botões ficam em duas linhas.
	var linhas := [linha]
	if alvos.size() > 4:
		linhas.append(_criar_linha(linha.get_parent()))
	# A partir de 11, os botões ficam mais estreitos.
	var por_linha := ceili(alvos.size() / float(linhas.size()))
	var largura := minf(190.0, floorf((1180.0 - (por_linha - 1) * 16) / por_linha))
	for i in alvos.size():
		var alvo: int = alvos[i]
		var texto: String = tela.regras.nomes[alvo]
		if carta.tipo == Carta.Tipo.MAIS_DOIS:
			texto = Idiomas.texto("COMPRAR_TOTAL", {"total": tela.regras.acumulado + 2})
		var botao := _criar_escolha(linhas[i * linhas.size() / alvos.size()], texto, escolher.bind(alvo), largura)
		if carta.tipo != Carta.Tipo.MAIS_DOIS:
			_por_barras(botao, alvo)
		if tela.tutorial != null and i > 0:  # a lição é com o primeiro
			botao.disabled = true
			botao.modulate.a = 0.3
	_terminar_escolha(linha, outra, acao_da_outra)
	if tela.tutorial != null:
		tela.tutorial.orientar(tela.tutorial.texto_da_escolha(), linha.get_child(0))


## A parte clara da sua barra azul é o que o efeito vai gastar.
func _marcar_gasto(quanto: int) -> void:
	tela.barras_voce.gasto = float(quanto) / Numeros.ENERGIA_MAXIMA
	tela.barras_voce.queue_redraw()


## Com mana roxa e outra carta do mesmo número: a roxa pode pagar esta, e a outra vem em seguida.
func _oferecer_combo(carta: Carta, alvo: int) -> void:
	if tela.em_descanso():
		return
	tela.descansar()
	var linha := _abrir_escolha("COMBO_PERGUNTA")
	_por_frase(linha, "COMBO_FRASE")
	_criar_escolha(linha, Idiomas.texto("COMBO_FAZER"), _escolher_segunda.bind(carta, alvo))
	if tela.tutorial == null:
		_criar_escolha(linha, Idiomas.texto("COMBO_NORMAL"), _jogar_com_efeito.bind(carta, -1, alvo, false))
	_terminar_escolha(linha)
	_orientar_combo("COMBO", linha)


func _escolher_segunda(carta: Carta, alvo: int) -> void:
	if tela.em_descanso():
		return
	tela.descansar()
	var linha := _abrir_escolha("COMBO_SEGUNDA")
	for segunda in tela.regras.pares(carta):
		_por_carta(linha, segunda, _escolher_alvo_da_segunda.bind(carta, alvo, segunda), true)
	_terminar_escolha(linha)
	_marcar_gasto(tela.regras.custo_roxo(carta))
	_orientar_combo("SEGUNDA", linha)


func _escolher_alvo_da_segunda(carta: Carta, alvo: int, segunda: Carta) -> void:
	if tela.em_descanso():
		return
	tela.descansar()
	_abrir_alvos(segunda, tela.regras.alvos(segunda), func(outro): _jogar_combo(carta, alvo, segunda, outro))
	_marcar_gasto(tela.regras.custo_roxo(carta) + tela.regras.custo(segunda))
	_orientar_combo("ALVO", tela.camada.get_meta("primeiro").get_parent())


func _jogar_combo(carta: Carta, alvo: int, segunda: Carta, outro: int) -> void:
	if tela.em_descanso():
		return
	fechar_camada()
	tela.agir(tela.regras.jogar.bind(carta, -1, alvo, false, segunda, outro))


func _orientar_combo(passo: String, linha: Control) -> void:
	if tela.tutorial != null:
		tela.tutorial.orientar(Idiomas.texto("TUTORIAL_COMBO_ESCOLHA_" + passo), linha.get_child(0))


## Segunda pergunta do +4 com efeito.
func _abrir_quem_compra(carta: Carta, cor: int, alvo: int) -> void:
	if tela.em_descanso():
		return
	tela.descansar()
	var linha := _abrir_escolha("QUEM_COMPRA")
	_criar_escolha(linha, tela.regras.nomes[tela.regras.proximo()], _jogar_com_efeito.bind(carta, cor, alvo, false))
	_criar_escolha(linha, tela.regras.nomes[tela.HUMANO], _jogar_com_efeito.bind(carta, cor, alvo, true))
	_terminar_escolha(linha)
	if tela.tutorial != null:
		tela.tutorial.orientar(tela.tutorial.texto_da_escolha("_QUEM"), linha.get_child(0))


func _jogar_com_efeito(carta: Carta, cor: int, alvo: int, eu_compro: bool) -> void:
	if tela.em_descanso():
		return
	fechar_camada()
	tela.agir(tela.regras.jogar.bind(carta, cor, alvo, eu_compro))


## Se devolveram o seu efeito, a janela só abre depois do aviso: ela cobriria as cartas da reação.
func pedir_resposta(espera: float) -> void:
	if espera <= 0:
		_abrir_resposta()
		return
	var esta_partida := tela.partida
	var este_efeito := tela.regras.pendente
	await get_tree().create_timer(espera).timeout
	while esta_partida == tela.partida and tela.camada != null:  # a pergunta de desistir está aberta
		await get_tree().process_frame
	if esta_partida == tela.partida and tela.minha_resposta() and is_same(tela.regras.pendente, este_efeito):
		_abrir_resposta()


## Fora da sua vez: escolha um Block ou Reverse da mão, ou receba o efeito.
func _abrir_resposta() -> void:
	tela.descansar()  # a janela abre de surpresa: um toque que já vinha não pode responder
	var devolvido: bool = tela.regras.pendente.devolvido
	var autor: int = tela.regras.pendente.primeiro if devolvido else tela.regras.vez
	var titulo := Idiomas.texto("DEVOLVIDO" if devolvido else "ATACADO", {"jogador": tela.regras.nomes[autor], "carta": tela.regras.pendente.carta.nome()})
	var linha := _abrir_escolha(titulo, false)
	_por_frase(linha, "RESPONDER_FRASE")
	for carta in tela.regras.respostas() if tela.tutorial == null else [tela.tutorial.carta()]:
		_por_carta(linha, carta, responder.bind(carta))
	_terminar_escolha(linha, "RECEBER" if tela.tutorial == null else "", responder.bind(null))
	if tela.tutorial != null:
		tela.tutorial.orientar(tela.tutorial.texto(), linha.get_child(0))


func responder(carta: Carta) -> void:
	if not tela.minha_resposta() or tela.em_descanso():
		return
	fechar_camada()
	var acao := tela.regras.nao_responder if carta == null else tela.regras.responder.bind(carta)
	if tela.salas.convidado():
		tela.salas.pedir(acao)
		return
	acao.call()
	tela.descansar()
	tela.seguir()


## Janela com um título e uma linha de opções. A sua mão continua à vista.
func _abrir_escolha(titulo: String, pode_voltar := true) -> HBoxContainer:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.45), tela.size.y - 470)
	if pode_voltar:
		tela.camada.set_meta("voltar", true)
	var letreiro := Pecas.criar_texto(titulo, 32)
	letreiro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(letreiro)
	return _criar_linha(coluna)


## Uma frase entre o título e as opções. No tutorial, a faixa de baixo explica.
func _por_frase(linha: Control, texto: String) -> void:
	var frase := Label.new()
	frase.text = texto
	frase.visible = tela.tutorial == null
	frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_sibling(frase)
	linha.get_parent().move_child(frase, 1)


## Uma carta como opção da janela.
func _por_carta(linha: Control, carta: Carta, acao: Callable, no_combo := false) -> void:
	var visual := CartaVisual.new()
	visual.configurar(carta)
	visual.destaque = true
	visual.focus_mode = Control.FOCUS_ALL
	visual.pressed.connect(acao)
	visual.com_combo = no_combo
	linha.add_child(visual)


func _criar_escolha(linha: Control, texto: String, acao: Callable, largura := 190.0) -> Button:
	var botao := Button.new()
	Pecas.estilizar(botao, texto, true)
	botao.custom_minimum_size = Vector2(largura, 110)
	tela.caber(botao, 28, largura - 32)
	if largura < 190:
		botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # um nome largo demais é cortado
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
	fundo.size = Vector2(botao.custom_minimum_size.x - 28, 46)
	botao.add_child(fundo)
	var barras := Barras.new()
	barras.position = Vector2(8, 7)
	barras.size = Vector2(fundo.size.x - 16, 33)
	barras.mostrar(Barras.ler(tela.regras, jogador))
	fundo.add_child(barras)


## Linha de baixo: a opção sem efeito e, quando dá para desistir, o Voltar.
func _terminar_escolha(linha: Control, texto := "", acao := Callable()) -> void:
	var baixo := _criar_linha(linha.get_parent())
	if texto != "":
		var botao := Button.new()
		Pecas.estilizar(botao, texto)
		botao.custom_minimum_size = Vector2(260, 66)
		botao.pressed.connect(acao)
		baixo.add_child(botao)
	if tela.camada.has_meta("voltar"):
		var voltar := Button.new()
		Pecas.estilizar(voltar, "VOLTAR")
		voltar.custom_minimum_size = Vector2(164, 66)
		voltar.pressed.connect(tela.voltar)
		baixo.add_child(voltar)
	tela.camada.set_meta("primeiro", linha.get_child(0))
	tela.focar()


func fechar_camada() -> void:
	if tela.camada != null:
		tela.camada.queue_free()
		tela.camada = null
		if tela.tutorial != null:
			tela.tutorial.visible = false
		tela.barras_voce.gasto = 0.0
		tela.barras_voce.queue_redraw()
		permitir_selecao(true)
		tela.por_tela_cheia()


## Com uma janela aberta, o teclado não alcança o que está atrás dela.
func permitir_selecao(pode: bool) -> void:
	for no in [tela.mesa, tela.mao, tela.placas, tela.botao_historico, tela.botao_passar, tela.botao_menu]:
		no.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if pode else Control.FOCUS_BEHAVIOR_DISABLED


## Janela com o dado à esquerda e o texto à direita: o fim da partida e a abertura de um tutorial.
func abrir_camada(titulo: String, texto: String, botoes: Array, arte: Control, fundo: Color) -> void:
	var fora := _criar_camada(fundo, 0)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 56)
	fora.add_child(lados)
	lados.add_child(arte)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 24)
	lados.add_child(coluna)
	coluna.add_child(Pecas.criar_texto(titulo, 52))
	var corpo := Label.new()
	corpo.text = texto
	coluna.add_child(corpo)
	var linha := _criar_linha(coluna)
	linha.alignment = BoxContainer.ALIGNMENT_BEGIN
	for dados in botoes:
		var botao := Button.new()
		Pecas.estilizar(botao, dados[0], dados[2])
		botao.custom_minimum_size = Vector2(130, 76)
		botao.add_theme_font_size_override("font_size", 26)
		botao.pressed.connect(dados[1])
		linha.add_child(botao)
	tela.camada.set_meta("primeiro", linha.get_child(0))
	tela.focar()


## Cobre a tela e devolve a coluna onde entra o conteúdo. "embaixo" é a parte que fica livre.
func _criar_camada(fundo: Color, embaixo: float) -> VBoxContainer:
	fechar_camada()
	permitir_selecao(false)
	get_viewport().gui_release_focus()
	tela.camada = ColorRect.new()
	tela.camada.color = fundo
	tela.camada.z_index = 5  # acima da carta levantada da mão
	tela.add_child(tela.camada)
	if tela.tutorial != null:  # o botão de sair continua à mão por cima das janelas
		tela.tutorial.visible = false
		tela.botao_menu.move_to_front()
		tela.botao_menu.z_index = 6
	tela.revisao.move_to_front()  # aberta, continua por cima da janela nova
	tela.gire.move_to_front()
	tela.por_tela_cheia()
	tela.camada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meio := CenterContainer.new()
	tela.camada.add_child(meio)
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meio.offset_bottom = -embaixo
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Pecas.janela(24))
	meio.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 18)
	painel.add_child(coluna)
	return coluna


func _criar_linha(coluna: VBoxContainer) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	return linha

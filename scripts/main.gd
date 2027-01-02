extends Control
## Tela do jogo: conduz a partida, desenha a mesa e recebe os toques. As regras ficam em regras.gd.
## As partes dela: salas.gd (multijogador), avisos.gd (avisos e tempos) e janelas.gd (escolhas e fim).

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Robo := preload("res://scripts/robo.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Retratos := preload("res://scripts/retratos.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Leque := preload("res://scripts/leque.gd")
const Efeitos := preload("res://scripts/efeitos.gd")
const Menu := preload("res://scripts/menu.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Barras := preload("res://scripts/barras.gd")
const Brilho := preload("res://scripts/brilho.gd")
const Erros := preload("res://scripts/erros.gd")
const Historico := preload("res://scripts/historico.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Rede := preload("res://scripts/rede.gd")
const Conta := preload("res://scripts/conta.gd")
const Visao := preload("res://scripts/visao.gd")
const TelaCheia := preload("res://scripts/tela_cheia.gd")
const Ondas := preload("res://scripts/ondas.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const Pecas := preload("res://scripts/pecas.gd")
const Salas := preload("res://scripts/salas.gd")
const Avisos := preload("res://scripts/avisos.gd")
const Janelas := preload("res://scripts/janelas.gd")
const HUMANO := 0
const ALTO_DO_REGISTRO := 170.0  # 6 linhas
const LARGURA_PAINEL := 250.0  # com muita gente, os painéis ficam mais estreitos
const ESPACO_PAINEL := 16.0
const UMA_LINHA := 8  # com mais quadros que isso, eles ficam pequenos, em duas linhas
const ALTO_COMPACTO := 62.0
const DESCANSO := 250  # milésimos sem aceitar outro toque depois de uma jogada

var regras: Regras = null
var partida := 0  # muda a cada partida, para cancelar jogadas atrasadas
var adversarios := 1
var modo := Regras.CLASSICO
var escolhas := {}  # opções do Critical escolhidas no menu: ajudar_outros, alvo_livre e ajuste_custo
var pausa := Ritmo.PAUSA  # entre as jogadas do computador; nos testes, menor
var sortear_ordem := true  # nos testes, desligado: você começa, e a ordem é a dos lugares
var automatico := false  # nos testes, o computador também joga por você
var historico: Array = []
var cores_do_historico: Array = []  # a cor da carta jogada naquela linha, ou -1
var historico_mostrado := 0  # as últimas linhas esperam o dado parar
var ultima_mostrada: Carta = null
var vez_mostrada := -1
var cor_mostrada := -1
var quantidades: Array = []  # cartas de cada jogador na última vez que a tela mudou
var teclado := false  # mostra a seleção só para quem usa o teclado
var comprando := false  # o jogo está comprando por você
var barras_antes: Array = []  # vida, energia, escudo e roxa de cada jogador na última vez que a tela mudou
var recebeu := false  # a energia da vez acabou de entrar: a próxima espera é curta
var escrita: Tween = null  # espera o dado parar para contar o que aconteceu
var tutorial: Tutorial = null  # só durante o tutorial interativo
var paradas: Tween = null  # as explicações marcadas para esta cena do tutorial
var livre_em := 0  # quando os toques voltam a valer, contra toque duplo
var quadros := {}  # onde está o quadro de cada adversário, para deslizar quando a ordem sai
var apagados := {}  # eliminados cujo quadro já se apagou: ele não volta a acender

var salas := Salas.new(self)
var avisos := Avisos.new(self)
var janelas := Janelas.new(self)
var conta := Conta.new()
var erros := Erros.new()

var dado := Arte.new("dado", Vector2(320, 320))
var mesa := Control.new()
var mao := Leque.new()
var linha_adversarios := Control.new()  # os quadros de cima, na ordem de nesta_linha()
var aviso := Label.new()
var registro := Label.new()
var botao_historico := Button.new()
var revisao := Historico.new()  # a lista inteira
var info := Label.new()
var placar := Label.new()  # a onda e quando chega o próximo bot
var contagem := Label.new()
var emblema := Arte.new("emblema", Vector2(52, 52))
var placa_voce := PanelContainer.new()
var nome_voce := Label.new()
var barras_voce := Barras.new(39.0)
var carta_em := Rect2()  # a carta que está sendo paga: os cristais voam até ela
var espaco_voce := Control.new()
var efeitos := Efeitos.new()
var gire := Label.new()
var botao_passar := Button.new()
var botao_menu := Button.new()
var tela_cheia := TelaCheia.new()  # só aparece no navegador
var camada: Control = null  # o que está por cima da mesa: o menu ou uma janela de janelas.gd
var som := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(erros)  # antes de tudo, para também ouvir o que falhar aqui
	Idiomas.carregar()
	theme = Theme.new()
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", Desenho.OSSO)
	var retratos := Retratos.new()
	retratos.pronta.connect(_mostrar_jogo, CONNECT_ONE_SHOT)
	add_child(retratos)
	for no in [linha_adversarios, dado, mesa, registro, info, placar, contagem, emblema, placa_voce, aviso, mao, botao_historico, botao_passar, botao_menu, efeitos, som, revisao, gire, tela_cheia]:
		add_child(no)
	for no in [mesa, linha_adversarios, placa_voce]:
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 26)
	contagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contagem.add_theme_font_size_override("font_size", 22)
	placar.add_theme_font_size_override("font_size", 20)
	placar.add_theme_constant_override("line_spacing", -2)
	placar.add_theme_color_override("font_color", Desenho.LUZ)
	registro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	registro.add_theme_font_size_override("font_size", 20)
	registro.add_theme_constant_override("line_spacing", 0)
	registro.clip_text = true
	registro.add_theme_color_override("font_color", Desenho.discreto)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 0)
	coluna.add_child(nome_voce)
	espaco_voce.custom_minimum_size.y = 12
	coluna.add_child(espaco_voce)
	coluna.add_child(barras_voce)
	placa_voce.add_child(coluna)
	mao.escolhida.connect(_clicar_carta)
	Pecas.estilizar(botao_passar, "", true)
	botao_passar.pressed.connect(func(): agir(regras.comprar if regras.acumulado > 0 else regras.passar))
	Pecas.estilizar(botao_menu, "DESISTIR")
	botao_menu.pressed.connect(func(): janelas.perguntar_desistir() if tutorial == null else sair_do_tutorial())
	Pecas.estilizar(botao_historico, "HISTORICO")
	botao_historico.pressed.connect(abrir_historico)
	Pecas.estilizar(revisao.fechar, "HISTORICO_FECHAR", true)
	revisao.visibility_changed.connect(por_tela_cheia)
	Pecas.estilizar(tela_cheia, "")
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
	for no in [salas, avisos, janelas]:
		add_child(no)
	conta.servidor = salas.rede.servidor
	add_child(conta)
	erros.site = conta.site()
	abrir_menu()
	_ajustar_tela()
	salas.entrar_pelo_link(Rede.codigo_do_link())


## No navegador, a tela de carregamento (pagina.html) só sai agora, com as cartas prontas.
func _mostrar_jogo() -> void:
	if Brilho.sem_luz:
		erros.anotar("visual", "sem_luz")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.jogoPronto&&window.jogoPronto()")


func _ajustar_tela() -> void:
	gire.visible = size.y > size.x
	if camada != null and camada.has_meta("voltar"):
		janelas.fechar_camada()  # a escolha de cor depende da altura da tela
	atualizar()
	tela_cheia.atualizar()
	por_tela_cheia()


## No canto de cima do menu, ou embaixo do "Desistir" na partida. Some quando cobriria uma janela.
func por_tela_cheia() -> void:
	await get_tree().process_frame  # o menu precisa se arrumar antes
	var lugar := Rect2(size.x - _margem() - tela_cheia.size.x, 16, tela_cheia.size.x, tela_cheia.size.y)
	var cabe := true
	if camada is Menu:
		cabe = not camada.cobre(lugar.grow(8))
	elif camada != null or revisao.visible:
		cabe = false
	elif regras != null and sou_mesa():
		lugar.position = botao_menu.position - Vector2(lugar.size.x + 12, 0)
	elif regras != null:
		lugar.position.y = botao_menu.get_rect().end.y + 12
	tela_cheia.move_to_front()  # os cliques seguem esta ordem, e não o z_index
	tela_cheia.position = lugar.position
	tela_cheia.visible = tela_cheia.jeito != "" and (cabe or gire.visible)


## O tampo é uma pedra lapidada: as faces saem do dado e vão até as bordas.
func _draw() -> void:
	var longe := size.length() * 1.3
	var tons := [Desenho.PEDRA, Desenho.PEDRA_ESCURA, Desenho.PEDRA.darkened(0.1), Desenho.PEDRA_ESCURA, Desenho.PEDRA, Desenho.PEDRA_CLARA]
	for i in 6:
		var de := Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * longe
		var ate := Vector2.from_angle(deg_to_rad(-30 + 60 * i)) * longe
		draw_colored_polygon(PackedVector2Array([_centro(), _centro() + de, _centro() + ate]), tons[i])


func _centro() -> Vector2:
	# A mesa não tem mão embaixo: tudo desce para o meio.
	return Vector2(size.x / 2, size.y / 2 + 50 if sou_mesa() else 292.0)


## Este aparelho só mostra o jogo.
func sou_mesa() -> bool:
	return regras != null and regras.mesas.has(HUMANO)


## Celulares compridos têm câmera e cantos redondos nas pontas.
func _margem() -> float:
	return 60.0 if size.x > size.y * 1.9 else 24.0


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton or evento is InputEventScreenTouch:
		teclado = false
	elif evento is InputEventKey and evento.pressed:
		teclado = true
		if evento.is_action("ui_cancel") and camada != null and camada.has_meta("voltar"):
			voltar()
			get_viewport().set_input_as_handled()


## Deixa o teclado pronto na primeira opção útil: botão da janela, carta que serve ou monte.
## A seleção só aparece para quem está usando o teclado.
func focar() -> void:
	if revisao.visible:
		revisao.fechar.grab_focus(not teclado)
		return
	if camada != null:
		camada.get_meta("primeiro").grab_focus(not teclado)
		return
	if not minha_vez():
		return
	for visual in mao.get_children():
		if visual.focus_mode == Control.FOCUS_ALL:
			visual.grab_focus(not teclado)
			return
	mesa.get_child(0).grab_focus(not teclado)


# --- Partida ---

func nova_partida(quantidade: int, novo_modo := Regras.CLASSICO, novas_escolhas := {}) -> void:
	preparar_partida(quantidade, novo_modo, novas_escolhas)
	dar_nomes()
	regras.iniciar(adversarios + 1)
	janelas.fechar_camada()
	seguir()


func preparar_partida(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	_tirar_tutorial()
	adversarios = quantidade
	modo = novo_modo
	escolhas = novas_escolhas
	limpar_partida()
	regras.modo = modo
	regras.rolar_sozinho = false
	regras.com_ordem = sortear_ordem
	regras.ajudar_outros = escolhas.get("ajudar_outros", true)
	regras.alvo_livre = escolhas.get("alvo_livre", true)
	regras.ajuste_custo = clampi(escolhas.get("ajuste_custo", 0), -Numeros.AJUSTE_MAXIMO, Numeros.AJUSTE_MAXIMO)
	regras.contou.connect(registrar)
	regras.destaque.connect(func(nome, jogador, total): avisos.eventos.append(avisos.anotar(nome, jogador, total)))
	regras.rolou.connect(func(d20, bonus, tipo, jogador): avisos.eventos.append([tipo, jogador, bonus, d20]))
	regras.gastou.connect(func(jogador, quanto): avisos.eventos.append(["gasto", jogador, quanto]))
	regras.sentou.connect(_batizar)
	if salas.rede.ligada:
		salas.preparar()


## Os computadores ganham nomes sorteados. No tutorial, não: lá é sempre a Bia.
func dar_nomes() -> void:
	var pessoas: Array = salas.presentes if salas.rede.ligada else range(adversarios + 1).map(func(lugar): return 1 if lugar == HUMANO else 0)
	var apelidos: Array = salas.rede.apelidos() if salas.rede.ligada else []
	if regras.robos.is_empty():
		regras.robos = Visao.sortear_robos(pessoas, apelidos, _conhecidos())
	regras.nomes = Visao.nomes(pessoas, HUMANO, apelidos, regras.mesas, regras.robos)


func _conhecidos() -> Array:
	return salas.conhecidos + [salas.rede.nome.replace("{", "").replace("}", "")]


## Um bot novo chegou: ganha um número, mesmo no lugar de outro. No tutorial, eles têm nome: depois da Bia, vem o Caio.
func _batizar(lugar: int) -> void:
	if regras.robos.is_empty():
		if regras.onda > 1:
			regras.nomes[lugar] = Visao.COMPUTADOR[lugar]
		return
	if lugar >= regras.robos.size():
		regras.robos.resize(lugar + 1)
		regras.nomes.resize(lugar + 1)
	regras.robos[lugar] = Visao.proximo_numero(regras.robos)
	regras.nomes[lugar] = Visao.nome_do_robo(regras.robos[lugar])
	if salas.rede.ligada:
		salas.contar_lugares()


func limpar_partida() -> void:
	partida += 1
	barras_antes = []
	recebeu = false
	historico.clear()
	cores_do_historico.clear()
	historico_mostrado = 0
	revisao.limpar()
	avisos.limpar()
	efeitos.limpar()
	ultima_mostrada = null
	vez_mostrada = -1
	cor_mostrada = -1
	quantidades = []
	quadros.clear()
	comprando = false
	livre_em = 0
	salas.limpar()
	regras = Regras.new()


## Mostra a mesa e espera: uma pessoa jogar ou, depois da pausa, o próximo passo automático.
func seguir() -> void:
	var aprendeu := tutorial != null and tutorial.terminou()
	if aprendeu:
		comprando = false
	else:
		ver_se_compra()
	atualizar()
	var reacao := avisos.espera_da_reacao()
	avisos.mostrar_eventos()
	salas.aguardando = salas.convidado_da_vez()
	salas.guardar_partida()  # antes das visões: ninguém vê uma jogada que o servidor não tenha
	salas.enviar_visoes()
	if salas.rede.ligada and regras.vencedor >= 0:
		salas.rede.terminar()
	# No multijogador, quem é eliminado assiste até o fim.
	var acabou := aprendeu or regras.vencedor >= 0 or (not regras.vivo(HUMANO) and not salas.rede.ligada)
	if not acabou and minha_resposta():
		janelas.pedir_resposta(reacao)
		return
	if not acabou and minha_vez() and not comprando:
		avisos.dado_rolou = false
		return
	if salas.aguardando >= 0:
		avisos.dado_rolou = false
		return
	var esta_partida := partida
	var espera := espera_do_fim() if acabou and not aprendeu else pausa * _calma()
	recebeu = false
	avisos.dado_rolou = false
	await get_tree().create_timer(espera, false).timeout  # no tutorial, congela junto com a cena
	while esta_partida == partida and tutorial != null and tutorial.faltam > 0:
		await get_tree().process_frame
	if esta_partida != partida:
		return
	if acabou:
		janelas.abrir_fim()
		return
	if regras.falta_ordem:
		regras.comecar()
	elif regras.falta_rolar:
		regras.rolar_vez()
		recebeu = not regras.falta_rolar
	elif regras.falta_combo():
		regras.continuar_combo()
	elif comprando:
		regras.comprar()
	elif tutorial != null:
		tutorial.jogar_outro()
	else:
		Robo.jogar(regras)
	seguir()


## Sem nenhuma carta que sirva, o jogo compra por você e avisa.
func ver_se_compra() -> void:
	comprando = minha_vez() and regras.comprada == null and regras.cartas_jogaveis().is_empty()
	if comprando:
		avisos.eventos.append(["DRAW", HUMANO, 1])


## Quanto a pausa cresce para dar tempo de ver tudo.
func _calma() -> float:
	if regras.falta_rolar and regras.dado_da_vez > 0:
		return (Ritmo.ROLAR_VEZ + 0.3) / Ritmo.PAUSA
	if recebeu:
		return maxf(Ritmo.RESPIRO, avisos.cena) / Ritmo.PAUSA
	return maxf(1.0, avisos.cena / Ritmo.PAUSA)


func espera_do_fim() -> float:
	return pausa * _calma() if avisos.dado_rolou else minf(pausa, Ritmo.FIM)


func minha_vez() -> bool:
	return regras != null and regras.vencedor < 0 and regras.vez == HUMANO and not regras.falta_ordem and not regras.falta_rolar and regras.pendente.is_empty() and regras.combo.is_empty() and regras.vivo(HUMANO) and not automatico and not salas.esperando


## Alguém usou um efeito em você, e você tem como responder.
func minha_resposta() -> bool:
	return regras != null and not regras.pendente.is_empty() and regras.pendente.respondendo == HUMANO and not automatico and not salas.esperando


func agir(acao: Callable) -> void:
	if camada != null or comprando or not minha_vez() or not salas.online():
		return
	if salas.convidado():
		salas.pedir(acao)
	elif acao.call():
		descansar()
		seguir()


## Logo depois de uma jogada as cartas mudam de lugar: um toque duplo não pode jogar outra.
func descansar() -> void:
	livre_em = Time.get_ticks_msec() + DESCANSO


func em_descanso() -> bool:
	return not salas.online() or Time.get_ticks_msec() < livre_em


## No tutorial, só vale a carta da lição.
func _pode_jogar(carta: Carta) -> bool:
	return regras.pode_jogar(carta) and (tutorial == null or carta == tutorial.carta())


func _clicar_carta(carta: Carta) -> void:
	if camada != null or revisao.visible or em_descanso() or not minha_vez() or not _pode_jogar(carta) or (tutorial != null and tutorial.faltam > 0):
		return
	if carta.eh_coringa():
		janelas.abrir_cores(carta)
	else:
		janelas.oferecer_efeito(carta, -1)


# --- Histórico ---

## Uma linha nova. As cartas jogadas guardam a cor, para se destacarem na lista.
func registrar(chave: String, jogador: int, dados: Dictionary) -> void:
	historico.append(regras.narrar(chave, jogador, dados))
	cores_do_historico.append(dados.get("cor", dados.carta.cor) if dados.has("carta") else -1)


func registrar_texto(texto: String) -> void:
	historico.append(texto)
	cores_do_historico.append(-1)


func _escrever_registro(quantas: int) -> void:
	historico_mostrado = mini(quantas, historico.size())
	# As últimas linhas que couberem entre o botão e a sua placa.
	for quantas_cabem in [3, 2, 1]:
		registro.text = "\n".join(historico.slice(0, historico_mostrado).slice(-quantas_cabem))
		if registro.get_line_count() * registro.get_line_height() <= ALTO_DO_REGISTRO:
			break
	registro.size.y = ALTO_DO_REGISTRO  # um texto maior, de antes, pode ter esticado
	revisao.atualizar(historico, cores_do_historico, historico_mostrado)


func abrir_historico() -> void:
	revisao.abrir()
	gire.move_to_front()
	focar()


# --- Tutorial interativo ---

func iniciar_tutorial(qual: String) -> void:
	var roteiro: Dictionary = Tutorial.ROTEIROS[qual]
	var jogadores: int = roteiro.get("jogadores", 2)
	preparar_partida(jogadores - 1, roteiro.modo, {"ajudar_outros": false})  # as amarelas só perguntam por você
	regras.com_ordem = false
	regras.iniciar(roteiro.get("pessoas", jogadores))
	tutorial = Tutorial.new()
	add_child(tutorial)
	tutorial.preparar(regras, qual)
	Pecas.estilizar(tutorial.botao, "TUTORIAL_PROXIMO", true)
	tutorial.botao.custom_minimum_size = Vector2(170, 76)
	tutorial.botao.add_theme_font_size_override("font_size", 26)
	tutorial.botao.pressed.connect(_continuar_tutorial)
	for no in [botao_menu, tela_cheia]:
		no.process_mode = Node.PROCESS_MODE_ALWAYS  # valem também com a cena congelada
	janelas.fechar_camada()
	atualizar()
	var arte := Arte.new("dado", Vector2(220, 220))
	arte.texto = "20"
	arte.pintar(Desenho.CORES[regras.cor_ativa])
	janelas.abrir_camada("TUTORIAL_%s_NOME" % qual.to_upper(), "TUTORIAL_%s_ABERTURA" % qual.to_upper(), [["TUTORIAL_COMECAR", _comecar_tutorial, true]], arte, Color(Desenho.NOITE, 0.6))


func _comecar_tutorial() -> void:
	janelas.fechar_camada()
	descansar()
	seguir()


func _tirar_tutorial() -> void:
	if tutorial != null:
		if paradas != null:
			paradas.kill()
		get_tree().paused = false
		tutorial.queue_free()
		tutorial = null
		botao_menu.z_index = 0


## Volta para a lista de tutoriais, na aba deste modo, ou vai escolher uma partida de verdade.
func sair_do_tutorial(jogar := false) -> void:
	var qual := modo
	abrir_menu()
	camada.paginas_ajuda.depois_do_tutorial(qual, jogar)


## Marca onde a cena vai congelar para explicar o que está na tela.
func marcar_paradas() -> void:
	var marcadas := tutorial.marcar(avisos.eventos, avisos.chegada, avisos.espera_dos_dados(), avisos.espera_do_premio(), avisos.espera_das_chegadas())
	if marcadas.is_empty():
		return
	tutorial.visible = false  # a lição vem depois da explicação
	avisos.cena = maxf(avisos.cena, marcadas[-1][0] + 0.3)
	paradas = create_tween()
	var antes := 0.0
	for parada in marcadas:
		paradas.tween_interval(parada[0] - antes)
		paradas.tween_callback(_explicar.bind(parada[1], parada[2]))
		antes = parada[0]


func _explicar(qual: int, dados: Dictionary) -> void:
	var area := Rect2()
	match tutorial.roteiro.paradas[qual][4]:
		"voce":
			area = Rect2(placa_voce.position, placa_voce.size)
		"bia":
			area = linha_adversarios.get_child(0).get_global_rect()
		"caio":
			area = linha_adversarios.get_child(1).get_global_rect()
		"monte":
			area = Rect2(_lugar_do_monte(), CartaVisual.TAMANHO)
		"cor":
			area = Rect2(emblema.position, emblema.size)
	get_tree().paused = true
	tutorial.size = size
	tutorial.explicar(qual, dados, area)
	if teclado:
		tutorial.botao.grab_focus()


func _continuar_tutorial() -> void:
	if not tutorial.explicando:
		return
	tutorial.lida()
	get_tree().paused = false
	if tutorial.faltam == 0:
		descansar()  # um toque duplo no Próximo não pode jogar a carta que está embaixo
		_mostrar_licao()
		focar()


## O balão só aparece quando a pessoa pode jogar.
func _mostrar_licao() -> void:
	tutorial.size = size
	tutorial.visible = false
	if camada != null or comprando or not minha_vez():
		return
	for visual in mao.visuais:
		if visual.carta == tutorial.carta():
			tutorial.mostrar(Rect2(_margem(), _centro().y - 160, size.x / 2 - 306 - _margem(), 250), visual)


## Perto da placa de cada um, sem cobrir as barras.
func lugar_do_saldo(jogador: int) -> Vector2:
	if jogador == HUMANO:
		return placa_voce.position + Vector2(placa_voce.size.x + 62, 48)
	return _assento(jogador) + Vector2(0, 106 if not _compacto() else 20)


func frase(chave: String, jogador: int, dados := {}) -> String:
	return Idiomas.frase(chave, jogador, regras.nomes[jogador], dados)


# --- Desenho da partida ---

func atualizar() -> void:
	queue_redraw()
	# De onde sai a carta jogada: do lugar dela na mão ou do painel do adversário.
	var de_quem := maxi(vez_mostrada, 0)
	for evento in avisos.eventos.filter(avisos.eh_reacao):
		de_quem = evento[1]  # a carta do topo é a de quem respondeu, fora da vez
	var origem := _assento(de_quem) - CartaVisual.TAMANHO / 2
	var trocou := regras != null and ultima_mostrada != null and ultima_mostrada != regras.topo()
	avisos.preparo = Ritmo.voo(Barras.cristais_do_gasto(avisos.gasto_de(de_quem))) if trocou else 0.0
	if avisos.preparo > 0 and de_quem != HUMANO:
		origem.y += 86 if _compacto() else 118  # embaixo do quadro, para não cobrir as barras
	efeitos.tirar_cristais()
	if regras != null:
		for visual in mao.get_children():
			if visual.carta == regras.topo():
				origem = visual.position
	if avisos.preparo > 0 and de_quem == HUMANO:
		origem.y -= 50  # acima da mão, que já se fecha embaixo dela
	carta_em = Rect2(origem + CartaVisual.TAMANHO / 2 - Vector2(13, 10), Vector2(26, 20))
	for no in [linha_adversarios, mesa]:
		for filho in no.get_children():
			no.remove_child(filho)
			filho.queue_free()
	for no in [dado, mao, aviso, registro, info, contagem, emblema, placa_voce, botao_menu]:
		no.visible = regras != null
	placar.visible = regras != null and regras.tem_ondas()
	if sou_mesa():
		mao.visible = false
		placa_voce.visible = false
	registro.visible = regras != null and tutorial == null  # o balão usa este lugar
	botao_historico.visible = registro.visible
	botao_passar.visible = tutorial == null and minha_vez() and (regras.comprada != null or regras.acumulado > 0)
	efeitos.size = size
	efeitos.meio = _centro().y - 7
	if regras == null:
		efeitos.limpar()
		return
	botao_passar.text = Idiomas.texto("COMPRAR_TOTAL", {"total": regras.acumulado}) if regras.acumulado > 0 else Idiomas.texto("PASSAR")
	avisos.chegada = avisos.preparo + Ritmo.JOGAR if trocou else 0.0
	avisos.cena = avisos.chegada
	avisos.reacao_em = avisos.chegada
	# Primeiro a reação inteira; só depois o dado, as barras e os outros avisos.
	if avisos.eventos.any(avisos.eh_reacao) and avisos.eventos.any(func(e): return not e[0] in avisos.SEM_AVISO and not avisos.eh_reacao(e)):
		avisos.chegada += Ritmo.REACAO
	var mudou_vez := vez_mostrada != regras.vez or avisos.eventos.any(func(e): return e[0] == "ORDEM")
	_mostrar_adversarios(mudou_vez)
	_mostrar_mesa(origem, de_quem)
	_mostrar_mao()
	_mostrar_textos(mudou_vez)
	_mostrar_compras()
	if regras.tem_vida():
		barras_antes = range(regras.maos.size()).map(func(j): return Barras.ler(regras, j))
	vez_mostrada = regras.vez
	if tutorial != null:
		_mostrar_licao()
	focar()


func escrever_aviso() -> void:
	aviso.text = _texto_aviso()
	_centrar_aviso()


func _centrar_aviso() -> void:
	aviso.size = aviso.get_combined_minimum_size()
	aviso.position = Vector2((size.x - aviso.size.x) / 2, _centro().y + 118)
	aviso.pivot_offset = aviso.size / 2


func _mostrar_textos(mudou_vez: bool) -> void:
	var margem := _margem()
	var minha := minha_vez()
	escrever_aviso()
	aviso.add_theme_color_override("font_color", Desenho.NOITE if minha else Desenho.OSSO)
	aviso.add_theme_stylebox_override("normal", Desenho.placa(Desenho.LUZ if minha else Desenho.NOITE, 12, Desenho.NOITE, 3, 24, 4))
	_centrar_aviso()
	if mudou_vez and minha:
		_pulsar(aviso)
	botao_historico.position = Vector2(margem, _centro().y - 144)
	botao_historico.size = Vector2(170, 58)
	registro.position = botao_historico.position + Vector2(0, 66)
	registro.size = Vector2(size.x / 2 - 306 - margem, ALTO_DO_REGISTRO)
	if escrita != null:
		escrita.kill()
	escrita = create_tween()
	var espera := maxf(avisos.espera_dos_dados(), avisos.espera_do_premio())
	if espera > 0:
		escrita.tween_interval(espera)
		escrita.tween_callback(_escrever_registro.bind(historico.size()))
	else:
		escrita.kill()
		_escrever_registro(historico.size())
	registro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var quantidade: int = regras.maos[HUMANO].size()
	nome_voce.text = Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[HUMANO]})
	placa_voce.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE, 12, _borda(quantidade, minha or (regras.falta_rolar and regras.vez == HUMANO)), 3, 16, 8))
	var critical := regras.tem_vida()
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
	if regras.jogadores() > 2:
		info.text += "\n" + Idiomas.texto("SENTIDO_DIREITA" if regras.sentido == 1 else "SENTIDO_ESQUERDA")
	info.position = _centro() + Vector2(180, -36)
	if regras.tem_ondas():
		var falta := Ondas.falta(regras)
		placar.text = Idiomas.texto("PLACAR_ONDA", {"onda": regras.onda, "total": regras.derrotados})
		placar.text += "\n" + (Idiomas.contar("PLACAR_FALTA", falta) if falta > 0 else "")
		placar.position = _centro() + Vector2(180, -148)
	contagem.text = Idiomas.contar("CARTAS", regras.monte.size())
	contagem.position = _centro() + Vector2(-292, 88)
	contagem.size = Vector2(130, 30)
	botao_passar.position = _centro() + Vector2(180, 38)
	botao_passar.size = Vector2(190, 66)
	botao_menu.text = "TUTORIAL_SAIR" if tutorial != null else ("MENU" if sou_mesa() else "DESISTIR")
	botao_menu.size = Vector2(150 if tutorial == null else 250, 66)
	# Com mais de 3 painéis, a linha de cima é toda deles e o botão desce.
	var alto := 14.0 if nesta_linha().size() <= 3 else 150.0
	botao_menu.position = Vector2(size.x - margem - botao_menu.size.x, size.y - 80 if sou_mesa() else alto)


## Acesa para quem está na vez; vermelha para quem está com 1 carta.
func _borda(quantidade: int, da_vez: bool) -> Color:
	if quantidade == 1 and regras.zerar_vence():
		return Desenho.CORES[0]
	return Desenho.LUZ if da_vez else Desenho.PEDRA_CLARA


## Meio do lugar de cada jogador na tela.
func _assento(jogador: int) -> Vector2:
	if jogador == HUMANO:
		return Vector2(size.x / 2, size.y - 90)
	var linha := nesta_linha()
	var qual := maxi(linha.find(jogador), 0)
	var cabem := _por_linha()
	var nesta := mini(cabem, linha.size() - qual / cabem * cabem)  # quantos há na linha de cima ou na de baixo
	var x := size.x / 2 + (qual % cabem - (nesta - 1) / 2.0) * (_largura_painel() + _espaco_painel())
	return Vector2(x, 14 + (qual / cabem + 0.5) * ALTO_COMPACTO + qual / cabem * 6 if _compacto() else 76.0)


## Muitos quadros, como na Sobrevivência com 4 pessoas: pequenos e em duas linhas.
func _compacto() -> bool:
	return nesta_linha().size() > UMA_LINHA


func _por_linha() -> int:
	var quantos := maxi(nesta_linha().size(), 1)
	return ceili(quantos / 2.0) if quantos > UMA_LINHA else quantos


func _largura_painel() -> float:
	var quantos := _por_linha()
	return minf(LARGURA_PAINEL, floorf((size.x - _margem() * 2 - _espaco_painel() * (quantos - 1)) / quantos))


func _espaco_painel() -> float:
	return ESPACO_PAINEL if nesta_linha().size() <= 4 else 10.0


## Quem aparece na linha de cima: todos, menos você e as mesas, na ordem em que jogam depois de você.
## Enquanto os dados da ordem rolam, na ordem dos lugares, para não contar o resultado. Nas ondas, o bot que caiu dá lugar aos outros.
func nesta_linha() -> Array:
	if regras == null:
		return []
	var todos := regras.roda() if not regras.falta_ordem else range(regras.maos.size())
	var eu := todos.find(HUMANO)
	return (todos.slice(eu + 1) + todos.slice(0, maxi(eu, 0))).filter(func(j): return not regras.mesas.has(j) and not (regras.tem_ondas() and regras.times[j] == Regras.BOTS and apagados.has(j) and not regras.vivo(j)))


## Nas salas, chegaram lugares novos no fim da roda. Para um convidado, que é sempre o 0, os de antes dele mudam de número.
func mudar_lugares(antes: int, agora: int, eu: int) -> void:
	var novo := func(j: int) -> int: return posmod((j + eu) % antes - eu, agora)
	var velhas := [quantidades, barras_antes]
	quantidades = range(agora).map(func(_j): return 0) if not velhas[0].is_empty() else []
	barras_antes = range(agora).map(func(_j): return []) if not velhas[1].is_empty() else []
	for j in antes:
		if j < velhas[0].size():
			quantidades[novo.call(j)] = velhas[0][j]
		if j < velhas[1].size():
			barras_antes[novo.call(j)] = velhas[1][j]
	var fora := apagados.keys().filter(func(j): return j < antes).map(novo)
	apagados.clear()
	for j in fora:
		apagados[j] = true
	if vez_mostrada >= 0:
		vez_mostrada = novo.call(vez_mostrada)


## Os adversários recebem cartas viradas saindo do monte. As suas são animadas em leque.gd.
func _mostrar_compras() -> void:
	var novas := []
	for jogador in regras.maos.size():
		novas.append(regras.maos[jogador].size())
		var tinha: int = quantidades[jogador] if jogador < quantidades.size() else 0  # um bot pode ter chegado agora
		var ganhou: int = novas[jogador] - tinha
		if regras.quem_joga_compra() or not regras.zerar_vence():  # quem joga a carta já compra, e a conta acima vem com uma a menos
			for evento in avisos.eventos:
				if evento[0] in ["+2", "+4", "+7"] and evento[1] == jogador:
					ganhou = evento[2]
		var saida := _mostrar_perdidas(jogador) if jogador != HUMANO else avisos.tempo_das_perdidas(HUMANO)
		if ganhou > 0:
			var ate: float = avisos.chegada + saida + minf((ganhou - 1) * Ritmo.ENTRE_COMPRAS, 1.6) + Ritmo.COMPRAR
			avisos.cena = maxf(avisos.cena, ate + 0.6)
			if not quantidades.is_empty():
				efeitos.contar("+" + str(ganhou), Desenho.LATAO, -1, lugar_do_saldo(jogador), ate - 0.2)
		if jogador == HUMANO:
			continue
		for i in clampi(ganhou, 0, 4):
			var verso := Pecas.carta_parada(null)
			verso.position = _lugar_do_monte()
			verso.modulate.a = 0.0
			efeitos.add_child(verso)
			var destino := _assento(jogador) - CartaVisual.TAMANHO / 2 + Vector2(i * 24, 0)
			var voo := verso.create_tween()
			voo.tween_interval(avisos.chegada + saida + i * Ritmo.ENTRE_COMPRAS)
			voo.tween_property(verso, "modulate:a", 1.0, 0.05)
			voo.tween_property(verso, "position", destino, Ritmo.COMPRAR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			voo.parallel().tween_property(verso, "scale", Vector2(0.45, 0.45), Ritmo.COMPRAR)
			voo.tween_property(verso, "modulate:a", 0.0, 0.2)
			voo.tween_callback(verso.queue_free)
	quantidades = novas


## Um -2 ou -4 tirou cartas deste jogador: elas voam, viradas, até o descarte. Devolve quanto isso leva.
func _mostrar_perdidas(jogador: int) -> float:
	var total := avisos.perdidas(jogador)
	if total == 0:
		return 0.0
	for i in total:
		var verso := Pecas.carta_parada(null)
		verso.scale = Vector2(0.45, 0.45)
		verso.position = _assento(jogador) - CartaVisual.TAMANHO / 2 + Vector2((i - (total - 1) / 2.0) * 34, 0)
		verso.modulate.a = 0.0
		efeitos.add_child(verso)
		var voo := verso.create_tween()
		voo.tween_interval(avisos.chegada + i * Ritmo.ENTRE_COMPRAS)
		voo.tween_property(verso, "modulate:a", 1.0, 0.1)
		voo.tween_property(verso, "position", _centro() - CartaVisual.TAMANHO / 2, Ritmo.COMPRAR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		voo.tween_property(verso, "modulate:a", 0.0, 0.2)
		voo.tween_callback(verso.queue_free)
	var leva := avisos.tempo_das_perdidas(jogador)
	avisos.cena = maxf(avisos.cena, avisos.chegada + leva + 0.6)
	efeitos.contar("-" + str(total), Desenho.ESTANHO, -1, lugar_do_saldo(jogador), avisos.chegada + 0.1)
	return leva


func _lugar_do_monte() -> Vector2:
	return _centro() + Vector2(-226, 0) - CartaVisual.TAMANHO / 2


func _pulsar(no: Control) -> void:
	no.create_tween().tween_property(no, "scale", Vector2.ONE, 0.4).from(Vector2(1.08, 1.08)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _encher(barras: Barras, jogador: int) -> void:
	var premio := avisos.espera_do_premio() if regras.tem_ondas() and regras.times[jogador] == Regras.PESSOAS else 0.0
	var rola := avisos.rola_mana(jogador)
	var antes: Array = barras_antes[jogador] if jogador < barras_antes.size() else []
	# Fora dos dados grandes, só o do começo da vez dá mana, e quem ganha é o jogador da vez.
	var voos := barras.mostrar(Barras.ler(regras, jogador), antes, {"dado": avisos.espera_do_dado(), "roxa": avisos.espera_da_roxa(), "premio": premio, "gasto": avisos.gasto_de(jogador), "voam": rola or jogador == regras.vez, "estouram": avisos.perdeu_mana(jogador)})
	for voo in voos:
		var na_barra := barras.lugar_do_cristal.bind(voo.lugar)
		var cor: Color = Desenho.ROXO if voo.roxo else Desenho.CORES[1].lightened(0.12)
		if voo.faz == "estoura":
			efeitos.estourar_cristal(cor, voo.espera, na_barra)
			avisos.cena = maxf(avisos.cena, voo.espera + Ritmo.ESTOURO)
		elif voo.faz == "sai":
			efeitos.voar_cristal(cor, true, voo.espera, na_barra, func(): return get_global_transform() * carta_em)
		else:
			var do_dado := efeitos.lugar_do_dado.bind(voo.roxo) if rola else _lugar_do_dadinho.bind(jogador)
			efeitos.voar_cristal(cor, false, voo.espera, do_dado, na_barra)
			avisos.cena = maxf(avisos.cena, voo.espera + Ritmo.VOO + 0.4)


func _lugar_do_dadinho(jogador: int) -> Rect2:
	return get_global_transform() * Rect2(lugar_do_saldo(jogador) - Vector2(13, 10), Vector2(26, 20))


func _texto_aviso() -> String:
	if regras.vencedor >= 0:
		return Idiomas.texto("FIM_DE_JOGO")
	var ausente := salas.quem_faz_esperar()
	if ausente >= 0:
		var falta := salas.rede.falta(ausente)
		var tempo := "%d:%02d" % [falta / 60, falta % 60]
		if ausente == salas.rede.lugar:
			return Idiomas.texto("SEM_CONEXAO", {"tempo": tempo})
		return Idiomas.texto("ESPERA_VOLTAR", {"jogador": regras.nomes[posmod(ausente - salas.rede.lugar, salas.presentes.size())], "tempo": tempo})
	if minha_resposta():
		return Idiomas.texto("RESPONDA_EFEITO")
	if not regras.pendente.is_empty():
		return Idiomas.texto("ESPERA_RESPOSTA", {"jogador": regras.nomes[regras.pendente.respondendo]})
	if regras.falta_ordem:
		return Idiomas.texto("ROLANDO_ORDEM")
	if regras.falta_rolar and regras.vez == HUMANO:
		return Idiomas.texto("ROLANDO_ENERGIA")
	if not minha_vez():
		return Idiomas.texto("VEZ_DE", {"jogador": regras.nomes[regras.vez]})
	if comprando:
		return Idiomas.texto("COMPRANDO")
	if tutorial != null:  # comprar e passar estão travados
		return Idiomas.texto("SUA_VEZ")
	if regras.acumulado > 0:
		return Idiomas.texto("RESPONDA", {"total": regras.acumulado})
	if regras.comprada != null:
		return Idiomas.texto("COMPRADA_SERVE")
	return Idiomas.texto("SUA_VEZ")


func _mostrar_adversarios(mudou_vez: bool) -> void:
	var largura := _largura_painel()
	var estreito := nesta_linha().size() > 4
	var compacto := _compacto()
	var dentro := largura - (20 if estreito else 28)
	for jogador in nesta_linha():
		var quantidade: int = regras.maos[jogador].size()
		var da_vez: bool = regras.vez == jogador and regras.vencedor < 0 and not regras.falta_ordem
		var amigo: bool = regras.amigos(HUMANO, jogador)  # o quadro dele é verde
		var painel := PanelContainer.new()
		painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE if not amigo else Desenho.FUNDAS[2], 14, _borda(quantidade, da_vez) if da_vez or not amigo else Desenho.CORES[2], 4 if da_vez or quantidade == 1 else 3, 10 if estreito else 14, 8 if not compacto else 4))
		painel.custom_minimum_size.x = largura
		painel.pivot_offset = Vector2(largura / 2, 55 if not compacto else 30)
		painel.position = Vector2(_assento(jogador).x - largura / 2, 14 if not compacto else _assento(jogador).y - ALTO_COMPACTO / 2)
		var coluna := VBoxContainer.new()
		coluna.add_theme_constant_override("separation", 2)
		var nome := Label.new()
		nome.text = regras.nomes[jogador] if estreito else Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[jogador]})
		nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.custom_minimum_size.y = 34 if not compacto else 24  # igual para todos: a letra menor não desalinha as barras
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caber(nome, 24 if not compacto else 18, dentro - (44 if compacto else 0))
		if da_vez:
			nome.add_theme_color_override("font_color", Desenho.LUZ)
		var cartas := HBoxContainer.new()
		cartas.alignment = BoxContainer.ALIGNMENT_CENTER
		cartas.add_theme_constant_override("separation", 8 if estreito else -10)
		# No painel estreito, uma carta e o número. No largo, todas as cartas.
		for i in mini(quantidade, 1 if estreito else 14):
			var verso := Panel.new()
			verso.custom_minimum_size = Vector2(25, 36) if not compacto else Vector2(13, 18)
			verso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			verso.add_theme_stylebox_override("panel", Desenho.placa(Desenho.AMEIXA, 5 if not compacto else 3, Desenho.LATAO, 2))
			cartas.add_child(verso)
		if estreito and quantidade > 0:
			cartas.add_child(Pecas.criar_texto(str(quantidade), 26 if not compacto else 18))
		if compacto:  # as cartas ficam ao lado do nome
			var alto := HBoxContainer.new()
			nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cartas.add_theme_constant_override("separation", 4)
			alto.add_child(nome)
			alto.add_child(cartas)
			coluna.add_child(alto)
		else:
			coluna.add_child(nome)
			coluna.add_child(cartas)
		var critical := regras.tem_vida()
		var baixo: Control = Barras.new(33.0 if not compacto else 24.0) if critical else Control.new()
		if not critical:
			baixo.custom_minimum_size.y = 12
		coluna.add_child(baixo)
		if not regras.vivo(jogador):
			nome.text = Idiomas.texto("MAO_FORA", {"jogador": regras.nomes[jogador]})
			caber(nome, 24 if not compacto else 18, dentro)
			cartas.custom_minimum_size.y = 36 if not compacto else 0
		painel.add_child(coluna)
		linha_adversarios.add_child(painel)
		if quadros.has(jogador) and avisos.eventos.any(func(e): return e[0] == "ORDEM"):
			painel.create_tween().tween_property(painel, "position", painel.position, Ritmo.TROCAR).from(quadros[jogador]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		quadros[jogador] = painel.position
		if critical:
			_encher(baixo, jogador)
		# Os quadros são refeitos a cada mudança. Só na primeira vez o de quem morreu espera o dado parar.
		if regras.vivo(jogador):
			apagados.erase(jogador)
		elif apagados.has(jogador):
			painel.modulate.a = 0.45
		else:
			var apagar := painel.create_tween()
			apagar.tween_interval(avisos.espera_do_dado())
			apagar.tween_property(painel, "modulate:a", 0.45, 0.01)
			apagar.tween_callback(func(): apagados[jogador] = true)
		if da_vez and mudou_vez:
			_pulsar(painel)


func _mostrar_mesa(origem: Vector2, de_quem: int) -> void:
	dado.position = _centro() - dado.size / 2
	dado.sentido = regras.sentido if regras.jogadores() > 2 else 0
	dado.queue_redraw()
	if cor_mostrada != regras.cor_ativa:
		dado.pintar(Desenho.CORES[regras.cor_ativa], cor_mostrada >= 0)
		cor_mostrada = regras.cor_ativa
	var pode_comprar := minha_vez() and regras.comprada == null and (tutorial == null or comprando)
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
			var destino := topo.position
			topo.position = origem
			var saida := avisos.preparo
			if saida > 0:  # espera os cristais, e pulsa quando eles chegam
				var tamanho := Vector2.ONE if de_quem == HUMANO else Vector2(0.7, 0.7)
				topo.scale = tamanho
				topo.z_index = 1
				var receber := topo.create_tween()
				if de_quem != HUMANO:
					receber.tween_property(topo, "modulate:a", 1.0, 0.15).from(0.0)
				receber.tween_interval(saida - (0.15 if de_quem != HUMANO else 0.0) - 0.16)
				receber.tween_property(topo, "scale", tamanho * 1.1, 0.08)
				receber.tween_property(topo, "scale", tamanho, 0.08)
			else:
				topo.rotation_degrees = -12
			var voo := topo.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			voo.tween_property(topo, "position", destino, Ritmo.JOGAR).set_delay(saida)
			voo.tween_property(topo, "rotation", 0.0, Ritmo.JOGAR).set_delay(saida)
			# Levanta no meio do caminho e pousa.
			voo.tween_property(topo, "scale", Vector2(1.2, 1.2), Ritmo.JOGAR / 2).set_delay(saida)
			voo.tween_property(topo, "scale", Vector2.ONE, Ritmo.JOGAR / 2).set_delay(saida + Ritmo.JOGAR / 2)
			var especial: bool = regras.topo().tipo != Carta.Tipo.NUMERO
			voo.chain().tween_callback(som.play)
			voo.tween_callback(efeitos.bater.bind(_centro(), Desenho.CORES[regras.cor_ativa], especial))
		ultima_mostrada = regras.topo()


func _clicar_monte() -> void:
	if not em_descanso() and tutorial == null:
		agir(regras.comprar)


func _carta_da_mesa(carta: Carta) -> CartaVisual:
	var visual := Pecas.carta_parada(carta)
	visual.position = _centro() - CartaVisual.TAMANHO / 2
	mesa.add_child(visual)
	return visual


## Só na sua vez: antes dela, o dado ainda vai mudar a mana. No tutorial, só a carta da lição chama a atenção.
func _mana_paga(carta: Carta) -> bool:
	return minha_vez() and regras.pode_ativar(carta) and (tutorial == null or carta == tutorial.carta())


func _mostrar_mao() -> void:
	var cartas: Array = regras.maos[HUMANO].duplicate()
	cartas.sort_custom(func(a, b): return a.cor * 200 + a.tipo * 20 + a.numero < b.cor * 200 + b.tipo * 20 + b.numero)
	mao.size = size
	mao.mostrar(cartas, func(carta): return minha_vez() and _pode_jogar(carta), 0.62 if minha_vez() else 0.3, _margem(), _lugar_do_monte(), avisos.chegada + _mostrar_perdidas(HUMANO), _mana_paga, func(carta): return minha_vez() and regras.serve_para_combo(carta))


# --- Menu e voltar ---

func abrir_menu(manter_sala := false) -> void:
	partida += 1
	_tirar_tutorial()
	if not manter_sala:
		salas.rede.sair()
	salas.aguardando = -1
	salas.presentes = []
	regras = null
	revisao.limpar()
	atualizar()
	janelas.fechar_camada()
	janelas.permitir_selecao(false)
	camada = Menu.new()
	camada.conta = conta
	camada.pode_voltar = not manter_sala and not salas.rede.lugar_guardado().is_empty()
	camada.z_index = 5
	camada.jogar.connect(nova_partida)
	camada.tutorial.connect(iniciar_tutorial)
	camada.criar_sala.connect(salas.criar_sala)
	camada.ajustar_sala.connect(salas.ajustar_sala)
	camada.pronto.connect(func(): salas.rede.pronto(not salas.rede.eu_pronto()))
	camada.paginas_sala.apelido.text = salas.rede.nome
	camada.renomear.connect(salas.rede.renomear)
	camada.virar_mesa.connect(salas.rede.virar_mesa)
	camada.voltar_partida.connect(salas.voltar_para_a_partida)
	camada.entrar_na_sala.connect(salas.entrar_na_sala)
	camada.leu_convite.connect(salas.entrar_pelo_link)
	camada.sair_da_sala.connect(salas.rede.sair)
	camada.mostrou.connect(por_tela_cheia)
	add_child(camada)
	gire.move_to_front()
	focar()


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_GO_BACK_REQUEST:
		voltar()


## Botão Voltar do Android e da escolha de cor.
func voltar() -> void:
	if revisao.visible:
		revisao.esconder()
	elif regras == null:
		if not camada.voltar():
			get_tree().quit()
	elif tutorial != null and (camada == null or not camada.has_meta("voltar")):
		sair_do_tutorial()
	elif camada != null and minha_resposta() and not camada.has_meta("desistir"):
		janelas.responder(null)
	elif camada != null and camada.has_meta("voltar"):
		janelas.fechar_camada()
		atualizar()
	elif camada == null:
		janelas.perguntar_desistir()
	else:
		abrir_menu()  # a partida já acabou


## Diminui a letra até o texto caber: um apelido pode ser largo.
func caber(no: Control, letra: int, largura: float) -> void:
	var fonte := no.get_theme_font("font") if no.is_inside_tree() else get_theme_font("font", "Label")
	while letra > 13 and fonte.get_string_size(tr(no.text), HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x > largura:
		letra -= 1
	no.add_theme_font_size_override("font_size", letra)


# --- Som ---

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

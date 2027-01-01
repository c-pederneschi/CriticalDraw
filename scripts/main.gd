extends Control
## Tela do jogo: mostra a partida e recebe os toques. As regras ficam em regras.gd.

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
const Historico := preload("res://scripts/historico.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Rede := preload("res://scripts/rede.gd")
const Conta := preload("res://scripts/conta.gd")
const Visao := preload("res://scripts/visao.gd")
const TelaCheia := preload("res://scripts/tela_cheia.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const CORES_DO_DADO := {"dano": 0, "energia": 1, "cheia": 1, "vida": 2, "escudo": 3}
const AVISOS_DA_VEZ := {"encheu": "SUCESSO_ENERGIA", "esvaziou": "FALHA_VEZ", "sem_roxa": "PERDEU_ROXA"}  # o 20 e o 1 do dado da vez
const EMBLEMAS_DO_DADO := {"dano": 0, "vida": 0, "energia": 1, "escudo": 3}  # os mesmos das barras
const HUMANO := 0
const ALTO_DO_REGISTRO := 170.0  # 6 linhas
const LANCES_GUARDADOS := 100  # do histórico, no servidor, a cada jogada
const LANCES_ENVIADOS := 250  # a quem perdeu uma parte: cabe em uma mensagem
const LARGURA_PAINEL := 250.0  # com muita gente, os painéis ficam mais estreitos
const ESPACO_PAINEL := 16.0
const DESCANSO := 250  # milésimos sem aceitar outro toque depois de uma jogada

var regras: Regras = null
var partida := 0  # muda a cada partida, para cancelar jogadas atrasadas
var adversarios := 1
var modo := Regras.CLASSICO
var escolhas := {}  # opções do Critical escolhidas no menu: ajudar_outros, alvo_livre e ajuste_custo
var pausa := Ritmo.PAUSA  # entre as jogadas do computador; nos testes, menor
var automatico := false  # nos testes, o computador também joga por você
var historico: Array = []
var cores_do_historico: Array = []  # a cor da carta jogada naquela linha, ou -1
var historico_mostrado := 0  # as últimas linhas esperam o dado parar
var eventos: Array = []  # avisos grandes que ainda vão aparecer
var ultima_mostrada: Carta = null
var vez_mostrada := -1
var cor_mostrada := -1
var quantidades: Array = []  # cartas de cada jogador na última vez que a tela mudou
var teclado := false  # mostra a seleção só para quem usa o teclado
var comprando := false  # o jogo está comprando por você
var barras_antes: Array = []  # as três barras de cada jogador na última vez que a tela mudou
var dado_rolou := false  # a janela final espera o resultado
var reacao_em := 0.0  # quando aparece o aviso de uma resposta; o que ela causou vem depois
var chegada := 0.0  # segundos até a carta jogada chegar à mesa; os avisos vêm depois
var recebeu := false  # a energia da vez acabou de entrar: a próxima espera é curta
var cena := 0.0  # segundos até tudo ser mostrado; a próxima jogada espera
var escrita: Tween = null  # espera o dado parar para contar o que aconteceu
var tutorial: Tutorial = null  # só durante o tutorial interativo
var paradas: Tween = null  # as explicações marcadas para esta cena do tutorial
var livre_em := 0  # quando os toques voltam a valer, contra toque duplo

var apagados := {}  # eliminados cujo quadro já se apagou: ele não volta a acender

# Só no multijogador.
var rede := Rede.new()
var conta := Conta.new()
var convite := ""  # código do link que abriu o jogo, enquanto tenta recuperar o lugar antigo
var conhecidos := []  # apelidos vistos desde que o jogo abriu: os computadores podem usar
var sala := []  # quantidade, modo e escolhas da sala criada
var aguardando := -1  # convidado que precisa jogar ou responder agora
var lances: Array = []  # quem criou: tudo o que aconteceu, em chaves, para cada um ler no seu idioma
var lances_antes := 0  # quantos ficaram de fora quando a partida foi restaurada
var enviados := 0  # quantos "lances" os convidados já receberam
var recebidos := 0  # convidado: quantos já chegaram
var noticias: Array = []  # avisos grandes desde o último envio
var cartas_vistas := {}  # convidado: as cartas que já apareceram
var presentes: Array = []  # por lugar: 0 é o computador, 1 está jogando e 2 caiu
var esperando := false  # convidado: pediu uma jogada e o juiz ainda não respondeu

var dado := Arte.new("dado", Vector2(320, 320))
var mesa := Control.new()
var mao := Leque.new()
var linha_adversarios := HBoxContainer.new()
var aviso := Label.new()
var registro := Label.new()
var botao_historico := Button.new()
var revisao := Historico.new()  # a lista inteira
var info := Label.new()
var contagem := Label.new()
var emblema := Arte.new("emblema", Vector2(52, 52))
var placa_voce := PanelContainer.new()
var nome_voce := Label.new()
var barras_voce := Barras.new(39.0)
var espaco_voce := Control.new()
var efeitos := Efeitos.new()
var gire := Label.new()
var botao_passar := Button.new()
var botao_menu := Button.new()
var tela_cheia := TelaCheia.new()  # só aparece no navegador
var camada: Control = null
var som := AudioStreamPlayer.new()


func _ready() -> void:
	Idiomas.carregar()
	theme = Theme.new()
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", Desenho.OSSO)
	var retratos := Retratos.new()
	retratos.pronta.connect(_mostrar_jogo, CONNECT_ONE_SHOT)
	add_child(retratos)
	for no in [linha_adversarios, dado, mesa, registro, info, contagem, emblema, placa_voce, aviso, mao, botao_historico, botao_passar, botao_menu, efeitos, som, revisao, gire, tela_cheia]:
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
	registro.add_theme_constant_override("line_spacing", 0)
	registro.clip_text = true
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
	_estilizar(botao_menu, "DESISTIR")
	botao_menu.pressed.connect(func(): _perguntar_desistir() if tutorial == null else _sair_do_tutorial())
	_estilizar(botao_historico, "HISTORICO")
	botao_historico.pressed.connect(_abrir_historico)
	_estilizar(revisao.fechar, "HISTORICO_FECHAR", true)
	revisao.visibility_changed.connect(_por_tela_cheia)
	_estilizar(tela_cheia, "")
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
	add_child(rede)
	conta.servidor = rede.servidor
	add_child(conta)
	var opcoes := ConfigFile.new()
	opcoes.load(Idiomas.OPCOES)
	rede.nome = str(opcoes.get_value("partida", "apelido", ""))
	rede.entrou.connect(_entrei_na_sala)
	rede.mudou.connect(_sala_mudou)
	rede.comecar.connect(_comecar_da_sala)
	rede.restaurar.connect(_restaurar_partida)
	rede.pediram.connect(_atender)
	rede.chegou.connect(_receber_visao)
	rede.caiu.connect(_perdeu_a_sala)
	rede.demorando.connect(_avisar_rede.bind("MENU_REDE_DEMORA"))
	var relogio := Timer.new()  # a contagem dos 5 minutos de quem caiu
	relogio.timeout.connect(func():
		if regras != null and rede.ligada and presentes.has(2):
			_escrever_aviso())
	add_child(relogio)
	relogio.start(1.0)
	_abrir_menu()
	_ajustar_tela()
	_entrar_pelo_link(Rede.codigo_do_link())


## No navegador, a tela de carregamento (pagina.html) só sai agora, com as cartas prontas.
func _mostrar_jogo() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.jogoPronto&&window.jogoPronto()")


func _ajustar_tela() -> void:
	gire.visible = size.y > size.x
	if camada != null and camada.has_meta("voltar"):
		_fechar_camada()  # a escolha de cor depende da altura da tela
	_atualizar()
	tela_cheia.atualizar()
	_por_tela_cheia()


## No canto de cima do menu, ou embaixo do "Desistir" na partida. Some quando cobriria uma janela.
func _por_tela_cheia() -> void:
	await get_tree().process_frame  # o menu precisa se arrumar antes
	var lugar := Rect2(size.x - _margem() - tela_cheia.size.x, 16, tela_cheia.size.x, tela_cheia.size.y)
	var cabe := true
	if camada is Menu:
		cabe = not camada.cobre(lugar.grow(8))
	elif camada != null or revisao.visible:
		cabe = false
	elif regras != null and _sou_mesa():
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
	return Vector2(size.x / 2, size.y / 2 + 50 if _sou_mesa() else 292.0)


## Este aparelho só mostra o jogo.
func _sou_mesa() -> bool:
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
			_voltar()
			get_viewport().set_input_as_handled()


## Deixa o teclado pronto na primeira opção útil: botão da janela, carta que serve ou monte.
## A seleção só aparece para quem está usando o teclado.
func _focar() -> void:
	if revisao.visible:
		revisao.fechar.grab_focus(not teclado)
		return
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
	_preparar_partida(quantidade, novo_modo, novas_escolhas)
	_dar_nomes()
	regras.iniciar(adversarios + 1)
	_fechar_camada()
	_seguir()


func _preparar_partida(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	_tirar_tutorial()
	adversarios = quantidade
	modo = novo_modo
	escolhas = novas_escolhas
	_limpar_partida()
	regras.modo = modo
	regras.rolar_sozinho = false
	regras.ajudar_outros = escolhas.get("ajudar_outros", true)
	regras.alvo_livre = escolhas.get("alvo_livre", true)
	regras.ajuste_custo = clampi(escolhas.get("ajuste_custo", 0), -Numeros.AJUSTE_MAXIMO, Numeros.AJUSTE_MAXIMO)
	regras.contou.connect(_registrar)
	regras.destaque.connect(func(nome, jogador, total): eventos.append(_anotar(nome, jogador, total)))
	regras.rolou.connect(func(d20, bonus, tipo, jogador): eventos.append([tipo, jogador, bonus, d20]))
	if rede.ligada:
		adversarios = rede.pessoas.size() - 1  # as mesas também ocupam lugares
		regras.mesas = rede.mesas()
		presentes = _ver_presentes()
		regras.contou.connect(func(chave, jogador, dados): lances.append([chave, jogador, dados]))
		regras.destaque.connect(func(nome, jogador, total): noticias.append(_anotar(nome, jogador, total)))
		regras.rolou.connect(func(d20, bonus, tipo, jogador): noticias.append([tipo, jogador, bonus, d20]))


## Os computadores ganham nomes sorteados. No tutorial, não: lá é sempre a Bia.
func _dar_nomes() -> void:
	var pessoas: Array = presentes if rede.ligada else range(adversarios + 1).map(func(lugar): return 1 if lugar == HUMANO else 0)
	var apelidos: Array = rede.apelidos() if rede.ligada else []
	if regras.robos.is_empty():
		regras.robos = Visao.sortear_robos(pessoas, apelidos, conhecidos + [rede.nome.replace("{", "").replace("}", "")])
	regras.nomes = Visao.nomes(pessoas, HUMANO, apelidos, regras.mesas, regras.robos)


## O aviso de uma jogada. Block e Reverse como resposta levam junto as duas cartas, quem atacou e para quem o efeito vai.
func _anotar(nome: String, jogador: int, total: int) -> Array:
	if not nome in ["BLOCK", "REVERSE"] or total != 1:
		return [nome, jogador, total]
	var p := regras.pendente
	# A resposta acabou de entrar embaixo da carta da mesa. O Reverse que um Block cancela está logo antes dela.
	var dados := {"resposta": regras.descarte[-2], "carta": p.carta, "autor": regras.vez, "alvo": regras.vez if nome == "REVERSE" else -1}
	if p.devolvido:
		dados.merge({"carta": regras.descarte[-3], "autor": p.primeiro, "alvo": p.primeiro}, true)
	if regras.maos[jogador].is_empty():
		dados.alvo = -1  # era a última carta: a partida acaba e o efeito não acontece
	return [nome, jogador, total, dados]


func _limpar_partida() -> void:
	partida += 1
	barras_antes = []
	dado_rolou = false
	recebeu = false
	historico.clear()
	cores_do_historico.clear()
	historico_mostrado = 0
	revisao.limpar()
	eventos.clear()
	efeitos.limpar()
	ultima_mostrada = null
	vez_mostrada = -1
	cor_mostrada = -1
	quantidades = []
	comprando = false
	livre_em = 0
	aguardando = -1
	lances.clear()
	lances_antes = 0
	enviados = 0
	recebidos = 0
	noticias.clear()
	cartas_vistas = {}
	esperando = false
	regras = Regras.new()


func _seguir() -> void:
	var aprendeu := tutorial != null and tutorial.terminou()
	comprando = not aprendeu and _minha_vez() and regras.comprada == null and regras.cartas_jogaveis().is_empty()
	if comprando:
		eventos.append(["DRAW", HUMANO, 1])
	_atualizar()
	var reacao := _espera_da_reacao()
	_mostrar_eventos()
	aguardando = _convidado_da_vez()
	_guardar_partida()  # antes das visões: ninguém vê uma jogada que o servidor não tenha
	_enviar_visoes()
	if rede.ligada and regras.vencedor >= 0:
		rede.terminar()
	# No multijogador, quem é eliminado assiste até o fim.
	var acabou := aprendeu or regras.vencedor >= 0 or (not regras.vivo(HUMANO) and not rede.ligada)
	if not acabou and _minha_resposta():
		_pedir_resposta(reacao)
		return
	if not acabou and _minha_vez() and not comprando:
		dado_rolou = false
		return
	if aguardando >= 0:
		dado_rolou = false
		return
	var esta_partida := partida
	var espera := _espera_do_fim() if acabou and not aprendeu else pausa * _calma()
	recebeu = false
	dado_rolou = false
	await get_tree().create_timer(espera, false).timeout  # no tutorial, congela junto com a cena
	while esta_partida == partida and tutorial != null and tutorial.faltam > 0:
		await get_tree().process_frame
	if esta_partida != partida:
		return
	if acabou:
		_abrir_fim()
		return
	if regras.falta_rolar:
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
	_seguir()


## Quanto a pausa cresce para dar tempo de ver tudo.
func _calma() -> float:
	if regras.falta_rolar and regras.dado_da_vez > 0:
		return (Ritmo.ROLAR_VEZ + 0.3) / Ritmo.PAUSA
	if recebeu:
		return maxf(Ritmo.RESPIRO, cena) / Ritmo.PAUSA
	return maxf(1.0, cena / Ritmo.PAUSA)


func _espera_do_fim() -> float:
	return pausa * _calma() if dado_rolou else minf(pausa, Ritmo.FIM)


func _minha_vez() -> bool:
	return regras != null and regras.vencedor < 0 and regras.vez == HUMANO and not regras.falta_rolar and regras.pendente.is_empty() and regras.combo.is_empty() and regras.vivo(HUMANO) and not automatico and not esperando


## Alguém usou um efeito em você, e você tem como responder.
func _minha_resposta() -> bool:
	return regras != null and not regras.pendente.is_empty() and regras.pendente.respondendo == HUMANO and not automatico and not esperando


func _agir(acao: Callable) -> void:
	if camada != null or comprando or not _minha_vez() or not _online():
		return
	if _convidado():
		_pedir(acao)
	elif acao.call():
		_descansar()
		_seguir()


## Logo depois de uma jogada as cartas mudam de lugar: um toque duplo não pode jogar outra.
func _descansar() -> void:
	livre_em = Time.get_ticks_msec() + DESCANSO


func _em_descanso() -> bool:
	return not _online() or Time.get_ticks_msec() < livre_em


## No tutorial, só vale a carta da lição.
func _pode_jogar(carta: Carta) -> bool:
	return regras.pode_jogar(carta) and (tutorial == null or carta == tutorial.carta())


func _clicar_carta(carta: Carta) -> void:
	if camada != null or revisao.visible or _em_descanso() or not _minha_vez() or not _pode_jogar(carta) or (tutorial != null and tutorial.faltam > 0):
		return
	if carta.eh_coringa():
		_abrir_cores(carta)
	else:
		_oferecer_efeito(carta, -1)


# --- Histórico ---

## Uma linha nova. As cartas jogadas guardam a cor, para se destacarem na lista.
func _registrar(chave: String, jogador: int, dados: Dictionary) -> void:
	historico.append(regras.narrar(chave, jogador, dados))
	cores_do_historico.append(dados.get("cor", dados.carta.cor) if dados.has("carta") else -1)


func _registrar_texto(texto: String) -> void:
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


func _abrir_historico() -> void:
	revisao.abrir()
	gire.move_to_front()
	_focar()


# --- Tutorial interativo ---

func iniciar_tutorial(qual: String) -> void:
	var roteiro: Dictionary = Tutorial.ROTEIROS[qual]
	var jogadores: int = roteiro.get("jogadores", 2)
	_preparar_partida(jogadores - 1, roteiro.modo, {"ajudar_outros": false})  # as amarelas só perguntam por você
	regras.iniciar(jogadores)
	tutorial = Tutorial.new()
	add_child(tutorial)
	tutorial.preparar(regras, qual)
	_estilizar(tutorial.botao, "TUTORIAL_PROXIMO", true)
	tutorial.botao.custom_minimum_size = Vector2(170, 76)
	tutorial.botao.add_theme_font_size_override("font_size", 26)
	tutorial.botao.pressed.connect(_continuar_tutorial)
	for no in [botao_menu, tela_cheia]:
		no.process_mode = Node.PROCESS_MODE_ALWAYS  # valem também com a cena congelada
	_fechar_camada()
	_atualizar()
	var arte := Arte.new("dado", Vector2(220, 220))
	arte.texto = "20"
	arte.pintar(Desenho.CORES[regras.cor_ativa])
	_abrir_camada("TUTORIAL_%s_NOME" % qual.to_upper(), "TUTORIAL_%s_ABERTURA" % qual.to_upper(), [["TUTORIAL_COMECAR", _comecar_tutorial, true]], arte, Color(Desenho.NOITE, 0.6))


func _comecar_tutorial() -> void:
	_fechar_camada()
	_descansar()
	_seguir()


func _tirar_tutorial() -> void:
	if tutorial != null:
		if paradas != null:
			paradas.kill()
		get_tree().paused = false
		tutorial.queue_free()
		tutorial = null
		botao_menu.z_index = 0


## Volta para a lista de tutoriais, na aba deste modo, ou vai escolher uma partida de verdade.
func _sair_do_tutorial(jogar := false) -> void:
	var qual := modo
	_abrir_menu()
	camada.depois_do_tutorial(qual, jogar)


## Marca onde a cena vai congelar para explicar o que está na tela.
func _marcar_paradas() -> void:
	var marcadas := tutorial.marcar(eventos, chegada, _espera_dos_dados())
	if marcadas.is_empty():
		return
	tutorial.visible = false  # a lição vem depois da explicação
	cena = maxf(cena, marcadas[-1][0] + 0.3)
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
		_descansar()  # um toque duplo no Próximo não pode jogar a carta que está embaixo
		_mostrar_licao()
		_focar()


## O balão só aparece quando a pessoa pode jogar.
func _mostrar_licao() -> void:
	tutorial.size = size
	tutorial.visible = false
	if camada != null or comprando or not _minha_vez():
		return
	for visual in mao.visuais:
		if visual.carta == tutorial.carta():
			tutorial.mostrar(Rect2(_margem(), _centro().y - 160, size.x / 2 - 306 - _margem(), 250), visual)


# --- Multijogador ---
# Quem criou a sala é o juiz: só ele tem a partida inteira. O convidado vê uma cópia com o que
# pode ver (visao.gd) e pede as jogadas.

func _convidado() -> bool:
	return rede.ligada and not rede.dono


## Sem conexão, ou sem quem criou a sala, ninguém joga.
func _online() -> bool:
	return not rede.ligada or rede.pode_jogar()


func _criar_sala(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	sala = [quantidade, novo_modo, novas_escolhas]
	camada.mostrar_conexao("MENU_CONECTANDO")
	rede.criar(quantidade + 1, _ajustes())


func _ajustes() -> Dictionary:
	return {"modo": sala[1], "alvo_livre": sala[2].get("alvo_livre", true), "ajudar_outros": sala[2].get("ajudar_outros", true), "ajuste_custo": sala[2].get("ajuste_custo", 0)}


## Quem criou mudou as configurações na sala de espera.
func _ajustar_sala(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	sala = [quantidade, novo_modo, novas_escolhas]
	rede.ajustar(quantidade + 1, _ajustes())
	_guardar_partida()


## O número de lugares que vale é o do servidor.
func _comecar_da_sala() -> void:
	sala[0] = rede.vagas() - 1
	nova_partida.callv(sala)


func _entrar_na_sala(texto: String) -> void:
	var codigo := Rede.ler_codigo(texto)
	if codigo == "":
		camada.avisar_rede("MENU_REDE_CODIGO")
	else:
		sala = []
		rede.entrar(codigo)


## Quem abriu o jogo pelo link, ou leu o QR Code aqui dentro, vai direto para a sala. Se já tinha um lugar nela, volta para ele.
func _entrar_pelo_link(texto: String) -> void:
	if texto == "":
		return
	if rede.lugar_guardado().get("codigo", "") == Rede.ler_codigo(texto):
		convite = texto
		_voltar_para_a_partida()
		return
	camada.mostrar_conexao("MENU_CONECTANDO")
	_entrar_na_sala(texto)


func _voltar_para_a_partida() -> void:
	camada.mostrar_conexao("MENU_CONECTANDO")
	sala = []
	rede.voltar()


## Também acontece quando a conexão cai e volta no meio da partida.
func _entrei_na_sala() -> void:
	convite = ""
	if not rede.dono:
		if rede.comecou:
			rede.pedir("ver", [])  # um pedido pode ter se perdido na queda
		return
	if regras == null:
		if sala.size() == 3:
			_guardar_partida()
			if not rede.comecou:
				rede.ajustar(sala[0] + 1, _ajustes())  # uma mudança pode ter se perdido na queda
		return
	if not rede.comecou:
		return
	_guardar_partida()
	_enviar_visoes()
	if regras.vencedor >= 0:
		rede.terminar()


## A partida inteira vai para o servidor, para o juiz continuar se cair.
func _guardar_partida() -> void:
	if rede.ligada and rede.dono:
		var viva := regras != null and regras.vencedor < 0
		rede.guardar({"sala": sala, "partida": partida, "estado": Visao.salvar(regras) if viva else {}, "lances": Visao.guardar_lances(lances.slice(-LANCES_GUARDADOS)), "total_de_lances": lances_antes + lances.size()})


## O juiz fechou o jogo e voltou: continua de onde parou.
func _restaurar_partida(guardado: Dictionary) -> void:
	if regras != null:
		return  # só a conexão caiu: a partida daqui é a mais nova
	sala = guardado.sala
	if not rede.comecou:
		return
	if guardado.estado.is_empty():
		_comecar_da_sala()
		return
	_preparar_partida.callv(sala)
	partida = guardado.partida
	Visao.restaurar(guardado.estado, regras)
	_dar_nomes()
	lances = Visao.abrir_lances(guardado.lances, {})
	lances_antes = guardado.total_de_lances - lances.size()
	enviados = lances.size()
	for lance in lances:
		_registrar.callv(lance)
	_fechar_camada()
	_seguir()


func _ver_presentes() -> Array:
	return range(rede.pessoas.size()).map(func(lugar): return 0 if not rede.pessoa(lugar) else (1 if rede.falta(lugar) < 0 else 2))


func _sala_mudou() -> void:
	for nome in rede.apelidos():
		if nome != "" and not conhecidos.has(nome):
			conhecidos.append(nome)
	if regras == null:
		if not rede.comecou:
			camada.mostrar_sala(rede)
		return
	if not rede.comecou and not rede.dono and regras.vencedor < 0:
		# A partida acabou enquanto a conexão trocava: volta para a sala de espera.
		_abrir_menu(true)
		camada.mostrar_sala(rede)
		return
	if not rede.comecou or rede.pessoas.size() != regras.maos.size():
		return
	var antes := presentes
	presentes = _ver_presentes()
	regras.nomes = Visao.nomes(presentes, rede.lugar, rede.apelidos(), regras.mesas, regras.robos)
	for lugar in presentes.size():
		var foi: int = antes[lugar] if lugar < antes.size() else presentes[lugar]
		if foi == presentes[lugar]:
			continue
		var jogador := posmod(lugar - rede.lugar, presentes.size())
		if presentes[lugar] == 2:
			_registrar_texto(_frase("CAIU", jogador))
		elif foi == 2 and presentes[lugar] == 1:
			_registrar_texto(_frase("VOLTOU", jogador))
			if rede.dono and rede.conectada and lugar > 0:
				_enviar_visao(lugar)
		elif presentes[lugar] == 0 and not regras.mesas.has(jogador):
			_registrar_texto(Idiomas.texto("COMPUTADOR_ASSUME", {"jogador": regras.nomes[jogador]}))
	if aguardando >= 0 and not rede.pessoa(aguardando):
		_seguir()  # acabou o tempo de quem todos esperavam: joga o computador
	else:
		_atualizar()


## Depois do fim, quem quer jogar outra volta para a sala de espera já com "Pronto" marcado.
func _jogar_outra() -> void:
	if not _online():
		return
	_abrir_menu(true)
	camada.mostrar_sala(rede)
	rede.pronto(true)


## Lugar do convidado que o jogo espera, ou -1. A compra automática não espera ninguém.
func _convidado_da_vez() -> int:
	if not rede.ligada or regras.vencedor >= 0 or regras.falta_rolar or regras.falta_combo():
		return -1
	var quem: int = regras.vez if regras.pendente.is_empty() else regras.pendente.respondendo
	if quem == HUMANO or not rede.pessoa(quem):
		return -1
	if regras.pendente.is_empty() and regras.comprada == null and regras.cartas_jogaveis().is_empty():
		return -1
	return quem


func _enviar_visoes() -> void:
	if not rede.ligada:
		return
	for lugar in range(1, adversarios + 1):
		if rede.pessoa(lugar):
			_enviar_visao(lugar)
	enviados = lances.size()
	noticias.clear()


## "completar" responde a quem perdeu uma parte do histórico, por ter caído.
func _enviar_visao(lugar: int, desde := enviados, completar := false) -> void:
	var visao := Visao.tirar(regras, lugar, presentes, lances.slice(desde), noticias)
	visao.inicio = lances_antes + desde
	visao.completa = completar
	visao.partida = partida
	rede.mostrar(lugar, visao)


## O juiz confere o pedido do convidado. Se não valer, manda de novo a situação atual.
func _atender(lugar: int, metodo: String, dados: Array) -> void:
	if regras == null:
		return
	if metodo == "historico" and dados.size() == 1 and dados[0] is int:
		var desde := clampi(dados[0] - lances_antes, maxi(lances.size() - LANCES_ENVIADOS, 0), lances.size())
		_enviar_visao(lugar, desde, true)
		return
	var acao := _ler_pedido(lugar, metodo, dados)
	if lugar == aguardando and acao.is_valid() and acao.call():
		aguardando = -1
		_seguir()
	else:
		_enviar_visao(lugar)


func _ler_pedido(lugar: int, metodo: String, dados: Array) -> Callable:
	if metodo in ["comprar", "passar", "nao_responder"]:
		return Callable(regras, metodo)
	if not metodo in ["jogar", "responder"] or dados.is_empty():
		return Callable()
	var cartas: Array = regras.maos[lugar].filter(func(c): return c.id is int and dados[0] is int and c.id == dados[0])
	if cartas.is_empty():
		return Callable()
	if metodo == "responder":
		return regras.responder.bind(cartas[0])
	var cor: int = dados[1] if dados.size() > 1 and dados[1] is int else -1
	var alvo: int = dados[2] if dados.size() > 2 and dados[2] is int else -1
	if alvo >= 0:
		alvo = (alvo + lugar) % regras.maos.size()  # para o convidado, ele é o jogador 0
	var eu_compro: bool = dados.size() > 3 and dados[3] is bool and dados[3]
	if dados.size() < 6 or not dados[4] is int or not dados[5] is int or dados[5] < 0:
		return regras.jogar.bind(cartas[0], cor, alvo, eu_compro)
	var segundas: Array = regras.maos[lugar].filter(func(c): return c.id is int and c.id == dados[4])
	if segundas.is_empty():
		return Callable()
	return regras.jogar.bind(cartas[0], cor, alvo, eu_compro, segundas[0], (dados[5] + lugar) % regras.maos.size())


func _pedir(acao: Callable) -> void:
	if not _online():
		return
	esperando = true
	_descansar()
	rede.pedir(acao.get_method(), acao.get_bound_arguments().map(func(d): return d.id if d is Carta else d))


func _receber_visao(visao: Dictionary) -> void:
	if regras == null or sala != [visao.partida]:
		sala = [visao.partida]
		_limpar_partida()
		presentes = _ver_presentes()
	adversarios = visao.quantas.size() - 1
	modo = visao.modo
	esperando = false
	Visao.aplicar(visao, regras, cartas_vistas, rede.apelidos())
	if visao.inicio > recebidos and not visao.completa:
		rede.pedir("historico", [recebidos])  # faltou um pedaço: a resposta traz tudo
	else:
		for lance in Visao.abrir_lances(visao.relatos.slice(maxi(recebidos - visao.inicio, 0)), cartas_vistas):
			_registrar.callv(lance)
		recebidos = maxi(recebidos, visao.inicio + visao.relatos.size())
	for evento in visao.eventos:
		if evento[-1] is Dictionary:
			for qual in ["carta", "resposta"]:
				evento[-1][qual] = Visao.abrir(evento[-1][qual], cartas_vistas)
	eventos.append_array(visao.eventos)
	comprando = _minha_vez() and regras.comprada == null and regras.cartas_jogaveis().is_empty()
	if comprando:
		eventos.append(["DRAW", HUMANO, 1])
	if camada != null and not camada.has_meta("desistir"):
		_fechar_camada()  # a pergunta de desistir continua enquanto os outros jogam
	_atualizar()
	var reacao := _espera_da_reacao()
	_mostrar_eventos()
	var espera := _espera_do_fim()
	dado_rolou = false
	if regras.vencedor >= 0:
		var esta_partida := partida
		await get_tree().create_timer(espera).timeout
		if esta_partida == partida:
			_abrir_fim()
	elif _minha_resposta():
		_pedir_resposta(reacao)


func _perdeu_a_sala(motivo: String) -> void:
	var codigo := convite
	convite = ""
	if codigo != "" and motivo == "MENU_REDE_PASSOU":  # o lugar antigo não existe mais: entra como alguém novo
		_entrar_na_sala(codigo)
		return
	if regras != null:
		_abrir_menu()
	_avisar_rede(motivo)


func _avisar_rede(motivo: String) -> void:
	if camada.atual == "entrar":
		camada.avisar_rede(motivo)
	else:
		camada.mostrar_conexao(motivo)


# --- Avisos no meio da tela ---

func _mostrar_eventos() -> void:
	if tutorial != null:
		_marcar_paradas()
	if eventos.any(func(e): return e[0] != "vez"):
		var lido := _espera_dos_dados() + Ritmo.LER_DADO if _espera_dos_dados() > 0 else chegada + Ritmo.ENTRAR + Ritmo.LER
		cena = maxf(cena, lido + Ritmo.SAIR)
	if eventos.any(_eh_reacao):
		cena = maxf(cena, reacao_em + Ritmo.REACAO)
		dado_rolou = true  # a janela final também espera
		livre_em = maxi(livre_em, Time.get_ticks_msec() + int(cena * 1000))  # a próxima jogada não apaga o aviso antes de todos lerem
	for evento in eventos:
		var nome: String = evento[0]
		var jogador: int = evento[1]
		var cor: Color = Desenho.CORES[regras.cor_ativa]
		var detalhe := Idiomas.texto("SENTIDO_MUDOU")
		if nome == "vez":
			efeitos.rolar_vez(evento[3], _lugar_do_saldo(jogador), regras.roxa(jogador) > 0)
			continue
		if CORES_DO_DADO.has(nome):
			_mostrar_dado(evento)
			continue
		if nome == "roxa":
			_mostrar_dado_roxo(evento)
			continue
		if AVISOS_DA_VEZ.has(nome):
			var encheu := nome == "encheu"
			if not encheu:
				_sacudir(jogador, 0.0)
			efeitos.avisar(Idiomas.texto("DADO_SUCESSO" if encheu else "DADO_FALHA"), _frase(AVISOS_DA_VEZ[nome], jogador), Desenho.LATAO if encheu else Desenho.ESTANHO.darkened(0.25))
			continue
		if _eh_reacao(evento):
			_mostrar_reacao(evento)
			continue
		var resposta: bool = nome in ["BLOCK", "REVERSE"] and evento[2] == 1
		match nome:
			"DRAW":
				detalhe = Idiomas.texto("NENHUMA_SERVE")
				cor = Desenho.LATAO
			"LAST CARD":
				detalhe = _frase("ULTIMA_CARTA", jogador)
				cor = Desenho.LUZ
				efeitos.tremer(self, _espera_do_dado() if nome == "KO" else chegada)
			"+2", "+4", "+7":
				detalhe = _frase("CARTAS_PARA", jogador, {"total": evento[2]})
				if nome == "+7":
					cor = Desenho.LATAO
			"BREAK":
				detalhe = _frase("ESCUDO_QUEBROU", jogador)
				cor = Desenho.CORES[3]
			"KO":
				detalhe = _frase("ELIMINADO", jogador)
				cor = Desenho.CORES[0]
				efeitos.tremer(self, _espera_do_dado() if nome == "KO" else chegada)
			"BLOCK", "REVERSE" when resposta:
				detalhe = _frase("BLOQUEOU" if nome == "BLOCK" else "DEVOLVEU", jogador)
				cor = Desenho.LUZ
			"COMBO":
				detalhe = _frase("COMBO", jogador)
				cor = Desenho.ROXO.darkened(0.15)
			"SKIP":
				detalhe = _frase("PERDEU_VEZ", jogador)
				cor = Desenho.ESTANHO
			"BLOCK", "REVERSE" when jogador >= 0:
				detalhe = _frase("PERDEU_VEZ", jogador)
		if nome == "REVERSE" and not resposta:
			dado.create_tween().tween_property(dado, "giro", 0.0, 0.6).from(-PI * regras.sentido).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if jogador >= 0 and not nome in ["DRAW", "COMBO", "+7"] and not resposta:
			_sacudir(jogador, _espera_dos_dados() if nome in ["KO", "SKIP"] else chegada)
		var titulo := "+%d" % evento[2] if nome in ["+2", "+7"] else _palavra(nome)  # em uma pilha, o total: +4, +6...
		efeitos.avisar(titulo, detalhe, cor, 0, maxf(_espera_dos_dados(), chegada) if nome in ["KO", "SKIP"] else chegada)
	eventos.clear()


## A palavra grande do aviso: "LAST CARD" é a chave AVISO_LAST_CARD. O "+4" é igual em todos os idiomas.
func _palavra(nome: String) -> String:
	return nome if nome.begins_with("+") else Idiomas.texto("AVISO_" + nome.replace(" ", "_"))


func _eh_reacao(evento: Array) -> bool:
	return evento[0] in ["BLOCK", "REVERSE"] and evento[-1] is Dictionary


## Alguém respondeu a um efeito: mostra as duas cartas, quem respondeu a quem e o que aconteceu com o efeito.
func _mostrar_reacao(evento: Array) -> void:
	var dados: Dictionary = evento[-1]
	var chave := "REACAO" if dados.autor != HUMANO else "REACAO_NO_SEU"
	var frase := _frase(chave, evento[1], {"resposta": dados.resposta.nome(), "carta": dados.carta.nome(), "autor": regras.nomes[dados.autor]})
	var fim := Idiomas.texto("REACAO_CANCELOU") if dados.alvo < 0 else _frase("REACAO_VOLTA", dados.alvo)
	efeitos.reagir(_palavra(evento[0]), frase, fim, dados.carta, dados.resposta, reacao_em)


func _sacudir(jogador: int, espera: float) -> void:
	efeitos.sacudir(placa_voce if jogador == HUMANO else linha_adversarios.get_child(_nesta_linha().find(jogador)), espera)


## Segundos até o dado mostrar o resultado, ou 0 quando nenhum está rolando. O resultado só aparece depois.
func _espera_do_dado() -> float:
	var dados := eventos.filter(func(e): return CORES_DO_DADO.has(e[0]))
	if dados.is_empty():
		return 0.0
	var especial := dados.any(func(e): return e[0] != "cheia" and e[3] in [Numeros.SUCESSO, Numeros.FALHA])
	return chegada + Ritmo.ENTRAR + Ritmo.DADO + (Ritmo.VIRADA if especial else 0.0)


## O dado roxo rola depois do Sucesso da carta azul. Segundos até ele parar, ou 0.
func _espera_da_roxa() -> float:
	for evento in eventos:
		if evento[0] == "roxa":
			return _espera_do_dado() + Ritmo.ANTES_DA_ROXA + Ritmo.ENTRAR + Ritmo.DADO + (Ritmo.VIRADA if evento[3] == Numeros.FALHA else 0.0)
	return 0.0


## Até o último dado parar.
func _espera_dos_dados() -> float:
	return maxf(_espera_do_dado(), _espera_da_roxa())


func _mostrar_dado_roxo(evento: Array) -> void:
	var jogador: int = evento[1]
	var d20: int = evento[3]
	var veio := d20 != Numeros.FALHA
	var texto := "+" + str(d20) if veio else Idiomas.texto("DADO_FALHA")
	efeitos.avisar(texto, _frase(Regras.chave_do_dado(d20, "roxa"), jogador, {"total": d20}), Desenho.ROXO.darkened(0.15), d20, _espera_do_dado() + Ritmo.ANTES_DA_ROXA, Desenho.ROXO.darkened(0.15) if veio else Desenho.ESTANHO.darkened(0.25), not veio)
	if veio:
		efeitos.contar("+" + str(d20), Desenho.ROXO, 1, _lugar_do_saldo(jogador), _espera_da_roxa() + 0.1)


## O aviso com o D20: mostra a conta, ou Sucesso no 20 e Falha no 1.
func _mostrar_dado(evento: Array) -> void:
	var tipo: String = evento[0]
	var jogador: int = evento[1]
	var bonus: int = evento[2]
	var d20: int = evento[3]
	var total := d20 + bonus
	var espera := _espera_do_dado()
	var cor: Color = Desenho.CORES[CORES_DO_DADO[tipo]]
	var texto := str(d20) + ("+" + str(bonus) if bonus > 0 else "")
	var saldo := ("-" if tipo == "dano" else "+") + str(total)
	var cor_do_aviso := cor
	dado_rolou = true
	if tipo == "cheia":
		efeitos.avisar(texto, _frase("ROLOU_CHEIA", jogador), cor, d20, chegada, cor, false)
		return
	if d20 == Numeros.SUCESSO:
		texto = Idiomas.texto("DADO_SUCESSO")
		cor_do_aviso = Desenho.LATAO
	elif d20 == Numeros.FALHA:
		texto = Idiomas.texto("DADO_FALHA")
		cor_do_aviso = Desenho.ESTANHO.darkened(0.25)
		efeitos.tremer(self, espera)
	if d20 == Numeros.SUCESSO and tipo != "dano":
		saldo = "+"  # encheu a barra
	elif d20 == Numeros.FALHA and tipo in ["escudo", "energia"]:
		saldo = "-"  # perdeu tudo
	if saldo[0] == "-":
		_sacudir(jogador, espera)
	efeitos.avisar(texto, _frase(Regras.chave_do_dado(d20, tipo), jogador, {"total": total}), cor, d20, chegada, cor_do_aviso)
	efeitos.contar(saldo, cor, EMBLEMAS_DO_DADO[tipo], _lugar_do_saldo(jogador), espera)


## Perto da placa de cada um, sem cobrir as barras.
func _lugar_do_saldo(jogador: int) -> Vector2:
	if jogador == HUMANO:
		return placa_voce.position + Vector2(placa_voce.size.x + 62, 48)
	return Vector2(_assento(jogador).x, 182)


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
	if _sou_mesa():
		mao.visible = false
		placa_voce.visible = false
	registro.visible = regras != null and tutorial == null  # o balão usa este lugar
	botao_historico.visible = registro.visible
	botao_passar.visible = tutorial == null and _minha_vez() and (regras.comprada != null or regras.acumulado > 0)
	efeitos.size = size
	efeitos.meio = _centro().y - 7
	if regras == null:
		efeitos.limpar()
		return
	botao_passar.text = Idiomas.texto("COMPRAR_TOTAL", {"total": regras.acumulado}) if regras.acumulado > 0 else Idiomas.texto("PASSAR")
	chegada = Ritmo.JOGAR if ultima_mostrada != null and ultima_mostrada != regras.topo() else 0.0
	cena = chegada
	reacao_em = chegada
	# Primeiro a reação inteira; só depois o dado, as barras e os outros avisos.
	if eventos.any(_eh_reacao) and eventos.any(func(e): return e[0] != "vez" and not _eh_reacao(e)):
		chegada += Ritmo.REACAO
	var mudou_vez := vez_mostrada != regras.vez
	_mostrar_adversarios(mudou_vez)
	_mostrar_mesa(origem)
	_mostrar_mao()
	_mostrar_textos(mudou_vez)
	_mostrar_compras()
	if modo != Regras.CLASSICO:
		barras_antes = range(regras.maos.size()).map(func(j): return Barras.ler(regras, j))
	vez_mostrada = regras.vez
	if tutorial != null:
		_mostrar_licao()
	_focar()


func _escrever_aviso() -> void:
	aviso.text = _texto_aviso()
	_centrar_aviso()


func _centrar_aviso() -> void:
	aviso.size = aviso.get_combined_minimum_size()
	aviso.position = Vector2((size.x - aviso.size.x) / 2, _centro().y + 118)
	aviso.pivot_offset = aviso.size / 2


func _mostrar_textos(mudou_vez: bool) -> void:
	var margem := _margem()
	var minha := _minha_vez()
	_escrever_aviso()
	aviso.add_theme_color_override("font_color", Desenho.NOITE if minha else Desenho.OSSO)
	aviso.add_theme_stylebox_override("normal", _placa(Desenho.LUZ if minha else Desenho.NOITE, 12, Desenho.NOITE, 3, 24, 4))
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
	var espera := _espera_dos_dados()
	if espera > 0:
		escrita.tween_interval(espera)
		escrita.tween_callback(_escrever_registro.bind(historico.size()))
	else:
		escrita.kill()
		_escrever_registro(historico.size())
	registro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var quantidade: int = regras.maos[HUMANO].size()
	nome_voce.text = Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[HUMANO]})
	placa_voce.add_theme_stylebox_override("panel", _placa(Desenho.NOITE, 12, _borda(quantidade, minha or (regras.falta_rolar and regras.vez == HUMANO)), 3, 16, 8))
	var critical := modo != Regras.CLASSICO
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
	contagem.text = Idiomas.contar("CARTAS", regras.monte.size())
	contagem.position = _centro() + Vector2(-292, 88)
	contagem.size = Vector2(130, 30)
	botao_passar.position = _centro() + Vector2(180, 38)
	botao_passar.size = Vector2(190, 66)
	botao_menu.text = "TUTORIAL_SAIR" if tutorial != null else ("MENU" if _sou_mesa() else "DESISTIR")
	botao_menu.size = Vector2(150 if tutorial == null else 250, 66)
	# Com mais de 3 painéis, a linha de cima é toda deles e o botão desce.
	var alto := 14.0 if _nesta_linha().size() <= 3 else 150.0
	botao_menu.position = Vector2(size.x - margem - botao_menu.size.x, size.y - 80 if _sou_mesa() else alto)


## Acesa para quem está na vez; vermelha para quem está com 1 carta.
func _borda(quantidade: int, da_vez: bool) -> Color:
	if quantidade == 1 and modo != Regras.ARENA:  # lá, a última carta não vence
		return Desenho.CORES[0]
	return Desenho.LUZ if da_vez else Desenho.PEDRA_CLARA


## Meio do lugar de cada jogador na tela.
func _assento(jogador: int) -> Vector2:
	if jogador == HUMANO:
		return Vector2(size.x / 2, size.y - 90)
	var linha := _nesta_linha()
	return Vector2(size.x / 2 + (linha.find(jogador) - (linha.size() - 1) / 2.0) * (_largura_painel() + _espaco_painel()), 76)


func _largura_painel() -> float:
	var quantos := maxi(_nesta_linha().size(), 1)
	return minf(LARGURA_PAINEL, floorf((size.x - _margem() * 2 - _espaco_painel() * (quantos - 1)) / quantos))


func _espaco_painel() -> float:
	return ESPACO_PAINEL if _nesta_linha().size() <= 4 else 10.0


## Quem aparece na linha de cima: todos, menos você e as mesas.
func _nesta_linha() -> Array:
	return range(1, adversarios + 1).filter(func(j): return regras == null or not regras.mesas.has(j))


## Os adversários recebem cartas viradas saindo do monte. As suas são animadas em leque.gd.
func _mostrar_compras() -> void:
	var novas := []
	for jogador in regras.maos.size():
		novas.append(regras.maos[jogador].size())
		var tinha: int = 0 if quantidades.is_empty() else quantidades[jogador]
		var ganhou: int = novas[jogador] - tinha
		if modo == Regras.ARENA:  # quem joga a carta já compra, e a conta acima vem com uma a menos
			for evento in eventos:
				if evento[0] in ["+2", "+4", "+7"] and evento[1] == jogador:
					ganhou = evento[2]
		if ganhou > 0:
			var ate: float = chegada + minf((ganhou - 1) * Ritmo.ENTRE_COMPRAS, 1.6) + Ritmo.COMPRAR
			cena = maxf(cena, ate + 0.6)
			if not quantidades.is_empty():
				efeitos.contar("+" + str(ganhou), Desenho.LATAO, -1, _lugar_do_saldo(jogador), ate - 0.2)
		if jogador == HUMANO:
			continue
		for i in clampi(ganhou, 0, 4):
			var verso := CartaVisual.new()
			verso.configurar(null, true)
			verso.mouse_filter = Control.MOUSE_FILTER_IGNORE
			verso.focus_mode = Control.FOCUS_NONE
			verso.position = _lugar_do_monte()
			verso.modulate.a = 0.0
			efeitos.add_child(verso)
			var destino := _assento(jogador) - CartaVisual.TAMANHO / 2 + Vector2(i * 24, 0)
			var voo := verso.create_tween()
			voo.tween_interval(chegada + i * Ritmo.ENTRE_COMPRAS)
			voo.tween_property(verso, "modulate:a", 1.0, 0.05)
			voo.tween_property(verso, "position", destino, Ritmo.COMPRAR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			voo.parallel().tween_property(verso, "scale", Vector2(0.45, 0.45), Ritmo.COMPRAR)
			voo.tween_property(verso, "modulate:a", 0.0, 0.2)
			voo.tween_callback(verso.queue_free)
	quantidades = novas


func _lugar_do_monte() -> Vector2:
	return _centro() + Vector2(-226, 0) - CartaVisual.TAMANHO / 2


func _pulsar(no: Control) -> void:
	no.create_tween().tween_property(no, "scale", Vector2.ONE, 0.4).from(Vector2(1.08, 1.08)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _encher(barras: Barras, jogador: int) -> void:
	barras.mostrar(Barras.ler(regras, jogador), [] if barras_antes.is_empty() else barras_antes[jogador], _espera_do_dado(), _espera_da_roxa())


## Lugar de quem caiu e a partida precisa esperar: você, quem criou a sala ou quem joga agora. Ou -1.
func _quem_faz_esperar() -> int:
	if not rede.ligada or presentes.size() != regras.maos.size():
		return -1
	var agora: int = regras.vez if regras.pendente.is_empty() else regras.pendente.respondendo
	for lugar in [rede.lugar, 0, (agora + rede.lugar) % presentes.size()]:
		if presentes[lugar] == 2 and rede.falta(lugar) >= 0:
			return lugar
	return -1


func _texto_aviso() -> String:
	if regras.vencedor >= 0:
		return Idiomas.texto("FIM_DE_JOGO")
	var ausente := _quem_faz_esperar()
	if ausente >= 0:
		var falta := rede.falta(ausente)
		var tempo := "%d:%02d" % [falta / 60, falta % 60]
		if ausente == rede.lugar:
			return Idiomas.texto("SEM_CONEXAO", {"tempo": tempo})
		return Idiomas.texto("ESPERA_VOLTAR", {"jogador": regras.nomes[posmod(ausente - rede.lugar, presentes.size())], "tempo": tempo})
	if _minha_resposta():
		return Idiomas.texto("RESPONDA_EFEITO")
	if not regras.pendente.is_empty():
		return Idiomas.texto("ESPERA_RESPOSTA", {"jogador": regras.nomes[regras.pendente.respondendo]})
	if regras.falta_rolar and regras.vez == HUMANO:
		return Idiomas.texto("ROLANDO_ENERGIA")
	if not _minha_vez():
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
	linha_adversarios.position = Vector2(0, 14)
	linha_adversarios.size = Vector2(size.x, 0)
	linha_adversarios.add_theme_constant_override("separation", int(_espaco_painel()))
	var largura := _largura_painel()
	var estreito := _nesta_linha().size() > 4
	var dentro := largura - (20 if estreito else 28)
	for jogador in _nesta_linha():
		var quantidade: int = regras.maos[jogador].size()
		var da_vez: bool = regras.vez == jogador and regras.vencedor < 0
		var painel := PanelContainer.new()
		painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_theme_stylebox_override("panel", _placa(Desenho.NOITE, 14, _borda(quantidade, da_vez), 4 if da_vez or quantidade == 1 else 3, 10 if estreito else 14, 8))
		painel.custom_minimum_size.x = largura
		painel.pivot_offset = Vector2(largura / 2, 55)
		var coluna := VBoxContainer.new()
		coluna.add_theme_constant_override("separation", 2)
		var nome := Label.new()
		nome.text = regras.nomes[jogador] if estreito else Idiomas.contar("MAO", quantidade, {"jogador": regras.nomes[jogador]})
		nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.custom_minimum_size.y = 34  # igual para todos: a letra menor não desalinha as barras
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_caber(nome, 24, dentro)
		if da_vez:
			nome.add_theme_color_override("font_color", Desenho.LUZ)
		var cartas := HBoxContainer.new()
		cartas.alignment = BoxContainer.ALIGNMENT_CENTER
		cartas.add_theme_constant_override("separation", 8 if estreito else -10)
		# No painel estreito, uma carta e o número. No largo, todas as cartas.
		for i in mini(quantidade, 1 if estreito else 14):
			var verso := Panel.new()
			verso.custom_minimum_size = Vector2(25, 36)
			verso.add_theme_stylebox_override("panel", Desenho.placa(Desenho.AMEIXA, 5, Desenho.LATAO, 2))
			cartas.add_child(verso)
		if estreito and quantidade > 0:
			cartas.add_child(_criar_titulo(str(quantidade), 26))
		coluna.add_child(nome)
		coluna.add_child(cartas)
		var critical := modo != Regras.CLASSICO
		var baixo: Control = Barras.new() if critical else Control.new()
		if not critical:
			baixo.custom_minimum_size.y = 12
		coluna.add_child(baixo)
		if not regras.vivo(jogador):
			nome.text = Idiomas.texto("MAO_FORA", {"jogador": regras.nomes[jogador]})
			_caber(nome, 24, dentro)
			cartas.custom_minimum_size.y = 36
		painel.add_child(coluna)
		linha_adversarios.add_child(painel)
		if critical:
			_encher(baixo, jogador)
		# Os quadros são refeitos a cada mudança. Só na primeira vez o de quem morreu espera o dado parar.
		if regras.vivo(jogador):
			apagados.erase(jogador)
		elif apagados.has(jogador):
			painel.modulate.a = 0.45
		else:
			var apagar := painel.create_tween()
			apagar.tween_interval(_espera_do_dado())
			apagar.tween_property(painel, "modulate:a", 0.45, 0.01)
			apagar.tween_callback(func(): apagados[jogador] = true)
		if da_vez and mudou_vez:
			_pulsar(painel)


func _mostrar_mesa(origem: Vector2) -> void:
	dado.position = _centro() - dado.size / 2
	dado.sentido = regras.sentido if regras.jogadores() > 2 else 0
	dado.queue_redraw()
	if cor_mostrada != regras.cor_ativa:
		dado.pintar(Desenho.CORES[regras.cor_ativa], cor_mostrada >= 0)
		cor_mostrada = regras.cor_ativa
	var pode_comprar := _minha_vez() and regras.comprada == null and (tutorial == null or comprando)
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
			topo.rotation_degrees = -12
			var voo := topo.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			voo.tween_property(topo, "position", destino, Ritmo.JOGAR)
			voo.tween_property(topo, "rotation", 0.0, Ritmo.JOGAR)
			# Levanta no meio do caminho e pousa.
			voo.tween_property(topo, "scale", Vector2(1.2, 1.2), Ritmo.JOGAR / 2)
			voo.tween_property(topo, "scale", Vector2.ONE, Ritmo.JOGAR / 2).set_delay(Ritmo.JOGAR / 2)
			var especial: bool = regras.topo().tipo != Carta.Tipo.NUMERO
			voo.chain().tween_callback(som.play)
			voo.tween_callback(efeitos.bater.bind(_centro(), Desenho.CORES[regras.cor_ativa], especial))
		ultima_mostrada = regras.topo()


func _clicar_monte() -> void:
	if not _em_descanso() and tutorial == null:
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
	mao.mostrar(cartas, func(carta): return _minha_vez() and _pode_jogar(carta), 0.62 if _minha_vez() else 0.3, _margem(), _lugar_do_monte(), chegada, regras.pode_ativar, func(carta): return _minha_vez() and regras.serve_para_combo(carta))


# --- Janelas: menu, escolha de cor e fim ---

func _abrir_menu(manter_sala := false) -> void:
	partida += 1
	_tirar_tutorial()
	if not manter_sala:
		rede.sair()
	aguardando = -1
	presentes = []
	regras = null
	revisao.limpar()
	_atualizar()
	_fechar_camada()
	_permitir_selecao(false)
	camada = Menu.new()
	camada.conta = conta
	camada.pode_voltar = not manter_sala and not rede.lugar_guardado().is_empty()
	camada.z_index = 5
	camada.jogar.connect(nova_partida)
	camada.tutorial.connect(iniciar_tutorial)
	camada.criar_sala.connect(_criar_sala)
	camada.ajustar_sala.connect(_ajustar_sala)
	camada.pronto.connect(func(): rede.pronto(not rede.eu_pronto()))
	camada.apelido.text = rede.nome
	camada.renomear.connect(rede.renomear)
	camada.virar_mesa.connect(rede.virar_mesa)
	camada.voltar_partida.connect(_voltar_para_a_partida)
	camada.entrar_na_sala.connect(_entrar_na_sala)
	camada.leu_convite.connect(_entrar_pelo_link)
	camada.sair_da_sala.connect(rede.sair)
	camada.mostrou.connect(_por_tela_cheia)
	add_child(camada)
	gire.move_to_front()
	_focar()


## Sair no meio da partida precisa de confirmação. Os outros continuam jogando enquanto isso.
func _perguntar_desistir() -> void:
	var coluna := _criar_camada(Color(Desenho.NOITE, 0.6), 0)
	camada.set_meta("voltar", true)
	camada.set_meta("desistir", true)
	var titulo := _criar_titulo("DESISTIR_PERGUNTA", 40)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var frase := _criar_titulo("DESISTIR_FRASE", 24)
	if rede.ligada:
		frase.text = "DESISTIR_FRASE_DONO" if rede.dono else ("DESISTIR_FRASE_MESA" if _sou_mesa() else "DESISTIR_FRASE_SALA")
	frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(frase)
	var linha := _criar_linha(coluna)
	for dados in [["CONTINUAR", _voltar, true], ["DESISTIR", _abrir_menu, false]]:
		var botao := Button.new()
		_estilizar(botao, dados[0], dados[2])
		botao.custom_minimum_size = Vector2(260, 76)
		botao.pressed.connect(dados[1])
		linha.add_child(botao)
	camada.set_meta("primeiro", linha.get_child(0))
	_focar()


## Vitória é um 20 no dado; derrota é um 1.
func _abrir_fim() -> void:
	var venceu := regras.vencedor == HUMANO or _sou_mesa() or tutorial != null  # a mesa comemora com quem ganhou
	var arte := Arte.new("dado", Vector2(300, 300))
	arte.texto = "20" if venceu else "1"
	arte.pintar(Desenho.CORES[regras.cor_ativa] if venceu else Desenho.AMEIXA)
	var sobraram: int = regras.maos[HUMANO].size()
	var titulo := ""
	var texto := ""
	if _sou_mesa():
		titulo = _frase("VENCEU", regras.vencedor)
		texto = Idiomas.texto("MESA_FIM")
	elif not regras.vivo(HUMANO) and rede.ligada:
		titulo = _frase("VENCEU", regras.vencedor)
		texto = _frase("ELIMINADO", HUMANO)
	elif not regras.vivo(HUMANO):
		# A partida acaba para você, mesmo que os outros ainda estejam jogando.
		titulo = _frase("ELIMINADO", HUMANO)
		texto = Idiomas.texto("FIM_ELIMINADO_FRASE")
	else:
		titulo = _frase("VENCEU", regras.vencedor)
		texto = Idiomas.contar("SOBRARAM", sobraram)
		if venceu:
			texto = Idiomas.texto("VITORIA" if sobraram == 0 and modo != Regras.ARENA else "VITORIA_ELIMINOU")
	var botoes := [["JOGAR_DE_NOVO", nova_partida.bind(adversarios, modo, escolhas), true], ["MENU", _abrir_menu, false], ["HISTORICO", _abrir_historico, false]]
	if rede.ligada:
		botoes[0][1] = _jogar_outra
	if tutorial != null:
		titulo = "TUTORIAL_FIM"
		texto = "TUTORIAL_%s_FIM" % tutorial.nome.to_upper()
		var seguinte := tutorial.seguinte()
		botoes = [["TUTORIAL_JOGAR", _sair_do_tutorial.bind(true), true] if seguinte == "" else ["TUTORIAL_SEGUINTE", iniciar_tutorial.bind(seguinte), true], ["VOLTAR", _sair_do_tutorial, false]]
		botao_menu.visible = false
	_abrir_camada(titulo, texto, botoes, arte, Color(Desenho.NOITE, 0.8))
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
		if tutorial != null and cor != tutorial.cor():
			botao.disabled = true
			botao.add_theme_stylebox_override("disabled", botao.get_theme_stylebox("normal"))
			botao.modulate.a = 0.3
	var voltar := Button.new()
	_estilizar(voltar, "VOLTAR")
	voltar.custom_minimum_size = Vector2(164, 66)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	voltar.pressed.connect(_voltar)
	coluna.add_child(voltar)
	camada.set_meta("primeiro", linha.get_child(tutorial.cor() if tutorial != null else 0))
	if tutorial != null:
		tutorial.orientar(tutorial.texto_da_escolha("_COR"), camada.get_meta("primeiro"), false)
	_focar()


func _jogar_coringa(carta: Carta, cor: int) -> void:
	_fechar_camada()
	_descansar()  # um toque duplo na cor não pode escolher também o alvo
	_oferecer_efeito(carta, cor)


# --- Efeitos do Critical e da Arena ---

## Pergunta se você quer gastar energia. Sem energia ou sem efeito, a carta é jogada direto.
func _oferecer_efeito(carta: Carta, cor: int) -> void:
	var alvos := []
	if _minha_vez() and (regras.maos[HUMANO].size() > 1 or modo == Regras.ARENA) and regras.pode_ativar(carta):
		alvos = regras.alvos(carta)
		if carta.tipo == Carta.Tipo.CORINGA or regras.eu_que_compro(carta):
			alvos = alvos.filter(func(j): return regras.escudo[j] > 0)
	if alvos.is_empty():
		_agir(regras.jogar.bind(carta, cor))
		return
	_abrir_alvos(carta, alvos, func(alvo):
		if carta.tipo == Carta.Tipo.MAIS_QUATRO and not regras.eu_que_compro(carta):
			_abrir_quem_compra(carta, cor, alvo)
		elif not regras.pares(carta).is_empty():
			_oferecer_combo(carta, alvo)
		else:
			_jogar_com_efeito(carta, cor, alvo, false), "SEM_EFEITO" if tutorial == null else "", _jogar_com_efeito.bind(carta, cor, -1, false))
	_marcar_gasto(regras.custo(carta))


## A janela com os alvos do efeito. "escolher" recebe o jogador; "outra" é a opção de baixo.
func _abrir_alvos(carta: Carta, alvos: Array, escolher: Callable, outra := "", acao_da_outra := Callable()) -> void:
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
	for i in alvos.size():
		var alvo: int = alvos[i]
		var texto: String = regras.nomes[alvo]
		if carta.tipo == Carta.Tipo.MAIS_DOIS:
			texto = Idiomas.texto("COMPRAR_TOTAL", {"total": regras.acumulado + 2})
		var botao := _criar_escolha(linhas[i * linhas.size() / alvos.size()], texto, escolher.bind(alvo))
		if carta.tipo != Carta.Tipo.MAIS_DOIS:
			_por_barras(botao, alvo)
		if tutorial != null and i > 0:  # a lição é com o primeiro
			botao.disabled = true
			botao.modulate.a = 0.3
	_terminar_escolha(linha, outra, acao_da_outra)
	if tutorial != null:
		tutorial.orientar(tutorial.texto_da_escolha(), linha.get_child(0))


## A parte clara da sua barra azul é o que o efeito vai gastar.
func _marcar_gasto(quanto: int) -> void:
	barras_voce.gasto = float(quanto) / Numeros.ENERGIA_MAXIMA
	barras_voce.queue_redraw()


## Com mana roxa e outra carta do mesmo número: a roxa pode pagar esta, e a outra vem em seguida.
func _oferecer_combo(carta: Carta, alvo: int) -> void:
	if _em_descanso():
		return
	_descansar()
	var linha := _abrir_escolha("COMBO_PERGUNTA")
	_por_frase(linha, "COMBO_FRASE")
	_criar_escolha(linha, Idiomas.texto("COMBO_FAZER"), _escolher_segunda.bind(carta, alvo))
	if tutorial == null:
		_criar_escolha(linha, Idiomas.texto("COMBO_NORMAL"), _jogar_com_efeito.bind(carta, -1, alvo, false))
	_terminar_escolha(linha)
	_orientar_combo("COMBO", linha)


func _escolher_segunda(carta: Carta, alvo: int) -> void:
	if _em_descanso():
		return
	_descansar()
	var linha := _abrir_escolha("COMBO_SEGUNDA")
	for segunda in regras.pares(carta):
		_por_carta(linha, segunda, _escolher_alvo_da_segunda.bind(carta, alvo, segunda), true)
	_terminar_escolha(linha)
	_marcar_gasto(regras.custo_roxo(carta))
	_orientar_combo("SEGUNDA", linha)


func _escolher_alvo_da_segunda(carta: Carta, alvo: int, segunda: Carta) -> void:
	if _em_descanso():
		return
	_descansar()
	_abrir_alvos(segunda, regras.alvos(segunda), func(outro): _jogar_combo(carta, alvo, segunda, outro))
	_marcar_gasto(regras.custo_roxo(carta) + regras.custo(segunda))
	_orientar_combo("ALVO", camada.get_meta("primeiro").get_parent())


func _jogar_combo(carta: Carta, alvo: int, segunda: Carta, outro: int) -> void:
	if _em_descanso():
		return
	_fechar_camada()
	_agir(regras.jogar.bind(carta, -1, alvo, false, segunda, outro))


func _orientar_combo(passo: String, linha: Control) -> void:
	if tutorial != null:
		tutorial.orientar(Idiomas.texto("TUTORIAL_COMBO_ESCOLHA_" + passo), linha.get_child(0))


## Segunda pergunta do +4 com efeito.
func _abrir_quem_compra(carta: Carta, cor: int, alvo: int) -> void:
	if _em_descanso():
		return
	_descansar()
	var linha := _abrir_escolha("QUEM_COMPRA")
	_criar_escolha(linha, regras.nomes[regras.proximo()], _jogar_com_efeito.bind(carta, cor, alvo, false))
	_criar_escolha(linha, regras.nomes[HUMANO], _jogar_com_efeito.bind(carta, cor, alvo, true))
	_terminar_escolha(linha)
	if tutorial != null:
		tutorial.orientar(tutorial.texto_da_escolha("_QUEM"), linha.get_child(0))


func _jogar_com_efeito(carta: Carta, cor: int, alvo: int, eu_compro: bool) -> void:
	if _em_descanso():
		return
	_fechar_camada()
	_agir(regras.jogar.bind(carta, cor, alvo, eu_compro))


## Segundos até a pessoa terminar de ver as duas cartas de uma reação, ou 0.
func _espera_da_reacao() -> float:
	return (reacao_em + Ritmo.REACAO) * pausa / Ritmo.PAUSA if eventos.any(_eh_reacao) else 0.0


## Se devolveram o seu efeito, a janela só abre depois do aviso: ela cobriria as cartas da reação.
func _pedir_resposta(espera: float) -> void:
	if espera <= 0:
		_abrir_resposta()
		return
	var esta_partida := partida
	var este_efeito := regras.pendente
	await get_tree().create_timer(espera).timeout
	while esta_partida == partida and camada != null:  # a pergunta de desistir está aberta
		await get_tree().process_frame
	if esta_partida == partida and _minha_resposta() and is_same(regras.pendente, este_efeito):
		_abrir_resposta()


## Fora da sua vez: escolha um Block ou Reverse da mão, ou receba o efeito.
func _abrir_resposta() -> void:
	_descansar()  # a janela abre de surpresa: um toque que já vinha não pode responder
	var devolvido: bool = regras.pendente.devolvido
	var autor: int = regras.pendente.primeiro if devolvido else regras.vez
	var titulo := Idiomas.texto("DEVOLVIDO" if devolvido else "ATACADO", {"jogador": regras.nomes[autor], "carta": regras.pendente.carta.nome()})
	var linha := _abrir_escolha(titulo, false)
	_por_frase(linha, "RESPONDER_FRASE")
	for carta in regras.respostas() if tutorial == null else [tutorial.carta()]:
		_por_carta(linha, carta, _responder.bind(carta))
	_terminar_escolha(linha, "RECEBER" if tutorial == null else "", _responder.bind(null))
	if tutorial != null:
		tutorial.orientar(tutorial.texto(), linha.get_child(0))


func _responder(carta: Carta) -> void:
	if not _minha_resposta() or _em_descanso():
		return
	_fechar_camada()
	var acao := regras.nao_responder if carta == null else regras.responder.bind(carta)
	if _convidado():
		_pedir(acao)
		return
	acao.call()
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


## Uma frase entre o título e as opções. No tutorial, a faixa de baixo explica.
func _por_frase(linha: Control, texto: String) -> void:
	var frase := Label.new()
	frase.text = texto
	frase.visible = tutorial == null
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


func _criar_escolha(linha: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	_estilizar(botao, texto, true)
	botao.custom_minimum_size = Vector2(190, 110)
	_caber(botao, 28, 158)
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
	if revisao.visible:
		revisao.esconder()
	elif regras == null:
		if not camada.voltar():
			get_tree().quit()
	elif tutorial != null and (camada == null or not camada.has_meta("voltar")):
		_sair_do_tutorial()
	elif camada != null and _minha_resposta() and not camada.has_meta("desistir"):
		_responder(null)
	elif camada != null and camada.has_meta("voltar"):
		_fechar_camada()
		_atualizar()
	elif camada == null:
		_perguntar_desistir()
	else:
		_abrir_menu()  # a partida já acabou


func _fechar_camada() -> void:
	if camada != null:
		camada.queue_free()
		camada = null
		if tutorial != null:
			tutorial.visible = false
		barras_voce.gasto = 0.0
		barras_voce.queue_redraw()
		_permitir_selecao(true)
		_por_tela_cheia()


## Com uma janela aberta, o teclado não alcança o que está atrás dela.
func _permitir_selecao(pode: bool) -> void:
	for no in [mesa, mao, botao_historico, botao_passar, botao_menu]:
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
	if tutorial != null:  # o botão de sair continua à mão por cima das janelas
		tutorial.visible = false
		botao_menu.move_to_front()
		botao_menu.z_index = 6
	revisao.move_to_front()  # aberta, continua por cima da janela nova
	gire.move_to_front()
	_por_tela_cheia()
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


## Diminui a letra até o texto caber: um apelido pode ser largo.
func _caber(no: Control, letra: int, largura: float) -> void:
	var fonte := no.get_theme_font("font") if no.is_inside_tree() else get_theme_font("font", "Label")
	while letra > 13 and fonte.get_string_size(tr(no.text), HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x > largura:
		letra -= 1
	no.add_theme_font_size_override("font_size", letra)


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

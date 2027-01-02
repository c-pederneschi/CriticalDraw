extends Node
## O multijogador no menu: entrar em uma sala, a sala de espera, o convite e as configurações dela.
## Só mostra e avisa o que a pessoa quer, pelos sinais do menu. Quem fala com a rede é salas.gd.

const Menu := preload("res://scripts/menu.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Visao := preload("res://scripts/visao.gd")
const QR := preload("res://scripts/qr.gd")
const Regras := preload("res://scripts/regras.gd")
const Opcoes := preload("res://scripts/opcoes.gd")
const Pecas := preload("res://scripts/pecas.gd")
const PecasMenu := preload("res://scripts/pecas_menu.gd")
const Regua := preload("res://scripts/regua.gd")
const MODOS := [Regras.CRITICAL, Regras.ARENA, Regras.SOBREVIVENCIA, Regras.CLASSICO]
const MAXIMO_MESAS := 4
const SALA_PADRAO := {"modo": Regras.CRITICAL, "alvo_livre": true, "ajudar_outros": true, "ajuste_custo": 0}  # com 4 lugares

var menu: Menu
var codigo := LineEdit.new()
var aviso_entrar: Label
var apelido := LineEdit.new()
var espera_apelido := Timer.new()  # manda o nome um pouco depois da última letra
var apelido_mudou := false
var texto_conexao: Label
var codigo_sala := LineEdit.new()  # só para ler, mas dá para selecionar
var botao_codigo: Button
var qr := QR.new()  # abre o jogo direto na sala
var codigo_convite: Label
var botao_link: Button
var link_sala := ""
static var tem_leitor := _tem_leitor()
var _ao_ler: JavaScriptObject = null  # precisa ficar guardado enquanto a câmera está aberta
var lugares_sala := GridContainer.new()  # um cartão por jogador
var resumo_sala: Label
var botao_ajustes: Button
var botao_sala: Button
var botao_mesa: Button
var sou_mesa := false
var titulo_apelido: Label
var regra_sala: Label
# Configurações da sala, vindas do servidor.
var ajustes := SALA_PADRAO.duplicate()
var total_sala := 4
var gente_sala := 1
var numero_sala: Label
var menos_sala: Button
var mais_sala: Button
var botoes_modo_sala := {}
var botoes_ajuste := {}
var opcoes_critical_sala := VBoxContainer.new()
var regua_custo_sala: Regua  # nas configurações da sala
var regua_resumo: Regua  # na sala, para todos verem
var linha_resumo := HBoxContainer.new()


func _init(dono: Menu) -> void:
	menu = dono


func criar() -> void:
	_criar_multijogador()
	_criar_entrar()
	_criar_conexao()
	_criar_sala_de_espera()
	_criar_convite()
	_criar_ajustes()


func _criar_multijogador() -> void:
	var coluna := menu.criar_coluna("multijogador", 24)
	coluna.add_child(Pecas.criar_texto("MENU_MULTIJOGADOR", 48))
	coluna.set_meta("primeiro", PecasMenu.criar_opcao(coluna, "MENU_CRIAR_SALA", "MENU_CRIAR_SALA_FRASE", _criar_sala))
	PecasMenu.criar_opcao(coluna, "MENU_ENTRAR_SALA", "LEITOR_BOTAO_FRASE" if tem_leitor else "MENU_ENTRAR_SALA_FRASE", _abrir_entrar)
	PecasMenu.criar_botao(coluna, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO)


## Só no navegador de um aparelho com toque e câmera. O leitor fica na página, em leitor/leitor.js.
static func _tem_leitor() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.temLeitorQR&&window.temLeitorQR())"))


## Abre a câmera por cima do jogo. O QR Code da sala leva direto para ela; o de outra coisa só avisa.
func _ler_qr() -> void:
	var textos := {"VOLTAR": Idiomas.texto("VOLTAR")}
	for qual in ["FRASE", "OUTRO", "NEGADA", "SEM", "TROCAR"]:
		textos[qual] = Idiomas.texto("LEITOR_" + qual)
	_ao_ler = JavaScriptBridge.create_callback(func(dados: Array):
		if str(dados[0]) != "":
			menu.leu_convite.emit(str(dados[0])))
	JavaScriptBridge.get_interface("window").lerQR(JSON.stringify(textos), _ao_ler)


## A sala abre direto, com as configurações padrão. Quem criou muda lá dentro.
func _criar_sala() -> void:
	menu.criar_sala.emit(menu.MAXIMO_ADVERSARIOS, SALA_PADRAO.modo, {"alvo_livre": SALA_PADRAO.alvo_livre, "ajudar_outros": SALA_PADRAO.ajudar_outros, "ajuste_custo": SALA_PADRAO.ajuste_custo})


## As duas formas de entrar, lado a lado, com o passo a passo de cada uma. Sem leitor, só o código.
func _criar_entrar() -> void:
	var coluna := menu.criar_moldura("entrar")
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := Pecas.criar_texto("MENU_ENTRAR_SALA", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	PecasMenu.criar_botao(alto, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 24)
	coluna.add_child(lados)
	var lado := _criar_passos(lados, "ENTRAR_CODIGO")
	codigo.placeholder_text = "AB23"
	codigo.max_length = 40
	codigo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	PecasMenu.preparar_campo(codigo, Vector2(230, 80), 40)
	codigo.text_submitted.connect(func(_texto): _entrar())
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	lado.add_child(linha)
	linha.add_child(codigo)
	menu.telas.entrar.set_meta("primeiro", PecasMenu.criar_botao(linha, "MENU_ENTRAR", _entrar, Vector2(196, 80), true))
	if tem_leitor:
		PecasMenu.criar_botao(_criar_passos(lados, "ENTRAR_QR"), "LEITOR_BOTAO", _ler_qr, Vector2(440, 80), true)
	aviso_entrar = PecasMenu.criar_frase("", 440)
	aviso_entrar.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(aviso_entrar)


## Um quadro com título e três passos numerados. O que a pessoa usa vai embaixo deles.
func _criar_passos(lados: Control, chave: String) -> VBoxContainer:
	var placa := PecasMenu.criar_placa(Desenho.PEDRA_CLARA.darkened(0.25), Desenho.ESTANHO, 22, 18)
	placa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lados.add_child(placa)
	var lado := PecasMenu.criar_lado(placa, chave, 14)
	for i in 3:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		lado.add_child(linha)
		var numero := Pecas.criar_texto(str(i + 1), 26)
		numero.add_theme_color_override("font_color", Desenho.LUZ)
		numero.custom_minimum_size.x = 20
		numero.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		linha.add_child(numero)
		linha.add_child(PecasMenu.criar_frase("%s_%d" % [chave, i + 1], 408))
	var folga := Control.new()  # deixa os botões dos dois quadros na mesma altura
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lado.add_child(folga)
	return lado


func _abrir_entrar() -> void:
	aviso_entrar.text = ""
	menu.mostrar("entrar")


func _entrar() -> void:
	aviso_entrar.text = "MENU_CONECTANDO"
	menu.entrar_na_sala.emit(codigo.text)


## Só um recado: conectando, ou por que não deu certo.
func _criar_conexao() -> void:
	var coluna := menu.criar_coluna("conexao", 32)
	coluna.add_child(Pecas.criar_texto("MENU_MULTIJOGADOR", 48))
	texto_conexao = PecasMenu.criar_frase("", 560)
	texto_conexao.add_theme_font_size_override("font_size", 26)
	coluna.add_child(texto_conexao)
	coluna.set_meta("primeiro", PecasMenu.criar_botao(coluna, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO))


## Painel com o código em cima, os jogadores à esquerda, e o seu nome e as configurações à direita.
func _criar_sala_de_espera() -> void:
	var coluna := menu.criar_moldura("sala")
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 20)
	coluna.add_child(alto)
	var titulo := Pecas.criar_texto("MENU_SALA_TITULO", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	var legenda := Pecas.criar_texto("MENU_SALA_CODIGO", 24)
	legenda.add_theme_color_override("font_color", Desenho.discreto)
	alto.add_child(legenda)
	var placa := PecasMenu.criar_placa(Desenho.NOITE, Desenho.LATAO, 24, 0)
	alto.add_child(placa)
	codigo_sala.editable = false
	codigo_sala.expand_to_text_length = true
	PecasMenu.traduzir_menu(codigo_sala)
	# Um toque seleciona o código inteiro; arrastar seleciona um pedaço.
	codigo_sala.focus_entered.connect(codigo_sala.select_all)
	codigo_sala.gui_input.connect(func(evento):
		if evento is InputEventMouseButton and not evento.pressed:
			await get_tree().process_frame  # o próprio clique desfaz a seleção
			if not codigo_sala.has_selection():
				codigo_sala.select_all())
	codigo_sala.alignment = HORIZONTAL_ALIGNMENT_CENTER
	codigo_sala.add_theme_font_size_override("font_size", 56)
	codigo_sala.add_theme_color_override("font_uneditable_color", Desenho.LUZ)
	codigo_sala.add_theme_color_override("font_selected_color", Desenho.NOITE)
	codigo_sala.add_theme_color_override("selection_color", Desenho.LATAO)
	for estado in ["normal", "read_only", "focus"]:
		codigo_sala.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	codigo_sala.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	placa.add_child(codigo_sala)
	botao_codigo = PecasMenu.criar_botao(alto, "COPIAR", _copiar_codigo, PecasMenu.BOTAO_PEQUENO)
	botao_codigo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_codigo.add_theme_font_size_override("font_size", 24)
	var botao_qr := PecasMenu.criar_botao(alto, "CONVITE_BOTAO", menu.mostrar.bind("convite"), Vector2(160, 70), true)
	botao_qr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_qr.add_theme_font_size_override("font_size", 24)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 40)
	coluna.add_child(lados)
	lugares_sala.custom_minimum_size = Vector2(640, 4 * 76 + 3 * 12)  # não muda de altura com menos lugares
	lados.add_child(lugares_sala)
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 12)
	lados.add_child(direita)
	titulo_apelido = Pecas.criar_texto("MENU_APELIDO", 24)
	direita.add_child(titulo_apelido)
	apelido.max_length = menu.MAIOR_NOME
	apelido.placeholder_text = "MENU_APELIDO_VAZIO"
	PecasMenu.preparar_campo(apelido, Vector2(420, 64), 28)
	apelido.text_changed.connect(func(_texto):
		apelido_mudou = true
		espera_apelido.start(0.6))
	apelido.text_submitted.connect(func(_texto): _guardar_apelido())
	apelido.focus_exited.connect(_guardar_apelido)
	direita.add_child(apelido)
	espera_apelido.one_shot = true
	espera_apelido.timeout.connect(_guardar_apelido)
	add_child(espera_apelido)
	var quadro := PecasMenu.criar_placa(Desenho.PEDRA, Desenho.PEDRA_CLARA.lightened(0.1), 20, 12)
	quadro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	direita.add_child(quadro)
	var resumo := VBoxContainer.new()
	quadro.add_child(resumo)
	resumo_sala = Pecas.criar_texto("", 24)
	resumo.add_child(resumo_sala)
	linha_resumo.add_theme_constant_override("separation", 12)
	resumo.add_child(linha_resumo)
	linha_resumo.add_child(Pecas.criar_texto("MENU_CUSTO", 24))
	regua_resumo = Regua.new()
	regua_resumo.custom_minimum_size = Vector2(150, 20)
	linha_resumo.add_child(regua_resumo)
	botao_ajustes = PecasMenu.criar_botao(direita, "MENU_SALA_MUDAR", menu.mostrar.bind("ajustes"), Vector2(420, 66))
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	botao_mesa = PecasMenu.criar_botao(baixo, "MESA_OPCAO", func(): menu.virar_mesa.emit(not sou_mesa), Vector2(290, 70))
	botao_mesa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_mesa.add_theme_font_size_override("font_size", 24)
	botao_mesa.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for estado in ["normal", "hover", "pressed", "disabled"]:
		botao_mesa.get_theme_stylebox(estado).content_margin_left = 62  # o espaço da caixa
	botao_mesa.draw.connect(_marcar_caixa)
	regra_sala = PecasMenu.criar_frase("MENU_SALA_REGRA", 280)
	regra_sala.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regra_sala.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baixo.add_child(regra_sala)
	PecasMenu.criar_botao(baixo, "VOLTAR", menu.voltar, Vector2(160, 70)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_sala = PecasMenu.criar_botao(baixo, "MENU_PRONTO", _marcar_pronto, Vector2(240, 80), true)
	menu.telas.sala.set_meta("primeiro", botao_sala)


## A caixa do botão da mesa: vazia, ou cheia com um "certo".
func _marcar_caixa() -> void:
	var caixa := Rect2(18, botao_mesa.size.y / 2 - 17, 30, 30)
	var cor := Desenho.LETRA_DESATIVADA if botao_mesa.disabled else Desenho.OSSO
	botao_mesa.draw_rect(caixa, Desenho.NOITE)
	botao_mesa.draw_rect(caixa, cor, false, 3)
	if sou_mesa:
		botao_mesa.draw_polyline(PackedVector2Array([caixa.position + Vector2(6, 15), caixa.position + Vector2(13, 22), caixa.position + Vector2(25, 7)]), Desenho.LUZ if not botao_mesa.disabled else cor, 5)


## O cartão de um lugar: dado com o número, nome e situação. A mesa tem número -1, e uma tela no lugar do dado.
func _criar_lugar(nome: String, estado: String, tom: Color, meu: bool, vazio: bool, numero: int, altura: int) -> void:
	var cartao := PecasMenu.criar_placa(Desenho.PEDRA_ESCURA if vazio or numero < 0 else Desenho.NOITE, Desenho.LATAO if meu else Desenho.PEDRA_CLARA, 18, 6)
	cartao.custom_minimum_size.y = altura
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lugares_sala.add_child(cartao)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	cartao.add_child(linha)
	if numero < 0:
		linha.add_child(_criar_tela(altura - 20))
	else:
		var figura := Arte.new("dado", Vector2(altura - 20, altura - 20))
		figura.texto = str(numero + 1)
		figura.letra = 2.1
		figura.pintar(Desenho.CORES[4] if vazio else Desenho.CORES[numero % 4].darkened(0.0 if numero < 4 else 0.35))
		figura.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(figura)
	# Em duas colunas, a situação fica embaixo do nome.
	var apertado := lugares_sala.columns > 1
	var textos: BoxContainer = linha
	if apertado:
		cartao.get_theme_stylebox("panel").set_content_margin_all(4)
		cartao.get_theme_stylebox("panel").content_margin_left = 14
		textos = VBoxContainer.new()
		textos.add_theme_constant_override("separation", -4)
		textos.alignment = BoxContainer.ALIGNMENT_CENTER
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(textos)
	var letreiro := Pecas.criar_texto(nome, 20 if apertado else 26)
	letreiro.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	letreiro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vazio:
		letreiro.add_theme_color_override("font_color", Desenho.ESTANHO)
	else:
		letreiro.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # é o nome de uma pessoa
	textos.add_child(letreiro)
	var situacao := Pecas.criar_texto(estado, 16 if apertado else 22)
	situacao.add_theme_color_override("font_color", tom)
	textos.add_child(situacao)


## O desenho de uma televisão, para o aparelho que só mostra o jogo.
func _criar_tela(lado: float) -> Control:
	var figura := Control.new()
	figura.custom_minimum_size = Vector2(lado, lado)
	figura.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figura.draw.connect(func() -> void:
		var vidro := Rect2(lado * 0.05, lado * 0.14, lado * 0.9, lado * 0.56)
		figura.draw_rect(vidro, Desenho.NOITE)
		figura.draw_rect(vidro, Desenho.LATAO, false, 2.5)
		figura.draw_line(Vector2(lado / 2, lado * 0.7), Vector2(lado / 2, lado * 0.86), Desenho.LATAO, 2.5)
		figura.draw_line(Vector2(lado * 0.28, lado * 0.87), Vector2(lado * 0.72, lado * 0.87), Desenho.LATAO, 2.5))
	return figura


func _marcar_pronto() -> void:
	_guardar_apelido()
	menu.pronto.emit()


## Manda o nome para a sala e lembra dele para a próxima vez.
func _guardar_apelido() -> void:
	if not apelido_mudou:
		return
	apelido_mudou = false
	espera_apelido.stop()
	var nome := apelido.text.strip_edges()
	Opcoes.guardar("partida", "apelido", nome)
	menu.renomear.emit(nome)


## Sala de espera. É chamada de novo sempre que alguém entra, sai, marca "Pronto" ou muda algo.
func mostrar_sala(rede: Node) -> void:
	if codigo_sala.text != rede.codigo:  # escrever de novo desfaz a seleção
		codigo_sala.text = rede.codigo
		codigo_convite.text = rede.codigo
		link_sala = rede.link()
		qr.texto = link_sala
	ajustes = SALA_PADRAO.merged(rede.ajustes, true)
	ajustes.ajuste_custo = int(ajustes.ajuste_custo)  # pela rede, chega com vírgula
	for cartao in lugares_sala.get_children():
		lugares_sala.remove_child(cartao)
		cartao.queue_free()
	var apelidos: Array = rede.apelidos()
	var mesas: Array = rede.mesas()
	# Até 8 jogadores e 4 mesas: com mais de 5 cartões, eles ficam em duas colunas.
	var altura := 58 if rede.pessoas.size() > 4 else 76
	lugares_sala.columns = 2 if rede.pessoas.size() > 5 else 1
	lugares_sala.add_theme_constant_override("h_separation", 12)
	lugares_sala.add_theme_constant_override("v_separation", 12 if altura > 58 else (9 if lugares_sala.columns == 1 else 6))
	# Nas ondas, um lugar vazio não joga e também não conta no número de cada um.
	var sem_numero: Array = mesas + (range(rede.pessoas.size()).filter(func(i): return not rede.pessoa(i)) if Regras.modo_tem_ondas(ajustes.modo) else [])
	# As mesas não são jogadores: ficam depois de todos, com outro desenho.
	for lugar in range(rede.pessoas.size()).filter(func(i): return not mesas.has(i)) + mesas:
		var numero := -1 if mesas.has(lugar) else Visao.numero(lugar, sem_numero)
		if not rede.pessoa(lugar):
			_criar_lugar("MENU_SALA_VAZIO", "MENU_SALA_LIVRE" if Regras.modo_tem_ondas(ajustes.modo) else "MENU_SALA_COMPUTADOR", Desenho.ESTANHO, false, true, numero, altura)
			continue
		var nome := Visao.apelido_da_mesa(apelidos[lugar]) if mesas.has(lugar) else Visao.apelido(apelidos[lugar], numero)
		if lugar == rede.lugar:
			nome = Idiomas.texto("MENU_SALA_VOCE", {"jogador": nome})
		var estado := ["MENU_SALA_FALTA", Desenho.LUZ]
		if rede.falta(lugar) >= 0:
			estado = ["MENU_SALA_CAIU", Desenho.CORES[0].lightened(0.35)]
		elif rede.pessoas[lugar].pronto:
			estado = ["MENU_SALA_PRONTO", Desenho.CORES[2].lightened(0.4)]
		_criar_lugar(nome, estado[0], estado[1], lugar == rede.lugar, false, numero, altura)
	total_sala = rede.vagas()
	gente_sala = rede.pessoas.filter(func(p): return p != null and not p.get("mesa", false)).size()
	sou_mesa = mesas.has(rede.lugar)
	for no in [titulo_apelido, apelido]:  # a mesa não tem nome: não é um jogador
		no.visible = not sou_mesa
	# Para voltar a jogar é preciso um lugar livre.
	botao_mesa.disabled = rede.eu_pronto() or not rede.conectada or (gente_sala >= total_sala if sou_mesa else mesas.size() >= MAXIMO_MESAS)
	botao_mesa.queue_redraw()
	regra_sala.text = "MESA_REGRA" if sou_mesa else "MENU_SALA_REGRA"
	_escrever_ajustes()
	botao_ajustes.visible = rede.dono
	botao_ajustes.disabled = rede.eu_pronto() or not rede.conectada
	botao_sala.text = "MENU_CANCELAR_PRONTO" if rede.eu_pronto() else "MENU_PRONTO"
	botao_sala.disabled = not rede.conectada
	# Quem está mudando as configurações ou mostrando o QR Code continua lá, mesmo se alguém entrar.
	if menu.atual != "convite" and (menu.atual != "ajustes" or botao_ajustes.disabled):
		_mostrar_se_preciso("sala", botao_sala)


# --- Convite: o QR Code e o link da sala ---

func _criar_convite() -> void:
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 48)
	menu.criar_moldura("convite").add_child(lados)
	qr.custom_minimum_size = Vector2(520, 520)  # grande, para ler de longe em uma mesa ou TV
	lados.add_child(qr)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 20)
	lados.add_child(coluna)
	coluna.add_child(Pecas.criar_texto("CONVITE_TITULO", 44))
	coluna.add_child(PecasMenu.criar_frase("CONVITE_FRASE", 420))
	codigo_convite = Pecas.criar_texto("", 72)
	codigo_convite.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	codigo_convite.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(codigo_convite)
	botao_link = PecasMenu.criar_botao(coluna, "CONVITE_COPIAR", _copiar_link, Vector2(320, 76), true)
	menu.telas.convite.set_meta("primeiro", PecasMenu.criar_botao(coluna, "MENU_SALA_VOLTAR", menu.voltar, Vector2(320, 76)))


func _copiar_link() -> void:
	botao_link.text = "COPIADO" if await menu.copiar(link_sala) else "COPIAR_FALHOU"
	await get_tree().create_timer(2.0).timeout
	botao_link.text = "CONVITE_COPIAR"


# --- Configurações da sala: só para quem criou, enquanto não marcou "Pronto" ---

func _criar_ajustes() -> void:
	var coluna := menu.criar_coluna("ajustes", 16)
	coluna.add_child(Pecas.criar_texto("MENU_SALA_AJUSTES", 44))
	var modos := HBoxContainer.new()
	modos.add_theme_constant_override("separation", 12)
	coluna.add_child(modos)
	for qual in MODOS:
		botoes_modo_sala[qual] = PecasMenu.criar_botao(modos, "MENU_" + qual.to_upper(), _mudar_ajuste.bind("modo", qual), Vector2(190 if qual == Regras.SOBREVIVENCIA else 136, 70))
		botoes_modo_sala[qual].add_theme_font_size_override("font_size", 22)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	menos_sala = PecasMenu.criar_seta(linha, "SALA_MENOS", -1, _mudar_total.bind(-1))
	numero_sala = Pecas.criar_texto("", 34)
	numero_sala.custom_minimum_size.x = 210
	numero_sala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(numero_sala)
	mais_sala = PecasMenu.criar_seta(linha, "SALA_MAIS", 1, _mudar_total.bind(1))
	menos_sala.focus_neighbor_right = menos_sala.get_path_to(mais_sala)
	mais_sala.focus_neighbor_left = mais_sala.get_path_to(menos_sala)
	opcoes_critical_sala.add_theme_constant_override("separation", 12)
	coluna.add_child(opcoes_critical_sala)
	for qual in menu.ESCOLHAS:
		botoes_ajuste[qual] = PecasMenu.criar_opcao(opcoes_critical_sala, "", menu.ESCOLHAS[qual] + "_FRASE", _virar_ajuste.bind(qual))
		botoes_ajuste[qual].custom_minimum_size = Vector2(440, 66)
	regua_custo_sala = PecasMenu.criar_custo(opcoes_critical_sala, "CUSTO_SALA", func(quanto): _mudar_ajuste("ajuste_custo", Regua.somar(ajustes.ajuste_custo, quanto)))
	coluna.set_meta("primeiro", PecasMenu.criar_botao(coluna, "MENU_SALA_VOLTAR", menu.voltar, Vector2(320, 76), true))
	_escrever_ajustes()


func _mudar_ajuste(qual: String, valor: Variant) -> void:
	if ajustes[qual] == valor:
		return
	ajustes[qual] = valor
	total_sala = mini(total_sala, Regras.maximo_de_pessoas(ajustes.modo))
	_mandar_ajustes()


func _virar_ajuste(qual: String) -> void:
	_mudar_ajuste(qual, not ajustes[qual])


## Não dá para ter menos lugares do que pessoas na sala.
func _mudar_total(quanto: int) -> void:
	total_sala = clampi(total_sala + quanto, maxi(2, gente_sala), Regras.maximo_de_pessoas(ajustes.modo))
	_mandar_ajustes()


func _mandar_ajustes() -> void:
	_escrever_ajustes()
	menu.ajustar_sala.emit(total_sala - 1, ajustes.modo, {"alvo_livre": ajustes.alvo_livre, "ajudar_outros": ajustes.ajudar_outros, "ajuste_custo": ajustes.ajuste_custo})


## Escreve as configurações nas duas telas: o resumo, que todos veem, e os botões de quem criou.
func _escrever_ajustes() -> void:
	var critical := Regras.modo_tem_vida(ajustes.modo)
	var jogadores := Idiomas.texto("MENU_SALA_PESSOAS" if Regras.modo_tem_ondas(ajustes.modo) else "MENU_SALA_JOGADORES", {"total": total_sala})
	var linhas := [Idiomas.texto("MENU_MODO_" + ajustes.modo.to_upper()) + " · " + jogadores]
	for qual in menu.ESCOLHAS:
		var texto: String = menu.ESCOLHAS[qual] + ("_LIGADO" if ajustes[qual] else "_DESLIGADO")
		if critical:
			linhas.append(Idiomas.texto(texto))
		botoes_ajuste[qual].text = texto
		PecasMenu.pintar_botao(botoes_ajuste[qual], ajustes[qual])
	resumo_sala.text = "\n".join(linhas)
	linha_resumo.visible = critical
	regua_resumo.mostrar(ajustes.ajuste_custo)
	regua_custo_sala.mostrar(ajustes.ajuste_custo)
	numero_sala.text = jogadores
	menos_sala.disabled = total_sala <= maxi(2, gente_sala)
	mais_sala.disabled = total_sala >= Regras.maximo_de_pessoas(ajustes.modo)
	opcoes_critical_sala.visible = critical
	for qual in botoes_modo_sala:
		PecasMenu.pintar_botao(botoes_modo_sala[qual], qual == ajustes.modo)
		botoes_modo_sala[qual].disabled = gente_sala > Regras.maximo_de_pessoas(qual)  # ninguém sai da sala


# --- Recados da conexão ---

func mostrar_conexao(texto: String) -> void:
	texto_conexao.text = texto
	if menu.atual != "conexao":
		menu.mostrar("conexao")


## Não tira a seleção do teclado quando a tela já está aberta.
func _mostrar_se_preciso(nome: String, primeiro: Control) -> void:
	var mudou: bool = menu.atual != nome or menu.telas[nome].get_meta("primeiro") != primeiro
	menu.telas[nome].set_meta("primeiro", primeiro)
	if mudou:
		menu.mostrar(nome)


func avisar_rede(motivo: String) -> void:
	aviso_entrar.text = motivo
	menu.mostrar("entrar")


func _copiar_codigo() -> void:
	botao_codigo.text = "COPIADO" if await menu.copiar(codigo_sala.text) else "COPIAR_FALHOU"
	await get_tree().create_timer(2.0).timeout
	botao_codigo.text = "COPIAR"

extends Control
## Menu inicial: jogadores, modo, adversários, como jogar e configurações.
## Os textos são chaves da pasta idiomas/: o Godot traduz sozinho.

signal jogar(quantidade: int, modo: String, escolhas: Dictionary)  # modo: um dos MODOS

signal tutorial(nome: String)  # um dos roteiros de tutorial.gd
signal virar_mesa(valor: bool)  # este aparelho só mostra o jogo
signal criar_sala(quantidade: int, modo: String, escolhas: Dictionary)
signal ajustar_sala(quantidade: int, modo: String, escolhas: Dictionary)  # só quem criou
signal pronto  # marca ou desmarca
signal renomear(nome: String)
signal voltar_partida
signal entrar_na_sala(codigo: String)
signal leu_convite(codigo: String)  # pelo leitor de QR Code
signal sair_da_sala
signal mostrou  # trocou de tela

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Barras := preload("res://scripts/barras.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Conta := preload("res://scripts/conta.gd")
const Visao := preload("res://scripts/visao.gd")
const QR := preload("res://scripts/qr.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const REGRAS := ["MENU_REGRA_INICIO", "MENU_REGRA_COMBINAR", "MENU_REGRA_NENHUMA", "MENU_REGRA_COMPRAR", "MENU_REGRA_VENCER", "MENU_REGRA_CONTROLES"]
# Opções do Critical, ligadas ou desligadas. Chave no arquivo -> começo da chave dos textos.
const MODOS := ["critical", "arena", "classico"]
const ESCOLHAS := {"alvo_livre": "MENU_ALVO", "ajudar_outros": "MENU_AJUDAR"}
const MAXIMO_ADVERSARIOS := 3  # contra o computador
const MAXIMO_SALA := 8  # o mesmo do servidor
const MAXIMO_MESAS := 4
const SALA_PADRAO := {"modo": "critical", "alvo_livre": true, "ajudar_outros": true, "ajuste_custo": 0}  # com 4 lugares
# Para onde o Voltar leva em cada tela. O início não tem para onde voltar.
const ANTERIOR := {
	"jogadores": "inicio",
	"multijogador": "jogadores",
	"entrar": "multijogador",
	"conexao": "multijogador",
	"sala": "multijogador",
	"ajustes": "sala",
	"convite": "sala",
	"conta": "inicio",
	"conta_criar": "conta",
	"conta_entrar": "conta",
	"conta_dentro": "inicio",
	"conta_chave": "conta_dentro",
	"conta_sair": "conta_dentro",
	"conta_excluir": "conta_dentro",
	"modo": "jogadores",
	"adversarios": "modo",
	"tutoriais": "inicio",  # ou a página de ajuda de onde a pessoa veio
	"ajuda": "inicio",
	"ajuda_critical": "ajuda",
	"ajuda_combo": "ajuda_critical",
	"ajuda_arena": "ajuda_combo",
	"configuracoes": "inicio",
}

var abas := {}  # dos tutoriais: modo -> [botão, lista]
var aba := "classico"
var antes_dos_tutoriais := "inicio"
var telas := {}  # "inicio" e as telas de ANTERIOR
var atual := "inicio"
var modo := "classico"
var teclado := false  # mostra a seleção só para quem usa o teclado
var pode_voltar := false  # caiu de uma partida há pouco: a tela inicial oferece a volta
var codigo := LineEdit.new()
var aviso_entrar: Label
var apelido := LineEdit.new()
var linha_apelido := HBoxContainer.new()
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
var enfeite := Control.new()
var sobre := Label.new()  # a marca e a versão, no canto de baixo
var dado := Arte.new("dado", Vector2(330, 330))
var cartas: Array = []
var modo_escolhido: Label
var botao_som: Button
var frase_adversarios: Label
var adversarios := 1
var numero_adversarios: Label
var seta_menos: Button
var seta_mais: Button
var lugar_escolhas: Control  # só aparece no Critical
var botoes_escolha := {}
var escolhas := {}
var conta: Conta  # quem abre o menu entrega a conta
var botao_conta: Button
var campo_nome := LineEdit.new()
var campo_chave := LineEdit.new()
var maior := false  # confirmou ter 18 anos, para criar a conta
var botao_maior: Button
var avisos_conta := {}  # tela -> recado do servidor
var nomes_conta := {}  # tela -> título com o nome da conta
var textos_chave: Array[Label] = []
var botao_copiar: Button
var botoes_conta: Array[Button] = []  # falam com o servidor: param enquanto ele não responde
var regua_custo: Regua
var regua_custo_sala: Regua  # nas configurações da sala
var regua_resumo: Regua  # na sala, para todos verem
var linha_resumo := HBoxContainer.new()
var botoes_idioma := {}  # código do idioma -> botão


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_carregar_som()
	_criar_enfeite()
	_criar_sobre()
	_criar_inicio()
	_criar_jogadores()
	_criar_multijogador()
	_criar_entrar()
	_criar_conexao()
	_criar_sala_de_espera()
	_criar_convite()
	_criar_ajustes()
	_criar_modo()
	_criar_adversarios()
	_criar_tutoriais()
	_criar_ajuda()
	_criar_ajuda_critical()
	_criar_ajuda_combo()
	_criar_ajuda_arena()
	_criar_configuracoes()
	_criar_conta()
	_mostrar("inicio")
	_animar_entrada()


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton or evento is InputEventScreenTouch:
		teclado = false
	elif evento is InputEventKey and evento.pressed:
		teclado = true
		if evento.is_action("ui_cancel") and voltar():
			get_viewport().set_input_as_handled()


## Sobe um nível. Na tela inicial devolve false: não há para onde voltar.
func voltar() -> bool:
	if not ANTERIOR.has(atual):
		return false
	if atual in ["entrar", "conexao", "sala"]:
		sair_da_sala.emit()
	_mostrar(antes_dos_tutoriais if atual == "tutoriais" else ANTERIOR[atual])
	return true


func _mostrar(nome: String) -> void:
	atual = nome
	_escrever_conta()
	for chave in telas:
		telas[chave].visible = chave == nome
	botao_conta.visible = nome == "inicio"
	_escrever_sobre()
	enfeite.visible = not nome.begins_with("ajuda") and not nome in ["tutoriais", "sala", "convite", "entrar"]
	sobre.visible = enfeite.visible
	# main.gd usa "primeiro" para saber onde o teclado começa.
	set_meta("primeiro", telas[nome].get_meta("primeiro"))
	get_meta("primeiro").grab_focus(not teclado)
	mostrou.emit()


## Diz se a janela aberta, como a da sala, ocupa esse pedaço da tela.
func cobre(pedaco: Rect2) -> bool:
	return telas[atual] is CenterContainer and telas[atual].get_child(0).get_global_rect().intersects(pedaco)


# --- Telas ---

func _criar_inicio() -> void:
	var coluna := _criar_coluna("inicio", 16)
	var titulo := Arte.new("titulo", Vector2(Desenho.largura_talhada("CRITICALDRAW", 66) + 12, 92))
	titulo.texto = "CRITICALDRAW"
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	coluna.add_child(titulo)
	var frase := _criar_texto("MENU_FRASE", 24)
	frase.add_theme_color_override("font_color", Desenho.ESTANHO.lightened(0.3))
	coluna.add_child(frase)
	var espaco := Control.new()
	espaco.custom_minimum_size.y = 12
	coluna.add_child(espaco)
	if pode_voltar:
		espaco.custom_minimum_size.y = 0
		_criar_botao(coluna, "MENU_VOLTAR_PARTIDA", voltar_partida.emit, Vector2(360, 70), true)
	var linha_de_ajuda := HBoxContainer.new()
	var linha_de_baixo := HBoxContainer.new()
	for linha in [linha_de_ajuda, linha_de_baixo]:
		linha.add_theme_constant_override("separation", 16)
	var botao_jogar := _criar_botao(coluna, "MENU_JOGAR", _mostrar.bind("jogadores"), Vector2(560, 88), true)
	botao_jogar.add_theme_font_size_override("font_size", 38)
	# Dois por linha: assim todos cabem, mesmo com o de voltar para a partida.
	coluna.add_child(linha_de_ajuda)
	_criar_botao(linha_de_ajuda, "MENU_COMO_JOGAR", _mostrar.bind("ajuda"), Vector2(272, 70))
	_criar_botao(linha_de_ajuda, "MENU_TUTORIAIS", abrir_tutoriais.bind("classico"), Vector2(272, 70))
	# No canto de cima, à esquerda. A coluna começa mais abaixo, para o título não encostar nele.
	coluna.offset_top = 90
	botao_conta = _criar_botao(self, "", _abrir_conta, Vector2(320, 66))
	botao_conta.position = Vector2(16, 16)
	botao_conta.add_theme_font_size_override("font_size", 24)
	botao_conta.name = "CONTA"
	botao_conta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # pode ser o nome da pessoa
	botao_conta.clip_text = true
	coluna.add_child(linha_de_baixo)
	_criar_botao(linha_de_baixo, "MENU_CONFIGURACOES", _mostrar.bind("configuracoes"), Vector2(272, 70))
	# No navegador, quem fecha o jogo é a aba.
	if not OS.has_feature("web"):
		_criar_botao(linha_de_baixo, "MENU_SAIR", get_tree().quit, Vector2(272, 70))
	botao_jogar.focus_neighbor_bottom = botao_jogar.get_path_to(linha_de_ajuda.get_child(0))
	coluna.set_meta("primeiro", botao_jogar)


func _criar_jogadores() -> void:
	var coluna := _criar_coluna("jogadores", 24)
	coluna.add_child(_criar_texto("MENU_QUEM_JOGA", 48))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "MENU_UM_JOGADOR", "MENU_UM_JOGADOR_FRASE", _mostrar.bind("modo")))
	_criar_opcao(coluna, "MENU_MULTIJOGADOR", "MENU_MULTIJOGADOR_FRASE", _mostrar.bind("multijogador"))
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))


func _criar_multijogador() -> void:
	var coluna := _criar_coluna("multijogador", 24)
	coluna.add_child(_criar_texto("MENU_MULTIJOGADOR", 48))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "MENU_CRIAR_SALA", "MENU_CRIAR_SALA_FRASE", _criar_sala))
	_criar_opcao(coluna, "MENU_ENTRAR_SALA", "LEITOR_BOTAO_FRASE" if tem_leitor else "MENU_ENTRAR_SALA_FRASE", _abrir_entrar)
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))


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
			leu_convite.emit(str(dados[0])))
	JavaScriptBridge.get_interface("window").lerQR(JSON.stringify(textos), _ao_ler)


## A sala abre direto, com as configurações padrão. Quem criou muda lá dentro.
func _criar_sala() -> void:
	criar_sala.emit(MAXIMO_ADVERSARIOS, SALA_PADRAO.modo, {"alvo_livre": SALA_PADRAO.alvo_livre, "ajudar_outros": SALA_PADRAO.ajudar_outros, "ajuste_custo": SALA_PADRAO.ajuste_custo})


## As duas formas de entrar, lado a lado, com o passo a passo de cada uma. Sem leitor, só o código.
func _criar_entrar() -> void:
	var coluna := _criar_moldura("entrar")
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := _criar_texto("MENU_ENTRAR_SALA", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	_criar_botao(alto, "VOLTAR", voltar, Vector2(190, 70))
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 24)
	coluna.add_child(lados)
	var lado := _criar_passos(lados, "ENTRAR_CODIGO")
	codigo.placeholder_text = "AB23"
	codigo.max_length = 40
	codigo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preparar_campo(codigo, Vector2(230, 80), 40)
	codigo.text_submitted.connect(func(_texto): _entrar())
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	lado.add_child(linha)
	linha.add_child(codigo)
	telas.entrar.set_meta("primeiro", _criar_botao(linha, "MENU_ENTRAR", _entrar, Vector2(196, 80), true))
	if tem_leitor:
		_criar_botao(_criar_passos(lados, "ENTRAR_QR"), "LEITOR_BOTAO", _ler_qr, Vector2(440, 80), true)
	aviso_entrar = _criar_frase("", 440)
	aviso_entrar.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(aviso_entrar)


## Um quadro com título e três passos numerados. O que a pessoa usa vai embaixo deles.
func _criar_passos(lados: Control, chave: String) -> VBoxContainer:
	var placa := _criar_placa(Desenho.PEDRA_CLARA.darkened(0.25), Desenho.ESTANHO, 22, 18)
	placa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lados.add_child(placa)
	var lado := _criar_lado(placa, chave, 14)
	for i in 3:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		lado.add_child(linha)
		var numero := _criar_texto(str(i + 1), 26)
		numero.add_theme_color_override("font_color", Desenho.LUZ)
		numero.custom_minimum_size.x = 20
		numero.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		linha.add_child(numero)
		linha.add_child(_criar_frase("%s_%d" % [chave, i + 1], 408))
	var folga := Control.new()  # deixa os botões dos dois quadros na mesma altura
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lado.add_child(folga)
	return lado


## O menu do botão direito vem pronto do Godot, em inglês. Ficam só as opções úteis, com os textos de idiomas/.
func _traduzir_menu(campo: LineEdit) -> void:
	var menu := campo.get_menu()
	var textos := {LineEdit.MENU_COPY: "CAMPO_COPIAR", LineEdit.MENU_SELECT_ALL: "CAMPO_TUDO"}
	if campo.editable:
		textos.merge({LineEdit.MENU_CUT: "CAMPO_RECORTAR", LineEdit.MENU_PASTE: "CAMPO_COLAR"})
	for i in range(menu.item_count - 1, -1, -1):
		if textos.has(menu.get_item_id(i)):
			menu.set_item_text(i, textos[menu.get_item_id(i)])
		else:
			menu.remove_item(i)


func _preparar_campo(campo: LineEdit, tamanho: Vector2, letra: int) -> void:
	campo.custom_minimum_size = tamanho
	campo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	campo.add_theme_font_size_override("font_size", letra)
	campo.add_theme_stylebox_override("normal", Desenho.placa(Desenho.NOITE, 12, Desenho.LATAO, 3, 16))
	_traduzir_menu(campo)


func _abrir_entrar() -> void:
	aviso_entrar.text = ""
	_mostrar("entrar")


func _entrar() -> void:
	aviso_entrar.text = "MENU_CONECTANDO"
	entrar_na_sala.emit(codigo.text)


## Só um recado: conectando, ou por que não deu certo.
func _criar_conexao() -> void:
	var coluna := _criar_coluna("conexao", 32)
	coluna.add_child(_criar_texto("MENU_MULTIJOGADOR", 48))
	texto_conexao = _criar_frase("", 560)
	texto_conexao.add_theme_font_size_override("font_size", 26)
	coluna.add_child(texto_conexao)
	coluna.set_meta("primeiro", _criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70)))


## Painel com o código em cima, os jogadores à esquerda, e o seu nome e as configurações à direita.
func _criar_sala_de_espera() -> void:
	var coluna := _criar_moldura("sala")
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 20)
	coluna.add_child(alto)
	var titulo := _criar_texto("MENU_SALA_TITULO", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	var legenda := _criar_texto("MENU_SALA_CODIGO", 24)
	legenda.add_theme_color_override("font_color", Desenho.ESTANHO.lightened(0.3))
	alto.add_child(legenda)
	var placa := _criar_placa(Desenho.NOITE, Desenho.LATAO, 24, 0)
	alto.add_child(placa)
	codigo_sala.editable = false
	codigo_sala.expand_to_text_length = true
	_traduzir_menu(codigo_sala)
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
	botao_codigo = _criar_botao(alto, "COPIAR", _copiar_codigo, Vector2(190, 70))
	botao_codigo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_codigo.add_theme_font_size_override("font_size", 24)
	var botao_qr := _criar_botao(alto, "CONVITE_BOTAO", _mostrar.bind("convite"), Vector2(160, 70), true)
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
	direita.add_child(_criar_texto("MENU_APELIDO", 24))
	apelido.max_length = 12  # o mesmo limite do servidor
	apelido.placeholder_text = "MENU_APELIDO_VAZIO"
	_preparar_campo(apelido, Vector2(420, 64), 28)
	apelido.text_changed.connect(func(_texto):
		apelido_mudou = true
		espera_apelido.start(0.6))
	apelido.text_submitted.connect(func(_texto): _guardar_apelido())
	apelido.focus_exited.connect(_guardar_apelido)
	direita.add_child(apelido)
	espera_apelido.one_shot = true
	espera_apelido.timeout.connect(_guardar_apelido)
	add_child(espera_apelido)
	var quadro := _criar_placa(Desenho.PEDRA, Desenho.PEDRA_CLARA.lightened(0.1), 20, 12)
	quadro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	direita.add_child(quadro)
	var resumo := VBoxContainer.new()
	quadro.add_child(resumo)
	resumo_sala = _criar_texto("", 24)
	resumo.add_child(resumo_sala)
	linha_resumo.add_theme_constant_override("separation", 12)
	resumo.add_child(linha_resumo)
	linha_resumo.add_child(_criar_texto("MENU_CUSTO", 24))
	regua_resumo = Regua.new()
	regua_resumo.custom_minimum_size = Vector2(150, 20)
	linha_resumo.add_child(regua_resumo)
	botao_ajustes = _criar_botao(direita, "MENU_SALA_MUDAR", _mostrar.bind("ajustes"), Vector2(420, 66))
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	botao_mesa = _criar_botao(baixo, "MESA_OPCAO", func(): virar_mesa.emit(not sou_mesa), Vector2(290, 70))
	botao_mesa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_mesa.add_theme_font_size_override("font_size", 24)
	botao_mesa.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for estado in ["normal", "hover", "pressed", "disabled"]:
		botao_mesa.get_theme_stylebox(estado).content_margin_left = 62  # o espaço da caixa
	botao_mesa.draw.connect(_marcar_caixa)
	regra_sala = _criar_frase("MENU_SALA_REGRA", 280)
	regra_sala.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regra_sala.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baixo.add_child(regra_sala)
	_criar_botao(baixo, "VOLTAR", voltar, Vector2(160, 70)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao_sala = _criar_botao(baixo, "MENU_PRONTO", _marcar_pronto, Vector2(240, 80), true)
	telas.sala.set_meta("primeiro", botao_sala)


## A caixa do botão da mesa: vazia, ou cheia com um "certo".
func _marcar_caixa() -> void:
	var caixa := Rect2(18, botao_mesa.size.y / 2 - 17, 30, 30)
	var cor := Color("a3a3a3") if botao_mesa.disabled else Desenho.OSSO
	botao_mesa.draw_rect(caixa, Desenho.NOITE)
	botao_mesa.draw_rect(caixa, cor, false, 3)
	if sou_mesa:
		botao_mesa.draw_polyline(PackedVector2Array([caixa.position + Vector2(6, 15), caixa.position + Vector2(13, 22), caixa.position + Vector2(25, 7)]), Desenho.LUZ if not botao_mesa.disabled else cor, 5)


func _criar_placa(fundo: Color, borda: Color, lados: int, alto: int) -> PanelContainer:
	var placa := PanelContainer.new()
	var estilo := Desenho.placa(fundo, 12, borda, 3, lados)
	estilo.content_margin_top = alto
	estilo.content_margin_bottom = alto
	placa.add_theme_stylebox_override("panel", estilo)
	return placa


## O cartão de um lugar: dado com o número, nome e situação. A mesa tem número -1.
func _criar_lugar(nome: String, estado: String, tom: Color, meu: bool, vazio: bool, numero: int, altura: int) -> void:
	var cartao := _criar_placa(Desenho.PEDRA_ESCURA if vazio else Desenho.NOITE, Desenho.LATAO if meu else Desenho.PEDRA_CLARA, 18, 6)
	cartao.custom_minimum_size.y = altura
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lugares_sala.add_child(cartao)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	cartao.add_child(linha)
	var figura := Arte.new("dado", Vector2(altura - 20, altura - 20))
	figura.texto = str(numero + 1) if numero >= 0 else ""
	figura.letra = 2.1
	figura.pintar(Desenho.AMEIXA if numero < 0 else (Desenho.CORES[4] if vazio else Desenho.CORES[numero % 4].darkened(0.0 if numero < 4 else 0.35)))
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
	var letreiro := _criar_texto(nome, 20 if apertado else 26)
	letreiro.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	letreiro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vazio:
		letreiro.add_theme_color_override("font_color", Desenho.ESTANHO)
	else:
		letreiro.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # é o nome de uma pessoa
	textos.add_child(letreiro)
	var situacao := _criar_texto(estado, 16 if apertado else 22)
	situacao.add_theme_color_override("font_color", tom)
	textos.add_child(situacao)


func _marcar_pronto() -> void:
	_guardar_apelido()
	pronto.emit()


## Manda o nome para a sala e lembra dele para a próxima vez.
func _guardar_apelido() -> void:
	if not apelido_mudou:
		return
	apelido_mudou = false
	espera_apelido.stop()
	var nome := apelido.text.strip_edges()
	_guardar("partida", "apelido", nome)
	renomear.emit(nome)


## Sala de espera. É chamada de novo sempre que alguém entra, sai, marca "Pronto" ou muda algo.
func mostrar_sala(rede: Node) -> void:
	if codigo_sala.text != rede.codigo:  # escrever de novo desfaz a seleção
		codigo_sala.text = rede.codigo
		codigo_convite.text = rede.codigo
		link_sala = rede.link()
		qr.texto = link_sala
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
	for lugar in rede.pessoas.size():
		var numero := -1 if mesas.has(lugar) else Visao.numero(lugar, mesas)
		if not rede.pessoa(lugar):
			_criar_lugar("MENU_SALA_VAZIO", "MENU_SALA_COMPUTADOR", Desenho.ESTANHO, false, true, numero, altura)
			continue
		var nome := Visao.apelido_da_mesa(apelidos[lugar]) if mesas.has(lugar) else Visao.apelido(apelidos[lugar], numero)
		if lugar == rede.lugar:
			nome = Idiomas.texto("MENU_SALA_VOCE", {"jogador": nome})
		var estado := ["MENU_SALA_FALTA", Desenho.LUZ]
		if rede.falta(lugar) >= 0:
			estado = ["MENU_SALA_CAIU", Desenho.CORES[0].lightened(0.35)]
		elif rede.pessoas[lugar].pronto:
			estado = ["MENU_SALA_PRONTO", Desenho.CORES[2].lightened(0.4)]
		if mesas.has(lugar):
			estado[0] = "%s · %s" % [Idiomas.texto("MESA"), Idiomas.texto(estado[0])]
		_criar_lugar(nome, estado[0], estado[1], lugar == rede.lugar, false, numero, altura)
	ajustes = SALA_PADRAO.merged(rede.ajustes, true)
	ajustes.ajuste_custo = int(ajustes.ajuste_custo)  # pela rede, chega com vírgula
	total_sala = rede.vagas()
	gente_sala = rede.pessoas.filter(func(p): return p != null and not p.get("mesa", false)).size()
	sou_mesa = mesas.has(rede.lugar)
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
	if atual != "convite" and (atual != "ajustes" or botao_ajustes.disabled):
		_mostrar_se_preciso("sala", botao_sala)


# --- Convite: o QR Code e o link da sala ---

func _criar_convite() -> void:
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 48)
	_criar_moldura("convite").add_child(lados)
	qr.custom_minimum_size = Vector2(520, 520)  # grande, para ler de longe em uma mesa ou TV
	lados.add_child(qr)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 20)
	lados.add_child(coluna)
	coluna.add_child(_criar_texto("CONVITE_TITULO", 44))
	coluna.add_child(_criar_frase("CONVITE_FRASE", 420))
	codigo_convite = _criar_texto("", 72)
	codigo_convite.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	codigo_convite.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(codigo_convite)
	botao_link = _criar_botao(coluna, "CONVITE_COPIAR", _copiar_link, Vector2(320, 76), true)
	telas.convite.set_meta("primeiro", _criar_botao(coluna, "MENU_SALA_VOLTAR", voltar, Vector2(320, 76)))


func _copiar_link() -> void:
	botao_link.text = "COPIADO" if await _copiar(link_sala) else "COPIAR_FALHOU"
	await get_tree().create_timer(2.0).timeout
	botao_link.text = "CONVITE_COPIAR"


# --- Configurações da sala: só para quem criou, enquanto não marcou "Pronto" ---

func _criar_ajustes() -> void:
	var coluna := _criar_coluna("ajustes", 16)
	coluna.add_child(_criar_texto("MENU_SALA_AJUSTES", 44))
	var modos := HBoxContainer.new()
	modos.add_theme_constant_override("separation", 16)
	coluna.add_child(modos)
	for qual in MODOS:
		botoes_modo_sala[qual] = _criar_botao(modos, "MENU_" + qual.to_upper(), _mudar_ajuste.bind("modo", qual), Vector2(200, 70))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	menos_sala = _criar_seta(linha, "SALA_MENOS", -1, _mudar_total.bind(-1))
	numero_sala = _criar_texto("", 34)
	numero_sala.custom_minimum_size.x = 210
	numero_sala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(numero_sala)
	mais_sala = _criar_seta(linha, "SALA_MAIS", 1, _mudar_total.bind(1))
	menos_sala.focus_neighbor_right = menos_sala.get_path_to(mais_sala)
	mais_sala.focus_neighbor_left = mais_sala.get_path_to(menos_sala)
	opcoes_critical_sala.add_theme_constant_override("separation", 12)
	coluna.add_child(opcoes_critical_sala)
	for qual in ESCOLHAS:
		botoes_ajuste[qual] = _criar_opcao(opcoes_critical_sala, "", ESCOLHAS[qual] + "_FRASE", _virar_ajuste.bind(qual))
		botoes_ajuste[qual].custom_minimum_size = Vector2(440, 66)
	regua_custo_sala = _criar_custo(opcoes_critical_sala, "CUSTO_SALA", func(quanto): _mudar_ajuste("ajuste_custo", _somar_custo(ajustes.ajuste_custo, quanto)))
	coluna.set_meta("primeiro", _criar_botao(coluna, "MENU_SALA_VOLTAR", voltar, Vector2(320, 76), true))
	_escrever_ajustes()


func _mudar_ajuste(qual: String, valor: Variant) -> void:
	if ajustes[qual] == valor:
		return
	ajustes[qual] = valor
	_mandar_ajustes()


func _virar_ajuste(qual: String) -> void:
	_mudar_ajuste(qual, not ajustes[qual])


## Não dá para ter menos lugares do que pessoas na sala.
func _mudar_total(quanto: int) -> void:
	total_sala = clampi(total_sala + quanto, maxi(2, gente_sala), MAXIMO_SALA)
	_mandar_ajustes()


func _mandar_ajustes() -> void:
	_escrever_ajustes()
	ajustar_sala.emit(total_sala - 1, ajustes.modo, {"alvo_livre": ajustes.alvo_livre, "ajudar_outros": ajustes.ajudar_outros, "ajuste_custo": ajustes.ajuste_custo})


## Escreve as configurações nas duas telas: o resumo, que todos veem, e os botões de quem criou.
func _escrever_ajustes() -> void:
	var critical: bool = ajustes.modo != "classico"
	var jogadores := Idiomas.texto("MENU_SALA_JOGADORES", {"total": total_sala})
	var linhas := [Idiomas.texto("MENU_MODO_" + ajustes.modo.to_upper()) + " · " + jogadores]
	for qual in ESCOLHAS:
		var texto: String = ESCOLHAS[qual] + ("_LIGADO" if ajustes[qual] else "_DESLIGADO")
		if critical:
			linhas.append(Idiomas.texto(texto))
		botoes_ajuste[qual].text = texto
		_pintar_botao(botoes_ajuste[qual], ajustes[qual])
	resumo_sala.text = "\n".join(linhas)
	linha_resumo.visible = critical
	regua_resumo.mostrar(ajustes.ajuste_custo)
	regua_custo_sala.mostrar(ajustes.ajuste_custo)
	numero_sala.text = jogadores
	menos_sala.disabled = total_sala <= maxi(2, gente_sala)
	mais_sala.disabled = total_sala >= MAXIMO_SALA
	opcoes_critical_sala.visible = critical
	for qual in botoes_modo_sala:
		_pintar_botao(botoes_modo_sala[qual], qual == ajustes.modo)


func mostrar_conexao(texto: String) -> void:
	texto_conexao.text = texto
	if atual != "conexao":
		_mostrar("conexao")


## Não tira a seleção do teclado quando a tela já está aberta.
func _mostrar_se_preciso(nome: String, primeiro: Control) -> void:
	var mudou: bool = atual != nome or telas[nome].get_meta("primeiro") != primeiro
	telas[nome].set_meta("primeiro", primeiro)
	if mudou:
		_mostrar(nome)


func avisar_rede(motivo: String) -> void:
	aviso_entrar.text = motivo
	_mostrar("entrar")


func _criar_modo() -> void:
	var coluna := _criar_coluna("modo", 18)
	coluna.add_child(_criar_texto("MENU_ESCOLHA_MODO", 48))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "MENU_CRITICAL", "MENU_CRITICAL_FRASE", _escolher_modo.bind("critical")))
	_criar_opcao(coluna, "MENU_ARENA", "MENU_ARENA_FRASE", _escolher_modo.bind("arena"))
	_criar_opcao(coluna, "MENU_CLASSICO", "MENU_CLASSICO_FRASE", _escolher_modo.bind("classico"))
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))


func _escolher_modo(novo: String) -> void:
	modo = novo
	modo_escolhido.text = "MENU_MODO_" + modo.to_upper()
	lugar_escolhas.visible = modo != "classico"
	frase_adversarios.visible = modo == "classico"  # dá lugar às opções
	_mostrar("adversarios")


func _criar_adversarios() -> void:
	var coluna := _criar_coluna("adversarios", 16)
	modo_escolhido = _criar_texto("MENU_MODO_CLASSICO", 26)
	modo_escolhido.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(modo_escolhido)
	coluna.add_child(_criar_texto("MENU_ADVERSARIOS", 48))
	frase_adversarios = _criar_texto("MENU_ADVERSARIOS_FRASE", 24)
	coluna.add_child(frase_adversarios)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	seta_menos = _criar_seta(linha, "SETA_MENOS", -1, _mudar_adversarios.bind(-1))
	numero_adversarios = _criar_texto("", 72)
	numero_adversarios.custom_minimum_size.x = 110
	numero_adversarios.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(numero_adversarios)
	seta_mais = _criar_seta(linha, "SETA_MAIS", 1, _mudar_adversarios.bind(1))
	# No teclado, esquerda e direita ficam entre as duas setas.
	seta_menos.focus_neighbor_left = ^"."
	seta_menos.focus_neighbor_right = seta_menos.get_path_to(seta_mais)
	seta_mais.focus_neighbor_left = seta_mais.get_path_to(seta_menos)
	seta_mais.focus_neighbor_right = ^"."
	lugar_escolhas = VBoxContainer.new()
	lugar_escolhas.add_theme_constant_override("separation", 16)
	lugar_escolhas.visible = false
	coluna.add_child(lugar_escolhas)
	var opcoes := ConfigFile.new()
	opcoes.load(Idiomas.OPCOES)
	adversarios = clampi(opcoes.get_value("partida", "adversarios", 1), 1, MAXIMO_ADVERSARIOS)
	_escrever_adversarios()
	for qual in ESCOLHAS:
		escolhas[qual] = opcoes.get_value("critical", qual, true)
		botoes_escolha[qual] = _criar_opcao(lugar_escolhas, "", ESCOLHAS[qual] + "_FRASE", _trocar_escolha.bind(qual))
		botoes_escolha[qual].custom_minimum_size = Vector2(440, 66)
		_escrever_escolha(qual)
	escolhas.ajuste_custo = _somar_custo(opcoes.get_value("critical", "ajuste_custo", 0), 0)
	regua_custo = _criar_custo(lugar_escolhas, "CUSTO", _mudar_custo)
	regua_custo.mostrar(escolhas.ajuste_custo)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	coluna.set_meta("primeiro", _criar_botao(baixo, "MENU_COMECAR", _comecar, Vector2(320, 80), true))
	var botao_voltar := _criar_botao(baixo, "VOLTAR", voltar, Vector2(190, 70))
	botao_voltar.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _comecar() -> void:
	jogar.emit(adversarios, modo, escolhas.duplicate())


## Botão com um triângulo desenhado, que aponta para o lado da mudança.
func _criar_seta(linha: Control, nome: String, lado: int, acao: Callable, tamanho := Vector2(100, 90)) -> Button:
	var seta := _criar_botao(linha, "", acao, tamanho, true)
	seta.name = nome
	seta.draw.connect(func() -> void:
		var meio := seta.size / 2 - Vector2(0, 2)
		var pontos := PackedVector2Array([meio + Vector2(16 * lado, 0), meio + Vector2(-12 * lado, -20), meio + Vector2(-12 * lado, 20)])
		seta.draw_colored_polygon(pontos, Color("7d8384") if seta.disabled else Desenho.NOITE))
	return seta


## Barra do custo dos efeitos, sem número: o meio é o normal. Azul para a esquerda, mais barato;
## vermelho para a direita, mais caro.
class Regua extends Control:
	const PASSOS := Numeros.AJUSTE_MAXIMO
	var valor := 0
	var menos: Button  # as setas, quando dá para mudar
	var mais: Button

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func mostrar(novo: int) -> void:
		valor = novo
		if menos != null:
			menos.disabled = valor <= -PASSOS
			mais.disabled = valor >= PASSOS
		queue_redraw()

	func _draw() -> void:
		var vao := 5.0
		var largura := (size.x - vao * PASSOS * 2) / (PASSOS * 2 + 1)
		for passo in range(-PASSOS, PASSOS + 1):
			var cor := Desenho.PEDRA_CLARA
			if passo == 0:
				cor = Desenho.LUZ
			elif passo * signi(valor) > 0 and absi(passo) <= absi(valor):
				cor = Desenho.MANA if valor < 0 else Desenho.CORES[0].lightened(0.2)
			var baixo := 0.0 if passo == 0 else size.y * 0.15  # o meio é um pouco mais alto
			draw_rect(Rect2((passo + PASSOS) * (largura + vao), baixo, largura, size.y - baixo * 2), cor)


func _criar_custo(pai: Control, nome: String, mudar: Callable) -> Regua:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	pai.add_child(linha)
	linha.add_child(_criar_texto("MENU_CUSTO", 24))
	var regua := Regua.new()
	regua.custom_minimum_size = Vector2(190, 34)
	regua.menos = _criar_seta(linha, nome + "_MENOS", -1, mudar.bind(-1), Vector2(80, 60))
	linha.add_child(regua)
	regua.mais = _criar_seta(linha, nome + "_MAIS", 1, mudar.bind(1), Vector2(80, 60))
	regua.menos.focus_neighbor_left = ^"."
	regua.menos.focus_neighbor_right = regua.menos.get_path_to(regua.mais)
	regua.mais.focus_neighbor_left = regua.mais.get_path_to(regua.menos)
	regua.mais.focus_neighbor_right = ^"."
	return regua


func _somar_custo(valor: int, quanto: int) -> int:
	return clampi(valor + quanto, -Numeros.AJUSTE_MAXIMO, Numeros.AJUSTE_MAXIMO)


func _mudar_custo(quanto: int) -> void:
	escolhas.ajuste_custo = _somar_custo(escolhas.ajuste_custo, quanto)
	regua_custo.mostrar(escolhas.ajuste_custo)
	_guardar("critical", "ajuste_custo", escolhas.ajuste_custo)


func _mudar_adversarios(quanto: int) -> void:
	adversarios = clampi(adversarios + quanto, 1, MAXIMO_ADVERSARIOS)
	_escrever_adversarios()
	_guardar("partida", "adversarios", adversarios)


## No menor e no maior número, a seta daquele lado fica cinza.
func _escrever_adversarios() -> void:
	numero_adversarios.text = str(adversarios)
	seta_menos.disabled = adversarios == 1
	seta_mais.disabled = adversarios == MAXIMO_ADVERSARIOS


## Guarda uma opção sem mexer nas outras do arquivo.
func _guardar(parte: String, chave: String, valor: Variant) -> void:
	var opcoes := ConfigFile.new()
	opcoes.load(Idiomas.OPCOES)
	opcoes.set_value(parte, chave, valor)
	opcoes.save(Idiomas.OPCOES)


func _trocar_escolha(qual: String) -> void:
	escolhas[qual] = not escolhas[qual]
	_escrever_escolha(qual)
	_guardar("critical", qual, escolhas[qual])


## Dourado quando está ligado.
func _escrever_escolha(qual: String) -> void:
	botoes_escolha[qual].text = ESCOLHAS[qual] + ("_LIGADO" if escolhas[qual] else "_DESLIGADO")
	_pintar_botao(botoes_escolha[qual], escolhas[qual])


# --- Conta: opcional. Sem ela, a pessoa joga como convidada ---

func _criar_conta() -> void:
	var coluna := _criar_coluna("conta", 24)
	coluna.add_child(_criar_texto("CONTA_TITULO", 48))
	coluna.add_child(_criar_frase("CONTA_FRASE", 580))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "CONTA_CRIAR", "CONTA_CRIAR_FRASE", _abrir_campo.bind("conta_criar", campo_nome)))
	_criar_opcao(coluna, "CONTA_ENTRAR", "CONTA_ENTRAR_FRASE", _abrir_campo.bind("conta_entrar", campo_chave))
	avisos_conta.conta = _criar_aviso_conta(coluna)
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))

	coluna = _criar_coluna("conta_criar", 20)
	coluna.add_child(_criar_texto("CONTA_CRIAR", 48))
	coluna.add_child(_criar_frase("CONTA_NOME_FRASE", 580))
	campo_nome.max_length = 12  # o mesmo limite do servidor
	_por_campo(coluna, campo_nome, 36, func(): conta.criar(campo_nome.text, maior))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	botao_maior = _criar_botao(linha, "CONTA_MAIOR_NAO", _confirmar_idade, Vector2(360, 70))
	_criar_botao(linha, "CONTA_PRIVACIDADE", func(): OS.shell_open(conta.pagina_privacidade()), Vector2(200, 70))
	_por_botoes(coluna, "conta_criar", "CONTA_CRIAR", func(): conta.criar(campo_nome.text, maior))

	coluna = _criar_coluna("conta_entrar", 20)
	coluna.add_child(_criar_texto("CONTA_ENTRAR", 48))
	coluna.add_child(_criar_frase("CONTA_CHAVE_PEDIR", 580))
	campo_chave.max_length = 40
	campo_chave.placeholder_text = "AB23-CD45-EF67-GH89"
	_por_campo(coluna, campo_chave, 32, func(): conta.entrar(campo_chave.text))
	_por_botoes(coluna, "conta_entrar", "MENU_ENTRAR", func(): conta.entrar(campo_chave.text))

	coluna = _criar_coluna("conta_dentro", 20)
	_criar_nome_conta(coluna, "conta_dentro")
	coluna.set_meta("primeiro", _criar_botao(coluna, "CONTA_VER_CHAVE", _mostrar.bind("conta_chave"), Vector2(360, 76), true))
	_criar_botao(coluna, "CONTA_SAIR", _mostrar.bind("conta_sair"), Vector2(360, 70))
	_criar_botao(coluna, "CONTA_EXCLUIR", _mostrar.bind("conta_excluir"), Vector2(360, 70))
	avisos_conta.conta_dentro = _criar_aviso_conta(coluna)
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))

	coluna = _criar_coluna("conta_chave", 20)
	coluna.add_child(_criar_texto("CONTA_CHAVE", 48))
	_criar_texto_chave(coluna)
	coluna.add_child(_criar_frase("CONTA_CHAVE_AVISO", 580))
	botao_copiar = _criar_botao(coluna, "CONTA_COPIAR", _copiar_chave, Vector2(360, 70))
	coluna.set_meta("primeiro", _criar_botao(coluna, "CONTA_ANOTEI", voltar, Vector2(360, 76), true))

	coluna = _criar_coluna("conta_sair", 20)
	coluna.add_child(_criar_texto("CONTA_SAIR", 48))
	coluna.add_child(_criar_frase("CONTA_SAIR_FRASE", 580))
	_criar_texto_chave(coluna)
	_por_botoes(coluna, "conta_sair", "CONTA_SAIR", func(): conta.sair())

	coluna = _criar_coluna("conta_excluir", 20)
	_criar_nome_conta(coluna, "conta_excluir")
	coluna.add_child(_criar_frase("CONTA_EXCLUIR_FRASE", 580))
	_por_botoes(coluna, "conta_excluir", "CONTA_EXCLUIR_SIM", func(): conta.excluir())
	# O teclado começa no Voltar, para ninguém sair ou excluir sem querer.
	for nome in ["conta_sair", "conta_excluir"]:
		telas[nome].set_meta("primeiro", telas[nome].get_meta("voltar"))
	conta.respondeu.connect(_conta_respondeu)
	conta.mudou.connect(_conta_mudou)
	conta.demorando.connect(_avisar_conta.bind("MENU_REDE_DEMORA"))


func _por_campo(coluna: Control, campo: LineEdit, letra: int, acao: Callable) -> void:
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preparar_campo(campo, Vector2(480, 76), letra)
	campo.text_submitted.connect(func(_texto): _falar_conta(acao))
	coluna.add_child(campo)


func _por_botoes(coluna: Control, tela: String, texto: String, acao: Callable) -> void:
	avisos_conta[tela] = _criar_aviso_conta(coluna)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	var botao := _criar_botao(baixo, texto, _falar_conta.bind(acao), Vector2(340, 80), true)
	botoes_conta.append(botao)
	coluna.set_meta("primeiro", botao)
	var volta := _criar_botao(baixo, "VOLTAR", voltar, Vector2(190, 70))
	volta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coluna.set_meta("voltar", volta)


func _criar_aviso_conta(coluna: Control) -> Label:
	var aviso := _criar_frase("", 580)
	aviso.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(aviso)
	return aviso


func _criar_nome_conta(coluna: Control, tela: String) -> void:
	nomes_conta[tela] = _criar_texto("", 36)
	nomes_conta[tela].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # tem o nome da pessoa
	coluna.add_child(nomes_conta[tela])


func _criar_texto_chave(coluna: Control) -> void:
	var placa := _criar_placa(Desenho.NOITE, Desenho.LATAO, 24, 8)
	placa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	coluna.add_child(placa)
	var letreiro := _criar_texto("", 34)
	letreiro.add_theme_color_override("font_color", Desenho.LUZ)
	letreiro.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	placa.add_child(letreiro)
	textos_chave.append(letreiro)


func _abrir_conta() -> void:
	_mostrar("conta_dentro" if conta.ligada() else "conta")
	conta.conferir()


func _confirmar_idade() -> void:
	maior = not maior
	botao_maior.text = "CONTA_MAIOR_SIM" if maior else "CONTA_MAIOR_NAO"


func _abrir_campo(tela: String, campo: LineEdit) -> void:
	maior = true
	_confirmar_idade()  # começa sempre em "não"
	campo.text = ""
	_mostrar(tela)
	campo.grab_focus()


func _falar_conta(acao: Callable) -> void:
	if conta.ocupada:
		return
	_avisar_conta("MENU_CONECTANDO")
	acao.call()
	_escrever_conta(false)


func _avisar_conta(texto: String) -> void:
	if avisos_conta.has(atual):
		avisos_conta[atual].text = texto


## Escreve o nome e a chave nas telas. Ao trocar de tela, os recados antigos somem.
func _escrever_conta(limpar := true) -> void:
	if conta == null or botao_copiar == null:
		return
	botao_conta.text = conta.nome if conta.ligada() else Idiomas.texto("CONTA_CONVIDADO")
	if conta.em_breve:
		botao_conta.text = Idiomas.texto("CONTA_EM_BREVE")
	botao_conta.disabled = conta.em_breve
	nomes_conta.conta_dentro.text = Idiomas.texto("CONTA_OLA", {"nome": conta.nome})
	nomes_conta.conta_excluir.text = Idiomas.texto("CONTA_EXCLUIR_TITULO", {"nome": conta.nome})
	for letreiro in textos_chave:
		letreiro.text = Conta.escrever_chave(conta.chave)
	for botao in botoes_conta:
		botao.disabled = conta.ocupada
	if limpar:
		botao_copiar.text = "CONTA_COPIAR"
		for tela in avisos_conta:
			avisos_conta[tela].text = ""


func _copiar_chave() -> void:
	botao_copiar.text = "CONTA_COPIADA" if await _copiar(Conta.escrever_chave(conta.chave)) else "COPIAR_FALHOU"


func _copiar_codigo() -> void:
	botao_codigo.text = "COPIADO" if await _copiar(codigo_sala.text) else "COPIAR_FALHOU"
	await get_tree().create_timer(2.0).timeout
	botao_codigo.text = "COPIAR"


## Copia e diz se deu certo. O navegador pode recusar: aí tenta do jeito antigo, com um campo escondido.
func _copiar(texto: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(texto)
		return true
	JavaScriptBridge.eval("(t=>{window.copiou=0;const antigo=()=>{const c=document.createElement('textarea');c.value=t;c.style.cssText='position:fixed;opacity:0';document.body.append(c);c.select();let ok=false;try{ok=document.execCommand('copy')}catch(e){}c.remove();document.getElementById('canvas').focus();window.copiou=ok?1:-1};if(navigator.clipboard)navigator.clipboard.writeText(t).then(()=>{window.copiou=1},antigo);else antigo()})(%s)" % JSON.stringify(texto))
	for i in 20:
		await get_tree().create_timer(0.05).timeout
		var resposta := int(JavaScriptBridge.eval("window.copiou"))
		if resposta != 0:
			return resposta > 0
	return false


## A pessoa pode ter saído da tela enquanto esperava: só troca de tela se ela ainda está na conta.
func _conta_respondeu(acao: String, motivo: String) -> void:
	_escrever_conta(false)
	if not atual.begins_with("conta"):
		return
	if motivo == "" and acao == "criar":
		_mostrar("conta_chave")  # é a hora de anotar
	elif motivo == "" and acao == "entrar":
		_mostrar("conta_dentro")
	elif motivo == "" and acao == "excluir":
		_avisar_conta("CONTA_EXCLUIDA")
	elif motivo == "NAO_ACHEI" and acao in ["conferir", "excluir"]:
		_avisar_conta("CONTA_SUMIU")
	elif acao != "conferir":  # a conferência é silenciosa: sem internet, a conta continua no aparelho
		_avisar_conta("CONTA_" + motivo)


func _conta_mudou() -> void:
	_escrever_conta(false)
	if not conta.ligada() and atual.begins_with("conta_"):
		_mostrar("conta")


func _criar_configuracoes() -> void:
	var coluna := _criar_coluna("configuracoes", 24)
	coluna.add_child(_criar_texto("MENU_CONFIGURACOES", 48))
	var idioma := _criar_texto("MENU_IDIOMA", 26)
	idioma.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(idioma)
	# Os botões passam para a linha de baixo quando não cabem mais.
	var linha := HFlowContainer.new()
	linha.add_theme_constant_override("h_separation", 16)
	linha.add_theme_constant_override("v_separation", 16)
	coluna.add_child(linha)
	for codigo in Idiomas.lista:
		botoes_idioma[codigo] = _criar_botao(linha, Idiomas.lista[codigo].NOME, _escolher_idioma.bind(codigo), Vector2(190, 70))
	_marcar_idioma()
	botao_som = _criar_botao(coluna, "", _trocar_som, Vector2(360, 70))
	_escrever_som()
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))
	coluna.set_meta("primeiro", linha.get_child(0))


func _escolher_idioma(codigo: String) -> void:
	Idiomas.escolher(codigo)
	_marcar_idioma()
	_escrever_sobre()


## O idioma atual fica dourado.
func _marcar_idioma() -> void:
	for codigo in botoes_idioma:
		_pintar_botao(botoes_idioma[codigo], codigo == Idiomas.atual())


func _criar_ajuda() -> void:
	var lados := _criar_painel("ajuda", "MENU_COMO_JOGAR", "classico")
	var partida := _criar_lado(lados, "MENU_A_PARTIDA", 14)
	for regra in REGRAS:
		partida.add_child(_criar_frase(regra, 480))
	_criar_botao(partida, "MENU_AJUDA_CRITICAL", _mostrar.bind("ajuda_critical"), Vector2(300, 70), true)
	var acao := _criar_lado(lados, "MENU_ACAO", 8)
	_explicar(acao, Carta.new(1, Carta.Tipo.MAIS_DOIS), "MENU_AJUDA_MAIS_DOIS")
	_explicar(acao, Carta.new(3, Carta.Tipo.BLOQUEIO), "MENU_AJUDA_BLOQUEIO")
	_explicar(acao, Carta.new(2, Carta.Tipo.INVERTER), "MENU_AJUDA_INVERTER")
	_explicar(acao, Carta.new(4, Carta.Tipo.CORINGA), "MENU_AJUDA_CORINGA")
	_explicar(acao, Carta.new(4, Carta.Tipo.MAIS_QUATRO), "MENU_AJUDA_MAIS_QUATRO")


func _criar_ajuda_critical() -> void:
	var lados := _criar_painel("ajuda_critical", "MENU_AJUDA_CRITICAL", "critical", "MENU_AJUDA_COMBO", "ajuda_combo")
	var esquerda := _criar_lado(lados, "MENU_AS_BARRAS", 14)
	var barras := Barras.new(54.0)
	barras.mostrar([0.8, 1.0, 0.3, 0.3])
	esquerda.add_child(barras)
	for frase in ["MENU_BARRA_VIDA", "MENU_BARRA_ESCUDO", "MENU_BARRA_ENERGIA", "MENU_CRITICAL_ESCOLHA", "MENU_CRITICAL_DADO", "MENU_CRITICAL_VENCER"]:
		esquerda.add_child(_criar_frase(frase, 480))
	var direita := _criar_lado(lados, "MENU_OS_EFEITOS", 8)
	for frase in ["VERMELHA", "AZUL", "VERDE", "AMARELA", "MAIS_DOIS", "CORINGA", "BLOQUEIO", "INVERTER"]:
		direita.add_child(_criar_frase("MENU_EFEITO_" + frase, 480))


## A terceira página: a mana roxa e o combo.
func _criar_ajuda_combo() -> void:
	var lados := _criar_painel("ajuda_combo", "MENU_AJUDA_COMBO", "critical", "MENU_AJUDA_ARENA", "ajuda_arena")
	var esquerda := _criar_lado(lados, "MENU_A_ROXA", 14)
	var barras := Barras.new(54.0)
	barras.mostrar([0.8, 1.0, 0.3, 0.4])
	esquerda.add_child(barras)
	for frase in ["GANHA", "GASTA", "PERDE", "FALHA"]:
		esquerda.add_child(_criar_frase("MENU_ROXA_" + frase, 480))
	var direita := _criar_lado(lados, "MENU_O_COMBO", 12)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 26)
	for cor in [0, 3]:
		var lugar := Control.new()
		lugar.custom_minimum_size = CartaVisual.TAMANHO / 2
		var visual := _criar_carta(Carta.new(cor, Carta.Tipo.NUMERO, 7))
		visual.com_combo = true
		visual.pivot_offset = Vector2.ZERO
		visual.scale = Vector2(0.5, 0.5)
		lugar.add_child(visual)
		linha.add_child(lugar)
	var primeira := _criar_frase("MENU_COMBO_CARTAS", 316)
	primeira.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(primeira)
	direita.add_child(linha)
	for frase in ["PERGUNTA", "CUSTO", "ORDEM", "FIM"]:
		direita.add_child(_criar_frase("MENU_COMBO_" + frase, 480))


## A quarta página: o que muda na Arena.
func _criar_ajuda_arena() -> void:
	var lados := _criar_painel("ajuda_arena", "MENU_AJUDA_ARENA", "arena")
	var esquerda := _criar_lado(lados, "MENU_ARENA_VENCER", 14)
	for frase in ["ELIMINAR", "EFEITOS", "MAO", "ULTIMA"]:
		esquerda.add_child(_criar_frase("MENU_ARENA_" + frase, 480))
	var direita := _criar_lado(lados, "MENU_ARENA_COMPRAR", 14)
	_explicar(direita, Carta.new(1, Carta.Tipo.MAIS_DOIS), "MENU_ARENA_MAIS_DOIS")
	_explicar(direita, Carta.new(4, Carta.Tipo.MAIS_QUATRO), "MENU_ARENA_MAIS_QUATRO")
	direita.add_child(_criar_frase("MENU_ARENA_PROXIMO", 480))


## Painel grande no meio da tela. Devolve a coluna do conteúdo.
func _criar_moldura(nome: String) -> VBoxContainer:
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(meio)
	telas[nome] = meio
	var painel := PanelContainer.new()
	var fundo := Desenho.placa(Desenho.PEDRA_ESCURA, 28, Desenho.LATAO, 3, 36)
	fundo.content_margin_top = 24
	fundo.content_margin_bottom = 28
	painel.add_theme_stylebox_override("panel", fundo)
	meio.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 20)
	painel.add_child(coluna)
	return coluna


## A lista de tutoriais: uma aba para cada modo.
func _criar_tutoriais() -> void:
	var coluna := _criar_moldura("tutoriais")
	coluna.add_theme_constant_override("separation", 14)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 16)
	coluna.add_child(alto)
	var titulo := _criar_texto("MENU_TUTORIAIS", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	for qual in ["classico", "critical", "arena"]:
		abas[qual] = [_criar_botao(alto, "MENU_" + qual.to_upper(), _mostrar_aba.bind(qual), Vector2(190, 70))]
	_criar_botao(alto, "VOLTAR", voltar, Vector2(190, 70))
	for qual in abas:
		var lista := GridContainer.new()
		lista.columns = 2
		lista.add_theme_constant_override("h_separation", 16)
		lista.add_theme_constant_override("v_separation", 10)
		lista.custom_minimum_size.y = 4 * 122 + 30  # a janela não muda de tamanho ao trocar de aba
		coluna.add_child(lista)
		abas[qual].append(lista)
		for nome in Tutorial.do_modo(qual):
			_criar_item(lista, nome, lista.get_child_count() + 1)
	_mostrar_aba("classico")


## Um tutorial da lista: uma carta dele, o nome e o que ele ensina.
func _criar_item(lista: Control, nome: String, numero: int) -> void:
	var botao := _criar_botao(lista, "", tutorial.emit.bind(nome), Vector2(540, 122))
	botao.name = nome.to_upper()
	var roteiro: Dictionary = Tutorial.ROTEIROS[nome]
	var dados: Array = roteiro.suas[roteiro.get("capa", 0)]
	var visual := _criar_carta(Carta.new(dados[0], dados[1], dados[2] if dados.size() > 2 else -1))
	visual.scale = Vector2(0.55, 0.55)
	visual.pivot_offset = Vector2.ZERO
	visual.position = Vector2(20, 15)
	botao.add_child(visual)
	var textos := VBoxContainer.new()
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 0)
	textos.position = Vector2(98, 4)
	textos.size = Vector2(430, 108)
	botao.add_child(textos)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	textos.add_child(linha)
	for texto in [str(numero) + ".", "TUTORIAL_%s_NOME" % nome.to_upper()]:
		var letreiro := _criar_texto(texto, 26)
		letreiro.add_theme_color_override("font_color", Desenho.LUZ)
		linha.add_child(letreiro)
	var frase := _criar_frase("TUTORIAL_%s_FRASE" % nome.to_upper(), 430)
	frase.add_theme_font_size_override("font_size", 20)
	textos.add_child(frase)


## A aba aberta fica dourada.
func _mostrar_aba(qual: String) -> void:
	aba = qual
	for outra in abas:
		_pintar_botao(abas[outra][0], outra == qual)
		abas[outra][1].visible = outra == qual
	telas["tutoriais"].set_meta("primeiro", abas[qual][1].get_child(0))


func abrir_tutoriais(qual: String) -> void:
	antes_dos_tutoriais = atual if atual.begins_with("ajuda") else "inicio"
	_mostrar_aba(qual)
	_mostrar("tutoriais")


## Depois do tutorial: a lista dos outros ou, para jogar de verdade, a escolha dos adversários.
func depois_do_tutorial(qual: String, vai_jogar: bool) -> void:
	if vai_jogar:
		_escolher_modo(qual)
	else:
		abrir_tutoriais(qual)


## Painel com título, os tutoriais daquele modo e Voltar. Devolve a linha onde entram as colunas de texto.
func _criar_painel(nome: String, texto: String, qual: String, seguinte := "", tela_seguinte := "") -> HBoxContainer:
	var coluna := _criar_moldura(nome)
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := _criar_texto(texto, 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	alto.add_theme_constant_override("separation", 16)
	if seguinte != "":
		_criar_botao(alto, seguinte, _mostrar.bind(tela_seguinte), Vector2(312 if seguinte == "MENU_AJUDA_COMBO" else 210, 70), true)
	_criar_botao(alto, "MENU_TUTORIAIS", abrir_tutoriais.bind(qual), Vector2(230, 70), true)
	telas[nome].set_meta("primeiro", _criar_botao(alto, "VOLTAR", voltar, Vector2(190 if seguinte == "" else 170, 70)))
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 48)
	coluna.add_child(lados)
	return lados


func _criar_lado(lados: Control, titulo: String, vao: int) -> VBoxContainer:
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", vao)
	lados.add_child(lado)
	var nome := _criar_texto(titulo, 26)
	nome.add_theme_color_override("font_color", Desenho.LUZ)
	lado.add_child(nome)
	return lado


## Uma carta pequena com a explicação ao lado.
func _explicar(lado: Control, carta: Carta, texto: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	lado.add_child(linha)
	var lugar := Control.new()
	lugar.custom_minimum_size = CartaVisual.TAMANHO / 2
	linha.add_child(lugar)
	var visual := _criar_carta(carta)
	visual.pivot_offset = Vector2.ZERO
	visual.scale = Vector2(0.5, 0.5)
	lugar.add_child(visual)
	var frase := _criar_frase(texto, 470)
	frase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(frase)


# --- Enfeite: cartas saindo de trás do d20 ---

func _criar_sobre() -> void:
	sobre.add_theme_font_size_override("font_size", 20)
	sobre.add_theme_color_override("font_color", Desenho.ESTANHO.lightened(0.3))
	sobre.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sobre.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	sobre.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sobre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(sobre)


## O número da versão fica só em project.godot.
func _escrever_sobre() -> void:
	sobre.text = Idiomas.texto("SOBRE", {"versao": ProjectSettings.get_setting("application/config/version")})


func _criar_enfeite() -> void:
	enfeite.set_anchors_preset(Control.PRESET_CENTER)
	enfeite.offset_left = 345
	enfeite.offset_right = 345
	enfeite.offset_top = 70
	enfeite.offset_bottom = 70
	enfeite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enfeite)
	for carta in [Carta.new(0, Carta.Tipo.NUMERO, 7), Carta.new(1, Carta.Tipo.MAIS_DOIS), Carta.new(4, Carta.Tipo.CORINGA),
			Carta.new(2, Carta.Tipo.INVERTER), Carta.new(3, Carta.Tipo.BLOQUEIO)]:
		var visual := _criar_carta(carta)
		cartas.append(visual)
		enfeite.add_child(visual)
	var c: Array = Desenho.CORES
	dado.cores = [Desenho.AMEIXA, c[0], c[1], c[1], c[2], c[2], c[2], c[3], c[3], c[0]]
	dado.texto = "20"
	dado.position = -dado.size / 2
	dado.pivot_offset = dado.size / 2
	enfeite.add_child(dado)


func _criar_carta(carta: Carta) -> CartaVisual:
	var visual := CartaVisual.new()
	visual.configurar(carta)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.focus_mode = Control.FOCUS_NONE
	return visual


## O dado rola e as cartas se abrem. Os botões já funcionam durante a animação.
func _animar_entrada() -> void:
	_abrir_cartas(0.0)
	var entrada := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	entrada.tween_property(dado, "rotation", 0.0, 0.8).from(-TAU / 3).set_trans(Tween.TRANS_CUBIC)
	entrada.tween_method(_abrir_cartas, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_delay(0.15)


func _abrir_cartas(quanto: float) -> void:
	for i in cartas.size():
		var giro := deg_to_rad(32) * (i - 2) * quanto
		cartas[i].rotation = giro
		cartas[i].position = Vector2.UP.rotated(giro) * lerpf(50, 215, quanto) - CartaVisual.TAMANHO / 2


# --- Som ---

func _carregar_som() -> void:
	var opcoes := ConfigFile.new()
	if opcoes.load(Idiomas.OPCOES) == OK:
		AudioServer.set_bus_mute(0, not opcoes.get_value("som", "ligado", true))


func _trocar_som() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_escrever_som()
	_guardar("som", "ligado", not AudioServer.is_bus_mute(0))


func _escrever_som() -> void:
	botao_som.text = "MENU_SOM_DESLIGADO" if AudioServer.is_bus_mute(0) else "MENU_SOM_LIGADO"


# --- Peças ---

## Coluna do lado esquerdo, centralizada na altura.
func _criar_coluna(nome: String, vao: int) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", vao)
	coluna.anchor_left = 0.5
	coluna.anchor_right = 0.5
	coluna.anchor_bottom = 1.0
	coluna.offset_left = -584
	coluna.offset_right = 50
	add_child(coluna)
	telas[nome] = coluna
	return coluna


func _criar_texto(texto: String, tamanho: int) -> Label:
	var letreiro := Label.new()
	letreiro.text = texto
	letreiro.add_theme_font_size_override("font_size", tamanho)
	return letreiro


func _criar_frase(texto: String, largura: float) -> Label:
	var frase := _criar_texto(texto, 22)
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.custom_minimum_size.x = largura
	return frase


## Botão grande com uma frase curta embaixo.
func _criar_opcao(coluna: Control, texto: String, explicacao: String, acao: Callable) -> Button:
	var opcao := VBoxContainer.new()
	opcao.add_theme_constant_override("separation", 6)
	coluna.add_child(opcao)
	var botao := _criar_botao(opcao, texto, acao, Vector2(360, 80), true)
	var frase := _criar_frase(explicacao, 540)
	frase.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	opcao.add_child(frase)
	return botao


func _criar_botao(lugar: Control, texto: String, acao: Callable, tamanho: Vector2, principal := false) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = tamanho
	botao.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	botao.add_theme_font_size_override("font_size", 28)
	_pintar_botao(botao, principal)
	if acao.is_valid():  # o que ainda não existe fica sem ação
		botao.pressed.connect(acao)
	lugar.add_child(botao)
	return botao


## Mesma aparência dos botões da partida (veja _pintar_botao em main.gd).
func _pintar_botao(botao: Button, principal: bool) -> void:
	var cor := Desenho.LATAO if principal else Desenho.PEDRA_CLARA.lightened(0.06)
	var borda := Desenho.LATAO.darkened(0.45) if principal else Desenho.NOITE
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		botao.add_theme_color_override(estado, Desenho.NOITE if principal else Desenho.OSSO)
	for estado in [["normal", cor], ["hover", cor.lightened(0.12)], ["pressed", cor.darkened(0.15)]]:
		var estilo := Desenho.placa(estado[1], 12, borda, 3, 8)
		estilo.border_width_bottom = 3 if estado[0] == "pressed" else 7
		botao.add_theme_stylebox_override(estado[0], estilo)
	# Desativado: cinza e sem relevo.
	botao.add_theme_color_override("font_disabled_color", Color("a3a3a3"))
	botao.add_theme_stylebox_override("disabled", Desenho.placa(Color("474b4c"), 12, Color("35393a"), 3, 8))
	var foco := Desenho.placa(Color.TRANSPARENT, 15, Color.WHITE, 4)
	foco.set_expand_margin_all(6)
	foco.draw_center = false
	botao.add_theme_stylebox_override("focus", foco)

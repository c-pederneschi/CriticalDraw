extends Control
## Menu inicial: jogadores, modo, adversários, como jogar e configurações.
## Os textos são chaves da pasta idiomas/: o Godot traduz sozinho.

signal jogar(quantidade: int, modo: String, escolhas: Dictionary)  # modo: "classico" ou "critical"

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Barras := preload("res://scripts/barras.gd")
const REGRAS := ["MENU_REGRA_INICIO", "MENU_REGRA_COMBINAR", "MENU_REGRA_NENHUMA", "MENU_REGRA_COMPRAR", "MENU_REGRA_VENCER", "MENU_REGRA_CONTROLES"]
# Opções do Critical, ligadas ou desligadas. Chave no arquivo -> começo da chave dos textos.
const ESCOLHAS := {"alvo_livre": "MENU_ALVO", "ajudar_outros": "MENU_AJUDAR"}
const MAXIMO_ADVERSARIOS := 3
# Para onde o Voltar leva em cada tela. O início não tem para onde voltar.
const ANTERIOR := {
	"jogadores": "inicio",
	"modo": "jogadores",
	"adversarios": "modo",
	"ajuda": "inicio",
	"ajuda_critical": "ajuda",
	"configuracoes": "inicio",
}

var telas := {}  # "inicio" e as telas de ANTERIOR
var atual := "inicio"
var modo := "classico"
var teclado := false  # mostra a seleção só para quem usa o teclado
var enfeite := Control.new()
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
var botoes_idioma := {}  # código do idioma -> botão


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_carregar_som()
	_criar_enfeite()
	_criar_inicio()
	_criar_jogadores()
	_criar_modo()
	_criar_adversarios()
	_criar_ajuda()
	_criar_ajuda_critical()
	_criar_configuracoes()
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
	_mostrar(ANTERIOR[atual])
	return true


func _mostrar(nome: String) -> void:
	atual = nome
	for chave in telas:
		telas[chave].visible = chave == nome
	enfeite.visible = not nome.begins_with("ajuda")
	# main.gd usa "primeiro" para saber onde o teclado começa.
	set_meta("primeiro", telas[nome].get_meta("primeiro"))
	get_meta("primeiro").grab_focus(not teclado)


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
	var botao_jogar := _criar_botao(coluna, "MENU_JOGAR", _mostrar.bind("jogadores"), Vector2(360, 88), true)
	botao_jogar.add_theme_font_size_override("font_size", 38)
	_criar_botao(coluna, "MENU_COMO_JOGAR", _mostrar.bind("ajuda"), Vector2(360, 70))
	_criar_botao(coluna, "MENU_CONFIGURACOES", _mostrar.bind("configuracoes"), Vector2(360, 70))
	# No navegador, quem fecha o jogo é a aba.
	if not OS.has_feature("web"):
		_criar_botao(coluna, "MENU_SAIR", get_tree().quit, Vector2(360, 70))
	coluna.set_meta("primeiro", botao_jogar)


func _criar_jogadores() -> void:
	var coluna := _criar_coluna("jogadores", 24)
	coluna.add_child(_criar_texto("MENU_QUEM_JOGA", 48))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "MENU_UM_JOGADOR", "MENU_UM_JOGADOR_FRASE", _mostrar.bind("modo")))
	var multijogador := _criar_opcao(coluna, "MENU_MULTIJOGADOR", "MENU_EM_BREVE", Callable())
	multijogador.disabled = true
	multijogador.focus_mode = Control.FOCUS_NONE
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))


func _criar_modo() -> void:
	var coluna := _criar_coluna("modo", 24)
	coluna.add_child(_criar_texto("MENU_ESCOLHA_MODO", 48))
	coluna.set_meta("primeiro", _criar_opcao(coluna, "MENU_CRITICAL", "MENU_CRITICAL_FRASE", _escolher_modo.bind("critical")))
	_criar_opcao(coluna, "MENU_CLASSICO", "MENU_CLASSICO_FRASE", _escolher_modo.bind("classico"))
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))


func _escolher_modo(novo: String) -> void:
	modo = novo
	modo_escolhido.text = "MENU_MODO_CRITICAL" if modo == "critical" else "MENU_MODO_CLASSICO"
	lugar_escolhas.visible = modo == "critical"
	frase_adversarios.visible = modo != "critical"  # dá lugar às opções
	_mostrar("adversarios")


func _criar_adversarios() -> void:
	var coluna := _criar_coluna("adversarios", 24)
	modo_escolhido = _criar_texto("MENU_MODO_CLASSICO", 26)
	modo_escolhido.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(modo_escolhido)
	coluna.add_child(_criar_texto("MENU_ADVERSARIOS", 48))
	frase_adversarios = _criar_texto("MENU_ADVERSARIOS_FRASE", 24)
	coluna.add_child(frase_adversarios)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	seta_menos = _criar_seta(linha, "SETA_MENOS", -1)
	numero_adversarios = _criar_texto("", 72)
	numero_adversarios.custom_minimum_size.x = 110
	numero_adversarios.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(numero_adversarios)
	seta_mais = _criar_seta(linha, "SETA_MAIS", 1)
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
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	coluna.set_meta("primeiro", _criar_botao(baixo, "MENU_COMECAR", _comecar, Vector2(320, 80), true))
	var botao_voltar := _criar_botao(baixo, "VOLTAR", voltar, Vector2(190, 70))
	botao_voltar.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _comecar() -> void:
	jogar.emit(adversarios, modo, escolhas.duplicate())


## Botão com um triângulo desenhado, que aponta para o lado da mudança.
func _criar_seta(linha: Control, nome: String, lado: int) -> Button:
	var seta := _criar_botao(linha, "", _mudar_adversarios.bind(lado), Vector2(100, 90), true)
	seta.name = nome
	seta.draw.connect(func() -> void:
		var meio := seta.size / 2 - Vector2(0, 2)
		var pontos := PackedVector2Array([meio + Vector2(16 * lado, 0), meio + Vector2(-12 * lado, -20), meio + Vector2(-12 * lado, 20)])
		seta.draw_colored_polygon(pontos, Color("7d8384") if seta.disabled else Desenho.NOITE))
	return seta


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


## O idioma atual fica dourado.
func _marcar_idioma() -> void:
	for codigo in botoes_idioma:
		_pintar_botao(botoes_idioma[codigo], codigo == Idiomas.atual())


func _criar_ajuda() -> void:
	var lados := _criar_painel("ajuda", "MENU_COMO_JOGAR")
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
	var lados := _criar_painel("ajuda_critical", "MENU_AJUDA_CRITICAL")
	var esquerda := _criar_lado(lados, "MENU_AS_BARRAS", 14)
	var barras := Barras.new(16.0)
	barras.mostrar([0.8, 0.5, 0.3])
	esquerda.add_child(barras)
	for frase in ["MENU_BARRA_VIDA", "MENU_BARRA_ENERGIA", "MENU_BARRA_ESCUDO", "MENU_CRITICAL_ESCOLHA", "MENU_CRITICAL_DADO", "MENU_CRITICAL_VENCER"]:
		esquerda.add_child(_criar_frase(frase, 480))
	var direita := _criar_lado(lados, "MENU_OS_EFEITOS", 14)
	for frase in ["VERMELHA", "AZUL", "VERDE", "AMARELA", "MAIS_DOIS", "CORINGA", "BLOQUEIO", "INVERTER"]:
		direita.add_child(_criar_frase("MENU_EFEITO_" + frase, 480))


## Painel grande com título e Voltar. Devolve a linha onde entram as colunas de texto.
func _criar_painel(nome: String, texto: String) -> HBoxContainer:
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
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := _criar_texto(texto, 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	meio.set_meta("primeiro", _criar_botao(alto, "VOLTAR", voltar, Vector2(190, 70)))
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

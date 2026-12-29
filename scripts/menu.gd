extends Control
## Menu inicial: jogadores, modo, adversários, como jogar e configurações.
## Os textos são chaves da pasta idiomas/: o Godot traduz sozinho.

signal jogar(quantidade: int, modo: String)  # modo: "classico" ou "critical"

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const REGRAS := ["MENU_REGRA_INICIO", "MENU_REGRA_COMBINAR", "MENU_REGRA_NENHUMA", "MENU_REGRA_COMPRAR", "MENU_REGRA_VENCER", "MENU_REGRA_CONTROLES"]
# Para onde o Voltar leva em cada tela. O início não tem para onde voltar.
const ANTERIOR := {
	"jogadores": "inicio",
	"modo": "jogadores",
	"adversarios": "modo",
	"ajuda": "inicio",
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
	enfeite.visible = nome != "ajuda"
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
	_mostrar("adversarios")


func _criar_adversarios() -> void:
	var coluna := _criar_coluna("adversarios", 24)
	modo_escolhido = _criar_texto("MENU_MODO_CLASSICO", 26)
	modo_escolhido.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(modo_escolhido)
	coluna.add_child(_criar_texto("MENU_ADVERSARIOS", 48))
	coluna.add_child(_criar_texto("MENU_ADVERSARIOS_FRASE", 24))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	for quantidade in [1, 2, 3]:
		var botao := _criar_botao(linha, str(quantidade), _comecar.bind(quantidade), Vector2(150, 150), true)
		botao.add_theme_font_size_override("font_size", 72)
	_criar_botao(coluna, "VOLTAR", voltar, Vector2(190, 70))
	coluna.set_meta("primeiro", linha.get_child(0))


func _comecar(quantidade: int) -> void:
	jogar.emit(quantidade, modo)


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
	for codigo in Idiomas.LISTA:
		botoes_idioma[codigo] = _criar_botao(linha, Idiomas.LISTA[codigo].NOME, _escolher_idioma.bind(codigo), Vector2(190, 70))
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
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(meio)
	telas["ajuda"] = meio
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
	var titulo := _criar_texto("MENU_COMO_JOGAR", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	meio.set_meta("primeiro", _criar_botao(alto, "VOLTAR", voltar, Vector2(190, 70)))
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 48)
	coluna.add_child(lados)
	var partida := _criar_lado(lados, "MENU_A_PARTIDA", 14)
	for regra in REGRAS:
		partida.add_child(_criar_frase(regra, 480))
	var acao := _criar_lado(lados, "MENU_ACAO", 8)
	_explicar(acao, Carta.new(1, Carta.Tipo.MAIS_DOIS), "MENU_AJUDA_MAIS_DOIS")
	_explicar(acao, Carta.new(3, Carta.Tipo.BLOQUEIO), "MENU_AJUDA_BLOQUEIO")
	_explicar(acao, Carta.new(2, Carta.Tipo.INVERTER), "MENU_AJUDA_INVERTER")
	_explicar(acao, Carta.new(4, Carta.Tipo.CORINGA), "MENU_AJUDA_CORINGA")
	_explicar(acao, Carta.new(4, Carta.Tipo.MAIS_QUATRO), "MENU_AJUDA_MAIS_QUATRO")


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
	var opcoes := ConfigFile.new()
	opcoes.load(Idiomas.OPCOES)  # mantém outras opções que existirem no arquivo
	opcoes.set_value("som", "ligado", not AudioServer.is_bus_mute(0))
	opcoes.save(Idiomas.OPCOES)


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

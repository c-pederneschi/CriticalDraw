extends Node
## As páginas de ajuda de cada modo e a lista de tutoriais.

const Menu := preload("res://scripts/menu.gd")
const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Barras := preload("res://scripts/barras.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const Regras := preload("res://scripts/regras.gd")
const Pecas := preload("res://scripts/pecas.gd")
const PecasMenu := preload("res://scripts/pecas_menu.gd")
const REGRAS := ["MENU_REGRA_INICIO", "MENU_REGRA_COMBINAR", "MENU_REGRA_NENHUMA", "MENU_REGRA_COMPRAR", "MENU_REGRA_VENCER", "MENU_REGRA_CONTROLES"]

var menu: Menu
var abas := {}  # dos tutoriais: modo -> [botão, lista]
var aba := Regras.CLASSICO
var antes_dos_tutoriais := "inicio"


func _init(dono: Menu) -> void:
	menu = dono


func criar() -> void:
	_criar_tutoriais()
	_criar_ajuda()
	_criar_ajuda_critical()
	_criar_ajuda_combo()
	_criar_ajuda_arena()
	_criar_ajuda_sobrevivencia()


func _criar_ajuda() -> void:
	var lados := _criar_painel("ajuda", "MENU_COMO_JOGAR", Regras.CLASSICO)
	var partida := PecasMenu.criar_lado(lados, "MENU_A_PARTIDA", 14)
	for regra in REGRAS:
		partida.add_child(PecasMenu.criar_frase(regra, 480))
	PecasMenu.criar_botao(partida, "MENU_AJUDA_CRITICAL", menu.mostrar.bind("ajuda_critical"), Vector2(300, 70), true)
	var acao := PecasMenu.criar_lado(lados, "MENU_ACAO", 8)
	_explicar(acao, Carta.new(1, Carta.Tipo.MAIS_DOIS), "MENU_AJUDA_MAIS_DOIS")
	_explicar(acao, Carta.new(3, Carta.Tipo.BLOQUEIO), "MENU_AJUDA_BLOQUEIO")
	_explicar(acao, Carta.new(2, Carta.Tipo.INVERTER), "MENU_AJUDA_INVERTER")
	_explicar(acao, Carta.new(4, Carta.Tipo.CORINGA), "MENU_AJUDA_CORINGA")
	_explicar(acao, Carta.new(4, Carta.Tipo.MAIS_QUATRO), "MENU_AJUDA_MAIS_QUATRO")


func _criar_ajuda_critical() -> void:
	var lados := _criar_painel("ajuda_critical", "MENU_AJUDA_CRITICAL", "critical", "MENU_AJUDA_COMBO", "ajuda_combo")
	var esquerda := PecasMenu.criar_lado(lados, "MENU_AS_BARRAS", 14)
	var barras := Barras.new(54.0)
	barras.mostrar([0.8, 1.0, 0.3, 0.3])
	esquerda.add_child(barras)
	for frase in ["MENU_BARRA_VIDA", "MENU_BARRA_ESCUDO", "MENU_BARRA_ENERGIA", "MENU_CRITICAL_ESCOLHA", "MENU_CRITICAL_DADO", "MENU_CRITICAL_VENCER"]:
		esquerda.add_child(PecasMenu.criar_frase(frase, 480))
	var direita := PecasMenu.criar_lado(lados, "MENU_OS_EFEITOS", 8)
	for frase in ["VERMELHA", "AZUL", "VERDE", "AMARELA", "MAIS_DOIS", "CORINGA", "BLOQUEIO", "INVERTER"]:
		direita.add_child(PecasMenu.criar_frase("MENU_EFEITO_" + frase, 480))


## A terceira página: a mana roxa e o combo.
func _criar_ajuda_combo() -> void:
	var lados := _criar_painel("ajuda_combo", "MENU_AJUDA_COMBO", Regras.CRITICAL, "MENU_AJUDA_ARENA", "ajuda_arena")
	var esquerda := PecasMenu.criar_lado(lados, "MENU_A_ROXA", 14)
	var barras := Barras.new(54.0)
	barras.mostrar([0.8, 1.0, 0.3, 0.4])
	esquerda.add_child(barras)
	for frase in ["GANHA", "GASTA", "PERDE", "FALHA"]:
		esquerda.add_child(PecasMenu.criar_frase("MENU_ROXA_" + frase, 480))
	var direita := PecasMenu.criar_lado(lados, "MENU_O_COMBO", 12)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 26)
	for cor in [0, 3]:
		var lugar := Control.new()
		lugar.custom_minimum_size = CartaVisual.TAMANHO / 2
		var visual := Pecas.carta_parada(Carta.new(cor, Carta.Tipo.NUMERO, 7))
		visual.com_combo = true
		visual.pivot_offset = Vector2.ZERO
		visual.scale = Vector2(0.5, 0.5)
		lugar.add_child(visual)
		linha.add_child(lugar)
	var primeira := PecasMenu.criar_frase("MENU_COMBO_CARTAS", 316)
	primeira.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(primeira)
	direita.add_child(linha)
	for frase in ["PERGUNTA", "CUSTO", "ORDEM", "FIM"]:
		direita.add_child(PecasMenu.criar_frase("MENU_COMBO_" + frase, 480))


## A quarta página: o que muda na Arena.
func _criar_ajuda_arena() -> void:
	var lados := _criar_painel("ajuda_arena", "MENU_AJUDA_ARENA", Regras.ARENA, "MENU_AJUDA_SOBREVIVENCIA", "ajuda_sobrevivencia")
	var esquerda := PecasMenu.criar_lado(lados, "MENU_ARENA_VENCER", 14)
	for frase in ["ELIMINAR", "EFEITOS", "MAO", "ULTIMA"]:
		esquerda.add_child(PecasMenu.criar_frase("MENU_ARENA_" + frase, 480))
	var direita := PecasMenu.criar_lado(lados, "MENU_ARENA_COMPRAR", 14)
	_explicar(direita, Carta.new(1, Carta.Tipo.MAIS_DOIS), "MENU_ARENA_MAIS_DOIS")
	_explicar(direita, Carta.new(4, Carta.Tipo.MAIS_QUATRO), "MENU_ARENA_MAIS_QUATRO")
	direita.add_child(PecasMenu.criar_frase("MENU_ARENA_PROXIMO", 480))
	_explicar(esquerda, Carta.new(1, Carta.Tipo.MENOS_DOIS), "MENU_ARENA_MENOS_DOIS")
	_explicar(esquerda, Carta.new(4, Carta.Tipo.MENOS_QUATRO), "MENU_ARENA_MENOS_QUATRO")


## A quinta página: pessoas juntas contra as ondas.
func _criar_ajuda_sobrevivencia() -> void:
	var lados := _criar_painel("ajuda_sobrevivencia", "MENU_AJUDA_SOBREVIVENCIA", Regras.SOBREVIVENCIA)
	var esquerda := PecasMenu.criar_lado(lados, "MENU_TIME", 14)
	for frase in ["JUNTOS", "AMIGOS", "REVIVER", "FIM"]:
		esquerda.add_child(PecasMenu.criar_frase("MENU_TIME_" + frase, 480))
	var direita := PecasMenu.criar_lado(lados, "MENU_AS_ONDAS", 14)
	for frase in ["COMECO", "NOVOS", "CHAMA", "PREMIO"]:
		direita.add_child(PecasMenu.criar_frase("MENU_AS_ONDAS_" + frase, 480))


## A lista de tutoriais: uma aba para cada modo.
func _criar_tutoriais() -> void:
	var coluna := menu.criar_moldura("tutoriais")
	coluna.add_theme_constant_override("separation", 14)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 16)
	coluna.add_child(alto)
	var titulo := Pecas.criar_texto("MENU_TUTORIAIS", 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	for qual in [Regras.CLASSICO, Regras.CRITICAL, Regras.ARENA, Regras.SOBREVIVENCIA]:
		abas[qual] = [PecasMenu.criar_botao(alto, "MENU_" + qual.to_upper(), _mostrar_aba.bind(qual), Vector2(210 if qual == Regras.SOBREVIVENCIA else 150, 70))]
		abas[qual][0].add_theme_font_size_override("font_size", 24)
	PecasMenu.criar_botao(alto, "VOLTAR", menu.voltar, Vector2(150, 70))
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
	_mostrar_aba(Regras.CLASSICO)


## Um tutorial da lista: uma carta dele, o nome e o que ele ensina.
func _criar_item(lista: Control, nome: String, numero: int) -> void:
	var botao := PecasMenu.criar_botao(lista, "", menu.tutorial.emit.bind(nome), Vector2(540, 122))
	botao.name = nome.to_upper()
	var roteiro: Dictionary = Tutorial.ROTEIROS[nome]
	var dados: Array = roteiro.suas[roteiro.get("capa", 0)]
	var visual := Pecas.carta_parada(Carta.new(dados[0], dados[1], dados[2] if dados.size() > 2 else -1))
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
		var letreiro := Pecas.criar_texto(texto, 26)
		letreiro.add_theme_color_override("font_color", Desenho.LUZ)
		linha.add_child(letreiro)
	var frase := PecasMenu.criar_frase("TUTORIAL_%s_FRASE" % nome.to_upper(), 430)
	frase.add_theme_font_size_override("font_size", 20)
	textos.add_child(frase)


## A aba aberta fica dourada.
func _mostrar_aba(qual: String) -> void:
	aba = qual
	for outra in abas:
		PecasMenu.pintar_botao(abas[outra][0], outra == qual)
		abas[outra][1].visible = outra == qual
	menu.telas["tutoriais"].set_meta("primeiro", abas[qual][1].get_child(0))


func abrir_tutoriais(qual: String) -> void:
	antes_dos_tutoriais = menu.atual if menu.atual.begins_with("ajuda") else "inicio"
	_mostrar_aba(qual)
	menu.mostrar("tutoriais")


## Depois do tutorial: a lista dos outros ou, para jogar de verdade, a escolha dos adversários.
func depois_do_tutorial(qual: String, vai_jogar: bool) -> void:
	if vai_jogar:
		menu.escolher_modo(qual)
	else:
		abrir_tutoriais(qual)


## Painel com título, os tutoriais daquele modo e Voltar. Devolve a linha onde entram as colunas de texto.
func _criar_painel(nome: String, texto: String, qual: String, seguinte := "", tela_seguinte := "") -> HBoxContainer:
	var coluna := menu.criar_moldura(nome)
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := Pecas.criar_texto(texto, 44)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	alto.add_theme_constant_override("separation", 16)
	if seguinte != "":
		PecasMenu.criar_botao(alto, seguinte, menu.mostrar.bind(tela_seguinte), Vector2(210 if seguinte in ["MENU_AJUDA_CRITICAL", "MENU_AJUDA_ARENA"] else 312, 70), true)
	PecasMenu.criar_botao(alto, "MENU_TUTORIAIS", abrir_tutoriais.bind(qual), Vector2(230, 70), true)
	menu.telas[nome].set_meta("primeiro", PecasMenu.criar_botao(alto, "VOLTAR", menu.voltar, Vector2(190 if seguinte == "" else 170, 70)))
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 48)
	coluna.add_child(lados)
	return lados


## Uma carta pequena com a explicação ao lado.
func _explicar(lado: Control, carta: Carta, texto: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	lado.add_child(linha)
	var lugar := Control.new()
	lugar.custom_minimum_size = CartaVisual.TAMANHO / 2
	linha.add_child(lugar)
	var visual := Pecas.carta_parada(carta)
	visual.pivot_offset = Vector2.ZERO
	visual.scale = Vector2(0.5, 0.5)
	lugar.add_child(visual)
	var frase := PecasMenu.criar_frase(texto, 470)
	frase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(frase)

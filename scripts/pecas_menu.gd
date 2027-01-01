extends RefCounted
## Peças do menu: botões, frases, campos, setas e quadros, iguais em todas as páginas.

const Desenho := preload("res://scripts/desenho.gd")
const Pecas := preload("res://scripts/pecas.gd")
const Regua := preload("res://scripts/regua.gd")
const BOTAO_PEQUENO := Vector2(190, 70)
const MARGEM_BOTAO := 8


## O menu do botão direito vem pronto do Godot, em inglês. Ficam só as opções úteis, com os textos de idiomas/.
static func traduzir_menu(campo: LineEdit) -> void:
	var menu := campo.get_menu()
	var textos := {LineEdit.MENU_COPY: "CAMPO_COPIAR", LineEdit.MENU_SELECT_ALL: "CAMPO_TUDO"}
	if campo.editable:
		textos.merge({LineEdit.MENU_CUT: "CAMPO_RECORTAR", LineEdit.MENU_PASTE: "CAMPO_COLAR"})
	for i in range(menu.item_count - 1, -1, -1):
		if textos.has(menu.get_item_id(i)):
			menu.set_item_text(i, textos[menu.get_item_id(i)])
		else:
			menu.remove_item(i)


static func preparar_campo(campo: LineEdit, tamanho: Vector2, letra: int) -> void:
	campo.custom_minimum_size = tamanho
	campo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	campo.add_theme_font_size_override("font_size", letra)
	campo.add_theme_stylebox_override("normal", Desenho.placa(Desenho.NOITE, 12, Desenho.LATAO, 3, 16))
	traduzir_menu(campo)


static func criar_placa(fundo: Color, borda: Color, lados: int, alto: int) -> PanelContainer:
	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", Desenho.placa(fundo, 12, borda, 3, lados, alto))
	return placa


## Botão com um triângulo desenhado, que aponta para o lado da mudança.
static func criar_seta(linha: Control, nome: String, lado: int, acao: Callable, tamanho := Vector2(100, 90)) -> Button:
	var seta := criar_botao(linha, "", acao, tamanho, true)
	seta.name = nome
	seta.draw.connect(func() -> void:
		var meio := seta.size / 2 - Vector2(0, 2)
		var pontos := PackedVector2Array([meio + Vector2(16 * lado, 0), meio + Vector2(-12 * lado, -20), meio + Vector2(-12 * lado, 20)])
		seta.draw_colored_polygon(pontos, Desenho.SETA_DESATIVADA if seta.disabled else Desenho.NOITE))
	return seta


static func criar_custo(pai: Control, nome: String, mudar: Callable) -> Regua:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	pai.add_child(linha)
	linha.add_child(Pecas.criar_texto("MENU_CUSTO", 24))
	var regua := Regua.new()
	regua.custom_minimum_size = Vector2(190, 34)
	regua.menos = criar_seta(linha, nome + "_MENOS", -1, mudar.bind(-1), Vector2(80, 60))
	linha.add_child(regua)
	regua.mais = criar_seta(linha, nome + "_MAIS", 1, mudar.bind(1), Vector2(80, 60))
	regua.menos.focus_neighbor_left = ^"."
	regua.menos.focus_neighbor_right = regua.menos.get_path_to(regua.mais)
	regua.mais.focus_neighbor_left = regua.mais.get_path_to(regua.menos)
	regua.mais.focus_neighbor_right = ^"."
	return regua


static func criar_lado(lados: Control, titulo: String, vao: int) -> VBoxContainer:
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", vao)
	lados.add_child(lado)
	var nome := Pecas.criar_texto(titulo, 26)
	nome.add_theme_color_override("font_color", Desenho.LUZ)
	lado.add_child(nome)
	return lado


static func criar_frase(texto: String, largura: float) -> Label:
	var frase := Pecas.criar_texto(texto, 22)
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.custom_minimum_size.x = largura
	return frase


## Botão grande com uma frase curta embaixo.
static func criar_opcao(coluna: Control, texto: String, explicacao: String, acao: Callable) -> Button:
	var opcao := VBoxContainer.new()
	opcao.add_theme_constant_override("separation", 6)
	coluna.add_child(opcao)
	var botao := criar_botao(opcao, texto, acao, Vector2(360, 80), true)
	var frase := criar_frase(explicacao, 540)
	frase.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	opcao.add_child(frase)
	return botao


static func criar_botao(lugar: Control, texto: String, acao: Callable, tamanho: Vector2, principal := false) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = tamanho
	botao.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	botao.add_theme_font_size_override("font_size", 28)
	pintar_botao(botao, principal)
	if acao.is_valid():  # o que ainda não existe fica sem ação
		botao.pressed.connect(acao)
	lugar.add_child(botao)
	return botao


static func pintar_botao(botao: Button, principal: bool) -> void:
	Pecas.pintar_botao(botao, principal, MARGEM_BOTAO)
	Pecas.pintar_desativado(botao, MARGEM_BOTAO)

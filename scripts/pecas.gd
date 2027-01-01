extends RefCounted
## Peças de interface iguais no menu, na partida e no histórico: botões, textos, janelas e cartas.
## As cores e as placas vêm de desenho.gd.

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const CORTE := 12  # cantos do botão
const ALTO := 8  # margem em cima e embaixo do texto do botão
const RELEVO := 7  # a borda de baixo grossa dá altura à peça


## Um botão com texto. Pode ser uma chave de idiomas/.
static func estilizar(botao: Button, texto: String, principal := false) -> void:
	botao.text = texto
	pintar_botao(botao, principal)


## Dourado quando é o botão principal. "lados" é a margem dos lados do texto.
static func pintar_botao(botao: Button, principal: bool, lados := 16) -> void:
	if principal:
		pintar_com_cores(botao, Desenho.LATAO, Desenho.LATAO.darkened(0.45), Desenho.NOITE, lados)
	else:
		pintar_com_cores(botao, Desenho.PEDRA_CLARA.lightened(0.06), Desenho.NOITE, Desenho.OSSO, lados)


static func pintar_com_cores(botao: Button, cor: Color, borda: Color, letra: Color, lados := 16) -> void:
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		botao.add_theme_color_override(estado, letra)
	for estado in [["normal", cor], ["hover", cor.lightened(0.12)], ["pressed", cor.darkened(0.15)]]:
		var estilo := Desenho.placa(estado[1], CORTE, borda, 3, lados, ALTO)
		estilo.border_width_bottom = 3 if estado[0] == "pressed" else RELEVO  # apertado, ele afunda
		botao.add_theme_stylebox_override(estado[0], estilo)
	var foco := Desenho.placa(Color.TRANSPARENT, CORTE + 3, Color.WHITE, 4)
	foco.set_expand_margin_all(6)
	foco.draw_center = false
	botao.add_theme_stylebox_override("focus", foco)


## Desativado: cinza e sem relevo.
static func pintar_desativado(botao: Button, lados := 16) -> void:
	botao.add_theme_color_override("font_disabled_color", Desenho.LETRA_DESATIVADA)
	botao.add_theme_stylebox_override("disabled", Desenho.placa(Desenho.FUNDO_DESATIVADO, CORTE, Desenho.BORDA_DESATIVADA, 3, lados, ALTO))


## O texto pode ser uma chave de idiomas/: o Godot traduz sozinho.
static func criar_texto(texto: String, tamanho: int) -> Label:
	var letreiro := Label.new()
	letreiro.text = texto
	letreiro.add_theme_font_size_override("font_size", tamanho)
	return letreiro


## O fundo das janelas grandes, no meio da tela.
static func janela(embaixo := 28) -> StyleBoxFlat:
	var fundo := Desenho.placa(Desenho.PEDRA_ESCURA, 28, Desenho.LATAO, 3, 36, 24)
	fundo.content_margin_bottom = embaixo
	return fundo


## Uma carta só para ver: não recebe toques nem a seleção do teclado. Sem carta, mostra o verso.
static func carta_parada(carta: Carta) -> CartaVisual:
	var visual := CartaVisual.new()
	visual.configurar(carta, carta == null)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.focus_mode = Control.FOCUS_NONE
	return visual

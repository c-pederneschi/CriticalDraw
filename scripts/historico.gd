extends ColorRect
## A lista inteira do que aconteceu na partida, por cima de tudo. A partida continua atrás dela.
## Cada carta jogada tem um número e a cor dela. O que aconteceu por causa da carta fica logo embaixo.

const Desenho := preload("res://scripts/desenho.gd")
const PASSO := 60  # quanto as setas do teclado andam

var painel := PanelContainer.new()
var rolagem := ScrollContainer.new()
var lista := VBoxContainer.new()
var vazio := Label.new()
var fechar := Button.new()
var linhas := 0
var jogadas := 0


func _init() -> void:
	color = Color(Desenho.NOITE, 0.7)
	z_index = 6  # acima das janelas da partida
	visible = false
	add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	painel.add_child(coluna)
	var alto := HBoxContainer.new()
	coluna.add_child(alto)
	var titulo := Label.new()
	titulo.text = "HISTORICO_TITULO"
	titulo.add_theme_font_size_override("font_size", 40)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(titulo)
	fechar.custom_minimum_size = Vector2(170, 66)
	fechar.pressed.connect(esconder)
	alto.add_child(fechar)
	vazio.text = "HISTORICO_VAZIO"
	coluna.add_child(vazio)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE  # o dedo arrasta a lista
	lista.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := Desenho.placa(Desenho.PEDRA_ESCURA, 28, Desenho.LATAO, 3, 36)
	fundo.content_margin_top = 24
	fundo.content_margin_bottom = 28
	painel.add_theme_stylebox_override("panel", fundo)
	resized.connect(_arrumar)
	_arrumar()


func _arrumar() -> void:
	var largura := minf(900, size.x - 48)
	painel.position = Vector2((size.x - largura) / 2, 24)
	painel.size = Vector2(largura, size.y - 48)


func abrir() -> void:
	visible = true
	move_to_front()
	_ir_para_o_fim()


func esconder() -> void:
	visible = false


func limpar() -> void:
	esconder()
	for linha in lista.get_children():
		lista.remove_child(linha)
		linha.queue_free()
	linhas = 0
	jogadas = 0
	vazio.visible = true


## "cores" tem a cor da carta jogada, ou -1 quando a linha é só uma consequência.
## Só entram as linhas novas. Quem está lendo o começo não é levado para o fim.
func atualizar(textos: Array, cores: Array, quantas: int) -> void:
	var barra := rolagem.get_v_scroll_bar()
	var no_fim := barra.value >= barra.max_value - barra.page - 4
	var antes := linhas
	while linhas < quantas:
		_por_linha(textos[linhas], cores[linhas])
		linhas += 1
	vazio.visible = linhas == 0
	if visible and no_fim and linhas > antes:
		_ir_para_o_fim()


func _por_linha(texto: String, cor: int) -> void:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 14)
	var marca := Label.new()
	marca.custom_minimum_size.x = 62
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marca.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	marca.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	linha.add_child(marca)
	var frase := Label.new()
	frase.text = texto
	frase.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(frase)
	if cor >= 0:
		jogadas += 1
		marca.text = str(jogadas)
		marca.add_theme_stylebox_override("normal", Desenho.placa(Desenho.CORES[cor].darkened(0.15), 8, Desenho.NOITE, 2))
	else:
		frase.add_theme_font_size_override("font_size", 22)
		frase.add_theme_color_override("font_color", Desenho.ESTANHO.lightened(0.3))
	lista.add_child(linha)


func _ir_para_o_fim() -> void:
	for i in 2:  # as linhas novas precisam se arrumar antes
		await get_tree().process_frame
	rolagem.scroll_vertical = int(rolagem.get_v_scroll_bar().max_value)


## Com a lista aberta, o teclado só mexe nela.
func _input(evento: InputEvent) -> void:
	if not visible or not evento is InputEventKey or not evento.pressed or evento.is_action("ui_accept"):
		return
	if evento.is_action("ui_cancel"):
		esconder()
	elif evento.is_action("ui_up"):
		rolagem.scroll_vertical -= PASSO
	elif evento.is_action("ui_down"):
		rolagem.scroll_vertical += PASSO
	elif evento.is_action("ui_page_up"):
		rolagem.scroll_vertical -= int(rolagem.size.y)
	elif evento.is_action("ui_page_down"):
		rolagem.scroll_vertical += int(rolagem.size.y)
	get_viewport().set_input_as_handled()

extends Node
## Pinta cada carta uma vez só, em uma folha guardada na placa de vídeo.
## Depois, mostrar uma carta é copiar um pedaço da folha: bem mais leve no celular.

signal pronta  # as cartas já podem aparecer

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Brilho := preload("res://scripts/brilho.gd")
const COLUNAS := 11
const TOTAL := 60  # 13 de cada cor, os 2 coringas, os 4 -2, o -4 e o verso
const CASA := CartaVisual.TAMANHO + Vector2(4, 4)  # uma sobra em volta, para uma carta não manchar a outra

static var folha: Texture2D = null  # sem folha, a carta se desenha sozinha
static var medida := Vector2.ONE

var minha: SubViewport = null
var nitidez := 0.0
var pedido := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_viewport().size_changed.connect(_conferir)
	_conferir()


func _exit_tree() -> void:
	if minha != null and folha == minha.get_texture():
		folha = null


## Tela maior pede uma folha maior. Espera a janela parar de mudar.
func _conferir() -> void:
	pedido += 1
	var este := pedido
	await get_tree().create_timer(0.3 if minha != null else 0.0).timeout
	if este != pedido or not is_inside_tree():
		return
	# A carta escolhida cresce até 1,25.
	var nova := clampf(ceilf(get_viewport().get_final_transform().get_scale().x * 1.25 * 4) / 4, 1.0, 3.0)
	if nova == nitidez:
		return
	var janela := SubViewport.new()
	var linhas := ceili(float(TOTAL) / COLUNAS)
	janela.size = Vector2i(CASA * Vector2(COLUNAS, linhas) * nova)
	janela.transparent_bg = true
	janela.disable_3d = true
	janela.gui_disable_input = true
	janela.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in TOTAL:
		var molde := CartaVisual.new()
		molde.configurar(_carta(i), i == TOTAL - 1)
		molde.molde = true
		molde.position = Vector2(i % COLUNAS, i / COLUNAS) * CASA + Vector2(2, 2)
		janela.add_child(molde)
	# O brilho aparece pequeno em uma casa vazia: assim ele já fica pronto antes da primeira carta.
	var brilho := Brilho.new()
	brilho.scale = Vector2(0.3, 0.3)
	brilho.position = Vector2(8, linhas - 1) * CASA + Vector2(40, 60)
	janela.add_child(brilho)
	add_child(janela)
	janela.canvas_transform = Transform2D().scaled(Vector2(nova, nova))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if este != pedido or not is_inside_tree():
		janela.queue_free()
		return
	nitidez = nova
	folha = janela.get_texture()
	medida = CASA * Vector2(COLUNAS, linhas)
	for molde in janela.get_children():
		molde.queue_free()
	var velha := minha
	minha = janela
	# As cartas na tela ainda copiam da folha velha. Ela só pode sair depois que todas mudarem
	# para a nova: sem a folha, a carta fica branca.
	get_tree().call_group("cartas", "queue_redraw")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if is_instance_valid(velha):
		velha.queue_free()
	pronta.emit()


static func _carta(i: int) -> Carta:
	if i >= 54:
		return Carta.new(i - 54, Carta.Tipo.MENOS_DOIS if i < 58 else Carta.Tipo.MENOS_QUATRO)
	if i >= 52:
		return Carta.new(4, Carta.Tipo.CORINGA if i == 52 else Carta.Tipo.MAIS_QUATRO)
	if i % 13 < 10:
		return Carta.new(i / 13, Carta.Tipo.NUMERO, i % 13)
	return Carta.new(i / 13, [Carta.Tipo.MAIS_DOIS, Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER][i % 13 - 10])

extends Control
## A mão aberta em leque. Com o mouse, passe por cima e clique.
## No celular, segure, arraste pelas cartas e solte na escolhida.

signal escolhida(carta)

const CartaVisual := preload("res://scripts/carta_visual.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const LARGURA := 112.0  # a mesma de CartaVisual.TAMANHO
const PERTO := 3  # cartas de cada lado que se afastam da escolhida
const VAO_PERTO := 72.0
const VAO_LONGE := 14.0
const TOPO := 176.0  # distância entre o alto das cartas e o fim da tela

var visuais: Array = []
var sombras: Array = []
var lugares: Array = []  # x de cada carta
var foco := -1
var foco_x := 0.0
var ponto := Vector2.ZERO
var mouse_dentro := false
var arrastando := false
var toque := false
var margem := 24.0
var movimento: Tween = null


## "pode" diz se a carta serve; "apagada" é a sombra das que não servem.
## "tem_energia" diz se a energia paga o efeito da carta: ela ganha o brilho azul, apagado se não servir agora.
## "no_combo" diz se a carta forma um combo: o brilho dela é roxo, mesmo se ela só servir como segunda.
## Cartas novas saem de "origem", o lugar do monte, depois do "atraso".
func mostrar(cartas: Array, pode: Callable, apagada: float, nova_margem: float, origem: Vector2, atraso := 0.0, tem_energia := Callable(), no_combo := Callable()) -> void:
	margem = nova_margem
	var antes := {}
	for visual in visuais:
		antes[visual.carta] = [visual.position, visual.rotation, visual.scale]
	var carta_foco = visuais[foco].carta if foco >= 0 else null
	var velhos := visuais
	visuais = []
	sombras = []
	foco = -1
	for visual in velhos:
		remove_child(visual)
		visual.queue_free()
	for carta in cartas:
		if not antes.has(carta):
			antes[carta] = [origem, 0.0, Vector2(0.7, 0.7), true]
		var serve: bool = pode.call(carta)
		var visual := CartaVisual.new()
		visual.com_combo = no_combo.is_valid() and no_combo.call(carta)
		visual.configurar(carta, false, 0.0 if serve else (apagada * 0.6 if visual.com_combo else apagada))
		visual.pivot_offset = Vector2(LARGURA / 2, CartaVisual.TAMANHO.y)
		visual.destaque = serve
		var paga: bool = tem_energia.is_valid() and tem_energia.call(carta)
		visual.com_efeito = serve and paga
		visual.so_mana = paga and not serve
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.focus_mode = Control.FOCUS_ALL if serve else Control.FOCUS_NONE
		visual.pressed.connect(func(): escolhida.emit(carta))
		visual.focus_entered.connect(_focar_teclado.bind(visual))
		visual.focus_exited.connect(_sair_teclado.bind(visual))
		add_child(visual)
		if carta == carta_foco and (mouse_dentro or arrastando):
			foco = visuais.size()
		visuais.append(visual)
		sombras.append(visual.sombra)
	_ligar_setas()
	if foco >= 0:
		foco_x = _x_do_foco(foco, ponto.x)
	lugares = _calcular_lugares()
	if mouse_dentro or arrastando:
		_apontar(ponto)
	_arrumar(antes, atraso)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		toque = evento.device == InputEvent.DEVICE_ID_EMULATION
		if arrastando or not toque:
			mouse_dentro = not toque
			_apontar(evento.position)
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		toque = evento.device == InputEvent.DEVICE_ID_EMULATION
		_apontar(evento.position)
		mouse_dentro = not toque and foco >= 0
		if evento.pressed:
			arrastando = true
		elif arrastando:
			arrastando = false
			var carta = visuais[foco].carta if foco >= 0 and visuais[foco].destaque else null
			if toque:
				_mudar_foco(-1, 0.0)
			if carta != null:
				escolhida.emit(carta)


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_MOUSE_EXIT and not arrastando:
		mouse_dentro = false
		_mudar_foco(-1, 0.0)


func _has_point(p: Vector2) -> bool:
	return _carta_em(p) >= 0


func _apontar(p: Vector2) -> void:
	ponto = p
	var nova := _carta_em(p)
	if nova != foco:
		_mudar_foco(nova, _x_do_foco(nova, p.x))


func _mudar_foco(nova: int, x: float) -> void:
	if nova == foco:
		return
	foco = nova
	foco_x = x
	lugares = _calcular_lugares()
	_arrumar()


func _focar_teclado(visual: Control) -> void:
	if visual.has_focus(true) and not mouse_dentro and not arrastando:
		var qual := visuais.find(visual)
		_mudar_foco(qual, _x_ideal(qual))


func _sair_teclado(visual: Control) -> void:
	if foco >= 0 and visuais[foco] == visual and not mouse_dentro and not arrastando:
		_mudar_foco(-1, 0.0)


## As setas do teclado andam só pelas cartas que servem.
func _ligar_setas() -> void:
	var servem := visuais.filter(func(v): return v.destaque)
	for i in servem.size():
		servem[i].focus_neighbor_left = servem[i].get_path_to(servem[maxi(i - 1, 0)])
		servem[i].focus_neighbor_right = servem[i].get_path_to(servem[mini(i + 1, servem.size() - 1)])


# --- Lugar das cartas ---

func _passo() -> float:
	return minf(LARGURA + 8, (size.x - margem * 2 - LARGURA) / maxi(visuais.size() - 1, 1))


func _inicio() -> float:
	return (size.x - LARGURA - _passo() * (visuais.size() - 1)) / 2


## Perto da ponta direita a carta recua um pouco, para sobrar lugar às vizinhas.
func _x_ideal(i: int) -> float:
	var recuo := 0.0
	if i < visuais.size() - 1:
		recuo = maxf(0, LARGURA - _passo()) * i / (visuais.size() - 1)
	return _inicio() + _passo() * i - recuo


## A carta escolhida fica sempre embaixo do mouse ou do dedo.
func _x_do_foco(i: int, x: float) -> float:
	return clampf(_x_ideal(i), x - LARGURA + 4, x - 4) if i >= 0 else 0.0


func _calcular_lugares() -> Array:
	var x := []
	for i in visuais.size():
		x.append(_inicio() + _passo() * i)
	if foco < 0 or _passo() >= LARGURA:
		return x
	var fim: float = x[-1]
	var comeco: float = x[0]
	x[foco] = foco_x
	var vaos := _vaos(x.size() - 1 - foco, fim - foco_x, LARGURA * (1 + _escala()) / 2 + 2)
	for i in vaos.size():
		x[foco + i + 1] = x[foco + i] + vaos[i]
	vaos = _vaos(foco, foco_x - comeco, VAO_PERTO)
	for i in vaos.size():
		x[foco - i - 1] = x[foco - i] - vaos[i]
	return x


## Divide o espaço de um lado: as mais próximas abrem e as outras se apertam.
func _vaos(quantas: int, espaco: float, primeiro: float) -> Array:
	if quantas == 0:
		return []
	espaco = maxf(espaco, 0)
	var vao := espaco
	if quantas > 1:
		vao = maxf(0, minf(maxf(primeiro, espaco / quantas), espaco - VAO_LONGE * (quantas - 1)))
	var vaos := [vao]
	espaco -= vao
	var restam := quantas - 1
	var perto := mini(restam, PERTO - 1)
	var longe := restam - perto
	var aberto := espaco / maxi(restam, 1)
	var fechado := aberto
	if longe > 0 and aberto < VAO_PERTO:
		aberto = maxf(aberto, minf(VAO_PERTO, (espaco - VAO_LONGE * longe) / perto))
		fechado = (espaco - aberto * perto) / longe
	for i in restam:
		vaos.append(aberto if i < perto else fechado)
	return vaos


func _escala() -> float:
	return 1.25 if toque else 1.1


## No celular a carta sobe mais, para não ficar escondida pelo dedo.
func _subida() -> float:
	return 50.0 if toque else 38.0


## Curva do leque: quanto mais longe do meio, mais baixa e inclinada.
func _posicao(i: int) -> Vector2:
	var y := size.y - TOPO
	if i == foco:
		return Vector2(lugares[i], y - _subida())
	return Vector2(lugares[i], y + 26 * pow(_desvio(i), 2) - (16 if visuais[i].destaque else 0))


func _giro(i: int) -> float:
	return 0.0 if i == foco else deg_to_rad(7) * _desvio(i)


func _desvio(i: int) -> float:
	return (lugares[i] + LARGURA / 2 - size.x / 2) / (size.x / 2)


## Carta embaixo do ponto, ou -1. A escolhida está sempre por cima.
func _carta_em(p: Vector2) -> int:
	if lugares.size() != visuais.size():
		return -1
	if foco >= 0 and p.y >= size.y - TOPO - _subida() and p.x >= lugares[foco] - 4 and p.x <= lugares[foco] + LARGURA + 4:
		return foco
	var area := Rect2(Vector2.ZERO, CartaVisual.TAMANHO + Vector2(0, 60)).grow(4)
	var pe := Vector2(LARGURA / 2, CartaVisual.TAMANHO.y)
	for i in range(visuais.size() - 1, -1, -1):
		if i != foco and area.has_point((p - _posicao(i) - pe).rotated(-_giro(i)) + pe):
			return i
	return -1


## Leva cada carta ao seu lugar. "antes" guarda onde ela estava antes de a mão mudar.
func _arrumar(antes = null, atraso := 0.0) -> void:
	if movimento != null:
		movimento.kill()
		movimento = null
	if visuais.is_empty():
		return
	movimento = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC if antes == null else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if antes == null else Tween.EASE_IN_OUT)
	var novas := 0
	for i in visuais.size():
		var visual = visuais[i]
		var destino := [_posicao(i), _giro(i), Vector2.ONE * (_escala() if i == foco else 1.0)]
		var de: Array = [visual.position, visual.rotation, visual.scale]
		if antes != null:
			de = antes[visual.carta]
		visual.position = de[0]
		visual.rotation = de[1]
		visual.scale = de[2]
		visual.z_index = 1 if i == foco else 0
		var sombra: float = minf(sombras[i], 0.25) if i == foco else sombras[i]
		if visual.sombra != sombra:  # desenhar de novo só o que mudou deixa o arrastar leve
			visual.sombra = sombra
			visual.queue_redraw()
		visual.modulate.a = 1.0
		var tempo := 0.16 if antes == null else Ritmo.ARRUMAR
		var espera := 0.0
		if de.size() == 4:  # carta nova: voa do monte, uma depois da outra
			tempo = Ritmo.COMPRAR
			espera = atraso + minf(novas * Ritmo.ENTRE_COMPRAS, 1.6)
			novas += 1
			visual.modulate.a = 0.0
			movimento.tween_property(visual, "modulate:a", 1.0, 0.12).set_delay(espera)
		movimento.tween_property(visual, "position", destino[0], tempo).set_delay(espera)
		movimento.tween_property(visual, "rotation", destino[1], tempo).set_delay(espera)
		movimento.tween_property(visual, "scale", destino[2], tempo).set_delay(espera)

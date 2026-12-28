extends Node
## Testes da tela, com cliques e teclas de verdade. No Godot, abra teste_tela.tscn e aperte F6.

const Main := preload("res://main.tscn")
const Carta := preload("res://scripts/carta.gd")

var tela
var certos := 0
var falhas := 0


func _ready() -> void:
	tela = Main.instantiate()
	add_child(tela)
	await _quadros()
	await _testar_toques()
	await _testar_coringa()
	await _testar_teclado()
	await _testar_compra_automatica()
	await _testar_acumulo()
	await _testar_menu_e_voltar()
	await _testar_leque()
	await _testar_dedo()
	await _mostrar_situacoes()
	await _testar_partida_inteira()
	print("TELA: %d certos, %d falhas" % [certos, falhas])


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


func _quadros() -> void:
	for i in 3:
		await get_tree().process_frame


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


## Partida contra 1 adversário, com 5 vermelho na mesa e a mão escolhida.
func _preparar(cartas: Array) -> void:
	tela.pausa = 30.0
	tela.nova_partida(1)
	tela.comprando = false
	tela.regras.maos[0] = cartas
	tela.regras.descarte = [_num(0, 5)]
	tela.regras.cor_ativa = 0
	tela._atualizar()
	await _quadros()


func _num(cor: int, numero: int) -> Carta:
	return Carta.new(cor, Carta.Tipo.NUMERO, numero)


func _na_tela(carta: Carta) -> Control:
	for visual in tela.mao.get_children():
		if visual.carta == carta:
			return visual
	return null


func _clicar(lugar: Vector2) -> void:
	for apertado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = apertado
		evento.position = lugar
		evento.global_position = lugar
		get_viewport().push_input(evento, true)


func _teclar(tecla: Key) -> void:
	for apertado in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = tecla
		evento.physical_keycode = tecla
		evento.pressed = apertado
		get_viewport().push_input(evento, true)


func _testar_toques() -> void:
	var bloqueio := Carta.new(0, Carta.Tipo.BLOQUEIO)
	var tres := _num(0, 3)
	await _preparar([_num(0, 1), tres, bloqueio, Carta.new(0, Carta.Tipo.MAIS_DOIS), _num(0, 9), _num(0, 9)])
	var ordem: Array = tela.mao.get_children().map(func(v): return v.carta.nome())
	_conferir(ordem.find("+2 vermelho") > ordem.rfind("9 vermelho"), "9 e +2 não se misturam na mão")
	_clicar(_na_tela(bloqueio).get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 5 and tela.regras.vez == 0, "o clique joga o Bloqueio")
	_clicar(_na_tela(tres).get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 5, "toque duplo não joga outra carta")
	await _esperar(0.3)
	_clicar(_na_tela(tres).get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 4 and tela.regras.vez == 1, "depois da espera, o clique vale")


func _testar_coringa() -> void:
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	var um := _num(0, 1)
	await _preparar([um, coringa, _num(1, 2)])
	_clicar(_na_tela(coringa).get_global_rect().get_center())
	await _quadros()
	_conferir(tela.camada != null, "coringa abre a escolha de cor")
	tela._clicar_carta(um)
	tela._agir(tela.regras.comprar)
	_conferir(tela.regras.maos[0].size() == 3, "nada é jogado atrás da janela")
	tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_conferir(tela.camada == null and tela.regras.maos[0].size() == 3, "Voltar fecha a escolha de cor")
	await _quadros()
	_clicar(_na_tela(coringa).get_global_rect().get_center())
	await _quadros()
	var azul: Button = tela.camada.find_children("*", "Button", true, false)[1]
	_clicar(azul.get_global_rect().get_center())
	await _quadros()
	_conferir(tela.camada == null and tela.regras.cor_ativa == 1 and tela.regras.maos[0].size() == 2, "a cor escolhida vale")


func _testar_teclado() -> void:
	await _preparar([_num(0, 1), _num(1, 2)])
	_teclar(KEY_ENTER)
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 1, "Enter joga a carta em foco")


func _testar_compra_automatica() -> void:
	for serve in [true, false]:
		await _preparar([_num(1, 2), _num(2, 3)])
		tela.regras.monte.append(_num(0 if serve else 1, 8))
		tela.pausa = 0.15
		tela._seguir()
		tela._agir(tela.regras.comprar)
		_conferir(tela.regras.maos[0].size() == 2, "durante a espera, o clique não compra de novo")
		tela.pausa = 30.0
		await _esperar(0.25)
		_conferir(tela.regras.maos[0].size() == 3, "o jogo compra sozinho")
		if serve:
			_conferir(tela.regras.vez == 0 and tela.botao_passar.visible, "se a comprada serve, dá para jogar ou passar")
			_clicar(tela.botao_passar.get_global_rect().get_center())
			await _quadros()
		_conferir(tela.regras.vez == 1 and tela.regras.maos[0].size() == 3, "a vez passa")


func _testar_acumulo() -> void:
	await _preparar([_num(0, 1), Carta.new(1, Carta.Tipo.MAIS_DOIS), _num(1, 4)])
	tela.regras.acumulado = 4
	tela._seguir()
	await _esperar(0.9)
	_conferir(tela.regras.cartas_jogaveis().size() == 1 and tela.botao_passar.text == "Comprar 4", "oferece responder ou comprar 4")
	_clicar(tela.botao_passar.get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 7 and tela.regras.vez == 1, "o botão compra o acumulado")


func _testar_menu_e_voltar() -> void:
	await _preparar([_num(0, 1), _num(1, 2)])
	tela.pausa = 0.1
	_clicar(tela.mao.get_child(0).get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.vez == 1, "vez do computador")
	tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _esperar(0.25)
	_conferir(tela.regras == null and tela.camada != null, "voltar ao menu cancela a jogada do computador")


func _vinte_cartas() -> Array:
	var cartas := []
	for cor in 4:
		for tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
			cartas.append(Carta.new(cor, tipo))
		cartas.append(_num(cor, 7))
	for tipo in [Carta.Tipo.CORINGA, Carta.Tipo.CORINGA, Carta.Tipo.MAIS_QUATRO, Carta.Tipo.MAIS_QUATRO]:
		cartas.append(Carta.new(4, tipo))
	return cartas


## Mexe o mouse ou, com "dedo", arrasta o toque.
func _mover(lugar: Vector2, dedo := false) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = lugar
	evento.global_position = lugar
	if dedo:
		evento.device = InputEvent.DEVICE_ID_EMULATION
		evento.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(evento, true)


func _dedo(lugar: Vector2, apertado: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.device = InputEvent.DEVICE_ID_EMULATION
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = apertado
	evento.position = lugar
	evento.global_position = lugar
	get_viewport().push_input(evento, true)


func _testar_leque() -> void:
	await _preparar(_vinte_cartas())
	var leque = tela.mao
	var y: float = tela.size.y - 60
	# Passando o mouse devagar, todas as cartas aparecem, em ordem e sem pular.
	for volta in [false, true]:
		var vistas := []
		for i in range(0, 1280, 3):
			leque._apontar(Vector2(1279 - i if volta else i, y))
			if leque.foco >= 0 and (vistas.is_empty() or vistas[-1] != leque.foco):
				vistas.append(leque.foco)
		var certo := range(20)
		if volta:
			certo.reverse()
		_conferir(vistas == certo, "o mouse passa por todas as cartas: %s" % [vistas])
	leque._apontar(Vector2.ZERO)
	_conferir(leque.foco == -1, "fora da mão, o leque fecha")
	_mover(Vector2(640, y))
	await _quadros()
	var f: int = leque.foco
	_conferir(f > 3 and f < 16, "o mouse em cima abre o leque")
	var abertas := true
	for i in range(f - 3, f + 3):
		abertas = abertas and leque.lugares[i + 1] - leque.lugares[i] >= 60
	_conferir(abertas, "as 3 cartas de cada lado se afastam")
	_conferir(leque.lugares[0] >= 0 and leque.lugares[19] + 112 <= tela.size.x, "o leque aberto cabe na tela")
	await _esperar(2.0)
	_mover(Vector2(640, 200))
	await _quadros()
	_conferir(leque.foco == -1, "tirar o mouse fecha o leque")


func _testar_dedo() -> void:
	await _preparar(_vinte_cartas())
	var leque = tela.mao
	var y: float = tela.size.y - 60
	_dedo(Vector2(640, y), true)
	await _quadros()
	_conferir(leque.foco >= 0 and tela.regras.maos[0].size() == 20, "segurar abre o leque sem jogar")
	_mover(Vector2(640, 200), true)
	_dedo(Vector2(640, 200), false)
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 20 and leque.foco == -1, "soltar fora da mão cancela")
	_dedo(Vector2(640, y), true)
	for x in range(640, 100, -6):
		_mover(Vector2(x, y), true)
		if leque.foco == 1:
			break
	await _esperar(2.0)
	var carta: Carta = leque.visuais[leque.foco].carta
	_conferir(leque.foco == 1, "arrastar troca a carta escolhida")
	_dedo(leque.ponto, false)
	await _quadros()
	_conferir(tela.regras.topo() == carta and tela.regras.maos[0].size() == 19, "soltar joga a carta escolhida")


func _mostrar_situacoes() -> void:
	await _preparar(_vinte_cartas())
	_conferir(tela.mao.get_child(19).get_rect().end.x <= tela.size.x, "20 cartas cabem na tela")
	tela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tela.size = Vector2(1280, 2000)
	await _quadros()
	_conferir(tela.gire.visible, "tela em pé pede para girar")
	tela.size = Vector2(1280, 720)
	await _quadros()
	_conferir(not tela.gire.visible, "tela deitada mostra o jogo")


func _testar_partida_inteira() -> void:
	tela.automatico = true
	tela.pausa = 0.03
	tela.nova_partida(3)
	while tela.regras.vencedor < 0:
		await get_tree().process_frame
	await _quadros()
	_conferir(tela.camada != null, "a partida termina e abre a janela final")

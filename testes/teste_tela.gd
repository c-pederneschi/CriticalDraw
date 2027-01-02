extends Node
## Testes da tela, com cliques e teclas de verdade. No Godot, abra teste_tela.tscn e aperte F6.

const Main := preload("res://main.tscn")
const Carta := preload("res://scripts/carta.gd")
const Retratos := preload("res://scripts/retratos.gd")
const Regras := preload("res://scripts/regras.gd")
const Visao := preload("res://scripts/visao.gd")
const Barras := preload("res://scripts/barras.gd")
const Cristal := preload("res://scripts/efeitos.gd").Cristal
const Dadinho := preload("res://scripts/efeitos.gd").Dadinho
const Estouro := preload("res://scripts/efeitos.gd").Estouro
const Robo := preload("res://scripts/robo.gd")
const Efeitos := preload("res://scripts/efeitos.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Desenho := preload("res://scripts/desenho.gd")

var tela
var certos := 0
var falhas := 0


## Com "++ 0/2" e "++ 1/2" no fim do comando, as duas metades rodam ao mesmo tempo.
func _ready() -> void:
	var parte := 0
	var partes := 1
	for pedido in OS.get_cmdline_user_args():
		if pedido.contains("/"):
			parte = int(pedido.get_slice("/", 0))
			partes = int(pedido.get_slice("/", 1))
	tela = Main.instantiate()
	tela.sortear_ordem = false
	add_child(tela)
	var idioma := TranslationServer.get_locale()
	TranslationServer.set_locale("pt")
	await _quadros()
	var testes := [
		_testar_toques, _testar_coringa, _testar_teclado, _testar_compra_automatica, _testar_acumulo,
		_testar_menu_e_voltar, _testar_tela_cheia, _testar_avisos, _testar_leque, _testar_dedo,
		_mostrar_situacoes, _testar_idiomas_na_mesa, _testar_efeitos_critical, _testar_magias, _testar_brilho, _testar_erros,
		_testar_gasto, _testar_cristais, _testar_voo, _testar_estouro, _testar_folha_nova,
		_testar_dado_da_vez, _testar_sucesso_e_falha, _testar_respostas_critical, _testar_aviso_da_resposta, _testar_fim_critical,
		_testar_idiomas_critical, _testar_barras, _testar_quadro_apagado, _testar_nomes, _testar_historico,
		_testar_mana_roxa, _testar_janela_depois_da_reacao, _testar_combo, _testar_menos, _testar_ondas,
		_testar_partida_inteira, _testar_ordem, _testar_lista,
	]
	for teste in testes.slice(testes.size() * parte / partes, testes.size() * (parte + 1) / partes):
		await teste.call()
	TranslationServer.set_locale(idioma)
	print("TELA: %d certos, %d falhas" % [certos, falhas])


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


## Os nomes são sorteados: aqui, voltam a ser sempre os mesmos.
func _nomes_fixos() -> void:
	tela.regras.nomes = Regras.new().nomes


func _quadros() -> void:
	for i in 3:
		await get_tree().process_frame


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


## Partida contra 1 adversário, com 5 vermelho na mesa e a mão escolhida.
func _preparar(cartas: Array) -> void:
	tela.pausa = 30.0
	tela.nova_partida(1)
	_nomes_fixos()
	tela.comprando = false
	tela.regras.maos[0] = cartas
	tela.regras.descarte = [_num(0, 5)]
	tela.regras.cor_ativa = 0
	tela.atualizar()
	await _quadros()


func _num(cor: int, numero: int) -> Carta:
	return Carta.new(cor, Carta.Tipo.NUMERO, numero)


## Meio do lugar da carta na mão, mesmo que ela ainda esteja voando para lá.
func _meio(carta: Carta) -> Vector2:
	for i in tela.mao.visuais.size():
		if tela.mao.visuais[i].carta == carta:
			return tela.mao._posicao(i) + Vector2(56, 80)
	return Vector2.ZERO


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


## Quando a tela muda de tamanho, a folha das cartas é refeita. Nenhuma carta pode ficar branca.
func _testar_folha_nova() -> void:
	var retratos = tela.get_children().filter(func(no): return no is Retratos)[0]
	if DisplayServer.get_name() == "headless":
		return
	await _preparar([_num(0, 1), _num(1, 2)])
	await _esperar(0.8)
	var antes := Retratos.folha
	retratos.nitidez = 9.0  # como se a tela tivesse mudado
	retratos._conferir()
	await retratos.pronta
	await _quadros()
	await RenderingServer.frame_post_draw
	_conferir(Retratos.folha != antes, "a folha das cartas foi refeita")
	var foto := get_viewport().get_texture().get_image()
	for no in [tela.mesa.get_child(0), tela.mao.visuais[0]]:
		var lugar: Vector2 = get_viewport().get_final_transform() * no.get_global_transform() * Vector2(56, 40)
		_conferir(foto.get_pixelv(Vector2i(lugar)).s > 0.3, "a carta continua desenhada com a folha nova")


func _testar_toques() -> void:
	var bloqueio := Carta.new(0, Carta.Tipo.BLOQUEIO)
	var tres := _num(0, 3)
	await _preparar([_num(0, 1), tres, bloqueio, Carta.new(0, Carta.Tipo.MAIS_DOIS), _num(0, 9), _num(0, 9)])
	var ordem: Array = tela.mao.get_children().map(func(v): return v.carta.nome())
	_conferir(ordem.find("+2 vermelho") > ordem.rfind("9 vermelho"), "9 e +2 não se misturam na mão")
	_clicar(_meio(bloqueio))
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 5 and tela.regras.vez == 0, "o clique joga o Bloqueio")
	tela.livre_em = Time.get_ticks_msec() + tela.DESCANSO  # não depende da velocidade do aparelho
	_clicar(_meio(tres))
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 5, "toque duplo não joga outra carta")
	await _esperar(0.3)
	_clicar(_meio(tres))
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 4 and tela.regras.vez == 1, "depois da espera, o clique vale")


func _testar_coringa() -> void:
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	var um := _num(0, 1)
	await _preparar([um, coringa, _num(1, 2)])
	_clicar(_meio(coringa))
	await _quadros()
	_conferir(tela.camada != null, "coringa abre a escolha de cor")
	tela._clicar_carta(um)
	tela.agir(tela.regras.comprar)
	_conferir(tela.regras.maos[0].size() == 3, "nada é jogado atrás da janela")
	tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_conferir(tela.camada == null and tela.regras.maos[0].size() == 3, "Voltar fecha a escolha de cor")
	await _quadros()
	_clicar(_meio(coringa))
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
		tela.seguir()
		tela.agir(tela.regras.comprar)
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
	tela.seguir()
	await _esperar(0.9)
	_conferir(tela.regras.cartas_jogaveis().size() == 1 and tela.botao_passar.text == "Comprar 4", "oferece responder ou comprar 4")
	_clicar(tela.botao_passar.get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 7 and tela.regras.vez == 1, "o botão compra o acumulado")


func _testar_menu_e_voltar() -> void:
	await _preparar([_num(0, 1), _num(1, 2)])
	tela.pausa = 0.1
	_clicar(_meio(tela.mao.visuais[0].carta))
	_conferir(tela.regras.vez == 1, "vez do computador")
	tela.pausa = 30.0
	for jeito in ["botão", "Android"]:
		if jeito == "botão":
			_clicar(tela.botao_menu.get_global_rect().get_center())
		else:
			tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await _quadros()
		_conferir(tela.regras != null and tela.camada != null and tela.camada.has_meta("desistir"), jeito + ": desistir pergunta antes")
		if jeito == "botão":
			await _apertar(0)
			_conferir(tela.regras != null and tela.camada == null, "Continuar volta para a partida")
	await _apertar(1)
	await _esperar(0.25)
	_conferir(tela.regras == null and tela.camada != null, "voltar ao menu cancela a jogada do computador")


func _textos() -> Array:
	return tela.efeitos.avisos.filter(func(f): return is_instance_valid(f)).map(func(f): return f.texto)


func _testar_avisos() -> void:
	# tipo da carta, cartas que ficam na mão, avisos esperados
	for caso in [
		[Carta.Tipo.BLOQUEIO, 2, ["BLOCK"]],
		[Carta.Tipo.INVERTER, 2, ["REVERSE"]],
		[Carta.Tipo.MAIS_QUATRO, 2, ["+4"]],
		[Carta.Tipo.NUMERO, 1, ["LAST CARD"]],
		[Carta.Tipo.MAIS_DOIS, 1, ["LAST CARD", "+2"]],
	]:
		var carta := Carta.new(4 if caso[0] == Carta.Tipo.MAIS_QUATRO else 0, caso[0], 3)
		var cartas := [carta]
		for i in caso[1]:
			cartas.append(_num(0, i + 1))
		await _preparar(cartas)
		tela.regras.maos[1] = [_num(1, 1), _num(1, 2)]
		if carta.eh_coringa():
			tela.janelas._jogar_coringa(carta, 0)
		else:
			_clicar(_meio(carta))
		await _quadros()
		_conferir(_textos() == caso[2], "%s mostra %s" % [carta.nome(), caso[2]])
		await _esperar(0.5)
	await _esperar(tela.Ritmo.JOGAR + tela.Ritmo.ENTRAR + tela.Ritmo.LER + tela.Ritmo.SAIR)
	_conferir(_textos().is_empty(), "os avisos somem sozinhos")
	var mais_dois := Carta.new(0, Carta.Tipo.MAIS_DOIS, 3)
	await _preparar([mais_dois, _num(0, 1), _num(0, 2)])
	tela.regras.maos[1] = [_num(1, 1), _num(1, 2)]
	tela.regras.acumulado = 4  # já havia dois +2 na mesa
	_clicar(_meio(mais_dois))
	await _quadros()
	_conferir(_textos() == ["+6"], "na pilha de +2, o aviso mostra o total: %s" % [_textos()])
	await _esperar(0.5)
	await _preparar([_num(1, 2), _num(2, 3)])
	tela.seguir()
	await _quadros()
	_conferir(_textos() == ["DRAW"], "a compra automática mostra DRAW")
	await _preparar([_num(0, 1), _num(1, 2)])
	tela.regras.vez = 1
	tela.regras.maos[1] = [_num(0, 4), _num(0, 6)]
	tela.regras.jogar(tela.regras.maos[1][0])
	tela.seguir()
	await _quadros()
	_conferir(_textos() == ["LAST CARD"] and tela.efeitos.avisos[0].detalhe == "Bia está com 1 carta!", "avisa quando o adversário fica com 1 carta")
	await _preparar([_num(0, 1)])
	_clicar(_meio(tela.mao.visuais[0].carta))
	await _esperar(tela.Ritmo.FIM + 0.4)
	_conferir(tela.regras.vencedor == 0 and tela.camada != null, "a última carta vence")
	await _preparar([_num(0, 1), _num(0, 2)])
	_conferir(tela.efeitos.find_children("*", "CPUParticles2D", true, false).is_empty(), "a festa não passa para a partida seguinte")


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
	await _esperar(0.6)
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
	await _esperar(0.6)
	var carta: Carta = leque.visuais[leque.foco].carta
	_conferir(leque.foco == 1, "arrastar troca a carta escolhida")
	_dedo(leque.ponto, false)
	await _quadros()
	_conferir(tela.regras.topo() == carta and tela.regras.maos[0].size() == 19, "soltar joga a carta escolhida")


func _mostrar_situacoes() -> void:
	await _preparar(_vinte_cartas())
	_conferir(tela.mao.lugares[19] + 112 <= tela.size.x, "20 cartas cabem na tela")
	tela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tela.size = Vector2(1280, 2000)
	await _quadros()
	_conferir(tela.gire.visible, "tela em pé pede para girar")
	tela.size = Vector2(1280, 720)
	await _quadros()
	_conferir(not tela.gire.visible, "tela deitada mostra o jogo")


## Em cada idioma, os textos da mesa cabem no lugar deles.
func _testar_idiomas_na_mesa() -> void:
	for codigo in tela.Idiomas.lista:
		TranslationServer.set_locale(codigo)
		await _preparar(_vinte_cartas())
		tela.regras.acumulado = 12
		tela.atualizar()
		await _quadros()
		for no in [tela.botao_passar, tela.botao_menu, tela.placa_voce, tela.contagem]:
			_conferir(no.get_combined_minimum_size().x <= no.size.x and no.get_global_rect().end.x <= tela.size.x, "%s: cabe na mesa: %s" % [codigo, no.get_class()])
		_conferir(not tela.aviso.get_rect().intersects(tela.placa_voce.get_rect()), codigo + ": o aviso não cobre a sua placa")
		tela.regras.acumulado = 0
		tela.janelas.abrir_cores(tela.regras.maos[0][-1])
		await _quadros()
		for botao in tela.camada.find_children("*", "Button", true, false):
			_conferir(botao.get_combined_minimum_size().x <= botao.size.x, codigo + ": cabe na escolha de cor")
		tela.janelas.perguntar_desistir()
		await _quadros()
		_conferir(_botoes().all(func(b): return b.size.x <= 260), codigo + ": cabe na pergunta de desistir")
		await _esperar(0.6)
	TranslationServer.set_locale("pt")
	# O apelido mais largo ainda cabe no painel e nos botões de alvo.
	await _preparar_critical([_num(0, 7), _num(0, 1), _num(2, 2)], 3)
	tela.regras.nomes = ["Você", "WWWWWWWWWWWW", "MMMMMMMMMMMM", "Caio"]
	tela.atualizar()
	tela.janelas.oferecer_efeito(tela.regras.maos[0][0], -1)
	await _quadros()
	_conferir(tela.placas.linha.get_children().all(func(p): return p.size == Vector2(tela.Placas.LARGURA, 76)) and tela.placas._todos.values().all(func(p): return p.size.x == tela.Placas.LARGURA_LINHA), "apelido largo cabe no quadro")
	_conferir(_botoes().slice(0, 3).all(func(b): return b.size.x <= 190), "apelido largo cabe no botão de alvo")
	tela.voltar()


## A barra da vida tem o escudo por cima, e a da energia fica embaixo.
func _testar_barras() -> void:
	await _preparar_critical([_num(0, 7), _num(0, 1)], 3)
	tela.atualizar()
	await _quadros()
	for barras in [tela.barras_voce, tela.placas.linha.get_child(0).find_children("*", "Control", true, false).filter(func(n): return n is Barras)[0]]:
		_conferir(barras.altura_vida >= 17 and barras.altura_energia >= 12 and barras.size.y >= barras.altura_vida + barras.altura_energia, "as barras são mais grossas e cabem")
	tela.abrir_menu()


## A roxa fica por cima da azul e só aparece quando o segundo dado para.
func _testar_mana_roxa() -> void:
	for dados in [[20, 14], [20, 1]]:
		var azul := _num(1, 7)
		await _preparar_critical([azul, _num(0, 1), _num(2, 2)], 3)
		tela.pausa = 30.0
		tela.regras.cor_ativa = 1
		tela.regras.energia[0] = 15
		tela.atualizar()
		tela.regras.dados_marcados = dados.duplicate()
		tela.regras.jogar(azul)
		tela.avisos.eventos = tela.avisos.eventos.filter(func(e): return e[0] != "vez")
		tela.atualizar()
		var primeiro: float = tela.avisos.espera_do_dado()
		var segundo: float = tela.avisos.espera_da_roxa()
		_conferir(segundo > primeiro + tela.Ritmo.DADO, "um dado de cada vez")
		tela.avisos.mostrar_eventos()
		_conferir(tela.avisos.cena > segundo, "a próxima jogada espera o dado roxo")
		await get_tree().create_timer(primeiro + 1.5).timeout
		_conferir(is_equal_approx(tela.barras_voce.valores[1], 1.0) and tela.barras_voce.valores[3] == 0.0, "primeiro a azul enche")
		await get_tree().create_timer(segundo - primeiro).timeout
		_conferir(is_equal_approx(tela.barras_voce.valores[3], 14 / 40.0 if dados[1] == 14 else 0.0), "depois vem a roxa: %s" % tela.barras_voce.valores[3])
	tela.regras.energia[0] = 52
	tela.regras.vez = 0
	tela.regras.falta_rolar = true
	tela.regras.dado_da_vez = 1
	tela.efeitos.limpar()
	tela.regras.rolar_vez()
	tela.atualizar()
	tela.avisos.mostrar_eventos()
	await _quadros()
	_conferir(tela.regras.energia[0] == 40 and tela.efeitos.avisos.any(func(a): return a.detalhe == tela.frase("PERDEU_ROXA", 0)), "o 1 do dado da vez avisa que a roxa acabou")
	# As frases novas cabem na tela, com o maior nome, em todos os idiomas.
	var fonte: Font = tela.get_theme_default_font()
	for idioma in ["pt", "en", "es"]:
		TranslationServer.set_locale(idioma)
		for chave in ["FALHA_ENERGIA", "FALHA_VEZ", "PERDEU_ROXA", "ROLOU_ROXA", "FALHA_ROXA", "ROLOU_CHEIA", "PERDEU_VEZ"]:
			var frase: String = tela.Idiomas.frase(chave, 1, "[BOT] WWWWWWWWWWWW", {"total": 20})
			_conferir(fonte.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < 1000, "%s cabe em %s" % [chave, idioma])
	TranslationServer.set_locale("pt")


## Devolveram o seu efeito e você tem Block: a janela não pode cobrir as cartas da reação.
func _testar_janela_depois_da_reacao() -> void:
	for desistir in [false, true]:
		var ataque := _num(0, 7)
		await _preparar_critical([ataque, Carta.new(2, Carta.Tipo.BLOQUEIO), _num(2, 2)], 3)
		tela.pausa = 0.3
		tela.regras.cor_ativa = 0
		tela.regras.energia = [40, 40, 40, 40]
		var volta := Carta.new(1, Carta.Tipo.INVERTER)
		tela.regras.maos[1].append(volta)
		tela.regras.dados_marcados = [10]
		tela.regras.jogar(ataque, -1, 1)
		tela.regras.responder(volta)
		tela.seguir()
		await _quadros()
		_conferir(tela.minha_resposta() and tela.camada == null and tela.efeitos.avisos.any(func(a): return a is Efeitos.Reacao), "primeiro aparecem as cartas da reação")
		if desistir:
			tela.janelas.perguntar_desistir()
		await get_tree().create_timer(1.3).timeout
		if desistir:
			_conferir(tela.camada.has_meta("desistir"), "a janela espera a pergunta de desistir")
			tela.voltar()
			_conferir(tela.minha_resposta(), "continuar a partida não recebe o efeito")
			await _quadros()
		_conferir(tela.camada != null and not tela.camada.has_meta("desistir"), "depois dela, abre a janela de resposta")
		tela.livre_em = 0
		tela.janelas.fechar_camada()
		tela.abrir_menu()


## Do brilho roxo até a segunda carta, por cliques nas janelas.
func _testar_combo() -> void:
	var montar := func(adversarios: int) -> Array:
		var cartas := [_num(0, 7), _num(3, 7), _num(2, 7), _num(1, 7), _num(1, 2)]
		await _preparar_critical(cartas, adversarios)
		tela.pausa = 30.0
		tela.regras.cor_ativa = 0
		tela.regras.energia[0] = 60
		tela.regras.dado_fixo = 10
		for mao in tela.regras.maos.slice(1):
			mao.assign([_num(1, 1), _num(1, 3)])
		tela.atualizar()
		return cartas
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		var cartas: Array = await montar.call(7)
		tela.janelas._abrir_alvos(cartas[0], tela.regras.alvos(cartas[0]), tela.janelas._oferecer_combo.bind(cartas[0]).unbind(1))
		for abrir in [tela.janelas._oferecer_combo.bind(cartas[0], 1), tela.janelas._escolher_segunda.bind(cartas[0], 1), tela.janelas._escolher_alvo_da_segunda.bind(cartas[0], 1, cartas[1])]:
			tela.livre_em = 0
			abrir.call()
			await _conferir_janela(codigo + ", combo")
			for botao in tela.camada.find_children("*", "Button", true, false):
				_conferir(botao.get_minimum_size().x <= botao.custom_minimum_size.x + 1, codigo + ": cabe no botão: " + botao.text)
		tela.voltar()
		_conferir(tela.camada == null and tela.regras.maos[0].size() == 5 and tela.barras_voce.gasto == 0.0, "Voltar desiste do combo sem gastar nada")
	TranslationServer.set_locale("pt")
	var cartas: Array = await montar.call(3)
	var roxas: Array = tela.mao.visuais.filter(func(v): return v.com_combo).map(func(v): return v.carta)
	_conferir(roxas.size() == 3 and not roxas.has(cartas[3]) and not roxas.has(cartas[4]), "as três cartas do combo brilham em roxo")
	var tocar := func(texto: String) -> void:
		tela.livre_em = 0
		for botao in tela.camada.find_children("*", "Button", true, false):
			if botao.text == texto:
				botao.pressed.emit()
				return
		_conferir(false, "falta o botão " + texto)
	tela._clicar_carta(cartas[0])
	tocar.call(tela.regras.nomes[2])
	tocar.call(Idiomas.texto("COMBO_FAZER"))
	tela.livre_em = 0
	var opcoes: Array = tela.camada.find_children("*", "Button", true, false).filter(func(b): return "carta" in b)
	_conferir(opcoes.map(func(b): return b.carta) == [cartas[1], cartas[2]], "a janela mostra as segundas cartas possíveis")
	opcoes[0].pressed.emit()
	_conferir(is_equal_approx(tela.barras_voce.gasto, 30.0 / 40.0), "a barra mostra o gasto das duas cartas")
	tela.pausa = 0.3
	tocar.call(tela.regras.nomes[0])
	_conferir(tela.regras.falta_combo() and tela.regras.energia[0] == 50 and tela.regras.vida[2] == 23 and tela.camada == null, "a primeira acontece")
	_conferir(not tela.minha_vez(), "a segunda vem sozinha")
	for i in 100:
		if tela.regras.combo.is_empty():
			break
		await get_tree().create_timer(0.05).timeout
	_conferir(tela.regras.escudo[0] == 17 and tela.regras.energia[0] == 30 and tela.regras.cor_ativa == 3, "a segunda acontece depois")
	cartas = await montar.call(3)
	tela._clicar_carta(cartas[0])
	tocar.call(tela.regras.nomes[2])
	tocar.call(Idiomas.texto("COMBO_NORMAL"))
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		for chave in ["DRAW", "LAST_CARD", "BLOCK", "REVERSE", "BREAK", "KO", "SKIP", "COMBO"].map(func(a): return "AVISO_" + a) + ["DADO_SUCESSO", "DADO_FALHA"]:
			for letra in Idiomas.texto(chave).to_upper().replace(" ", ""):
				_conferir(Desenho.TALHOS.has(letra), "%s: a letra %s dos avisos tem desenho" % [codigo, letra])
	TranslationServer.set_locale("pt")
	# O pedido de um convidado: para ele, ele é o jogador 0.
	tela.regras.maos[2].assign([_num(0, 7), _num(3, 7)])
	for i in 2:
		tela.regras.maos[2][i].id = 300 + i
	var pedido: Callable = tela.salas._ler_pedido(2, "jogar", [300, -1, 1, false, 301, 0])
	_conferir(pedido.get_bound_arguments() == [tela.regras.maos[2][0], -1, 3, false, tela.regras.maos[2][1], 2], "o convidado pede um combo")
	_conferir(not tela.salas._ler_pedido(2, "jogar", [300, -1, 1, false, 999, 0]).is_valid(), "só com cartas da mão dele")
	_conferir(tela.regras.combo.is_empty() and tela.regras.energia[0] == 40 and tela.regras.maos[0].size() == 4, "jogar normal gasta a roxa como mana comum")
	tela.abrir_menu()


## O botão abre a lista inteira, e a partida não pode ser mexida por baixo dela.
func _testar_historico() -> void:
	for modo in ["classico", "critical"]:
		tela.pausa = 30.0
		tela.nova_partida(3, modo)
		tela.regras.iniciar(4, 5)  # sempre a mesma partida: uma sorteada pode acabar cedo demais
		var cartas := [0]
		if modo == "critical":  # os nomes mais largos
			tela.regras.nomes = ["Você", "[BOT] WWWWWWWWWWWW", "[BOT] MMMMMMMMMMMM", "[BOT] Caio"]
		tela.regras.contou.connect(func(_chave, _jogador, dados): cartas[0] += 1 if dados.has("carta") else 0)
		for i in 60:
			if tela.regras.vencedor >= 0:
				break
			if tela.regras.falta_rolar:
				tela.regras.rolar_vez()
			else:
				Robo.jogar(tela.regras)
		tela.avisos.eventos.clear()
		tela.atualizar()
		await _quadros()
		_conferir(tela.registro.get_line_count() * tela.registro.get_line_height() <= tela.registro.size.y + 2, modo + ": o resumo cabe embaixo do botão")
		_conferir(not tela.registro.get_global_rect().intersects(tela.placa_voce.get_global_rect()), modo + ": e não encosta na sua placa: %s, mínimo %s, %d linhas de %d" % [tela.registro.get_global_rect(), tela.registro.get_minimum_size(), tela.registro.get_line_count(), tela.registro.get_line_height()])
		var coube := true
		for i in range(3, tela.historico.size() + 1):  # em qualquer momento da partida, também quando o texto encolhe
			tela._escrever_registro(i)
			await get_tree().process_frame
			coube = coube and tela.registro.size.y <= tela.ALTO_DO_REGISTRO
		_conferir(coube, modo + ": nenhum resumo estica até a sua placa")
		_clicar(tela.botao_historico.get_global_rect().get_center())
		await _quadros()
		var linhas: Array = tela.revisao.lista.get_children().map(func(l): return l.get_child(1).text)
		_conferir(tela.revisao.visible and linhas == tela.historico and linhas.size() > 20, modo + ": a lista mostra tudo, na ordem (%d)" % linhas.size())
		_conferir(tela.revisao.jogadas == cartas[0] and cartas[0] > 15, modo + ": cada carta jogada tem um número (%d de %d)" % [tela.revisao.jogadas, cartas[0]])
		var fim: int = tela.revisao.rolagem.scroll_vertical
		_conferir(fim > 0, "abre no fim da lista")
		_teclar(KEY_UP)
		_conferir(tela.revisao.rolagem.scroll_vertical < fim, "a seta sobe a lista")
		tela.registrar_texto("nova")
		tela.atualizar()
		await _quadros()
		_conferir(tela.revisao.rolagem.scroll_vertical < fim and tela.revisao.linhas == linhas.size() + 1, "uma linha nova não tira quem está lendo do lugar")
		_teclar(KEY_ESCAPE)
		_conferir(not tela.revisao.visible and tela.camada == null, "Esc fecha só a lista")
	tela.abrir_historico()
	tela.janelas.abrir_fim()
	await _quadros()
	_conferir(tela.revisao.visible and tela.revisao.get_index() > tela.camada.get_index(), "a lista aberta continua por cima do fim")
	_clicar(tela.revisao.fechar.get_global_rect().get_center())
	await _quadros()
	_conferir(not tela.revisao.visible and tela.camada != null, "o botão fecha a lista")
	_clicar(_botoes()[-1].get_global_rect().get_center())
	await _quadros()
	_conferir(tela.revisao.visible, "dá para rever a partida depois do fim")
	tela.abrir_menu()
	_conferir(not tela.revisao.visible and tela.revisao.linhas == 0 and not tela.botao_historico.visible, "no menu, a lista some")


## O quadro de quem morreu espera o dado só na primeira vez. Depois, nunca mais acende.
func _testar_quadro_apagado() -> void:
	await _preparar_critical([_num(0, 7), _num(0, 1), _num(2, 2)], 3)
	var quadro := func(j: int) -> Control:
		return tela.placas._todos[j]
	tela.regras.vida[1] = 0
	tela.avisos.eventos = [["vermelha", 0, 10, 10, 7]]
	tela.atualizar()
	_conferir(quadro.call(1).modulate.a == 1.0, "o quadro de quem morre espera o dado parar")
	tela.avisos.eventos = []
	tela.atualizar()
	await _esperar(0.2)
	_conferir(quadro.call(1).modulate.a < 0.5, "depois, ele se apaga")
	var acendeu := false
	for i in 3:
		tela.avisos.eventos = [["vermelha", 2, 10, 10, 7]]
		tela.atualizar()
		acendeu = acendeu or quadro.call(1).modulate.a > 0.5
		await _quadros()
		acendeu = acendeu or quadro.call(1).modulate.a > 0.5
	_conferir(not acendeu, "e não volta a acender quando outro dado rola")
	_conferir(quadro.call(2).modulate.a == 1.0, "os outros quadros continuam acesos")
	tela.avisos.eventos = []
	tela.nova_partida(3, "critical")
	await _quadros()
	_conferir(quadro.call(1).modulate.a == 1.0, "na partida seguinte, todos começam acesos")


func _testar_nomes() -> void:
	var de_gente := 0
	for i in 300:
		var robos: Array = Visao.sortear_robos([1, 0, 0, 1, 0, 0, 0, 0], ["Ana", "", "", "Bia", "", "", "", ""], ["Rui", "ana", ""])
		var baixos := robos.map(func(n): return n.to_lower())
		if baixos.any(func(n): return n == "" or baixos.count(n) > 1):
			_conferir(false, "nomes vazios ou repetidos: %s" % [robos])
		if baixos.slice(1, 3).has("ana") or baixos.has("rui"):
			de_gente += 1
	_conferir(de_gente > 100 and de_gente < 300, "alguns computadores usam o nome de uma pessoa: %d" % de_gente)
	var nomes: Array = Visao.nomes([1, 0, 0], 0, [], [], ["Rui", "Ana", "Pixel"])
	_conferir(nomes.slice(1) == ["[BOT] Ana", "[BOT] Pixel"], "e sempre com [BOT] na frente: %s" % [nomes])


## Sobrevivência: quadros, placar, prêmio, chegadas e fim.
func _testar_menos() -> void:
	tela.pausa = 30.0
	var quatro := Carta.new(4, Carta.Tipo.MENOS_QUATRO)
	for caso in [[5, 1, 0.0], [3, 7, 1.0]]:  # quantas você tem, com quantas fica, e quanto as novas esperam
		tela.nova_partida(1, "arena")
		await _quadros()
		tela.partida += 1  # a partida sorteada não continua
		var regras = tela.regras
		regras.falta_rolar = false
		regras.maos[0] = _vinte_cartas().slice(0, caso[0])
		regras.maos[1] = [quatro, _num(1, 2), _num(2, 3)]
		regras.vez = 1
		tela.atualizar()
		await _quadros()
		_conferir(regras.jogar(quatro, 2), "a Bia joga o -4")
		var perdeu: int = tela.avisos.perdidas(0)
		_conferir(perdeu == mini(caso[0], 4) and tela.avisos.tempo_das_perdidas(0) >= caso[2], "a tela sabe quantas cartas você perdeu")
		tela.atualizar()
		await _quadros()
		_conferir(tela.mao.get_child_count() == caso[1] and regras.vez == 1, "a sua mão fica com %d, e você perde a vez" % caso[1])
		_conferir(tela.avisos.cena > tela.avisos.chegada + 1.0, "a próxima jogada espera as cartas saírem")
		_conferir(tela.historico.any(func(l): return l.contains("perdeu %d cartas e a vez" % perdeu)), "o histórico conta: %s" % [tela.historico])
	# O seu -4: escolhe só a cor, sem perguntar o alvo, mesmo com mana.
	tela.nova_partida(3, "arena")
	await _quadros()
	tela.partida += 1
	tela.regras.falta_rolar = false
	tela.regras.vez = 0
	tela.regras.energia[0] = 40
	tela.regras.escudo = [0, 20, 20, 20]
	tela.regras.maos[0] = [quatro, _num(1, 2), _num(2, 3)]
	tela.regras.maos[1].resize(6)
	tela.livre_em = 0
	tela.atualizar()
	await _quadros()
	tela._clicar_carta(quatro)
	_conferir(tela.camada != null, "o -4 pergunta a cor")
	tela.janelas._jogar_coringa(quatro, 2)
	await _quadros()
	_conferir(tela.regras.topo() == quatro and tela.camada == null and tela.regras.maos[1].size() == 2 and tela.regras.vez == 2, "e acerta o próximo, sem perguntar o alvo")
	tela.abrir_menu()


func _testar_ondas() -> void:
	tela.pausa = 30.0
	tela.nova_partida(0, "sobrevivencia")
	await _quadros()
	var regras = tela.regras
	_conferir(tela.nesta_linha() == [1] and tela.placas.em_lista() and tela.placas.linha.get_child_count() == 2 and regras.nomes[1] == "Bot 1", "a partida começa com um bot, sem nome: " + regras.nomes[1])
	_conferir(tela.placar.visible and tela.placar.text.contains("1"), "o placar mostra a onda")
	tela.partida += 1  # a partida sorteada não continua
	# Você derruba o bot: os dois dados rolam depois do KO, e as suas barras esperam por eles.
	regras.falta_rolar = false
	regras.maos = [[_num(0, 7), _num(0, 1), _num(1, 2)], [_num(3, 1), _num(3, 2)]]  # sem Block nem Reverse
	regras.descarte = [_num(0, 5)]
	regras.cor_ativa = 0
	regras.vez = 0
	regras.vida = [10, 5]
	regras.energia = [40, 10]
	regras.dado_fixo = 10
	tela.avisos.eventos = []
	tela.atualizar()
	var nome_antes: String = regras.nomes[1]
	regras.jogar(regras.maos[0][0], -1, 1)
	_conferir(regras.derrotados == 1 and regras.vida[0] == 20 and regras.escudo[0] == 10, "o prêmio dá vida e escudo")
	tela.atualizar()
	_conferir(tela.avisos.espera_do_premio() > tela.avisos.espera_dos_dados() + 1.0, "os dados do prêmio vêm depois do KO")
	_conferir(tela.nesta_linha() == [1], "o quadro de quem caiu fica até o KO")
	_conferir(tela.historico_mostrado < tela.historico.size(), "o histórico não conta o prêmio antes dos dados")
	var dado_para: float = tela.avisos.espera_do_dado()
	tela.avisos.mostrar_eventos()
	_conferir(tela.avisos.cena > tela.avisos.espera_do_premio(), "a próxima jogada espera o prêmio")
	# A mana da carta desce assim que ela sai da mão; a vida e o escudo, só com os dados do prêmio.
	var andar: Tween = tela.barras_voce.movimento
	andar.custom_step(tela.Ritmo.BARRA)
	var barras: Array = tela.barras_voce.valores
	_conferir(dado_para > tela.Ritmo.BARRA and is_equal_approx(barras[1], 0.5), "a mana desce antes de o dado parar: %s" % [barras])
	andar.custom_step(dado_para)
	_conferir(is_equal_approx(barras[1], 0.5) and is_equal_approx(barras[0], 0.25) and barras[2] == 0.0, "os dados do prêmio não parecem gastar mana: %s" % [barras])
	andar.custom_step(10.0)
	_conferir(is_equal_approx(barras[0], 0.5) and is_equal_approx(barras[2], 0.25), "depois deles, a vida e o escudo sobem: %s" % [barras])
	await get_tree().process_frame
	var faixas: Array = tela.efeitos.avisos.filter(func(a): return is_instance_valid(a) and a.dado > 0)
	_conferir(faixas.size() == 3, "três dados: o ataque, a vida e o escudo (%d)" % faixas.size())
	tela.avisos.eventos = []
	tela.atualizar()
	await _quadros()
	_conferir(tela.nesta_linha().is_empty() and tela.placar.text.contains("10"), "depois o bot sai da mesa, e o placar conta as jogadas: " + tela.placar.text)
	regras.quedas = [-20]
	regras._ver_onda()
	_conferir(tela.nesta_linha() == [1] and nome_antes == "Bot 1" and regras.nomes[1] == "Bot 2", "outro bot chega no lugar, com outro número")
	_conferir(tela.avisos.eventos.any(func(e): return e[0] == "ONDA"), "a onda nova tem aviso")
	tela.atualizar()
	tela.avisos.mostrar_eventos()
	tela.efeitos.limpar()
	# Muitos bots, com nomes largos: nada cobre nada, e todos podem ser alvo.
	for total in [8, 9, 12, 16]:
		while regras.maos.size() <= total:
			regras._chegar_bot(15)
		regras.nomes = range(total + 1).map(func(_i): return "WWWWWWWWWWWW")
		tela.avisos.eventos = []
		for codigo in tela.Idiomas.lista:
			TranslationServer.set_locale(codigo)
			tela.atualizar()
			await _quadros()
			await _esperar(0.4)  # os quadros deslizam
			var quadros: Array = tela.placas.linha.get_children()
			_conferir_quadros(quadros + [tela.placas.botao], "%d bots em %s" % [total, codigo])
			_conferir_quadros(tela.placas._todos.values(), "%d bots na lista em %s" % [total, codigo])
			_conferir(tela.placas._todos.size() == total + 1, "a lista inteira tem todos os %d, e você" % total)
			tela.placas.abrir(true)
			for j in range(1, total + 1):
				_conferir(tela.placas._todos[j].get_global_rect().has_point(tela._assento(j)), "%d bots: com a lista aberta, os avisos apontam para o certo" % total)
			tela.placas.abrir(false)
			tela.atualizar()
			await _quadros()
			quadros = tela.placas.linha.get_children()
			for no in [tela.info, tela.emblema, tela.contagem]:
				_conferir(not tela.placar.get_global_rect().intersects(no.get_global_rect()), "o placar não cobre nada em %s" % codigo)
			_conferir(tela.placar.get_global_rect().end.x <= 1280 and quadros.all(func(q): return not q.get_global_rect().intersects(tela.placar.get_global_rect())), "o placar cabe em %s: %s" % [codigo, tela.placar.get_global_rect()])
			regras.energia[0] = 40
			regras.falta_rolar = false
			regras.vez = 0
			tela.livre_em = 0
			tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
			await _conferir_janela("%d alvos em %s" % [total, codigo])
			tela.voltar()
	TranslationServer.set_locale("pt")
	# O fim: ninguém vence, e a janela diz até onde deu.
	regras.onda = 4
	regras.derrotados = 9
	regras.vida[0] = 0
	regras.vencedor = 1
	tela.janelas.abrir_fim()
	await _quadros()
	var textos: Array = tela.camada.find_children("*", "Label", true, false).map(func(l): return l.text)
	_conferir(textos.any(func(t): return t.contains("onda 4")) and textos.any(func(t): return t.contains("9 bots")), "o fim mostra a onda e os bots: %s" % [textos])
	tela.janelas.fechar_camada()
	tela.automatico = true
	tela.pausa = 0.03
	tela.nova_partida(0, "sobrevivencia")
	tela.regras.vida[0] = 15
	while tela.camada == null:
		await get_tree().process_frame
	_conferir(tela.regras.vencedor > 0 and not tela.regras.vivo(0), "uma partida inteira termina quando você cai")
	tela.automatico = false


## Nenhum cobre o outro nem sai da tela, e o que está dentro cabe.
func _conferir_quadros(nos: Array, nome: String) -> void:
	for i in nos.size():
		var lugar: Rect2 = nos[i].get_global_rect()
		_conferir(Rect2(Vector2.ZERO, tela.size).encloses(lugar), "%s: cabe na tela: %s" % [nome, lugar])
		_conferir(nos[i].get_combined_minimum_size().y <= nos[i].size.y + 0.5 and nos[i].get_combined_minimum_size().x <= nos[i].size.x + 0.5, "%s: o conteúdo cabe: %s em %s" % [nome, nos[i].get_combined_minimum_size(), nos[i].size])
		_conferir(nos.slice(i + 1).all(func(n): return not n.get_global_rect().intersects(lugar)), "%s: um não cobre o outro: %s" % [nome, lugar])


## Um adversário fica em cima; vários, na lista da direita, com quem jogou, quem joga e o próximo.
func _testar_lista() -> void:
	for modo in ["classico", "critical"]:
		tela.pausa = 30.0
		tela.nova_partida(1, modo)
		tela.partida += 1
		await _quadros()
		_conferir(not tela.placas.em_lista() and tela.placas.a_vista == [1] and not tela.placas.botao.visible, modo + ": um adversário, sem lista")
		_conferir(absf(tela._assento(1).x - 640) < 1 and tela._assento(1).y < 80, modo + ": ele fica em cima, no meio")
		_conferir_quadros(tela.placas.linha.get_children() + [tela.botao_menu, tela.placa_voce], modo + ": um adversário")
		tela.nova_partida(5, modo)
		tela.partida += 1
		var r = tela.regras
		r.falta_rolar = false
		r.vez = 0
		tela.atualizar()
		await _quadros()
		_conferir(tela.placas.a_vista == [5, 0, 1], modo + ": no começo, o de trás, você e o próximo: %s" % [tela.placas.a_vista])
		r.vez = 1
		tela.atualizar()
		_conferir(tela.placas.a_vista == [0, 1, 2], modo + ": a lista anda com a vez: %s" % [tela.placas.a_vista])
		r.vez = 3
		tela.atualizar()
		_conferir(tela.placas.a_vista == [1, 3, 4], modo + ": o último é quem jogou, mesmo se alguém perdeu a vez: %s" % [tela.placas.a_vista])
		r.sentido = -1
		tela.atualizar()
		_conferir(tela.placas.a_vista == [1, 3, 2], modo + ": o próximo segue o sentido: %s" % [tela.placas.a_vista])
		tela.avisos.eventos = [["+2", 5, 2]]
		tela.atualizar()
		await _esperar(0.4)
		_conferir(tela.placas.a_vista == [1, 3, 2, 5], modo + ": quem foi atingido aparece também: %s" % [tela.placas.a_vista])
		_conferir_quadros(tela.placas.linha.get_children() + [tela.placas.botao, tela.botao_menu, tela.info, tela.emblema], modo + ": a lista")
		_conferir(tela.mao.get_children().all(func(c): return not c.get_global_rect().intersects(tela.placas.linha.get_child(3).get_global_rect())), modo + ": e não cobre a mão")
		tela.avisos.eventos = []
		tela.atualizar()
		await _quadros()
		# Segurar mostra enquanto segura; um toque curto deixa aberta até outro toque.
		for no in [tela.placas.botao, tela.placas.toque]:
			var meio: Vector2 = no.get_global_rect().get_center()
			_apertar_em(meio, true)
			_conferir(tela.placas.painel.visible and tela.placas._todos.size() == 6, modo + ": apertar mostra todos")
			tela.atualizar()
			_conferir(tela.placas.painel.visible, modo + ": e continua quando a mesa muda")
			await _esperar(0.35)
			_apertar_em(meio, false)
			_conferir(not tela.placas.painel.visible, modo + ": soltar esconde")
			_apertar_em(meio, true)
			_apertar_em(meio, false)
			_conferir(tela.placas.painel.visible, modo + ": um toque curto deixa aberta")
			await _quadros()
			_apertar_em(tela.placas.painel.get_global_rect().get_center(), true)
			_apertar_em(tela.placas.painel.get_global_rect().get_center(), false)
			_conferir(not tela.placas.painel.visible, modo + ": outro toque fecha")
		tela.placas.abrir(true)
		tela.voltar()
		_conferir(not tela.placas.aberta and tela.camada == null, modo + ": o botão Voltar fecha a lista antes de perguntar")
	tela.abrir_menu()


func _apertar_em(lugar: Vector2, aperta: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = aperta
	evento.position = lugar
	evento.global_position = lugar
	get_viewport().push_input(evento, true)


## Todos rolam um D20, ninguém joga antes, e os quadros se arrumam na ordem das vezes.
func _testar_ordem() -> void:
	tela.sortear_ordem = true
	for modo in ["classico", "critical", "sobrevivencia"]:
		tela.pausa = 30.0
		tela.nova_partida(3 if modo != "sobrevivencia" else 0, modo)
		tela.partida += 1  # não segue sozinha
		var r = tela.regras
		var total: int = r.ordem.size()
		_conferir(r.falta_ordem and not tela.minha_vez() and tela.aviso.text == tela.Idiomas.texto("ROLANDO_ORDEM"), modo + ": ninguém joga enquanto os dados rolam")
		_conferir(tela.efeitos.get_children().filter(func(n): return n is Dadinho and not n.is_queued_for_deletion()).size() == total, modo + ": um dado para cada jogador")
		_conferir(tela.nesta_linha() == range(1, total), modo + ": os quadros ainda não contam o resultado")
		_conferir(tela.avisos.cena > 2.5, modo + ": dá tempo de ler")
		_conferir(not tela.historico.any(func(l): return l.contains("ordem")), modo + ": o histórico também espera")
		r.ordem = [total - 1, 0] + range(1, total - 1)
		if total == 2:
			r.ordem = [1, 0]
		r.vez = r.ordem[0]
		r.comecar()
		tela.seguir()
		tela.partida += 1
		_conferir(tela.nesta_linha() == range(1, total), modo + ": depois de você, na ordem das vezes")
		_conferir(tela.historico.filter(func(l): return l.contains("ordem")).size() == total, modo + ": o histórico conta a posição de todos")
		r.ordem = [0] + range(total - 1, 0, -1)
		tela.atualizar()
		_conferir(tela.nesta_linha() == range(total - 1, 0, -1), modo + ": o quadro da esquerda é o próximo")
	tela.pausa = 0.02
	tela.nova_partida(3, "critical")
	while tela.regras.falta_ordem:
		await get_tree().process_frame
	_conferir(tela.regras.vez == tela.regras.ordem[0], "a partida segue com quem tirou mais")
	tela.sortear_ordem = false
	tela.iniciar_tutorial("mana")
	_conferir(tela.regras.ordem.is_empty() and not tela.regras.falta_ordem, "no tutorial, não há dado da ordem")
	tela.abrir_menu()


func _testar_partida_inteira() -> void:
	tela.automatico = true
	tela.pausa = 0.03
	for modo in ["classico", "critical"]:
		tela.nova_partida(3, modo)
		while tela.camada == null:
			await get_tree().process_frame
		_conferir(tela.regras.vencedor >= 0 or not tela.regras.vivo(0), "a partida %s termina e abre a janela final" % modo)


# --- Modo Critical ---

func _preparar_critical(cartas: Array, adversarios := 1) -> void:
	tela.pausa = 30.0
	tela.nova_partida(adversarios, "critical")
	_nomes_fixos()
	tela.regras.falta_rolar = false
	tela.comprando = false
	tela.regras.maos[0] = cartas
	tela.regras.descarte = [_num(0, 5)]
	tela.regras.cor_ativa = 0
	tela.regras.dado_fixo = 10  # sem Sucesso nem Falha
	for j in adversarios + 1:
		tela.regras.energia[j] = 25
	for j in range(1, adversarios + 1):
		tela.regras.maos[j] = [_num(3, 1), _num(3, 2), _num(3, 3)]
	tela.atualizar()
	await _quadros()


func _botoes() -> Array:
	return tela.camada.find_children("*", "Button", true, false) if tela.camada != null else []


## Aperta um botão da janela, depois do descanso contra toque duplo.
func _apertar(qual: int) -> void:
	tela.livre_em = 0
	_clicar(_botoes()[qual].get_global_rect().get_center())
	await _quadros()


func _testar_efeitos_critical() -> void:
	var ataque := _num(0, 7)
	await _preparar_critical([ataque, _num(0, 1), _num(2, 2)], 3)
	_conferir(tela.barras_voce.is_visible_in_tree(), "o Critical mostra as barras")
	_clicar(_meio(ataque))
	await _quadros()
	_conferir(_botoes().size() == 5 and tela.barras_voce.gasto > 0, "a vermelha oferece 3 alvos, sem efeito e voltar")
	tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_conferir(tela.camada == null and tela.regras.maos[0].size() == 3 and tela.barras_voce.gasto == 0, "Voltar desiste da carta")
	await _quadros()
	_clicar(_meio(ataque))
	await _quadros()
	await _apertar(1)
	_conferir(tela.camada == null and tela.regras.vida[2] < 40 and tela.regras.energia[0] == 5, "o clique ataca o alvo escolhido")
	_conferir(tela.efeitos.avisos.size() == 1 and tela.efeitos.avisos[0].dado > 0, "o D20 aparece na tela")
	await _preparar_critical([ataque, _num(0, 1), _num(2, 2)])
	_clicar(_meio(ataque))
	await _quadros()
	await _apertar(1)
	_conferir(tela.regras.topo() == ataque and tela.regras.vida[1] == 40 and tela.regras.energia[0] == 25, "dá para jogar sem efeito")
	await _preparar_critical([ataque, _num(0, 1), _num(2, 2)])
	tela.regras.energia[0] = 5
	_clicar(_meio(ataque))
	await _quadros()
	_conferir(tela.camada == null and tela.regras.topo() == ataque, "sem energia, a carta é jogada direto")
	var quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
	await _preparar_critical([quatro, _num(0, 1), _num(2, 2)])
	_clicar(_meio(quatro))
	await _quadros()
	await _apertar(1)
	tela.descansar()  # não depende da velocidade do aparelho
	_clicar(_botoes()[0].get_global_rect().get_center())
	await _quadros()
	_conferir(tela.regras.maos[0].size() == 3 and _botoes().size() == 3, "toque duplo na cor não escolhe o alvo")
	await _apertar(0)
	_conferir(tela.camada != null and tela.regras.maos[0].size() == 3 and _botoes().size() == 3, "o +4 pergunta quem compra")
	await _apertar(1)
	_conferir(tela.regras.maos[0].size() == 6 and tela.regras.maos[1].size() == 3 and tela.regras.cor_ativa == 1, "você compra 4 no lugar do próximo")
	var dois := Carta.new(0, Carta.Tipo.MAIS_DOIS)
	await _preparar_critical([dois, _num(0, 1), _num(2, 2)])
	tela.regras.acumulado = 2
	tela.atualizar()
	await _quadros()
	_clicar(_meio(dois))
	await _quadros()
	await _apertar(0)
	_conferir(tela.regras.maos[0].size() == 6 and tela.regras.vez == 0 and tela.regras.acumulado == 0, "+2 com energia leva a pilha e continua na vez")


## O brilho azul marca só o que serve agora, tem efeito opcional e cabe na energia.
func _testar_brilho() -> void:
	var cartas := [_num(0, 7), _num(1, 5), _num(1, 2), _num(2, 2), _num(2, 5), Carta.new(0, Carta.Tipo.BLOQUEIO), Carta.new(0, Carta.Tipo.MAIS_DOIS), Carta.new(4, Carta.Tipo.CORINGA)]
	var acesas := func() -> Array:
		var lista: Array = tela.mao.visuais.filter(func(v): return v.com_efeito).map(func(v): return cartas.find(v.carta))
		lista.sort()
		return lista
	var fracas := func() -> Array:
		var lista: Array = tela.mao.visuais.filter(func(v): return v.so_mana).map(func(v): return cartas.find(v.carta))
		lista.sort()
		return lista
	await _preparar_critical(cartas)
	_conferir(acesas.call() == [0, 4, 6, 7], "brilham as que servem e têm efeito: %s" % [acesas.call()])
	_conferir(fracas.call() == [3], "a que só não combina com a mesa tem o brilho apagado: %s" % [fracas.call()])
	var fraca: Control = tela.mao.visuais.filter(func(v): return v.so_mana)[0]
	_conferir(fraca.sombra > 0.5 and not fraca.destaque and fraca.focus_mode == Control.FOCUS_NONE, "ela continua escura e não pode ser jogada")
	_conferir(fraca.get_child(0).modulate.a < 1.0 and fraca.get_child(0).get_child(0).material == null, "o brilho dela é fraco e parado")
	var quantas: int = tela.regras.maos[0].size()
	tela._clicar_carta(fraca.carta)
	_conferir(tela.camada == null and tela.regras.maos[0].size() == quantas, "clicar nela não joga")
	tela.regras.energia[0] = tela.Numeros.CUSTO_ACAO - 1
	tela.atualizar()
	_conferir(acesas.call().is_empty() and fracas.call().is_empty(), "sem energia, nenhuma brilha")
	tela.regras.energia[0] = tela.Numeros.CUSTO_ACAO
	tela.atualizar()
	_conferir(acesas.call() == [6], "com pouca energia, só o +2 brilha")
	tela.regras.energia[0] = tela.Numeros.CUSTO_ACAO * 2
	tela.regras.acumulado = 4
	tela.atualizar()
	_conferir(acesas.call().is_empty(), "na pilha, o +2 só brilha com energia para o custo maior")
	tela.regras.energia[0] = tela.Numeros.CUSTO_ACAO * 3
	tela.atualizar()
	_conferir(acesas.call() == [6], "com energia para a pilha, o +2 brilha")
	tela.regras.acumulado = 0
	tela.regras.vez = 1
	tela.atualizar()
	_conferir(acesas.call().is_empty() and fracas.call().is_empty(), "fora da sua vez, nenhuma brilha")
	await _preparar(cartas)
	_conferir(acesas.call().is_empty() and fracas.call().is_empty(), "no Clássico não há brilho")
	await _testar_reserva_do_brilho()


func _cristais_no_ar() -> int:
	return tela.efeitos.get_children().filter(func(n): return n is Cristal).size()


## Primeiro os cristais voam até a carta, depois ela vai para a mesa. Os do dado voam até a barra.
func _testar_voo() -> void:
	var ataque := _num(0, 7)
	await _preparar_critical([ataque, _num(1, 1), _num(2, 2)], 3)
	tela.pausa = 30.0
	tela.regras.energia[0] = 40
	tela.regras.dado_fixo = 10
	tela.atualizar()
	await _esperar(1.5)  # a mão ainda está chegando do monte
	tela.janelas._jogar_com_efeito(ataque, -1, 2, false)
	await _quadros()
	_conferir(_cristais_no_ar() == 4, "um efeito de 20 solta 4 cristais: %d" % _cristais_no_ar())
	_conferir(is_equal_approx(tela.avisos.chegada, tela.Ritmo.voo(4) + tela.Ritmo.JOGAR), "a carta espera os cristais")
	var topo: Control = tela.mesa.get_child(-1)
	var saida := topo.position
	var mesa: Vector2 = tela._centro() - topo.size / 2
	_conferir(topo.carta == ataque and saida.y > mesa.y + 100, "a carta ainda está na mão: %s %s %s" % [topo.carta.nome(), saida, mesa])
	_conferir(tela.carta_em.get_center().is_equal_approx(saida + topo.size / 2), "os cristais vão até ela")
	await _esperar(tela.Ritmo.voo(4) * 0.7)
	_conferir(topo.position == saida, "ela não sai antes de eles chegarem")
	await _esperar(tela.Ritmo.voo(4) * 0.3 + tela.Ritmo.JOGAR + 0.3)
	_conferir(topo.position.is_equal_approx(mesa) and _cristais_no_ar() == 0, "depois ela vai para a mesa")
	var azul := _num(1, 7)
	await _preparar_critical([azul, _num(0, 1), _num(2, 2)], 3)
	tela.regras.cor_ativa = 1
	tela.regras.energia[0] = 12
	tela.regras.dado_fixo = 10
	tela.atualizar()
	tela.regras.jogar(azul)
	tela.atualizar()
	_conferir(tela.avisos.preparo == 0.0 and _cristais_no_ar() == 3, "de 12 para 29, 3 cristais se completam: %d" % _cristais_no_ar())
	tela.abrir_menu()


## Na Falha, os cristais com mana estouram quando o dado para. Gastar ou levar dano não estoura nada.
func _testar_estouro() -> void:
	var estouros := func() -> Array: return tela.efeitos.get_children().filter(func(n): return n is Estouro)
	for caso in [[23, 5, 0], [40, 8, 0], [52, 8, 3], [0, 0, 0]]:
		var azul := _num(1, 7)
		await _preparar_critical([azul, _num(0, 1), _num(2, 2)], 3)
		tela.pausa = 30.0
		tela.regras.cor_ativa = 1
		tela.regras.energia[0] = caso[0]
		tela.regras.dado_fixo = 1
		tela.atualizar()
		tela.regras.jogar(azul)
		tela.atualizar()
		var lista: Array = estouros.call()
		_conferir(lista.size() == caso[1] and lista.filter(func(e): return e.cor == Desenho.ROXO).size() == caso[2], "com %d de mana, estouram %d cristais: %d" % [caso[0], caso[1], lista.size()])
		_conferir(lista.all(func(e): return e.espera >= tela.avisos.espera_do_dado()), "eles esperam o dado parar")
		if caso[0] == 23:
			_conferir(is_equal_approx(tela.barras_voce.valores[1], 23 / 40.0), "a mana ainda está lá")
			await _esperar(tela.avisos.espera_do_dado() + 1.6)
			_conferir(tela.barras_voce.valores[1] == 0.0 and estouros.call().is_empty(), "depois, a barra fica vazia")
	for caso in [[30, 6, 0], [52, 3, 3]]:  # o 1 do começo da vez; com roxa, só ela se perde
		await _preparar_critical([_num(1, 7), _num(0, 1)], 3)
		tela.regras.energia[0] = caso[0]
		tela.atualizar()
		tela.regras.falta_rolar = true
		tela.regras.dado_da_vez = 1
		tela.regras.rolar_vez()
		tela.atualizar()
		var lista: Array = estouros.call()
		_conferir(lista.size() == caso[1] and lista.filter(func(e): return e.cor == Desenho.ROXO).size() == caso[2], "no dado da vez, com %d de mana, estouram %d: %d" % [caso[0], caso[1], lista.size()])
	var ataque := _num(0, 7)
	await _preparar_critical([ataque, _num(1, 1), _num(2, 2)], 3)
	tela.regras.energia[0] = 40
	tela.regras.dado_fixo = 1
	tela.atualizar()
	tela.regras.jogar(ataque, -1, 2)
	tela.atualizar()
	_conferir(estouros.call().is_empty(), "a Falha da vermelha não estoura a mana")
	tela.abrir_menu()


## A mana aparece em 8 cristais de 5, e o último enche só até onde ela chega.
func _testar_cristais() -> void:
	_conferir(Barras.CRISTAIS == 8 and tela.Numeros.CUSTO == 4 * tela.Numeros.CRISTAL, "são 8 cristais, e um efeito gasta 4")
	var lugar := Rect2(10, 5, 20, 12)
	_conferir(Barras.pedaco(lugar, 0.0, 1.0).size() == 6, "um cristal inteiro tem 6 pontos")
	for partes in [[0.0, 0.25], [0.0, 1.0], [0.4, 0.6], [0.2, 0.9], [0.9, 1.0], [0.0, 0.04]]:
		var pontos: PackedVector2Array = Barras.pedaco(lugar, partes[0], partes[1])
		_conferir(not Geometry2D.triangulate_polygon(pontos).is_empty(), "o pedaço %s pode ser pintado" % [partes])
		_conferir(Array(pontos).all(func(p): return p.x >= 10 + 20 * partes[0] - 0.01 and p.x <= 10 + 20 * partes[1] + 0.01 and p.y >= 4.99 and p.y <= 17.01), "o pedaço %s para no lugar certo" % [partes])


## Os efeitos das cartas aparecem nos quadros, e somem sozinhos.
func _testar_magias() -> void:
	var ataque := _num(0, 7)
	await _preparar_critical([ataque, _num(0, 1), _num(2, 2)], 3)
	_conferir(tela.magias._quadro(0) == tela.placa_voce.get_rect() and tela.magias._quadro(1) == tela.placas.lugar_de(1), "cada efeito fica no quadro do jogador")
	# Quem ataca: o da vez; com Reverse, quem respondeu; na Falha, ninguém.
	tela.avisos.quem_agiu = 2
	tela.avisos.eventos = [["dano", 1, 7, 10]]
	_conferir(tela.avisos.atacante_de(1) == 2 and tela.avisos.tempo_do_golpe(1) == tela.Ritmo.GOLPE and tela.avisos.tempo_do_golpe(0) == 0.0, "o golpe sai de quem jogou")
	tela.avisos.eventos = [["REVERSE", 1, 1, {}], ["dano", 2, 7, 10]]
	_conferir(tela.avisos.atacante_de(2) == 1, "com Reverse, o golpe volta de quem respondeu")
	tela.avisos.eventos = [["dano", 2, 7, 1]]
	_conferir(tela.avisos.atacante_de(2) == -1 and tela.avisos.tempo_do_golpe(2) == 0.0, "na Falha, não há golpe")
	tela.avisos.eventos = []
	for numero in [[20, 1], [10, 1], [1, 0]]:
		await _preparar_critical([ataque, _num(0, 1), _num(2, 2)], 3)
		tela.regras.dado_fixo = numero[0]
		tela.pausa = 30.0
		tela.janelas._jogar_com_efeito(ataque, -1, 1, false)
		await _quadros()
		_conferir(tela.magias.get_child_count() == numero[1], "com %d no dado, há %d golpe" % numero)
	tela.magias.limpar()
	for jogador in 4:
		tela.magias.atacar(jogador, (jogador + 1) % 4, Color.RED, 0.0)
		tela.magias.proteger(jogador, Color.YELLOW, 0.0)
		tela.magias.iluminar(jogador, Color.GREEN, 0.0, 1.5)
	await _esperar(0.3)
	_conferir(tela.magias.get_child_count() >= 16, "os efeitos aparecem")
	await _esperar(3.2)
	_conferir(tela.magias.get_child_count() == 0, "os efeitos somem da tela depois")
	tela.magias.atacar(0, 1, Color.RED, 0.1)  # sair no meio de um golpe não dá erro
	tela.abrir_menu()
	await _esperar(0.7)
	_conferir(tela.magias.get_child_count() == 0, "no menu, não sobra nenhum")


## Uma jogada pode gastar e ganhar mana de uma vez, e a barra mostra as duas coisas.
func _testar_gasto() -> void:
	var barras := Barras.new()
	tela.add_child(barras)
	for caso in [[[1.0, 0.5, 0.0, 0.0], [1.0, 0.5, 0.0, 0.0], 10, [0.25, 0.0], 0, 2], [[1.0, 1.0, 0.0, 0.3], [1.0, 0.8, 0.0, 0.0], 20, [0.8, 0.0], 3, 0]]:
		var voos: Array = barras.mostrar(caso[1], caso[0], {"dado": 2.0, "gasto": caso[2], "voam": true})
		_conferir(voos.filter(func(v): return v.faz == "sai").size() == caso[2] / 5 and voos.filter(func(v): return v.faz == "sai" and v.roxo).size() == caso[4], "voa um cristal para cada 5 de mana: %s" % [voos])
		_conferir(voos.filter(func(v): return v.faz == "chega").size() == caso[5] and voos.all(func(v): return v.faz == "sai" or v.espera >= 2.0), "cada cristal que se completa vem do dado: %s" % [voos])
		barras.movimento.custom_step(tela.Ritmo.BARRA)
		_conferir(is_equal_approx(barras.valores[1], caso[3][0]) and is_equal_approx(barras.valores[3], caso[3][1]), "a mana gasta desce primeiro, e a roxa antes da azul: %s" % [barras.valores])
		barras.movimento.custom_step(10.0)
		_conferir(barras.deslize == [0.0, 0.0], "os outros cristais andaram para trás")
		_conferir(is_equal_approx(barras.valores[1], caso[1][1]), "depois vem o que o dado deu: %s" % [barras.valores])
	barras.queue_free()


## Um erro em qualquer lugar do jogo chega a erros.gd, uma vez só. Nos testes, nada é enviado.
func _testar_erros() -> void:
	var erros: Node = load("res://scripts/erros.gd").new()
	_conferir(not tela.erros.ligado and tela.erros._ouvinte == null, "sem o jogo publicado, nenhum erro é enviado")
	_conferir(tela.erros.site.begins_with("http"), "sabe o endereço do servidor: " + tela.erros.site)
	erros.ligado = true
	erros._pedido = HTTPRequest.new()  # ocupado: a fila fica parada, e dá para olhar
	erros.ouvir()
	for i in 3:
		push_error("erro de teste, pode ignorar")
	push_warning("aviso de teste, pode ignorar")
	await _quadros()
	_conferir(erros._fila.size() == 1 and erros._fila[0].texto.begins_with("erro de teste") and erros._fila[0].tipo == "motor", "o erro repetido entra uma vez, e o aviso não entra")
	_conferir(erros._fila[0].keys() == ["tipo", "texto", "versao", "navegador", "placa", "tela"] and erros._fila[0].versao != "" and erros._fila[0].placa != "", "vai só o combinado: %s" % [erros._fila])
	for i in 20:
		erros.anotar("jogo", "erro %d" % i)
	_conferir(erros._fila.size() == erros.MAXIMO, "há um limite de erros por vez")
	OS.remove_logger(erros._ouvinte)
	erros._pedido.free()
	erros.free()


## Se a placa de vídeo não pinta a luz, o jogo percebe e usa a reserva.
func _testar_reserva_do_brilho() -> void:
	var Brilho: GDScript = load("res://scripts/brilho.gd")
	await Brilho.conferir(tela)
	_conferir(not Brilho.sem_luz, "a luz do brilho funciona nesta placa")
	var certa: Material = Brilho.tintas[Desenho.MANA]
	var quebrada := ShaderMaterial.new()
	quebrada.shader = Shader.new()
	quebrada.shader.code = "shader_type canvas_item; void fragment() { COLOR = vec4(0.0); }"
	Brilho.tintas[Desenho.MANA] = quebrada
	await Brilho.conferir(tela)
	_conferir(Brilho.sem_luz, "uma placa que não pinta a luz é percebida")
	for cor in [Desenho.MANA, Desenho.ROXO]:
		var brilho: Control = Brilho.new(cor)
		tela.add_child(brilho)
		await _quadros()
		_conferir(brilho.get_child(0).material == null and brilho.get_child(0).modulate.a < 1.0, "a reserva do brilho pulsa sem a luz")
		brilho.queue_free()
	Brilho.tintas[Desenho.MANA] = certa
	Brilho.sem_luz = false


## A vez começa com o dado da energia, e as cartas só acendem depois.
func _testar_dado_da_vez() -> void:
	await _preparar_critical([_num(0, 7), _num(0, 1), _num(2, 2)])
	tela.regras.energia[0] = 15
	tela.regras._comecar_vez()
	tela.pausa = 0.3
	tela.seguir()
	await _quadros()
	_conferir(not tela.minha_vez() and tela.aviso.text == tela.Idiomas.texto("ROLANDO_ENERGIA"), "a vez começa rolando a energia")
	_clicar(_meio(tela.mao.visuais[0].carta))
	_conferir(tela.regras.maos[0].size() == 3, "antes do dado, o clique não joga")
	while tela.regras.dado_da_vez == 0 and tela.regras.falta_rolar:
		await get_tree().process_frame
	_conferir(tela.regras.energia[0] == 15 and not tela.minha_vez(), "a energia espera o dado parar")
	while tela.regras.falta_rolar:
		await get_tree().process_frame
	await _quadros()
	_conferir(tela.regras.energia[0] == 25 and tela.minha_vez() and tela.mao.visuais.any(func(v): return v.com_efeito), "depois do dado, dá para jogar com efeito")
	_clicar(_meio(tela.regras.maos[0][1]))
	await _quadros()
	_conferir(tela.camada != null, "e o clique vale")
	tela.voltar()
	await _preparar_critical([_num(0, 7), _num(0, 1), _num(2, 2)])
	tela.regras.energia[0] = 40
	tela.regras._comecar_vez()
	tela.seguir()
	await _quadros()
	_conferir(tela.minha_vez() and tela.aviso.text == tela.Idiomas.texto("SUA_VEZ") and tela.efeitos.avisos.is_empty(), "com a energia cheia, a vez começa direto e sem aviso")


## O dado mostra Sucesso ou Falha em cada idioma, e a barra só muda depois que ele para.
func _testar_sucesso_e_falha() -> void:
	for codigo in tela.Idiomas.lista:
		TranslationServer.set_locale(codigo)
		for numero in [20, 1]:
			var ataque := _num(0, 7)
			await _preparar_critical([ataque, _num(0, 1), _num(2, 2)], 3)
			tela.regras.dado_fixo = numero
			tela.janelas._jogar_com_efeito(ataque, -1, 2, false)
			await _quadros()
			var aviso = tela.efeitos.avisos[0]
			var palavra: String = tela.Idiomas.texto("DADO_SUCESSO" if numero == 20 else "DADO_FALHA")
			_conferir(numero == 20 or tela.barras_voce.valores[0] == 1.0, "a barra espera o dado")
			_conferir(aviso.dado == numero and aviso.texto == palavra, "%s: o dado mostra %s" % [codigo, palavra])
			_conferir(aviso.cor == tela.Desenho.CORES[0] and not aviso.mostrou, codigo + ": enquanto rola, nada conta o resultado")
			if codigo == "pt":
				await _esperar(tela.avisos.preparo + tela.Ritmo.JOGAR + tela.Ritmo.ENTRAR + tela.Ritmo.DADO + tela.Ritmo.VIRADA + 0.3)
				_conferir(aviso.mostrou and aviso.cor != tela.Desenho.CORES[0] and aviso.face == numero, "depois do número, o dado muda de cor")
			_conferir(Array(palavra.split("")).all(func(l): return tela.Desenho.TALHOS.has(l)), codigo + ": as letras do aviso existem")
			_conferir((tela.regras.vida[2] < 40) == (numero == 20) and (tela.regras.vida[0] < 40) == (numero == 1), codigo + ": atinge quem deve")
			if codigo == "pt" and numero == 1:
				await _esperar(tela.Ritmo.BARRA)
				_conferir(is_equal_approx(tela.barras_voce.valores[0], 0.8), "depois a barra desce: %s" % tela.barras_voce.valores[0])
	TranslationServer.set_locale("pt")


func _testar_respostas_critical() -> void:
	for resposta in [Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER, -1]:
		var carta := Carta.new(2, Carta.Tipo.BLOQUEIO if resposta < 0 else resposta)
		await _preparar_critical([carta, _num(0, 1), _num(2, 2)])
		var ataque := _num(0, 7)
		tela.regras.vez = 1
		tela.regras.maos[1].append(ataque)
		tela.regras.jogar(ataque, -1, 0)
		tela.seguir()
		await _quadros()
		_conferir(_botoes().size() == 2 and tela.regras.pendente.respondendo == 0, "o ataque abre a janela de resposta")
		_teclar(KEY_ESCAPE)
		await _quadros()
		_conferir(tela.camada != null, "o Esc não fecha a janela de resposta")
		if resposta < 0:
			tela.livre_em = 0
			tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await _quadros()
		else:
			await _apertar(0)
		_conferir(tela.camada == null and tela.regras.pendente.is_empty() and tela.regras.vez == 0, "depois da resposta, o jogo segue")
		_conferir((tela.regras.vida[0] < 40) == (resposta < 0) and (tela.regras.vida[1] < 40) == (resposta == Carta.Tipo.INVERTER), "a resposta certa acontece: %d" % resposta)


## Quem atacou vê com qual carta o adversário respondeu e o que aconteceu com o efeito.
func _testar_aviso_da_resposta() -> void:
	for codigo in ["pt", "en", "es"]:
		TranslationServer.set_locale(codigo)
		for tipo in [Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
			var ataque := _num(0, 7)
			var resposta := Carta.new(3, tipo)
			await _preparar_critical([ataque, _num(0, 1), _num(2, 2)])
			tela.regras.maos[1] = [resposta, _num(1, 1), _num(1, 2)]
			tela.regras.energia[1] = 40
			tela.janelas._jogar_com_efeito(ataque, -1, 1, false)
			await _quadros()
			_conferir(tela.regras.pendente.respondendo == 1, "o adversário pode responder")
			await _esperar(0.6)
			tela.regras.responder(resposta)
			tela.seguir()
			await _quadros()
			var aviso = tela.efeitos.avisos[0]
			_conferir(aviso.texto == ("BLOCK" if tipo == Carta.Tipo.BLOQUEIO else "REVERSE") and aviso.carta == ataque and aviso.resposta == resposta, codigo + ": o aviso mostra as duas cartas")
			_conferir(not (aviso.frase + aviso.fim).contains("{") and not (aviso.frase + aviso.fim).contains("REACAO"), codigo + ": a frase está completa: " + aviso.frase)
			_conferir(aviso._meia * 2 < tela.size.x - 40, codigo + ": o aviso cabe na tela")
			if codigo == "pt":
				_conferir(aviso.frase == "Bia usou %s no seu 7 vermelho" % resposta.nome(), "diz quem respondeu e a qual carta: " + aviso.frase)
				_conferir(aviso.fim == ("O efeito foi cancelado: nada acontece." if tipo == Carta.Tipo.BLOQUEIO else "O efeito volta para você."), "diz o que aconteceu com o efeito: " + aviso.fim)
			_conferir(tela.em_descanso() and tela.avisos.cena >= tela.Ritmo.REACAO, "a próxima jogada espera o aviso")
			if tipo == Carta.Tipo.INVERTER:
				_conferir(tela.efeitos.avisos.size() == 2 and tela.efeitos.avisos[1].espera >= aviso.espera + tela.Ritmo.REACAO, "o dado só rola depois do aviso")
				_conferir(is_equal_approx(tela.barras_voce.valores[0], 1.0), "a vida ainda não desceu")
			var dela: Control = tela.placas.linha.get_child(0).find_children("*", "Control", true, false).filter(func(n): return n is Barras)[0]
			_conferir(is_equal_approx(dela.valores[1], 0.75) and dela.deslize[0] > 0 and _cristais_no_ar() == 2, "a resposta é paga antes de sair da mão: %s" % [dela.valores])
			_conferir(is_equal_approx(aviso.espera, tela.Ritmo.voo(2) + tela.Ritmo.JOGAR), "o aviso vem quando a carta chega à mesa")
	TranslationServer.set_locale("pt")
	# O Block de quem atacou cancela o Reverse: o efeito volta para o primeiro alvo.
	var ataque := _num(0, 7)
	var bloqueio := Carta.new(1, Carta.Tipo.BLOQUEIO)
	var inverter := Carta.new(3, Carta.Tipo.INVERTER)
	await _preparar_critical([ataque, bloqueio, _num(2, 2), _num(2, 3)])
	tela.regras.maos[1] = [inverter, _num(1, 1), _num(1, 2)]
	tela.regras.energia = [40, 40]
	tela.janelas._jogar_com_efeito(ataque, -1, 1, false)
	tela.regras.responder(inverter)
	var calma: float = tela.pausa
	tela.pausa = 0.3
	tela.seguir()
	await _quadros()
	for i in 100:  # a janela espera o aviso da reação
		if tela.camada != null:
			break
		await get_tree().create_timer(0.05).timeout
	tela.pausa = calma
	_conferir(tela.camada != null, "quem atacou pode bloquear o Reverse")
	tela.livre_em = 0
	tela.janelas.responder(bloqueio)
	await _quadros()
	var ultimo = tela.efeitos.avisos[0]
	_conferir(ultimo.frase == "Você usou Bloqueio azul no Inverter amarelo de Bia" and ultimo.fim == "O efeito foi cancelado: nada acontece." and tela.regras.vida == [40, 40], "o Block no Reverse conta tudo: %s %s" % [ultimo.frase, ultimo.fim])
	# A última carta como resposta vence: o aviso aparece antes da janela final, e o efeito não acontece.
	var ultima := Carta.new(3, Carta.Tipo.INVERTER)
	ataque = _num(0, 7)
	await _preparar_critical([ataque, _num(0, 1), _num(2, 2)])
	tela.regras.maos[1] = [ultima]
	tela.regras.energia[1] = 40
	tela.janelas._jogar_com_efeito(ataque, -1, 1, false)
	tela.regras.responder(ultima)
	tela.seguir()
	await _quadros()
	_conferir(tela.regras.vencedor == 1 and tela.efeitos.avisos[0].fim == "O efeito foi cancelado: nada acontece." and tela.camada == null, "a última carta como resposta não promete um dano que não vem")


func _testar_fim_critical() -> void:
	for venceu in [true, false]:
		var ataque := _num(0, 7)
		await _preparar_critical([ataque, _num(0, 1), _num(2, 2)], 1 if venceu else 2)
		tela.pausa = 0.1
		tela.regras.vida[1 if venceu else 0] = 1
		if venceu:
			tela.janelas._jogar_com_efeito(ataque, -1, 1, false)
		else:
			tela.regras.vez = 1
			tela.regras.maos[1].append(ataque)
			tela.regras.jogar(ataque, -1, 0)
			tela.seguir()
		await _esperar(0.4)
		var textos: Array = tela.camada.find_children("*", "Label", true, false).map(func(l): return l.text) if tela.camada != null else []
		_conferir(textos.has("Você venceu!" if venceu else "Você saiu da partida"), "a janela final conta a eliminação: %s" % [textos])


## Em cada idioma, as janelas do Critical cabem na tela sem cobrir a mão.
func _testar_idiomas_critical() -> void:
	# 8 jogadores com os nomes mais largos: tudo cabe, e nada cobre nada.
	for total in [4, 5, 7]:
		await _preparar_critical(_vinte_cartas(), total)
		tela.regras.nomes = range(total + 1).map(func(_i): return "WWWWWWWWWWWW")
		tela.regras.energia[0] = 40
		tela.tela_cheia.jeito = "ensina"
		tela.atualizar()
		await _quadros()
		await _esperar(0.4)
		var paineis: Array = tela.placas.linha.get_children()
		_conferir(paineis.size() == 3, "com %d adversários, aparecem três" % total)
		_conferir_quadros(paineis + [tela.placas.botao, tela.info, tela.emblema, tela.botao_passar], "%d adversários" % total)
		_conferir_quadros(tela.placas._todos.values(), "%d adversários na lista" % total)
		for no in paineis + tela.mao.get_children() + [tela.info, tela.placa_voce, tela.tela_cheia]:
			_conferir(not no.get_global_rect().intersects(tela.botao_menu.get_global_rect()), "%d painéis: o Desistir não cobre nada" % total)
		_conferir(tela.placas.a_vista.filter(func(j): return j != 0).all(func(j): return tela.placas.quadro_de(j).get_rect().has_point(tela._assento(j))), "%d painéis: os avisos apontam para o painel certo" % total)
		for carta in [_num(0, 7), _num(2, 3)]:
			tela.regras.maos[0].append(carta)
			tela.janelas.oferecer_efeito(carta, 0)
			await _conferir_janela("%d alvos" % total)
			_conferir(_botoes().all(func(b): return b.size.x <= 260), "%d alvos: os botões cabem" % total)
			tela.voltar()
		tela.tela_cheia.jeito = ""
	for codigo in tela.Idiomas.lista:
		TranslationServer.set_locale(codigo)
		var cartas := _vinte_cartas()
		await _preparar_critical(cartas, 3)
		tela.regras.escudo = [20, 20, 20, 20]
		for tipo in [Carta.Tipo.NUMERO, Carta.Tipo.MAIS_DOIS, Carta.Tipo.CORINGA, Carta.Tipo.MAIS_QUATRO]:
			for carta in cartas:
				if carta.tipo == tipo and tela.regras.tem_efeito(carta):
					tela.janelas.oferecer_efeito(carta, 0)
					await _conferir_janela(codigo)
					tela.voltar()
		tela.janelas._abrir_quem_compra(cartas[-1], 0, 1)
		await _conferir_janela(codigo)
		tela.voltar()
		var ataque := Carta.new(4, Carta.Tipo.CORINGA)
		for carta in [_num(3, 7), ataque]:
			tela.regras.pendente = {"alvo": 0, "primeiro": 0, "carta": carta, "respondendo": 0, "devolvido": false}
			tela.janelas._abrir_resposta()
			await _conferir_janela(codigo)
			tela.janelas.fechar_camada()
		tela.regras.pendente = {}
		_conferir(not tela.aviso.get_rect().intersects(tela.placa_voce.get_rect()), codigo + ": o aviso não cobre as suas barras")
		_conferir(tela.placa_voce.get_combined_minimum_size().y <= tela.placa_voce.size.y, codigo + ": as barras cabem na sua placa")
	TranslationServer.set_locale("pt")


## O navegador não existe aqui: confere o lugar do botão e a dica do iPhone.
func _testar_tela_cheia() -> void:
	var botao: Button = tela.tela_cheia
	_conferir(not botao.visible, "no programa não há botão de tela cheia")
	botao.jeito = "ensina"
	tela.abrir_menu()
	await _quadros()
	_conferir(botao.visible and Rect2(Vector2.ZERO, tela.size).encloses(botao.get_global_rect()), "o botão aparece no menu")
	_clicar(botao.get_global_rect().get_center())
	await _quadros()
	_conferir(botao.dica.visible and Rect2(Vector2.ZERO, tela.size).encloses(botao.dica.get_global_rect()), "a dica cabe na tela: %s" % [botao.dica.get_global_rect()])
	_clicar(botao.get_global_rect().get_center())
	_conferir(not botao.dica.visible, "outro toque esconde a dica")
	botao.avisar("TELA_CHEIA_FALHOU")
	await _quadros()
	_conferir(botao.dica.visible and Rect2(Vector2.ZERO, tela.size).encloses(botao.dica.get_global_rect()), "o aviso de falha cabe na tela")
	_clicar(botao.get_global_rect().get_center())
	_conferir(not botao.dica.visible, "e o toque também esconde o aviso")
	for nome in tela.camada.telas:
		tela.camada.mostrar(nome)
		await _quadros()
		if botao.visible:
			for no in tela.camada.telas[nome].find_children("*", "Button", true, false):
				_conferir(not no.is_visible_in_tree() or not no.get_global_rect().intersects(botao.get_global_rect()), "o botão não cobre nada em " + nome)
	tela.pausa = 30.0
	tela.nova_partida(3, "critical", {"alvo_livre": true, "ajudar_outros": true})
	await _quadros()
	_conferir(botao.visible, "o botão aparece na partida")
	_clicar(botao.get_global_rect().get_center())
	_conferir(botao.dica.visible, "e recebe o toque na partida")
	_clicar(botao.get_global_rect().get_center())
	for no in tela.placas.linha.get_children() + tela.mao.get_children() + [tela.botao_menu, tela.info, tela.placa_voce]:
		_conferir(not no.get_global_rect().intersects(botao.get_global_rect()), "o botão não cobre a mesa: %s" % [no.get_global_rect()])
	tela.janelas.perguntar_desistir()
	await _quadros()
	_conferir(not botao.visible, "some atrás de uma pergunta")
	tela.voltar()
	await _quadros()
	_conferir(botao.visible, "e volta depois")
	botao.jeito = ""
	tela.abrir_menu()
	await _quadros()


func _conferir_janela(codigo: String) -> void:
	await _quadros()
	var painel: Control = tela.camada.find_children("*", "PanelContainer", true, false)[0]
	_conferir(Rect2(0, 0, tela.size.x, 480).encloses(painel.get_global_rect()), "%s: a janela cabe acima da mão: %s" % [codigo, painel.get_global_rect()])

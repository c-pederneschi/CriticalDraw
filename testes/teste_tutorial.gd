extends Node
## Joga os dois tutoriais do começo ao fim, com cliques de verdade, e tenta sair do roteiro.
## Uma falha aqui depois de mudar scripts/numeros.gd quer dizer: refaça os dados de scripts/tutorial.gd.

const Main := preload("res://main.tscn")
const Idiomas := preload("res://scripts/idiomas.gd")

var tela
var certos := 0
var falhas := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # o teste continua com a cena congelada
	tela = Main.instantiate()
	tela.process_mode = PROCESS_MODE_PAUSABLE
	add_child(tela)
	var idioma := TranslationServer.get_locale()
	TranslationServer.set_locale("pt")
	tela.pausa = 0.05
	await _quadros()
	await _jogar("classico", "ajuda")
	await _jogar("critical", "ajuda_critical")
	await _testar_saidas()
	await _testar_textos()
	TranslationServer.set_locale(idioma)
	print("TUTORIAL: %d certos, %d falhas" % [certos, falhas])


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


func _quadros() -> void:
	for i in 3:
		await get_tree().process_frame


func _ate(condicao: Callable, segundos := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + segundos * 1000
	while not condicao.call():
		if Time.get_ticks_msec() > fim:
			return false
		await get_tree().process_frame
	return true


func _clicar(lugar: Vector2) -> void:
	for apertado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = apertado
		evento.position = lugar
		evento.global_position = lugar
		get_viewport().push_input(evento, true)
	await _quadros()


func _botao(texto: String) -> Button:
	for botao in tela.find_children("*", "Button", true, false):
		if botao.text == texto and botao.is_visible_in_tree():
			return botao
	return null


func _apertar(texto: String) -> void:
	var botao := _botao(texto)
	_conferir(botao != null, "tem o botão " + texto)
	if botao != null:
		await _clicar(botao.get_global_rect().get_center())


func _visual(carta):
	for visual in tela.mao.visuais:
		if visual.carta == carta:
			return visual
	return null


## Espera, lendo cada explicação que aparecer no caminho e apertando Próximo.
func _lendo(condicao: Callable, segundos := 12.0) -> bool:
	var fim := Time.get_ticks_msec() + segundos * 1000
	while not condicao.call():
		if Time.get_ticks_msec() > fim:
			return false
		if tela.tutorial != null and tela.tutorial.explicando:
			await _ler()
		await get_tree().process_frame
	return true


func _ler() -> void:
	var tutorial = tela.tutorial
	await _quadros()
	var texto: String = tutorial._texto.text
	var energia: float = tela.barras_voce.valores[1]
	_conferir(get_tree().paused and not texto.contains("{") and not texto.begins_with("TUTORIAL_"), "a cena congela para explicar: " + texto)
	var jogadas: int = tela.regras.descarte.size()
	if tela._minha_vez():
		tela._clicar_carta(tutorial.carta())
	await get_tree().create_timer(0.3).timeout
	_conferir(tela.regras.descarte.size() == jogadas and tela.camada == null and tela.barras_voce.valores[1] == energia, "nada anda durante a explicação")
	await _apertar("TUTORIAL_PROXIMO")
	_conferir(not get_tree().paused, "Próximo faz a cena continuar")


## Com uma janela aberta: a faixa diz o que fazer, e a seta mostra a opção certa.
func _conferir_orientacao(alvo: Control, nome: String) -> void:
	await _quadros()
	var tutorial = tela.tutorial
	var faixa: Rect2 = tutorial.balao.get_global_rect()
	var janela: Rect2 = tela.camada.find_children("*", "PanelContainer", true, false)[0].get_global_rect()
	var texto: String = tutorial._texto.text
	_conferir(tutorial.is_visible_in_tree() and tutorial.z_index > tela.camada.z_index and not tutorial.botao.visible and not texto.begins_with("TUTORIAL_"), nome + ": a janela tem explicação")
	_conferir(tutorial._alvo == alvo, nome + ": a seta mostra a opção certa")
	_conferir(faixa.end.y <= 712 and faixa.position.y > janela.end.y, nome + ": a faixa não cobre a janela %s %s" % [faixa, janela])


## Espera a mão parar e o descanso contra toque duplo passar.
func _sua_vez() -> bool:
	return tela.camada == null and tela.tutorial.balao.is_visible_in_tree() and not tela.tutorial.explicando and tela.tutorial.faltam == 0 and not tela._em_descanso()


func _clicar_carta(carta) -> void:
	await get_tree().create_timer(0.4).timeout
	var i: int = tela.mao.visuais.find(_visual(carta))
	await _clicar(tela.mao._posicao(i) + Vector2(56, 90))


func _abrir(qual: String, ajuda: String) -> void:
	tela._abrir_menu()
	tela.camada._mostrar(ajuda)
	await _quadros()
	await _apertar("TUTORIAL")
	_conferir(tela.tutorial != null and tela.modo == qual and tela.camada != null, "o botão abre o tutorial do " + qual)


func _jogar(qual: String, ajuda: String) -> void:
	await _abrir(qual, ajuda)
	_conferir(not tela.tutorial.is_visible_in_tree(), "a abertura vem antes das lições")
	await _apertar("TUTORIAL_COMECAR")
	var tutorial = tela.tutorial
	var regras = tela.regras
	var total: int = tutorial.suas.size()
	for licao in total:
		if qual == "critical" and licao == 5:
			continue  # é a segunda carta do combo: sai junto com a outra
		var nome := "%s, lição %d" % [qual, licao + 1]
		if qual == "critical" and licao == 2:
			_conferir(await _lendo(tela._minha_resposta), nome + ": a Bia ataca")
			await _quadros()
			_conferir(_botao("RECEBER") == null and regras.respostas() == [tutorial.carta()], nome + ": só dá para bloquear")
			await _conferir_orientacao(tela.camada.get_meta("primeiro"), nome)
			await get_tree().create_timer(0.3).timeout
			for visual in tela.camada.find_children("*", "Button", true, false):
				if "carta" in visual and visual.carta == tutorial.carta():
					await _clicar(visual.get_global_rect().get_center())
					break
			_conferir(tutorial.licao() == 3 and regras.vida[0] == 40, nome + ": o Bloqueio salva a vida")
			continue
		if not await _lendo(_sua_vez):
			_conferir(false, nome + ": o balão aparece")
			return
		_conferir(tutorial.licao() == licao, nome + ": na ordem certa")
		_conferir(not tela.botao_passar.visible, nome + ": sem passar nem comprar")
		var servem: Array = tela.mao.visuais.filter(func(v): return v.destaque)
		_conferir(servem.size() == 1 and servem[0].carta == tutorial.carta(), nome + ": só a carta da lição serve")
		var antes: int = regras.maos[0].size()
		tela._clicar_monte()
		for visual in tela.mao.visuais.duplicate():
			if visual.carta != tutorial.carta():
				tela._clicar_carta(visual.carta)
		_conferir(regras.maos[0].size() == antes and tela.camada == null, nome + ": o resto está travado")
		if qual == "critical" and licao in [1, 4]:
			_conferir(regras.pode_ativar(tutorial.carta()), nome + ": a energia paga o efeito")
		await _clicar_carta(tutorial.carta())
		if qual == "classico" and licao == 2:
			var cores: Array = tela.camada.find_children("*", "Button", true, false).filter(func(b): return b.custom_minimum_size == Vector2(164, 164) and not b.disabled)
			_conferir(cores.size() == 1, nome + ": só o amarelo pode ser escolhido")
			await _conferir_orientacao(cores[0], nome)
			await _clicar(cores[0].get_global_rect().get_center())
		elif qual == "critical" and licao in [1, 4]:
			_conferir(_botao("SEM_EFEITO") == null, nome + ": o efeito é obrigatório")
			await _conferir_orientacao(_botao(regras.nomes[1]), nome)
			await _apertar("VOLTAR")
			_conferir(tela.camada == null and await _lendo(_sua_vez) and tela.tutorial._alvo == _visual(tutorial.carta()), nome + ": Voltar traz a lição de novo")
			await _clicar_carta(tutorial.carta())
			await get_tree().create_timer(0.3).timeout
			await _apertar(regras.nomes[1])
			if licao == 1:
				_conferir(regras.vida[1] == 21, nome + ": a Bia perde 19 de vida")
			else:
				_conferir(tela.mao.visuais.filter(func(v): return v.com_combo).size() == 2, nome + ": as duas cartas brilham em roxo")
				await _conferir_orientacao(_botao(Idiomas.texto("COMBO_FAZER")), nome)
				_conferir(_botao(Idiomas.texto("COMBO_NORMAL")) == null, nome + ": o combo é obrigatório")
				await get_tree().create_timer(0.3).timeout
				await _apertar(Idiomas.texto("COMBO_FAZER"))
				var segunda: Control = tela.camada.get_meta("primeiro")
				await _conferir_orientacao(segunda, nome)
				_conferir(segunda.carta == tutorial.suas[5], nome + ": a segunda carta é a amarela")
				await get_tree().create_timer(0.3).timeout
				await _clicar(segunda.get_global_rect().get_center())
				await _conferir_orientacao(_botao(regras.nomes[0]), nome)
				await get_tree().create_timer(0.3).timeout
				await _apertar(regras.nomes[0])
				_conferir(regras.vida[1] == 8 and regras.energia[0] == 45, nome + ": a primeira gasta só a roxa")
				_conferir(await _lendo(func(): return regras.combo.is_empty()), nome + ": a segunda vem depois")
				_conferir(regras.escudo[0] == 40 and regras.energia[0] == 25 and regras.cor_ativa == 3, nome + ": o Sucesso enche o escudo")
		if qual == "critical" and licao == 3:
			_conferir(regras.energia[0] == 55, nome + ": a azul enche a mana e dá a roxa")
		_conferir(regras.descarte.has(tutorial.suas[licao]), nome + ": a carta foi jogada")
		if qual == "classico" and licao == 3:
			_conferir(regras.maos[1].size() == 6, nome + ": a Bia compra 4")
	_conferir(regras.vencedor == 0 and regras.dados_marcados.is_empty(), qual + ": você vence, e todos os dados foram usados")
	_conferir(tutorial.vistas.size() == tutorial.PARADAS[qual].size(), qual + ": todas as explicações apareceram")
	_conferir(await _lendo(func(): return _botao("TUTORIAL_JOGAR") != null), qual + ": a janela final aparece")
	await _apertar("TUTORIAL_JOGAR")
	_conferir(tela.tutorial == null and tela.camada.atual == "adversarios" and tela.camada.modo == qual, qual + ": Jogar leva à partida de verdade")
	tela.nova_partida(1, qual)
	_conferir(tela.tutorial == null and tela.regras.dados_marcados.is_empty() and tela.regras.maos[0].size() == 7, qual + ": a partida seguinte é normal")


func _testar_saidas() -> void:
	await _abrir("critical", "ajuda_critical")
	await _apertar("TUTORIAL_SAIR")
	_conferir(tela.regras == null and tela.camada.atual == "ajuda_critical", "dá para sair já na abertura")
	await _abrir("classico", "ajuda")
	await _apertar("TUTORIAL_COMECAR")
	await _ate(_sua_vez)
	await _apertar("TUTORIAL_SAIR")
	_conferir(tela.regras == null and tela.camada.atual == "ajuda", "dá para sair no meio de uma lição")
	await _abrir("classico", "ajuda")
	await _apertar("TUTORIAL_COMECAR")
	await _ate(_sua_vez)
	await _clicar_carta(tela.tutorial.carta())
	_conferir(await _ate(func(): return tela.tutorial.explicando), "a primeira jogada tem explicação")
	tela._voltar()
	await _quadros()
	_conferir(not get_tree().paused, "sair durante uma explicação descongela o jogo")
	_conferir(tela.regras == null and tela.camada.atual == "ajuda", "o Voltar do Android também sai")
	tela.nova_partida(1)
	await _quadros()
	_conferir(tela.botao_menu.text == "DESISTIR" and tela.registro.visible, "a partida comum continua com Desistir")


## O balão não pode encostar na placa de baixo, em nenhum idioma.
func _testar_textos() -> void:
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		for qual in ["classico", "critical"]:
			tela.iniciar_tutorial(qual)
			await _quadros()
			for letreiro in tela.camada.find_children("*", "Label", true, false):
				_conferir(letreiro.atr(letreiro.text) != letreiro.text and Rect2(0, 0, 1280, 720).encloses(letreiro.get_global_rect()), "abertura em " + codigo)
			tela._fechar_camada()
			for i in tela.tutorial.PARADAS[qual].size():
				tela.tutorial.size = tela.size
				tela.tutorial.explicar(i, {"dado": 20, "carta": 9, "total": 29}, Rect2())
				await _quadros()
				var faixa: Rect2 = tela.tutorial.balao.get_global_rect()
				_conferir(not tela.tutorial._texto.text.begins_with("TUTORIAL_") and faixa.end.y <= 712 and faixa.position.y >= tela.placa_voce.position.y + tela.placa_voce.size.y + 4, "a explicação %s %d cabe em %s: %s" % [qual, i + 1, codigo, faixa])
				tela.tutorial.lida()
			for chave in (["CLASSICO_ESCOLHA_3"] if qual == "classico" else ["CRITICAL_ESCOLHA_2", "CRITICAL_3", "CRITICAL_ESCOLHA_5", "CRITICAL_ESCOLHA_COMBO", "CRITICAL_ESCOLHA_SEGUNDA", "CRITICAL_ESCOLHA_ALVO"]):
				var frase := Idiomas.texto("TUTORIAL_" + chave)
				tela.tutorial.orientar(frase, tela.emblema)
				await _quadros()
				var faixa: Rect2 = tela.tutorial.balao.get_global_rect()
				_conferir(not frase.begins_with("TUTORIAL_") and faixa.end.y <= 712 and faixa.size.y <= 130, "a orientação %s cabe em %s: %s" % [chave, codigo, faixa])
			for licao in tela.tutorial.suas.size():
				if qual == "critical" and licao == 5:
					tela.regras.descarte.append(tela.tutorial.suas[licao])
					continue
				var margem: float = tela._margem()
				tela.tutorial.mostrar(Rect2(margem, tela._centro().y - 160, 640 - 306 - margem, 250), tela.mao.visuais[0])
				await _quadros()
				var balao: Rect2 = tela.tutorial.balao.get_global_rect()
				_conferir(not tela.tutorial.texto().begins_with("TUTORIAL_"), "lição %d traduzida em %s" % [licao + 1, codigo])
				if qual == "classico" or licao != 2:  # essa aparece na janela de resposta
					_conferir(balao.end.y <= tela.placa_voce.position.y - 4 and balao.end.x <= 640 - 226 - 56, "o balão %s %d cabe em %s: %s" % [qual, licao + 1, codigo, balao])
				tela.regras.descarte.append(tela.tutorial.suas[licao])
	TranslationServer.set_locale("pt")
	tela._abrir_menu()
	await _quadros()

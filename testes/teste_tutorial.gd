extends Node
## Joga todos os tutoriais do começo ao fim, com cliques de verdade, e tenta sair do roteiro.
## Uma falha aqui depois de mudar scripts/numeros.gd quer dizer: refaça os dados de scripts/tutorial.gd.

const Main := preload("res://main.tscn")
const Idiomas := preload("res://scripts/idiomas.gd")
const Regras := preload("res://scripts/regras.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const PRESSA := 2.0  # as animações do teste andam mais rápido
# Como cada partida precisa estar no fim: [lista das regras, jogador, valor].
const FINAIS := {
	"combinar": [["cartas", 0, 2]],
	"coringa": [["cartas", 0, 2], ["cartas", 1, 8]],
	"pilha": [["cartas", 0, 4], ["cartas", 1, 7]],
	"acao": [["cartas", 0, 2], ["cartas", 1, 3], ["cartas", 2, 2]],
	"vencer": [["cartas", 0, 0]],
	"mana": [["energia", 0, 40]],
	"ataque": [["vida", 0, 34], ["vida", 1, 9], ["escudo", 1, 17]],
	"cura": [["vida", 0, 30], ["escudo", 0, 4]],
	"resposta": [["vida", 0, 40], ["vida", 1, 23], ["energia", 0, 10]],
	"quebrar": [["escudo", 1, 0], ["cartas", 1, 8], ["energia", 0, 15]],
	"comprar": [["cartas", 0, 6], ["energia", 0, 8]],
	"roxa": [["vida", 1, 25], ["energia", 0, 35]],
	"combo": [["vida", 1, 27], ["escudo", 0, 40], ["energia", 0, 25]],
	"mao": [["cartas", 0, 6], ["vida", 1, 26], ["energia", 0, 16]],
	"compras": [["cartas", 0, 8], ["cartas", 1, 4], ["escudo", 1, 0], ["energia", 0, 12]],
	"tirar": [["cartas", 0, 2], ["cartas", 1, 7], ["energia", 0, 28]],
	"eliminar": [["cartas", 0, 2], ["vida", 1, 0], ["vida", 2, 0], ["energia", 0, 7]],
	"ondas": [["cartas", 0, 2], ["vida", 0, 32], ["escudo", 0, 8], ["cartas", 1, 7]],
	"reviver": [["cartas", 0, 6], ["vida", 1, 32], ["vida", 2, 0]],
}

var tela
var certos := 0
var falhas := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # o teste continua com a cena congelada
	tela = Main.instantiate()
	tela.sortear_ordem = false
	tela.process_mode = PROCESS_MODE_PAUSABLE
	add_child(tela)
	var idioma := TranslationServer.get_locale()
	TranslationServer.set_locale("pt")
	tela.pausa = 0.05
	await _quadros()
	Engine.time_scale = PRESSA
	# "++ 1/4" joga só a primeira de quatro partes, e "++ 0/4" só confere os textos: assim dá para rodar tudo ao mesmo tempo.
	var pedido := OS.get_cmdline_user_args()
	var parte := Array("1/1".split("/") if pedido.is_empty() else pedido[0].split("/")).map(func(n): return int(n))
	var nomes := Tutorial.ROTEIROS.keys()
	for i in nomes.size():
		if i * parte[1] / nomes.size() == parte[0] - 1:
			await _jogar(nomes[i])
	Engine.time_scale = 1.0
	if parte[0] == parte[1]:
		await _testar_saidas()
	if parte[0] == 0 or parte[1] == 1:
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
	if tela.minha_vez():
		tela._clicar_carta(tutorial.carta())
	await get_tree().create_timer(0.3 * Engine.time_scale).timeout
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
	return tela.camada == null and tela.tutorial.balao.is_visible_in_tree() and not tela.tutorial.explicando and tela.tutorial.faltam == 0 and not tela.em_descanso()


func _clicar_carta(carta) -> void:
	await get_tree().create_timer(0.4 * Engine.time_scale).timeout
	var i: int = tela.mao.visuais.find(_visual(carta))
	await _clicar(tela.mao._posicao(i) + Vector2(56, 90))


## Pelo menu: a página dos tutoriais, a aba do modo e o tutorial.
func _abrir(nome: String, pela_ajuda := "") -> void:
	var qual: String = Tutorial.ROTEIROS[nome].modo
	tela.abrir_menu()
	if pela_ajuda != "":
		tela.camada.mostrar(pela_ajuda)
	await _quadros()
	await _apertar("MENU_TUTORIAIS")
	if pela_ajuda == "":
		await _apertar("MENU_" + qual.to_upper())
	_conferir(tela.camada.atual == "tutoriais" and tela.camada.paginas_ajuda.aba == qual, "a lista abre na aba do " + qual)
	await _clicar(tela.camada.find_child(nome.to_upper(), true, false).get_global_rect().get_center())
	_conferir(tela.tutorial != null and tela.tutorial.nome == nome and tela.modo == qual and tela.camada != null, "o botão abre o tutorial " + nome)


func _acabou() -> bool:
	return _botao("VOLTAR") != null and _botao("TUTORIAL_COMECAR") == null and tela.camada != null and not tela.camada.has_meta("voltar")


func _jogar(nome: String) -> void:
	# O segundo em diante abre pelo botão que leva ao próximo.
	if tela.tutorial == null:
		await _abrir(nome)
	await _quadros()
	_conferir(tela.tutorial.nome == nome and not tela.tutorial.is_visible_in_tree(), nome + ": a abertura vem antes das lições")
	await _apertar("TUTORIAL_COMECAR")
	var tutorial = tela.tutorial
	var regras = tela.regras
	var respondidas := []
	var voltou := false
	while tutorial.licao() < tutorial.suas.size():
		var licao: int = tutorial.licao()
		var carta = tutorial.carta()
		var qual := "%s, lição %d" % [nome, licao + 1]
		if not await _lendo(func(): return tela.minha_resposta() and tela.camada != null or _sua_vez()):
			_conferir(false, qual + ": o balão aparece")
			return
		if tela.minha_resposta():
			respondidas.append(licao)
			_conferir(_botao("RECEBER") == null and regras.respostas().has(carta), qual + ": só dá para responder")
			await _seguir_a_seta(qual)
			_conferir(regras.descarte.has(carta), qual + ": a resposta foi usada")
			continue
		_conferir(not tela.botao_passar.visible, qual + ": sem passar nem comprar")
		var servem: Array = tela.mao.visuais.filter(func(v): return v.destaque)
		_conferir(servem.size() == 1 and servem[0].carta == carta and tutorial._alvo == servem[0], qual + ": só a carta da lição serve")
		var antes: int = regras.maos[0].size()
		tela._clicar_monte()
		for visual in tela.mao.visuais.duplicate():
			if visual.carta != carta:
				tela._clicar_carta(visual.carta)
		_conferir(regras.maos[0].size() == antes and tela.camada == null, qual + ": o resto está travado")
		await _clicar_carta(carta)
		if tela.camada != null and not voltou and not regras.descarte.has(carta):
			voltou = true
			await _apertar("VOLTAR")
			_conferir(tela.camada == null and await _lendo(_sua_vez) and tutorial._alvo == _visual(carta), qual + ": Voltar traz a lição de novo")
			await _clicar_carta(carta)
		while tela.camada != null and not regras.descarte.has(carta):
			await _seguir_a_seta(qual)
		_conferir(regras.descarte.has(carta), qual + ": a carta foi jogada")
		if not regras.combo.is_empty():
			_conferir(await _lendo(func(): return regras.combo.is_empty()), qual + ": a segunda do combo vem depois")
	_conferir(respondidas == tutorial.roteiro.get("respostas", []), nome + ": as respostas certas")
	_conferir(await _lendo(_acabou), nome + ": a janela final aparece")
	_conferir(regras.dados_marcados.is_empty(), nome + ": todos os dados foram usados")
	_conferir(tutorial.vistas.size() == tutorial.roteiro.paradas.size(), nome + ": todas as explicações apareceram %s" % [tutorial.vistas])
	_conferir((regras.vencedor == 0) == (nome in ["vencer", "eliminar"]), nome + ": só os de vencer terminam com vitória")
	for final in FINAIS[nome]:
		var valor: int = regras.maos[final[1]].size() if final[0] == "cartas" else regras.get(final[0])[final[1]]
		_conferir(valor == final[2], "%s: %s de %d deve ser %d, e é %d" % [nome, final[0], final[1], final[2], valor])
	if tutorial.seguinte() != "":
		var proximo: String = tutorial.seguinte()
		await _apertar("TUTORIAL_SEGUINTE")
		_conferir(tela.tutorial != null and tela.tutorial.nome == proximo, nome + ": o botão abre o próximo")
		return
	var modo: String = tutorial.roteiro.modo
	await _apertar("TUTORIAL_JOGAR")
	_conferir(tela.tutorial == null and tela.camada.atual == "adversarios" and tela.camada.modo == modo, modo + ": Jogar leva à partida de verdade")
	tela.nova_partida(1 if not Regras.modo_tem_ondas(modo) else 0, modo)
	_conferir(tela.tutorial == null and tela.regras.dados_marcados.is_empty() and tela.regras.maos[0].size() == 7, modo + ": a partida seguinte é normal")


## Em uma janela: confere a explicação e clica no que a seta mostra. É a única opção que ensina a coisa certa.
func _seguir_a_seta(qual: String) -> void:
	var alvo: Control = tela.tutorial._alvo
	_conferir(tela.camada.is_ancestor_of(alvo) and _botao("SEM_EFEITO") == null, qual + ": a seta mostra algo da janela")
	await _conferir_orientacao(alvo, qual)
	await get_tree().create_timer(0.4 * Engine.time_scale).timeout  # o descanso contra toque duplo conta o tempo de verdade
	await _clicar(alvo.get_global_rect().get_center())


func _testar_saidas() -> void:
	await _abrir("mana", "ajuda_critical")
	await _apertar("TUTORIAL_SAIR")
	_conferir(tela.regras == null and tela.camada.atual == "tutoriais" and tela.camada.paginas_ajuda.aba == "critical", "dá para sair já na abertura")
	await _abrir("combinar", "ajuda")
	await _apertar("TUTORIAL_COMECAR")
	await _ate(_sua_vez)
	await _apertar("TUTORIAL_SAIR")
	_conferir(tela.regras == null and tela.camada.atual == "tutoriais" and tela.camada.paginas_ajuda.aba == "classico", "dá para sair no meio de uma lição")
	await _abrir("combinar", "ajuda")
	await _apertar("TUTORIAL_COMECAR")
	await _ate(_sua_vez)
	await _clicar_carta(tela.tutorial.carta())
	_conferir(await _ate(func(): return tela.tutorial.explicando), "a primeira jogada tem explicação")
	tela.voltar()
	await _quadros()
	_conferir(not get_tree().paused, "sair durante uma explicação descongela o jogo")
	_conferir(tela.regras == null and tela.camada.atual == "tutoriais" and tela.camada.paginas_ajuda.aba == "classico", "o Voltar do Android também sai")
	tela.nova_partida(1)
	await _quadros()
	_conferir(tela.botao_menu.text == "DESISTIR" and tela.registro.visible, "a partida comum continua com Desistir")


## O balão não pode encostar na placa de baixo, em nenhum idioma.
func _testar_textos() -> void:
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		for nome in Tutorial.ROTEIROS:
			tela.iniciar_tutorial(nome)
			await _quadros()
			var comeco := "TUTORIAL_%s_" % nome.to_upper()
			for parte in ["NOME", "FRASE", "ABERTURA", "FIM"]:
				_conferir(Idiomas.lista[codigo].TEXTOS.has(comeco + parte), "falta %s%s em %s" % [comeco, parte, codigo])
			_conferir_janela("abertura de %s em %s" % [nome, codigo])
			tela.janelas.abrir_fim()
			await _quadros()
			_conferir_janela("fim de %s em %s" % [nome, codigo])
			tela.janelas.fechar_camada()
			tela.tutorial.size = tela.size
			for i in tela.tutorial.roteiro.paradas.size():
				tela.tutorial.explicar(i, {"dado": 20, "carta": 9, "total": 29}, Rect2())
				await _quadros()
				var faixa: Rect2 = tela.tutorial.balao.get_global_rect()
				_conferir(not tela.tutorial._texto.text.begins_with("TUTORIAL_") and faixa.end.y <= 712 and faixa.position.y >= tela.placa_voce.position.y + tela.placa_voce.size.y + 4, "a explicação %s %d cabe em %s: %s" % [nome, i + 1, codigo, faixa])
				tela.tutorial.lida()
			var respostas: Array = tela.tutorial.roteiro.get("respostas", []).map(func(l): return comeco + str(l + 1))
			for chave in respostas + Idiomas.lista[codigo].TEXTOS.keys().filter(func(c): return c.begins_with(comeco + "ESCOLHA_")):
				tela.tutorial.orientar(Idiomas.texto(chave), tela.emblema)
				await _quadros()
				var faixa: Rect2 = tela.tutorial.balao.get_global_rect()
				_conferir(faixa.end.y <= 712 and faixa.size.y <= 130, "a orientação %s cabe em %s: %s" % [chave, codigo, faixa])
			for licao in tela.tutorial.suas.size():
				# A segunda do combo sai junto com a primeira, e as respostas aparecem na janela.
				if tela.tutorial._juntas() == 0 and not tela.tutorial.roteiro.get("respostas", []).has(licao):
					var margem: float = tela._margem()
					tela.tutorial.mostrar(Rect2(margem, tela._centro().y - 160, 640 - 306 - margem, 250), tela.mao.visuais[0])
					await _quadros()
					var balao: Rect2 = tela.tutorial.balao.get_global_rect()
					_conferir(not tela.tutorial.texto().begins_with("TUTORIAL_"), "%s, lição %d traduzida em %s" % [nome, licao + 1, codigo])
					_conferir(balao.end.y <= tela.placa_voce.position.y - 4 and balao.end.x <= 640 - 226 - 56, "o balão %s %d cabe em %s: %s" % [nome, licao + 1, codigo, balao])
				tela.regras.descarte.append(tela.tutorial.suas[licao])
	TranslationServer.set_locale("pt")
	tela.abrir_menu()
	await _quadros()


func _conferir_janela(nome: String) -> void:
	for letreiro in tela.camada.find_children("*", "Label", true, false) + tela.camada.find_children("*", "Button", true, false):
		_conferir(not letreiro.atr(letreiro.text).begins_with("TUTORIAL_") and Rect2(0, 0, 1280, 720).encloses(letreiro.get_global_rect()), "%s: %s" % [nome, letreiro.get_global_rect()])

extends Node
## Testes do menu, com cliques, toques e teclas. No Godot, abra teste_menu.tscn e aperte F6.
## No fim mostra cada tela por um instante e fecha o jogo com o Voltar.
## Os botões são procurados pela chave do texto (veja idiomas/pt.gd), igual em todos os idiomas.

const Main := preload("res://main.tscn")
const Idiomas := preload("res://scripts/idiomas.gd")
const Desenho := preload("res://scripts/desenho.gd")
# Botões que levam do início até cada tela.
const CAMINHOS := {
	"jogadores": ["MENU_JOGAR"],
	"modo": ["MENU_JOGAR", "MENU_UM_JOGADOR"],
	"adversarios": ["MENU_JOGAR", "MENU_UM_JOGADOR", "MENU_CRITICAL"],
	"ajuda": ["MENU_COMO_JOGAR"],
	"ajuda_critical": ["MENU_COMO_JOGAR", "MENU_AJUDA_CRITICAL"],
	"configuracoes": ["MENU_CONFIGURACOES"],
}
# As telas por onde o Voltar passa, uma de cada vez.
const VOLTAS := {
	"adversarios": ["modo", "jogadores", "inicio"],
	"ajuda": ["inicio"],
	"ajuda_critical": ["ajuda", "inicio"],
	"configuracoes": ["inicio"],
}

var tela
var certos := 0
var falhas := 0
var fechando := false


func _ready() -> void:
	var opcoes := ConfigFile.new()
	opcoes.load(Idiomas.OPCOES)
	tela = Main.instantiate()
	add_child(tela)
	tela.pausa = 30.0
	await _quadros()
	var idioma := Idiomas.atual()
	await _testar_inicio()
	await _testar_voltar()
	await _testar_multijogador()
	await _testar_som()
	await _testar_partidas()
	await _testar_setas()
	await _testar_escolhas()
	await _testar_toque()
	await _testar_teclado()
	await _testar_troca_de_idioma()
	await _testar_tamanhos()
	await _testar_aparelho_em_pe()
	# Deixa as opções de quem joga como estavam.
	opcoes.save(Idiomas.OPCOES)
	TranslationServer.set_locale(idioma)
	await _reabrir_menu()
	print("MENU: %d certos, %d falhas" % [certos, falhas])
	await _mostrar_telas()
	fechando = true
	tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _esperar(0.5)
	push_error("FALHOU: o Voltar deveria fechar o jogo na tela inicial")


func _exit_tree() -> void:
	if fechando:
		print("MENU: o Voltar fechou o jogo na tela inicial")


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


## Espera a condição valer, por até 60 quadros. Conta quadros porque o navegador pode ser lento.
func _ate(condicao: Callable) -> bool:
	for i in 60:
		if condicao.call():
			return true
		await get_tree().process_frame
	return condicao.call()


## Botão visível do menu com esta chave (as setas não têm texto: vale o nome), ou null.
func _botao(texto: String) -> Button:
	if tela.camada == null:
		return null
	for botao in tela.camada.find_children("*", "Button", true, false):
		if (botao.text == texto or botao.name == texto) and botao.is_visible_in_tree():
			return botao
	return null


func _focado(texto: String) -> bool:
	var botao := _botao(texto)
	return botao != null and botao.has_focus(true)


## Meio do botão. Sem o botão na tela, conta uma falha e devolve um canto vazio.
func _lugar(texto: String) -> Vector2:
	var botao := _botao(texto)
	if botao == null:
		_conferir(false, "falta o botão %s" % texto)
		return Vector2.ONE
	return botao.get_global_rect().get_center()


func _clicar(texto: String) -> void:
	var lugar := _lugar(texto)
	for apertado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = apertado
		evento.position = lugar
		evento.global_position = lugar
		get_viewport().push_input(evento, true)
	await _quadros()


## Um dedo de verdade: o Godot transforma o toque em clique.
func _tocar(texto: String) -> void:
	var lugar := _lugar(texto)
	for apertado in [true, false]:
		var evento := InputEventScreenTouch.new()
		evento.pressed = apertado
		evento.position = get_viewport().get_final_transform() * lugar
		Input.parse_input_event(evento)
		await _quadros()


func _teclar(tecla: Key) -> void:
	for apertado in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = tecla
		evento.physical_keycode = tecla
		evento.pressed = apertado
		get_viewport().push_input(evento, true)
	await _quadros()


## Clica do início até a tela.
func _abrir(nome: String) -> void:
	for texto in CAMINHOS[nome]:
		await _clicar(texto)
	_conferir(tela.camada.atual == nome, "os botões levam até " + nome)


## Clica nas setas até chegar ao número.
func _escolher_quantidade(quantidade: int) -> void:
	for i in 3:
		if tela.camada.adversarios != quantidade:
			await _clicar("SETA_MAIS" if tela.camada.adversarios < quantidade else "SETA_MENOS")
	_conferir(tela.camada.numero_adversarios.text == str(quantidade), "as setas chegam a %d" % quantidade)


func _reabrir_menu() -> void:
	tela._abrir_menu()
	await _quadros()


func _testar_inicio() -> void:
	_conferir(tela.camada != null and tela.regras == null, "o jogo começa no menu")
	for texto in ["MENU_JOGAR", "MENU_COMO_JOGAR", "MENU_CONFIGURACOES"]:
		_conferir(_botao(texto) != null, "tem o botão " + texto)
	if OS.has_feature("web"):
		_conferir(_botao("MENU_SAIR") == null, "no navegador não tem Sair")
	else:
		var sair := _botao("MENU_SAIR")
		_conferir(sair != null and sair.pressed.is_connected(get_tree().quit), "Sair fecha o jogo")
	for botao in tela.camada.find_children("*", "Button", true, false):
		if botao.text != "":
			_conferir(botao.custom_minimum_size.y >= 66, "botão alto para o dedo: " + botao.text)
	# O clique vale mesmo com a animação de entrada no meio.
	await _clicar("MENU_JOGAR")
	_conferir(tela.camada.atual == "jogadores" and _botao("MENU_COMO_JOGAR") == null, "Jogar abre a escolha de jogadores")
	await _clicar("MENU_UM_JOGADOR")
	_conferir(tela.camada.atual == "modo", "Um jogador abre a escolha do modo")
	await _clicar("MENU_CLASSICO")
	_conferir(tela.camada.atual == "adversarios" and tela.camada.modo_escolhido.text == "MENU_MODO_CLASSICO", "Clássico abre os adversários e aparece na tela")
	await _clicar("VOLTAR")
	await _clicar("MENU_CRITICAL")
	_conferir(tela.camada.atual == "adversarios" and tela.camada.modo_escolhido.text == "MENU_MODO_CRITICAL", "Critical abre os adversários e aparece na tela")
	await _reabrir_menu()


## O botão, o Esc e o Voltar do Android sobem um nível de cada vez.
func _testar_voltar() -> void:
	for nome in VOLTAS:
		for jeito in ["botão", "Esc", "Android"]:
			await _abrir(nome)
			for destino in VOLTAS[nome]:
				match jeito:
					"botão":
						await _clicar("VOLTAR")
					"Esc":
						await _teclar(KEY_ESCAPE)
					"Android":
						tela.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
						await _quadros()
				_conferir(tela.camada.atual == destino and tela.regras == null, "%s volta de %s para %s" % [jeito, nome, destino])
	await _teclar(KEY_ESCAPE)
	_conferir(tela.camada.atual == "inicio", "Esc não faz nada na tela inicial")
	_conferir(not tela.camada.voltar(), "no início não há para onde voltar")


func _testar_multijogador() -> void:
	await _abrir("jogadores")
	var botao := _botao("MENU_MULTIJOGADOR")
	_conferir(botao != null and botao.disabled and botao.focus_mode == Control.FOCUS_NONE, "Multijogador está desativado")
	await _clicar("MENU_MULTIJOGADOR")
	await _tocar("MENU_MULTIJOGADOR")
	_conferir(tela.camada.atual == "jogadores" and tela.regras == null, "clicar em Multijogador não faz nada")
	await _clicar("VOLTAR")


func _testar_som() -> void:
	var antes := AudioServer.is_bus_mute(0)
	for vez in 2:
		await _abrir("configuracoes")
		var mudo := AudioServer.is_bus_mute(0)
		await _clicar("MENU_SOM_DESLIGADO" if mudo else "MENU_SOM_LIGADO")
		_conferir(AudioServer.is_bus_mute(0) != mudo, "o botão muda o som")
		_conferir(_botao("MENU_SOM_LIGADO" if mudo else "MENU_SOM_DESLIGADO") != null, "o botão mostra o estado do som")
		# Como se o jogo abrisse de novo: vale o que está no arquivo.
		AudioServer.set_bus_mute(0, mudo)
		await _reabrir_menu()
		_conferir(AudioServer.is_bus_mute(0) != mudo, "a escolha do som fica guardada")
	_conferir(AudioServer.is_bus_mute(0) == antes, "o som termina como começou")


func _testar_partidas() -> void:
	for modo in ["critical", "classico"]:
		for quantidade in [1, 2, 3]:
			await _abrir("modo")
			await _clicar("MENU_CRITICAL" if modo == "critical" else "MENU_CLASSICO")
			await _escolher_quantidade(quantidade)
			await _clicar("MENU_COMECAR")
			_conferir(tela.camada == null and tela.regras != null and tela.regras.maos.size() == quantidade + 1, "partida %s contra %d" % [modo, quantidade])
			_conferir(tela.regras != null and tela.regras.modo == modo, "a partida contra %d recebe o modo %s" % [quantidade, modo])
			_conferir(tela.mao.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "a mão volta a aceitar o teclado")
			await _reabrir_menu()
			_conferir(tela.regras == null and tela.camada.atual == "inicio", "o menu abre de novo na tela inicial")


## O número vai de 1 a 3, para nas pontas e fica guardado.
func _testar_setas() -> void:
	await _abrir("adversarios")
	await _escolher_quantidade(1)
	_conferir(_botao("SETA_MENOS").disabled and not _botao("SETA_MAIS").disabled, "no 1, só dá para aumentar")
	await _clicar("SETA_MENOS")
	_conferir(tela.camada.adversarios == 1, "não passa para menos de 1")
	await _clicar("SETA_MAIS")
	_conferir(tela.camada.numero_adversarios.text == "2" and not _botao("SETA_MENOS").disabled and not _botao("SETA_MAIS").disabled, "no 2, as duas setas valem")
	await _clicar("SETA_MAIS")
	_conferir(tela.camada.numero_adversarios.text == "3" and _botao("SETA_MAIS").disabled, "no 3, só dá para diminuir")
	await _clicar("SETA_MAIS")
	_conferir(tela.camada.adversarios == 3 and tela.regras == null, "não passa de 3 nem começa a partida")
	await _reabrir_menu()
	_conferir(tela.camada.adversarios == 3, "o número fica guardado")


## As opções aparecem só no Critical, valem na partida e ficam guardadas.
func _testar_escolhas() -> void:
	await _abrir("modo")
	await _clicar("MENU_CLASSICO")
	_conferir(not tela.camada.lugar_escolhas.is_visible_in_tree(), "o Clássico não mostra as opções do Critical")
	await _reabrir_menu()
	for qual in ["ajudar_outros", "alvo_livre"]:
		var chave: String = tela.camada.ESCOLHAS[qual]
		var antes: Dictionary = tela.camada.escolhas.duplicate()
		for vez in 2:
			await _abrir("adversarios")
			var ligado: bool = tela.camada.escolhas[qual]
			await _clicar(chave + ("_LIGADO" if ligado else "_DESLIGADO"))
			_conferir(_botao(chave + ("_DESLIGADO" if ligado else "_LIGADO")) != null, "o botão mostra a opção " + qual)
			await _clicar("MENU_COMECAR")
			_conferir(tela.regras != null and tela.regras.get(qual) != ligado, "a partida recebe a opção " + qual)
			await _reabrir_menu()
			_conferir(tela.camada.escolhas[qual] != ligado, "fica guardada a opção " + qual)
		_conferir(tela.camada.escolhas == antes, "as opções terminam como começaram")


func _testar_toque() -> void:
	await _tocar("MENU_COMO_JOGAR")
	_conferir(tela.camada.atual == "ajuda", "o toque abre as regras")
	await _tocar("VOLTAR")
	for texto in ["MENU_JOGAR", "MENU_UM_JOGADOR", "MENU_CRITICAL"]:
		await _tocar(texto)
	_conferir(tela.camada.atual == "adversarios", "o toque chega à escolha de adversários")
	await _escolher_quantidade(1)
	await _tocar("SETA_MAIS")
	_conferir(tela.camada.adversarios == 2, "o toque na seta aumenta 1")
	await _tocar("MENU_COMECAR")
	_conferir(tela.regras != null and tela.regras.maos.size() == 3 and tela.regras.modo == "critical", "o toque começa a partida")
	await _reabrir_menu()


func _testar_teclado() -> void:
	await _teclar(KEY_DOWN)
	_conferir(_focado("MENU_COMO_JOGAR"), "a seta desce e mostra a seleção")
	await _teclar(KEY_ENTER)
	_conferir(tela.camada.atual == "ajuda" and _focado("VOLTAR"), "Enter abre as regras")
	await _teclar(KEY_ENTER)
	await _teclar(KEY_ENTER)
	_conferir(tela.camada.atual == "jogadores" and _focado("MENU_UM_JOGADOR"), "o teclado começa em Um jogador")
	await _teclar(KEY_DOWN)
	_conferir(_focado("VOLTAR"), "a seta pula o Multijogador")
	await _teclar(KEY_UP)
	await _teclar(KEY_ENTER)
	_conferir(tela.camada.atual == "modo" and _focado("MENU_CRITICAL"), "o teclado começa em Critical")
	await _teclar(KEY_DOWN)
	_conferir(_focado("MENU_CLASSICO"), "a seta desce para Clássico")
	await _teclar(KEY_ENTER)
	_conferir(_focado("MENU_COMECAR"), "o teclado começa em Começar")
	await _teclar(KEY_UP)
	await _teclar(KEY_RIGHT)
	_conferir(_focado("SETA_MAIS"), "o teclado chega à seta de aumentar")
	await _teclar(KEY_ENTER)
	_conferir(tela.camada.adversarios == 3 and _botao("SETA_MAIS").disabled, "Enter na seta aumenta até 3")
	await _teclar(KEY_DOWN)
	if _focado("VOLTAR"):
		await _teclar(KEY_LEFT)
	_conferir(_focado("MENU_COMECAR"), "o teclado sai da seta cinza")
	await _teclar(KEY_ENTER)
	_conferir(tela.regras != null and tela.regras.maos.size() == 4 and tela.regras.modo == "classico", "Enter começa a partida")
	await _reabrir_menu()


func _testar_troca_de_idioma() -> void:
	await _abrir("configuracoes")
	for codigo in Idiomas.lista:
		await _clicar(Idiomas.lista[codigo].NOME)
		_conferir(Idiomas.atual() == codigo and tela.camada.atual == "configuracoes", "o botão escolhe %s sem sair da tela" % codigo)
		var voltar := _botao("VOLTAR")
		_conferir(voltar != null and voltar.atr(voltar.text) == Idiomas.lista[codigo].TEXTOS["VOLTAR"], "os textos mudam para %s" % codigo)
		for outro in Idiomas.lista:
			var fundo: StyleBoxFlat = tela.camada.botoes_idioma[outro].get_theme_stylebox("normal")
			_conferir((fundo.bg_color == Desenho.LATAO) == (outro == codigo), "só o idioma atual fica destacado: %s em %s" % [outro, codigo])
		# Como se o jogo abrisse de novo: vale o que está no arquivo.
		TranslationServer.set_locale("en" if codigo != "en" else "pt")
		Idiomas.carregar()
		_conferir(Idiomas.atual() == codigo, "a escolha de %s fica guardada" % codigo)
	await _reabrir_menu()


## Em cada idioma, toda tela cabe em 1280x720 e todo texto cabe no seu botão.
func _testar_tamanhos() -> void:
	tela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tela.size = Vector2(1280, 720)
	tela.camada._escolher_modo("critical")  # com as opções, é a tela mais cheia
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		for nome in tela.camada.telas:
			tela.camada._mostrar(nome)
			await _quadros()
			var coube: bool = await _ate(func() -> bool: return _fora_do_lugar(nome) == "")
			_conferir(coube, "%s em %s: %s" % [nome, codigo, _fora_do_lugar(nome)])
	tela.camada._mostrar("inicio")
	await _quadros()


## O primeiro problema da tela, ou "" quando tudo cabe.
func _fora_do_lugar(nome: String) -> String:
	# Fora da ajuda, os textos não podem chegar às cartas da direita.
	var area := Rect2(0, 0, 1280 if nome.begins_with("ajuda") else 695, 720)
	for no in tela.camada.telas[nome].find_children("*", "Control", true, false):
		if not (no is Label or no is Button or no is PanelContainer):
			continue
		if not area.encloses(no.get_global_rect()):
			return "não cabe na tela: %s %s" % [no.name if no is PanelContainer else no.text, no.get_global_rect()]
		if no is PanelContainer:
			continue
		if no.text.begins_with("MENU_") and no.atr(no.text) == no.text:
			return "falta traduzir " + no.text
		# O tamanho mínimo do botão segue o texto; o outro é o tamanho planejado.
		if no is Button and no.get_minimum_size().x > no.custom_minimum_size.x:
			return "texto mais largo que o botão: " + no.text
	return ""


func _testar_aparelho_em_pe() -> void:
	tela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tela.size = Vector2(1280, 2000)
	await _quadros()
	_conferir(tela.gire.visible and tela.gire.z_index > tela.camada.z_index, "em pé, o aviso cobre o menu")
	tela.size = Vector2(1280, 720)
	await _quadros()
	_conferir(not tela.gire.visible and tela.camada.atual == "inicio", "deitado, o menu volta")


func _mostrar_telas() -> void:
	tela.camada._escolher_modo("critical")
	for nome in ["jogadores", "modo", "adversarios", "configuracoes", "ajuda", "ajuda_critical", "inicio"]:
		tela.camada._mostrar(nome)
		await _esperar(1.8)

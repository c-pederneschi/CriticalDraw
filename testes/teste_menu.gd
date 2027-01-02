extends Node
## Testes do menu, com cliques, toques e teclas. No Godot, abra teste_menu.tscn e aperte F6.
## No fim mostra cada tela por um instante e fecha o jogo com o Voltar.
## Os botões são procurados pela chave do texto (veja idiomas/pt.gd), igual em todos os idiomas.

const Main := preload("res://main.tscn")
const Idiomas := preload("res://scripts/idiomas.gd")
const Opcoes := preload("res://scripts/opcoes.gd")
const Rede := preload("res://scripts/rede.gd")
const Desenho := preload("res://scripts/desenho.gd")
const QR := preload("res://scripts/qr.gd")
# Botões que levam do início até cada tela.
const CAMINHOS := {
	"jogadores": ["MENU_JOGAR"],
	"modo": ["MENU_JOGAR", "MENU_UM_JOGADOR"],
	"multijogador": ["MENU_JOGAR", "MENU_MULTIJOGADOR"],
	"entrar": ["MENU_JOGAR", "MENU_MULTIJOGADOR", "MENU_ENTRAR_SALA"],
	"adversarios": ["MENU_JOGAR", "MENU_UM_JOGADOR", "MENU_CRITICAL"],
	"tutoriais": ["MENU_TUTORIAIS"],
	"ajuda": ["MENU_COMO_JOGAR"],
	"ajuda_critical": ["MENU_COMO_JOGAR", "MENU_AJUDA_CRITICAL"],
	"ajuda_combo": ["MENU_COMO_JOGAR", "MENU_AJUDA_CRITICAL", "MENU_AJUDA_COMBO"],
	"ajuda_arena": ["MENU_COMO_JOGAR", "MENU_AJUDA_CRITICAL", "MENU_AJUDA_COMBO", "MENU_AJUDA_ARENA"],
	"ajuda_sobrevivencia": ["MENU_COMO_JOGAR", "MENU_AJUDA_CRITICAL", "MENU_AJUDA_COMBO", "MENU_AJUDA_ARENA", "MENU_AJUDA_SOBREVIVENCIA"],
	"configuracoes": ["MENU_CONFIGURACOES"],
}
# As telas por onde o Voltar passa, uma de cada vez.
const VOLTAS := {
	"adversarios": ["modo", "jogadores", "inicio"],
	"entrar": ["multijogador", "jogadores", "inicio"],
	"tutoriais": ["inicio"],
	"ajuda": ["inicio"],
	"ajuda_critical": ["ajuda", "inicio"],
	"ajuda_combo": ["ajuda_critical", "ajuda", "inicio"],
	"ajuda_arena": ["ajuda_combo", "ajuda_critical", "ajuda", "inicio"],
	"ajuda_sobrevivencia": ["ajuda_arena", "ajuda_combo", "ajuda_critical", "ajuda", "inicio"],
	"configuracoes": ["inicio"],
}

var tela
var certos := 0
var falhas := 0
var fechando := false


func _ready() -> void:
	var opcoes := ConfigFile.new()
	opcoes.load(Opcoes.ARQUIVO)
	tela = Main.instantiate()
	tela.sortear_ordem = false
	tela.conta.arquivo = "user://teste_conta.cfg"  # não mexe na conta de quem joga
	DirAccess.remove_absolute(tela.conta.arquivo)
	add_child(tela)
	tela.pausa = 30.0
	await _quadros()
	var idioma := Idiomas.atual()
	_testar_qr()
	await _testar_inicio()
	await _testar_voltar()
	await _testar_multijogador()
	await _testar_conta()
	await _testar_som()
	await _testar_partidas()
	await _testar_ondas()
	await _testar_setas()
	await _testar_escolhas()
	await _testar_toque()
	await _testar_teclado()
	await _testar_tutoriais()
	await _testar_troca_de_idioma()
	await _testar_volta_perdida()
	await _testar_video()
	await _testar_tamanhos()
	await _testar_aparelho_em_pe()
	# Deixa as opções de quem joga como estavam.
	opcoes.save(Opcoes.ARQUIVO)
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


## O gabarito veio de outro gerador de QR Code, feito por outras pessoas.
func _testar_qr() -> void:
	var linhas: Array = QR.criar("https://criticaldraw.onrender.com/?sala=2DR5").map(func(linha): return "".join(linha.map(func(ponto): return str(ponto))))
	_conferir("|".join(linhas) == "11111110010010110111001111111|10000010001111011011101000001|10111010111010011011001011101|10111010011100111010001011101|10111010001001110001001011101|10000010010001111001001000001|11111110101010101010101111111|00000000111011001100100000000|11101111101101010101111000100|00110100101101000100011001001|10101010110000100000000010111|00010000000101101110100000010|00000011100011111100011101011|01001000100110100000111001001|11011111010110000100001111011|11011000001011111101001111010|00001111001101111100111001011|01001101100101101100111001101|10011011010001100000101000011|01111000001101001100000101010|10100011011010011100111110000|00000000110111001100100010111|11111110110110000001101011011|10000010110011000110100011010|10111010100110001100111110010|10111010001101101111000010111|10111010111001101111100111001|10000010111111001101101010010|11111110111001111111101010011", "o QR Code é igual ao gabarito")
	_conferir(QR.criar("a".repeat(107)).is_empty(), "um texto grande demais não vira QR Code")
	var rede := Rede.new()
	rede.servidor = Rede.SERVIDOR
	rede.codigo = "2DR5"
	_conferir(rede.link() == "https://criticaldraw.onrender.com/?sala=2DR5", "o link leva ao site, com o código")
	rede.free()


func _reabrir_menu() -> void:
	tela.abrir_menu()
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
	var tem_servidor := false
	await _abrir("multijogador")
	_conferir(_botao("MENU_CRIAR_SALA") != null and not _botao("MENU_CRIAR_SALA").disabled, "dá para criar sala em qualquer aparelho")
	await _clicar("MENU_ENTRAR_SALA")
	_conferir(tela.camada.atual == "entrar", "abre a tela do código")
	tela.camada.paginas_sala.codigo.text = "abc"
	await _clicar("MENU_ENTRAR")
	_conferir(tela.camada.paginas_sala.aviso_entrar.text == "MENU_REDE_CODIGO", "código errado avisa")
	await _clicar("VOLTAR")
	_conferir(tela.camada.atual == "multijogador" and not tela.salas.rede.ligada, "Voltar desiste de entrar")
	await _clicar("MENU_CRIAR_SALA")
	_conferir(tela.camada.atual in ["conexao", "sala"] and tela.regras == null, "criar sala abre a sala direto")
	tela.salas.rede.abrir_ate = 3.0
	for i in 10:
		if tela.salas.rede.ligada or tela.camada.paginas_sala.texto_conexao.text == "MENU_REDE_SEM_SERVIDOR":
			break
		await _esperar(0.5)
	if tela.salas.rede.ligada:
		await _quadros()
		_conferir(tela.salas.rede.dono and tela.camada.paginas_sala.codigo_sala.text.length() == 4 and tela.camada.paginas_sala.codigo_sala.is_visible_in_tree(), "o código da sala aparece")
		_conferir(tela.salas.rede.pessoas.size() == 4 and tela.salas.rede.ajustes.modo == "critical", "com as configurações padrão")
		for apertado in [true, false]:
			var toque := InputEventMouseButton.new()
			toque.button_index = MOUSE_BUTTON_LEFT
			toque.pressed = apertado
			toque.position = tela.camada.paginas_sala.codigo_sala.get_global_rect().get_center()
			toque.global_position = toque.position
			get_viewport().push_input(toque, true)
		await _quadros()
		_conferir(tela.camada.paginas_sala.codigo_sala.get_selected_text() == tela.salas.rede.codigo and not tela.camada.paginas_sala.codigo_sala.editable, "um toque seleciona o código, sem deixar mudar")
		var guardado := DisplayServer.clipboard_get()
		await _clicar("COPIAR")
		_conferir(DisplayServer.clipboard_get() == tela.salas.rede.codigo and _botao("COPIADO") != null, "o botão copia o código da sala")
		await _clicar("CONVITE_BOTAO")
		tela.salas._sala_mudou()
		_conferir(tela.camada.atual == "convite" and tela.camada.paginas_sala.qr.texto.ends_with("?sala=" + tela.salas.rede.codigo), "o QR Code desta sala fica aberto mesmo se alguém entrar")
		await _clicar("CONVITE_COPIAR")
		_conferir(DisplayServer.clipboard_get() == tela.salas.rede.link(), "o botão copia o link da sala")
		await _clicar("MENU_SALA_VOLTAR")
		_conferir(tela.camada.atual == "sala", "volta do QR Code para a sala")
		DisplayServer.clipboard_set(guardado)  # devolve o que a pessoa tinha copiado
		await _clicar("MENU_SALA_MUDAR")
		_conferir(tela.camada.atual == "ajustes", "o botão abre as configurações")
		await _clicar("SALA_MENOS")
		await _clicar("MENU_CLASSICO")
		_conferir(await _ate(func(): return tela.salas.rede.pessoas.size() == 3 and tela.salas.rede.ajustes.modo == "classico") and _botao("MENU_ALVO_LIGADO") == null, "os botões mudam a sala, e o Clássico esconde as opções do Critical")
		await _clicar("MENU_SALA_VOLTAR")
		_conferir(tela.camada.atual == "sala" and tela.salas.rede.ligada, "volta para a mesma sala")
		tela.camada.paginas_sala.apelido.grab_focus()
		tela.camada.paginas_sala.apelido.text = "Lu"
		tela.camada.paginas_sala.apelido.text_changed.emit("Lu")
		_conferir(await _ate(func(): return tela.salas.rede.apelidos()[0] == "Lu"), "o nome vai sozinho, um pouco depois da última letra")
		tela.camada.paginas_sala.apelido.text = " Ana "
		tela.camada.paginas_sala.apelido.text_changed.emit(" Ana ")
		_conferir(await _ate(func(): return tela.salas.rede.apelidos()[0] == "Ana" and tela.camada.paginas_sala.lugares_sala.find_children("*", "Label", true, false).any(func(l): return l.text == Idiomas.texto("MENU_SALA_VOCE", {"jogador": "Ana"}))), "o nome escrito aparece na sala")
		tem_servidor = true
		tela.salas.rede.pessoas[0].pronto = true  # como se ainda faltasse alguém
		tela.salas._sala_mudou()
		_conferir(_botao("MENU_CANCELAR_PRONTO") != null, "Pronto fica marcado")
		_conferir(_botao("MENU_SALA_MUDAR").disabled, "pronto, o botão de configurações trava")
		tela.salas.rede.pessoas[0].pronto = false
		tela.salas._sala_mudou()
	else:
		print("MENU: sem o servidor das salas, só o aviso foi testado")
		_conferir(tela.camada.paginas_sala.texto_conexao.text == "MENU_REDE_SEM_SERVIDOR", "avisa quando não há servidor")
	await _clicar("VOLTAR")
	_conferir(tela.camada.atual == "multijogador" and not tela.salas.rede.ligada, "Voltar fecha a sala")
	if tem_servidor:
		await _clicar("MENU_CRIAR_SALA")
		await _ate(func(): return tela.camada.atual == "sala")
		await _clicar("MENU_PRONTO")
		_conferir(await _ate(func(): return tela.regras != null) and tela.regras.maos.size() == 4, "sozinho, Pronto já começa contra o computador")
	await _reabrir_menu()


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


## Uma partida que não existe mais: o botão de voltar some, e não só na próxima vez que o menu abrir.
func _testar_volta_perdida() -> void:
	await _reabrir_menu()
	var menu = tela.camada
	menu.oferecer_volta(true)
	_conferir(_botao("MENU_VOLTAR_PARTIDA") != null and menu.botao_volta.is_visible_in_tree(), "quem caiu vê o botão de voltar")
	tela.salas._perdeu_a_sala("MENU_REDE_PASSOU")
	menu.mostrar("inicio")
	_conferir(tela.camada == menu and not menu.botao_volta.visible, "sem a partida, ele some")
	await _reabrir_menu()


func _testar_video() -> void:
	await _abrir("configuracoes")
	var menu = tela.camada
	var video = menu.Video
	var antes := [video.tamanho, video.cheia, DisplayServer.window_get_size(), DisplayServer.window_get_position()]
	_conferir(video.tem() and menu.botao_tela_cheia != null and menu.linha_janela != null, "no computador há tela cheia e tamanho da janela")
	video.tamanho = video.TAMANHOS[0]
	menu.escrever_video()
	_conferir(menu.menor_janela.disabled and not menu.maior_janela.disabled, "no menor tamanho, só dá para aumentar")
	menu.maior_janela.pressed.emit()
	_conferir(menu.tamanho_janela.text == "1280 x 720" and menu.Opcoes.ler("video", "tamanho", null) == Vector2i(1280, 720), "a seta muda e guarda o tamanho: " + menu.tamanho_janela.text)
	menu.botao_tela_cheia.pressed.emit()
	_conferir(video.cheia and menu.botao_tela_cheia.text == "MENU_TELA_CHEIA_LIGADA" and menu.menor_janela.disabled, "tela cheia: sim")
	menu.botao_tela_cheia.pressed.emit()
	_conferir(not video.cheia and menu.botao_tela_cheia.text == "MENU_TELA_CHEIA_DESLIGADA", "tela cheia: não")
	video.tamanho = antes[0]
	video.cheia = antes[1]
	DisplayServer.window_set_size(antes[2])
	DisplayServer.window_set_position(antes[3])
	menu.Opcoes.guardar("video", "tamanho", null)
	menu.Opcoes.guardar("video", "cheia", null)
	await _reabrir_menu()


func _testar_partidas() -> void:
	for modo in ["critical", "arena", "classico"]:
		for quantidade in [1, 2, 3]:
			await _abrir("modo")
			await _clicar("MENU_" + modo.to_upper())
			await _escolher_quantidade(quantidade)
			await _clicar("MENU_COMECAR")
			_conferir(tela.camada == null and tela.regras != null and tela.regras.maos.size() == quantidade + 1, "partida %s contra %d" % [modo, quantidade])
			_conferir(tela.regras != null and tela.regras.modo == modo, "a partida contra %d recebe o modo %s" % [quantidade, modo])
			_conferir(tela.mao.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "a mão volta a aceitar o teclado")
			await _reabrir_menu()
			_conferir(tela.regras == null and tela.camada.atual == "inicio", "o menu abre de novo na tela inicial")


## Nas ondas não há adversários para escolher: a página muda, e a pessoa começa contra 1 bot.
func _testar_ondas() -> void:
	await _abrir("modo")
	await _clicar("MENU_SOBREVIVENCIA")
	var menu = tela.camada
	_conferir(menu.atual == "adversarios" and not menu.numero_adversarios.is_visible_in_tree() and menu.frase_adversarios.is_visible_in_tree(), "a Sobrevivência não pergunta quantos adversários")
	_conferir(menu.botoes_escolha.alvo_livre.is_visible_in_tree() and not menu.botoes_escolha.ajudar_outros.is_visible_in_tree(), "sozinho, não há a quem ajudar")
	var idioma := TranslationServer.get_locale()
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		await _quadros()
		for no in menu.telas.adversarios.find_children("*", "Button", true, false) + menu.telas.adversarios.find_children("*", "Label", true, false):
			_conferir(not no.is_visible_in_tree() or Rect2(0, 0, 695, 720).encloses(no.get_global_rect()), "a página das ondas cabe em %s: %s" % [codigo, no.get_global_rect()])
	TranslationServer.set_locale(idioma)
	await _quadros()
	await _clicar("MENU_COMECAR")
	_conferir(tela.regras != null and tela.regras.maos.size() == 2 and tela.regras.modo == "sobrevivencia" and tela.regras.onda == 1, "a Sobrevivência começa com 1 bot")
	await _reabrir_menu()
	await _abrir("modo")
	await _clicar("MENU_ARENA")
	_conferir(tela.camada.numero_adversarios.is_visible_in_tree() and tela.camada.botoes_escolha.ajudar_outros.is_visible_in_tree(), "nos outros modos, a escolha volta")
	await _reabrir_menu()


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
	var custo: int = tela.camada.escolhas.ajuste_custo
	await _abrir("adversarios")
	for i in 7:
		if not tela.camada.regua_custo.menos.disabled:
			await _clicar("CUSTO_MENOS")
	_conferir(tela.camada.escolhas.ajuste_custo == -3 and tela.camada.regua_custo.valor == -3, "a barra do custo desce até o fim")
	for i in 5:
		await _clicar("CUSTO_MAIS")
	await _clicar("MENU_COMECAR")
	_conferir(tela.regras != null and tela.regras.ajuste_custo == 2, "a partida recebe o custo escolhido")
	await _reabrir_menu()
	_conferir(tela.camada.escolhas.ajuste_custo == 2 and tela.camada.regua_custo.valor == 2, "o custo fica guardado")
	while tela.camada.escolhas.ajuste_custo != custo:
		tela.camada._mudar_custo(signi(custo - tela.camada.escolhas.ajuste_custo))


## Precisa do servidor: node testes/rede.js . testes/teste_menu.tscn
func _testar_conta() -> void:
	if not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("servidor=")):
		return
	var conta = tela.conta
	_conferir(_botao("CONTA").disabled and _botao("CONTA").text == Idiomas.texto("CONTA_EM_BREVE"), "por enquanto, a conta fica cinza")
	conta.em_breve = false
	await _reabrir_menu()
	var nome := "T%d" % (randi() % 100000000)
	_conferir(_botao("CONTA").text == Idiomas.texto("CONTA_CONVIDADO"), "sem conta, é convidado")
	await _clicar("CONTA")
	await _clicar("CONTA_CRIAR")
	tela.camada.paginas_conta.campo_nome.text = "x"
	await _clicar("CONTA_CRIAR")
	_conferir(await _ate_responder() and tela.camada.paginas_conta.avisos_conta.conta_criar.text == "CONTA_IDADE" and not conta.ligada(), "sem confirmar os 18 anos, não cria")
	_conferir(conta.pagina_privacidade().begins_with("http://127.0.0.1") and conta.pagina_privacidade().contains("/privacidade.html#") and _botao("CONTA_PRIVACIDADE") != null, "a página de privacidade está à mão")
	await _clicar("CONTA_MAIOR_NAO")
	await _clicar("CONTA_CRIAR")
	_conferir(await _ate_responder() and tela.camada.paginas_conta.avisos_conta.conta_criar.text == "CONTA_NOME_RUIM", "nome curto é recusado")
	tela.camada.paginas_conta.campo_nome.text = nome
	await _clicar("CONTA_CRIAR")
	_conferir(await _ate_responder() and conta.nome == nome and tela.camada.atual == "conta_chave", "cria a conta e mostra a chave")
	var chave: String = conta.chave
	_conferir(chave.length() == 16 and tela.camada.paginas_conta.textos_chave[0].text == conta.escrever_chave(chave), "a chave aparece com traços")
	_conferir(conta.ler_chave(" " + conta.escrever_chave(chave).to_lower()) == chave and conta.ler_chave("AB23") == "" and conta.ler_chave("O" + chave.substr(1)) == "", "lê a chave digitada")
	await _clicar("CONTA_ANOTEI")
	_conferir(tela.camada.atual == "conta_dentro", "depois de anotar, mostra a conta")
	await _reabrir_menu()
	_conferir(_botao("CONTA").text == nome, "o início mostra o nome da conta")
	var outro = conta.get_script().new()  # como se o jogo abrisse de novo
	outro.arquivo = conta.arquivo
	add_child(outro)
	_conferir(outro.nome == nome and outro.chave == chave, "o aparelho lembra da conta")
	outro.queue_free()
	await _clicar("CONTA")
	await _ate_responder()
	_conferir(tela.camada.atual == "conta_dentro" and conta.ligada(), "a conta conferida continua")
	await _clicar("CONTA_SAIR")
	await _clicar("CONTA_SAIR")
	_conferir(not conta.ligada() and not FileAccess.file_exists(conta.arquivo) and tela.camada.atual == "conta", "sair faz o aparelho esquecer a chave")
	await _clicar("CONTA_ENTRAR")
	tela.camada.paginas_conta.campo_chave.text = "2222-2222-2222-2222"
	await _clicar("MENU_ENTRAR")
	_conferir(await _ate_responder() and tela.camada.paginas_conta.avisos_conta.conta_entrar.text == "CONTA_NAO_ACHEI", "chave errada não entra")
	tela.camada.paginas_conta.campo_chave.text = conta.escrever_chave(chave).to_lower()
	await _clicar("MENU_ENTRAR")
	_conferir(await _ate_responder() and conta.nome == nome and tela.camada.atual == "conta_dentro", "entra com a chave")
	await _clicar("CONTA_EXCLUIR")
	_conferir(tela.camada.get_meta("primeiro").text == "VOLTAR", "o teclado não começa no botão de excluir")
	await _clicar("VOLTAR")
	_conferir(conta.ligada(), "voltar não exclui")
	await _clicar("CONTA_EXCLUIR")
	await _clicar("CONTA_EXCLUIR_SIM")
	_conferir(await _ate_responder() and not conta.ligada() and tela.camada.atual == "conta" and tela.camada.paginas_conta.avisos_conta.conta.text == "CONTA_EXCLUIDA", "exclui a conta")
	conta._guardar(nome, chave)  # como em outro aparelho, que ainda não sabe
	tela.camada.paginas_conta._abrir_conta()
	_conferir(await _ate_responder() and not conta.ligada() and tela.camada.paginas_conta.avisos_conta.conta.text == "CONTA_SUMIU", "descobre que a conta foi excluída")
	conta._guardar(nome, chave)
	var certo: String = conta.servidor
	conta.servidor = "ws://127.0.0.1:1/sala"
	tela.camada.paginas_conta._abrir_conta()
	await _ate_responder()
	_conferir(conta.ligada(), "sem servidor, a conta continua no aparelho")
	conta.servidor = certo
	conta.sair()
	conta.em_breve = true
	await _reabrir_menu()


func _ate_responder() -> bool:
	var fim := Time.get_ticks_msec() + 8000
	while tela.conta.ocupada and Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	await _quadros()
	return not tela.conta.ocupada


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
	_conferir(_focado("MENU_MULTIJOGADOR"), "a seta desce para Multijogador")
	await _teclar(KEY_UP)
	await _teclar(KEY_ENTER)
	_conferir(tela.camada.atual == "modo" and _focado("MENU_CRITICAL"), "o teclado começa em Critical")
	await _teclar(KEY_DOWN)
	_conferir(_focado("MENU_ARENA"), "a seta desce para Arena")
	await _teclar(KEY_DOWN)
	_conferir(_focado("MENU_SOBREVIVENCIA"), "a seta desce para Sobrevivência")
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
	var tinha: bool = tela.camada.paginas_sala.tem_leitor
	tela.camada.paginas_sala.tem_leitor = true  # como em um celular: a página de entrar fica mais cheia
	await _reabrir_menu()
	_conferir(tela.camada.telas.entrar.find_children("*", "Button", true, false).map(func(b): return b.text) == ["VOLTAR", "MENU_ENTRAR", "LEITOR_BOTAO"], "o código e o leitor ficam na mesma página")
	tela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tela.size = Vector2(1280, 720)
	tela.camada.paginas_sala.avisar_rede("MENU_REDE_SEM_SERVIDOR")
	tela.conta.nome = "WWWWWWWWWWWW"  # a conta com o nome mais largo
	tela.conta.chave = "WWWWWWWWWWWWWWWW"
	var cheia := Rede.new()  # sala cheia, com as frases mais longas
	cheia.codigo = "WWWW"
	cheia.conectada = true
	cheia.dono = true
	cheia.pessoas = [{"nome": "WWWWWWWWWWWW", "pronto": false, "falta": -1}, {"nome": "MMMMMMMMMMMM", "pronto": true, "falta": -1}, {"nome": "", "pronto": false, "falta": 200}, null]
	cheia.pessoas.append({"nome": "WWWWWWWWWWWW", "pronto": false, "falta": 200, "mesa": true})
	cheia.ajustes = {"modo": "critical", "alvo_livre": false, "ajudar_outros": false}
	tela.camada.paginas_sala.mostrar_conexao("MENU_REDE_SEM_SERVIDOR")
	tela.camada.escolher_modo("critical")  # com as opções, é a tela mais cheia
	for codigo in Idiomas.lista:
		TranslationServer.set_locale(codigo)
		tela.camada.paginas_sala.mostrar_sala(cheia)
		await _conferir_sala_maior(cheia, codigo)
		for nome in tela.camada.telas:
			tela.camada.mostrar(nome)
			await _quadros()
			var coube: bool = await _ate(func() -> bool: return _fora_do_lugar(nome) == "")
			_conferir(coube, "%s em %s: %s" % [nome, codigo, _fora_do_lugar(nome)])
		for aba in tela.camada.paginas_ajuda.abas:
			tela.camada.paginas_ajuda.abrir_tutoriais(aba)
			await _quadros()
			_conferir(await _ate(func() -> bool: return _fora_do_lugar("tutoriais") == ""), "tutoriais %s em %s: %s" % [aba, codigo, _fora_do_lugar("tutoriais")])
			for item in tela.camada.paginas_ajuda.abas[aba][1].get_children():
				for letreiro in item.find_children("*", "Label", true, false):
					_conferir(item.get_global_rect().grow(-3).encloses(letreiro.get_global_rect()), "o texto cabe no botão em %s: %s" % [codigo, letreiro.text])
		await _conferir_inicio_cheio(codigo)
	_conferir(tela.camada.sobre.text.contains(ProjectSettings.get_setting("application/config/version")), "a versão aparece no menu")
	cheia.free()
	tela.camada.paginas_sala.tem_leitor = tinha
	tela.conta.nome = ""
	tela.conta.chave = ""
	tela.camada.mostrar("inicio")
	await _quadros()


## As duas abas, e o Voltar que leva para onde a pessoa estava.
func _testar_tutoriais() -> void:
	tela.camada.mostrar("inicio")
	await _tocar("MENU_TUTORIAIS")
	var menu = tela.camada
	_conferir(menu.atual == "tutoriais" and menu.paginas_ajuda.aba == "classico", "Tutoriais abre no Clássico")
	_conferir(menu.paginas_ajuda.abas.classico[1].get_child_count() == 5 and menu.paginas_ajuda.abas.critical[1].get_child_count() == 8 and menu.paginas_ajuda.abas.arena[1].get_child_count() == 4 and menu.paginas_ajuda.abas.sobrevivencia[1].get_child_count() == 2, "cada modo tem a sua lista")
	await _tocar("MENU_CRITICAL")
	_conferir(menu.atual == "tutoriais" and menu.paginas_ajuda.aba == "critical" and menu.paginas_ajuda.abas.critical[1].visible and not menu.paginas_ajuda.abas.classico[1].visible, "a aba Critical troca a lista")
	await _tocar("VOLTAR")
	_conferir(menu.atual == "inicio", "Voltar vai para o início")
	menu.mostrar("ajuda_combo")
	await _quadros()
	await _tocar("MENU_TUTORIAIS")
	_conferir(menu.atual == "tutoriais" and menu.paginas_ajuda.aba == "critical", "a ajuda do Critical abre a aba dele")
	await _tocar("VOLTAR")
	_conferir(menu.atual == "ajuda_combo", "Voltar traz a página de ajuda de novo")
	menu.mostrar("inicio")
	await _quadros()


## O menu inicial de quem pode voltar a uma partida tem um botão a mais.
func _conferir_inicio_cheio(codigo: String) -> void:
	var menu = tela.camada.get_script().new()
	menu.conta = tela.conta
	menu.pode_voltar = true
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(menu)
	await _quadros()
	var livre := Rect2(0, menu.paginas_conta.botao_conta.get_global_rect().end.y, 695, 0)
	livre.end.y = 712
	for botao in menu.telas.inicio.find_children("*", "Button", true, false):
		_conferir(livre.encloses(botao.get_global_rect()), "início com a volta em %s: %s %s" % [codigo, botao.text, botao.get_global_rect()])
	_conferir(livre.encloses(menu.telas.inicio.get_child(0).get_global_rect()), "início com a volta em %s: o título" % codigo)
	menu.free()
	await _quadros()


## De 5 a 12 cartões na sala de espera, com os nomes mais largos.
func _conferir_sala_maior(cheia: Node, codigo: String) -> void:
	var poucas: Array = cheia.pessoas
	for lugares in [[8, 0], [8, 1], [8, 4]]:
		cheia.pessoas = []
		for i in lugares[0]:
			cheia.pessoas.append({"nome": "WWWWWWWWWWWW", "pronto": i % 2 == 0, "falta": 200 if i == 3 else -1} if i < 7 else null)
		for i in lugares[1]:
			cheia.pessoas.append({"nome": "WWWWWWWWWWWW", "pronto": false, "falta": 200, "mesa": true})
		tela.camada.paginas_sala.mostrar_sala(cheia)
		tela.camada.mostrar("sala")
		await _quadros()
		var coube: bool = await _ate(func() -> bool: return _fora_do_lugar("sala") == "")
		_conferir(coube, "sala com %s em %s: %s" % [lugares, codigo, _fora_do_lugar("sala")])
	cheia.pessoas = poucas
	tela.camada.paginas_sala.mostrar_sala(cheia)


## O primeiro problema da tela, ou "" quando tudo cabe.
func _fora_do_lugar(nome: String) -> String:
	# Fora da ajuda, os textos não podem chegar às cartas da direita.
	var area := Rect2(0, 0, 1280 if nome.begins_with("ajuda") or nome in ["tutoriais", "sala", "convite", "entrar"] else 695, 720)
	for no in tela.camada.telas[nome].find_children("*", "Control", true, false):
		if not (no is Label or no is Button or no is PanelContainer):
			continue
		if not area.encloses(no.get_global_rect()):
			return "não cabe na tela: %s %s" % [no.name if no is PanelContainer else no.text, no.get_global_rect()]
		if no is PanelContainer:
			continue
		if RegEx.create_from_string("^[A-Z]+(_[A-Z0-9]+)+$").search(no.text) != null and no.atr(no.text) == no.text:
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
	tela.camada.escolher_modo("critical")
	for nome in ["jogadores", "multijogador", "entrar", "sala", "convite", "ajustes", "modo", "adversarios", "configuracoes", "tutoriais", "ajuda", "ajuda_critical", "ajuda_combo", "ajuda_arena", "ajuda_sobrevivencia", "inicio"]:
		tela.camada.mostrar(nome)
		await _esperar(1.8)

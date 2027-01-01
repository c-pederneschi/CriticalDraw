extends Node
## As páginas da conta opcional. Sem ela, a pessoa joga como convidada. Quem fala com o servidor é conta.gd.

const Menu := preload("res://scripts/menu.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Conta := preload("res://scripts/conta.gd")
const Pecas := preload("res://scripts/pecas.gd")
const PecasMenu := preload("res://scripts/pecas_menu.gd")

var menu: Menu
var botao_conta: Button
var campo_nome := LineEdit.new()
var campo_chave := LineEdit.new()
var maior := false  # confirmou ter 18 anos, para criar a conta
var botao_maior: Button
var avisos_conta := {}  # tela -> recado do servidor
var nomes_conta := {}  # tela -> título com o nome da conta
var textos_chave: Array[Label] = []
var botao_copiar: Button
var botoes_conta: Array[Button] = []  # falam com o servidor: param enquanto ele não responde


func _init(dono: Menu) -> void:
	menu = dono


## Na tela inicial, no canto de cima. Leva à conta.
func criar_botao_conta() -> void:
	botao_conta = PecasMenu.criar_botao(menu, "", _abrir_conta, Vector2(320, 66))
	botao_conta.position = Vector2(16, 16)
	botao_conta.add_theme_font_size_override("font_size", 24)
	botao_conta.name = "CONTA"
	botao_conta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # pode ser o nome da pessoa
	botao_conta.clip_text = true


func criar() -> void:
	var coluna := menu.criar_coluna("conta", 24)
	coluna.add_child(Pecas.criar_texto("CONTA_TITULO", 48))
	coluna.add_child(PecasMenu.criar_frase("CONTA_FRASE", 580))
	coluna.set_meta("primeiro", PecasMenu.criar_opcao(coluna, "CONTA_CRIAR", "CONTA_CRIAR_FRASE", _abrir_campo.bind("conta_criar", campo_nome)))
	PecasMenu.criar_opcao(coluna, "CONTA_ENTRAR", "CONTA_ENTRAR_FRASE", _abrir_campo.bind("conta_entrar", campo_chave))
	avisos_conta.conta = _criar_aviso_conta(coluna)
	PecasMenu.criar_botao(coluna, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO)

	coluna = menu.criar_coluna("conta_criar", 20)
	coluna.add_child(Pecas.criar_texto("CONTA_CRIAR", 48))
	coluna.add_child(PecasMenu.criar_frase("CONTA_NOME_FRASE", 580))
	campo_nome.max_length = menu.MAIOR_NOME
	_por_campo(coluna, campo_nome, 36, func(): menu.conta.criar(campo_nome.text, maior))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	botao_maior = PecasMenu.criar_botao(linha, "CONTA_MAIOR_NAO", _confirmar_idade, Vector2(360, 70))
	PecasMenu.criar_botao(linha, "CONTA_PRIVACIDADE", func(): OS.shell_open(menu.conta.pagina_privacidade()), Vector2(200, 70))
	_por_botoes(coluna, "conta_criar", "CONTA_CRIAR", func(): menu.conta.criar(campo_nome.text, maior))

	coluna = menu.criar_coluna("conta_entrar", 20)
	coluna.add_child(Pecas.criar_texto("CONTA_ENTRAR", 48))
	coluna.add_child(PecasMenu.criar_frase("CONTA_CHAVE_PEDIR", 580))
	campo_chave.max_length = 40
	campo_chave.placeholder_text = "AB23-CD45-EF67-GH89"
	_por_campo(coluna, campo_chave, 32, func(): menu.conta.entrar(campo_chave.text))
	_por_botoes(coluna, "conta_entrar", "MENU_ENTRAR", func(): menu.conta.entrar(campo_chave.text))

	coluna = menu.criar_coluna("conta_dentro", 20)
	_criar_nome_conta(coluna, "conta_dentro")
	coluna.set_meta("primeiro", PecasMenu.criar_botao(coluna, "CONTA_VER_CHAVE", menu.mostrar.bind("conta_chave"), Vector2(360, 76), true))
	PecasMenu.criar_botao(coluna, "CONTA_SAIR", menu.mostrar.bind("conta_sair"), Vector2(360, 70))
	PecasMenu.criar_botao(coluna, "CONTA_EXCLUIR", menu.mostrar.bind("conta_excluir"), Vector2(360, 70))
	avisos_conta.conta_dentro = _criar_aviso_conta(coluna)
	PecasMenu.criar_botao(coluna, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO)

	coluna = menu.criar_coluna("conta_chave", 20)
	coluna.add_child(Pecas.criar_texto("CONTA_CHAVE", 48))
	_criar_texto_chave(coluna)
	coluna.add_child(PecasMenu.criar_frase("CONTA_CHAVE_AVISO", 580))
	botao_copiar = PecasMenu.criar_botao(coluna, "CONTA_COPIAR", _copiar_chave, Vector2(360, 70))
	coluna.set_meta("primeiro", PecasMenu.criar_botao(coluna, "CONTA_ANOTEI", menu.voltar, Vector2(360, 76), true))

	coluna = menu.criar_coluna("conta_sair", 20)
	coluna.add_child(Pecas.criar_texto("CONTA_SAIR", 48))
	coluna.add_child(PecasMenu.criar_frase("CONTA_SAIR_FRASE", 580))
	_criar_texto_chave(coluna)
	_por_botoes(coluna, "conta_sair", "CONTA_SAIR", func(): menu.conta.sair())

	coluna = menu.criar_coluna("conta_excluir", 20)
	_criar_nome_conta(coluna, "conta_excluir")
	coluna.add_child(PecasMenu.criar_frase("CONTA_EXCLUIR_FRASE", 580))
	_por_botoes(coluna, "conta_excluir", "CONTA_EXCLUIR_SIM", func(): menu.conta.excluir())
	# O teclado começa no Voltar, para ninguém sair ou excluir sem querer.
	for nome in ["conta_sair", "conta_excluir"]:
		menu.telas[nome].set_meta("primeiro", menu.telas[nome].get_meta("voltar"))
	menu.conta.respondeu.connect(_conta_respondeu)
	menu.conta.mudou.connect(_conta_mudou)
	menu.conta.demorando.connect(_avisar_conta.bind("MENU_REDE_DEMORA"))


func _por_campo(coluna: Control, campo: LineEdit, letra: int, acao: Callable) -> void:
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	PecasMenu.preparar_campo(campo, Vector2(480, 76), letra)
	campo.text_submitted.connect(func(_texto): _falar_conta(acao))
	coluna.add_child(campo)


func _por_botoes(coluna: Control, tela: String, texto: String, acao: Callable) -> void:
	avisos_conta[tela] = _criar_aviso_conta(coluna)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	var botao := PecasMenu.criar_botao(baixo, texto, _falar_conta.bind(acao), Vector2(340, 80), true)
	botoes_conta.append(botao)
	coluna.set_meta("primeiro", botao)
	var volta := PecasMenu.criar_botao(baixo, "VOLTAR", menu.voltar, PecasMenu.BOTAO_PEQUENO)
	volta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coluna.set_meta("voltar", volta)


func _criar_aviso_conta(coluna: Control) -> Label:
	var aviso := PecasMenu.criar_frase("", 580)
	aviso.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(aviso)
	return aviso


func _criar_nome_conta(coluna: Control, tela: String) -> void:
	nomes_conta[tela] = Pecas.criar_texto("", 36)
	nomes_conta[tela].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # tem o nome da pessoa
	coluna.add_child(nomes_conta[tela])


func _criar_texto_chave(coluna: Control) -> void:
	var placa := PecasMenu.criar_placa(Desenho.NOITE, Desenho.LATAO, 24, 8)
	placa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	coluna.add_child(placa)
	var letreiro := Pecas.criar_texto("", 34)
	letreiro.add_theme_color_override("font_color", Desenho.LUZ)
	letreiro.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	placa.add_child(letreiro)
	textos_chave.append(letreiro)


func _abrir_conta() -> void:
	menu.mostrar("conta_dentro" if menu.conta.ligada() else "conta")
	menu.conta.conferir()


func _confirmar_idade() -> void:
	maior = not maior
	botao_maior.text = "CONTA_MAIOR_SIM" if maior else "CONTA_MAIOR_NAO"


func _abrir_campo(tela: String, campo: LineEdit) -> void:
	maior = true
	_confirmar_idade()  # começa sempre em "não"
	campo.text = ""
	menu.mostrar(tela)
	campo.grab_focus()


func _falar_conta(acao: Callable) -> void:
	if menu.conta.ocupada:
		return
	_avisar_conta("MENU_CONECTANDO")
	acao.call()
	escrever_conta(false)


func _avisar_conta(texto: String) -> void:
	if avisos_conta.has(menu.atual):
		avisos_conta[menu.atual].text = texto


## Escreve o nome e a chave nas telas. Ao trocar de tela, os recados antigos somem.
func escrever_conta(limpar := true) -> void:
	if menu.conta == null or botao_copiar == null:  # as telas da conta ainda estão sendo criadas
		return
	botao_conta.text = menu.conta.nome if menu.conta.ligada() else Idiomas.texto("CONTA_CONVIDADO")
	if menu.conta.em_breve:
		botao_conta.text = Idiomas.texto("CONTA_EM_BREVE")
	botao_conta.disabled = menu.conta.em_breve
	nomes_conta.conta_dentro.text = Idiomas.texto("CONTA_OLA", {"nome": menu.conta.nome})
	nomes_conta.conta_excluir.text = Idiomas.texto("CONTA_EXCLUIR_TITULO", {"nome": menu.conta.nome})
	for letreiro in textos_chave:
		letreiro.text = Conta.escrever_chave(menu.conta.chave)
	for botao in botoes_conta:
		botao.disabled = menu.conta.ocupada
	if limpar:
		botao_copiar.text = "CONTA_COPIAR"
		for tela in avisos_conta:
			avisos_conta[tela].text = ""


func _copiar_chave() -> void:
	botao_copiar.text = "CONTA_COPIADA" if await menu.copiar(Conta.escrever_chave(menu.conta.chave)) else "COPIAR_FALHOU"


## A pessoa pode ter saído da tela enquanto esperava: só troca de tela se ela ainda está na conta.
func _conta_respondeu(acao: String, motivo: String) -> void:
	escrever_conta(false)
	if not menu.atual.begins_with("conta"):
		return
	if motivo == "" and acao == "criar":
		menu.mostrar("conta_chave")  # é a hora de anotar
	elif motivo == "" and acao == "entrar":
		menu.mostrar("conta_dentro")
	elif motivo == "" and acao == "excluir":
		_avisar_conta("CONTA_EXCLUIDA")
	elif motivo == "NAO_ACHEI" and acao in ["conferir", "excluir"]:
		_avisar_conta("CONTA_SUMIU")
	elif acao != "conferir":  # a conferência é silenciosa: sem internet, a conta continua no aparelho
		_avisar_conta("CONTA_" + motivo)


func _conta_mudou() -> void:
	escrever_conta(false)
	if not menu.conta.ligada() and menu.atual.begins_with("conta_"):
		menu.mostrar("conta")

extends Node
## Salva um print de cada tela do jogo, para o autor desenhar por cima e pedir ajustes.
## Uso: node testes/exportar_prints.js
## Cada foto monta a própria situação, com cartas, dados e nomes sempre iguais. Nada usa a internet.

const Main := preload("res://main.tscn")
const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const Rede := preload("res://scripts/rede.gd")
const Visao := preload("res://scripts/visao.gd")
const NUMERO := Carta.Tipo.NUMERO
const MAIS_DOIS := Carta.Tipo.MAIS_DOIS
const BLOCK := Carta.Tipo.BLOQUEIO
const REVERSE := Carta.Tipo.INVERTER
const CORINGA := Carta.Tipo.CORINGA
const MAIS_QUATRO := Carta.Tipo.MAIS_QUATRO
const ROBOS := ["", "Bia", "Caio", "Duda", "Téo", "Ivo", "Lia", "Noé"]
const SALA := ["Você", "Rafa", "Nico", "Malu"]  # nomes de pessoas, em vez de computadores
const PARADO := 100000.0  # o computador não joga sozinho enquanto a foto espera
# Quando tirar a foto, em segundos depois da jogada.
const NO_AVISO := Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.LER * 0.6
const DADO_RODANDO := Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.DADO * 0.45
const DADO_PAROU := Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.DADO + Ritmo.LER_DADO * 0.8
const NA_REACAO := Ritmo.REACAO * 0.6
const MENU := 1.2

var destino := ""
var tela
var regras


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # as fotos continuam com o tutorial congelado
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("destino="):
			destino = arg.trim_prefix("destino=")
	tela = Main.instantiate()
	tela.sortear_ordem = false
	tela.process_mode = PROCESS_MODE_PAUSABLE
	add_child(tela)
	TranslationServer.set_locale("pt")
	await _esperar(1.0)  # as cartas são pintadas uma vez, no começo
	await _menu()
	await _conta()
	await _salas()
	await _navegador()
	await _partidas()
	await _ondas()
	await _mana_roxa()
	await _magias()
	await _janelas()
	await _avisos()
	await _fins()
	await _tutoriais()
	await _ordem()
	print("EXPORTADO")
	get_tree().quit()


# --- Ferramentas ---

func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _ate(condicao: Callable, nome: String) -> void:
	for i in 60 * 30:
		if condicao.call():
			return
		await get_tree().process_frame
	push_error("FALHOU: não chegou em " + nome)


func _foto(nome: String, espera: float) -> void:
	await _esperar(espera)
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	imagem.convert(Image.FORMAT_RGB8)
	if imagem.save_png(destino.path_join(nome + ".png")) != OK:
		push_error("FALHOU: não salvou " + nome)
	# Uma tela vazia tem quase só uma cor.
	var tons := {}
	for x in range(0, imagem.get_width(), 20):
		for y in range(0, imagem.get_height(), 20):
			tons[imagem.get_pixel(x, y).to_html()] = true
	if tons.size() < 5:
		push_error("FALHOU: imagem em branco: " + nome)


func _carta(cor: int, tipo: int) -> Carta:
	return Carta.new(cor, tipo)


func _num(cor: int, numero: int) -> Carta:
	return Carta.new(cor, NUMERO, numero)


func _sete_cartas() -> Array:
	return [_num(0, 7), _num(1, 6), _carta(1, MAIS_DOIS), _carta(2, BLOCK), _carta(3, REVERSE), _carta(4, CORINGA), _carta(4, MAIS_QUATRO)]


func _abrir_menu(nome := "inicio") -> void:
	seed(7)
	tela.abrir_menu()
	if nome != "inicio":
		tela.camada.mostrar(nome)


## Uma partida parada na sua vez. "mudar" recebe as regras, para mudar algo antes de aparecer.
func _montar(quantos: int, modo: String, mao := [], mudar := Callable()) -> void:
	seed(7)
	tela.pausa = PARADO
	tela.salas.rede._soltar()
	tela.nova_partida(quantos, modo, {})
	tela.partida += 1  # a partida sorteada não continua
	regras = tela.regras
	regras.sorteio.seed = 7
	regras.robos = ROBOS.slice(0, quantos + 1)
	regras.nomes = Visao.nomes(range(quantos + 1).map(func(i): return 1 if i == 0 else 0), 0, [], [], regras.robos)
	regras.maos[0] = mao if not mao.is_empty() else _sete_cartas()
	for j in range(1, quantos + 1):
		regras.maos[j] = range([5, 7, 3, 6, 4, 8, 2][j - 1]).map(func(i): return _num(2, i + 1))
	regras.descarte = [_num(3, 5), _num(0, 5)]
	regras.cor_ativa = 0
	regras.vez = 0
	regras.falta_rolar = false
	regras.dado_da_vez = 0
	if modo != "classico":
		for j in quantos + 1:
			regras.vida[j] = [34, 26, 40, 15, 31, 22, 38, 9][j]
			regras.energia[j] = [32, 20, 28, 12, 36, 8, 24, 16][j]
			regras.escudo[j] = [8, 0, 14, 5, 0, 20, 10, 0][j]
	tela.historico.clear()
	tela.cores_do_historico.clear()
	tela.revisao.limpar()
	if mudar.is_valid():
		mudar.call()
	regras._contar("JOGOU", quantos, {"carta": regras.descarte[0]})
	regras._contar("COMPROU", 1)
	regras._contar("JOGOU", quantos, {"carta": regras.descarte[1]})
	tela.avisos.eventos.clear()
	tela.efeitos.limpar()
	tela.comprando = false
	tela.barras_antes = []
	tela.ultima_mostrada = null
	tela.vez_mostrada = -1
	tela.quantidades = regras.maos.map(func(m): return m.size())
	tela.atualizar()


## O mesmo, já com a mão arrumada, pronto para jogar uma carta.
func _pronta(quantos: int, modo: String, mao := [], mudar := Callable()) -> void:
	_montar(quantos, modo, mao, mudar)
	await _esperar(2.5)
	tela.livre_em = 0


func _jogar(carta: Carta, cor := -1, alvo := -1) -> void:
	tela.livre_em = 0
	tela.agir(regras.jogar.bind(carta, cor, alvo))


# --- Menu ---

func _menu() -> void:
	_abrir_menu()
	await _foto("01-menu-inicial", MENU)
	_guardar_lugar()
	_abrir_menu()
	await _foto("02-menu-inicial-voltar-para-a-partida", MENU)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tela.salas.rede.arquivo))
	_abrir_menu("jogadores")
	await _foto("03-quem-vai-jogar", MENU)
	_abrir_menu("modo")
	await _foto("04-escolha-do-modo", MENU)
	tela.camada.escolher_modo("classico")
	await _foto("05-adversarios-classico", 0.3)
	tela.camada.escolher_modo("critical")
	await _foto("06-adversarios-critical", 0.3)
	tela.camada.escolher_modo("arena")
	await _foto("108-adversarios-arena", 0.3)
	tela.camada.escolher_modo("sobrevivencia")
	await _foto("113-comecar-sobrevivencia", 0.3)
	_abrir_menu("configuracoes")
	await _foto("07-configuracoes", MENU)
	_abrir_menu("ajuda")
	await _foto("08-ajuda-como-jogar", MENU)
	_abrir_menu("ajuda_critical")
	await _foto("09-ajuda-modo-critical", MENU)
	_abrir_menu("ajuda_combo")
	await _foto("19-ajuda-mana-roxa-e-combo", MENU)
	_abrir_menu("ajuda_arena")
	await _foto("109-ajuda-modo-arena", MENU)
	_abrir_menu("ajuda_sobrevivencia")
	await _foto("114-ajuda-modo-sobrevivencia", MENU)
	_abrir_menu("inicio")
	tela.camada.paginas_ajuda.abrir_tutoriais("classico")
	await _foto("106-tutoriais-classico", MENU)
	tela.camada.paginas_ajuda.abrir_tutoriais("critical")
	await _foto("107-tutoriais-critical", MENU)
	tela.camada.paginas_ajuda.abrir_tutoriais("arena")
	await _foto("110-tutoriais-arena", MENU)
	tela.camada.paginas_ajuda.abrir_tutoriais("sobrevivencia")
	await _foto("115-tutoriais-sobrevivencia", MENU)


## Como se a pessoa tivesse caído de uma sala há pouco.
func _guardar_lugar() -> void:
	var guardado := ConfigFile.new()
	guardado.set_value("sala", "lugar", "AB23 ficha %d" % int(Time.get_unix_time_from_system()))
	guardado.save(tela.salas.rede.arquivo)


## As contas ainda estão "em breve": aqui elas aparecem como vão ficar.
func _conta() -> void:
	tela.conta.em_breve = false
	_abrir_menu("conta")
	await _foto("10-conta-sem-entrar", MENU)
	tela.camada.paginas_conta._abrir_campo("conta_criar", tela.camada.paginas_conta.campo_nome)
	await _foto("11-conta-criar", 0.3)
	tela.camada.paginas_conta.campo_nome.text = "Estrela"
	tela.camada.paginas_conta.campo_nome.caret_column = 7
	tela.camada.paginas_conta._avisar_conta("CONTA_NOME_USADO")
	await _foto("12-conta-criar-com-aviso", 0.3)
	tela.camada.paginas_conta._abrir_campo("conta_entrar", tela.camada.paginas_conta.campo_chave)
	await _foto("13-conta-entrar-com-a-chave", 0.3)
	tela.conta.nome = "Estrela"
	tela.conta.chave = "AB23CD45EF67GH89"
	_abrir_menu()
	await _foto("14-menu-inicial-com-conta", MENU)
	for dados in [["conta_dentro", "15-conta-aberta"], ["conta_chave", "16-conta-sua-chave"], ["conta_sair", "17-conta-sair"], ["conta_excluir", "18-conta-excluir"]]:
		tela.camada.mostrar(dados[0])
		await _foto(dados[1], 0.3)
	tela.conta.nome = ""
	tela.conta.chave = ""
	tela.conta.em_breve = true


# --- Salas ---

func _pessoa(nome: String, pronto := false, falta := -1, mesa := false) -> Dictionary:
	return {"nome": nome, "pronto": pronto, "falta": falta, "mesa": mesa}


## Uma sala de mentira: só os dados que a tela mostra, sem conexão.
func _sala(pessoas: Array, lugar: int) -> Node:
	var sala := Rede.new()
	sala.servidor = Rede.SERVIDOR
	sala.codigo = "AB23"
	sala.conectada = true
	sala.lugar = lugar
	sala.dono = lugar == 0
	sala.pessoas = pessoas
	sala._contado_em = sala._agora()
	sala.ajustes = {"modo": "critical", "alvo_livre": true, "ajudar_outros": true, "ajuste_custo": 1}
	return sala


func _mostrar_sala(sala: Node) -> void:
	_abrir_menu("sala")
	tela.camada.paginas_sala.apelido.text = sala.pessoas[sala.lugar].nome
	tela.camada.paginas_sala.mostrar_sala(sala)
	sala.free()


func _salas() -> void:
	_abrir_menu("multijogador")
	await _foto("20-multijogador", MENU)
	tela.camada.paginas_sala._abrir_entrar()
	await _foto("21-entrar-em-uma-sala", 0.3)
	tela.camada.paginas_sala.codigo.text = "XY99"
	tela.camada.paginas_sala.avisar_rede("MENU_REDE_FALHOU")
	await _foto("22-entrar-em-uma-sala-com-aviso", 0.3)
	tela.camada.paginas_sala.tem_leitor = true
	_abrir_menu("entrar")
	await _foto("23-entrar-em-uma-sala-no-celular", MENU)
	tela.camada.paginas_sala.tem_leitor = false
	_abrir_menu()
	tela.camada.paginas_sala.mostrar_conexao("MENU_CONECTANDO")
	await _foto("24-conexao-conectando", MENU)
	tela.camada.paginas_sala.mostrar_conexao("MENU_REDE_DEMORA")
	await _foto("25-conexao-servidor-demora", 0.3)
	tela.camada.paginas_sala.mostrar_conexao("MENU_REDE_SEM_SERVIDOR")
	await _foto("26-conexao-sem-servidor", 0.3)
	tela.camada.paginas_sala.mostrar_conexao("MENU_REDE_FECHOU")
	await _foto("27-conexao-a-sala-fechou", 0.3)
	_mostrar_sala(_sala([_pessoa("Lua"), _pessoa("Rafa", true), null, null], 0))
	await _foto("28-sala-de-espera-criador", MENU)
	tela.camada.mostrar("convite")
	await _foto("29-sala-de-espera-qr-code", 0.3)
	tela.camada.mostrar("ajustes")
	await _foto("30-sala-configuracoes-critical", 0.3)
	tela.camada.paginas_sala.ajustes.modo = "classico"
	tela.camada.paginas_sala._escrever_ajustes()
	await _foto("31-sala-configuracoes-classico", 0.3)
	tela.camada.paginas_sala._mudar_ajuste("modo", "sobrevivencia")
	await _foto("116-sala-configuracoes-sobrevivencia", 0.3)
	var ondas := _sala([_pessoa("Lua"), _pessoa("Rafa", true), _pessoa("Nico"), null], 0)
	ondas.ajustes.modo = "sobrevivencia"
	_mostrar_sala(ondas)
	await _foto("117-sala-de-espera-sobrevivencia", MENU)
	_mostrar_sala(_sala([_pessoa("Lua"), _pessoa("Rafa"), _pessoa("Nico", true), null], 1))
	await _foto("32-sala-de-espera-convidado", MENU)
	_mostrar_sala(_sala([_pessoa("Lua", true), _pessoa("Rafa"), null, null], 0))
	await _foto("33-sala-de-espera-pronto", MENU)
	_mostrar_sala(_sala([_pessoa("Lua", true), _pessoa("Rafa"), _pessoa("Nico", true), _pessoa("Malu", false, 200), _pessoa("Gil", true), _pessoa("Cora"), _pessoa("Davi", true), null, _pessoa("Televisão", true, -1, true)], 1))
	await _foto("34-sala-de-espera-8-lugares-e-mesa", MENU)
	_mostrar_sala(_sala([_pessoa("Lua"), _pessoa("Rafa", true), null, null, _pessoa("Televisão", false, -1, true)], 4))
	await _foto("35-sala-de-espera-so-assistir", MENU)


# --- Partida ---

func _partidas() -> void:
	for modo in ["classico", "critical"]:
		var casa := 40 if modo == "classico" else 43
		var i := 0
		for quantos in [1, 3, 7]:
			_montar(quantos, modo)
			await _foto("%d-partida-%s-%s" % [casa + i, modo, ["1-adversario", "3-adversarios", "8-jogadores"][i]], 2.5)
			i += 1
	_montar(3, "critical", [], func():
		regras.energia[0] = 54
		regras.energia[2] = 48)
	await _foto("46-partida-critical-energia-roxa", 2.5)
	_montar(3, "critical", [], func(): regras.vez = 2)
	await _foto("47-partida-vez-do-adversario", 2.5)
	_montar(3, "classico", [_num(0, 7), _num(1, 6), _carta(1, MAIS_DOIS), _carta(2, REVERSE)], func():
		regras.descarte = [_carta(0, MAIS_DOIS), _carta(3, MAIS_DOIS)]
		regras.cor_ativa = 3
		regras.acumulado = 4)
	await _foto("48-partida-pilha-de-mais-2", 2.5)
	_montar(3, "classico", [_num(1, 6), _num(2, 8), _num(0, 9)], func(): regras.comprada = regras.maos[0][2])
	await _foto("49-partida-carta-comprada-serve", 2.5)
	var muitas := []
	for cor in 4:
		for numero in 5:
			muitas.append(_num(cor, numero + 2))
	_montar(3, "critical", muitas)
	await _foto("50-partida-mao-com-20-cartas", 4.0)
	_montar(3, "critical", [], func():
		regras.vida[2] = 0
		regras.energia[2] = 0
		regras.escudo[2] = 0
		regras.maos[2] = []
		regras.maos[3] = [_num(2, 1)])
	await _foto("51-partida-adversario-eliminado-e-ultima-carta", 2.5)
	_montar_mesa()
	await _foto("52-tela-de-mesa", 2.5)
	_montar(3, "critical", [], func():
		regras.vez = 1
		regras.nomes = SALA)
	await _faltar(1, "53-partida-esperando-quem-caiu")
	_montar(3, "critical", [], func(): regras.nomes = SALA)
	await _faltar(0, "54-partida-voce-sem-conexao")
	tela.salas.rede._soltar()
	_montar(3, "critical")
	for vez in 5:
		var seis := _num(1, 6)
		regras._contar("JOGOU", 1, {"carta": seis, "cor": 1})
		regras._contar("ROLOU_ENERGIA", 1, {"total": 9 + vez})
		regras._contar("JOGOU", 2, {"carta": _num(0, vez + 1), "cor": 0})
		regras._contar("USOU_EFEITO", 2, {"alvo": 3})
		regras._contar("ROLOU_DANO", 3, {"total": 8 + vez})
		regras._contar("JOGOU_COR", 0, {"carta": _carta(4, CORINGA), "cor": vez % 4})
	tela.atualizar()
	tela.abrir_historico()
	await _foto("55-historico", 2.5)
	tela.revisao.esconder()
	# O aviso de girar o aparelho cobre tudo. Aqui ele aparece com a tela deitada, para caber no print.
	tela.gire.visible = true
	await _foto("56-gire-o-aparelho", 0.3)
	tela.gire.visible = false


## Sobrevivência com "pessoas" pessoas contra estes bots.
func _montar_ondas(pessoas: int, bots: int) -> void:
	seed(7)
	tela.pausa = PARADO
	tela.salas.rede._soltar()
	tela.nova_partida(pessoas - 1, "sobrevivencia", {})
	tela.partida += 1
	regras = tela.regras
	while regras.maos.size() < pessoas + bots:
		regras._chegar_bot(25)
	regras.nomes = ["Lua", "Rafa", "Nico", "Malu"].slice(0, pessoas)
	for i in bots:
		regras.nomes.append(Visao.nome_do_robo(i + 1))
	regras.nomes[0] = "Você"
	for j in regras.maos.size():
		regras.vida[j] = ceili(regras.vida_maxima[j] * [0.85, 0.65, 1.0, 0.4, 0.6, 0.9, 0.25, 0.75][j % 8])
		regras.energia[j] = [32, 20, 28, 12, 36, 8, 24, 16][j % 8]
		regras.escudo[j] = [8, 0, 14, 5, 0, 10, 6, 0][j % 8]
		if j > 0:
			regras.maos[j] = range(3 + j % 5).map(func(i): return _num(2, i + 1))
	regras.maos[0] = _sete_cartas()
	regras.descarte = [_num(3, 5), _num(0, 5)]
	regras.cor_ativa = 0
	regras.vez = 0
	regras.falta_rolar = false
	regras.onda = 3
	regras.derrotados = 5
	regras.jogadas = 40
	regras.quedas = [36]
	tela.historico.clear()
	tela.cores_do_historico.clear()
	tela.revisao.limpar()
	tela.avisos.eventos.clear()
	tela.efeitos.limpar()
	tela.barras_antes = []
	tela.ultima_mostrada = null
	tela.vez_mostrada = -1
	tela.quantidades = regras.maos.map(func(m): return m.size())
	tela.atualizar()


func _ondas() -> void:
	_montar_ondas(1, 2)
	await _foto("118-sobrevivencia-sozinho", 2.5)
	_montar_ondas(3, 4)
	await _foto("119-sobrevivencia-3-pessoas", 2.5)
	_montar_ondas(4, 10)
	await _foto("120-sobrevivencia-muitos-bots", 2.5)
	tela.livre_em = 0
	tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
	await _foto("121-sobrevivencia-escolher-alvo", 0.5)
	tela.voltar()
	_montar_ondas(2, 3)
	await _esperar(2.5)
	regras.vida[2] = 3
	regras.escudo[2] = 0
	regras.energia[0] = 40
	regras.maos[2] = [_num(2, 1), _num(2, 3)]
	regras.maos[0] = [_num(0, 7), _num(1, 6), _num(2, 8)]
	regras.dado_fixo = 11
	tela.atualizar()
	regras.jogar(regras.maos[0][0], -1, 2)
	tela.atualizar()
	var premio: float = tela.avisos.espera_do_premio()
	tela.avisos.mostrar_eventos()
	await _foto("122-aviso-inimigo-derrotado", DADO_PAROU + tela.avisos.preparo)
	await _foto("123-dados-do-premio", premio + 0.9 - DADO_PAROU - tela.avisos.preparo)
	_montar_ondas(2, 2)
	await _esperar(2.5)
	regras.quedas = [-20]
	regras._ver_onda()
	tela.seguir()
	await _foto("124-aviso-onda", 0.9)
	_montar_ondas(2, 2)
	await _esperar(2.5)
	regras.maos[1] = []
	regras.vida[1] = 0
	regras._reviver_amigo(0)
	tela.seguir()
	await _foto("125-aviso-revive", 0.9)
	_montar_ondas(1, 2)
	regras.vida[0] = 0
	regras.vencedor = 1
	await _esperar(2.0)
	tela.janelas.abrir_fim()
	await _foto("126-sobrevivencia-fim", 1.4)


## Este aparelho é a mesa: 4 pessoas jogam nos lugares de cima.
func _montar_mesa() -> void:
	_montar(4, "critical", [], func():
		regras.mesas = [0]
		regras.maos[0] = []
		regras.vez = 2
		regras.nomes = ["Televisão", "Lua", "Rafa", "Nico", "Malu"])


## Alguém da sala perdeu a conexão e ainda tem 3 minutos e 20 para voltar.
func _faltar(lugar: int, nome: String) -> void:
	var rede = tela.salas.rede
	rede.pessoas = [_pessoa("Lua"), _pessoa("Rafa"), _pessoa("Nico"), _pessoa("Malu")]
	rede.pessoas[lugar].falta = 200
	rede.ligada = true
	rede.conectada = lugar != 0
	rede._contado_em = rede._agora()
	rede._desde = rede._agora() - 100
	tela.salas.presentes = tela.salas._ver_presentes()
	tela.atualizar()
	await _esperar(2.5)
	rede._contado_em = rede._agora()
	rede._desde = rede._agora() - 100
	tela.escrever_aviso()
	await _foto(nome, 0.1)


# --- Janelas ---

func _janelas() -> void:
	await _pronta(3, "critical")
	tela.janelas.abrir_cores(regras.maos[0][5])
	await _foto("60-janela-escolher-cor", 0.5)
	tela.voltar()
	tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
	await _foto("61-janela-alvo-dano", 0.5)
	tela.voltar()
	tela.janelas._abrir_quem_compra(regras.maos[0][6], 0, 1)
	await _foto("62-janela-quem-compra", 0.5)
	await _pronta(3, "critical", [_num(2, 5), _num(1, 6), _num(3, 5), _num(3, 8)])
	tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
	await _foto("63-janela-alvo-vida", 0.5)
	await _pronta(3, "critical", [_carta(0, MAIS_DOIS), _num(1, 6), _num(3, 5)])
	tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
	await _foto("64-janela-efeito-do-mais-2", 0.5)
	await _pronta(3, "critical", [_num(0, 7), _num(1, 6), _num(2, 2), _num(2, 8), _num(3, 9), _carta(3, BLOCK)], func(): regras.energia[0] = 30)
	await _foto("130-partida-critical-mana-paga-mas-nao-serve", 0.5)
	await _pronta(3, "critical", [_num(0, 5), _num(3, 5), _num(2, 5), _num(1, 6), _num(3, 8)], func(): regras.energia[0] = 55)
	await _foto("39-partida-critical-combo-na-mao", 0.5)
	tela.janelas._oferecer_combo(regras.maos[0][0], 1)
	await _foto("102-janela-fazer-combo", 0.5)
	tela.livre_em = 0
	tela.janelas._escolher_segunda(regras.maos[0][0], 1)
	await _foto("103-janela-segunda-carta-do-combo", 0.5)
	tela.livre_em = 0
	tela.janelas._escolher_alvo_da_segunda(regras.maos[0][0], 1, regras.maos[0][1])
	await _foto("104-janela-alvo-da-segunda-carta", 0.5)
	tela.voltar()
	regras.dado_fixo = 12
	regras.jogar(regras.maos[0][0], -1, 1, false, regras.maos[0][1], 0)
	tela.atualizar()
	tela.avisos.eventos.clear()
	tela.efeitos.limpar()
	regras.continuar_combo()
	tela.seguir()
	await _foto("105-aviso-combo", 1.6)
	await _pronta(7, "critical")
	tela.janelas.oferecer_efeito(regras.maos[0][0], -1)
	await _foto("65-janela-alvo-8-jogadores", 0.5)
	await _atacar()
	await _foto("66-janela-resposta", 1.5)
	await _reagir(REVERSE)
	tela.janelas._abrir_resposta()  # no jogo, ela espera o aviso da reação sair
	await _foto("69-janela-resposta-ao-reverse", Ritmo.REACAO + 1.0)
	await _pronta(3, "critical")
	tela.janelas.perguntar_desistir()
	await _foto("67-janela-desistir", 0.5)
	tela.voltar()
	tela.salas.rede.ligada = true
	tela.salas.rede.dono = true
	tela.janelas.perguntar_desistir()
	await _foto("68-janela-desistir-criador-da-sala", 0.5)
	tela.salas.rede._soltar()


## A Bia usa uma vermelha em você, que tem Block e Reverse.
func _atacar() -> void:
	var ataque := _num(0, 9)
	await _pronta(3, "critical", [], func():
		regras.vez = 1
		regras.energia[1] = 40
		regras.maos[1][0] = ataque)
	regras.jogar(ataque, -1, 0)
	tela.seguir()


# --- Avisos no meio da mesa ---

func _avisos() -> void:
	await _pronta(3, "classico", [_num(1, 6), _num(2, 8), _num(3, 9)])
	tela.seguir()
	await _foto("70-aviso-draw", 0.8)
	await _pronta(3, "classico", [_num(0, 7), _num(1, 6)])
	_jogar(regras.maos[0][0])
	await _foto("71-aviso-last-card", NO_AVISO)
	for dados in [["72-aviso-mais-2", MAIS_DOIS, 0], ["73-aviso-mais-4", MAIS_QUATRO, 4], ["74-aviso-block", BLOCK, 0], ["75-aviso-reverse", REVERSE, 0]]:
		await _pronta(3, "classico", [_carta(dados[2], dados[1]), _num(1, 6), _num(2, 8), _num(3, 9)])
		_jogar(regras.maos[0][0], 1 if dados[2] == 4 else -1)
		await _foto(dados[0], NO_AVISO)
	for dados in [["127-aviso-menos-2", Carta.Tipo.MENOS_DOIS, 0, 7], ["128-aviso-menos-4", Carta.Tipo.MENOS_QUATRO, 4, 7], ["129-aviso-menos-4-acabou-a-mao", Carta.Tipo.MENOS_QUATRO, 4, 3]]:
		await _pronta(3, "arena", [_carta(dados[2], dados[1]), _num(1, 6), _num(2, 8), _num(3, 9)])
		regras.maos[1].resize(dados[3])
		_jogar(regras.maos[0][0], 1 if dados[2] == 4 else -1)
		await _foto(dados[0], NO_AVISO)
	await _pronta(3, "critical")
	_jogar(regras.maos[0][5], 2, 2)
	await _foto("76-aviso-break", NO_AVISO + tela.avisos.preparo)
	await _pronta(3, "critical", [], func():
		regras.falta_rolar = true
		regras.energia[0] = 10
		regras.dado_fixo = 14)
	regras.rolar_vez()
	tela.seguir()
	await _foto("77-dado-da-mana-no-comeco-da-vez", Ritmo.ROLAR_VEZ + 0.7)
	await _dado(12)
	await _foto("131-cristais-voando-ate-a-carta", 0.38)
	await _pronta(3, "critical", [], func():
		regras.cor_ativa = 1
		regras.energia[0] = 12
		regras.dado_fixo = 15)
	_jogar(regras.maos[0][1])
	await _foto("132-cristais-voando-do-dado", Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.DADO + 0.4)
	await _pronta(3, "critical", [], func():
		regras.cor_ativa = 1
		regras.energia[0] = 37
		regras.dado_fixo = 1)
	_jogar(regras.maos[0][1])
	await _foto("133-cristais-estourando-na-falha", Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.DADO + Ritmo.VIRADA + 0.65)
	await _dado(12)
	await _foto("78-aviso-dado-rolando", DADO_RODANDO + tela.avisos.preparo)
	await _foto("79-aviso-dado-dano", DADO_PAROU - DADO_RODANDO)
	await _dado(20, 36)
	await _foto("80-aviso-dado-sucesso", DADO_PAROU + Ritmo.VIRADA + tela.avisos.preparo)
	await _dado(1)
	await _foto("81-aviso-dado-falha", DADO_PAROU + Ritmo.VIRADA + tela.avisos.preparo)
	await _dado(12, 5)
	await _foto("82-aviso-ko", DADO_PAROU + tela.avisos.preparo)
	await _reagir(BLOCK)
	await _foto("83-aviso-reacao-block", NA_REACAO + tela.avisos.preparo)
	await _reagir(REVERSE, [_num(0, 7), _num(1, 6), _num(3, 9)])
	await _foto("84-aviso-reacao-reverse", NA_REACAO + tela.avisos.preparo)


## Você ataca a Bia com o 7 vermelho e tira este número no dado.
func _dado(numero: int, vida := 26) -> void:
	await _pronta(3, "critical", [], func():
		regras.dado_fixo = numero
		regras.vida[1] = vida)
	_jogar(regras.maos[0][0], -1, 1)


## Os efeitos das cartas nos quadros dos jogadores.
func _magias() -> void:
	await _usar_magia(_num(0, 7), 12, 2)
	await _foto("137-efeito-golpe-no-ar", Ritmo.GOLPE * 0.75)
	await _foto("138-efeito-golpe-acerta", Ritmo.GOLPE * 0.25 + 0.15)
	await _usar_magia(_num(3, 7), 12, 0)
	await _foto("139-efeito-escudo", 0.7)
	await _usar_magia(_num(2, 7), 12, 2)
	await _foto("140-efeito-cura-em-outro", 0.9)
	await _usar_magia(_num(1, 7), 12, -1)
	await _foto("141-efeito-mana", 0.9)
	await _usar_magia(_num(1, 7), 20, -1)
	await _foto("142-efeito-mana-roxa", Ritmo.VIRADA + Ritmo.ANTES_DA_ROXA + Ritmo.ENTRAR + Ritmo.DADO + 0.9)
	await _usar_magia(_num(0, 7), 12, 1, 1)
	await _foto("143-efeito-golpe-um-adversario", Ritmo.GOLPE * 0.75)


## Joga a carta com efeito e espera o dado parar.
func _usar_magia(carta: Carta, numero: int, alvo: int, adversarios := 3) -> void:
	await _pronta(adversarios, "critical", [carta, _num(3, 1), _num(2, 4), _carta(1, MAIS_DOIS), _carta(4, CORINGA)], func():
		regras.descarte = [_num(carta.cor, 2), _num(carta.cor, 3)]
		regras.cor_ativa = carta.cor
		regras.dados_marcados = [numero, 13])
	_jogar(carta, -1, alvo)
	await _esperar(tela.avisos.preparo + Ritmo.JOGAR + Ritmo.ENTRAR + Ritmo.DADO)


func _mana_roxa() -> void:
	# A carta azul tira 20, e o dado roxo tira 13.
	await _pronta(3, "critical", [], func():
		regras.descarte = [_num(0, 3), _num(1, 3)]
		regras.cor_ativa = 1
		regras.dados_marcados = [20, 13])
	_jogar(regras.maos[0][1])
	await _foto("58-mana-roxa-chegando", DADO_PAROU + Ritmo.VIRADA + Ritmo.ANTES_DA_ROXA + Ritmo.ENTRAR + Ritmo.DADO)
	# No começo da vez, o dado roxo tira 1.
	await _pronta(3, "critical", [], func():
		regras.falta_rolar = true
		regras.energia[0] = 54
		regras.dados_marcados = [1])
	regras.rolar_vez()
	tela.seguir()
	await _esperar(Ritmo.ROLAR_VEZ + 0.3)
	regras.rolar_vez()
	tela.seguir()
	await _foto("59-mana-roxa-perdida", NO_AVISO - Ritmo.JOGAR)


func _reagir(tipo: int, mao := []) -> void:
	var resposta := _carta(3, tipo)
	await _pronta(3, "critical", mao, func():
		regras.dado_fixo = 12
		regras.maos[1][0] = resposta)
	_jogar(regras.maos[0][0], -1, 1)
	if tipo == BLOCK:
		await _foto("57-partida-esperando-a-resposta-do-adversario", 1.5)
	else:
		await _esperar(1.5)
	regras.responder(resposta)
	tela.seguir()


# --- Fim ---

func _fins() -> void:
	await _pronta(3, "critical", [], func():
		regras.maos[0] = []
		regras.vencedor = 0)
	tela.janelas.abrir_fim()
	await _foto("85-fim-vitoria", 1.4)
	await _pronta(3, "critical", [], func():
		regras.maos[2] = []
		regras.vencedor = 2)
	tela.janelas.abrir_fim()
	await _foto("86-fim-derrota", 1.4)
	await _pronta(3, "critical", [], func():
		regras.maos[0] = []
		regras.vida[0] = 0
		regras.escudo[0] = 0
		regras.vez = 1)
	tela.janelas.abrir_fim()
	await _foto("87-fim-voce-foi-eliminado", 1.4)
	_montar_mesa()
	regras.vencedor = 2
	await _esperar(2.5)
	tela.janelas.abrir_fim()
	await _foto("88-fim-na-tela-de-mesa", 1.4)


## O botão de tela cheia só existe no navegador, e lá não há o botão Sair.
func _navegador() -> void:
	tela.tela_cheia.jeito = "pode"
	_abrir_menu()
	for botao in tela.camada.find_children("*", "Button", true, false):
		if botao.text == "MENU_SAIR":
			botao.visible = false
	await _foto("36-navegador-menu", MENU)
	tela.tela_cheia.avisar("TELA_CHEIA_DICA")
	await _foto("37-navegador-dica-de-tela-cheia", 0.3)
	tela.tela_cheia._esconder()
	_montar(3, "critical")
	await _foto("38-navegador-partida", 2.5)
	tela.tela_cheia.jeito = ""
	tela.por_tela_cheia()


# --- Tutoriais: jogados de verdade ---

func _abrir_tutorial(nome: String) -> void:
	seed(7)
	tela.pausa = Ritmo.PAUSA
	tela.iniciar_tutorial(nome)
	regras = tela.regras


## Lê as explicações do caminho até a condição valer. "fotos" diz quais paradas viram print.
func _lendo(condicao: Callable, nome: String, fotos := {}) -> void:
	for i in 60 * 60:
		if condicao.call():
			return
		if tela.tutorial.explicando:
			var parada: int = tela.tutorial.vistas.size() - tela.tutorial.faltam
			if fotos.has(parada):
				await _foto(fotos[parada], 0.5)
			tela._continuar_tutorial()
		await get_tree().process_frame
	push_error("FALHOU: o tutorial não chegou em " + nome)


func _minha_licao() -> bool:
	return tela.camada == null and tela.tutorial.balao.is_visible_in_tree() and not tela.tutorial.explicando and tela.tutorial.faltam == 0


func _clicar_licao() -> void:
	tela.livre_em = 0
	tela._clicar_carta(tela.tutorial.carta())


func _comecar(nome: String) -> void:
	_abrir_tutorial(nome)
	await _esperar(0.5)
	tela._comecar_tutorial()


func _ordem() -> void:
	tela.sortear_ordem = true
	_montar(3, "critical")
	regras.ordem = [2, 0, 3, 1]
	regras.dados_da_ordem = [17, 12, 12, 4]
	regras.vez = 2
	regras.falta_ordem = true
	for i in 4:
		regras.rolou.emit(regras.dados_da_ordem[i], 0, "ordem", regras.ordem[i])
	tela.historico.clear()
	tela.atualizar()
	tela.avisos.mostrar_eventos()
	await _foto("134-dados-da-ordem", 1.8)
	await _esperar(1.5)
	regras.comecar()
	tela.atualizar()
	tela.avisos.mostrar_eventos()
	await _foto("135-quem-comeca", 1.0)
	tela.sortear_ordem = false
	_montar(7, "critical")
	tela.placas.abrir(true)
	await _foto("136-lista-de-jogadores-aberta", 2.5)
	tela.placas.abrir(false)


func _tutoriais() -> void:
	_abrir_tutorial("combinar")
	await _foto("89-tutorial-classico-abertura", 2.5)
	tela._comecar_tutorial()
	await _lendo(_minha_licao, "lição 1")
	await _foto("90-tutorial-classico-licao", 0.8)
	_clicar_licao()
	await _lendo(_minha_licao, "lição 2", {0: "91-tutorial-classico-parada"})
	await _comecar("coringa")
	await _lendo(_minha_licao, "o Coringa")
	_clicar_licao()
	await _foto("92-tutorial-classico-escolher-cor", 0.8)
	await _comecar("vencer")
	for licao in 3:
		await _lendo(_minha_licao, "lição %d" % (licao + 1))
		await _esperar(0.8)
		_clicar_licao()
	await _lendo(func(): return tela.camada != null, "fim do clássico")
	await _foto("93-tutorial-classico-fim", 1.4)

	_abrir_tutorial("mana")
	await _foto("94-tutorial-critical-abertura", 2.5)
	tela._comecar_tutorial()
	await _lendo(_minha_licao, "lição 1")
	await _foto("95-tutorial-critical-licao", 0.8)
	_clicar_licao()
	await _lendo(_minha_licao, "lição 2", {1: "96-tutorial-critical-parada-dado"})
	await _comecar("ataque")
	await _lendo(_minha_licao, "o ataque")
	await _esperar(0.8)
	_clicar_licao()
	await _foto("97-tutorial-critical-escolher-alvo", 0.8)
	await _comecar("resposta")
	await _lendo(func(): return tela.camada != null and tela.minha_resposta(), "a resposta")
	await _foto("98-tutorial-critical-resposta", 1.2)
	await _comecar("combo")
	await _lendo(_minha_licao, "o combo")
	await _foto("100-tutorial-critical-combo", 0.8)
	var suas: Array = tela.tutorial.suas
	tela.livre_em = 0
	tela.janelas._oferecer_combo(suas[0], 1)
	await _foto("101-tutorial-critical-fazer-combo", 0.8)
	tela.livre_em = 0
	tela.janelas._jogar_combo(suas[0], 1, suas[1], 0)
	await _lendo(func(): return tela.camada != null, "fim do critical")
	await _foto("99-tutorial-critical-fim", 1.4)

	await _comecar("mao")
	await _lendo(_minha_licao, "a última carta")
	await _esperar(0.8)
	tela.livre_em = 0
	tela.janelas._jogar_com_efeito(tela.tutorial.carta(), -1, 1, false)
	await _lendo(_minha_licao, "a mão nova", {0: "111-tutorial-arena-mao-nova"})
	await _comecar("eliminar")
	await _lendo(_minha_licao, "o ataque na Arena")
	await _esperar(0.8)
	_clicar_licao()
	await _foto("112-tutorial-arena-escolher-alvo", 0.8)

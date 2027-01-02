extends Node
## O multijogador dentro da partida: criar e entrar em salas, mandar e receber jogadas, quedas e voltas.
## Quem criou a sala é o juiz: só ele tem a partida inteira. O convidado vê uma cópia com o que pode ver
## (visao.gd) e pede as jogadas. A conexão fica em rede.gd.

const Tela := preload("res://scripts/main.gd")
const Carta := preload("res://scripts/carta.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Rede := preload("res://scripts/rede.gd")
const Visao := preload("res://scripts/visao.gd")
const Opcoes := preload("res://scripts/opcoes.gd")
const LANCES_GUARDADOS := 100  # do histórico, no servidor, a cada jogada
const LANCES_ENVIADOS := 250  # a quem perdeu uma parte: cabe em uma mensagem

var tela: Tela
var rede := Rede.new()
var convite := ""  # código do link que abriu o jogo, enquanto tenta recuperar o lugar antigo
var conhecidos := []  # apelidos vistos desde que o jogo abriu: os computadores podem usar
var sala := []  # quantidade, modo e escolhas da sala criada
var aguardando := -1  # convidado que precisa jogar ou responder agora
var lances: Array = []  # quem criou: tudo o que aconteceu, em chaves, para cada um ler no seu idioma
var lances_antes := 0  # quantos ficaram de fora quando a partida foi restaurada
var enviados := 0  # quantos "lances" os convidados já receberam
var recebidos := 0  # convidado: quantos já chegaram
var noticias: Array = []  # avisos grandes desde o último envio
var cartas_vistas := {}  # convidado: as cartas que já apareceram
var presentes: Array = []  # por lugar: 0 é o computador, 1 está jogando e 2 caiu
var esperando := false  # convidado: pediu uma jogada e o juiz ainda não respondeu


func _init(dona: Tela) -> void:
	tela = dona


func _ready() -> void:
	add_child(rede)
	rede.nome = str(Opcoes.ler("partida", "apelido", ""))
	rede.entrou.connect(_entrei_na_sala)
	rede.mudou.connect(_sala_mudou)
	rede.comecar.connect(_comecar_da_sala)
	rede.restaurar.connect(_restaurar_partida)
	rede.pediram.connect(_atender)
	rede.chegou.connect(_receber_visao)
	rede.caiu.connect(_perdeu_a_sala)
	rede.demorando.connect(_avisar_rede.bind("MENU_REDE_DEMORA"))
	var relogio := Timer.new()  # a contagem dos 5 minutos de quem caiu
	relogio.timeout.connect(func():
		if tela.regras != null and rede.ligada and presentes.has(2):
			tela.escrever_aviso())
	add_child(relogio)
	relogio.start(1.0)


## Uma partida online: os lugares vêm da sala, e tudo o que acontece é anotado para os convidados.
func preparar() -> void:
	tela.adversarios = rede.pessoas.size() - 1  # as mesas também ocupam lugares
	tela.regras.mesas = rede.mesas()
	if tela.regras.tem_ondas() and range(rede.pessoas.size()).any(func(i): return rede.pessoa(i) and not tela.regras.mesas.has(i)):
		# Os bots são os inimigos: um lugar vazio não joga. Só com mesas, sem ninguém jogando, o computador faz o time.
		tela.regras.mesas += range(rede.pessoas.size()).filter(func(i): return not rede.pessoa(i))
	presentes = _ver_presentes()
	tela.regras.contou.connect(func(chave, jogador, dados): lances.append([chave, jogador, dados]))
	tela.regras.destaque.connect(func(nome, jogador, total): noticias.append(tela.avisos.anotar(nome, jogador, total)))
	tela.regras.rolou.connect(func(d20, bonus, tipo, jogador): noticias.append([tipo, jogador, bonus, d20]))


func limpar() -> void:
	aguardando = -1
	lances.clear()
	lances_antes = 0
	enviados = 0
	recebidos = 0
	noticias.clear()
	cartas_vistas = {}
	esperando = false


func convidado() -> bool:
	return rede.ligada and not rede.dono


## Sem conexão, ou sem quem criou a sala, ninguém joga.
func online() -> bool:
	return not rede.ligada or rede.pode_jogar()


func criar_sala(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	sala = [quantidade, novo_modo, novas_escolhas]
	tela.camada.paginas_sala.mostrar_conexao("MENU_CONECTANDO")
	rede.criar(quantidade + 1, _ajustes())


func _ajustes() -> Dictionary:
	return {"modo": sala[1], "alvo_livre": sala[2].get("alvo_livre", true), "ajudar_outros": sala[2].get("ajudar_outros", true), "ajuste_custo": sala[2].get("ajuste_custo", 0)}


## Quem criou mudou as configurações na sala de espera.
func ajustar_sala(quantidade: int, novo_modo: String, novas_escolhas: Dictionary) -> void:
	sala = [quantidade, novo_modo, novas_escolhas]
	rede.ajustar(quantidade + 1, _ajustes())
	guardar_partida()


## O número de lugares que vale é o do servidor.
func _comecar_da_sala() -> void:
	sala[0] = rede.vagas() - 1
	tela.nova_partida.callv(sala)


func entrar_na_sala(texto: String) -> void:
	var codigo := Rede.ler_codigo(texto)
	if codigo == "":
		tela.camada.paginas_sala.avisar_rede("MENU_REDE_CODIGO")
	else:
		sala = []
		rede.entrar(codigo)


## Quem abriu o jogo pelo link, ou leu o QR Code aqui dentro, vai direto para a sala. Se já tinha um lugar nela, volta para ele.
func entrar_pelo_link(texto: String) -> void:
	if texto == "":
		return
	if rede.lugar_guardado().get("codigo", "") == Rede.ler_codigo(texto):
		convite = texto
		voltar_para_a_partida()
		return
	tela.camada.paginas_sala.mostrar_conexao("MENU_CONECTANDO")
	entrar_na_sala(texto)


func voltar_para_a_partida() -> void:
	tela.camada.paginas_sala.mostrar_conexao("MENU_CONECTANDO")
	sala = []
	rede.voltar()


## Também acontece quando a conexão cai e volta no meio da partida.
func _entrei_na_sala() -> void:
	convite = ""
	if not rede.dono:
		if rede.comecou:
			rede.pedir("ver", [])  # um pedido pode ter se perdido na queda
		return
	if tela.regras == null:
		if sala.size() == 3:
			guardar_partida()
			if not rede.comecou:
				rede.ajustar(sala[0] + 1, _ajustes())  # uma mudança pode ter se perdido na queda
		return
	if not rede.comecou:
		return
	guardar_partida()
	enviar_visoes()
	if tela.regras.vencedor >= 0:
		rede.terminar()


## A partida inteira vai para o servidor, para o juiz continuar se cair.
func guardar_partida() -> void:
	if rede.ligada and rede.dono:
		var viva := tela.regras != null and tela.regras.vencedor < 0
		rede.guardar({"sala": sala, "partida": tela.partida, "estado": Visao.salvar(tela.regras) if viva else {}, "lances": Visao.guardar_lances(lances.slice(-LANCES_GUARDADOS)), "total_de_lances": lances_antes + lances.size()})


## O juiz fechou o jogo e voltou: continua de onde parou.
func _restaurar_partida(guardado: Dictionary) -> void:
	if tela.regras != null:
		return  # só a conexão caiu: a partida daqui é a mais nova
	sala = guardado.sala
	if not rede.comecou:
		return
	if guardado.estado.is_empty():
		_comecar_da_sala()
		return
	tela.preparar_partida.callv(sala)
	tela.partida = guardado.partida
	Visao.restaurar(guardado.estado, tela.regras)
	contar_lugares()
	tela.dar_nomes()
	lances = Visao.abrir_lances(guardado.lances, {})
	lances_antes = guardado.total_de_lances - lances.size()
	enviados = lances.size()
	for lance in lances:
		tela.registrar.callv(lance)
	tela.janelas.fechar_camada()
	tela.seguir()


## Os bots das ondas sentam depois dos lugares da sala.
func contar_lugares() -> void:
	presentes = _ver_presentes()


func _ver_presentes() -> Array:
	var total := maxi(rede.pessoas.size(), tela.regras.maos.size() if tela.regras != null else 0)
	return range(total).map(func(lugar): return 0 if not rede.pessoa(lugar) else (1 if rede.falta(lugar) < 0 else 2))


func _sala_mudou() -> void:
	# O nome de uma mesa não serve para os bots: ela não joga.
	for lugar in rede.mesas():
		conhecidos.erase(str(rede.pessoas[lugar].get("nome", "")))
	for nome in rede.apelidos():
		if nome != "" and not conhecidos.has(nome):
			conhecidos.append(nome)
	if tela.regras == null:
		if not rede.comecou:
			tela.camada.paginas_sala.mostrar_sala(rede)
		return
	if not rede.comecou and not rede.dono and tela.regras.vencedor < 0:
		# A partida acabou enquanto a conexão trocava: volta para a sala de espera.
		tela.abrir_menu(true)
		tela.camada.paginas_sala.mostrar_sala(rede)
		return
	var bots_a_mais := tela.regras.tem_ondas() and rede.pessoas.size() < tela.regras.maos.size()
	if not rede.comecou or (rede.pessoas.size() != tela.regras.maos.size() and not bots_a_mais):
		return
	var antes := presentes
	presentes = _ver_presentes()
	tela.regras.nomes = Visao.nomes(presentes, rede.lugar, rede.apelidos(), tela.regras.mesas, tela.regras.robos)
	for lugar in presentes.size():
		var foi: int = antes[lugar] if lugar < antes.size() else presentes[lugar]
		if foi == presentes[lugar]:
			continue
		var jogador := posmod(lugar - rede.lugar, presentes.size())
		if presentes[lugar] == 2:
			if not tela.regras.mesas.has(jogador):
				tela.registrar_texto(tela.frase("CAIU", jogador))
		elif foi == 2 and presentes[lugar] == 1:
			if not tela.regras.mesas.has(jogador):
				tela.registrar_texto(tela.frase("VOLTOU", jogador))
			if rede.dono and rede.conectada and lugar > 0:
				_enviar_visao(lugar)
		elif presentes[lugar] == 0 and not tela.regras.mesas.has(jogador):
			tela.registrar_texto(Idiomas.texto("COMPUTADOR_ASSUME", {"jogador": tela.regras.nomes[jogador]}))
	if aguardando >= 0 and not rede.pessoa(aguardando):
		tela.seguir()  # acabou o tempo de quem todos esperavam: joga o computador
	else:
		tela.atualizar()


## Depois do fim, quem quer jogar outra volta para a sala de espera já com "Pronto" marcado.
func jogar_outra() -> void:
	if not online():
		return
	tela.abrir_menu(true)
	tela.camada.paginas_sala.mostrar_sala(rede)
	rede.pronto(true)


## Lugar do convidado que o jogo espera, ou -1. A compra automática não espera ninguém.
func convidado_da_vez() -> int:
	if not rede.ligada or tela.regras.vencedor >= 0 or tela.regras.falta_ordem or tela.regras.falta_rolar or tela.regras.falta_combo():
		return -1
	var quem := tela.regras.quem_age()
	if quem == tela.HUMANO or not rede.pessoa(quem):
		return -1
	if tela.regras.pendente.is_empty() and tela.regras.comprada == null and tela.regras.cartas_jogaveis().is_empty():
		return -1
	return quem


func enviar_visoes() -> void:
	if not rede.ligada:
		return
	for lugar in range(1, tela.adversarios + 1):
		if rede.pessoa(lugar):
			_enviar_visao(lugar)
	enviados = lances.size()
	noticias.clear()


## "completar" responde a quem perdeu uma parte do histórico, por ter caído.
func _enviar_visao(lugar: int, desde := enviados, completar := false) -> void:
	var visao := Visao.tirar(tela.regras, lugar, presentes, lances.slice(desde), noticias)
	visao.inicio = lances_antes + desde
	visao.completa = completar
	visao.partida = tela.partida
	rede.mostrar(lugar, visao)


## O juiz confere o pedido do convidado. Se não valer, manda de novo a situação atual.
func _atender(lugar: int, metodo: String, dados: Array) -> void:
	if tela.regras == null:
		return
	if metodo == "historico" and dados.size() == 1 and dados[0] is int:
		var desde := clampi(dados[0] - lances_antes, maxi(lances.size() - LANCES_ENVIADOS, 0), lances.size())
		_enviar_visao(lugar, desde, true)
		return
	var acao := _ler_pedido(lugar, metodo, dados)
	if lugar == aguardando and acao.is_valid() and acao.call():
		aguardando = -1
		tela.seguir()
	else:
		_enviar_visao(lugar)


func _ler_pedido(lugar: int, metodo: String, dados: Array) -> Callable:
	if metodo in ["comprar", "passar", "nao_responder"]:
		return Callable(tela.regras, metodo)
	if not metodo in ["jogar", "responder"] or dados.is_empty():
		return Callable()
	var cartas: Array = tela.regras.maos[lugar].filter(func(c): return c.id is int and dados[0] is int and c.id == dados[0])
	if cartas.is_empty():
		return Callable()
	if metodo == "responder":
		return tela.regras.responder.bind(cartas[0])
	var cor: int = dados[1] if dados.size() > 1 and dados[1] is int else -1
	var alvo: int = dados[2] if dados.size() > 2 and dados[2] is int else -1
	if alvo >= 0:
		alvo = (alvo + lugar) % tela.regras.maos.size()  # para o convidado, ele é o jogador 0
	var eu_compro: bool = dados.size() > 3 and dados[3] is bool and dados[3]
	if dados.size() < 6 or not dados[4] is int or not dados[5] is int or dados[5] < 0:
		return tela.regras.jogar.bind(cartas[0], cor, alvo, eu_compro)
	var segundas: Array = tela.regras.maos[lugar].filter(func(c): return c.id is int and c.id == dados[4])
	if segundas.is_empty():
		return Callable()
	return tela.regras.jogar.bind(cartas[0], cor, alvo, eu_compro, segundas[0], (dados[5] + lugar) % tela.regras.maos.size())


func pedir(acao: Callable) -> void:
	if not online():
		return
	esperando = true
	tela.descansar()
	rede.pedir(acao.get_method(), acao.get_bound_arguments().map(func(d): return d.id if d is Carta else d))


func _receber_visao(visao: Dictionary) -> void:
	if tela.regras == null or sala != [visao.partida]:
		sala = [visao.partida]
		tela.limpar_partida()
		presentes = _ver_presentes()
	tela.adversarios = visao.quantas.size() - 1
	tela.modo = visao.modo
	esperando = false
	var lugares := tela.regras.maos.size()
	Visao.aplicar(visao, tela.regras, cartas_vistas, rede.apelidos())
	if tela.regras.maos.size() != lugares:
		contar_lugares()
		if lugares > 0:
			tela.mudar_lugares(lugares, tela.regras.maos.size(), rede.lugar)
	if visao.inicio > recebidos and not visao.completa:
		rede.pedir("historico", [recebidos])  # faltou um pedaço: a resposta traz tudo
	else:
		for lance in Visao.abrir_lances(visao.relatos.slice(maxi(recebidos - visao.inicio, 0)), cartas_vistas):
			tela.registrar.callv(lance)
		recebidos = maxi(recebidos, visao.inicio + visao.relatos.size())
	for evento in visao.eventos:
		if evento[-1] is Dictionary:
			for qual in ["carta", "resposta"]:
				evento[-1][qual] = Visao.abrir(evento[-1][qual], cartas_vistas)
	tela.avisos.eventos.append_array(visao.eventos)
	tela.ver_se_compra()
	if tela.camada != null and not tela.camada.has_meta("desistir"):
		tela.janelas.fechar_camada()  # a pergunta de desistir continua enquanto os outros jogam
	tela.atualizar()
	var reacao := tela.avisos.espera_da_reacao()
	tela.avisos.mostrar_eventos()
	var espera := tela.espera_do_fim()
	tela.avisos.dado_rolou = false
	if tela.regras.vencedor >= 0:
		var esta_partida := tela.partida
		await get_tree().create_timer(espera).timeout
		if esta_partida == tela.partida:
			tela.janelas.abrir_fim()
	elif tela.minha_resposta():
		tela.janelas.pedir_resposta(reacao)


func _perdeu_a_sala(motivo: String) -> void:
	var codigo := convite
	convite = ""
	if codigo != "" and motivo == "MENU_REDE_PASSOU":  # o lugar antigo não existe mais: entra como alguém novo
		entrar_na_sala(codigo)
		return
	if tela.regras != null:
		tela.abrir_menu()
	tela.camada.oferecer_volta(not rede.lugar_guardado().is_empty())  # a partida pode não existir mais
	_avisar_rede(motivo)


func _avisar_rede(motivo: String) -> void:
	if tela.camada.atual == "entrar":
		tela.camada.paginas_sala.avisar_rede(motivo)
	else:
		tela.camada.paginas_sala.mostrar_conexao(motivo)


## Lugar de quem caiu e a partida precisa esperar: você, quem criou a sala ou quem joga agora. Ou -1.
func quem_faz_esperar() -> int:
	if not rede.ligada or presentes.size() != tela.regras.maos.size():
		return -1
	for lugar in [rede.lugar, 0, (tela.regras.quem_age() + rede.lugar) % presentes.size()]:
		if presentes[lugar] == 2 and rede.falta(lugar) >= 0:
			return lugar
	return -1

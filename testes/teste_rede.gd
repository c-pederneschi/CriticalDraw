extends Node
## Testes do multijogador: um juiz e dois convidados no mesmo programa, ligados pelo servidor das salas.
## Uso: node testes/rede.js, que abre um servidor só para o teste, com 3 segundos para voltar.

const Main := preload("res://main.tscn")
const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Rede := preload("res://scripts/rede.gd")
const Robo := preload("res://scripts/robo.gd")

var certos := 0
var falhas := 0
var juiz
var bia
var caio


func _ready() -> void:
	juiz = _criar("Juiz")
	bia = _criar("Convidado1")
	caio = _criar("Convidado2")
	await _quadros(3)
	_testar_codigo()
	await _testar_sem_servidor()
	await _testar_sala()
	await _testar_apelidos()
	await _testar_ajustes()
	await _testar_segredo_e_jogada()
	await _testar_pedidos_ruins()
	await _testar_resposta()
	await _testar_pronto()
	await _testar_saida_de_convidado()
	await _testar_quedas()
	await _testar_volta_do_dono()
	await _testar_historico()
	await _testar_tempo_esgotado()
	await _testar_partidas_inteiras()
	await _testar_mesa()
	await _testar_sala_cheia()
	await _testar_mesa_que_cria()
	await _testar_so_bots()
	await _testar_ondas()
	await _reunir(Regras.CLASSICO)
	await _prontos()
	await _testar_saida_do_dono()
	print("REDE: %d certos, %d falhas" % [certos, falhas])
	get_tree().quit(0 if falhas == 0 else 1)


func _criar(nome: String) -> Node:
	var tela = Main.instantiate()
	tela.name = nome
	tela.salas.rede.arquivo = "user://teste_%s.cfg" % nome  # cada tela é um aparelho
	tela.pausa = 0.02
	tela.sortear_ordem = false
	add_child(tela)
	tela.salas.rede.nome = ""
	return tela


## Como o computador daquele lugar aparece. Os nomes são sorteados por quem criou a sala.
func _bot(lugar: int) -> String:
	return "[BOT] " + juiz.regras.robos[lugar]


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


func _quadros(quantos: int) -> void:
	for i in quantos:
		await get_tree().process_frame


func _ate(condicao: Callable, segundos := 5.0) -> bool:
	var fim := Time.get_ticks_msec() + int(segundos * 1000)
	while Time.get_ticks_msec() < fim:
		if condicao.call():
			return true
		await get_tree().process_frame
	return condicao.call()


func _entrar(tela) -> void:
	tela.salas.entrar_na_sala(juiz.salas.rede.codigo.to_lower())


func _gente() -> int:
	return juiz.salas.rede.pessoas.filter(func(p): return p != null).size()


## Sala com os dois convidados dentro.
func _reunir(modo: String, adversarios := 2) -> void:
	for tela in [juiz, bia, caio]:
		tela.abrir_menu()
	await _quadros(5)
	juiz.salas.criar_sala(adversarios, modo, {})
	await _ate(func(): return _gente() == 1)
	_entrar(bia)
	await _ate(func(): return _gente() == 2)
	_entrar(caio)
	await _ate(func(): return _gente() == 3 and caio.camada.atual == "sala")


## Todos marcam "Pronto" e a partida começa.
func _prontos(telas := [juiz, bia, caio]) -> void:
	for tela in telas:
		tela.camada.pronto.emit()
	await _ate(func(): return telas.all(func(t): return t.regras != null))
	await _quadros(5)


## Coloca uma situação na mesa do juiz e manda para todos.
func _arrumar(maos: Array, vez: int, mesa: Carta) -> void:
	var r = juiz.regras
	juiz.partida += 1  # cancela o que estava esperando
	var id := 500
	r.maos = maos
	r.descarte = [mesa]
	for carta in maos.reduce(func(a, b): return a + b, []) + [mesa]:
		carta.id = id
		id += 1
	r.cor_ativa = mesa.cor
	r.vez = vez
	r.sentido = 1
	r.comprada = null
	r.acumulado = 0
	r.pendente = {}
	r.vencedor = -1
	if r.modo != Regras.CLASSICO:
		r.vida = [40, 40, 40]
		r.escudo = [0, 0, 0]
		r.energia = [40, 40, 40]
	juiz.seguir()
	await _ate(func(): return [bia, caio].all(func(t): return t.regras != null and t.partida > 0 and t.salas.sala == [juiz.partida]))
	await _quadros(3)


func _num(cor: int, numero: int) -> Carta:
	return Carta.new(cor, Carta.Tipo.NUMERO, numero)


func _testar_codigo() -> void:
	_conferir(Rede.ler_codigo(" ab-2 3 ") == "AB23", "aceita espaços, traços e minúsculas")
	for ruim in ["", "ABC", "ABCDE", "AB10", "ÁBCD", "127.0.0.1"]:
		_conferir(Rede.ler_codigo(ruim) == "", "recusa o código " + ruim)


func _testar_sem_servidor() -> void:
	var certo: String = bia.salas.rede.servidor
	bia.salas.rede.servidor = "ws://127.0.0.1:9/sala"
	bia.salas.rede.abrir_ate = 6.0
	bia.salas.criar_sala(1, Regras.CLASSICO, {})
	_conferir(await _ate(func(): return bia.camada.paginas_sala.texto_conexao.text == "MENU_REDE_DEMORA", 6.0), "avisa que está demorando")
	_conferir(await _ate(func(): return bia.camada.paginas_sala.texto_conexao.text == "MENU_REDE_SEM_SERVIDOR", 12.0), "avisa quando não há servidor")
	_conferir(not bia.salas.rede.ligada, "a tentativa que falhou não fica aberta")
	bia.salas.rede.servidor = certo
	bia.salas.rede.abrir_ate = 75.0
	bia.abrir_menu()


func _testar_sala() -> void:
	juiz.salas.criar_sala(1, Regras.CLASSICO, {})
	_conferir(await _ate(func(): return juiz.salas.rede.dono and _gente() == 1 and juiz.camada.paginas_sala.codigo_sala.text.length() == 4), "a sala abre com um código")
	bia.camada.paginas_sala._abrir_entrar()
	bia.salas.entrar_na_sala("ZZZZ" if juiz.salas.rede.codigo != "ZZZZ" else "YYYY")
	_conferir(await _ate(func(): return bia.camada.paginas_sala.aviso_entrar.text == "MENU_REDE_FALHOU"), "avisa quando a sala não existe")
	_entrar(bia)
	_entrar(bia)
	_conferir(await _ate(func(): return bia.camada.atual == "sala" and _gente() == 2), "apertar Entrar duas vezes não atrapalha")
	caio.camada.paginas_sala._abrir_entrar()
	_entrar(caio)
	_conferir(await _ate(func(): return caio.camada.paginas_sala.aviso_entrar.text == "MENU_REDE_CHEIA"), "sala cheia recusa")
	bia.camada.voltar()
	_conferir(await _ate(func(): return _gente() == 1), "sair da sala libera o lugar")
	_entrar(caio)
	_conferir(await _ate(func(): return _gente() == 2), "outra pessoa ocupa o lugar")
	await _prontos([juiz, caio])
	_conferir(juiz.regras != null and caio.regras != null, "a partida começa para todos")
	bia.camada.paginas_sala._abrir_entrar()
	_entrar(bia)
	_conferir(await _ate(func(): return bia.camada.paginas_sala.aviso_entrar.text == "MENU_REDE_COMECOU"), "partida começada recusa")


func _testar_pronto() -> void:
	await _reunir(Regras.CLASSICO)
	juiz.camada.pronto.emit()
	bia.camada.pronto.emit()
	await get_tree().create_timer(0.3).timeout
	_conferir(juiz.regras == null and bia.regras == null, "falta uma pessoa: não começa")
	_conferir(caio.camada.paginas_sala.lugares_sala.find_children("*", "Label", true, false).filter(func(l): return l.text == "MENU_SALA_PRONTO").size() == 2, "todos veem quem está pronto")
	bia.camada.pronto.emit()
	await _ate(func(): return not juiz.salas.rede.pessoas[1].pronto)
	caio.camada.pronto.emit()
	await get_tree().create_timer(0.3).timeout
	_conferir(juiz.regras == null, "dá para desmarcar")
	bia.camada.pronto.emit()
	_conferir(await _ate(func(): return [juiz, bia, caio].all(func(t): return t.regras != null)), "com todos prontos, começa sozinho")


func _testar_apelidos() -> void:
	await _reunir(Regras.CLASSICO, 3)
	juiz.camada.renomear.emit("Caio")
	bia.camada.renomear.emit("  Zé{carta}  da   Silva Sauro ")
	caio.camada.renomear.emit("caio")
	_conferir(await _ate(func(): return bia.salas.rede.apelidos() == ["Caio", "Zécarta da S", "caio 2", ""]), "o servidor acerta os apelidos: %s" % [bia.salas.rede.apelidos()])
	await _prontos()
	_conferir(bia.regras.nomes.slice(1) == ["caio 2", _bot(3), "Caio"], "os apelidos valem na partida: %s" % [bia.regras.nomes])
	_conferir(juiz.regras.nomes.slice(1) == ["Zécarta da S", "caio 2", _bot(3)], "e para quem criou a sala")
	caio.abrir_menu()
	_conferir(await _ate(func(): return bia.regras.nomes[1] == _bot(2)) and (juiz.regras.robos[2] == "caio 2" or juiz.regras.robos[3] == "caio 2"), "quem sai deixa um computador com [BOT] no nome: %s" % [bia.regras.nomes])
	bia.janelas.perguntar_desistir()
	juiz.salas._enviar_visao(1)
	await get_tree().create_timer(0.2).timeout
	_conferir(bia.camada != null and bia.camada.has_meta("desistir"), "a pergunta de desistir continua aberta enquanto os outros jogam")
	bia.voltar()
	_conferir(bia.camada == null and bia.regras != null, "Continuar fica na partida")
	for tela in [juiz, bia, caio]:
		tela.salas.rede.nome = ""


func _testar_ajustes() -> void:
	await _reunir(Regras.CRITICAL, 3)
	_conferir(juiz.camada.paginas_sala.botao_ajustes.visible and not juiz.camada.paginas_sala.botao_ajustes.disabled and not bia.camada.paginas_sala.botao_ajustes.visible, "só quem criou vê o botão de configurações")
	bia.camada.pronto.emit()
	await _ate(func(): return juiz.salas.rede.pessoas[1].pronto)
	juiz.camada.mostrar("ajustes")
	juiz.camada.paginas_sala._mudar_ajuste("modo", "classico")
	_conferir(await _ate(func(): return bia.salas.rede.ajustes.get("modo") == "classico" and not bia.salas.rede.pessoas[1].pronto), "todos veem a mudança e marcam Pronto de novo")
	_conferir(juiz.camada.atual == "ajustes", "quem muda continua na tela de configurações")
	juiz.camada.paginas_sala._mudar_ajuste("modo", "critical")
	juiz.camada.paginas_sala._virar_ajuste("alvo_livre")
	juiz.camada.paginas_sala.regua_custo_sala.mais.pressed.emit()
	juiz.camada.paginas_sala.regua_custo_sala.mais.pressed.emit()
	_conferir(await _ate(func(): return bia.camada.paginas_sala.regua_resumo.valor == 2), "todos veem a barra do custo")
	juiz.camada.paginas_sala._mudar_total(-1)
	juiz.camada.paginas_sala._mudar_total(-1)
	_conferir(await _ate(func(): return caio.salas.rede.pessoas.size() == 3 and caio.salas.rede.ajustes.alvo_livre == false), "menos lugares, mas nunca menos que as pessoas")
	bia.camada.voltar()
	await _ate(func(): return _gente() == 2)
	juiz.camada.paginas_sala._mudar_total(-1)
	_conferir(await _ate(func(): return caio.salas.rede.lugar == 1 and caio.salas.rede.pessoas.size() == 2), "com menos lugares, quem ficou chega para a frente")
	juiz.camada.voltar()
	_conferir(juiz.camada.atual == "sala" and juiz.salas.rede.ligada, "Voltar das configurações fica na sala")
	juiz.camada.pronto.emit()
	_conferir(await _ate(func(): return juiz.camada.paginas_sala.botao_ajustes.disabled), "pronto, não dá mais para mudar")
	juiz.salas.rede.ajustar(4, {"modo": "classico"})
	caio.salas.rede.ajustar(4, {"modo": "classico"})
	caio.camada.pronto.emit()
	_conferir(await _ate(func(): return caio.regras != null), "a partida começa")
	_conferir(caio.regras.modo == Regras.CRITICAL and caio.regras.maos.size() == 2 and not caio.regras.alvo_livre and caio.regras.ajudar_outros and caio.regras.ajuste_custo == 2 and juiz.regras.ajuste_custo == 2, "com as configurações escolhidas")


## Um convidado vira a mesa: só mostra o jogo, e o lugar dele fica para outra pessoa.
func _testar_mesa() -> void:
	await _reunir(Regras.CRITICAL, 3)  # 4 jogadores e a mesa: o caso mais cheio
	bia.salas.rede.renomear("TVSALA")
	_conferir(await _ate(func(): return juiz.salas.conhecidos.has("TVSALA")), "o apelido chega antes de virar mesa")
	bia.camada.virar_mesa.emit(true)
	_conferir(await _ate(func(): return [bia, caio].all(func(t): return t.salas.rede.mesas() == [1]) and juiz.salas.rede.pessoas.size() == 5 and juiz.salas.rede.vagas() == 4), "a mesa ganha um lugar extra")
	_conferir(not caio.camada.paginas_sala.botao_mesa.disabled and not bia.camada.paginas_sala.botao_mesa.disabled and bia.camada.paginas_sala.sou_mesa, "cabe mais de uma mesa")
	bia.camada.virar_mesa.emit(false)
	_conferir(await _ate(func(): return [bia, caio].all(func(t): return t.salas.rede.mesas().is_empty()) and juiz.salas.rede.pessoas.size() == 4), "dá para voltar a jogar")
	bia.camada.virar_mesa.emit(true)
	await _ate(func(): return [juiz, bia, caio].all(func(t): return t.salas.rede.mesas() == [1]))
	# Uma mesa não é jogador: o nome dela não aparece nem vai para um bot, e ela volta como mesa se cair.
	_conferir([juiz, caio].all(func(t): return not t.salas.rede.apelidos().has("TVSALA") and not t._conhecidos().has("TVSALA")), "o nome da mesa não vai para os bots")
	_derrubar(bia)
	await _ate(func(): return juiz.salas.rede.mesas().is_empty())
	bia.salas.rede._tentar_em = 0.0
	_conferir(await _ate(func(): return juiz.salas.rede.mesas().size() == 1 and bia.salas.rede.conectada) and bia.camada.paginas_sala.sou_mesa and juiz.salas.rede.vagas() == 4, "a mesa que cai na sala de espera volta como mesa")
	juiz.pausa = 30.0
	await _prontos()
	_conferir(await _ate(func(): return bia.regras != null and caio.regras != null), "a partida começa com a mesa")
	_conferir(bia.sou_mesa() and bia.regras.maos.map(func(m): return m.size()) == [0, 7, 7, 7, 7], "a mesa não tem cartas e vê quantas os outros têm")
	_conferir(range(1, 5).all(func(j): return bia.regras.maos[j].all(func(c): return c == null)), "e não recebe as cartas de ninguém")
	_conferir(bia.placas.linha.get_child_count() == 4 and not bia.placa_voce.visible and not bia.mao.visible, "a mesa mostra todos os jogadores")
	_conferir(caio.placas._gente().size() == 4 and juiz.placas._gente().size() == 4 and [caio, juiz].all(func(t): return t.placas.em_lista() and not t.regras.mesas.any(func(m): return t.placas._todos.has(m))), "os outros não veem a mesa como adversário")
	_conferir(caio.nesta_linha().map(func(j): return caio.regras.nomes[j]).has(_bot(3)) and range(4).filter(func(l): return not juiz.salas.rede.pessoa(l)).all(func(l): return caio.regras.nomes.has(_bot(l))), "o computador ocupa o lugar vazio")
	juiz.pausa = 0.02
	await get_tree().create_timer(0.5).timeout
	bia.abrir_menu()
	_conferir(await _ate(func(): return not juiz.salas.rede.pessoa(4)) and juiz.regras.vencedor < 0 and juiz.regras.mesas == [4], "a partida continua sem a mesa")


## 8 jogadores e duas mesas, uma delas de quem criou: o maior caso dos testes.
func _testar_sala_cheia() -> void:
	await _reunir(Regras.CRITICAL, 7)
	juiz.camada.virar_mesa.emit(true)
	bia.camada.virar_mesa.emit(true)
	_conferir(await _ate(func(): return caio.salas.rede.mesas() == [0, 1] and caio.salas.rede.vagas() == 8 and caio.salas.rede.pessoas.size() == 10), "8 lugares e duas mesas")
	juiz.pausa = 30.0
	await _prontos()
	_conferir(juiz.sou_mesa() and bia.sou_mesa() and not caio.sou_mesa(), "as duas mesas só mostram")
	_conferir(juiz.placas.linha.get_child_count() == 8 and bia.placas.linha.get_child_count() == 8 and caio.placas._todos.size() == 8, "todos os jogadores aparecem, e as mesas não")
	_conferir(juiz.regras.vez == 2 and juiz.regras.jogadores() == 8, "a vez começa em quem joga")
	_conferir(bia.regras.maos.slice(1).all(func(m): return m.all(func(c): return c == null)), "nenhuma mesa recebe cartas")
	var nomes: Array = caio.regras.nomes.duplicate()
	nomes.sort()
	_conferir(range(1, 10).all(func(i): return nomes.count(nomes[i]) == 1 or nomes[i] == juiz.Idiomas.texto("MESA")), "nomes diferentes: %s" % [nomes])
	_conferir(juiz.regras.maos.map(func(m): return m.size()).reduce(func(a, b): return a + b) >= 56, "todos recebem cartas")
	juiz.pausa = 0.02


## Uma mesa sozinha na sala: a partida é só entre os computadores, até o fim.
func _testar_so_bots() -> void:
	for tela in [juiz, bia, caio]:
		tela.abrir_menu()
	await _quadros(5)
	for dados in [[Regras.CLASSICO, 2], [Regras.SOBREVIVENCIA, 3], [Regras.CRITICAL, 8]]:
		juiz.abrir_menu()
		juiz.salas.criar_sala(dados[1] - 1, dados[0], {})
		await _ate(func(): return _gente() == 1 and juiz.camada.atual == "sala")
		juiz.camada.virar_mesa.emit(true)
		_conferir(await _ate(func(): return juiz.salas.rede.mesas() == [0]), "quem criou vira mesa")
		juiz.pausa = 30.0
		await _prontos([juiz])
		_conferir(juiz.regras != null and juiz.sou_mesa() and juiz.regras.jogadores() == dados[1] * (2 if juiz.regras.tem_ondas() else 1), "uma mesa sozinha começa com %d bots" % dados[1])
		var inimigos: Array = range(juiz.regras.maos.size()).filter(func(j): return juiz.regras.tem_ondas() and juiz.regras.times[j] == Regras.BOTS)
		_conferir(range(1, juiz.regras.nomes.size()).all(func(j): return j in inimigos or juiz.regras.mesas.has(j) or juiz.regras.nomes[j].begins_with("[BOT] ")) and juiz.placas.linha.get_child_count() == juiz.regras.jogadores(), "todos aparecem, com [BOT] no nome: %s" % [juiz.regras.nomes])
		_conferir(inimigos.map(func(j): return juiz.regras.nomes[j]) == range(inimigos.size()).map(func(i): return "Bot %d" % (i + 1)), "os inimigos da Sobrevivência só têm número: %s" % [juiz.regras.nomes])
		juiz.pausa = 0.02
		juiz.seguir()
		var antes: int = juiz.regras.descarte.size()
		_conferir(await _ate(func(): return juiz.regras.descarte.size() > antes + 1, 20.0), "os bots jogam sozinhos")
		juiz.partida += 1
		for i in 5000:
			if juiz.regras.vencedor >= 0:
				break
			if juiz.regras.falta_rolar:
				juiz.regras.rolar_vez()
			else:
				Robo.jogar(juiz.regras)
		juiz.seguir()
		_conferir(await _ate(func(): return juiz.regras.vencedor > 0 and juiz.camada != null, 20.0), "e a partida chega ao fim")
	juiz.salas.jogar_outra()
	_conferir(await _ate(func(): return juiz.regras != null and juiz.regras.vencedor < 0 and juiz.sou_mesa()), "dá para ver outra em seguida")


## A TV cria a sala: é o juiz e também a mesa.
func _testar_mesa_que_cria() -> void:
	await _reunir(Regras.CLASSICO, 1 + 1)
	juiz.camada.virar_mesa.emit(true)
	await _ate(func(): return caio.salas.rede.mesas() == [0])
	juiz.camada.paginas_sala._mudar_total(-1)
	_conferir(await _ate(func(): return caio.salas.rede.vagas() == 2 and caio.salas.rede.pessoas.size() == 3), "a mesa não conta no número de jogadores")
	for tela in [bia, caio]:
		tela.automatico = false
	await _prontos()
	# Se a mão dela não tem carta que sirva, a compra automática já pode ter passado a vez.
	_conferir(juiz.sou_mesa() and juiz.regras.maos[0].is_empty() and (juiz.regras.vez == 1 or juiz.salas.lances[0][1] == 1), "quem criou só mostra, e o primeiro convidado começa")
	_conferir(bia.minha_vez() or bia.comprando or juiz.regras.vez != 1, "o convidado joga")
	_conferir(bia.regras.nomes[1] == juiz.Idiomas.texto("JOGADOR_NUMERO", {"total": 2}), "os nomes não contam a mesa")
	await _arrumar([[], [_num(0, 5)], [_num(0, 7), _num(0, 8)]], 1, _num(0, 1))
	bia._clicar_carta(bia.regras.maos[0][0])
	_conferir(await _ate(func(): return juiz.regras.vencedor == 1 and caio.regras.vencedor == 2), "a partida termina")
	_conferir(await _ate(func(): return juiz.camada != null and caio.camada != null), "a mesa mostra o fim")
	for tela in [juiz, bia, caio]:
		tela.salas.jogar_outra()
	_conferir(await _ate(func(): return juiz.regras != null and juiz.regras.vencedor < 0 and juiz.sou_mesa() and caio.regras != null and caio.regras.vencedor < 0), "outra partida, com a mesma mesa")


func _testar_segredo_e_jogada() -> void:
	await _reunir(Regras.CLASSICO)
	await _prontos()
	# Compara com o juiz, e não com 7 cartas: quem começa sem carta que sirva já comprou uma.
	var tamanhos := func(tela, volta): return range(3).map(func(i): return tela.regras.maos[(i + volta) % 3].size())
	_conferir(await _ate(func(): return tamanhos.call(bia, 0) == tamanhos.call(juiz, 1)), "o convidado vê quantas cartas cada um tem")
	_conferir(bia.regras.maos[1].all(func(c): return c == null) and bia.regras.monte.all(func(c): return c == null), "as cartas dos outros e do monte não chegam")
	_conferir(bia.regras.maos[0].map(func(c): return c.id) == juiz.regras.maos[1].map(func(c): return c.id), "a mão é a mesma do juiz")
	_conferir(await _ate(func(): return bia.regras.vez == posmod(juiz.regras.vez - 1, 3) and caio.regras.vez == posmod(juiz.regras.vez - 2, 3)), "cada um vê a vez do seu lugar")
	_conferir(bia.regras.nomes[2] == juiz.Idiomas.texto("JOGADOR_NUMERO", {"total": 1}), "o convidado vê o nome de quem criou")
	var cinco := _num(0, 5)
	await _arrumar([[_num(1, 1), _num(1, 2)], [cinco, _num(0, 6), _num(1, 3)], [_num(0, 7), _num(0, 8)]], 1, _num(0, 1))
	_conferir(juiz.salas.aguardando == 1 and bia.minha_vez() and not caio.minha_vez() and not juiz.minha_vez(), "o juiz espera o convidado da vez")
	bia._clicar_carta(bia.regras.maos[0][0])
	_conferir(await _ate(func(): return caio.minha_vez()), "a jogada do convidado passa a vez")
	_conferir(juiz.regras.topo() == cinco and bia.regras.topo().id == cinco.id and caio.regras.topo().id == cinco.id, "a carta jogada aparece para todos")
	_conferir(bia.historico[-1].begins_with(juiz.Idiomas.texto("VOCE")) and not caio.historico[-1].begins_with(juiz.Idiomas.texto("VOCE")), "a frase fala com quem jogou")


func _testar_pedidos_ruins() -> void:
	var alheia: Carta = juiz.regras.maos[0][0]
	var antes: Array = juiz.regras.maos.map(func(m): return m.size())
	bia.salas.rede.pedir("jogar", [juiz.regras.maos[1][0].id, -1])
	caio.salas.rede.pedir("jogar", [alheia.id, -1])
	for ruim in [["jogar", []], ["jogar", ["x", {}, [], 3]], ["jogar", [null]], ["responder", [1]], ["nao_responder", []], ["iniciar", [4]], ["free", []]]:
		caio.salas.rede.pedir(ruim[0], ruim[1])
	await get_tree().create_timer(0.3).timeout
	_conferir(juiz.regras.maos.map(func(m): return m.size()) == antes and juiz.salas.aguardando == 2, "pedidos fora da vez ou errados não mudam nada")
	caio._clicar_carta(caio.regras.maos[0][0])
	_conferir(await _ate(func(): return juiz.regras.maos[2].size() == 1), "depois deles, a jogada certa vale")


func _testar_resposta() -> void:
	await _reunir(Regras.CRITICAL)
	await _prontos()
	var reverse := Carta.new(1, Carta.Tipo.INVERTER)
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(0, 6), _num(1, 3)], [reverse, _num(0, 8), _num(1, 8)]], 1, _num(0, 1))
	# Para Bia (lugar 1), o alvo Caio (lugar 2) é o jogador 1.
	var ataque: String = bia.regras.maos[0][0].nome()
	bia.agir(bia.regras.jogar.bind(bia.regras.maos[0][0], -1, 1, false))
	_conferir(await _ate(func(): return caio.minha_resposta() and caio.camada != null), "o atacado recebe a janela de resposta")
	_conferir(juiz.regras.pendente.alvo == 2 and juiz.salas.aguardando == 2, "o alvo girado é o certo")
	caio.livre_em = 0
	caio.janelas.responder(caio.regras.respostas()[0])
	_conferir(await _ate(func(): return juiz.regras.pendente.is_empty()), "a resposta chega ao juiz")
	var avisos := func(tela): return tela.efeitos.avisos.filter(func(a): return is_instance_valid(a) and "fim" in a)
	_conferir(await _ate(func(): return avisos.call(bia).size() == 1), "quem atacou recebe o aviso da resposta")
	var aviso = avisos.call(bia)[0]
	_conferir(aviso.frase == juiz.Idiomas.texto("REACAO_NO_SEU", {"jogador": bia.regras.nomes[1], "resposta": reverse.nome(), "carta": ataque}) and aviso.fim == juiz.Idiomas.texto("REACAO_VOLTA_VOCE"), "e ele fala com quem atacou: " + aviso.frase)
	_conferir(juiz.regras.vida[1] < 40 and juiz.regras.vida[2] == 40, "o Reverse devolve o dano a quem atacou")
	_conferir(await _ate(func(): return bia.regras.vida[0] == juiz.regras.vida[1] and caio.regras.vida[2] == juiz.regras.vida[1]), "as barras são iguais para todos")


func _testar_saida_de_convidado() -> void:
	juiz.pausa = 30.0
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(0, 6), _num(1, 3)], [_num(0, 7), _num(0, 8), _num(1, 8)]], 1, _num(0, 1))
	bia.abrir_menu()
	_conferir(await _ate(func(): return not juiz.salas.rede.pessoa(1)), "o juiz percebe a saída")
	_conferir(juiz.regras.nomes[1] == _bot(1) and juiz.salas.aguardando == -1, "o computador assume na hora o lugar de quem sai de propósito")
	_conferir(await _ate(func(): return caio.regras.nomes[2] == _bot(1)), "os outros ficam sabendo")
	_conferir(bia.salas.rede.lugar_guardado().is_empty(), "quem sai de propósito não tem lugar guardado")
	juiz.pausa = 0.02


## Corta a conexão sem avisar, como um celular sem sinal. "impedir" segura as novas tentativas.
func _derrubar(tela, impedir := true) -> void:
	tela.salas.rede._tomada.close(-1)
	tela.salas.rede._tomada = null
	tela.salas.rede._perder()
	if impedir:
		tela.salas.rede._tentar_em = INF


func _testar_quedas() -> void:
	await _reunir(Regras.CLASSICO)
	await _prontos()
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(0, 6), _num(1, 3)], [_num(0, 7), _num(0, 8), _num(1, 8)]], 1, _num(0, 1))
	_derrubar(bia)
	_conferir(await _ate(func(): return juiz.salas.presentes == [1, 2, 1] and caio.salas.presentes == [1, 2, 1]), "todos veem quem caiu")
	_conferir(juiz.salas.aguardando == 1 and juiz.regras.vez == 1, "a partida espera quem caiu")
	_conferir(caio.aviso.text.contains("0:0") and bia.aviso.text.contains(":"), "o tempo que falta aparece")
	var mao_antes: Array = bia.regras.maos[0].map(func(c): return c.id)
	bia._clicar_carta(bia.regras.maos[0][0])
	_conferir(not bia.salas.esperando, "sem conexão não dá para jogar")
	bia.salas.rede._tentar_em = 0.0
	_conferir(await _ate(func(): return juiz.salas.presentes == [1, 1, 1] and bia.salas.presentes == [1, 1, 1]), "volta sozinho para o mesmo lugar")
	_conferir(bia.regras.maos[0].map(func(c): return c.id) == mao_antes, "com a mesma mão")
	bia._clicar_carta(bia.regras.maos[0][0])
	_conferir(await _ate(func(): return juiz.regras.maos[1].size() == 2), "e continua jogando")
	# Bia troca de rede: volta antes de o servidor notar a queda, e a jogada se perdeu no caminho.
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(0, 6), _num(1, 3)], [_num(0, 7), _num(0, 8), _num(1, 8)]], 1, _num(0, 1))
	var velha: WebSocketPeer = bia.salas.rede._tomada
	bia.salas.esperando = true
	bia.salas.rede._tomada = null
	bia.salas.rede._perder()
	_conferir(await _ate(func(): return bia.salas.rede.conectada and bia.minha_vez()), "quem troca de rede recebe a partida de novo")
	bia.livre_em = 0
	bia._clicar_carta(bia.regras.maos[0][0])
	_conferir(await _ate(func(): return juiz.regras.maos[1].size() == 2), "e joga normalmente")
	velha.close(-1)
	# Caio fecha o jogo e abre de novo.
	await _ate(func(): return caio.minha_vez())
	caio = await _reabrir(caio)
	_conferir(caio.camada.pode_voltar, "o menu oferece a volta")
	await _ate(func(): return juiz.salas.presentes == [1, 1, 2])
	caio.camada.voltar_partida.emit()
	_conferir(await _ate(func(): return caio.regras != null and caio.minha_vez() and caio.regras.maos[0].size() == 3), "quem fechou o jogo volta para a mesma mão")
	# Cai outra pessoa que não é a da vez: ninguém espera.
	_derrubar(bia)
	await _ate(func(): return juiz.salas.presentes == [1, 2, 1])
	caio._clicar_carta(caio.regras.maos[0][0])
	_conferir(await _ate(func(): return juiz.regras.maos[2].size() == 2), "quem está na vez joga, mesmo com outro fora")
	bia.salas.rede._tentar_em = 0.0
	_conferir(await _ate(func(): return bia.regras.maos[1].size() == juiz.regras.maos[2].size()), "quem volta vê o que aconteceu")


## Troca a tela por outra nova, que só tem o que ficou guardado no aparelho.
func _reabrir(tela) -> Node:
	var nome: String = tela.name
	tela.salas.rede._tomada.close(-1)
	tela.name = "Velha"
	tela.queue_free()
	var nova := _criar(nome)
	await _quadros(5)
	return nova


func _testar_volta_do_dono() -> void:
	await _reunir(Regras.CRITICAL)
	await _prontos()
	var reverse := Carta.new(1, Carta.Tipo.INVERTER)
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(0, 6), _num(1, 3)], [reverse, _num(0, 8), _num(1, 8)]], 1, _num(0, 1))
	bia.agir(bia.regras.jogar.bind(bia.regras.maos[0][0], -1, 1, false))
	await _ate(func(): return caio.minha_resposta())
	var antes: Dictionary = juiz.Visao.salvar(juiz.regras)
	await get_tree().create_timer(0.1).timeout
	var lidas: Array = juiz.historico.duplicate()
	juiz = await _reabrir(juiz)
	_conferir(await _ate(func(): return caio.salas.presentes == [2, 1, 1]) and not caio.salas.rede.pode_jogar(), "sem o juiz, todos esperam")
	juiz.camada.voltar_partida.emit()
	_conferir(await _ate(func(): return juiz.regras != null), "quem criou a sala também volta")
	_conferir(juiz.Visao.salvar(juiz.regras) == antes, "com a partida inteira igual, até a resposta pendente")
	_conferir(lidas.size() > 0 and juiz.historico == lidas and juiz.cores_do_historico.size() == lidas.size(), "o histórico volta junto: %s" % [juiz.historico])
	_conferir(await _ate(func(): return caio.minha_resposta() and caio.salas.rede.pode_jogar() and caio.camada != null), "a janela de resposta continua")
	caio.livre_em = 0
	caio.janelas.responder(caio.regras.respostas()[0])
	_conferir(await _ate(func(): return juiz.regras.vida[1] < 40), "e a partida segue")


## Quem perde um pedaço da partida pede o que faltou e fica com a lista inteira, sem repetir nada.
func _testar_historico() -> void:
	await _reunir(Regras.CLASSICO)
	juiz.pausa = 30.0
	await _prontos()
	for i in 5:
		juiz.regras._contar("PASSOU", i % 3)
	juiz.salas.enviar_visoes()
	_conferir(await _ate(func(): return bia.historico.size() == juiz.historico.size() and caio.historico.size() == juiz.historico.size()), "todos têm a mesma lista")
	var inteira: Array = bia.historico.duplicate()
	for falta in [inteira.size(), 2]:
		bia.salas.recebidos -= falta
		bia.historico.resize(bia.salas.recebidos)
		bia.cores_do_historico.resize(bia.salas.recebidos)
		juiz.salas._enviar_visao(1)
		_conferir(await _ate(func(): return bia.historico == inteira) and bia.salas.recebidos == inteira.size(), "recupera as %d linhas que faltavam" % falta)
	for i in 400:
		juiz.regras._contar("JOGOU", i % 3, {"carta": juiz.regras.topo()})
	juiz.salas.enviar_visoes()
	bia.salas.recebidos = 0
	bia.historico.clear()
	bia.cores_do_historico.clear()
	juiz.salas._enviar_visao(1)
	_conferir(await _ate(func(): return bia.historico.size() == juiz.salas.LANCES_ENVIADOS) and bia.salas.rede.conectada and juiz.salas.rede.conectada, "em uma partida enorme, vêm as últimas, sem cair")
	juiz.pausa = 0.02


func _testar_tempo_esgotado() -> void:
	await _reunir(Regras.CLASSICO)
	await _prontos()
	await _arrumar([[_num(1, 1), _num(1, 2)], [_num(0, 5), _num(1, 6), _num(1, 3)], [_num(0, 7), _num(0, 8), _num(1, 8)]], 2, _num(0, 1))
	_derrubar(caio)
	await get_tree().create_timer(1.5).timeout
	_conferir(juiz.regras.vez == 2 and juiz.salas.aguardando == 2, "antes do tempo acabar, ninguém joga por quem caiu")
	_conferir(await _ate(func(): return not juiz.salas.rede.pessoa(2), 4.0), "o tempo acaba")
	_conferir(await _ate(func(): return juiz.regras.vez != 2), "o computador assume e a partida continua")
	caio.salas.rede._tentar_em = 0.0
	_conferir(await _ate(func(): return caio.regras == null and caio.camada.paginas_sala.texto_conexao.text == "MENU_REDE_PASSOU"), "quem volta tarde é avisado")


## Os convidados jogam sozinhos, pelos mesmos caminhos de quem clica.
func _jogar_por(tela) -> void:
	if tela.regras == null or tela.regras.vencedor >= 0:
		return
	tela.livre_em = 0
	if tela.minha_resposta():
		var cartas: Array = tela.regras.respostas()
		tela.janelas.responder(cartas[0] if randf() < 0.7 else null)
	elif tela.minha_vez() and not tela.comprando:
		var opcoes: Array = tela.regras.cartas_jogaveis()
		if opcoes.is_empty():
			return
		var carta: Carta = opcoes.pick_random()
		var alvo := -1
		if tela.regras.pode_ativar(carta) and tela.regras.maos[0].size() > 1:
			alvo = tela.regras.alvos(carta).pick_random()
		tela.agir(tela.regras.jogar.bind(carta, randi_range(0, 3), alvo, randf() < 0.5))


func _iguais(tela, lugar: int) -> bool:
	var a = juiz.regras
	var b = tela.regras
	var n: int = a.maos.size()
	for i in n:
		var j := (i + lugar) % n
		if a.maos[j].size() != b.maos[i].size() or (a.modo != Regras.CLASSICO and [a.vida[j], a.escudo[j], a.energia[j]] != [b.vida[i], b.escudo[i], b.energia[i]]):
			return false
	return a.topo().id == b.topo().id and a.cor_ativa == b.cor_ativa and a.vencedor == (b.vencedor if b.vencedor < 0 else (b.vencedor + lugar) % n)


func _testar_partidas_inteiras() -> void:
	juiz.automatico = true
	juiz.sortear_ordem = true
	for modo in [Regras.CLASSICO, Regras.CRITICAL, Regras.ARENA]:
		await _reunir(modo, 3)
		for i in (5 if modo != Regras.ARENA else 1):
			if i == 0:
				await _prontos()  # 3 pessoas e 1 computador
				if modo == Regras.ARENA:
					juiz.regras.vida = [6, 6, 6, 6]  # inteira, ela seria longa demais para o teste
					juiz.regras.vida_maxima = [6, 6, 6, 6]
					juiz.regras.ajuste_custo = -3
			else:
				for tela in [juiz, bia, caio]:
					tela.salas.jogar_outra()
				_conferir(await _ate(func(): return juiz.regras != null and juiz.regras.vencedor < 0 and bia.salas.sala == [juiz.partida] and caio.salas.sala == [juiz.partida]), "todos pedem outra partida")
			await _ate(func(): return not bia.regras.falta_ordem and not caio.regras.falta_ordem)
			var certa: Array = juiz.regras.ordem
			_conferir(certa.size() == 4 and bia.regras.ordem == certa.map(func(l): return posmod(l - 1, 4)) and caio.regras.ordem == certa.map(func(l): return posmod(l - 2, 4)), "a ordem sorteada é a mesma para todos")
			var terminou: bool = await _ate(func():
				_jogar_por(bia)
				_jogar_por(caio)
				return juiz.regras.vencedor >= 0, 20.0)
			_conferir(terminou, "partida %s %d chega ao fim (vez %d, esperando %d)" % [modo, i, juiz.regras.vez, juiz.salas.aguardando])
			_conferir(await _ate(func(): return bia.regras.vencedor >= 0 and caio.regras.vencedor >= 0), "o fim chega aos convidados")
			_conferir(_iguais(bia, 1) and _iguais(caio, 2), "partida %s %d termina igual para todos" % [modo, i])
	_conferir(await _ate(func(): return bia.camada != null and juiz.camada != null), "a janela do fim aparece")
	juiz.automatico = false
	juiz.sortear_ordem = false


## Sobrevivência com 3 pessoas e um lugar livre: bots que chegam, alguém que sai e o fim igual para todos.
func _testar_ondas() -> void:
	await _reunir(Regras.CRITICAL, 5)
	juiz.camada.mostrar("ajustes")
	juiz.camada.paginas_sala._mudar_ajuste("modo", Regras.SOBREVIVENCIA)
	_conferir(await _ate(func(): return caio.salas.rede.ajustes.get("modo") == Regras.SOBREVIVENCIA and caio.salas.rede.pessoas.size() == 4), "na Sobrevivência, a sala diminui para 4")
	juiz.camada.paginas_sala._mudar_total(1)
	_conferir(juiz.camada.paginas_sala.total_sala == 4 and juiz.camada.paginas_sala.mais_sala.disabled, "e não passa de 4")
	juiz.camada.voltar()
	juiz.pausa = 30.0
	await _prontos()
	var r = juiz.regras
	_conferir(r.mesas == [3] and r.vivos_do_time(Regras.PESSOAS) == [0, 1, 2] and r.vivos_do_time(Regras.BOTS) == [4, 5, 6], "o lugar livre não joga, e chega 1 bot por pessoa")
	_conferir(await _ate(func(): return _iguais(bia, 1) and _iguais(caio, 2)), "todos começam iguais")
	_conferir([juiz, bia, caio].all(func(t): return t.placas._todos.size() == 6 and t.nesta_linha().filter(func(j): return t.regras.amigos(0, j)).size() == 2), "cada pessoa vê dois amigos e três bots")
	juiz.partida += 1
	r.falta_rolar = false
	r.dado_fixo = 10
	r.vez = 0
	r.vida[4] = 5
	r.energia = [40, 20, 20, 0, 20, 20, 20]
	r.maos[0] = [_num(0, 7), _num(1, 1), _num(1, 2)]
	r.maos[0][0].id = 900
	r.maos[4] = [_num(3, 1), _num(3, 2)]  # sem Block nem Reverse
	r.descarte[-1] = _num(0, 5)
	r.descarte[-1].id = 901
	r.cor_ativa = 0
	juiz.seguir()
	await _ate(func(): return _iguais(bia, 1) and _iguais(caio, 2))
	r.jogar(r.maos[0][0], -1, 4)
	juiz.partida += 1
	juiz.seguir()
	_conferir(await _ate(func(): return bia.regras.derrotados == 1 and caio.regras.derrotados == 1) and _iguais(bia, 1) and _iguais(caio, 2), "o bot cai, e o prêmio chega a todos")
	_conferir(bia.regras.quedas == r.quedas and bia.placar.text == juiz.placar.text, "o placar é o mesmo para todos: " + bia.placar.text)
	# Chegam mais bots do que os lugares que havia: a roda cresce para todos.
	var antes: int = r.maos.size()
	for i in 4:
		r._chegar_bot(15)
	juiz.partida += 1
	juiz.seguir()
	_conferir(r.maos.size() == antes + 3 and await _ate(func(): return bia.regras.maos.size() == r.maos.size() and caio.regras.maos.size() == r.maos.size()), "a roda cresce com os bots")
	_conferir(_iguais(bia, 1) and _iguais(caio, 2), "e tudo continua no lugar certo")
	_conferir([[bia, 1], [caio, 2]].all(func(d): return range(1, r.maos.size()).all(func(i): return i == (3 - d[1]) or (i + d[1]) % r.maos.size() < 3 or d[0].regras.nomes[i] == r.nomes[(i + d[1]) % r.maos.size()])), "os bots novos têm o mesmo nome para todos: %s %s" % [r.nomes, bia.regras.nomes])
	_conferir([juiz, bia, caio].all(func(t): return t.quantidades.size() == r.maos.size() and t.nesta_linha().size() == 8 and t.placas._todos.size() == 9), "e todos os quadros aparecem")
	bia.abrir_menu()
	_conferir(await _ate(func(): return not juiz.salas.rede.pessoa(1)), "o juiz percebe a saída de uma pessoa")
	_conferir(r.nomes[1] == _bot(1) and r.times[1] == Regras.PESSOAS and juiz.regras.amigos(0, 1), "o computador assume, no time das pessoas")
	_conferir(await _ate(func(): return caio.regras.nomes[(1 - 2 + r.maos.size()) % r.maos.size()] == _bot(1)), "e quem ficou vê o nome novo")
	# Até o fim.
	juiz.pausa = 0.02
	juiz.automatico = true
	r.dado_fixo = 0
	for lugar in 3:
		r.vida[lugar] = 4
		r.escudo[lugar] = 0
	juiz.seguir()
	_conferir(await _ate(func():
		_jogar_por(caio)
		return r.vencedor >= 0, 25.0), "a Sobrevivência chega ao fim")
	juiz.automatico = false
	_conferir(r.vivos_do_time(Regras.PESSOAS).is_empty() and await _ate(func(): return caio.regras.vencedor >= 0 and caio.camada != null and juiz.camada != null), "o fim chega a todos")
	_conferir(caio.regras.onda == r.onda and caio.regras.derrotados == r.derrotados and _iguais(caio, 2), "com a mesma onda")
	for tela in [juiz, caio]:
		tela.salas.jogar_outra()
	_conferir(await _ate(func(): return juiz.regras != null and juiz.regras.vencedor < 0 and juiz.regras.onda == 1 and caio.regras != null and caio.regras.vencedor < 0 and caio.regras.maos.size() == juiz.regras.maos.size()), "jogar outra recomeça da primeira onda")
	_conferir(_iguais(caio, caio.salas.rede.lugar), "e todos começam iguais de novo")


func _testar_saida_do_dono() -> void:
	juiz.abrir_menu()
	_conferir(await _ate(func(): return bia.regras == null and caio.regras == null), "sem o dono, todos voltam ao menu")
	_conferir(bia.camada.paginas_sala.texto_conexao.text == "MENU_REDE_FECHOU", "o convidado sabe o que aconteceu")
	juiz.nova_partida(1)
	_conferir(juiz.regras.nomes[1] == _bot(1) and juiz.salas.aguardando == -1 and juiz.minha_vez(), "um jogador continua funcionando")

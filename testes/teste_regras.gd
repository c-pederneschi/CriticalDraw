extends Node
## Testes das regras. No Godot, abra teste_regras.tscn e aperte F6.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Robo := preload("res://scripts/robo.gd")

var certos := 0
var falhas := 0


func _ready() -> void:
	_testar_baralho()
	_testar_combinacao()
	_testar_efeitos()
	_testar_sentido_invertido()
	_testar_acumulo()
	_testar_compra()
	_testar_monte_acabando()
	_testar_vitoria()
	_testar_partidas_completas()
	print("RESULTADO: %d certos, %d falhas" % [certos, falhas])


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


## Mesa controlada: topo é 5 vermelho e cada jogador tem dois 1 azuis.
func _mesa(jogadores: int, cartas: Array) -> Regras:
	var r := Regras.new()
	r.iniciar(jogadores, 1)
	for j in jogadores:
		r.maos[j] = [_num(1, 1), _num(1, 1)]
	r.maos[0].append_array(cartas)
	r.descarte = [_num(0, 5)]
	r.cor_ativa = 0
	return r


func _num(cor: int, numero: int) -> Carta:
	return Carta.new(cor, Carta.Tipo.NUMERO, numero)


func _testar_baralho() -> void:
	var cartas := Regras.criar_baralho()
	_conferir(cartas.size() == 108, "baralho tem 108 cartas")
	_conferir(cartas.filter(func(c): return c.tipo == Carta.Tipo.NUMERO and c.numero == 0).size() == 4, "4 zeros")
	_conferir(cartas.filter(func(c): return c.tipo == Carta.Tipo.NUMERO).size() == 76, "76 números")
	_conferir(cartas.filter(func(c): return c.tipo == Carta.Tipo.MAIS_DOIS).size() == 8, "8 cartas +2")
	_conferir(cartas.filter(func(c): return c.eh_coringa()).size() == 8, "8 coringas")
	var r := Regras.new()
	r.iniciar(4, 7)
	_conferir(r.maos.all(func(m): return m.size() == 7), "7 cartas para cada")
	_conferir(r.topo().tipo == Carta.Tipo.NUMERO, "começa com número")


func _testar_combinacao() -> void:
	var mesma_cor := _num(0, 9)
	var mesmo_numero := _num(2, 5)
	var diferente := _num(2, 8)
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	var r := _mesa(2, [mesma_cor, mesmo_numero, diferente, coringa])
	_conferir(r.pode_jogar(mesma_cor), "mesma cor pode")
	_conferir(r.pode_jogar(mesmo_numero), "mesmo número pode")
	_conferir(not r.pode_jogar(diferente), "carta diferente não pode")
	_conferir(r.pode_jogar(coringa), "coringa pode")
	_conferir(not r.jogar(coringa), "coringa exige cor")
	_conferir(r.jogar(coringa, 2) and r.cor_ativa == 2, "coringa muda a cor")
	var bloqueio := Carta.new(1, Carta.Tipo.BLOQUEIO)
	r = _mesa(2, [bloqueio])
	r.descarte = [Carta.new(0, Carta.Tipo.BLOQUEIO)]
	_conferir(r.pode_jogar(bloqueio), "mesmo símbolo pode")


func _testar_efeitos() -> void:
	var casos := [
		# tipo, jogadores, próxima vez, cartas do jogador 1, sentido
		[Carta.Tipo.MAIS_DOIS, 3, 2, 4, 1],
		[Carta.Tipo.MAIS_QUATRO, 3, 2, 6, 1],
		[Carta.Tipo.BLOQUEIO, 3, 2, 2, 1],
		[Carta.Tipo.INVERTER, 3, 2, 2, -1],
		[Carta.Tipo.INVERTER, 2, 0, 2, -1],
		[Carta.Tipo.BLOQUEIO, 2, 0, 2, 1],
		[Carta.Tipo.MAIS_DOIS, 2, 0, 4, 1],
		[Carta.Tipo.MAIS_QUATRO, 2, 0, 6, 1],
	]
	for caso in casos:
		var carta := Carta.new(0 if caso[0] != Carta.Tipo.MAIS_QUATRO else 4, caso[0])
		var r := _mesa(caso[1], [carta])
		var nome := "%s com %d jogadores" % [carta.nome(), caso[1]]
		_conferir(r.jogar(carta, 0), nome + ": joga")
		_conferir(r.vez == caso[2], nome + ": próxima vez")
		_conferir(r.maos[1].size() == caso[3], nome + ": cartas do alvo")
		_conferir(r.sentido == caso[4], nome + ": sentido")


func _testar_sentido_invertido() -> void:
	# tipo, próxima vez, cartas do jogador 2 (o próximo, no sentido invertido)
	for caso in [[Carta.Tipo.MAIS_DOIS, 1, 4], [Carta.Tipo.MAIS_QUATRO, 1, 6], [Carta.Tipo.BLOQUEIO, 1, 2], [Carta.Tipo.INVERTER, 1, 2]]:
		var carta := Carta.new(0 if caso[0] != Carta.Tipo.MAIS_QUATRO else 4, caso[0])
		var r := _mesa(3, [carta])
		r.sentido = -1
		r.jogar(carta, 0)
		_conferir(r.vez == caso[1] and r.maos[2].size() == caso[2], carta.nome() + " no sentido invertido")


func _testar_acumulo() -> void:
	var primeiro := Carta.new(0, Carta.Tipo.MAIS_DOIS)
	var resposta := Carta.new(1, Carta.Tipo.MAIS_DOIS)
	var mais_quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
	var r := _mesa(3, [primeiro])
	r.maos[1].append_array([resposta, mais_quatro])
	r.jogar(primeiro)
	_conferir(r.vez == 1 and r.acumulado == 2 and r.maos[1].size() == 4, "quem tem +2 pode responder")
	_conferir(r.cartas_jogaveis() == [resposta], "só outro +2 responde")
	r.jogar(resposta)
	_conferir(r.maos[2].size() == 6 and r.maos[1].size() == 3, "quem não responde compra 4")
	_conferir(r.vez == 0 and r.acumulado == 0 and r.cor_ativa == 1, "quem comprou perde a vez")
	r = _mesa(3, [primeiro])
	r.maos[1].append(resposta)
	r.jogar(primeiro)
	_conferir(r.comprar() and r.maos[1].size() == 5 and r.vez == 2 and r.acumulado == 0, "pode preferir comprar")
	r = _mesa(3, [primeiro])
	r.maos[1] = [resposta]
	r.jogar(primeiro)
	_conferir(r.jogar(resposta) and r.vencedor == 1 and r.maos[2].size() == 2, "responder com a última carta vence")
	r = _mesa(2, [primeiro, Carta.new(2, Carta.Tipo.MAIS_DOIS)])
	r.maos[1].append(resposta)
	r.jogar(primeiro)
	r.jogar(resposta)
	_conferir(r.vez == 0 and r.acumulado == 4, "com 2 jogadores, o acúmulo volta")


func _testar_monte_acabando() -> void:
	var mais_quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
	var r := _mesa(3, [mais_quatro])
	r.monte = [_num(3, 1)]
	r.descarte = [_num(3, 2), _num(3, 3), _num(3, 4), _num(0, 5)]
	r.jogar(mais_quatro, 1)
	_conferir(r.maos[1].size() == 6 and r.topo() == mais_quatro, "+4 recicla o descarte no meio da compra")
	r = _mesa(2, [])
	r.monte = []
	_conferir(r.comprar() and r.vez == 1 and r.maos[0].size() == 2, "sem cartas para comprar, a vez passa")


func _testar_compra() -> void:
	var r := _mesa(2, [])
	r.monte = [_num(2, 8)]
	_conferir(r.comprar() and r.vez == 1, "comprou e não serve: passa a vez")
	var serve := _num(0, 2)
	r = _mesa(2, [_num(0, 3)])
	r.monte = [serve]
	r.comprar()
	_conferir(r.vez == 0 and r.comprada == serve, "comprou e serve: pode jogar")
	_conferir(r.cartas_jogaveis() == [serve], "só a carta comprada pode ser jogada")
	_conferir(not r.comprar(), "não compra duas vezes")
	_conferir(r.passar() and r.vez == 1 and r.comprada == null, "pode passar depois de comprar")
	_conferir(not r.passar(), "não passa sem comprar")
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	r = _mesa(2, [_num(0, 3)])
	r.monte = [coringa]
	_conferir(r.comprar() and r.vez == 0, "pode comprar mesmo tendo carta que serve")
	_conferir(r.jogar(coringa, 3) and r.cor_ativa == 3, "joga o coringa comprado")
	r = _mesa(2, [])
	r.monte = []
	r.descarte = [_num(3, 1), _num(3, 2), _num(0, 5)]
	r.comprar()
	_conferir(r.maos[0].size() == 3 and r.descarte.size() == 1 and r.topo().numero == 5, "monte vazio recicla o descarte")


func _testar_vitoria() -> void:
	var ultima := _num(0, 9)
	var r := _mesa(3, [])
	r.maos[0] = [ultima]
	_conferir(r.jogar(ultima) and r.vencedor == 0, "0 cartas vence")
	_conferir(not r.comprar(), "partida acabada não continua")
	for tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO]:
		var efeito := Carta.new(0 if tipo == Carta.Tipo.MAIS_DOIS else 4, tipo)
		r = _mesa(3, [])
		r.maos[0] = [efeito]
		_conferir(r.jogar(efeito, 0) and r.vencedor == 0 and r.maos[1].size() == 2, "última carta %s vence sem aplicar efeito" % efeito.nome())


func _testar_partidas_completas() -> void:
	var terminou := 0
	var intactas := 0
	var turnos := 0
	for i in 300:
		var r := Regras.new()
		r.iniciar(2 + i % 3, i)
		var limite := 3000
		var intacta := true
		while r.vencedor < 0 and limite > 0:
			Robo.jogar(r)
			limite -= 1
			turnos += 1
			var total: int = r.monte.size() + r.descarte.size()
			for mao in r.maos:
				total += mao.size()
			intacta = intacta and total == 108
		terminou += int(r.vencedor >= 0)
		intactas += int(intacta)
	print("300 partidas: %d terminaram, média de %d jogadas" % [terminou, turnos / 300])
	_conferir(terminou == 300, "todas as partidas terminam")
	_conferir(intactas == 300, "nenhuma carta some ou se repete")

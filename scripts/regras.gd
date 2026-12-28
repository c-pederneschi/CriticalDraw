extends RefCounted
## Regras da partida. Nada visual entra aqui.
## Para dar uma função especial a uma carta, altere _aplicar_efeito().

signal aconteceu(texto: String)

const Carta := preload("res://scripts/carta.gd")
const CARTAS_INICIAIS := 7

var nomes: Array = ["Você", "Bia", "Caio", "Duda"]
var maos: Array = []
var monte: Array = []
var descarte: Array = []
var cor_ativa := 0
var vez := 0
var sentido := 1
var comprada: Carta = null  # carta recém-comprada que ainda pode ser jogada
var acumulado := 0  # cartas a comprar por causa de +2 seguidos
var vencedor := -1
var sorteio := RandomNumberGenerator.new()


static func criar_baralho() -> Array:
	var cartas := []
	for cor in 4:
		cartas.append(Carta.new(cor, Carta.Tipo.NUMERO, 0))
		for repeticao in 2:
			for numero in range(1, 10):
				cartas.append(Carta.new(cor, Carta.Tipo.NUMERO, numero))
			for tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
				cartas.append(Carta.new(cor, tipo))
	for repeticao in 4:
		cartas.append(Carta.new(Carta.Cor.NENHUMA, Carta.Tipo.CORINGA))
		cartas.append(Carta.new(Carta.Cor.NENHUMA, Carta.Tipo.MAIS_QUATRO))
	return cartas


## Use uma semente a partir de 0 para repetir sempre o mesmo sorteio.
func iniciar(jogadores: int, semente := -1) -> void:
	if semente >= 0:
		sorteio.seed = semente
	else:
		sorteio.randomize()
	monte = criar_baralho()
	_embaralhar(monte)
	maos = []
	for jogador in jogadores:
		maos.append([])
		_dar_cartas(jogador, CARTAS_INICIAIS)
	# A primeira carta da mesa é sempre um número.
	var indice := monte.size() - 1
	while monte[indice].tipo != Carta.Tipo.NUMERO:
		indice -= 1
	descarte = [monte.pop_at(indice)]
	cor_ativa = topo().cor
	vez = 0
	sentido = 1
	comprada = null
	acumulado = 0
	vencedor = -1


func topo() -> Carta:
	return descarte.back()


func proximo(passos := 1) -> int:
	return posmod(vez + sentido * passos, maos.size())


func pode_jogar(carta: Carta) -> bool:
	if vencedor >= 0 or not maos[vez].has(carta):
		return false
	if comprada != null and carta != comprada:
		return false
	if acumulado > 0:
		return carta.tipo == Carta.Tipo.MAIS_DOIS
	if carta.eh_coringa() or carta.cor == cor_ativa:
		return true
	if carta.tipo != topo().tipo:
		return false
	return carta.tipo != Carta.Tipo.NUMERO or carta.numero == topo().numero


func cartas_jogaveis() -> Array:
	return maos[vez].filter(pode_jogar)


## Coringas precisam da cor escolhida (0 a 3).
func jogar(carta: Carta, cor_escolhida := -1) -> bool:
	if not pode_jogar(carta):
		return false
	if carta.eh_coringa() and (cor_escolhida < 0 or cor_escolhida > 3):
		return false
	maos[vez].erase(carta)
	descarte.append(carta)
	cor_ativa = cor_escolhida if carta.eh_coringa() else carta.cor
	var texto: String = "%s jogou %s" % [nomes[vez], carta.nome()]
	if carta.eh_coringa():
		texto += " e escolheu " + Carta.NOMES_COR[cor_ativa]
	aconteceu.emit(texto)
	if maos[vez].is_empty():
		vencedor = vez
		return true
	if maos[vez].size() == 1:
		aconteceu.emit("%s está com 1 carta!" % nomes[vez])
	_aplicar_efeito(carta)
	return true


func comprar() -> bool:
	if vencedor >= 0 or comprada != null:
		return false
	if acumulado > 0:
		_receber_acumulado()
		return true
	var novas := _dar_cartas(vez, 1)
	aconteceu.emit("%s comprou 1 carta" % nomes[vez] if novas.size() == 1 else "Não há cartas para comprar")
	if novas.size() == 1 and pode_jogar(novas[0]):
		comprada = novas[0]
	else:
		_avancar(1)
	return true


func passar() -> bool:
	if vencedor >= 0 or comprada == null:
		return false
	aconteceu.emit("%s passou a vez" % nomes[vez])
	_avancar(1)
	return true


func _aplicar_efeito(carta: Carta) -> void:
	match carta.tipo:
		Carta.Tipo.MAIS_DOIS:
			# O próximo pode responder com outro +2. Se não tiver, compra tudo.
			acumulado += 2
			_avancar(1)
			if cartas_jogaveis().is_empty():
				_receber_acumulado()
		Carta.Tipo.MAIS_QUATRO:
			_comprar_e_perder_vez(4)
		Carta.Tipo.BLOQUEIO:
			aconteceu.emit("%s perdeu a vez" % nomes[proximo()])
			_avancar(2)
		Carta.Tipo.INVERTER:
			sentido = -sentido
			# Com 2 jogadores, inverter funciona como bloqueio.
			_avancar(2 if maos.size() == 2 else 1)
		_:
			_avancar(1)


func _receber_acumulado() -> void:
	var novas := _dar_cartas(vez, acumulado)
	aconteceu.emit("%s comprou %d e perdeu a vez" % [nomes[vez], novas.size()])
	acumulado = 0
	_avancar(1)


func _comprar_e_perder_vez(quantidade: int) -> void:
	var alvo := proximo()
	var novas := _dar_cartas(alvo, quantidade)
	aconteceu.emit("%s comprou %d e perdeu a vez" % [nomes[alvo], novas.size()])
	_avancar(2)


func _avancar(passos: int) -> void:
	vez = proximo(passos)
	comprada = null


func _dar_cartas(jogador: int, quantidade: int) -> Array:
	var novas := []
	for i in quantidade:
		if monte.is_empty():
			_reciclar_descarte()
		if monte.is_empty():
			break
		novas.append(monte.pop_back())
	maos[jogador].append_array(novas)
	return novas


func _reciclar_descarte() -> void:
	if descarte.size() < 2:
		return
	var ultima: Carta = descarte.pop_back()
	monte = descarte
	descarte = [ultima]
	_embaralhar(monte)


func _embaralhar(cartas: Array) -> void:
	for i in range(cartas.size() - 1, 0, -1):
		var j := sorteio.randi_range(0, i)
		var guardada = cartas[i]
		cartas[i] = cartas[j]
		cartas[j] = guardada

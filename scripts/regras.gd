extends RefCounted
## Regras da partida. Nada visual entra aqui.
## Para dar uma função especial a uma carta, altere _aplicar_efeito() e confira se modo == CRITICAL.

signal aconteceu(texto: String)
## Momentos que merecem um aviso grande: +2, +4, BLOCK, REVERSE e CRITICAL.
## "jogador" é quem foi atingido (-1 se ninguém) ou quem ficou com 1 carta.
signal destaque(nome: String, jogador: int, total: int)

const Carta := preload("res://scripts/carta.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const CARTAS_INICIAIS := 7
const CLASSICO := "classico"
const CRITICAL := "critical"  # terá efeitos especiais nas cartas; por enquanto joga igual ao clássico

var modo := CLASSICO
var nomes: Array = [Idiomas.texto("VOCE"), "Bia", "Caio", "Duda"]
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
	_contar("JOGOU_COR" if carta.eh_coringa() else "JOGOU", vez, {"carta": carta.nome(), "cor": Carta.nome_da_cor(cor_ativa)})
	if maos[vez].is_empty():
		vencedor = vez
		return true
	if maos[vez].size() == 1:
		_contar("ULTIMA_CARTA", vez)
		destaque.emit("CRITICAL", vez, 0)
	_aplicar_efeito(carta)
	return true


func comprar() -> bool:
	if vencedor >= 0 or comprada != null:
		return false
	if acumulado > 0:
		_receber_acumulado()
		return true
	var novas := _dar_cartas(vez, 1)
	if novas.size() == 1:
		_contar("COMPROU", vez)
	else:
		aconteceu.emit(Idiomas.texto("SEM_CARTAS"))
	if novas.size() == 1 and pode_jogar(novas[0]):
		comprada = novas[0]
	else:
		_avancar(1)
	return true


func passar() -> bool:
	if vencedor >= 0 or comprada == null:
		return false
	_contar("PASSOU", vez)
	_avancar(1)
	return true


## Avisa o que um jogador fez, no idioma atual.
func _contar(chave: String, jogador: int, dados := {}) -> void:
	aconteceu.emit(Idiomas.frase(chave, jogador, nomes[jogador], dados))


func _aplicar_efeito(carta: Carta) -> void:
	match carta.tipo:
		Carta.Tipo.MAIS_DOIS:
			# O próximo pode responder com outro +2. Se não tiver, compra tudo.
			acumulado += 2
			destaque.emit("+2", proximo(), acumulado)
			_avancar(1)
			if cartas_jogaveis().is_empty():
				_receber_acumulado()
		Carta.Tipo.MAIS_QUATRO:
			destaque.emit("+4", proximo(), 4)
			_comprar_e_perder_vez(4)
		Carta.Tipo.BLOQUEIO:
			_contar("PERDEU_VEZ", proximo())
			destaque.emit("BLOCK", proximo(), 0)
			_avancar(2)
		Carta.Tipo.INVERTER:
			sentido = -sentido
			destaque.emit("REVERSE", proximo() if maos.size() == 2 else -1, 0)
			# Com 2 jogadores, inverter funciona como bloqueio.
			_avancar(2 if maos.size() == 2 else 1)
		_:
			_avancar(1)


func _receber_acumulado() -> void:
	var novas := _dar_cartas(vez, acumulado)
	_contar("COMPROU_PERDEU", vez, {"total": novas.size()})
	acumulado = 0
	_avancar(1)


func _comprar_e_perder_vez(quantidade: int) -> void:
	var alvo := proximo()
	var novas := _dar_cartas(alvo, quantidade)
	_contar("COMPROU_PERDEU", alvo, {"total": novas.size()})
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

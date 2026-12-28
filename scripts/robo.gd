extends RefCounted
## Decide a jogada dos adversários controlados pelo computador.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")


static func jogar(regras: Regras) -> void:
	var opcoes := regras.cartas_jogaveis()
	if opcoes.is_empty():
		if not regras.comprar():
			regras.passar()
		return
	var melhor: Carta = opcoes[0]
	for carta in opcoes:
		if _nota(carta, regras) > _nota(melhor, regras):
			melhor = carta
	regras.jogar(melhor, _cor_favorita(regras.maos[regras.vez]))


static func _nota(carta: Carta, regras: Regras) -> int:
	var perigo: bool = regras.maos[regras.proximo()].size() <= 2
	if carta.eh_coringa():
		# Guarda os coringas, a não ser que o próximo esteja quase vencendo.
		return 30 if perigo and carta.tipo == Carta.Tipo.MAIS_QUATRO else 0
	if carta.tipo == Carta.Tipo.NUMERO:
		return 10 + carta.numero
	return 25 if perigo else 12


static func _cor_favorita(mao: Array) -> int:
	var contagem := [0, 0, 0, 0]
	for carta in mao:
		if carta.cor < 4:
			contagem[carta.cor] += 1
	return contagem.find(contagem.max())

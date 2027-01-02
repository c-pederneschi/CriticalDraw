extends RefCounted
## Decide a jogada dos adversários controlados pelo computador.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Numeros := preload("res://scripts/numeros.gd")


static func jogar(regras: Regras) -> void:
	if not regras.pendente.is_empty():
		_responder(regras)
		return
	var opcoes := regras.cartas_jogaveis()
	if opcoes.is_empty():
		if not regras.comprar():
			regras.passar()
		return
	var melhor: Carta = opcoes[0]
	for carta in opcoes:
		if _nota(carta, regras) > _nota(melhor, regras):
			melhor = carta
	var alvo := _escolher_alvo(melhor, regras)
	if alvo >= 0:
		for segunda in regras.pares(melhor):
			var outro := _escolher_alvo(segunda, regras)
			if outro >= 0:
				regras.jogar(melhor, -1, alvo, false, segunda, outro)
				return
	regras.jogar(melhor, _cor_favorita(regras.maos[regras.vez]), alvo)


## Com poucas cartas, a pessoa está perto de vencer. Na Arena, não: ela só compraria outras.
static func _quase_vence(regras: Regras, jogador: int) -> bool:
	return regras.zerar_vence() and regras.maos[jogador].size() <= 2


static func _nota(carta: Carta, regras: Regras) -> int:
	var perigo: bool = _quase_vence(regras, regras.proximo())
	var alvo := _escolher_alvo(carta, regras)
	if carta.tipo in [Carta.Tipo.MENOS_DOIS, Carta.Tipo.MENOS_QUATRO]:
		# Tirar a última carta ajuda o próximo: ele recebe 7. Mesmo assim, o -4 tira a vez dele.
		var quantas := 2 if carta.tipo == Carta.Tipo.MENOS_DOIS else 4
		return 16 if regras.maos[regras.proximo()].size() > quantas else 1
	if carta.eh_coringa():
		# Guarda os coringas, a não ser que o próximo esteja quase vencendo.
		return 30 if perigo and carta.tipo == Carta.Tipo.MAIS_QUATRO else (14 if alvo >= 0 else 0)
	var nota := 25 if perigo else 12
	if carta.tipo == Carta.Tipo.NUMERO:
		nota = 10 + carta.numero
	if alvo >= 0:
		nota += 12
		if regras.pares(carta).any(func(c): return _escolher_alvo(c, regras) >= 0):
			nota += 12  # dá para fazer um combo
	if regras.tem_vida() and carta.cor == Carta.Cor.AZUL and regras.energia[regras.vez] < mini(regras.preco(Numeros.CUSTO) * 2, Numeros.ENERGIA_MAXIMA):
		nota += 10
	if regras.tem_vida() and carta.cor == Carta.Cor.AZUL and regras.roxa(regras.vez) > 0:
		nota -= 8  # com energia roxa, a azul não dá nada e ainda pode dar Falha
	return nota


## Alvo do efeito especial, ou -1 para jogar a carta sem gastar energia.
## O computador só cura e protege a si mesmo, e não usa os efeitos que o fazem comprar.
static func _escolher_alvo(carta: Carta, regras: Regras) -> int:
	if not regras.pode_ativar(carta) or carta.tipo == Carta.Tipo.MAIS_DOIS:
		return -1
	var eu := regras.vez
	if carta.eh_coringa():
		var maior := -1
		for jogador in regras.alvos(carta):
			if regras.escudo[jogador] >= 10 and (maior < 0 or regras.escudo[jogador] > regras.escudo[maior]):
				maior = jogador
		return maior
	match carta.cor:
		Carta.Cor.VERDE:
			return eu if regras.vida[eu] <= regras.vida_maxima[eu] - 12 else -1
		Carta.Cor.AMARELO:
			return eu if regras.escudo[eu] <= Numeros.ESCUDO_MAXIMO / 2 else -1
	# Ataca quem está quase vencendo. Senão, sorteia, sem repetir quem acabou de levar dano:
	# assim os adversários não se juntam contra a mesma pessoa.
	var inimigos := regras.alvos(carta)
	for jogador in inimigos:
		if _quase_vence(regras, jogador):
			return jogador
	if inimigos.size() > 1:
		inimigos.erase(regras.ultimo_ferido)
	return inimigos[regras.sorteio.randi_range(0, inimigos.size() - 1)]


static func _responder(regras: Regras) -> void:
	var opcoes := regras.respostas()
	var eu: int = regras.pendente.respondendo
	var carta: Carta = regras.pendente.carta
	var ruim: bool = carta.cor == Carta.Cor.VERMELHO or (carta.eh_coringa() and regras.escudo[eu] >= 10)
	if opcoes.is_empty() or not (ruim or (regras.maos[eu].size() == 1 and regras.zerar_vence())):
		regras.nao_responder()
		return
	# Prefere devolver o efeito a só cancelar.
	for opcao in opcoes:
		if opcao.tipo == Carta.Tipo.INVERTER:
			regras.responder(opcao)
			return
	regras.responder(opcoes[0])


static func _cor_favorita(mao: Array) -> int:
	var contagem := [0, 0, 0, 0]
	for carta in mao:
		if carta.cor < 4:
			contagem[carta.cor] += 1
	return contagem.find(contagem.max())

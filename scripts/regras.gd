extends RefCounted
## Regras da partida. Nada visual entra aqui.
## _aplicar_efeito() tem o que cada carta faz no UNO. Os efeitos do modo Critical ficam no fim do arquivo.

signal aconteceu(texto: String)
## O mesmo que "aconteceu", ainda sem idioma. No multijogador, cada um lê no seu.
signal contou(chave: String, jogador: int, dados: Dictionary)
## Momentos que merecem um aviso grande: +2, +4, BLOCK, REVERSE e LAST CARD.
## "jogador" é quem foi atingido (-1 se ninguém) ou quem ficou com 1 carta.
## No Critical também há BREAK (escudo quebrado) e KO (jogador eliminado).
## Em BLOCK e REVERSE, total 1 quer dizer que a carta foi usada como resposta.
signal destaque(nome: String, jogador: int, total: int)
## O D20 rolou. "tipo" é "dano", "vida", "escudo" ou "energia"; "jogador" é quem recebe.
## "vez" é a energia do começo da vez.
signal rolou(dado: int, bonus: int, tipo: String, jogador: int)

const Carta := preload("res://scripts/carta.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Numeros := preload("res://scripts/numeros.gd")
const CARTAS_INICIAIS := 7
const CLASSICO := "classico"
const CRITICAL := "critical"  # tem vida, escudo, energia e efeitos especiais

var modo := CLASSICO
var nomes: Array = [Idiomas.texto("VOCE"), "Bia", "Caio", "Duda", "Téo", "Ivo", "Lia", "Noé", "Zeca", "Iara", "Beto", "Cida"]
var maos: Array = []
var monte: Array = []
var descarte: Array = []
var cor_ativa := 0
var vez := 0
var sentido := 1
var comprada: Carta = null  # carta recém-comprada que ainda pode ser jogada
var acumulado := 0  # cartas a comprar por causa de +2 seguidos
var vencedor := -1
var mesas := []  # no multijogador, os lugares dos aparelhos que só mostram o jogo: sem cartas e sem vez
var robos := []  # por lugar, o nome que o computador usa ali, sem o [BOT]
var sorteio := RandomNumberGenerator.new()
var rolar_sozinho := true  # a tela desliga, para mostrar o dado antes da jogada
var falta_rolar := false  # quem está na vez ainda não recebeu a energia, e por isso não joga
var dado_da_vez := 0  # o dado já rolou, mas a energia ainda não entrou
var dado_fixo := 0  # nos testes, o número que o D20 vai tirar
var dados_marcados := []  # no tutorial, os próximos resultados do D20, em ordem
# Só no Critical. Cada lista tem um valor por jogador.
var vida: Array = []
var escudo: Array = []
var energia: Array = []
var ajudar_outros := true  # verdes e amarelas podem ser usadas em outro jogador
var alvo_livre := true  # desligado, os efeitos só atingem o próximo jogador
var ajuste_custo := 0  # de -3 (efeitos mais baratos) a +3 (mais caros); vale para todos
var ultimo_ferido := -1  # quem levou dano por último: os adversários do computador variam o alvo
## Efeito esperando resposta: alvo, primeiro (alvo original), carta, respondendo e devolvido.
var pendente := {}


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
	for i in monte.size():
		monte[i].id = i
	_embaralhar(monte)
	maos = []
	for jogador in jogadores:
		maos.append([])
		if not mesas.has(jogador):
			_dar_cartas(jogador, CARTAS_INICIAIS)
	# A primeira carta da mesa é sempre um número.
	var indice := monte.size() - 1
	while monte[indice].tipo != Carta.Tipo.NUMERO:
		indice -= 1
	descarte = [monte.pop_at(indice)]
	cor_ativa = topo().cor
	vez = 0
	while mesas.has(vez):
		vez += 1
	sentido = 1
	comprada = null
	acumulado = 0
	vencedor = -1
	pendente = {}
	ultimo_ferido = -1
	vida = []
	escudo = []
	energia = []
	falta_rolar = false
	if modo == CRITICAL:
		for jogador in jogadores:
			vida.append(Numeros.VIDA)
			escudo.append(Numeros.ESCUDO_INICIAL)
			energia.append(Numeros.ENERGIA_INICIAL)
		_comecar_vez()


func topo() -> Carta:
	return descarte.back()


## Pula quem foi eliminado e as mesas.
func proximo(passos := 1) -> int:
	var jogador := vez
	while passos > 0:
		jogador = posmod(jogador + sentido, maos.size())
		if vivo(jogador) or jogador == vez:
			passos -= 1
	return jogador


func vivo(jogador: int) -> bool:
	return not mesas.has(jogador) and (modo != CRITICAL or vida[jogador] > 0)


## Quantos começaram a partida, sem contar as mesas.
func jogadores() -> int:
	return maos.size() - mesas.size()


func vivos() -> Array:
	return range(maos.size()).filter(vivo)


func pode_jogar(carta: Carta) -> bool:
	if vencedor >= 0 or not pendente.is_empty() or not maos[vez].has(carta):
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
## No Critical, um alvo gasta energia e ativa o efeito especial (veja alvos()).
## "eu_compro" vale para o +4 com efeito: você compra 4 no lugar do próximo.
func jogar(carta: Carta, cor_escolhida := -1, alvo := -1, eu_compro := false) -> bool:
	if falta_rolar or not pode_jogar(carta):
		return false
	if carta.eh_coringa() and (cor_escolhida < 0 or cor_escolhida > 3):
		return false
	if alvo >= 0 and not (pode_ativar(carta) and alvos(carta).has(alvo)):
		return false
	maos[vez].erase(carta)
	descarte.append(carta)
	cor_ativa = cor_escolhida if carta.eh_coringa() else carta.cor
	_contar("JOGOU_COR" if carta.eh_coringa() else "JOGOU", vez, {"carta": carta, "cor": cor_ativa})
	# Quem vai comprar logo em seguida não fica com 1 carta.
	var vou_comprar := alvo >= 0 and (carta.tipo == Carta.Tipo.MAIS_DOIS or (eu_compro and carta.tipo == Carta.Tipo.MAIS_QUATRO))
	if _ficou_sem_cartas(vez, not vou_comprar):
		return true
	if alvo >= 0:
		energia[vez] -= custo(carta)
	_carregar_energia(carta, vez)
	if alvo >= 0:
		_ativar(carta, alvo, eu_compro)
	else:
		_aplicar_efeito(carta)
	return true


## Vence na hora quem fica com 0 cartas. Com 1 carta, avisa.
func _ficou_sem_cartas(jogador: int, avisar := true) -> bool:
	if maos[jogador].is_empty():
		vencedor = jogador
		return true
	if avisar and maos[jogador].size() == 1:
		_contar("ULTIMA_CARTA", jogador)
		destaque.emit("LAST CARD", jogador, 0)
	return false


func comprar() -> bool:
	if falta_rolar or vencedor >= 0 or not pendente.is_empty() or comprada != null:
		return false
	if acumulado > 0:
		_receber_acumulado()
		return true
	var novas := _dar_cartas(vez, 1)
	if novas.size() == 1:
		_contar("COMPROU", vez)
	else:
		_contar("SEM_CARTAS", -1)
	if novas.size() == 1 and pode_jogar(novas[0]):
		comprada = novas[0]
	else:
		_avancar(1)
	return true


func passar() -> bool:
	if vencedor >= 0 or not pendente.is_empty() or comprada == null:
		return false
	_contar("PASSOU", vez)
	_avancar(1)
	return true


## Avisa o que um jogador fez, no idioma atual.
func _contar(chave: String, jogador: int, dados := {}) -> void:
	contou.emit(chave, jogador, dados)
	aconteceu.emit(narrar(chave, jogador, dados))


## Troca a carta, a cor e o alvo pelos nomes no idioma atual. Jogador -1: a frase não é de ninguém.
func narrar(chave: String, jogador: int, dados: Dictionary) -> String:
	dados = dados.duplicate()
	if dados.has("carta"):
		dados.carta = dados.carta.nome()
	if dados.has("cor"):
		dados.cor = Carta.nome_da_cor(dados.cor)
	if dados.has("alvo"):
		dados.alvo = nomes[dados.alvo] if dados.alvo > 0 else Idiomas.texto("VOCE_ALVO")
	if jogador < 0:
		return Idiomas.texto(chave, dados)
	return Idiomas.frase(chave, jogador, nomes[jogador], dados)


func _aplicar_efeito(carta: Carta) -> void:
	match carta.tipo:
		Carta.Tipo.MAIS_DOIS:
			# O próximo pode responder com outro +2. Se não tiver, compra tudo.
			acumulado += 2
			destaque.emit("+2", proximo(), acumulado)
			var responde: bool = maos[proximo()].any(func(c): return c.tipo == Carta.Tipo.MAIS_DOIS)
			_avancar(1, responde)
			if not responde:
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
			destaque.emit("REVERSE", proximo() if vivos().size() == 2 else -1, 0)
			# Com 2 jogadores, inverter funciona como bloqueio.
			_avancar(2 if vivos().size() == 2 else 1)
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


## "joga" é falso para quem só compra a pilha e perde a vez.
func _avancar(passos: int, joga := true) -> void:
	vez = proximo(passos)
	comprada = null
	if modo == CRITICAL and joga:
		_comecar_vez()


## No Critical, a vez começa com um D20 sem modificador, que recupera energia.
## Com a energia cheia, não há dado: a pessoa já joga.
func _comecar_vez() -> void:
	falta_rolar = energia[vez] < Numeros.ENERGIA_MAXIMA
	dado_da_vez = 0
	if rolar_sozinho:
		rolar_vez()
		rolar_vez()


## Na primeira chamada o dado rola. Na segunda a energia entra, e a pessoa já pode jogar.
## Aqui o 20 e o 1 são números comuns.
func rolar_vez() -> void:
	if not falta_rolar:
		return
	if dado_da_vez == 0:
		dado_da_vez = _d20()
		rolou.emit(dado_da_vez, 0, "vez", vez)
		return
	_somar(energia, vez, dado_da_vez, Numeros.ENERGIA_MAXIMA)
	falta_rolar = false
	dado_da_vez = 0


func _d20() -> int:
	if not dados_marcados.is_empty():
		return dados_marcados.pop_front()
	return dado_fixo if dado_fixo > 0 else sorteio.randi_range(1, Numeros.LADOS_DO_DADO)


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


# --- Efeitos especiais do modo Critical ---

## Block e Reverse só têm efeito especial como resposta, e as outras azuis só carregam energia.
func tem_efeito(carta: Carta) -> bool:
	if modo != CRITICAL:
		return false
	if carta.tipo == Carta.Tipo.NUMERO:
		return carta.cor != Carta.Cor.AZUL
	return carta.eh_coringa() or carta.tipo == Carta.Tipo.MAIS_DOIS


## O preço com o ajuste da partida, arredondado para cima.
func preco(base: int) -> int:
	return ceili(base * (4 + ajuste_custo) / 4.0)


func custo(carta: Carta) -> int:
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		return preco(Numeros.CUSTO_ACAO) * (acumulado / 2 + 1)
	return preco(Numeros.CUSTO)


func pode_ativar(carta: Carta) -> bool:
	return tem_efeito(carta) and energia[vez] >= custo(carta)


## Em quem o efeito da carta pode ser usado agora. O do +2 é sempre em quem joga.
func alvos(carta: Carta) -> Array:
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		return [vez]
	var outros := vivos().filter(func(j): return j != vez) if alvo_livre else [proximo()]
	if carta.tipo == Carta.Tipo.NUMERO and carta.cor in [Carta.Cor.VERDE, Carta.Cor.AMARELO]:
		return [vez] + (outros if ajudar_outros else [])
	return outros


func _ativar(carta: Carta, alvo: int, eu_compro: bool) -> void:
	match carta.tipo:
		Carta.Tipo.MAIS_DOIS:
			var em_pilha := acumulado > 0
			destaque.emit("+2", vez, acumulado + 2)
			_comprar_sem_perder(acumulado + 2)
			acumulado = 0
			# Quem leva a pilha continua na vez. Fora dela, o próximo joga normalmente.
			if em_pilha:
				comprada = null
			else:
				_avancar(1)
		Carta.Tipo.MAIS_QUATRO:
			_quebrar_escudo(alvo)
			if eu_compro:
				destaque.emit("+4", vez, 4)
				_comprar_sem_perder(4)
				_avancar(1)
			else:
				_aplicar_efeito(carta)
		_:
			_contar("USOU_EFEITO", vez, {"alvo": alvo})
			pendente = {"alvo": alvo, "primeiro": alvo, "carta": carta, "respondendo": alvo, "devolvido": false}
			if alvo == vez or respostas().is_empty():
				_resolver()


func _comprar_sem_perder(quantidade: int) -> void:
	_contar("COMPROU_TOTAL", vez, {"total": _dar_cartas(vez, quantidade).size()})


## Cartas que podem responder ao efeito pendente. Vale qualquer cor.
func respostas() -> Array:
	if pendente.is_empty() or energia[pendente.respondendo] < preco(Numeros.CUSTO_ACAO):
		return []
	var tipos := [Carta.Tipo.BLOQUEIO]
	if not pendente.devolvido and pendente.carta.tipo != Carta.Tipo.CORINGA:
		tipos.append(Carta.Tipo.INVERTER)
	return maos[pendente.respondendo].filter(func(c): return c.tipo in tipos)


func responder(carta: Carta) -> bool:
	if not respostas().has(carta):
		return false
	var jogador: int = pendente.respondendo
	energia[jogador] -= preco(Numeros.CUSTO_ACAO)
	maos[jogador].erase(carta)
	# Entra embaixo da carta da mesa, para não mudar o que combina com ela.
	descarte.insert(descarte.size() - 1, carta)
	var bloqueou := carta.tipo == Carta.Tipo.BLOQUEIO
	_contar("BLOQUEOU" if bloqueou else "DEVOLVEU", jogador, {"carta": carta})
	destaque.emit("BLOCK" if bloqueou else "REVERSE", jogador, 1)
	if _ficou_sem_cartas(jogador):
		pendente = {}
		return true
	_carregar_energia(carta, jogador)
	if not bloqueou:
		pendente.devolvido = true
		pendente.alvo = vez
		pendente.respondendo = vez
		if respostas().is_empty():
			_resolver()
	elif pendente.devolvido:
		# O Reverse foi cancelado: o efeito volta para o primeiro alvo.
		pendente.alvo = pendente.primeiro
		_resolver()
	else:
		pendente = {}
		_avancar(1)
	return true


func nao_responder() -> bool:
	if pendente.is_empty():
		return false
	_resolver()
	return true


## O efeito acontece e a vez passa.
func _resolver() -> void:
	var alvo: int = pendente.alvo
	var carta: Carta = pendente.carta
	pendente = {}
	if carta.tipo == Carta.Tipo.CORINGA:
		_quebrar_escudo(alvo)
	else:
		_usar_dado(carta, ["dano", "energia", "vida", "escudo"][carta.cor], alvo, vez)
	if vencedor < 0:
		_avancar(1)


## Toda carta azul carrega energia, sem escolha e de graça.
func _carregar_energia(carta: Carta, jogador: int) -> void:
	if modo == CRITICAL and carta.cor == Carta.Cor.AZUL:
		_usar_dado(carta, "energia", jogador, jogador)


## Rola o D20, soma o número da carta e faz o efeito. "dono" é quem jogou a carta.
## O 20 é um Sucesso e o 1 é uma Falha: cada cor tem a sua surpresa.
func _usar_dado(carta: Carta, tipo: String, alvo: int, dono: int) -> void:
	var dado := _d20()
	var bonus := carta.numero if carta.tipo == Carta.Tipo.NUMERO else 0
	var total := dado + bonus
	var sucesso := dado == Numeros.SUCESSO
	var falha := dado == Numeros.FALHA
	if falha:
		alvo = proximo() if tipo == "vida" else dono
	rolou.emit(dado, bonus, tipo, alvo)
	_contar(chave_do_dado(dado, tipo), alvo, {"total": total})
	match tipo:
		"dano":
			_causar_dano(alvo, total, sucesso)
		"vida":
			_somar(vida, alvo, Numeros.VIDA if sucesso else total, Numeros.VIDA)
		"escudo":
			_somar(escudo, alvo, _ou_tudo(total, sucesso, falha, Numeros.ESCUDO_MAXIMO), Numeros.ESCUDO_MAXIMO)
		"energia":
			_somar(energia, alvo, _ou_tudo(total, sucesso, falha, Numeros.ENERGIA_MAXIMA), Numeros.ENERGIA_MAXIMA)


## Enche a barra no Sucesso e esvazia na Falha.
func _ou_tudo(total: int, sucesso: bool, falha: bool, maximo: int) -> int:
	return maximo if sucesso else (-maximo if falha else total)


## A frase que conta o que o dado fez.
static func chave_do_dado(dado: int, tipo: String) -> String:
	var comeco := "SUCESSO_" if dado == Numeros.SUCESSO else ("FALHA_" if dado == Numeros.FALHA else "ROLOU_")
	return comeco + tipo.to_upper()


func _somar(barra: Array, jogador: int, quanto: int, maximo: int) -> void:
	barra[jogador] = clampi(barra[jogador] + quanto, 0, maximo)


## O escudo recebe o dano antes da vida, menos quando o dano vai "direto".
func _causar_dano(jogador: int, dano: int, direto := false) -> void:
	ultimo_ferido = jogador
	var no_escudo := 0 if direto else mini(dano, escudo[jogador])
	escudo[jogador] -= no_escudo
	vida[jogador] = maxi(0, vida[jogador] - (dano - no_escudo))
	if vida[jogador] > 0:
		return
	_contar("ELIMINADO", jogador)
	destaque.emit("KO", jogador, 0)
	# As cartas de quem saiu vão para o fundo do descarte.
	descarte = maos[jogador] + descarte
	maos[jogador] = []
	if vivos().size() == 1:
		vencedor = vivos()[0]


func _quebrar_escudo(jogador: int) -> void:
	escudo[jogador] = 0
	_contar("ESCUDO_QUEBROU", jogador)
	destaque.emit("BREAK", jogador, 0)

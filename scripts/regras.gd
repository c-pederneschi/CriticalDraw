extends RefCounted
## Regras da partida. Nada visual entra aqui.
## _aplicar_efeito() tem o que cada carta faz no UNO. Os efeitos do Critical, que valem também na Arena,
## ficam no fim do arquivo; o dado do começo da vez fica junto da troca de vez.
## O que muda de um modo para outro é perguntado em tem_vida(), zerar_vence(), quem_joga_compra() e tem_ondas().
## Os times e as ondas da Sobrevivência ficam no fim; o ritmo das ondas, em ondas.gd.

## Algo aconteceu, ainda sem idioma: cada pessoa lê no seu. narrar() monta a frase.
signal contou(chave: String, jogador: int, dados: Dictionary)
## Momentos que merecem um aviso grande: +2, +4, BLOCK, REVERSE e LAST CARD.
## "jogador" é quem foi atingido (-1 se ninguém) ou quem ficou com 1 carta.
## No Critical também há BREAK (escudo quebrado), KO (jogador eliminado), SKIP (perdeu a vez pela Falha da azul)
## e COMBO (a segunda carta entrou). O dado da vez usa "encheu", "esvaziou" e "sem_roxa".
## Na Arena, "+7" é quem ficou sem cartas e recebeu uma mão nova.
## Na Sobrevivência, "REVIVE" é quem voltou, "CHAMOU" é o bot que chamou outro, e "ONDA" diz em "total" qual começou.
## "ORDEM" é quem começa a partida, depois do dado que define a ordem.
## Em BLOCK e REVERSE, total 1 quer dizer que a carta foi usada como resposta.
signal destaque(nome: String, jogador: int, total: int)
## O D20 rolou. "tipo" é "dano", "vida", "escudo" ou "energia"; "jogador" é quem recebe.
## "vez" é a energia do começo da vez, "roxa" é o dado que cria a energia roxa,
## e "cheia" é uma azul que não dá nada, porque a pessoa ainda tem energia roxa.
## "ordem" é o dado de cada jogador no começo da partida, que define a ordem das vezes.
## "premio_vida" e "premio_escudo" são os dados de quando um bot cai na Sobrevivência; valem para todas as pessoas.
signal rolou(dado: int, bonus: int, tipo: String, jogador: int)
## Um bot novo sentou neste lugar, que pode ser novo ou de um que já saiu. A tela dá o nome dele.
signal sentou(lugar: int)
## Alguém pagou a mana de um efeito ou de uma resposta. Vem antes do dado.
signal gastou(jogador: int, quanto: int)

const Carta := preload("res://scripts/carta.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Ondas := preload("res://scripts/ondas.gd")
const CARTAS_INICIAIS := 7
const CLASSICO := "classico"
const CRITICAL := "critical"  # tem vida, escudo, energia e efeitos especiais
const ARENA := "arena"  # o Critical em que só vence quem eliminar todos
const SOBREVIVENCIA := "sobrevivencia"  # a Arena com pessoas juntas contra ondas de bots
const PESSOAS := 0  # os times da Sobrevivência
const BOTS := 1

var modo := CLASSICO
var nomes: Array = [Idiomas.texto("VOCE"), "Bia", "Caio", "Duda", "Téo", "Ivo", "Lia", "Noé", "Zeca", "Iara", "Beto", "Cida"]
var maos: Array = []
var monte: Array = []
var descarte: Array = []
var cor_ativa := 0
var vez := 0
var sentido := 1
var com_ordem := false  # ao iniciar, um D20 por jogador define a ordem; a tela liga, menos no tutorial
var falta_ordem := false  # os dados da ordem estão rolando: ninguém joga ainda
var ordem: Array = []  # os lugares, do primeiro ao último a jogar. Vazia: vale a ordem dos lugares
var dados_da_ordem: Array = []  # o que cada um tirou, na mesma ordem
var comprada: Carta = null  # carta recém-comprada que ainda pode ser jogada
var acumulado := 0  # cartas a comprar por causa de +2 seguidos
var vencedor := -1
var mesas := []  # no multijogador, os lugares sem cartas e sem vez: aparelhos que só mostram o jogo e, na Sobrevivência, lugares vazios
var robos := []  # por lugar, o nome que o computador usa ali, sem o [BOT], ou o número de um inimigo da Sobrevivência
var sorteio := RandomNumberGenerator.new()
var rolar_sozinho := true  # a tela desliga, para mostrar o dado antes da jogada
var falta_rolar := false  # quem está na vez ainda não recebeu a energia, e por isso não joga
var dado_da_vez := 0  # o dado já rolou, mas a energia ainda não entrou
var dado_fixo := 0  # nos testes, o número que o D20 vai tirar
var dados_marcados := []  # no tutorial, os próximos resultados do D20, em ordem
# Só no Critical e na Arena. Cada lista tem um valor por jogador.
var vida: Array = []
var vida_maxima: Array = []
var escudo: Array = []
var energia: Array = []  # o que passa de ENERGIA_MAXIMA é a energia roxa; por isso ela é gasta primeiro
var castigo: Array = []  # quem perde a próxima vez, por uma Falha na carta azul
var ajudar_outros := true  # verdes e amarelas podem ser usadas em outro jogador
var alvo_livre := true  # desligado, os efeitos só atingem o próximo jogador
var ajuste_custo := 0  # de -3 (efeitos mais baratos) a +3 (mais caros); vale para todos
var ultimo_ferido := -1  # quem levou dano por último: os adversários do computador variam o alvo
# Só na Sobrevivência.
var times: Array = []  # por lugar: PESSOAS ou BOTS. Vazio: cada um por si
var jogadas := 0  # quantas vezes a vez já passou
var onda := 0
var derrotados := 0  # bots que já caíram
var quedas: Array = []  # em que jogada caiu cada bot que ainda não teve substituto
var baralhos := 1  # com muita gente viva, entra outro baralho
## Efeito esperando resposta: alvo, primeiro (alvo original), carta, respondendo e devolvido.
var pendente := {}
## A segunda carta de um combo, esperando a primeira terminar: carta e alvo.
var combo := {}


## "com_menos" põe também os 8 -2 e os 4 -4 (veja tira_cartas()).
static func criar_baralho(com_menos := false) -> Array:
	var cartas := []
	for cor in 4:
		cartas.append(Carta.new(cor, Carta.Tipo.NUMERO, 0))
		for repeticao in 2:
			for numero in range(1, 10):
				cartas.append(Carta.new(cor, Carta.Tipo.NUMERO, numero))
			for tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER] + ([Carta.Tipo.MENOS_DOIS] if com_menos else []):
				cartas.append(Carta.new(cor, tipo))
	for repeticao in 4:
		cartas.append(Carta.new(Carta.Cor.NENHUMA, Carta.Tipo.CORINGA))
		cartas.append(Carta.new(Carta.Cor.NENHUMA, Carta.Tipo.MAIS_QUATRO))
		if com_menos:
			cartas.append(Carta.new(Carta.Cor.NENHUMA, Carta.Tipo.MENOS_QUATRO))
	return cartas


## Use uma semente a partir de 0 para repetir sempre o mesmo sorteio.
func iniciar(quantos: int, semente := -1) -> void:
	if semente >= 0:
		sorteio.seed = semente
	else:
		sorteio.randomize()
	monte = []
	baralhos = 0
	_por_baralho()
	maos = []
	for jogador in quantos:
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
	combo = {}
	ultimo_ferido = -1
	vida = []
	vida_maxima = []
	escudo = []
	energia = []
	castigo = []
	times = []
	jogadas = 0
	onda = 0
	derrotados = 0
	quedas = []
	falta_rolar = false
	falta_ordem = false
	ordem = []
	dados_da_ordem = []
	if tem_vida():
		for jogador in quantos:
			vida.append(Numeros.VIDA)
			vida_maxima.append(Numeros.VIDA)
			escudo.append(Numeros.ESCUDO_INICIAL)
			energia.append(Numeros.ENERGIA_INICIAL)
		if tem_ondas():
			times.resize(quantos)
			times.fill(PESSOAS)
			vida.fill(Ondas.vida_da_pessoa(jogadores()))
			vida_maxima.fill(Ondas.vida_da_pessoa(jogadores()))
			_ver_onda()
	if com_ordem:
		_rolar_ordem()
	elif tem_vida():
		_comecar_vez()


## Cada jogador rola um D20: o maior joga primeiro. Quem empatou rola outro D20 escondido, até desempatar.
func _rolar_ordem() -> void:
	var tirou := {}
	for jogador in vivos():
		tirou[jogador] = [_d20()]
		rolou.emit(tirou[jogador][0], 0, "ordem", jogador)
	while true:
		var empatados := tirou.keys().filter(func(j): return tirou.values().count(tirou[j]) > 1)
		if empatados.is_empty():
			break
		for jogador in empatados:
			tirou[jogador].append(sorteio.randi_range(1, Numeros.LADOS_DO_DADO))
	ordem = tirou.keys()
	ordem.sort_custom(func(a, b): return tirou[a] > tirou[b])
	dados_da_ordem = ordem.map(func(j): return tirou[j][0])
	vez = ordem[0]
	falta_ordem = true
	if rolar_sozinho:
		comecar()


## Os dados da ordem pararam: começa a primeira vez.
func comecar() -> void:
	if not falta_ordem:
		return
	falta_ordem = false
	for i in ordem.size():
		_contar("ORDEM", ordem[i], {"total": dados_da_ordem[i], "posicao": i + 1})
	destaque.emit("ORDEM", vez, 0)
	if tem_vida():
		_comecar_vez()


# --- O que muda em cada modo ---
# Um modo novo responde aqui. O resto do jogo faz estas perguntas, e não qual é o modo.

## Vida, escudo, energia e efeitos especiais.
func tem_vida() -> bool:
	return modo_tem_vida(modo)


## A mesma pergunta antes de existir uma partida, para o menu.
static func modo_tem_vida(qual: String) -> bool:
	return qual != CLASSICO


## Ficar com 0 cartas vence. Na Arena e na Sobrevivência, não: a pessoa recebe uma mão nova.
func zerar_vence() -> bool:
	return not modo in [ARENA, SOBREVIVENCIA]


## Quem joga um +2 ou um +4 é quem compra, sem pilha e sem ninguém perder a vez.
func quem_joga_compra() -> bool:
	return modo in [ARENA, SOBREVIVENCIA]


## O baralho tem as cartas -2 e -4, que tiram cartas do próximo jogador. Só na Arena: na Sobrevivência, não.
func tira_cartas() -> bool:
	return modo == ARENA


## Pessoas juntas contra bots que vão chegando.
func tem_ondas() -> bool:
	return modo_tem_ondas(modo)


static func modo_tem_ondas(qual: String) -> bool:
	return qual == SOBREVIVENCIA


## Quantas pessoas cabem em uma sala deste modo, sem contar as mesas.
static func maximo_de_pessoas(qual: String) -> int:
	return 4 if modo_tem_ondas(qual) else 8


# --- A mesa e as jogadas ---

## Quem o jogo espera agora: quem pode responder a um efeito ou, sem nenhum, o dono da vez.
func quem_age() -> int:
	return vez if pendente.is_empty() else pendente.respondendo


func topo() -> Carta:
	return descarte.back()


## Os lugares na ordem das vezes.
func roda() -> Array:
	return ordem if not ordem.is_empty() else range(maos.size())


func _depois_de(jogador: int) -> int:
	var todos := roda()
	return todos[posmod(todos.find(jogador) + sentido, todos.size())]


## Pula quem foi eliminado e as mesas.
func proximo(passos := 1) -> int:
	var jogador := vez
	while passos > 0:
		jogador = _depois_de(jogador)
		if vivo(jogador) or jogador == vez:
			passos -= 1
	return jogador


func vivo(jogador: int) -> bool:
	return not mesas.has(jogador) and (not tem_vida() or vida[jogador] > 0)


## Quantos começaram a partida, sem contar as mesas.
func jogadores() -> int:
	return maos.size() - mesas.size()


func vivos() -> Array:
	return range(maos.size()).filter(vivo)


func pode_jogar(carta: Carta) -> bool:
	if vencedor >= 0 or falta_ordem or not pendente.is_empty() or not combo.is_empty() or not maos[vez].has(carta):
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
## "segunda" e "alvo_da_segunda" fazem um combo (veja pares()).
func jogar(carta: Carta, cor_escolhida := -1, alvo := -1, eu_compro := false, segunda: Carta = null, alvo_da_segunda := -1) -> bool:
	if falta_rolar or not pode_jogar(carta):
		return false
	if carta.eh_coringa() and (cor_escolhida < 0 or cor_escolhida > 3):
		return false
	if alvo >= 0 and not (pode_ativar(carta) and alvos(carta).has(alvo)):
		return false
	if segunda != null:
		if alvo < 0 or not pares(carta).has(segunda) or not alvos(segunda).has(alvo_da_segunda):
			return false
		combo = {"carta": segunda, "alvo": alvo_da_segunda}
	_por_na_mesa(carta, cor_escolhida, alvo, eu_compro, custo(carta) if segunda == null else custo_roxo(carta))
	return true


func _pagar(jogador: int, quanto: int) -> void:
	energia[jogador] -= quanto
	gastou.emit(jogador, quanto)


func _por_na_mesa(carta: Carta, cor_escolhida: int, alvo: int, eu_compro: bool, preco_do_efeito: int) -> void:
	maos[vez].erase(carta)
	descarte.append(carta)
	cor_ativa = cor_escolhida if carta.eh_coringa() else carta.cor
	_contar("JOGOU_COR" if carta.eh_coringa() else "JOGOU", vez, {"carta": carta, "cor": cor_ativa})
	# Quem vai comprar logo em seguida não fica com 1 carta.
	var vou_comprar := eu_que_compro(carta) or (alvo >= 0 and (carta.tipo == Carta.Tipo.MAIS_DOIS or (eu_compro and carta.tipo == Carta.Tipo.MAIS_QUATRO)))
	if _ficou_sem_cartas(vez, not vou_comprar and combo.is_empty()):
		return
	if alvo >= 0:
		_pagar(vez, preco_do_efeito)
	_carregar_energia(carta, vez)
	if alvo >= 0:
		_ativar(carta, alvo, eu_compro)
	else:
		_aplicar_efeito(carta)


## Esta carta faz comprar quem a joga (veja quem_joga_compra()).
func eu_que_compro(carta: Carta) -> bool:
	return quem_joga_compra() and carta.tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO]


## Vence na hora quem fica com 0 cartas. Com 1 carta, avisa. "avisar" é falso para quem ainda vai comprar.
## Na Arena ninguém vence assim: a pessoa recebe uma mão nova, e o efeito da carta acontece.
## Na Sobrevivência, uma pessoa também revive um amigo, e um bot chama outro.
func _ficou_sem_cartas(jogador: int, avisar := true) -> bool:
	if not zerar_vence():
		if avisar and maos[jogador].is_empty():
			var total := _dar_cartas(jogador, CARTAS_INICIAIS).size()
			_contar("NOVA_MAO", jogador, {"total": total})
			destaque.emit("+7", jogador, total)
			_reviver_amigo(jogador)
			_chamar_bot(jogador)
		return false
	if maos[jogador].is_empty():
		vencedor = jogador
		return true
	if avisar and maos[jogador].size() == 1:
		_contar("ULTIMA_CARTA", jogador)
		destaque.emit("LAST CARD", jogador, 0)
	return false


func comprar() -> bool:
	if falta_rolar or vencedor >= 0 or not pendente.is_empty() or not combo.is_empty() or comprada != null:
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
	if vencedor >= 0 or not pendente.is_empty() or not combo.is_empty() or comprada == null:
		return false
	_contar("PASSOU", vez)
	_avancar(1)
	return true


## Avisa o que um jogador fez.
func _contar(chave: String, jogador: int, dados := {}) -> void:
	contou.emit(chave, jogador, dados)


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
	if eu_que_compro(carta):
		_eu_compro(carta)
		return
	match carta.tipo:
		Carta.Tipo.MAIS_DOIS:
			# O próximo pode responder com outro +2. Se não tiver, compra tudo.
			acumulado += 2
			destaque.emit("+2", proximo(), acumulado)
			var responde: bool = not castigo.has(proximo()) and maos[proximo()].any(func(c): return c.tipo == Carta.Tipo.MAIS_DOIS)
			_avancar(1, responde)
			if not responde:
				castigo.erase(vez)  # quem compra a pilha já perde esta vez
				_receber_acumulado()
		Carta.Tipo.MAIS_QUATRO:
			destaque.emit("+4", proximo(), 4)
			_comprar_e_perder_vez(4)
		Carta.Tipo.BLOQUEIO:
			if amigos(vez, proximo()):
				_bloquear_inimigo()
				return
			_contar("PERDEU_VEZ", proximo())
			destaque.emit("BLOCK", proximo(), 0)
			_avancar(2)
		Carta.Tipo.INVERTER:
			sentido = -sentido
			destaque.emit("REVERSE", proximo() if vivos().size() == 2 else -1, 0)
			# Com 2 jogadores, inverter funciona como bloqueio.
			_avancar(2 if vivos().size() == 2 else 1)
		Carta.Tipo.MENOS_DOIS:
			_tirar_do_proximo(2)
			_avancar(1)
		Carta.Tipo.MENOS_QUATRO:
			_tirar_do_proximo(4)
			_avancar(2)
		_:
			_avancar(1)


## Sorteia cartas da mão do próximo e põe no fundo do descarte. Se levar todas, ele ficou sem cartas.
func _tirar_do_proximo(quantas: int) -> void:
	var alvo := proximo()
	var total := mini(quantas, maos[alvo].size())
	for i in total:
		descarte.push_front(maos[alvo].pop_at(sorteio.randi_range(0, maos[alvo].size() - 1)))
	# O -4 também tira a vez.
	_contar("PERDEU_CARTAS" if quantas == 2 else "PERDEU_CARTAS_E_VEZ", alvo, {"total": total})
	destaque.emit("-%d" % quantas, alvo, total)
	_ficou_sem_cartas(alvo)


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
	if passos > 1:
		castigo.erase(proximo())  # quem é pulado já perde esta vez
	vez = proximo(passos)
	comprada = null
	while joga and castigo.has(vez):
		castigo.erase(vez)
		_contar("PERDEU_VEZ", vez)
		destaque.emit("SKIP", vez, 0)
		vez = proximo()
	if tem_ondas():
		jogadas += 1
		_ver_onda()
	if tem_vida() and joga:
		_comecar_vez()


## No Critical, a vez começa com um D20 sem modificador, que recupera energia.
## Com a energia cheia, não há dado: a pessoa já joga. Com energia roxa, o dado rola, mas só o 1 importa.
func _comecar_vez() -> void:
	falta_rolar = energia[vez] != Numeros.ENERGIA_MAXIMA
	dado_da_vez = 0
	if rolar_sozinho:
		rolar_vez()
		rolar_vez()


## Na primeira chamada o dado rola. Na segunda a energia entra, e a pessoa já pode jogar.
## O 20 enche a energia e o 1 esvazia. Quem tem energia roxa só perde a roxa.
func rolar_vez() -> void:
	if not falta_rolar:
		return
	if dado_da_vez == 0:
		dado_da_vez = _d20()
		rolou.emit(dado_da_vez, 0, "vez", vez)
		return
	if roxa(vez) > 0:
		if dado_da_vez == Numeros.FALHA:
			energia[vez] = Numeros.ENERGIA_MAXIMA
			_contar("PERDEU_ROXA", vez)
			destaque.emit("sem_roxa", vez, 0)
	else:
		var sucesso := dado_da_vez == Numeros.SUCESSO
		var falha := dado_da_vez == Numeros.FALHA
		_somar(energia, vez, _ou_tudo(dado_da_vez, sucesso, falha, Numeros.ENERGIA_MAXIMA), Numeros.ENERGIA_MAXIMA)
		if sucesso or falha:
			_contar("SUCESSO_ENERGIA" if sucesso else "FALHA_VEZ", vez)
			destaque.emit("encheu" if sucesso else "esvaziou", vez, 0)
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


## Mistura no monte mais um baralho inteiro.
func _por_baralho() -> void:
	var novo := criar_baralho(tira_cartas())
	for i in novo.size():
		novo[i].id = baralhos * novo.size() + i  # nunca repete
	baralhos += 1
	monte.append_array(novo)
	_embaralhar(monte)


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
	if not tem_vida():
		return false
	if carta.tipo == Carta.Tipo.NUMERO:
		return carta.cor != Carta.Cor.AZUL
	return carta.tipo in [Carta.Tipo.CORINGA, Carta.Tipo.MAIS_QUATRO] or (carta.tipo == Carta.Tipo.MAIS_DOIS and not quem_joga_compra())


## O preço com o ajuste da partida, arredondado para cima.
func preco(base: int) -> int:
	return ceili(base * (4 + ajuste_custo) / 4.0)


func custo(carta: Carta) -> int:
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		return preco(Numeros.CUSTO_ACAO) * (acumulado / 2 + 1)
	return preco(Numeros.CUSTO)


## Quanto a pessoa tem na barra roxa, que fica por cima da azul.
func roxa(jogador: int) -> int:
	return maxi(0, energia[jogador] - Numeros.ENERGIA_MAXIMA)


## A primeira carta de um combo custa isto, e só de energia roxa.
func custo_roxo(carta: Carta) -> int:
	return preco(Numeros.CUSTO_ROXO[carta.numero])


## As cartas da mão que podem ser a segunda de um combo começado por esta: mesmo número, nenhuma azul.
func pares(carta: Carta) -> Array:
	if carta.tipo != Carta.Tipo.NUMERO or not tem_efeito(carta) or roxa(vez) < custo_roxo(carta):
		return []
	return maos[vez].filter(func(c): return c != carta and c.tipo == Carta.Tipo.NUMERO and c.numero == carta.numero and tem_efeito(c))


## A carta faz parte de um combo que dá para começar agora, como primeira ou como segunda.
func serve_para_combo(carta: Carta) -> bool:
	var outras := pares(carta)
	return not outras.is_empty() and (pode_jogar(carta) or outras.any(pode_jogar))


## A primeira carta do combo já terminou, e a segunda ainda não foi para a mesa.
func falta_combo() -> bool:
	return vencedor < 0 and pendente.is_empty() and not combo.is_empty()


## A segunda carta vai para a mesa. Se o alvo já saiu ou a energia não dá mais, ela vai sem efeito.
func continuar_combo() -> void:
	if not falta_combo():
		return
	var carta: Carta = combo.carta
	var alvo: int = combo.alvo
	combo = {}
	_contar("COMBO", vez)
	destaque.emit("COMBO", vez, 0)
	_por_na_mesa(carta, -1, alvo if vivo(alvo) and pode_ativar(carta) else -1, false, custo(carta))


## Depois do efeito de uma carta: vem a segunda do combo ou passa a vez.
func _terminar_carta() -> void:
	if not vivo(vez):
		combo = {}  # quem jogou foi eliminado pela própria carta
	if combo.is_empty():
		_avancar(1)
	elif rolar_sozinho:
		continuar_combo()


func pode_ativar(carta: Carta) -> bool:
	return tem_efeito(carta) and energia[vez] >= custo(carta) and not alvos(carta).is_empty()


## Em quem o efeito da carta pode ser usado agora. O do +2 é sempre em quem joga.
## Com times, só se ajuda um amigo e só se ataca um inimigo.
func alvos(carta: Carta) -> Array:
	if carta.tipo == Carta.Tipo.MAIS_DOIS:
		return [vez]
	var ajuda := carta.tipo == Carta.Tipo.NUMERO and carta.cor in [Carta.Cor.VERDE, Carta.Cor.AMARELO]
	var outros := vivos().filter(func(j): return j != vez and (times.is_empty() or amigos(vez, j) == ajuda))
	if not alvo_livre:
		outros = _mais_perto(outros)
	if ajuda:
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
			if eu_compro or quem_joga_compra():
				_eu_compro(carta)
			else:
				_aplicar_efeito(carta)
		_:
			_contar("USOU_EFEITO", vez, {"alvo": alvo})
			pendente = {"alvo": alvo, "primeiro": alvo, "carta": carta, "respondendo": alvo, "devolvido": false}
			if alvo == vez or respostas().is_empty():
				_resolver()


## Quem jogou o +2 ou o +4 compra, e o próximo joga normalmente.
func _eu_compro(carta: Carta) -> void:
	var quantas := 2 if carta.tipo == Carta.Tipo.MAIS_DOIS else 4
	destaque.emit("+%d" % quantas, vez, quantas)
	_comprar_sem_perder(quantas)
	_avancar(1)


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
	_pagar(jogador, preco(Numeros.CUSTO_ACAO))
	maos[jogador].erase(carta)
	# A resposta vira a carta do topo: a próxima carta tem que combinar com ela.
	descarte.append(carta)
	cor_ativa = carta.cor
	var bloqueou := carta.tipo == Carta.Tipo.BLOQUEIO
	_contar("BLOQUEOU" if bloqueou else "DEVOLVEU", jogador, {"carta": carta})
	destaque.emit("BLOCK" if bloqueou else "REVERSE", jogador, 1)
	if _ficou_sem_cartas(jogador, jogador != vez or combo.is_empty()):
		pendente = {}
		return true
	_carregar_energia(carta, jogador)
	if not bloqueou:
		pendente.devolvido = true
		pendente.alvo = vez
		pendente.respondendo = vez
		if respostas().is_empty():
			_resolver()
	else:
		# O efeito acaba aqui. Contra um Reverse também: ninguém recebe, nem o primeiro alvo.
		pendente = {}
		_terminar_carta()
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
		_terminar_carta()


## Toda carta azul carrega energia, sem escolha e de graça.
func _carregar_energia(carta: Carta, jogador: int) -> void:
	if tem_vida() and carta.cor == Carta.Cor.AZUL:
		_usar_dado(carta, "energia", jogador, jogador)


## Rola o D20, soma o número da carta e faz o efeito. "dono" é quem jogou a carta.
## O 20 é um Sucesso e o 1 é uma Falha: cada cor tem a sua surpresa.
func _usar_dado(carta: Carta, tipo: String, alvo: int, dono: int) -> void:
	var dado := _d20()
	var bonus := carta.numero if carta.tipo == Carta.Tipo.NUMERO else 0
	var total := dado + bonus
	var sucesso := dado == Numeros.SUCESSO
	var falha := dado == Numeros.FALHA
	if tipo == "energia" and roxa(alvo) > 0 and not falha:
		tipo = "cheia"
	if falha:
		alvo = _quem_a_falha_cura(dono) if tipo == "vida" else dono
	rolou.emit(dado, bonus, tipo, alvo)
	_contar(chave_do_dado(dado, tipo), alvo, {"total": total})
	match tipo:
		"dano":
			_causar_dano(alvo, total, sucesso)
		"vida":
			_somar(vida, alvo, vida_maxima[alvo] if sucesso else total, vida_maxima[alvo])
		"escudo":
			_somar(escudo, alvo, _ou_tudo(total, sucesso, falha, Numeros.ESCUDO_MAXIMO), Numeros.ESCUDO_MAXIMO)
		"energia":
			if falha:
				energia[alvo] = 0  # a roxa vai junto
				if not castigo.has(alvo):
					castigo.append(alvo)
				return
			_somar(energia, alvo, _ou_tudo(total, sucesso, falha, Numeros.ENERGIA_MAXIMA), Numeros.ENERGIA_MAXIMA)
			if sucesso:
				_rolar_roxa(alvo)


## O Sucesso da carta azul rola outro D20, sem somar a carta. Ele vira a barra roxa; no 1, ela não vem.
func _rolar_roxa(jogador: int) -> void:
	var dado := _d20()
	rolou.emit(dado, 0, "roxa", jogador)
	_contar(chave_do_dado(dado, "roxa"), jogador, {"total": dado})
	if dado != Numeros.FALHA:
		energia[jogador] = Numeros.ENERGIA_MAXIMA + dado


## Enche a barra no Sucesso e esvazia na Falha.
func _ou_tudo(total: int, sucesso: bool, falha: bool, maximo: int) -> int:
	return maximo if sucesso else (-maximo if falha else total)


## A frase que conta o que o dado fez.
static func chave_do_dado(dado: int, tipo: String) -> String:
	if tipo == "cheia" or (tipo == "roxa" and dado != Numeros.FALHA):
		return "ROLOU_" + tipo.to_upper()  # aqui o 20 é um número comum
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
	if tem_ondas():
		if times[jogador] == BOTS:
			derrotados += 1
			quedas.append(jogadas)
			_premiar_pessoas()
		if vivos_do_time(PESSOAS).is_empty():
			vencedor = times.find(BOTS)  # os bots venceram, mesmo sem nenhum vivo
	elif vivos().size() == 1:
		vencedor = vivos()[0]


func _quebrar_escudo(jogador: int) -> void:
	escudo[jogador] = 0
	_contar("ESCUDO_QUEBROU", jogador)
	destaque.emit("BREAK", jogador, 0)


# --- Times e ondas da Sobrevivência ---

## Os dois são do mesmo time. Sem times, ninguém é amigo.
func amigos(um: int, outro: int) -> bool:
	return not times.is_empty() and times[um] == times[outro]


func vivos_do_time(time: int) -> Array:
	return vivos().filter(func(j): return times[j] == time)


## Da lista, só quem joga antes, a partir da vez. Uma lista com um lugar, ou vazia.
func _mais_perto(lugares: Array) -> Array:
	var jogador := vez
	for i in maos.size():
		jogador = _depois_de(jogador)
		if lugares.has(jogador):
			return [jogador]
	return []


## O Block nunca faz um amigo perder a vez: quem perde é o próximo inimigo, quando a vez dele chegar.
func _bloquear_inimigo() -> void:
	for alvo in _mais_perto(vivos().filter(func(j): return not amigos(vez, j))):
		destaque.emit("BLOCK", alvo, 0)
		if not castigo.has(alvo):
			castigo.append(alvo)
	_avancar(1)


## A cura que falhou vai para o próximo ou, com times, para o inimigo com menos vida.
func _quem_a_falha_cura(dono: int) -> int:
	if times.is_empty():
		return proximo()
	var inimigos := vivos().filter(func(j): return not amigos(dono, j))
	if inimigos.is_empty():
		return proximo()
	return inimigos.reduce(func(menor, j): return j if vida[j] < vida[menor] else menor)


## Quem zerou a mão traz de volta um amigo sorteado. Os bots não revivem ninguém.
func _reviver_amigo(jogador: int) -> void:
	if not tem_ondas() or times[jogador] != PESSOAS:
		return
	var mortos := range(maos.size()).filter(func(j): return times[j] == PESSOAS and not vivo(j) and not mesas.has(j))
	if mortos.is_empty():
		return
	var amigo: int = mortos[sorteio.randi_range(0, mortos.size() - 1)]
	_entrar(amigo, vida_maxima[amigo] / 2)
	_contar("REVIVEU", amigo)
	destaque.emit("REVIVE", amigo, 0)


## O bot que zerou a mão chama outro na hora, com a vida dos que chegaram na última onda.
func _chamar_bot(jogador: int) -> void:
	if tem_ondas() and times[jogador] == BOTS:
		_contar("CHAMOU", jogador)
		destaque.emit("CHAMOU", jogador, 0)
		_chegar_bot(Ondas.vida_do_bot(onda))


## Alguém entra, ou volta, no meio da partida: barras do começo e 7 cartas.
func _entrar(jogador: int, com_vida: int) -> void:
	vida[jogador] = com_vida
	escudo[jogador] = Numeros.ESCUDO_INICIAL
	energia[jogador] = Numeros.ENERGIA_INICIAL
	castigo.erase(jogador)
	if monte.size() + descarte.size() <= CARTAS_INICIAIS * 2:
		_por_baralho()
	_dar_cartas(jogador, CARTAS_INICIAIS)


## Pergunta a ondas.gd se chegou alguém. Não há limite de bots.
func _ver_onda() -> void:
	var chegam := Ondas.chegam(self)
	if chegam.is_empty():
		return
	onda += 1
	quedas = quedas.slice(chegam.size())  # cada um que chega substitui o que caiu há mais tempo
	for com_vida in chegam:
		_chegar_bot(com_vida)
	destaque.emit("ONDA", -1, onda)


## O lugar de um bot que já saiu ou um novo, no fim.
func _lugar_para_bot() -> int:
	for j in maos.size():
		if times[j] == BOTS and not vivo(j):
			return j
	return maos.size()


func _chegar_bot(com_vida: int) -> void:
	var lugar := _lugar_para_bot()
	if lugar == maos.size():
		maos.append([])
		if not ordem.is_empty():
			ordem.append(lugar)  # quem chega joga por último
		times.append(BOTS)
		for barra in [vida, vida_maxima, escudo, energia]:
			barra.append(0)
	vida_maxima[lugar] = com_vida
	_entrar(lugar, com_vida)
	sentou.emit(lugar)
	_contar("CHEGOU", lugar, {"onda": onda})


## Um bot caiu: um dado verde e um amarelo, e o resultado vale para todas as pessoas vivas.
func _premiar_pessoas() -> void:
	var de_vida := _d20()
	var de_escudo := _d20()
	rolou.emit(de_vida, 0, "premio_vida", -1)
	rolou.emit(de_escudo, 0, "premio_escudo", -1)
	for jogador in vivos_do_time(PESSOAS):
		_somar(vida, jogador, de_vida, vida_maxima[jogador])
		_somar(escudo, jogador, de_escudo, Numeros.ESCUDO_MAXIMO)
	_contar("PREMIO", -1, {"vida": de_vida, "escudo": de_escudo})

extends RefCounted
## O que cada convidado pode ver da partida. As cartas dos outros e as do monte nunca são enviadas,
## só a quantidade. Para cada pessoa, ela mesma é o jogador 0: por isso os lugares são girados.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const COMPUTADOR := ["Bia", "Caio", "Duda", "Téo", "Ivo", "Lia", "Noé", "Zeca", "Iara", "Beto", "Cida", "Nina", "Léo", "Rita", "Gil", "Eva", "Davi", "Sol", "Ugo", "Malu", "Raul", "Dora", "Tito", "Lola", "Juca", "Mel", "Otto", "Pilar", "Nico", "Cora", "Ravi", "Zoé", "Tonho", "Gael", "Ísis", "Quim", "Fefa", "Chico", "Amora", "Pipo", "Merlin", "Pandora", "Trovão", "Faísca", "Runa", "Pixel", "Bardo", "Nêmesis", "Ogro", "Fênix", "Cometa", "Pipoca", "Biscoito", "Paçoca", "Tapioca", "Abacate", "Farofa", "Kraken", "Dadinho", "Goblin"]
const CHANCE_DE_JOGADOR := 0.35  # de um computador usar o nome de uma pessoa, se houver algum
# O que é copiado das regras sem mudar. Um campo novo e simples das regras entra em uma destas listas.
# O que todos podem ver também precisa de uma linha em tirar(); com cartas dentro, em salvar() e restaurar().
const PARA_TODOS := ["modo", "ajudar_outros", "alvo_livre", "ajuste_custo", "cor_ativa", "vez", "mesas", "robos", "sentido", "ordem", "falta_ordem", "falta_rolar", "acumulado", "vencedor", "vida", "vida_maxima", "escudo", "energia", "times", "onda", "derrotados", "jogadas", "quedas"]
const SO_DO_JUIZ := ["castigo", "ultimo_ferido", "dado_da_vez", "baralhos", "dados_da_ordem"]


## "relatos" são frases em chaves, para cada um ler no seu idioma. "eventos" são os avisos grandes.
static func tirar(regras: Regras, eu: int, pessoas: Array, relatos: Array, eventos: Array) -> Dictionary:
	var total := regras.maos.size()
	var virar := func(lista: Array) -> Array:
		return range(lista.size()).map(func(i): return lista[(i + eu) % total])
	var visto := func(jogador: int) -> int:
		return posmod(jogador - eu, total) if jogador >= 0 else -1
	var pendente := {}
	if not regras.pendente.is_empty():
		pendente = regras.pendente.duplicate()
		pendente.carta = guardar(pendente.carta)
		for quem in ["alvo", "primeiro", "respondendo"]:
			pendente[quem] = visto.call(pendente[quem])
	return {
		"eu": eu,
		"pessoas": pessoas,
		"modo": regras.modo,
		"ajudar_outros": regras.ajudar_outros,
		"alvo_livre": regras.alvo_livre,
		"ajuste_custo": regras.ajuste_custo,
		"mao": regras.maos[eu].map(guardar),
		"quantas": virar.call(regras.maos.map(func(mao): return mao.size())),
		"monte": regras.monte.size(),
		"descarte": regras.descarte.size(),
		"topo": regras.descarte.slice(-2).map(guardar),
		"cor_ativa": regras.cor_ativa,
		"vez": visto.call(regras.vez),
		"mesas": regras.mesas.map(visto),
		"robos": regras.robos,
		"sentido": regras.sentido,
		"ordem": regras.ordem.map(visto),
		"falta_ordem": regras.falta_ordem,
		"falta_rolar": regras.falta_rolar,
		"comprada": regras.comprada.id if regras.comprada != null and regras.vez == eu else -1,
		"acumulado": regras.acumulado,
		"vencedor": visto.call(regras.vencedor),
		"vida": virar.call(regras.vida),
		"vida_maxima": virar.call(regras.vida_maxima),
		"escudo": virar.call(regras.escudo),
		"energia": virar.call(regras.energia),
		"times": virar.call(regras.times),
		"onda": regras.onda,
		"derrotados": regras.derrotados,
		"jogadas": regras.jogadas,
		"quedas": regras.quedas,
		"pendente": pendente,
		"combo": not regras.combo.is_empty(),  # qual é a segunda carta, ninguém vê antes da hora
		"relatos": guardar_lances(relatos).map(func(r):
			if r[2].has("alvo"):
				r[2].alvo = visto.call(r[2].alvo)
			return [r[0], visto.call(r[1]), r[2]]),
		"eventos": eventos.map(func(e):
			var evento: Array = [e[0], visto.call(e[1])] + e.slice(2)
			if e[-1] is Dictionary:  # uma resposta: diz também quem atacou e com quais cartas
				evento[-1] = {"carta": guardar(e[-1].carta), "resposta": guardar(e[-1].resposta), "autor": visto.call(e[-1].autor), "alvo": visto.call(e[-1].alvo)}
			return evento),
	}


## Monta a partida do convidado. "cartas" lembra as cartas já vistas, para a tela animar as mesmas.
static func aplicar(visao: Dictionary, regras: Regras, cartas: Dictionary, apelidos: Array) -> void:
	for chave in PARA_TODOS:
		regras.set(chave, visao[chave])
	regras.nomes = nomes(visao.pessoas, visao.eu, apelidos, visao.mesas, visao.robos)
	regras.maos = [visao.mao.map(abrir.bind(cartas))]
	for quantas in visao.quantas.slice(1):
		regras.maos.append(_escondidas(quantas))
	regras.monte = _escondidas(visao.monte)
	regras.descarte = _escondidas(visao.descarte - visao.topo.size()) + visao.topo.map(abrir.bind(cartas))
	regras.comprada = cartas.get(visao.comprada)
	regras.pendente = visao.pendente
	regras.combo = {"alvo": -1} if visao.combo else {}
	if not regras.pendente.is_empty():
		regras.pendente.carta = abrir(regras.pendente.carta, cartas)


## A partida inteira, para o servidor guardar. Só o juiz recebe de volta.
static func salvar(regras: Regras) -> Dictionary:
	var tudo := {
		"maos": regras.maos.map(func(mao): return mao.map(guardar)),
		"monte": regras.monte.map(guardar),
		"descarte": regras.descarte.map(guardar),
		"comprada": regras.comprada.id if regras.comprada != null else -1,
		"pendente": regras.pendente.duplicate(),
		"combo": regras.combo.duplicate(),
	}
	if not regras.pendente.is_empty():
		tudo.pendente.carta = guardar(regras.pendente.carta)
	if not regras.combo.is_empty():
		tudo.combo.carta = guardar(regras.combo.carta)
	for chave in PARA_TODOS + SO_DO_JUIZ:
		tudo[chave] = regras.get(chave)
	return tudo


static func restaurar(tudo: Dictionary, regras: Regras) -> void:
	var cartas := {}
	for chave in PARA_TODOS + SO_DO_JUIZ:
		regras.set(chave, tudo.get(chave, regras.get(chave)))  # uma partida guardada por outra versão pode não ter tudo
	regras.maos = tudo.maos.map(func(mao): return mao.map(abrir.bind(cartas)))
	regras.monte = tudo.monte.map(abrir.bind(cartas))
	regras.descarte = tudo.descarte.map(abrir.bind(cartas))
	regras.comprada = cartas.get(tudo.comprada)
	regras.pendente = tudo.pendente
	regras.combo = tudo.combo
	if not regras.combo.is_empty():
		regras.combo.carta = abrir(regras.combo.carta, cartas)
	if not regras.pendente.is_empty():
		regras.pendente.carta = abrir(regras.pendente.carta, cartas)
	regras.sorteio.randomize()


## Sorteia, para cada lugar, o nome que o computador usa ali. "conhecidos" são nomes de pessoas.
## O lugar de uma pessoa também tem um: é o dela mesma, para quando o computador assumir.
static func sortear_robos(pessoas: Array, apelidos: Array, conhecidos: Array) -> Array:
	var usados := []
	var livres := func(lista: Array) -> Array:
		return lista.filter(func(n): return n != "" and not usados.has(n.to_lower()))
	var robos := []
	robos.resize(pessoas.size())
	var ordem := range(pessoas.size())
	ordem.sort_custom(func(a, b): return (1 if pessoas[a] else 0) * 100 + a < (1 if pessoas[b] else 0) * 100 + b)  # primeiro, os lugares do computador
	for lugar in ordem:
		var dela: Array = livres.call([apelidos[lugar]] if pessoas[lugar] and lugar < apelidos.size() else [])
		var gente: Array = livres.call(apelidos + conhecidos) if not pessoas[lugar] and randf() < CHANCE_DE_JOGADOR else []
		var nome: String
		if not dela.is_empty():
			nome = dela[0]
		else:
			nome = (gente if not gente.is_empty() else livres.call(COMPUTADOR)).pick_random()
		usados.append(nome.to_lower())
		robos[lugar] = nome
	return robos


## Os inimigos da Sobrevivência não têm nome, só o número de chegada: "Bot 1", "Bot 2"...
## Um computador no time das pessoas tem nome, com [BOT] na frente.
static func nome_do_robo(robo) -> String:
	return Idiomas.texto("BOT_NUMERO", {"total": robo}) if robo is int else Idiomas.texto("BOT", {"jogador": robo})


## O número do próximo inimigo: o último que chegou tem sempre o maior.
static func proximo_numero(robos: Array) -> int:
	return robos.reduce(func(maior, n): return maxi(maior, n) if n is int else maior, 0) + 1


## Nomes na ordem de quem está no lugar "eu". Sem apelido, a pessoa é "Jogador 1".
## "mesas" também são contadas a partir de "eu".
static func nomes(pessoas: Array, eu: int, apelidos: Array, mesas := [], robos := []) -> Array:
	var lugares_das_mesas := mesas.map(func(m): return (m + eu) % pessoas.size())
	return range(pessoas.size()).map(func(i):
		var lugar: int = (i + eu) % pessoas.size()
		if mesas.has(i):
			return apelido_da_mesa(apelidos[lugar] if lugar < apelidos.size() else "")
		if i == 0:
			return Idiomas.texto("VOCE")
		if pessoas[lugar]:
			return apelido(apelidos[lugar] if lugar < apelidos.size() else "", numero(lugar, lugares_das_mesas))
		return nome_do_robo(robos[lugar] if lugar < robos.size() else COMPUTADOR[lugar]))


## As mesas não contam: o primeiro que joga é sempre o jogador 0.
static func numero(lugar: int, mesas: Array) -> int:
	return lugar - mesas.filter(func(m): return m < lugar).size()


static func apelido_da_mesa(nome: String) -> String:
	return nome if nome != "" else Idiomas.texto("MESA")


static func apelido(nome: String, lugar: int) -> String:
	return nome if nome != "" else Idiomas.texto("JOGADOR_NUMERO", {"total": lugar + 1})


static func guardar(carta: Carta) -> Array:
	return [carta.id, carta.cor, carta.tipo, carta.numero]


## Linhas do histórico, em chaves: [chave, jogador, dados].
static func guardar_lances(lances: Array) -> Array:
	return lances.map(func(l):
		var dados: Dictionary = l[2].duplicate()
		if dados.has("carta"):
			dados.carta = guardar(dados.carta)
		return [l[0], l[1], dados])


static func abrir_lances(lances: Array, cartas: Dictionary) -> Array:
	for lance in lances:
		if lance[2].has("carta"):
			lance[2].carta = abrir(lance[2].carta, cartas)
	return lances


static func abrir(dados: Array, cartas: Dictionary) -> Carta:
	if not cartas.has(dados[0]):
		cartas[dados[0]] = Carta.new(dados[1], dados[2], dados[3])
		cartas[dados[0]].id = dados[0]
	return cartas[dados[0]]


static func _escondidas(quantas: int) -> Array:
	var lista := []
	lista.resize(quantas)
	return lista

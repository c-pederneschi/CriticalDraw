extends Node
## Testes das regras. No Godot, abra teste_regras.tscn e aperte F6.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Ondas := preload("res://scripts/ondas.gd")
const Barras := preload("res://scripts/barras.gd")
const Robo := preload("res://scripts/robo.gd")
const Visao := preload("res://scripts/visao.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Opcoes := preload("res://scripts/opcoes.gd")
const VERMELHO := 0
const AZUL := 1
const VERDE := 2
const AMARELO := 3

var certos := 0
var falhas := 0


func _ready() -> void:
	_testar_idiomas()
	_testar_baralho()
	_testar_combinacao()
	_testar_efeitos()
	_testar_sentido_invertido()
	_testar_acumulo()
	_testar_destaques()
	_testar_compra()
	_testar_monte_acabando()
	_testar_vitoria()
	_testar_partidas_completas()
	_testar_classico_sem_efeitos()
	_testar_sucesso_e_falha()
	_testar_dado_da_vez()
	_testar_efeitos_de_numero()
	_testar_alvo_livre()
	_testar_energia()
	_testar_roxa()
	_testar_combo()
	_testar_castigo()
	_testar_comprar_no_critical()
	_testar_escudo_quebrado()
	_testar_respostas()
	_testar_eliminacao()
	_testar_alvos_do_computador()
	_testar_perguntas_do_modo()
	_testar_opcoes()
	_testar_arena()
	_testar_partidas_critical()
	_testar_partidas_arena()
	_testar_times()
	_testar_ondas()
	_testar_partidas_sobrevivencia()
	_testar_ordem()
	print("RESULTADO: %d certos, %d falhas" % [certos, falhas])


func _conferir(condicao: bool, nome: String) -> void:
	if condicao:
		certos += 1
	else:
		falhas += 1
		push_error("FALHOU: " + nome)


## O maior D20 joga primeiro; um segundo dado, escondido, desempata.
func _testar_ordem() -> void:
	var primeiros := {}
	var empates := 0
	for i in 300:
		var r := Regras.new()
		r.modo = [Regras.CLASSICO, Regras.CRITICAL, Regras.ARENA, Regras.SOBREVIVENCIA][i % 4]
		r.com_ordem = true
		r.rolar_sozinho = false
		r.mesas = [1]
		var dados := {}
		r.rolou.connect(func(d20, _bonus, tipo, jogador): dados[jogador] = d20 if tipo == "ordem" else 0)
		r.iniciar(4, i)
		var todos := r.vivos()
		var copia := r.ordem.duplicate()
		copia.sort()
		var decrescente := range(r.ordem.size() - 1).all(func(k): return dados[r.ordem[k]] >= dados[r.ordem[k + 1]])
		var igual := range(r.ordem.size() - 1).any(func(k): return dados[r.ordem[k]] == dados[r.ordem[k + 1]])
		empates += int(igual)
		primeiros[r.vez] = true
		if copia != todos or not decrescente or r.vez != r.ordem[0] or dados.has(1) or not r.falta_ordem or not r.cartas_jogaveis().is_empty():
			_conferir(false, "ordem da partida %d" % i)
		r.comecar()
		var volta := []
		for k in r.ordem.size():
			volta.append(r.vez)
			r.vez = r.proximo()
		r.sentido = -1
		if volta != r.ordem or r.vez != r.ordem[0] or r.proximo() != r.ordem[-1]:
			_conferir(false, "a vez segue a ordem na partida %d" % i)
	_conferir(primeiros.keys().size() >= 3 and not primeiros.has(1), "qualquer um pode começar, menos a mesa")
	_conferir(empates > 20, "houve empates, e todos foram resolvidos: %d" % empates)
	var iguais := {}
	for i in 60:  # todos tiram 10: só o dado escondido decide
		var r := Regras.new()
		r.com_ordem = true
		r.dado_fixo = 10
		r.iniciar(3, i)
		iguais[r.ordem] = true
		if r.dados_da_ordem != [10, 10, 10]:
			_conferir(false, "o desempate não aparece nos dados")
	_conferir(iguais.size() == 6, "com todos empatados, qualquer ordem pode sair: %d" % iguais.size())
	for modo in [Regras.CLASSICO, Regras.CRITICAL, Regras.SOBREVIVENCIA]:
		for i in 15:
			var r := Regras.new()
			r.modo = modo
			r.com_ordem = true
			r.iniciar(3, i)
			for k in 1500:
				if r.vencedor >= 0:
					break
				Robo.jogar(r)
			var lugares := r.ordem.duplicate()
			lugares.sort()
			_conferir(r.vencedor >= 0 and lugares == range(r.maos.size()), "%s %d: com ordem sorteada, a partida termina, e quem chega entra na roda" % [modo, i])


## O resto do jogo pergunta pela regra, e não pelo nome do modo.
func _testar_perguntas_do_modo() -> void:
	for caso in [[Regras.CLASSICO, false, true, false], [Regras.CRITICAL, true, true, false], [Regras.ARENA, true, false, true], [Regras.SOBREVIVENCIA, true, false, true]]:
		var r := Regras.new()
		r.modo = caso[0]
		_conferir(r.tem_vida() == caso[1] and Regras.modo_tem_vida(caso[0]) == caso[1], caso[0] + ": vida")
		_conferir(r.zerar_vence() == caso[2], caso[0] + ": zerar a mão vence")
		_conferir(r.quem_joga_compra() == caso[3], caso[0] + ": quem joga compra")
		_conferir(r.tem_ondas() == (caso[0] == Regras.SOBREVIVENCIA), caso[0] + ": ondas")


## Guardar uma opção não mexe nas outras, e o que não existe volta no padrão.
func _testar_opcoes() -> void:
	_conferir(Opcoes.ler("teste", "nada", 7) == 7, "opção que não existe usa o padrão")
	Opcoes.guardar("teste", "a", 1)
	Opcoes.guardar("teste", "b", false)
	_conferir(Opcoes.ler("teste", "a", 0) == 1 and Opcoes.ler("teste", "b", true) == false, "guardar uma opção mantém a outra")
	Opcoes.guardar("teste", "a", null)  # null apaga a opção
	Opcoes.guardar("teste", "b", null)
	_conferir(Opcoes.ler("teste", "a", 0) == 0 and Opcoes.ler("teste", "b", true) == true, "a opção de teste foi apagada")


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


## Todo idioma precisa ter os mesmos textos e as mesmas partes entre chaves que o português.
func _testar_idiomas() -> void:
	Idiomas.carregar()
	var antes := TranslationServer.get_locale()
	var partes := RegEx.create_from_string("\\{\\w+\\}")
	var original: Dictionary = Idiomas.lista["pt"].TEXTOS
	for codigo in Idiomas.lista:
		var textos: Dictionary = Idiomas.lista[codigo].TEXTOS
		_conferir(textos.keys() == original.keys(), codigo + ": tem as mesmas chaves que o português")
		for chave in textos:
			var achadas := []
			for lista in [original, textos]:
				var nomes: Array = partes.search_all(lista.get(chave, "")).map(func(p): return p.get_string())
				nomes.sort()
				achadas.append(nomes)
			if textos[chave].strip_edges() == "" or achadas[0] != achadas[1]:
				_conferir(false, "%s: texto errado em %s" % [codigo, chave])
		TranslationServer.set_locale(codigo)
		_conferir(Idiomas.texto("COR_AZUL") == textos["COR_AZUL"], codigo + ": o texto muda de idioma")
	TranslationServer.set_locale("pt")
	_conferir(Idiomas.frase("PASSOU", 0, "Você") == "Você passou a vez" and Idiomas.frase("PASSOU", 1, "Bia") == "Bia passou a vez", "frases para você e para os outros")
	_conferir(Idiomas.contar("CARTAS", 1) == "1 carta" and Idiomas.contar("CARTAS", 5) == "5 cartas", "uma carta e várias")
	TranslationServer.set_locale("en")
	_conferir(Carta.new(0, Carta.Tipo.BLOQUEIO).nome() == "red Block", "o nome da carta segue a ordem do idioma")
	TranslationServer.set_locale(antes)


func _testar_baralho() -> void:
	var cartas := Regras.criar_baralho()
	_conferir(cartas.size() == 108, "baralho tem 108 cartas")
	# Igual ao UNO comum. Conta cada carta por cor, tipo e número.
	var contagem := {}
	for c in cartas:
		var qual := [c.cor, c.tipo, c.numero if c.tipo == Carta.Tipo.NUMERO else -1]
		contagem[qual] = contagem.get(qual, 0) + 1
	var esperado := {}
	for cor in 4:
		for numero in 10:
			esperado[[cor, Carta.Tipo.NUMERO, numero]] = 1 if numero == 0 else 2
		for tipo in [Carta.Tipo.MAIS_DOIS, Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
			esperado[[cor, tipo, -1]] = 2
	for tipo in [Carta.Tipo.CORINGA, Carta.Tipo.MAIS_QUATRO]:
		esperado[[4, tipo, -1]] = 4
	_conferir(contagem == esperado, "cada carta tem a quantidade do UNO comum")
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


func _testar_destaques() -> void:
	# tipo, jogadores, aviso esperado
	for caso in [
		[Carta.Tipo.NUMERO, 3, []],
		[Carta.Tipo.CORINGA, 3, []],
		[Carta.Tipo.MAIS_DOIS, 3, [["+2", 1, 2]]],
		[Carta.Tipo.MAIS_QUATRO, 3, [["+4", 1, 4]]],
		[Carta.Tipo.BLOQUEIO, 3, [["BLOCK", 1, 0]]],
		[Carta.Tipo.INVERTER, 3, [["REVERSE", -1, 0]]],
		[Carta.Tipo.INVERTER, 2, [["REVERSE", 1, 0]]],
	]:
		var carta := Carta.new(4 if caso[0] in [Carta.Tipo.CORINGA, Carta.Tipo.MAIS_QUATRO] else 0, caso[0], 3)
		var r := _mesa(caso[1], [carta])
		var avisos := []
		r.destaque.connect(func(nome, jogador, total): avisos.append([nome, jogador, total]))
		r.jogar(carta, 0)
		_conferir(avisos == caso[2], "avisos de %s com %d jogadores" % [carta.nome(), caso[1]])
	var bloqueio := Carta.new(0, Carta.Tipo.BLOQUEIO)
	var ultima := _num(0, 4)
	var mesa := _mesa(2, [])
	mesa.maos[0] = [bloqueio, ultima]
	var vistos := []
	mesa.destaque.connect(func(nome, jogador, _total): vistos.append([nome, jogador]))
	mesa.jogar(bloqueio)
	_conferir(vistos == [["LAST CARD", 0], ["BLOCK", 1]], "1 carta na mão avisa LAST CARD")
	mesa.jogar(ultima)
	_conferir(mesa.vencedor == 0 and vistos.size() == 2, "a carta da vitória não repete avisos")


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


# --- Modo Critical ---

## Mesa controlada do Critical: todos com energia para dois efeitos.
func _mesa_critical(jogadores: int, cartas: Array) -> Regras:
	var r := Regras.new()
	r.modo = Regras.CRITICAL
	r.iniciar(jogadores, 1)
	r.dado_fixo = 10  # sem Sucesso nem Falha
	for j in jogadores:
		r.maos[j] = [_num(AMARELO, 1), _num(AMARELO, 1)]
		r.energia[j] = Numeros.CUSTO * 2
	r.maos[0].append_array(cartas)
	r.descarte = [_num(VERMELHO, 5)]
	r.cor_ativa = VERMELHO
	return r


## Guarda cada D20 que rolou: [dado, bônus, tipo, jogador].
func _dados(r: Regras) -> Array:
	var vistos := []
	r.rolou.connect(func(d20, bonus, tipo, jogador):
		if tipo != "vez":  # o do começo da vez tem o seu próprio teste
			vistos.append([d20, bonus, tipo, jogador]))
	return vistos


## No 20 e no 1, cada cor tem a sua surpresa.
func _testar_sucesso_e_falha() -> void:
	# O jogador 0 joga no 2, e o próximo é o 1. Cor, dado, vida e escudo de cada um, quem o aviso mostra
	for caso in [
		[VERMELHO, 20, [30, 30, 5], [10, 10, 10], 2], [VERMELHO, 1, [30, 30, 30], [4, 10, 10], 0],
		[VERDE, 20, [30, 30, 40], [10, 10, 10], 2], [VERDE, 1, [30, 36, 30], [10, 10, 10], 1],
		[AMARELO, 20, [30, 30, 30], [10, 10, 40], 2], [AMARELO, 1, [30, 30, 30], [0, 10, 10], 0],
	]:
		var carta := _num(caso[0], 5)
		var r := _mesa_critical(3, [carta])
		r.cor_ativa = caso[0]
		r.vida = [30, 30, 30]
		r.escudo = [10, 10, 10]
		r.dado_fixo = caso[1]
		var dados := _dados(r)
		r.jogar(carta, -1, 2)
		_conferir(r.vida == caso[2] and r.escudo == caso[3], "%s com %d no dado: vida %s, escudo %s" % [carta.nome(), caso[1], r.vida, r.escudo])
		_conferir(dados == [[caso[1], 5, ["dano", "energia", "vida", "escudo"][caso[0]], caso[4]]] and r.vez == 1, "o dado avisa quem recebeu: %s" % [dados])
	for caso in [[20, Numeros.ENERGIA_MAXIMA + 20], [1, 0]]:
		var azul := _num(AZUL, 5)
		var r := _mesa_critical(3, [azul])
		r.cor_ativa = AZUL
		r.dado_fixo = caso[0]
		r.jogar(azul)
		_conferir(r.energia[0] == caso[1], "azul com %d no dado: energia %d" % [caso[0], r.energia[0]])
	var ataque := _num(VERMELHO, 5)
	var r := _mesa_critical(2, [ataque])
	r.vida[0] = 3
	r.dado_fixo = 1
	r.jogar(ataque, -1, 1)
	_conferir(r.vencedor == 1 and r.vida[1] == Numeros.VIDA, "a Falha da vermelha pode eliminar quem jogou")
	for tipo in ["dano", "vida", "escudo", "energia"]:
		for dado in [1, 10, 20]:
			_conferir(Idiomas.texto(Regras.chave_do_dado(dado, tipo)) != Regras.chave_do_dado(dado, tipo), "há frase para %s com %d" % [tipo, dado])


func _testar_classico_sem_efeitos() -> void:
	var carta := _num(VERMELHO, 7)
	var r := _mesa(2, [carta, _num(AZUL, 2)])
	var dados := _dados(r)
	_conferir(not r.pode_ativar(carta) and not r.jogar(carta, -1, 1), "no Clássico não há efeito especial")
	_conferir(r.jogar(carta) and r.vida.is_empty() and dados.is_empty(), "no Clássico não há vida nem dado")


func _testar_efeitos_de_numero() -> void:
	var carta := _num(VERMELHO, 7)
	var r := _mesa_critical(3, [carta])
	var dados := _dados(r)
	_conferir(r.vida == [40, 40, 40] and r.escudo == [0, 0, 0], "todos começam com 40 de vida e sem escudo")
	r.escudo[2] = 5
	_conferir(r.alvos(carta) == [1, 2], "a vermelha ataca qualquer adversário")
	_conferir(not r.jogar(carta, -1, 0), "a vermelha não ataca quem jogou")
	_conferir(r.jogar(carta, -1, 2) and dados.size() == 1, "o efeito da vermelha rola um dado")
	var dano: int = dados[0][0] + 7
	_conferir(dados[0].slice(1) == [7, "dano", 2] and dados[0][0] >= 1 and dados[0][0] <= 20, "o dano é D20 + número")
	_conferir(r.escudo[2] == 0 and r.vida[2] == 45 - dano, "o escudo recebe o dano antes da vida")
	_conferir(r.energia[0] == Numeros.CUSTO and r.vez == 1, "o efeito gasta energia e a vez passa")
	r = _mesa_critical(2, [carta])
	dados = _dados(r)
	_conferir(r.jogar(carta) and dados.is_empty() and r.vida[1] == 40 and r.energia[0] == Numeros.CUSTO * 2, "sem gastar energia, a vermelha não tem efeito")
	r = _mesa_critical(2, [carta])
	r.energia[0] = Numeros.CUSTO - 1
	_conferir(not r.jogar(carta, -1, 1) and r.maos[0].has(carta) and r.jogar(carta), "sem energia, só dá para jogar sem efeito")
	for caso in [[VERDE, "vida"], [AMARELO, "escudo"]]:
		var ajuda := _num(caso[0], 5)
		r = _mesa_critical(2, [ajuda])
		dados = _dados(r)
		r.vida = [10, 10]
		_conferir(r.alvos(ajuda) == [0, 1], "%s pode ajudar outro jogador" % caso[1])
		r.jogar(ajuda, -1, 1)
		var barra: Array = r.vida if caso[0] == VERDE else r.escudo
		_conferir(barra[1] == (10 if caso[0] == VERDE else 0) + dados[0][0] + 5, "%s soma D20 + número no alvo" % caso[1])
		r = _mesa_critical(2, [ajuda])
		r.ajudar_outros = false
		_conferir(r.alvos(ajuda) == [0] and not r.jogar(ajuda, -1, 1), "%s: com a opção desligada, só para você" % caso[1])
		_conferir(r.jogar(ajuda, -1, 0) and r.vida[0] == Numeros.VIDA, "a vida não passa do máximo")


## Sem o alvo livre, só o próximo jogador pode ser afetado.
func _testar_alvo_livre() -> void:
	var ataque := _num(VERMELHO, 7)
	var cura := _num(VERDE, 5)
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	var quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
	var r := _mesa_critical(4, [ataque, cura, coringa, quatro])
	r.alvo_livre = false
	for carta in [ataque, coringa, quatro]:
		_conferir(r.alvos(carta) == [1], "sem alvo livre, só o próximo: " + carta.nome())
	_conferir(r.alvos(cura) == [0, 1], "sem alvo livre, a verde serve para você ou para o próximo")
	r.ajudar_outros = false
	_conferir(r.alvos(cura) == [0], "sem as duas opções, a verde só serve para você")
	r.sentido = -1
	_conferir(r.alvos(ataque) == [3], "o próximo segue o sentido da mesa")
	r.vida[3] = 0
	_conferir(r.alvos(ataque) == [2], "o próximo pula quem foi eliminado")
	_conferir(not r.jogar(ataque, -1, 1) and r.jogar(ataque, -1, 2) and r.vida[2] < 40, "o ataque só vale contra o próximo")


func _testar_energia() -> void:
	# carta azul, bônus esperado
	for caso in [[_num(AZUL, 5), 5], [Carta.new(AZUL, Carta.Tipo.BLOQUEIO), 0], [Carta.new(AZUL, Carta.Tipo.INVERTER), 0], [Carta.new(AZUL, Carta.Tipo.MAIS_DOIS), 0]]:
		var r := _mesa_critical(3, [caso[0]])
		r.cor_ativa = AZUL
		r.energia[0] = 0
		var dados := _dados(r)
		_conferir(r.jogar(caso[0]) and dados.size() == 1 and dados[0].slice(1) == [caso[1], "energia", 0], "azul sempre rola o dado: " + caso[0].nome())
		_conferir(r.energia[0] == dados[0][0] + caso[1], "azul carrega energia: " + caso[0].nome())
	var r := _mesa_critical(2, [_num(VERMELHO, 1)])
	r.energia = [0, 39]
	r.jogar(r.maos[0][-1])
	_conferir(r.energia == [0, Numeros.ENERGIA_MAXIMA], "a energia da vez não passa do máximo")
	r = _mesa_critical(2, [_num(VERMELHO, 1)])
	r.energia = [0, 4]
	r.jogar(r.maos[0][-1])
	_conferir(r.energia[1] == 14, "cada um rola um D20 de energia quando chega a sua vez")


## A mana roxa é o que passa do máximo da azul.
func _testar_roxa() -> void:
	# mana antes, dados que vão sair, mana depois, tipos dos dados que rolaram
	for caso in [
		[10, [20, 13], 53, ["energia", "roxa"]], [40, [20, 20], 60, ["energia", "roxa"]], [10, [20, 1], 40, ["energia", "roxa"]],
		[52, [20], 52, ["cheia"]], [52, [9], 52, ["cheia"]], [52, [1], 0, ["energia"]],
	]:
		var azul := _num(AZUL, 5)
		var r := _mesa_critical(3, [azul])
		r.cor_ativa = AZUL
		r.energia[0] = caso[0]
		var dados := _dados(r)
		r.dados_marcados = caso[1].duplicate()
		r.jogar(azul)
		_conferir(r.energia[0] == caso[2] and dados.map(func(d): return d[2]) == caso[3], "azul com %d de mana e dados %s: %d" % [caso[0], caso[1], r.energia[0]])
		_conferir(r.castigo == ([0] if caso[1][0] == 1 else []), "só o 1 da carta azul faz perder a próxima vez")
	# O dado do começo da vez: mana antes, dado, mana depois.
	for caso in [[15, 20, 40], [15, 1, 0], [39, 1, 0], [52, 1, 40], [52, 2, 52], [52, 20, 52], [60, 13, 60]]:
		var r := _mesa_critical(2, [_num(VERMELHO, 1)])
		r.energia[1] = caso[0]
		r.rolar_sozinho = false
		r.dados_marcados = [caso[1]]
		r.jogar(r.maos[0][-1])
		r.rolar_vez()
		_conferir(r.falta_rolar and r.energia[1] == caso[0], "a mana espera o dado da vez")
		r.rolar_vez()
		_conferir(not r.falta_rolar and r.vez == 1 and r.energia[1] == caso[2] and r.castigo.is_empty(), "vez com %d de mana e %d no dado: %d" % [caso[0], caso[1], r.energia[1]])
	# A roxa é gasta primeiro, e a azul paga o resto.
	for caso in [[45, 25, 0], [60, 40, 0], [65, 45, 5]]:
		var ataque := _num(VERMELHO, 5)
		var r := _mesa_critical(2, [ataque])
		r.energia[0] = caso[0]
		_conferir(r.jogar(ataque, -1, 1) and r.energia[0] == caso[1] and r.roxa(0) == caso[2], "com %d, um efeito de 20 deixa %d" % [caso[0], caso[1]])


## Duas cartas de mesmo número: a primeira gasta só a roxa, e a segunda, o normal.
func _testar_combo() -> void:
	var nova := func(mana: int, jogadores := 3) -> Regras:
		var r := _mesa_critical(jogadores, [_num(VERMELHO, 7), _num(VERDE, 7), _num(AZUL, 7), _num(AMARELO, 7)])
		r.energia[0] = mana
		r.vida[0] = 10
		return r
	var r: Regras = nova.call(60)
	var mao: Array = r.maos[0].duplicate()  # as duas primeiras são amarelas de número 1
	_conferir(r.pares(mao[2]) == [mao[3], mao[5]] and r.pares(mao[4]).is_empty(), "a azul não entra em combo")
	_conferir(r.serve_para_combo(mao[2]) and r.serve_para_combo(mao[3]) and not r.serve_para_combo(mao[4]) and not r.serve_para_combo(mao[0]), "as cartas do combo brilham, menos se nenhuma serve agora")
	_conferir(not r.jogar(mao[2], -1, 1, false, mao[4], 1) and not r.jogar(mao[2], -1, -1, false, mao[3], 0) and not r.jogar(mao[2], -1, 1, false, mao[3], 9) and not r.jogar(mao[3], -1, 0, false, mao[2], 1) and r.combo.is_empty() and r.maos[0].size() == 6, "combo errado não acontece")
	var dados := _dados(r)
	_conferir(r.jogar(mao[2], -1, 1, false, mao[3], 0), "o combo é aceito")
	_conferir(r.energia[0] == 30 and dados.map(func(d): return [d[2], d[3]]) == [["dano", 1], ["vida", 0]] and r.vida[0] == 27, "40 azul e 20 roxa: sobram 30")
	_conferir(r.maos[0].size() == 4 and r.cor_ativa == VERDE and r.topo() == mao[3] and r.vez == 1, "as duas saem da mão, e fica a cor da segunda")
	r = nova.call(49)
	_conferir(r.pares(r.maos[0][2]).is_empty() and not r.serve_para_combo(r.maos[0][2]), "sem roxa para o custo inteiro, não há combo")
	r.energia[0] = 60
	r.ajuste_custo = 3
	_conferir(r.custo_roxo(r.maos[0][2]) == 18 and r.pares(r.maos[0][2]).size() == 2, "a barra do custo muda o custo roxo")
	# Uma carta de cada vez: a segunda espera a primeira.
	r = nova.call(60)
	r.rolar_sozinho = false
	mao = r.maos[0].duplicate()
	r.jogar(mao[2], -1, 1, false, mao[3], 0)
	_conferir(r.falta_combo() and r.energia[0] == 50 and r.vida[0] == 10 and r.vez == 0, "a segunda ainda não aconteceu")
	_conferir(not r.jogar(mao[5]) and not r.comprar() and not r.passar(), "enquanto isso, nada mais pode ser jogado")
	r.continuar_combo()
	_conferir(not r.falta_combo() and r.vida[0] == 27 and r.vez == 1, "e agora aconteceu")
	# A primeira é bloqueada ou devolvida, e a segunda acontece assim mesmo.
	for tipo in [Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
		r = nova.call(60)
		r.vida[0] = 40
		mao = r.maos[0].duplicate()
		var resposta := Carta.new(AMARELO, tipo)
		r.maos[1].append(resposta)
		r.jogar(mao[2], -1, 1, false, mao[5], 0)
		_conferir(not r.falta_combo() and not r.combo.is_empty() and r.escudo[0] == 0, "a segunda espera a resposta")
		r.responder(resposta)
		_conferir(r.combo.is_empty() and r.escudo[0] == 17 and r.vida[0] == (40 if tipo == Carta.Tipo.BLOQUEIO else 23) and r.vez == 1, "respondida, a segunda acontece")
	# A Falha da primeira elimina quem jogou: o combo para.
	r = nova.call(60)
	r.dados_marcados = [1, 5]
	r.vida[0] = 5
	r.jogar(r.maos[0][2], -1, 1, false, r.maos[0][3], 0)
	_conferir(not r.vivo(0) and r.combo.is_empty() and r.vez == 1 and r.vencedor < 0, "eliminado, o combo para")
	# O alvo da segunda já saiu: ela vai sem efeito e sem gastar.
	r = nova.call(60)
	r.vida[1] = 3
	r.maos[0].append(_num(VERMELHO, 7))
	r.jogar(r.maos[0][2], -1, 1, false, r.maos[0][-1], 1)
	_conferir(not r.vivo(1) and r.energia[0] == 50 and r.vez == 2 and r.maos[0].size() == 5, "sem alvo, a segunda não gasta nada")
	# A segunda é a última carta: vence na hora. O aviso de 1 carta não aparece no meio.
	r = nova.call(60)
	r.maos[0] = [_num(VERMELHO, 7), _num(VERDE, 7)]
	var avisos := []
	r.destaque.connect(func(nome, _jogador, _total): avisos.append(nome))
	r.jogar(r.maos[0][0], -1, 1, false, r.maos[0][1], 0)
	_conferir(r.vencedor == 0 and r.vida[0] == 10 and avisos == ["COMBO"], "a segunda, sendo a última, vence na hora")
	# O computador também faz combos, e as partidas terminam.
	r = nova.call(60)
	Robo.jogar(r)
	_conferir(r.maos[0].size() == 4, "o computador usa o combo")
	# Guardar e abrir a partida no meio de um combo.
	r = nova.call(60)
	r.rolar_sozinho = false
	for i in 6:
		r.maos[0][i].id = 200 + i
	r.jogar(r.maos[0][2], -1, 1, false, r.maos[0][3], 0)
	var outra := Regras.new()
	outra.rolar_sozinho = false
	Visao.restaurar(Visao.salvar(r), outra)
	outra.dado_fixo = 10
	_conferir(outra.falta_combo() and outra.maos[0].has(outra.combo.carta), "o combo continua depois de uma queda")
	outra.continuar_combo()
	_conferir(outra.vida[0] == 27 and outra.maos[0].size() == 4, "e termina")
	_conferir(not str(Visao.tirar(r, 1, [1, 1, 1], [], [])).contains("203"), "os outros não sabem qual é a segunda carta")


## A Falha da carta azul tira a próxima vez, uma só.
func _testar_castigo() -> void:
	var azul := _num(AZUL, 5)
	var r := _mesa_critical(3, [azul])
	r.cor_ativa = AZUL
	var avisos := []
	r.destaque.connect(func(nome, jogador, _total): avisos.append([nome, jogador]))
	r.dados_marcados = [1]
	r.jogar(azul)
	_conferir(r.vez == 1 and r.energia[0] == 0, "a vez passa normalmente")
	for jogador in [1, 2]:
		var carta := _num(AZUL, 9)
		r.maos[jogador].append(carta)
		r.jogar(carta)
	_conferir(r.vez == 1 and avisos == [["SKIP", 0]] and r.energia[0] == 0, "na volta, a pessoa é pulada, com aviso e sem dado")
	for jogador in [1, 2]:
		var carta := _num(AZUL, 8)
		r.maos[jogador].append(carta)
		r.jogar(carta)
	_conferir(r.vez == 0 and r.energia[0] == 10, "depois disso, joga de novo")
	# Quem já perderia a vez por uma carta não perde duas.
	for tipo in [Carta.Tipo.BLOQUEIO, Carta.Tipo.MAIS_QUATRO, Carta.Tipo.MAIS_DOIS]:
		var carta := Carta.new(4 if tipo == Carta.Tipo.MAIS_QUATRO else VERMELHO, tipo)
		r = _mesa_critical(3, [carta])
		r.castigo = [1]
		r.maos[1].append(Carta.new(VERDE, Carta.Tipo.MAIS_DOIS))
		var tinha: int = r.maos[1].size()
		r.jogar(carta, VERMELHO if carta.eh_coringa() else -1)
		var compra: int = {Carta.Tipo.BLOQUEIO: 0, Carta.Tipo.MAIS_QUATRO: 4, Carta.Tipo.MAIS_DOIS: 2}[tipo]
		_conferir(r.vez == 2 and r.castigo.is_empty() and r.maos[1].size() == tinha + compra and r.acumulado == 0, "uma vez perdida só: " + carta.nome())
	# Com 2 jogadores, o próprio Block azul pode trazer a vez de volta: ela é pulada.
	var bloqueio := Carta.new(AZUL, Carta.Tipo.BLOQUEIO)
	r = _mesa_critical(2, [bloqueio])
	r.cor_ativa = AZUL
	r.dados_marcados = [1]
	r.jogar(bloqueio)
	_conferir(r.vez == 1 and r.castigo.is_empty(), "o Block que volta para você não escapa da Falha")
	# Uma azul usada como resposta também pode dar Falha.
	var ataque := _num(VERMELHO, 5)
	r = _mesa_critical(3, [ataque])
	r.maos[1].append(bloqueio)
	r.dados_marcados = [1]
	r.jogar(ataque, -1, 1)
	r.responder(bloqueio)
	_conferir(r.vez == 2 and r.vida[1] == 40 and r.energia[1] == 0, "Falha na resposta azul: bloqueia, mas perde a vez que vinha")


func _testar_dado_da_vez() -> void:
	for numero in [2, 13, 19]:
		var um := _num(VERMELHO, 1)
		var r := _mesa_critical(3, [um])
		r.energia = [15, 15, 15]
		r.rolar_sozinho = false
		r.dado_fixo = numero
		var rolagens := []
		r.rolou.connect(func(d20, bonus, tipo, jogador): rolagens.append([d20, bonus, tipo, jogador]))
		r.jogar(um)
		_conferir(r.vez == 1 and r.falta_rolar and rolagens.is_empty() and r.energia[1] == 15, "a vez começa antes do dado")
		r.maos[1].append(um)
		_conferir(not r.jogar(um) and not r.comprar(), "sem rolar, não dá para jogar nem comprar")
		r.rolar_vez()
		_conferir(rolagens == [[numero, 0, "vez", 1]] and r.falta_rolar and r.energia[1] == 15, "o dado rola sem modificador")
		r.rolar_vez()
		_conferir(not r.falta_rolar and r.energia == [15, 15 + numero, 15], "a energia sobe %d" % numero)
		r.rolar_vez()
		_conferir(r.energia[1] == 15 + numero and r.jogar(um), "rola uma vez só, e depois joga")
	# Quem perde a vez não rola.
	for tipo in [Carta.Tipo.BLOQUEIO, Carta.Tipo.MAIS_DOIS, Carta.Tipo.MAIS_QUATRO]:
		var carta := Carta.new(4 if tipo == Carta.Tipo.MAIS_QUATRO else VERMELHO, tipo)
		var r := _mesa_critical(3, [carta])
		r.energia = [15, 15, 15]
		r.jogar(carta, AMARELO if carta.eh_coringa() else -1)
		_conferir(r.vez == 2 and r.energia == [15, 15, 25], "quem perde a vez não rola: " + carta.nome())
	# Quem pode responder à pilha rola antes de responder.
	var dois := Carta.new(VERMELHO, Carta.Tipo.MAIS_DOIS)
	var r := _mesa_critical(3, [dois])
	r.maos[1].append(Carta.new(AZUL, Carta.Tipo.MAIS_DOIS))
	r.energia = [15, 15, 15]
	r.rolar_sozinho = false
	r.jogar(dois)
	_conferir(r.vez == 1 and r.falta_rolar and r.acumulado == 2, "quem pode responder ao +2 fica na vez e rola")
	# Com a energia cheia não há dado: já pode jogar.
	for energia in [Numeros.ENERGIA_MAXIMA, Numeros.ENERGIA_MAXIMA - 1]:
		var um := _num(VERMELHO, 1)
		r = _mesa_critical(2, [um])
		r.maos[1].append(um)
		r.energia[1] = energia
		r.rolar_sozinho = false
		var rolagens := []
		r.rolou.connect(func(_d20, _bonus, tipo, _jogador): rolagens.append(tipo))
		r.jogar(um)
		r.rolar_vez()
		var cheia: bool = energia == Numeros.ENERGIA_MAXIMA
		_conferir(r.vez == 1 and rolagens.is_empty() == cheia and r.falta_rolar != cheia, "com %d de energia, o dado %s" % [energia, "não rola" if cheia else "rola"])
		_conferir(r.jogar(r.maos[1][-1]) == cheia, "com a energia cheia, já pode jogar")
	# Cada efeito tem o seu preço.
	r = _mesa_critical(2, [])
	for caso in [[_num(VERMELHO, 9), 20], [_num(VERDE, 0), 20], [_num(AMARELO, 3), 20], [Carta.new(4, Carta.Tipo.CORINGA), 20], [Carta.new(4, Carta.Tipo.MAIS_QUATRO), 20], [Carta.new(AZUL, Carta.Tipo.MAIS_DOIS), 10]]:
		_conferir(r.custo(caso[0]) == caso[1], "%s custa %d" % [caso[0].nome(), caso[1]])
	# O ajuste da partida muda todos os preços, sempre por igual para todos.
	for caso in [[-3, 5, 3], [-2, 10, 5], [-1, 15, 8], [0, 20, 10], [1, 25, 13], [2, 30, 15], [3, 35, 18]]:
		r.ajuste_custo = caso[0]
		_conferir(r.custo(_num(VERMELHO, 9)) == caso[1] and r.custo(Carta.new(AZUL, Carta.Tipo.MAIS_DOIS)) == caso[2], "ajuste %d: custa %d e %d" % caso)
	r.ajuste_custo = 0
	# A mesa ocupa um lugar, mas não joga: ninguém passa a vez para ela nem a ataca.
	for modo in [Regras.CLASSICO, Regras.CRITICAL]:
		for lugar in 3:
			var terminou := 0
			for i in 40:
				var p := Regras.new()
				p.modo = modo
				p.mesas = [lugar]
				p.iniciar(3, i)
				var limite := 3000
				var fora: bool = p.maos[lugar].is_empty()
				while p.vencedor < 0 and limite > 0:
					fora = fora and p.vez != lugar and p.maos[lugar].is_empty()
					Robo.jogar(p)
					limite -= 1
				terminou += int(fora and p.vencedor >= 0 and p.vencedor != lugar)
			_conferir(terminou == 40, "%s com a mesa no lugar %d" % [modo, lugar])
	r = Regras.new()
	r.modo = Regras.CRITICAL
	r.mesas = [2]
	r.iniciar(4, 1)
	_conferir(r.jogadores() == 3 and r.vivos() == [0, 1, 3] and not r.alvos(_num(VERMELHO, 1)).has(2) and not r.alvos(_num(VERDE, 1)).has(2), "a mesa não pode ser alvo")
	# 8 jogadores e duas mesas: a partida sempre acaba, e nenhuma carta some.
	for modo in [Regras.CLASSICO, Regras.CRITICAL]:
		var boas := 0
		for i in 30:
			var p := Regras.new()
			p.modo = modo
			p.mesas = [0, 5]
			p.iniciar(10, i)
			var limite := 6000
			while p.vencedor < 0 and limite > 0:
				Robo.jogar(p)
				limite -= 1
			var cartas: int = p.monte.size() + p.descarte.size() + p.maos.reduce(func(soma, m): return soma + m.size(), 0)
			boas += int(p.vencedor >= 0 and not p.mesas.has(p.vencedor) and cartas == 108)
		_conferir(boas == 30, "%s com 8 jogadores e duas mesas: %d" % [modo, boas])
	var classico := _mesa(2, [_num(VERMELHO, 1), _num(AZUL, 1)])
	classico.rolar_sozinho = false
	classico.jogar(classico.maos[0][0])
	_conferir(not classico.falta_rolar, "no Clássico ninguém rola")


func _testar_comprar_no_critical() -> void:
	var dois := Carta.new(VERMELHO, Carta.Tipo.MAIS_DOIS)
	var r := _mesa_critical(3, [dois])
	_conferir(r.jogar(dois, -1, 0) and r.maos[0].size() == 4 and r.maos[1].size() == 2, "+2 com efeito: você compra 2 e o próximo não")
	_conferir(r.vez == 1 and r.acumulado == 0 and r.energia[0] == Numeros.CUSTO * 2 - Numeros.CUSTO_ACAO, "+2 com efeito: o próximo não perde a vez")
	r = _mesa_critical(3, [])
	r.maos[0] = [dois, _num(AZUL, 1)]
	var avisos := []
	r.destaque.connect(func(nome, _j, _t): avisos.append(nome))
	r.jogar(dois, -1, 0)
	_conferir(avisos == ["+2"], "quem compra em seguida não recebe o aviso de 1 carta")
	r = Regras.new()
	r.modo = Regras.CRITICAL
	r.dado_fixo = 10
	r.iniciar(3, 1)
	_conferir(r.energia == [20, 10, 10], "a primeira vez também dá energia")
	r = _mesa_critical(3, [dois])
	r.acumulado = 4
	r.energia[0] = 29
	_conferir(r.custo(dois) == 30 and not r.jogar(dois, -1, 0), "em uma pilha de dois +2, o custo é 30")
	r.energia[0] = 30
	_conferir(r.jogar(dois, -1, 0) and r.maos[0].size() == 8 and r.acumulado == 0, "+2 com efeito leva a pilha e as próprias 2 cartas")
	_conferir(r.vez == 0 and r.energia[0] == 0 and r.maos[1].size() == 2, "quem leva a pilha assim não perde a vez")
	r = _mesa_critical(3, [dois])
	r.jogar(dois)
	_conferir(r.maos[1].size() == 4 and r.vez == 2, "+2 sem efeito funciona como no UNO")
	for eu_compro in [false, true]:
		var quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
		r = _mesa_critical(3, [quatro])
		r.maos[2].append(Carta.new(VERDE, Carta.Tipo.BLOQUEIO))
		r.escudo[2] = 30
		r.jogar(quatro, VERDE, 2, eu_compro)
		_conferir(r.escudo[2] == 0 and r.pendente.is_empty(), "+4 quebra o escudo e ninguém responde")
		_conferir(r.maos[0].size() == (6 if eu_compro else 2) and r.maos[1].size() == (2 if eu_compro else 6), "+4 com efeito: compra quem foi escolhido")
		_conferir(r.vez == (1 if eu_compro else 2), "+4 com efeito: o próximo só perde a vez se comprar")


func _testar_escudo_quebrado() -> void:
	var coringa := Carta.new(4, Carta.Tipo.CORINGA)
	var bloqueio := Carta.new(VERDE, Carta.Tipo.BLOQUEIO)
	var inverter := Carta.new(VERDE, Carta.Tipo.INVERTER)
	var r := _mesa_critical(3, [coringa])
	r.escudo[1] = 25
	r.jogar(coringa, VERDE, 1)
	_conferir(r.escudo[1] == 0 and r.vida[1] == 40 and r.vez == 1, "o Coringa quebra todo o escudo")
	r = _mesa_critical(3, [coringa])
	r.escudo[1] = 25
	r.maos[1].append_array([bloqueio, inverter])
	r.jogar(coringa, VERDE, 1)
	_conferir(r.respostas() == [bloqueio], "só o Block responde ao Coringa")
	r.responder(bloqueio)
	_conferir(r.escudo[1] == 25 and r.vez == 1 and r.cor_ativa == bloqueio.cor and r.topo() == bloqueio, "o Block salva o escudo, e a cor dele vale no lugar da escolhida")


func _testar_respostas() -> void:
	var ataque := _num(VERMELHO, 7)
	var bloqueio := Carta.new(VERDE, Carta.Tipo.BLOQUEIO)
	var inverter := Carta.new(AMARELO, Carta.Tipo.INVERTER)
	var r := _mesa_critical(3, [ataque])
	r.maos[2].append(bloqueio)
	r.jogar(ataque, -1, 2)
	_conferir(r.pendente.respondendo == 2 and r.quem_age() == 2 and r.vida[2] == 40 and r.vez == 0, "o alvo pode responder fora da vez")
	_conferir(r.cartas_jogaveis().is_empty() and not r.comprar() and not r.passar(), "ninguém joga enquanto a resposta não vem")
	_conferir(not r.responder(inverter), "só responde com carta da mão")
	r.responder(bloqueio)
	_conferir(r.vida[2] == 40 and r.maos[2].size() == 2 and r.energia[2] == Numeros.CUSTO * 2 - Numeros.CUSTO_ACAO, "Block cancela, gasta a carta e a energia")
	_conferir(r.vez == 1 and r.cor_ativa == VERDE and r.topo() == bloqueio and r.sentido == 1, "Block como resposta não pula ninguém, e vira a carta do topo")
	r = _mesa_critical(3, [ataque])
	r.maos[2].append(bloqueio)
	r.jogar(ataque, -1, 2)
	r.nao_responder()
	_conferir(r.vida[2] < 40 and r.maos[2].size() == 3 and r.vez == 1, "pode preferir receber o efeito")
	r = _mesa_critical(3, [ataque])
	r.maos[2].append(bloqueio)
	r.energia[2] = Numeros.CUSTO_ACAO - 1
	r.jogar(ataque, -1, 2)
	_conferir(r.pendente.is_empty() and r.vida[2] < 40, "sem energia não há resposta")
	r = _mesa_critical(3, [ataque])
	r.maos[2].append(inverter)
	r.jogar(ataque, -1, 2)
	r.responder(inverter)
	_conferir(r.vida[2] == 40 and r.vida[0] < 40 and r.sentido == 1 and r.vez == 1 and r.cor_ativa == AMARELO and r.topo() == inverter, "Reverse devolve o dano sem mudar o sentido, e vira a carta do topo")
	# Quem atacou tem Block e Reverse, mas só o Block responde a um Reverse.
	r = _mesa_critical(3, [ataque, bloqueio, Carta.new(AZUL, Carta.Tipo.INVERTER)])
	r.maos[2].append_array([inverter, Carta.new(AZUL, Carta.Tipo.BLOQUEIO)])
	r.jogar(ataque, -1, 2)
	r.responder(inverter)
	_conferir(r.pendente.respondendo == 0 and r.respostas() == [bloqueio], "só o Block responde a um Reverse")
	var dados_do_reverse := _dados(r)
	r.responder(bloqueio)
	_conferir(r.pendente.is_empty() and r.vida == [40, 40, 40] and r.vez == 1 and dados_do_reverse.is_empty(), "Block no Reverse: ninguém leva o dano, e o dado não rola")
	_conferir(r.topo() == bloqueio and r.cor_ativa == VERDE, "a última resposta é a que fica no topo")
	var azul := Carta.new(AZUL, Carta.Tipo.BLOQUEIO)
	r = _mesa_critical(2, [ataque])
	r.maos[1].append(azul)
	r.jogar(ataque, -1, 1)
	var dados := _dados(r)
	r.responder(azul)
	_conferir(dados.size() == 1 and dados[0][2] == "energia" and dados[0][3] == 1, "um Block azul também carrega energia")
	r = _mesa_critical(2, [ataque])
	r.maos[1] = [bloqueio]
	r.jogar(ataque, -1, 1)
	r.responder(bloqueio)
	_conferir(r.vencedor == 1 and r.vida[1] == 40, "ficar sem cartas ao responder vence")


func _testar_eliminacao() -> void:
	var ataque := _num(VERMELHO, 7)
	var r := _mesa_critical(3, [ataque])
	var avisos := []
	r.destaque.connect(func(nome, jogador, _total): avisos.append([nome, jogador]))
	r.vida[1] = 1
	r.jogar(ataque, -1, 1)
	_conferir(not r.vivo(1) and r.vencedor < 0 and avisos == [["KO", 1]], "sem vida, o jogador é eliminado")
	_conferir(r.vez == 2 and r.maos[1].is_empty() and r.topo() == ataque, "a vez pula quem foi eliminado")
	_conferir(r.alvos(ataque) == [0], "quem foi eliminado não é mais alvo")
	var inverter := Carta.new(VERMELHO, Carta.Tipo.INVERTER)
	r.maos[2].append(inverter)
	r.jogar(inverter)
	_conferir(r.vez == 2, "com 2 vivos, o Inverter funciona como Bloqueio")
	r = _mesa_critical(2, [ataque])
	r.vida[1] = 1
	r.jogar(ataque, -1, 1)
	_conferir(r.vencedor == 0, "eliminar todos vence")
	r = _mesa_critical(3, [ataque])
	r.maos[2].append(Carta.new(VERDE, Carta.Tipo.INVERTER))
	r.vida[0] = 1
	r.jogar(ataque, -1, 2)
	r.responder(r.maos[2][-1])
	_conferir(not r.vivo(0) and r.vez == 1 and r.vencedor < 0, "quem ataca pode ser eliminado por um Reverse")
	r = _mesa_critical(2, [])
	r.maos[0] = [ataque]
	r.jogar(ataque, -1, 1)
	_conferir(r.vencedor == 0 and r.vida[1] == 40, "a última carta vence sem causar dano")


## Na primeira volta, os adversários não podem se juntar contra a mesma pessoa.
func _testar_alvos_do_computador() -> void:
	var seguidos := 0
	var feridos := {}
	for i in 60:
		var r := _mesa_critical(4, [])
		r.sorteio.seed = i
		for j in 4:
			r.maos[j] = [_num(VERMELHO, 1), _num(VERMELHO, 2), _num(VERMELHO, 3), _num(VERMELHO, 4)]
		var antes := -1
		for j in 4:
			Robo.jogar(r)
			seguidos += int(r.ultimo_ferido == antes)
			antes = r.ultimo_ferido
			feridos[antes] = true
	_conferir(seguidos == 0 and feridos.size() == 4, "o computador varia o alvo")


func _mesa_arena(jogadores: int, cartas: Array) -> Regras:
	var r := _mesa_critical(jogadores, cartas)
	r.modo = Regras.ARENA
	return r


func _testar_arena() -> void:
	var ataque := _num(VERMELHO, 7)
	var r := _mesa_arena(2, [])
	var avisos := []
	r.destaque.connect(func(nome, jogador, total): avisos.append([nome, jogador, total]))
	r.maos[0] = [ataque]
	r.jogar(ataque, -1, 1)
	_conferir(r.vencedor < 0 and r.maos[0].size() == 7 and avisos == [["+7", 0, 7]], "Arena: ficar sem cartas dá 7 novas e não vence")
	_conferir(r.vida[1] == 40 - 17 and r.vez == 1, "Arena: o efeito da última carta acontece")
	# +2: quem joga compra, sem pilha, e o próximo joga normalmente.
	var dois := Carta.new(VERMELHO, Carta.Tipo.MAIS_DOIS)
	r = _mesa_arena(3, [dois])
	r.maos[1].append(Carta.new(VERDE, Carta.Tipo.MAIS_DOIS))
	_conferir(not r.tem_efeito(dois), "Arena: o +2 não tem efeito especial")
	r.jogar(dois)
	_conferir(r.maos[0].size() == 4 and r.maos[1].size() == 3 and r.acumulado == 0 and r.vez == 1, "Arena: quem joga o +2 compra 2")
	var quatro := Carta.new(4, Carta.Tipo.MAIS_QUATRO)
	r = _mesa_arena(3, [quatro])
	r.escudo = [0, 9, 30]
	r.jogar(quatro, AZUL)
	_conferir(r.maos[0].size() == 6 and r.escudo == [0, 9, 30] and r.energia[0] == 40 and r.vez == 1 and r.cor_ativa == AZUL, "Arena: sem mana, o +4 só muda a cor e faz comprar 4")
	r = _mesa_arena(3, [quatro])
	r.escudo = [0, 9, 30]
	r.jogar(quatro, AZUL, 2)
	_conferir(r.maos[0].size() == 6 and r.maos[1].size() == 2 and r.escudo == [0, 9, 0] and r.energia[0] == 20 and r.vez == 1, "Arena: com mana, o +4 quebra o escudo escolhido, e quem joga compra")
	for carta in [dois, quatro]:
		r = _mesa_arena(2, [])
		r.maos[0] = [carta]
		r.jogar(carta, AZUL)
		_conferir(r.vencedor < 0 and r.maos[0].size() == (2 if carta == dois else 4), "Arena: a última carta de comprar dá só as cartas dela")
	# A resposta também pode ser a última carta.
	r = _mesa_arena(2, [ataque])
	var bloqueio := Carta.new(VERDE, Carta.Tipo.BLOQUEIO)
	r.maos[1] = [bloqueio]
	r.jogar(ataque, -1, 1)
	r.responder(bloqueio)
	_conferir(r.vencedor < 0 and r.maos[1].size() == 7 and r.vida[1] == 40 and r.vez == 1, "Arena: responder com a última carta dá 7 novas")
	# O combo também: a segunda sai da mão e ainda faz efeito.
	r = _mesa_arena(2, [])
	var par := [_num(VERMELHO, 3), _num(AMARELO, 3)]
	r.maos[0] = par.duplicate()
	r.energia[0] = 55
	r.jogar(par[0], -1, 1, false, par[1], 0)
	_conferir(r.vida[1] == 27 and r.escudo[0] == 13 and r.maos[0].size() == 7 and r.vencedor < 0, "Arena: o combo com as duas últimas cartas")
	_testar_menos()
	r = _mesa_arena(2, [ataque])
	r.vida[1] = 5
	r.jogar(ataque, -1, 1)
	_conferir(r.vencedor == 0, "Arena: eliminar todos vence")


## -2 e -4: o próximo perde cartas sorteadas, que vão para o descarte.
func _testar_menos() -> void:
	var cartas := Regras.criar_baralho(true)
	_conferir(cartas.size() == 120 and cartas.filter(func(c): return c.tipo == Carta.Tipo.MENOS_DOIS).size() == 8 and cartas.filter(func(c): return c.tipo == Carta.Tipo.MENOS_QUATRO).size() == 4, "o baralho da Arena tem 8 cartas -2 e 4 cartas -4")
	for modo in [Regras.CLASSICO, Regras.CRITICAL, Regras.ARENA, Regras.SOBREVIVENCIA]:
		var nova := Regras.new()
		nova.modo = modo
		nova.iniciar(2, 3)
		var total: int = nova.monte.size() + 1
		for mao in nova.maos:
			total += mao.size()
		_conferir(total == (120 if modo == Regras.ARENA else 108), "-2 e -4 só existem na Arena: " + modo)
	var dois := Carta.new(VERMELHO, Carta.Tipo.MENOS_DOIS)
	var quatro := Carta.new(4, Carta.Tipo.MENOS_QUATRO)
	var mao := [_num(AZUL, 1), _num(AZUL, 2), _num(AZUL, 3), _num(AZUL, 4), _num(AZUL, 5)]
	var r := _mesa_arena(3, [dois])
	r.maos[1] = mao.duplicate()
	var avisos := []
	r.destaque.connect(func(nome, jogador, quantas): avisos.append([nome, jogador, quantas]))
	_conferir(not r.tem_efeito(dois) and not r.tem_efeito(quatro), "-2 e -4 não usam mana")
	r.jogar(dois)
	_conferir(r.maos[1].size() == 3 and r.maos[2].size() == 2 and r.vez == 1 and avisos == [["-2", 1, 2]], "-2: só o próximo perde 2, e ele joga normalmente")
	_conferir(r.topo() == dois and mao.all(func(c): return r.maos[1].has(c) != r.descarte.has(c)), "-2: as cartas tiradas vão para o descarte, embaixo")
	r = _mesa_arena(3, [quatro])
	r.maos[1] = mao.duplicate()
	r.jogar(quatro, AZUL)
	_conferir(r.maos[1].size() == 1 and r.vez == 2 and r.cor_ativa == AZUL, "-4: o próximo perde 4 e a vez")
	r = _mesa_arena(3, [quatro])
	r.sentido = -1
	r.maos[2] = mao.duplicate()
	r.jogar(quatro, AZUL)
	_conferir(r.maos[2].size() == 1 and r.maos[1].size() == 2 and r.vez == 1, "-4: o próximo segue o sentido da mesa")
	# Com 3 cartas ou menos, o -4 leva todas: conta como ficar sem cartas.
	r = _mesa_arena(3, [quatro])
	r.maos[1] = mao.slice(0, 3)
	avisos.clear()
	r.destaque.connect(func(nome, jogador, quantas): avisos.append([nome, jogador, quantas]))
	r.jogar(quatro, AZUL)
	_conferir(r.maos[1].size() == 7 and r.vez == 2 and r.vencedor < 0 and avisos == [["-4", 1, 3], ["+7", 1, 7]], "-4 em uma mão de 3: acaba a mão, vêm 7 novas, e ele perde a vez")
	# A última carta de quem joga.
	r = _mesa_arena(2, [])
	r.maos[0] = [quatro]
	r.maos[1] = mao.duplicate()
	r.jogar(quatro, AZUL)
	_conferir(r.maos[0].size() == 7 and r.maos[1].size() == 1 and r.vez == 0, "-4 como última carta: 7 novas para quem joga, e o efeito acontece")


func _testar_partidas_arena() -> void:
	for jogadores in [2, 4, 8]:
		var terminou := 0
		var intactas := 0
		var jogadas := 0
		var partidas := 40 if jogadores < 8 else 15
		for i in partidas:
			var r := Regras.new()
			r.modo = Regras.ARENA
			r.iniciar(jogadores, i)
			var limite := 6000
			var intacta := true
			while r.vencedor < 0 and limite > 0:
				Robo.jogar(r)
				limite -= 1
				var total: int = r.monte.size() + r.descarte.size()
				for mao in r.maos:
					total += mao.size()
				intacta = intacta and total == 120 and r.acumulado == 0 and (r.vencedor >= 0 or r.vivo(r.vez))
			jogadas += 6000 - limite
			terminou += int(r.vencedor >= 0 and r.vivos() == [r.vencedor])
			intactas += int(intacta)
		print("Arena com %d: média de %d jogadas" % [jogadores, jogadas / partidas])
		_conferir(terminou == partidas, "Arena com %d: sempre sobra um só" % jogadores)
		_conferir(intactas == partidas, "Arena com %d: nenhuma carta some" % jogadores)


func _testar_partidas_critical() -> void:
	for caso in [[2, true], [3, true], [4, true], [3, false], [4, false]]:
		var jogadores: int = caso[0]
		var terminou := 0
		var intactas := 0
		var eliminou := 0
		var jogadas := 0
		var respostas := [0]
		var cedo := 0  # partidas em que alguém saiu antes de jogar duas vezes
		for i in 150:
			var r := Regras.new()
			r.modo = Regras.CRITICAL
			r.alvo_livre = caso[1]
			r.iniciar(jogadores, i)
			r.destaque.connect(func(nome, _j, total): respostas[0] += int(nome in ["BLOCK", "REVERSE"] and total == 1))
			var limite := 3000
			var intacta := true
			while r.vencedor < 0 and limite > 0:
				Robo.jogar(r)
				limite -= 1
				jogadas += 1
				if 3000 - limite == jogadores:
					cedo += int(r.vivos().size() < jogadores)
				var total: int = r.monte.size() + r.descarte.size()
				for mao in r.maos:
					total += mao.size()
				intacta = intacta and total == 108 and (r.vencedor >= 0 or r.vivo(r.vez))
				for j in jogadores:
					intacta = intacta and r.vida[j] >= 0 and r.vida[j] <= 40 and r.escudo[j] >= 0 and r.escudo[j] <= 40 and r.energia[j] >= 0 and r.energia[j] <= 60
			terminou += int(r.vencedor >= 0)
			intactas += int(intacta)
			eliminou += int(r.vencedor >= 0 and not r.maos[r.vencedor].is_empty())
		print("Critical com %d%s: %d%% por eliminação, média de %d jogadas e %.1f respostas; %d com eliminação na primeira volta" % [jogadores, "" if caso[1] else ", sem alvo livre", eliminou * 100 / 150, jogadas / 150, respostas[0] / 150.0, cedo])
		_conferir(terminou == 150, "Critical com %d: todas as partidas terminam" % jogadores)
		_conferir(intactas == 150, "Critical com %d: cartas e barras sempre certas" % jogadores)


## Três pessoas (0, 1 e 2) e o primeiro bot (3), com energia para tudo.
## Com só 1 bot, para a conta ser fácil. A partida de verdade começa com 1 por pessoa.
func _sobrevivencia(pessoas := 3) -> Regras:
	var r := Regras.new()
	r.modo = Regras.SOBREVIVENCIA
	r.iniciar(pessoas, 7)
	for sobra in r.maos.slice(pessoas + 1):
		r.descarte = sobra + r.descarte
	for lista in [r.maos, r.times, r.vida, r.vida_maxima, r.escudo, r.energia]:
		lista.resize(pessoas + 1)
	for j in r.maos.size():
		r.energia[j] = Numeros.ENERGIA_MAXIMA
	r.falta_rolar = false
	r.cor_ativa = Carta.Cor.VERMELHO
	r.dado_fixo = 5
	return r


func _dar(r: Regras, jogador: int, cartas: Array) -> void:
	r.descarte = r.maos[jogador] + r.descarte
	r.maos[jogador] = cartas


func _testar_times() -> void:
	var vermelha := Carta.new(Carta.Cor.VERMELHO, Carta.Tipo.NUMERO, 3)
	var verde := Carta.new(Carta.Cor.VERDE, Carta.Tipo.NUMERO, 3)
	var resto := Carta.new(Carta.Cor.AZUL, Carta.Tipo.NUMERO, 8)
	var r := _sobrevivencia()
	_conferir(r.times == [0, 0, 0, 1] and r.vida == [40, 40, 40, 15] and r.maos[3].size() == 7 and r.onda == 1, "começa com as pessoas e um bot fraco")
	_dar(r, 0, [vermelha, verde, resto, resto])
	_conferir(r.alvos(vermelha) == [3] and r.alvos(verde) == [0, 1, 2], "ataque só em bot, cura só em pessoa")
	_conferir(r.alvos(Carta.new(4, Carta.Tipo.CORINGA)) == [3], "o Coringa só quebra o escudo de um bot")
	_conferir(not r.jogar(vermelha, -1, 1), "não dá para atacar um amigo")
	r.alvo_livre = false
	_conferir(r.alvos(vermelha) == [3] and r.alvos(verde) == [0, 1], "sem alvo livre: o inimigo e o amigo mais próximos")
	r.alvo_livre = true
	r.vez = 3
	_conferir(r.alvos(vermelha) == [0, 1, 2] and r.alvos(verde) == [3], "o bot ataca pessoas e só cura a si mesmo")
	r.vida[3] = 0
	r.vez = 0
	_conferir(r.alvos(vermelha) == [] and not r.pode_ativar(vermelha), "sem inimigo, o ataque não pode ser ativado")
	# A Falha da cura vai para o bot com menos vida.
	r = _sobrevivencia(1)
	r._chegar_bot(20)
	r.vida = [30, 12, 6]
	_dar(r, 0, [verde, resto])
	r.cor_ativa = Carta.Cor.VERDE
	r.dado_fixo = Numeros.FALHA
	r.jogar(verde, -1, 0)
	_conferir(r.vida == [30, 12, 10], "a Falha da cura cura o bot com menos vida")
	r.dado_fixo = 20
	r._usar_dado(verde, "vida", 2, 2)
	_conferir(r.vida[2] == 20, "a vida do bot não passa da que ele trouxe")
	# O Block passa pelo amigo e tira a vez do bot.
	r = _sobrevivencia(2)
	var pulados := []
	r.destaque.connect(func(nome, j, _total): if nome == "SKIP": pulados.append(j))
	_dar(r, 0, [Carta.new(Carta.Cor.VERMELHO, Carta.Tipo.BLOQUEIO), resto, resto])
	_dar(r, 1, [vermelha, resto, resto])
	r.jogar(r.maos[0][0])
	_conferir(r.vez == 1 and pulados.is_empty(), "o Block não tira a vez de um amigo")
	r.jogar(vermelha)
	_conferir(r.vez == 0 and pulados == [2], "quem perde a vez é o próximo bot")


func _testar_ondas() -> void:
	var vermelha := Carta.new(Carta.Cor.VERMELHO, Carta.Tipo.NUMERO, 3)
	for pessoas in [1, 2, 3, 4]:
		var nova := Regras.new()
		nova.modo = Regras.SOBREVIVENCIA
		nova.iniciar(pessoas, 7)
		_conferir(nova.vivos_do_time(Regras.PESSOAS).size() == pessoas and nova.vivos_do_time(Regras.BOTS).size() == pessoas and nova.onda == 1, "com %d, começa 1 bot para cada pessoa" % pessoas)
	_conferir(range(1, 8).map(Ondas.vida_do_bot) == [15, 20, 25, 30, 35, 40, 40], "os bots vêm cada vez mais fortes")
	var r := _sobrevivencia(2)
	for i in 30:
		r._avancar(1)
	_conferir(r.onda == 1 and r.maos.size() == 3, "enquanto nenhum bot cai, ninguém chega")
	r.vida = [20, 39, 15]
	var dados := []
	r.rolou.connect(func(_d, _b, tipo, _j): dados.append(tipo))
	var mana_antes := r.energia.duplicate()
	r._causar_dano(2, 99)
	_conferir(r.energia == mana_antes, "os dados do prêmio não mexem na mana")
	_conferir(r.vencedor < 0 and r.quedas.size() == 1, "eliminar um bot não acaba a partida, e conta para a próxima onda")
	_conferir(dados == ["premio_vida", "premio_escudo"] and r.vida == [25, 40, 0] and r.escudo == [5, 5, 0], "um bot cai: os mesmos dois dados valem para todas as pessoas")
	r._avancar(1)  # o fim da jogada que o derrubou
	for i in 9:
		r._avancar(1)
	_conferir(r.onda == 1 and not r.vivo(2), "9 jogadas depois, ninguém chegou ainda")
	r._avancar(1)
	_conferir(r.onda == 2 and r.maos.size() == 3 and r.vida[2] == 20 and r.maos[2].size() == 7 and r.quedas.is_empty(), "10 jogadas depois, chega outro, mais forte, no mesmo lugar")
	_conferir(r.vida.slice(0, 2) == [25, 40], "a chegada de um bot não cura ninguém")
	# Cada bot que cai tem a própria espera.
	r._chegar_bot(15)
	r._causar_dano(2, 99)
	r._avancar(1)
	r._avancar(1)
	r._avancar(1)
	r._causar_dano(3, 99)
	var guardada := Regras.new()
	Visao.restaurar(Visao.salvar(r), guardada)
	_conferir(guardada.quedas == r.quedas and guardada.jogadas == r.jogadas, "a partida guardada volta com a espera dos bots")
	for i in 8:
		r._avancar(1)
	_conferir(r.onda == 3 and r.vivos_do_time(Regras.BOTS).size() == 1, "o primeiro que caiu é substituído antes")
	for i in 3:
		r._avancar(1)
	_conferir(r.onda == 4 and r.vivos_do_time(Regras.BOTS).size() == 2, "e o segundo, na hora dele")
	# Reviver.
	r = _sobrevivencia()
	r._causar_dano(1, 99)
	r._causar_dano(2, 99)
	_dar(r, 0, [vermelha])
	r.jogar(vermelha)
	var voltaram := [1, 2].filter(r.vivo)
	_conferir(r.maos[0].size() == 7 and voltaram.size() == 1, "zerar a mão dá 7 cartas e revive um amigo")
	_conferir(r.vida[voltaram[0]] == 20 and r.maos[voltaram[0]].size() == 7 and r.escudo[voltaram[0]] == 0, "ele volta com metade da vida e 7 cartas")
	var sorteados := {}
	for semente in 20:
		r.vida = [40, 0, 0, 15]
		r.sorteio.seed = semente
		r._reviver_amigo(0)
		sorteados[1 if r.vivo(1) else 2] = true
	_conferir(sorteados.size() == 2, "quem volta é sorteado")
	r.vida = [40, 0, 0, 15]
	r._reviver_amigo(3)
	_conferir(not r.vivo(1) and not r.vivo(2), "um bot não revive ninguém")
	# Um bot sem cartas chama outro.
	r = _sobrevivencia(2)
	r.onda = 2
	r.vez = 2
	_dar(r, 2, [vermelha])
	r.jogar(vermelha)
	_conferir(r.maos.size() == 4 and r.maos[2].size() == 7 and r.maos[3].size() == 7 and r.vida[3] == 20 and r.times[3] == Regras.BOTS, "o bot sem cartas compra 7 e chama outro na hora")
	_conferir(r.onda == 2 and r.quedas.is_empty() and r.vez == 3, "chamar não conta como onda, e o novo já está na roda")
	r = _sobrevivencia()
	r._causar_dano(1, 99)
	r._causar_dano(2, 99)
	# Sem limite de bots: quando as cartas acabam, entra outro baralho.
	var cheia := _sobrevivencia(4)
	for i in 20:
		cheia._chegar_bot(15)
	var ids := {}
	for lista in cheia.maos + [cheia.monte, cheia.descarte]:
		for carta in lista:
			ids[carta.id] = true
	_conferir(cheia.maos.size() == 25 and cheia.maos.all(func(mao): return mao.size() == 7), "25 na mesa, todos com 7 cartas")
	_conferir(cheia.baralhos == 2 and ids.size() == 216, "o segundo baralho não repete nenhuma carta guardada")
	# Vida máxima por lugar.
	r.vida_maxima[0] = 60
	_conferir(Barras.ler(r, 0)[0] == 40.0 / 60, "a barra segue a vida máxima de cada um")
	# Fim, e a partida guardada.
	var outra := Regras.new()
	Visao.restaurar(Visao.salvar(r), outra)
	_conferir(outra.times == r.times and outra.onda == r.onda and outra.vida_maxima == r.vida_maxima, "a partida guardada volta com times e ondas")
	var antiga := Visao.salvar(r)
	antiga.erase("times")
	Visao.restaurar(antiga, outra)
	_conferir(outra.vida == r.vida, "uma partida guardada sem os campos novos ainda abre")
	_conferir(Visao.tirar(r, 1, [], [], []).times == [0, 0, 1, 0], "cada pessoa vê os times a partir do próprio lugar")
	r._causar_dano(0, 99)
	_conferir(r.vencedor == 3, "sem pessoas vivas, os bots vencem")


func _testar_partidas_sobrevivencia() -> void:
	for pessoas in [1, 2, 3, 4]:
		var partidas := 20
		var terminou := 0
		var intactas := 0
		var ondas := []
		var total_jogadas := 0
		for i in partidas:
			var r := Regras.new()
			r.modo = Regras.SOBREVIVENCIA
			r.iniciar(pessoas, i)
			var limite := 1500
			var intacta := true
			while r.vencedor < 0 and limite > 0:
				Robo.jogar(r)
				limite -= 1
				var total: int = r.monte.size() + r.descarte.size()
				for mao in r.maos:
					total += mao.size()
				intacta = intacta and total == 108 * r.baralhos and (r.vencedor >= 0 or r.vivo(r.vez))
				for j in r.maos.size():
					intacta = intacta and r.vida[j] >= 0 and r.vida[j] <= r.vida_maxima[j]
			terminou += int(r.vencedor >= 0 and r.times[r.vencedor] == Regras.BOTS)
			intactas += int(intacta)
			ondas.append(r.onda)
			total_jogadas += r.jogadas
		ondas.sort()
		print("Sobrevivência com %d: %d de %d terminam; onda típica %d, maior %d, média de %d jogadas" % [pessoas, terminou, partidas, ondas[partidas / 2], ondas[-1], total_jogadas / partidas])
		_conferir(intactas == partidas, "Sobrevivência com %d: cartas, barras e lugares sempre certos" % pessoas)

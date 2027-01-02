extends Node
## Transforma o que aconteceu na partida em avisos grandes e dados, e diz quanto tempo tudo leva.
## Os desenhos e as animações ficam em efeitos.gd.

const Tela := preload("res://scripts/main.gd")
const Regras := preload("res://scripts/regras.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const CORES_DO_DADO := {"dano": 0, "energia": 1, "cheia": 1, "vida": 2, "escudo": 3}
const AVISOS_DA_VEZ := {"encheu": "SUCESSO_ENERGIA", "esvaziou": "FALHA_VEZ", "sem_roxa": "PERDEU_ROXA"}  # o 20 e o 1 do dado da vez
const SEM_AVISO := ["vez", "gasto", "ordem"]  # só mexem nas barras ou no dado pequeno, sem aviso grande
const PREMIOS := {"premio_vida": 2, "premio_escudo": 3}  # os dados de quando um bot cai, e a cor de cada um
const CHEGADAS := ["REVIVE", "CHAMOU", "ONDA"]  # alguém entrou na partida: aparece por último
const TIRAM := ["-2", "-4"]  # as cartas que tiram cartas do próximo
const EMBLEMAS_DO_DADO := {"dano": 0, "vida": 0, "energia": 1, "escudo": 3}  # os mesmos das barras

var tela: Tela
var eventos: Array = []  # avisos grandes que ainda vão aparecer
var quem_agiu := 0  # de quem era a vez antes desta cena: é quem ataca
var reacao_em := 0.0  # quando aparece o aviso de uma resposta; o que ela causou vem depois
var preparo := 0.0  # os cristais que pagam a carta voam até ela, e só depois ela sai
var chegada := 0.0  # segundos até a carta jogada chegar à mesa; os avisos vêm depois
var cena := 0.0  # segundos até tudo ser mostrado; a próxima jogada espera
var dado_rolou := false  # a janela final espera o resultado


func _init(dona: Tela) -> void:
	tela = dona


func limpar() -> void:
	eventos.clear()
	dado_rolou = false


## O aviso de uma jogada. Block e Reverse como resposta levam junto as duas cartas, quem atacou e para quem o efeito vai.
func anotar(nome: String, jogador: int, total: int) -> Array:
	if not nome in ["BLOCK", "REVERSE"] or total != 1:
		return [nome, jogador, total]
	var p := tela.regras.pendente
	# A resposta acabou de ir para o topo. O Reverse que um Block bloqueia está logo embaixo dela.
	var dados := {"resposta": tela.regras.topo(), "carta": p.carta, "autor": tela.regras.vez, "alvo": tela.regras.vez if nome == "REVERSE" else -1}
	if p.devolvido:
		dados.merge({"carta": tela.regras.descarte[-2], "autor": p.primeiro}, true)
	if tela.regras.maos[jogador].is_empty():
		dados.alvo = -1  # era a última carta: a partida acaba e o efeito não acontece
	return [nome, jogador, total, dados]


## Quantas cartas um -2 ou -4 acabou de tirar deste jogador.
func perdidas(jogador: int) -> int:
	for evento in eventos:
		if evento[0] in TIRAM and evento[1] == jogador:
			return evento[2]
	return 0


## Até a última delas chegar ao descarte. As cartas novas de quem ficou sem nenhuma vêm depois.
func tempo_das_perdidas(jogador: int) -> float:
	var total := perdidas(jogador)
	return 0.0 if total == 0 else 0.1 + (total - 1) * Ritmo.ENTRE_COMPRAS + Ritmo.COMPRAR


func mostrar_eventos() -> void:
	if tela.tutorial != null:
		tela.marcar_paradas()
	cena = maxf(cena, _tempo_da_ordem())
	if eventos.any(func(e): return not e[0] in SEM_AVISO):
		var lido := espera_dos_dados() + Ritmo.LER_DADO if espera_dos_dados() > 0 else chegada + Ritmo.ENTRAR + Ritmo.LER
		cena = maxf(cena, lido + Ritmo.SAIR)
	if espera_do_premio() > 0:
		cena = maxf(cena, espera_do_premio() + Ritmo.LER_DADO + Ritmo.SAIR)
	if eventos.any(func(e): return e[0] in CHEGADAS):
		cena = maxf(cena, espera_das_chegadas() + Ritmo.ENTRAR + Ritmo.LER + Ritmo.SAIR)
	if eventos.any(eh_reacao):
		cena = maxf(cena, reacao_em + Ritmo.REACAO)
		dado_rolou = true  # a janela final também espera
		tela.livre_em = maxi(tela.livre_em, Time.get_ticks_msec() + int(cena * 1000))  # a próxima jogada não apaga o aviso antes de todos lerem
	for evento in eventos:
		var nome: String = evento[0]
		var jogador: int = evento[1]
		var cor: Color = Desenho.CORES[tela.regras.cor_ativa]
		var detalhe := Idiomas.texto("SENTIDO_MUDOU")
		if nome == "gasto":
			continue  # quem mostra é a barra
		if nome == "vez":
			var com_roxa := tela.regras.roxa(jogador) > 0
			tela.efeitos.rolar_vez(evento[3], tela.lugar_do_saldo(jogador), com_roxa)
			if not com_roxa and evento[3] != Numeros.FALHA:
				tela.magias.iluminar(jogador, Desenho.MANA, Ritmo.ROLAR_VEZ, 0.5)  # mais fraco: acontece em toda vez
			continue
		if nome == "ordem":
			tela.efeitos.rolar_ordem(evento[3], tela.lugar_do_saldo(jogador), tela.placas.raio_do_dado(jogador))
			continue
		if CORES_DO_DADO.has(nome):
			_mostrar_dado(evento)
			continue
		if PREMIOS.has(nome):
			_mostrar_premio(nome, evento[3])
			continue
		if nome in CHEGADAS:
			_mostrar_chegada(nome, jogador, evento[2])
			continue
		if nome == "roxa":
			_mostrar_dado_roxo(evento)
			continue
		if AVISOS_DA_VEZ.has(nome):
			var encheu := nome == "encheu"
			if not encheu:
				_sacudir(jogador, 0.0)
			tela.efeitos.avisar(Idiomas.texto("DADO_SUCESSO" if encheu else "DADO_FALHA"), tela.frase(AVISOS_DA_VEZ[nome], jogador), Desenho.LATAO if encheu else Desenho.ESTANHO.darkened(0.25))
			continue
		if eh_reacao(evento):
			_mostrar_reacao(evento)
			continue
		var resposta: bool = nome in ["BLOCK", "REVERSE"] and evento[2] == 1
		match nome:
			"DRAW":
				detalhe = Idiomas.texto("NENHUMA_SERVE")
				cor = Desenho.LATAO
			"LAST CARD":
				detalhe = tela.frase("ULTIMA_CARTA", jogador)
				cor = Desenho.LUZ
				tela.efeitos.tremer(tela, chegada)
			"+2", "+4", "+7":
				detalhe = tela.frase("CARTAS_PARA", jogador, {"total": evento[2]})
				if nome == "+7":
					cor = Desenho.LATAO
			"-2", "-4":
				detalhe = tela.frase("PERDEU_CARTAS" if nome == "-2" else "PERDEU_CARTAS_E_VEZ", jogador, {"total": evento[2]})
			"BREAK":
				detalhe = tela.frase("ESCUDO_QUEBROU", jogador)
				cor = Desenho.CORES[3]
			"KO":
				detalhe = tela.frase("TOMBOU" if _pode_voltar(jogador) else "ELIMINADO", jogador)
				cor = Desenho.CORES[0]
				tela.efeitos.tremer(tela, espera_do_dado() + tempo_do_golpe(jogador))
			"BLOCK", "REVERSE" when resposta:
				detalhe = tela.frase("BLOQUEOU" if nome == "BLOCK" else "DEVOLVEU", jogador)
				cor = Desenho.LUZ
			"COMBO":
				detalhe = tela.frase("COMBO", jogador)
				cor = Desenho.ROXO.darkened(0.15)
			"ORDEM":
				detalhe = tela.frase("COMECA", jogador)
				cor = Desenho.LATAO
			"SKIP":
				detalhe = tela.frase("PERDEU_VEZ", jogador)
				cor = Desenho.ESTANHO
			"BLOCK", "REVERSE" when jogador >= 0:
				detalhe = tela.frase("PERDEU_VEZ", jogador)
		if nome == "REVERSE" and not resposta:
			tela.dado.create_tween().tween_property(tela.dado, "giro", 0.0, 0.6).from(-PI * tela.regras.sentido).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if jogador >= 0 and not nome in ["DRAW", "COMBO", "+7", "ORDEM"] and not resposta:
			_sacudir(jogador, espera_dos_dados() + tempo_do_golpe(jogador) if nome in ["KO", "SKIP"] else chegada)
		var titulo := "+%d" % evento[2] if nome in ["+2", "+7"] else _palavra(nome)  # em uma pilha, o total: +4, +6...
		tela.efeitos.avisar(titulo, detalhe, cor, 0, maxf(espera_dos_dados() + tempo_do_golpe(jogador), chegada) if nome in ["KO", "SKIP"] else chegada)
	eventos.clear()


## A palavra grande do aviso: "LAST CARD" é a chave AVISO_LAST_CARD. O "+4" e o "-4" são iguais em todos os idiomas.
func _palavra(nome: String) -> String:
	return nome if nome.begins_with("+") or nome in TIRAM else Idiomas.texto("AVISO_" + nome.replace(" ", "_"))


func eh_reacao(evento: Array) -> bool:
	return evento[0] in ["BLOCK", "REVERSE"] and evento[-1] is Dictionary


## Alguém respondeu a um efeito: mostra as duas cartas, quem respondeu a quem e o que aconteceu com o efeito.
func _mostrar_reacao(evento: Array) -> void:
	var dados: Dictionary = evento[-1]
	var chave := "REACAO" if dados.autor != tela.HUMANO else "REACAO_NO_SEU"
	var frase := tela.frase(chave, evento[1], {"resposta": dados.resposta.nome(), "carta": dados.carta.nome(), "autor": tela.regras.nomes[dados.autor]})
	var fim := Idiomas.texto("REACAO_CANCELOU") if dados.alvo < 0 else tela.frase("REACAO_VOLTA", dados.alvo)
	tela.efeitos.reagir(_palavra(evento[0]), frase, fim, dados.carta, dados.resposta, reacao_em)


func _sacudir(jogador: int, espera: float) -> void:
	var quadro := tela.placas.quadro_de(jogador)
	if jogador == tela.HUMANO:
		tela.efeitos.sacudir(tela.placa_voce, espera)
	elif quadro != null:
		tela.efeitos.sacudir(quadro, espera)


## Uma pessoa caiu na Sobrevivência, e ainda há um amigo de pé para trazê-la de volta.
func _pode_voltar(jogador: int) -> bool:
	return tela.regras.tem_ondas() and tela.regras.times[jogador] == Regras.PESSOAS and not tela.regras.vivos_do_time(Regras.PESSOAS).is_empty()


## Quanta mana este jogador acabou de gastar.
func gasto_de(jogador: int) -> int:
	return eventos.reduce(func(soma, e): return soma + e[2] if e[0] == "gasto" and e[1] == jogador else soma, 0)


## Uma Falha tirou a mana deste jogador: a da carta azul, a do dado da vez ou a da roxa.
func perdeu_mana(jogador: int) -> bool:
	return eventos.any(func(e): return e[1] == jogador and (e[0] in ["esvaziou", "sem_roxa"] or e[0] == "energia" and e[3] == Numeros.FALHA))


## Um dado grande está dando mana a este jogador.
func rola_mana(jogador: int) -> bool:
	return eventos.any(func(e): return e[0] in ["energia", "roxa"] and e[1] == jogador)


## Segundos até o dado mostrar o resultado, ou 0 quando nenhum está rolando. O resultado só aparece depois.
func espera_do_dado() -> float:
	var dados := eventos.filter(func(e): return CORES_DO_DADO.has(e[0]))
	if dados.is_empty():
		return 0.0
	var especial := dados.any(func(e): return e[0] != "cheia" and e[3] in [Numeros.SUCESSO, Numeros.FALHA])
	return chegada + Ritmo.ENTRAR + Ritmo.DADO + (Ritmo.VIRADA if especial else 0.0)


## O dado roxo rola depois do Sucesso da carta azul. Segundos até ele parar, ou 0.
func espera_da_roxa() -> float:
	for evento in eventos:
		if evento[0] == "roxa":
			return espera_do_dado() + Ritmo.ANTES_DA_ROXA + Ritmo.ENTRAR + Ritmo.DADO + (Ritmo.VIRADA if evento[3] == Numeros.FALHA else 0.0)
	return 0.0


## De onde vem o golpe que este jogador levou, ou -1. Na Falha não há golpe: quem jogou se machuca sozinho.
func atacante_de(alvo: int) -> int:
	if not eventos.any(func(e): return e[0] == "dano" and e[1] == alvo and e[3] != Numeros.FALHA):
		return -1
	if alvo != quem_agiu:
		return quem_agiu
	for evento in eventos:  # um Reverse devolveu o efeito: o golpe vem de quem respondeu
		if evento[0] == "REVERSE" and eh_reacao(evento):
			return evento[1]
	return -1


## O golpe leva um instante até acertar, e só então a vida desce.
func tempo_do_golpe(jogador: int) -> float:
	return Ritmo.GOLPE if atacante_de(jogador) >= 0 else 0.0


## Até o último dado parar.
func espera_dos_dados() -> float:
	return maxf(espera_do_dado(), espera_da_roxa())


## Segundos até os dados da ordem sumirem, ou 0.
func _tempo_da_ordem() -> float:
	return Ritmo.ROLAR_VEZ + 0.35 + Ritmo.LER_ORDEM + Ritmo.SAIR if eventos.any(func(e): return e[0] == "ordem") else 0.0


## Quando acabam os avisos da própria jogada: o dado, a carta que chegou e o que ela fez.
func _fim_da_jogada() -> float:
	if _tempo_da_ordem() > 0:
		return _tempo_da_ordem()
	if espera_dos_dados() > 0:
		return espera_dos_dados() + Ritmo.LER_DADO + Ritmo.SAIR
	var outros := eventos.any(func(e): return not e[0] in SEM_AVISO and not PREMIOS.has(e[0]) and not e[0] in CHEGADAS and not eh_reacao(e))
	return chegada + (Ritmo.ENTRAR + Ritmo.LER + Ritmo.SAIR if outros else 0.0)


## Segundos até os dois dados do prêmio pararem, ou 0. Eles rolam juntos, depois do dado que derrubou o bot.
func espera_do_premio() -> float:
	if not eventos.any(func(e): return PREMIOS.has(e[0])):
		return 0.0
	return _fim_da_jogada() + Ritmo.ENTRAR + Ritmo.DADO


## Segundos até aparecer o aviso de quem entrou na partida.
func espera_das_chegadas() -> float:
	return espera_do_premio() + Ritmo.LER_DADO + Ritmo.SAIR if espera_do_premio() > 0 else _fim_da_jogada()


## Um bot caiu: o dado verde e o amarelo valem para todas as pessoas de pé.
func _mostrar_premio(nome: String, d20: int) -> void:
	var cor: Color = Desenho.CORES[PREMIOS[nome]]
	var sozinho: bool = tela.regras.times.count(Regras.PESSOAS) - tela.regras.mesas.size() == 1 and not tela.sou_mesa()
	var de_vida := nome == "premio_vida"
	var texto := tela.frase("ROLOU_VIDA" if de_vida else "ROLOU_ESCUDO", tela.HUMANO, {"total": d20}) if sozinho else Idiomas.texto("PREMIO_VIDA" if de_vida else "PREMIO_ESCUDO", {"total": d20})
	dado_rolou = true
	tela.efeitos.avisar("+" + str(d20), texto, cor, d20, _fim_da_jogada(), cor, false, 1)
	for jogador in tela.regras.vivos_do_time(Regras.PESSOAS):
		tela.efeitos.contar("+" + str(d20), cor, 0 if de_vida else 3, tela.lugar_do_saldo(jogador), espera_do_premio() + (0.0 if de_vida else 0.7))


## Um amigo voltou, um bot chamou outro ou começou uma onda.
func _mostrar_chegada(nome: String, jogador: int, total: int) -> void:
	var espera := espera_das_chegadas()
	match nome:
		"REVIVE":
			tela.efeitos.avisar(_palavra(nome), tela.frase("REVIVEU", jogador), Desenho.CORES[2], 0, espera, Desenho.CORES[2], true, 2)
		"CHAMOU":
			tela.efeitos.avisar(_palavra(nome), tela.frase("CHAMOU", jogador), Desenho.CORES[0], 0, espera, Desenho.CORES[0], true, 2)
		"ONDA":
			tela.efeitos.avisar(_palavra(nome) + " " + str(total), Idiomas.texto("ONDA_PRIMEIRA" if total == 1 else "ONDA_NOVA"), Desenho.LATAO, 0, espera, Desenho.LATAO, true, 2)


func _mostrar_dado_roxo(evento: Array) -> void:
	var jogador: int = evento[1]
	var d20: int = evento[3]
	var veio := d20 != Numeros.FALHA
	var texto := "+" + str(d20) if veio else Idiomas.texto("DADO_FALHA")
	tela.efeitos.avisar(texto, tela.frase(Regras.chave_do_dado(d20, "roxa"), jogador, {"total": d20}), Desenho.ROXO.darkened(0.15), d20, espera_do_dado() + Ritmo.ANTES_DA_ROXA, Desenho.ROXO.darkened(0.15) if veio else Desenho.ESTANHO.darkened(0.25), not veio)
	if veio:
		tela.magias.iluminar(jogador, Desenho.ROXO, espera_da_roxa(), 1.5)
		tela.efeitos.contar("+" + str(d20), Desenho.ROXO, 1, tela.lugar_do_saldo(jogador), espera_da_roxa() + 0.1)


## O aviso com o D20: mostra a conta, ou Sucesso no 20 e Falha no 1.
func _mostrar_dado(evento: Array) -> void:
	var tipo: String = evento[0]
	var jogador: int = evento[1]
	var bonus: int = evento[2]
	var d20: int = evento[3]
	var total := d20 + bonus
	var espera := espera_do_dado()
	var cor: Color = Desenho.CORES[CORES_DO_DADO[tipo]]
	var texto := str(d20) + ("+" + str(bonus) if bonus > 0 else "")
	var saldo := ("-" if tipo == "dano" else "+") + str(total)
	var cor_do_aviso := cor
	dado_rolou = true
	if tipo == "cheia":
		tela.efeitos.avisar(texto, tela.frase("ROLOU_CHEIA", jogador), cor, d20, chegada, cor, false)
		return
	if d20 == Numeros.SUCESSO:
		texto = Idiomas.texto("DADO_SUCESSO")
		cor_do_aviso = Desenho.LATAO
	elif d20 == Numeros.FALHA:
		texto = Idiomas.texto("DADO_FALHA")
		cor_do_aviso = Desenho.ESTANHO.darkened(0.25)
		tela.efeitos.tremer(tela, espera)
	if d20 == Numeros.SUCESSO and tipo != "dano":
		saldo = "+"  # encheu a barra
	elif d20 == Numeros.FALHA and tipo in ["escudo", "energia"]:
		saldo = "-"  # perdeu tudo
	var acerta := espera + tempo_do_golpe(jogador)
	if saldo[0] == "-":
		_sacudir(jogador, acerta)
	match tipo:
		"dano" when atacante_de(jogador) >= 0:
			tela.magias.atacar(atacante_de(jogador), jogador, cor.lightened(0.1), espera)
		"vida":
			tela.magias.iluminar(jogador, cor.lightened(0.25), espera)
		"energia" when d20 != Numeros.FALHA:
			tela.magias.iluminar(jogador, Desenho.MANA, espera)
		"escudo" when d20 != Numeros.FALHA:
			tela.magias.proteger(jogador, Desenho.LUZ, espera)
	tela.efeitos.avisar(texto, tela.frase(Regras.chave_do_dado(d20, tipo), jogador, {"total": total}), cor, d20, chegada, cor_do_aviso)
	tela.efeitos.contar(saldo, cor, EMBLEMAS_DO_DADO[tipo], tela.lugar_do_saldo(jogador), acerta)


## Segundos até a pessoa terminar de ver as duas cartas de uma reação, ou 0.
func espera_da_reacao() -> float:
	return (reacao_em + Ritmo.REACAO) * tela.pausa / Ritmo.PAUSA if eventos.any(eh_reacao) else 0.0

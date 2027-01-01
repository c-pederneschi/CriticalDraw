extends Node
## Outra pessoa de mentira, para testar entre aparelhos: entra em uma sala, marca "Pronto" e joga sozinha.
## Uso: Godot --path . testes/companheiro.tscn -- codigo=AB23
## Com "voltar" no lugar do código, volta à partida de onde caiu. Sem nada, cria uma sala Critical e mostra
## o código. O servidor das salas precisa estar aberto.

const Main := preload("res://main.tscn")

var tela
var contada := -1
var espera := 0.0


func _ready() -> void:
	tela = Main.instantiate()
	tela.salas.rede.arquivo = "user://companheiro.cfg"
	add_child(tela)
	tela.salas.rede.entrou.connect(func(): print("ENTROU: sala %s, lugar %d" % [tela.salas.rede.codigo, tela.salas.rede.lugar]))
	tela.salas.rede.caiu.connect(func(motivo): print("CAIU: ", motivo))
	for opcao in OS.get_cmdline_user_args():
		if opcao == "voltar":
			tela.salas.voltar_para_a_partida()
			return
		if opcao.begins_with("codigo="):
			tela.salas.entrar_na_sala(opcao.trim_prefix("codigo="))
			return
	tela.salas.criar_sala(1, "critical", {})


func _process(tempo: float) -> void:
	espera -= tempo
	if espera > 0.0:
		return
	espera = 1.2
	var r = tela.regras
	if r == null:
		if tela.salas.rede.conectada and not tela.salas.rede.eu_pronto():
			tela.salas.rede.pronto(true)
	elif r.vencedor >= 0:
		if contada != tela.partida:
			contada = tela.partida
			print("FIM: venceu %s, cartas %s, vida %s" % [r.nomes[r.vencedor], r.maos.map(func(m): return m.size()), r.vida])
	elif tela.minha_resposta():
		tela.janelas.responder(r.respostas()[0])
	elif tela.minha_vez() and not tela.comprando:
		var opcoes: Array = r.cartas_jogaveis()
		if not opcoes.is_empty():
			var carta = opcoes.pick_random()
			var alvo: int = r.alvos(carta).pick_random() if r.pode_ativar(carta) and r.maos[0].size() > 1 else -1
			tela.agir(r.jogar.bind(carta, randi_range(0, 3), alvo, false))

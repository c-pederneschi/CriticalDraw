extends Control
## Tutorial interativo: uma partida curta contra a Bia, com cartas e dados já combinados.
## Aqui ficam o roteiro de cada modo, o balão com a lição e a seta. Quem mostra a partida é main.gd,
## e as regras são as mesmas de sempre (regras.gd). Os textos são as chaves TUTORIAL_ de idiomas/.
## Nas "paradas", a cena congela no meio (dado, barras e avisos) e uma faixa embaixo explica o que está na tela.
## Mudou um número do Critical? Rode testes/teste_tutorial.tscn: os dados daqui contam com os custos atuais.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const NUMERO := Carta.Tipo.NUMERO
# Cada parada é [depois de quantas cartas suas, evento, jogador (ou -1), quando, o que a seta mostra].
# "carta" é a carta que chega à mesa. No "meio", o dado ainda está rolando; no "fim", o resultado já apareceu.
# Os textos são TUTORIAL_CLASSICO_VER_1, _2..., nesta ordem. Um evento usa as paradas dele uma vez só.
const PARADAS := {
	"classico": [
		[1, "carta", -1, "fim", ""],
		[2, "DRAW", -1, "fim", "monte"],
		[3, "carta", -1, "fim", "cor"],
		[4, "+2", -1, "fim", "bia"],
		[5, "BLOCK", -1, "fim", ""],
	],
	"critical": [
		[0, "vez", 0, "fim", "voce"],
		[1, "energia", 0, "meio", ""],
		[1, "energia", 0, "fim", "voce"],
		[1, "vez", 1, "fim", "bia"],
		[2, "dano", 1, "meio", ""],
		[2, "dano", 1, "fim", "bia"],
		[3, "BLOCK", 0, "fim", "voce"],
		[4, "roxa", 0, "fim", "voce"],
		[4, "vez", 0, "fim", "voce"],
		[5, "dano", 1, "fim", "bia"],
		[6, "escudo", 0, "fim", "voce"],
	],
}
# Cada carta é [cor, tipo, número]. As suas estão na ordem das lições; a Bia também joga nesta ordem.
const ROTEIROS := {
	"classico": {
		"mesa": [0, NUMERO, 5],
		"suas": [[0, NUMERO, 2], [1, NUMERO, 8], [4, Carta.Tipo.CORINGA], [3, Carta.Tipo.MAIS_DOIS], [3, Carta.Tipo.BLOQUEIO], [3, NUMERO, 9]],
		"no_monte": 2,  # esta carta sua começa no monte: é a compra automática
		"cor": 3,  # a que o Coringa deve escolher
		"bia": [[0, NUMERO, 8], [1, NUMERO, 3], [3, Carta.Tipo.MAIS_DOIS], [2, NUMERO, 1], [2, NUMERO, 6]],
		"ataque": -1,
		"dados": [],
	},
	"critical": {
		"mesa": [1, NUMERO, 1],
		"suas": [[1, NUMERO, 4], [0, NUMERO, 7], [2, Carta.Tipo.BLOQUEIO], [1, NUMERO, 9], [0, NUMERO, 3], [3, NUMERO, 3], [3, NUMERO, 6]],
		"combo": 4,  # esta carta e a seguinte são jogadas juntas, em uma lição só
		"no_monte": -1,
		"cor": -1,
		"bia": [[0, NUMERO, 4], [0, NUMERO, 9], [0, NUMERO, 9], [3, NUMERO, 2], [1, NUMERO, 6]],
		"ataque": 1,  # com esta carta, a Bia usa o efeito em você
		# Na ordem: sua energia, sua azul, Bia, você, seu ataque, Bia, você, sua azul (Sucesso), a roxa, Bia,
		# você, o ataque do combo, o escudo do combo (Sucesso), Bia, você.
		"dados": [5, 11, 8, 6, 12, 10, 7, 20, 15, 9, 12, 10, 20, 7, 14],
	},
}

var modo := ""
var cor := -1
var suas: Array = []
var bia: Array = []
var ataque := -1
var balao := PanelContainer.new()
var botao := Button.new()  # "Próximo", só nas paradas
var explicando := false  # a cena está congelada
var faltam := 0  # paradas marcadas nesta cena que ainda não foram lidas
var vistas := []  # números das paradas que já foram marcadas
var _embaixo := false  # a faixa está presa embaixo, e não ao lado da mesa
var _de_lado := false  # a seta aponta do lado esquerdo do alvo
var _area := Rect2()  # nas paradas, o que a seta mostra
var _titulo := Label.new()
var _texto := Label.new()
var _alvo: Control = null  # a carta para onde a seta aponta
var _regras: Regras


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 2  # acima da carta levantada
	process_mode = PROCESS_MODE_ALWAYS  # o botão funciona com a cena congelada
	balao.mouse_filter = MOUSE_FILTER_IGNORE
	balao.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE, 14, Desenho.LUZ, 3, 16))
	add_child(balao)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 16)
	lados.mouse_filter = MOUSE_FILTER_IGNORE
	balao.add_child(lados)
	coluna.mouse_filter = MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	lados.add_child(coluna)
	botao.size_flags_vertical = SIZE_SHRINK_CENTER
	botao.visible = false
	lados.add_child(botao)
	_titulo.add_theme_font_size_override("font_size", 21)
	_titulo.add_theme_color_override("font_color", Desenho.LUZ)
	_texto.add_theme_font_size_override("font_size", 23)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for letreiro in [_titulo, _texto]:
		letreiro.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		coluna.add_child(letreiro)


## Troca as cartas sorteadas pelas do roteiro. A partida já precisa ter sido iniciada com 2 jogadores.
func preparar(regras: Regras, novo_modo: String) -> void:
	_regras = regras
	modo = novo_modo
	var roteiro: Dictionary = ROTEIROS[modo]
	cor = roteiro.cor
	ataque = roteiro.ataque
	var baralho := Regras.criar_baralho()
	var tirar := func(dados: Array) -> Carta:
		for carta in baralho:
			if carta.cor == dados[0] and carta.tipo == dados[1] and (dados.size() < 3 or carta.numero == dados[2]):
				baralho.erase(carta)
				return carta
		return null
	suas = roteiro.suas.map(tirar)
	bia = roteiro.bia.map(tirar)
	regras.descarte = [tirar.call(roteiro.mesa)]
	regras.cor_ativa = regras.topo().cor
	regras.maos = [suas.duplicate(), bia.duplicate()]
	regras.monte = baralho
	if roteiro.no_monte >= 0:
		regras.maos[0].erase(suas[roteiro.no_monte])
		regras.monte.append(suas[roteiro.no_monte])
	regras.dados_marcados = roteiro.dados.duplicate()


## Número da lição, a partir de 0. As cartas jogadas contam a história: não é preciso guardar mais nada.
func licao() -> int:
	return _jogadas(suas)


## Quantas cartas o combo do roteiro já juntou em uma lição só.
func _juntas() -> int:
	return 1 if licao() > ROTEIROS[modo].get("combo", 99) else 0


## A única carta que a lição deixa jogar.
func carta() -> Carta:
	return suas[mini(licao(), suas.size() - 1)]


func jogar_bia() -> void:
	var qual := _jogadas(bia)
	_regras.jogar(bia[qual], -1, 0 if qual == ataque else -1)


func _jogadas(cartas: Array) -> int:
	return cartas.filter(func(c): return _regras.descarte.has(c)).size()


func texto() -> String:
	return Idiomas.texto("TUTORIAL_%s_%d" % [modo.to_upper(), licao() + 1])


## Mostra a lição no espaço à esquerda da mesa e aponta para a carta.
func mostrar(lugar: Rect2, alvo: Control) -> void:
	visible = true
	_alvo = alvo
	_embaixo = false
	_de_lado = false
	_titulo.visible = true
	botao.visible = false
	_titulo.text = Idiomas.texto("TUTORIAL_LICAO", {"numero": licao() + 1 - _juntas(), "total": suas.size() - int(ROTEIROS[modo].has("combo"))})
	_texto.text = texto()
	z_index = 2
	_arrumar(lugar.size.x, lugar.size.x - 32)
	balao.position = lugar.position
	balao.create_tween().tween_property(balao, "modulate:a", 1.0, 0.3).from(0.0)


func _arrumar(largura: float, do_texto: float) -> void:
	balao.custom_minimum_size.x = largura
	# O texto precisa saber a largura antes de contar as linhas, senão o balão nasce alto demais.
	_texto.custom_minimum_size.x = do_texto
	_texto.size.x = do_texto
	balao.reset_size()
	balao.reset_size.call_deferred()


## Marca as paradas da cena que vai começar. "chegada" é quando a carta chega à mesa, e "resultado",
## quando o dado para. Devolve [segundos, número da parada, dados para o texto], em ordem.
func marcar(eventos: Array, chegada: float, resultado: float) -> Array:
	var marcadas := []
	var lista: Array = PARADAS[modo]
	var todos := eventos.duplicate()
	if chegada > 0:
		todos.append(["carta", -1, 0, 0])
	for evento in todos:
		for i in lista.size():
			var parada: Array = lista[i]
			if vistas.has(i) or parada[0] != licao() or parada[1] != evento[0] or (parada[2] >= 0 and parada[2] != evento[1]):
				continue
			var quando := chegada + Ritmo.ENTRAR + 0.3
			if evento[0] == "vez":
				quando = Ritmo.ROLAR_VEZ + 0.15
			elif parada[3] == "meio":
				quando = chegada + Ritmo.ENTRAR + Ritmo.DADO * 0.3
			elif resultado > 0:
				quando = resultado + Ritmo.BARRA + 0.1
			elif evento[-1] is Dictionary:
				quando = chegada + Ritmo.ENTRAR + 0.9  # a resposta já marcou a carta que atacou
			var dados := {}
			if evento.size() > 3 and evento[3] is int:
				dados = {"dado": evento[3], "carta": evento[2], "total": evento[2] + evento[3]}
			marcadas.append([quando, i, dados])
			vistas.append(i)
	marcadas.sort_custom(func(a, b): return a[0] < b[0])
	faltam = marcadas.size()
	return marcadas


func texto_da_parada(i: int, dados := {}) -> String:
	return Idiomas.texto("TUTORIAL_%s_VER_%d" % [modo.to_upper(), i + 1], dados)


## A faixa de baixo, por cima da mão: a mesa, o dado e as barras continuam à vista.
func explicar(i: int, dados: Dictionary, area: Rect2) -> void:
	visible = true
	explicando = true
	z_index = 4  # acima dos avisos
	_alvo = null
	_area = area
	_de_lado = area.position.y < 60  # não cabe em cima, e do lado fica longe do dado e dos avisos
	_abrir_faixa(texto_da_parada(i, dados), true)


## Em uma janela de escolha: diz o que fazer e aponta para a opção certa.
func orientar(frase: String, alvo: Control, de_lado := true) -> void:
	visible = true
	z_index = 6  # acima da janela
	_alvo = alvo
	_de_lado = de_lado
	_abrir_faixa(frase, false)


func texto_da_escolha() -> String:
	return Idiomas.texto("TUTORIAL_%s_ESCOLHA_%d" % [modo.to_upper(), licao() + 1])


func _abrir_faixa(frase: String, com_botao: bool) -> void:
	_embaixo = true
	_titulo.visible = false
	botao.visible = com_botao
	_texto.text = frase
	var largura := minf(860.0, size.x - 48)
	_arrumar(largura, largura - 32 - (16 + botao.custom_minimum_size.x if com_botao else 0.0))
	balao.position.x = (size.x - largura) / 2
	_prender_embaixo()
	balao.create_tween().tween_property(balao, "modulate:a", 1.0, 0.2).from(0.0)


## A altura só fica certa depois que o texto conta as linhas: por isso, confere a cada quadro.
func _prender_embaixo() -> void:
	balao.reset_size()
	balao.position.y = size.y - 24 - balao.size.y


func lida() -> void:
	explicando = false
	visible = false
	faltam -= 1
	_area = Rect2()


func _process(_tempo: float) -> void:
	if _embaixo:
		_prender_embaixo()
	if visible:
		queue_redraw()  # a carta sobe com o mouse, e a seta vai junto


func _draw() -> void:
	var area := _area
	if is_instance_valid(_alvo) and _alvo.is_inside_tree():
		area = _alvo.get_global_rect() if _embaixo else Rect2(_alvo.position, _alvo.size)
	elif area.size == Vector2.ZERO:
		return
	var altura := 7.0 * sin(Time.get_ticks_msec() / 220.0)
	var ponta := area.position + Vector2(area.size.x / 2, -10 + altura / 2)
	var angulo := 0.0
	if _de_lado:
		ponta = area.position + Vector2(-10 + altura / 2, area.size.y / 2)
		angulo = -PI / 2
	var seta := PackedVector2Array()
	for ponto in [Vector2.ZERO, Vector2(-22, -24), Vector2(-9, -24), Vector2(-9, -38), Vector2(9, -38), Vector2(9, -24), Vector2(22, -24)]:
		seta.append(ponta + ponto.rotated(angulo))
	draw_colored_polygon(seta, Desenho.LUZ)
	seta.append(ponta)
	draw_polyline(seta, Desenho.NOITE, 3)

extends Control
## Tutorial interativo: uma partida curta contra a Bia, com cartas e dados já combinados.
## Aqui ficam o roteiro de cada modo, o balão com a lição e a seta. Quem mostra a partida é main.gd,
## e as regras são as mesmas de sempre (regras.gd). Os textos são as chaves TUTORIAL_ de idiomas/.
## Mudou um número do Critical? Rode testes/teste_tutorial.tscn: os dados daqui contam com os custos atuais.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const NUMERO := Carta.Tipo.NUMERO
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
		"suas": [[1, NUMERO, 4], [0, NUMERO, 7], [2, Carta.Tipo.BLOQUEIO], [3, NUMERO, 9], [3, NUMERO, 6]],
		"no_monte": -1,
		"cor": -1,
		"bia": [[0, NUMERO, 4], [0, NUMERO, 9], [3, NUMERO, 2], [2, NUMERO, 3], [1, NUMERO, 6]],
		"ataque": 1,  # com esta carta, a Bia usa o efeito em você
		# Na ordem: sua energia, sua azul, Bia, você, seu ataque, Bia, você, seu escudo (Sucesso), Bia, você.
		"dados": [5, 11, 8, 6, 12, 10, 18, 20, 7, 14],
	},
}

var modo := ""
var cor := -1
var suas: Array = []
var bia: Array = []
var ataque := -1
var balao := PanelContainer.new()
var _titulo := Label.new()
var _texto := Label.new()
var _alvo: Control = null  # a carta para onde a seta aponta
var _regras: Regras


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 2  # acima da carta levantada
	balao.mouse_filter = MOUSE_FILTER_IGNORE
	balao.add_theme_stylebox_override("panel", Desenho.placa(Desenho.NOITE, 14, Desenho.LUZ, 3, 16))
	add_child(balao)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	balao.add_child(coluna)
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
	_titulo.text = Idiomas.texto("TUTORIAL_LICAO", {"numero": licao() + 1, "total": suas.size()})
	_texto.text = texto()
	balao.position = lugar.position
	balao.custom_minimum_size.x = lugar.size.x
	# O texto precisa saber a largura antes de contar as linhas, senão o balão nasce alto demais.
	_texto.custom_minimum_size.x = lugar.size.x - 32
	_texto.size.x = lugar.size.x - 32
	balao.reset_size()
	balao.reset_size.call_deferred()
	balao.create_tween().tween_property(balao, "modulate:a", 1.0, 0.3).from(0.0)


func _process(_tempo: float) -> void:
	if visible:
		queue_redraw()  # a carta sobe com o mouse, e a seta vai junto


func _draw() -> void:
	if not is_instance_valid(_alvo) or not _alvo.is_inside_tree():
		return
	var altura := 7.0 * sin(Time.get_ticks_msec() / 220.0)
	var ponta := _alvo.position + Vector2(_alvo.size.x / 2, -10 + altura / 2)
	var seta := PackedVector2Array([ponta, ponta + Vector2(-22, -24), ponta + Vector2(-9, -24), ponta + Vector2(-9, -38), ponta + Vector2(9, -38), ponta + Vector2(9, -24), ponta + Vector2(22, -24)])
	draw_colored_polygon(seta, Desenho.LUZ)
	seta.append(ponta)
	draw_polyline(seta, Desenho.NOITE, 3)

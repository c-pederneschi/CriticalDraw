extends Control
## Tutoriais interativos: um para cada assunto do jogo, com cartas e dados já combinados.
## Aqui ficam os roteiros, o balão com a lição e a seta. Quem mostra a partida é main.gd,
## e as regras são as mesmas de sempre (regras.gd). Os textos são as chaves TUTORIAL_ de idiomas/.
## Nas "paradas", a cena congela no meio (dado, barras e avisos) e uma faixa embaixo explica o que está na tela.
## Mudou um número do Critical? Rode testes/teste_tutorial.tscn: os dados daqui contam com os custos atuais.

const Carta := preload("res://scripts/carta.gd")
const Regras := preload("res://scripts/regras.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const NUMERO := Carta.Tipo.NUMERO
const COMPRA_2 := Carta.Tipo.MAIS_DOIS
const COMPRA_4 := Carta.Tipo.MAIS_QUATRO
const TIRA_2 := Carta.Tipo.MENOS_DOIS
const TIRA_4 := Carta.Tipo.MENOS_QUATRO
const CORINGA := Carta.Tipo.CORINGA
const BLOQUEIO := Carta.Tipo.BLOQUEIO
const INVERTER := Carta.Tipo.INVERTER
# Um roteiro para cada tutorial, na ordem da lista. Cada carta é [cor, tipo, número].
#   mesa: a carta que começa na mesa.   suas: as suas, na ordem das lições.   resto: outras da sua mão, que não são jogadas.
#   outros: as jogadas da Bia (e do Caio, com "jogadores": 3), na ordem.   efeitos: qual delas usa o efeito, e em quem.
#   guardadas: as que só chegam à mão da Bia na hora, para ela não responder com elas antes.
#   cores: a cor que cada Coringa deve escolher.   no_monte: a carta sua que o jogo compra.   comeca: quem joga primeiro.
#   capa: qual das suas aparece na lista do menu (a primeira, se não disser).
#   respostas: lições em que a carta responde a um ataque.   combo: esta carta e a seguinte são uma lição só.
#   pessoas: na Sobrevivência, quantos dos jogadores são do seu time.   quedas: em que jogada caiu um bot que ainda não teve substituto.
#   dados: todos os resultados do D20, na ordem em que rolam.   vida, escudo e energia: [você, Bia], e o Caio quando ele joga.
# Cada parada é [depois de quantas cartas suas, evento, jogador (ou -1), quando, o que a seta mostra].
# "carta" é a carta que chega à mesa. No "meio", o dado ainda está rolando; no "fim", o resultado já apareceu.
# Os textos são TUTORIAL_<NOME>_VER_1, _2..., nesta ordem. Um evento usa as paradas dele uma vez só.
const ROTEIROS := {
	"combinar": {
		"modo": Regras.CLASSICO,
		"mesa": [0, NUMERO, 5],
		"suas": [[0, NUMERO, 2], [1, NUMERO, 8], [1, NUMERO, 6]],
		"resto": [[3, NUMERO, 1], [2, NUMERO, 4]],
		"no_monte": 2,
		"outros": [[0, NUMERO, 8], [1, NUMERO, 3]],
		"paradas": [[1, "carta", -1, "fim", ""], [2, "DRAW", -1, "fim", "monte"], [3, "carta", -1, "fim", ""]],
	},
	"coringa": {
		"modo": Regras.CLASSICO,
		"mesa": [0, NUMERO, 5],
		"suas": [[4, CORINGA], [4, COMPRA_4], [2, NUMERO, 2]],
		"resto": [[3, NUMERO, 4], [2, NUMERO, 9]],
		"cores": {0: 3, 1: 2},
		"outros": [[3, NUMERO, 7]],
		"paradas": [[1, "carta", -1, "fim", "cor"], [2, "+4", 1, "fim", "bia"]],
	},
	"pilha": {
		"modo": Regras.CLASSICO,
		"mesa": [0, NUMERO, 3],
		"capa": 1,
		"suas": [[0, NUMERO, 6], [3, COMPRA_2], [3, NUMERO, 1], [3, NUMERO, 9]],
		"resto": [[2, NUMERO, 4], [1, NUMERO, 7]],
		"outros": [[0, COMPRA_2], [3, COMPRA_2], [3, NUMERO, 5]],
		"guardadas": [1],
		"paradas": [[1, "+2", 0, "fim", "voce"], [2, "+2", 1, "fim", "bia"], [3, "+2", 0, "fim", "voce"]],
	},
	"acao": {
		"modo": Regras.CLASSICO,
		"jogadores": 3,
		"mesa": [2, NUMERO, 4],
		"suas": [[2, BLOQUEIO], [2, INVERTER], [2, NUMERO, 3]],
		"resto": [[0, NUMERO, 2], [3, NUMERO, 6]],
		"outros": [[2, NUMERO, 7], [2, NUMERO, 1], [2, NUMERO, 9]],
		"paradas": [[1, "BLOCK", 1, "fim", "bia"], [2, "REVERSE", -1, "fim", "caio"]],
	},
	"vencer": {
		"modo": Regras.CLASSICO,
		"mesa": [3, NUMERO, 6],
		"suas": [[3, NUMERO, 3], [0, NUMERO, 8], [0, NUMERO, 5]],
		"outros": [[0, NUMERO, 3], [0, NUMERO, 1]],
		"paradas": [[2, "LAST CARD", 0, "fim", "voce"]],
	},
	"mana": {
		"modo": Regras.CRITICAL,
		"mesa": [1, NUMERO, 1],
		"suas": [[1, NUMERO, 4], [1, NUMERO, 4]],
		"resto": [[2, NUMERO, 7], [3, NUMERO, 2]],
		"outros": [[0, NUMERO, 4], [0, NUMERO, 4], [0, NUMERO, 8]],
		# Sua vez, sua azul, Bia, você, sua azul (Falha), Bia, Bia de novo, você (Sucesso).
		"dados": [5, 11, 8, 6, 1, 7, 9, 20],
		"paradas": [[0, "vez", 0, "fim", "voce"], [1, "energia", 0, "meio", ""], [1, "energia", 0, "fim", "voce"], [1, "vez", 1, "fim", "bia"],
			[2, "energia", 0, "fim", "voce"], [2, "SKIP", 0, "fim", ""], [2, "encheu", 0, "fim", "voce"]],
	},
	"ataque": {
		"modo": Regras.CRITICAL,
		"mesa": [0, NUMERO, 2],
		"suas": [[0, NUMERO, 7], [0, NUMERO, 7], [0, NUMERO, 5]],
		"resto": [[2, NUMERO, 1], [1, NUMERO, 8]],
		"escudo": [0, 15],
		"energia": [30, 10],
		"outros": [[3, NUMERO, 7], [0, NUMERO, 4]],
		"efeitos": {0: 1},
		# Você, ataque, Bia, escudo dela, você, ataque (Sucesso), Bia, você, ataque (Falha).
		"dados": [5, 12, 12, 10, 8, 20, 9, 18, 1],
		"paradas": [[1, "dano", 1, "meio", ""], [1, "dano", 1, "fim", "bia"], [1, "escudo", 1, "fim", "bia"], [2, "dano", 1, "fim", "bia"], [3, "dano", 0, "fim", "voce"]],
	},
	"cura": {
		"modo": Regras.CRITICAL,
		"mesa": [2, NUMERO, 1],
		"suas": [[2, NUMERO, 6], [3, NUMERO, 3]],
		"resto": [[1, NUMERO, 8], [0, NUMERO, 9]],
		"vida": [15, 40],
		"energia": [30, 10],
		"outros": [[2, NUMERO, 3], [0, NUMERO, 3]],
		"efeitos": {1: 0},
		# Você, cura, Bia, você, escudo, Bia, ataque dela, você.
		"dados": [6, 9, 8, 9, 11, 9, 7, 5],
		"paradas": [[1, "vida", 0, "fim", "voce"], [2, "escudo", 0, "fim", "voce"], [2, "dano", 0, "fim", "voce"]],
	},
	"resposta": {
		"modo": Regras.CRITICAL,
		"comeca": 1,
		"mesa": [0, NUMERO, 2],
		"suas": [[0, BLOQUEIO], [0, NUMERO, 4], [2, INVERTER]],  # a resposta muda a cor da mesa: os Bloqueios são vermelhos para os ataques continuarem servindo
		"respostas": [0, 2],
		"resto": [[1, NUMERO, 8], [3, NUMERO, 1]],
		"energia": [35, 30],
		"outros": [[0, NUMERO, 9], [0, BLOQUEIO], [0, NUMERO, 6]],
		"efeitos": {0: 0, 2: 0},
		# Bia, você, Bia, o ataque dela devolvido, você. O que o Bloqueio cancela não rola.
		"dados": [12, 8, 13, 11, 7],
		"paradas": [[1, "BLOCK", 0, "fim", "voce"], [2, "BLOCK", 1, "fim", "bia"], [3, "dano", 1, "fim", "bia"]],
	},
	"quebrar": {
		"modo": Regras.CRITICAL,
		"mesa": [0, NUMERO, 5],
		"suas": [[4, CORINGA], [4, COMPRA_4], [2, NUMERO, 2]],
		"resto": [[1, NUMERO, 8], [0, NUMERO, 1]],
		"escudo": [0, 18],
		"energia": [30, 20],
		"cores": {0: 3, 1: 2},
		"outros": [[3, NUMERO, 6]],
		"efeitos": {0: 1},
		# Você, Bia, escudo dela, você, você de novo.
		"dados": [6, 9, 10, 12, 7],
		"paradas": [[1, "BREAK", 1, "fim", "bia"], [1, "escudo", 1, "fim", "bia"], [2, "+4", 1, "fim", "bia"]],
	},
	"comprar": {
		"modo": Regras.CRITICAL,
		"comeca": 1,
		"mesa": [2, NUMERO, 3],
		"suas": [[0, COMPRA_2], [0, NUMERO, 8]],
		"resto": [[1, NUMERO, 5], [3, NUMERO, 1]],
		"energia": [22, 10],
		"outros": [[2, COMPRA_2]],
		"dados": [6, 6],  # Bia e você
		"paradas": [[0, "+2", 0, "fim", "voce"], [1, "+2", 0, "fim", "voce"]],
	},
	"roxa": {
		"modo": Regras.CRITICAL,
		"mesa": [0, NUMERO, 9],
		"suas": [[1, NUMERO, 9], [0, NUMERO, 5]],
		"resto": [[2, NUMERO, 2], [3, NUMERO, 8]],
		"energia": [20, 10],
		"outros": [[0, NUMERO, 9]],
		# Você, sua azul (Sucesso), a roxa, Bia, você, seu ataque.
		"dados": [7, 20, 15, 9, 12, 10],
		"paradas": [[1, "roxa", 0, "fim", "voce"], [1, "vez", 0, "fim", "voce"], [2, "dano", 1, "fim", "voce"]],
	},
	"combo": {
		"modo": Regras.CRITICAL,
		"mesa": [0, NUMERO, 8],
		"suas": [[0, NUMERO, 3], [3, NUMERO, 3]],
		"combo": 0,
		"resto": [[2, NUMERO, 1], [1, NUMERO, 6]],
		"energia": [55, 10],
		"outros": [],
		"dados": [12, 10, 20],  # você, o ataque e o escudo (Sucesso)
		"paradas": [[0, "vez", 0, "fim", "voce"], [1, "dano", 1, "fim", "bia"], [2, "escudo", 0, "fim", "voce"]],
	},
	"mao": {
		"modo": Regras.ARENA,
		"mesa": [0, NUMERO, 5],
		"suas": [[0, NUMERO, 4], [0, NUMERO, 8]],
		"no_monte": 1,  # chega com a mão nova
		"energia": [25, 10],
		"outros": [[0, NUMERO, 6]],
		"dados": [5, 10, 8, 6],  # você, o ataque, Bia e você
		"paradas": [[1, "+7", 0, "fim", "voce"], [1, "dano", 1, "fim", "bia"]],
	},
	"compras": {
		"modo": Regras.ARENA,
		"mesa": [0, NUMERO, 3],
		"capa": 1,
		"suas": [[0, COMPRA_2], [4, COMPRA_4]],
		"resto": [[1, NUMERO, 8], [3, NUMERO, 1]],
		"escudo": [0, 18],
		"energia": [20, 10],
		"cores": {1: 2},
		"outros": [[0, NUMERO, 6]],
		"dados": [5, 8, 7],  # você, Bia e você
		"paradas": [[1, "+2", 0, "fim", "voce"], [2, "BREAK", 1, "fim", "bia"]],
	},
	"tirar": {
		"modo": Regras.ARENA,
		"mesa": [0, NUMERO, 3],
		"suas": [[0, TIRA_2], [4, TIRA_4]],
		"resto": [[1, NUMERO, 8], [3, NUMERO, 1]],
		"energia": [10, 10],
		"cores": {1: 2},
		"outros": [[0, NUMERO, 6]],
		"guardadas": [0],  # senão o -2 poderia levar esta
		"dados": [5, 8, 7, 6],  # você, Bia, você e você de novo
		"paradas": [[1, "-2", 1, "fim", "bia"], [2, "-4", 1, "fim", "bia"]],
	},
	"eliminar": {
		"modo": Regras.ARENA,
		"jogadores": 3,
		"mesa": [0, NUMERO, 2],
		"suas": [[0, NUMERO, 7], [0, NUMERO, 6]],
		"resto": [[1, NUMERO, 8], [2, NUMERO, 1]],
		"vida": [40, 12, 14],
		"energia": [30, 10, 10],
		"outros": [[0, NUMERO, 4]],
		"dados": [5, 9, 8, 12, 11],  # você, o ataque na Bia, Caio, você e o ataque no Caio
		"paradas": [[1, "KO", 1, "fim", "bia"], [2, "KO", 2, "fim", "caio"]],
	},
	"ondas": {
		"modo": Regras.SOBREVIVENCIA,
		"pessoas": 1,
		"mesa": [0, NUMERO, 2],
		"suas": [[0, NUMERO, 7], [0, NUMERO, 4]],
		"resto": [[1, NUMERO, 8], [2, NUMERO, 1]],
		"vida": [20, 12],
		"energia": [25, 10],
		"quedas": [-9],  # outro bot já tinha caído: o substituto chega depois da segunda carta
		"outros": [],
		"dados": [5, 9, 12, 8, 6, 7],  # você, o ataque, os dois do prêmio, você e você
		"paradas": [[1, "KO", 1, "fim", "bia"], [1, "premio_vida", -1, "fim", "voce"], [1, "premio_escudo", -1, "fim", "voce"], [2, "ONDA", -1, "fim", "bia"]],
	},
	"reviver": {
		"modo": Regras.SOBREVIVENCIA,
		"jogadores": 3,
		"pessoas": 2,
		"mesa": [0, NUMERO, 5],
		"suas": [[0, NUMERO, 4], [0, NUMERO, 8]],
		"no_monte": 1,  # chega com a mão nova
		"vida": [30, 0, 15],
		"energia": [10, 0, 10],
		"outros": [[0, NUMERO, 6], [0, NUMERO, 3]],
		"dados": [5, 8, 9, 6, 9, 12, 8],  # você, Bia, Caio, você, o ataque e os dois do prêmio
		"paradas": [[1, "+7", 0, "fim", "voce"], [1, "REVIVE", 1, "fim", "bia"], [2, "premio_vida", -1, "fim", "bia"]],
	},
}
const CARTAS_DA_BIA := 4  # as que ela tem a mais, e não joga

var nome := ""
var roteiro := {}
var suas: Array = []
var outros: Array = []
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


## Os tutoriais de um modo, na ordem da lista.
static func do_modo(qual: String) -> Array:
	return ROTEIROS.keys().filter(func(n): return ROTEIROS[n].modo == qual)


## O tutorial seguinte do mesmo modo, ou "" depois do último.
func seguinte() -> String:
	var lista := do_modo(roteiro.modo)
	var lugar := lista.find(nome) + 1
	return lista[lugar] if lugar < lista.size() else ""


## Troca as cartas sorteadas pelas do roteiro. A partida já precisa ter sido iniciada.
func preparar(regras: Regras, qual: String) -> void:
	_regras = regras
	nome = qual
	roteiro = ROTEIROS[qual]
	var baralho := Regras.criar_baralho(regras.tira_cartas())
	var tirar := func(dados: Array) -> Carta:
		for carta in baralho:
			if carta.cor == dados[0] and carta.tipo == dados[1] and (dados.size() < 3 or carta.numero == dados[2]):
				baralho.erase(carta)
				return carta
		return null
	suas = roteiro.suas.map(tirar)
	outros = roteiro.outros.map(tirar)
	regras.descarte = [tirar.call(roteiro.mesa)]
	regras.cor_ativa = regras.topo().cor
	var minhas: Array = suas + roteiro.get("resto", []).map(tirar)
	# Quem comprar durante o tutorial só recebe números.
	var numeros := baralho.filter(func(c): return c.tipo == NUMERO)
	regras.monte = baralho.filter(func(c): return c.tipo != NUMERO) + numeros
	regras.maos = [minhas]
	for jogador in range(1, roteiro.get("jogadores", 2)):
		if roteiro.get("vida", []).size() > jogador and roteiro.vida[jogador] == 0:
			regras.maos.append([])  # começa fora da partida
			continue
		regras.maos.append(range(CARTAS_DA_BIA).map(func(_i): return regras.monte.pop_back()))
	for i in outros.size():
		if not roteiro.get("guardadas", []).has(i) and regras.maos.size() == 2:
			regras.maos[1].append(outros[i])
	if roteiro.has("no_monte"):
		minhas.erase(suas[roteiro.no_monte])
		regras.monte.append(suas[roteiro.no_monte])
	regras.vez = roteiro.get("comeca", 0)
	regras.quedas = roteiro.get("quedas", []).duplicate()
	for lista in [regras.times, regras.vida, regras.vida_maxima, regras.escudo, regras.energia]:
		if not lista.is_empty():
			lista.resize(regras.maos.size())  # os bots que chegaram além dos do roteiro
	for barra in ["vida", "escudo", "energia"]:
		if roteiro.has(barra):
			regras.set(barra, roteiro[barra].duplicate())
	regras.dados_marcados = roteiro.get("dados", []).duplicate()


## Número da lição, a partir de 0. As cartas jogadas contam a história: não é preciso guardar mais nada.
func licao() -> int:
	return _jogadas(suas)


## Todas as cartas do roteiro já foram para a mesa, e o que elas fazem já aconteceu.
func terminou() -> bool:
	return licao() == suas.size() and _jogadas(outros) == outros.size() and _regras.pendente.is_empty() and _regras.combo.is_empty() and not (_regras.vez == 0 and _regras.falta_rolar)


## Quantas cartas o combo do roteiro já juntou em uma lição só.
func _juntas() -> int:
	return 1 if licao() > roteiro.get("combo", 99) else 0


## A única carta que a lição deixa jogar.
func carta() -> Carta:
	return suas[mini(licao(), suas.size() - 1)]


## A cor que o Coringa desta lição deve escolher.
func cor() -> int:
	return roteiro.get("cores", {}).get(licao(), 0)


## A próxima jogada combinada, de quem estiver na vez.
func jogar_outro() -> void:
	var qual := _jogadas(outros)
	var carta_dele: Carta = outros[qual]
	if not _regras.pendente.is_empty():
		_regras.responder(carta_dele)
		return
	var mao: Array = _regras.maos[_regras.vez]
	if not mao.has(carta_dele):
		_regras.monte.push_front(mao.pop_back())
		mao.append(carta_dele)
	_regras.jogar(carta_dele, -1, roteiro.get("efeitos", {}).get(qual, -1))


func _jogadas(cartas: Array) -> int:
	return cartas.filter(func(c): return _regras.descarte.has(c)).size()


func texto() -> String:
	return Idiomas.texto("TUTORIAL_%s_%d" % [nome.to_upper(), licao() + 1])


## Mostra a lição no espaço à esquerda da mesa e aponta para a carta.
func mostrar(lugar: Rect2, alvo: Control) -> void:
	visible = true
	_alvo = alvo
	_embaixo = false
	_de_lado = false
	_titulo.visible = true
	botao.visible = false
	_titulo.text = Idiomas.texto("TUTORIAL_LICAO", {"numero": licao() + 1 - _juntas(), "total": suas.size() - int(roteiro.has("combo"))})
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
## quando o dado para. "premio" e "chegadas" são da Sobrevivência: os dados de quando um bot cai e quem entra na partida. Devolve [segundos, número da parada, dados para o texto], em ordem.
func marcar(eventos: Array, chegada: float, resultado: float, premio := 0.0, chegadas := 0.0) -> Array:
	var marcadas := []
	var lista: Array = roteiro.paradas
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
			elif evento[0] in ["premio_vida", "premio_escudo"]:
				quando = premio + Ritmo.BARRA + (0.1 if evento[0] == "premio_vida" else 0.9)  # um de cada vez
			elif evento[0] in ["REVIVE", "ONDA"]:
				quando = chegadas + Ritmo.ENTRAR + 0.6
			elif evento[0] == "+7":
				pass  # vem antes do dado da mesma carta
			elif parada[3] == "meio":
				quando = chegada + Ritmo.ENTRAR + Ritmo.DADO * 0.3
			elif resultado > 0:
				quando = resultado + Ritmo.BARRA + 0.1 + (Ritmo.VOO if evento[0] in ["energia", "roxa"] else 0.0)  # os cristais voam primeiro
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
	return Idiomas.texto("TUTORIAL_%s_VER_%d" % [nome.to_upper(), i + 1], dados)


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


## "passo" diz qual janela é, quando a lição tem mais de uma.
func texto_da_escolha(passo := "") -> String:
	return Idiomas.texto("TUTORIAL_%s_ESCOLHA_%d%s" % [nome.to_upper(), licao() + 1, passo])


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

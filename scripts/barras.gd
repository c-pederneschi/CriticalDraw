extends Control
## As barras do modo Critical. Em cima, a vida (vermelha) com o escudo (amarelo claro) por cima dela;
## embaixo, a energia (azul), em cristais, com a energia roxa no lugar dela, cristal por cristal. Os números não aparecem para os jogadores.

const Desenho := preload("res://scripts/desenho.gd")
const Numeros := preload("res://scripts/numeros.gd")
const EMBLEMAS := [0, 1]  # chama e lua, nas cores vermelha e azul
const Ritmo := preload("res://scripts/ritmo.gd")
const VAO := 4.0
const PARTE_DE_CIMA := 0.5  # da altura da barra, para o escudo: embaixo dele, a vida continua à vista

const CRISTAIS := Numeros.ENERGIA_MAXIMA / Numeros.CRISTAL
const VAO_CRISTAL := 2.0

var valores := [0.0, 0.0, 0.0, 0.0]  # vida, energia, escudo e energia roxa, de 0 a 1
var gasto := 0.0  # parte da energia que o efeito vai gastar, de 0 a 1
var altura_vida := 0.0
var altura_energia := 0.0
var de := [0.0, 0.0, 0.0, 0.0]  # de onde cada barra saiu
var brilho := 0.0  # acende a barra que está mudando
var movimento: Tween = null


func _init(altura := 33.0) -> void:
	altura_vida = roundf((altura - VAO) * 0.58)
	altura_energia = altura - VAO - altura_vida
	custom_minimum_size.y = altura
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func ler(regras, jogador: int) -> Array:
	return [
		float(regras.vida[jogador]) / regras.vida_maxima[jogador],
		minf(1.0, float(regras.energia[jogador]) / Numeros.ENERGIA_MAXIMA),
		float(regras.escudo[jogador]) / Numeros.ESCUDO_MAXIMO,
		float(regras.roxa(jogador)) / Numeros.ENERGIA_MAXIMA,
	]


## Com "antes", as barras andam do valor antigo até o novo. Cada coisa muda na hora em que acontece:
## a mana gasta desce primeiro, sem esperar o dado; depois vem o que o dado mudou; a roxa e o prêmio têm os próprios dados.
func mostrar(novos: Array, antes: Array = [], espera := 0.0, espera_da_roxa := 0.0, espera_do_premio := 0.0, quanto_gastou := 0, espera_do_gasto := 0.0) -> void:
	if movimento != null:
		movimento.kill()
	brilho = 0.0
	if antes.is_empty() or (antes == novos and quanto_gastou == 0):
		_escrever(1.0, novos, novos)
		return
	_escrever(0.0, antes, novos)
	movimento = create_tween()
	var agora := antes
	var livre := 0.0  # quando o passo anterior acaba
	if quanto_gastou > 0:
		agora = _pagar(antes, quanto_gastou)
		_andar(antes, agora, espera_do_gasto)
		livre = espera_do_gasto + Ritmo.BARRA * 1.8
	var pago := agora
	var vida_em := maxf(espera, espera_do_premio)
	var quando := [vida_em, espera, vida_em, maxf(espera, espera_da_roxa)]
	var tempos := quando.duplicate()
	tempos.sort()
	for tempo in tempos:
		var depois := range(4).map(func(k): return novos[k] if quando[k] <= tempo else pago[k])
		if range(4).all(func(k): return is_equal_approx(depois[k], agora[k])):
			continue
		_andar(agora, depois, tempo - livre)
		livre = maxf(tempo, livre) + Ritmo.BARRA * 1.8
		agora = depois


## As barras logo depois de gastar: a roxa é gasta primeiro, e a azul paga o resto.
func _pagar(antes: Array, quanto: int) -> Array:
	var sobra := maxf(antes[1] + antes[3] - float(quanto) / Numeros.ENERGIA_MAXIMA, 0.0)
	return [antes[0], minf(sobra, 1.0), antes[2], maxf(sobra - 1.0, 0.0)]


func _andar(antes: Array, novos: Array, espera: float) -> void:
	movimento.tween_interval(maxf(espera, 0.0))
	movimento.tween_callback(func(): de = antes.duplicate())
	movimento.tween_method(_escrever.bind(antes, novos), 0.0, 1.0, Ritmo.BARRA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	movimento.parallel().tween_property(self, "brilho", 0.0, Ritmo.BARRA * 1.8).from(1.0).set_ease(Tween.EASE_IN)
	movimento.parallel().tween_method(func(_t): queue_redraw(), 0.0, 1.0, Ritmo.BARRA * 1.8)


func _escrever(quanto: float, antes: Array, novos: Array) -> void:
	for i in 4:
		valores[i] = lerpf(antes[i], novos[i], quanto)
	queue_redraw()


func _draw() -> void:
	var inicio := altura_vida + 8
	var trilho := Rect2(inicio, 0, size.x - inicio, altura_vida)
	_desenhar_fundo(0, trilho)
	_encher(0, trilho, _cor(0))
	_encher(2, _de_cima(trilho), Desenho.CORES[3].lightened(0.45))
	trilho = Rect2(inicio, altura_vida + VAO, trilho.size.x, altura_energia)
	_emblema(1, trilho)
	_cristais(trilho, 0.0, 1.0, Desenho.PEDRA_CLARA)
	_encher_cristais(1, trilho, _cor(1))
	_encher_cristais(3, trilho, Desenho.ROXO)
	if gasto > 0:
		# A roxa é gasta primeiro, e a azul paga o resto.
		var da_roxa := minf(gasto, valores[3])
		_cristais(trilho, valores[3] - da_roxa, valores[3], Desenho.OSSO)
		_cristais(trilho, maxf(valores[1] - gasto + da_roxa, 0.0), valores[1], Desenho.OSSO)


## A metade de cima de uma barra.
func _de_cima(trilho: Rect2) -> Rect2:
	return Rect2(trilho.position, Vector2(trilho.size.x, roundf(trilho.size.y * PARTE_DE_CIMA)))


func _cor(qual: int) -> Color:
	return Desenho.CORES[EMBLEMAS[qual]].lightened(0.12)


func _desenhar_fundo(qual: int, trilho: Rect2) -> void:
	_emblema(qual, trilho)
	draw_rect(trilho, Desenho.PEDRA_CLARA)


func _emblema(qual: int, trilho: Rect2) -> void:
	Desenho.emblema(self, EMBLEMAS[qual], Vector2(altura_vida / 2, trilho.get_center().y), trilho.size.y / 2 + 1, _cor(qual).lightened(0.2))


## A energia enche um cristal de cada vez. O que ainda não está completo fica mais escuro, para contar os prontos de relance.
func _encher_cristais(qual: int, trilho: Rect2, cor: Color) -> void:
	var cheio: float = valores[qual]
	var prontos := floorf(cheio * CRISTAIS + 0.001) / CRISTAIS
	_cristais(trilho, 0.0, prontos, cor)
	if cheio > prontos + 0.001:
		_cristais(trilho, prontos, maxf(cheio, prontos + 0.25 / CRISTAIS), cor.darkened(0.25))  # um resto pequeno ainda aparece
	var mudou := absf(cheio - de[qual])
	if brilho > 0 and mudou > 0.09:
		_cristais(trilho, minf(cheio, de[qual]), maxf(cheio, de[qual]), Color(Desenho.OSSO, brilho * 0.8))


## Pinta a fileira de cristais de um ponto a outro, de 0 a 1.
func _cristais(trilho: Rect2, inicio: float, fim: float, cor: Color) -> void:
	var passo := (trilho.size.x + VAO_CRISTAL) / CRISTAIS
	for i in CRISTAIS:
		var x0 := clampf(inicio * CRISTAIS - i, 0.0, 1.0)
		var x1 := clampf(fim * CRISTAIS - i, 0.0, 1.0)
		if x1 - x0 > 0.03:
			var lugar := Rect2(trilho.position.x + passo * i, trilho.position.y, passo - VAO_CRISTAL, trilho.size.y)
			draw_colored_polygon(pedaco(lugar, x0, x1), cor)


## O pedaço de um cristal, que tem uma ponta de cada lado, entre duas partes da largura dele.
static func pedaco(lugar: Rect2, x0: float, x1: float) -> PackedVector2Array:
	var ponta := minf(lugar.size.y / 2, lugar.size.x * 0.3)
	var meio := lugar.get_center().y
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	var lados := [x0 * lugar.size.x, x1 * lugar.size.x]
	for canto in [ponta, lugar.size.x - ponta]:
		if canto > lados[0] + 0.01 and canto < lados[-1] - 0.01:
			lados.insert(lados.size() - 1, canto)
	for x in lados:
		var alto := lugar.size.y / 2 * clampf(minf(x, lugar.size.x - x) / ponta, 0.0, 1.0)
		cima.append(Vector2(lugar.position.x + x, meio - alto))
		if alto > 0.01:  # na ponta, o lado de cima e o de baixo são o mesmo ponto
			baixo.append(Vector2(lugar.position.x + x, meio + alto))
	baixo.reverse()
	return cima + baixo


## Devolve a largura cheia.
func _encher(qual: int, trilho: Rect2, cor: Color) -> float:
	# Um resto pequeno ainda aparece, para ninguém parecer sem vida antes da hora.
	var cheio: float = maxf(valores[qual] * trilho.size.x, 3.0) if valores[qual] > 0 else 0.0
	draw_rect(Rect2(trilho.position, Vector2(cheio, trilho.size.y)), cor)
	# O pedaço que entrou ou saiu fica claro por um instante. O pouco de energia de cada vez não conta.
	var mudou := absf(valores[qual] - de[qual])
	if brilho > 0 and mudou > 0.09:
		var x := trilho.position.x + minf(valores[qual], de[qual]) * trilho.size.x
		draw_rect(Rect2(x, trilho.position.y, mudou * trilho.size.x, trilho.size.y), Color(Desenho.OSSO, brilho * 0.8))
		draw_rect(trilho.grow(1.5), Color(Desenho.OSSO, brilho), false, 2.0)
	return cheio

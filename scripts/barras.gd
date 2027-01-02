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
const VAO_CRISTAL := 5.0  # cabe o brilho dos completos, sem um encostar no outro

var valores := [0.0, 0.0, 0.0, 0.0]  # vida, energia, escudo e energia roxa, de 0 a 1
var gasto := 0.0  # parte da energia que o efeito vai gastar, de 0 a 1
var deslize := [0.0, 0.0]  # quantos cristais a azul e a roxa ainda têm que andar para trás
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


## Quantos cristais voam para pagar este gasto.
static func cristais_do_gasto(quanto: int) -> int:
	return ceili(float(quanto) / Numeros.CRISTAL)


## Com "antes", as barras andam do valor antigo até o novo. Cada coisa muda na hora em que acontece:
## a energia gasta sai primeiro, sem esperar o dado; depois vem o que o dado mudou; a roxa e o prêmio têm os próprios dados.
## "quando" tem os segundos de "dado", "roxa" e "premio", o "gasto" se os cristais "voam" ao ganhar energia e se eles
## "estouram" ao perder. Devolve o que a tela desenha por cima: {faz, lugar, roxo, espera}; "faz" é "sai", "chega" ou "estoura".
func mostrar(novos: Array, antes: Array = [], quando := {}) -> Array:
	if movimento != null:
		movimento.kill()
	brilho = 0.0
	deslize = [0.0, 0.0]
	var quanto_gastou: int = quando.get("gasto", 0)
	if antes.is_empty() or (antes == novos and quanto_gastou == 0):
		_escrever(1.0, novos, novos)
		return []
	movimento = create_tween()
	var voos := []
	var agora := antes
	var livre := 0.0  # quando o passo anterior acaba
	if quanto_gastou > 0:
		agora = _pagar(antes, quanto_gastou)
		var total := cristais_do_gasto(quanto_gastou)
		var roxos := ceili((antes[3] - agora[3]) * CRISTAIS - 0.001)
		for k in total:
			voos.append({"faz": "sai", "lugar": mini(k, CRISTAIS - 1), "roxo": k < roxos, "espera": k * Ritmo.ENTRE_CRISTAIS})
		# Os do começo saem, e os outros andam para trás até ocupar o lugar deles.
		livre = Ritmo.voo(total)
		movimento.tween_method(_deslizar.bind([(antes[1] - agora[1]) * CRISTAIS, (antes[3] - agora[3]) * CRISTAIS]), 1.0, 0.0, livre).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_deslizar(1.0, [(antes[1] - agora[1]) * CRISTAIS, (antes[3] - agora[3]) * CRISTAIS])
	de = agora.duplicate()
	_escrever(0.0, agora, novos)
	var pago := agora
	var do_dado: float = quando.get("dado", 0.0)
	var vida_em := maxf(do_dado, quando.get("premio", 0.0))
	var horas := [vida_em, do_dado, vida_em, maxf(do_dado, quando.get("roxa", 0.0))]
	var tempos := horas.duplicate()
	tempos.sort()
	for tempo in tempos:
		var depois := range(4).map(func(k): return novos[k] if horas[k] <= tempo else pago[k])
		if range(4).all(func(k): return is_equal_approx(depois[k], agora[k])):
			continue
		var chegam := _que_chegam(agora, depois, tempo) if quando.get("voam", false) else []
		voos.append_array(chegam)
		var comeca: float = tempo
		var dura := Ritmo.BARRA
		if not chegam.is_empty():  # a barra enche à medida que eles pousam
			comeca += Ritmo.VOO
			dura = 0.2 + chegam.size() * Ritmo.ENTRE_CRISTAIS
		var estouram := _que_estouram(agora, depois, tempo) if quando.get("estouram", false) else []
		if not estouram.is_empty():
			voos.append_array(estouram)
			dura = estouram.size() * Ritmo.ENTRE_ESTOUROS
		_andar(agora, depois, comeca - livre, dura)
		livre = maxf(comeca, livre) + dura * 1.8
		agora = depois
	return voos


## Cada cristal que se completa vem voando. O que sobra, sem completar um, só enche a barra.
func _que_chegam(antes: Array, depois: Array, tempo: float) -> Array:
	var voos := []
	for qual in [1, 3]:
		for lugar in range(_completos(antes[qual]), _completos(depois[qual])):
			voos.append({"faz": "chega", "lugar": lugar, "roxo": qual == 3, "espera": tempo + voos.size() * Ritmo.ENTRE_CRISTAIS})
	return voos


## Uma Falha: todo cristal com energia estoura, do último para o primeiro.
func _que_estouram(antes: Array, depois: Array, tempo: float) -> Array:
	var roxos := ceili(antes[3] * CRISTAIS - 0.001) if depois[3] < antes[3] else 0
	var azuis := ceili(antes[1] * CRISTAIS - 0.001) if depois[1] < antes[1] else 0
	var estouros := []
	for lugar in range(maxi(roxos, azuis) - 1, -1, -1):
		estouros.append({"faz": "estoura", "lugar": lugar, "roxo": lugar < roxos, "espera": tempo + estouros.size() * Ritmo.ENTRE_ESTOUROS})
	return estouros


static func _completos(valor: float) -> int:
	return floori(valor * CRISTAIS + 0.001)


func _deslizar(quanto: float, de_onde: Array) -> void:
	deslize = [de_onde[0] * quanto, de_onde[1] * quanto]
	queue_redraw()


## As barras logo depois de gastar: a roxa é gasta primeiro, e a azul paga o resto.
func _pagar(antes: Array, quanto: int) -> Array:
	var sobra := maxf(antes[1] + antes[3] - float(quanto) / Numeros.ENERGIA_MAXIMA, 0.0)
	return [antes[0], minf(sobra, 1.0), antes[2], maxf(sobra - 1.0, 0.0)]


func _andar(antes: Array, novos: Array, espera: float, dura: float) -> void:
	movimento.tween_interval(maxf(espera, 0.0))
	movimento.tween_callback(func(): de = antes.duplicate())
	movimento.tween_method(_escrever.bind(antes, novos), 0.0, 1.0, dura).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	movimento.parallel().tween_property(self, "brilho", 0.0, dura * 1.8).from(1.0).set_ease(Tween.EASE_IN)
	movimento.parallel().tween_method(func(_t): queue_redraw(), 0.0, 1.0, dura * 1.8)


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
	trilho = _trilho_da_energia()
	_emblema(1, trilho)
	_cristais(trilho, 0.0, 1.0, Desenho.PEDRA_CLARA)
	_acender(1, trilho, _cor(1))
	_acender(3, trilho, Desenho.ROXO)
	_encher_cristais(1, trilho, _cor(1))
	_encher_cristais(3, trilho, Desenho.ROXO)
	if gasto > 0:
		_cristais(trilho, 0.0, minf(gasto, 1.0), Desenho.OSSO)  # saem do começo da fileira, a roxa antes da azul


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
	trilho.position.x += deslize[qual / 2] * _passo(trilho)
	var cheio: float = valores[qual]
	var prontos := float(_completos(cheio)) / CRISTAIS
	_cristais(trilho, 0.0, prontos, cor)
	if cheio > prontos + 0.001:
		_cristais(trilho, prontos, maxf(cheio, prontos + 0.25 / CRISTAIS), cor.darkened(0.25))  # um resto pequeno ainda aparece
	var mudou := absf(cheio - de[qual])
	if brilho > 0 and mudou > 0.09:
		_cristais(trilho, minf(cheio, de[qual]), maxf(cheio, de[qual]), Color(Desenho.OSSO, brilho * 0.8))


## Um brilho pequeno em volta dos cristais completos. É um desenho comum e parado, e por isso aparece em qualquer placa de vídeo.
func _acender(qual: int, trilho: Rect2, cor: Color) -> void:
	trilho.position.x += deslize[qual / 2] * _passo(trilho)
	var primeiro := _completos(valores[3]) if qual == 1 else 0  # os roxos cobrem os azuis
	for i in range(primeiro, _completos(valores[qual])):
		acender(self, _lugar(trilho, i), cor)


static func acender(tela: CanvasItem, lugar: Rect2, cor: Color) -> void:
	for volta in [[3.0, 0.22], [1.5, 0.6]]:
		tela.draw_colored_polygon(pedaco(lugar.grow(volta[0]), 0.0, 1.0), Color(cor.lightened(0.5), volta[1]))


func _trilho_da_energia() -> Rect2:
	var inicio := altura_vida + 8
	return Rect2(inicio, altura_vida + VAO, size.x - inicio, altura_energia)


func _passo(trilho: Rect2) -> float:
	return (trilho.size.x + VAO_CRISTAL) / CRISTAIS


func _lugar(trilho: Rect2, i: int) -> Rect2:
	return Rect2(trilho.position.x + _passo(trilho) * i, trilho.position.y, _passo(trilho) - VAO_CRISTAL, trilho.size.y)


## Onde está um cristal da fileira, para outro voar de lá ou até lá.
func lugar_do_cristal(i: int) -> Rect2:
	return get_global_transform() * _lugar(_trilho_da_energia(), i)


## Pinta a fileira de cristais de um ponto a outro, de 0 a 1.
func _cristais(trilho: Rect2, inicio: float, fim: float, cor: Color) -> void:
	for i in CRISTAIS:
		var x0 := clampf(inicio * CRISTAIS - i, 0.0, 1.0)
		var x1 := clampf(fim * CRISTAIS - i, 0.0, 1.0)
		if x1 - x0 > 0.03:
			draw_colored_polygon(pedaco(_lugar(trilho, i), x0, x1), cor)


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

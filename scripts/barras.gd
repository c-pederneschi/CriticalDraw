extends Control
## As barras do modo Critical. Em cima, a vida (vermelha) com o escudo (amarelo claro) por cima dela;
## embaixo, a energia (azul). Os números não aparecem para os jogadores.

const Desenho := preload("res://scripts/desenho.gd")
const Numeros := preload("res://scripts/numeros.gd")
const EMBLEMAS := [0, 1]  # chama e lua, nas cores vermelha e azul
const Ritmo := preload("res://scripts/ritmo.gd")
const VAO := 4.0
const PARTE_DO_ESCUDO := 0.5  # da altura da barra da vida: embaixo dele, a vida continua à vista

var valores := [0.0, 0.0, 0.0]  # vida, energia e escudo, de 0 a 1
var gasto := 0.0  # parte da energia que o efeito vai gastar, de 0 a 1
var altura_vida := 0.0
var altura_energia := 0.0
var de := [0.0, 0.0, 0.0]  # de onde cada barra saiu
var brilho := 0.0  # acende a barra que está mudando
var movimento: Tween = null


func _init(altura := 33.0) -> void:
	altura_vida = roundf((altura - VAO) * 0.58)
	altura_energia = altura - VAO - altura_vida
	custom_minimum_size.y = altura
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func ler(regras, jogador: int) -> Array:
	return [
		float(regras.vida[jogador]) / Numeros.VIDA,
		float(regras.energia[jogador]) / Numeros.ENERGIA_MAXIMA,
		float(regras.escudo[jogador]) / Numeros.ESCUDO_MAXIMO,
	]


## Com "antes", as barras andam do valor antigo até o novo, depois da espera.
func mostrar(novos: Array, antes: Array = [], espera := 0.0) -> void:
	if movimento != null:
		movimento.kill()
	brilho = 0.0
	if antes.is_empty() or antes == novos:
		_escrever(1.0, novos, novos)
		return
	de = antes.duplicate()
	_escrever(0.0, antes, novos)
	movimento = create_tween()
	movimento.tween_interval(espera)
	movimento.tween_method(_escrever.bind(antes, novos), 0.0, 1.0, Ritmo.BARRA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	movimento.parallel().tween_property(self, "brilho", 0.0, Ritmo.BARRA * 1.8).from(1.0).set_ease(Tween.EASE_IN)
	movimento.parallel().tween_method(func(_t): queue_redraw(), 0.0, 1.0, Ritmo.BARRA * 1.8)


func _escrever(quanto: float, antes: Array, novos: Array) -> void:
	for i in 3:
		valores[i] = lerpf(antes[i], novos[i], quanto)
	queue_redraw()


func _draw() -> void:
	var inicio := altura_vida + 8
	var trilho := Rect2(inicio, 0, size.x - inicio, altura_vida)
	_desenhar_fundo(0, trilho)
	_encher(0, trilho, _cor(0))
	var de_cima := Rect2(trilho.position, Vector2(trilho.size.x, roundf(altura_vida * PARTE_DO_ESCUDO)))
	_encher(2, de_cima, Desenho.CORES[3].lightened(0.45))
	trilho = Rect2(inicio, altura_vida + VAO, trilho.size.x, altura_energia)
	_desenhar_fundo(1, trilho)
	var cheio := _encher(1, trilho, _cor(1))
	if gasto > 0:
		var parte := minf(gasto * trilho.size.x, cheio)
		draw_rect(Rect2(inicio + cheio - parte, trilho.position.y, parte, altura_energia), Desenho.OSSO)


func _cor(qual: int) -> Color:
	return Desenho.CORES[EMBLEMAS[qual]].lightened(0.12)


func _desenhar_fundo(qual: int, trilho: Rect2) -> void:
	Desenho.emblema(self, EMBLEMAS[qual], Vector2(altura_vida / 2, trilho.get_center().y), trilho.size.y / 2 + 1, _cor(qual).lightened(0.2))
	draw_rect(trilho, Desenho.PEDRA_CLARA)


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

extends Control
## As três barras do modo Critical: vida, energia e escudo. Os números não aparecem para os jogadores.

const Desenho := preload("res://scripts/desenho.gd")
const Numeros := preload("res://scripts/numeros.gd")
const EMBLEMAS := [0, 1, 3]  # chama, lua e raio, nas cores vermelha, azul e amarela
const Ritmo := preload("res://scripts/ritmo.gd")
const VAO := 3.0

var valores := [0.0, 0.0, 0.0]  # de 0 a 1
var gasto := 0.0  # parte da energia que o efeito vai gastar, de 0 a 1
var altura := 9.0
var de := [0.0, 0.0, 0.0]  # de onde cada barra saiu
var brilho := 0.0  # acende a barra que está mudando
var movimento: Tween = null


func _init(nova_altura := 9.0) -> void:
	altura = nova_altura
	custom_minimum_size.y = altura * 3 + VAO * 2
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
	var inicio := altura + 10
	var largura := size.x - inicio
	for i in 3:
		var y := i * (altura + VAO)
		var cor: Color = Desenho.CORES[EMBLEMAS[i]].lightened(0.12)
		Desenho.emblema(self, EMBLEMAS[i], Vector2(altura / 2 + 2, y + altura / 2), altura / 2 + 1, cor.lightened(0.2))
		draw_rect(Rect2(inicio, y, largura, altura), Desenho.PEDRA_CLARA)
		# Um resto pequeno ainda aparece, para ninguém parecer sem vida antes da hora.
		var cheio: float = maxf(valores[i] * largura, 3.0) if valores[i] > 0 else 0.0
		draw_rect(Rect2(inicio, y, cheio, altura), cor)
		# O pedaço que entrou ou saiu fica claro por um instante. O pouco de energia de cada vez não conta.
		if brilho > 0 and absf(valores[i] - de[i]) > 0.09:
			var x := inicio + minf(valores[i], de[i]) * largura
			draw_rect(Rect2(x, y, absf(valores[i] - de[i]) * largura, altura), Color(Desenho.OSSO, brilho * 0.8))
			draw_rect(Rect2(inicio, y, largura, altura).grow(1.5), Color(Desenho.OSSO, brilho), false, 2.0)
		if i == 1 and gasto > 0:
			var parte := minf(gasto * largura, cheio)
			draw_rect(Rect2(inicio + cheio - parte, y, parte, altura), Desenho.OSSO)

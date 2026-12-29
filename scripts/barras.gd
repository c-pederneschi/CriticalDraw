extends Control
## As três barras do modo Critical: vida, energia e escudo. Os números não aparecem para os jogadores.

const Desenho := preload("res://scripts/desenho.gd")
const Numeros := preload("res://scripts/numeros.gd")
const EMBLEMAS := [0, 1, 3]  # chama, lua e raio, nas cores vermelha, azul e amarela
const VAO := 3.0

var valores := [0.0, 0.0, 0.0]  # de 0 a 1
var gasto := 0.0  # parte da energia que o efeito vai gastar, de 0 a 1
var altura := 9.0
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
	if antes.is_empty() or antes == novos:
		_escrever(1.0, novos, novos)
		return
	_escrever(0.0, antes, novos)
	movimento = create_tween()
	movimento.tween_interval(espera)
	movimento.tween_method(_escrever.bind(antes, novos), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
		if i == 1 and gasto > 0:
			var parte := minf(gasto * largura, cheio)
			draw_rect(Rect2(inicio + cheio - parte, y, parte, altura), Desenho.OSSO)

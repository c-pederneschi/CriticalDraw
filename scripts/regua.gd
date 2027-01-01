extends Control
## Barra do custo dos efeitos, sem número: o meio é o normal. Azul para a esquerda, mais barato;
## vermelho para a direita, mais caro.

const Desenho := preload("res://scripts/desenho.gd")
const Numeros := preload("res://scripts/numeros.gd")
const PASSOS := Numeros.AJUSTE_MAXIMO

var valor := 0
var menos: Button  # as setas, quando dá para mudar
var mais: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func mostrar(novo: int) -> void:
	valor = novo
	if menos != null:
		menos.disabled = valor <= -PASSOS
		mais.disabled = valor >= PASSOS
	queue_redraw()


func _draw() -> void:
	var vao := 5.0
	var largura := (size.x - vao * PASSOS * 2) / (PASSOS * 2 + 1)
	for passo in range(-PASSOS, PASSOS + 1):
		var cor := Desenho.PEDRA_CLARA
		if passo == 0:
			cor = Desenho.LUZ
		elif passo * signi(valor) > 0 and absi(passo) <= absi(valor):
			cor = Desenho.MANA if valor < 0 else Desenho.CORES[0].lightened(0.2)
		var baixo := 0.0 if passo == 0 else size.y * 0.15  # o meio é um pouco mais alto
		draw_rect(Rect2((passo + PASSOS) * (largura + vao), baixo, largura, size.y - baixo * 2), cor)


## Um passo para um dos lados, sem sair da barra.
static func somar(atual: int, quanto: int) -> int:
	return clampi(atual + quanto, -PASSOS, PASSOS)

extends RefCounted
## Peças de desenho usadas em todo o jogo: o d20, as letras talhadas e os emblemas.
## Tudo é feito em código, sem imagens nem fontes extras.

# Mesa de pedra
const PEDRA := Color("1f3a40")
const PEDRA_CLARA := Color("26464c")
const PEDRA_ESCURA := Color("162b31")
const NOITE := Color("0e1c21")
const ESTANHO := Color("8fa9a6")
# Destaques
const OSSO := Color("f3e8cf")
const LATAO := Color("d9b26a")
const LUZ := Color("ffe08a")
const MANA := Color("4fb4ff")
const ROXO := Color("b266ff")  # a energia roxa
const AMEIXA := Color("4b2142")
# Botões que não podem ser usados agora
const FUNDO_DESATIVADO := Color("474b4c")
const BORDA_DESATIVADA := Color("35393a")
const LETRA_DESATIVADA := Color("a3a3a3")
const SETA_DESATIVADA := Color("7d8384")
# Vermelho, azul, verde, amarelo e coringa
const CORES := [Color("c8402f"), Color("2f6fc4"), Color("2f9457"), Color("e2a92b"), Color("2c3a45")]
const FUNDAS := [Color("4e1217"), Color("122b5c"), Color("0e3d29"), Color("5c3a08"), Color("121c24")]

# Quanto cada face do d20 recebe de luz (0 é a face da frente).
const LUZ_FACES := [0.0, 0.06, -0.08, -0.16, -0.32, -0.38, -0.3, -0.12, 0.08, 0.18]
# Letras e números talhados: riscos numa caixa de 1 x 1.
const TALHOS := {
	"0": [[0.3, 0, 0.7, 0, 1, 0.2, 1, 0.8, 0.7, 1, 0.3, 1, 0, 0.8, 0, 0.2, 0.3, 0]],
	"1": [[0.1, 0.25, 0.55, 0, 0.55, 1], [0.1, 1, 1, 1]],
	"2": [[0, 0.22, 0.3, 0, 0.72, 0, 1, 0.2, 1, 0.4, 0, 1, 1, 1]],
	"3": [[0, 0, 1, 0, 0.45, 0.4, 0.75, 0.42, 1, 0.6, 1, 0.8, 0.7, 1, 0.28, 1, 0, 0.82]],
	"4": [[0.75, 1, 0.75, 0, 0, 0.7, 1.05, 0.7]],
	"5": [[0.95, 0, 0.08, 0, 0.05, 0.45, 0.7, 0.42, 1, 0.6, 1, 0.8, 0.7, 1, 0.25, 1, 0, 0.85]],
	"6": [[0.85, 0, 0.42, 0, 0, 0.35, 0, 0.8, 0.3, 1, 0.7, 1, 1, 0.8, 1, 0.62, 0.7, 0.44, 0.3, 0.44, 0, 0.62]],
	"7": [[0, 0, 1, 0, 0.35, 1]],
	"8": [[0.3, 0, 0.7, 0, 0.92, 0.16, 0.92, 0.3, 0.68, 0.46, 0.32, 0.46, 0.08, 0.3, 0.08, 0.16, 0.3, 0],
		[0.32, 0.46, 0.68, 0.46, 1, 0.64, 1, 0.82, 0.7, 1, 0.3, 1, 0, 0.82, 0, 0.64, 0.32, 0.46]],
	"9": [[0.15, 1, 0.58, 1, 1, 0.65, 1, 0.2, 0.7, 0, 0.3, 0, 0, 0.2, 0, 0.38, 0.3, 0.56, 0.7, 0.56, 1, 0.38]],
	"+": [[0, 0.55, 1, 0.55], [0.5, 0.25, 0.5, 0.85]],
	"-": [[0, 0.55, 1, 0.55]],
	"F": [[1, 0, 0, 0, 0, 1], [0, 0.5, 0.8, 0.5]],
	"H": [[0, 0, 0, 1], [1, 0, 1, 1], [0, 0.5, 1, 0.5]],
	"M": [[0, 1, 0, 0, 0.5, 0.6, 1, 0, 1, 1]],
	"N": [[0, 1, 0, 0, 1, 1, 1, 0]],
	"U": [[0, 0, 0, 0.8, 0.3, 1, 0.7, 1, 1, 0.8, 1, 0]],
	"C": [[1, 0.2, 0.7, 0, 0.3, 0, 0, 0.2, 0, 0.8, 0.3, 1, 0.7, 1, 1, 0.8]],
	"P": [[0, 1, 0, 0, 0.7, 0, 1, 0.18, 1, 0.38, 0.7, 0.55, 0, 0.55]],
	"R": [[0, 1, 0, 0, 0.7, 0, 1, 0.18, 1, 0.38, 0.7, 0.55, 0, 0.55], [0.45, 0.55, 1, 1]],
	"I": [[0.5, 0, 0.5, 1]],
	"T": [[0, 0, 1, 0], [0.5, 0, 0.5, 1]],
	"A": [[0, 1, 0, 0.3, 0.5, 0, 1, 0.3, 1, 1], [0, 0.62, 1, 0.62]],
	"L": [[0, 0, 0, 1, 1, 1]],
	"D": [[0, 0, 0.65, 0, 1, 0.25, 1, 0.75, 0.65, 1, 0, 1, 0, 0]],
	"B": [[0, 0, 0.65, 0, 0.92, 0.16, 0.92, 0.3, 0.65, 0.46, 0, 0.46], [0.65, 0.46, 1, 0.64, 1, 0.82, 0.7, 1, 0, 1, 0, 0]],
	"O": [[0.3, 0, 0.7, 0, 1, 0.2, 1, 0.8, 0.7, 1, 0.3, 1, 0, 0.8, 0, 0.2, 0.3, 0]],
	"K": [[0, 0, 0, 1], [1, 0, 0, 0.6], [0.35, 0.4, 1, 1]],
	"E": [[1, 0, 0, 0, 0, 1, 1, 1], [0, 0.5, 0.8, 0.5]],
	"V": [[0, 0, 0.5, 1, 1, 0]],
	"S": [[1, 0.18, 0.7, 0, 0.3, 0, 0, 0.18, 0, 0.34, 0.3, 0.48, 0.7, 0.52, 1, 0.66, 1, 0.82, 0.7, 1, 0.3, 1, 0, 0.82]],
	"W": [[0, 0, 0.2, 1, 0.5, 0.45, 0.8, 1, 1, 0]],
}
const LARGURAS := {"I": 0.12, "M": 0.8, "W": 0.85, "+": 0.5, "-": 0.4}

static var discreto := ESTANHO.lightened(0.3)  # letras de menor importância


## Placa de cantos cortados, usada em cartas, painéis e botões. Sem "alto", a margem é igual em volta.
static func placa(fundo: Color, corte: int, borda := Color.TRANSPARENT, grossura := 0, margem := 0, alto := -1) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(grossura)
	estilo.set_corner_radius_all(corte)
	estilo.corner_detail = 1
	estilo.set_content_margin_all(margem)
	if alto >= 0:
		estilo.content_margin_top = alto
		estilo.content_margin_bottom = alto
	return estilo


## Polígono com a beirada suave.
static func poligono(tela: CanvasItem, pontos: PackedVector2Array, cor: Color) -> void:
	tela.draw_colored_polygon(pontos, cor)
	pontos.append(pontos[0])
	tela.draw_polyline(pontos, cor, 1.0, true)


static func tom(cor: Color, face: int) -> Color:
	var luz: float = LUZ_FACES[face]
	return cor.lightened(luz) if luz > 0 else cor.darkened(-luz)


## Um d20 visto de frente. "cores" tem 1 cor para o dado todo ou 1 para cada face.
static func dado(tela: CanvasItem, centro: Vector2, raio: float, cores: Array, linha: Color, grossura := 2.0) -> void:
	var fora := []
	for i in 6:
		fora.append(centro + Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * raio)
	var t := []
	for i in 3:
		t.append(centro + Vector2.from_angle(deg_to_rad(-90 + 120 * i)) * raio * 0.6)
	var faces := [[t[0], t[1], t[2]], [t[0], fora[0], fora[1]], [t[0], fora[1], t[1]],
		[t[1], fora[1], fora[2]], [t[1], fora[2], fora[3]], [t[1], fora[3], t[2]],
		[t[2], fora[3], fora[4]], [t[2], fora[4], fora[5]], [t[2], fora[5], t[0]], [t[0], fora[5], fora[0]]]
	for i in 10:
		tela.draw_colored_polygon(PackedVector2Array(faces[i]), tom(cores[i % cores.size()], i))
	for face in faces:
		tela.draw_polyline(PackedVector2Array([face[0], face[1], face[2], face[0]]), linha, grossura, true)


static func largura_talhada(texto: String, altura: float) -> float:
	var total := 0.0
	for letra in texto:
		total += LARGURAS.get(letra, 0.58) * altura + altura * 0.24
	return total - altura * 0.24


## Escreve com as letras talhadas, centralizadas em "centro".
static func talhado(tela: CanvasItem, texto: String, centro: Vector2, altura: float, cor: Color, grossura: float) -> void:
	var x := centro.x - largura_talhada(texto, altura) / 2
	for letra in texto:
		var largura: float = LARGURAS.get(letra, 0.58) * altura
		for risco in TALHOS.get(letra, []):
			var pontos := PackedVector2Array()
			for i in range(0, risco.size(), 2):
				pontos.append(Vector2(x + risco[i] * largura, centro.y + (risco[i + 1] - 0.5) * altura))
			tela.draw_polyline(pontos, cor, grossura, true)
		x += largura + altura * 0.24


## Cada cor tem uma figura: chama, lua, folha e raio. Ajuda quem não distingue cores.
static func emblema(tela: CanvasItem, qual: int, c: Vector2, r: float, cor: Color) -> void:
	var p := PackedVector2Array()
	match qual:
		0:
			p = _pontos([0.05, -1, 0.3, -0.45, 0.62, -0.62, 0.8, 0.3, 0.4, 0.95, 0.2, 0.35, -0.05, 0.1, -0.2, 0.5, -0.3, 0.95, -0.8, 0.35, -0.6, -0.3, -0.35, -0.05])
		1:
			for i in 13:
				p.append(Vector2.from_angle(deg_to_rad(-60 - 20 * i)) * 0.95)
			for i in 10:
				p.append(Vector2(0.42, 0) + Vector2.from_angle(deg_to_rad(95 + 19 * i)) * 0.74)
		2:
			p = _pontos([0.85, -0.9, 0.85, 0, 0.45, 0.6, -0.15, 0.7, -0.6, 0.45, -0.9, 0.95, -0.95, 0.75, -0.65, 0.2, -0.65, -0.3, -0.2, -0.75])
		3:
			p = _pontos([0.3, -1, -0.7, 0.15, -0.1, 0.15, -0.35, 1, 0.7, -0.25, 0.1, -0.25])
		_:
			dado(tela, c, r, [CORES[0], CORES[1], CORES[1], CORES[1], CORES[2], CORES[2], CORES[2], CORES[3], CORES[3], CORES[0]], cor, 1.0)
			return
	for i in p.size():
		p[i] = c + p[i] * r
	poligono(tela, p, cor)


static func _pontos(numeros: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, numeros.size(), 2):
		p.append(Vector2(numeros[i], numeros[i + 1]))
	return p

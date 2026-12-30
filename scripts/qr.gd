extends Control
## QR Code feito em código. Aceita textos curtos (até 106 letras sem acento), como o link de uma sala.
## Usa sempre a correção mais simples (L) e a máscara 0, que qualquer câmera lê.

const PONTOS_DE_TEXTO := [19, 34, 55, 80, 108]  # por versão, de 1 a 5
const PONTOS_DE_CORRECAO := [7, 10, 15, 20, 26]
const FOLGA := 4  # a borda branca faz parte do código

var texto := "":
	set(novo):
		if novo != texto:
			texto = novo
			_quadros = criar(novo)
			queue_redraw()
var _quadros: Array = []


func _draw() -> void:
	if _quadros.is_empty():
		return
	# Quadrinhos de tamanho inteiro, para não ficarem borrados.
	var lado := floorf(minf(size.x, size.y) / (_quadros.size() + FOLGA * 2))
	var total := lado * (_quadros.size() + FOLGA * 2)
	var canto := ((size - Vector2(total, total)) / 2).floor()
	draw_rect(Rect2(canto, Vector2(total, total)), Color.WHITE)
	for y in _quadros.size():
		for x in _quadros.size():
			if _quadros[y][x] == 1:
				draw_rect(Rect2(canto + Vector2(x + FOLGA, y + FOLGA) * lado, Vector2(lado, lado)), Color.BLACK)


## Linhas de 0 (claro) e 1 (escuro). Vazio se o texto não couber.
static func criar(mensagem: String) -> Array:
	var dados := mensagem.to_utf8_buffer()
	var versao := 1
	while versao <= 5 and dados.size() + 2 > PONTOS_DE_TEXTO[versao - 1]:
		versao += 1
	if dados.is_empty() or versao > 5:
		return []
	var tudo := _juntar(dados, PONTOS_DE_TEXTO[versao - 1])
	tudo.append_array(_corrigir(tudo, PONTOS_DE_CORRECAO[versao - 1]))
	var lado := 17 + versao * 4
	var quadros := []
	for y in lado:
		var linha := []
		linha.resize(lado)
		linha.fill(-1)  # -1: ainda livre
		quadros.append(linha)
	_por_marcas(quadros, versao)
	_por_dados(quadros, tudo)
	return quadros


## Tipo do texto (4 bits), tamanho (8 bits), o texto e o enchimento.
static func _juntar(dados: PackedByteArray, total: int) -> PackedByteArray:
	var tudo := PackedByteArray([0x40 | dados.size() >> 4])
	var resto := dados.size() & 15
	for ponto in dados:
		tudo.append(resto << 4 | ponto >> 4)
		resto = ponto & 15
	tudo.append(resto << 4)
	var enche := 0xEC
	while tudo.size() < total:
		tudo.append(enche)
		enche ^= 0xEC ^ 0x11
	return tudo


static func _vezes(a: int, b: int) -> int:
	var total := 0
	while b > 0:
		if b & 1:
			total ^= a
		a = a << 1 ^ (0x11D if a & 128 else 0)
		b >>= 1
	return total


## Reed-Solomon: os pontos extras que deixam ler um código sujo ou torto.
static func _corrigir(dados: PackedByteArray, quantos: int) -> PackedByteArray:
	var divisor := PackedByteArray()
	divisor.resize(quantos)
	divisor[quantos - 1] = 1
	var raiz := 1
	for i in quantos:
		for j in quantos:
			divisor[j] = _vezes(divisor[j], raiz) ^ (divisor[j + 1] if j + 1 < quantos else 0)
		raiz = _vezes(raiz, 2)
	var resto := PackedByteArray()
	resto.resize(quantos)
	for ponto in dados:
		var fator := ponto ^ resto[0]
		resto.remove_at(0)
		resto.append(0)
		for j in quantos:
			resto[j] ^= _vezes(divisor[j], fator)
	return resto


static func _por_marcas(quadros: Array, versao: int) -> void:
	var lado := quadros.size()
	# Os três olhos dos cantos, com a borda clara.
	for centro in [Vector2i(3, 3), Vector2i(lado - 4, 3), Vector2i(3, lado - 4)]:
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = centro.x + dx
				var y: int = centro.y + dy
				if x >= 0 and y >= 0 and x < lado and y < lado:
					quadros[y][x] = 0 if maxi(absi(dx), absi(dy)) in [2, 4] else 1
	if versao > 1:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				quadros[lado - 7 + dy][lado - 7 + dx] = 0 if maxi(absi(dx), absi(dy)) == 1 else 1
	for i in range(8, lado - 8):
		quadros[6][i] = 1 - i % 2
		quadros[i][6] = 1 - i % 2
	# Correção L e máscara 0, escritas duas vezes. O número já vem com a própria correção.
	var formato := 0x77C4
	for i in 15:
		var bit := formato >> i & 1
		quadros[i if i < 6 else (i + 1 if i < 8 else lado - 15 + i)][8] = bit
		quadros[8][lado - 1 - i if i < 8 else (7 if i == 8 else 14 - i)] = bit
	quadros[lado - 8][8] = 1


## Os dados sobem e descem em pares de colunas, da direita para a esquerda.
static func _por_dados(quadros: Array, tudo: PackedByteArray) -> void:
	var lado := quadros.size()
	var i := 0
	var coluna := lado - 1
	var sobe := true
	while coluna > 0:
		if coluna == 6:
			coluna -= 1
		for passo in lado:
			var y := lado - 1 - passo if sobe else passo
			for x in [coluna, coluna - 1]:
				if quadros[y][x] == -1:
					var bit := tudo[i >> 3] >> (7 - (i & 7)) & 1 if i < tudo.size() * 8 else 0
					quadros[y][x] = bit ^ (1 if (x + y) % 2 == 0 else 0)
					i += 1
		sobe = not sobe
		coluna -= 2

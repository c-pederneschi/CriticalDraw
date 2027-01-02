extends Control
## Avisos flutuantes e animações que passam por cima da mesa. Nada aqui recebe toques.

const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const Numeros := preload("res://scripts/numeros.gd")
const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Pecas := preload("res://scripts/pecas.gd")
const Barras := preload("res://scripts/barras.gd")
const LINHA := 112.0  # distância entre avisos que aparecem juntos

var meio := 285.0  # altura dos avisos no meio da mesa
var avisos: Array = []
var esperando: Array = []


## Conta no lugar de cada um o que ele ganhou ou perdeu, com o emblema da barra ou uma carta.
class Saldo extends Control:
	var texto := ""
	var cor := Color.WHITE
	var emblema := -1  # -1 é uma carta
	var espera := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1  # na frente dos avisos
		modulate.a = 0
		var subida := create_tween()
		subida.tween_interval(espera)
		subida.tween_property(self, "modulate:a", 1.0, 0.2)
		subida.parallel().tween_property(self, "position:y", position.y - 14, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		subida.tween_interval(Ritmo.LER)
		subida.tween_property(self, "modulate:a", 0.0, 0.4)
		subida.tween_callback(queue_free)

	func _draw() -> void:
		var largura := Desenho.largura_talhada(texto, 26) + 34
		var area := Rect2(-largura / 2 - 12, -21, largura + 24, 42)
		draw_style_box(Desenho.placa(Color(cor.darkened(0.65), 0.96), 10, cor, 3), area)
		var lugar := Vector2(area.position.x + 25, 0)
		if emblema < 0:
			draw_style_box(Desenho.placa(Desenho.AMEIXA, 4, Desenho.LATAO, 2), Rect2(lugar - Vector2(8, 12), Vector2(17, 24)))
		else:
			Desenho.emblema(self, emblema, lugar, 11, cor.lightened(0.35))
		Desenho.talhado(self, texto, Vector2(15, 0), 26, Desenho.OSSO, 5)


## O D20 pequeno que recupera a energia, ao lado de quem começa a vez.
class Dadinho extends Control:
	var dado := 1
	var cor: Color = Desenho.CORES[1].lightened(0.1)
	var cor_final := cor  # muda quando o número tem uma surpresa
	var face := 20
	var giro := TAU
	var trocou := 0
	var fica := 0.8  # parado com o resultado
	var raio := 34.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1
		modulate.a = 0
		var movimento := create_tween()
		movimento.tween_property(self, "modulate:a", 1.0, 0.15)
		movimento.parallel().tween_method(_rolar, 0.0, 1.0, Ritmo.ROLAR_VEZ).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		movimento.tween_property(self, "scale", Vector2.ONE, 0.35).from(Vector2(1.3, 1.3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		movimento.tween_interval(fica)
		movimento.tween_property(self, "modulate:a", 0.0, Ritmo.SAIR)
		movimento.tween_callback(queue_free)

	func _rolar(quanto: float) -> void:
		if quanto >= 1.0:
			face = dado
			cor = cor_final
		elif Time.get_ticks_msec() - trocou > 70:
			face = randi_range(1, 20)
			trocou = Time.get_ticks_msec()
		giro = (1.0 - quanto) * TAU
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, giro)
		Desenho.dado(self, Vector2.ZERO, raio, [cor], Desenho.NOITE, 2.0)
		Desenho.talhado(self, str(face), Vector2.ZERO, raio / 2, Desenho.NOITE, 7)
		Desenho.talhado(self, str(face), Vector2.ZERO, raio / 2, Desenho.OSSO, 3.5)


## Um cristal de mana que voa da barra até a carta, ou do dado até a barra.
class Cristal extends Control:
	const TAMANHO := Vector2(26, 20)

	var cor := Color.WHITE
	var sai := true  # sai da barra: aparece nela desde o começo, até chegar a vez dele
	var espera := 0.0
	var de: Callable  # dão o lugar na hora de voar, quando os quadros já estão arrumados
	var ate: Callable
	var _de: Rect2
	var _ate: Rect2

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1
		visible = false
		var movimento := create_tween()
		if sai:
			movimento.tween_callback(_aparecer)
		movimento.tween_interval(espera)
		if not sai:
			movimento.tween_callback(_aparecer)
		movimento.tween_method(_voar, 0.0, 1.0, Ritmo.VOO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		movimento.tween_property(self, "modulate:a", 0.0, 0.1 if sai else 0.3)
		movimento.tween_callback(queue_free)

	func _aparecer() -> void:
		if not de.is_valid() or not ate.is_valid():
			queue_free()
			return
		_de = de.call()
		_ate = ate.call()
		visible = true
		_voar(0.0)

	## Cresce no meio do caminho e faz uma curva leve.
	func _voar(quanto: float) -> void:
		var meio_do_voo := sin(quanto * PI)
		position = _de.get_center().lerp(_ate.get_center(), quanto) + Vector2(0, -26 * meio_do_voo)
		scale = _de.size.lerp(_ate.size, quanto) / TAMANHO * (1.0 + 0.35 * meio_do_voo)

	func _draw() -> void:
		var area := Rect2(-TAMANHO / 2, TAMANHO)
		Barras.acender(self, area, cor)
		draw_colored_polygon(Barras.pedaco(area, 0.0, 1.0), cor)


## Um cristal de mana que se quebra em uma Falha: um clarão, e os cacos caem da barra.
class Estouro extends Control:
	const CACOS := 7
	const QUEDA := 300.0

	var cor := Color.WHITE
	var espera := 0.0
	var lugar: Callable
	var _area: Rect2
	var _quanto := 0.0
	var _cacos := []  # [direção e força, giro, tamanho]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 1
		visible = false
		for i in CACOS:
			var angulo := TAU * i / CACOS + randf_range(-0.35, 0.35)
			_cacos.append([Vector2.from_angle(angulo) * randf_range(15, 50) + Vector2(0, -60), randf_range(-9, 9), randf_range(0.75, 1.25)])
		var movimento := create_tween()
		movimento.tween_interval(espera)
		movimento.tween_callback(_comecar)
		movimento.tween_method(_quebrar, 0.0, 1.0, Ritmo.ESTOURO)
		movimento.tween_callback(queue_free)

	func _comecar() -> void:
		if not lugar.is_valid():
			queue_free()
			return
		_area = lugar.call()
		position = _area.get_center()
		visible = true

	func _quebrar(quanto: float) -> void:
		_quanto = quanto
		queue_redraw()

	func _draw() -> void:
		var clarao := 1.0 - _quanto / 0.3
		if clarao > 0:
			var luz := Rect2(-_area.size / 2, _area.size).grow(3 + 9 * (1.0 - clarao))
			draw_colored_polygon(Barras.pedaco(luz, 0.0, 1.0), Color(Desenho.OSSO, clarao * 0.9))
		var tempo := _quanto * Ritmo.ESTOURO
		var raio := maxf(_area.size.y * 0.55, 6.0)
		for caco in _cacos:
			var centro: Vector2 = caco[0] * tempo + Vector2(0, QUEDA * tempo * tempo)
			var pontos := PackedVector2Array()
			for canto in [[0.0, 1.0], [2.3, 0.75], [4.2, 0.6]]:
				pontos.append(centro + Vector2.from_angle(caco[1] * tempo + canto[0]) * raio * caco[2] * canto[1])
			draw_colored_polygon(pontos, Color(cor.lightened(0.2), minf(1.0, (1.0 - _quanto) * 2.0)))


## Faixa com uma palavra grande e uma frase pequena embaixo.
class Faixa extends Control:
	signal virou  # o dado parou e mostrou o que aconteceu

	var texto := ""
	var detalhe := ""
	var cor := Color.WHITE
	var cor_final := Color.WHITE  # a cor depois do resultado: muda no Sucesso e na Falha
	var mostrou := false  # antes disso, nada na faixa conta o resultado
	var abertura := 0.0  # a faixa do dado abre junto com o resultado
	var clarao := 0.0  # pisca e pulsa quando o dado se transforma
	var movimento: Tween = null
	var dado := 0  # resultado do D20, ou 0 quando o aviso não tem dado
	var surpresa := true  # o 20 e o 1 deste dado são especiais
	var face := 20  # número que aparece no dado enquanto ele rola
	var trocou := 0
	var giro := 1.0  # chega a 0 quando o dado para
	var espera := 0.0  # segundos antes de aparecer
	var centro_do_dado := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0
		scale = Vector2(0.75, 0.75)
		movimento = create_tween()
		movimento.tween_interval(espera)
		movimento.tween_property(self, "scale", Vector2.ONE, Ritmo.ENTRAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 1.0, Ritmo.ENTRAR)
		if dado > 0:
			movimento.tween_method(_rolar, 0.0, 1.0, Ritmo.DADO).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			if _especial():
				movimento.tween_interval(Ritmo.VIRADA)
			movimento.tween_callback(_virar)
		movimento.tween_interval(Ritmo.LER if dado == 0 else Ritmo.LER_DADO)
		movimento.tween_property(self, "position:y", position.y - 20, Ritmo.SAIR).set_trans(Tween.TRANS_SINE)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, Ritmo.SAIR)
		movimento.tween_callback(queue_free)

	## Sai depressa, para dar lugar a um aviso mais novo.
	func sair() -> void:
		movimento.kill()
		movimento = create_tween()
		movimento.tween_property(self, "modulate:a", 0.0, 0.15)
		movimento.tween_callback(queue_free)

	func _especial() -> bool:
		return surpresa and dado in [Numeros.SUCESSO, Numeros.FALHA]

	## O número já apareceu: o dado especial se transforma no lugar, e a faixa abre.
	func _virar() -> void:
		mostrou = true
		cor = cor_final
		var virada := create_tween().set_parallel()
		virada.tween_property(self, "abertura", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.3 if _especial() else 0.0)
		if _especial():
			virada.tween_property(self, "clarao", 0.0, 0.7).from(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		virada.tween_method(func(_t): queue_redraw(), 0.0, 1.0, 0.75)
		virou.emit()

	func _rolar(quanto: float) -> void:
		if quanto >= 1.0:
			face = dado
		elif Time.get_ticks_msec() - trocou > 70:  # devagar o bastante para ler os números passando
			face = randi_range(1, 20)
			trocou = Time.get_ticks_msec()
		giro = (1.0 - quanto) * TAU * 1.5
		queue_redraw()

	func _draw() -> void:
		var fonte := get_theme_default_font()
		var largura := fonte.get_string_size(detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		if dado > 0:
			_desenhar_dado(fonte, largura)
			return
		var x := maxf(Desenho.largura_talhada(texto, 50), largura) / 2 + 64
		var pontos := PackedVector2Array([Vector2(-x + 26, -52), Vector2(x - 26, -52), Vector2(x, 0),
			Vector2(x - 26, 52), Vector2(-x + 26, 52), Vector2(-x, 0)])
		draw_colored_polygon(pontos, Color(cor.darkened(0.7), 0.94))
		pontos.append(pontos[0])
		draw_polyline(pontos, cor, 5, true)
		Desenho.talhado(self, texto, Vector2(0, -11), 50, Desenho.NOITE, 13)
		Desenho.talhado(self, texto, Vector2(0, -14), 50, Desenho.OSSO, 8)
		draw_string(fonte, Vector2(-largura / 2, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Desenho.OSSO)

	## O D20 rola à esquerda. A faixa com a conta e o resultado só abre quando ele para.
	func _desenhar_dado(fonte: Font, largura: float) -> void:
		var x := lerpf(84.0, maxf(Desenho.largura_talhada(texto, 40), largura) / 2 + 84, abertura)
		if abertura > 0:
			var area := PackedVector2Array([Vector2(-x + 20, -52), Vector2(x - 26, -52), Vector2(x, 0),
				Vector2(x - 26, 52), Vector2(-x + 20, 52)])
			draw_colored_polygon(area, Color(cor.darkened(0.7), 0.94 * abertura))
			area.append(area[0])
			draw_polyline(area, Color(cor, abertura), 5, true)
		# Fechada, o dado fica no meio; ao abrir, ele vai para a ponta esquerda.
		var centro := Vector2(lerpf(0.0, -x + 22, abertura), 0)
		centro_do_dado = centro
		var falhou := mostrou and dado == Numeros.FALHA and surpresa
		if falhou:
			centro.x += sin(clarao * 40.0) * 9.0 * clarao
		draw_set_transform(centro, giro, Vector2.ONE * (1.0 + 0.35 * clarao))
		Desenho.dado(self, Vector2.ZERO, 66, [cor], Desenho.NOITE, 2.5)
		if falhou:  # rachado
			draw_polyline(PackedVector2Array([Vector2(-20, -58), Vector2(-30, -34), Vector2(-14, -22), Vector2(-34, 4), Vector2(-22, 22), Vector2(-36, 44)]), Desenho.NOITE, 4)
			draw_polyline(PackedVector2Array([Vector2(52, -22), Vector2(32, -8), Vector2(42, 10), Vector2(24, 30)]), Desenho.NOITE, 3)
		if clarao > 0:
			var luz := PackedVector2Array()
			for i in 6:
				luz.append(Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * 67)
			draw_colored_polygon(luz, Color(Color.WHITE, clarao * 0.85))
		Desenho.talhado(self, str(face), Vector2(0, 3), 28, Desenho.NOITE, 9)
		Desenho.talhado(self, str(face), Vector2(0, 1), 28, Desenho.OSSO, 5)
		draw_set_transform(Vector2.ZERO)
		if mostrou:
			Desenho.talhado(self, texto, Vector2(38, -14), 40, Color(Desenho.OSSO, abertura), 6)
			draw_string(fonte, Vector2(38 - largura / 2, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Desenho.OSSO, abertura))


## Block ou Reverse como resposta. À esquerda, a carta que atacou, com um X ou uma seta de volta; à direita, a que respondeu.
class Reacao extends Control:
	const ALTO := 158.0
	const CARTA := 0.8  # tamanho das cartas
	const MAIOR := 700.0  # largura do texto; com nomes longos, a letra diminui

	var texto := ""
	var frase := ""
	var fim := ""
	var carta: Carta
	var resposta: Carta
	var espera := 0.0
	var selo := Control.new()
	var movimento: Tween = null
	var _meia := 0.0
	var _letra := 22

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fonte := get_theme_default_font()
		var medir := func(letra: int) -> float:
			return maxf(fonte.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x, fonte.get_string_size(fim, HORIZONTAL_ALIGNMENT_LEFT, -1, letra + 4).x)
		while _letra > 14 and medir.call(_letra) > MAIOR:
			_letra -= 1
		var do_texto := maxf(medir.call(_letra), Desenho.largura_talhada(texto, 46))
		_meia = do_texto / 2 + 24 + CartaVisual.TAMANHO.x * CARTA + 18
		var atacou := _por_carta(carta, -1)
		var respondeu := _por_carta(resposta, 1)
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.position = Vector2(-_meia + 18 + CartaVisual.TAMANHO.x * CARTA / 2, 0)
		selo.modulate.a = 0
		selo.draw.connect(_desenhar_selo)
		add_child(selo)
		modulate.a = 0
		scale = Vector2(0.75, 0.75)
		movimento = create_tween()
		movimento.tween_interval(espera)
		movimento.tween_property(self, "scale", Vector2.ONE, Ritmo.ENTRAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 1.0, Ritmo.ENTRAR)
		# A resposta cresce, e só então marca a carta que atacou.
		movimento.tween_property(respondeu, "scale", Vector2.ONE * CARTA, 0.4).from(Vector2.ONE * CARTA * 1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		movimento.tween_property(selo, "modulate:a", 1.0, 0.12)
		movimento.parallel().tween_property(selo, "scale", Vector2.ONE, 0.25).from(Vector2(1.8, 1.8)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(atacou, "modulate", Color(0.6, 0.6, 0.6), 0.25)
		movimento.tween_interval(Ritmo.REACAO - Ritmo.ENTRAR - 0.65 - Ritmo.SAIR)
		movimento.tween_property(self, "modulate:a", 0.0, Ritmo.SAIR)
		movimento.tween_callback(queue_free)

	func sair() -> void:
		movimento.kill()
		movimento = create_tween()
		movimento.tween_property(self, "modulate:a", 0.0, 0.15)
		movimento.tween_callback(queue_free)

	func _por_carta(qual: Carta, lado: int) -> CartaVisual:
		var visual := Pecas.carta_parada(qual)
		visual.scale = Vector2.ONE * CARTA
		visual.position = Vector2(lado * (_meia - 18 - CartaVisual.TAMANHO.x * CARTA / 2), 0) - CartaVisual.TAMANHO / 2
		add_child(visual)
		return visual

	func _draw() -> void:
		var fonte := get_theme_default_font()
		var area := Rect2(-_meia, -ALTO / 2, _meia * 2, ALTO)
		draw_style_box(Desenho.placa(Color(Desenho.NOITE, 0.96), 18, Desenho.LUZ, 5), area)
		Desenho.talhado(self, texto, Vector2(0, -41), 46, Desenho.OSSO, 7.5)
		for linha in [[frase, 18, _letra, Desenho.OSSO], [fim, 54, _letra + 4, Desenho.LUZ]]:
			var largura := fonte.get_string_size(linha[0], HORIZONTAL_ALIGNMENT_LEFT, -1, linha[2]).x
			draw_string(fonte, Vector2(-largura / 2, linha[1]), linha[0], HORIZONTAL_ALIGNMENT_LEFT, -1, linha[2], linha[3])

	func _desenhar_selo() -> void:
		selo.draw_circle(Vector2.ZERO, 36, Desenho.NOITE)
		selo.draw_circle(Vector2.ZERO, 31, Desenho.CORES[0])
		if resposta.tipo == Carta.Tipo.BLOQUEIO:
			for lado in [-1, 1]:
				selo.draw_line(Vector2(-14 * lado, -14), Vector2(14 * lado, 14), Desenho.OSSO, 8, true)
		else:  # a seta que faz a volta
			selo.draw_polyline(PackedVector2Array([Vector2(-12, 12), Vector2(6, 12), Vector2(14, 4), Vector2(14, -2), Vector2(6, -10), Vector2(-4, -10)]), Desenho.OSSO, 7, true)
			Desenho.poligono(selo, PackedVector2Array([Vector2(-20, -10), Vector2(-3, -23), Vector2(-3, 3)]), Desenho.OSSO)


## Contorno do dado que cresce e some quando a carta bate na mesa.
class Onda extends Control:
	var cor := Color.WHITE
	var raio := 140.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var movimento := create_tween()
		movimento.tween_method(_crescer, 140.0, 250.0, 0.6).set_ease(Tween.EASE_OUT)
		movimento.parallel().tween_property(self, "modulate:a", 0.0, 0.6)
		movimento.tween_callback(queue_free)

	func _crescer(novo: float) -> void:
		raio = novo
		queue_redraw()

	func _draw() -> void:
		var pontos := PackedVector2Array()
		for i in 7:
			pontos.append(Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * raio)
		draw_polyline(pontos, cor, 6, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3  # acima das cartas e abaixo das janelas


## Avisos pedidos no mesmo instante aparecem juntos, um embaixo do outro.
## Com "dado", um D20 rola na cor da carta antes de mostrar o texto e a cor final.
## Os avisos do mesmo grupo ficam um embaixo do outro. Um grupo maior só aparece, pela espera, depois que o menor saiu.
func avisar(texto: String, detalhe: String, cor: Color, dado := 0, espera := 0.0, cor_final := cor, surpresa := true, grupo := 0) -> void:
	esperando.append([texto, detalhe, cor, dado, espera, cor_final, surpresa, grupo])
	if esperando.size() == 1:
		_lancar.call_deferred()


## O aviso de uma resposta fica sozinho no meio. Os outros da mesma cena vêm depois dele, no mesmo lugar.
func reagir(texto: String, frase: String, fim: String, carta: Carta, resposta: Carta, espera: float) -> void:
	esperando.append([texto, frase, fim, carta, resposta, espera])
	if esperando.size() == 1:
		_lancar.call_deferred()


func _lancar() -> void:
	if esperando.is_empty():
		return
	for velho in avisos:
		if is_instance_valid(velho):
			velho.sair()
	avisos = []
	for pedido in esperando.filter(func(e): return e[3] is Carta):
		var reacao := Reacao.new()
		reacao.texto = pedido[0]
		reacao.frase = pedido[1]
		reacao.fim = pedido[2]
		reacao.carta = pedido[3]
		reacao.resposta = pedido[4]
		reacao.espera = pedido[5]
		reacao.position = Vector2(size.x / 2, meio)
		add_child(reacao)
		avisos.append(reacao)
	esperando = esperando.filter(func(e): return not e[3] is Carta)
	for i in esperando.size():
		var juntos := esperando.filter(func(e): return e[7] == esperando[i][7])
		var faixa := Faixa.new()
		faixa.texto = esperando[i][0]
		faixa.detalhe = esperando[i][1]
		faixa.cor = esperando[i][2]
		faixa.dado = esperando[i][3]
		faixa.espera = esperando[i][4]
		faixa.cor_final = esperando[i][5]
		faixa.surpresa = esperando[i][6]
		faixa.position = Vector2(size.x / 2, meio + (juntos.find(esperando[i]) - (juntos.size() - 1) / 2.0) * LINHA)
		if faixa.surpresa and faixa.dado == Numeros.SUCESSO:
			faixa.virou.connect(_faiscas.bind(faixa.position, Desenho.LUZ))
		elif faixa.surpresa and faixa.dado == Numeros.FALHA:
			faixa.virou.connect(_cacos.bind(faixa.position))
		add_child(faixa)
		avisos.append(faixa)
	esperando = []


func bater(centro: Vector2, cor: Color, especial: bool) -> void:
	var onda := Onda.new()
	onda.cor = cor
	onda.position = centro
	add_child(onda)
	if especial:
		_faiscas(centro, cor.lightened(0.25))


func _faiscas(centro: Vector2, cor: Color) -> void:
	var faiscas := _particulas(26, 0.8, cor)
	faiscas.position = centro
	faiscas.explosiveness = 1.0
	faiscas.spread = 180
	faiscas.initial_velocity_min = 200
	faiscas.initial_velocity_max = 420
	faiscas.gravity = Vector2(0, 400)
	faiscas.emitting = true


## Azul para a energia; roxo para quem tem energia roxa, e aí só o 1 é uma surpresa.
func rolar_vez(numero: int, lugar: Vector2, roxo: bool) -> void:
	var dadinho := Dadinho.new()
	dadinho.dado = numero
	if roxo:
		dadinho.cor = Desenho.ROXO.darkened(0.15)
		dadinho.cor_final = dadinho.cor
	if numero == Numeros.FALHA:
		dadinho.cor_final = Desenho.ESTANHO.darkened(0.25)
	elif numero == Numeros.SUCESSO and not roxo:
		dadinho.cor_final = Desenho.LATAO
	dadinho.position = lugar
	add_child(dadinho)


## O dado de cada um no começo da partida. Dourado e sem surpresas: o 20 e o 1 aqui são só números.
## Na lista, com um jogador em cada linha, os dados são menores.
func rolar_ordem(numero: int, lugar: Vector2, raio := 34.0) -> void:
	var dadinho := Dadinho.new()
	dadinho.dado = numero
	dadinho.cor = Desenho.LATAO
	dadinho.cor_final = Desenho.LATAO
	dadinho.fica = Ritmo.LER_ORDEM
	dadinho.position = lugar
	dadinho.raio = raio
	add_child(dadinho)


## Pedaços do dado rachado, que caem.
func _cacos(centro: Vector2) -> void:
	var cacos := _particulas(18, 0.9, Desenho.ESTANHO)
	cacos.position = centro
	cacos.explosiveness = 1.0
	cacos.direction = Vector2.UP
	cacos.spread = 80
	cacos.initial_velocity_min = 90
	cacos.initial_velocity_max = 260
	cacos.gravity = Vector2(0, 900)
	cacos.emitting = true


func contar(texto: String, cor: Color, emblema: int, lugar: Vector2, espera: float) -> void:
	var saldo := Saldo.new()
	saldo.texto = texto
	saldo.cor = cor
	saldo.emblema = emblema
	saldo.espera = espera
	saldo.position = lugar
	add_child(saldo)


## Papel picado nas quatro cores, por cima da janela de vitória.
func festejar() -> void:
	for cor in 4:
		var papel := _particulas(30, 2.6, Desenho.CORES[cor])
		papel.z_index = 3
		papel.position = Vector2(size.x / 2, -30)
		papel.explosiveness = 0.3
		papel.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		papel.emission_rect_extents = Vector2(size.x / 2, 10)
		papel.direction = Vector2.DOWN
		papel.spread = 25
		papel.initial_velocity_min = 80
		papel.initial_velocity_max = 220
		papel.gravity = Vector2(0, 180)
		papel.emitting = true


func _particulas(quantidade: int, duracao: float, cor: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = quantidade
	p.lifetime = duracao
	p.color = cor
	p.scale_amount_min = 6
	p.scale_amount_max = 13
	p.angle_max = 90
	p.angular_velocity_min = -300
	p.angular_velocity_max = 300
	p.finished.connect(p.queue_free)
	add_child(p)
	return p


## Balança quem foi atingido.
func sacudir(no: Control, espera := 0.0) -> void:
	no.pivot_offset = no.size / 2 if no.size.y > 0 else no.pivot_offset
	var movimento := no.create_tween()
	movimento.tween_interval(espera)
	for graus in [5, -5, 4, -3, 2, 0]:
		movimento.tween_property(no, "rotation_degrees", float(graus), 0.09).set_trans(Tween.TRANS_SINE)


## Treme a tela toda, bem de leve.
func tremer(tela: Control, espera := 0.0) -> void:
	var movimento := create_tween()
	movimento.tween_interval(espera)
	for lugar in [Vector2(9, -5), Vector2(-8, 5), Vector2(6, 4), Vector2(-4, -3), Vector2.ZERO]:
		movimento.tween_property(tela, "position", lugar, 0.07)


## Os lugares vêm em coordenadas da janela, e a tela pode estar tremendo.
func voar_cristal(cor: Color, sai: bool, espera: float, de: Callable, ate: Callable) -> void:
	var cristal := Cristal.new()
	cristal.cor = cor
	cristal.sai = sai
	cristal.espera = espera
	cristal.de = _aqui.bind(de)
	cristal.ate = _aqui.bind(ate)
	add_child(cristal)


func estourar_cristal(cor: Color, espera: float, lugar: Callable) -> void:
	var estouro := Estouro.new()
	estouro.cor = cor
	estouro.espera = espera
	estouro.lugar = _aqui.bind(lugar)
	add_child(estouro)


func _aqui(lugar: Callable) -> Rect2:
	return get_global_transform().affine_inverse() * (lugar.call() as Rect2)


## Os de uma cena que já passou.
func tirar_cristais() -> void:
	for filho in get_children():
		if filho is Cristal or filho is Estouro:
			remove_child(filho)
			filho.queue_free()


## O dado grande que dá energia: o primeiro da cena ou, para a roxa, o último.
func lugar_do_dado(roxo: bool) -> Rect2:
	var dados := avisos.filter(func(a): return is_instance_valid(a) and a is Faixa and a.dado > 0)
	var centro := Vector2(size.x / 2, meio)
	if not dados.is_empty():
		var qual: Faixa = dados[-1 if roxo else 0]
		centro = qual.position + qual.centro_do_dado
	return get_global_transform() * Rect2(centro - Cristal.TAMANHO / 2, Cristal.TAMANHO)


func limpar() -> void:
	esperando = []
	avisos = []
	for filho in get_children():
		filho.queue_free()

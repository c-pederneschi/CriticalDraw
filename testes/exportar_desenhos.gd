extends Node
## Salva em PNG tudo o que o jogo desenha, para servir de modelo a quem vai desenhar à mão.
## Uso: node testes/exportar_desenhos.js

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Retratos := preload("res://scripts/retratos.gd")
const Brilho := preload("res://scripts/brilho.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Efeitos := preload("res://scripts/efeitos.gd")
const Barras := preload("res://scripts/barras.gd")
const Arte := preload("res://scripts/arte.gd")
const ESCALA := 4.0
const NOMES_COR := ["vermelha", "azul", "verde", "amarela"]
const EMBLEMAS := ["chama", "lua", "folha", "raio", "coringa"]
const TELA := Vector2(1280, 720)

var destino := ""


## Uma carta sem sombra nem contorno. "parte" deixa só o fundo ou só o símbolo.
class Limpa extends CartaVisual:
	var parte := ""

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, TAMANHO)
		if parte == "simbolo":
			_simbolo(area.get_center(), 90, 14)
			return
		_placa(area, Desenho.LATAO if virada else Desenho.OSSO, CORTE)
		if parte == "fundo":
			var cor: Color = Desenho.CORES[carta.cor]
			_placa(area.grow(-5), cor, CORTE - 3)
			_textura(cor.darkened(0.16))
		else:
			_pintar(area)


class Quadro extends Control:
	var pintor: Callable

	func _draw() -> void:
		pintor.call(self)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("destino="):
			destino = arg.trim_prefix("destino=")
	TranslationServer.set_locale("pt")
	await _cartas()
	await _pecas()
	await _avisos()
	await _telas()
	await _mapas()
	print("EXPORTADO")
	get_tree().quit()


## Tira a foto de um nó, com fundo transparente.
func _salvar(nome: String, tamanho: Vector2, no: Node, escala := ESCALA, centro := false) -> void:
	var janela := SubViewport.new()
	janela.size = Vector2i(tamanho * escala)
	janela.transparent_bg = true
	janela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(janela)
	janela.canvas_transform = Transform2D(0, Vector2(escala, escala), 0, tamanho / 2 * escala if centro else Vector2.ZERO)
	janela.add_child(no)
	if no.has_method("sair"):  # aviso: congela no momento em que está aberto
		no.movimento.kill()
		no.modulate.a = 1.0
		no.scale = Vector2.ONE
		no.giro = 0.0
		no.face = no.dado
		no.mostrou = true
		no.abertura = 1.0
		no.queue_redraw()
	# A janela mistura as beiradas com preto: esta segunda passagem desfaz isso.
	var limpa := SubViewport.new()
	limpa.size = janela.size
	limpa.transparent_bg = true
	limpa.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(limpa)
	var copia := TextureRect.new()
	copia.texture = janela.get_texture()
	copia.material = ShaderMaterial.new()
	copia.material.shader = Shader.new()
	copia.material.shader.code = "shader_type canvas_item; render_mode blend_disabled; void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(c.rgb / max(c.a, 0.004), c.a); }"
	limpa.add_child(copia)
	for i in 3:
		await RenderingServer.frame_post_draw
	_gravar(nome, limpa.get_texture().get_image())
	janela.queue_free()
	limpa.queue_free()


func _gravar(nome: String, imagem: Image) -> void:
	var caminho := destino.path_join(nome + ".png")
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	imagem.convert(Image.FORMAT_RGBA8)
	var erro := imagem.save_png(caminho)
	if erro != OK:
		push_error("não salvou " + caminho)


func _pintar(nome: String, tamanho: Vector2, pintor: Callable, escala := ESCALA) -> void:
	var quadro := Quadro.new()
	quadro.pintor = pintor
	await _salvar(nome, tamanho, quadro, escala, true)


func _limpa(carta: Carta, parte := "", virada := false) -> Limpa:
	var visual := Limpa.new()
	visual.parte = parte
	visual.configurar(carta, virada)
	return visual


func _cartas() -> void:
	Retratos.folha = null
	var acoes := {Carta.Tipo.MAIS_DOIS: "mais-2", Carta.Tipo.MENOS_DOIS: "menos-2", Carta.Tipo.BLOQUEIO: "block", Carta.Tipo.INVERTER: "reverse"}
	for i in Retratos.TOTAL - 1:
		var carta: Carta = Retratos._carta(i)
		var nome := "coringa" if carta.tipo == Carta.Tipo.CORINGA else ("coringa-mais-4" if carta.tipo == Carta.Tipo.MAIS_QUATRO else "coringa-menos-4")
		if not carta.eh_coringa():
			nome = "%s-%s" % [NOMES_COR[carta.cor], str(carta.numero) if carta.tipo == Carta.Tipo.NUMERO else acoes[carta.tipo]]
		await _salvar("cartas/" + nome, CartaVisual.TAMANHO, _limpa(carta))
	await _salvar("cartas/verso", CartaVisual.TAMANHO, _limpa(null, "", true))
	for cor in 5:
		await _salvar("partes-da-carta/fundo-" + (NOMES_COR + ["coringa"])[cor], CartaVisual.TAMANHO, _limpa(Carta.new(cor, Carta.Tipo.NUMERO, 0), "fundo"))
	for tipo in [Carta.Tipo.BLOQUEIO, Carta.Tipo.INVERTER]:
		await _salvar("partes-da-carta/simbolo-" + acoes[tipo], CartaVisual.TAMANHO, _limpa(Carta.new(0, tipo), "simbolo"))


func _pecas() -> void:
	for letra in "0123456789+-":
		var nome: String = {"+": "mais", "-": "menos"}.get(letra, letra)
		await _pintar("numeros/" + nome, Vector2(90, 140), func(q): Desenho.talhado(q, letra, Vector2.ZERO, 90, Desenho.OSSO, 14))
	for i in 5:
		await _pintar("emblemas/" + EMBLEMAS[i], Vector2(100, 100), func(q): Desenho.emblema(q, i, Vector2.ZERO, 44, Desenho.OSSO))
	for i in 4:
		await _pintar("dados/dado-" + ["vermelho", "azul", "verde", "amarelo"][i], Vector2(320, 320), func(q): Desenho.dado(q, Vector2.ZERO, 150, [Desenho.CORES[i]], Desenho.NOITE, 2.7))
	await _pintar("dados/dado-sucesso", Vector2(320, 320), func(q): Desenho.dado(q, Vector2.ZERO, 150, [Desenho.LATAO], Desenho.NOITE, 4))
	await _pintar("dados/dado-falha", Vector2(320, 320), func(q):
		Desenho.dado(q, Vector2.ZERO, 150, [Desenho.ESTANHO.darkened(0.25)], Desenho.NOITE, 4)
		q.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * 150 / 66)
		q.draw_polyline(PackedVector2Array([Vector2(-20, -58), Vector2(-30, -34), Vector2(-14, -22), Vector2(-34, 4), Vector2(-22, 22), Vector2(-36, 44)]), Desenho.NOITE, 4)
		q.draw_polyline(PackedVector2Array([Vector2(52, -22), Vector2(32, -8), Vector2(42, 10), Vector2(24, 30)]), Desenho.NOITE, 3))
	await _pintar("dados/dado-mana", Vector2(80, 80), func(q): Desenho.dado(q, Vector2.ZERO, 34, [Desenho.CORES[1].lightened(0.1)], Desenho.NOITE, 2.0))
	await _pintar("dados/dado-derrota", Vector2(320, 320), func(q): Desenho.dado(q, Vector2.ZERO, 150, [Desenho.AMEIXA], Desenho.NOITE, 2.7))
	var c := Desenho.CORES
	await _pintar("dados/dado-da-capa", Vector2(330, 330), func(q): Desenho.dado(q, Vector2.ZERO, 155, [Desenho.AMEIXA, c[1], c[1], c[1], c[2], c[2], c[2], c[3], c[3], c[0]], Desenho.NOITE, 2.8))
	var brilho := Brilho.new()
	brilho.position = Vector2(24, 24)
	await _salvar("efeitos/brilho-azul", CartaVisual.TAMANHO + Vector2(48, 48), brilho)
	await _pintar("efeitos/onda", Vector2(320, 320), func(q):
		var pontos := PackedVector2Array()
		for i in 7:
			pontos.append(Vector2.from_angle(deg_to_rad(-90 + 60 * i)) * 145)
		q.draw_polyline(pontos, Desenho.OSSO, 6, true))
	await _pintar("efeitos/seta-do-sentido", Vector2(40, 40), func(q): q.draw_polyline(PackedVector2Array([Vector2(-6, -9), Vector2(6, 0), Vector2(-6, 9)]), Desenho.ESTANHO, 4, true))
	for i in 4:
		await _pintar("efeitos/papel-picado-" + ["vermelho", "azul", "verde", "amarelo"][i], Vector2(16, 16), func(q): q.draw_rect(Rect2(-6, -6, 12, 12), c[i]))
	await _pintar("efeitos/faisca", Vector2(16, 16), func(q): q.draw_rect(Rect2(-6, -6, 12, 12), Desenho.LUZ))
	await _pintar("efeitos/caco", Vector2(16, 16), func(q): q.draw_rect(Rect2(-6, -6, 12, 12), Desenho.ESTANHO))
	await _pintar("paineis/jogador", Vector2(250, 120), func(q): q.draw_style_box(Desenho.placa(Desenho.NOITE, 14, Desenho.PEDRA_CLARA, 3), Rect2(-125, -60, 250, 120)))
	await _pintar("paineis/jogador-da-vez", Vector2(250, 120), func(q): q.draw_style_box(Desenho.placa(Desenho.NOITE, 14, Desenho.LUZ, 4), Rect2(-125, -60, 250, 120)))
	await _pintar("paineis/jogador-ultima-carta", Vector2(250, 120), func(q): q.draw_style_box(Desenho.placa(Desenho.NOITE, 14, c[0], 4), Rect2(-125, -60, 250, 120)))
	await _pintar("paineis/cartinha", Vector2(25, 36), func(q): q.draw_style_box(Desenho.placa(Desenho.AMEIXA, 5, Desenho.LATAO, 2), Rect2(-12.5, -18, 25, 36)))
	var barras := Barras.new()
	barras.valores = [0.8, 1.0, 0.3, 0.3]
	barras.size = Vector2(220, 33)
	await _salvar("paineis/barras", Vector2(220, 36), barras)
	var titulo := Arte.new("titulo", Vector2(Desenho.largura_talhada("CRITICALDRAW", 66) + 12, 92))
	titulo.texto = "CRITICALDRAW"
	await _salvar("titulo/criticaldraw", titulo.size, titulo)


func _avisos() -> void:
	var c := Desenho.CORES
	for dados in [["draw", "DRAW", Desenho.LATAO], ["last-card", "LAST CARD", Desenho.LUZ], ["mais-2", "+2", c[1]], ["mais-4", "+4", c[4].lightened(0.3)], ["menos-2", "-2", c[1]], ["menos-4", "-4", c[4].lightened(0.3)], ["mao-nova", "+7", Desenho.LATAO], ["break", "BREAK", c[3]],
			["ko", "KO", c[0]], ["block", "BLOCK", c[2]], ["reverse", "REVERSE", c[1]], ["skip", "SKIP", Desenho.ESTANHO], ["combo", "COMBO", Desenho.ROXO.darkened(0.15)]]:
		var faixa := Efeitos.Faixa.new()
		faixa.texto = dados[1]
		faixa.cor = dados[2]
		faixa.cor_final = dados[2]
		await _salvar("avisos/" + dados[0], Vector2(560, 120), faixa, 2.0, true)
	for dados in [["dado-dano", "14+7", c[0], 14], ["dado-energia", "14+7", c[1], 14], ["dado-vida", "14+7", c[2], 14], ["dado-escudo", "14+7", c[3], 14],
			["dado-sucesso", "SUCESSO", Desenho.LATAO, 20], ["dado-falha", "FALHA", Desenho.ESTANHO.darkened(0.25), 1]]:
		var faixa := Efeitos.Faixa.new()
		faixa.texto = dados[1]
		faixa.cor = dados[2]
		faixa.cor_final = dados[2]
		faixa.dado = dados[3]
		await _salvar("avisos/" + dados[0], Vector2(560, 160), faixa, 2.0, true)


func _foto(nome: String, espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	imagem.convert(Image.FORMAT_RGB8)
	_gravar("telas/" + nome, imagem)


## Fotos do jogo inteiro, para ver onde cada desenho aparece.
func _telas() -> void:
	var tela = load("res://main.tscn").instantiate()
	tela.conta.arquivo = "user://teste_conta.cfg"
	add_child(tela)
	await _foto("menu", 1.5)
	tela.pausa = 60.0
	for total in [3, 7]:
		tela.nova_partida(total, "critical", {})
		tela.partida += 1
		var r = tela.regras
		var sete := Carta.new(0, Carta.Tipo.NUMERO, 7)
		r.maos[0] = [sete, Carta.new(1, Carta.Tipo.NUMERO, 6), Carta.new(1, Carta.Tipo.MAIS_DOIS), Carta.new(2, Carta.Tipo.BLOQUEIO), Carta.new(3, Carta.Tipo.INVERTER), Carta.new(4, Carta.Tipo.CORINGA), Carta.new(4, Carta.Tipo.MAIS_QUATRO)]
		r.descarte = [Carta.new(3, Carta.Tipo.NUMERO, 5), Carta.new(0, Carta.Tipo.NUMERO, 5)]
		r.cor_ativa = 0
		r.vez = 0
		r.falta_rolar = false
		for j in total + 1:
			r.vida[j] = 40 - j * 4
			r.energia[j] = 40 - j * 3
			r.escudo[j] = j * 5
		tela.comprando = false
		tela.atualizar()
		await _foto("partida-%d-jogadores" % (total + 1), 4.0)
		if total == 3:
			tela.janelas.oferecer_efeito(sete, 0)
			await _foto("escolher-alvo", 0.8)
			tela.voltar()
			tela.efeitos.avisar("14+7", "Bia levou 21 de dano", Desenho.CORES[0], 14, 0.0)
			await _foto("aviso-com-dado", 2.6)
			r.vencedor = 0
			tela.janelas.abrir_fim()
			await _foto("vitoria", 2.0)
			tela.janelas.fechar_camada()
			tela.efeitos.limpar()
			r.vencedor = 1
			tela.janelas.abrir_fim()
			await _foto("derrota", 2.0)
			tela.janelas.fechar_camada()
	# O tampo da mesa sozinho.
	for no in tela.get_children():
		if no is CanvasItem:
			no.visible = false
	await _foto("fundo-da-mesa", 0.3)
	tela.queue_free()


## Uma folha por pasta, com cada desenho e o nome do arquivo.
func _mapas() -> void:
	for pasta in DirAccess.get_directories_at(destino):
		if pasta == "mapas":
			continue
		var arquivos := Array(DirAccess.get_files_at(destino.path_join(pasta))).filter(func(a): return a.ends_with(".png"))
		var casa := Vector2(180, 250) if pasta in ["cartas", "partes-da-carta"] else (Vector2(420, 260) if pasta in ["telas", "avisos", "titulo", "paineis"] else Vector2(200, 230))
		var colunas := 13 if pasta == "cartas" else mini(arquivos.size(), 4 if casa.x > 400 else 6)
		var folha := SubViewport.new()
		folha.size = Vector2i(casa * Vector2(colunas, ceili(float(arquivos.size()) / colunas)))
		folha.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(folha)
		var fundo := ColorRect.new()
		fundo.color = Color("6c7a7d")
		fundo.size = folha.size
		folha.add_child(fundo)
		for i in arquivos.size():
			var canto := Vector2(i % colunas, i / colunas) * casa
			var figura := TextureRect.new()
			var imagem := Image.load_from_file(destino.path_join(pasta).path_join(arquivos[i]))
			imagem.generate_mipmaps()
			figura.texture = ImageTexture.create_from_image(imagem)
			figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			figura.position = canto + Vector2(10, 10)
			figura.size = casa - Vector2(20, 50)
			folha.add_child(figura)
			var nome := Label.new()
			nome.text = arquivos[i].trim_suffix(".png")
			nome.add_theme_font_size_override("font_size", 17)
			nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nome.position = canto + Vector2(0, casa.y - 34)
			nome.size = Vector2(casa.x, 28)
			folha.add_child(nome)
		for i in 3:
			await RenderingServer.frame_post_draw
		var pronta := folha.get_texture().get_image()
		pronta.convert(Image.FORMAT_RGB8)
		_gravar("mapas/" + pasta, pronta)
		folha.queue_free()

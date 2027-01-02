extends Control
## O brilho em volta da carta, azul ou, no combo, roxo: pulsa devagar, com duas luzes correndo.
## Quem anima é a placa de vídeo. O jogo desenha uma vez só, e por isso não pesa no celular.
## Se a placa de um aparelho não conseguir pintar a luz: o contorno de baixo é um desenho comum, que
## aparece sempre, e "sem_luz" liga uma reserva, também comum, que pulsa.

const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const CARTA := Vector2(112, 160)
const FORA := 24.0  # até onde a luz chega
const DENTRO := 16.0  # a carta cobre o resto

# Só contas simples, sem listas nem dFdx, que podem falhar em algumas placas de celular.
const CODIGO := "
shader_type canvas_item;

uniform vec3 mana : source_color;
uniform float volta;
uniform float pulsar;
const vec2 MEIO = vec2(56.0, 80.0);
varying vec2 lugar;
varying float pulso;
varying float agora;

void vertex() {
	lugar = VERTEX - MEIO;
	pulso = 0.5 + 0.5 * sin(TIME * TAU / pulsar);
	agora = TIME / volta;
}

// Distância até uma placa de cantos cortados. Dentro dela é negativa.
float placa(vec2 p, float cresce, float corte) {
	vec2 b = MEIO + cresce;
	p = abs(p);
	return max(max(p.x - b.x, p.y - b.y), (p.x + p.y - b.x - b.y + corte) * 0.7071);
}

// Anda por um lado do contorno. Guarda em achado a menor distância e quanto já andou até ela; em z, o total.
vec3 lado(vec3 achado, vec2 p, vec2 de, vec2 ate) {
	vec2 reta = ate - de;
	float tamanho = length(reta);
	float parte = clamp(dot(p - de, reta) / (tamanho * tamanho), 0.0, 1.0);
	float d = distance(p, de + reta * parte);
	if (d < achado.x) {
		achado.x = d;
		achado.y = achado.z + parte * tamanho;
	}
	achado.z += tamanho;
	return achado;
}

float cheio(float d) {
	return clamp(0.5 - d, 0.0, 1.0);
}

vec4 cobrir(vec4 fundo, vec3 cor, float forca) {
	return vec4(cor * forca, forca) + fundo * (1.0 - forca);
}

void fragment() {
	vec4 tudo = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float d = placa(lugar, mix(15.0, 20.0, pulso) - n * 2.8, 22.0 - n);
		tudo = cobrir(tudo, mana, (0.17 + n * 0.07) * mix(0.65, 1.15, pulso) * cheio(d));
	}
	tudo = cobrir(tudo, mana, cheio(placa(lugar, 5.0, 15.0)));
	// As luzes correm por este contorno. Acha o ponto mais perto e quanto da volta já passou nele.
	vec2 b = MEIO + 6.0;
	vec2 c = b - 17.0;
	vec3 achado = vec3(1000.0, 0.0, 0.0);
	achado = lado(achado, lugar, vec2(-c.x, -b.y), vec2(c.x, -b.y));
	achado = lado(achado, lugar, vec2(c.x, -b.y), vec2(b.x, -c.y));
	achado = lado(achado, lugar, vec2(b.x, -c.y), vec2(b.x, c.y));
	achado = lado(achado, lugar, vec2(b.x, c.y), vec2(c.x, b.y));
	achado = lado(achado, lugar, vec2(c.x, b.y), vec2(-c.x, b.y));
	achado = lado(achado, lugar, vec2(-c.x, b.y), vec2(-b.x, c.y));
	achado = lado(achado, lugar, vec2(-b.x, c.y), vec2(-b.x, -c.y));
	achado = lado(achado, lugar, vec2(-b.x, -c.y), vec2(-c.x, -b.y));
	float luz = pow(max(1.0 - fract((agora - achado.y / achado.z) * 2.0), 0.0), 4.0);  // forte na ponta, com uma cauda
	tudo = cobrir(tudo, mix(mana, vec3(1.0), 0.4), luz * 0.55 * cheio(achado.x - 6.5));
	tudo = cobrir(tudo, vec3(1.0), luz * cheio(achado.x - 2.25));
	COLOR = vec4(tudo.rgb / max(tudo.a, 0.001), tudo.a);
}
"

static var tintas := {}  # uma para cada cor, a mesma em todas as cartas
static var sem_luz := false  # a placa de vídeo deste aparelho não pinta a luz

const FRACO := 0.28  # quanto aparece o brilho apagado

var cor: Color


## "fraco": o brilho apagado e parado das cartas que a mana paga, mas que não servem agora.
func _init(nova_cor := Desenho.MANA, fraco := false) -> void:
	cor = nova_cor
	size = CARTA
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	if fraco:
		modulate.a = FRACO
		add_child(_reserva(cor, false))
	else:
		add_child(_reserva(cor) if sem_luz else luz(cor))


## O contorno, que aparece em qualquer aparelho. Com a luz funcionando, ela o cobre por igual.
func _draw() -> void:
	draw_style_box(Desenho.placa(cor, 15), Rect2(Vector2.ZERO, CARTA).grow(5))


## A parte animada. Só a moldura: o meio fica escondido atrás da carta.
static func luz(qual: Color) -> Control:
	var nova := Control.new()
	nova.size = CARTA  # sem tamanho, o Godot pode pular o desenho
	nova.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nova.material = _tinta(qual)
	nova.draw.connect(func():
		var alto := FORA + DENTRO
		nova.draw_rect(Rect2(-FORA, -FORA, CARTA.x + FORA * 2, alto), Color.WHITE)
		nova.draw_rect(Rect2(-FORA, CARTA.y - DENTRO, CARTA.x + FORA * 2, alto), Color.WHITE)
		nova.draw_rect(Rect2(-FORA, DENTRO, alto, CARTA.y - DENTRO * 2), Color.WHITE)
		nova.draw_rect(Rect2(CARTA.x - DENTRO, DENTRO, alto, CARTA.y - DENTRO * 2), Color.WHITE))
	return nova


static func _tinta(qual: Color) -> ShaderMaterial:
	if not tintas.has(qual):
		var tinta := ShaderMaterial.new()
		if tintas.is_empty():
			tinta.shader = Shader.new()
			tinta.shader.code = CODIGO
		else:
			tinta.shader = tintas.values()[0].shader
		tinta.set_shader_parameter("mana", qual)
		tinta.set_shader_parameter("volta", Ritmo.VOLTA)
		tinta.set_shader_parameter("pulsar", Ritmo.PULSO)
		tintas[qual] = tinta
	return tintas[qual]


## A mesma luz em volta, sem programa próprio na placa: muda só a transparência, sem desenhar de novo.
static func _reserva(qual: Color, pulsa := true) -> Control:
	var nova := Control.new()
	nova.size = CARTA  # sem tamanho, o Godot pode pular o desenho
	nova.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nova.show_behind_parent = true
	nova.draw.connect(func():
		for i in 5:
			nova.draw_style_box(Desenho.placa(Color(qual, 0.2 + i * 0.08), 22 - i), Rect2(Vector2.ZERO, CARTA).grow(19.0 - i * 2.8)))
	if not pulsa:
		return nova
	nova.ready.connect(func():
		var pulsar := nova.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulsar.tween_property(nova, "modulate:a", 1.0, Ritmo.PULSO / 2).from(0.5)
		pulsar.tween_property(nova, "modulate:a", 0.5, Ritmo.PULSO / 2))
	return nova


## Pinta um pedacinho da luz e olha se a cor saiu. Chamada uma vez, antes de as cartas aparecerem.
static func conferir(onde: Node) -> void:
	var janela := SubViewport.new()
	janela.size = Vector2i(16, 16)
	janela.transparent_bg = true
	janela.disable_3d = true
	janela.render_target_update_mode = SubViewport.UPDATE_ONCE
	var amostra := luz(Desenho.MANA)
	amostra.position = Vector2(8 - CARTA.x / 2, 11)  # o meio da janela cai no contorno, acima da carta
	janela.add_child(amostra)
	onde.add_child(janela)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(janela):
		return
	var imagem := janela.get_texture().get_image()
	if imagem != null and not imagem.is_empty():
		var ponto := imagem.get_pixel(8, 8)
		sem_luz = ponto.a < 0.5 or ponto.b < 0.3
	janela.queue_free()

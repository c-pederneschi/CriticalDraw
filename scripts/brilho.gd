extends Control
## O brilho em volta da carta, azul ou, no combo, roxo: pulsa devagar, com duas luzes correndo.
## Quem anima é a placa de vídeo. O jogo desenha uma vez só, e por isso não pesa no celular.

const Desenho := preload("res://scripts/desenho.gd")
const Ritmo := preload("res://scripts/ritmo.gd")
const CARTA := Vector2(112, 160)
const FORA := 24.0  # até onde a luz chega
const DENTRO := 16.0  # a carta cobre o resto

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

vec4 cobrir(vec4 fundo, vec3 cor, float forca) {
	return vec4(cor * forca, forca) + fundo * (1.0 - forca);
}

void fragment() {
	float ponto = length(dFdx(lugar)) + 0.0001;
	vec4 tudo = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float d = placa(lugar, mix(15.0, 20.0, pulso) - n * 2.8, 22.0 - n);
		tudo = cobrir(tudo, mana, (0.17 + n * 0.07) * mix(0.65, 1.15, pulso) * clamp(0.5 - d / ponto, 0.0, 1.0));
	}
	tudo = cobrir(tudo, mana, clamp(0.5 - placa(lugar, 5.0, 15.0) / ponto, 0.0, 1.0));
	// As luzes correm por este contorno. Acha o ponto mais perto e quanto da volta já passou nele.
	vec2 b = MEIO + 6.0;
	vec2 cantos[9] = { vec2(17.0 - b.x, -b.y), vec2(b.x - 17.0, -b.y), vec2(b.x, 17.0 - b.y), vec2(b.x, b.y - 17.0),
		vec2(b.x - 17.0, b.y), vec2(17.0 - b.x, b.y), vec2(-b.x, b.y - 17.0), vec2(-b.x, 17.0 - b.y), vec2(17.0 - b.x, -b.y) };
	float longe = 1000.0;
	float andado = 0.0;
	float total = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 lado = cantos[i + 1] - cantos[i];
		float tamanho = length(lado);
		float parte = clamp(dot(lugar - cantos[i], lado) / (tamanho * tamanho), 0.0, 1.0);
		float d = distance(lugar, cantos[i] + lado * parte);
		if (d < longe) {
			longe = d;
			andado = total + parte * tamanho;
		}
		total += tamanho;
	}
	float luz = pow(1.0 - mod(agora - andado / total, 0.5) * 2.0, 4.0);  // forte na ponta, com uma cauda
	tudo = cobrir(tudo, mix(mana, vec3(1.0), 0.4), luz * 0.55 * clamp(0.5 - (longe - 6.5) / ponto, 0.0, 1.0));
	tudo = cobrir(tudo, vec3(1.0), luz * clamp(0.5 - (longe - 2.25) / ponto, 0.0, 1.0));
	COLOR = vec4(tudo.rgb / max(tudo.a, 0.001), tudo.a);
}
"

static var tintas := {}  # uma para cada cor, a mesma em todas as cartas


func _init(cor := Desenho.MANA) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	if not tintas.has(cor):
		var tinta := ShaderMaterial.new()
		if tintas.is_empty():
			tinta.shader = Shader.new()
			tinta.shader.code = CODIGO
		else:
			tinta.shader = tintas.values()[0].shader
		tinta.set_shader_parameter("mana", cor)
		tinta.set_shader_parameter("volta", Ritmo.VOLTA)
		tinta.set_shader_parameter("pulsar", Ritmo.PULSO)
		tintas[cor] = tinta
	material = tintas[cor]


## Só a moldura: o meio fica escondido atrás da carta.
func _draw() -> void:
	var alto := FORA + DENTRO
	draw_rect(Rect2(-FORA, -FORA, CARTA.x + FORA * 2, alto), Color.WHITE)
	draw_rect(Rect2(-FORA, CARTA.y - DENTRO, CARTA.x + FORA * 2, alto), Color.WHITE)
	draw_rect(Rect2(-FORA, DENTRO, alto, CARTA.y - DENTRO * 2), Color.WHITE)
	draw_rect(Rect2(CARTA.x - DENTRO, DENTRO, alto, CARTA.y - DENTRO * 2), Color.WHITE)

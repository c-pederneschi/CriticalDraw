extends Button
## Botão de tela cheia da versão de navegador: esconde o endereço e as barras.
## Em navegadores que não deixam, como o do iPhone, ele ensina a pôr o jogo na tela de início.

const Desenho := preload("res://scripts/desenho.gd")
const LADO := 72.0

## "": não precisa do botão (no programa, ou aberto pela tela de início). "pode" ou "ensina".
var jeito := _descobrir()
var cheia := false
var dica := Label.new()
var _some: Tween = null


func _init() -> void:
	custom_minimum_size = Vector2(LADO, LADO)
	size = custom_minimum_size
	z_index = 7  # acima do menu e do aviso de virar o aparelho
	focus_mode = Control.FOCUS_NONE  # o teclado já tem o F11
	dica.text = "TELA_CHEIA_DICA"
	dica.visible = false
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 24)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dica)
	pressed.connect(_trocar)


func _ready() -> void:
	var placa := Desenho.placa(Desenho.PEDRA_ESCURA, 14, Desenho.LATAO, 3, 20)
	placa.content_margin_top = 14
	placa.content_margin_bottom = 14
	dica.add_theme_stylebox_override("normal", placa)
	dica.size = Vector2(440, 0)
	dica.position = Vector2(LADO - 440, LADO + 10)
	atualizar()


static func _descobrir() -> String:
	if not OS.has_feature("web"):
		return ""
	var achado = JavaScriptBridge.eval("(document.fullscreenEnabled||document.webkitFullscreenEnabled)?'pode':(navigator.standalone||matchMedia('(display-mode: standalone)').matches)?'':'ensina'")
	return achado if achado is String else ""


## Também é chamado quando a tela muda de tamanho: dá para sair com Esc ou com o gesto de voltar.
func atualizar() -> void:
	if OS.has_feature("web") and jeito == "pode":
		cheia = bool(JavaScriptBridge.eval("!!(document.fullscreenElement||document.webkitFullscreenElement)"))
	tooltip_text = "TELA_CHEIA_SAIR" if cheia else "TELA_CHEIA"
	queue_redraw()


func _trocar() -> void:
	if dica.visible:
		_esconder()
		if jeito == "ensina":
			return
	elif jeito == "ensina":
		avisar("TELA_CHEIA_DICA")
		return
	var abrindo := not cheia
	# A página inteira, e não só o jogo: assim o teclado do celular continua funcionando.
	# Se o navegador recusar, tenta de novo só com o jogo. Em tela cheia, o Android também deixa travar o aparelho deitado.
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(()=>{const d=document,e=d.documentElement,c=d.getElementById('canvas');if(d.fullscreenElement||d.webkitFullscreenElement){(d.exitFullscreen||d.webkitExitFullscreen).call(d);return}const abrir=(x,o)=>{try{return Promise.resolve((x.requestFullscreen||x.webkitRequestFullscreen).call(x,o))}catch(f){return Promise.reject(f)}};abrir(e,{navigationUI:'hide'}).catch(()=>abrir(c)).then(()=>screen.orientation&&screen.orientation.lock&&screen.orientation.lock('landscape')).catch(()=>{})})()")
	await get_tree().create_timer(0.6).timeout
	atualizar()
	if not abrindo or not OS.has_feature("web"):
		return
	await get_tree().create_timer(1.0).timeout  # a tela pode estar virando
	atualizar()
	# Alguns navegadores, como o Opera do Android, recusam ou dizem que abriram e deixam as barras.
	if not cheia or bool(JavaScriptBridge.eval("innerHeight<screen.height*0.9")):
		avisar("TELA_CHEIA_FALHOU")


## Mostra uma frase embaixo do botão por alguns segundos.
func avisar(texto: String) -> void:
	_esconder()
	dica.text = texto
	dica.size = Vector2(440, 0)
	dica.visible = true
	_some = create_tween()
	_some.tween_interval(10.0)
	_some.tween_callback(dica.hide)


func _esconder() -> void:
	if _some != null:
		_some.kill()
	dica.visible = false


## Quatro cantos: para fora, abre; para dentro, fecha.
func _draw() -> void:
	var meio := size / 2 - Vector2(0, 2)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var lado := Vector2(x, y)
			var ponta: Vector2 = meio + lado * (7.0 if cheia else 17.0)
			var braco := 11.0 if cheia else -11.0
			draw_polyline(PackedVector2Array([ponta + Vector2(x * braco, 0), ponta, ponta + Vector2(0, y * braco)]), Desenho.OSSO, 4.5)

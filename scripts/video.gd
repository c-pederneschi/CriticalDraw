extends RefCounted
## Tela cheia e tamanho da janela, no computador. No navegador e no Android, quem cuida disso é o próprio aparelho.
## As escolhas ficam guardadas neste aparelho.

const Opcoes := preload("res://scripts/opcoes.gd")
const TAMANHOS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]

static var cheia := false
static var tamanho := Vector2i(1280, 720)


static func tem() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("mobile")


## Ao abrir o jogo. Quem nunca mexeu nisso continua com a janela comum.
static func carregar() -> void:
	if not tem() or DisplayServer.get_name() == "headless":
		return
	cheia = Opcoes.ler("video", "cheia", false)
	var guardado = Opcoes.ler("video", "tamanho", tamanho)
	tamanho = guardado if guardado in tamanhos() else TAMANHOS[1]
	if tamanho != TAMANHOS[1]:
		_aplicar_tamanho()
	if cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Só os que cabem neste monitor.
static func tamanhos() -> Array:
	var monitor := DisplayServer.screen_get_size()
	return TAMANHOS.filter(func(t): return t.x <= maxi(monitor.x, 1280) and t.y <= maxi(monitor.y, 720))


static func pode_mudar(quanto: int) -> bool:
	var qual := tamanhos().find(tamanho) + quanto
	return qual >= 0 and qual < tamanhos().size()


static func mudar_tamanho(quanto: int) -> void:
	if not pode_mudar(quanto):
		return
	tamanho = tamanhos()[tamanhos().find(tamanho) + quanto]
	Opcoes.guardar("video", "tamanho", tamanho)
	_aplicar_tamanho()


static func por_tela_cheia(valor: bool) -> void:
	cheia = valor
	Opcoes.guardar("video", "cheia", cheia)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	if not cheia:
		_aplicar_tamanho()


## A janela muda de tamanho e volta para o meio do monitor, sem esconder a barra do título.
static func _aplicar_tamanho() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(tamanho)
	var area := DisplayServer.screen_get_usable_rect()
	var lugar := area.position + (area.size - tamanho) / 2
	DisplayServer.window_set_position(Vector2i(maxi(lugar.x, area.position.x), maxi(lugar.y, area.position.y + 32)))

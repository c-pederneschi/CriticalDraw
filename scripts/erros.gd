extends Node
## Conta ao servidor os erros que acontecem no aparelho do jogador, para poderem ser corrigidos.
## Vai só o erro, a versão, o sistema, a placa de vídeo e a tela: nada diz quem é a pessoa.
## Só funciona no jogo publicado, não ao testar com o Godot. A urgência é decidida em servidor/erros.js.

const MAXIMO := 10  # erros diferentes por vez que o jogo abre

var site := ""  # endereço do servidor; vazio enquanto o jogo abre
var ligado := OS.has_feature("template")
var vistos := {}

var _ouvinte: Ouvinte = null
var _fila: Array = []
var _pedido: HTTPRequest = null


## O Godot chama isto em cada erro, às vezes de outra linha de execução: por isso o aviso fica para depois.
class Ouvinte extends Logger:
	var avisar: Callable

	func _log_error(funcao: String, arquivo: String, linha: int, codigo: String, motivo: String, _editor: bool, tipo: int, pilha: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_WARNING:
			return
		var texto := (motivo if motivo != "" else codigo) + "\n%s:%d %s" % [arquivo, linha, funcao]
		for parte in pilha:
			if not parte.is_empty():
				texto += "\n" + parte.format()
		avisar.call_deferred({ERROR_TYPE_SCRIPT: "jogo", ERROR_TYPE_SHADER: "visual"}.get(tipo, "motor"), texto)


func _ready() -> void:
	if ligado:
		ouvir()


func ouvir() -> void:
	_ouvinte = Ouvinte.new()
	_ouvinte.avisar = anotar
	OS.add_logger(_ouvinte)


func _exit_tree() -> void:
	if _ouvinte != null:
		OS.remove_logger(_ouvinte)
		_ouvinte = null


## Cada erro é enviado uma vez só, mesmo que se repita a cada quadro.
func anotar(tipo: String, texto: String) -> void:
	if not ligado or vistos.has(texto) or vistos.size() >= MAXIMO:
		return
	vistos[texto] = tipo
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.enviarErro&&window.enviarErro(%s,%s)" % [JSON.stringify(tipo), JSON.stringify(texto)])
		return
	_fila.append({
		"tipo": tipo,
		"texto": texto.left(1000),
		"versao": str(ProjectSettings.get_setting("application/config/version")),
		"navegador": OS.get_name() + " " + OS.get_version(),
		"placa": RenderingServer.get_video_adapter_name(),
		"tela": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
	})
	_enviar()


## Um de cada vez. Se não der certo, desiste: o jogo nunca espera por isto.
func _enviar() -> void:
	if _pedido != null:
		return
	_pedido = HTTPRequest.new()
	_pedido.timeout = 75.0  # o servidor grátis pode estar dormindo
	add_child(_pedido)
	await get_tree().process_frame  # no começo, o endereço ainda não chegou
	while not _fila.is_empty() and site != "":
		if _pedido.request(site + "/erro", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(_fila.pop_front())) == OK:
			await _pedido.request_completed
	_pedido.queue_free()
	_pedido = null

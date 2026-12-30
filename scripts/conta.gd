extends Node
## A conta desta pessoa. É opcional: sem ela, joga como convidado, e nada é guardado.
## Entra com uma chave única, que fica guardada neste aparelho. Veja servidor/contas.js.

signal mudou  # entrou, saiu ou excluiu a conta
signal respondeu(acao: String, motivo: String)  # o servidor respondeu. Motivo vazio: deu certo
signal demorando  # um servidor grátis pode levar 1 minuto para acordar

const Rede := preload("res://scripts/rede.gd")
const TAMANHO := 16
const DEMORA := 5.0
const MOTIVOS := ["IDADE", "NOME_RUIM", "NOME_USADO", "NAO_ACHEI", "MUITAS", "DESLIGADO"]

var em_breve := true  # troque para false quando as contas abrirem para todos
var servidor := ""  # endereço das salas, como em rede.gd
var arquivo := "user://conta.cfg"
var nome := ""  # vazio: convidado
var chave := ""
var ocupada := false  # esperando o servidor

var _pedido := HTTPRequest.new()
var _espera := Timer.new()


func _ready() -> void:
	_pedido.timeout = 75.0
	add_child(_pedido)
	_espera.one_shot = true
	_espera.timeout.connect(demorando.emit)
	add_child(_espera)
	var guardada := ConfigFile.new()
	if guardada.load(arquivo) == OK:
		nome = str(guardada.get_value("conta", "nome", ""))
		chave = ler_chave(str(guardada.get_value("conta", "chave", "")))
		if nome == "" or chave == "":
			nome = ""
			chave = ""


func ligada() -> bool:
	return nome != ""


## Só quem confirma ter 18 anos ou mais. O servidor também confere.
func criar(novo_nome: String, maior: bool) -> void:
	if maior:
		_pedir("criar", {"nome": novo_nome, "maior": true})
	else:
		respondeu.emit("criar", "IDADE")


func entrar(texto: String) -> void:
	var lida := ler_chave(texto)
	if lida == "":
		respondeu.emit("entrar", "NAO_ACHEI")
	else:
		_pedir("entrar", {"chave": lida})


## A conta pode ter sido excluída em outro aparelho.
func conferir() -> void:
	if ligada():
		_pedir("conferir", {"chave": chave})


## Só este aparelho esquece a conta. Ela continua existindo.
func sair() -> void:
	_guardar("", "")


func excluir() -> void:
	if ligada():
		_pedir("excluir", {"chave": chave})


## "k7px-m2qd..." vira "K7PXM2QD...". Devolve "" se não puder ser uma chave.
static func ler_chave(texto: String) -> String:
	var lida := ""
	for letra in texto.to_upper():
		if Rede.LETRAS.contains(letra):
			lida += letra
		elif not letra in [" ", "-", "\n", "\r", "\t"]:
			return ""
	return lida if lida.length() == TAMANHO else ""


## Com traços, para anotar: "K7PX-M2QD-9RTA-4HWN".
static func escrever_chave(lida: String) -> String:
	var partes := []
	for i in range(0, lida.length(), 4):
		partes.append(lida.substr(i, 4))
	return "-".join(partes)


## A página de privacidade fica no mesmo servidor.
func pagina_privacidade() -> String:
	return _site() + "/privacidade.html#" + TranslationServer.get_locale()


func _site() -> String:
	# ws://endereço/sala vira http://endereço
	return servidor.trim_suffix("/sala").replace("wss://", "https://").replace("ws://", "http://")


func _pedir(acao: String, dados: Dictionary) -> void:
	if ocupada:
		return
	ocupada = true
	_espera.start(DEMORA)
	var endereco := _site() + "/conta/" + ("entrar" if acao == "conferir" else acao)
	var texto := JSON.stringify(dados)
	var resposta := []
	if _pedido.request(endereco, ["Content-Type: application/json"], HTTPClient.METHOD_POST, texto) == OK:
		resposta = await _pedido.request_completed
	ocupada = false
	_espera.stop()
	var lida = JSON.parse_string(resposta[3].get_string_from_utf8()) if resposta.size() == 4 and resposta[0] == HTTPRequest.RESULT_SUCCESS else null
	var motivo := "ERRO"
	if lida is Dictionary:
		motivo = str(lida.get("motivo", ""))
		if motivo == "" and str(lida.get("nome", "")) == "":
			motivo = "ERRO"
		elif motivo != "" and not motivo in MOTIVOS:
			motivo = "ERRO"
	if motivo == "":
		match acao:
			"criar":
				_guardar(lida.nome, ler_chave(str(lida.get("chave", ""))))
			"entrar", "conferir":
				_guardar(lida.nome, dados.chave)
			"excluir":
				_guardar("", "")
	elif motivo == "NAO_ACHEI" and acao in ["conferir", "excluir"]:
		_guardar("", "")  # a conta já não existe
	respondeu.emit(acao, motivo)


func _guardar(novo_nome: String, nova_chave: String) -> void:
	nome = novo_nome
	chave = nova_chave
	if nome == "":
		if FileAccess.file_exists(arquivo):
			DirAccess.remove_absolute(arquivo)
	else:
		var guardada := ConfigFile.new()
		guardada.set_value("conta", "nome", nome)
		guardada.set_value("conta", "chave", chave)
		guardada.save(arquivo)
	mudou.emit()

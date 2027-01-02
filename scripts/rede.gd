extends Node
## Conexão entre os aparelhos, pelo servidor das salas (servidor/servidor.js).
## Quem cria a sala é o juiz: guarda a partida e atende os pedidos. O servidor só repassa as mensagens
## e guarda uma cópia da partida. Windows, Android e navegador se conectam do mesmo jeito.
## Quem cai tem 5 minutos para voltar: o jogo tenta sozinho e, se foi fechado, o menu oferece a volta.

signal entrou  # esta pessoa está na sala, pela primeira vez ou de volta
signal mudou  # alguém entrou, saiu, caiu, voltou ou marcou "Pronto"; também quando a conexão cai
signal comecar  # para o juiz: todos marcaram "Pronto"
signal restaurar(guardado: Dictionary)  # para o juiz que voltou: a partida que o servidor guardou
signal pediram(lugar: int, metodo: String, dados: Array)  # um convidado quer jogar
signal chegou(visao: Dictionary)  # o juiz mandou o que este convidado pode ver
signal demorando  # o servidor ainda não respondeu
signal caiu(motivo: String)  # não dá mais para continuar na sala

## Endereço do servidor publicado na internet. Vale para o programa; nos testes, use servidor=ws://127.0.0.1:8060/sala.
## A página do navegador usa o servidor de onde ela veio.
const SERVIDOR := "wss://criticaldraw.onrender.com/sala"
const VERSAO := 15  # mude quando as mensagens mudarem: versões diferentes não jogam juntas
const LETRAS := "23456789ABCDEFGHJKMNPQRSTVWXYZ"  # as mesmas do servidor
const VOLTAR_ATE := 300.0  # segundos para voltar, igual à ESPERA do servidor
const TENTATIVA_ATE := 10.0  # no Windows, o Godot não avisa quando não há servidor
const DEMORA := 5.0
const RESPOSTA_ATE := 12.0  # sem resposta ao sinal de vida, a conexão caiu
const SINAL := 4.0
const TENTAR := 1.5
const GUARDAR := 255

var servidor := _achar_servidor()
var arquivo := "user://sala.cfg"  # o lugar guardado, para voltar mesmo se o jogo fechar
var abrir_ate := 75.0  # segundos: um servidor grátis pode levar 1 minuto para acordar
var nome := ""  # o apelido desta pessoa. Vazio: aparece como "Jogador 1"
var ligada := false  # faz parte de uma sala, mesmo com a conexão caída
var conectada := false
var dono := false  # criou a sala
var comecou := false
var codigo := ""
var lugar := 0
var ajustes := {}  # configurações da sala, que todos veem: modo, alvo_livre, ajudar_outros e ajuste_custo
var pessoas: Array = []  # um por lugar: null (vazio) ou {"nome", "pronto", "falta", "mesa"}. Falta -1: está conectada

var _tomada: WebSocketPeer = null
var _pedido := {}  # o que dizer quando a conexão abrir
var _ficha := ""  # segredo que prova que é a mesma pessoa voltando
var _desde := 0.0  # quando começou a tentar
var _tentar_em := 0.0
var _abriu_em := 0.0  # quando começou a tentativa atual
var _avisou_demora := false
var _sinal_em := 0.0
var _sinal_sem_resposta := 0.0
var _contado_em := 0.0  # quando chegou a última contagem dos 5 minutos
var _guardado_em := 0.0


func criar(total: int, novos_ajustes: Dictionary) -> void:
	_comecar({"t": "criar", "versao": VERSAO, "vagas": total, "ajustes": novos_ajustes}.merged(_jogo()))


func entrar(novo_codigo: String) -> void:
	_comecar({"t": "entrar", "versao": VERSAO, "codigo": novo_codigo}.merged(_jogo()))


## No navegador, o servidor confere a versão do jogo antes de abrir a sala. Quem volta para uma partida
## não passa por isso, para não recarregar no meio dela. O programa de Windows não tem como se atualizar.
func _jogo() -> Dictionary:
	return {"jogo": ProjectSettings.get_setting("application/config/version")} if OS.has_feature("web") else {}


## A página está velha: recarrega e, se ia entrar em uma sala, continua de lá. Só tenta uma vez por versão;
## se não adiantar, segue com a que tem.
func _atualizar(versao: String) -> void:
	var recarregou = JavaScriptBridge.eval("!!(window.atualizarJogo&&window.atualizarJogo(%s,%s))" % [JSON.stringify(versao), JSON.stringify(_pedido.get("codigo", ""))]) if OS.has_feature("web") else false
	if recarregou:
		_soltar()
		return
	_pedido.erase("jogo")
	_falar(_pedido.merged({"nome": nome}))


## Volta para a sala em que esta pessoa estava quando o jogo fechou.
func voltar() -> void:
	var antes := lugar_guardado()
	if antes.is_empty():
		caiu.emit("MENU_REDE_PASSOU")
		return
	_comecar({"t": "entrar", "versao": VERSAO, "codigo": antes.codigo, "ficha": antes.ficha, "voltar": true})


## Sai de propósito: o lugar não fica guardado. Sem conexão o servidor não sabe da saída, e ainda dá para voltar.
func sair() -> void:
	if ligada and conectada:
		_falar({"t": "sair"})
		_esquecer()
	_soltar()


func pronto(valor: bool) -> void:
	_falar({"t": "pronto", "valor": valor})


## Só para quem criou, enquanto não marcou "Pronto".
func ajustar(total: int, novos_ajustes: Dictionary) -> void:
	_falar({"t": "ajustar", "vagas": total, "ajustes": novos_ajustes})


## Só vale na sala de espera. O servidor acerta nomes repetidos.
func renomear(novo: String) -> void:
	nome = novo
	if conectada:
		_falar({"t": "nome", "valor": nome})


## O apelido de cada lugar, ou "" para quem não escolheu e para as mesas, que não são jogadores.
func apelidos() -> Array:
	return pessoas.map(func(p): return "" if p == null or p.get("mesa", false) else str(p.get("nome", "")))


func eu_pronto() -> bool:
	return lugar < pessoas.size() and pessoas[lugar] != null and pessoas[lugar].pronto


## Este aparelho só mostra o jogo, sem jogar. Só na sala de espera, antes do "Pronto".
func virar_mesa(valor: bool) -> void:
	_falar({"t": "mesa", "valor": valor})


## Os lugares das mesas.
func mesas() -> Array:
	return range(pessoas.size()).filter(func(i): return pessoas[i] != null and pessoas[i].get("mesa", false))


## Quantos jogam, com o computador e sem as mesas.
func vagas() -> int:
	return pessoas.size() - mesas().size()


## A partida acabou: todos podem marcar "Pronto" para outra.
func terminar() -> void:
	_falar({"t": "fim"})


## Uma pessoa joga neste lugar? Quem caiu ainda conta, até acabar o tempo. Nos outros, joga o computador.
func pessoa(qual: int) -> bool:
	return qual < pessoas.size() and pessoas[qual] != null


## Segundos que faltam para essa pessoa perder o lugar, ou -1 se ela está conectada.
func falta(qual: int) -> int:
	if not conectada and qual == lugar:
		return maxi(0, ceili(VOLTAR_ATE - (_agora() - _desde)))
	if not pessoa(qual) or pessoas[qual].falta < 0:
		return -1
	return maxi(0, ceili(pessoas[qual].falta - (_agora() - _contado_em)))


## Dá para jogar agora? Sem quem criou a sala, ninguém confere as jogadas.
func pode_jogar() -> bool:
	return conectada and falta(0) < 0


func mostrar(qual: int, visao: Dictionary) -> void:
	_enviar(qual, visao)


func pedir(metodo: String, dados: Array) -> void:
	_enviar(0, [metodo, dados])


## O servidor guarda a partida, para o juiz continuar se cair.
func guardar(tudo: Dictionary) -> void:
	_enviar(GUARDAR, tudo)


## "ab 2-3" vira "AB23". Devolve "" se não puder ser um código.
static func ler_codigo(texto: String) -> String:
	texto = texto.to_upper().replace(" ", "").replace("-", "")
	if texto.length() != 4:
		return ""
	for letra in texto:
		if not LETRAS.contains(letra):
			return ""
	return texto


## O endereço que abre o jogo direto nesta sala: "wss://site/sala" vira "https://site/?sala=AB23".
func link() -> String:
	return "http" + servidor.trim_prefix("ws").trim_suffix("/sala") + "/?sala=" + codigo


## O código que veio no endereço da página, ou "". Sai do endereço, para recarregar não entrar de novo.
static func codigo_do_link() -> String:
	if not OS.has_feature("web"):
		return ""
	var achado = JavaScriptBridge.eval("(()=>{try{const u=new URL(location.href),s=u.searchParams.get('sala')||'';if(s){u.searchParams.delete('sala');history.replaceState(null,'',u)}return s}catch(e){return ''}})()")
	return str(achado) if achado != null else ""


# --- Conexão ---

func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _achar_servidor() -> String:
	if OS.has_feature("web"):
		var origem = JavaScriptBridge.eval("location.protocol.startsWith('http') ? location.origin.replace('http', 'ws') + '/sala' : ''")
		if origem is String and origem != "":
			return origem
	for opcao in OS.get_cmdline_user_args():
		if opcao.begins_with("servidor="):
			return opcao.trim_prefix("servidor=")
	return SERVIDOR


func _comecar(pedido: Dictionary) -> void:
	_soltar()
	_pedido = pedido
	_desde = _agora()
	_avisou_demora = false
	_conectar()


func _conectar() -> void:
	_tomada = WebSocketPeer.new()
	_tomada.inbound_buffer_size = 1 << 18
	_tomada.outbound_buffer_size = 1 << 18
	_abriu_em = _agora()
	_tentar_em = _abriu_em + TENTAR
	_sinal_em = 0.0
	_sinal_sem_resposta = 0.0
	if _tomada.connect_to_url(servidor) != OK:
		_tomada = null


func _soltar() -> void:
	if _tomada != null:
		_tomada.poll()  # a despedida ainda precisa sair
		_tomada.close()
		_tomada = null
	_pedido = {}
	ligada = false
	conectada = false
	dono = false
	comecou = false
	codigo = ""
	lugar = 0
	pessoas = []
	ajustes = {}


func _process(_tempo: float) -> void:
	if _pedido.is_empty():
		return
	var agora := _agora()
	if _tomada != null:
		var esta := _tomada
		esta.poll()
		if esta.get_ready_state() == WebSocketPeer.STATE_OPEN and _sinal_em < _desde:
			_sinal_em = agora
			_sinal_sem_resposta = 0.0
			_falar(_pedido.merged({"nome": nome}))
		while _tomada == esta and esta.get_available_packet_count() > 0:
			_receber(esta.get_packet(), esta.was_string_packet())
		if _tomada != esta:
			return  # uma mensagem encerrou ou trocou a conexão
		var estado := esta.get_ready_state()
		var travou := estado == WebSocketPeer.STATE_CONNECTING and agora - _abriu_em > TENTATIVA_ATE
		if estado == WebSocketPeer.STATE_CLOSED or travou or (_sinal_sem_resposta > 0.0 and agora - _sinal_sem_resposta > RESPOSTA_ATE):
			_tomada = null
			_perder()
			return
		if estado == WebSocketPeer.STATE_OPEN and agora - _sinal_em > SINAL:
			_sinal_em = agora
			if _sinal_sem_resposta == 0.0:
				_sinal_sem_resposta = agora
			_falar({"t": "oi"})
		if conectada and agora - _guardado_em > 30.0:
			_lembrar()
	elif agora >= _tentar_em:
		_conectar()
	if conectada:
		return
	if agora - _desde > (VOLTAR_ATE if ligada else abrir_ate):
		_desistir("MENU_REDE_PASSOU" if ligada else "MENU_REDE_SEM_SERVIDOR")
	elif not ligada and not _avisou_demora and agora - _desde > DEMORA:
		_avisou_demora = true
		demorando.emit()


func _perder() -> void:
	_tentar_em = _agora() + TENTAR
	if not conectada:
		return
	conectada = false
	_desde = _agora()
	# Na partida, só vale o mesmo lugar. Na sala de espera, serve qualquer um.
	_pedido = {"t": "entrar", "versao": VERSAO, "codigo": codigo, "ficha": _ficha, "voltar": comecou or dono, "mesa": mesas().has(lugar)}
	mudou.emit()


func _desistir(motivo: String) -> void:
	if motivo == "MENU_REDE_PASSOU" or ligada:
		_esquecer()
	_soltar()
	caiu.emit(motivo)


func _falar(mensagem: Dictionary) -> void:
	if _tomada != null and _tomada.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_tomada.send_text(JSON.stringify(mensagem))


## O primeiro byte diz para quem é. Só vão números, textos, listas e dicionários.
func _enviar(para: int, dados: Variant) -> void:
	if conectada and _tomada.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_tomada.send(PackedByteArray([para]) + var_to_bytes(dados), WebSocketPeer.WRITE_MODE_BINARY)


func _receber(pacote: PackedByteArray, eh_texto: bool) -> void:
	if not eh_texto:
		_receber_jogo(pacote[0], bytes_to_var(pacote.slice(1)))
		return
	var m = JSON.parse_string(pacote.get_string_from_utf8())
	if not m is Dictionary:
		return
	match m.get("t"):
		"oi":
			_sinal_sem_resposta = 0.0
		"dentro":
			ligada = true
			conectada = true
			codigo = m.codigo
			lugar = int(m.lugar)
			dono = lugar == 0
			comecou = m.comecou
			_ficha = m.ficha
			_lembrar()
			entrou.emit()
		"sala":
			comecou = m.comecou
			_contado_em = _agora()
			pessoas = m.pessoas
			ajustes = m.ajustes
			mudou.emit()
		"comecar":
			comecar.emit()
		"atualize":
			_atualizar(str(m.versao))
		"recusa":
			_desistir("MENU_REDE_" + str(m.motivo))
		"fechou":
			_desistir("MENU_REDE_FECHOU")
		"trocou":  # a mesma pessoa abriu o jogo em outro lugar, que agora vale
			_soltar()
			caiu.emit("MENU_REDE_TROCOU")


func _receber_jogo(de: int, dados: Variant) -> void:
	if dono and de == GUARDAR and dados is Dictionary:
		restaurar.emit(dados)
	elif dono and dados is Array and dados.size() == 2 and dados[0] is String and dados[1] is Array:
		pediram.emit(de, dados[0], dados[1])
	elif not dono and dados is Dictionary:
		chegou.emit(dados)


# --- Lugar guardado ---
# No navegador fica na página: cada aba tem o seu, e uma aba nova usa o último.

func _lembrar() -> void:
	_guardado_em = _agora()
	var texto := "%s %s %d" % [codigo, _ficha, int(Time.get_unix_time_from_system())]
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{for(const g of [sessionStorage,localStorage])g.setItem('criticaldraw_sala','%s')}catch(e){}" % texto)
		return
	var guardado := ConfigFile.new()
	guardado.set_value("sala", "lugar", texto)
	guardado.save(arquivo)


func _esquecer() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{const m=sessionStorage.getItem('criticaldraw_sala');sessionStorage.removeItem('criticaldraw_sala');if(localStorage.getItem('criticaldraw_sala')===m)localStorage.removeItem('criticaldraw_sala')}catch(e){}")
	elif lugar_guardado().get("ficha", _ficha) == _ficha and FileAccess.file_exists(arquivo):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))


## {"codigo", "ficha"} se ainda pode dar tempo de voltar, ou vazio.
func lugar_guardado() -> Dictionary:
	var texto = ""
	if OS.has_feature("web"):
		texto = JavaScriptBridge.eval("(()=>{try{return sessionStorage.getItem('criticaldraw_sala')||localStorage.getItem('criticaldraw_sala')||''}catch(e){return ''}})()")
	else:
		var guardado := ConfigFile.new()
		guardado.load(arquivo)
		texto = guardado.get_value("sala", "lugar", "")
	var partes := str(texto).split(" ")
	if partes.size() != 3 or Time.get_unix_time_from_system() - int(partes[2]) > VOLTAR_ATE + 100.0:
		return {}
	return {"codigo": partes[0], "ficha": partes[1]}

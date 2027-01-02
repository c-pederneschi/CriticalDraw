extends Control
## Menu: a tela inicial, a escolha da partida contra o computador, as configurações e a troca de páginas.
## As outras páginas: menu_ajuda.gd (ajuda e tutoriais), menu_conta.gd (conta) e menu_sala.gd (multijogador).
## Os textos são chaves da pasta idiomas/: o Godot traduz sozinho.

signal jogar(quantidade: int, modo: String, escolhas: Dictionary)  # modo: um dos de regras.gd
signal tutorial(nome: String)  # um dos roteiros de tutorial.gd
signal virar_mesa(valor: bool)  # este aparelho só mostra o jogo
signal criar_sala(quantidade: int, modo: String, escolhas: Dictionary)
signal ajustar_sala(quantidade: int, modo: String, escolhas: Dictionary)  # só quem criou
signal pronto  # marca ou desmarca
signal renomear(nome: String)
signal voltar_partida
signal entrar_na_sala(codigo: String)
signal leu_convite(codigo: String)  # pelo leitor de QR Code
signal sair_da_sala
signal mostrou  # trocou de tela

const Carta := preload("res://scripts/carta.gd")
const CartaVisual := preload("res://scripts/carta_visual.gd")
const Desenho := preload("res://scripts/desenho.gd")
const Arte := preload("res://scripts/arte.gd")
const Idiomas := preload("res://scripts/idiomas.gd")
const Conta := preload("res://scripts/conta.gd")
const Regras := preload("res://scripts/regras.gd")
const Opcoes := preload("res://scripts/opcoes.gd")
const Pecas := preload("res://scripts/pecas.gd")
const PecasMenu := preload("res://scripts/pecas_menu.gd")
const Regua := preload("res://scripts/regua.gd")
const PaginasAjuda := preload("res://scripts/menu_ajuda.gd")
const PaginasConta := preload("res://scripts/menu_conta.gd")
const PaginasSala := preload("res://scripts/menu_sala.gd")
const Video := preload("res://scripts/video.gd")
const TelaCheia := preload("res://scripts/tela_cheia.gd")
# Opções do Critical e da Arena, ligadas ou desligadas. Chave no arquivo -> começo da chave dos textos.
const ESCOLHAS := {"alvo_livre": "MENU_ALVO", "ajudar_outros": "MENU_AJUDAR"}
const MAXIMO_ADVERSARIOS := 3  # contra o computador
const MAIOR_NOME := 12  # letras no apelido e na conta; o mesmo do servidor
# Para onde o Voltar leva em cada tela. O início não tem para onde voltar.
const ANTERIOR := {
	"jogadores": "inicio",
	"multijogador": "jogadores",
	"entrar": "multijogador",
	"conexao": "multijogador",
	"sala": "multijogador",
	"ajustes": "sala",
	"convite": "sala",
	"conta": "inicio",
	"conta_criar": "conta",
	"conta_entrar": "conta",
	"conta_dentro": "inicio",
	"conta_chave": "conta_dentro",
	"conta_sair": "conta_dentro",
	"conta_excluir": "conta_dentro",
	"modo": "jogadores",
	"adversarios": "modo",
	"tutoriais": "inicio",  # ou a página de ajuda de onde a pessoa veio
	"ajuda": "inicio",
	"ajuda_critical": "ajuda",
	"ajuda_combo": "ajuda_critical",
	"ajuda_arena": "ajuda_combo",
	"ajuda_sobrevivencia": "ajuda_arena",
	"configuracoes": "inicio",
}

var paginas_ajuda := PaginasAjuda.new(self)
var paginas_conta := PaginasConta.new(self)
var paginas_sala := PaginasSala.new(self)
var telas := {}  # "inicio" e as telas de ANTERIOR
var atual := "inicio"
var modo := Regras.CLASSICO
var teclado := false  # mostra a seleção só para quem usa o teclado
var pode_voltar := false  # caiu de uma partida há pouco: a tela inicial oferece a volta
var espaco_inicio := Control.new()
var botao_volta: Button
var tela_cheia: TelaCheia  # o botão do navegador; quem abre o menu entrega
var botao_tela_cheia: Button = null
var linha_janela: Control = null  # o tamanho da janela, só no computador
var tamanho_janela: Label
var menor_janela: Button
var maior_janela: Button
var enfeite := Control.new()
var sobre := Label.new()  # a marca e a versão, no canto de baixo
var dado := Arte.new("dado", Vector2(330, 330))
var cartas: Array = []
var modo_escolhido: Label
var botao_som: Button
var titulo_adversarios: Label
var frase_adversarios: Label
var linha_adversarios: Control  # o número e as setas; nas ondas não há o que escolher
var adversarios := 1
var numero_adversarios: Label
var seta_menos: Button
var seta_mais: Button
var lugar_escolhas: Control  # só aparece no Critical
var botoes_escolha := {}
var escolhas := {}
var conta: Conta  # quem abre o menu entrega a conta
var regua_custo: Regua
var botoes_idioma := {}  # código do idioma -> botão


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for paginas in [paginas_ajuda, paginas_conta, paginas_sala]:
		add_child(paginas)


func _ready() -> void:
	_carregar_som()
	_criar_enfeite()
	_criar_sobre()
	_criar_inicio()
	_criar_jogadores()
	paginas_sala.criar()
	_criar_modo()
	_criar_adversarios()
	paginas_ajuda.criar()
	_criar_configuracoes()
	paginas_conta.criar()
	mostrar("inicio")
	_animar_entrada()


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton or evento is InputEventScreenTouch:
		teclado = false
	elif evento is InputEventKey and evento.pressed:
		teclado = true
		if evento.is_action("ui_cancel") and voltar():
			get_viewport().set_input_as_handled()


## Sobe um nível. Na tela inicial devolve false: não há para onde voltar.
func voltar() -> bool:
	if not ANTERIOR.has(atual):
		return false
	if atual in ["entrar", "conexao", "sala"]:
		sair_da_sala.emit()
	mostrar(paginas_ajuda.antes_dos_tutoriais if atual == "tutoriais" else ANTERIOR[atual])
	return true


## Troca de página. "nome" é uma das "telas".
func mostrar(nome: String) -> void:
	atual = nome
	paginas_conta.escrever_conta()
	for chave in telas:
		telas[chave].visible = chave == nome
	paginas_conta.botao_conta.visible = nome == "inicio"
	_escrever_sobre()
	enfeite.visible = not nome.begins_with("ajuda") and not nome in ["tutoriais", "sala", "convite", "entrar"]
	sobre.visible = enfeite.visible
	# main.gd usa "primeiro" para saber onde o teclado começa.
	set_meta("primeiro", telas[nome].get_meta("primeiro"))
	get_meta("primeiro").grab_focus(not teclado)
	mostrou.emit()


## Diz se a janela aberta, como a da sala, ocupa esse pedaço da tela.
func cobre(pedaco: Rect2) -> bool:
	return telas[atual] is CenterContainer and telas[atual].get_child(0).get_global_rect().intersects(pedaco)


# --- Telas ---

func _criar_inicio() -> void:
	var coluna := criar_coluna("inicio", 16)
	var titulo := Arte.new("titulo", Vector2(Desenho.largura_talhada("CRITICALDRAW", 66) + 12, 92))
	titulo.texto = "CRITICALDRAW"
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	coluna.add_child(titulo)
	var frase := Pecas.criar_texto("MENU_FRASE", 24)
	frase.add_theme_color_override("font_color", Desenho.discreto)
	coluna.add_child(frase)
	coluna.add_child(espaco_inicio)
	botao_volta = PecasMenu.criar_botao(coluna, "MENU_VOLTAR_PARTIDA", voltar_partida.emit, Vector2(360, 70), true)
	oferecer_volta(pode_voltar)
	var linha_de_ajuda := HBoxContainer.new()
	var linha_de_baixo := HBoxContainer.new()
	for linha in [linha_de_ajuda, linha_de_baixo]:
		linha.add_theme_constant_override("separation", 16)
	var botao_jogar := PecasMenu.criar_botao(coluna, "MENU_JOGAR", mostrar.bind("jogadores"), Vector2(560, 88), true)
	botao_jogar.add_theme_font_size_override("font_size", 38)
	# Dois por linha: assim todos cabem, mesmo com o de voltar para a partida.
	coluna.add_child(linha_de_ajuda)
	PecasMenu.criar_botao(linha_de_ajuda, "MENU_COMO_JOGAR", mostrar.bind("ajuda"), Vector2(272, 70))
	PecasMenu.criar_botao(linha_de_ajuda, "MENU_TUTORIAIS", paginas_ajuda.abrir_tutoriais.bind(Regras.CLASSICO), Vector2(272, 70))
	# No canto de cima, à esquerda. A coluna começa mais abaixo, para o título não encostar nele.
	coluna.offset_top = 90
	paginas_conta.criar_botao_conta()
	coluna.add_child(linha_de_baixo)
	PecasMenu.criar_botao(linha_de_baixo, "MENU_CONFIGURACOES", mostrar.bind("configuracoes"), Vector2(272, 70))
	# No navegador, quem fecha o jogo é a aba.
	if not OS.has_feature("web"):
		PecasMenu.criar_botao(linha_de_baixo, "MENU_SAIR", get_tree().quit, Vector2(272, 70))
	botao_jogar.focus_neighbor_bottom = botao_jogar.get_path_to(linha_de_ajuda.get_child(0))
	coluna.set_meta("primeiro", botao_jogar)


## O botão de voltar para a partida some quando ela não existe mais.
func oferecer_volta(pode: bool) -> void:
	pode_voltar = pode
	botao_volta.visible = pode
	espaco_inicio.custom_minimum_size.y = 0 if pode else 12


func _criar_jogadores() -> void:
	var coluna := criar_coluna("jogadores", 24)
	coluna.add_child(Pecas.criar_texto("MENU_QUEM_JOGA", 48))
	coluna.set_meta("primeiro", PecasMenu.criar_opcao(coluna, "MENU_UM_JOGADOR", "MENU_UM_JOGADOR_FRASE", mostrar.bind("modo")))
	PecasMenu.criar_opcao(coluna, "MENU_MULTIJOGADOR", "MENU_MULTIJOGADOR_FRASE", mostrar.bind("multijogador"))
	PecasMenu.criar_botao(coluna, "VOLTAR", voltar, PecasMenu.BOTAO_PEQUENO)


# --- Um jogador: modo, adversários e opções ---

func _criar_modo() -> void:
	var coluna := criar_coluna("modo", 12)
	coluna.add_child(Pecas.criar_texto("MENU_ESCOLHA_MODO", 48))
	for qual in [Regras.CRITICAL, Regras.ARENA, Regras.SOBREVIVENCIA, Regras.CLASSICO]:
		var chave: String = "MENU_" + qual.to_upper()
		var botao := PecasMenu.criar_opcao(coluna, chave, chave + "_FRASE", escolher_modo.bind(qual))
		botao.custom_minimum_size.y = 66
		if qual == Regras.CRITICAL:
			coluna.set_meta("primeiro", botao)
	PecasMenu.criar_botao(coluna, "VOLTAR", voltar, PecasMenu.BOTAO_PEQUENO)


func escolher_modo(novo: String) -> void:
	modo = novo
	modo_escolhido.text = "MENU_MODO_" + modo.to_upper()
	lugar_escolhas.visible = Regras.modo_tem_vida(modo)
	var ondas := Regras.modo_tem_ondas(modo)
	linha_adversarios.visible = not ondas
	titulo_adversarios.text = "MENU_ONDAS" if ondas else "MENU_ADVERSARIOS"
	frase_adversarios.text = "MENU_ONDAS_FRASE" if ondas else "MENU_ADVERSARIOS_FRASE"
	frase_adversarios.visible = ondas or not lugar_escolhas.visible  # dá lugar às opções
	botoes_escolha.ajudar_outros.get_parent().visible = not ondas  # sozinho, não há amigo para ajudar
	mostrar("adversarios")


func _criar_adversarios() -> void:
	var coluna := criar_coluna("adversarios", 16)
	modo_escolhido = Pecas.criar_texto("MENU_MODO_CLASSICO", 26)
	modo_escolhido.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(modo_escolhido)
	titulo_adversarios = Pecas.criar_texto("MENU_ADVERSARIOS", 48)
	coluna.add_child(titulo_adversarios)
	frase_adversarios = PecasMenu.criar_frase("MENU_ADVERSARIOS_FRASE", 560)
	frase_adversarios.add_theme_font_size_override("font_size", 24)
	coluna.add_child(frase_adversarios)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	linha_adversarios = linha
	seta_menos = PecasMenu.criar_seta(linha, "SETA_MENOS", -1, _mudar_adversarios.bind(-1))
	numero_adversarios = Pecas.criar_texto("", 72)
	numero_adversarios.custom_minimum_size.x = 110
	numero_adversarios.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(numero_adversarios)
	seta_mais = PecasMenu.criar_seta(linha, "SETA_MAIS", 1, _mudar_adversarios.bind(1))
	# No teclado, esquerda e direita ficam entre as duas setas.
	seta_menos.focus_neighbor_left = ^"."
	seta_menos.focus_neighbor_right = seta_menos.get_path_to(seta_mais)
	seta_mais.focus_neighbor_left = seta_mais.get_path_to(seta_menos)
	seta_mais.focus_neighbor_right = ^"."
	lugar_escolhas = VBoxContainer.new()
	lugar_escolhas.add_theme_constant_override("separation", 16)
	lugar_escolhas.visible = false
	coluna.add_child(lugar_escolhas)
	adversarios = clampi(Opcoes.ler("partida", "adversarios", 1), 1, MAXIMO_ADVERSARIOS)
	_escrever_adversarios()
	for qual in ESCOLHAS:
		escolhas[qual] = Opcoes.ler("critical", qual, true)
		botoes_escolha[qual] = PecasMenu.criar_opcao(lugar_escolhas, "", ESCOLHAS[qual] + "_FRASE", _trocar_escolha.bind(qual))
		botoes_escolha[qual].custom_minimum_size = Vector2(440, 66)
		_escrever_escolha(qual)
	escolhas.ajuste_custo = Regua.somar(Opcoes.ler("critical", "ajuste_custo", 0), 0)
	regua_custo = PecasMenu.criar_custo(lugar_escolhas, "CUSTO", _mudar_custo)
	regua_custo.mostrar(escolhas.ajuste_custo)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 20)
	coluna.add_child(baixo)
	coluna.set_meta("primeiro", PecasMenu.criar_botao(baixo, "MENU_COMECAR", _comecar, Vector2(320, 80), true))
	var botao_voltar := PecasMenu.criar_botao(baixo, "VOLTAR", voltar, PecasMenu.BOTAO_PEQUENO)
	botao_voltar.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _comecar() -> void:
	jogar.emit(adversarios if not Regras.modo_tem_ondas(modo) else 0, modo, escolhas.duplicate())


func _mudar_custo(quanto: int) -> void:
	escolhas.ajuste_custo = Regua.somar(escolhas.ajuste_custo, quanto)
	regua_custo.mostrar(escolhas.ajuste_custo)
	Opcoes.guardar("critical", "ajuste_custo", escolhas.ajuste_custo)


func _mudar_adversarios(quanto: int) -> void:
	adversarios = clampi(adversarios + quanto, 1, MAXIMO_ADVERSARIOS)
	_escrever_adversarios()
	Opcoes.guardar("partida", "adversarios", adversarios)


## No menor e no maior número, a seta daquele lado fica cinza.
func _escrever_adversarios() -> void:
	numero_adversarios.text = str(adversarios)
	seta_menos.disabled = adversarios == 1
	seta_mais.disabled = adversarios == MAXIMO_ADVERSARIOS


func _trocar_escolha(qual: String) -> void:
	escolhas[qual] = not escolhas[qual]
	_escrever_escolha(qual)
	Opcoes.guardar("critical", qual, escolhas[qual])


## Dourado quando está ligado.
func _escrever_escolha(qual: String) -> void:
	botoes_escolha[qual].text = ESCOLHAS[qual] + ("_LIGADO" if escolhas[qual] else "_DESLIGADO")
	PecasMenu.pintar_botao(botoes_escolha[qual], escolhas[qual])


# --- Configurações ---

func _criar_configuracoes() -> void:
	var coluna := criar_coluna("configuracoes", 20)
	coluna.add_child(Pecas.criar_texto("MENU_CONFIGURACOES", 48))
	var idioma := Pecas.criar_texto("MENU_IDIOMA", 26)
	idioma.add_theme_color_override("font_color", Desenho.LUZ)
	coluna.add_child(idioma)
	# Os botões passam para a linha de baixo quando não cabem mais.
	var linha := HFlowContainer.new()
	linha.add_theme_constant_override("h_separation", 16)
	linha.add_theme_constant_override("v_separation", 16)
	coluna.add_child(linha)
	for idioma_dele in Idiomas.lista:
		botoes_idioma[idioma_dele] = PecasMenu.criar_botao(linha, Idiomas.lista[idioma_dele].NOME, _escolher_idioma.bind(idioma_dele), PecasMenu.BOTAO_PEQUENO)
	_marcar_idioma()
	var lado_a_lado := HBoxContainer.new()
	lado_a_lado.add_theme_constant_override("separation", 16)
	coluna.add_child(lado_a_lado)
	botao_som = PecasMenu.criar_botao(lado_a_lado, "", _trocar_som, Vector2(280, 70))
	_escrever_som()
	_criar_video(coluna, lado_a_lado)
	PecasMenu.criar_botao(coluna, "VOLTAR", voltar, PecasMenu.BOTAO_PEQUENO)
	coluna.set_meta("primeiro", linha.get_child(0))


## No computador, tela cheia e tamanho da janela. No navegador, quem manda no tamanho é ele: fica só a tela cheia.
func _criar_video(coluna: Control, lado_a_lado: Control) -> void:
	if not Video.tem() and (tela_cheia == null or tela_cheia.jeito == ""):
		return
	botao_tela_cheia = PecasMenu.criar_botao(lado_a_lado, "", _trocar_tela_cheia, Vector2(325, 70))
	if Video.tem():
		var titulo := Pecas.criar_texto("MENU_JANELA", 26)
		titulo.add_theme_color_override("font_color", Desenho.LUZ)
		coluna.add_child(titulo)
		linha_janela = HBoxContainer.new()
		linha_janela.add_theme_constant_override("separation", 16)
		coluna.add_child(linha_janela)
		menor_janela = PecasMenu.criar_seta(linha_janela, "JANELA_MENOS", -1, _mudar_janela.bind(-1), Vector2(90, 70))
		tamanho_janela = Pecas.criar_texto("", 30)
		tamanho_janela.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tamanho_janela.custom_minimum_size.x = 230
		tamanho_janela.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		linha_janela.add_child(tamanho_janela)
		maior_janela = PecasMenu.criar_seta(linha_janela, "JANELA_MAIS", 1, _mudar_janela.bind(1), Vector2(90, 70))
	escrever_video()


func _trocar_tela_cheia() -> void:
	if Video.tem():
		Video.por_tela_cheia(not Video.cheia)
		escrever_video()
	else:
		tela_cheia.trocar()  # quando a tela muda de tamanho, o botão é escrito de novo


func _mudar_janela(quanto: int) -> void:
	Video.mudar_tamanho(quanto)
	escrever_video()


## Em tela cheia, o tamanho da janela não vale.
func escrever_video() -> void:
	if botao_tela_cheia == null:
		return
	var cheia: bool = Video.cheia if Video.tem() else tela_cheia.cheia
	botao_tela_cheia.text = "MENU_TELA_CHEIA_LIGADA" if cheia else "MENU_TELA_CHEIA_DESLIGADA"
	if linha_janela != null:
		tamanho_janela.text = "%d x %d" % [Video.tamanho.x, Video.tamanho.y]
		tamanho_janela.modulate.a = 0.5 if cheia else 1.0
		menor_janela.disabled = cheia or not Video.pode_mudar(-1)
		maior_janela.disabled = cheia or not Video.pode_mudar(1)


func _escolher_idioma(qual: String) -> void:
	Idiomas.escolher(qual)
	_marcar_idioma()
	_escrever_sobre()


## O idioma atual fica dourado.
func _marcar_idioma() -> void:
	for qual in botoes_idioma:
		PecasMenu.pintar_botao(botoes_idioma[qual], qual == Idiomas.atual())


# --- Marca e versão, no canto de baixo ---

func _criar_sobre() -> void:
	sobre.add_theme_font_size_override("font_size", 20)
	sobre.add_theme_color_override("font_color", Desenho.discreto)
	sobre.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sobre.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	sobre.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sobre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(sobre)


## O número da versão fica só em project.godot.
func _escrever_sobre() -> void:
	sobre.text = Idiomas.texto("SOBRE", {"versao": ProjectSettings.get_setting("application/config/version")})


# --- Enfeite: cartas saindo de trás do d20 ---

func _criar_enfeite() -> void:
	enfeite.set_anchors_preset(Control.PRESET_CENTER)
	enfeite.offset_left = 345
	enfeite.offset_right = 345
	enfeite.offset_top = 70
	enfeite.offset_bottom = 70
	enfeite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(enfeite)
	for carta in [Carta.new(0, Carta.Tipo.NUMERO, 7), Carta.new(1, Carta.Tipo.MAIS_DOIS), Carta.new(4, Carta.Tipo.CORINGA),
			Carta.new(2, Carta.Tipo.INVERTER), Carta.new(3, Carta.Tipo.BLOQUEIO)]:
		var visual := Pecas.carta_parada(carta)
		cartas.append(visual)
		enfeite.add_child(visual)
	var c: Array = Desenho.CORES
	dado.cores = [Desenho.AMEIXA, c[0], c[1], c[1], c[2], c[2], c[2], c[3], c[3], c[0]]
	dado.texto = "20"
	dado.position = -dado.size / 2
	dado.pivot_offset = dado.size / 2
	enfeite.add_child(dado)


## O dado rola e as cartas se abrem. Os botões já funcionam durante a animação.
func _animar_entrada() -> void:
	_abrir_cartas(0.0)
	var entrada := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	entrada.tween_property(dado, "rotation", 0.0, 0.8).from(-TAU / 3).set_trans(Tween.TRANS_CUBIC)
	entrada.tween_method(_abrir_cartas, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_delay(0.15)


func _abrir_cartas(quanto: float) -> void:
	for i in cartas.size():
		var giro := deg_to_rad(32) * (i - 2) * quanto
		cartas[i].rotation = giro
		cartas[i].position = Vector2.UP.rotated(giro) * lerpf(50, 215, quanto) - CartaVisual.TAMANHO / 2


# --- Som ---

func _carregar_som() -> void:
	AudioServer.set_bus_mute(0, not Opcoes.ler("som", "ligado", true))


func _trocar_som() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_escrever_som()
	Opcoes.guardar("som", "ligado", not AudioServer.is_bus_mute(0))


func _escrever_som() -> void:
	botao_som.text = "MENU_SOM_DESLIGADO" if AudioServer.is_bus_mute(0) else "MENU_SOM_LIGADO"


# --- Peças que as páginas usam ---

## Coluna do lado esquerdo, centralizada na altura.
func criar_coluna(nome: String, vao: int) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", vao)
	coluna.anchor_left = 0.5
	coluna.anchor_right = 0.5
	coluna.anchor_bottom = 1.0
	coluna.offset_left = -584
	coluna.offset_right = 50
	add_child(coluna)
	telas[nome] = coluna
	return coluna


## Painel grande no meio da tela. Devolve a coluna do conteúdo.
func criar_moldura(nome: String) -> VBoxContainer:
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(meio)
	telas[nome] = meio
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Pecas.janela())
	meio.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 20)
	painel.add_child(coluna)
	return coluna


## Copia e diz se deu certo. O navegador pode recusar: aí tenta do jeito antigo, com um campo escondido.
func copiar(texto: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(texto)
		return true
	JavaScriptBridge.eval("(t=>{window.copiou=0;const antigo=()=>{const c=document.createElement('textarea');c.value=t;c.style.cssText='position:fixed;opacity:0';document.body.append(c);c.select();let ok=false;try{ok=document.execCommand('copy')}catch(e){}c.remove();document.getElementById('canvas').focus();window.copiou=ok?1:-1};if(navigator.clipboard)navigator.clipboard.writeText(t).then(()=>{window.copiou=1},antigo);else antigo()})(%s)" % JSON.stringify(texto))
	for i in 20:
		await get_tree().create_timer(0.05).timeout
		var resposta := int(JavaScriptBridge.eval("window.copiou"))
		if resposta != 0:
			return resposta > 0
	return false

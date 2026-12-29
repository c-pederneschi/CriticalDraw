extends RefCounted
## Idiomas do jogo. Os textos ficam na pasta idiomas/, um arquivo para cada idioma.
## Para adicionar um idioma: copie idiomas/pt.gd, traduza os textos e ponha uma linha em LISTA.

const LISTA := {
	"pt": preload("res://idiomas/pt.gd"),
	"en": preload("res://idiomas/en.gd"),
	"es": preload("res://idiomas/es.gd"),
}
const OPCOES := "user://opcoes.cfg"


## Prepara as traduções e usa o idioma guardado ou, na primeira vez, o do aparelho.
static func carregar() -> void:
	for codigo in LISTA:
		if TranslationServer.find_translations(codigo, true).is_empty():
			var traducao := Translation.new()
			traducao.locale = codigo
			for chave in LISTA[codigo].TEXTOS:
				traducao.add_message(chave, LISTA[codigo].TEXTOS[chave])
			TranslationServer.add_translation(traducao)
	var opcoes := ConfigFile.new()
	opcoes.load(OPCOES)
	var idioma: String = opcoes.get_value("idioma", "codigo", OS.get_locale_language())
	TranslationServer.set_locale(idioma if LISTA.has(idioma) else "en")


static func atual() -> String:
	return TranslationServer.get_locale()


## Troca o idioma e guarda a escolha.
static func escolher(codigo: String) -> void:
	TranslationServer.set_locale(codigo)
	var opcoes := ConfigFile.new()
	opcoes.load(OPCOES)  # mantém as outras opções do arquivo
	opcoes.set_value("idioma", "codigo", codigo)
	opcoes.save(OPCOES)


## Texto no idioma atual. "dados" preenche as partes entre chaves, como {total}.
static func texto(chave: String, dados := {}) -> String:
	return str(TranslationServer.translate(chave)).format(dados)


## Frase sobre um jogador. Para você (jogador 0) existe outra frase, terminada em _VOCE.
static func frase(chave: String, jogador: int, nome: String, dados := {}) -> String:
	return texto(chave + "_VOCE" if jogador == 0 else chave, dados.merged({"jogador": nome}))


## Escolhe entre a frase para 1 carta e a frase para várias.
static func contar(chave: String, total: int, dados := {}) -> String:
	return texto(chave + ("_UMA" if total == 1 else "_VARIAS"), dados.merged({"total": total}))

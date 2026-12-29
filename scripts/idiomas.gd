extends RefCounted
## Idiomas do jogo. Os textos ficam na pasta idiomas/, um arquivo para cada idioma.
## Para adicionar um idioma: copie idiomas/pt.gd com o código do idioma no nome (como fr.gd),
## troque o NOME e traduza os textos. O jogo encontra o arquivo sozinho.

const PASTA := "res://idiomas/"
const OPCOES := "user://opcoes.cfg"

static var lista := _procurar()  # código do idioma -> arquivo com NOME e TEXTOS


## Lê a pasta. O português vem primeiro e os outros seguem em ordem alfabética.
static func _procurar() -> Dictionary:
	var arquivos := Array(ResourceLoader.list_directory(PASTA))
	arquivos.sort()
	arquivos.erase("pt.gd")
	arquivos.push_front("pt.gd")
	var achados := {}
	for arquivo: String in arquivos:
		if arquivo.get_extension() != "gd":
			continue
		var idioma := load(PASTA + arquivo) as GDScript
		var partes := idioma.get_script_constant_map() if idioma else {}
		if partes.get("NOME") is String and partes.get("TEXTOS") is Dictionary:
			achados[TranslationServer.standardize_locale(arquivo.get_basename())] = idioma
		else:
			push_error("Idioma ignorado, falta NOME ou TEXTOS: " + arquivo)
	return achados


## Prepara as traduções e usa o idioma guardado ou, na primeira vez, o do aparelho.
static func carregar() -> void:
	for codigo in lista:
		if TranslationServer.find_translations(codigo, true).is_empty():
			var traducao := Translation.new()
			traducao.locale = codigo
			# Uma frase que falta no idioma aparece em português.
			var textos: Dictionary = lista[codigo].TEXTOS.merged(lista["pt"].TEXTOS)
			for chave in textos:
				traducao.add_message(chave, textos[chave])
			TranslationServer.add_translation(traducao)
	var opcoes := ConfigFile.new()
	opcoes.load(OPCOES)
	for idioma in [opcoes.get_value("idioma", "codigo", ""), OS.get_locale(), OS.get_locale_language(), "en"]:
		if lista.has(idioma):
			TranslationServer.set_locale(idioma)
			return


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

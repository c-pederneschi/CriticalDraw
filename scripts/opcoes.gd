extends RefCounted
## As opções que ficam guardadas neste aparelho: idioma, som, apelido e escolhas da partida.
## A conta (conta.gd) e o lugar na sala (rede.gd) têm arquivos próprios.

const ARQUIVO := "user://opcoes.cfg"


static func ler(parte: String, chave: String, padrao: Variant) -> Variant:
	return _abrir().get_value(parte, chave, padrao)


## Guarda uma opção sem mexer nas outras do arquivo.
static func guardar(parte: String, chave: String, valor: Variant) -> void:
	var opcoes := _abrir()
	opcoes.set_value(parte, chave, valor)
	opcoes.save(ARQUIVO)


static func _abrir() -> ConfigFile:
	var opcoes := ConfigFile.new()
	opcoes.load(ARQUIVO)  # na primeira vez o arquivo não existe, e tudo fica no padrão
	return opcoes

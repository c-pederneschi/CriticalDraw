extends RefCounted
## As ondas da Sobrevivência: quando chegam, e com quais bots. Toda a regra do ritmo fica aqui.
## chegam() recebe a partida inteira: uma regra nova pode olhar a rodada, a onda,
## quantos bots caíram desde a última onda, quem está vivo e as barras.

const Regras := preload("res://scripts/regras.gd")
const Numeros := preload("res://scripts/numeros.gd")


## A vida de cada bot que chega agora, um número por bot. Lista vazia: ninguém chega.
## Provisório: 1 bot por onda, em intervalos cada vez menores, ou logo que a mesa fica sem bots.
static func chegam(regras: Regras) -> Array:
	var passaram := regras.rodada - regras.rodada_da_onda
	if regras.vivos_do_time(Regras.BOTS).is_empty() or passaram >= intervalo(regras.onda):
		return [vida_do_bot(regras.onda + 1)]
	return []


## Rodadas entre esta onda e a seguinte.
static func intervalo(onda: int) -> int:
	return maxi(Numeros.ONDA_INTERVALO_MINIMO, Numeros.ONDA_INTERVALO - (onda - 1))


static func vida_do_bot(onda: int) -> int:
	return mini(Numeros.ONDA_VIDA_MAIOR, Numeros.ONDA_VIDA + Numeros.ONDA_VIDA_CRESCE * (onda - 1))


static func vida_da_pessoa(pessoas: int) -> int:
	return Numeros.VIDA_DAS_PESSOAS[clampi(pessoas, 1, Numeros.VIDA_DAS_PESSOAS.size()) - 1]

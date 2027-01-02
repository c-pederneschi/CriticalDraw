extends RefCounted
## As ondas da Sobrevivência: quando chegam, e com quais bots. Toda a regra do ritmo fica aqui.
## chegam() recebe a partida inteira: uma regra nova pode olhar as jogadas, a onda,
## quando cada bot caiu, quem está vivo e as barras.

const Regras := preload("res://scripts/regras.gd")
const Numeros := preload("res://scripts/numeros.gd")


## A vida de cada bot que chega agora, um número por bot. Lista vazia: ninguém chega.
## Por enquanto: 1 bot por pessoa no começo e, para cada um que cai, outro depois de 10 jogadas.
## Um bot que fica sem cartas também chama outro, na hora: isso é em regras.gd, _chamar_bot().
static func chegam(regras: Regras) -> Array:
	var quantos := regras.jogadores() if regras.onda == 0 else 0
	for queda in regras.quedas:
		# A jogada que derrubou o bot também passa a vez, e não conta.
		quantos += int(regras.jogadas - queda > Numeros.ONDA_ESPERA)
	var vidas := []
	vidas.resize(quantos)
	vidas.fill(vida_do_bot(regras.onda + 1))
	return vidas


## Quantas jogadas faltam para o próximo bot chegar, ou -1 se ninguém está a caminho.
static func falta(regras: Regras) -> int:
	if regras.quedas.is_empty():
		return -1
	return Numeros.ONDA_ESPERA + 1 - (regras.jogadas - regras.quedas[0])


static func vida_do_bot(onda: int) -> int:
	return mini(Numeros.ONDA_VIDA_MAIOR, Numeros.ONDA_VIDA + Numeros.ONDA_VIDA_CRESCE * (onda - 1))


static func vida_da_pessoa(pessoas: int) -> int:
	return Numeros.VIDA_DAS_PESSOAS[clampi(pessoas, 1, Numeros.VIDA_DAS_PESSOAS.size()) - 1]

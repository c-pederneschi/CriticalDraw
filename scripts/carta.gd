extends RefCounted
## Uma carta do baralho.

enum Cor { VERMELHO, AZUL, VERDE, AMARELO, NENHUMA }
enum Tipo { NUMERO, MAIS_DOIS, BLOQUEIO, INVERTER, CORINGA, MAIS_QUATRO, MENOS_DOIS, MENOS_QUATRO }

const Idiomas := preload("res://scripts/idiomas.gd")
const CHAVES_COR := ["COR_VERMELHO", "COR_AZUL", "COR_VERDE", "COR_AMARELO"]
const CHAVES_TIPO := ["", "+2", "CARTA_BLOQUEIO", "CARTA_INVERTER", "CARTA_CORINGA", "CARTA_MAIS_QUATRO", "-2", "CARTA_MENOS_QUATRO"]

var cor: int
var tipo: int
var numero: int
var id := -1  # lugar no baralho; no multijogador, diz de qual carta se fala


func _init(nova_cor: int, novo_tipo: int, novo_numero := -1) -> void:
	cor = nova_cor
	tipo = novo_tipo
	numero = novo_numero


func eh_coringa() -> bool:
	return tipo in [Tipo.CORINGA, Tipo.MAIS_QUATRO, Tipo.MENOS_QUATRO]


func nome() -> String:
	var carta := str(numero) if tipo == Tipo.NUMERO else Idiomas.texto(CHAVES_TIPO[tipo])
	if eh_coringa():
		return carta
	return Idiomas.texto("CARTA_E_COR", {"carta": carta, "cor": nome_da_cor(cor)})


static func nome_da_cor(qual: int) -> String:
	return Idiomas.texto(CHAVES_COR[qual])

extends RefCounted
## Uma carta do baralho.

enum Cor { VERMELHO, AZUL, VERDE, AMARELO, NENHUMA }
enum Tipo { NUMERO, MAIS_DOIS, BLOQUEIO, INVERTER, CORINGA, MAIS_QUATRO }

const NOMES_COR := ["vermelho", "azul", "verde", "amarelo", ""]
const NOMES_TIPO := ["", "+2", "Bloqueio", "Inverter", "Coringa", "Coringa +4"]

var cor: int
var tipo: int
var numero: int


func _init(nova_cor: int, novo_tipo: int, novo_numero := -1) -> void:
	cor = nova_cor
	tipo = novo_tipo
	numero = novo_numero


func eh_coringa() -> bool:
	return tipo == Tipo.CORINGA or tipo == Tipo.MAIS_QUATRO


func nome() -> String:
	var texto: String = str(numero) if tipo == Tipo.NUMERO else NOMES_TIPO[tipo]
	return (texto + " " + NOMES_COR[cor]).strip_edges()

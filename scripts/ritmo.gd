extends RefCounted
## Velocidade das animações, em segundos. Números maiores deixam o jogo mais calmo.

const PAUSA := 1.5  # o mínimo entre uma jogada e outra
const JOGAR := 0.5  # a carta vai da mão até a mesa
const COMPRAR := 0.6  # a carta vai do monte até a mão
const ENTRE_COMPRAS := 0.18  # quando são várias, uma sai depois da outra
const ARRUMAR := 0.35  # a mão se ajeita depois de uma jogada
const ENTRAR := 0.25  # o aviso aparece
const LER := 1.2  # o aviso fica parado
const SAIR := 0.3  # o aviso some
const REACAO := 3.4  # Block ou Reverse como resposta: tempo para ver as cartas e ler o que aconteceu
const DADO := 1.0  # o D20 rola
const VIRADA := 0.3  # no 20 e no 1: o número aparece, e só depois o dado se transforma
const LER_DADO := 1.5  # o resultado do D20 fica parado
const ANTES_DA_ROXA := 1.2  # entre o Sucesso da carta azul e o dado roxo
const BARRA := 0.9  # as barras de vida, energia e escudo mudam
const VOO := 0.5  # um cristal de mana voa da barra até a carta, ou do dado até a barra
const ENTRE_CRISTAIS := 0.08  # quando são vários, um sai depois do outro
const ENTRE_ESTOUROS := 0.06  # na Falha, os cristais estouram um depois do outro
const ESTOURO := 1.0  # os cacos de cada um caem da barra
const GOLPE := 0.5  # do dado parar até o golpe acertar o quadro
const LUZES := 1.3  # quanto a luz e a proteção ficam em volta do quadro
const FIM := 0.8  # a última carta chega à mesa antes da janela final
const ROLAR_VEZ := 0.9  # o D20 da energia, no começo da vez
const LER_ORDEM := 1.4  # no começo da partida, os dados da ordem ficam parados
const TROCAR := 0.6  # os quadros deslizam para a ordem das vezes
const RESPIRO := 0.7  # entre a energia e a jogada do computador
const PULSO := 2.4  # o brilho azul das cartas cresce e diminui
const VOLTA := 3.2  # a luz dá uma volta na carta


## Segundos até o último destes cristais chegar.
static func voo(cristais: int) -> float:
	return VOO + (cristais - 1) * ENTRE_CRISTAIS if cristais > 0 else 0.0

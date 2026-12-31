extends RefCounted
## Números do modo Critical. São valores de teste: mude aqui para balancear o jogo.

const VIDA := 40  # a vida começa cheia
const ESCUDO_MAXIMO := 40
const ESCUDO_INICIAL := 0
const ENERGIA_MAXIMA := 40
const ENERGIA_INICIAL := 10
const CUSTO := 20  # energia gasta no efeito das cartas de número, do Coringa e do +4
const CUSTO_ACAO := 10  # no do Block, do Reverse e do +2; em uma pilha, vale para cada +2 dela
## Energia roxa que a primeira carta de um combo gasta, pelo número dela, de 0 a 9.
const CUSTO_ROXO := [10, 10, 10, 10, 10, 10, 10, 10, 10, 10]
const LADOS_DO_DADO := 20
const SUCESSO := 20  # o dado que dá a surpresa boa
const FALHA := 1  # e o que dá a ruim
const AJUSTE_MAXIMO := 3  # a barra do custo vai de -3 a +3; cada passo muda 25% do preço

extends RefCounted
## Números do modo Critical. São valores de teste: mude aqui para balancear o jogo.

const VIDA := 40  # a vida começa cheia
const ESCUDO_MAXIMO := 40
const ESCUDO_INICIAL := 0
const ENERGIA_MAXIMA := 40
const CRISTAL := 5  # quanta energia cabe em cada cristal da tela; não muda nenhuma conta
const ENERGIA_INICIAL := 10
const CUSTO := 20  # energia gasta no efeito das cartas de número, do Coringa e do +4
const CUSTO_ACAO := 10  # no do Block, do Reverse e do +2; em uma pilha, vale para cada +2 dela
## Energia roxa que a primeira carta de um combo gasta, pelo número dela, de 0 a 9.
const CUSTO_ROXO := [10, 10, 10, 10, 10, 10, 10, 10, 10, 10]
const LADOS_DO_DADO := 20
const SUCESSO := 20  # o dado que dá a surpresa boa
const FALHA := 1  # e o que dá a ruim
# Só na Sobrevivência.
const ONDA_ESPERA := 10  # jogadas, de qualquer um, entre um bot cair e outro chegar
const ONDA_VIDA := 15  # do primeiro bot
const ONDA_VIDA_CRESCE := 5  # a mais, por onda
const ONDA_VIDA_MAIOR := 40  # onde o crescimento para
const VIDA_DAS_PESSOAS := [40, 40, 40, 40]  # a vida máxima, com 1, 2, 3 ou 4 pessoas na partida
const AJUSTE_MAXIMO := 3  # a barra do custo vai de -3 a +3; cada passo muda 25% do preço

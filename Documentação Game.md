# CriticalDraw: documento do jogo

**Versão do jogo:** 0.31.0
**Última atualização:** 02/01/2027

Como ler este documento:

- ✅ **Decidido:** já vale. O que está no jogo tem a marca 🎮.
- 🟡 **Provisório:** vale por enquanto, ainda em estudo.
- 💡 **Proposta:** ideia que o autor ainda não confirmou.
- ❓ **Em aberto:** falta decidir.

---

## 1. Visão geral

✅ Um jogo de cartas que mistura UNO com RPG: o ritmo é o do UNO, e o combate lembra Magic, só que mais simples.

| Item | Situação |
| :--- | :--- |
| Plataformas | ✅ Android e computador, com lançamento na Steam. A versão de navegador serve para testes. |
| Engine | ✅ Godot 4 |
| Um jogador | 🎮 Você contra 1 a 3 adversários do computador |
| Multijogador | 🎮 Salas online de 2 a 8 jogadores, em teste. Ver a seção 6. |
| Idiomas | 🎮 Português, inglês e espanhol |
| Duração da partida | 💡 10 a 20 minutos |

---

## 2. Modos de jogo

| Modo | Como funciona |
| :--- | :--- |
| **Clássico** | ✅ 🎮 O UNO comum, com as regras da seção 3. |
| **Critical** | ✅ 🎮 Tem vida, dano e efeitos especiais (seção 5). Está em teste. |
| **Arena** | ✅ 🎮 O Critical em que só vence quem eliminar todos. Está em teste. |
| **Sobrevivência** | ✅ 🎮 Pessoas juntas contra ondas de bots. Está em teste. |

### Arena ✅ 🎮

Vale tudo o que está na seção 5: vida, escudo, mana, dado, respostas, Sucesso, Falha e combos. O que muda:

- **Vencer:** só vence quem eliminar todos. Ficar com 0 cartas não vence.
- **Sem cartas:** a pessoa recebe 7 novas na hora, e o efeito da última carta acontece.
- **+2:** quem joga compra 2. Não há pilha nem efeito com mana.
- **+4:** quem joga escolhe a cor e compra 4. Com mana, também quebra o escudo de quem escolher.
- **O próximo** joga normalmente depois de um +2 ou +4.
- **Última carta +2 ou +4:** a pessoa compra só as 2 ou 4, sem as 7.
- **-2:** o próximo perde 2 cartas e joga normalmente.
- **-4:** quem joga escolhe a cor; o próximo perde 4 cartas e a vez.
- **Cartas perdidas:** são sorteadas da mão e vão para o fundo do descarte.
- **Alvo do -2 e do -4:** sempre o próximo jogador. Não dá para escolher. Não gastam mana, e ninguém responde.
- **Se acabarem as cartas dele**, como com um -4 em uma mão de 3, ele recebe 7 novas, como sempre que alguém fica sem cartas.
- **Baralho:** 120 cartas. São as 108 do UNO, mais 8 -2 (2 de cada cor) e 4 -4.
- **Duração:** a Arena é longa de propósito. O dano não cresce com o tempo.

Provisório 🟡: o +4 com efeito custa os mesmos 20 de mana do Critical; um +2 azul, ou um -2 azul, carrega mana; quem joga um -2 ou -4 como última carta recebe 7, e o efeito acontece; quem zera a mão respondendo com Block ou Reverse também recebe 7; o aviso é "+7"; o aviso LAST CARD não aparece, porque a última carta não vence.

A Arena funciona sozinho, contra 1 a 3 bots, e em salas de 2 a 8 jogadores. As opções "Alvo livre", "Ajudar outros" e "Custo de mana" também valem.

### Sobrevivência ✅ 🎮

- **Cooperativo:** pessoas juntas contra bots. A luta segue as regras da Arena, mas sem as cartas -2 e -4.
- **Pessoas:** até 4.
- **Limite de bots:** nenhum. Se as cartas acabarem, entra outro baralho.
- **Ondas** (por enquanto 🧪)**:** a partida começa com 1 bot para cada pessoa. Para cada bot que morre, um novo chega 10 jogadas depois, contando as jogadas de todos.
- **Bot sem cartas** (por enquanto 🧪)**:** compra 7 e chama um bot novo na hora, com a vida da onda atual.
- **Reviver:** quem fica com 0 cartas sempre recebe 7 e, se houver, revive um amigo morto. Com mais de um morto, o sorteio escolhe. Ele volta com metade da vida, 10 de mana e 7 cartas.
- **Entre amigos:** uma pessoa não pode prejudicar a outra. O Block nunca tira a vez de um amigo: quem perde a vez é o próximo bot.
- **Bots:** não revivem outros bots.
- **Fim:** não há onda final. A partida vai até todas as pessoas caírem.
- **Vida máxima:** a dos bots e a das pessoas podem ser maiores ou menores, para balancear. A dos bots cresce com as ondas.
- **Inimigo morto:** cada bot que cai rola um dado verde, de vida, e um amarelo, de escudo. O resultado vale para todas as pessoas vivas. Esses dados não têm Sucesso nem Falha.
- **Falha na cura:** a cura de uma pessoa vai para o bot com menos vida.
- **Recorde:** será guardado quando as contas forem ligadas.
- **Dificuldade:** balancear com o tempo, testando.

Como está no jogo, provisório 🟡:

- **Sozinho:** o menu não pergunta quantos adversários. Começa você contra 1 bot.
- **Online:** a sala tem até 4 lugares para pessoas, além das mesas. Um lugar vazio não joga. Só com mesas na sala, o computador joga no lugar das pessoas.
- **Quem sai** é trocado pelo computador, que continua no time das pessoas.
- **Mesa:** o quadro dos amigos é verde. O bot que cai some, e o novo pode usar o lugar dele, com outro número. Os quadros ficam na lista da direita.
- **Placar:** ao lado da mesa ficam a onda, os bots derrotados e quantas jogadas faltam para o próximo.
- **Fim:** não há vitória. A janela mostra a onda em que a partida parou e quantos bots caíram.

Falta decidir ❓: ver a seção 7.

### O que a simulação mostrou

Partidas só com o computador jogando, em uma cópia do jogo. Os números mostram só a direção. O valor é o total de jogadas de uma partida típica:

| Jogadores | Critical (média) | Arena (mediana) |
| :--- | :-: | :-: |
| 2 | 33 | 113 |
| 4 | 49 | 491 |
| 8 | não medido | 1042 |

Na Sobrevivência, bots com a vida cheia são fortes demais para uma pessoa sozinha: contra 2 ou mais, a partida típica acabou na primeira onda. Já duas pessoas contra 1 bot por vez quase nunca perdem. As ondas precisam começar fracas e crescer.

---

## 3. Regras do Clássico

Tudo nesta seção já está no jogo. 🎮

### Preparação

- Cada jogador começa com 7 cartas.
- A primeira carta da mesa é sempre um número.
- ✅ Cada jogador rola um D20, e o maior joga primeiro, do maior para o menor. Vale em todos os modos. 🎮
- ✅ Em um empate, um segundo D20, que não aparece na tela, decide. 🎮
- 🧪 Os quadros da mesa deslizam para a ordem sorteada, um aviso diz quem começa, e o histórico guarda o número de cada um.
- 🧪 Na Sobrevivência, pessoas e bots rolam juntos. Um bot que chega depois joga por último, e um que ocupa o lugar de outro fica com a posição dele.
- 🧪 Nos tutoriais não há esse dado, e as mesas não rolam.

### Na sua vez

1. Jogue uma carta que combine com a da mesa na cor, no número ou no símbolo. O Coringa e o +4 combinam com qualquer carta.
2. Se nenhuma servir, o jogo compra 1 carta por você.
3. Se a carta comprada servir, escolha entre jogar ou passar a vez. Se não servir, a vez passa.

Mesmo tendo uma carta que serve, você pode preferir comprar 1 do monte.

### Como vencer

- ✅ Vence quem ficar com 0 cartas primeiro.
- ✅ A última carta vence na hora, sem aplicar o efeito dela.

### Outros detalhes

- ✅ O jogo avisa sozinho quando alguém fica com 1 carta. Não é preciso falar nada.
- Quando o monte acaba, o descarte é embaralhado e vira o novo monte.
- Não há limite de cartas na mão.

---

## 4. Cartas do Clássico

✅ 🎮 O baralho é igual ao do UNO comum: 108 cartas em quatro cores: vermelho, azul, verde e amarelo. A Arena tem 12 a mais, as -2 e -4.

| Carta | Quantidade | Efeito |
| :--- | :--- | :--- |
| Número 0 | 4 (1 de cada cor) | Nenhum. |
| Números 1 a 9 | 72 (2 de cada, por cor) | Nenhum. |
| +2 | 8 (2 por cor) | O próximo compra 2 e perde a vez, ou responde com outro +2. |
| Bloqueio | 8 (2 por cor) | O próximo perde a vez. |
| Inverter | 8 (2 por cor) | Muda o sentido da mesa. |
| Coringa | 4 | Escolha a cor. |
| Coringa +4 | 4 | Escolha a cor. O próximo compra 4 e perde a vez. |

### Regras do +2 e do +4

- ✅ O +2 acumula: cada resposta soma 2, e a cor não importa. Quem não responde compra tudo e perde a vez.
- ✅ O +4 pode ser jogado a qualquer momento.
- ✅ Só outro +2 responde a um +2: nem o Coringa nem o +4 servem.
- ❓ Para o futuro: se os jogadores não gostarem, talvez criar uma opção de ligar e desligar em que um +4 fecha a pilha.
- ✅ O +4 não acumula: ninguém pode respondê-lo.

Com 2 jogadores, o Inverter funciona como Bloqueio.

---

## 5. Modo Critical

Tudo o que está decidido nesta seção já está no jogo. 🎮

### Decidido ✅

- Vida e dano existem só neste modo. O Clássico continua sendo o UNO comum.
- O dano mata: um jogador pode ser eliminado antes de alguém zerar a mão.
- Há duas formas de vencer: eliminar todos os adversários ou ficar com 0 cartas primeiro.
- Se a última carta causar dano, o dano não acontece, porque o jogador já venceu.
- Quem fica sem cartas ao usar uma resposta, fora da sua vez, também vence.
- As "cartas especiais" não são cartas novas: são efeitos dados às cartas que já existem.
- Texto de efeito: uma frase direta, de até cerca de 12 palavras.

#### As barras

Cada jogador tem duas barras. Em cima fica a vida, com o escudo por cima dela. Embaixo fica a mana. Os jogadores veem as barras, mas não os números.

A mana aparece em 8 cristais, cada um com 5 de mana. O que ainda não está completo enche só em parte e fica mais escuro, e os completos têm um brilho sutil da própria cor. É só o desenho: os custos e o dado continuam com os números. Um efeito de 20 gasta 4 cristais, e um de 10 gasta 2.

| Barra | Cor | Para que serve | Como enche |
| :--- | :--- | :--- | :--- |
| Vida | Vermelha | Quem fica sem vida é eliminado. | Cartas verdes |
| Mana | Azul, em cristais | É gasta para ativar efeitos. | Cartas azuis e um D20 no começo da sua vez |
| Mana roxa | Roxa, cobrindo os cristais azuis inteiros | Mana extra, gasta primeiro. | Um 20 em uma carta azul |
| Escudo | Amarela clara, sobre a metade de cima da vida | Recebe o dano antes da vida. | Cartas amarelas |

#### Usar ou não o efeito

- Cartas azuis: o efeito é obrigatório e gratuito.
- Todas as outras: gaste mana para ativar o efeito, ou jogue sem gastar e sem efeito especial.
- Quem usa um efeito especial pode escolher o alvo.
- Isso é a opção "Alvo livre", ligada por padrão. Desligada, só o próximo jogador pode ser afetado. Verdes e amarelas continuam valendo para você.
- Com "Alvo livre" e "Ajudar outros" ligados, você cura qualquer um da mesa.
- Só com "Ajudar outros" ligado, você escolhe entre você e o próximo jogador.
- "Ajudar outros" é a opção que deixa usar verdes e amarelas em outro jogador. Começa ligada e aparece com destaque antes da partida.

#### Block e Reverse como resposta

- O efeito especial deles só vale como resposta a um efeito.
- Qualquer cor serve: os 16 Block e Reverse do baralho podem defender.
- A resposta vira a carta do topo, e a pilha fica com a cor dela. Em um combo, a segunda carta vem depois e vale a cor dela.
- Block contra um Reverse bloqueia o dano: ninguém leva o efeito, nem quem seria o primeiro alvo.
- Block não pode responder a outro Block.
- Reverse não pode responder a outro Reverse.
- Contra o Coringa, só o Block funciona, e salva o escudo.
- Block e Reverse não funcionam contra cartas de comprar (+2 e +4).
- Um aviso próprio mostra a todos o que a resposta fez: a carta que atacou, a que respondeu, quem usou e o resultado ("O efeito foi cancelado" ou "O efeito volta para você"). O dado só rola depois dele.

#### +2 com mana em uma pilha

- Pode responder a uma pilha de +2: você leva todas as cartas, incluindo as 2 do seu +2, mas não perde a vez.
- O custo em mana cresce com o tamanho da pilha.

#### O dado da vez

Cada vez começa com um D20 sem modificador. O número que sair é a mana que a pessoa recupera. Depois ela joga. 🎮

- O dado rola sozinho, ao lado da placa de quem está na vez.
- As cartas só acendem depois que a mana entra.
- Quem perde a vez (Block, +4, ou +2 sem resposta) não rola.
- Quem está com a mana cheia, e sem roxa, não rola: joga direto, sem nenhum aviso.
- O 20 enche a mana. O 1 esvazia a mana.
- Quem tem mana roxa rola um dado roxo. Só o 1 importa: a roxa some, e a azul continua cheia.

#### A mana roxa

- Quando uma carta azul tira 20, a mana enche e um segundo D20, roxo, rola em seguida. 🎮
- O número dele, sem somar a carta, vira a barra roxa: de 2 a 20. Se sair 1, a roxa não vem.
- A roxa não acumula. Enquanto houver roxa, você não ganha mais mana.
- A roxa é gasta primeiro. Se ela não bastar, a azul paga o resto. Exemplo: 40 de azul e 5 de roxa valem 45.
- 🟡 Quem já perderia a vez por Block, +4 ou pilha de +2 não perde duas pela Falha da azul. E quem vai perder a vez não pode responder à pilha.

#### O combo 🎮

1. Com roxa suficiente, duas cartas de mesmo número, nenhuma azul, brilham em roxo.
2. Você joga a primeira com efeito e escolhe o alvo.
3. O jogo pergunta: "Fazer combo" ou "Jogar normal".
4. No combo, você escolhe a segunda carta e o novo alvo.
5. A primeira acontece, com a resposta e o dado dela. Custa só mana roxa.
6. A segunda acontece, com a resposta e o dado dela. Custa o normal, da mana que sobrar.
7. As duas saem da mão, e a pilha fica com a cor da segunda.

Quem joga normal usa a roxa como mana comum. Exemplo: com 40 de azul e 20 de roxa, o combo gasta 10 e depois 20, e sobram 30 de azul.

- 🟡 Se a primeira for bloqueada ou devolvida, a segunda acontece mesmo assim.
- 🟡 Se quem jogou for eliminado pela primeira, o combo para.
- 🟡 Se a segunda for a última carta da mão, ela vence na hora, sem efeito.
- 🟡 Se o alvo da segunda já saiu, ou a mana não dá mais, ela vai sem efeito e sem custo.
- 🟡 Os outros só descobrem a segunda carta quando ela chega à mesa. O computador também faz combos.

| Número da carta | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| Custo roxo 🟡 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| Ideia para estudar | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 |

A tabela fica em `scripts/numeros.gd`. A barra "Custo de mana" também muda esses preços.

#### O dado das cartas

| Carta | O que rola |
| :--- | :--- |
| Número, de qualquer cor | D20 + número da carta |
| Azul sem número (+2, Block e Reverse) | D20, sem somar nada |
| Outras cartas | Não rola |

Nas vermelhas, verdes e amarelas de número, o dado só rola se o efeito for ativado. Carta maior tem mais força, mas a sorte conta.

#### Sucesso e Falha

O 20 e o 1 do dado têm uma surpresa em cada cor. 🎮

| Carta | 20: Sucesso | 1: Falha |
| :--- | :--- | :--- |
| Vermelha | O dano ignora o escudo | O dano acerta você |
| Verde | Cura toda a vida | A cura vai para o próximo jogador |
| Amarela | Enche o escudo | Seu escudo quebra |
| Azul | Enche a mana e dá a mana roxa | Você perde toda a mana, até a roxa, e a próxima vez |

- O dado rola na cor da carta e mostra o número. Só depois ele se transforma: dourado com faíscas no 20, cinza e rachado no 1.
- "Você" é quem jogou a carta, mesmo que o alvo seja outro.
- O dano da Falha pode eliminar quem jogou. O escudo ainda protege.
- Vale também para as azuis sem número e para as usadas como resposta.

#### Outros detalhes

- O dado só rola depois que o alvo responde.
- Quem leva a pilha com o +2 joga outra carta em seguida.
- As cartas de quem é eliminado vão para o fundo do descarte.
- Se você for eliminado, a partida acaba para você.
- O computador só cura e protege a si mesmo, e varia quem ataca.

### Provisório 🟡

#### Números de teste 🎮

Para confirmar depois de jogar. Ficam todos em `scripts/numeros.gd`.

| O quê | Valor |
| :--- | :--- |
| Vida no começo e no máximo | 40 |
| Mana no começo | 10 |
| Escudo no começo | 0 |
| Máximo de mana e de escudo | 40 |
| Mana ganha a cada vez | D20 (em média, 10,5) |
| Custo do efeito das cartas de número, do Coringa e do +4 | 20 |
| Custo do efeito do Block, do Reverse e do +2 | 10 |
| Cada passo da barra "Custo de mana" | 25% do preço, arredondado para cima |
| Custo do +2 em uma pilha | 10 para cada +2 dela, contando o seu |

#### Partidas do jogo de verdade

200 partidas por linha, só com o computador jogando, já com a mana roxa e o combo (versão 0.19.0):

| Jogadores | Terminam por eliminação | Jogadas, em média |
| :--- | :--- | :--- |
| 2 | 20% | 33 |
| 3 | menos de 1% | 38 |
| 4 | 1% | 49 |

#### Por que 20 e 10

Partidas simuladas com 2 jogadores do computador, 800 por linha, antes de o dado da vez parar com a mana cheia:

| Custo | Dá para pagar | Terminam por eliminação | Quem usa efeitos vence quem nunca usa |
| :--- | :--- | :--- | :--- |
| 10 em tudo | 98% | 28% | 60% |
| 15 em tudo | 91% | 24% | 59% |
| 20 em tudo | 79% | 17% | 58% |
| 20, com Block, Reverse e +2 a 10 | 80% | 20% | 57% |
| 25 em tudo | 67% | 13% | 52% |
| 30 em tudo | 55% | 6% | 49% |

Com 10, quase nunca faltava mana. Com 25 ou mais, o efeito quase não compensava. O computador gasta sempre que pode, então os números mostram só a direção.

#### O que a primeira simulação mostrou sobre D20 + número

Feita antes de o modo existir.

Golpes de cartas vermelhas de número para eliminar alguém sem escudo e sem cura:

| Vida | Golpes, em média | Chance de morrer em 1 golpe |
| :--- | :--- | :--- |
| 20 | 1,8 | 29% |
| 40 | 3,2 | 0% |
| 60 | 4,5 | 0% |

Partidas de 2 jogadores que terminam por eliminação. O resto termina com alguém zerando a mão:

| Vida | Uma azul paga 1 efeito | Uma azul paga 2 efeitos |
| :--- | :--- | :--- |
| 20 | 62% | 72% |
| 40 | 25% | 38% |
| 60 | 9% | 15% |

Em 150 partidas simuladas do Critical, cada pessoa joga cerca de 12 vezes com 4 jogadores e 9 com 8. A partida inteira passa de 47 para 71 jogadas, e a espera pela sua vez mais que dobra.

Com 4 jogadores, eliminar todos é raro: 23% a 37% com 20 de vida, e 2% a 5% com 40.

São estimativas: 8 mil partidas por caso, com jogadores simples do computador. Verdes e amarelas também usaram D20 + número, todos começaram com mana para 1 efeito e sem escudo, e os efeitos novos das cartas de ação ficaram de fora. A mana ganha a cada vez também não entrou.

### Propostas 💡

- A mão tem limite de 10 cartas.
- No máximo 1 Reação por jogada. Reação é uma carta usada fora da sua vez.
- Cada jogador escolhe um herói. Os valores abaixo são de antes do D20 e precisam ser revistos:

| Herói | Habilidade proposta |
| :--- | :--- |
| Guerreiro | Começa com 2 de escudo. Cartas vermelhas ganham +1. |
| Mago | Paga 1 de vida para trocar uma carta com a da mesa. |
| Ladino | Cartas de 1 a 3 causam +1 de dano. |
| Clérigo | Cartas verdes curam +1. |

### Efeitos especiais

✅ Efeitos definidos pelo autor. Todos já estão no jogo. 🎮

| Carta | Efeito | Gasta mana? |
| :--- | :--- | :--- |
| Vermelha de número | Causa dano ao alvo. | Sim |
| Verde de número | Recupera vida. | Sim |
| Amarela de número | Recupera escudo. | Sim |
| Azul, qualquer uma | Carrega sua mana. | Não, e é obrigatório |
| +2 | Você mesmo compra. O próximo não compra nem perde a vez. | Sim |
| Coringa | Quebra todo o escudo do alvo. | Sim |
| +4 | Quebra todo o escudo do alvo. Se escolher comprar, o próximo não compra nem perde a vez. | Sim |
| Block | Como resposta, cancela o efeito de uma carta. | Sim |
| Reverse | Como resposta, devolve o efeito que você receberia. | Sim |

---

## 6. Telas e controles

### Caminho do menu ✅

- **Sozinho:** Jogar → Um jogador → Modo → Número de adversários → Partida
- **Com outras pessoas:** Jogar → Multijogador → Criar uma sala, ou Entrar em uma sala → Sala de espera → Partida

O número de adversários vai de 1 a 3 e muda com duas setas. O jogo lembra o último número.

O menu inicial também tem:

- **Como jogar:** cinco páginas, "Como jogar", "Modo Critical", "Mana roxa e combo", "Modo Arena" e "Modo Sobrevivência".
- **Tutoriais:** partidas curtas que ensinam um assunto de cada vez.
- ✅ **Configurações:** idioma, som, tela cheia (sim ou não) e, no computador, o tamanho da janela. No navegador, quem manda no tamanho é ele: só há tela cheia.
- **Sair:** só fora do navegador.
- **Conta:** o botão no canto de cima, à esquerda, ainda cinza, com "Contas: em breve".
- ✅ **Voltar à partida:** aparece para quem caiu de uma sala, e some quando a partida não existe mais.

Na partida, os quadros dos jogadores:

- ✅ **Cada quadro:** à esquerda, o símbolo de cartas e o número; ao lado, o nome. No Critical, o número é maior que o nome, e a vida e a mana ficam embaixo do nome.
- ✅ **Um adversário:** o quadro fica em cima, no meio.
- ✅ **Vários adversários:** uma lista na direita mostra quem jogou por último, quem joga agora e o próximo. O botão "Ver todos" abre a lista inteira.
- 🟡 **Ver todos:** segurar mostra só enquanto segura; um toque curto deixa aberta até outro toque. Ela abre sozinha enquanto os dados da ordem rolam.
- 🟡 **Quem é atingido:** se não está entre os três, aparece embaixo do botão por um momento.
- 🟡 **Tela de mesa:** mostra todos em cima, sem lista.

Com o aparelho em pé, um aviso pede para girar. No Android, o Voltar do aparelho sobe uma tela.

### Opções do Critical e da Arena ✅

A tela do número de adversários e as configurações da sala têm as opções "Alvo livre" e "Ajudar outros", ligadas por padrão.

Têm também a barra "Custo de mana", sem número, com uma seta de cada lado. Vai de -3 a +3 e começa no meio:

| Passo | -3 | -2 | -1 | 0 | +1 | +2 | +3 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Cartas de número, Coringa e +4 | 5 | 10 | 15 | 20 | 25 | 30 | 35 |
| Block, Reverse, +2 e a primeira do combo | 3 | 5 | 8 | 10 | 13 | 15 | 18 |

- Vale igual para todos na partida, também para o computador.
- Na sala, só quem criou muda, e todos veem a barra.

### Nomes dos computadores ✅

- Na Sobrevivência, os inimigos não têm nome: são "Bot 1", "Bot 2"..., pela ordem de chegada. Só um computador no time das pessoas tem nome e [BOT].
- Nos outros modos, os nomes são sorteados a cada partida e sempre têm [BOT] na frente.
- Às vezes, o nome é o de um jogador: o seu apelido ou o de alguém visto em uma sala desde que o jogo abriu. Nada é guardado.
- Quem sai da partida deixa um computador com o próprio nome, como [BOT] Ana.
- Nos tutoriais, a adversária continua sendo a Bia.

### Aviso de erros ✅

Quando algo falha no aparelho de alguém, o jogo manda um aviso sozinho, para podermos corrigir.

- **Vai:** o erro, a versão do jogo, o navegador, o sistema, a placa de vídeo e o tamanho da tela.
- **Não vai:** o apelido, a conta, o código da sala e as cartas. O endereço de internet não é guardado.
- Erros iguais viram um só, com o número de vezes. Cada um some 30 dias depois da última vez.

| Urgência | O que é |
| :--- | :--- |
| Alta | O jogo não abre, trava, ou um erro que pode parar a partida. |
| Média | Um erro em outra parte do jogo ou na página, mas dá para continuar. |
| Baixa | Um enfeite que não apareceu, demora, internet ruim ou aparelho antigo demais. |

Um erro que se repete sobe um nível: o baixo com 20 vezes, o médio com 10. Demora, internet ruim e aparelho antigo não sobem. 🟡

Cada erro também tem uma situação: **novo**, **já visto** (analisado, mas ainda sem correção), **resolvido** (com a versão que corrigiu) ou **voltou**. Se um erro resolvido acontece de novo na versão corrigida, ou em outra mais nova, ele volta para a lista dos novos: a correção não bastou.

### Histórico da partida ✅

Em todos os modos, o botão "Histórico" abre a lista completa do que aconteceu, por cima da mesa. Ele também aparece na janela do fim.

- Cada carta jogada tem um número e a cor dela. Os efeitos ficam embaixo da carta que os causou.
- A lista abre nas últimas jogadas. Para ler o começo, é só rolar com o dedo, o mouse ou o teclado.
- A partida continua enquanto a lista está aberta, e as linhas novas entram no fim.
- No multijogador, quem cai recupera o que perdeu, até 250 linhas. Se quem criou a sala fechar o jogo e voltar, vêm as últimas 100.
- No tutorial, o botão não aparece.

### A mão ✅ 🎮

As cartas abrem em leque.

- **Mouse:** a carta apontada sobe e as 3 de cada lado se afastam. O clique joga.
- **Celular:** segure, arraste e solte na carta escolhida. Soltar fora da mão cancela.

Na sua vez, o contorno mostra o que dá para fazer:

| Contorno | O que quer dizer |
| :--- | :--- |
| Brilho azul, que pulsa com uma luz correndo em volta | A carta serve e você tem mana para usar o efeito |
| Carta escura com brilho azul apagado | A carta não serve agora, mas você tem mana para o efeito dela. Só aparece na sua vez |
| Brilho roxo | A carta faz parte de um combo que você pode pagar. A que só serve como segunda fica um pouco apagada |
| Dourado | A carta serve, sem efeito para pagar agora |
| Carta escura, sem brilho | A carta não serve |

As azuis de número, Block e Reverse ficam douradas: o efeito delas não é pago na hora de jogar.

### Avisos no meio da tela ✅ 🎮

| Aviso | Quando aparece |
| :--- | :--- |
| DRAW | O jogo compra por você |
| ONDA | Na Sobrevivência, começou uma onda. |
| REVIVE | Na Sobrevivência, um amigo voltou. |
| +1 BOT | Na Sobrevivência, um bot sem cartas chamou outro. |
| +7 | Na Arena e na Sobrevivência, alguém ficou sem cartas e recebeu uma mão nova. |
| LAST CARD | Alguém fica com 1 carta. Não aparece na Arena nem na Sobrevivência. A palavra é provisória 🟡, mas não pode ser "Critical", que confunde com o dado. |
| +2, +4, BLOCK, REVERSE | A carta é jogada. Em uma pilha de +2, o aviso mostra o total: +4, +6, +8... No Critical, BLOCK e REVERSE também aparecem nas respostas. |
| -2, -4 | Na Arena, o próximo jogador perdeu cartas. O -4 também tira a vez. |
| BREAK | Critical: um escudo é quebrado |
| SKIP | Critical: alguém perdeu a vez pela Falha da carta azul |
| COMBO | Critical: a segunda carta de um combo chegou à mesa |
| KO | Critical: alguém é eliminado |
| SUCESSO | Critical: o dado tirou 20 |
| FALHA | Critical: o dado tirou 1 |

Estas palavras são iguais em todos os idiomas, menos Sucesso e Falha, que são traduzidas.

### Efeitos nos quadros dos jogadores 🟡 🎮

Em todos os modos com vida, com qualquer número de jogadores. Aparecem quando o dado para, no quadro de quem recebe o efeito:

| Cor | O que aparece |
|---|---|
| Vermelha | Uma chama voa do quadro de quem atacou até o do alvo, que pisca e balança. Só então a vida desce. Com Reverse, ela volta de quem respondeu. Na Falha, não há chama: quem jogou se machuca. |
| Amarela | Uma proteção amarela se fecha em volta |
| Verde | A borda acende em verde, com luzinhas subindo |
| Azul | O mesmo, em azul; mais fraco no dado da vez |
| Mana roxa | O mesmo, em roxo e mais forte |

Uma arena com bonequinhos no lugar do dado foi testada em 02/01/2027, e o dono do jogo preferiu manter o dado.

### Ritmo das animações ✅ 🎮

Uma coisa de cada vez: a carta chega à mesa, depois vem o aviso ou o dado, e só então as barras mudam. A mana gasta vem antes: os cristais voam da barra até a carta, os outros andam para trás, e só então a carta vai para a mesa. Na resposta, é igual, e o aviso aparece quando a carta chega. Quando um dado dá mana, cada cristal que se completa voa do dado até a barra. Quando uma Falha tira a mana, os cristais estouram um a um, do último para o primeiro, e os cacos caem da barra; se o 1 tira só a roxa, só os roxos estouram. A próxima jogada do computador espera tudo aparecer.

- Quem compra, leva dano, se cura ou ganha escudo ou mana mostra um número ao lado da própria placa, como "+2" ou "-8".
- A barra que mudou acende, e o pedaço que entrou ou saiu fica claro por um instante.
- Os tempos ficam em `scripts/ritmo.gd`.

### Multijogador 🎮

Protótipo em teste. Funciona nos dois modos.

- ✅ **Criar sala:** qualquer aparelho pode criar, inclusive o navegador.
- ✅ **Configurações da sala:** a sala abre direto, com o padrão. Só quem criou vê o botão de mudar, e ele trava quando essa pessoa marca "Pronto". Todos veem as configurações.
- **Conta opcional:** criar, entrar, sair e excluir, com uma chave única. Quem não quer joga como convidado. Só cria conta quem confirma ter 18 anos ou mais; convidados jogam com qualquer idade. A página de privacidade fica em `/privacidade.html`. Por enquanto, o botão fica cinza no menu, com "Contas: em breve"; os detalhes estão em `Plano de contas e ranking.md`.
- ✅ **Tamanho da sala:** de 2 a 8 jogadores, mudado nas configurações. Contra o computador, continua de 1 a 3 adversários.
- **Padrão da sala:** Critical, 4 lugares, "Alvo livre" e "Ajudar outros" ligados.
- **Mudança nas configurações:** desmarca o "Pronto" de todos, para ninguém começar sem saber. Não dá para ter menos lugares do que pessoas.
- ✅ **Código da sala:** 4 letras e números, como AB23. Dá para selecionar, e um botão ao lado copia. Ninguém precisa saber endereços.
- ✅ **Sala de espera:** a partida começa quando todos marcarem "Pronto". Dá para desmarcar.
- ✅ **Queda:** quem cai tem 5 minutos para voltar ao mesmo lugar, mesmo se o jogo fechou. O menu mostra "Voltar à partida".
- **Enquanto a pessoa está fora:** os outros jogam normalmente. A partida só espera quando chega a vez dela, e mostra o tempo que falta.
- **Depois dos 5 minutos:** o computador assume o lugar. Se era quem criou a sala, ela fecha.
- ✅ **Segundo plano:** deixar o jogo escondido só conta como queda depois de 1 minuto. Os 5 minutos começam aí.
- ✅ **Desistir:** o botão de sair da partida pede confirmação. O computador assume na hora; se era quem criou a sala, ela fecha.
- ✅ **Apelido:** cada pessoa escreve o seu na sala de espera, e o jogo lembra dele. Tem até 12 letras. Se já houver um igual, ganha um número.
- **Lugares vazios:** o computador joga neles. Não há mínimo de pessoas para começar.
- **Cartas em segredo:** cada aparelho recebe só a própria mão. Dos outros, só a quantidade.
- **Quem é eliminado** assiste até o fim.
- **Jogar de novo:** no fim, o botão leva de volta à mesma sala de espera, já com "Pronto" marcado.

**Como funciona:** todos se conectam a um servidor pequeno, que repassa as mensagens. Quem criou a sala é o juiz e confere cada jogada. O servidor guarda uma cópia da partida, para o juiz também poder voltar.

✅ **Tela cheia:** no navegador, um botão no canto direito esconde o endereço e as barras. No iPhone, que não deixa sites fazerem isso, ele ensina a pôr o jogo na Tela de Início. Funciona no Chrome do Android; no Opera do Android não abriu, e o jogo avisa quando isso acontece.

✅ **Tela sempre ativa:** a tela do aparelho não apaga sozinha enquanto o jogo está aberto, no menu, na sala e na partida. Ao trocar de aba ou de aplicativo, volta ao normal. Navegadores antigos ou com a economia de bateria ligada podem não deixar.

✅ **Abertura no iPhone:** o jogo precisa do iOS 16.4 ou mais novo, em qualquer navegador do iPhone. Em um mais antigo, a página avisa logo, sem baixar o jogo. Se o jogo baixar e não abrir em 30 segundos, um aviso mostra um código: a letra é D (demora) ou E (erro), e o número é o ponto da trava (0 baixando, 1 preparando o motor, 2 ligando o jogo, 3 pintando as cartas).

✅ **Publicação:** o jogo está em `https://criticaldraw.onrender.com`. A página e as salas ficam juntas no Render, no plano grátis. Depois de 15 minutos sem ninguém, o site dorme e leva cerca de 1 minuto para abrir. Cada envio para a branch `claude` publica de novo e fecha as partidas em andamento.

**Falta:** testar uma partida inteira com dois aparelhos de verdade.

### Tela "mesa" no multijogador ✅

Um aparelho pode ser só a mesa, como uma TV ou um computador. Ele mostra as barras, a ordem e as cartas jogadas, e cada pessoa joga no próprio aparelho.

- ✅ **Como ligar:** na sala de espera, marcar "Só assistir (mesa)". Vale para qualquer pessoa, inclusive quem criou a sala.
- ✅ **Mais de uma mesa:** cabem até 4 por sala, em lugares extras. Elas não contam nos 2 a 8 jogadores.
- ✅ **Não é um jogador:** a mesa não tem nome nem número. Na sala, fica depois de todos, com o desenho de uma tela. Nenhum computador usa o apelido daquele aparelho.
- **Pronto:** a mesa também marca. Depois disso, não dá para mudar. Para esperar alguém, deixe para marcar depois que a pessoa entrar.
- ✅ **Só bots:** uma mesa sozinha já pode começar. A partida fica só entre os computadores.
- **Voltar a jogar:** é só desmarcar, se ainda houver um lugar livre.
- **Cartas em segredo:** a tela da mesa mostra só quantas cartas cada um tem.
- **Se a mesa sair:** a partida continua. Se foi ela que criou a sala, a sala fecha.

**Falta:** testar com uma TV e celulares de verdade.

---

### Carregamento no navegador ✅

A tela de carregamento mostra o D20 e o nome do jogo. O dado começa no 1, as faces acendem conforme o jogo baixa, e o 20 só aparece quando as cartas estão prontas. Se a internet falhar, um aviso oferece tentar de novo.

### Tutoriais interativos ✅

O botão "Tutoriais", no menu inicial, abre uma página com uma aba para cada modo. Cada aba é uma lista de tutoriais curtos, um por assunto, com o nome e uma frase sobre o que ele ensina. As páginas de ajuda também levam para lá, já na aba do modo.

Cada tutorial é uma partida curta contra a Bia, com cartas e dados já combinados. Nos momentos importantes, a cena congela, uma faixa explica o que está na tela (o dado, a mana, o dano, as compras), e o jogo só continua no botão "Próximo". Nas janelas de escolha, a faixa diz o que fazer e a seta mostra a opção certa. No fim, uma janela resume a regra.

**Clássico**

| Tutorial | O que ensina |
| :--- | :--- |
| 1. Cor e número | Combinar a cor ou o número, e a compra automática |
| 2. Coringa e +4 | Cartas que servem sempre, escolha da cor e as 4 cartas |
| 3. +2 e a pilha | Responder com outro +2, e o que acontece sem ele |
| 4. Bloqueio e Inverter | Tirar a vez e mudar o sentido, com três jogadores |
| 5. Última carta | O aviso de 1 carta e a vitória |

**Critical**

| Tutorial | O que ensina |
| :--- | :--- |
| 1. Barras e mana | As barras, o D20 do começo da vez, as azuis, Sucesso e Falha |
| 2. Atacar | As vermelhas, o alvo, o escudo da Bia, Sucesso e Falha |
| 3. Cura e escudo | As verdes, as amarelas, e o escudo recebendo o dano |
| 4. Responder a um ataque | Bloqueio e Inverter fora da vez, e a Bia também respondendo |
| 5. Quebrar o escudo | O efeito do Coringa e do +4, e quem compra as 4 cartas |
| 6. +2 com mana | Levar a pilha sem perder a vez |
| 7. Mana roxa | De onde ela vem, o dado roxo da vez, e que ela é gasta primeiro |
| 8. Combo | O brilho roxo, as duas cartas e os dois alvos |

**Arena**

| Tutorial | O que ensina |
| :--- | :--- |
| 1. Sem cartas | A mão nova de 7 cartas e o efeito da última carta |
| 2. +2 e +4 | Quem joga compra, e o +4 quebra o escudo |
| 3. -2 e -4 | Tirar cartas do próximo jogador |
| 4. Eliminar todos | Escolher o alvo entre dois adversários e vencer |

**Sobrevivência**

| Tutorial | O que ensina |
| :--- | :--- |
| 1. As ondas | O prêmio de cada bot que cai, a chegada de outro e o placar |
| 2. Reviver um amigo | Ficar sem cartas traz um amigo de volta |

Provisório 🧪: a divisão dos assuntos; todos ficam abertos, em qualquer ordem; o jogo não guarda quais já foram feitos; no fim, um botão leva ao seguinte; só a carta da lição pode ser jogada; dá para sair a qualquer momento; e o jogo não oferece um tutorial sozinho.

### Entrar por link ou QR Code ✅

Na sala de espera, o botão "QR Code" mostra um código grande, bom para uma mesa ou TV, e copia o link. Quem aponta a câmera do celular, ou abre o link, entra direto na sala pelo navegador. Quem já tinha um lugar na partida volta para ele. Se a sala não existe mais, o jogo avisa.

No celular, também dá para ler o QR Code sem sair do jogo: a página "Entrar em uma sala" mostra as duas formas lado a lado, em uma moldura com o passo a passo de cada uma: escrever o código ou ler o QR Code. O botão "Ler QR Code" abre a câmera por cima da tela e leva direto para a sala. Ele começa com a câmera de trás, e um botão ao lado do quadrado troca para a da frente. Um QR Code de outra coisa só mostra um aviso, e nenhum endereço é aberto. A imagem é lida no próprio aparelho: não é enviada nem guardada. O botão só aparece em aparelhos com toque, quando o navegador deixa usar a câmera.

**Falta:** testar com celulares de verdade, e fazer o leitor para o aplicativo de Android quando ele existir.

### Marca e versão ✅

O canto de baixo do menu, a tela de carregamento do navegador e a página de privacidade mostram "JakeDev™ 2026" e o número da versão.

| Parte do número | Quando sobe | Exemplo |
| :--- | :--- | :--- |
| Primeira | No lançamento na Steam, que será a 1.0.0 | 0.14.1 → 1.0.0 |
| Do meio | Quando entra uma novidade | 0.14.1 → 0.15.0 |
| Última | Quando é só ajuste ou correção | 0.14.1 → 0.14.2 |

A lista de todas as versões está em `VERSOES.md`.

No navegador, o jogo confere a versão com o servidor ao abrir e ao criar ou entrar em uma sala. Se a página estiver antiga, ela se atualiza sozinha; quem ia entrar em uma sala continua direto para ela. Isso nunca acontece no meio de uma partida. O programa de Windows ainda não se atualiza sozinho.

### Arte desenhada à mão 💡

No futuro, imagens desenhadas à mão devem substituir os desenhos feitos em código: cartas, dados, avisos e mesa. Os menus devem continuar como estão. Os modelos e o guia ficam em `desenhos/`.

## 7. O que falta decidir ❓

**Números**

1. Os 40 pontos de vida funcionam bem? Confirmar depois de jogar.
2. Os custos de 20 e de 10 são bons? Balancear com calma, testando.
3. O D20 de mana por vez é bom? Em média ele paga meio efeito de 20.
4. Os valores iniciais e os máximos das barras são bons?

**Partida**

5. Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou mais? Na Arena, isso pesa mais.
6. Os heróis entram no jogo? Quais?
7. No multijogador, a espera pela resposta mostra a todos que a pessoa tem Block ou Reverse. Isso é bom ou deve ficar escondido?
8. O custo roxo deve variar com o número da carta? A ideia está na tabela do combo.
9. Block e Reverse devem, por mais mana, ativar o efeito da cor deles?

**Arena e Sobrevivência**

10. Na Sobrevivência, qual é o ritmo final das ondas? Por enquanto, começa 1 bot por pessoa, um novo chega 10 jogadas depois de um morrer, e quem zera a mão chama outro. O autor quer regras mais complexas, ainda por definir.
11. Com quanta vida chega o primeiro bot, quanto ela cresce por onda e qual é o máximo? E o que faz a vida máxima das pessoas subir ou descer?
12. Quando um bot tira Falha em uma cura, quem é curado?

---

## 8. Glossário

| Palavra | Significado |
| :--- | :--- |
| Mesa | A carta de cima do descarte, com a qual é preciso combinar. |
| Monte | As cartas viradas, de onde se compra. |
| Descarte | As cartas já jogadas. |
| Cor ativa | A cor que vale agora. O Coringa pode mudá-la. |
| Sentido | A direção em que a vez passa. |
| Acumular | Responder a um +2 com outro +2, somando a conta. |
| D20 | O dado de 20 lados. |
| Mana | A barra azul, que paga os efeitos. No código, o nome é `energia`. |
| Mana roxa | Mana extra, que vem de um 20 em uma carta azul e é gasta primeiro. |
| Combo | Duas cartas de mesmo número na mesma vez. A primeira custa só mana roxa. |
| Sucesso e Falha | O 20 e o 1 no dado. |
| Resposta | Block ou Reverse usado fora da vez, contra um efeito. |
| Alvo livre | Opção que deixa escolher qualquer jogador como alvo. |
| [BOT] | Um jogador controlado pelo computador. |
| Mesa (tela) | Um aparelho que só mostra o jogo, sem cartas e sem vez. |

# CriticalDraw: documento do jogo

**Versão:** 0.3
**Última atualização:** 28/12/2026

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
| Plataformas | ✅ Android e computador. A versão de navegador serve para testes. |
| Engine | ✅ Godot 4 |
| Jogadores | 🎮 Você contra 1 a 3 adversários do computador |
| Multijogador | ✅ Planejado. O botão já existe, desativado. |
| Idiomas | 🎮 Português, inglês e espanhol |
| Duração da partida | 💡 10 a 20 minutos |

---

## 2. Modos de jogo

| Modo | Como funciona |
| :--- | :--- |
| **Clássico** | ✅ 🎮 O UNO comum, com as regras da seção 3. |
| **Critical** | ✅ Terá vida, dano e efeitos especiais (seção 5). 🎮 Enquanto eles não existem, joga igual ao Clássico. |

---

## 3. Regras do Clássico

Tudo nesta seção já está no jogo. 🎮

### Preparação

- Cada jogador começa com 7 cartas.
- A primeira carta da mesa é sempre um número.
- Você começa a partida.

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

✅ 🎮 O baralho é igual ao do UNO comum: 108 cartas em quatro cores: vermelho, azul, verde e amarelo.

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
- 🎮 Hoje, só outro +2 responde a um +2: nem o Coringa nem o +4 servem. Falta o autor confirmar.
- ✅ O +4 não acumula: ninguém pode respondê-lo.

Com 2 jogadores, o Inverter funciona como Bloqueio.

---

## 5. Modo Critical

### Decidido ✅

- Vida e dano existem só neste modo. O Clássico continua sendo o UNO comum.
- O dano mata: um jogador pode ser eliminado antes de alguém zerar a mão.
- Há duas formas de vencer: eliminar todos os adversários ou ficar com 0 cartas primeiro.
- Se a última carta causar dano, o dano não acontece, porque o jogador já venceu.
- Texto de efeito: uma frase direta, de até cerca de 12 palavras.

### Provisório 🟡

- As "cartas especiais" não são cartas novas: são efeitos dados às cartas que já existem. Ideia inicial do autor, pendente de confirmação.
- Cada jogador começa com 20 pontos de vida. É um valor de teste, para confirmar depois de jogar.
- Alvo livre: o jogador escolhe quem atacar.
- O +2 pode causar dano ou dar cartas, dependendo da situação. Falta definir quando acontece cada um.

### Propostas 💡

- A mão tem limite de 10 cartas.
- No máximo 1 Reação por jogada. Reação é uma carta usada fora da sua vez.
- O escudo recebe o dano antes da vida.
- Cada cor tem uma função:

| Cor | Função proposta |
| :--- | :--- |
| Vermelho | Ataque |
| Azul | Controle |
| Verde | Cura |
| Amarelo | Velocidade |

- Cada jogador escolhe um herói:

| Herói | Habilidade proposta |
| :--- | :--- |
| Guerreiro | Começa com 2 de escudo. Cartas vermelhas ganham +1. |
| Mago | Paga 1 de vida para trocar uma carta com a da mesa. |
| Ladino | Cartas de 1 a 3 causam +1 de dano. |
| Clérigo | Cartas verdes curam +1. |

### Efeitos especiais

❓ Nenhum foi definido. Cada efeito aprovado entra nesta tabela:

| Carta que já existe | Cor | Efeito (até 12 palavras) | Situação |
| :--- | :--- | :--- | :--- |
| | | | |

---

## 6. Telas e controles

### Caminho do menu ✅

Jogar → Um jogador → Modo → Número de adversários → Partida

O menu também tem Como jogar, Configurações (idioma e som) e Sair.

### A mão ✅ 🎮

As cartas abrem em leque.

- **Mouse:** a carta apontada sobe e as 3 de cada lado se afastam. O clique joga.
- **Celular:** segure, arraste e solte na carta escolhida. Soltar fora da mão cancela.

### Avisos no meio da tela ✅ 🎮

| Aviso | Quando aparece |
| :--- | :--- |
| DRAW | O jogo compra por você |
| CRITICAL | Alguém fica com 1 carta |
| +2, +4, BLOCK, REVERSE | A carta é jogada |

Estas palavras são iguais em todos os idiomas.

---

## 7. O que falta decidir ❓

1. Quais efeitos especiais o Critical terá, e em quais cartas?
2. Quando o +2 causa dano e quando dá cartas?
3. Os 20 pontos de vida funcionam bem? Confirmar depois de jogar.
4. O jogo usa energia ou só combina cor e número?
5. Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou 4?
6. Os heróis entram no jogo? Quais?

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

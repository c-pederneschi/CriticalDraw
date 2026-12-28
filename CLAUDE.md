# CriticalDraw

Responda sempre em português do Brasil. O autor está começando a usar o Claude Code: explique em palavras simples o que for fazer.

## Conceito

Jogo de cartas que mistura UNO com RPG, com combate parecido com Magic, só que mais simples. O projeto ainda está no design e não há código. A engine pretendida é Godot 4 (o `.gitignore` já está preparado).

## Arquivos

- `ia.md`: conceito atual (GDD 0.2) e conversa de design. É a referência principal.
- `Documentação Game.md`: modelo genérico, ainda não adaptado. Mana, criaturas e as cartas C001 a C005 são exemplos do modelo, não regras do jogo.
- `README.md`: notas sobre como estruturar um GDD de jogo de cartas.

## Regras do jogo

### Decidido

- O dano mata: um jogador pode ser eliminado antes de alguém zerar a mão. O foco é sobrevivência, não corrida para esvaziar a mão.

### Provisório

- Alvo livre: o jogador escolhe quem atacar. Ainda em estudo.
- O "+2" pode causar dano ou dar cartas, dependendo da situação. Falta definir a condição.

### Proposto, ainda não confirmado

- 2 a 4 jogadores, partidas de 10 a 20 minutos, 20 PV, mão inicial de 7 cartas (limite 10).
- Uma carta por turno, combinando cor ou valor com o topo do descarte. Quem não joga compra 1.
- No máximo 1 Reação por jogada.
- Cores: Vermelho (ataque), Azul (controle), Verde (cura), Amarelo (velocidade), Coringa.
- Heróis: Guerreiro, Mago, Ladino, Clérigo.

### Em aberto

- Usar energia ou só combinar cor/valor.
- O que acontece ao ficar com 0 cartas.
- Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou 4.

## Como trabalhar

- Não trate proposta como decisão. Pergunte antes de mudar uma regra decidida.
- Quando o autor decidir uma regra, atualize este arquivo na mesma alteração.
- Efeito de carta: uma frase direta, de até cerca de 12 palavras.
- Prefira a regra mais simples que possa ser testada em papel.
- Trabalhe na branch `claude`. Não altere a `main`, não abra pull request e não faça merge sem o autor pedir.

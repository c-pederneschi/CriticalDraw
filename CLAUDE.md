# CriticalDraw

Responda sempre em português do Brasil. O autor está começando a usar o Claude Code: explique em palavras simples o que for fazer.

## Conceito

Jogo de cartas que mistura UNO com RPG, com combate parecido com Magic, só que mais simples. Feito em Godot 4, com GDScript. O protótipo atual é o UNO comum contra o computador; vida, dano e funções especiais entram depois, uma de cada vez.

## Arquivos

- `ia.md`: conceito atual (GDD 0.2) e conversa de design. É a referência principal.
- `Documentação Game.md`: modelo genérico, ainda não adaptado. Mana, criaturas e as cartas C001 a C005 são exemplos do modelo, não regras do jogo.
- `README.md`: notas sobre como estruturar um GDD de jogo de cartas.
- `TAREFAS.md`: tarefas futuras já aprovadas pelo autor.
- `scripts/regras.gd`: regras da partida, sem nada visual. Funções especiais das cartas entram em `_aplicar_efeito()`.
- `scripts/main.gd`: tela do jogo.
- `scripts/leque.gd`: a mão em leque, com mouse, dedo e teclado.
- `scripts/carta_visual.gd`, `scripts/desenho.gd` e `scripts/arte.gd`: desenho das cartas, cores, dado e emblemas.
- `scripts/robo.gd`: decisões dos adversários do computador.
- `testes/`: testes das regras (`teste_regras.tscn`) e da tela (`teste_tela.tscn`).

## Regras do jogo

### Decidido

- O dano mata: um jogador pode ser eliminado antes de alguém zerar a mão.
- Vence quem eliminar todos os adversários ou esvaziar a mão primeiro (ficar com 0 cartas).
- Quem joga a última carta vence na hora: se ela causar dano, o dano não acontece.
- O +2 acumula: quem recebe pode responder com outro +2 de qualquer cor; quem não responde compra tudo e perde a vez.
- O +4 pode ser jogado a qualquer momento e não acumula.
- Se nenhuma carta servir, o jogo compra 1 automaticamente. Se a comprada servir, a pessoa escolhe jogar ou passar.
- O jogo avisa sozinho quando alguém fica com 1 carta.
- Mão em leque: a carta sob o mouse sobe e as 3 de cada lado se afastam. No celular, segurar, arrastar e soltar na carta escolhida.
- Engine: Godot 4 desde o início. Plataformas planejadas: Android e computador.
- Começar pelo UNO comum e adicionar as novas funções depois.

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
- Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou 4.

## Como trabalhar

- Não trate proposta como decisão. Pergunte antes de mudar uma regra decidida.
- Quando o autor decidir uma regra, atualize este arquivo na mesma alteração.
- Efeito de carta: uma frase direta, de até cerca de 12 palavras.
- Prefira a regra mais simples que possa ser testada em papel.
- Trabalhe na branch `claude`. Não altere a `main`, não abra pull request e não faça merge sem o autor pedir.

# CriticalDraw

Responda sempre em português do Brasil. O autor está começando a usar o Claude Code: explique em palavras simples o que for fazer.

## Conceito

Jogo de cartas que mistura UNO com RPG, com combate parecido com Magic, só que mais simples. Feito em Godot 4, com GDScript. O protótipo atual é o UNO comum contra o computador; vida, dano e funções especiais entram depois, uma de cada vez.

## Arquivos

- `Documentação Game.md`: documento oficial do jogo, com o que está decidido, provisório, proposto e em aberto. É a referência principal.
- `README.md`: notas sobre como estruturar um GDD de jogo de cartas.
- `TAREFAS.md`: tarefas aprovadas pelo autor, feitas e a fazer.
- `scripts/regras.gd`: regras da partida, sem nada visual. Funções especiais das cartas entram em `_aplicar_efeito()`.
- `scripts/main.gd`: tela do jogo.
- `scripts/menu.gd`: menu inicial, escolha do modo, ajuda e configurações.
- `idiomas/`: todos os textos do jogo, um arquivo por idioma. `scripts/idiomas.gd` lê a pasta sozinho: para um idioma novo, basta copiar `pt.gd` com o código do idioma no nome (como `fr.gd`), trocar o `NOME` e traduzir.
- `scripts/efeitos.gd`: avisos flutuantes e animações.
- `scripts/leque.gd`: a mão em leque, com mouse, dedo e teclado.
- `scripts/carta_visual.gd`, `scripts/desenho.gd` e `scripts/arte.gd`: desenho das cartas, cores, dado e emblemas.
- `scripts/robo.gd`: decisões dos adversários do computador.
- `testes/`: testes das regras (`teste_regras.tscn`), da tela (`teste_tela.tscn`) e do menu (`teste_menu.tscn`).
- `testes/montar.js`: monta o jogo e os testes para abrir no navegador. Precisa de `build/base.html`, que fica só neste computador.

## Regras do jogo

### Decidido

- Vida e dano existem só no modo Critical. O Clássico continua sendo o UNO comum.
- O baralho do Clássico é igual ao do UNO comum: 108 cartas.
- No Critical, o dano mata: um jogador pode ser eliminado antes de alguém zerar a mão.
- Vence quem esvaziar a mão primeiro (ficar com 0 cartas). No Critical, também vence quem eliminar todos os adversários.
- Quem joga a última carta vence na hora: se ela causar dano, o dano não acontece.
- O +2 acumula: quem recebe pode responder com outro +2 de qualquer cor; quem não responde compra tudo e perde a vez.
- O +4 pode ser jogado a qualquer momento. Não acumula e ninguém pode respondê-lo.
- Se nenhuma carta servir, o jogo compra 1 automaticamente. Se a comprada servir, a pessoa escolhe jogar ou passar.
- O jogo avisa sozinho quando alguém fica com 1 carta.
- Dois modos. Clássico: o UNO como está hoje. Critical: terá vida, dano e efeitos especiais; enquanto eles não existem, joga igual ao Clássico.
- Menu: Jogar, depois Um jogador ou Multijogador (desativado por enquanto), depois o modo e o número de adversários.
- Avisos flutuantes no meio da tela: Draw (compra automática), Critical (alguém com 1 carta), +2, +4, Block e Reverse.
- Mão em leque: a carta sob o mouse sobe e as 3 de cada lado se afastam. No celular, segurar, arrastar e soltar na carta escolhida.
- Engine: Godot 4 desde o início. Plataformas planejadas: Android e computador.
- Começar pelo UNO comum e adicionar as novas funções depois.

### Provisório

- As "cartas especiais" do Critical não são cartas novas: são efeitos dados às cartas que já existem. Ideia inicial do autor, pendente de confirmação.
- No Critical, cada jogador começa com 20 pontos de vida. Valor de teste, para confirmar depois de jogar.
- Alvo livre: o jogador escolhe quem atacar. Ainda em estudo.
- O "+2" pode causar dano ou dar cartas, dependendo da situação. Falta definir a condição.

### Proposto, ainda não confirmado

- 2 a 4 jogadores, partidas de 10 a 20 minutos, mão inicial de 7 cartas (limite 10).
- Uma carta por turno, combinando cor ou valor com o topo do descarte. Quem não joga compra 1.
- No máximo 1 Reação por jogada.
- Cores: Vermelho (ataque), Azul (controle), Verde (cura), Amarelo (velocidade), Coringa.
- Heróis: Guerreiro, Mago, Ladino, Clérigo.

### Em aberto

- Quais efeitos especiais o Critical terá e em quais cartas.
- Usar energia ou só combinar cor/valor.
- Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou 4.

## Como trabalhar

- Não trate proposta como decisão. Pergunte antes de mudar uma regra decidida.
- Quando o autor decidir uma regra, atualize este arquivo e o `Documentação Game.md` na mesma alteração.
- Efeito de carta: uma frase direta, de até cerca de 12 palavras.
- Prefira a regra mais simples que possa ser testada em papel.
- Nenhum texto visível fica no código: crie a chave em todos os arquivos de `idiomas/`. As palavras Draw, Critical, Block e Reverse dos avisos não são traduzidas.
- Teste sempre no navegador, com o jogo montado por `testes/montar.js`. Os resultados aparecem no console da página.
- Trabalhe na branch `claude`. Não altere a `main`, não abra pull request e não faça merge sem o autor pedir.

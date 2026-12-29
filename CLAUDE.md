# CriticalDraw

Responda sempre em português do Brasil. O autor está começando a usar o Claude Code: explique em palavras simples o que for fazer.

## Conceito

Jogo de cartas que mistura UNO com RPG, com combate parecido com Magic, só que mais simples. Feito em Godot 4, com GDScript. O protótipo tem dois modos contra o computador: o UNO comum e o Critical, que está em teste.

## Arquivos

- `Documentação Game.md`: documento oficial do jogo, com o que está decidido, provisório, proposto e em aberto. É a referência principal.
- `README.md`: notas sobre como estruturar um GDD de jogo de cartas.
- `TAREFAS.md`: tarefas aprovadas pelo autor, feitas e a fazer.
- `scripts/regras.gd`: regras da partida, sem nada visual. Os efeitos especiais do Critical ficam no fim do arquivo.
- `scripts/numeros.gd`: números do Critical (vida, energia, custo). Mude aqui para balancear.
- `scripts/main.gd`: tela do jogo.
- `scripts/menu.gd`: menu inicial, escolha do modo, ajuda e configurações.
- `idiomas/`: todos os textos do jogo, um arquivo por idioma. `scripts/idiomas.gd` lê a pasta sozinho: para um idioma novo, basta copiar `pt.gd` com o código do idioma no nome (como `fr.gd`), trocar o `NOME` e traduzir.
- `scripts/efeitos.gd`: avisos flutuantes e animações.
- `scripts/barras.gd`: as barras de vida, energia e escudo.
- `scripts/leque.gd`: a mão em leque, com mouse, dedo e teclado.
- `scripts/carta_visual.gd`, `scripts/desenho.gd` e `scripts/arte.gd`: desenho das cartas, cores, dado e emblemas.
- `scripts/robo.gd`: decisões dos adversários do computador.
- `testes/`: testes das regras (`teste_regras.tscn`), da tela (`teste_tela.tscn`) e do menu (`teste_menu.tscn`).
- `testes/montar.js`: monta o jogo e os testes para abrir no navegador. Precisa de `build/base.html`, que fica só neste computador.
- `testes/gerar.js`: gera o jogo com o Godot instalado, como em `node testes/gerar.js Windows build/CriticalDraw.exe`. Os modelos de cada plataforma ficam em `export_presets.cfg`.

## Regras do jogo

### Decidido

- Vida e dano existem só no modo Critical. O Clássico continua sendo o UNO comum.
- O baralho do Clássico é igual ao do UNO comum: 108 cartas.
- No Critical, o dano mata: um jogador pode ser eliminado antes de alguém zerar a mão.
- Vence quem esvaziar a mão primeiro (ficar com 0 cartas). No Critical, também vence quem eliminar todos os adversários.
- Quem joga a última carta vence na hora: se ela causar dano, o dano não acontece. Vale também para a carta usada como resposta, fora da vez.
- O +2 acumula: quem recebe pode responder com outro +2 de qualquer cor; quem não responde compra tudo e perde a vez. Só outro +2 responde: nem o Coringa nem o +4 servem.
- O +4 pode ser jogado a qualquer momento. Não acumula e ninguém pode respondê-lo.
- Se nenhuma carta servir, o jogo compra 1 automaticamente. Se a comprada servir, a pessoa escolhe jogar ou passar.
- No Critical, as "cartas especiais" são efeitos dados às cartas que já existem, não cartas novas.
- No Critical, cada jogador tem 3 barras sem número visível: vida (vermelha), energia (azul) e escudo (amarela). O escudo recebe o dano antes da vida.
- Efeitos por cor: vermelha dá dano, verde recupera vida, amarela recupera escudo, azul carrega energia.
- O efeito da azul é obrigatório e gratuito. Os outros gastam energia e são opcionais: sem gastar, a carta é jogada sem efeito especial.
- Dado: cartas de número com efeito rolam D20 + número. Toda carta azul rola o D20 para carregar energia; as azuis sem número rolam só o D20. As outras cartas não rolam.
- Quem usa um efeito especial pode escolher o alvo. A opção "Alvo livre", ligada por padrão, fica junto da de ajudar outros: desligada, só o próximo jogador pode ser afetado. Nas verdes e amarelas, escolher outro jogador é a opção "Ajudar outros", ligada por padrão e bem visível ao iniciar o jogo: com as duas ligadas, você cura qualquer um da mesa; só com ela, você ou o próximo.
- Efeitos das cartas de ação no Critical: +2 faz você mesmo comprar, e o próximo não compra nem perde a vez; Coringa e +4 quebram todo o escudo; o +4 também pode fazer você mesmo comprar, e aí o próximo não compra nem perde a vez; Block cancela o efeito de uma carta; Reverse devolve o efeito que você receberia. Os efeitos do Block e do Reverse só valem como resposta.
- Block e Reverse de qualquer cor podem ser usados como resposta (são 16 no baralho). A resposta não muda a cor da mesa. Block pode cancelar um Reverse, mas não outro Block. Reverse não responde a outro Reverse. Contra o Coringa, só o Block funciona, e salva o escudo. Nenhum dos dois funciona contra cartas de comprar (+2 e +4).
- +2 com energia pode responder a uma pilha de +2: você leva todas as cartas, incluindo as 2 do seu +2, mas não perde a vez. O custo cresce com o tamanho da pilha.
- No Critical, o dado só rola depois da resposta. Quem leva a pilha com o +2 joga outra carta em seguida.
- As cartas de quem é eliminado vão para o fundo do descarte. Se você for eliminado, a partida acaba para você.
- O jogo avisa sozinho quando alguém fica com 1 carta.
- Dois modos. Clássico: o UNO como está hoje. Critical: tem vida, dano e efeitos especiais.
- Menu: Jogar, depois Um jogador ou Multijogador (desativado por enquanto), depois o modo e o número de adversários (1 a 3, mudado por duas setas).
- Avisos flutuantes no meio da tela: Draw (compra automática), Critical (alguém com 1 carta), +2, +4, Block e Reverse. No Critical, também Break (escudo quebrado) e KO (jogador eliminado).
- Mão em leque: a carta sob o mouse sobe e as 3 de cada lado se afastam. No celular, segurar, arrastar e soltar na carta escolhida.
- Engine: Godot 4 desde o início. Plataformas planejadas: Android e computador.
- Começar pelo UNO comum e adicionar as novas funções depois.

### Provisório

- Números de teste do Critical, para confirmar depois de jogar: 40 de vida, 10 de energia e 0 de escudo no começo; barras de até 40; 3 de energia por vez; custo de 10 por efeito e, em uma pilha, 10 para cada +2 dela.

### Proposto, ainda não confirmado

- 2 a 4 jogadores, partidas de 10 a 20 minutos, mão inicial de 7 cartas (limite 10).
- Uma carta por turno, combinando cor ou valor com o topo do descarte. Quem não joga compra 1.
- No máximo 1 Reação por jogada.
- Heróis: Guerreiro, Mago, Ladino, Clérigo.

### Em aberto

- Custo em energia de cada efeito: balancear com calma, testando.
- Multijogador com uma instância do jogo servindo de "mesa" na tela principal. Em avaliação.
- Se os jogadores não gostarem da pilha de +2: talvez criar uma opção de ligar e desligar em que um +4 fecha a pilha.
- Como evitar que todos ataquem o mesmo jogador em partidas de 3 ou 4.

## Como trabalhar

- Não trate proposta como decisão. Pergunte antes de mudar uma regra decidida.
- Quando o autor decidir uma regra, atualize este arquivo e o `Documentação Game.md` na mesma alteração.
- Efeito de carta: uma frase direta, de até cerca de 12 palavras.
- Prefira a regra mais simples que possa ser testada em papel.
- Nenhum texto visível fica no código: crie a chave em todos os arquivos de `idiomas/`. As palavras Draw, Critical, Block, Reverse, Break e KO dos avisos não são traduzidas.
- Teste sempre no navegador, com o jogo montado por `testes/montar.js`. Os resultados aparecem no console da página.
- Trabalhe na branch `claude`. Não altere a `main`, não abra pull request e não faça merge sem o autor pedir.

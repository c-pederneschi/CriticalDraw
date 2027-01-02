# Tarefas

## Etapas do desenvolvimento

Cada etapa pronta tem uma marca no histórico do Git. As versões para jogar ficam em `build/etapas/`, só neste computador.

| Etapa | O que tem | Marca |
| :--- | :--- | :--- |
| 1. Inicial | Primeiro UNO jogável | `etapa-1-inicial` (`af3cec0`) |
| 2. Menu | Clássico com menu, idiomas, avisos e animações | `etapa-2-menu` (`9010f86`) |
| 3. Critical | Vida, energia, escudo e efeitos | `etapa-3-critical` (`fcba43d`) |
| 4. Multijogador | Em andamento: salas com código, Pronto e volta em 5 minutos | |

Depois disso, cada envio tem um número de versão. A lista está em `VERSOES.md`.

Ideias aprovadas pelo autor.

## Feito

### Avisos no meio da tela

Um texto flutuante aparece no meio da tela e some sozinho.

- [x] **Draw**: quando a compra automática acontecer.
- [x] **Last Card**: quando qualquer jogador ficar com uma única carta, incluindo você. No começo, a palavra era Critical.
- [x] **+2**: quando alguém jogar um +2.
- [x] **+4**: quando alguém jogar um +4.
- [x] **Block**: quando alguém jogar um Bloqueio.
- [x] **Reverse**: quando alguém jogar um Inverter.
- [x] No Critical: **Break**, **KO**, **Skip**, **Combo**, **Sucesso** e **Falha**.
- [x] Em uma pilha de +2, o aviso mostra o total.
- [x] Resposta com Block ou Reverse: aviso com as duas cartas e o que aconteceu com o efeito.

### Animações

- [x] As cartas voam do monte até a mão, uma depois da outra.
- [x] A carta jogada gira, bate na mesa e solta uma onda. Cartas de ação e coringas soltam faíscas.
- [x] As setas do sentido giram quando alguém joga um Inverter.
- [x] O painel de quem foi atingido balança e a tela treme no Critical.
- [x] Animações mais lentas e em ordem: carta, aviso ou dado, e depois as barras.
- [x] Um número ao lado de cada jogador mostra compras, dano, cura, escudo e mana.
- [x] Sucesso no 20 (dado dourado) e Falha no 1 (dado rachado).
- [x] Conta opcional com chave única: criar, entrar, sair e excluir. O servidor da internet já guarda no Neon. Na tela inicial, o botão fica cinza, com "em breve".
- [x] Servidor pronto para guardar as contas no Neon, testado com um Postgres neste computador.
- [x] Criar o projeto no Neon e testar com ele.
- [x] Ligar o servidor da internet ao Neon.
- [ ] Ativar o botão da conta na tela inicial.
- [x] Marca e versão na tela, com a numeração em `VERSOES.md`.
- [x] Página de privacidade em 3 idiomas e confirmação de 18 anos para criar conta.
- [ ] Pôr o contato público na página de privacidade, antes de abrir as contas na internet.
- [x] Tutorial: a cena congela e explica o dado, a mana, o dano e as compras, com o botão "Próximo".
- [x] Barra "Custo de mana" antes da partida, sozinho e na sala, de -3 a +3.
- [x] Um D20 no começo da vez recupera a mana, com o dado ao lado do jogador.
- [x] Brilho azul nas cartas que dá para jogar com efeito.
- [x] O dado rola no fim da partida e cai papel picado na vitória.

### Menu inicial

- [x] Tela inicial com Jogar, Como jogar, Tutoriais, Configurações e Sair (Sair não aparece no navegador).
- [x] Jogar leva a Um jogador ou Multijogador.
- [x] Escolha do modo: Critical ou Clássico.

### Idiomas

- [x] Textos separados do código, na pasta `idiomas/`.
- [x] Idiomas novos reconhecidos sozinhos: basta pôr o arquivo na pasta.
- [x] Página de configurações com o idioma (português, inglês e espanhol) e o som.

### Modo Critical

- [x] Barras de vida, mana e escudo, sem mostrar os números.
- [x] Efeitos especiais das cartas, com o D20 na tela, a escolha do alvo e as respostas com Block e Reverse.
- [x] Opção de usar verdes e amarelas em outro jogador: ligada por padrão e em destaque ao iniciar o jogo.
- [x] Opção "Alvo livre": desligada, só o próximo jogador pode ser afetado.
- [x] Páginas de ajuda do Critical e da mana roxa com combo.

## A fazer

- [ ] Balancear os números do Critical, em `scripts/numeros.gd`.
- [x] Modo Arena, sozinho e online, com ajuda e 3 tutoriais.
- [x] Cartas -2 e -4 na Arena, com ajuda e tutorial.
- [x] Brilho azul e roxo com reserva, para aparelhos em que a luz animada falha.
- [x] Decidir reviver, dados a cada inimigo morto, Falha na cura e recorde da Sobrevivência.
- [ ] Decidir o que falta da Sobrevivência, como o ritmo das ondas: seção 7 de `Documentação Game.md`.
- [x] Modo Sobrevivência, sozinho e online, com ajuda e 2 tutoriais.
- [ ] Guardar o recorde da Sobrevivência, quando as contas forem ligadas.

### Multijogador

- [x] Protótipo: criar sala, entrar com um código e jogar nos dois modos.
- [x] Jogar entre o Windows e o navegador, no mesmo computador.
- [x] Criar salas também no navegador.
- [x] Sala de espera em que todos marcam "Pronto".
- [x] Voltar à partida em até 5 minutos depois de cair.
- [x] Esperar 1 minuto antes de tratar segundo plano como queda.
- [x] Botão "Desistir" com confirmação.
- [x] Apelido na sala de espera.
- [x] Criar a sala direto e mudar as configurações dentro dela.
- [x] Visual novo da sala de espera.
- [x] Preparar a página e as salas para o Render.
- [x] Publicar no Render: `https://criticaldraw.onrender.com`.
- [x] Pôr o endereço do Render na versão de Windows.
- [x] Botão de tela cheia no navegador.
- [x] Manter a tela do aparelho ligada enquanto o jogo está aberto.
- [x] Opção "Só assistir (mesa)" na sala de espera.
- [x] Salas de até 8 jogadores.
- [x] Mais de uma mesa por sala, até 4.
- [x] Arrastar as cartas sem travar na versão de navegador.
- [ ] Conferir o arrastar em um celular de verdade.
- [ ] Testar a mesa com uma TV e celulares.
- [ ] Testar uma partida inteira com dois aparelhos diferentes, um deles celular.
- [x] A página do navegador confere a versão com o servidor e se atualiza sozinha.
- [x] Copiar e selecionar o código da sala.

### Navegador

- [x] Tela de carregamento do CriticalDraw.
- [x] Cartas brancas depois de mudar o tamanho da tela.
- [ ] Conferir o carregamento e as cartas em um celular de verdade.

### Tutorial e convite

- [x] Tutorial interativo do Clássico, na página "Como jogar".
- [x] Tutorial interativo do Critical, na página "Modo Critical".
- [x] Página "Tutoriais", com uma aba para cada modo e um tutorial curto para cada assunto.
- [x] Entrar na sala por link ou QR Code.
- [x] Ler o QR Code de dentro do jogo, no navegador do celular.
- [ ] Ler o QR Code com um celular de verdade, pela câmera comum e pelo jogo.
- [ ] Leitor de QR Code no aplicativo de Android, quando ele existir.

### Cartões, bots e publicação

- [x] Barras mais grossas, com o escudo por cima da vida.
- [x] Nomes sorteados para os computadores, com [BOT] na frente.
- [x] Sala sem mínimo de pessoas: uma mesa sozinha assiste a uma partida só de bots.
- [x] Combo: duas cartas de mesmo número, a primeira paga com mana roxa.
- [x] A resposta vira a carta do topo e muda a cor da pilha; Block contra Reverse só bloqueia o dano.
- [x] Aviso de erros dos aparelhos dos jogadores, com urgência baixa, média ou alta.
- [x] Inimigos da Sobrevivência sem nome: Bot 1, Bot 2...
- [ ] Estudar: Block e Reverse, por mais mana, ativarem o efeito da cor deles.
- [x] Mana roxa, e o 20 e o 1 no dado do começo da vez.
- [x] Pasta `prints/`, com todas as telas, para anotar ajustes de layout.
- [x] Botão "Histórico", com a lista completa da partida.
- [ ] Separar o site de teste (branch `claude`) do site de verdade (branch `main`). Só quando o domínio .com for comprado; cada site com o próprio banco de contas.

### Organização do código

Nada muda para quem joga. Cada etapa tem o próprio envio, com todos os testes antes.

- [x] 1. Limpeza: sobras, comentários e convenções escritas no `CLAUDE.md`.
- [x] 2. Peças comuns (`scripts/pecas.gd`) e opções guardadas (`scripts/opcoes.gd`).
- [x] 3. Perguntas sobre a regra no lugar do nome do modo.
- [x] 4. Dividir `scripts/main.gd`: salas online (`salas.gd`), avisos (`avisos.gd`) e janelas (`janelas.gd`).
- [x] 5. Dividir `scripts/menu.gd`: ajuda (`menu_ajuda.gd`), conta (`menu_conta.gd`) e salas (`menu_sala.gd`).
- [x] 6. Preparar times e a entrada de bots no meio da partida, só nas regras. Faltam a tela e as salas, junto com a Sobrevivência.

### Arte desenhada à mão

- [x] Exportar em PNG tudo o que o jogo desenha, com um guia em `desenhos/`.
- [ ] Desenhar as imagens novas.
- [ ] Fazer o jogo usar as imagens de `desenhos/prontos/`.
- [x] Efeitos das 5 cores nos quadros dos jogadores.
- [ ] Bonequinhos na tela (ideia do dono do jogo). Uma primeira versão, com arena no lugar do dado, não agradou: só voltar a isto se ele pedir.
  - Critical com alvo livre: na sua vez, aparecem todos os bonequinhos que você pode escolher. O escolhido vai para a sua frente.
  - Critical sem alvo livre: na sua vez, o bonequinho que você vai atacar já fica na sua frente.
  - Clássico: uma mesinha com os personagens jogando, com um gráfico um pouco melhor.

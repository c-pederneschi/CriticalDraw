# Versões do CriticalDraw

O número tem três partes, como em 0.14.1:

- **Primeira:** fica em 0 durante o desenvolvimento. A 1.0.0 é o lançamento na Steam.
- **Do meio:** sobe quando entra uma novidade para quem joga. A última volta a 0.
- **Última:** sobe quando é só ajuste ou correção.

Mudança só de documentação, testes ou ferramentas não muda o número. Vários ajustes no mesmo envio contam como uma versão só. O número fica em `project.godot` (`config/version`), e o jogo e as páginas leem de lá.

As versões até a 0.13.1 foram numeradas depois, pelo histórico do Git.

| Versão | Data | O que mudou | Commit |
| :--- | :--- | :--- | :--- |
| 0.31.0 | 02/01/2027 | Efeitos das cartas nos quadros dos jogadores: a chama do ataque, a proteção do escudo e as luzes da cura e da mana | |
| 0.30.0 | 02/01/2027 | Quadros novos, com o número de cartas à esquerda; com vários adversários, lista na direita com "Ver todos"; tela cheia e tamanho da janela nas configurações; a mesa não é mais tratada como jogador; o botão de voltar some quando a partida acabou | `f248511` |
| 0.29.0 | 02/01/2027 | Todos rolam um D20 no começo da partida para definir a ordem | `7c3f672` |
| 0.28.0 | 02/01/2027 | Na Falha, os cristais de mana estouram | `6bfc438` |
| 0.27.0 | 02/01/2027 | Os cristais de mana voam até a carta e do dado até a barra; os completos têm um brilho sutil | `2de324d` |
| 0.26.0 | 02/01/2027 | A mana aparece em 8 cristais de 5, que enchem aos poucos | `659beba` |
| 0.25.0 | 02/01/2027 | Brilho azul apagado nas cartas que a sua mana paga, mas que não servem agora | `bac16aa` |
| 0.24.1 | 02/01/2027 | A mana gasta desce assim que a carta sai da mão ou quando o aviso da reação aparece, sem esperar o dado | `acd6bec` |
| 0.24.0 | 02/01/2027 | A resposta vira a carta do topo e muda a cor; Block contra Reverse só bloqueia o dano; inimigos da Sobrevivência são Bot 1, Bot 2...; a mana não desce mais junto com os dados do prêmio; o jogo avisa dos erros, com urgência | `330c834` |
| 0.23.1 | 02/01/2027 | O brilho azul e roxo das cartas aparece também nos aparelhos em que a luz animada falha | `f1b1e3a` |
| 0.23.0 | 02/01/2027 | Cartas novas na Arena: -2 e -4, que tiram cartas do próximo jogador; com ajuda e tutorial | `09f12cd` |
| 0.22.0 | 01/01/2027 | Modo Sobrevivência, sozinho e online: até 4 pessoas contra ondas de bots; com página de ajuda e 2 tutoriais | `89b6e51` |
| 0.21.7 | 01/01/2027 | Sobrevivência, ainda fora do menu: 1 bot por pessoa, um novo 10 jogadas depois de outro morrer, e bot sem cartas chama outro | `d965371` |
| 0.21.6 | 01/01/2027 | Regras preparadas por dentro para o modo Sobrevivência, que ainda não aparece no menu | `0eda78b` |
| 0.21.5 | 01/01/2027 | Menu dividido em partes menores por dentro; nada muda para quem joga | `96ef1fd` |
| 0.21.4 | 01/01/2027 | Tela do jogo dividida em partes menores por dentro; nada muda para quem joga | `6b27d16` |
| 0.21.3 | 01/01/2027 | Código mais organizado por dentro; nada muda para quem joga | `9cf2150` |
| 0.21.2 | 31/12/2026 | O quadro de quem foi eliminado não volta a acender | `37ea3c7` |
| 0.21.1 | 31/12/2026 | iPhone parado no 19 ao abrir: avisa quando o iOS é antigo, abre mesmo se o armazenamento não responder e mostra um código se travar | `ac9a4bd` |
| 0.21.0 | 31/12/2026 | A tela do aparelho não apaga sozinha enquanto o jogo está aberto, também no navegador | `79c0aaa` |
| 0.20.0 | 31/12/2026 | Modo Arena, sozinho e online: só vence quem eliminar todos; com página de ajuda e 3 tutoriais | `830a56f` |
| 0.19.0 | 31/12/2026 | Página "Tutoriais", com uma aba para cada modo e 13 tutoriais curtos por assunto | `87be231` |
| 0.18.0 | 31/12/2026 | Combo de duas cartas, mana roxa, 20 e 1 novos nos dados de mana, e a barra azul se chama mana | `b3614fa` |
| 0.17.0 | 31/12/2026 | Botão "Histórico" com a lista completa de cartas e efeitos | `dd4168e` |
| 0.16.0 | 31/12/2026 | Barras novas, nomes sorteados com [BOT] e salas sem mínimo de pessoas, até só com bots | `f81fce7` |
| 0.15.0 | 31/12/2026 | A página do navegador confere a versão com o servidor e se atualiza sozinha | `3e9ecee` |
| 0.14.1 | 31/12/2026 | Regra de numeração definida e lista de versões | `6a14643` |
| 0.14.0 | 31/12/2026 | Marca JakeDev™ e versão no menu, no carregamento e na privacidade; servidor ligado ao banco das contas (enviada junto com a 0.14.1) | |
| 0.13.1 | 31/12/2026 | Todos os textos nos arquivos de idioma | `9285ade` |
| 0.13.0 | 31/12/2026 | Código e QR Code na mesma página, e troca de câmera | `0f43722` |
| 0.12.1 | 31/12/2026 | Botão de ler QR Code em Multijogador | `c32bfd7` |
| 0.12.0 | 31/12/2026 | Aviso das respostas e leitor de QR Code | `f7e5d76` |
| 0.11.3 | 30/12/2026 | Aviso do +2 com o total da pilha | `a35be93` |
| 0.11.2 | 30/12/2026 | Tutorial explica as janelas de escolha | `ed32152` |
| 0.11.1 | 30/12/2026 | Privacidade avisa que o e-mail ainda será criado | `80ed544` |
| 0.11.0 | 30/12/2026 | Tutorial com pausas e página de privacidade | `95adeec` |
| 0.10.0 | 30/12/2026 | Tutoriais, QR Code da sala e tela de carregamento | `761d42b` |
| 0.9.0 | 29/12/2026 | Até 8 jogadores, várias mesas e cartas mais leves | `1163f4f` |
| 0.8.0 | 29/12/2026 | Conta opcional, ainda desligada | `dd42987` |
| 0.7.0 | 29/12/2026 | Custo de mana e preços novos | `f50679f` |
| 0.6.1 | 29/12/2026 | Brilho azul animado | `1460a2b` |
| 0.6.0 | 29/12/2026 | D20 por vez, Sucesso e Falha | `3745d43` |
| 0.5.1 | 29/12/2026 | Correção da tela cheia | `5daf53f` |
| 0.5.0 | 29/12/2026 | Tela cheia no navegador | `296cde6` |
| 0.4.2 | 29/12/2026 | Windows usa as salas da internet | `0df0489` |
| 0.4.1 | 29/12/2026 | Jogo publicado na internet | `51e968d` |
| 0.4.0 | 29/12/2026 | Multijogador com salas | `a1416f3` |
| 0.3.0 | 29/12/2026 | Modo Critical | `fcba43d` |
| 0.2.1 | 28/12/2026 | Idiomas novos reconhecidos sozinhos | `9010f86` |
| 0.2.0 | 28/12/2026 | Menu, modos, idiomas e avisos | `663535b` |
| 0.1.0 | 28/12/2026 | Primeiro UNO jogável | `af3cec0` |

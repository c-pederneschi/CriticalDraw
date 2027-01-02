# Prints das telas

Um print de cada tela do jogo, para você desenhar por cima e pedir ajustes de layout.

## Como anotar

1. Copie o print para a pasta `prints/anotados/`, com o mesmo nome. **Não desenhe no original**: o programa refaz os prints e apagaria o seu desenho.
2. Desenhe ou escreva por cima, em qualquer programa de imagem. Setas, círculos e recados curtos bastam.
3. Ao pedir a mudança, diga o nome do arquivo. Exemplo: "em `06-adversarios-critical`, desça os botões 20 pixels".

A tela tem 1280 pixels de largura por 720 de altura. As medidas são em pixels, contados a partir do canto de cima, à esquerda. Não mude o tamanho da imagem, para as medidas continuarem certas.

Para refazer os prints depois de mudar o jogo: `node testes/exportar_prints.js`. Leva cerca de 1 minuto.

Os nomes de pessoas, a chave da conta e o código da sala são inventados.

## Menu

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `01-menu-inicial.png` | Menu inicial | Abrir o jogo |
| `02-menu-inicial-voltar-para-a-partida.png` | Menu inicial, com o botão de voltar para a partida | Abrir o jogo até 5 minutos depois de cair de uma sala |
| `03-quem-vai-jogar.png` | Um jogador ou Multijogador | Jogar |
| `04-escolha-do-modo.png` | Critical ou Clássico | Jogar > Um jogador |
| `05-adversarios-classico.png` | Adversários, no Clássico | Jogar > Um jogador > Clássico |
| `06-adversarios-critical.png` | Adversários e opções do Critical | Jogar > Um jogador > Critical |
| `108-adversarios-arena.png` | Adversários e opções da Arena | Jogar > Um jogador > Arena |
| `113-comecar-sobrevivencia.png` | Começar a Sobrevivência | Jogar > Um jogador > Sobrevivência |
| `07-configuracoes.png` | Configurações | Configurações |
| `08-ajuda-como-jogar.png` | Como jogar | Como jogar |
| `09-ajuda-modo-critical.png` | Modo Critical | Como jogar > Modo Critical |
| `19-ajuda-mana-roxa-e-combo.png` | Mana roxa e combo, a terceira página da ajuda | Como jogar > Modo Critical > Mana roxa e combo |
| `109-ajuda-modo-arena.png` | Modo Arena, a quarta página da ajuda | Como jogar > Modo Critical > Mana roxa e combo > Modo Arena |
| `114-ajuda-modo-sobrevivencia.png` | Modo Sobrevivência, a quinta página da ajuda | Como jogar > até Modo Arena > Modo Sobrevivência |

## Conta

Hoje o botão da conta está desligado, com "em breve". Estas telas mostram como elas ficam quando as contas abrirem.

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `10-conta-sem-entrar.png` | Sua conta | Botão da conta, no canto do menu inicial |
| `11-conta-criar.png` | Criar conta | Conta > Criar conta |
| `12-conta-criar-com-aviso.png` | Criar conta, com um aviso | Criar conta com um nome que já tem dono |
| `13-conta-entrar-com-a-chave.png` | Entrar com a chave | Conta > Já tenho uma chave |
| `14-menu-inicial-com-conta.png` | Menu inicial, com o nome da conta | Abrir o jogo já com a conta |
| `15-conta-aberta.png` | Opções da conta | Botão com o nome da conta |
| `16-conta-sua-chave.png` | Sua chave | Criar a conta, ou Ver minha chave |
| `17-conta-sair.png` | Sair da conta | Opções da conta > Sair da conta |
| `18-conta-excluir.png` | Excluir a conta | Opções da conta > Excluir conta |

## Salas do multijogador

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `20-multijogador.png` | Criar ou entrar em uma sala | Jogar > Multijogador |
| `21-entrar-em-uma-sala.png` | Entrar em uma sala | Multijogador > Entrar em uma sala |
| `22-entrar-em-uma-sala-com-aviso.png` | Entrar em uma sala, com um aviso | Escrever o código de uma sala que não existe |
| `23-entrar-em-uma-sala-no-celular.png` | Entrar em uma sala, com o leitor de QR Code | O mesmo caminho, no navegador do celular |
| `24-conexao-conectando.png` | Conectando | Criar uma sala |
| `25-conexao-servidor-demora.png` | O servidor está acordando | Depois de 5 segundos sem resposta |
| `26-conexao-sem-servidor.png` | Sem servidor | Depois de mais de 1 minuto sem resposta |
| `27-conexao-a-sala-fechou.png` | A sala fechou | Quem criou a sala saiu |
| `28-sala-de-espera-criador.png` | Sala de espera de quem criou | Criar uma sala |
| `29-sala-de-espera-qr-code.png` | Convite com QR Code | Sala de espera > QR Code |
| `30-sala-configuracoes-critical.png` | Configurações da sala, no Critical | Sala de espera > botão de mudar (só quem criou) |
| `31-sala-configuracoes-classico.png` | Configurações da sala, no Clássico | Na mesma tela, escolher Clássico |
| `116-sala-configuracoes-sobrevivencia.png` | Configurações da sala na Sobrevivência | Sala > Configurações > Sobrevivência |
| `117-sala-de-espera-sobrevivencia.png` | Sala de espera da Sobrevivência, com um lugar livre | Sala com o modo Sobrevivência |
| `32-sala-de-espera-convidado.png` | Sala de espera de quem entrou | Entrar em uma sala |
| `33-sala-de-espera-pronto.png` | Sala de espera, já com "Pronto" | Marcar Pronto e esperar os outros |
| `34-sala-de-espera-8-lugares-e-mesa.png` | Sala cheia, com alguém que caiu e uma mesa | Sala de 8 lugares |
| `35-sala-de-espera-so-assistir.png` | Sala de espera de quem é a mesa | Marcar Só assistir (mesa) |

## Só no navegador

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `36-navegador-menu.png` | Menu inicial com o botão de tela cheia, sem o Sair | Abrir o jogo no navegador |
| `37-navegador-dica-de-tela-cheia.png` | Dica do botão de tela cheia | Tocar no botão no iPhone |
| `38-navegador-partida.png` | Partida com o botão de tela cheia | Jogar no navegador |

## Partida

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `40-partida-classico-1-adversario.png` | Clássico, 1 adversário | Sua vez |
| `41-partida-classico-3-adversarios.png` | Clássico, 3 adversários | Sua vez |
| `42-partida-classico-8-jogadores.png` | Clássico, 8 jogadores | Sua vez, em uma sala de 8 |
| `43-partida-critical-1-adversario.png` | Critical, 1 adversário | Sua vez |
| `44-partida-critical-3-adversarios.png` | Critical, 3 adversários | Sua vez |
| `45-partida-critical-8-jogadores.png` | Critical, 8 jogadores | Sua vez, em uma sala de 8 |
| `46-partida-critical-energia-roxa.png` | Critical, com mana roxa em você e no segundo adversário | Sucesso (20) em uma carta azul |
| `39-partida-critical-combo-na-mao.png` | Cartas de um combo com brilho roxo | Ter mana roxa e duas cartas de mesmo número |
| `130-partida-critical-mana-paga-mas-nao-serve.png` | Brilho azul apagado nas cartas que não servem agora | Ter mana para o efeito de uma carta que não combina com a mesa |
| `47-partida-vez-do-adversario.png` | Vez de um adversário | Depois da sua jogada |
| `48-partida-pilha-de-mais-2.png` | Pilha de +2 para responder | Alguém jogou +2 em você, e você tem outro |
| `49-partida-carta-comprada-serve.png` | Carta comprada que serve, com o botão Passar | Comprar uma carta que dá para jogar |
| `50-partida-mao-com-20-cartas.png` | Mão com 20 cartas | Comprar muitas cartas |
| `51-partida-adversario-eliminado-e-ultima-carta.png` | Um adversário eliminado e outro com 1 carta | No meio de uma partida Critical |
| `52-tela-de-mesa.png` | Tela de mesa | Marcar Só assistir (mesa) na sala |
| `53-partida-esperando-quem-caiu.png` | Esperando quem caiu | É a vez de alguém que perdeu a conexão |
| `54-partida-voce-sem-conexao.png` | Você sem conexão | A sua internet caiu durante a partida |
| `55-historico.png` | Histórico aberto | Botão Histórico |
| `56-gire-o-aparelho.png` | Aviso para girar o aparelho | Celular em pé (aqui, a tela aparece deitada) |
| `57-partida-esperando-a-resposta-do-adversario.png` | Esperando a resposta do adversário | Você atacou alguém que tem Block ou Reverse |
| `58-mana-roxa-chegando.png` | O dado roxo, que dá a mana roxa | Tirar 20 com uma carta azul |
| `131-cristais-voando-ate-a-carta.png` | Os cristais gastos voando até a carta | Usar o efeito de uma carta |
| `132-cristais-voando-do-dado.png` | Os cristais ganhos voando do dado até a barra | Jogar uma carta azul |
| `134-dados-da-ordem.png` | Cada jogador rola um D20 para a ordem | Começar uma partida |
| `135-quem-comeca.png` | Quem começa, com os quadros na ordem das vezes | Logo depois dos dados |
| `136-lista-de-jogadores-aberta.png` | A lista com todos os jogadores | Partida com 2 adversários ou mais > Ver todos |
| `133-cristais-estourando-na-falha.png` | Os cristais estourando | Tirar 1 em uma carta azul |
| `59-mana-roxa-perdida.png` | A mana roxa perdida | Tirar 1 no dado roxo, no começo da vez |
| `118-sobrevivencia-sozinho.png` | Sobrevivência: você contra 2 bots | Partida de Sobrevivência |
| `119-sobrevivencia-3-pessoas.png` | Sobrevivência: 3 pessoas contra 4 bots | Sala de Sobrevivência |
| `120-sobrevivencia-muitos-bots.png` | Sobrevivência: quadros pequenos, em duas linhas | Sala de 4 pessoas com muitos bots |

## Janelas da partida

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `60-janela-escolher-cor.png` | Escolher a cor | Jogar um Coringa ou um +4 |
| `61-janela-alvo-dano.png` | Escolher o alvo do dano | Jogar uma vermelha com mana |
| `62-janela-quem-compra.png` | Quem compra | Jogar um +4 com efeito, depois do alvo |
| `63-janela-alvo-vida.png` | Escolher quem recebe a vida | Jogar uma verde com mana |
| `64-janela-efeito-do-mais-2.png` | Usar o efeito do +2 | Jogar um +2 com mana |
| `65-janela-alvo-8-jogadores.png` | Escolher o alvo, com 7 adversários | Jogar uma vermelha em uma sala de 8 |
| `66-janela-resposta.png` | Responder a um efeito | Alguém usa um efeito em você, e você tem Block ou Reverse |
| `67-janela-desistir.png` | Desistir | Botão Desistir |
| `68-janela-desistir-criador-da-sala.png` | Desistir, para quem criou a sala | Botão Desistir, no multijogador |
| `69-janela-resposta-ao-reverse.png` | Responder a um Reverse | Alguém devolve o seu efeito, e você tem Block |
| `102-janela-fazer-combo.png` | Pergunta do combo | Jogar uma carta de brilho roxo e escolher o alvo |
| `103-janela-segunda-carta-do-combo.png` | Escolha da segunda carta | Fazer combo |
| `104-janela-alvo-da-segunda-carta.png` | Alvo da segunda carta | Escolher a segunda carta |
| `121-sobrevivencia-escolher-alvo.png` | Escolha entre 10 alvos | Jogar uma vermelha com mana na Sobrevivência |

## Avisos no meio da mesa

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `70-aviso-draw.png` | Draw | Nenhuma carta serve |
| `71-aviso-last-card.png` | Last Card | Alguém fica com 1 carta |
| `72-aviso-mais-2.png` | +2 | Jogar um +2 |
| `73-aviso-mais-4.png` | +4 | Jogar um +4 |
| `74-aviso-block.png` | Block | Jogar um Block |
| `75-aviso-reverse.png` | Reverse | Jogar um Reverse |
| `76-aviso-break.png` | Break | Usar o efeito do Coringa em alguém |
| `77-dado-da-mana-no-comeco-da-vez.png` | Dado da mana | Começo da sua vez, no Critical |
| `78-aviso-dado-rolando.png` | Dado rolando | Usar um efeito que rola o dado |
| `79-aviso-dado-dano.png` | Resultado do dado | O dado parou |
| `80-aviso-dado-sucesso.png` | Sucesso | Tirar 20 |
| `81-aviso-dado-falha.png` | Falha | Tirar 1 |
| `127-aviso-menos-2.png` | -2: o próximo perde 2 cartas | Arena, jogar um -2 |
| `128-aviso-menos-4.png` | -4: o próximo perde 4 cartas e a vez | Arena, jogar um -4 |
| `129-aviso-menos-4-acabou-a-mao.png` | -4 que leva a mão inteira | Arena, jogar um -4 em quem tem 4 cartas ou menos |
| `82-aviso-ko.png` | KO | Eliminar alguém |
| `83-aviso-reacao-block.png` | Reação com Block | Alguém cancela um efeito |
| `84-aviso-reacao-reverse.png` | Reação com Reverse | Alguém devolve um efeito |
| `105-aviso-combo.png` | Aviso da segunda carta do combo | A segunda carta chega à mesa |
| `122-aviso-inimigo-derrotado.png` | Um bot cai na Sobrevivência | Derrubar um bot |
| `123-dados-do-premio.png` | Dados verde e amarelo do prêmio | Logo depois de um bot cair |
| `124-aviso-onda.png` | Começo de uma onda | 10 jogadas depois de um bot cair |
| `125-aviso-revive.png` | Um amigo volta | Ficar sem cartas com um amigo caído |

## Fim da partida

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `85-fim-vitoria.png` | Vitória | Ficar sem cartas |
| `86-fim-derrota.png` | Derrota | Outra pessoa fica sem cartas |
| `87-fim-voce-foi-eliminado.png` | Você foi eliminado | Ficar sem vida |
| `88-fim-na-tela-de-mesa.png` | Fim na tela de mesa | A partida acaba, no aparelho que é a mesa |
| `126-sobrevivencia-fim.png` | Fim da Sobrevivência, com a onda e os bots derrotados | Todas as pessoas caem |

## Tutoriais

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `106-tutoriais-classico.png` | Lista de tutoriais, aba Clássico | Menu inicial > Tutoriais |
| `107-tutoriais-critical.png` | Lista de tutoriais, aba Critical | Tutoriais > Critical |
| `89-tutorial-classico-abertura.png` | Abertura do primeiro tutorial do Clássico | Tutoriais > Clássico > Cor e número |
| `90-tutorial-classico-licao.png` | Lição | Começar |
| `91-tutorial-classico-parada.png` | Parada com o botão Próximo | Jogar a carta da lição 1 |
| `92-tutorial-classico-escolher-cor.png` | Escolha da cor, com a faixa e a seta | Tutoriais > Clássico > Coringa e +4 |
| `93-tutorial-classico-fim.png` | Fim do último tutorial do Clássico | Tutoriais > Clássico > Última carta |
| `94-tutorial-critical-abertura.png` | Abertura do primeiro tutorial do Critical | Tutoriais > Critical > Barras e mana |
| `95-tutorial-critical-licao.png` | Lição | Começar |
| `96-tutorial-critical-parada-dado.png` | Parada com o dado rolando | Jogar a carta da lição 1 |
| `97-tutorial-critical-escolher-alvo.png` | Escolha do alvo, com a faixa e a seta | Tutoriais > Critical > Atacar |
| `98-tutorial-critical-resposta.png` | Resposta a um ataque, com a faixa e a seta | Tutoriais > Critical > Responder a um ataque |
| `100-tutorial-critical-combo.png` | Lição do combo | Tutoriais > Critical > Combo |
| `101-tutorial-critical-fazer-combo.png` | Pergunta do combo | Jogar a carta vermelha |
| `99-tutorial-critical-fim.png` | Fim do último tutorial do Critical | Terminar o tutorial do combo |
| `110-tutoriais-arena.png` | Lista de tutoriais, aba Arena | Tutoriais > Arena |
| `115-tutoriais-sobrevivencia.png` | Lista de tutoriais, aba Sobrevivência | Tutoriais > Sobrevivência |
| `111-tutorial-arena-mao-nova.png` | Aviso da mão nova, com a explicação | Tutoriais > Arena > Sem cartas |
| `112-tutorial-arena-escolher-alvo.png` | Escolha do alvo entre dois adversários | Tutoriais > Arena > Eliminar todos |

## Efeitos nos quadros

| Arquivo | Tela | Como se chega nela |
|---|---|---|
| `137-efeito-golpe-no-ar.png` | A chama da carta vermelha no ar | Usar o efeito de uma vermelha |
| `138-efeito-golpe-acerta.png` | A chama acertando o quadro | Logo depois |
| `139-efeito-escudo.png` | A proteção da carta amarela | Usar o efeito de uma amarela em você |
| `140-efeito-cura-em-outro.png` | As luzes da carta verde | Usar o efeito de uma verde em outro jogador |
| `141-efeito-mana.png` | As luzes da carta azul | Jogar uma azul |
| `142-efeito-mana-roxa.png` | As luzes da mana roxa | Tirar 20 em uma azul |
| `143-efeito-golpe-um-adversario.png` | A chama com um adversário só | Usar uma vermelha contra 1 adversário |

## O que não está aqui

A tela de carregamento, a página de privacidade e a câmera do leitor de QR Code são páginas do navegador, fora do jogo.

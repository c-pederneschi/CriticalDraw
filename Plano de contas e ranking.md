# Plano de contas, ranking e skins

**Feito até agora:** criar, entrar, sair e excluir a conta, só no computador do autor. O caminho do autor: chave única por enquanto; depois, Steam no computador e Google no navegador e no Android. O resto é proposta. Preços e limites consultados em 29/12/2026.

## A ideia

| | Convidado | Com conta |
| :--- | :--- | :--- |
| Jogar sozinho e em salas | Sim | Sim |
| Nome único | Não, só o apelido da sala | Sim |
| Ranking | Não aparece | Aparece |
| Skins guardadas | Não, só as básicas | Sim, em qualquer aparelho |
| O que guardamos | Nada | Nome no jogo, chave embaralhada, pontos e skins. Sem e-mail |

O jogo nunca obriga a criar conta.

## Como a pessoa entra

Agora, com uma chave única:

1. A pessoa toca em "Criar conta" e escolhe um nome único.
2. O servidor sorteia uma chave longa, como `K7PX-M2QD-9RTA-4HWN`, e mostra uma vez.
3. O aparelho lembra da chave e entra sozinho nas próximas vezes.
4. Em outro aparelho, a pessoa digita a chave.

- A chave vale como uma senha: quem tiver a chave entra na conta.
- O servidor guarda só uma versão embaralhada, que não dá para ler de volta.
- **Quem perder a chave perde a conta**, porque não há e-mail para recuperar. O jogo precisa avisar bem.

Depois, cada conta pode ganhar outras formas de entrar:

| Onde | Como entra |
| :--- | :--- |
| Agora, em tudo | Chave única |
| Navegador e Android | Google |
| Computador, pela Steam | Steam |

A conta tem um número interno próprio, e a chave, o Google e a Steam só apontam para ele. Assim, quem começou com a chave liga o Google ou a Steam sem perder nome, pontos e skins.

## Onde guardar

| Opção | Grátis | Problema |
| :--- | :--- | :--- |
| Neon (escolhido) | 1 GB, sem prazo | É mais um serviço. Dorme depois de 5 minutos parado e acorda no próximo uso |
| Banco do Render | 1 GB | Expira 30 dias depois de criado, sem cópia. Todo mês seria preciso criar outro à mão |
| Supabase | 500 MB, com login pronto | Pode pausar após 7 dias com pouco uso. Com a chave, o login pronto não faz falta |

O autor confirmou o Neon em 30/12/2026, depois de comparar de novo com o Supabase. No grátis, ele também tem 100 horas de processamento e 5 GB de envio por mês (se acabarem, para até o mês seguinte) e só volta 6 horas no tempo: é bom ter cópias à parte.

### Ligar o Neon

1. Criar a conta grátis em https://neon.com e um projeto chamado `criticaldraw`, na região AWS US East 1 (N. Virginia), perto do Render.
2. No projeto, apertar "Connect" e copiar o endereço que começa com `postgresql://`. Ele tem a senha: não mandar em conversa nem colocar no repositório.
3. Para testar neste computador: criar o arquivo `servidor/.env` com uma linha, `DATABASE_URL=` e o endereço. Depois, `node --env-file=servidor/.env testes/teste_banco.js`.
4. Só quando as contas forem ao ar: no painel do Render, trocar o "Build Command" pelo que está em `render.yaml` e criar a variável `DATABASE_URL` com o endereço.

O passo 4 abre a criação de contas para a internet, mesmo com o botão cinza. Por isso, ele vem depois de publicar a página de privacidade com o contato.

O prazo do Render apaga **tudo**, não só o ranking: contas, nomes, chaves e skins. Por isso, o ranking recomeça por uma regra do jogo, e não pelo fim do banco.

O jogo e as salas continuam no Render. Só o servidor grava pontos, nunca o jogo de cada pessoa.

## O que vale para o ranking

- Só partidas online, no Critical, com pelo menos 2 pessoas com conta.
- Só com as configurações padrão: custo de mana no meio, "Alvo livre" e "Ajudar outros" ligados.
- Partida contra o computador não conta: ela roda no aparelho da pessoa, e seria fácil mentir.
- Quem vence ganha 1 ponto por pessoa com conta que derrotou.
- O ranking recomeça todo mês. As contas e as skins continuam, e os vencedores de cada mês ficam guardados.

### O cuidado mais importante: trapaça

Hoje quem cria a sala é o juiz: as regras rodam no aparelho dessa pessoa, e o servidor só entrega as mensagens. Um trapaceiro poderia inventar o resultado.

1. No começo: o servidor só aceita o resultado se os aparelhos dos jogadores concordarem. Serve para um ranking entre amigos, mas não impede toda trapaça.
2. Antes de o ranking valer prêmio ou skin rara: as regras passam a rodar no servidor. É um trabalho grande.

## Skins

- Começar com verso das cartas, dado e mesa: mudam a aparência, nunca a regra.
- Ganhar por conquista, como "vencer 10 partidas". Sem venda no começo.
- Nada de caixa surpresa paga: a lei brasileira proíbe em jogos que menores podem acessar.

## Dados e lei

**Decidido:** 18 anos ou mais para criar conta; convidados jogam com qualquer idade. O jogo pede a confirmação, o servidor recusa quem não confirma, e a idade não é guardada. A página de privacidade está pronta em `/privacidade.html`, em português, inglês e espanhol.

Isto não é orientação jurídica. Antes de vender algo ou publicar na loja, vale falar com um advogado.

- Guardar o mínimo, explicar para que serve e dar um contato, em uma página de privacidade.
- Botão "Excluir minha conta" dentro do jogo e em uma página. O Google Play exige os dois.
- Se crianças puderem jogar, há regras extras na LGPD (art. 14) e no ECA Digital. Falta confirmar o que se aplica a este jogo.
- Sem chat por enquanto: com chat, a lei pede moderação e controle dos pais.

## Etapas

1. **Conta:** criar com a chave, entrar, sair, nome único e excluir. ✅ Funciona no computador do autor, e o servidor já sabe usar o Neon. O teste com o Neon de verdade passou em 30/12/2026. Para ir ao ar, faltam o contato público na página de privacidade e pôr o endereço do banco no Render.
2. **Ranking:** gravar partidas e mostrar a tela do ranking.
3. **Skins:** escolher, guardar e mostrar aos outros na partida.
4. **Google e Steam:** ligar à conta que já existe, junto com o Android e o lançamento na Steam.
5. **Juiz no servidor:** antes de qualquer prêmio de valor.

## Falta decidir

1. Qual e-mail público aparece na página de privacidade? Por enquanto, sem contato: o jogo é só para amigos, e a página avisa que ele vem depois. O autor vai criar um e-mail.
2. A pontuação simples serve?
3. As skins vêm de conquistas, de compra ou das duas?

## Fontes

- Render: https://render.com/docs/free
- Supabase: https://supabase.com/pricing e https://supabase.com/docs/guides/platform/free-project-pausing
- Neon: https://neon.com/docs/introduction/plans
- Google Play, excluir conta: https://support.google.com/googleplay/android-developer/answer/13327111
- LGPD: https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
- ECA Digital: https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/L15211.htm

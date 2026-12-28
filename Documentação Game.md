# [NOME DO JOGO] — Game Design Document (Regras e Sistemas)
**Versão:** 0.1  
**Autor(es):** [Seu Nome / Equipe]  
**Última atualização:** [Data]

---

## 1. Visão Geral e Fantasia do Jogo
* **Elevator Pitch (Resumo em 1 frase):** [Ex.: Um jogo de cartas tático 1v1 onde dois magos disputam território usando criaturas elementais e feitiços de reação.]
* **Gênero / Formato:** [Ex.: Deckbuilder Roguelike / TCG 1v1 / Card Game PvP]
* **Público-alvo:** [Ex.: Jogadores casuais e intermediários fãs de Hearthstone e Slay the Spire]
* **Plataformas:** [Ex.: PC (Steam) e Mobile]
* **Duração média da partida:** [Ex.: 5 a 10 minutos]
* **Condição de Vitória:** [Ex.: Reduzir a Vida do oponente a 0 / Alcançar 20 pontos de influência]

---

## 2. Anatomia da Carta
Definição dos elementos visuais e numéricos presentes em cada carta:
* **Custo:** Valor de recurso (Mana/Energia) necessário para jogar a carta.
* **Nome e Ilustração:** Identificação visual e temática.
* **Tipo / Subtipo:** [Ex.: Criatura - Fera / Feitiço / Equipamento / Terreno]
* **Atributos (se aplicável):**
  * **Ataque (ATK):** Dano causado em combate.
  * **Vida / Defesa (HP):** Dano que a unidade aguenta antes de ser destruída.
* **Caixa de Texto (Efeito):** Descrição mecânica usando palavras-chave padronizadas.
* **Raridade / Coleção:** [Ex.: Comum, Rara, Épica, Lendária]

---

## 3. Zonas de Jogo (Tabuleiro)
* **Baralho (Deck):** Onde ficam as cartas ainda não compradas (face para baixo).
* **Mão:** Cartas disponíveis para o jogador jogar. *Limite máximo na mão:* [Ex.: 7 cartas — o excesso é descartado].
* **Campo / Mesa:** Espaço onde criaturas/permanentes atuam. *Limite de espaços:* [Ex.: 5 slots por jogador].
* **Descarte / Cemitério:** Para onde vão cartas usadas ou destruídas.
* **Exílio / Banimento:** Cartas removidas permanentemente da partida.

---

## 4. Recursos e Economia da Partida
* **Recurso Principal:** [Ex.: Mana / Energia / Ouro]
* **Ganho por turno:** [Ex.: Começa com 1 e ganha +1 máximo por turno, até o limite de 10].
* **Regras de montagem de Deck:**
  * Tamanho mínimo / máximo do deck: [Ex.: 30 cartas]
  * Limite de cópias da mesma carta: [Ex.: até 2 cópias (1 se for Lendária)]

---

## 5. Fluxo do Turno (Fases)
A ordem exata dos acontecimentos em cada rodada:
1. **Início do Turno:** Efeitos de "No início do turno" são ativados; cartas no campo são desviradas/recarregadas; recurso é restaurado.
2. **Fase de Compra:** O jogador ativo compra [1] carta do baralho. *(Exceção: o primeiro jogador não compra no Turno 1? [Sim/Não])*
3. **Fase Principal:** O jogador pode jogar criaturas, feitiços ou equipamentos pagando seu custo.
4. **Fase de Combate:** Declaração de atacantes → Declaração de bloqueadores (se houver) → Resolução de dano.
5. **Fim do Turno:** Efeitos de "No fim do turno" são ativados; o turno passa para o oponente.

---

## 6. Pilha de Resolução e Conflitos
* **Interação no turno do oponente:** [Ex.: Turnos estritamente alternados / Permite respostas instantâneas].
* **Ordem de ativação simultânea:** [Ex.: Último efeito colocado na pilha resolve primeiro (LIFO) / Da esquerda para a direita no campo].
* **Regra de Fadiga (Deck vazio):** [Ex.: Se tentar comprar sem cartas no deck, sofre 1 de dano crescente a cada tentativa].

---

## 7. Glossário de Palavras-Chave (Keywords)
| Palavra-Chave | Descrição Exata da Mecânica |
| :--- | :--- |
| **Provocar** | Inimigos devem atacar esta unidade antes de qualquer outro alvo. |
| **Investida** | Pode atacar no mesmo turno em que entra em campo. |
| **Escudo** | Ignora a primeira instância de dano recebida. |
| **Grito de Guerra** | Ativa o efeito imediatamente ao entrar em campo. |
| **Suspiro Final** | Ativa o efeito quando a unidade é destruída. |

---

## 8. Progressão e Meta-game (se aplicável)
* Como o jogador desbloqueia novas cartas: [Ex.: Recompensa após cada vitória / Pacotes na loja / Crafting].
* Modos de jogo planejados: [Ex.: Campanha PvE, Ranqueada PvP, Draft].



_________________


ID;Nome;Tipo;Faccao;Custo;Ataque;Vida;Palavras_Chave;Texto_de_Efeito;Raridade;Status;Notas_de_Balanceamento
C001;Escudeiro Leal;Criatura;Ordem;1;1;3;Provocar;Nenhuma;Comum;Teste;Barreira inicial sólida contra decks agressivos
C002;Batedor das Sombras;Criatura;Sombra;2;3;1;Investida;Nenhuma;Comum;Ideia;Troca bem com unidades de custo 2 ou 3
C003;Raio Arcano;Feitico;Arcano;2;0;0;Nenhuma;Cause 3 de dano a qualquer alvo.;Comum;Balanceada;Referência base de custo/dano do jogo
C004;Golem de Pedra;Criatura;Terra;4;3;5;Provocar, Escudo;Nenhuma;Rara;Teste;Testar se 5 de vida + Escudo está forte demais no turno 4
C005;Sacerdotisa da Aurora;Criatura;Ordem;3;2;3;Grito de Guerra;Restaure 3 de Vida do seu herói ou de uma unidade aliada.;Rara;Ideia;Boa sinergia com Provocar


(#### Dica de 2 abas extras para adicionar na sua planilha:

1.  **Aba** `**Curva_de_Mana**`**:** use fórmulas `=CONT.SE(Cartas!E:E; 1)` para contar quantas cartas de custo 1, 2, 3, 4... você já criou e evitar buracos na progressão.
    
2.  **Aba** `**Keywords**`**:** mantenha a lista de palavras-chave separada para poder usar validação de dados (menu suspenso) na coluna `Palavras_Chave`.)

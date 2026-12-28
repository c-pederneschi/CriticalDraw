Se quiser, me diga o **tema** ou o **estilo do seu jogo de cartas** (ex.: 1v1 estilo _Hearthstone_, _roguelike_ estilo _Slay the Spire_, etc.) que eu já preencho o documento e crio as primeiras cartas de exemplo adaptadas para ele!

eu: eh uma mistura de uno com rpg, meio parecido com magic mas mais simples.

Essa mistura tem muito potencial: a velocidade e a virada de mesa do **UNO** + identidade de personagem/progressão de **RPG** + combate por cartas simplificado na pegada do **Magic**.

Para o jogo não virar um emaranhado de regras no turno 3, o segredo é deixar **a cor/naipe do UNO mandar no ritmo**, e **o custo/efeito do RPG** mandar no impacto.

### Parte 1: Documento de Regras (Preenchido para o seu conceito)

# [NOME DO JOGO] — Game Design Document (UNO + RPG)
**Versão:** 0.2 (Rascunho Jogável)  
**Formato:** 2 a 4 jogadores (FFA ou Duplas) / Duração média: 10–20 min

---

## 1. Visão Geral e Fantasia
* **Elevator Pitch:** Um jogo de cartas no ritmo de UNO onde cada jogador comanda um Herói de RPG, combinando cores/naipes para conjurar ataques, escudos e reações rápidas sem a complexidade de pilha do Magic.
* **Condição de Vitória:** Ser o último Herói de pé (HP > 0) **ou** esvaziar a mão cumprindo o Golpe Final (opcional para partidas mais curtas).

---

## 2. Anatomia da Carta
* **Cor / Naipe (Estilo UNO):** Vermelho (Fogo/Ataque), Azul (Água/Controle), Verde (Natureza/Cura & Buff), Amarelo (Raio/Velocidade), Coringa (Arcano/Curinga).
* **Valor / Nível (0 a 9):** Define a força base de dano/cura/escudo ou o requisito de combinação.
* **Tipo:** **Ação** (joga no seu turno), **Reação** (responde fora do turno, estilo *Instant* simples), **Relíquia** (fica na mesa por X turnos).
* **Efeito Curto:** 1 frase direta (máx. ~12 palavras).

---

## 3. Zonas e Recursos
* **Mão inicial:** 7 cartas (limite recomendado: 10).
* **Pilha de Descarte (Topo Ativo):** Define a **Cor Ativa** da mesa.
* **Recursos de RPG (Simples):**
  * **HP do Herói:** Ex.: 20 PV.
  * **Fôlego / Energia (opcional):** 3 por turno — ou, no modo puramente UNO, **sem mana** e o custo é *combinar Cor ou Valor* com o topo.

---

## 4. Fluxo do Turno (Simplificado)
1. **Início:** Aplica efeitos de início de turno (veneno, regen, duração de Relíquia).
2. **Jogada Principal:** Jogue **1 carta** que combine com a **Cor** ou **Valor** do topo (ou um Coringa).
   * *Combo RPG (opcional):* Se tiver 2 cartas do mesmo Valor, pode jogar juntas para somar o efeito.
3. **Resolução:** Dano vai direto para o HP do alvo (ou para o Escudo dele primeiro); efeitos de UNO (Pular, Inverter, +2) afetam o próximo jogador ou o alvo escolhido.
4. **Compra (se não jogou):** Compre 1 carta. *Regra de ouro:* não existe "pilha infinita" — no máximo **1 Reação** por jogada.

---

## 5. Palavras-Chave (Keywords)
| Palavra-Chave | Significado |
| :--- | :--- |
| **Golpe** | Causa dano igual ao Valor da carta (ou bônus). |
| **Bloqueio** | Ganha Escudo que absorve dano até o seu próximo turno. |
| **Bloquear Turno** | Equivale ao *Pular* do UNO no alvo escolhido. |
| **Eco** | Se a carta anterior tinha a mesma Cor, repete metade do efeito. |
| **Dreno** | Cura o seu HP em metade do dano causado. |

---

## 6. Heróis (Toque de RPG)
Cada jogador escolhe 1 ficha simples no início:
* **Guerreiro:** +2 Escudo inicial; +1 em cartas Vermelhas.
* **Mago:** Pode trocar 1 carta da mão por 1 do topo pagando 1 de Vida (ou 1x por partida).
* **Ladino:** Cartas de Valor baixo (1–3) ganham +1 de dano surpresa.
* **Clérigo:** Cartas Verdes curam +1 extra.

_____
-

### 3 decisões que definem o "sabor" do protótipo

1.  **Dano mata antes de zerar a mão?** Se sim, vira um _duelo de RPG com motor de UNO_; se o +2/+4 for mais forte que o HP, vira _UNO com combate_.
    
2.  **Alvo livre ou sentido horário?** Permitir mirar em qualquer jogador cria política (como _Commander_), mas deixa o jogo mais lento.
    
3.  **Como funciona o "+2" do RPG?** Ele **compra 2 cartas** para o alvo, **causa 2 de dano**, ou **faz os dois** (o que pode estourar o HP rápido demais).

eu: dano mata antes de zerar a mão. alvo livre, por hora. ainda estudando oq eh melhor.. o +2 pode causar dano ou te dar mais cartas, dependendo

Essa escolha já define muito bem a identidade do seu jogo: **não é corrida para esvaziar a mão**, é **sobrevivência tática com motor de UNO**, onde a mão funciona tanto como munição/opções quanto como "vida extra" indireta (mais cartas = mais respostas e reações).

Com **alvo livre**, o maior risco de design é o _gang-up_ (todo mundo bater no jogador que está na frente ou no mais fraco). Ter **+2 híbridos** (ora dano, ora compra) ajuda a resolver isso, desde que a carta deixe claro _quando_ cada efeito acontece.

### Como deixar o "+2" claro e justo no protótipo

Em vez de deixar ambíguo na hora do jogo, escolha **um** destes 3 padrões (e teste o que dá mais tensão):

1.  **Modo / Escolha na Carta (mais tático):** a carta diz _"Escolha 1: Cause 2 de dano no alvo OU o alvo compra 2 cartas."_ (Ótimo para _política_ na mesa: forçar alguém a comprar atrapalha o combo dele; dar dano finaliza).
    
2.  **Alvo vs. Si Mesmo (mais RPG):** _"Cause 2 de dano a 1 alvo e compre 1 carta"_ — ou **+2** divide: 1 de dano no alvo + 1 compra para você. Mantém o ritmo sem inflar a mão do oponente.
    
3.  **Condição de Cor/Valor (mais UNO):** se combinar com a **Cor** do topo, causa **2 de dano**; se combinar só pelo **Valor**, o alvo **compra 2 cartas** (ou vice-versa).
    

### Regras de ouro para "dano mata + alvo livre"

-   **Escudo absorve antes do HP:** evita que 1 turno de _alvo livre_ elimine alguém de 20 para 0.
    
-   **Limite de 1 Reação por ataque:** com alvo livre, se todo mundo puder empilhar _Reações_ infinitas, o turno trava.
    
-   **Cartas de "pressão" vs. "controle":**
    
    -   Se **esvaziar a mão** não vence sozinho, qual é o prêmio de ficar com 0 cartas? Ex.: _ganha +2 de Escudo_ ou _compra 3 cartas novas_ (evita ficar travado sem recurso).
        
    
Qual ponto você quer testar primeiro no playtest?
1Comparar 3 variações de +2 com prós e contras
2Criar regras anti-foco para partidas de 3-4 jogadores
3partidas de 3-4 jogadoresMontar um deck de teste de 24 cartas para imprimir


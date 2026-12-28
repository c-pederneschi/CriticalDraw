O modelo tradicional em documento de texto (como o do vídeo) funciona bem para jogos de ação, plataforma ou RPG com fases lineares, mas **não é o ideal para jogos de cartas** (_Card Games_, _Deckbuilders_, TCGs).

  

Em jogos de cartas, o coração do projeto não são mapas ou controles complexos, mas sim **regras de estado (fases do turno), resolução de efeitos, economia de recursos e balanceamento matemático** de dezenas ou centenas de cartas.

  

Para um jogo de cartas, a abordagem recomendada na indústria é dividir o GDD em **duas partes** (um documento de regras + uma planilha de dados):

  
***

### 1. O melhor formato: GDD Híbrido (Documento + Planilha)

-   **Documento de Regras (Google Docs / Notion):** serve para explicar o fluxo da partida, condições de vitória, palavras-chave (_keywords_) e resolução de conflitos.
    
-   **Banco de Dados e Balanceamento (Google Sheets / Excel):** é onde realmente mora o seu GDD. Nele você lista todas as cartas, custos, ataques, defesas, raridades, fórmulas de custo-benefício e filtros para testar combinações.
    

_(Dica prática: se você usa Unity, Godot ou Unreal, planilhas em CSV/JSON podem ser importadas diretamente para gerar as cartas dentro da engine sem precisar digitar uma por uma)._

  
***

### 2. Estrutura ideal de GDD para Jogos de Cartas

Se quiser montar o seu agora, esta é a estrutura mais eficiente:

  

#### Parte A — Documento de Regras e Sistemas

1.  **Visão Geral e Fantasia do Jogo**
    
    -   Tema, público-alvo, duração média de uma partida (ex.: 5–10 min) e formato (1v1, PvE _roguelike_ tipo _Slay the Spire_, _draft_, etc.).
        
2.  **Anatomia da Carta**
    
    -   Diagrama visual mostrando o que cada número/ícone significa (Custo de mana/energia, Tipo de carta, Poder/Ataque, Vida/Durabilidade, Texto de efeito, Raridade/Set).
        
3.  **Arquitetura do Tabuleiro / Zona de Jogo**
    
    -   Onde cada coisa fica: Baralho (_Deck_), Mão (limite máximo de cartas?), Campo/Mesa (limite de espaços?), Cemitério/Descarte, Exílio/Banimento.
        
4.  **Fluxo de Turno e Fases (Crítico para Card Games)**
    
    -   Passo a passo exato de cada turno: _Início do Turno → Compra → Fase Principal → Combate → Fim do Turno_.
        
5.  **Pilha de Resolução e Regras de Conflito**
    
    -   O que acontece quando dois efeitos ativam ao mesmo tempo? Existe resposta no turno do oponente (como _Instants_ em _Magic_) ou o turno é estritamente alternado (como _Hearthstone_)?
        
6.  **Glossário de Palavras-Chave (****_Keywords_****)**
    
    -   Definição exata de termos recorrentes (ex.: _Provocar_, _Comprar_, _Atordoar_, _Investida_) para manter a consistência nos textos das cartas.
        
7.  **Economia e Progressão (Meta-game)**
    
    -   Como o jogador monta o deck (tamanho mínimo/máximo, limite de cópias iguais) e como adquire novas cartas (pacotes, recompensas de rodada, loja).
        

***

#### Parte B — Planilha Mestra de Cartas (GDD de Dados)

Crie abas separadas para **Cartas**, **Palavras-Chave** e **Curva de Balanceamento**, contendo colunas como:

  

-   `ID` | `Nome` | `Tipo` (Criatura, Feitiço, Equipamento...) | `Facção/Cor` | `Custo` | `Ataque` | `Vida` | `Palavras-Chave` | `Texto de Efeito` | `Raridade` | `Status` (Ideia / Teste / Balanceada)
    

***

### 3. Modelos prontos para baixar/duplicar

Se você quiser referências prontas voltadas a _card games_ e design sistêmico, vale procurar por estes modelos gratuitos:

-   **Notion – Game Design Document Template (Systemic / Card Game):** no próprio diretório de templates do Notion (_notion.so/templates_), há modelos gratuitos com banco de dados relacional onde você vincula cada carta diretamente às suas palavras-chave e mecânicas.
    
-   **Arcweave / Milanote (Template de Card Game Design):** ótimos se o seu jogo tiver muitas árvores de sinergia ou fluxo visual de turno.
    

***
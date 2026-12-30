# Desenhos do CriticalDraw

Guia para quem vai desenhar a arte do jogo à mão. A pasta `modelos/` tem tudo o que o jogo desenha hoje, em PNG. São modelos de tamanho, cor e função: o estilo pode mudar à vontade.

Os botões, menus e janelas continuam como estão e não precisam de desenho.

## Mapa

Cada folha mostra todos os desenhos de uma pasta, com o nome do arquivo embaixo.

| Pasta | O que tem | Tamanho de cada PNG | Folha |
|---|---|---|---|
| `cartas/` | As 54 cartas prontas e o verso | 448 x 640 | [ver](modelos/mapas/cartas.png) |
| `partes-da-carta/` | Os 5 fundos e os símbolos do Block e do Reverse | 448 x 640 | [ver](modelos/mapas/partes-da-carta.png) |
| `numeros/` | De 0 a 9, mais e menos | 360 x 560 | [ver](modelos/mapas/numeros.png) |
| `emblemas/` | A figura de cada cor e a do Coringa | 400 x 400 | [ver](modelos/mapas/emblemas.png) |
| `dados/` | O D20 de cada cor e os especiais | 1280 x 1280 (capa 1320, mana 320) | [ver](modelos/mapas/dados.png) |
| `avisos/` | As faixas que aparecem no meio da tela | 1120 x 240 (com dado, 1120 x 320) | [ver](modelos/mapas/avisos.png) |
| `paineis/` | A placa de cada jogador, a cartinha e as barras | variados | [ver](modelos/mapas/paineis.png) |
| `efeitos/` | Brilho azul, onda, seta, faísca, caco e papel picado | variados | [ver](modelos/mapas/efeitos.png) |
| `titulo/` | O nome do jogo | variado | [ver](modelos/mapas/titulo.png) |
| `telas/` | Fotos do jogo, para ver onde cada coisa aparece | 1280 x 720 | [ver](modelos/mapas/telas.png) |

`telas/fundo-da-mesa.png` é o tampo da mesa, que também pode ser desenhado.

## Como entregar

- PNG com fundo transparente, no mesmo tamanho e com o **mesmo nome** do modelo.
- Salve em uma pasta nova, `desenhos/prontos/`, com as mesmas subpastas. Não salve por cima de `modelos/`: ela é refeita pelo programa.
- Guarde também o arquivo original, com as camadas.

## Por onde começar

Com as peças separadas, poucos desenhos montam todas as cartas:

1. Os 5 fundos e o verso.
2. Os 5 emblemas e os 2 símbolos.
3. Os números, o mais e o menos.
4. Os dados.
5. O resto.

Se a ideia for uma ilustração diferente em cada carta, aí são os 55 desenhos de `cartas/`.

## Cuidados

- **Tamanho real:** no jogo, a carta tem cerca de 112 x 160 pontos. Diminua o desenho para 25% e veja se ainda dá para ler.
- **Canto de cima à esquerda:** na mão, as cartas ficam umas sobre as outras. Esse canto precisa mostrar o número e a cor.
- **Figura de cada cor:** chama, lua, folha e raio ajudam quem não distingue as cores. Cada cor precisa da sua.
- **6 e 9:** têm um risco embaixo, para não serem confundidos.
- **Dados sem número:** o jogo escreve o número por cima, no centro. Deixe a face da frente limpa.
- **Avisos sem texto:** desenhe só a faixa. O jogo escreve por cima, e o texto muda de tamanho e de idioma.
- **Placas de jogador:** elas esticam. Deixe os enfeites nos cantos e o meio liso.
- **Animação:** o jogo gira, aumenta e apaga as imagens sozinho. Um desenho parado basta.

## Cores de hoje

| Cor | Clara | Escura | Figura | Efeito |
|---|---|---|---|---|
| Vermelha | `#c8402f` | `#4e1217` | chama | dano |
| Azul | `#2f6fc4` | `#122b5c` | lua | energia |
| Verde | `#2f9457` | `#0e3d29` | folha | cura |
| Amarela | `#e2a92b` | `#5c3a08` | raio | escudo |
| Coringa | `#2c3a45` | `#121c24` | dado de várias cores | quebra o escudo |

Mesa `#1f3a40`, contorno escuro `#0e1c21`, letras `#f3e8cf`, dourado `#d9b26a`, verso `#4b2142`, brilho `#4fb4ff`.

## Para quem programa

`node testes/exportar_desenhos.js` refaz a pasta `modelos/` depois de uma mudança no visual. O jogo ainda não lê a pasta `prontos/`.

# Decisões do grupo (Ash Knight, Godot)

Registro das decisões tomadas em 05/12/2026. Base para o GDD (`docs/GDD.md`).

## Gerais
- Nome: **Ash Knight**. 2D. O professor já aprovou o jogo base.
- Uma só dificuldade, um nível acima do padrão (souls-like mais duro). Sem seleção de dificuldade.
- Remake melhorado do Ash Knight do Atari. A **Amálgama não aparece mais**.

## Narrativa e estrutura
- Chefe final: **Dragão vermelho** gigante, só parte dele aparece na tela: duas garras, a cabeça e, de vez em quando, a cauda (a cauda pode ser atingida e também ataca).
- **Dragão em 3 fases.** Na última, cortam a cabeça e nascem duas; enquanto não forem cortadas e cauterizadas com o sopro de fogo, a cabeça volta a nascer.
- A cicatriz do cavaleiro: armadura com **4 marcas de garra** (a arte entra no sprite do jogador; referência a enviar).
- **2 minichefes** guardam as chaves do castelo; o Dragão fica no castelo. Os minichefes são novos (desenho de ataques próprio).
- Os chefes do Atari voltam como **inimigos comuns** no caminho, reaproveitando as mecânicas deles.

## Mundo
- **3 caminhos a partir do centro:** esquerda = caverna, direita = ruínas, meio = castelo do Dragão. O jogador pode ir a qualquer um desde o início; a força dos inimigos de cada caminho indica que ainda não é a hora.
- **Ordem pretendida:** ruínas, depois caverna, depois Dragão. Garra vem do minichefe das ruínas, mandíbula do da caverna. Versão da Godot: 4.7.2, GDScript, 480×270.
- Magias: uma tecla **usa** a magia escolhida, outra **alterna** entre as desbloqueadas.
- Temas: **caverna** (rota do minichefe 1), **ruínas** (rota do minichefe 2), **castelo** (Dragão).
- **Salas ligadas**, exploração sala a sala, com escolha de caminho (como no Ash Knight original).
- **Fogueiras**, uma por rota: meio da rota do minichefe 1, meio da rota do minichefe 2, meio da rota do Dragão e uma no fim da rota, antes do Dragão (luta justa começando com a vida cheia). Total: 4. Elas são o **ponto de save**.

## Jogador
- Ações: atacar, **defender** (apertar = defesa; apertar no momento certo = **parry**; mesma tecla), rolagem (esquiva), poção de cura, magia.
- **Poção de cura:** começa com 1, +1 por minichefe: 3 antes do Dragão.
- **Mana:** regenera sozinha com o tempo (sem poção de mana).
- **3 magias**, liberadas em ordem: garra (1º minichefe), mandíbula (2º minichefe), sopro de fogo (fogueira antes do Dragão, serve para cauterizar as cabeças).

## "Algo a mais" (impossível no Atari)
1. Magias dracônicas e Dragão em 3 fases, com partes do corpo e cabeças que renascem.
2. Barra de vida do chefe na parte de baixo da tela.
3. Iluminação dinâmica e partículas nas fogueiras.
4. Hit-stop.
5. Música em camadas.
6. Save nas fogueiras.

## Arte e som
- Pixel art de pacotes prontos (se não achar, outro estilo). Resolução: a maior que dê para trabalhar bem.
- Música: refazer as 2 do Atari com mais batidas, mais algumas variações: 1 ambiente, 2 de minichefe, 1 do chefe final. O grupo vai procurar trilhas no estilo Dark Souls e enviar os arquivos (**anotar a origem e a licença de cada uma**).

## Controles (decididos)
| Ação | Teclado + mouse | Gamepad (Xbox / PlayStation) |
|---|---|---|
| Mover | WASD | Analógico esquerdo / direcional |
| Atacar | Botão esquerdo do mouse | X / Quadrado |
| Defender / parry | Botão direito do mouse | LB / L1 |
| Rolagem | Espaço | A / Cruz |
| Usar magia | R | RT / R2 |
| Trocar magia | Q | RB / R1 |
| Poção de cura | F | Y / Triângulo |
| Interagir (fogueira) | E | B / Círculo |
| Confirmar (menus) | Enter / clique | A / Cruz |
| Pausa | Esc | Start |

Ações do Input Map: `mover_*`, `atacar`, `defender`, `rolagem`, `magia_usar`, `magia_trocar`, `pocao`, `interagir`, `confirmar`, `pausa`. Ataque e magias vão **na direção em que o cavaleiro está virado**, não na do cursor (igual no teclado e no gamepad). O mouse só fornece os botões.

## Pendências
- Versão do Godot instalada e funcionando (4.7.2, GDScript, 480×270).

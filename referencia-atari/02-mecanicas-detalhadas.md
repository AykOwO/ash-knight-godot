# Mecânicas detalhadas (números do jogo do Atari)

**Unidades.** O Atari roda a **60 quadros por segundo**. "Quadro" = 1/60 s. A tela lógica tem **160 × 192 pixels**; as 16 linhas de cima são o HUD, então a sala ocupa
as linhas 16 a 191. Velocidade em px/quadro × 60 = px/s. Um pixel horizontal do Atari é cerca de 1,7× mais largo que uma linha na TV;
para a mesma proporção no Godot, desenhem a 160×192 e **estiquem a imagem em 4:3** (por exemplo 640×480), ou refaçam a arte já em pixels quadrados.

## Sala
- Grade de **40 colunas × 11 faixas** (bloco de 4 × 16 px); faixa 0 (HUD) fica acima. Paredes laterais de 16 px, teto e chão de 16 linhas.
- **Portas:** esquerda e direita nas faixas 5 e 6 (linhas 80 a 111); cima e baixo no centro (x de 64 a 95). Só existem se há sala vizinha.
- Obstáculos por molde (`dados/salas.json`, campo `molde`): aberta, pilares, corredor, arena de cantos, fogueira (base de pedra no centro).
- Cores: fundo e parede por região (`cor_fundo_atari`, `cor_parede_atari`).

## Jogador
| Ação | Detalhe |
|---|---|
| Andar | 1 px/quadro na horizontal; na vertical 1,5 linha/quadro (alterna 1 e 2). O cavaleiro olha para o último lado em que andou. |
| Golpe | Só com o direcional solto. Dura 9 quadros: 3 de preparo, 5 ativos (a lâmina existe só neles), 1 final; depois 8 de recuperação parado. Custa 48 de estamina. |
| Dano do golpe | O golpe acerta **uma vez** (não repete no mesmo golpe) e tira PlyDmg (1 a 4). O chefe pisca branco por 8 quadros e recua um pouco. |
| Rolagem | Direção + botão. 8 quadros, 3 px/quadro na horizontal ou 5 linhas/quadro na vertical. **Invulnerável.** Custa 64. |
| Estamina | Regenera 1/quadro enquanto não age. A cor do cavaleiro: <64 cinza, <128 cinza claro, <192 vermelho claro, senão vermelho. |
| Levar dano | Tira o dano do chefe (1 a 3); 60 quadros de invulnerabilidade (o cavaleiro pisca em branco, devagar); empurrão de 6 quadros a 2 px/quadro para longe do chefe. Na dificuldade Extrema qualquer dano zera a vida. |
| Morrer | Volta à última fogueira com vida e estamina cheias; chefes derrotados e melhorias continuam. |
| Item | Encostar no item no chão aplica a melhoria; o cavaleiro pisca em branco por 0,75 s. |

## Chefe: máquina de estados
Estados: **mover → telegrafar → atacar → descansar → mover**, e três especiais: **escondido** (blink/emboscada), **guarda** e **puxão**.
1. **Mover.** Cada tipo combina: *patrulha* (anda de um lado a outro e golpeia se o jogador chega perto), *persegue* (X igual ao do jogador, Y 2 linhas a cada 4 quadros),
   *mantém distância e atira* (Atirador: fica entre 48 e 80 px do jogador e se alinha na vertical). Velocidade por tipo em `dados/chefes.json`.
2. **Espera** antes de atacar: 60 quadros no começo e 60 entre ataques (30 na fase 2; metade disso na fúria). Se o ataque escolhido é "golpe curto"
   e o jogador não está colado (a menos de 28 px em X e dentro da janela vertical de −20 a +52 linhas), pula para o próximo ataque do ciclo e espera 15.
3. **Escolha do ataque.** Cada chefe tem um **ciclo de 8 ataques** (a Amálgama, de 32) que avança a cada ataque. O número é o `id` em `dados/ataques.json`.
4. **Telegrafar.** O chefe fica **laranja** por `telegrafia_quadros` (6 a menos na fase 2) e **trava a direção do ataque** no jogador nesse momento.
5. **Atacar.** Durante `ataque_quadros` o chefe se move com a velocidade do ataque; o corpo machuca se `corpo_machuca`. Tiros saem no fim da telegrafia.
6. **Descansar.** Fica parado e vulnerável por `descanso_quadros` (metade na fúria).
7. **Fases.** Vida ≤ metade: fase 2. Vida ≤ ¼: fúria. Guarda: azul claro, golpes bloqueados.

Limites de movimento: X de 24 até `x_maximo_nominal`; Y do topo do chefe entre 32 e 136 (para o chefe não sair da sala).

### Catálogo de ataques (quadros = 1/60 s)
| # | Ataque | Telegrafia | Ataque | Descanso | Corpo machuca | O que faz |
|---|---|---|---|---|---|---|
| 0 | golpe curto | 12 | 8 | 30 | sim | Avanco curto, so quando o jogador esta colado no chefe |
| 1 | investida | 20 | 16 | 30 | sim | Corre em linha reta na direcao do jogador (3 px/quadro) |
| 2 | tiro | 24 | 2 | 30 | nao | Um tiro que desliza na vertical ate a altura do jogador |
| 3 | cone | 30 | 2 | 30 | nao | Tres tiros que se abrem em leque |
| 4 | blink | 20 | 0 | 30 | nao | Some por 24 quadros e reaparece ao lado do jogador com um golpe curto |
| 5 | bumerangue | 28 | 2 | 30 | nao | Tiro que volta depois de 26 quadros |
| 6 | onda | 26 | 2 | 30 | nao | Tiro em zigue-zague vertical, sem mira |
| 7 | guarda | 8 | 0 | 30 | nao | 40 quadros com escudo (cor azul clara): golpes do jogador nao causam dano; depois contra-ataca com investida |
| 8 | puxao | 10 | 0 | 30 | nao | 45 quadros arrastando o jogador 1 px/quadro ate o chefe; termina em golpe curto |
| 9 | salto | 24 | 8 | 30 | sim | Voa ate onde o jogador estava, em 8 quadros |
| 10 | varredura | 28 | 40 | 40 | sim | Alinha na altura do jogador e cruza a sala inteira a 4 px/quadro |
| 11 | combo | 8 | 10 | 10 | sim | Investida curta e rapida (repetida pelo ciclo) |
| 12 | finta | 20 | 0 | 10 | nao | Telegrafa, nao ataca e telegrafa de novo antes de investir (pune quem rola cedo) |
| 13 | rajada | 24 | 30 | 40 | nao | Tres tiros seguidos (nos quadros 0, 10 e 20 do ataque) |
| 14 | agarrao | 14 | 10 | 40 | sim | Bote rapido (4 px/quadro); se encostar tira 1 ponto de vida a mais; rolar desvia |
| 15 | pancada | 24 | 8 | 40 | sim | Salta ate o jogador e, ao cair, solta uma onda de choque em cone |
| 16 | ida e volta | 28 | 64 | 40 | sim | Cruza a sala, inverte e cruza de novo (64 quadros) |
| 17 | emboscada | 18 | 0 | 30 | nao | Some e reaparece nas costas do jogador (lado oposto ao que ele olha) com golpe curto |

### Projéteis
Um por vez no Atari (no Godot podem ser vários). Velocidade horizontal 2 px/quadro, sai na direção do jogador, some fora de x = 20 a 155.
Tipos: **simples** (desliza 1 linha a cada 2 quadros até a altura do jogador), **cone** (3 tiros em leque), **bumerangue** (inverte em 26 quadros),
**onda** (sobe e desce 16 linhas, sem mira). Dano = dano do chefe.

## Progressão
- Drops por sala (`drop` em `dados/salas.json`): vida em A1, B2, C3, A4, D4; dano em B1, C1, D2, A3, B4; estamina em A2, C2, C4. A Amálgama não larga item.
- Máximos: vida 14, dano 4, estamina 5 golpes (240). Dano 1→4 precisa de 3 itens de dano.
- Chefes derrotados não reaparecem; item não pego fica na sala.

## Estado do jogo (para o save, se o grupo quiser)
Chefes derrotados (16 bits, um por sala), itens pendentes (16 bits), vida máxima, vida, dano, estamina máxima, última fogueira, fogueiras já usadas (2 bits), dificuldade.

## Tela de abertura e fim
Título: 3 estados do jogo no Atari (jogando, vitória, título). Título → botão → jogo. F1/Select troca a dificuldade (no jogo volta ao título com a próxima). Vitória: depois de 2 s o botão volta ao título.

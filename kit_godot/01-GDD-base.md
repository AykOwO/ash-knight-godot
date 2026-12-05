# Ash Knight: base de GDD para o Godot

> Material de partida. O que está marcado como **[proposta]** não existe no jogo do Atari e depende da decisão do grupo.

## 1. Conceito
Jogo de ação e exploração no estilo "souls-like". Um cavaleiro (o **Ash Knight**) explora um mundo de 16 salas (grade 4×4) e enfrenta
**um chefe em cada sala com inimigo**, na ordem que quiser. Derrotar chefes dá melhorias permanentes; o chefe final é a **Amálgama**, que usa os ataques
de todos os outros. Combate legível: ataques telegrafados (o chefe fica laranja), um botão de golpe, estamina e rolagem.

**Pilares:** (1) liberdade de rota; (2) dificuldade definida pelo lugar, não pelo nível; (3) progresso permanente (chefe derrotado não volta, morrer não desfaz);
(4) combate legível.

**Tom:** melancólico e esperançoso, no espírito de *Dark Souls*: algo que dá esperança, mas deixa claro que o caminho não é fácil.
A frase da tela final: "Só teme a escuridão quem não possui luz em si mesmo. Só inveja o fogo quem há muito não passa de cinzas."
(No Atari, sem acentos.)

## 2. Ciclo de jogo
Título (escolha da dificuldade) → começa na fogueira B3 → explora → enfrenta chefes → pega a melhoria → volta aos chefes fortes → derrota a Amálgama (D1) → tela final → volta ao título.
Morrer devolve o jogador à última fogueira visitada, com vida e estamina cheias; chefes derrotados e melhorias são mantidos.

## 3. Mundo (4×4)
|  | A | B | C | D |
|---|---|---|---|---|
| 1 | A1: Cavaleiro (vida) | B1: Guardiao da Cripta (dano) | C1: Cavaleiro Negro (dano) | D1: Amalgama |
| 2 | A2: Atirador (estamina) | B2: Cavaleiro (vida) | C2: Cavaleiro (estamina) | D2: Cavaleiro Negro (dano) |
| 3 | A3: Soldado (dano) | B3: fogueira | C3: Verme (vida) | D3: fogueira |
| 4 | A4: Verme (vida) | B4: Lobo (dano) | C4: Atirador (estamina) | D4: Soldado (vida) |

Entre parênteses, a melhoria que o chefe larga. B3 e D3 são **fogueiras** (sem chefe). As portas ficam no meio de cada parede; a borda do mundo é fechada.
Cada região tem paleta própria (cor de fundo e de parede). Dados completos, inclusive a grade de paredes de cada sala, em `dados/salas.json`.

## 4. Jogador
| Atributo | Valor |
|---|---|
| Vida | começa com 6, máximo 14 (cada item de vida: +2 e cura total) |
| Dano do golpe | começa com 1, máximo 4 (cada item de dano: +1) |
| Estamina | começa com 144, máximo 240 (cada item: +48); regenera 1 por quadro |
| Golpe | custa 48 de estamina |
| Rolagem | custa 64 de estamina; invulnerável durante a rolagem |
| Dano recebido | o do chefe (1 a 3); depois de levar dano: empurrão e 1 s de invulnerabilidade |

A cor do cavaleiro mostra a estamina (vermelho cheio → cinza vazio).

## 5. Chefes
| # | Chefe | Vida | Dano | Largura | Comportamento | Velocidade | Ciclo de ataques |
|---|---|---|---|---|---|---|---|
| 1 | Verme | 8 | 1 | 16 px | patrulha | 1 px a cada 2 quadros | golpe curto, salto, golpe curto, finta, salto, golpe curto, finta, golpe curto |
| 2 | Lobo | 12 | 1 | 16 px | persegue | 1 px por quadro | golpe curto, combo, blink, emboscada, combo, golpe curto, blink, emboscada |
| 3 | Soldado | 18 | 1 | 16 px | investida | 1 px a cada 4 quadros | guarda, golpe curto, investida, guarda, finta, investida, varredura, guarda |
| 4 | Atirador | 16 | 2 | 16 px | mantem_distancia_e_atira | 1 px a cada 2 quadros | tiro, bumerangue, cone, rajada, tiro, onda, cone, blink |
| 5 | Cavaleiro | 24 | 2 | 16 px | persegue, investida | 1 px a cada 4 quadros | investida, guarda, salto, agarrao, guarda, varredura, pancada, finta |
| 6 | Cavaleiro Negro | 36 | 3 | 16 px | persegue, investida | 1 px a cada 2 quadros | combo, puxao, blink, ida e volta, combo, guarda, emboscada, agarrao |
| 7 | Guardiao da Cripta | 32 | 2 | 32 px | investida, mantem_distancia_e_atira | 1 px a cada 2 quadros | guarda, cone, ida e volta, bumerangue, pancada, cone, finta, agarrao |
| 8 | Amalgama | 56 | 3 | 32 px | persegue, investida, mantem_distancia_e_atira | 1 px a cada 2 quadros | ciclo de 32 com todos os ataques |

Estados que o jogador lê: **laranja** = vai atacar; **azul claro** = guarda (golpes não causam dano); **branco** = acabou de levar um golpe.
Fase 2 (vida ≤ metade): telegrafa mais rápido e descansa menos. Fúria (vida ≤ ¼): descansa metade do tempo.
O catálogo dos 18 ataques está em `02-mecanicas-detalhadas.md` e `dados/ataques.json`.

## 6. Itens, fogueiras e dificuldades
- **Itens** (caem do chefe derrotado e ficam no chão até serem pegos): laranja = +1 dano; vermelho = +2 vida máxima e cura total; azul = +1 golpe de estamina.
- **Fogueiras** (B3, D3): cada visita define o ponto de retorno. Cura: **Normal** = tudo em toda visita; **Difícil** = tudo, uma vez por fogueira;
  **Extrema** = 1 ponto, uma vez por fogueira (e só se houver vida a recuperar).
- **Dificuldades:** Normal (chefes largam melhorias); Difícil (não largam); Extrema (não largam, a barra de vida começa cheia com 14 e **qualquer dano mata**).

## 7. Interface
- **HUD** em forma de espada: a vida preenche a lâmina; linha laranja = nível de dano (1 a 4); linha azul = nível de estamina (3 a 5);
  três blocos brancos no canto = dificuldade. Desenho em `arte/telas/hud_arte.txt`.
- **Título:** nome em letras grandes com degradê de fogo, moldura de espinhos, nome da dificuldade e "aperte o botão". Música própria.
- **Tela final:** frase em duas partes dentro da moldura, música lenta; depois de 2 s o botão volta ao título.
- **Som:** 12 efeitos e 2 músicas (`som/`).

## 8. Mapa de controles
**No Atari 2600 (original)**
| Ação | Atari | Stella |
|---|---|---|
| Andar | Direcional | Setas |
| Golpe (sem direção) | Botão | Espaço |
| Rolagem (direção + botão) | Direção + botão | Seta + Espaço |
| Trocar a dificuldade | Chave Select | F1 |
| Reiniciar / voltar ao título | Chave Reset | F2 |

**No Godot [proposta]**
| Ação | Teclado | Controle (gamepad) |
|---|---|---|
| Andar | WASD ou setas | Analógico esquerdo / direcional |
| Golpe | J ou Espaço | X (Xbox) / Quadrado (PlayStation) |
| Rolagem (esquiva) | K ou Shift (na direção em que anda) | B / Círculo |
| Confirmar / começar | Enter | A / Cruz |
| Trocar dificuldade (título) | ← → | Direcional ← → |
| Pausa | Esc | Start |
| Voltar ao título | Backspace (no menu de pausa) | Select (no menu de pausa) |

No Godot, mapeiem como **ações do Input Map** (`mover_*`, `golpe`, `rolagem`, `confirmar`, `pausa`) para trocar as teclas sem mexer no código.

## 9. O que o Godot permite além do Atari **[propostas]**
No Atari só cabia **um chefe por tela, um tiro por vez, sem texto, sem save, 8 chefes de aparência diferente em 14 salas, música de 2 vozes**. Ideias para o "algo a mais":
1. **14 chefes diferentes** (um por sala), com sprites maiores e mais detalhados (o Atari repete 8 tipos).
2. **Vários inimigos e projéteis ao mesmo tempo** (invocações, chuva de projéteis, chamas no chão que ficam, ondas de choque nos dois lados).
3. **Mapa e mini-mapa** na tela; **bestiário** com os chefes já vistos.
4. **Salvar o jogo** (progresso entre sessões) e várias fogueiras com **menu** (escolher dificuldade, opções).
5. **Texto e história:** falas curtas, descrição dos itens, créditos, citações de Dark Souls como na tela final.
6. **Iluminação dinâmica** (a fogueira ilumina, o tema "cinzas e fogo"), partículas de brasa, tremor de tela, pausa no impacto (hit-stop).
7. **Música em camadas** (mais tensa na luta, calma na fogueira), com as melodias do Atari como tema.
8. **Fases do chefe com mudança visível** (a fúria mudar a cor/forma) e barra de vida do chefe.
9. **Controle de gamepad com vibração**, opções de acessibilidade (reduzir piscadas, daltonismo) e legendas para os avisos do chefe.
10. **Novo jogo+** (dificuldades combinadas) e conquistas.

## 10. Escopo e riscos para o prazo
Recriar a jogabilidade base (movimento, golpe, rolagem, estamina, 3 a 4 chefes com IA por estados, salas, fogueira, HUD) já é um jogo completo.
Sugestão de ordem: (1) jogador + sala; (2) um chefe com telegrafia; (3) HUD e itens; (4) mundo 4×4 e fogueiras; (5) mais chefes; (6) título/final/som; (7) o "algo a mais".

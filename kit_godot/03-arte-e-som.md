# Arte e som

## Arte (`arte/`)
- Todos os PNG têm fundo transparente. Cada arquivo existe **colorido** (cor aproximada do Atari) e em **`_mascara`** (branco, para colorir por código).
- **Chefes** (`arte/chefes/`): arte original de **8 × 16 pixels**, em que cada linha vale 2 linhas da tela. O arquivo `*_tamanho_do_jogo.png` está no tamanho em que
  aparece no Atari: **16 × 32** (os seis primeiros) e **32 × 32** (Guardião e Amálgama). No Godot, usem `texture_filter = Nearest`.
- **Jogador** (`arte/jogador/`): 8 × 13 (15 no golpe para cima). A espada, no Atari, é um traço fino desenhado à parte (8 px × 2 linhas de lado; 2 px × 12 linhas para cima e para baixo).
- **Itens:** losango 8 × 16 em três cores (dano `$3E`, vida `$44`, estamina `$9C`); **chama** da fogueira 16 × 32.
- **Salas** (`arte/salas/`): 160 × 192, parede e fundo da região. `mapa_4x4.png` mostra as 16 juntas.
- **Telas** (`arte/telas/`): título e vitória como o Atari desenha (3× de zoom) e `hud_arte.txt`, o desenho do HUD (cada caractere = 4 × 1 px; `B` = vida, `D` = dano, `S` = estamina, `N` = dificuldade).
- Os sprites dos chefes e do jogador foram desenhados pela IA (Claude), com base nas artes enviadas pelo grupo para o cavaleiro e a espada. O grupo pode e deve redesenhá-los no Godot.

### Cores
`dados/paleta.json` lista as cores usadas (`$XY`: X = matiz, Y = brilho) com um RGB aproximado. Algumas importantes: cavaleiro `$42`, telegrafia de ataque `$3E` (laranja),
guarda `$9E` (azul claro), golpe recebido `$0E` (branco), HUD de vida `$44`. Cores por chefe:
| Chefe | Cor Atari | RGB aprox. |
|---|---|---|
| Verme | $D8 | (124, 194, 74) |
| Lobo | $28 | (194, 144, 74) |
| Soldado | $1C | (227, 215, 86) |
| Atirador | $9C | (86, 157, 227) |
| Cavaleiro | $0A | (184, 184, 184) |
| Cavaleiro Negro | $66 | (150, 67, 177) |
| Guardiao da Cripta | $54 | (161, 61, 127) |
| Amalgama | $1E | (244, 231, 93) |

## Som (`som/`)
Os WAV foram **gravados da própria ROM**: um simulador roda o jogo, lê os registradores de som do Atari (TIA) a cada quadro e sintetiza o resultado a 31 440 Hz.
Soa como o console. Se o Godot for usar outro estilo, usem os dados:
- **Efeitos** (`dados/efeitos_sonoros.json`): 12 efeitos curtos (golpe, acerto, dano, morte, item, rolagem, telegrafia do chefe, ataque, tiro, chefe derrotado, blink, troca de sala).
- **Músicas** (`dados/musicas.json`): abertura (dedilhado agudo com tambor, 5 s) e vitória (lenta e grave, 14 s), com nome da nota, frequência e duração de cada uma.
  O texto sobre a história delas está na documentação do Atari (`codigo-atari/documentacao.pdf`).

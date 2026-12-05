# Kit para recriar o Ash Knight no Godot

Tudo o que foi feito no jogo de Atari 2600 **Ash Knight** (assembly 6502, grupo: Ayko Berger Colaço, Pedro Elecio Fernandes Realino,
Rafael Chang) que serve de base para o **Projeto 3 (Godot)**: regras, números, desenhos, sons e o código original.
O kit foi gerado a partir do próprio jogo por `tools/make_godot_kit.py`, então os números batem com o que roda no Stella.

## Por onde começar
1. `01-GDD-base.md`: o jogo em texto corrido, com o **mapa de controles** (item obrigatório do GDD do trabalho). É o ponto de partida do GDD do Godot.
2. `02-mecanicas-detalhadas.md`: como a IA dos chefes, o combate e o mundo funcionam, com todos os números.
3. `03-arte-e-som.md`: o que há em `arte/` e `som/`, cores e como converter as medidas do Atari.
4. `04-especificacao-trabalho3.md`: o enunciado do Projeto 3, para consulta.
5. `dados/*.json`: os mesmos números em formato de máquina (chefes, ataques, salas com a grade de paredes, jogador, itens, paleta, sons, músicas).

## Pastas
| Pasta | Conteúdo |
|---|---|
| `dados/` | JSON: chefes, ataques, salas (grade 40×11 de paredes), jogador, itens/fogueiras/dificuldades, paleta, músicas, efeitos |
| `arte/chefes/` | 8 chefes em PNG (8×16 e no tamanho do jogo), coloridos e em máscara branca |
| `arte/jogador/` | cavaleiro parado e nas poses de golpe (de lado, para cima, para baixo) |
| `arte/itens/` | itens (dano, vida, estamina) e a chama da fogueira |
| `arte/salas/` | as 16 salas em PNG e o mapa 4×4 |
| `arte/telas/` | título e vitória como o Atari desenha, e o desenho do HUD |
| `som/efeitos/`, `som/musicas/` | 12 efeitos e 2 músicas em WAV, gravados da própria ROM |
| `codigo-atari/` | `jogo.asm` (código-fonte), `jogo.bin` (rode no Stella), manual e documentação em PDF, registro de uso de IA |

## Pontos que o grupo precisa decidir ou confirmar
- **Jogo de Atari base.** O trabalho pede um jogo **do Atari 2600** como base. Aqui a base é o *Ash Knight*, jogo criado pelo próprio grupo no Projeto 2;
  o enunciado permite reutilizar o jogo do Projeto 2. A escolha tinha de ser publicada no *Fórum do Projeto3* até 19/11/2026 e aprovada pelo professor:
  **confirmem com ele** se o *Ash Knight* foi aceito como base (e quais referências ao Atari ele espera ver).
- **O "algo a mais".** O enunciado exige coisas impossíveis no Atari. Em `01-GDD-base.md` há uma lista de **sugestões**; o grupo escolhe quais entram.
- **Cores.** A paleta do kit é uma aproximação. Ajustem no Godot ao gosto do grupo.
- **Música e história.** As músicas do Atari foram geradas com IA (e a história de como foram feitas está na documentação em `codigo-atari/`).
  Se o jogo do Godot usar músicas diferentes ou reaproveitar essas, atualizem o texto de uso de IA conforme o que realmente ocorreu.

## Uso de IA
O kit foi montado pelo Claude Code a partir do código do Ash Knight. Registrem no GDD/documentação do Godot que a IA ajudou a extrair e organizar o material.

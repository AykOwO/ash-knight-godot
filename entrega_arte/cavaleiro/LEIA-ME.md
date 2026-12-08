# Cavaleiro (jogador) e Cavaleiro de Cinza (inimigo)

- `origem/sprites_1.png`, `sprites_2.png`, `sprites_3.png`: imagens **geradas pelo ChatGPT** a pedido do Ayko (ele escreveu os pedidos e escolheu os resultados).
- `gerar/`: scripts em Python **escritos pelo Claude Code** que montam as folhas de sprites do jogo a partir dessas imagens:
  1. recortam cada quadro (o sprites_2 tem fundo transparente; no sprites_3 o quadriculado "pintado" é removido);
  2. reduzem para o tamanho do jogo (~37 px de altura), o que vira pixel art de verdade, e limpam pixels soltos;
  3. **cavaleiro vermelho (jogador)**: usa só os quadros que já eram vermelhos (do sprites_2 e do sprites_3); converter os cinzas para vermelho ficava apagado;
  4. **cavaleiro cinza (inimigo)**: usa todos os quadros, convertidos para o cinza claro por uma tabela de cores aprendida das poses iguais do sprites_3, com o brilho igualado;
  5. reduzem a paleta (40 e 32 cores) e montam a folha com a âncora nos pés.
- Resultado: `entities/player/arte/cavaleiro.png` (+ `.json` com as animações) e `entities/enemies/cavaleiro_cinza/arte/cavaleiro_cinza.png` (+ `.json`).
- O sprites_1 não foi usado (o fundo de chão não dá para separar bem do personagem).

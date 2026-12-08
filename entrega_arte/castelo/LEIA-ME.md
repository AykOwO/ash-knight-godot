# Arte do castelo

- `inimigos/gerar_escamado.py`: o Escamado (filhote de dragão) é desenhado por código, pela IA (Claude Code),
  no estilo dos monstros da caverna. Rodar: `python entrega_arte/castelo/inimigos/gerar_escamado.py .` na raiz do projeto.
- Cavaleiro de Cinza: ver `entrega_arte/cavaleiro/` (folha cinza montada a partir dos sprites do ChatGPT).
- Sineiro: "rogue" do pacote larchrow (entrega_arte/ruinas/inimigos), com o sino desenhado no jogo por código.
- Colunas, estátuas e piso: tiles larchrow; tesouro: MorbidEmber (MIT).
- Dragão: `dragao/original/folha_dragao.png` é a folha enviada pelo grupo (anotar aqui de onde veio).
  A IA (Claude Code) recortou, tirou o fundo, reduziu para 1/3 com paleta de 28 cores e contorno
  (no jogo, escala 2), desentortou a cauda num gomo que se repete e desenhou o toco do pescoço cortado.
  Rodar: `python entrega_arte/castelo/dragao/gerar_dragao.py` (gera `entities/bosses/dragao/arte/`).

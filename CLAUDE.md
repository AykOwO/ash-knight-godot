# Ash Knight (Godot): Projeto 3

Trabalho de faculdade (Introdução a Jogos e Gamificação, 2026), em grupo: **Ayko Berger Colaço (5785), Pedro Elecio Fernandes Realino (5786), Rafael Chang (5783)**.
O professor pede: um jogo em **Godot**, feito do zero, **baseado em um jogo do Atari 2600** (mecânicas e referências ao original) **com algo a mais, impossível no Atari**.
Entrega: o **projeto Godot** e um **GDD** (qualquer formato) com o **mapa de controles** (item obrigatório). Na apresentação mostramos o jogo rodando e explicamos o desenvolvimento.

## O jogo base
O **Ash Knight** é um jogo de Atari 2600 que nós mesmos fizemos no Projeto 2 (assembly 6502): um souls-like com um chefe por sala, estamina, rolagem, fogueiras,
melhorias permanentes e 3 dificuldades. Aqui vamos recriá-lo no Godot e melhorá-lo.
**Tudo o que veio do Atari está em `referencia-atari/`:** comece por `00-LEIA-ME.md` e `01-GDD-base.md`. Os números estão em `dados/*.json`, a arte em `arte/`, os sons em `som/`,
o código original em `codigo-atari/jogo.asm` (use só como consulta; o Godot é escrito do zero).

## Decisões do grupo (preencher antes de começar; se estiver em branco, PERGUNTE ao usuário, não decida sozinho)
- Versão do Godot: **[a definir]**   Linguagem: **[GDScript / C#: a definir]**   2D (assumido).
- "Algo a mais" que vamos implementar (escolher da seção 9 de `01-GDD-base.md`): **[a definir]**
- Escopo da primeira versão (quantos chefes e salas): **[a definir]**
- Arte: **[reaproveitar os sprites do kit / pixel art nova: a definir]**
- Controles: os propostos na seção 8 do GDD, salvo mudança: **[confirmar]**
- Prazo de entrega e data da apresentação: **[a definir]**
- Confirmar com o professor que o *Ash Knight* vale como "jogo do Atari 2600" base (a escolha pelo fórum tinha prazo em 19/11/2026).

## Como trabalhar
- **Respostas curtas.** O usuário testa cada passo no Godot e relata por mensagem; faça passos pequenos que ele possa testar.
- Proponha primeiro a estrutura de pastas e de cenas; depois comece pelo jogador andando e golpeando numa sala, e vá somando (chefe com telegrafia, HUD, itens, mundo 4×4, fogueiras, título/final, som, o "algo a mais").
- Use **ações do Input Map** (`mover_*`, `golpe`, `rolagem`, `confirmar`, `pausa`), não teclas fixas no código. Pixel art com `texture_filter = Nearest`.
- Os números de jogo (vida, dano, tempos em quadros ÷ 60) vêm do kit; mantenha-os em arquivos de dados (recursos ou JSON), não espalhados pelo código.
- Seja honesto sobre problemas: se algo não foi testado, diga. Prefira corrigir a causa a esconder o sintoma.

## Uso de IA: registro obrigatório
A documentação precisa dizer **como e para que a IA foi usada**. Registre cada etapa em `docs/registro-ia.md` (data, o que a IA fez, o que o grupo fez/corrigiu).
**Nunca atribua a uma pessoa algo que a IA fez** (código, arte, música): isso aparece na avaliação. Se um integrante criar ou ajustar algo (arte, música, regras), anote o que ele de fato fez.
O sprite e a música que vieram do Atari foram gerados com IA e ajustados pelo grupo (ver `referencia-atari/codigo-atari/registro-ia.md`).

## GDD
Mantenha `docs/GDD.md` atualizado (partindo de `referencia-atari/01-GDD-base.md`), com **mapa de controles**, o "algo a mais" escolhido e como o jogo difere do Atari.

## Contexto de conversas anteriores
Leia `docs/CONTEXTO-PARA-IA.md`: resumo do que já foi feito, pendências e dicas técnicas.

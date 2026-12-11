# Contexto do projeto para a próxima conversa com a IA

Resumo do que foi feito até 11/12/2026 (Claude Code, Godot 4.7.2, GDScript). Leia junto com `CLAUDE.md`, `docs/GDD.md` e `docs/registro-ia.md`.

## O projeto
Remake do **Ash Knight** (nosso jogo de Atari 2600 do Projeto 2) no Godot: souls-like 2D visto de cima, viewport 480×270, pixel art.
Grupo: Ayko Berger Colaço, Pedro Elecio Fernandes Realino, Rafael Chang. Repositório: `AykOwO/ash-knight-godot`, branch `main`.
"Algo a mais" (impossível no Atari): luz dinâmica com espelhos, chefe gigante com partes independentes, shader de armadura, hit-stop, 70+ sons.

## Estado atual (tudo commitado e enviado)
- 7 salas: hub, ruínas 1-2 (Morcego Ancião), caverna 1-2 (Guardião da Caverna), castelo 1-2 (salão do tesouro e **Kalameet**, o dragão, 3 fases).
- Magias: Garra (Morcego), Mandíbula (Guardião), **Sopro de Fogo** (ganho ao passar pela porta do Dragão, com som e aviso sobre cauterizar as cabeças).
- Regras novas: magia gasta mana **e** 48 de estamina; golpe/magia não atravessam parede (`common/combate/parede.gd`); inimigos comuns causam dano de contato (a rolagem atravessa); parry atordoa ~1,2 s e o golpe seguinte é crítico (x3); Guardião sorteia ataques (`"aleatorio": true`); slime e esqueleto 1,5x maiores, sala ruínas 1 com 5 mobs.
- Controles: WASD mover, mouse esq. atacar, mouse dir. defender/parry, Espaço rolar, E usar magia, R trocar, Shift poção, F interagir, Enter/A confirmar, Esc/Start pausa, **F11 ou Alt+Enter tela cheia**. Controle: A confirma e B volta nos menus (autoload `EntradaUi`).
- Tela de título com arte (`entrega_arte/titulo/gerar_titulo.py`), créditos, save nas fogueiras.
- Sons em `.ogg` (`entrega_som/`, script `converter_para_ogg.py`); o `Sons` aceita `.ogg` e `.wav`. Sons gerados por código (`entrega_som/gerar_sons.py`, determinístico).
- Números do jogo ficam em JSON (`entities/*/data/*.json`, `magias.json`, `dragao.json`).

## O que NÃO foi feito / pendências
- **Nada foi jogado de verdade pelo grupo.** Tudo foi testado por simulação e capturas. Sons só medidos, nunca ouvidos.
- Equilíbrio (dano de contato, tempos do Kalameet, parry x3, custo de estamina) é chute: ajustar jogando, nos JSON.
- A **origem da folha de sprites do Kalameet** está "a completar" nos créditos (`stages/titulo/data/creditos.txt`) e no GDD.
- O slide "Uso de IA" da apresentação tem um campo `[completar]` com o que cada integrante fez.
- GDD: `docs/GDD.md` é um rascunho escrito pela IA; o grupo deve revisar. O `docs/GDD.pdf` atual foi feito pelo grupo e **não** tem as regras mais novas (estamina nas magias, contato, parry crítico, F11); o `.md` tem.
- Confirmar com o professor que o Ash Knight vale como jogo base do Atari.

## Apresentação
Deck de 9 slides (artefato no claude.ai, privado do Ayko): https://claude.ai/artifact/NtPcd9ik82Cnsv2XvwioJX
Último slide: controles de teclado, mouse e joystick desenhados. Pode precisar de ajuste visual (não foi visto renderizado).

## Regras de trabalho (do `CLAUDE.md` e combinadas)
- Respostas curtas, passos pequenos, honestidade sobre o que não foi testado.
- Registrar cada passo em `docs/registro-ia.md`; **nunca atribuir a uma pessoa o que a IA fez**.
- Git: commitar só os caminhos escolhidos, `git fetch` antes, mensagem terminando com `Co-Authored-By: Claude ...`, push em `origin main`. Autor do commit: `git -c user.name="AykOwO"`.
- Privacidade: não colocar dados pessoais em serviços externos.

## Dicas técnicas
- Godot console: `.../Godot_v4.7.2-stable_win64_console.exe`. Depois de criar `class_name` ou recurso novo: `--headless --path . --import`. Capturas com `--fixed-fps 60 --script X`.
- Scripts de teste que usam classes dependentes do autoload `Sons` devem usar `load("res://...").new()`.
- Arte do dragão: `entrega_arte/castelo/dragao/` (`recortar.py`, `gerar_dragao.py`); as folhas originais foram reduzidas a 256 cores.
- Para entregar pequeno: baixar o ZIP do GitHub (sem `.git`, `.godot`, `.claude`).
- `.import` e `.godot/` são gerados pelo Godot; ao reabrir o projeto numa máquina nova ele reimporta tudo.

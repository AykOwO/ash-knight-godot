# Ash Knight (Godot): GDD

Introdução a Jogos e Gamificação, 2026: Projeto 3.
Grupo: Ayko Berger Colaço (5785), Pedro Elecio Fernandes Realino (5786), Rafael Chang (5783).

> Rascunho escrito pela IA (Claude Code) a partir do jogo como está no repositório, de `docs/decisoes.md` e da base
> `referencia-atari/01-GDD-base.md`. O grupo deve revisar antes da entrega.

## 1. Conceito

Ash Knight é um souls-like 2D visto de cima. Um cavaleiro marcado por quatro garras atravessa ruínas, uma caverna e o castelo de um
dragão, Kalameet. O combate é legível: todo ataque inimigo avisa antes de cair. O jogador tem estamina, rolagem, defesa com parry,
poções, magias dracônicas e fogueiras para descansar.

É o remake, feito do zero no Godot, do **Ash Knight de Atari 2600** que o próprio grupo fez no Projeto 2 (assembly 6502).

**Pilares:**
1. Liberdade de rota: os três caminhos ficam abertos desde o início.
2. A dificuldade vem do lugar, não do nível do personagem.
3. O progresso é permanente: chefe derrotado não volta, e morrer não desfaz o que foi ganho.
4. O combate é legível: aviso antes de cada golpe, parry recompensado.

**Tom:** melancólico e esperançoso. Na tela de título aparece: "Só teme a escuridão quem não possui luz em si mesmo."

## 2. Ciclo de jogo

1. No título, o jogador escolhe Continuar ou Novo jogo.
2. Começa no salão central, junto à fogueira.
3. Escolhe um caminho, enfrenta os inimigos e chega ao minichefe.
4. O minichefe dá uma magia nova, uma poção a mais e uma chave.
5. Com as duas chaves, segue para o castelo e enfrenta Kalameet.
6. Depois da vitória vêm os créditos e a volta ao título.

Ao morrer, o jogador volta à última fogueira com vida, estamina e poções cheias. Chefes derrotados, magias e chaves são mantidos.
O jogo salva ao descansar na fogueira.

## 3. Mundo

O mapa tem 7 salas de 480×270, ligadas por portas.

| Sala | Conteúdo |
|---|---|
| Salão central (hub) | Fogueira. Portas para as ruínas (leste), a caverna (oeste) e o castelo (norte, só abre com as duas chaves). |
| Ruínas 1 | Fogueira, slimes e esqueleto, pilares. |
| Ruínas 2 | Minichefe **Morcego Ancião**: dá a magia Garra Dracônica e uma chave. |
| Caverna 1 | Fogueira, goblins, aranhas e centopeia, entrada com tochas. |
| Caverna 2 | Minichefe **Guardião da Caverna**: dá a magia Mandíbula e uma chave. |
| Castelo 1 | Salão do tesouro (ver seção 5). Ao passar pela porta do Dragão o cavaleiro recebe o **Sopro de Fogo**. |
| Castelo 2 | **Kalameet**, o chefe final. |

A ordem pretendida é ruínas, depois caverna, depois castelo, mas nada a impõe. Quem desvia percebe pela força dos inimigos.

## 4. Jogador

Os números ficam em `entities/player/data/player.json` e `magias.json`.

### Atributos

| Atributo | Valor |
|---|---|
| Vida | 6 (3 corações) |
| Dano do golpe | 1 |
| Estamina | 144 (regenera 40/s, depois de 0,5 s sem gastar) |
| Golpe | custa 48 de estamina |
| Rolagem | custa 64 de estamina; invulnerável durante a rolagem |
| Defesa | segurar o botão: bloqueia, gasta estamina por dano bloqueado |
| Parry | defender no instante do golpe (janela de 0,18 s): atordoa o inimigo por cerca de 1 s, devolve estamina e o próximo golpe é crítico (x3) |
| Poção | começa com 1; cada minichefe dá +1 (3 antes do Dragão); cura 2 |
| Mana | 100, regenera 8/s |

**A estamina não tem barra.** A cor da armadura mostra quanto resta:

| Estamina restante | Cor da armadura |
|---|---|
| mais de 75% | vermelho vivo |
| de 50% a 75% | vinho |
| de 25% a 50% | cinza claro |
| menos de 25% | cinza bem escuro |

### Magias

Cada magia gasta mana **e** 1 ponto de estamina (48): sem estamina não dá para conjurar, o que impede repetir a magia sem parar.

O jogador usa a magia escolhida e alterna entre as que já tem. O ícone e o nome da magia atual ficam no HUD.

| Magia | Onde se ganha | Custo | Efeito |
|---|---|---|---|
| Garra Dracônica | Morcego Ancião | 30 | garra que cai à frente, dano 3 |
| Mandíbula | Guardião da Caverna | 45 | mordida à frente, dano 5 |
| Sopro de Fogo | porta do Dragão (ao passar) | 60 | jato de fogo contínuo; cauteriza as cabeças de Kalameet e mata de vez o Cavaleiro de Cinza |

## 5. Inimigos e chefes

Todo ataque tem aviso antes do golpe: o inimigo fica laranja, ou uma zona aparece no chão. Os números ficam em `entities/*/data/*.json`.

### Inimigos comuns

Encostar num inimigo comum causa 1 de dano, a não ser que o cavaleiro esteja rolando. Aparar um golpe atordoa o inimigo por cerca de 1 s e o próximo golpe é crítico (dano triplo).

| Região | Inimigos |
|---|---|
| Ruínas | Slime, Esqueleto |
| Caverna | Goblin (clava, avanço), Aranha (salto, tiro de veneno), Centopeia (avanço) |

**Castelo**, no salão do tesouro do Dragão:

- **Olho do Dragão:** um facho de luz varre o salão. Quem fica no facho é visto, e o fogo do Dragão cai onde o jogador está. Estátuas e colunas servem de esconderijo.
- **Cavaleiro de Cinza:** o escudo bloqueia golpes de frente. Golpeado, vira cinzas e se levanta depois de 6 s. Só o fogo o mata de vez.
- **Sineiro:** foge do jogador e toca um sino. O sino faz o olho travar no jogador por 4 s.
- **Escamado:** filhote de dragão que cospe uma linha de fogo no chão. O fogo dele também queima os outros inimigos.
- **Espelhos e selo:**
  - cada golpe de espada gira um espelho 45°;
  - o facho refletido leva o fogo do Dragão a quem estiver no caminho do raio;
  - a porta do Dragão tem um selo que só se rompe com luz refletida.

### Minichefes

- **Morcego Ancião** (ruínas): acorda quando o jogador entra; corte com as garras, mordida em avanço, combo e rajada de vento que empurra.
- **Guardião da Caverna:** crânio com chifres. Ataca com raio, teia, investida e pancada.

### Kalameet

O chefe final tem três fases. O corpo fica de frente, no alto da sala.

1. **Fase 1:** garras que descem sobre o jogador, mordida e sopro em linha. Golpear o peito e as garras da frente causa dano.
2. **Fase 2** (2/3 da vida): a cauda sai da parede e varre a sala de lado a lado. Depois fica esticada por 2,5 s e também pode ser golpeada. Com pouca vida, ele entra em fúria: fica avermelhado e ataca mais rápido.
3. **Fase 3:** a cabeça é cortada e nascem duas, em pescoços longos, que avançam para morder.
   - Uma cabeça cortada deixa um toco que renasce em 7 s.
   - Só o **Sopro de Fogo** cauteriza o toco de vez.
   - Kalameet morre quando as duas cabeças estão cauterizadas.

O parry nas garras e na mordida atordoa Kalameet, e atordoado ele leva dano dobrado.

## 6. Interface

- **HUD:** corações de vida, barra de mana com o ícone e o nome da magia, poções e chaves. A barra de vida do chefe fica embaixo da tela.
- **Título:** Continuar, Novo jogo, Controles, Som (volumes), Créditos, Sair.
- **Pausa:** Continuar, Controles, Som, Voltar ao título.
- **Créditos:** texto em `stages/titulo/data/creditos.txt`, com o grupo, o uso de IA e a arte de terceiros com as licenças.

## 7. Mapa de controles

| Ação | Teclado + mouse | Gamepad (Xbox / PlayStation) | Ação do Input Map |
|---|---|---|---|
| Mover | WASD | analógico esquerdo / direcional | `mover_*` |
| Atacar | botão esquerdo do mouse | X / Quadrado | `atacar` |
| Defender / parry | botão direito do mouse | LB / L1 | `defender` |
| Rolagem | Espaço | A / Cruz | `rolagem` |
| Usar magia | E | RT / R2 | `magia_usar` |
| Trocar magia | R | RB / R1 | `magia_trocar` |
| Poção | Shift | Y / Triângulo | `pocao` |
| Interagir (fogueira, chave) | F | B / Círculo | `interagir` |
| Confirmar | Enter | A / Cruz | `confirmar` |
| Pausa | Esc | Start | `pausa` |
| Tela cheia | F11 ou Alt+Enter | (sem botão) | `tela_cheia` |

O golpe e as magias saem na direção em que o cavaleiro está virado, não na direção do cursor. O mouse só fornece os botões.

## 8. O que mudou em relação ao Atari ("algo a mais")

| No Atari | No Godot |
|---|---|
| Grade 4×4 de salas com um chefe em cada | 3 caminhos temáticos (ruínas, caverna, castelo) com inimigos comuns, 2 minichefes e um chefe final |
| Chefe final: a Amálgama | Kalameet, dragão em 3 fases, com cauda que pode ser atingida e cabeças que renascem até serem cauterizadas |
| Melhorias de vida, dano e estamina | 3 magias dracônicas com mana, e uma poção a mais por minichefe |
| Estamina em barra | estamina mostrada pela cor da armadura |
| Só golpe e rolagem | defesa e parry com atordoamento |
| 3 dificuldades | uma só, mais dura |
| Sem save | save nas fogueiras |
| Gráficos de blocos, 2 músicas | pixel art em camadas, luz dinâmica (fogueiras, tochas, facho do olho), hit-stop, 69 efeitos sonoros, música ambiente |

**Impossível no Atari:**
- a luz dinâmica do facho, com reflexo em espelhos;
- o chefe gigante com partes independentes;
- a troca de cor da armadura por shader;
- o save em arquivo;
- dezenas de sons simultâneos.

## 9. Arte e som

Os créditos completos estão em `entrega_arte/*/CREDITOS.txt`, `entrega_arte/*/LEIA-ME.md` e `entrega_som/CREDITOS.txt`.

**Pacotes de terceiros:**

| Pacote | Uso |
|---|---|
| larchrow | tiles e monstros 16×16 |
| Beast | caverna, CC-BY 3.0 |
| monopixelart | morcego |
| Kyrise | ícones, CC BY 4.0 |
| bonvicio | fogueira |
| MorbidEmber | tesouro, MIT |
| khurdbeen e indietoolsmith | interface, CC0 |
| Quintino Pixels | ícones das magias, CC BY 4.0 |

**Gerados com IA:**
- os sprites do cavaleiro;
- os monstros da caverna;
- o Escamado;
- os efeitos sonoros e a música;
- a adaptação da folha de Kalameet.

**Falta:** a origem da folha de sprites de Kalameet.

## 10. Uso de IA

Cada etapa está registrada em `docs/registro-ia.md`: a data, o que a IA fez e o que o grupo decidiu ou corrigiu. Em resumo:

- **A IA (Claude Code) fez:**
  - o código do jogo;
  - os sons e a música;
  - parte da arte (por script);
  - este rascunho de GDD.
- **O grupo fez:**
  - as decisões de jogo;
  - a escolha dos pacotes de arte;
  - os pedidos e as referências;
  - os testes no Godot.

## 11. Limitações conhecidas

- O balanceamento do castelo e de Kalameet ainda não foi testado jogando.
- Não há música própria para cada chefe, só a música ambiente.
- O modo de teste (`utilities/modo_teste.json`) está desligado. Com `true`, todo inimigo morre com um golpe.

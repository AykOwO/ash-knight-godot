# Tarefas do grupo (Ash Knight)

Nada formal. Quem terminar um item risca (~~assim~~) e avisa no grupo. Dúvida? Pergunta, melhor do que perder tempo.

## Quem faz o quê (resumo)

| Pessoa | Responsável por |
|---|---|
| **Ayko** | Programar o jogo, **cavaleiro** (arte) e **dragão** (arte) |
| **Pedro** | **Ruínas** (cenário, props, inimigos, minichefe, itens) + **interface** + fogueira |
| **Rafael** | **Caverna** (cenário, props, inimigos, minichefe, itens) + **efeitos sonoros** |

## Ataques: pensem nisso ao escolher os personagens

Vale para **todo inimigo e minichefe** que vocês escolherem. Antes de decidir por um sprite, olhem: **que ataques esse personagem consegue fazer?** Prefiram os pacotes com **o maior número possível de quadros de ataque** (golpe, avanço, salto, tiro, preparação do golpe, recuo etc.). Quanto mais ataques diferentes tiver o sprite, mais variado fica o combate, e sem os quadros a gente não consegue animar.

Para cada **minichefe**, além de achar o sprite, escrevam um **rascunho de ataques** (3 a 5 ataques, 2 ou 3 linhas cada) no arquivo `ATAQUES.md` da pasta dele: **o que ele faz, como avisa antes de atacar** (o jogo é de ataque telegrafado: o chefe fica laranja antes de bater) **e como o jogador desvia ou faz parry**. Não precisa ser perfeito, eu ajusto na programação.

## Regras para qualquer arte que vocês baixarem

- **Formato:** PNG com **fundo transparente**. Não redimensionem, não suavizem, não "melhorem" a imagem: mandem o arquivo original.
- **Animação:** vale tanto folha de sprites (uma imagem com todos os quadros) quanto quadros soltos numerados (`andar_1.png`, `andar_2.png`...). Só **não** mandem GIF.
- **Estilo:** pixel art, tom **sombrio/dark fantasy**. Vale muito mais um pacote só e coerente do que 10 pacotes de estilos diferentes. Se achar um pacote bom, veja se o mesmo autor tem outros do mesmo estilo.
- **Tamanho:** o jogo roda em 480×270. Precisamos de **blocos (tiles) de 16×16** e personagens com uns **32 a 48 px de altura**. Fora disso, mande mesmo assim e avise o tamanho.
- **Licença:** só serve se for **CC0, CC-BY ou "grátis para uso em jogos"**. Evitem "uso não comercial" confuso ou "proibido redistribuir". CC-BY exige dar crédito, então anotem.
- **Créditos (obrigatório):** em cada pasta, um arquivo `CREDITOS.txt` com: nome do pacote, autor, link da página e licença. Isso vai direto para o GDD.

### Sites sugeridos

| Site | Para quê |
|---|---|
| [itch.io, Game Assets](https://itch.io/game-assets/free) | O melhor. Filtre por "free" e procure *dark fantasy*, *ruins*, *cave*, *boss*. Também tem pacotes de som. |
| [OpenGameArt.org](https://opengameart.org) | Arte e som, com licenças bem claras (CC0, CC-BY). |
| [Kenney.nl](https://kenney.nl/assets) | Tudo CC0, estilo mais limpo e menos sombrio. Tem pacotes de áudio. |
| [CraftPix, seção free](https://craftpix.net/freebies/) | Pacotes grátis de boa qualidade. |
| [Godot Asset Store](https://store.godotengine.org/search/?query=%232dui) | Achado pelo Ayko: tem sprites e UI 2D. **Confiram o preço e a licença** de cada item antes de usar, porque pode haver pagos. |
| [Lospec](https://lospec.com) | Paletas de cores e editor de pixel art (para ajustar). |
| [Freesound.org](https://freesound.org) | Efeitos sonoros. Filtrem por licença **CC0** (ou CC-BY, anotando o autor). |

## Como entregar (pelo GitHub)

Tudo vai para o repositório: **arte** em `entrega_arte/`, **sons** em `entrega_som/`. Dois jeitos, escolham o mais fácil:

1. **Pelo site (sem instalar nada):** abra a pasta certa no repositório, clique em **Add file → Upload files**, arraste os arquivos e clique em **Commit changes**.
2. **Pelo GitHub Desktop:** clone o repositório, copie os arquivos para a pasta, escreva uma frase em *Summary* e clique em **Commit** e depois **Push origin**.

Regras para não bagunçar: **só mexam na pasta de vocês**, e antes de começar, façam *pull* (no Desktop) para pegar o que os outros mandaram.

## Como organizar

```text
entrega_arte/
├── ruinas/    (Pedro)   cenario/  inimigos/  itens/  minichefe/  + CREDITOS.txt
├── caverna/   (Rafael)  cenario/  inimigos/  itens/  minichefe/  + CREDITOS.txt
└── comum/               cavaleiro/ (Ayko)  dragao/ (Ayko)  fogueira/ (Pedro)  interface/ (Pedro)
entrega_som/ (Rafael)    magias/  combate/  chefes_e_inimigos/  mundo_e_interface/  + CREDITOS.txt
```

Se um pacote vier em ZIP, **descompacte** na pasta certa. Se vier misturado (cenário + inimigos), pode deixar junto e avisar qual é qual.

---

## Pedro: RUÍNAS + INTERFACE

### Ruínas
- [x] ~~**Cenário:** tileset de chão e parede de ruínas (pedra velha, colunas quebradas, musgo), fundo/parallax, portas.~~
- [x] ~~**Coisas de cenário (props):** estátuas, colunas, tochas, vasos, caixas, grades, entulho.~~
- [x] ~~**Inimigos comuns:** de 3 a 4 tipos. Idealmente com quadros de **parado, andar, atacar, levar dano e morrer**. Quanto mais fracos que a caverna, melhor, porque a ruína é o primeiro caminho.~~
- [x] ~~**Minichefe das ruínas:** 2 ou 3 candidatos, **maiores** que os inimigos comuns (uns 64 a 96 px). É o primeiro chefe, então que seja um pouco menos assustador. **Com os quadros de ataque e o rascunho de ataques em `ATAQUES.md`** (ver a seção "Ataques").~~
- [x] ~~**Itens:** a **chave** que o minichefe larga (versão das ruínas), um **baú** ou algo que brilhe no chão, e uma **poção de cura**.~~
- [x] ~~**Fogueira** (comum ao jogo todo, em `comum/fogueira/`): uma que tenha chama animada.~~

### Interface (em `comum/interface/`)
- [x] ~~**Molduras e fundos** dos menus (título, pausa), no clima dark fantasy.~~
- [x] ~~**Barras:** vida, estamina e mana do cavaleiro; **barra de vida do chefe** (comprida, fica embaixo da tela).~~
- [x] ~~**Ícones:** poção de cura (e quantas restam), as 3 magias (garra, mandíbula, sopro de fogo) e a chave.~~
- [x] ~~**Fonte** de texto que combine (pixel ou medieval). Verifiquem a licença da fonte também.~~

---

## Rafael: CAVERNA + EFEITOS SONOROS

### Caverna
- [ ] **Cenário:** tileset de chão e parede de caverna (rocha, estalactites, cristais, lava ou água), fundo/parallax, entradas.
- [ ] **Coisas de cenário (props):** cogumelos, cristais, ossos, poças, pedras soltas, teias.
- [ ] **Inimigos comuns:** de 3 a 4 tipos, com os mesmos quadros pedidos ao Pedro. Aqui devem ser **visivelmente mais fortes** (maiores, mais agressivos). O jogador precisa sentir que a caverna é a segunda rota.
- [ ] **Minichefe da caverna:** 2 ou 3 candidatos, **maiores** que os inimigos comuns (uns 64 a 96 px). É o segundo chefe, então pode ser mais ameaçador. **Com os quadros de ataque e o rascunho de ataques em `ATAQUES.md`** (ver a seção "Ataques").
- [ ] **Itens:** a **chave** da caverna e uma **poção de mana** (se achar bonita; no jogo a mana regenera sozinha, então é opcional).

### Efeitos sonoros (em `entrega_som/`)

**Formato:** **WAV** ou **OGG**, curtos (a maioria entre 0,2 e 2 segundos), sem música junto, **sem silêncio no começo** (o som tem que começar logo, para casar com a ação). Nome em minúsculas com sublinhado, ex.: `magia_mandibula_morde.wav`. Se precisar juntar ou cortar sons, o **Audacity** (grátis) resolve. Se o som ficar muito baixo ou muito alto, pode normalizar no Audacity.

**O jogo do Atari já tem 12 efeitos** em `kit_godot/som/efeitos/` (golpe, dano, morte, item, rolagem etc.). São de 8 bits. Ouçam antes, para decidir o que refazer mais "rico" e o que dá para manter como homenagem.

**Magias (os mais importantes, detalhar bem):**
- [ ] **Garra (invocar):** primeiro um **rumor grave de energia** subindo (uns 0,3 s), depois o **golpe da garra gigante**: um rasgo pesado, como couro ou tecido grosso sendo rasgado + impacto grave no chão. Se achar um som de "claw swipe" com peso, serve.
- [ ] **Mandíbula (invocar):** em duas partes. **(1)** a boca gigante abrindo: **rangido grave e úmido**, de couro esticando ou osso estalando, uns 0,5 s. **(2)** o "**nheque**": **estalo seco e forte** de mordida, com um craque de osso no fim. Dá para montar juntando 2 sons no Audacity.
- [ ] **Sopro de fogo:** **inspirar** (sopro de ar sugando, curto) seguido de um **jato de fogo contínuo**, que possa repetir sem "pular" (um trecho de 1 a 2 s que dê para repetir). Pode ser fogo de maçarico ou lança-chamas.
- [ ] **Magia sem mana:** um **clique seco e abafado**, bem diferente dos outros, para o jogador entender que não funcionou.
- [ ] **Trocar de magia:** um **tique mágico curto** (um brilho ou "ting" bem rápido).

**Combate do cavaleiro:**
- [ ] **Golpe de espada** no ar (vento cortando), e **acertar o inimigo** (corte em carne ou metal).
- [ ] **Defender** (clang **abafado**, escudo ou lâmina batendo) e **parry** (clang **agudo e brilhante**, bem mais satisfatório). Eles precisam soar **bem diferentes**, porque o jogador tem que reconhecer o parry sem olhar.
- [ ] **Rolagem** (armadura e roupa rolando no chão).
- [ ] **Levar dano** (grunhido ou impacto) e **morrer**.
- [ ] **Beber poção** (golinhos de líquido) e **poção acabou** (clique vazio).
- [ ] **Passos** de armadura em pedra (para ruínas e castelo) e em rocha/cascalho (caverna). Opcional.

**Chefes, Dragão e inimigos:**
- [ ] **Aviso de ataque** do chefe (um som curto de alerta, que combine com a cor laranja de aviso do jogo).
- [ ] **Minichefe derrotado** (algo pesado e dramático).
- [ ] **Dragão:** **rugido grande** (início da luta), **garra batendo no chão**, **cauda batendo**, **cabeça cortada** (corte pesado + jorro), **cabeça nascendo de novo** (som úmido de carne crescendo) e **cauterizar** (chiado de fogo queimando carne).
- [ ] **Inimigos comuns:** um som de **ataque**, **dano** e **morte** por tipo (podem ser genéricos para todos, se ficar muito trabalho).

**Mundo e interface:**
- [ ] **Pegar item/chave**, **abrir porta ou trocar de sala**, **acender a fogueira / descansar nela** (estalo de fogo + um tom calmo).
- [ ] **Menu:** mover entre opções e confirmar (cliques discretos).

---

## Ayko: PROGRAMAÇÃO + CAVALEIRO + DRAGÃO

- [ ] **Programar o jogo** (movimento, combate, chefes, mundo, HUD, save).
- [ ] **Cavaleiro:** arte com **parado, andar, atacar, defender, rolar**, mais a **armadura com as 4 marcas de garra** do dragão (em `comum/cavaleiro/`).
- [ ] **Música:** refazer as 2 do Atari com mais batidas e preparar as variações (1 ambiente, 2 de minichefe, 1 do chefe final, em camadas). As trilhas estilo Dark Souls que o Ayko encontrar entram aqui, com origem e licença anotadas.
- [ ] **Dragão vermelho:** arte **em partes** (cabeça, garras, cauda) para as 3 fases, incluindo a cabeça cortada, as duas cabeças novas e a cicatrização (em `comum/dragao/`). Também efeitos visuais de fogo, mordida e garra para as magias.

---

## Ainda sem dono

- Escrever o **GDD** a partir do que está em `docs/decisoes.md`.
- Manter o **registro de uso de IA** (`docs/registro-ia.md`): o que a IA fez e o que cada um fez. **Não atribuam à pessoa o que a IA fez.**
- **Testar o jogo** conforme as versões saírem e anotar o que está muito fácil ou difícil.
- Preparar a **apresentação**.

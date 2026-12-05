# Tarefas do grupo (Ash Knight)

Nada formal. Quem terminar um item risca (~~assim~~) e avisa no grupo. Dúvida? Pergunta, melhor do que perder tempo.

## Regras para qualquer arte que vocês baixarem

- **Formato:** PNG com **fundo transparente**. Não redimensionem, não suavizem, não "melhorem" a imagem: mandem o arquivo original.
- **Animação:** vale tanto folha de sprites (uma imagem com todos os quadros) quanto quadros soltos numerados (`andar_1.png`, `andar_2.png`...). Só **não** mandem GIF.
- **Estilo:** pixel art, tom **sombrio/dark fantasy**. Vale muito mais um pacote só e coerente do que 10 pacotes de estilos diferentes. Se achar um pacote bom, veja se o mesmo autor tem outros do mesmo estilo.
- **Tamanho:** o jogo roda em 480×270. Precisamos de **blocos (tiles) de 16×16** e personagens com uns **32 a 48 px de altura**. Fora disso, mande mesmo assim e avise o tamanho.
- **Licença:** só serve se for **CC0, CC-BY ou "grátis para uso em jogos"**. Evitem "uso não comercial" confuso ou "proibido redistribuir". CC-BY exige dar crédito, então anotem.
- **Créditos (obrigatório):** em cada pasta, um arquivo `CREDITOS.txt` com: nome do pacote, autor, link da página e licença. Isso vai direto para o GDD.
- **Onde procurar:** itch.io (Game Assets, filtro "free"), OpenGameArt.org, Kenney.nl, CraftPix (seção grátis). Palavras úteis (em inglês): *dark fantasy tileset, ruins, dungeon, cave, skeleton, knight, boss, 16x16, pixel art*.

### Sites sugeridos (resumo)

| Site | Para quê |
|---|---|
| [itch.io, Game Assets](https://itch.io/game-assets/free) | O melhor. Filtre por "free" e procure *dark fantasy*, *ruins*, *cave*, *boss*. |
| [OpenGameArt.org](https://opengameart.org) | Licenças bem claras (CC0, CC-BY). |
| [Kenney.nl](https://kenney.nl/assets) | Tudo CC0, estilo mais limpo e menos sombrio. |
| [CraftPix, seção free](https://craftpix.net/freebies/) | Pacotes grátis de boa qualidade. |
| [Godot Asset Store](https://store.godotengine.org/search/?query=%232dui) | Achado pelo Ayko: tem sprites e UI 2D. **Confiram o preço e a licença** de cada item antes de usar, porque pode haver pagos. |
| [Lospec](https://lospec.com) | Paletas de cores e editor de pixel art (para ajustar). |

## Como entregar (pelo GitHub)

Tudo vai para o repositório, na pasta `entrega_arte/`. Dois jeitos, escolham o mais fácil:

1. **Pelo site (sem instalar nada):** abra a pasta certa no repositório, clique em **Add file → Upload files**, arraste os arquivos e clique em **Commit changes**.
2. **Pelo GitHub Desktop:** clone o repositório, copie os arquivos para a pasta, escreva uma frase em *Summary* e clique em **Commit** e depois **Push origin**.

Regras para não bagunçar: **só mexam na pasta de vocês** (`ruinas/` ou `caverna/`), e antes de começar, façam *pull* (no Desktop) para pegar o que os outros mandaram.

## Como organizar

Tudo em `entrega_arte/` (dentro da pasta do projeto), cada um na sua subpasta:

```
entrega_arte/
├── ruinas/    (Pedro)   cenario/  inimigos/  itens/  minichefe/  + CREDITOS.txt
├── caverna/   (Rafael)  cenario/  inimigos/  itens/  minichefe/  + CREDITOS.txt
└── comum/               cavaleiro/  fogueira/  interface/
```

Se um pacote vier em ZIP, **descompacte** na pasta certa. Se vier misturado (cenário + inimigos), pode deixar junto e avisar qual é qual.

## Pedro: RUÍNAS

- [ ] **Cenário:** tileset de chão e parede de ruínas (pedra velha, colunas quebradas, musgo), fundo/parallax, portas.
- [ ] **Coisas de cenário (props):** estátuas, colunas, tochas, vasos, caixas, grades, entulho.
- [ ] **Inimigos comuns:** de 3 a 4 tipos. Idealmente com quadros de **parado, andar, atacar, levar dano e morrer**. Quanto mais fracos que a caverna, melhor, porque a ruína é o primeiro caminho.
- [ ] **Minichefe das ruínas:** 2 ou 3 candidatos, **maiores** que os inimigos comuns (uns 64 a 96 px). É o primeiro chefe, então que seja um pouco menos assustador.
- [ ] **Itens:** a **chave** que o minichefe larga (versão das ruínas), um **baú** ou algo que brilhe no chão, e uma **poção de cura**.
- [ ] **Fogueira** (comum ao jogo todo): uma que tenha chama animada.

## Rafael: CAVERNA

- [ ] **Cenário:** tileset de chão e parede de caverna (rocha, estalactites, cristais, lava ou água), fundo/parallax, entradas.
- [ ] **Coisas de cenário (props):** cogumelos, cristais, ossos, poças, pedras soltas, teias.
- [ ] **Inimigos comuns:** de 3 a 4 tipos, com os mesmos quadros pedidos ao Pedro. Aqui devem ser **visivelmente mais fortes** (maiores, mais agressivos). O jogador precisa sentir que a caverna é a segunda rota.
- [ ] **Minichefe da caverna:** 2 ou 3 candidatos, **maiores** que os inimigos comuns (uns 64 a 96 px). É o segundo chefe, então pode ser mais ameaçador.
- [ ] **Itens:** a **chave** da caverna e uma **poção de mana** (se achar bonita; no jogo a mana regenera sozinha, então é opcional).
- [ ] **Cavaleiro (em `comum/cavaleiro/`):** pacotes de cavaleiro de armadura com **parado, andar, atacar, defender e rolar**. A armadura com as 4 marcas de garra a gente edita depois, então escolham pelo desenho base.

## Bônus (quem terminar primeiro)

- [ ] **Dragão vermelho:** procurar arte de dragão, de preferência em **partes** (cabeça, garra, cauda), ou de corpo inteiro grande que a gente consiga cortar. Também efeitos de fogo, mordida e garra para as magias.
- [ ] **Interface (`comum/interface/`):** molduras, ícones de poção e de magia, barra de vida do chefe.
- [ ] **Efeitos sonoros:** passos, espada, defesa/parry, magia. Mesmas regras de licença.

## Ainda sem dono

- Escrever o **GDD** a partir do que está em `docs/decisoes.md`.
- Manter o **registro de uso de IA** (`docs/registro-ia.md`): o que a IA fez e o que cada um fez. **Não atribuam à pessoa o que a IA fez.**
- Pensar nos **ataques dos 2 minichefes** (como eles lutam, o que avisam antes de atacar).
- **Música:** reunir as trilhas estilo Dark Souls (origem e licença anotadas).
- **Testar o jogo** conforme as versões saírem e anotar o que está muito fácil ou difícil.
- Preparar a **apresentação**.

# Lista de sons (69 arquivos WAV, 44,1 kHz, mono)

Gerados pela IA (ver `CREDITOS.txt`). Os nomes dizem quando usar. **Ainda não estão ligados no jogo** (só os arquivos).

## magias/
| Arquivo | Quando |
|---|---|
| `magia_garra_invocar` | usar a Garra (rumor subindo, rasgo, impacto no chão) |
| `magia_mandibula` | usar a Mandíbula (as duas partes juntas) |
| `magia_mandibula_abre`, `magia_mandibula_morde` | as duas partes separadas (abre; depois o estalo da mordida) |
| `magia_fogo_inspira` | começo do Sopro de Fogo |
| `magia_fogo_jato` | Sopro de Fogo contínuo. **Já marcado para repetir (loop)** no import |
| `magia_sem_mana` | tentar usar magia sem mana |
| `magia_trocar` | trocar de magia |

## combate/
`espada_golpe_ar`, `espada_acerta_carne`, `espada_acerta_metal`, `defender` (abafado), `parry` (agudo e brilhante), `rolagem`,
`dano_jogador`, `morte_jogador`, `pocao_beber`, `pocao_vazia`.
Os arquivos `passo_pedra_1..3` e `passo_cascalho_1..3` existem, mas **não são usados**: o som de passos foi removido do jogo a pedido do Rafael (incomodava).

## chefes_e_inimigos/
| Grupo | Arquivos |
|---|---|
| Geral | `aviso_ataque` (o aviso laranja), `minichefe_derrotado` |
| Dragão | `dragao_rugido`, `dragao_garra_chao`, `dragao_cauda`, `dragao_cabeca_cortada`, `dragao_cabeca_nasce`, `dragao_cauterizar`, `dragao_cuspe`, `dragao_cuspe_aviso`, `dragao_fogo_olho` |
| Inimigos genéricos | `inimigo_ataque`, `inimigo_dano`, `inimigo_morte` |
| Goblin | `goblin_golpe`, `goblin_avanco`, `goblin_recuo`, `goblin_dano`, `goblin_morte` |
| Aranha | `aranha_mordida` (golpe), `aranha_salto`, `aranha_tiro` (cuspe de veneno), `aranha_dano`, `aranha_morte` |
| Centopeia | `centopeia_mordida` (golpe), `centopeia_avanco`, `centopeia_recuo`, `centopeia_dano`, `centopeia_morte` |
| Sineiro (castelo) | `sino_alarme` (três badaladas: o olho do Dragão te acha) |
| **Minichefe das ruínas (Morcego Ancião)** | `morcego_corte` (corte e corte rápido), `morcego_mordida` (mordida e mordida final), `morcego_rajada` (rajada de vento), `morcego_dano` |
| **Minichefe da caverna (Guardião)** | `guardiao_raio_carga` (aviso do raio, 0,85 s), `guardiao_raio_disparo` (sai a bola de fogo), `guardiao_teia`, `guardiao_investida`, `guardiao_pancada_carga` (aviso, 1 s), `guardiao_pancada` (o impacto), `guardiao_recuo`, `guardiao_dano` |

Os sons de "carga" (raio e pancada) são para tocar durante o aviso laranja do ataque; os sons de "disparo" e "pancada" tocam quando o ataque começa de fato.

## mundo_e_interface/
`item_pegar`, `chave_pegar`, `porta_trocar_sala`, `fogueira_acender`, `fogueira_descansar`, `menu_mover`, `menu_confirmar`.

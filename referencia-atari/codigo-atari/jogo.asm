;==============================================================================
; ASH KNIGHT - souls-like para Atari 2600 (chefe final: Amalgama)
; M9: chave Reset; M8: 6 ataques novos + furia, boss final Amalgama; M7: vitoria, 3 dificuldades, fogueira de uso unico
; M1: kernel de video + movimento + colisao com parede
; M2: mundo 4x4 (16 salas), troca de sala pelas bordas, paleta por regiao
; M3: combate basico (golpe, rolagem, stamina) + inimigo de teste
; M6c: balanceamento (HP dos bosses, som mais baixo), 3 modos novos (salto, varredura, combo), ciclos de 8 ataques
; M6b: fogueira desenhada na sala; bosses com mecanicas novas (blink, guarda, puxao, bumerangue, onda)
; M6: efeitos sonoros (banco 2): 2 canais, 12 efeitos por tabela
; M5: drop de itens (dano, vida, estamina), bosses derrotados persistentes, fogueiras como checkpoint
; M4d: bosses com padroes (golpe, investida, tiro, cone de 3), HUD em espada + mini-mapa
; HUD: faixa propria de 16 linhas (banco 1), arte 40x15 assimetrica gerada por tools/make_hud.py
; M4b: tiro do inimigo (missile 1), HUD colorido, indicador de sala, empurrao sem teleporte
; M4a: HP e dano do jogador, barra de HP (faixa 0), tabela de inimigos por sala,
;      7 sprites distintos, IA (patrulha, perseguicao, investida) com telegrafia
;
; ROM de 16 KB com bankswitch F6 (4 bancos de 4 KB; acessar $FFF6, $FFF7, $FFF8 ou $FFF9
; liga o banco 0, 1, 2 ou 3):
;   BANCO 0: laco de frame, kernel de video, PosObject e as tabelas de sprite
;            (precisam estar visiveis enquanto o video e desenhado).
;   BANCO 1: logica (entrada, combate, IA, salas) e os dados de sala.
;   BANCO 2: HUD (gerado por tools/make_hud.py) e som.   BANCO 3: reserva.
; O banco 0 chama o banco 1 por "stubs" que ficam em $FFC0-$FFDB e sao
; IDENTICOS nos dois bancos (ao trocar de banco, a proxima instrucao e lida
; do outro banco, no mesmo endereco).
;
; KERNEL (192 linhas = 12 faixas x 16 linhas, desenroladas)
;   - Jogador (P0): 1 linha de resolucao, calculado a cada linha.
;   - Inimigo (P1) e espada (M0): "kernel de 2 linhas": o desenho muda so a
;     cada 2 scanlines (linhas pares escrevem GRP1/ENAM0, linhas impares
;     calculam o proximo valor). Cada linha do sprite do inimigo = 2 scanlines.
;   - PF0 e reescrito no MEIO de cada linha: esquerda e direita da tela podem
;     ter paredes diferentes (saidas laterais so de um lado nas bordas).
;   - Os dados da proxima faixa sao lidos nas linhas pares 8,10,12,14.
;   O byte de GRP0 da proxima linha e sempre calculado no fim da linha atual e
;   gravado logo apos o WSYNC, para o sprite nao perder pixels a esquerda.
;
; Colisoes (lidas no overscan): P0xPF (parede), M0xP1 (espada acerta inimigo).
;
; Controles: direcional move; botao sem direcional = golpe (custa stamina);
; botao + direcional = rolagem (custa stamina, invulneravel).
; Select = troca a dificuldade (Normal, Dificil, Extrema) e reinicia; Reset = reinicia.
;
; Layout da tela (pixels 0-159): parede lateral = 16 px; area livre 16-143.
;   Saida esq/dir: faixas 5 e 6 (linhas 80-111). Cima/baixo: centro px 64-95.
;==============================================================================

        processor 6502
        include "vcs.h"
        include "macro.h"

PH          = 13            ; altura do sprite do jogador (linhas) - so documentacao
N_BANDS     = 12            ; faixas de playfield por sala
START_ROOM  = 9             ; B3 (fogueira inicial): linha 2, coluna 1
PLAYER_X0   = 80
PLAYER_Y0   = 88
ATK_COST    = 48            ; custo de stamina do golpe        [ajustar]
ROLL_COST   = 64            ; custo de stamina da rolagem      [ajustar]
STA_BASE    = 144           ; estamina maxima inicial (3 golpes = StaUnits 3); cada item soma 48 (ate 240)
ATK_FRAMES  = 9             ; duracao do golpe: 3 frames de preparo + 5 de golpe + 1
REC_FRAMES  = 8             ; frames de recuperacao apos o golpe
ROLL_FRAMES = 8             ; duracao da rolagem
PLAYER_HP   = 6             ; HP inicial do jogador (M5 faz depender do nivel)

;------------------------------------------------------------------------------
; Macros do kernel
;------------------------------------------------------------------------------
        MAC SND                 ; SND canal,efeito: pede um efeito sonoro (o banco 2 toca no overscan)
        lda #{2}
        sta SndId+{1}
        lda #$FF
        sta SndT+{1}
        ENDM

        MAC GFX_P0              ; A = GRP0 da proxima linha (indice = linha - Y)
        inc I0
        ldy I0
        lda (P0Ptr),y           ; tabela da pose atual; fora das 13 linhas e zero
        ENDM

        MAC GFX_PAIR            ; calcula G1 (GRP1) e GM0 (ENAM0) da proxima linha par
        inc I2
        ldy I2
        lda (SwordPtr),y
        sta GM0
        inc I1
        ldy I1
        lda (EnPtr),y           ; pagina do sprite do inimigo (3 sprites por pagina)
        sta G1
        ENDM

        MAC EVEN_LINE           ; linha par: escreve GRP1/ENAM0
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0                 ; PF0 esquerdo (ciclo ~9)
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        GFX_P0
        ldx R0
        stx PF0                 ; PF0 direito (depois do meio da tela)
        ENDM

        MAC EVEN_LD             ; linha par que tambem le {1} = RoomBuf+{2} da proxima faixa
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldy RowIdx
        lda RoomBuf+{2},y
        sta {1}
        GFX_P0
        ldx R0
        stx PF0
        ENDM

        MAC ODD_LINE            ; linha impar: calcula G1/GM0 da proxima linha par
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        GFX_PAIR
        GFX_P0
        ldx R0
        stx PF0
        ENDM

        MAC GFX_M1              ; GM1 (ENAM1) do proximo "quad" de 4 linhas (projetil)
        inc I3
        ldy I3
        lda PjTab,y
        sta GM1
        ENDM

        MAC EVEN_C              ; linha par que tambem calcula o quad do projetil
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        GFX_M1
        GFX_P0
        ldx R0
        stx PF0
        ENDM

        MAC EVEN_LD_C           ; EVEN_LD + calculo do projetil
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldy RowIdx
        lda RoomBuf+{2},y
        sta {1}
        GFX_M1
        GFX_P0
        ldx R0
        stx PF0
        ENDM

        MAC EVEN_LD_M1C         ; EVEN_LD + ENAM1 + calculo do projetil
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldx GM1
        stx ENAM1
        ldy RowIdx
        lda RoomBuf+{2},y
        sta {1}
        ldx R0                  ; PF0 direito ANTES dos calculos: no fim da linha chegava tarde (risco na parede direita)
        stx PF0
        GFX_M1
        GFX_P0
        ENDM

        MAC EVEN_M1             ; linha par que tambem escreve ENAM1 (a cada 4 linhas)
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldx GM1
        stx ENAM1
        GFX_P0
        ldx R0
        stx PF0
        ENDM

        MAC EVEN_LD_M1          ; EVEN_LD + ENAM1
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldx GM1
        stx ENAM1
        ldy RowIdx
        lda RoomBuf+{2},y
        sta {1}
        GFX_P0
        ldx R0
        stx PF0
        ENDM

;------------------------------------------------------------------------------
; Enderecos dos stubs de troca de banco (mesmos nos dois bancos)
;------------------------------------------------------------------------------
CallInit        = $FFC0
CallLogicVB     = $FFC6
CallLogicOS     = $FFCC
ReturnBank0     = $FFD2
ResetEntry      = $FFD6
CallHud         = $FFDC
CallSnd         = $FFE2
CallWin         = $FFE8

        MAC STUBS
        lda $FFF7               ; CallInit     $FFC0: liga o banco 1 ...
        jmp InitB1              ;                      ... e salta (lido do banco 1)
        lda $FFF7               ; CallLogicVB  $FFC6
        jmp LogicVB
        lda $FFF7               ; CallLogicOS  $FFCC
        jmp LogicOS
        lda $FFF6               ; ReturnBank0  $FFD2: volta ao banco 0 ...
        rts                     ;                      ... e retorna ao chamador (lido do banco 0)
        lda $FFF6               ; ResetEntry   $FFD6: qualquer banco -> banco 0
        jmp Start
        lda $FFF8               ; CallHud      $FFDC: HUD do kernel (banco 2)
        jmp HudKernel
        lda $FFF8               ; CallSnd      $FFE2: atualiza o som (banco 2)
        jmp SoundUpdate
        lda $FFF9               ; CallWin      $FFE8: tela de vitoria (banco 3)
        jmp WinKernel
        ENDM

;------------------------------------------------------------------------------
; RAM ($80-$FF)
;------------------------------------------------------------------------------
        SEG.U Variables
        ORG $80

PlyX        ds 1            ; posicao do jogador (pixel 0-159)
PlyY        ds 1            ; linha do topo do sprite (0-191)
OldX        ds 1            ; posicao do frame anterior (p/ desfazer colisao)
OldY        ds 1
FrameCnt    ds 1
Room        ds 1            ; sala atual = linha*4 + coluna (0-15)
RoomPF      ds 1
HudPtr      ds 2            ; ponteiro do HUD (no VBLANK) e do molde de sala (no LoadRoom): nunca em uso juntos
EnPat       ds 1            ; posicao no ciclo de 8 ataques do boss (0-7, ver TypePat)
PjAge       ds 1            ; frames de vida do projetil (o cone se abre com o tempo)

; combate
Facing      ds 1            ; 0=direita 1=esquerda 2=cima 3=baixo
ActState    ds 1            ; 0=livre 1=golpe 2=recuperacao 3=rolagem
ActTimer    ds 1
Stamina     ds 1            ; 0-255
BtnPrev     ds 1            ; botao estava apertado no frame anterior ($80)
HitDone     ds 1            ; este golpe ja acertou
RollDX      ds 1            ; deslocamento por frame na rolagem (com sinal)
RollDY      ds 1
JoyBits     ds 1            ; copia de SWCHA
SwX         ds 1            ; posicao X da espada
SwordPtr    ds 2            ; ponteiro p/ tabela da espada (pagina alinhada)
P0Ptr       ds 2            ; ponteiro p/ tabela do sprite do jogador (pose atual)

; inimigo (provisorio; M4 traz tabela de atributos)
EnX         ds 1
EnY         ds 1            ; sempre par (kernel de 2 linhas)
EnHP        ds 1
EnFlash     ds 1            ; frames em branco apos levar golpe
EnType      ds 1            ; tipo (0 = nenhum, 1-8; ver TypeHP...)
EnBeh       ds 1            ; comportamento: 1 patrulha, 2 perseguicao, 4 investida, 8 tiro
EnState     ds 1            ; 0 move | 1 telegrafa | 2 ataca | 3 recupera (vulneravel)
EnTimer     ds 1            ; tempo do estado / espera entre ataques
EnVX        ds 1            ; velocidade do ataque (com sinal)
EnVY        ds 1
EnDir       ds 1            ; patrulha: 1 = direita, 0 = esquerda
EnPtr       ds 2            ; ponteiro usado pelo kernel
EnMode      ds 1            ; ataque em andamento: 0 golpe curto, 1 investida, 2 tiro
PjOn        ds 1            ; projetil ativo
PjX         ds 1
PjY         ds 1
PjDX        ds 1            ; velocidade do projetil (com sinal)
PjPos       ds 1            ; X passado ao PosObject (com compensacao)
PlyHP       ds 1
PlyMax      ds 1
InvTimer    ds 1            ; frames de invulnerabilidade apos levar dano
; progresso da sessao (Reset zera tudo)
Dead0       ds 1            ; bosses derrotados: bit = sala (0-7)
Dead1       ds 1            ;                    salas 8-15
Pend0       ds 1            ; itens largados e ainda nao pegos (mesmos bits)
Pend1       ds 1
PlyDmg      ds 1            ; dano por golpe (1 + itens de dano)
Check       ds 1            ; ultima fogueira (sala 9 ou 11)
Tmp         ds 1            ; temporario
StaUnits    ds 1            ; golpes de estamina (3 a 5): estamina maxima = StaTab[StaUnits]; tambem alimenta o HUD
Fire        ds 1            ; fogueiras ja usadas (bit 0 = sala 9, bit 1 = sala 11)
Diff        ds 1            ; dificuldade: 1 normal, 2 dificil (sem upgrades), 3 extrema (sem upgrades e 1 golpe mata)
SelHeld     ds 1            ; chave Select estava apertada (para detectar so a borda)
Win         ds 1            ; 1 = Amálgama derrotado (vitoria)
SndId       ds 2            ; efeito de cada canal de som (indices de FxC...)
SndT        ds 2            ; frames restantes do efeito ($FF = efeito novo, ainda nao iniciado)

; estado do kernel
RowIdx      ds 1            ; indice (bytes) da proxima faixa em RoomBuf
Bands       ds 1
L0          ds 1            ; PF0 esq/dir da faixa atual
R0          ds 1
NL0         ds 1            ; PF0 esq/dir e PF1/PF2 da proxima faixa
NR0         ds 1
NxtP1       ds 1
NxtP2       ds 1
I0          ds 1            ; indice na tabela do jogador (linha - Y)
I1          ds 1            ; indice na tabela do inimigo (par de linhas - Y/2)
I2          ds 1            ; indice na tabela da espada (par de linhas - Y/2)
G1          ds 1            ; GRP1 da proxima linha par
GM0         ds 1            ; ENAM0 da proxima linha par
GM1         ds 1            ; ENAM1 do proximo quad de 4 linhas
I3          ds 1            ; indice na tabela do projetil (quad de 4 linhas - Y/4)

RoomBuf     ds 44           ; sala atual: faixas 1 a 11 (a faixa 0 e o HUD) x (PF0esq, PF0dir, PF1, PF2)

;------------------------------------------------------------------------------
; BANCO 0 (arquivo $0000-$0FFF, visto em $F000-$FFFF)
;------------------------------------------------------------------------------
        SEG Bank0
        ORG $0000
        RORG $F000

Start:
        CLEAN_START
        jsr CallInit            ; banco 1: variaveis iniciais + primeira sala

;------------------------------------------------------------------------------
; Loop principal: 1 iteracao = 1 frame (262 linhas)
;------------------------------------------------------------------------------
Frame:
        inc FrameCnt
        VERTICAL_SYNC           ; 3 linhas

        ; ---- VBLANK (37 linhas) ----
        lda #43
        sta TIM64T

        jsr CallLogicVB         ; banco 1: entrada, estado, espada, cores, init do kernel

        lda PlyX
        ldx #0
        jsr PosObject           ; P0
        lda EnX
        ldx #1
        jsr PosObject           ; P1 (inimigo)
        lda SwX
        ldx #2
        jsr PosObject           ; M0 (espada)
        lda PjPos
        ldx #3
        jsr PosObject           ; M1 (projetil do inimigo)
        sta WSYNC
        sta HMOVE
        sta CXCLR               ; zera latches de colisao p/ este frame

WaitVblank:
        lda INTIM
        bne WaitVblank
        sta WSYNC
        sta VBLANK              ; A=0: liga o video
        lda Win
        beq .noWinScr
        jsr CallWin             ; banco 3: tela de vitoria no lugar do HUD e da sala
        jmp KernelEnd
.noWinScr:
        jsr CallHud             ; banco 1: HUD (linhas 1 a 16)

        ;--------------------------------------------------------------
        ; KERNEL VISIVEL: HUD (16 linhas, banco 1) + faixas 1 a 11 (16 linhas cada)
        ; Ao entrar em cada faixa, A = GRP0 da primeira linha.
        ;--------------------------------------------------------------
        lda #0
Band:
        ; linha 0 (par): usa os valores "N*" da faixa nova
        sta WSYNC
        sta GRP0
        ldx G1
        stx GRP1
        ldx NL0
        stx PF0
        ldx NxtP1
        stx PF1
        ldx NxtP2
        stx PF2
        ldx GM0
        stx ENAM0
        ldx GM1
        stx ENAM1
        GFX_P0
        ldx NR0
        stx PF0
        ; linha 1 (impar): ainda usa N*; depois copia para L0/R0
        sta WSYNC
        sta GRP0
        ldx NL0
        stx PF0
        GFX_PAIR
        GFX_P0
        ldx NR0
        stx PF0
        ldx NL0
        stx L0
        ldx NR0
        stx R0
        EVEN_C                  ; 2  (calcula o projetil da linha 4)
        ODD_LINE                ; 3
        EVEN_M1                 ; 4  (escreve ENAM1)
        ODD_LINE                ; 5
        EVEN_C                  ; 6  (calcula o projetil da linha 8)
        ODD_LINE                ; 7
        EVEN_LD_M1 NL0,0        ; 8  (escreve ENAM1)
        ODD_LINE                ; 9
        EVEN_LD_C NR0,1         ; 10 (calcula o projetil da linha 12)
        ODD_LINE                ; 11
        EVEN_LD_M1C NxtP1,2     ; 12 (escreve ENAM1 e calcula o projetil da linha 0 da proxima faixa)
        ODD_LINE                ; 13

        ; linha 14 (par): le PF2 da proxima faixa e avanca o indice
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        ldx G1
        stx GRP1
        ldx GM0
        stx ENAM0
        ldy RowIdx
        lda RoomBuf+3,y
        sta NxtP2
        tya
        clc
        adc #4
        sta RowIdx
        GFX_P0
        ldx R0
        stx PF0

        ; linha 15 (impar) + controle do laco
        sta WSYNC
        sta GRP0
        ldx L0
        stx PF0
        GFX_PAIR
        GFX_P0
        ldx R0
        stx PF0
        dec Bands
        beq KernelEnd           ; bne direto nao alcanca (kernel desenrolado)
        jmp Band
KernelEnd:
        ;--------------------------------------------------------------
        ; OVERSCAN (30 linhas)
        ;--------------------------------------------------------------
        sta WSYNC
        lda #2
        sta VBLANK
        lda #0
        sta GRP0
        sta GRP1
        sta ENAM0
        sta ENAM1
        sta PF0
        sta PF1
        sta PF2
        lda #35
        sta TIM64T

        jsr CallLogicOS         ; banco 1: colisoes, golpe, troca de sala
        jsr CallSnd             ; banco 2: atualiza o som

WaitOverscan:
        lda INTIM
        bne WaitOverscan
        jmp Frame

;------------------------------------------------------------------------------
; PosObject: A = X em pixels, X = objeto (0=P0, 1=P1, 2=M0, 3=M1, 4=BL)
; Posicao grossa por loop de divisao por 15 + ajuste fino por HMxx.
; So e linear a partir de X ~ 15 (por isso a parede lateral de 16 px).
; Depois e preciso: sta WSYNC / sta HMOVE.
;------------------------------------------------------------------------------
PosObject:
        sta WSYNC
        sec
.div15:
        sbc #15
        bcs .div15
        eor #7
        asl
        asl
        asl
        asl
        sta RESP0,x
        sta HMP0,x
        rts

        ORG $0300
        RORG $F300
EnD:                            ; 4a pagina de chefes (janela +0); o resto zerado
        ; CAVALEIRO NEGRO (16 linhas de arte, cada uma = 2 scanlines)
        .byte %10000001,%11000011         ; #......# | ##....##
        .byte %01000010,%01111110         ; .#....#. | .######.
        .byte %00100100,%00111100         ; ..#..#.. | ..####..
        .byte %10011001,%11111111         ; #..##..# | ########
        .byte %11011011,%11000011         ; ##.##.## | ##....##
        .byte %11100111,%11100111         ; ###..### | ###..###
        .byte %11111111,%11111111         ; ######## | ########
        .byte %10111101,%10011001         ; #.####.# | #..##..#
        ds 240,0


        ORG $0400
        RORG $F400
; ---- Sprites dos BOSSES: 8 linhas de 8 px, cada linha repetida em 2 pares = 32 scanlines de altura.
; NUSIZ1 (TypeSize) dobra ou quadruplica a largura: 16 ou 32 px. 3 sprites por pagina, nas
; janelas +0, +85 e +170: o kernel indexa a pagina por (par de linhas - Y/2 + janela) e as outras
; janelas ficam fora de alcance enquanto o boss estiver entre as linhas 40 e 120 (EnemyAI limita Y).
EnA:
        ; VERME (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00111100,%01111110         ; ..####.. | .######.
        .byte %01011010,%01111110         ; .#.##.#. | .######.
        .byte %01000010,%00100100         ; .#....#. | ..#..#..
        .byte %00111100,%00011100         ; ..####.. | ...###..
        .byte %00001110,%00000111         ; ....###. | .....###
        .byte %00001111,%00111110         ; ....#### | ..#####.
        .byte %01111000,%11110000         ; .####... | ####....
        .byte %11111110,%01111111         ; #######. | .#######
        ds 69,0
        ; LOBO (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00000000,%00000000         ; ........ | ........
        .byte %01010000,%01110000         ; .#.#.... | .###....
        .byte %11010000,%11110000         ; ##.#.... | ####....
        .byte %00111001,%00111101         ; ..###..# | ..####.#
        .byte %00111111,%00111110         ; ..###### | ..#####.
        .byte %00111110,%00100110         ; ..#####. | ..#..##.
        .byte %01100100,%01001100         ; .##..#.. | .#..##..
        .byte %01001000,%11011000         ; .#..#... | ##.##...
        ds 69,0
        ; SOLDADO (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00000001,%00110011         ; .......# | ..##..##
        .byte %01111001,%11111101         ; .####..# | ######.#
        .byte %00101001,%00110001         ; ..#.#..# | ..##...#
        .byte %01111001,%11111111         ; .####..# | ########
        .byte %10111101,%00111101         ; #.####.# | ..####.#
        .byte %00111101,%00100101         ; ..####.# | ..#..#.#
        .byte %00100101,%00100101         ; ..#..#.# | ..#..#.#
        .byte %00100101,%01100111         ; ..#..#.# | .##..###
        ds 70,0


        ORG $0500
        RORG $F500
EnB:
        ; ATIRADOR (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00010000,%00111010         ; ...#.... | ..###.#.
        .byte %01111101,%01000101         ; .#####.# | .#...#.#
        .byte %01101101,%00111001         ; .##.##.# | ..###..#
        .byte %01111101,%11111111         ; .#####.# | ########
        .byte %10111001,%00111001         ; #.###..# | ..###..#
        .byte %01111101,%01111101         ; .#####.# | .#####.#
        .byte %01111101,%00101010         ; .#####.# | ..#.#.#.
        .byte %00101000,%01101100         ; ..#.#... | .##.##..
        ds 69,0
        ; CAVALEIRO (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00011100,%00001110         ; ...###.. | ....###.
        .byte %00011110,%00111111         ; ...####. | ..######
        .byte %00100001,%00111111         ; ..#....# | ..######
        .byte %00011110,%11101111         ; ...####. | ###.####
        .byte %10111111,%10101101         ; #.###### | #.#.##.#
        .byte %11101101,%11101100         ; ###.##.# | ###.##..
        .byte %01001100,%00010010         ; .#..##.. | ...#..#.
        .byte %00010010,%00110011         ; ...#..#. | ..##..##
        ds 69,0
        ; GUARDIAO (16 linhas de arte, cada uma = 2 scanlines)
        .byte %00111100,%01111110         ; ..####.. | .######.
        .byte %11111111,%10011001         ; ######## | #..##..#
        .byte %10011001,%11100111         ; #..##..# | ###..###
        .byte %01111110,%01010100         ; .######. | .#.#.#..
        .byte %00011000,%11111111         ; ...##... | ########
        .byte %00011000,%01111110         ; ...##... | .######.
        .byte %00011000,%00111100         ; ...##... | ..####..
        .byte %01100110,%11100111         ; .##..##. | ###..###
        ds 70,0


        ORG $0600
        RORG $F600
PoseUp:                       ; GOLPE PARA CIMA: guarda e maos acima da cabeca (15 linhas)
        .byte %00111100         ; ..RRRR..  guarda (2 linhas acima da cabeca)
        .byte %01011010         ; .R.RR.R.  maos / empunhadura
        .byte %01011010         ; .R.RR.R.  chifres
        .byte %01111110         ; .RRRRRR.
        .byte %01011010         ; .R.RR.R.  olhos
        .byte %00111100         ; ..RRRR..
        .byte %00011000         ; ...RR...
        .byte %00110110         ; ..RR.RR.
        .byte %11011011         ; RR.RR.RR
        .byte %10101101         ; R.R.RR.R
        .byte %10110101         ; R.RR.R.R
        .byte %00111000         ; ..RRR...
        .byte %00100100         ; ..R..R..
        .byte %00100100         ; ..R..R..
        .byte %01100110         ; .RR..RR.
        ds 241,0

        ORG $0700
        RORG $F700
PoseDown:                       ; GOLPE PARA BAIXO: guarda na cintura, lamina desce entre as pernas
        .byte %01011010
        .byte %01111110
        .byte %01011010
        .byte %00111100
        .byte %00011000
        .byte %00110110
        .byte %11011011
        .byte %10101101
        .byte %10111101         ; R.RRRR.R  maos juntas segurando o cabo
        .byte %01111110         ; .RRRRRR.  guarda
        .byte %00100100
        .byte %00100100
        .byte %01100110
        ds 243,0

        ORG $0800
        RORG $F800
SwTabV:                         ; espada vertical: 6 pares de linhas
        .byte $02,$02,$02,$02,$02,$02
        ds 250,0

        ORG $0900
        RORG $F900
SwTabH:                         ; espada horizontal: 1 par de linhas (2 scanlines)
        .byte $02
        ds 255,0

        ORG $0A00
        RORG $FA00
PjTab:                          ; projetil de 4 px x 8 linhas (2 quads). 3 variantes: +0 simples, +85 cone fechado,
                                ; +170 cone aberto (o cone e 3 tiros no mesmo X, espacados na vertical)
        .byte $02               ; indice 0
        .byte $02               ; indice 1
        ds 80,0
        .byte $02               ; indice 82
        .byte $02               ; indice 83
        ds 1,0
        .byte $02               ; indice 85
        .byte $02               ; indice 86
        ds 1,0
        .byte $02               ; indice 88
        .byte $02               ; indice 89
        ds 74,0
        .byte $02               ; indice 164
        .byte $02               ; indice 165
        ds 4,0
        .byte $02               ; indice 170
        .byte $02               ; indice 171
        ds 4,0
        .byte $02               ; indice 176
        .byte $02               ; indice 177
        ds 78,0

        ORG $0B00
        RORG $FB00
SpriteTab:                      ; Cavaleiro das Cinzas: 13 linhas (1 = pixel aceso)
        .byte %01011010         ; .R.RR.R.  chifres
        .byte %01111110         ; .RRRRRR.
        .byte %01011010         ; .R.RR.R.  olhos (buracos)
        .byte %00111100         ; ..RRRR..
        .byte %00011000         ; ...RR...
        .byte %00110110         ; ..RR.RR.  detalhes cinza da armadura = buracos
        .byte %11011011         ; RR.RR.RR
        .byte %10101101         ; R.R.RR.R
        .byte %10110101         ; R.RR.R.R
        .byte %00111000         ; ..RRR...
        .byte %00100100         ; ..R..R..
        .byte %00100100         ; ..R..R..
        .byte %01100110         ; .RR..RR.
        ds 243,0


        ORG $0C00
        RORG $FC00
PoseWind:                       ; PREPARO (de perfil, olhando p/ direita): espada levantada
        .byte %01010010         ; .R.R..R.  chifres + ponta da lamina
        .byte %01111010         ; .RRRR.R.
        .byte %01101010         ; .RR.R.R.  olho (buraco)
        .byte %00111010         ; ..RRR.R.
        .byte %01110010         ; .RRR..R.
        .byte %11111111         ; RRRRRRRR  tronco + guarda
        .byte %11110010         ; RRRR..R.  mao / pomo
        .byte %01110000         ; .RRR....
        .byte %01110000
        .byte %01110000
        .byte %01010000         ; pernas
        .byte %01010000
        .byte %11011000         ; pes
        ds 243,0

        ORG $0D00
        RORG $FD00
PoseStrike:                     ; GOLPE (de perfil, olhando p/ direita): braco estendido
        .byte %01010000         ; .R.R....  chifres
        .byte %01111000         ; .RRRR...
        .byte %01101000         ; .RR.R...  olho (buraco)
        .byte %00111000         ; ..RRR...
        .byte %01110110         ; .RRR.RR.  guarda (cols 5-6, linhas 4 a 8)
        .byte %11110110         ; RRRR.RR.
        .byte %11111111         ; RRRRRRRR  mao + guarda + inicio da lamina (col 7)
        .byte %11110111         ; RRRR.RRR
        .byte %01110110         ; .RRR.RR.
        .byte %01110000
        .byte %01010000         ; pernas
        .byte %01010000
        .byte %11011000         ; pes
        ds 243,0

        ORG $0E00
        RORG $FE00
EnC:
        ; AMALGAMA (16 linhas de arte, cada uma = 2 scanlines)
        .byte %11000010,%10100111         ; ##....#. | #.#..###
        .byte %11100101,%01000111         ; ###..#.# | .#...###
        .byte %01101100,%00111101         ; .##.##.. | ..####.#
        .byte %10100111,%11000010         ; #.#..### | ##....#.
        .byte %11111111,%01101101         ; ######## | .##.##.#
        .byte %11100111,%10111100         ; ###..### | #.####..
        .byte %00110111,%01110010         ; ..##.### | .###..#.
        .byte %11010110,%10010001         ; ##.#.##. | #..#...#
        ds 69,0
        ; ITEM (janela +85): losango de 8 x 16 scanlines; a cor diz o tipo (TypeCol 9-11)
        .byte %00011000
        .byte %00111100
        .byte %01111110
        .byte %11111111
        .byte %11111111
        .byte %01111110
        .byte %00111100
        .byte %00011000
        ds 77,0
        ; CHAMA DA FOGUEIRA (janela +170): 16 px de largura (NUSIZ1 = 5) x 32 scanlines
        .byte %00010000,%00010000
        .byte %00011000,%00011000
        .byte %00111000,%00111000
        .byte %00111100,%00111100
        .byte %01111100,%01111100
        .byte %01111110,%01111110
        .byte %01111110,%01111110
        .byte %00111100,%00111100
        ds 70,0

        REND
        ORG $0FC0
        RORG $FFC0
        STUBS
        REND
        ORG $0FFA
        RORG $FFFA
        .word ResetEntry        ; NMI
        .word ResetEntry        ; RESET
        .word ResetEntry        ; IRQ
        REND

;------------------------------------------------------------------------------
; BANCO 1 (arquivo $1000-$1FFF, visto em $F000-$FFFF): logica e dados
;------------------------------------------------------------------------------
        SEG Bank1
        ORG $1000
        RORG $F000

; ---- variaveis iniciais e primeira sala (chamado uma vez pelo Start) ----
InitB1:
        lda Diff
        bne .ib_ok
        lda #1                  ; boot: comeca na dificuldade normal
        sta Diff
.ib_ok:
        jsr InitGame
        lda #2
        sta Win                 ; o cartucho abre na tela de titulo
        lda #$01                ; CTRLPF: playfield espelhado
        sta CTRLPF
        jmp ReturnBank0

; InitGame: (re)inicia a partida na dificuldade atual (boot, Select, vitoria)
InitGame:
        lda #0
        sta Dead0
        sta Dead1
        sta Pend0
        sta Pend1
        sta Fire
        sta Win
        sta SndT
        sta SndT+1
        sta InvTimer
        sta ActState
        sta PjOn
        lda #PLAYER_X0
        sta PlyX
        sta OldX
        lda #PLAYER_Y0
        sta PlyY
        sta OldY
        lda #START_ROOM
        sta Room
        lda #3
        sta StaUnits
        lda #STA_BASE
        sta Stamina
        lda #PLAYER_HP
        ldx Diff
        cpx #3
        bne .ig_hp
        lda #14                 ; extrema: barra de vida toda cheia (e qualquer dano zera)
.ig_hp:
        sta PlyHP
        sta PlyMax
        lda #1
        sta PlyDmg
        lda #START_ROOM
        sta Check
        lda #0
        sta SwordPtr            ; tabelas de sprite/espada ficam alinhadas em pagina
        sta P0Ptr
        sta EnPtr
        lda #>SwTabH
        sta SwordPtr+1
        jsr LoadRoom
        rts

;------------------------------------------------------------------------------
; HudKernel (gerado por tools/make_hud.py, ver include/hud_data.asm): desenha as linhas 1 a 16
; (faixa 0 = HUD) com playfield NAO espelhado e uma cor por linha. Chamado pelo Frame (banco 0)
; logo depois de ligar o video, via CallHud.
;------------------------------------------------------------------------------

; ---- logica do VBLANK (chamada pelo Frame) ----
LogicVB:
        lda InvTimer
        beq .noInv
        dec InvTimer
.noInv:
        lda SWCHB               ; chave Reset (bit 0 = 0 quando apertada): reinicia na mesma dificuldade
        lsr
        bcs .noReset
        jsr InitGame
        lda #2
        sta Win                 ; volta para a tela de abertura
.noReset:
        lda SWCHB               ; chave Select (bit 1 = 0 quando apertada): troca a dificuldade e reinicia
        and #2
        bne .selUp
        lda SelHeld
        bne .selDone
        lda #1
        sta SelHeld
        inc Diff
        lda Diff
        cmp #4
        bcc .selGo
        lda #1
        sta Diff
.selGo:
        jsr InitGame
        lda #2
        sta Win                 ; volta para a tela de abertura
        jmp .selDone
.selUp:
        lda #0
        sta SelHeld
.selDone:
        lda Win
        beq .playing
        lda INPT4               ; vitoria: so um NOVO aperto, depois da pausa, reinicia o jogo
        and #$80                ; (antes bastava o botao do ultimo golpe ainda estar apertado)
        eor #$80                ; $80 = apertado
        ldx BtnPrev
        sta BtnPrev
        cpx #0
        bne .winHold
        cmp #0
        beq .winHold
        ldy Win
        cpy #2
        beq .winGo              ; abertura: o botao comeca o jogo
        lda InvTimer            ; vitoria: pausa de 2 s antes de aceitar o botao
        bne .winHold
        jsr InitGame
        lda #2
        sta Win                 ; volta para a tela de abertura
        bne .winHold
.winGo:
        jsr InitGame            ; recarrega a sala (a abertura usa o buffer) e deixa Win = 0
.winHold:
        lda #0
        sta PjOn
        beq .afterAI
.playing:
        jsr ReadInput
        jsr EnemyAI
        jsr ProjUpdate
.afterAI:
        jsr SetupSword
        lda I2                  ; a janela da espada tambem e contada a partir do par de linhas 8
        clc
        adc #8
        sta I2


        ; cores
        ldx Room                ; cor de fundo direto da tabela (sem variavel)
        lda PalBG,x
        ldy Win
        beq .bgSet
        lda #0                  ; vitoria: fundo preto (o texto e desenhado pelo banco 3)
.bgSet:
        sta COLUBK
        ldx StaUnits            ; cor do jogador = estamina / maximo, em 4 degraus (nivel 0-3)
        lda StaTab,x
        lsr
        lsr
        sta Tmp                 ; 1/4 do maximo
        lda Stamina
        ldx #0
.stLv:
        cmp Tmp
        bcc .stDone
        sbc Tmp                 ; (carry ja esta ligado)
        inx
        cpx #3
        bne .stLv
.stDone:
        lda StamColor,x
        ldx ActState
        cpx #3
        bne .plyColor
        lda #$4A                ; rolagem: tom claro FIXO (nada de piscar: evita gatilho de fotossensibilidade)
.plyColor:
        tax                     ; X = cor normal do jogador
        lda InvTimer
        beq .storeP
        lda FrameCnt
        and #$10                ; invulneravel: alterna cor ~2 vezes por segundo (bem lento)
        beq .storeP
        ldx #$0E
.storeP:
        stx COLUP0
        ldy EnType
        lda TypeCol,y
        ldx EnFlash
        bne .enWhite
        ldx EnState
        cpx #1
        beq .enTele
        cpx #7
        beq .enTele
        cpx #6
        bne .enColor
        lda #$9E                ; azul claro: o boss esta em GUARDA (golpes nao causam dano)
        bne .enColor
.enTele:
        lda #$3E                ; laranja vivo: o inimigo esta telegrafando o ataque (ou puxando)
        bne .enColor
.enWhite:
        lda #$0E                ; branco: levou golpe
.enColor:
        sta COLUP1

        ; prepara o kernel: o laco comeca na faixa 1 (a faixa 0 e o HUD, desenhado no banco 1)
        lda RoomBuf
        sta NL0
        lda RoomBuf+1
        sta NR0
        lda RoomBuf+2
        sta NxtP1
        lda RoomBuf+3
        sta NxtP2
        lda #4
        sta RowIdx
        lda #0
        sta G1
        sta GM0
        lda #0                  ; a pose "para cima" tem 2 linhas extras acima da cabeca
        ldx P0Ptr+1
        cpx #>PoseUp
        bne .noUpP
        lda #2
.noUpP:
        sec
        sbc PlyY                ; I0 = P0Off - PlyY (a pose pode ter linhas acima da cabeca)
        clc
        adc #16                 ; o laco comeca na linha 16 (depois do HUD)
        sta I0
        lda EnHP
        beq .enDead
        lda EnState
        cmp #5                  ; estado 5 = invisivel (blink)
        bne .enAlive
.enDead:
        lda #>PoseUp            ; morto/invisivel: le um trecho sempre zerado (linhas 100 a 187)
        sta EnPtr+1             ; da pagina de uma pose (que so tem desenho nas primeiras linhas)
        lda #100
        bne .setI1
.enAlive:
        ldy EnType
        lda TypePage,y
        sta EnPtr+1
        lda EnY
        lsr
        eor #$FF
        clc
        adc #1                  ; -(EnY/2)
        clc
        adc TypeWin,y           ; + janela do sprite dentro da pagina
        clc
        adc #8                  ; o laco comeca no par de linhas 8
.setI1:
        sta I1
        lda #0
        sta GM1
        lda PjOn
        bne .pjOn
        lda #100                ; sem projetil: indice fora da janela
        sta I3
        lda #80
        sta PjPos
        bne .pjDone
.pjOn:
        ldx #0                  ; base da janela na pagina PjTab: 0 = tiro simples
        lda PjOn
        cmp #2
        bne .pjBase
        ldx #85                 ; cone fechado (3 tiros proximos)
        lda PjAge
        cmp #24
        bcc .pjBase
        ldx #170                ; cone aberto (3 tiros afastados)
.pjBase:
        lda PjY
        lsr
        lsr
        eor #$FF
        clc
        adc #5                  ; 4 - PjY/4
        stx I3
        clc
        adc I3                  ; + base da janela
        sta I3
        lda PjX
        clc
        adc #1                  ; o missil aparece 1 px a esquerda do valor dado
        sta PjPos
.pjDone:
        ldx EnType
        lda TypeSize,x          ; largura do boss (5 = 16 px, 7 = 32 px)
        ora #$20                ; + missil do inimigo com 4 px de largura
        sta NUSIZ1
        lda #0                  ; a chama da fogueira (tipo 12) alterna o espelhamento: tremula devagar
        cpx #12
        bne .noFlip
        lda FrameCnt
        and #$10
        lsr
.noFlip:
        sta REFP1
        lda #N_BANDS-1          ; faixas 1 a 11
        sta Bands
        jmp ReturnBank0

; ---- logica do OVERSCAN (chamada pelo Frame) ----
LogicOS:
        lda CXP0FB              ; bit 7 = P0 tocou playfield
        bpl NoWall
        lda OldX                ; bateu: volta p/ a posicao anterior
        sta PlyX
        lda OldY
        sta PlyY

        ; ---- espada acertou o inimigo? (CXM0P bit 7 = M0 x P1) ----
NoWall:
        lda ActState
        cmp #1
        bne HitNo
        lda HitDone
        bne HitNo
        lda CXM0P
        bpl HitNo
        lda EnState
        cmp #4                  ; item no chao nao leva golpe
        bne HitNotItem
HitNo:
        jmp NoHit               ; (salto longo)
HitNotItem:
        cmp #6
        bne HitGo
        lda #1                  ; boss em GUARDA: bloqueia e o jogador e empurrado para tras
        sta HitDone
        SND 1,11
        lda #4
        sta ActState
        sta ActTimer
        lda #0
        sta RollDY
        lda Facing
        beq GBl
        cmp #1
        beq GBr
        lda #0
        beq GBs
GBl:
        lda #$FE
        bne GBs
GBr:
        lda #2
GBs:
        sta RollDX
        jmp NoHit
HitGo:
        lda #1
        sta HitDone
        lda EnHP
        sec
        sbc PlyDmg              ; dano = 1 + itens de dano
        bcs HitOk
        lda #0
HitOk:
        sta EnHP
        bne HitAlive
        jsr BossDown            ; boss caiu: largam o item
        jmp NoHit
HitAlive:
        SND 0,2                 ; som: acertou o inimigo
        lda #8
        sta EnFlash
        lda Facing              ; pequeno recuo do inimigo na direcao do golpe
        beq RecoilR
        cmp #1
        beq RecoilL
        cmp #2
        beq RecoilU
        lda EnY                 ; baixo
        clc
        adc #8
        cmp #137
        bcc SetEnY
        lda #136
        bne SetEnY
RecoilU:
        lda EnY
        sec
        sbc #8
        cmp #32
        bcs SetEnY
        lda #32
SetEnY:
        sta EnY
        jmp NoHit
RecoilR:
        lda EnX
        clc
        adc #6
        ldx EnType
        cmp TypeLim,x
        bcc SetEnX
        lda TypeLim,x
        sbc #1
        bne SetEnX
RecoilL:
        lda EnX
        sec
        sbc #6
        cmp #24
        bcs SetEnX
        lda #24
SetEnX:
        sta EnX
NoHit:
        lda EnFlash
        beq NoFlash
        dec EnFlash
NoFlash:

        ; ---- inimigo atacando encostou no jogador? (CXPPMM bit 7 = P0 x P1) ----
        lda EnState
        cmp #2
        bne NoContact
        ldy EnMode
        lda ModeHurt,y          ; so alguns modos machucam por contato
        beq NoContact
        lda CXPPMM
        bpl NoContact
        jsr HurtPlayer
NoContact:
        ; ---- projetil acertou o jogador? (CXM1P bit 7 = M1 x P0) ----
        lda PjOn
        beq NoProj
        lda CXM1P
        bpl NoProj
        lda #0
        sta PjOn
        jsr HurtPlayer
NoProj:
        ; ---- item no chao: encostar pega ----
        lda EnState
        cmp #4
        bne NoPickup
        lda EnType
        cmp #12                 ; a chama da fogueira nao e item
        bcs NoPickup
        lda CXPPMM
        bpl NoPickup
        jsr PickupItem
NoPickup:

        ; ---- troca de sala (so ocorre se nao bateu em parede) ----
        lda PlyX
        cmp #16                 ; entrou na saida esquerda
        bcs ChkRight
        lda PlyY                ; so passa pela porta (faixas 5 e 6: linhas 80-111); fora dela e parede
        cmp #78
        bcc BlockL
        cmp #101
        bcs BlockL
        dec Room
        lda #145                ; entra encostado na porta direita da sala nova
        sta PlyX
        jmp RoomChanged
ChkRight:
        cmp #154                ; atravessou a porta direita (o sprite e desenhado em PlyX-9 ate PlyX-2)
        bcc ChkUp
        lda PlyY
        cmp #78
        bcc BlockR
        cmp #101
        bcs BlockR
        inc Room
        lda #25
        sta PlyX
        jmp RoomChanged
        jmp TrDone
BlockL:
        lda #25
        sta PlyX
        jmp TrDone
BlockR:
        lda #145
        sta PlyX
        jmp TrDone
ChkUp:
        lda PlyY
        cmp #24                 ; entrou na saida superior (parede de cima: linhas 16-31)
        bcs ChkDown
        lda Room
        sec
        sbc #4
        sta Room
        lda #150
        sta PlyY
        jmp RoomChanged
ChkDown:
        cmp #172                ; entrou na saida inferior
        bcc TrDone
        lda Room
        clc
        adc #4
        sta Room
        lda #40
        sta PlyY
RoomChanged:
        SND 0,12                ; som: troca de sala
        lda PlyX
        sta OldX
        lda PlyY
        sta OldY
        jsr LoadRoom
TrDone:
        jmp ReturnBank0

;------------------------------------------------------------------------------
; LoadRoom: monta RoomBuf, cores e inimigo para a sala "Room".
; Copia o molde da sala e abre as saidas conforme a posicao no mapa 4x4:
;   coluna > 0: saida esquerda | coluna < 3: saida direita
;   linha  > 0: saida em cima  | linha  < 3: saida embaixo
; Nas bordas do mundo a parede continua fechada.
;------------------------------------------------------------------------------
LoadRoom:
        ldx Room
        lda RoomMold,x
        tax
        lda MoldLo,x            ; copia so as faixas 1 a 11 (o molde tem a faixa 0 = HUD no inicio)
        clc
        adc #4
        sta HudPtr
        lda MoldHi,x
        adc #0
        sta HudPtr+1
        ldy #43
.copy:
        lda (HudPtr),y
        sta RoomBuf,y
        dey
        bpl .copy

        ldx Room
        lda PalPF,x
        sta RoomPF

        lda Room
        and #3
        beq .noLeft
        lda #0
        sta RoomBuf+16          ; faixa 5, PF0 esquerdo
        sta RoomBuf+20          ; faixa 6, PF0 esquerdo
.noLeft:
        lda Room
        and #3
        cmp #3
        beq .noRight
        lda #0
        sta RoomBuf+17          ; faixa 5, PF0 direito
        sta RoomBuf+21          ; faixa 6, PF0 direito
.noRight:
        lda Room
        cmp #4
        bcc .noTop
        lda RoomBuf+3           ; faixa 1 (parede de cima), PF2: abre o centro
        and #$0F
        sta RoomBuf+3
.noTop:
        lda Room
        cmp #12
        bcs .noBottom
        lda RoomBuf+43          ; faixa 11, PF2: abre o centro
        and #$0F
        sta RoomBuf+43
.noBottom:

        ; ---- chefe da sala (tabela RoomEnemy), respeitando chefes ja derrotados ----
        lda Room                ; (RoomBit inline: poupa 2 bytes de pilha, que esta quase no limite)
        lsr
        lsr
        lsr
        tay
        lda Room
        and #7
        tax
        lda BitTab,x
        sta Tmp
        ldx Room
        lda RoomEnemy,x
        sta EnType
        lda Dead0,y
        and Tmp
        beq .spawn              ; vivo: nasce normalmente
        lda #0                  ; derrotado: so sobra o item, se ainda nao foi pego
        sta EnType
        lda Pend0,y
        and Tmp
        beq .spawn
        lda RoomDrop,x
        clc
        adc #9
        sta EnType              ; item largado (tipos 9 a 11)
.spawn:
        ldx EnType
        lda TypeHP,x
        sta EnHP
        lda #88
        sta EnX
        lda #72
        sta EnY
        lda #0
        sta EnFlash
        sta EnState
        sta PjOn
        sta EnPat
        cpx #9
        bcc .notItem
        lda #4                  ; item: parado, esperando ser pego
        sta EnState
        lda #80
        sta EnY
        cpx #12
        bne .notItem
        lda #80                 ; chama: centrada sobre a base de pedra (px 72-87, linhas 112-143); sprites saem ~8 px a esquerda do X
        sta EnX
        lda #112
        sta EnY
.notItem:
        lda #60                 ; espera antes do primeiro ataque
        sta EnTimer
        lda #1
        sta EnDir
        ldx Room                ; fogueiras (salas 9 e 11): ponto de retorno; recupera HP e estamina
        cpx #9
        beq .fire
        cpx #11
        bne .noFire
.fire:
        stx Check               ; ponto de retorno (sempre)
        ldy Diff
        cpy #1
        beq .fireFull           ; NORMAL: cura tudo em toda visita
        lda #1                  ; DIFICIL/EXTREMA: cada fogueira so funciona uma vez no jogo
        cpx #9
        beq .fireBit
        lda #2
.fireBit:
        sta Tmp
        and Fire
        bne .noFire             ; essa fogueira ja foi usada
        lda PlyHP
        cmp PlyMax
        bcs .fireStam           ; vida cheia: nao gasta a fogueira
        lda Tmp
        ora Fire
        sta Fire
        cpy #3
        bne .fireFull           ; DIFICIL: cura toda a vida
        inc PlyHP               ; EXTREMA: so 1 ponto de vida
        bne .fireStam
.fireFull:
        lda PlyMax
        sta PlyHP
.fireStam:
        ldx StaUnits
        lda StaTab,x
        sta Stamina
.noFire:
        rts

;------------------------------------------------------------------------------
; EnemyAI: roda 1 vez por frame no VBLANK.
; Estados (EnState): 0 MOVE | 1 TELEGRAFA (cor laranja fixa) | 2 ATACA (avanca) |
;                    3 RECUPERA (parado e vulneravel)
; Comportamentos (EnBeh, podem combinar):
;   1 PATRULHA : anda de um lado para o outro; golpeia se o jogador chegar perto
;   2 PERSEGUE : vai atras do jogador (metade da velocidade dele)
;   4 INVESTIDA: de tempos em tempos telegrafa e avanca em linha reta
;   8 TIRO     : mantem distancia (o disparo do projetil entra no M4b)
; So o ataque (estado 2) machuca: encostar no inimigo parado nao causa dano.
; Y do inimigo fica entre 40 e 150 e X entre 24 e 128 (ver paginas de sprite).
;------------------------------------------------------------------------------
EnemyAI:
        lda EnHP
        beq .ai_ret
        ldx EnType              ; X = tipo (limites de X por largura: TypeLim)
        cpx #9
        bcs .ai_ret             ; itens (tipos 9 a 11) nao tem IA
        lda EnState
        bne .ai_nz
        jmp .ai_move            ; (salto longo)
.ai_nz:
        cmp #2
        bne .ai_n2
        jmp .ai_attack          ; (salto longo: a IA ficou grande)
.ai_n2:
        cmp #1
        beq .ai_tele
        cmp #5
        bcs .ai_specJ           ; estados 5, 6, 7 (blink, guarda, puxao)
        ; ---- 3: recuperacao ----
        dec EnTimer
        bne .ai_ret
        lda #0
        sta EnState
        lda TypeHP,x
        lsr
        cmp EnHP                ; fase 2: HP <= metade do maximo
        lda #60                 ; pausa ate poder atacar de novo
        bcc .ai_cool
        lda #30                 ; fase 2: pausa menor
.ai_cool:
        sta EnTimer
        jsr RageChk             ; furia (vida <= 1/4): pausa pela metade
        bcc .ai_ret
        lsr EnTimer
.ai_ret:
        rts
.ai_specJ:
        jmp .ai_special
.ai_tele:
        dec EnTimer
        bne .ai_ret
        ldy EnMode
        cpy #4
        beq .ai_toHide
        cpy #7
        beq .ai_toGuard
        cpy #8
        beq .ai_toPull
        cpy #17
        beq .ai_toHide          ; emboscada: some igual ao blink
        cpy #12
        bne .ai_noFeint
        ldx #1                  ; FINTA: nao ataca agora; telegrafa de novo e so entao investe
        jmp StartAttack
.ai_noFeint:
        lda #2
        sta EnState
        lda AtkTime,y
        sta EnTimer
        SND 1,8                 ; som: o ataque comecou
        cpy #13
        beq .ai_goFire          ; rajada: primeiro tiro agora
        cpy #9
        bcs .ai_ret             ; modos 9 a 17 (exceto 13): corpo a corpo
        cpy #2
        bcc .ai_ret             ; modos 0 e 1: corpo a corpo
.ai_goFire:
        jmp FireShot            ; modos de tiro (2, 3, 5, 6, 13): dispara
.ai_toHide:                     ; BLINK: some por 24 frames
        lda #5
        sta EnState
        lda #24
        sta EnTimer
        rts
.ai_toGuard:                    ; GUARDA: 40 frames com golpes bloqueados
        lda #6
        sta EnState
        lda #40
        sta EnTimer
        rts
.ai_toPull:                     ; PUXAO: 45 frames arrastando o jogador
        lda #7
        sta EnState
        lda #45
        sta EnTimer
        rts
.ai_r2:
        rts
.ai_special:
        cmp #6
        bcc .ai_hidden
        beq .ai_guard
        jmp .ai_pull
.ai_hidden:                     ; reaparece ao lado do jogador e ataca com um golpe curto
        dec EnTimer
        bne .ai_r2
        lda PlyX
        ldy EnMode
        cpy #17
        bne .ai_hC
        ldy Facing              ; emboscada: nas costas do jogador (olhando a direita = boss a esquerda)
        beq .ai_hL
        bne .ai_hR
.ai_hC:
        cmp #80
        bcs .ai_hL
.ai_hR:
        clc
        adc #26                 ; jogador na esquerda: reaparece a direita dele
        jmp .ai_hX
.ai_hL:
        sec
        sbc #26                 ; jogador na direita: reaparece a esquerda dele
.ai_hX:
        cmp #24
        bcs .ai_hA
        lda #24
.ai_hA:
        cmp TypeLim,x
        bcc .ai_hB
        lda TypeLim,x
        sbc #1
.ai_hB:
        sta EnX
        lda PlyY
        sec
        sbc #12
        bcs .ai_hY
        lda #0
.ai_hY:
        cmp #32
        bcs .ai_hY2
        lda #32
.ai_hY2:
        cmp #137
        bcc .ai_hY3
        lda #136
.ai_hY3:
        sta EnY
        SND 1,11
        ldx #0
        jmp StartAttack
.ai_guard:
        dec EnTimer
        bne .ai_r2
        ldx #1                  ; depois da guarda: contra-ataque em investida
        jmp StartAttack
.ai_pull:                       ; arrasta o jogador 1 px/frame para o boss
        lda PlyX
        sec
        sbc EnX
        bcs .ai_pR
        eor #$FF
        clc
        adc #1
        cmp #12
        bcc .ai_pV
        inc PlyX
        jmp .ai_pV
.ai_pR:
        cmp #20
        bcc .ai_pV
        dec PlyX
.ai_pV:
        lda FrameCnt
        and #1
        bne .ai_pT
        lda PlyY
        sec
        sbc EnY
        bcc .ai_pDn
        cmp #20
        bcc .ai_pT
        dec PlyY
        jmp .ai_pT
.ai_pDn:
        inc PlyY
.ai_pT:
        dec EnTimer
        bne .ai_r3
        ldx #0                  ; fim do puxao: golpe curto
        jmp StartAttack
.ai_r3:
        rts
.ai_attack:
        lda EnX
        clc
        adc EnVX
        cmp #24
        bcs .ai_ax1
        lda #24
.ai_ax1:
        cmp TypeLim,x
        bcc .ai_ax2
        lda TypeLim,x
        sbc #1
.ai_ax2:
        sta EnX
        lda EnY
        clc
        adc EnVY
        cmp #32
        bcs .ai_ay1
        lda #32
.ai_ay1:
        cmp #137
        bcc .ai_ay2
        lda #136
.ai_ay2:
        sta EnY
        ldy EnMode
        cpy #16
        bne .ai_nRt
        lda EnTimer             ; ida e volta: inverte o sentido na metade
        cmp #33
        bne .ai_nRt
        lda EnVX
        eor #$FF
        clc
        adc #1
        sta EnVX
.ai_nRt:
        cpy #13
        bne .ai_nBu
        lda EnTimer             ; rajada: tiros nos frames 20 e 10 do ataque
        cmp #20
        beq .ai_bu
        cmp #10
        bne .ai_nBu
.ai_bu:
        jsr FireShot
.ai_nBu:
        dec EnTimer
        bne .ai_r4
        lda #3
        sta EnState
        ldy EnMode
        lda RecTime,y
        sta EnTimer
        jsr RageChk             ; furia (vida <= 1/4): descansa metade do tempo
        bcc .ai_nR2
        lsr EnTimer
.ai_nR2:
        lda EnMode
        cmp #15
        bne .ai_r4
        jmp FireShot            ; pancada: ao cair, solta a onda de choque
.ai_r4:
        rts

; RageChk: carry ligado se o boss esta com vida <= 1/4 (furia).
RageChk:
        ldy EnType
        lda TypeHP,y
        lsr
        lsr
        cmp EnHP
        rts

.ai_move:
        ; ---- PATRULHA ----
        lda EnBeh
        and #1
        beq .ai_noPatrol
        lda FrameCnt
        and TypeSpd,x           ; 0 = todo frame (rapido), 1 = a cada 2, 3 = a cada 4 (lento)
        bne .ai_noPatrol
        lda EnDir
        beq .ai_patL
        inc EnX
        lda EnX
        cmp TypeLim,x
        bcc .ai_noPatrol
        lda #0
        sta EnDir
        beq .ai_noPatrol
.ai_patL:
        dec EnX
        lda EnX
        cmp #25
        bcs .ai_noPatrol
        lda #1
        sta EnDir
.ai_noPatrol:
        ; ---- PERSEGUE ----
        lda EnBeh
        and #2
        beq .ai_noChase
        lda FrameCnt
        and TypeSpd,x
        bne .ai_noChaseX
        lda PlyX
        cmp EnX
        beq .ai_noChaseX
        bcc .ai_chL
        inc EnX
        jmp .ai_noChaseX
.ai_chL:
        dec EnX
.ai_noChaseX:
        lda FrameCnt
        and #3
        bne .ai_noChase
        lda PlyY
        cmp EnY
        beq .ai_noChase
        bcc .ai_chU
        lda EnY
        clc
        adc #2
        cmp #137
        bcs .ai_noChase
        sta EnY
        jmp .ai_noChase
.ai_chU:
        lda EnY
        sec
        sbc #2
        cmp #32
        bcc .ai_noChase
        sta EnY
.ai_noChase:
        ; ---- TIRO: fica entre 48 e 80 px do jogador e se alinha com ele na vertical ----
        lda EnBeh
        and #8
        bne .ai_shootOn
        jmp .ai_noShoot         ; (desvio longo: o bloco de tiro ficou grande)
.ai_shootOn:
        lda FrameCnt
        and #1
        bne .ai_shootY
        lda PlyX
        cmp EnX
        bcs .ai_sR
        lda EnX                 ; jogador a esquerda: A = EnX - PlyX
        sec
        sbc PlyX
        jmp .ai_sD
.ai_sR:
        lda PlyX                ; jogador a direita: A = PlyX - EnX
        sec
        sbc EnX
.ai_sD:                         ; A = |dx|
        cmp #48
        bcc .ai_tooClose
        cmp #81
        bcc .ai_shootY          ; distancia boa
        lda PlyX                ; longe: aproxima
        cmp EnX
        bcc .ai_apL
        lda EnX
        cmp TypeLim,x
        bcs .ai_shootY
        inc EnX
        jmp .ai_shootY
.ai_apL:
        lda EnX
        cmp #25
        bcc .ai_shootY
        dec EnX
        jmp .ai_shootY
.ai_tooClose:                   ; perto demais: foge
        lda PlyX
        cmp EnX
        bcc .ai_flR
        lda EnX
        cmp #25
        bcc .ai_shootY          ; encurralado na parede (a investida do padrao o tira dai)
        dec EnX
        jmp .ai_shootY
.ai_flR:
        lda EnX
        cmp TypeLim,x
        bcs .ai_shootY
        inc EnX
.ai_shootY:
        lda FrameCnt
        and #3
        bne .ai_noShoot
        lda PlyY                ; alvo vertical = PlyY - 12 (o tiro sai a meio corpo do boss)
        sec
        sbc #12
        cmp #32
        bcs .ai_tgt
        lda #32
.ai_tgt:
        cmp EnY
        beq .ai_noShoot
        bcc .ai_syU
        lda EnY
        clc
        adc #2
        cmp #137
        bcs .ai_noShoot
        sta EnY
        jmp .ai_noShoot
.ai_syU:
        lda EnY
        sec
        sbc #2
        cmp #32
        bcc .ai_noShoot
        sta EnY
.ai_noShoot:
        ; ---- gatilhos de ataque (so quando a espera acabou) ----
        lda EnTimer
        beq .ai_ready
        dec EnTimer
        rts
.ai_ready:
        lda EnType
        cmp #8
        bne .ai_lkN
        ldy EnPat               ; Amalgama: ciclo de 32 com TODOS os ataques
        lda AmalPat,y
        jmp .ai_lkD
.ai_lkN:
        asl
        asl
        asl
        ora EnPat               ; indice = tipo*8 + padrao (ciclo de 8 ataques)
        tay
        lda TypePat,y
.ai_lkD:
        tax                     ; X = modo de ataque
        bne .ai_go
        lda PlyX                ; modo 0 (golpe curto): so se o jogador estiver colado
        sec
        sbc EnX
        bcs .ai_dxp
        eor #$FF
        clc
        adc #1
.ai_dxp:
        cmp #28
        bcs .ai_skip
        lda PlyY                ; janela vertical do boss (32 linhas): PlyY - EnY entre -20 e +52
        sec
        sbc EnY
        clc
        adc #20
        cmp #72
        bcs .ai_skip
.ai_go:
        jsr NextPat             ; passa para o proximo padrao do ciclo
        jmp StartAttack
.ai_skip:                       ; golpe curto sem o jogador por perto: pula para o proximo padrao
        jsr NextPat             ; (antes o boss ficava esperando para sempre e "travava")
        lda #15                 ; espera curta antes de tentar o proximo
        sta EnTimer
.ai_ret2:
        rts

; NextPat: avanca EnPat (ciclo de 8; a Amalgama usa 32)
NextPat:
        lda EnPat
        clc
        adc #1
        ldy EnType
        cpy #8
        bne .np_8
        and #31
        sta EnPat
        rts
.np_8:
        and #7
        sta EnPat
        rts

; StartAttack: X = modo (0 golpe curto, 1 investida, 2 tiro, 3 cone). Trava a direcao do ataque no jogador.
StartAttack:
        lda TeleTime,x
        sta EnTimer
        ldy EnType
        lda TypeHP,y
        lsr
        cmp EnHP                ; fase 2: telegrafia mais curta
        bcc .sa_norm
        lda EnTimer
        sec
        sbc #6
        sta EnTimer
.sa_norm:
        lda #0
        sta EnVX
        sta EnVY
        stx EnMode
        cpx #11
        beq .sa_dir             ; combo: investida curta
        cpx #14
        beq .sa_dir             ; agarrao: bote rapido
        cpx #9
        beq .sa_leap
        cpx #15
        beq .sa_leap            ; pancada: salta ate o jogador
        cpx #10
        beq .sa_sweep
        cpx #16
        beq .sa_sweep           ; ida e volta
        cpx #2
        bcs .sa_done            ; modos 2 a 8 (tiros, blink, guarda, puxao): o boss fica parado
        jmp .sa_dir
.sa_leap:                       ; SALTO: voa ate onde o jogador estava (distancia / 8 por frame, 8 frames)
        lda PlyX
        sec
        sbc EnX
        jsr Asr3
        sta EnVX
        lda PlyY
        sec
        sbc #12
        sec
        sbc EnY
        jsr Asr3
        sta EnVY
        jmp .sa_done
.sa_sweep:                      ; VARREDURA: alinha com o jogador e cruza a sala inteira a 4 px/frame
        lda PlyY
        sec
        sbc #12
        bcs .sa_swY
        lda #0
.sa_swY:
        cmp #32
        bcs .sa_swY2
        lda #32
.sa_swY2:
        cmp #137
        bcc .sa_swY3
        lda #136
.sa_swY3:
        sta EnY
        lda EnX
        cmp #80
        bcs .sa_swL
        lda #4
        bne .sa_swS
.sa_swL:
        lda #$FC
.sa_swS:
        sta EnVX
        jmp .sa_done
.sa_dir:
        lda PlyX
        cmp EnX
        beq .sa_sy
        bcs .sa_sr
        lda SpdNeg,x
        bne .sa_sx
.sa_sr:
        lda SpdPos,x
.sa_sx:
        sta EnVX
.sa_sy:
        lda PlyY
        cmp EnY
        beq .sa_done
        bcs .sa_sd
        lda SpdVNeg,x
        bne .sa_syv
.sa_sd:
        lda SpdVPos,x
.sa_syv:
        sta EnVY
.sa_done:
        lda #1
        sta EnState
        SND 1,7                 ; som: o inimigo telegrafa o ataque
        rts

; Asr3: A = A / 8 com sinal (deslocamento aritmetico).
Asr3:
        cmp #$80
        ror
        cmp #$80
        ror
        cmp #$80
        ror
        rts

; modos: 0 golpe curto | 1 investida | 2 tiro | 3 cone | 4 blink | 5 bumerangue | 6 onda | 7 guarda
;        8 puxao | 9 SALTO (voa ate a posicao do jogador) | 10 VARREDURA (cruza a sala) | 11 COMBO (investida curta)
;        12 FINTA (telegrafa, espera e so entao investe) | 13 RAJADA (3 tiros) | 14 AGARRAO (bote rapido, tira 2 de vida; rolar desvia)
;        15 PANCADA (salta e solta uma onda de choque ao cair) | 16 IDA E VOLTA (cruza a sala duas vezes) | 17 EMBOSCADA (some e reaparece as suas costas)
TeleTime: .byte 12,20,24,30,20,28,26, 8,10,24,28, 8,20,24,14,24,28,18     ; frames de telegrafia
AtkTime:  .byte  8,16, 2, 2, 0, 2, 2, 0, 0, 8,40,10, 0,30,10, 8,64, 0     ; frames de ataque
RecTime:  .byte 30,30,30,30,30,30,30,30,30,30,40,10,10,40,40,40,40,30     ; frames parado e vulneravel depois do ataque
ModeHurt: .byte  1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 0     ; 1 = o corpo do boss machuca durante o ataque
SpdPos:   .byte  2, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0, 4, 0, 0, 0     ; px/frame horizontal
SpdNeg:   .byte $FE,$FD,0, 0, 0, 0, 0, 0, 0, 0, 0,$FD, 0, 0,$FC,0, 0, 0
SpdVPos:  .byte  1, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 2, 0, 0, 0     ; linhas/frame vertical
SpdVNeg:  .byte $FF,$FE,0, 0, 0, 0, 0, 0, 0, 0, 0,$FE, 0, 0,$FE,0, 0, 0

;------------------------------------------------------------------------------
; FireShot: o inimigo dispara um projetil na direcao horizontal do jogador.
; ProjUpdate: move o projetil (2 px/frame) e o apaga ao sair da area (x < 20 ou > 140).
;------------------------------------------------------------------------------
FireShot:
        SND 1,9                 ; som: tiro
        ldx EnMode
        lda FsKind,x            ; tipo do projetil: 1 simples, 2 cone, 3 bumerangue, 4 onda
.fs_kind:
        sta PjOn
        lda #0
        sta PjAge
        lda EnY
        clc
        adc #12                 ; sai a meio corpo do boss
        sta PjY
        lda PlyX
        cmp EnX
        bcs .fs_right
        lda EnX
        sec
        sbc #2
        sta PjX
        lda #$FE
        sta PjDX
        rts
.fs_right:
        lda EnX
        clc
        adc #8
        sta PjX
        lda #2
        sta PjDX
        rts

; Projeteis: 1 simples (desliza ate a altura do jogador) | 2 cone (3 tiros que se abrem)
;   | 3 bumerangue (volta depois de 26 frames) | 4 onda (zigue-zague vertical, sem mira)
FsKind: .byte 0,0,1,2,0,3,4,0,0,0,0,0,0,1,0,2,0,0   ; modo de ataque -> tipo de projetil

ProjUpdate:
        lda PjOn
        beq .pu_ret
        inc PjAge
        lda PjOn
        cmp #3
        bcs .pu_spec            ; bumerangue e onda: sem mira
        lda FrameCnt            ; o tiro desliza na vertical (1 linha a cada 2 frames) em direcao ao
        and #1                  ; jogador: nao existe canto "seguro" fora do alcance do boss
        bne .pu_nh
        lda PlyY
        clc
        adc #2
        cmp PjY
        beq .pu_nh
        bcc .pu_up
        inc PjY
        jmp .pu_nh
.pu_up:
        dec PjY
        jmp .pu_nh
.pu_spec:
        cmp #4
        bne .pu_boom
        lda PjAge               ; onda: sobe 16 linhas, desce 16, ...
        and #8
        beq .pu_wd
        dec PjY
        dec PjY
        jmp .pu_nh
.pu_wd:
        inc PjY
        inc PjY
        jmp .pu_nh
.pu_boom:
        lda PjAge               ; bumerangue: inverte o sentido no frame 26
        cmp #26
        bne .pu_nh
        lda PjDX
        eor #$FF
        clc
        adc #1
        sta PjDX
.pu_nh:
        lda PjX
        clc
        adc PjDX
        sta PjX
        cmp #20
        bcc .pu_off
        cmp #155
        bcc .pu_ret
.pu_off:
        lda #0
        sta PjOn
.pu_ret:
        rts

;------------------------------------------------------------------------------
; RoomBit: Y = 0 (salas 0-7) ou 1 (8-15) e Tmp = bit da sala, para os mapas Dead0/Dead1 e Pend0/Pend1.
; BossDown: o boss caiu. Marca a sala como derrotada e, se o boss dropa algo (RoomDrop 0-2),
;   vira um item no mesmo lugar (tipos 9 a 11) que fica pendente ate o jogador pegar.
; PickupItem: o jogador encostou no item: aplica a melhoria e libera a sala.
;   0 dano: +1 por golpe (ate 4) | 1 vida: +2 de HP maximo (ate 14) e cura | 2 estamina: +48 (ate 255)
;------------------------------------------------------------------------------
RoomBit:
        lda Room
        lsr
        lsr
        lsr
        tay
        lda Room
        and #7
        tax
        lda BitTab,x
        sta Tmp
        rts

BossDown:
        SND 1,10                ; som: boss caiu
        jsr RoomBit
        lda Dead0,y
        ora Tmp
        sta Dead0,y
        ldx Room
        lda RoomDrop,x
        cmp #3
        bne .bd_item2
        lda #1
        sta Win                 ; o Amálgama caiu: vitoria
        lda #120
        sta InvTimer            ; pausa antes de o botao reiniciar (o cavaleiro pisca devagar)
        lda #0
        sta EnType              ; some da sala (tipo 0 = nada)
        lda #4
        sta EnState
        lda #0
        sta SndId               ; musica da vitoria comeca do inicio
        sta SndT
        rts
.bd_item2:
        lda Diff
        cmp #2
        bcc .bd_item
        lda #0                  ; dificil/extrema: o boss nao larga upgrade
        sta EnType
        sta PjOn
        lda #4
        sta EnState
        rts
.bd_item:
        lda Pend0,y
        ora Tmp
        sta Pend0,y
        lda RoomDrop,x
        clc
        adc #9
        sta EnType              ; vira item
        lda #1
        sta EnHP
        lda #4
        sta EnState
        lda #0
        sta PjOn
.bd_none:
        rts

PickupItem:
        lda EnType
        sec
        sbc #9
        beq .pk_dmg
        cmp #1
        beq .pk_hp
        lda StaUnits            ; estamina: +1 golpe de capacidade (ate 5)
        cmp #5
        bcs .pk_s
        inc StaUnits
.pk_s:
        ldx StaUnits
        lda StaTab,x
        sta Stamina
        jmp .pk_done
.pk_dmg:
        lda PlyDmg
        cmp #4
        bcs .pk_done
        inc PlyDmg
        jmp .pk_done
.pk_hp:
        lda PlyMax
        clc
        adc #2
        cmp #15
        bcc .pk_h
        lda #14
.pk_h:
        sta PlyMax
        sta PlyHP
.pk_done:
        lda #0
        sta EnHP                ; o item some
        jsr RoomBit
        lda Tmp
        eor #$FF
        and Pend0,y
        sta Pend0,y             ; ja foi pego
        SND 0,5                 ; som: item
        lda #45
        sta InvTimer            ; sinal visual: o cavaleiro pisca em branco (lento) por 0,75 s
        rts

BitTab: .byte 1,2,4,8,16,32,64,128
StaTab: .byte 0,48,96,144,192,240   ; estamina maxima por nivel (StaUnits)

;------------------------------------------------------------------------------
; HurtPlayer: o inimigo atacante encostou. Ignora se invulneravel ou rolando.
; Tira o dano do tipo (TypeDmg) de HP, da 1 s de invulnerabilidade e empurra o jogador 10 px.
;------------------------------------------------------------------------------
HurtPlayer:
        lda InvTimer
        bne .hp_hret
        lda ActState
        cmp #3
        beq .hp_hret
        ldy EnType
        lda PlyHP
        sec
        sbc TypeDmg,y
        bcc .hp_z
        ldx EnMode
        cpx #14
        bne .hp_hpOk
        sbc #1                  ; agarrao: +1 de dano (carry ligado pelo cpx)
        bcs .hp_hpOk
.hp_z:
        lda #0
.hp_hpOk:
        sta PlyHP
        lda Diff
        cmp #3
        bne .hp_nx
        lda #0                  ; extrema: qualquer dano mata
        sta PlyHP
.hp_nx:
        lda #60
        sta InvTimer
        SND 0,3                 ; som: dano
        lda #4                  ; empurrao: ActState 4 por 6 frames, com colisao normal
        sta ActState            ; (antes o jogador era teleportado e podia ficar preso na parede)
        lda #6
        sta ActTimer
        lda #0
        sta RollDY
        lda PlyX
        cmp EnX
        bcc .hp_kbL
        lda #2
        bne .hp_kbSet
.hp_kbL:
        lda #$FE
.hp_kbSet:
        sta RollDX
        lda PlyHP
        bne .hp_hret
        jmp PlayerDied
.hp_hret:
        rts

; PlayerDied: volta a ultima fogueira com HP e estamina cheios; bosses derrotados continuam derrotados.
PlayerDied:
        SND 0,4                 ; som: morte
        lda PlyMax
        sta PlyHP
        lda Check               ; volta a ultima fogueira
        sta Room
        lda #PLAYER_X0
        sta PlyX
        sta OldX
        lda #PLAYER_Y0
        sta PlyY
        sta OldY
        lda #0
        sta ActState
        sta InvTimer
        ldx StaUnits
        lda StaTab,x
        sta Stamina
        jmp LoadRoom

;------------------------------------------------------------------------------
; ReadInput: botao, estados de acao, movimento e stamina (roda no VBLANK).
; ActState: 0 livre | 1 golpe | 2 recuperacao | 3 rolagem
; SWCHA: bit7=direita 6=esquerda 5=baixo 4=cima (0 = pressionado)
; Horizontal 1 px/frame; vertical alterna 1 e 2 linhas (media 1,5), porque o
; pixel horizontal e ~1,6x mais largo que a altura de uma scanline.
;------------------------------------------------------------------------------
ReadInput:
        lda PlyX
        sta OldX
        lda PlyY
        sta OldY
        lda SWCHA
        sta JoyBits

        ; aperto novo do botao? (INPT4 bit 7 = 0 quando apertado)
        lda INPT4
        and #$80
        eor #$80                ; $80 = apertado
        ldx BtnPrev
        sta BtnPrev
        cpx #0
        bne .noPress            ; ja estava apertado
        cmp #0
        beq .noPress            ; nao esta apertado
        jsr TryAction
.noPress:

        lda ActState
        bne .busy

        ; ---- livre: anda e regenera stamina ----
        lda JoyBits
        asl                     ; bit7 -> carry
        bcs .in_noRight
        inc PlyX
        pha
        lda #0
        sta REFP0               ; olhando p/ direita
        sta Facing
        pla
.in_noRight:
        asl                     ; bit6 -> carry
        bcs .in_noLeft
        dec PlyX
        pha
        lda #8
        sta REFP0               ; espelhado: olhando p/ esquerda
        lda #1
        sta Facing
        pla
.in_noLeft:
        asl                     ; bit5 -> carry
        bcs .in_noDown
        inc PlyY
        pha                     ; preserva os bits do joystick em A
        lda #3
        sta Facing
        lda FrameCnt
        lsr
        bcc .in_noDown2
        inc PlyY
.in_noDown2:
        pla
.in_noDown:
        asl                     ; bit4 -> carry
        bcs .in_noUp
        dec PlyY
        lda #2
        sta Facing
        lda FrameCnt
        lsr
        bcc .in_noUp
        dec PlyY
.in_noUp:
        ldx StaUnits            ; regenera 1 por frame ate o maximo
        lda Stamina
        cmp StaTab,x
        bcs .rts
        inc Stamina
.rts:
        rts

.busy:
        dec ActTimer
        lda ActState
        cmp #3
        beq .roll
        cmp #4                  ; empurrao usa o mesmo movimento da rolagem
        beq .roll
        lda ActTimer            ; golpe ou recuperacao: parado
        bne .rts
        lda ActState
        cmp #1
        bne .endRec
        lda #2                  ; golpe terminou -> recuperacao
        sta ActState
        lda #REC_FRAMES
        sta ActTimer
        rts
.endRec:
        lda #0
        sta ActState
        rts
.roll:
        lda PlyX
        clc
        adc RollDX
        sta PlyX
        lda PlyY
        clc
        adc RollDY
        sta PlyY
        lda ActTimer
        bne .rts
        lda #0
        sta ActState
        rts

;------------------------------------------------------------------------------
; TryAction: chamada ao apertar o botao. Sem direcional = golpe; com
; direcional = rolagem. Exige estado livre e stamina suficiente.
;------------------------------------------------------------------------------
TryAction:
        lda ActState
        bne .done
        lda JoyBits
        and #$F0
        cmp #$F0
        beq .attack
        ; ---- rolagem ----
        lda Stamina
        cmp #ROLL_COST
        bcc .done
        sec
        sbc #ROLL_COST
        sta Stamina
        lda #3
        sta ActState
        lda #ROLL_FRAMES
        sta ActTimer
        SND 0,6                 ; som: rolagem
        lda #0
        sta RollDX
        sta RollDY
        lda JoyBits
        and #$80
        bne .noR
        lda #3
        sta RollDX
.noR:
        lda JoyBits
        and #$40
        bne .noL
        lda #$FD                ; -3
        sta RollDX
.noL:
        lda JoyBits
        and #$20
        bne .noD
        lda #5                  ; vertical em linhas: 5 equivale aos 3 px da horizontal
        sta RollDY
.noD:
        lda JoyBits
        and #$10
        bne .done
        lda #$FB                ; -5
        sta RollDY
.done:
        rts
.attack:
        lda Stamina
        cmp #ATK_COST
        bcc .done
        sec
        sbc #ATK_COST
        sta Stamina
        lda #1
        sta ActState
        lda #ATK_FRAMES
        sta ActTimer
        SND 0,1                 ; som: golpe de espada
        lda #0
        sta HitDone
        rts

;------------------------------------------------------------------------------
; SetupSword: pose do jogador, posicao, tamanho e janela vertical da espada (M0).
; ActTimer vai de 8 a 1 durante o golpe.
;   Timer 8-6: PREPARO - so a pose do cavaleiro (espada erguida / guarda no lugar).
;   Timer 5-1: GOLPE   - pose de golpe + lamina em M0:
;       dir/esq : cavaleiro de perfil (PoseStrike); lamina 8 px x 2 scanlines
;       cima    : PoseUp   (guarda acima da cabeca); lamina 2 px x 12 linhas acima
;       baixo   : PoseDown (guarda na cintura);      lamina 2 px x 12 linhas abaixo
; I2 = -(par de linhas inicial); 100 = fora da tela (espada desligada).
; O missil aparece 1 px a esquerda do X pedido (medido no Stella); compensado.
;------------------------------------------------------------------------------
SetupSword:
        lda #100
        sta I2
        lda #0
        sta NUSIZ0
        lda #80
        sta SwX
        lda #>SpriteTab         ; padrao: cavaleiro em pe
        sta P0Ptr+1
        lda ActState
        cmp #1
        bne .off
        lda Facing
        cmp #2
        bcs .vertical
        ; ---- horizontal ----
        lda ActTimer
        cmp #6
        bcc .strike
        lda #>PoseWind          ; preparo
        sta P0Ptr+1
.off:
        rts
.strike:
        lda #>PoseStrike
        sta P0Ptr+1
        lda #>SwTabH
        sta SwordPtr+1
        lda #$30                ; missil de 8 px
        sta NUSIZ0
        lda PlyY
        clc
        adc #6                  ; lamina nas linhas 6-7 do sprite
        lsr
        eor #$FF
        clc
        adc #1
        sta I2
        lda Facing
        bne .left
        lda PlyX
        clc
        adc #9                  ; medido no Stella: o missil aparece 1 px a esquerda do valor dado
        cmp #160                ; PosObject so cabe em 1 scanline ate 159
        bcc .setRight
        lda #159
.setRight:
        sta SwX
        rts
.left:
        lda PlyX
        sec
        sbc #7                  ; (mesma compensacao de 1 px)
        cmp #15                 ; a rotina de posicao so e linear a partir de ~15
        bcs .setLeft
        lda #15
.setLeft:
        sta SwX
        rts
.vertical:
        ; ---- cima / baixo: pose + lamina fina (mesmo esquema do golpe horizontal) ----
        lda Facing
        cmp #2
        bne .vDown
        lda #>PoseUp            ; espada erguida acima da cabeca (2 linhas extras acima)
        sta P0Ptr+1
        lda PlyY
        sec
        sbc #14                 ; lamina: 12 linhas acima da guarda (guarda em PlyY-2)
        bcs .vSet
        lda #0
        beq .vSet
.vDown:
        lda #>PoseDown          ; espada na frente do corpo, apontando para baixo
        sta P0Ptr+1
        lda PlyY
        clc
        adc #10                 ; lamina comeca na guarda (linha 9) e desce 12 linhas
.vSet:
        lsr
        eor #$FF
        clc
        adc #1
        sta I2
        lda ActTimer
        cmp #6
        bcs .vOff               ; preparo (timer 8-6): so a pose, sem lamina
        lda #>SwTabV
        sta SwordPtr+1
        lda #$10                ; missil de 2 px
        sta NUSIZ0
        lda PlyX
        clc
        adc #4                  ; centro do corpo (+3), +1 de compensacao do missil
        sta SwX
        rts
.vOff:
        lda #100                ; sem lamina neste frame
        sta I2
        rts

;------------------------------------------------------------------------------
; Cor do jogador pela stamina (4 degraus fixos, vermelho da arte -> cinza).
; Indice = stamina / 64. A paleta NTSC nao tem tons desbotados de vermelho,
; entao os degraus intermediarios sao aproximacoes: ajuste a gosto.
;------------------------------------------------------------------------------
StamColor:
        .byte $06               ; stamina   0-63  : cinza
        .byte $08               ; stamina  64-127 : cinza claro
        .byte $44               ; stamina 128-191 : vermelho claro
        .byte $42               ; stamina 192-255 : vermelho da arte (158,19,18)


;------------------------------------------------------------------------------
; Tipos de inimigo (GDD secao 6). Indice: 0 nenhum, 1 Verme, 2 Lobo, 3 Soldado,
; 4 Atirador, 5 Cavaleiro, 6 Cavaleiro Negro, 7 Guardiao da Cripta, 8 Amálgama.
; Comportamento: 1 patrulha, 2 persegue, 4 investida, 8 tiro (soma).  [ajustar]
;------------------------------------------------------------------------------
TypeHP:   .byte  0, 8,12,18,16,24,36,32,56, 1, 1, 1, 1     ; 9-11 = itens (dano, vida, estamina)
TypeDmg:  .byte  0, 1, 1, 1, 2, 2, 3, 2, 3, 0, 0, 0, 0
TypeBeh:  .byte  0, 1, 2, 4, 8, 6, 6,12,14, 0, 0, 0, 0
TypeCol:  .byte  0,$D8,$28,$1C,$9C,$0A,$66,$54,$1E,$3E,$44,$9C,$3E   ; itens (12 = chama da fogueira): dano laranja, vida vermelho (cor da barra), estamina azul
TypePage: .byte  0,>EnA,>EnA,>EnA,>EnB,>EnB,>EnD,>EnB,>EnC,>EnC,>EnC,>EnC,>EnC
TypeWin:  .byte  0,  0, 85,170,  0, 85,  0,170,  0, 85, 85, 85,170
TypeSize: .byte  0,  5,  5,  5,  5,  5,  5,  7,  7,  0,  0,  0,  5   ; NUSIZ1: 5 = 16 px, 7 = 32 px (bosses grandes)
TypeLim:  .byte  0,137,137,137,137,137,137,121,121,121,121,121,121     ; X maximo + 1. Os sprites aparecem ~8 px a ESQUERDA do X nominal;
          ; para o boss encostar na parede direita (px 144): X maximo = 144 - largura + 8 (137 p/ 16 px, 121 p/ 32 px)
; Padroes de ataque: 8 por tipo, em ciclo (modos 0 a 17, descritos junto de TeleTime).  [ajustar]
; velocidade de patrulha/perseguicao por tipo (mascara do contador de frames)
TypeSpd:  .byte 1, 1, 0, 3, 1, 3, 1, 1, 1, 1, 1, 1, 1
TypePat:  .byte 0,0,0,0,0,0,0,0         ; 0 nenhum
          .byte 0,9,0,12,9,0,12,0       ; 1 Verme: golpes curtos, SALTOS e FINTAS
          .byte 0,11,4,17,11,0,4,17     ; 2 Lobo (rapido): golpe, COMBO, BLINK, EMBOSCADA
          .byte 7,0,1,7,12,1,10,7       ; 3 Soldado (lento): GUARDA, investida, FINTA, VARREDURA
          .byte 2,5,3,13,2,6,3,4        ; 4 Atirador: tiro, BUMERANGUE, cone, RAJADA, ONDA, BLINK
          .byte 1,7,9,14,7,10,15,12     ; 5 Cavaleiro: investida, GUARDA, SALTO, AGARRAO, VARREDURA, PANCADA, FINTA
          .byte 11,8,4,16,11,7,17,14    ; 6 Cav. Negro: COMBO, PUXAO, BLINK, IDA E VOLTA, GUARDA, EMBOSCADA, AGARRAO
          .byte 7,3,16,5,15,3,12,14     ; 7 Guardiao: GUARDA, cone, IDA E VOLTA, BUMERANGUE, PANCADA, FINTA, AGARRAO
          .byte 0,0,0,0,0,0,0,0         ; 8 Amalgama: usa AmalPat (32 ataques)
          .byte 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   ; 9-12 itens e chama
; Amalgama (boss final): todos os ataques dos outros bosses, em ciclo de 32
AmalPat:  .byte 11,2,12,9,3,8,14,10, 5,7,15,13,6,16,17,4
          .byte 1,0,2,15,12,5,17,14, 3,16,13,8,9,6,10,7

; Item que cada boss larga: 0 dano, 1 vida, 2 estamina, 3 nenhum (fogueiras e Rei).  [ajustar]
RoomDrop: .byte 1,0,0,3     ; A1 vida | B1 dano | C1 dano | D1 Rei (sem item)
          .byte 2,1,2,0     ; A2 est. | B2 vida | C2 est. | D2 dano
          .byte 0,3,1,3     ; A3 dano | B3 fogueira | C3 vida | D3 fogueira
          .byte 1,0,2,1     ; A4 vida | B4 dano | C4 est. | D4 vida

; Inimigo de cada sala (linha*4 + coluna)
RoomEnemy:
        .byte 5,7,6,8           ; A1 Cavaleiro | B1 Guardiao | C1 Cav. Negro | D1 Rei
        .byte 4,5,5,6           ; A2 Atirador  | B2 Cav.     | C2 Cav.        | D2 Cav. Negro
        .byte 3,12,1,12         ; A3 Soldado   | B3 fogueira | C3 Verme       | D3 fogueira (tipo 12 = chama)
        .byte 1,2,4,3           ; A4 Verme     | B4 Lobo     | C4 Atirador    | D4 Soldado

;------------------------------------------------------------------------------
; Moldes de sala: 12 faixas x 4 bytes (PF0 esq, PF0 dir, PF1, PF2).
; Faixa 0  = HUD (barra de HP; LogicVB escreve PF1/PF2 todo frame)
; Faixa 1  = parede de cima (linhas 16-31)     Faixa 11 = parede de baixo
; Faixas 5 e 6 = portas laterais (linhas 80-111)
; PF0: so os 4 bits altos contam ($F0 = 16 px de parede). Playfield espelhado.
; PF1: bit7 = px 16, bit0 = px 44.  PF2: bit0 = px 48, bit7 = px 76 (centro).
; As portas e o centro das paredes de cima/baixo nunca podem ter obstaculos:
; LoadRoom abre as saidas ali.
;------------------------------------------------------------------------------
        MAC HUDROW              ; faixa do HUD (vazia; o HP e escrito em tempo de execucao)
        .byte $00,$00,$00,$00
        ENDM
        MAC WALLROW             ; faixa de teto/chao
        .byte $F0,$F0,$FF,$FF
        ENDM
        MAC OPENROW             ; faixa vazia
        .byte $F0,$F0,$00,$00
        ENDM
        MAC PILLAR              ; pilar a esquerda e (espelhado) a direita
        .byte $F0,$F0,$30,$00
        ENDM
        MAC CORNER              ; bloco no canto
        .byte $F0,$F0,$E0,$00
        ENDM
        MAC BAR                 ; parede horizontal com passagem no centro
        .byte $F0,$F0,$FF,$03
        ENDM

Mold0:                          ; ABERTA
        HUDROW
        WALLROW
        REPEAT 9
        OPENROW
        REPEND
        WALLROW

Mold1:                          ; PILARES
        HUDROW
        WALLROW
        OPENROW                 ; 2
        PILLAR                  ; 3
        PILLAR                  ; 4
        OPENROW                 ; 5 (porta)
        OPENROW                 ; 6 (porta)
        PILLAR                  ; 7
        PILLAR                  ; 8
        OPENROW                 ; 9
        OPENROW                 ; 10
        WALLROW

Mold2:                          ; CORREDOR (duas paredes horizontais com passagem central)
        HUDROW
        WALLROW
        OPENROW                 ; 2
        BAR                     ; 3
        OPENROW                 ; 4
        OPENROW                 ; 5 (porta)
        OPENROW                 ; 6 (porta)
        OPENROW                 ; 7
        BAR                     ; 8
        OPENROW                 ; 9
        OPENROW                 ; 10
        WALLROW

Mold3:                          ; ARENA (blocos nos cantos)
        HUDROW
        WALLROW
        CORNER                  ; 2
        OPENROW                 ; 3
        OPENROW                 ; 4
        OPENROW                 ; 5 (porta)
        OPENROW                 ; 6 (porta)
        OPENROW                 ; 7
        OPENROW                 ; 8
        CORNER                  ; 9
        CORNER                  ; 10
        WALLROW

Mold4:                          ; FOGUEIRA: base de pedra no centro (faixas 7 e 8); a chama e um sprite por cima
        HUDROW
        WALLROW
        OPENROW                 ; 2
        OPENROW                 ; 3
        OPENROW                 ; 4
        OPENROW                 ; 5 (porta)
        OPENROW                 ; 6 (porta)
        .byte $F0,$F0,$00,$C0   ; 7  (PF2 = $C0: px 72-87, espelhado)
        .byte $F0,$F0,$00,$C0   ; 8
        OPENROW                 ; 9
        OPENROW                 ; 10
        WALLROW

MoldLo: .byte <Mold0, <Mold1, <Mold2, <Mold3, <Mold4
MoldHi: .byte >Mold0, >Mold1, >Mold2, >Mold3, >Mold4

;------------------------------------------------------------------------------
; Mapa (linha*4 + coluna): A B C D nas colunas, 1 a 4 nas linhas (GDD secao 3)
;   1: Cripta   Cripta    Fortaleza Trono
;   2: Pantano  Pantano   Ponte     Fortaleza
;   3: Floresta Fogueira  Planicie  Fogueira
;   4: Planicie Planicie  Planicie  Floresta
;------------------------------------------------------------------------------
RoomMold:
        .byte 3,3,2,3
        .byte 1,1,0,2
        .byte 1,4,0,4           ; B3 e D3: fogueira
        .byte 0,0,1,1

; cores (NTSC): fundo e parede por regiao; bit 0 da luminancia sempre 0
CRYPT_BG = $02
CRYPT_PF = $54
FORT_BG  = $00
FORT_PF  = $0A
THRN_BG  = $00
THRN_PF  = $1E
SWMP_BG  = $D2
SWMP_PF  = $B4
BRDG_BG  = $82
BRDG_PF  = $9A
FRST_BG  = $B2
FRST_PF  = $CA
FIRE_BG  = $A2
FIRE_PF  = $AE
PLNS_BG  = $C2
PLNS_PF  = $D8

PalBG:
        .byte CRYPT_BG,CRYPT_BG,FORT_BG,THRN_BG
        .byte SWMP_BG,SWMP_BG,BRDG_BG,FORT_BG
        .byte FRST_BG,FIRE_BG,PLNS_BG,FIRE_BG
        .byte PLNS_BG,PLNS_BG,PLNS_BG,FRST_BG
PalPF:
        .byte CRYPT_PF,CRYPT_PF,FORT_PF,THRN_PF
        .byte SWMP_PF,SWMP_PF,BRDG_PF,FORT_PF
        .byte FRST_PF,FIRE_PF,PLNS_PF,FIRE_PF
        .byte PLNS_PF,PLNS_PF,PLNS_PF,FRST_PF


        REND
        ORG $1FC0
        RORG $FFC0
        STUBS
        REND
        ORG $1FFA
        RORG $FFFA
        .word ResetEntry        ; NMI
        .word ResetEntry        ; RESET
        .word ResetEntry        ; IRQ
        REND

;------------------------------------------------------------------------------
; BANCO 2 (arquivo $2000-$2FFF): HUD (gerado) e som
;------------------------------------------------------------------------------
        SEG Bank2
        ORG $2000
        RORG $F000

        include "hud_data.asm"          ; HudKernel + tabelas (gerado por tools/make_hud.py)

;------------------------------------------------------------------------------
; SoundUpdate: chamado 1 vez por frame (overscan). 2 canais do TIA; cada efeito e uma "envoltoria":
;   FxC = AUDC (timbre: 4 = tom puro, 8 = ruido branco, 3/1 = ruidos graves, 12 = tom grave)
;   FxF = AUDF inicial (menor = mais agudo)   FxD = deslizar o tom: 0 fixo, 1 desce, $FF sobe
;   FxV = volume maximo (0-15)                FxN = duracao em frames
; O volume cai nos ultimos frames (V = min(volume, frames restantes)).
; Para pedir um som: SND canal,efeito (canal 0 = jogador/interface, canal 1 = inimigos/chefes).
;------------------------------------------------------------------------------
SoundUpdate:
        lda Win
        beq .sn_fx              ; 0 = jogo (efeitos); 1 = vitoria e 2 = abertura tocam musica
        jmp Music
.sn_fx:
        ldx #1
.sn_ch:
        lda SndT,x
        beq .sn_off
        cmp #$FF
        bne .sn_run
        ldy SndId,x             ; efeito novo: carrega a duracao
        lda FxN,y
        sta SndT,x
.sn_run:
        ldy SndId,x
        lda FxD,y
        beq .sn_fix
        bmi .sn_up
        lda FxN,y               ; desce: AUDF = F0 + decorrido
        sec
        sbc SndT,x
        clc
        adc FxF,y
        jmp .sn_f
.sn_up:
        lda FxF,y               ; sobe: AUDF = F0 - decorrido
        sec
        sbc FxN,y
        clc
        adc SndT,x
        jmp .sn_f
.sn_fix:
        lda FxF,y
.sn_f:
        and #$1F
        sta AUDF0,x
        lda FxC,y
        sta AUDC0,x
        lda SndT,x
        cmp FxV,y
        bcc .sn_v
        lda FxV,y
.sn_v:
        sta AUDV0,x
        dec SndT,x
        jmp .sn_next
.sn_off:
        lda #0
        sta AUDV0,x
.sn_next:
        dex
        bpl .sn_ch
        jmp ReturnBank0

;------------------------------------------------------------------------------
; Music: tema lento em la menor para a tela de vitoria. Canal 0 = melodia (nota que vai sumindo),
; canal 1 = baixo suave. Na vitoria os efeitos param e SndId/SndT (canal 0) guardam a posicao e o tempo.
;------------------------------------------------------------------------------
Music:
        lda SndT
        bne .mu_play
        ldx SndId
        lda Win
        cmp #2
        bne .mu_vit
        cpx #MUS_TIT            ; abertura: o tema dela comeca em MUS_TIT
        bcc .mu_tit             ; (acabou de entrar na tela)
        lda MusD,x
        bne .mu_new
.mu_tit:
        ldx #MUS_TIT            ; duracao 0 = fim: recomeca
        lda MusD,x
        bne .mu_new
.mu_vit:
        lda MusD,x
        bne .mu_new
        ldx #0
        lda MusD
.mu_new:
        sta SndT
        lda MusN,x
        sta AUDF0
        lda MusB,x
        sta AUDF1
        inx
        stx SndId
        lda #12                 ; timbre grave e redondo
        sta AUDC0
        lda #6
        sta AUDC1
        lda Win
        cmp #2
        bne .mu_play
        lda #4                  ; abertura: tom puro e agudo (dedilhado)
        sta AUDC0
        lda #8                  ; canal 1 = tambor (ruido grave)
        sta AUDC1
.mu_play:
        dec SndT
        lda Win
        cmp #2
        bne .mu_lento
        lda SndT                ; dedilhado: notas curtas e baixas
        cmp #4
        bcc .mu_a0
        lda #4
.mu_a0:
        sta AUDV0
        ldx SndId               ; tambor: so nas notas com MusB diferente de 0; some em 7 quadros
        lda MusB-1,x
        beq .mu_a1
        lda SndT
        clc
        adc #8
        sec
        sbc MusD-1,x
        bpl .mu_a1
        lda #0
.mu_a1:
        sta AUDV1
        jmp ReturnBank0
.mu_lento:
        lda SndT                ; volume cai junto com a nota
        lsr
        lsr
        cmp #5
        bcc .mu_v0
        lda #5
.mu_v0:
        sta AUDV0
        lda SndT
        lsr
        lsr
        lsr
        cmp #2
        bcc .mu_v1
        lda #2
.mu_v1:
        sta AUDV1
        jmp ReturnBank0

; AUDF com AUDC 12: 15 = mi, 14 = fa, 17 = re, 19 = do, 20 = si, 23 = la
MUS_TIT = 21                    ; 0-20 = tema da vitoria; 21 em diante = tema da abertura
; abertura: dedilhado (la menor, fa, re menor, mi), 6 notas por compasso, tambor no 1o e no 4o
MusN:  .byte 15,11,14,15,19, 17,19,20, 19,23, 15,14, 15,17,19, 20,17,20, 23,23
       .byte 23, 29,23,16,23,29,24,29,22,17,22,29,22,26,22,17,22,26,22,31,23,18,23,31,23,17
MusD:  .byte 48,48,24,23,48, 48,24,24, 48,48, 48,48, 24,24,48, 48,24,24, 96,60, 0
       .byte     10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,60, 0
MusB:  .byte  8, 8,11,11, 8, 13,13,11,  8, 8,  8,11, 13,13, 8, 11,11,11,  8, 8
       .byte  8, 31, 0, 0,31, 0, 0,31, 0, 0,31, 0, 0,31, 0, 0,31, 0, 0,31, 0, 0,31, 0, 0,31, 0

;            0   1   2   3   4   5   6   7   8   9  10  11  12   <- efeito
FxC: .byte  0,  8, 12,  3,  3,  4,  8,  4,  8, 12,  3,  1,  4   ; AUDC
FxF: .byte  0, 18, 10, 20,  8, 24, 26, 14, 22,  5,  5, 12, 18   ; AUDF inicial
FxD: .byte  0,  1,  0,  1,  1,$FF,$FF,  0,$FF,  1,  1,  0,  1   ; deslize
FxV: .byte  0,  4,  6,  7,  8,  6,  3,  2,  4,  5,  7,  5,  3   ; volume (bem mais baixo que antes; telegrafia = 2)
FxN: .byte  0,  8,  6, 18, 50, 20,  8, 10, 10, 14, 40,  6,  5   ; duracao
; efeitos: 1 golpe | 2 acertou o inimigo | 3 dano no jogador | 4 morte | 5 item | 6 rolagem
;          7 inimigo telegrafa | 8 ataque do inimigo | 9 tiro | 10 boss caiu | 11 defesa | 12 troca de sala

        REND
        ORG $2FC0
        RORG $FFC0
        STUBS
        REND
        ORG $2FFA
        RORG $FFFA
        .word ResetEntry
        .word ResetEntry
        .word ResetEntry
        REND

;------------------------------------------------------------------------------
; BANCO 3 (arquivo $3000-$3FFF): reserva
;------------------------------------------------------------------------------
        SEG Bank3
        ORG $3000
        RORG $F000
;------------------------------------------------------------------------------
; Tela de vitoria: texto em 48 pixels (sprites) dentro de uma moldura de espinhos (playfield).
; Kernel e tabelas gerados por tools/make_vitoria.py.
;------------------------------------------------------------------------------
        MAC WINBLANK            ; {1} scanlines sem mudar nada
        ldx #{1}
.bl:
        sta WSYNC
        dex
        bne .bl
        ENDM

        MAC WINTEXT             ; 10 scanlines de texto; {1} = 6 colunas x 5 linhas (de baixo para cima)
        lda #9
        sta WinCnt
        ldy #4
.l:
        sta WSYNC
        lda {1},y
        sta GRP0                ; ciclo 7
        lda {1}+5,y
        sta GRP1                ; 14
        lda {1}+10,y
        sta GRP0                ; 21
        lda {1}+15,y
        sta WinTmp              ; 28
        ldx {1}+20,y            ; 32
        lda {1}+25,y            ; 36
        tay                     ; 38
        lda.w WinTmp            ; 42
        sta GRP1                ; 45: troca as copias no meio do desenho
        stx GRP0                ; 48
        sty GRP1                ; 51
        sta GRP0                ; 54
        dec WinCnt              ; 59
        lda WinCnt
        bmi .fim
        lsr
        tay                     ; linha da fonte = contador / 2
        bpl .l
.fim:
        lda #0
        sta GRP0
        sta GRP1
        sta GRP0
        ENDM

;<TEXTO>
WinCnt      = RoomBuf       ; a sala nao e desenhada na vitoria: o buffer vira temporario
WinTmp      = RoomBuf+1

WinKernel:
        lda Win
        cmp #2
        bne .vitoria
        jmp TitleKernel
.vitoria:
        sta WSYNC
        lda #0
        sta GRP0
        sta GRP1
        sta ENAM0
        sta ENAM1
        sta ENABL
        sta COLUBK
        sta PF0
        sta PF1
        sta PF2
        sta REFP0
        sta REFP1
        lda #3
        sta NUSIZ0              ; 3 copias proximas de cada jogador
        sta NUSIZ1
        lda #1
        sta VDELP0
        sta VDELP1
        sta CTRLPF              ; playfield espelhado: moldura simetrica
        lda #$06
        sta COLUPF              ; moldura cinza
        sta HMCLR
        lda #$10
        sta HMP1                ; P1 1 px a esquerda: P0 em 57, P1 em 65
        sta WSYNC
        ldx #6
.pos:
        dex
        bne .pos
        nop
        nop
        nop
        sta RESP0               ; ciclo 40
        sta RESP1               ; ciclo 43
        sta WSYNC
        sta HMOVE
        ldy #0
.Top:
        sta WSYNC
        tya
        lsr
        tax
        lda Top0,x
        sta PF0
        lda Top1,x
        sta PF1
        lda Top2,x
        sta PF2
        iny
        cpy #16
        bne .Top
        ; ---- SO TEME A ----
        sta WSYNC
        lda #$0C
        sta COLUP0
        sta COLUP1
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG0
        sta WSYNC
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$A0
        sta PF1
        lda #0
        sta PF2
        ; ---- ESCURIDAO ----
        sta WSYNC
        lda #$0C
        sta COLUP0
        sta COLUP1
        lda #$50
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG1
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        ; ---- QUEM NAO ----
        sta WSYNC
        lda #$0C
        sta COLUP0
        sta COLUP1
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG2
        sta WSYNC
        lda #$70
        sta PF0
        lda #$80
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$B0
        sta PF0
        lda #$C0
        sta PF1
        lda #0
        sta PF2
        ; ---- POSSUI LUZ ----
        sta WSYNC
        lda #$0C
        sta COLUP0
        sta COLUP1
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG3
        sta WSYNC
        lda #$D0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$70
        sta PF0
        lda #$60
        sta PF1
        lda #0
        sta PF2
        ; ---- EM SI MESMO ----
        sta WSYNC
        lda #$0C
        sta COLUP0
        sta COLUP1
        lda #$10
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG4
        sta WSYNC
        lda #$B0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$E0
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINBLANK 5
        ; ---- SO INVEJA ----
        sta WSYNC
        lda #$2A
        sta COLUP0
        sta COLUP1
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG5
        sta WSYNC
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$B0
        sta PF0
        lda #$80
        sta PF1
        lda #0
        sta PF2
        ; ---- O FOGO QUEM ----
        sta WSYNC
        lda #$2A
        sta COLUP0
        sta COLUP1
        lda #$50
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG6
        sta WSYNC
        lda #$B0
        sta PF0
        lda #$80
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$50
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        ; ---- HA MUITO NAO ----
        sta WSYNC
        lda #$2A
        sta COLUP0
        sta COLUP1
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG7
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$B0
        sta PF0
        lda #$D0
        sta PF1
        lda #0
        sta PF2
        ; ---- PASSA DE ----
        sta WSYNC
        lda #$2A
        sta COLUP0
        sta COLUP1
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG8
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$70
        sta PF0
        lda #$C0
        sta PF1
        lda #0
        sta PF2
        ; ---- CINZAS ----
        sta WSYNC
        lda #$2A
        sta COLUP0
        sta COLUP1
        lda #$50
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINTEXT WinG9
        sta WSYNC
        lda #$70
        sta PF0
        lda #$80
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        WINBLANK 9
        ldy #0
.Bot:
        sta WSYNC
        tya
        lsr
        tax
        lda Bot0,x
        sta PF0
        lda Bot1,x
        sta PF1
        lda Bot2,x
        sta PF2
        iny
        cpy #16
        bne .Bot
        sta WSYNC
        lda #0
        sta PF0
        sta PF1
        sta PF2
        sta VDELP0
        sta VDELP1
        sta NUSIZ0
        sta NUSIZ1
        jmp ReturnBank0

        SUBROUTINE              ; rotulos locais proprios
TitleKernel:
        sta WSYNC
        lda #0
        sta GRP0
        sta GRP1
        sta ENAM0
        sta ENAM1
        sta ENABL
        sta COLUBK
        sta PF0
        sta PF1
        sta PF2
        sta REFP0
        sta REFP1
        lda #3
        sta NUSIZ0              ; 3 copias proximas de cada jogador
        sta NUSIZ1
        lda #1
        sta VDELP0
        sta VDELP1
        sta CTRLPF              ; playfield espelhado: moldura simetrica
        lda #$06
        sta COLUPF              ; moldura cinza
        sta HMCLR
        lda #$10
        sta HMP1                ; P1 1 px a esquerda: P0 em 57, P1 em 65
        sta WSYNC
        ldx #6
.pos:
        dex
        bne .pos
        nop
        nop
        nop
        sta RESP0               ; ciclo 40
        sta RESP1               ; ciclo 43
        sta WSYNC
        sta HMOVE
        ldy #0
.tTop:
        sta WSYNC
        tya
        lsr
        tax
        lda Top0,x
        sta PF0
        lda Top1,x
        sta PF1
        lda Top2,x
        sta PF2
        iny
        cpy #16
        bne .tTop
        sta WSYNC
        lda #0
        sta PF0
        sta PF1
        sta PF2
        sta CTRLPF
        ldy #0
.rowTitA:
        ldx #6                  ; cada linha da letra = 6 scanlines
.lnTitA:
        sta WSYNC
        lda TitCol,y
        sta COLUPF              ; degrade de fogo: uma cor por linha da letra
        lda TitA0,y
        sta PF0                 ; 14
        lda TitA1,y
        sta PF1                 ; 21
        lda TitA2,y
        sta PF2                 ; 28
        lda TitA3,y
        sta PF0                 ; 35: metade direita
        lda TitA4,y
        sta PF1                 ; 42
        nop
        lda TitA5,y
        sta PF2                 ; 51
        dex
        bne .lnTitA
        iny
        cpy #7
        bne .rowTitA
        sta WSYNC
        lda #0
        sta PF0
        sta PF1
        sta PF2
        sta CTRLPF
        WINBLANK 3
        ldy #0
.rowTitK:
        ldx #6                  ; cada linha da letra = 6 scanlines
.lnTitK:
        sta WSYNC
        lda TitCol,y
        sta COLUPF              ; degrade de fogo: uma cor por linha da letra
        lda TitK0,y
        sta PF0                 ; 14
        lda TitK1,y
        sta PF1                 ; 21
        lda TitK2,y
        sta PF2                 ; 28
        lda TitK3,y
        sta PF0                 ; 35: metade direita
        lda TitK4,y
        sta PF1                 ; 42
        nop
        lda TitK5,y
        sta PF2                 ; 51
        dex
        bne .lnTitK
        iny
        cpy #7
        bne .rowTitK
        sta WSYNC
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 5
        sta WSYNC
        lda #$F0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 4
        sta WSYNC
        lda Diff                ; nome da dificuldade escolhida (F1 / Select troca)
        cmp #2
        bcc .dNor
        beq .dDif
        jmp .dExt
.dNor:
        lda #$0E
        sta COLUP0
        sta COLUP1
        WINTEXT TitD1
        jmp .dFim
.dDif:
        lda #$2A
        sta COLUP0
        sta COLUP1
        WINTEXT TitD2
        jmp .dFim
.dExt:
        lda #$44
        sta COLUP0
        sta COLUP1
        WINTEXT TitD3
.dFim:
        sta WSYNC
        lda #$D0
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 5
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 5
        sta WSYNC
        lda #$0A
        sta COLUP0
        sta COLUP1
        WINTEXT TitP1
        sta WSYNC
        lda #$30
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 2
        sta WSYNC
        lda #$0A
        sta COLUP0
        sta COLUP1
        WINTEXT TitP2
        sta WSYNC
        lda #$70
        sta PF0
        lda #$00
        sta PF1
        lda #0
        sta PF2
        lda #1
        sta CTRLPF
        lda #$06
        sta COLUPF
        WINBLANK 3
        WINBLANK TIT_FIM
        ldy #0
.tBot:
        sta WSYNC
        tya
        lsr
        tax
        lda Bot0,x
        sta PF0
        lda Bot1,x
        sta PF1
        lda Bot2,x
        sta PF2
        iny
        cpy #16
        bne .tBot
        sta WSYNC
        lda #0
        sta PF0
        sta PF1
        sta PF2
        sta VDELP0
        sta VDELP1
        sta NUSIZ0
        sta NUSIZ1
        lda #1
        sta CTRLPF
        jmp ReturnBank0

        align 256
TitA0: .byte $30,$10,$30,$10,$30,$10,$30
TitA1: .byte $00,$01,$01,$01,$01,$01,$01
TitA2: .byte $C7,$6D,$6D,$CF,$0D,$0D,$ED
TitA3: .byte $B0,$80,$80,$90,$B0,$B0,$90
TitA4: .byte $B0,$B0,$B0,$F0,$B0,$B0,$B0
TitA5: .byte $C0,$80,$C0,$80,$C0,$80,$C0
TitK0: .byte $B0,$90,$B0,$90,$B0,$90,$B0
TitK1: .byte $B6,$A7,$E7,$C7,$E5,$A5,$B4
TitK2: .byte $3A,$92,$92,$93,$93,$93,$3B
TitK3: .byte $F0,$10,$10,$D0,$90,$90,$F0
TitK4: .byte $6D,$6D,$6C,$7C,$6C,$6C,$6C
TitK5: .byte $CF,$8F,$C7,$87,$C7,$87,$C7
TitCol: .byte $1E,$1C,$2C,$2A,$38,$36,$44
        align 256
TitD1:
        .byte $00,$00,$00,$00,$00
        .byte $12,$12,$16,$1A,$12
        .byte $4A,$AA,$AC,$AA,$4C
        .byte $8A,$8A,$AB,$DA,$89
        .byte $B8,$A0,$A0,$A0,$20
        .byte $00,$00,$00,$00,$00
TitD2:
        .byte $00,$00,$00,$00,$00
        .byte $33,$29,$29,$29,$33
        .byte $A3,$21,$31,$21,$BB
        .byte $9B,$21,$21,$21,$9B
        .byte $B8,$20,$20,$20,$A0
        .byte $00,$00,$00,$00,$00
TitD3:
        .byte $00,$00,$00,$00,$00
        .byte $75,$45,$62,$45,$75
        .byte $25,$25,$26,$25,$76
        .byte $74,$44,$65,$46,$74
        .byte $48,$54,$54,$D4,$48
        .byte $00,$00,$00,$00,$00
TitP1:
        .byte $00,$00,$00,$00,$00
        .byte $0A,$0A,$0E,$0A,$04
        .byte $8E,$88,$CC,$A8,$CE
        .byte $A4,$A4,$C4,$A4,$CE
        .byte $E0,$80,$C0,$80,$E0
        .byte $00,$00,$00,$00,$00
TitP2:
        .byte $00,$00,$00,$00,$00
        .byte $08,$14,$14,$14,$08
        .byte $62,$55,$65,$55,$62
        .byte $25,$25,$27,$25,$72
        .byte $20,$50,$50,$50,$20
        .byte $00,$00,$00,$00,$00
TIT_FIM     = 1
Top0: .byte $B0,$E0,$F0,$70,$B0,$D0,$70,$30
Top1: .byte $10,$49,$DC,$FA,$48,$00,$00,$00
Top2: .byte $D2,$D4,$ED,$A2,$80,$80,$00,$00
Bot0: .byte $30,$70,$D0,$B0,$70,$F0,$E0,$B0
Bot1: .byte $00,$00,$00,$48,$FA,$DC,$49,$10
Bot2: .byte $00,$00,$80,$80,$A2,$ED,$D4,$D2
        align 256
WinG0:
        .byte $01,$00,$00,$01,$00
        .byte $88,$54,$94,$14,$C8
        .byte $27,$24,$26,$24,$77
        .byte $45,$45,$55,$6D,$45
        .byte $C5,$05,$87,$05,$C2
        .byte $00,$00,$00,$00,$00
WinG1:
        .byte $03,$02,$03,$02,$03
        .byte $B1,$0A,$12,$22,$99
        .byte $BA,$2A,$2B,$2A,$AB
        .byte $BB,$92,$12,$92,$3B
        .byte $29,$AA,$BA,$AA,$11
        .byte $00,$80,$80,$80,$00
WinG2:
        .byte $00,$00,$00,$00,$00
        .byte $6E,$CA,$AA,$AA,$4A
        .byte $E8,$88,$CA,$8D,$E8
        .byte $89,$89,$8B,$8D,$89
        .byte $52,$55,$75,$55,$22
        .byte $00,$00,$00,$00,$00
WinG3:
        .byte $04,$04,$06,$05,$06
        .byte $26,$51,$52,$54,$23
        .byte $67,$15,$25,$45,$35
        .byte $71,$21,$21,$21,$71
        .byte $DD,$15,$14,$14,$15
        .byte $C0,$00,$80,$40,$C0
WinG4:
        .byte $74,$44,$65,$46,$74
        .byte $46,$41,$42,$C4,$43
        .byte $71,$21,$21,$21,$71
        .byte $17,$14,$56,$B4,$17
        .byte $64,$14,$25,$46,$34
        .byte $48,$54,$54,$D4,$48
WinG5:
        .byte $01,$00,$00,$01,$00
        .byte $88,$54,$94,$14,$C8
        .byte $74,$24,$25,$26,$74
        .byte $93,$AA,$AB,$AA,$AB
        .byte $92,$2A,$0B,$0A,$89
        .byte $80,$80,$80,$80,$00
WinG6:
        .byte $08,$14,$14,$14,$08
        .byte $42,$45,$65,$45,$72
        .byte $32,$55,$55,$45,$32
        .byte $0D,$19,$15,$15,$09
        .byte $DD,$51,$59,$51,$5D
        .byte $10,$10,$50,$B0,$10
WinG7:
        .byte $55,$55,$77,$55,$52
        .byte $11,$11,$15,$1B,$11
        .byte $77,$52,$52,$52,$57
        .byte $22,$25,$25,$25,$72
        .byte $12,$12,$16,$1A,$12
        .byte $A4,$AA,$EA,$AA,$44
        align 256
WinG8:
        .byte $00,$00,$00,$00,$00
        .byte $45,$45,$67,$55,$62
        .byte $66,$11,$22,$44,$33
        .byte $51,$51,$71,$51,$21
        .byte $9C,$50,$58,$50,$9C
        .byte $00,$00,$00,$00,$00
WinG9:
        .byte $00,$00,$00,$00,$00
        .byte $06,$08,$08,$08,$06
        .byte $E9,$49,$4B,$4D,$E9
        .byte $75,$45,$27,$15,$72
        .byte $60,$10,$20,$40,$30
        .byte $00,$00,$00,$00,$00
;</TEXTO>
        REND
        ORG $3FC0
        RORG $FFC0
        STUBS
        REND
        ORG $3FFA
        RORG $FFFA
        .word ResetEntry
        .word ResetEntry
        .word ResetEntry
        REND

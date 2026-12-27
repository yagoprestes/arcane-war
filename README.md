# Arcane War – A Guerra dos Magos (Godot 4)

Jogo 2D de ação e plataforma em pixel art, com clima gótico de castelo.
Você é um jovem mago de combate contra a Ordem do Eclipse. São **76 fases**
em **6 mundos**, cada fase com um **chefe diferente** no final, em
**progressão**: só a Fase 1 começa liberada e vencer uma fase desbloqueia a
próxima; vencer o chefe-marco de cada mundo libera um **poder novo** e uma
**melhoria** para escolher. O progresso (fases, estrelas, recordes,
melhorias, cristais, segredos, desafios e opções) fica **salvo** entre
sessões — e save da v2/v3 migra sem perder nada.

## Jogue direto no navegador (sem baixar nada)

- **PC:** https://yagoprestes.github.io/arcane-war/
- **Celular:** https://yagoprestes.github.io/arcane-war/mobile/
  (controles de toque; vire o celular deitado. Enquanto o link `/mobile/`
  não estiver no ar, o mesmo efeito vem de
  https://yagoprestes.github.io/arcane-war/?mobile=1 — e tocar na tela no
  link do PC também liga os controles de toque.)

Cada alteração enviada para a branch `main` republica os links sozinha
(GitHub Actions + GitHub Pages). O primeiro carregamento é pesado
(~33 MB); depois fica em cache.

Os cenários são os da **imagem de referência que você enviou**, recortados
um a um (rótulos removidos) em `assets/backgrounds/`:

| Mundo | Fases | Cenário | Chefe-marco (última fase) | Poder que libera ao vencer o marco |
|---|---|---|---|---|
| 1 | 1–12 | Floresta dos Sussurros (`floresta.png`) | Aranha Demoníaca | Raio |
| 2 | 13–24 | Vila de Eldoria (`vila.png`) | Cavaleiro das Trevas | Gelo |
| 3 | 25–37 | Academia Arcana (`academia.png`) | Guardião da Academia | Explosão |
| 4 | 38–50 | Ruínas Antigas (`ruinas.png`) | Feiticeiro das Trevas | Granada |
| 5 | 51–63 | Montanhas de Drakmor (`montanhas.png`) | Serpente do Gelo | NOVA |
| 6 | 64–76 | Fortaleza do Eclipse (`fortaleza.png`) | Nyxaroth | Modo Eclipse (NG+) |

Varinha, Fogo e Luz já começam liberados (a Luz é essencial desde a
Fase 1). Na seleção (paginada por mundo), fase com **cadeado** abre vencendo
a anterior; **estrelas** (1 a 3 por fase), **recordes** de pontos e tempo,
**desafio opcional** e **segredo** de cada fase ficam salvos — motivo pra
rejogar. A lista completa dos 76 chefes vive em `scripts/level_data.gd`.

## O que tem de novo (v4.6.4) — correção de verdade do "unreachable"

- Reproduzido num navegador headless com o pacote publicado: o motor
  abortava antes do título com `alloc_static: mem null` +
  `RuntimeError: unreachable`. Não era cache.
- Causa: os atlas base64 dos sprites eram gerados em pedacinhos de
  100 caracteres concatenados com `+` — o dragão sozinho tinha
  **1.152 termos** numa expressão só (golem 766, título 1.249).
  Avaliar isso ao carregar o script estourava a pilha do WASM na
  web (no nativo passava, por isso a suíte headless não pegava).
- Correção: base64 re-fatiado em pedacos de 6.000 caracteres
  (no máximo ~21 termos por expressão) em `sprites_prontos.gd`,
  `fundos_fase.gd`, `titulo_fundo.gd` e `modelos_foto.gd`; geradores
  em `tools/` atualizados e teste de regressão na suíte travando
  concatenação profunda. Conferido abrindo o export web num
  navegador até a tela inicial aparecer.

## O que tem de novo (v4.6.3) — correção do erro "unreachable" ao abrir

- Logo após a publicação da v4.6.2, o jogo podia abrir na tela do
  motor com o erro **"unreachable"**: o navegador misturava arquivos
  em cache com o pacote novo (ou baixava o pacote no meio da
  publicação) e o motor abortava antes do título.
- Correção no carregamento web (`shell.html`): o pacote é pedido com
  a versão na URL (`index.pck?v=4.6.3`), e se o carregamento falhar
  mesmo assim, a página **tenta de novo sozinha uma vez**, furando o
  cache; se falhar outra vez, mostra aviso em português com botão
  **Recarregar**, em vez do erro cru.

## O que tem de novo (v4.6.2) — montaria, agachar e sprite em todas as criaturas

- **Montaria corrigida**: o personagem agora **senta** no hipogrifo
  (redesenhado: cabeça de águia, asas de penas batendo atrás do
  cavaleiro, sela com manta roxa e rédea), na vassoura e na moto —
  nada de ficar em pé/torto sobre a montaria nem peça solta atrás.
  Mira e tiro funcionam montado; voo pelos anéis e pouso seguros.
- **Agachar de verdade (S / seta para baixo)**: o corpo abaixa com os
  pés plantados e largura natural (não encolhe como miniatura),
  transição suave ao apertar e soltar, caixa de colisão menor para
  passar embaixo de tiro alto e evitar o olhar do basilisco.
- **Sprite pronto em TODAS as criaturas, sem exceção**: aranha,
  fantasma, cão de três cabeças, basilisco, dragão, homem-peixe
  gigante, polvo, demônio de fogo, yeti, escorpião, golem de lava e
  peixe ganharam sprite de site gratuito com licença livre comercial
  (CC0/CC-BY), animação parado/mover/atacar/apanhar — chefes também.
  Nenhuma criatura é mais só desenho em código. Créditos completos em
  `docs/CREDITOS-SPRITES.md` e na tela de Coleção.

## O que tem de novo (v4.6.1) — ataque curto + 6 modelos novos

- **Ataque curto**: o tiro normal usa só 2 quadros finais do gesto
  (~0,18s, sincronizado com o projétil, sem travar andar/mira) — a
  animação de ataque inteira, com o giro e a esfera, ficou só para
  a **NOVA**.
- **6 modelos novos** na criação (total **14**), todos CC0 do
  LuizMelo, roupa/arma diferentes de verdade: 9 Mago das Chamas
  (Evil Wizard), 10 Mago do Eclipse (Evil Wizard 2), 11 Caçadora
  da Lança (Huntress), 12 Caçadora do Arco (Huntress 2),
  13 Guerreiro Arcano (Fantasy Warrior) e 14 Cavaleira da Luz
  (Hero Knight). Save antigo mantém o modelo escolhido.

## O que tem de novo (v4.6.0) — sprites prontos gratuitos (CC0)

Mudança de estratégia: personagem e inimigos principais deixam de ser
desenho/overlay em código e passam a ser **sprites prontos animados**
de site gratuito, com licença livre para uso comercial:

- **Fonte**: packs CC0 do **LuizMelo** no itch.io (Wizard Pack,
  Evil Wizard 1/2/3, Monsters Creatures Fantasy 1/2, Fantasy Warrior,
  Hero Knight). Créditos, URLs e licenças em
  `docs/CREDITOS-SPRITES.md`; crédito também na tela de Coleção.
- **Personagem principal**: modelos 1–4 = mago animado, 5–8 = maga
  animada, 4 cores cada (recolorização por matiz). Parado, correndo,
  pulando, caindo, atacando e apanhando com animação de verdade,
  rosto limpo — acabou a mancha do overlay de expressão na prévia.
- **Inimigos com sprite pronto**: morcego, cavaleiro, esqueleto,
  cultista, bruxa do mercado/voadora, armadura oca, coruja/livro/
  águia (olho voador), espantalho (cogumelo) e lobo (goblin), além
  dos chefes cavaleiro/guardião/feiticeiro. Aranha, fantasma, cão de
  três cabeças, basilisco, dragão, homem-peixe, polvo, demônio de
  fogo, yeti, escorpião, golem de lava e peixe menor seguem em
  desenho em código nesta fatia (sem pack gratuito coerente achado).
- **Fluidez**: 1 desenho de textura por entidade; bench Xvfb sem GPU
  comparativo na mesma faixa da v4.5.2 (combate ~34,5 ms/frame,
  chefão ~34,7 ms/frame). Atlas novos: ~189 KB de PNG em base64
  (`scripts/sprites_prontos.gd`, gerado por
  `tools/gerar_sprites_prontos.py`).

## O que tem de novo (v4.5.2) — começo leve, modal de verdade e mão natural

Correção da v4.5.1 a partir do teste jogado:

- **Começo fácil, apertando aos poucos**: a Fase 1 caiu de 20 para
  **5 inimigos** no total (sem onda, sem emboscada, sem elite/mini-chefe,
  primeiro bicho longe do início e todos espaçados, ensinando andar/
  pular/atirar). Curva medida nas fases 1–6: **5, 9, 14, 18, 19, 28**
  inimigos (antes: 20, 18, 45, 57, 29, 57); emboscada dos dois lados,
  elite e mini-chefe só aparecem depois do começo do Mundo 1.
- **Modal INICIAR de verdade**: com a tela INICIAR aberta, o seletor
  atrás não responde mais — nem clique nas cartas, nem hover do mouse
  (era isso que trocava a fase atrás do modal), nem roda, setas ou
  botão de som. Fundo mais escurecido; só INICIAR/VOLTAR (ou
  Enter/Espaço/Esc) funcionam.
- **Mão natural**: o personagem não fica mais o tempo todo com a mão
  levantada. Parado ou correndo sem atirar, a varinha fica baixa ao
  lado do corpo (balançando na corrida); a mão levanta só ao mirar/
  atirar/usar poder e desce sozinha ~1s depois — no PC e no celular
  (sem dedo na mira, mão baixa).

## O que tem de novo (v4.5.1) — correção: personagem, fluidez, fundos e inimigos

Correção da v4.5.0 a partir do teste jogado:

- **Personagem consertado**: o recorte do braço era estreito demais e
  deixava manga/cauda da varinha no corpo — ao girar a mira, o pedaço
  flutuava longe do mago e a gema ficava fora da varinha. Agora o braço
  (manga inteira + mão + varinha) gira em torno do ombro real da foto,
  a gema fica no centro do cristal de cada um dos 8 modelos, o corpo é
  desenhado inteiro (sem fatias cisalhando chapéu/capa) e o andar casa
  com a velocidade (pé plantando sem deslizar).
- **Fluidez primeiro**: cache da animação de fundo por fase, menos
  partículas de fundo/título/seleção, texto das cartas sem contorno
  duplo, qualidade automática reagindo mais rápido e silhueta de
  inimigo desligada no modo leve. Nada de conteúdo removido.
- **76 fundos desenhados** (não recorte de foto): as imagens enviadas
  eram referência de tema; cada fundo é arte desenhada em código
  (`tools/gerar_fundos_fase.py`), 12 bases de cena com elemento-herói
  do tema, paleta/clima por fase, chão de side-scroller e animação
  ambiente mantida.
- **Todos os inimigos redesenhados** (`scripts/inimigos_arte.gd`), com
  cores coerentes (cão de três cabeças preto/marrom de olhos de fogo,
  lobo cinza/marrom com musgo discreto, bruxa voadora caprichada) e
  **distribuição por estreia**: Fase 1 só aranha e morcego em pouca
  quantidade; cada criatura estreia na fase certa, elite só da Fase 5
  e mini-chefe só da Fase 7.

## O que tem de novo (v4.5.0) — personagem vivo, 76 cenários, HUD e interfaces novas

**Personagem principal animado de verdade** (os 8 modelos continuam sendo
as fotos exatas): expressão viva (pisca, olhar segue a mira, esforço ao
atirar, dor ao apanhar, susto, alegria ao pegar item/vencer), braço e
mão segurando a varinha girando com a mira (magia nasce na gema em
qualquer ângulo, uma varinha só), pernas/pés alternando no ciclo de
corrida, poses de pulo/queda/pouso, capa/cabelo balançando, poeira e
recuo ao atirar.

**76 fases com cenário próprio**: os 5 pôsteres de cenários enviados
viraram fundo de cada fase (tabela fase→fundo em
`tools/gerar_fundos_fase.py`), limpos do personagem e da barra de vida
desenhados nos painéis — só o cenário. Fases 41/42 são **submersas**
(bolhas, movimento flutuante) com o **Homem-Peixe Gigante** de chefe
(Rei do Lago Negro; fraqueza: Raio), além de Polvo do Lago Profundo
(Fase 39) e Demônio da Ponte de Lava (Fase 65, fraqueza: Gelo).
**Hipogrifo** montável nas Fases 3, 9, 51 e 58.

**HUD medieval arcade**: retrato do modelo em moldura dourada, barra de
vida vermelha com dragãozinho (cheia brilhando, danificada com
rachadura, crítica pulsando com batimento e fogo, escudo dourado-azul),
mana azul com poção e estrelas, corações/vidas, barra de chefe larga
com caveira de chifres, marcador de fúria e ABERTO. **Controles mobile**
no mesmo estilo: cruz dourada com gema azul, TIRO vermelho, PULO de bota
alada, DASH de escudo alado (esquiva nova, também no Shift do PC),
NOVA, GRANADA e TROCAR poder.

**Título e seleção novos**: interface do título animada (bruxas na lua,
estrelas, janelas tremulando, estandarte, partículas — sem placa de
status) e seleção com cartas ornamentadas; ao selecionar uma carta, o
**fundo grande muda para o cenário daquela fase**; clicar abre a tela
**INICIAR** (nome, chefão, recorde) e o botão grande entra na fase.

**Modo testador**: todas as 76 fases e poderes liberados sem apagar nem
falsificar o progresso — ative com `?teste=1` no link (também
`/mobile/?teste=1`), tecla **F9**, digitando **TESTE** no título/seleção
ou em Opções → Modo testador. Fluidez: câmera suave com lookahead,
buffer de tiro/pulo e coyote time, fundos otimizados e decodificação
preguiçosa com cache. **Alcance definido por poder** (Varinha 560
médio, Fogo 430 curto, Luz 680 longo, Raio 780 longo, Gelo 540 médio,
Explosão 480 curto, Granada 700 em arco, NOVA 520 em área): o projétil
desvanece no fim do alcance, com ponto final discreto na mira.
**Todos os 76 fundos animados** em código combinando com o cenário
(vagalumes, bolhas, brasas, neve, chuva com relâmpago, tochas,
bandeiras, fumaça, estrelas, criatura distante), com orçamento de
partículas por qualidade. **Fases mais longas**: marcos de mundo,
voo/montaria, submersas e finais ganharam um trecho novo inteiro
(chao, plataformas, encontros, onda, checkpoint e suprimento no meio);
largura média 4.566 → 5.443px, 22 fases longas, 35 médias, 19 curtas,
Fase 76 com 8.680px.

## O que tinha de novo (v4.4.0) — desafio de verdade, criaturas novas, dificuldade, idiomas e 8 modelos

Rebalanceamento sério depois do teste jogando: o loop "mata uns bichos,
pega a vassoura, chefão fácil" acabou. Medido com `tools/diag_balance.gd`
(modelo: 55% dos tiros acertando, 65% do tempo em janela útil no chefão):
chefão da Fase 1 caía em ~10s e agora leva ~25s; inimigos por fase
13,7 → 35,3 (encontros combinados, emboscadas dos dois lados, elites com
coroa dourada, mini-chefe no meio de várias fases, defesa opcional com
recompensa); cura por fase 220 → ~73; vassoura em 76/76 fases → voo
(vassoura ou **Moto Voadora** com item no sidecar) só em 24/76 fases,
escondido no alto, com anéis, obstáculos e voadores — não pula a fase.
Chefão se defende em perseguição (dano reduzido), emenda ataques em
cadeia na fúria, chama reforços das criaturas do mundo e a janela
**ABERTO!** ficou um pouco menor; telegrafo continua justo. Munição curta
e recargas maiores obrigam a trocar de poder e mirar; a NOVA começa
zerada e é conquistada. Estruturas variam por fase: emboscada,
plataformas com atiradores, mini-chefe, defesa, subida, ponte, sala de
ondas opcional e caçada de elites. Avanço continua livre (sem trava de
matar todos), checkpoint justo, chuva + relâmpago e performance da
v4.3.0 mantidos.

**Criaturas novas** (desenhadas em código, textura cacheada, fraqueza
clara de cada uma): Floresta — Lobo de Musgo (investe em matilha; fraco
a Fogo), Coruja do Eclipse (mergulha; Luz) e Bruxa Voadora; Vila —
Bruxa do Mercado (poção em arco; Raio), Espantalho (teletransporta;
Fogo) e Bruxa Voadora; Academia — Livro Voador (páginas; Fogo),
Armadura Oca (gira a espada, resiste à Varinha; Explosão) e Basilisco;
Ruínas — Esqueleto (se monta de novo uma vez, exceto Luz/área; Luz),
Escorpião de Ouro (enterra e surge, só área acerta enterrado; Explosão)
e Basilisco; Montanhas — Yeti (bola de neve; Fogo), Águia de Gelo
(rasante; Raio) e Dragão; Fortaleza — Cultista (invoca, bater
interrompe; Luz), Golem de Lava (rastro de fogo, resiste a Fogo; Gelo),
**Cão de Três Cabeças** (morde/investe, cospe fogo e uiva chamando
reforço), Bruxa Voadora e Dragão. Destaques pedidos: **Basilisco** com
olhar petrificante telegrafado (vire de costas ou agache para evitar),
**Dragão** de verdade voando com rasante e baforada que deixa o chão
pegando fogo (também como chefe, com janela ABERTO depois da baforada)
e **Bruxa Voadora** feia na vassoura (nariz grande, verruga, chapéu
torto), que mergulha, cospe poção roxa, foge quando apanha e volta
rindo. Aranha, morcego, fantasma e cavaleiro com **BLOQUEIO** continuam;
Luz espanta aranha/fantasma e gelo não congela fantasma.

**Dificuldade ao iniciar:** na primeira vez o jogo pede **FÁCIL**
(vida 120, bichos 72% HP, dano recebido 65%, mais cura, pontos x0,8),
**MÉDIO** (o padrão desafiador) ou **DIFÍCIL** (bichos 135% HP, dano
135%, pouca cura, pontos x1,6, telegrafo e ABERTO continuam). Troca no
título/opções sem perder progresso; a HUD mostra a dificuldade e a
seleção marca com F/M/D em qual dificuldade a estrela foi conquistada.
Save antigo carrega em MÉDIO.

**Idiomas:** **PORTUGUÊS, ENGLISH e ESPAÑOL** no título/opções,
aplicados na hora e salvos — interface inteira traduzida (menus, criar
personagem, HUD, pausa, vitória, cartas, placas, poderes, BLOQUEIO/
ABERTO e equivalentes, fases/chefes/criaturas). Save antigo em português.

**Personagem novo:** o mago antigo saiu do jogo de vez. São **8 modelos**
com a **foto exata** das imagens geradas (recortadas com transparência,
320px, PNG quantizado embutido em base64 em `scripts/modelos_foto.gd`,
~239 KB no total): 1 Mago Azul Clássico, 2 Mago Vermelho de Capuz,
3 Mago Roxo Arcano, 4 Mago de Armadura e Coroa, 5 Maga Azul Clássica,
6 Maga Vermelha de Capuz, 7 Maga Roxa Arcana e 8 Maga de Armadura e
Coroa. Na criação escolhe o modelo e a cor da gema/efeito; a prévia
mostra a foto grande e no tamanho real da fase. A **varinha da foto é a
única varinha** e **toda magia nasce na gema dela** (posição calculada
por modelo, espelhada ao virar); o braço da foto não gira com a mira —
o projétil sai da gema na direção do cursor. Animação procedural por
cima (bob, squash/stretch, inclinação). Save sem modelo entra no
Modelo 1, sem perder progresso.

**Itens coletáveis:** poção de vida, cristal de energia (NOVA), escudo
temporário (absorve um golpe), munição e cristais — nas fases, nos
trechos de voo e como recompensa de elite/mini-chefe/defesa. A Moto
Voadora vem com poção no sidecar. Item é recompensa conquistada, não
cura infinita.

## O que tem de novo (v4.3.0) — performance + chuva com relâmpago

Correção de FPS sem remover conteúdo (76 fases/chefes, criar
personagem, vassoura, som e progresso continuam): texto com contorno
nativo (2 desenhos em vez de 6), vassoura detalhada cacheada como
textura (1 desenho em vez de ~85), contorno de sprite por silhueta
cacheada, fundo só com os ladrilhos visíveis e sem véus translúcidos
de tela cheia (horário/contraste viraram tinta do fundo), vinheta só
nas bordas, chão/plataformas desenhados só na faixa visível,
partículas com teto e rastros com taxa por tempo, música dos mundos
gerada aos poucos entre frames (sem congelar ~0,9s ao trocar de
mundo; pré-gera os temas em segundo plano) e renderização em
resolução fixa 1152×648 escalada (não renderiza em 2×/3× no celular).
Nova opção **Qualidade (FPS)** em OPÇÕES: AUTOMÁTICA (padrão; se o
frame médio ficar alto, efeitos ficam leves — a chuva continua, só
mais barata), ALTA ou LEVE. Medição local (Xvfb, renderizador de
software llvmpipe, sem GPU — no navegador com GPU tende a ser bem
mais rápido): título 35→41 FPS, criar personagem 16→27, seleção
20→30, fase em combate 25→31, chefão 17→28, voo de vassoura ~34 e
chuva+relâmpago ~32 FPS médios (`tools/bench_fps.gd`).

E a chuva ganhou **relâmpago**: nas fases de chuva, a cada 4,5–11s
um raio ramificado risca o céu com clarão de luz e **trovão**
procedural atrasado (distância), sem strobo e sem atrapalhar a
leitura do combate. Quem ligou **Reduzir flash** nas opções recebe
clarão bem mais fraco. Efeito barato: só desenha durante ~0,3s.

## O que tem de novo (v4.2.0) — crie seu mago + vassoura refeita

Na tela de início, o menu **CRIAR PERSONAGEM** (depois vira **MEU
PERSONAGEM**) deixa você montar o seu mago: **nome** (digite ou aperte
SORTEAR), cor do **manto**, do **chapéu**, tom de **pele**, cor do
**cabelo**, cor da **gema da varinha** e um **acessório** (cachecol,
estrela no chapéu, cinto dourado ou pena mágica). A prévia grande anima
e mostra também o tamanho real na fase; botões **ALEATÓRIO** e
**CLÁSSICO** ajudam. O personagem aparece nas fases com as cores
escolhidas (recolorização em runtime do sprite, sem arquivo novo), o
nome aparece na HUD e na tela de vitória, e tudo fica salvo **só neste
aparelho/navegador** — nada é enviado para servidor. Quem já jogava
continua com o visual padrão e pode criar quando quiser; o JOGAR nunca
fica travado atrás da criação.

A **vassoura voadora foi refeita** desenhada em código: cerdas em leque
com fios individuais balançando, amarração carmesim com listras
douradas, cabo de madeira com veios e nó, assento de couro com estribo,
fitas roxas ondulando e gema brilhante na ponta (na cor da gema do seu
personagem!). Esperando coleta ela flutua com halo e faíscas; voando,
inclina com a subida/descida e solta rastro mágico das cerdas. O tempo
de voo virou mini-vassoura + barrinha na HUD.

O estudo de personagens de pixel art que guiou as paletas, os
acessórios e a leitura está em `docs/ESTUDO-PERSONAGENS.md`.

## O que tem de novo (v4.1.0) — chefe de escudo bloqueia: BLOQUEIO!

Você perguntou por que o segundo chefe (Coruja do Eclipse Menor, um
cavaleiro) não bloqueava com o escudo. Agora bloqueia — e não só ele:
**18 dos 76 chefes são chefes de escudo** (os 12 de sprite de cavaleiro,
incluindo o Cavaleiro das Trevas, marco da Vila, e os 6 com acessório de
armadura, que ganham escudo desenhado em código). Enquanto persegue, com
o escudo erguido na frente, ele barra tiro frontal mostrando **BLOQUEIO**
na tela, com faísca e som de escudo — igual ao cavaleiro comum.

Como furar (contra-jogo justo, sem trava): acerte **pelas costas** ou
**por cima**; no **telegrafo**, no ataque e principalmente na janela
**ABERTO!** ele baixa o escudo (o escudo some da tela = pode bater, dano
x1,5 no ABERTO); **explosão, granada e NOVA** (dano de área) furam o
bloqueio de frente. Chefe de escudo tem 10% menos vida para não virar
esponja. Chefe sem escudo (aranha, serpente etc.) continua sem bloquear.

## O que tem de novo (v4.0.0) — 76 fases, 76 chefes

Você pediu *"mais 70 fases bem feitas com chefes diferentes"* e *"dá o teu
máximo"*. A v4 entrega **76 fases** (as 6 missões viraram os marcos dos 6
mundos, com 70 fases novas entre elas), cada uma com chefe de nome, visual
e padrão de ataque próprios.

**Como as 70 foram construídas (honestidade):** geração **curada e
determinística**, não sorteio preguiçoso nem 70 desenhos 100% à mão. São
**10 templates de fase desenhados à mão** (clássica, escadaria, buracos,
torres, vale, zigzag, ponte longa, arena aberta, subida, fortaleza longa)
em rotação que nunca repete vizinho, combinados com parâmetros por fase:
elemento do mundo, tinta do fundo, clima (chuva/neve/folhas/brasas/
estrelas/névoa), horário, mistura de inimigos e dificuldade crescente.
Semente fixa por fase: todo jogador joga a mesma fase, e o teste automático
percorre **as 76 uma a uma** (buracos puláveis, chefe, vitória, desbloqueio).
O limite real sem arte nova: fases do mesmo template compartilham o esqueleto
(mitigado por cenário/tinta/clima/elemento/inimigos/chefe) e os chefes reusam
os 6 sprites com tinta + acessório desenhado em código (chifres, coroa, asas,
aura, cristais, armadura, olhos, cauda) — são 76 combinações distintas.

- **Cada mundo tem elemento próprio**: teia que desacelera (Floresta),
  telhados (Vila), runa trampolim (Academia), espinhos (Ruínas),
  gelo/vento (Montanhas), lava (Fortaleza).
- **Segredo de verdade**: visível desde o início atrás de uma grade, alavanca
  depois do meio da fase, portal de retorno — registrado na Coleção.
- **Respiro pré-chefão** com fogueira, cura e checkpoint; **placa sala-aula**
  ensinando o poder novo e o elemento de cada mundo.
- **Ondas roteirizadas** por posição (sem trava de matar todos), inimigos com
  comportamento próprio: aranha prepara e salta, morcego mergulha, fantasma
  some e reaparece a distância justa, cavaleiro bloqueia (**BLOQUEIO**) e
  investe.
- **Chefes com repertório de 8 movimentos** (salto mirado, investida, cuspe,
  reforços limitados, teleporte, onda no chão, chuva de projéteis, rajada),
  padrão cíclico próprio de 3–4 por chefe, telegrafo justo, janela **ABERTO!**
  (dano x1,5) e fúria que acelera sem trocar o padrão.
- **Som em camadas por mundo e intensidade**: 6 temas musicais (um por mundo)
  × exploração/combate/chefão com crossfade, 55 efeitos procedurais, jingles
  de vitória/derrota/chefe derrotado — tudo em código, sem arquivo de áudio.
- **Opções e acessibilidade**: tamanho de interface, contraste alto, reduzir
  shake/flash, personalização do toque (opacidade, tamanho, lados
  invertidos), volumes de música/efeitos — tudo salvo.
- **Coleção**: estrelas (228 no total), segredos, desafios, cristais,
  progresso por mundo, poderes e melhorias numa tela só.
- **Modo Eclipse (NG+)**: ao vencer a Fase 76, rejogue com inimigos mais
  fortes e pontos em dobro.
- **Animação procedural**: capa ondulando, varinha mirando, piscar,
  afterimage, chefes com pose por estado (telegrafo/ataque/ABERTO/fúria).

## O que tinha na v3.0.0 — interface primeiro

Você testou a v2 e disse que *"o jogo agora é mais questão de interface"*.
A gente estudou jogos famosos de pixel art (interface/HUD, legibilidade,
animação, game feel, fases, chefões e touch) e aplicou o estudo — o resumo
completo, com fontes e o que entrou de cada princípio, está em
[docs/ESTUDO-PIXEL-ART.md](docs/ESTUDO-PIXEL-ART.md).

- **Kit visual único**: todas as telas (HUD, título, seleção, pausa, vitória,
  game over, cartas, ajuda) usam a mesma placa escura com borda dourada e
  losangos nos cantos. Cor com significado fixo: vermelho = perigo, dourado =
  recompensa/seleção, ciano = cristal/interativo, verde = cura.
- **HUD com hierarquia**: vida é a barra maior, com marcas a cada 10% e
  *ghost damage* (o pedaço pálido mostra o tamanho do golpe antes de drenar);
  vidas como corações; NOVA menor e subordinada, pulsando dourada quando
  pronta; pontos/tempo/cristais compactos num canto, pulsando ao coletar;
  combo contextual com escala ao subir e barra de decaimento; centro livre.
- **Barrinha com ícone por poder**: varinha/estrela, chama, sol (Luz), raio,
  floco de gelo, explosão, granada e anel da NOVA — distinguíveis até sem
  cor. Selecionado elevado e brilhando, bloqueado com cadeado + "Missão N",
  toast com o nome ao trocar. No celular a barrinha foi para o **topo-centro**,
  fora dos polegares.
- **Chefão mais justo**: barra em placa com nome, ghost damage, marcador de
  50% e "⚠ FÚRIA" com ícone e texto; telegrafo com a zona **enchendo**
  conforme o golpe aproxima; depois do ataque ele fica **ABERTO!** por ~0,9 s
  com dano aumentado (x1,5) — desviar bem tem prêmio.
- **Seleção como mapa**: trilha ligando as 6 missões, vencida com estrelas e
  recorde, atual pulsando com selo, bloqueada com cadeado + "Vença a
  Missão N" e rodapé dizendo chefão e poder que a missão libera.
- **Vitória com checklist das estrelas**: o que conseguiu e o que faltou, com
  número ("faltaram 4 cristais"). **Cartas** com ícone, categoria e número em
  destaque, sempre 1 ofensiva + 1 mobilidade/defesa + 1 livre, sem carta
  morta (nada de melhoria de NOVA antes de desbloquear).
- **Leitura do jogo**: sombra blob sob jogador/inimigos/chefão, contorno
  escuro atrás dos sprites, gema da varinha com a cor do poder (cinza em
  recarga, dourada pulsante com NOVA cheia), projétil inimigo grande
  vermelho/magenta com núcleo branco e pulso, seu tiro alongado na direção,
  vinheta sutil e vinheta vermelha pulsante com vida baixa.
- **Animação e feel**: squash/stretch no pulo/pouso/dano, inclinação ao
  correr, respiração no idle, rastro da capa, afterimage no pulo duplo e na
  vassoura, shake por trauma (tiro é só kick de câmera; shake grande em dano,
  granada e chefão), transições curtas e banners de missão/chefão.
- **Celular**: PULO maior com área de toque generosa, controles mais
  transparentes quando parados, joysticks flutuantes mantidos e mira
  assistida suave (magnetismo leve para inimigo próximo no cone da mira).

Save antigo continua carregando. Limitações honestas da v3: toque real em
celular físico e som audível no navegador ainda precisam do seu teste; o
redesenho de fase por missão (salas-aula, respiro pré-chefão, segredos
visíveis desde o início) ficou registrado no estudo como próximo passo,
porque exige arte/fase nova.

## O que tinha na v2.0.0

- **Progressão com bloqueios**: missões, poderes e melhorias destravam
  vencendo; save automático no navegador.
- **Som de verdade**: efeitos e música gerados em código
  (`scripts/som.gd`, sem nenhum arquivo de áudio). Botão **SOM** na tela
  ou tecla **M** para mutar.
- **Impacto**: tremida de tela, números de dano, acerto crítico,
  partículas, hit-stop em explosão/NOVA.
- **Combo**: acertos e mortes seguidas sobem o combo e multiplicam os
  pontos (até x3). Tomar dano zera o combo!
- **Cristais**: 21 por missão (20 + 1 **segredo** escondido fora do
  caminho), enchem o medidor da NOVA e contam para a estrela de coleta.
- **Melhorias**: ao vencer uma missão pela primeira vez, escolha 1 entre
  3 cartas (vida, dano, pulo duplo, regeneração, NOVA suprema,
  velocidade, crítico). Ficam salvas para sempre.
- **Chefões com padrão**: ataques **telegrafados** (círculo vermelho =
  onde vai cair, linha = investida, boca brilhando = cuspe), **fúria**
  abaixo de 50% de vida (mais rápido e agressivo), barra com nome.
- **Celular**: joystick esquerdo anda, joystick direito mira e atira,
  botão **PULO**, barrinha tocável, pausa e som na tela. Menus por toque.
- **Ritmo**: morte e retry rápidos (botão ou tecla **R**), checkpoint
  cura +20, pausa com os controles escritos, dicas na Missão 1.

Detalhes que você pediu e continuam: mira no cursor, texto **BLOQUEIO**
quando o escudo do cavaleiro ou do chefe de escudo barra seu tiro de
frente (acerte por trás, por cima ou na janela ABERTO!), **sem trava de matar todos** para avançar, buracos pequenos
com ponte, fantasmas que atravessam obstáculos, vassoura voadora e
chefões com sprite próprio. A magia de **Luz espanta aranhas e
fantasmas**; gelo só deixa lento (não congela fantasma).

## Controles

### PC

| Ação | Tecla / mouse |
|---|---|
| Andar | **A/D** ou setas ←/→ |
| Pular | **Espaço**, W ou ↑ |
| Agachar | **S** ou ↓ |
| Mirar | **Mouse** (a mira segue o cursor) |
| Atirar | **Botão esquerdo do mouse** (segurar atira) ou tecla **J** |
| Trocar de poder | **1 a 8**, **Q/E**, roda do mouse ou clique na barrinha |
| Golpe especial (NOVA) | Poder **8**, com o medidor em 100% |
| Voar na vassoura | Pegue a vassoura na fase; **W/S** sobe e desce |
| Pausar | **Esc** ou **P** |
| Som ligado/desligado | **M** ou botão SOM |
| Tentar de novo (game over) | **R** |

### Celular (link `/mobile/`)

| Ação | Toque |
|---|---|
| Andar | Joystick esquerdo (arrastar) |
| Mirar e atirar | Joystick direito (arrastar na direção; atira sozinho) |
| Pular | Botão **PULO** |
| Trocar de poder | Toque na barrinha de poderes (topo da tela) |
| Pausar / som | Botões no canto superior direito |
| Voar na vassoura | Joystick esquerdo para cima/baixo |

## A barrinha de poderes

1. **Varinha** – tiro rápido, munição infinita (desde o início)
2. **Fogo** – dano alto (desde o início)
3. **Luz** – feixe dourado que **espanta aranhas e fantasmas** (desde o início)
4. **Raio** – rápido e atravessa inimigos (vença o marco do Mundo 1)
5. **Gelo** – deixa o inimigo lento (vença o marco do Mundo 2)
6. **Explosão** – dano em área (vença o marco do Mundo 3)
7. **Granada** – arco com explosão grande (vença o marco do Mundo 4)
8. **NOVA** – golpe especial que limpa a tela (vença o marco do Mundo 5;
   medidor enche com acertos, mortes e cristais)

## Como abrir no Godot (para desenvolver)

1. Baixe o **Godot 4** grátis em https://godotengine.org/download
   (versão "Standard", não precisa da .NET/C#).
2. No Godot, clique em **Importar**, selecione o `project.godot` desta
   pasta e confirme.
3. Aperte **Play** (▶ ou **F5**), clique em **JOGAR** e escolha a missão.

## Como editar (você é o dono do jogo)

- `scripts/main.gd` – o jogo inteiro: jogador, inimigos, chefões com
  telegrafo, HUD, menus, toque, save e progressão. Comentado em português.
- `scripts/som.gd` – efeitos e música procedurais. Mude frequências e
  durações para trocar os sons; a trilha é um arpejo original.
- `scripts/powers.gd` – a barrinha de poderes (nome, cor, dano, munição
  e em qual missão cada um desbloqueia).
- `scripts/level_data.gd` – os 6 mundos e as 76 fases: templates de desenho,
  parâmetros por fase, os 76 chefes (nome, sprite, tinta, acessório, padrão
  de ataques) e a documentação da geração curada no cabeçalho do arquivo.
- `assets/sprites/` e `assets/backgrounds/` – os PNGs pixel art.
- `tools/generate_sprites.py` – o script que desenha os sprites.
- `tools/teste_v4.gd` – teste headless da v4 (60 verificações, incluindo as
  **76 fases uma a uma**: travessia, chefe, vitória, desbloqueio, save
  antigo/novo, opções e touch). `tools/teste_v3.gd` é o da v3.
- `tools/capturas_v4.gd` – capturas reais das telas e de cada mundo para
  conferir (a v3 é `tools/capturas_v3.gd`).
- `docs/ESTUDO-PIXEL-ART.md` – o estudo de pixel art que guiou a v3.

## Física

- **Movimento com aceleração e atrito**; na Missão 5 o **gelo escorrega**
  e o **vento das Montanhas** empurra, com neve voando.
- **Pulo com sensação**: sobe leve, paira no topo, cai mais rápido;
  soltar corta a subida. Coyote time, buffer e poeira inclusos.
- **Knockback** nos dois sentidos; **corpos voam girando** e quicam.
- **Granada em arco** que quica uma vez antes de explodir.
- **Plataformas altas cedem**: tremem e quebram após ~1 segundo em cima.

## Limitações honestas desta versão

- As 76 fases nascem de 10 templates desenhados à mão + curadoria por fase
  (ver v4 acima): fases do mesmo template compartilham o esqueleto. Desenho
  100% único por fase e sprites novos por chefe exigem arte nova — é o
  limite real do que dá para fazer só em código.
- Os cenários são recortes da imagem de referência (parallax simples,
  sem camadas separadas; pode ter uma emendinha no canto superior esquerdo).
- Os sprites são pixel art desenhada por código: originais, mas você pode
  trocar pelos seus desenhos mantendo os nomes dos arquivos.
- O save fica no navegador/aparelho onde você jogou (PC e celular têm
  progressos separados).



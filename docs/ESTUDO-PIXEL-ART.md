# Estudo de pixel art — o que aprendemos e o que entrou na v3.0.0

> Hiago, você testou a v2.0.0 e disse: *"o jogo agora é mais questão de
> interface"*. Você tinha razão. Então a gente estudou como os jogos famosos
> de pixel art resolvem interface, leitura, animação, sensação de impacto,
> fases, chefões e controles de celular — e aplicou no Arcane War.
> Este documento é o resumo desse estudo, tema por tema: o princípio
> aprendido, de onde veio e como entrou no jogo (ou por que ficou como
> próximo passo).

## Honestidade sobre as fontes (leia isto primeiro)

- A ferramenta de pesquisa profunda (`deep_research`) **não estava disponível**
  nesta sessão. A pesquisa foi feita com busca na web, lendo artigos, guias,
  análises de UI/UX, manuais, entrevistas, transcrições/resumos e páginas que
  descrevem telas dos jogos.
- **Nenhum vídeo foi assistido inteiro.** Quando um vídeo aparece nas fontes
  (talks de GDC, "The Art of Screenshake", vídeos sobre Celeste etc.), ele foi
  usado pelo **título, descrição e/ou transcrição parcial** acessível — nunca
  como se tivesse sido assistido.
- Parte das fontes são **análises de terceiros** (não os desenvolvedores
  falando). Onde a fonte é primária (dev falando do próprio jogo, manual
  oficial, entrevista), isso está marcado nas notas originais. Números de
  ajuste (tempos, pixels) são pontos de partida, não verdades.
- **Nada foi copiado**: nenhuma arte, nome, personagem ou asset de outro jogo.
  Só princípios de design, aplicados com desenho em código sobre os cenários
  da sua imagem e os sprites que já existiam.

Jogos e referências estudados: Castlevania: Symphony of the Night, Celeste,
Dead Cells, Blasphemous, Shovel Knight, Katana Zero, Hyper Light Drifter,
Owlboy, Terraria, Hollow Knight, Hades, Slay the Spire, Vampire Survivors,
Enter the Gungeon, Downwell, Nuclear Throne, Risk of Rain e Mega Man.
A lista completa de links está no fim deste documento.

---

## 1. Interface e HUD: ler de relance, sem tirar o olho da ameaça

**Princípio.** HUD bom se lê em ~200 ms. A informação tem três andares:
(1) crítico e sempre visível — vida e o recurso que decide o próximo tiro;
(2) contextual — combo, cristais e nome do poder aparecem quando mudam e
depois aquietam; (3) ambiente — pontuação total, estrelas e progresso moram
na pausa, no mapa e na tela de vitória. Hollow Knight é o extremo (três
formas num canto e nada mais); Dead Cells e Terraria são o aviso contrário
(HUD gigante vira arquivo para auditar, não leitura durante a luta). E a
crítica clássica a Symphony of the Night: a maior barra da tela era a de
magia, não a de vida — hierarquia invertida.

**Aplicado na v3:**
- **Kit visual único em código**: uma função de painel (placa escura
  semi-transparente, borda dourada fina, losangos nos cantos) usada no HUD,
  título, seleção, pausa, vitória, game over, cartas e ajuda. Um estilo só =
  parece um jogo só, não telas coladas (lição de Blasphemous/Slay the Spire:
  ornamentação na borda, miolo calmo).
- **Paleta com significado fixo**: vermelho só para perigo, dourado para
  recompensa/seleção, ciano para interativo/cristal, verde para cura
  (Downwell e Terraria: cor reservada é o manual de regras).
- **Vida é a barra maior**, com marcas a cada 10% (a barra vira régua) e
  **ghost damage**: ao apanhar, a barra cai na hora e um pedaço pálido fica
  marcando o tamanho do golpe antes de drenar. Vale para você e para o
  chefão — é assim que se sente que o poder novo bateu forte.
- Vidas viraram **corações desenhados**; o medidor da NOVA ficou menor e
  subordinado (pulsa dourado quando está pronto); nome da missão discreto.
- Pontos/tempo/cristais compactos num canto, **pulsando ao coletar**;
  combo só existe enquanto está vivo, com escala ao subir e barrinha de
  decaimento que avermelha no fim. Centro da tela livre.
- Texto sempre sobre placa ou com contorno forte, escala de tamanhos
  consistente, nada miúdo demais.

## 2. A barrinha de poderes: ícone antes de cor

**Princípio.** Ícone para o que se lê em movimento; texto para o que se decide
parado (Hyper Light Drifter foi ao extremo sem texto e pagou com ambiguidade;
Terraria mostra o nome do item ao selecionar e ensina o vocabulário). Cada
poder precisa de **silhueta própria**, distinguível até em preto e branco —
cor sozinha falha para quem tem daltonismo e na visão periférica
(Slay the Spire codifica tipo de carta na forma da moldura, não na cor).

**Aplicado na v3:** cada poder ganhou ícone desenhado em código com forma
própria — varinha com estrela, chama, sol com raios (Luz), raio em zigue-zague,
floco de gelo, explosão estrelada, granada redonda com pino e anel da NOVA.
O selecionado sobe e brilha com borda dourada; munição legível (vermelha
quando zera); bloqueado mostra cadeado + "Missão N" (existe, está fechado,
abre vencendo aquela missão); ao trocar, um **toast** mostra ícone + nome por
1,2 s. No celular a barrinha saiu debaixo dos polegares e foi para o
**topo-centro**, menor, com toque funcionando igual.

## 3. Telas: título, mapa, pausa, vitória, cartas

**Princípios.** Título é a tela mais visitada: uma ação dominante óbvia,
progresso como convite (Hollow Knight/Celeste mostram % e estatísticas como
troféu). Mapa de fases é promessa de progresso visível: Shovel Knight usa
névoa que recua; cadeado bom diz "existe, está fechado, abre vencendo X".
Pausa é onde mora tudo que saiu do HUD, a um clique, sem peregrinação
(Blasphemous é o contra-exemplo). Escolha de recompensa vencedora é
**1 de 3 comparável num olhar**: ícone grande → nome → uma frase → número
antes/depois → categoria por forma e rótulo (Hades, Vampire Survivors,
Slay the Spire). E progressão viciante deixa sempre um "quase" visível:
estrela faltando com número, recorde batível por pouco.

**Aplicado na v3:**
- **Título** com camadas e sombra dourada, brilho pulsante sutil, menu com
  deslize/brilho/losango no item focado, placa de progresso e v3.0.0.
- **Seleção como mapa de progresso**: trilha pontilhada ligando as 6 missões
  (acesa até onde você já foi), vencida com estrelas + recorde + "✓ vencida",
  atual pulsando com selo **ATUAL**, bloqueada dessaturada com cadeado +
  "Vença a Missão N". Rodapé de foco diz o chefão e o poder que a missão
  libera. Clique, toque e teclas 1–6 continuam.
- **Pausa** com o kit visual, ficha da missão (pontos/cristais) e controles
  escritos numa tela só.
- **Vitória com checklist das estrelas**: o que você conseguiu (✓) e o que
  faltou (✗ com o número — "faltaram 4 cristais"), para o "quase" puxar o
  replay. Botão vira "ESCOLHER MELHORIA" quando há carta esperando.
- **Cartas de melhoria** com ícone desenhado por melhoria, categoria com
  rótulo (OFENSIVA/MOBILIDADE/DEFESA) e número em destaque (+18%, +30...).
  A escolha é garantida sem carta morta: **1 ofensiva + 1 mobilidade/defesa +
  1 livre**, e nunca melhoria de NOVA antes de a NOVA desbloquear.
- **Transições curtas** (fade de ~0,25 s) entre telas, **banner** com o nome
  da missão ao começar e banner do chefão ao ativar a arena.

## 4. Legibilidade de pixel art: quem é quem sobre qualquer fundo

**Princípio.** Se não lê como silhueta de uma cor só no tamanho real, nenhum
sombreamento salva (ordem clássica: silhueta → detalhe → animação; a
Game Kitchen, de Blasphemous, testava o sprite sobre cenas reais antes de
animar). Quem você controla e o que pode te matar precisam vencer o fundo
sempre: contorno, sombra de contato, brilho reservado e fundo sob controle.
Enter the Gungeon descartou um nível claro porque a bala inimiga sumia nele:
projétil inimigo tem que ser **grande, branco/vermelho e inconfundível**.
Celeste põe o HUD no corpo: a cor do cabelo diz se o dash está pronto.

**Aplicado na v3 (sem tocar nos seus cenários nem criar arte nova):**
- **Sombra blob** sob jogador, inimigos e chefão (encolhe com a altura —
  ajuda a julgar onde vai pousar).
- **Contorno escuro** desenhado atrás dos sprites (cópias deslocadas em
  silhueta), separando personagem e inimigos de qualquer cenário.
- **Gema da varinha como HUD no corpo**: cor do poder selecionado, cinza em
  recarga, dourado pulsante com a NOVA cheia.
- **Projétil inimigo** grande, vermelho/magenta, núcleo branco e pulso —
  nunca verde, nunca da cor do seu tiro. **Seu tiro** é alongado na direção
  (forma diferente = significado diferente).
- **Vinheta sutil** empurrando o olho para o centro e **vinheta vermelha
  pulsante** com vida baixa (perigo na periferia, sem texto).

## 5. Animação e game feel: empilhar micro-feedbacks

**Princípio.** Animação boa é timing, não quantidade de frames (Dead Cells:
poses-chave + VFX carregando o impacto; Blasphemous: peso acima de frames).
Ataque do jogador não tem wind-up — clique é golpe no mesmo frame; inimigo
telegrafa segurando a pose. Juice é empilhamento (a talk "The Art of
Screenshake", de Vlambeer, e o tiro de Nuclear Throne: som, cápsula, kick de
câmera, flash, freeze de 10–20 ms — nenhum truque sozinho faz a sensação).
Shake bom segue o modelo **trauma ao quadrado** (Squirrel Eiserloh, GDC):
evento pequeno mal mexe, evento grande explode, e o fim some suave. Com mira
no mouse, shake de tiro atrapalha: tiro é só kick direcional.

**Aplicado na v3:**
- **Squash/stretch** no pulo (estica), pouso (achata proporcional à queda) e
  dano; **inclinação** ao correr; **respiração** no idle.
- **Rastro de partículas da capa** correndo/voando e **afterimage** no pulo
  duplo e na vassoura (Castlevania usa isso para dizer "sobrenatural";
  aqui diz "magia ativa").
- **Shake por trauma**: tiro quase sem shake (só kick de câmera), shake
  grande em dano, granada e chefão. Flash de acerto curto e partículas
  direcionais continuam.
- O que já existia e foi preservado: hit-stop, knockback, corpos voando,
  coyote time, buffer de pulo, som procedural.

## 6. Chefões: morte justa é morte anunciada

**Princípio.** Chefão justo = **1 pose / 1 som = 1 ataque**, poucos ataques no
início, telegrafo que responde "quando, onde e o que eu faço", zona de perigo
que **enche** conforme o golpe aproxima (o preenchimento é o relógio) e
**janela de punição** depois do ataque — desviar bem tem prêmio
(Hollow Knight/Blasphemous). Fúria abaixo de 50% **adiciona** variação sem
invalidar o que foi aprendido, e o marcador de 50% na barra deixa você
planejar. Barra de chefão com nome sempre (Owlboy foi criticado por não ter).

**Aplicado na v3:**
- Barra do chefão em placa com nome, **ghost damage**, **marcador de 50%** e
  fúria com ícone + texto "⚠ FÚRIA" (não só cor); a barra enche ao ativar a
  arena (ritual de "a luta começou").
- Telegrafos refeitos: a zona **enche** conforme o tempo acaba (círculo do
  salto, faixa da investida, boca do cuspe, marcadores dos reforços) e pisca
  branco no instante final.
- Depois de cada ataque, o chefão fica **ABERTO!** por ~0,9 s: anel dourado,
  texto na tela e **dano aumentado (x1,5)** — a janela de punição.
- Mantidos: telegrafo com som próprio por ataque, fúria que acelera e
  adiciona sem trocar o padrão, sprites próprios de cada chefão.

## 7. Fases e progressão: o que ficou como próximo passo

**Princípio.** Cada missão deveria ser uma "aula" de 4 atos (apresenta seguro
→ desenvolve → torce → examina, como Celeste/Mario), ritmo em dente de serra
com respiro antes do chefão, ondas do mesmo inimigo com terreno mudando a
dificuldade (Mega Man), checkpoint visível e retry quase grátis, segredo
visível-mas-inalcançável que o poder novo resolve (Symphony of the Night),
três horizontes de recompensa ao mesmo tempo (Dead Cells) e poder novo que
muda como joga, não só o número.

**Aplicado na v3:** a parte que cabia sem redesenhar as fases — checklist de
estrelas com o "quase", cartas sem escolha morta, mapa com trilha e selo,
banner de missão/chefão, janela de punição e retry rápido que já existia.
**Registrado como próximo passo** (exige redesenho de fase/arte nova, fora do
escopo desta versão): beat chart por missão com respiro pré-chefão desenhado,
salas-aula para cada poder novo, ondas roteirizadas, segredos atrás de
grade/altura visíveis desde o início, atalhos que voltam e desenho de fase
próprio por missão (hoje elas compartilham a estrutura geral).

## 8. Celular: touch não é PC encolhido

**Princípio.** Polegares mandam: controles nos cantos inferiores, informação
no topo, centro livre. Alvo mínimo (44 pt Apple / 48 dp Google) é piso, não
meta — botão usado 100× por partida pede bem mais, e a área de toque pode ser
maior que o desenho. Joystick flutuante (nasce onde o polegar pousa) erra
menos que fixo. Dead Cells mobile subiu o status para o topo justamente
porque embaixo é controle. Mira assistida suave compensa a falta de sensação
tátil, sem travar no alvo.

**Aplicado na v3:** barrinha de poderes no **topo-centro** (fora dos
polegares), botão **PULO maior** com área de toque generosa, controles com
**opacidade menor quando parados** e mais opacos ao tocar, joysticks
flutuantes mantidos, **mira assistida suave** (magnetismo leve para inimigo
próximo dentro de um cone de ~15°, puxando no máximo ~10°) e centro livre.
Paisagem continua sendo o formato, com aviso para virar o celular.

## 9. O que NÃO copiamos (anti-padrões das referências)

- Symphony of the Night: recurso secundário com a maior barra da tela.
- Blasphemous (menus): opções escondidas, sair exige peregrinação.
- Dead Cells (lançamento): HUD enorme sem escala, corrigido anos depois.
- Terraria (acúmulo): dezenas de ícones permanentes viram arquivo, não HUD.
- Hyper Light Drifter (extremo): zero texto gera ambiguidade.
- Owlboy (chefões sem barra): jogador não sabe se está progredindo.

---

## Fontes completas (links das notas de estudo)

As três notas originais (interface/HUD; legibilidade, animação e game feel;
fases, chefões, progressão e touch) consultaram as fontes abaixo. Formatos
variam: artigo, guia, análise de terceiros, review, entrevista, manual
oficial, transcrição/resumo de talk e páginas de galeria de telas. Vídeos
foram usados por título/descrição/transcrição parcial, nenhum assistido
inteiro, e `deep_research` não estava disponível.

### Interface e HUD (53 fontes)

- https://www.envyui.com/blog/game-hud-design
- https://madegooddesigns.com/game-ui-design/
- https://abratabia.com/game-ui-design/hud-design.php
- https://sunstrikestudios.com/en/blog/what-is-game-ui/
- https://teemo.dev/game-design/hollow-knight/systems/ux-ui-and-accessibility/
- https://playcraft.space/gallery/hollow-knight/combat-hud-colosseum-fools/
- https://teemo.dev/game-design/vampire-survivors/systems/ui-ux-design/
- https://teemo.dev/game-design/dead-cells/systems/ux-ui-and-accessibility/
- https://teemo.dev/game-design/terraria/systems/ux-ui-and-accessibility/
- https://playcraft.space/gallery/hyper-light-drifter/arena-hud-locked-door/
- https://owlboyguide.wiki/beginner-guide/
- https://biareview.com/owlboy-graphics/
- https://playcraft.space/gallery/blasphemous/boss-fight-sierpes-giant/
- https://playcraft.space/gallery/terraria/early-game-hud-hotbar/
- https://aigamedev.ai/tutorials/health-bar-ui-design/
- https://gamefeel.yalp.games/en/effects/delayed-health-bar
- https://pixelartvfx.com/feel/boss-hp/
- https://zeropunctuation.fandom.com/wiki/Symphony_of_the_Night%27s_UI_is_Fascinatingly_Bad
- https://ntgame.com/en/deadcells/gallery/
- https://www.killscreen.com/building-wordless-world-hyper-light-drifter/
- https://designbycurio.com/learn/castlevania-symphony-night-1997
- https://designbycurio.com/learn/slay-the-spire-2019
- https://kca.design/work/blasphemous
- https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display
- https://thatsmyfont.com/blog/free-pixel-fonts
- https://pixeli.pebbly.space/knowledge/rules/84-bitmap-fonts
- https://flukz.org/devlog/title-screen-menu-flow-shmup/
- https://apexlearning.org.uk/game-menus-ui-design/
- https://www.gamesxtreme.com/article/5668/blasphemous-review
- https://www.kelleherbros.com/blog/2020/3/9/katana-zero-review
- https://teemo.dev/game-design/celeste/systems/telemetry-analytics-and-balance-method/
- https://www.prosyscom.tech/gaming-news/how-shovel-knights-developers-modernised-nes-game-design-gaming-news/
- https://dlassets-ssl.xboxlive.com/public/content/d34b5424-9090-43a8-9ac2-c33a0a0fddb1/GameManual/b60f3719-5f1a-440c-8f4e-cef985a215ed/en-IN/index.html
- https://teemo.dev/game-design/slay-the-spire/systems/ux-ui-and-accessibility/
- https://teemo.dev/game-design/celeste/systems/game-overview/
- https://playxix.com/blog/katana-zero-chronos-rewind-ui-2019-deep-dive-1778868997097
- https://www.gog.com/en/game/owlboy_collectors_edition?page=2
- https://fogspire.github.io/Folio/docs/tutorials/score_combo.html
- https://minit.studio/docs/game-ui
- https://playcraft.space/gallery/hades/boons-zeus-choose-one/
- https://saschb2b.github.io/game-mechanics/games/hades/boons-and-gods
- https://playcraft.space/gallery/vampire-survivors/level-up-axe-level/
- https://teemo.dev/game-design/slay-the-spire/systems/art-direction-and-visual-language/
- https://designbycurio.com/learn/terraria-relogic-2011
- https://islandclass.org/tag/hud-design/
- https://teemo.dev/game-design/celeste/systems/room-design-and-instant-checkpointing/
- https://ragequit-arcade.com/blog/mobile-game-touch-controls
- https://github.com/sdmrox/pocket-dungeons/blob/HEAD/.agents/skills/modern-game-uiux/SKILL.md
- https://nick-vas.github.io/hyperdot/docs/gdc/designing-for-color-blindness.html
- https://teemo.dev/game-design/celeste/systems/assist-mode-and-accessibility-tuning/
- https://datafield.dev/video-game-design/appendices/appendix-i-accessibility-checklist.html
- https://teemo.dev/game-design/dead-cells/systems/art-direction-and-visual-language/
- https://playcraft.space/gallery/vampire-survivors/minimal-hud-inlaid-library/

### Legibilidade de pixel art, animação e game feel (39 fontes)

- https://pixeli.pebbly.space/knowledge/rules/14-readability-and-scale
- https://neverknights.de/en/tutorials/silhouette-readability/
- https://www.piskel.net/guide/pixel-art-tips-for-beginners/
- https://www.kickstarter.com/projects/828401966/blasphemous-dark-and-brutal-2d-non-linear-platform/posts/1899193
- http://teemo.dev/game-design/hollow-knight/systems/art-direction-and-visual-language/
- https://pixor.art/learn/outlines/
- https://designbycurio.com/learn/hyper-light-drifter-2016
- https://www.gamedeveloper.com/design/road-to-the-igf-heart-machine-s-i-hyper-light-drifter-i-
- https://www.thatguyglen.com/article/hXsBAIRfc7Q
- http://teemo.dev/game-design/terraria/systems/art-direction-and-visual-language/
- https://pixeldango.com/posts/dead-cells-art-style.html/
- https://en.wikipedia.org/wiki/Downwell_(video_game
- https://www.polygon.com/2015/10/16/9550205/downwell-is-the-best-game-ive-played-in-2015
- https://teemo.dev/game-design/celeste/systems/art-direction-and-visual-language/
- https://www.pcgamer.com/games/action/shovel-knight-artist-says-throwback-games-need-retro-authenticity-but-cant-coast-on-nostalgia-alone-part-of-the-appeal-of-the-nes-era-of-game-making-was-that-everything-was-a-new-idea/
- https://old.yachtclubgames.com/2014/07/breaking-the-nes/
- https://www.styledex.games/blog/risk-of-rain-2-art-style
- https://fxrnd.tistory.com/106
- https://pixeli.pebbly.space/knowledge/rules/44-attacks-and-impacts
- https://forge.codework-orange.com/NebulaTales/learning_material/media/commit/b1d699b9a3c6bda909d6091674c66e2b7a034d25/pixel_art/pixel_art_tutorial/Pedro%20Medeiros%20-%20A%20basic%20Aseprite%20animation.pdf
- https://pubhtml5.com/drtd/hqdo/basic/201-242
- https://heavymag.com.au/interview-blasphemous-the-game-kitchen/
- https://www.vidgames.com/ps/reviews/castlevania3.html
- https://ggapp.io/holymedium/reviews/castlevania-symphony-of-the-night/EvHd0j_5
- https://owlboyguide.wiki/soundtrack-and-art/
- https://goombastomp.com/owlboy/
- https://neverknights.de/en/tutorials/pixel-art-2d-lights-godot/
- https://hackertube.ai/v/AJdEqssNZ-U/jan-willem-nijman-vlambeer-the-art-of-screenshake-at-indigo-classes-2013
- https://archive.org/stream/GDC2016Eiserloh/GDC2016-Eiserloh_djvu.txt
- https://infovore.org/tag/vlambeer
- https://malcolmcrum.com/blog/2014/09/29/nuclear-throne-a-case-study-in-player-feedback.html
- https://www.mattmakesgames.com/articles/celeste_and_forgiveness/index.html
- http://teemo.dev/game-design/hollow-knight/systems/game-feel-and-juice/
- https://www.gamespot.com/reviews/katana-zero-review-slow-motion-for-me/1900-6417126/
- https://www.gamedostudio.com/blog/game-feel-juice-guide-indie-devs
- https://aigamedev.ai/tutorials/telegraphed-attacks-in-games/
- https://phaser.io/tutorials/game-mechanics/telegraphing
- https://www.pcgamer.com/katana-zero-review/
- https://en.wikipedia.org/wiki/Shovel_Knight

### Fases, chefões, progressão e touch (55 fontes)

- https://learn.sharebox.app/storytelling-in-games/3-1/
- https://gamedesignerx.com/blog/the-intensity-curve-pacing-a-level-with-a-chart-instead-of-a-hunch
- https://learning.nepa-ai.com/254-level-design-spatial-pacing
- https://www.gamedeveloper.com/design/classic-i-mega-man-i-design-secrets-that-still-hold-up-today
- https://teemo.dev/game-design/celeste/systems/core-loop-screen-by/
- https://usecaddie.app/s/how-mega-man-11s-levels-do-more-with-less
- https://www.youtube.com/watch?v=4RlpMhBKNr0
- https://teemo.dev/game-design/hollow-knight/systems/boss-design-and-staggers/
- https://old.yachtclubgames.com/2014/06/checkpoint-design/
- https://www.Gamedeveloper.com/design/how-i-blasphemous-i-level-design-iterates-on-classic-metroidvanias
- https://rozgames.com/article/tutorial-design-without-tutorials-levels-teach-themselves
- https://gamedev-canon.alekseiprikhodko.com/m09-level-design.html
- https://nerdexp.com/shovel-knight-review/
- https://videodb.org/level-design-workshop-designing-celeste/4RlpMhBKNr0
- https://www.aigamebuilders.com/blog/invisible-tutorials-game-design/
- https://teemo.dev/game-design/celeste/systems/onboarding-and-first-session/
- https://www.engadget.com/2014-06-26-shovel-knight-review-heaps-and-bounds.html
- https://luquesgamecanon.com/en/artigos/what-makes-celestes-gameplay-so-unique
- https://www.youtube.com/watch?v=yorTG9at90g
- https://devlorejp.com/stories/028-castlevania-symphony-of-the-night-metroidvania-pivot/
- https://www.mygamedesign.com/what-makes-boss-fights-feel-epic-rather-than-cheap/
- https://choostgames.com/blog/what-makes-a-good-boss-fight/
- https://gameinformer.com/games/owlboy/b/pc/archive/2018/02/13/game-informer-review-owlboy
- https://di33.site/katana-zero-review
- https://worthplaying.com/article/2019/5/22/reviews/114407-switch-review-katana-zero/
- https://en.wikipedia.org/wiki/Katana_Zero
- https://www.romsget.com/2217.html
- https://djcube.co.uk/castlevania-symphony-of-the-night/
- https://www.cbr.com/clock-room-passage-guide-castlevania-sotn/
- https://www.metacritic.com/game/hyper-light-drifter/?ftag=MCD-06-10aaa1c
- https://giantbomb.com/users/4945/articles/indie-game-of-the-week-11-hyper-light-drifter
- https://www.pushsquare.com/reviews/ps4/owlboy
- https://primagames.com/gaming/blasphemous-review-the-wages-of-sin
- https://gamedesignking.com/tricks/sawtooth-difficulty/
- https://getplaytests.dev/guides/game-difficulty-curve
- https://dinogame.gg/blog/art-of-difficulty-progression/
- https://dontlag.com/articles/terraria-boss-order-progression-guide
- https://game.lb-product.com/en/games/terraria/guides/terraria_boss-order
- https://thedailycheckpoint.com/dead-cells-analysis/
- https://teemo.dev/game-design/dead-cells/design/overview-notes/
- https://www.pcgamer.com/blasphemous-review/
- https://xpguides.com/guides/dead-cells-progression/
- https://aigamedev.ai/tutorials/replay-value-star-ratings/
- https://gamemechanics.pro/en/mechanics/engagement-retention/
- https://aigamedev.ai/tutorials/roguelike-upgrade-system/
- https://saschb2b.github.io/game-mechanics/games/hades/lessons
- https://projekter.aau.dk/projekter/files/551420363/REPLAY_AFTER_DEATH_Christian_Mohlenberg_Experience_Design_Thesis.pdf
- https://dead-cells.com/patchnotes/5
- https://ayzastudio.com/blog/mobile-game-controls-tips/
- https://ar5iv.labs.arxiv.org/html/2110.08753
- https://www.gamezebo.com/reviews/dead-cells-mobile-review-how-does-the-souls-like-metroidvania-hold-up/
- https://funfatstudios.com/blog/android-games-like-katana-zero-dead-cells-touch/
- https://www.polygon.com/2020/1/17/21070607/pascals-wager-impressions-ios-android
- https://butwhytho.net/2020/01/review-pascals-wager-fighting-for-survival-amidst-gothic-horrors/
- https://androidsc.com/a-look-at-android-platformer-games/

---

## 10. Aplicado na v4.0.0 — 76 fases, 76 chefes (o "próximo passo" da seção 7)

Pedido do Hiago: *"mais 70 fases bem feitas com chefes diferentes"* e
*"dá o teu máximo"*. A seção 7 virou realidade dentro do limite do código:

- **Estrutura de mundos**: os 6 cenários dele viraram 6 mundos (12/12/13/13/
  13/13 fases = 76), última fase de cada mundo = marco original com seu
  chefe principal. Seleção paginada por mundo no kit visual da v3.
- **Geração curada determinística** (não aleatório preguiçoso): 10 templates
  de desenho feitos à mão em rotação sem repetir vizinho + parâmetros por
  fase (elemento, tinta, clima, horário, inimigos, dificuldade crescente) +
  semente fixa. Cada fase é igual para todo jogador e testável — o teste
  headless percorre as 76 (travessia, chefe, vitória, desbloqueio).
- **Beat de fase**: sala-aula do poder/elemento, tensão com ondas
  roteirizadas, segredo visível-mas-inalcançável atrás de grade com alavanca
  e portal (o princípio SotN da seção 7), respiro pré-chefão com
  fogueira/cura/checkpoint, arena do chefe.
- **Chefes compostos**: repertório de 8 movimentos com telegrafo próprio
  (salto, investida, cuspe, reforços limitados, teleporte, onda no chão,
  chuva, rajada), padrão cíclico de 3–4 por chefe, janela ABERTO e fúria que
  adiciona sem trocar o padrão. Visual: 6 sprites + tinta/escala/acessório em
  código = 76 combinações distintas, 76 nomes originais.
- **Som por mundo e intensidade**: 6 temas × exploração/combate/chefão com
  crossfade, 55 efeitos procedurais, jingles com identidade.
- **Opções/acessibilidade e Coleção**: escala de interface, contraste,
  reduzir shake/flash, toque personalizável salvo, tela de progresso
  (estrelas/228, segredos, desafios, por mundo) e Modo Eclipse (NG+).

**Limite real que continua**: sem arte binária nova, fases do mesmo template
compartilham o esqueleto e chefes compartilham os 6 sprites-base; desenho
100% único por fase, sprites com mais frames por chefe/inimigo e camadas de
cenário separadas exigem arte nova. Toque real em celular físico e som
audível no aparelho do Hiago também só ele pode confirmar jogando.

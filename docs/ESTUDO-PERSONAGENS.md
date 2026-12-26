# Estudo de personagens de pixel art — Arcane War

> Pedido do Hiago: *"e quero que tu de uma estudada nos personagens de pixel
> art"*. Este documento é esse estudo, feito para duas implementações
> concretas: **(1) a vassoura voadora redesenhada em código** e **(2) a tela
> de criar personagem** (nome, cor do manto/capa, cor do chapéu, tom de pele,
> cor do cabelo, cor da gema da varinha e acessório), com prévia animada e o
> personagem aplicado nas fases por recolorização em runtime do sprite atual
> (paleta limitada, 29 cores) + acessório desenhado em código.
>
> Regra do estudo: **só princípios, nenhuma cópia**. Nenhum personagem, arte,
> nome ou asset de outro jogo entra no Arcane War. O mago continua sendo o
> mago do Hiago; o que se empresta é o *método* de leitura.

## Honestidade sobre as fontes (leia isto primeiro)

- A pesquisa foi feita com busca na web, lendo **artigos, guias, tutoriais,
  entrevistas, um post-mortem/artigo de bastidores de desenvolvedor
  (Dead Cells), uma atualização de Kickstarter dos próprios desenvolvedores
  (Blasphemous), wikis e análises de terceiros**. Cada fonte citada abaixo
  está rotulada pelo formato.
- **Nenhum vídeo foi assistido inteiro.** Nenhuma afirmação deste documento
  depende de vídeo; quando uma página descreve um jogo, ela é tratada como
  análise escrita, não como observação direta de gameplay.
- Parte das fontes são **análises de terceiros** (não o desenvolvedor falando
  do próprio jogo) e parte são **guias genéricos** de pixel art. Onde a fonte
  é primária (dev falando do próprio processo), isso está dito. Números de
  ajuste (pixels, tempos, hex) são pontos de partida para testar no jogo, não
  verdades universais.
- Conferência local feita para amarrar o estudo ao projeto: os sprites do
  mago (`mage_idle/run1/run2/jump/shoot.png`) têm 192×224 px de arquivo e
  29–30 cores; inimigos e chefes usam paletas bem menores (4–12 cores). Ou
  seja: o mago já é o sprite mais "rico" da tela — a customização precisa
  proteger essa riqueza sem virar ruído, e os inimigos já seguem, sem querer,
  a disciplina de paleta curta que os guias recomendam.

Jogos e referências estudados neste documento: Celeste, Shovel Knight,
Dead Cells, Blasphemous, Hyper Light Drifter, Owlboy, Terraria,
Stardew Valley e Hollow Knight (este último não é pixel art — entra só como
referência de **leitura/silhueta**, como pedido), além de guias clássicos e
atuais de pixel art (Derek Yu, Pedro Medeiros/Saint11 via Pixel Grimoire,
Lospec/skeddles via tutoriais que os citam).

---

## 1. Silhueta reconhecível: o personagem é a forma, não o detalhe

**Princípio.** Antes de cor e de detalhe, o personagem precisa ser
reconhecível só pela forma preta, no tamanho real de jogo, em meio segundo.
Se a silhueta é uma bolha genérica, nenhum sombreamento salva. O que sobrevive
em tamanho pequeno é forma grande e simples: chapéu largo/alto, capa, arma
apontando para fora do corpo, orelhas, cachecol. Detalhe fino encostado no
corpo (espada colada no tronco, fivela, botão) some, porque funde com o
contorno. Assimetria ajuda a ler para onde o personagem está virado (arma de
um lado, bolsa do outro), e espaço negativo (vão entre braço e tronco, entre
as pernas) impede o corpo de virar um bloco sólido.

**Fontes.**
- Guia: [Pixel art character sprites at 16x16 and 32x32 that read well — Comfy Engine](https://comfyengine.org/blog/pixel-art-character-sprites/) (silhueta primeiro, teste em 1×, forma grande sobrevive, detalhe fino some).
- Guia: [How to Draw a Pixel Art Character (16×16 and 32×32) — SpriteGen](https://www.spritegen.io/guides/how-to-draw-a-pixel-art-character/) (bloquear a silhueta antes do detalhe; herói reconhecível "do outro lado da sala").
- Guia: [Pixel Art Character Design: Silhouette, Proportions and Readable Faces — Pixekai](https://pixekai.com/blog/pixel-art-character-design-basics) (preencher de uma cor só e julgar; 3 silhuetas rápidas por ideia).
- Análise de terceiros: [Art Direction & Visual Language: Hollow Knight — Game Design Lab](http://teemo.dev/game-design/hollow-knight/systems/art-direction-and-visual-language/) (o Cavaleiro ocupa ~6% da altura da tela; por isso a silhueta faz todo o trabalho e detalhe facial seria esforço desperdiçado).
- Atualização dos próprios desenvolvedores: [Blasphemous — How characters are created (Kickstarter, The Game Kitchen)](https://www.kickstarter.com/projects/828401966/blasphemous-dark-and-brutal-2d-non-linear-platform/posts/1899193) (o processo começa com conceito e **análise de silhueta**, às vezes dezenas de variações, antes de pixelizar).
- Entrevista: [Interview: The crew at Yacht Club Games talks Shovel Knight (Part I) — Gameverse](https://gameverse.com/2013/05/03/interview-the-crew-at-yacht-club-games-talks-shovel-knight-part-i/) (o herói nasceu de uma forma fixa — cavaleirinho de chifres com uma pá — e cada chefe precisava de máscara/forma própria para o grupo ler como conjunto de indivíduos).

**Como aplicar no Arcane War.**
- A silhueta-assinatura do mago já existe e não pode ser quebrada pela
  customização: **chapéu pontudo + capa/manto triangular + varinha apontando
  para fora**. Toda opção da tela de criação deve preservar esses três
  marcadores. Acessório bom é o que *adiciona* um quarto marcador legível
  (cachecol voando, pena alta, mochila/livro nas costas), não o que só muda
  cor interna (broche pequeno, cinto) — esses são enfeite de prévia grande e
  somem na fase.
- Teste obrigatório antes de publicar qualquer combinação: renderizar o mago
  em preto sólido, no tamanho real da fase e no tamanho do celular, virado
  para os dois lados. Tem que dar para dizer "mago de chapéu com varinha"
  sem cor nenhuma. Se um acessório só aparece com zoom, ele não é acessório
  de gameplay — ou cresce, ou sai.
- Vassoura: a silhueta dela é uma **diagonal longa com leque numa ponta**.
  Desenhar em código pensando na forma preta primeiro: cabo grosso o bastante
  para não flickerar (nada de linha de 1 px "de verdade" na escala da fase),
  cerdas em leque bem aberto (forma de triângulo/fan, não retângulo), e o
  mago sentado acima da diagonal, com capa/cachecol atrás criando a segunda
  diagonal. Se a vassoura virar "um pau com um bloco", a leitura morre.
- Inimigos/chefes: cada família precisa de silhueta própria distinguível em
  preto (aranha = larga e baixa com pernas; fantasma = sino flutuante sem
  pernas; morcego = asas em M). Chefes ganham silhueta maior + um marcador
  único (chifre, serpente, coroa de espinhos desenhada em código), nunca só
  "o mesmo sprite maior e de outra cor" — a lição dos cavaleiros de
  Shovel Knight é que máscara/forma diferente é o que separa um chefe do
  outro na memória do jogador.

## 2. Proporção cabeça/corpo: chibi é ferramenta de leitura, não fofura

**Princípio.** Proporção realista (cabeça = ~1/7 da altura) só funciona em
canvas grande (64 px+). Em sprite pequeno, a cabeça precisa crescer: em
16×16 ela ocupa 40–50% da altura; em 32×32, 1/3 a 1/4 já lê como personagem
"sério" sem perder o rosto. O motivo é prático: o jogador lê o rosto primeiro,
e uma cabeça de 2–3 px não tem onde pôr olho. Membros também engrossam:
braço/perna com menos de 2 px de largura some e flickera na animação. E a
proporção escolhida vale para o elenco inteiro, para todos parecerem do mesmo
mundo — chefe pode quebrar a regra de propósito (maior, mais largo), que é
justamente como ele comunica "chefe".

**Fontes.**
- Guia: [SpriteGen — How to Draw a Pixel Art Character](https://www.spritegen.io/guides/how-to-draw-a-pixel-art-character/) (16×16: cabeça 40–50%; 32×32: 1:3–1:4; membros ≥2 px; quanto menor o sprite, maior a cabeça).
- Guia: [Pixekai — Pixel Art Character Design](https://pixekai.com/blog/pixel-art-character-design-basics) (chibi ~1/2, heroico estilizado 1/4–1/3 a partir de 32 px, realista ~1/7 só em 64 px+; uma proporção para o projeto inteiro).
- Guia: [Comfy Engine — character sprites](https://comfyengine.org/blog/pixel-art-character-sprites/) (em 16×16 a cabeça tem 6–7 px de um corpo de ~13; jogadores leem o rosto primeiro, então o rosto ganha espaço).
- Tutorial clássico: [Pixel Art Tutorial: Basics — Derek Yu](https://www.derekyu.com/makegames/pixelart.html) (começa num sprite grande, 96×96, para ensinar técnica; paleta de 32 cores como escolha comum, 16 também).

**Como aplicar no Arcane War.**
- Não mexer na proporção do sprite atual na customização: a recolorização
  mantém cabeça, chapéu e corpo como estão. A lição aqui é de **defesa**:
  nenhum acessório pode "comer" a cabeça (capuz que cobre o rosto, máscara
  que apaga os olhos) nem afinar membros. Acessório de cabeça entra *sobre*
  o chapéu ou *ao lado* dele (pena, estrela, laço), nunca substituindo o
  rosto.
- Na prévia da criação, mostrar o personagem em dois tamanhos: grande (para
  apreciar a escolha) e **no tamanho real da fase** (para julgar a leitura).
  É a versão honesta do teste de silhueta: o jogador escolhe vendo o que vai
  ver jogando, inclusive no celular.
- Chefes novos em código: variar a proporção de propósito dentro da família —
  um chefe alto e fino (feiticeiro), um baixo e largo (guardião), um sem
  pernas que flutua. Proporção diferente é o jeito mais barato de um chefe
  parecer outro personagem sem sprite novo.

## 3. Paleta limitada e rampas de cor: pensar em material, não em cor solta

**Princípio.** Paleta boa de pixel art é um punhado de **rampas** — sequências
curtas do escuro ao claro para cada material (pele, cabelo, roupa, acento).
Três tons por material já leem (sombra → base → luz); quatro é confortável.
O truque que separa pixel art viva de pixel art "lamacenta" é o **hue
shifting**: a sombra não é só a base mais escura, ela gira o matiz para o frio
(azul/roxo); a luz gira para o quente (amarelo/laranja). Rampas compartilham
as pontas (o mesmo escuro profundo serve de outline e de sombra máxima de
tudo; o mesmo quase-branco serve de brilho), e é isso que faz personagem e
cenário parecerem iluminados pela mesma luz. Saturação é orçamento: gasta-se
no ponto focal (roupa do herói, gema, perigo) e economiza-se no fundo.
Personagem mais saturado e contrastado que o fundo é regra prática de leitura.

**Fontes.**
- Guia: [Colour palettes for pixel art: ramps, hue shifting and contrast — Comfy Engine](https://comfyengine.org/blog/color-palettes-for-pixel-art/) (paleta de 8–32 cores; rampas que compartilham pontas; sombra esfria, luz esquenta; acento é onde se gasta saturação).
- Guia: [How to Choose a Pixel Art Color Palette (With Color Ramps) — PixelPatternMaker](https://www.pixelpatternmaker.com/guides/how-to-choose-a-pixel-art-palette/) (3–5 passos por rampa; hue shift de 20–40° na rampa inteira; conferir em escala de cinza; fundo menos saturado que o primeiro plano).
- Guia/análise: [Shovel Knight (Wikipedia)](https://en.wikipedia.org/wiki/Shovel_Knight) (arte estilo NES com paleta expandida; poucas tonalidades disponíveis exigiam ênfase no desenho; 4 cores fora da paleta do NES para transições de sombra).
- Análise de terceiros: [Owlboy Detailed Pixel Art — VideoCue](https://videocue.io/looks/owlboy-detailed-pixel-art) (cada área com paleta-assinatura contida; personagens codificados por cor de facção/personalidade).
- Análise de terceiros: [Blasphemous Pixel Art: Gothic Detail at 2D Scale — ArtStation/RetroStyle](https://retrostyle-games1.artstation.com/blog/G9pjq/blasphemous-pixel-art-gothic-detail-at-2d-scale) (personagens usam as mesmas famílias de matiz do cenário, mas com contraste empurrado para ler contra fundo complexo; sprites testados contra cenas reais do jogo).

**Como aplicar no Arcane War.**
- A recolorização em runtime **não pode ser troca de cor chapada**: cada
  parte customizável (manto, chapéu, pele, cabelo) precisa de uma rampa de
  3 tons (sombra/base/luz) derivada da cor escolhida, com hue shifting —
  sombra girando ~10–15° para o frio e escurecendo, luz girando ~10° para o
  quente e clareando. Trocar só o tom base e manter sombra/luz originais
  quebra a luz do sprite; escurecer/clarear sem girar o matiz deixa a cor
  "suja", principalmente em vermelho, verde e pele.
- Oferecer **cores curadas, não seletor livre de RGB** (ver seção 8): cada
  opção da grade já nasce com rampa testada e valor (claro/escuro) seguro.
  Seletor livre permite o jogador criar, sem querer, manto preto sobre fundo
  escuro, pele da mesma cor do cabelo, chapéu igual ao manto — e culpar o
  jogo por "não enxergar o personagem". Terraria e Stardew permitem sliders
  livres, mas os dois têm fundo geralmente claro/calmo e personagem grande na
  tela; o Arcane War tem fases escuras, ação rápida e celular.
- A gema da varinha é o **acento** do personagem: é onde a saturação máxima
  mora. Gema sempre viva e clara, com núcleo quase branco de 1–2 px — ela
  funciona como o "ponto de mira" visual do mago e não pode competir com a
  cor do manto (se manto e gema forem o mesmo matiz e valor, a varinha some
  contra o corpo).
- Reservar cores com significado fixo e não deixar a customização invadir:
  vermelho/magenta de projétil inimigo e de perigo, dourado de recompensa,
  ciano de cristal/interativo (regra já adotada na v3). O manto pode ser
  vermelho — mas aí o outline e a gema precisam separar o mago do projétil
  inimigo vermelho; na dúvida, a grade de mantos evita o vermelho exato do
  perigo e usa carmim/vinho mais escuros ou mais rosados.

## 4. Contraste e leitura em tamanho pequeno: valor manda, matiz obedece

**Princípio.** Forma se lê por **valor** (claro/escuro), não por matiz. O
teste é converter para escala de cinza: se as partes se separam em cinza, se
separam em cor; se viram uma massa só em cinza, nenhuma cor salva. Personagem
precisa de degraus de valor claros entre partes vizinhas (rosto vs cabelo,
cabelo vs chapéu, manto vs capa, corpo vs fundo) e de pelo menos um ponto de
contraste máximo onde o olho pousa primeiro — normalmente o rosto. Celeste é
o exemplo extremo de cor como informação: o cabelo da protagonista muda de
cor para dizer se o dash está disponível, e o comprimento do cabelo repete a
mesma informação em silhueta, para funcionar também para quem não distingue
as cores. Hollow Knight faz o mesmo com valor: máscara branco-osso sobre
cavernas azul-tinta — o ponto mais claro da tela é sempre o jogador.

**Fontes.**
- Guia: [PixelPatternMaker — palettes](https://www.pixelpatternmaker.com/guides/how-to-choose-a-pixel-art-palette/) (formas se leem por brilho; testar a paleta/sprite em escala de cinza; outline precisa se destacar do fundo).
- Análise de terceiros: [Art Direction & Visual Language: Celeste — Game Design Lab](https://teemo.dev/game-design/celeste/systems/art-direction-and-visual-language/) (resolução interna 320×180, grade de 8 px; cor do cabelo = estado do dash, comprimento = segundo canal em silhueta; sem HUD de dash porque a cor faz esse trabalho).
- Análise de terceiros: [What is Hollow Knight? — Design by Curio](https://designbycurio.com/learn/hollow-knight-hallownest-2017) (azul-tinta e preto como substância; branco-osso da máscara como acento principal; paleta restrita foca o olho no que está iluminado).
- Guia: [Comfy Engine — character sprites](https://comfyengine.org/blog/pixel-art-character-sprites/) (personagem mais saturado e contrastado que os fundos que ele atravessa).
- Atualização dos desenvolvedores: [Blasphemous — How characters are created](https://www.kickstarter.com/projects/828401966/blasphemous-dark-and-brutal-2d-non-linear-platform/posts/1899193) (sprites testados sobre várias cenas reais do jogo para confirmar que continuam distinguíveis do fundo antes de animar).

**Como aplicar no Arcane War.**
- Regra de valor entre partes vizinhas: **manto, chapéu, cabelo e pele nunca
  podem ter o mesmo valor**. Na prática da grade curada: se o manto é escuro,
  o chapéu padrão sugerido é médio/claro (e vice-versa); cabelo escuro pede
  pele que se separe dele, e cabelo claro (loiro, branco, rosa claro) pede
  outline mais forte ao redor do rosto. A tela de criação pode até avisar
  ("essas cores se misturam na fase") quando a combinação escolhida tiver
  valores colados — aviso, não proibição, com a prévia em tamanho real
  mostrando o problema.
- Testar cada combinação-padrão contra os fundos reais das 6 missões
  (floresta escura, vila, academia, ruínas, montanha de gelo/neve, fortaleza
  escura), do jeito que Blasphemous testava sprite contra cena. O caso
  crítico é duplo: manto escuro na fortaleza/floresta e manto claro/branco na
  neve. A defesa é o outline (seção 5) + um leve rim light/realce de borda em
  código quando o fundo é escuro, sem mudar a cor escolhida pelo jogador.
- Um ponto de contraste máximo garantido em qualquer combinação: a **gema
  acesa** + o rosto. Se o jogador escolher tudo escuro (manto preto, chapéu
  preto, cabelo preto), a gema e a pele ainda marcam onde o mago está. É o
  equivalente, na nossa escala, à máscara clara do Hollow Knight e ao cabelo
  que muda de cor em Celeste: um localizador visual que a customização não
  consegue apagar.
- Estado de gameplay também pode morar no personagem, com moderação: piscar
  branco ao apanhar (já é padrão), gema pulsando quando o poder especial está
  pronto. Não usar a cor do manto/cabelo para estado — essa cor agora é do
  jogador, e mudar a escolha dele sem avisar quebra a promessa da tela de
  criação. Estado vai no que é do jogo: gema, brilho, partículas.

## 5. Outline: preto, colorido ou seletivo — cada um tem um emprego

**Princípio.** Outline é uma faixa de contraste que viaja com o sprite. Três
empregos clássicos: **(a) escuro/preto contínuo** — leitura máxima em tamanho
pequeno e fundo bagunçado, visual mais gráfico/retro, achata um pouco;
**(b) colorido** — cada trecho da linha é uma versão bem escura da cor que ela
contorna (manto vermelho ganha linha vinho, pele ganha linha marrom quente),
a linha "pertence" ao objeto; **(c) seletivo (selout)** — além de colorida, a
linha clareia do lado da luz e escurece do lado da sombra, virando parte do
sombreamento e arredondando a forma. Fundo escuro engole outline escuro: aí
quem salva é linha colorida mais clara do lado da luz ou um rim de luz na
borda. Dead Cells praticamente aboliu o outline preto porque a iluminação
dinâmica (normal maps + rim light) fazia esse trabalho; sem esse sistema, o
outline continua sendo a ferramenta barata e confiável.

**Fontes.**
- Guia: [Pixel Art Outlines & Anti-Aliasing — Pixel-Editor.com](https://www.pixel-editor.com/articles/pixel-art-outlines) (outline escuro de 1 px é o mais legível em tamanho pequeno; colorir por material; seletivo clareia o lado da luz, mas a linha continua mais escura que o preenchimento vizinho).
- Guia: [Pixel Art Outlines: Black, Colored or Selective — Neverknights](https://neverknights.de/en/tutorials/pixel-art-outlines/) (preto é versátil mas pode dominar/ficar retro demais; colorido = tom mais escuro da rampa de cada parte; em sprite muito pequeno, comparar seletivo vs preto em 100% antes de decidir).
- Guia: [Pixel art outline styles — Pixor](https://pixor.art/learn/outlines/) (tabela de estilos: sem outline lê mal em fundo bagunçado; silhueta escura lê bem e serve a personagem pequeno; selout lê razoavelmente e é o padrão moderno; fundo escuro pede linha mais clara/rim).
- Tutorial clássico: [Derek Yu — Pixel Art Tutorial: Basics](https://www.derekyu.com/makegames/pixelart.html) (seção de selective outlining: suavizar a segmentação e trazer a forma, em vez de borda uniforme).
- Artigo de bastidores do desenvolvedor: [Art Design Deep Dive: Using a 3D pipeline for 2D animation in Dead Cells — Thomas Vasseur (via reprodução do artigo da Gamasutra/Game Developer)](https://fxrnd.tistory.com/106) e análise [Dead Cells Art Style — Pixel Dango](https://pixeldango.com/posts/dead-cells-art-style.html/) (rim light dos normal maps carrega a separação do fundo, permitindo abandonar o outline preto tradicional).

**Como aplicar no Arcane War.**
- Manter o outline escuro atual do sprite como **âncora de leitura** e não
  recolori-lo junto com as partes: ele é o que garante que qualquer
  combinação de cores continue separada do fundo. Recolorir outline junto com
  manto claro, por exemplo, apaga a borda justamente onde ela mais precisa
  existir.
- Onde der em código, evoluir para **outline colorido por parte** só nos
  acessórios desenhados em código (cachecol, pena, laço): linha = versão bem
  escura e levemente fria da cor do acessório, nunca preto puro solto no meio
  do sprite, para o acessório parecer parte do mesmo desenho. E seletivo
  simples: trecho superior/esquerdo da linha um degrau mais claro que o
  inferior/direito, seguindo a luz do sprite.
- Em fases escuras, somar um **rim light fino** em código atrás/na borda do
  mago (tom frio claro, discreto) em vez de clarear as cores do jogador. É a
  lição de Dead Cells traduzida para o nosso orçamento: quem separa do fundo
  escuro é a luz na borda, não a roupa.
- Vassoura em código: outline escuro contínuo no cabo e no leque de cerdas,
  com linhas internas coloridas (marrom escuro) separando os feixes de
  cerda. Sem outline, vassoura marrom sobre chão marrom some; com outline
  preto grosso demais, vira carimbo. Um pixel na escala do sprite, seguindo a
  espessura da linha do mago.

## 6. Animação por frames-chave: pose legível vale mais que frame extra

**Princípio.** Animação de sprite pequeno é pose-a-pose: desenham-se primeiro
as poses-chave que contam a ação (agachar → esticar subindo → ápice → cair →
aterrissar amassando), e só depois, se sobrar orçamento, os intermediários.
Dead Cells faz exatamente isso em 3D-para-2D: animação convincente com o
mínimo de frames, interpolação só antes/depois das chaves, nunca no meio, e
VFX carregando impacto. Em pixel art desenhado, os orçamentos clássicos são
curtos: idle 2–4 frames (respiração de 1 px, piscar), corrida 4–8 (contato e
passagem, inclinação para frente, momento no ar), pulo por fases escolhidas
pela velocidade (não por relógio), hit = flash branco + recuo curto. Dois
temperos baratos: **squash & stretch** de 1–2 px no contato/aterrissagem e
**follow-through** — capa, cabelo e cachecol atrasam 1 frame em relação ao
corpo e assentam depois que ele para. Exagerar a pose-chave além do realista,
porque em tamanho pequeno o realista lê como nada.

**Fontes.**
- Artigo de bastidores do desenvolvedor: [Dead Cells — Thomas Vasseur](https://fxrnd.tistory.com/106) (animação desenhada em keyframes; só depois de convincente com o mínimo de frames entram interpolações, nunca entre as chaves; VFX dão movimento/impacto/força).
- Guia: [Aseprite Animation Basics — Pedro Medeiros/Saint11 (Pixel Grimoire, via Scribd)](https://www.scribd.com/document/550407955/Pedro-Medeiros-A-basic-Aseprite-animation) (pose-to-pose vs straight-ahead; timing como decisão separada do desenho; squash & stretch).
- Guia: [Timing and spacing — Pixeli](https://pixeli.pebbly.space/knowledge/rules/40-timing-and-spacing) (pose que precisa ser lida fica ≥ ~83 ms; squash conserva massa; cabelo/capa seguem atrasados 1–2 frames; chaves exageradas porque a leitura em 1× come a sutileza).
- Análise de terceiros: [Celeste — Game Design Lab](https://teemo.dev/game-design/celeste/systems/art-direction-and-visual-language/) e notas [Code-drawn expressive characters — a327ex](https://a327ex.com/files/delve-deep-my-unstoppable-machine-1--a009-character-research) (Celeste Classic: 7 sprites para todos os estados; cabelo como corrente de círculos que segue o corpo por código — movimento secundário grátis).

**Como aplicar no Arcane War.**
- A prévia da criação deve animar com os **mesmos estados do jogo** (idle
  respirando, corrida, pulo, tiro), não um giro decorativo: o jogador está
  escolhendo como vai se ver *jogando*. Ciclo automático idle → corrida →
  pulo a cada poucos segundos, ou botões de estado; acessório acompanha com
  atraso de 1 frame (cachecol/pena balançando é o que vende o acessório na
  prévia — parado, ele é só forma; em movimento, vira personalidade).
- Acessório em código nasce com **âncora + atraso**: posição presa ao corpo
  (cabeça, pescoço, costas) seguindo a pose do sprite, com lag de 1 frame e
  balanço senoidal pequeno no idle/corrida. É a corrente de cabelo de Celeste
  aplicada ao nosso orçamento: movimento secundário por código, sem frame
  novo desenhado.
- Vassoura: animação é quase toda código — inclinação conforme sobe/desce,
  capa/cachecol atrás, cerdas com leve ondulação/atraso, partículas de
  rastro saindo do leque. Pose-chave da vassoura é a diagonal; o resto é
  follow-through. Se a vassoura ficar rígida e horizontal, lê como plataforma
  voadora, não como vassoura.
- Hit e tiro não precisam de frame novo para a customização: flash branco
  por cima do sprite recolorido + recuo/squash em código funcionam igual para
  qualquer combinação de cores. Garantir que o flash cobre também o
  acessório, senão o acessório "sobrevive" ao hit e denuncia a colagem.

## 7. Personalidade por acessório e cor: um marcador, uma história

**Princípio.** Em sprite pequeno, personalidade não é detalhe facial — é
**um marcador grande + uma cor-assinatura**. Shovel Knight é "chifres + pá +
azul"; cada cavaleiro-chefe é máscara + tema + cor. Owlboy codifica facção e
personalidade na paleta da roupa. Blasphemous resume o protagonista num elmo
pontudo reconhecível de longe. Hyper Light Drifter sustenta leitura com
silhueta limpa e paleta restrita por região, mesmo com cenário denso. O
marcador precisa ser grande o bastante para sobreviver ao tamanho de jogo e
diferente o bastante dos marcadores vizinhos para não confundir (dois
personagens de chapéu pontudo e capa roxa são o mesmo personagem para o olho
rápido).

**Fontes.**
- Entrevista: [Yacht Club Games — Gameverse](https://gameverse.com/2013/05/03/interview-the-crew-at-yacht-club-games-talks-shovel-knight-part-i/) (forma básica fixa do herói; cada chefe com máscara própria; grupo com grandes e pequenos para cada um parecer diferente).
- Análise de terceiros: [Owlboy — VideoCue](https://videocue.io/looks/owlboy-detailed-pixel-art) (cor por facção/personalidade; postura e direção do olho carregam emoção).
- Análise de terceiros: [Blasphemous — ArtStation/RetroStyle](https://retrostyle-games1.artstation.com/blog/G9pjq/blasphemous-pixel-art-gothic-detail-at-2d-scale) (elmo pontudo + roupa contrastante = silhueta reconhecível mesmo pequena).
- Análise de terceiros: [Hyper Light Drifter/Owlboy em listas de pixel art — Quora](https://www.quora.com/Which-game-has-the-best-pixel-art-ever) (paleta restrita e silhueta limpa apesar de cenário denso; fonte fraca, usada só como corroboração do princípio, não como fato de produção).

**Como aplicar no Arcane War.**
- Acessórios recomendados são os que mudam a **silhueta** (seção 9, lista
  final): cachecol longo, pena alta no chapéu, laço grande, livro/mochila nas
  costas, coroa de folhas/ramos, chifres curtos curvados, estrela grande na
  ponta do chapéu, óculos redondos grandes (exceção: não muda silhueta, mas
  muda o rosto, que é onde o olho pousa — funciona se for grande e com aro
  grosso). Acessório pequeno e interno (broche, brinco, cinto fino) pode
  existir como enfeite da prévia, mas não deve ser vendido como escolha
  principal, porque some na fase.
- Cor do acessório: ou **amarra** numa cor já escolhida (cachecol na cor da
  gema, laço na cor do chapéu) ou é o único acento novo. Acessório com cor
  própria + manto + chapéu + cabelo + gema = cinco matizes brigando num
  sprite pequeno. A regra prática dos guias de avatar/personagem pequeno é
  uma cor dominante, uma de apoio e um acento — o resto é neutro.
- Inimigos/chefes em código seguem a mesma economia: um marcador de forma +
  uma cor-assinatura por chefe, e a cor-assinatura não pode ser a cor que o
  jogador provavelmente escolheu para o manto naquela missão sem um segundo
  separador (tamanho, outline, brilho). Chefe roxo contra mago de manto roxo
  precisa de silhueta e escala muito diferentes — e tem, se a proporção for
  usada como na seção 2.

## 8. Customização sem quebrar a leitura: camadas, grades curadas e prévia honesta

**Princípio.** Terraria e Stardew Valley resolvem customização do mesmo jeito
estrutural: o personagem é **camadas** (pele → olhos → cabelo → roupa →
acessório/hat por cima), cada camada é um desenho próprio na mesma grade, e
cor entra como tingimento de camada, não como repintura do todo. O que muda entre eles é o quanto de liberdade de cor dão: os dois oferecem muitos tons de pele e estilos, mas a cor de cabelo/roupa em Stardew passa por seletor com limites do próprio sistema, e em Terraria as tinturas (dyes) são aplicadas por peça com regras próprias — inclusive o aviso de que tingir pode atingir partes inesperadas, como pele em certas calças. A lição estrutural é: **identidade é farta (pele, cabelo, rosto), roupa é onde se conta, e cor é escolha dentro de uma paleta que o artista preparou** — mesmo quando parece livre. E o problema clássico "chapéu sobre cabelo" se resolve com regra (mostrar ou esconder o cabelo conforme o chapéu), não desenhando todas as combinações.

**Fontes.**
- Wiki/guia: [Guide:Vanity — Terraria Wiki](https://terraria.fandom.com/wiki/Guide:Vanity) (slots de vaidade, tinturas por peça, acessórios visíveis por categoria — só um por categoria aparece por vez).
- Análise técnica de terceiros: [Pixel-Art People: Characters and a Creator on iPhone — Blake Crosley](https://blakecrosley.com/blog/pixel-art-characters-on-iphone) (Terraria divide o jogador em camadas nomeadas, com cabelo atrás e na frente do corpo; Stardew resolve chapéu-sobre-cabelo com regra por chapéu; identidade farta, cor como escolha de paleta do artista).
- Wiki: [The Player — Stardew Valley Wiki (revisão citada)](https://wiki.stardewvalley.net/mediawiki/index.php?title=The_Player&diff=prev&oldid=191255) (24 tons de pele, dezenas de cabelos/roupas/acessórios, cor de olho/cabelo/calça por sliders, randomizar aparência, mudar depois sem custo de gameplay).
- Análise técnica de terceiros: [Character Customization — Stardew Valley (DeepWiki)](https://deepwiki.com/veywrn/StardewValley/4.2-character-customization) (tons de pele por recolorização de regiões da textura base; roupas/acessórios como texturas separadas compostas na renderização).
- Guia de materiais: [Soft materials: cloth, skin, hair — Pixeli](https://pixeli.pebbly.space/knowledge/rules/23-materials-soft) (pele pede 3–4 tons com passos apertados; pele profunda precisa de faixa de valor longa e pouca viagem de matiz; cabelo é massa com banda de luz, não fios; cabelo preto também precisa de rampa azul-preta para ter forma).

**Como aplicar no Arcane War.**
- Nossa "camada" é a recolorização por parte: mapear as 29 cores do sprite para grupos (manto, chapéu, pele, cabelo, gema, neutros/outline intocados) e trocar cada grupo pela rampa da cor escolhida, preservando a relação sombra/base/luz de cada pixel original. Isso é exatamente o tingimento por camada de Terraria/Stardew, sem sprite novo.
- Pele: oferecer **faixa ampla e digna de tons** (pelo menos 6, do muito claro ao profundo), cada um com rampa própria — não é o mesmo tom escurecido, porque pele profunda clareia diferente (faixa de valor longa, matiz quase parado) e pele clara avermelha na sombra. Olhos e outline do rosto não mudam com o tom de pele.
- Cabelo: cor como massa. Se o cabelo aparece pouco sob o chapéu, a cor dele precisa ser mais saturada/clara para registrar; cabelo preto puro vira buraco — usar preto azulado com luz. Loiro/branco/grisalho precisam de sombra quente para não fundir com pele clara nem com neve.
- Chapéu × cabelo: regra simples, como Stardew — acessório de cabeça (pena, laço, estrela, coroa) sempre por cima do chapéu, nunca esconde o cabelo nem o rosto. Sem exceção, sem combinação especial para desenhar.
- Prévia honesta: personagem grande animado + personagem em tamanho real de fase + troca rápida de fundo (floresta escura / vila clara / neve) na própria tela de criação. Botão **aleatório** (Stardew tem; é como o jogador descobre combinações boas) e botão **voltar ao clássico**. Nome aparece sobre o personagem na prévia, no mesmo estilo do jogo.
- Guardrails suaves, sem proibir a escolha do jogador: aviso quando manto e chapéu têm valor quase igual, quando cabelo e pele se fundem, ou quando tudo ficou escuro demais para a fortaleza — sempre mostrando o problema na prévia em tamanho real, e deixando o jogador confirmar mesmo assim. Outline + gema acesa + rim light nas fases escuras são a rede de segurança que torna qualquer combinação jogável.

## 9. A vassoura como personagem: objeto com silhueta, cor e movimento próprios

**Princípio.** Objeto que o jogador pilota é lido como personagem: precisa de silhueta própria (seção 1), paleta curta com um acento (seção 3) e movimento secundário (seção 6). Em Owlboy, voar é o estado principal e o personagem tem dezenas de estados de voo/reação; aqui não temos esse orçamento, então o código carrega: inclinação, atraso das cerdas, capa atrás, rastro. A vassoura também não pode competir com o mago: ela é o apoio diagonal, ele é o ponto focal — cor da vassoura mais neutra/menos saturada que manto e gema.

**Como aplicar no Arcane War (desenho em código).**
- Forma: cabo longo e grosso (largura que sobrevive no celular), leque de cerdas bem aberto em triângulo arredondado, 2–3 faixas de amarração perto do leque, ponta do cabo com um remate pequeno (anel/estrela) que marca a frente. Diagonal padrão levemente inclinada; inclina mais ao subir, nivela/embica ao descer.
- Cor: madeira em rampa quente de 3 tons (sombra marrom-fria, base marrom, luz dourada), cerdas em palha/dourado dessaturado com linhas internas marrom-escuras, amarração na cor da gema ou do chapéu do jogador — amarra a vassoura ao personagem criado, sem custo. Outline escuro contínuo, na mesma espessura do mago.
- Movimento: cerdas ondulam com atraso em relação ao cabo, capa/cachecol do mago voam atrás, partículas curtas saem do leque (não do cabo), leve balanço vertical no voo parado. Ao acelerar, esticar levemente o conjunto na diagonal; ao frear, comprimir — squash & stretch de 1–2 px na escala do sprite.
- Leitura: testar a vassoura em preto sólido e contra céu claro e floresta escura. Se em preto ela não disser "vassoura com mago em cima", aumentar o leque e o comprimento do cabo antes de adicionar qualquer detalhe.

## 10. Inimigos e chefes em código: família legível, chefe inesquecível

**Princípio.** Inimigo comum se lê pela família (forma + comportamento + cor); chefe se lê pelo indivíduo (marcador único + escala + cor-assinatura). Shovel Knight separou os chefes por máscara e tema; Blasphemous testava cada sprite contra cenas reais para garantir distinção do fundo; Dead Cells desenha telegrafo exagerado porque o jogador tem ~200 ms para reagir. Com 76 chefes gerados por combinação de sprite + tinta + acessório, o risco é o oposto: combinações diferentes no papel que o olho lê como "o mesmo chefe de outra cor".

**Como aplicar no Arcane War.**
- Garantir que a combinação de chefe varie **pelo menos dois eixos visíveis**: forma/acessório (chifre, asa, coroa, cauda, arma) **e** cor-assinatura ou proporção. Só tinta diferente não conta como chefe diferente para o olho.
- Telegrafo sempre na cor reservada de perigo e com pose/silhueta própria (levantar, brilhar, recuar antes de atacar) — a customização do jogador nunca usa essa cor do mesmo jeito, para não confundir "eu" com "ameaça".
- Inimigos comuns mantêm paleta curta (4–8 cores, como já estão) e um acento só (olho, ferrão, núcleo). Se um inimigo novo em código precisar de mais de ~10 cores para ler, a forma está fraca — voltar à silhueta.
- Chefe em fase escura ganha o mesmo tratamento do mago: borda/rim discreto ou acento claro garantido, para a luta não virar caça ao sprite.

---

## Recomendações acionáveis (aplicar direto)

1. **Silhueta intocável:** chapéu pontudo + manto/capa triangular + varinha para fora do corpo em toda combinação. Acessório só entra se adicionar marcador legível em preto sólido, no tamanho real da fase e do celular, dos dois lados.
2. **Recolorir por rampa, nunca por cor chapada:** cada parte (manto, chapéu, pele, cabelo) troca por rampa de 3 tons (sombra/base/luz) com hue shifting — sombra ~10–15° mais fria e mais escura, luz ~10° mais quente e mais clara. Preservar qual pixel era sombra/base/luz no sprite original.
3. **Outline não se recolore:** manter o outline escuro atual como âncora em qualquer combinação. Acessório em código usa outline colorido (versão bem escura e fria da própria cor), com trecho superior/esquerdo um degrau mais claro (selout simples).
4. **Grade curada, sem seletor livre de RGB:** oferecer as cores das tabelas abaixo. Botão aleatório só sorteia dentro da grade. Botão "clássico" volta ao visual atual.
5. **Regra de valor:** manto, chapéu, cabelo e pele nunca com o mesmo valor entre vizinhos. Se a combinação colar valores, mostrar aviso na prévia em tamanho real — sem proibir.
6. **Ponto focal garantido:** gema sempre saturada e clara, com núcleo quase branco; rosto sempre separado do cabelo por valor. Mesmo com tudo escuro, gema + rosto marcam o jogador.
7. **Cores reservadas fora da grade:** não oferecer o vermelho/magenta exato de projétil inimigo/perigo, nem o ciano exato de cristal, nem o dourado exato de recompensa como cor de manto/chapéu. Vermelho de manto é carmim/vinho; azul é azul de tecido, não ciano de cristal.
8. **Prévia honesta e animada:** personagem grande ciclando idle → corrida → pulo → tiro (acessório com atraso de 1 frame), ao lado do personagem em tamanho real de fase, com troca de fundo floresta escura / vila clara / neve. Nome sobre o personagem.
9. **Fases escuras:** rim light fino e frio em código na borda do mago (e dos chefes), sem alterar as cores escolhidas. Em neve/fundo claro, quem separa é o outline — por isso ele não se recolore (item 3).
10. **Hit/estado por cima da customização:** flash branco cobre sprite + acessório; poder pronto pulsa na gema. Nunca mudar manto/cabelo do jogador para indicar estado.
11. **Vassoura:** diagonal longa, cabo grosso, leque de cerdas bem aberto, 2–3 amarrações (uma na cor da gema ou do chapéu), madeira/palha em rampas de 3 tons menos saturadas que o mago, outline na espessura do mago, inclinação por velocidade, cerdas e capa com atraso, partículas saindo do leque. Testar em preto sólido antes de detalhar.
12. **Chefes:** variar pelo menos dois eixos visíveis (forma/acessório + cor-assinatura ou proporção); telegrafo na cor reservada de perigo com pose própria; inimigo comum com paleta curta e um acento só.
13. **Teste final antes de publicar:** matriz rápida de combinações extremas (tudo escuro, tudo claro, manto = chapéu, cabelo = pele, loiro na neve, preto na fortaleza) nos fundos reais das 6 missões, em tamanho de celular. Se alguma combinação sumir, corrigir com outline/rim/gema — não removendo a escolha do jogador.

### Paletas seguras por parte (hex sugeridos)

Formato: **sombra / base / luz**. São pontos de partida testáveis, não arte copiada de nenhum jogo. Valores pensados para separar de fundo escuro e claro com o outline atual.

**Tom de pele (6 opções, faixa ampla):**

| Opção | Sombra | Base | Luz |
|---|---|---|---|
| Muito clara | `#C98A6B` | `#F2C49B` | `#FFE3C2` |
| Clara | `#B97A5A` | `#E8B088` | `#FFD9B0` |
| Média | `#9C5F43` | `#C98A5E` | `#E8B98A` |
| Morena | `#7D4A33` | `#A96B47` | `#C98F66` |
| Profunda | `#5C3626` | `#7D4E35` | `#A06B4A` |
| Muito profunda | `#3E251B` | `#5A3828` | `#7D5540` |

**Cor do cabelo (10 opções; preto é azulado, nunca preto puro):**

| Opção | Sombra | Base | Luz |
|---|---|---|---|
| Preto azulado | `#141824` | `#262E42` | `#46536E` |
| Castanho escuro | `#2E1D16` | `#4A2E20` | `#6E4A33` |
| Castanho | `#4A2C1A` | `#6E452A` | `#96683F` |
| Ruivo | `#6E2A1E` | `#A84A2A` | `#D97A45` |
| Loiro | `#8A6428` | `#C49A45` | `#EBCB7A` |
| Grisalho/branco | `#8A93A6` | `#C3CAD8` | `#F2F4F8` |
| Rosa | `#8A3A5E` | `#C95E8A` | `#F2A0BE` |
| Roxo | `#3A2A6E` | `#5E45A8` | `#8A6ED9` |
| Azul | `#1E3A6E` | `#2E5EA8` | `#5E93D9` |
| Verde | `#1E4A33` | `#2E7A52` | `#54B07E` |

**Cor do manto/capa (10 opções; valores médios-escuros, saturação de tecido):**

| Opção | Sombra | Base | Luz |
|---|---|---|---|
| Carmim | `#4A1220` | `#7A1E33` | `#A83A52` |
| Roxo arcano | `#2A1E52` | `#46307E` | `#6A4FA8` |
| Azul noite | `#16263F` | `#24456E` | `#3E6A9E` |
| Verde floresta | `#14301F` | `#1F5233` | `#357A4D` |
| Teal | `#10333A` | `#1A5560` | `#2E7F8A` |
| Vinho | `#38101F` | `#5C1A33` | `#84304D` |
| Marrom couro | `#33200F` | `#54361C` | `#7A5633` |
| Cinza pedra | `#2E323E` | `#4A5060` | `#6E7688` |
| Branco gelo | `#9AA8BE` | `#D6DEEA` | `#FFFFFF` |
| Preto eclipse | `#101018` | `#1E1E2E` | `#38384E` |

**Cor do chapéu (mesma grade do manto, com duas extras claras para contraste quando o manto é escuro):** usar as 10 acima + dourado velho (`#6E5214` / `#A87F24` / `#D9B045`) e areia (`#7A6238` / `#A88A52` / `#D6BE8A`). Sugerir por padrão chapéu de valor diferente do manto (manto escuro → chapéu médio/claro e vice-versa), sem travar a escolha.

**Cor da gema da varinha (8 opções; sempre viva, núcleo quase branco `#FFFFFF` de 1–2 px):**

| Opção | Base | Brilho |
|---|---|---|
| Ciano arcano | `#35C8F0` | `#B8F2FF` |
| Violeta | `#9A5CFF` | `#DCC2FF` |
| Rosa magia | `#FF5CA8` | `#FFC2DE` |
| Verde vida | `#3ED97A` | `#B8FFD6` |
| Âmbar | `#FFB02E` | `#FFE3A8` |
| Vermelho fogo | `#FF4A3D` | `#FFC4B8` |
| Azul profundo | `#3D7BFF` | `#B8D4FF` |
| Branco estrela | `#EAF2FF` | `#FFFFFF` |

Evitar gema da mesma cor+valor do manto escolhido: se colidir, a prévia avisa e o núcleo branco + pulso mantêm a leitura.

### Acessórios recomendados (desenhados em código, por ordem de leitura)

1. **Cachecol longo** — maior ganho de silhueta e de movimento (voa atrás, atraso de 1 frame). Cor amarrada à gema ou ao chapéu.
2. **Pena alta no chapéu** — marcador vertical, lê de longe, balança no idle/corrida.
3. **Laço grande** (atrás ou ao lado do chapéu) — forma de borboleta reconhecível em preto.
4. **Livro/mochila nas costas** — massa atrás do corpo, assimetria que marca direção; capa continua visível por cima/ao lado.
5. **Estrela grande na ponta do chapéu** — ponto de brilho no topo, combina com a gema sem competir (menor, sem pulso).
6. **Coroa de folhas/ramos** — silhueta irregular sobre a aba do chapéu; verde dessaturado para não brigar com manto verde (avisar se colidir).
7. **Chifres curtos curvados** — marcador forte; cuidar para não ler como inimigo/chefe (tamanho pequeno, cor clara/osso).
8. **Óculos redondos grandes** — não muda silhueta, muda o rosto; aro grosso e escuro, lente clara translúcida. Só funciona grande.
9. **Nenhum** — opção legítima e padrão clássico; a silhueta base já é completa.

Evitar como acessório principal: broche, brinco, cinto fino, botões, estampa no manto — somem no tamanho de fase e só aparecem na prévia grande (podem existir como enfeite secundário, nunca como a escolha vendida).

### Regras de contraste/outline (resumo para o implementador)

- Outline escuro atual intocado em toda combinação; acessório com outline colorido + selout simples (topo/esquerda um degrau mais claro).
- Degrau de valor visível entre partes vizinhas (rosto/cabelo, cabelo/chapéu, chapéu/manto, corpo/fundo); conferir em escala de cinza e em tamanho real, não só com zoom.
- Personagem mais saturado/contrastado que o fundo; fundo escuro pede rim light, fundo claro pede outline — os dois já estão previstos sem mudar a cor do jogador.
- Saturação máxima só na gema (e no perigo inimigo, que é reservado). Manto/chapéu/cabelo em saturação de tecido/cabelo, não de neon.
- Nenhuma linha ou membro abaixo da espessura que sobrevive no celular; detalhe de 1 px só onde o sprite atual já usa 1 px (núcleo da gema, brilho do olho).

---

## Fontes consultadas (formato de cada uma)

Guias e tutoriais:
- [Comfy Engine — Pixel art character sprites](https://comfyengine.org/blog/pixel-art-character-sprites/) · [Colour palettes for pixel art](https://comfyengine.org/blog/color-palettes-for-pixel-art/)
- [SpriteGen — How to Draw a Pixel Art Character](https://www.spritegen.io/guides/how-to-draw-a-pixel-art-character/)
- [Pixekai — Pixel Art Character Design](https://pixekai.com/blog/pixel-art-character-design-basics)
- [PixelPatternMaker — How to Choose a Pixel Art Color Palette](https://www.pixelpatternmaker.com/guides/how-to-choose-a-pixel-art-palette/)
- [Pixel-Editor.com — Pixel Art Outlines & Anti-Aliasing](https://www.pixel-editor.com/articles/pixel-art-outlines)
- [Neverknights — Pixel Art Outlines: Black, Colored or Selective](https://neverknights.de/en/tutorials/pixel-art-outlines/)
- [Pixor — Pixel art outline styles](https://pixor.art/learn/outlines/)
- [Derek Yu — Pixel Art Tutorial: Basics](https://www.derekyu.com/makegames/pixelart.html) (tutorial clássico do criador de Spelunky)
- [Pedro Medeiros/Saint11 — Aseprite Animation Basics, via Scribd](https://www.scribd.com/document/550407955/Pedro-Medeiros-A-basic-Aseprite-animation) (série Pixel Grimoire; artista de Celeste)
- [Pixeli — Timing and spacing](https://pixeli.pebbly.space/knowledge/rules/40-timing-and-spacing) · [Soft materials: cloth, skin, hair](https://pixeli.pebbly.space/knowledge/rules/23-materials-soft)

Bastidores, entrevista e desenvolvedores falando:
- [Thomas Vasseur (Motion Twin) — Using a 3D pipeline for 2D animation in Dead Cells, reprodução do artigo da Gamasutra/Game Developer](https://fxrnd.tistory.com/106) (post-mortem/artigo de bastidores)
- [The Game Kitchen — How characters are created, atualização de Kickstarter de Blasphemous](https://www.kickstarter.com/projects/828401966/blasphemous-dark-and-brutal-2d-non-linear-platform/posts/1899193)
- [Yacht Club Games — entrevista sobre Shovel Knight, Gameverse](https://gameverse.com/2013/05/03/interview-the-crew-at-yacht-club-games-talks-shovel-knight-part-i/)

Análises de terceiros e wikis:
- [Game Design Lab — Celeste: Art Direction & Visual Language](https://teemo.dev/game-design/celeste/systems/art-direction-and-visual-language/) · [Hollow Knight: Art Direction & Visual Language](http://teemo.dev/game-design/hollow-knight/systems/art-direction-and-visual-language/)
- [Design by Curio — What is Hollow Knight?](https://designbycurio.com/learn/hollow-knight-hallownest-2017)
- [Pixel Dango — Dead Cells Art Style](https://pixeldango.com/posts/dead-cells-art-style.html/)
- [RetroStyle/ArtStation — Blasphemous Pixel Art: Gothic Detail at 2D Scale](https://retrostyle-games1.artstation.com/blog/G9pjq/blasphemous-pixel-art-gothic-detail-at-2d-scale)
- [VideoCue — Owlboy Detailed Pixel Art](https://videocue.io/looks/owlboy-detailed-pixel-art)
- [Shovel Knight — Wikipedia](https://en.wikipedia.org/wiki/Shovel_Knight)
- [Terraria Wiki — Guide:Vanity](https://terraria.fandom.com/wiki/Guide:Vanity)
- [Stardew Valley Wiki — The Player (revisão citada)](https://wiki.stardewvalley.net/mediawiki/index.php?title=The_Player&diff=prev&oldid=191255)
- [Blake Crosley — Pixel-Art People: Characters and a Creator on iPhone](https://blakecrosley.com/blog/pixel-art-characters-on-iphone) (análise de sistemas em camadas: Terraria, Stardew e outros)
- [DeepWiki — Stardew Valley Character Customization](https://deepwiki.com/veywrn/StardewValley/4.2-character-customization) (análise técnica de terceiros)
- [a327ex — Code-drawn expressive characters: research notes](https://a327ex.com/files/delve-deep-my-unstoppable-machine-1--a009-character-research) (notas de pesquisa sobre estados legíveis e movimento secundário em código)

Nenhum vídeo foi assistido inteiro para este estudo; nenhuma arte, personagem ou asset de outro jogo foi copiado. Só princípios, aplicados ao mago, à vassoura, aos inimigos e aos chefes do Arcane War.

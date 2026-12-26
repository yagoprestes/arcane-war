# Arcane War – A Guerra dos Magos (Godot 4)

Jogo 2D de ação e plataforma em pixel art, com clima gótico de castelo.
Você é um jovem mago de combate contra a Ordem do Eclipse. São **6 missões**
com chefão no final, em **progressão**: só a Missão 1 começa liberada e
vencer uma missão desbloqueia a próxima, um **poder novo** e uma
**melhoria** para escolher. O progresso (missões, estrelas, recordes,
melhorias, cristais) fica **salvo** entre sessões.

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

| Missão | Cenário | Arquivo | Chefão | Poder que libera ao vencer |
|---|---|---|---|---|
| 1 | Floresta dos Sussurros | `floresta.png` | Aranha Demoníaca | Raio |
| 2 | Vila de Eldoria | `vila.png` | Cavaleiro das Trevas | Gelo |
| 3 | Academia Arcana | `academia.png` | Guardião da Academia | Explosão |
| 4 | Ruínas Antigas | `ruinas.png` | Feiticeiro das Trevas | Granada |
| 5 | Montanhas de Drakmor | `montanhas.png` | Serpente do Gelo | NOVA |
| Final | Fortaleza do Eclipse | `fortaleza.png` | Nyxaroth | — |

Varinha, Fogo e Luz já começam liberados (a Luz é essencial desde a
Missão 1). Na tela de seleção, missão com **cadeado** abre vencendo a
anterior; as **estrelas** (1 a 3 por missão: vencer, vencer rápido e
coletar bem) e o **recorde** de pontos ficam salvos — motivo pra rejogar.

## O que tem de novo (v3.0.0) — interface primeiro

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
quando o escudo do cavaleiro barra seu tiro de frente (acerte por trás ou
por cima!), **sem trava de matar todos** para avançar, buracos pequenos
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
4. **Raio** – rápido e atravessa inimigos (vença a Missão 1)
5. **Gelo** – deixa o inimigo lento (vença a Missão 2)
6. **Explosão** – dano em área (vença a Missão 3)
7. **Granada** – arco com explosão grande (vença a Missão 4)
8. **NOVA** – golpe especial que limpa a tela (vença a Missão 5;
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
- `scripts/level_data.gd` – as 6 missões: nome, cenário (`fundo`),
  chefão, vida, mistura/ritmo de inimigos, cor do chão, altura das
  plataformas, posição do segredo e tempo para a estrela de velocidade.
- `assets/sprites/` e `assets/backgrounds/` – os PNGs pixel art.
- `tools/generate_sprites.py` – o script que desenha os sprites.
- `tools/teste_v3.gd` – teste headless da v3 (35 verificações: bloqueio,
  tiro/combo/cristal, chefão, vitória, cartas, save, 6 missões, touch).
- `tools/capturas_v3.gd` – gera capturas reais de cada tela para conferir.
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

- As missões variam cenário, inimigos, ritmo, plataformas, segredo e
  chefão, mas ainda compartilham a estrutura geral de fase (chão, pontes
  e arena). Desenho de fase totalmente próprio por missão é o próximo passo
  (ver [docs/ESTUDO-PIXEL-ART.md](docs/ESTUDO-PIXEL-ART.md), seção 7).
- Os cenários são recortes da imagem de referência (parallax simples,
  sem camadas separadas; pode ter uma emendinha no canto superior esquerdo).
- Os sprites são pixel art desenhada por código: originais, mas você pode
  trocar pelos seus desenhos mantendo os nomes dos arquivos.
- O save fica no navegador/aparelho onde você jogou (PC e celular têm
  progressos separados).

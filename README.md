# Arcane War – A Guerra dos Magos (Godot 4)

Jogo 2D de ação e plataforma em pixel art, estilo run-and-gun (Metal Slug) com
clima gótico de castelo. Você é um jovem mago de combate contra a Ordem do
Eclipse. As **6 missões** são selecionáveis numa tela de escolha de cenário
e jogáveis, cada uma com chefão no final.

Os cenários são os da **imagem de referência que você enviou**, recortados
um a um (rótulos removidos) em `assets/backgrounds/`:

| Missão | Cenário | Arquivo | Chefão |
|---|---|---|---|
| 1 | Floresta dos Sussurros | `floresta.png` | Aranha Demoníaca |
| 2 | Vila de Eldoria | `vila.png` | Cavaleiro das Trevas |
| 3 | Academia Arcana | `academia.png` | Guardião da Academia |
| 4 | Ruínas Antigas | `ruinas.png` | Feiticeiro das Trevas |
| 5 | Montanhas de Drakmor | `montanhas.png` | Serpente do Gelo |
| Final | Fortaleza do Eclipse | `fortaleza.png` | Nyxaroth |

A tela de título usa a Academia Arcana deslizando atrás do menu, e durante
a fase o cenário anda em **parallax** (mais devagar que o mundo). Cada
missão muda também a mistura de inimigos, as cores do solo (neve nas
Montanhas, pedra roxa nas Ruínas etc.) e a vida do chefão (vai ficando
mais difícil). **Cada chefão tem sprite próprio**: aranha, cavaleiro das
trevas, gárgula guardiã, feiticeiro, serpente do gelo e Nyxaroth. O fundo
se repete **espelhado** (sem emenda no meio da tela) e as plataformas têm
pilares de pedra. Sendo honesto: as missões ainda reaproveitam o desenho
de fase da Missão 1 — fases com desenho próprio são o próximo passo.

Sprites de personagens desenhados por script (`tools/generate_sprites.py`),
sem assets, personagens ou músicas de terceiros. O script que recortou os
cenários da sua imagem ficou em `tools/recortar_cenarios.py`.

## Como abrir e jogar (passo a passo)

1. Baixe o **Godot 4** grátis em https://godotengine.org/download
   (versão "Standard", não precisa da .NET/C#). Não precisa instalar: é só
   descompactar e abrir o executável.
2. Descompacte o ZIP deste projeto numa pasta sua.
3. No Godot, clique em **Importar**, selecione o arquivo `project.godot`
   desta pasta e confirme.
4. Com o projeto aberto, aperte **Play** (botão ▶ no canto superior direito,
   ou tecla **F5**).
5. Na tela de título, clique em **JOGAR** (ou aperte Enter) e escolha a
   missão clicando num cenário (ou teclas **1 a 6**).

## Controles

| Ação | Tecla / mouse |
|---|---|
| Andar | **A/D** ou setas ←/→ |
| Pular | **Espaço**, W ou ↑ |
| Agachar | **S** ou ↓ |
| Mirar | **Mouse** (a mira segue o cursor) |
| Atirar | **Botão esquerdo do mouse** (segurar atira sem parar) ou tecla **J** |
| Trocar de poder | **1 a 8**, **Q/E**, roda do mouse ou clique na barrinha |
| Golpe especial (NOVA) | Poder **8**, com o medidor em 100% |
| Voar na vassoura | Pegue a vassoura na fase; **W/S** sobe e desce |
| Pausar | **Esc** ou **P** |

## A barrinha de poderes

1. **Varinha** – tiro rápido, munição infinita
2. **Fogo** – dano alto
3. **Luz** – feixe dourado que **espanta aranhas e fantasmas** (eles fogem!)
4. **Raio** – rápido e atravessa inimigos
5. **Gelo** – deixa o inimigo lento
6. **Explosão** – dano em área
7. **Granada** – arco com explosão grande
8. **NOVA** – golpe especial que limpa a tela (medidor enche derrotando inimigos)

Detalhes que você pediu e estão no jogo: mira no cursor, texto **BLOQUEIO**
quando o escudo do cavaleiro barra seu tiro de frente (acerte ele por trás ou
por cima!), **sem trava de matar todos** para avançar, buracos pequenos com
ponte (passáveis com folga), fantasmas que atravessam obstáculos, vassoura
voadora, checkpoints, itens de vida/munição e chefão com barra de vida,
saltos, cuspe venenoso e reforços.

## Como editar (você é o dono do jogo)

- `scripts/main.gd` – o jogo inteiro: jogador, inimigos, chefão, HUD e título.
  Está comentado em português. Procure por `_build_level()` para mudar a fase
  (posições de inimigos, plataformas, itens) e `_update_boss()` para o chefão.
- `scripts/powers.gd` – a barrinha de poderes (nome, cor, dano, munição).
- `scripts/level_data.gd` – as 6 missões: nome, cenário (`fundo`), chefão,
  vida do chefão, mistura de inimigos e cor do chão. Para trocar o cenário
  de uma missão, mude o campo `fundo` para outro PNG de
  `assets/backgrounds/` (sem o `.png`). Para usar uma imagem sua nova,
  salve o PNG nessa pasta e aponte o `fundo` para ele.
- `assets/sprites/` e `assets/backgrounds/` – os PNGs pixel art.
- `tools/generate_sprites.py` – o script que desenha os sprites. Edite as
  cores/formas e rode `python3 tools/generate_sprites.py` (precisa do Pillow:
  `pip install pillow`) para regenerar. Ou desenhe os seus no Piskel/Aseprite
  e substitua os PNGs mantendo os mesmos nomes.

Dica de primeira vez no Godot: aperte **F6** para rodar só a cena aberta e
**F5** para rodar o jogo todo. Se algo quebrar, o painel **Debugger** na parte
de baixo mostra a linha do erro.

## Física

- **Movimento com aceleração e atrito**; na Missão 5 o **gelo escorrega**
  (demora pra acelerar e pra parar) e o **vento das Montanhas** empurra,
  mais forte no ar, com neve voando.
- **Pulo com sensação**: sobe leve, paira um instante no topo, cai mais
  rápido; soltar o botão corta a subida (pulo curto). Coyote time e
  buffer de pulo inclusos; poeira ao impulsionar e ao pousar.
- **Knockback**: acertar inimigo empurra ele (cavaleiro pesado empurra
  pouco); tomar dano joga você para trás e para cima.
- **Morte com física**: o corpo do inimigo sai voando girando, cai e
  quica no chão. Detritos e partículas caem com gravidade e ricocheteiam.
- **Granada em arco** que quica uma vez no chão antes de explodir.
- **Plataformas altas cedem**: tremem e quebram depois de ~1 segundo em
  cima (voltam após alguns segundos). Não fique parado nelas!

## Limitações honestas desta versão

- As 6 missões são jogáveis, mas reaproveitam o desenho de fase e o sprite
  de fase da Missão 1 (mudam cenário, inimigos, cores do solo, chefão
  com sprite próprio e dificuldade). Desenho de fase próprio por missão
  ainda não existe.
- Os cenários são recortes da imagem de referência: bonitos, mas é uma
  imagem só por missão (parallax simples, sem camadas separadas) e a
  remoção dos rótulos foi feita por clonagem — pode ter uma emendinha
  visível no canto superior esquerdo se olhar de perto.
- Ainda **não tem música/efeitos sonoros** (próximo passo sugerido).
- Controles de **teclado e mouse** (sem touch de celular por enquanto).
- O progresso **não salva** entre sessões ainda.
- Os sprites são pixel art desenhada por código: bonitos e originais, mas
  você pode trocar pelos seus desenhos quando quiser deixar com a sua cara.

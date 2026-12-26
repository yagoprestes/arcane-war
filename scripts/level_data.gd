extends RefCounted
## Missoes do Arcane War. Os 6 cenarios vieram da imagem de referencia do
## Hiago (recortada em assets/backgrounds/). Todas sao selecionaveis e
## jogaveis reaproveitando a jogabilidade da Missao 1, com cenario, mistura
## de inimigos, cores do solo e chefao (nome, sprite proprio e vida)
## diferentes em cada uma.
## Para trocar o cenario de uma missao, mude o campo "fundo" para o nome do
## PNG em assets/backgrounds/ (sem a extensao .png). "boss_sprite" e o nome
## do PNG do chefao em assets/sprites/ (sem .png). "solo_topo", "solo_corpo"
## e "solo_linha" sao as cores do chao/plataformas, combinando com o cenario.

const MISSIONS := [
	{"nome":"Missao 1 - Floresta dos Sussurros", "fundo":"floresta",
		"boss":"Aranha Demoniaca", "boss_sprite":"boss_spider", "boss_hp":260.0,
		"jogavel":true,
		"inimigos":["spider","bat","ghost","spider","knight","bat"],
		"solo_topo":Color(0.32, 0.62, 0.42), "solo_corpo":Color(0.16, 0.24, 0.30),
		"solo_linha":Color(0.10, 0.16, 0.22)},
	{"nome":"Missao 2 - Vila de Eldoria", "fundo":"vila",
		"boss":"Cavaleiro das Trevas", "boss_sprite":"boss_knight", "boss_hp":320.0,
		"jogavel":true,
		"inimigos":["knight","bat","spider","knight","ghost","bat"],
		"solo_topo":Color(0.78, 0.62, 0.45), "solo_corpo":Color(0.38, 0.30, 0.34),
		"solo_linha":Color(0.26, 0.20, 0.26)},
	{"nome":"Missao 3 - Academia Arcana", "fundo":"academia",
		"boss":"Guardiao da Academia", "boss_sprite":"boss_guardian", "boss_hp":380.0,
		"jogavel":true,
		"inimigos":["ghost","knight","bat","ghost","spider","knight"],
		"solo_topo":Color(0.55, 0.62, 0.78), "solo_corpo":Color(0.24, 0.27, 0.42),
		"solo_linha":Color(0.16, 0.18, 0.32)},
	{"nome":"Missao 4 - Ruinas Antigas", "fundo":"ruinas",
		"boss":"Feiticeiro das Trevas", "boss_sprite":"boss_sorcerer", "boss_hp":440.0,
		"jogavel":true,
		"inimigos":["ghost","spider","ghost","bat","knight","ghost"],
		"solo_topo":Color(0.62, 0.52, 0.80), "solo_corpo":Color(0.30, 0.24, 0.44),
		"solo_linha":Color(0.20, 0.15, 0.34)},
	{"nome":"Missao 5 - Montanhas de Drakmor", "fundo":"montanhas",
		"boss":"Serpente do Gelo", "boss_sprite":"boss_serpent", "boss_hp":500.0,
		"jogavel":true,
		"inimigos":["bat","ghost","bat","spider","knight","bat"],
		"solo_topo":Color(0.92, 0.96, 1.0), "solo_corpo":Color(0.30, 0.38, 0.58),
		"solo_linha":Color(0.20, 0.26, 0.46)},
	{"nome":"Missao Final - Fortaleza do Eclipse", "fundo":"fortaleza",
		"boss":"Nyxaroth, a Entidade Ancestral", "boss_sprite":"boss_nyxaroth",
		"boss_hp":620.0, "jogavel":true,
		"inimigos":["knight","ghost","spider","knight","ghost","bat"],
		"solo_topo":Color(0.72, 0.34, 0.30), "solo_corpo":Color(0.26, 0.18, 0.30),
		"solo_linha":Color(0.17, 0.11, 0.22)},
]

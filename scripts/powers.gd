extends RefCounted
## Barrinha de poderes do Arcane War.
## Para adicionar um poder novo, copie um bloco e ajuste nome/cor/dano/municao.
## "desbloqueio" = indice do MUNDO cuja fase-marco (ultima fase do mundo)
## precisa ser VENCIDA para liberar o poder (-1 = ja vem liberado).
## Varinha, Fogo e Luz comecam liberados (a Luz e essencial desde a
## primeira fase para espantar aranhas e fantasmas); os outros chegam um
## por mundo vencido, ate a NOVA antes do mundo final.

# v4.4.0 (rebalanceamento): cooldowns maiores e municao curta obrigam
# a mirar e trocar de poder; segurar o tiro derretendo tudo nao funciona
# mais. A varinha continua infinita, mas e a opcao fraca de proposito.
const LIST := [
	{"id":"varinha","nome":"Varinha","tecla":"1","cor":Color(0.5,0.9,1.0),"dano":9,"cd":0.19,"vel":820.0,"municao":-1,"desbloqueio":-1,"alcance":560,"alcance_rotulo":"médio"},
	{"id":"fogo","nome":"Fogo","tecla":"2","cor":Color(1.0,0.45,0.15),"dano":24,"cd":0.42,"vel":640.0,"municao":24,"desbloqueio":-1,"alcance":430,"alcance_rotulo":"curto"},
	{"id":"luz","nome":"Luz","tecla":"3","cor":Color(1.0,0.92,0.55),"dano":18,"cd":0.70,"vel":0.0,"municao":16,"desbloqueio":-1,"alcance":680,"alcance_rotulo":"longo"},
	{"id":"raio","nome":"Raio","tecla":"4","cor":Color(0.75,0.6,1.0),"dano":20,"cd":0.36,"vel":1150.0,"municao":20,"desbloqueio":0,"alcance":780,"alcance_rotulo":"longo"},
	{"id":"gelo","nome":"Gelo","tecla":"5","cor":Color(0.55,0.9,1.0),"dano":16,"cd":0.38,"vel":700.0,"municao":20,"desbloqueio":1,"alcance":540,"alcance_rotulo":"médio"},
	{"id":"explosao","nome":"Explosão","tecla":"6","cor":Color(1.0,0.65,0.25),"dano":42,"cd":0.85,"vel":560.0,"municao":8,"desbloqueio":2,"alcance":480,"alcance_rotulo":"curto"},
	{"id":"granada","nome":"Granada","tecla":"7","cor":Color(0.55,1.0,0.55),"dano":50,"cd":0.95,"vel":520.0,"municao":6,"desbloqueio":3,"alcance":700,"alcance_rotulo":"arco"},
	{"id":"nova","nome":"NOVA","tecla":"8","cor":Color(1.0,0.85,0.3),"dano":80,"cd":1.20,"vel":0.0,"municao":-1,"desbloqueio":4,"alcance":520,"alcance_rotulo":"área"},
]

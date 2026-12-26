extends RefCounted
## Barrinha de poderes do Arcane War.
## Para adicionar um poder novo, copie um bloco e ajuste nome/cor/dano/municao.
## "desbloqueio" = indice do MUNDO cuja fase-marco (ultima fase do mundo)
## precisa ser VENCIDA para liberar o poder (-1 = ja vem liberado).
## Varinha, Fogo e Luz comecam liberados (a Luz e essencial desde a
## primeira fase para espantar aranhas e fantasmas); os outros chegam um
## por mundo vencido, ate a NOVA antes do mundo final.

const LIST := [
	{"id":"varinha","nome":"Varinha","tecla":"1","cor":Color(0.5,0.9,1.0),"dano":10,"cd":0.16,"vel":820.0,"municao":-1,"desbloqueio":-1},
	{"id":"fogo","nome":"Fogo","tecla":"2","cor":Color(1.0,0.45,0.15),"dano":22,"cd":0.34,"vel":640.0,"municao":40,"desbloqueio":-1},
	{"id":"luz","nome":"Luz","tecla":"3","cor":Color(1.0,0.92,0.55),"dano":16,"cd":0.55,"vel":0.0,"municao":25,"desbloqueio":-1},
	{"id":"raio","nome":"Raio","tecla":"4","cor":Color(0.75,0.6,1.0),"dano":18,"cd":0.28,"vel":1150.0,"municao":30,"desbloqueio":0},
	{"id":"gelo","nome":"Gelo","tecla":"5","cor":Color(0.55,0.9,1.0),"dano":14,"cd":0.30,"vel":700.0,"municao":30,"desbloqueio":1},
	{"id":"explosao","nome":"Explosão","tecla":"6","cor":Color(1.0,0.65,0.25),"dano":38,"cd":0.70,"vel":560.0,"municao":14,"desbloqueio":2},
	{"id":"granada","nome":"Granada","tecla":"7","cor":Color(0.55,1.0,0.55),"dano":45,"cd":0.80,"vel":520.0,"municao":10,"desbloqueio":3},
	{"id":"nova","nome":"NOVA","tecla":"8","cor":Color(1.0,0.85,0.3),"dano":70,"cd":1.20,"vel":0.0,"municao":-1,"desbloqueio":4},
]

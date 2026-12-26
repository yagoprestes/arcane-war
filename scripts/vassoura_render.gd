extends Node2D
## Renderiza a vassoura detalhada uma unica vez num SubViewport para o
## main cachear como textura (performance: ~85 desenhos viram 1).
## O desenho em si vive em main.gd (_draw_vassoura_detalhe).

var dono: Node

func _draw() -> void:
	if dono != null:
		dono._draw_vassoura_detalhe(Vector2(280, 150), 2.0, false, 0.0, 1.0, self)

extends SceneTree
## Conferencia da arte nova dos inimigos: mede o tempo de gerar_imagens()
## (24 tipos 256x256, uma unica vez) e salva cada PNG em /tmp/inimigos/.
## Rodar: xvfb-run -a ~/workspace/tools/godot-4.8/Godot_v4.8-stable_linux.x86_64 \
##   --headless --path . --script tools/capturas_inimigos.gd
## A folha de contato (/tmp/inimigos-sheet.png) e montada depois com PIL,
## incluindo cada criatura no retangulo real larg x alt do jogo.

func _init() -> void:
	var arte = load("res://scripts/inimigos_arte.gd")
	var t0 := Time.get_ticks_usec()
	var imagens: Dictionary = arte.gerar_imagens()
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("INIMIGOS_ARTE tipos=", imagens.size(), " tempo_ms=", snappedf(ms, 0.1))
	DirAccess.make_dir_recursive_absolute("/tmp/inimigos")
	for tipo in imagens:
		var img: Image = imagens[tipo]
		print("  ", tipo, " ", img.get_width(), "x", img.get_height(),
			" formato=", img.get_format())
		img.save_png("/tmp/inimigos/" + tipo + ".png")
	quit()

extends Control
## Boot: the studio splash, then the title on every launch.

const Quality = preload("res://scripts/quality.gd")


func _ready() -> void:
	if int(get_node("/root/Settings").get_value("tier")) < 0:
		await Quality.pick(self)               # first launch: time the GPU, pick LOW / MEDIUM / HIGH
	else:
		Quality.restore(get_tree())
	if not $StudioSplash.finished:
		await $StudioSplash.dismissed
	get_node("/root/Loader").go("res://scenes/title.tscn")

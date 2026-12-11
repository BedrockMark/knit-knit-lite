class_name ProductDisplayJob
extends BackgroundJob
## Gets a saved Product ready for the Gallery on a worker thread: loads it
## (knitting it again from its action log), fully relaxes it and poses it on
## its display stand. A scarf takes seconds.

## The saved product being got ready.
var product_id: String
## Set once done, unless the product could not be loaded.
var product: Product
## The display stand with the product posed on it; set once done, unless the product could not be loaded.
var stand: DisplayStand
## Why the product could not be loaded, once done; "" if it was.
var error: String = ""
var _saves: SaveFolder


## Starts getting the product `id` in `saves` ready.
func _init(saves: SaveFolder, id: String) -> void:
	_saves = saves
	product_id = id
	_start("Gallery product")


func _run() -> void:
	var loaded: LoadResult = _saves.load_product(product_id)
	if not loaded.is_ok():
		error = loaded.error
		return
	product = loaded.value as Product
	var stitch_size: Vector2 = product.stitch_size()
	var relaxed: FabricRelaxer = FabricRelaxer.relaxed(product.stitch_graph(), stitch_size)
	stand = DisplayStand.for_product(product.pattern.template, relaxed, stitch_size)

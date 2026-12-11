extends TestCase


func test_worsted_knits_18_stitches_and_24_rows_per_10_cm() -> void:
	var yarn: Yarn = Yarn.new(Color.RED, Yarn.Weight.WORSTED)
	assert_eq(yarn.gauge(), Vector2(18, 24))
	assert_true(yarn.stitch_size().is_equal_approx(Vector2(0.1 / 18.0, 0.1 / 24.0)), "stitch size in metres")


func test_each_yarn_weight_has_a_gauge() -> void:
	assert_eq(Yarn.new(Color.RED, Yarn.Weight.FINGERING).gauge(), Vector2(28, 36))
	assert_eq(Yarn.new(Color.RED, Yarn.Weight.BULKY).gauge(), Vector2(12, 16))


func test_thicker_yarn_makes_larger_stitches() -> void:
	var sizes: Array[Vector2] = []
	for weight: Yarn.Weight in [Yarn.Weight.FINGERING, Yarn.Weight.WORSTED, Yarn.Weight.BULKY]:
		sizes.append(Yarn.new(Color.RED, weight).stitch_size())
	assert_true(sizes[0].x < sizes[1].x and sizes[1].x < sizes[2].x, "wider")
	assert_true(sizes[0].y < sizes[1].y and sizes[1].y < sizes[2].y, "taller")


func test_a_yarn_keeps_its_colour() -> void:
	assert_eq(Yarn.new(Color.TEAL, Yarn.Weight.BULKY).colour, Color.TEAL)

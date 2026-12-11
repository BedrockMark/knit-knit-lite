extends TestCase
## A beanie knitted entirely through Knitting Session actions: cast on 40,
## 6 plain body rounds, then crown decreases in 8 sections down to 4 stitches.

const K2TOG := StitchTypes.K2TOG


func test_the_beanie_has_the_expected_stitch_count_in_every_round() -> void:
	var session: KnittingSession = Knitted.beanie_session()
	_knit(session, Knitted.beanie_actions())
	var counts: Array[int] = []
	var graph: StitchGraph = session.stitch_graph()
	for round_index: int in graph.round_count():
		counts.append(graph.stitches_in_round(round_index).size())
	assert_eq(counts, [40, 40, 40, 40, 40, 40, 40, 32, 32, 24, 24, 16, 16, 8, 4])


func test_the_beanie_crown_is_made_of_decreases_pulled_through_two_stitches() -> void:
	var session: KnittingSession = Knitted.beanie_session()
	_knit(session, Knitted.beanie_actions())
	var decreases: int = 0
	var graph: StitchGraph = session.stitch_graph()
	for id: int in graph.size():
		var stitch: Stitch = graph.get_stitch(id)
		if stitch.below.size() == 2:
			assert_eq(stitch.type, K2TOG, "stitch %d" % id)
			decreases += 1
	assert_eq(decreases, 36)


func test_the_beanie_follows_the_chart_to_the_end() -> void:
	var session: KnittingSession = Knitted.beanie_session()
	for action: StringName in Knitted.beanie_actions():
		assert_eq(session.expected_action(), action)
		session.apply(action)
	assert_eq(session.expected_action(), KnittingSession.BIND_OFF)
	assert_eq(session.current_round(), 15)


func test_replaying_the_action_log_reproduces_the_session() -> void:
	var original: KnittingSession = Knitted.beanie_session()
	var actions: Array[StringName] = Knitted.beanie_actions()
	# Stop mid-round, partway through the crown.
	_knit(original, actions.slice(0, 40 + 40 * 6 + 32 + 32 + 10))
	var replayed: KnittingSession = Knitted.beanie_session()
	_knit(replayed, original.action_log())
	assert_eq(replayed.phase(), original.phase())
	assert_eq(replayed.current_round(), original.current_round())
	assert_eq(replayed.stitch_position(), original.stitch_position())
	assert_eq(replayed.expected_action(), original.expected_action())
	assert_eq(replayed.action_log(), original.action_log())
	assert_true(replayed.stitch_graph().equals(original.stitch_graph()), "stitch graphs match")
	# Both continue identically.
	var rest: Array[StringName] = actions.slice(original.action_log().size())
	_knit(original, rest)
	_knit(replayed, rest)
	assert_true(replayed.stitch_graph().equals(original.stitch_graph()), "finished stitch graphs match")


func _knit(session: KnittingSession, actions: Array[StringName]) -> void:
	for i: int in actions.size():
		if session.apply(actions[i]) != KnittingSession.Result.ACCEPTED:
			fail("action %d (%s) was rejected" % [i, actions[i]])
			return

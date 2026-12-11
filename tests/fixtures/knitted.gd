class_name Knitted
extends RefCounted
## Shared test fixtures: pieces of fabric knitted through a KnittingSession.

const CAST_ON := KnittingSession.CAST_ON
const K := StitchTypes.KNIT
const K2TOG := StitchTypes.K2TOG
const BEANIE_CAST_ON := 40


## A plain stockinette tube: `rounds` knit rounds on `cast_on_count` loops.
static func tube(cast_on_count: int, rounds: int) -> StitchGraph:
	var chart: Array[Array] = []
	for i: int in rounds:
		chart.append(repeat([K], cast_on_count))
	return knit_all(KnittingSession.in_the_round(cast_on_count, chart), chart_actions(cast_on_count, chart))


## Cast on 40, 6 plain body rounds, then crown decreases in 8 sections down to 4 stitches.
static func beanie_chart() -> Array[Array]:
	var rounds: Array[Array] = []
	for i: int in 6:
		rounds.append(repeat([K], BEANIE_CAST_ON))
	rounds.append(repeat([K, K, K, K2TOG], 8))
	rounds.append(repeat([K], 32))
	rounds.append(repeat([K, K, K2TOG], 8))
	rounds.append(repeat([K], 24))
	rounds.append(repeat([K, K2TOG], 8))
	rounds.append(repeat([K], 16))
	rounds.append(repeat([K2TOG], 8))
	rounds.append(repeat([K2TOG], 4))
	return rounds


static func beanie_session() -> KnittingSession:
	return KnittingSession.in_the_round(BEANIE_CAST_ON, beanie_chart())


static func beanie_actions() -> Array[StringName]:
	return chart_actions(BEANIE_CAST_ON, beanie_chart())


static func beanie() -> StitchGraph:
	return knit_all(beanie_session(), beanie_actions())


## Every action that knits `chart` after casting on `cast_on_count` loops.
static func chart_actions(cast_on_count: int, chart: Array[Array]) -> Array[StringName]:
	var actions: Array[StringName] = []
	for i: int in cast_on_count:
		actions.append(CAST_ON)
	for chart_round: Array in chart:
		actions.append_array(chart_round)
	return actions


static func repeat(section: Array[StringName], times: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for i: int in times:
		result.append_array(section)
	return result


## Applies every action; asserts (crashes the test) if one is rejected.
static func knit_all(session: KnittingSession, actions: Array[StringName]) -> StitchGraph:
	for action: StringName in actions:
		var result: KnittingSession.Result = session.apply(action)
		assert(result == KnittingSession.Result.ACCEPTED, "fixture action rejected: %s" % action)
	return session.stitch_graph()

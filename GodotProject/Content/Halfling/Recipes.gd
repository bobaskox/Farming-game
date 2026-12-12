extends RefCounted
# Existing quern recipes. Numeric aliases remain stable in schema 22.
const FEED_PER_WHEAT := 2
const QUEUE_LIMIT := 20
const MILL := {
	0: {"id":"halfling:grind_feed","station":"halfling:quern","inputs":{"wheat":1},"outputs":{"feed":FEED_PER_WHEAT},"output_store":"mill","base_seconds":3.0,"batch_seconds":0.5,"action":95},
	1: {"id":"halfling:grind_flour","station":"halfling:quern","inputs":{"wheat":1},"outputs":{"flour":1},"output_store":"mill","base_seconds":3.0,"batch_seconds":0.5,"action":815}
}

extends RefCounted
# Existing quern recipes. Numeric aliases remain stable in schema 22.
const FEED_PER_WHEAT := 2
const QUEUE_LIMIT := 20
const MILL := {
	0: {"id":"hobbit:grind_feed","station":"hobbit:quern","inputs":{"wheat":1},"outputs":{"feed":FEED_PER_WHEAT},"output_store":"mill","base_seconds":3.0,"batch_seconds":0.5,"action":95},
	1: {"id":"hobbit:grind_flour","station":"hobbit:quern","inputs":{"wheat":1},"outputs":{"flour":1},"output_store":"mill","base_seconds":3.0,"batch_seconds":0.5,"action":815}
}

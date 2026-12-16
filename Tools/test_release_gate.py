import unittest
from release_gate import BENCH, BUDGET, NEW_FEATURE_BUDGET, compare, coverage, parse


class Gate(unittest.TestCase):
    def test_requires_both_tests(self):
        for file in [BENCH, "Tests/architecture.gd"]:
            with self.assertRaises(ValueError):
                coverage(["GodotProject/Farm.gd", file])
        coverage(["GodotProject/Farm.gd", BENCH, "Tests/architecture.gd"])

    def test_bad_output(self):
        valid = "RELEASE BENCH PASS\n" + "".join(f"METRIC {k} 10\n" for k in BUDGET)
        self.assertEqual(len(parse(valid)), len(BUDGET))
        for log in ["", "RELEASE BENCH PASS", valid + "ERROR: bad", valid + "METRIC pet 1",
                    valid.replace(" 10", " nan"), valid.replace(" 10", " 0")]:
            with self.assertRaises(ValueError):
                parse(log)

    def test_new_feature_metrics(self):
        old = dict.fromkeys(BUDGET, 100)
        new = dict(old, orchard_book=500, orchard_tasks=200)
        log = "RELEASE BENCH PASS\n" + "".join(f"METRIC {k} {v}\n" for k,v in new.items())
        self.assertEqual(parse(log, True), new)
        with self.assertRaises(ValueError):
            parse(log.replace("METRIC orchard_tasks 200\n", ""), True)
        with self.assertRaises(ValueError):
            parse(log)
        self.assertTrue(compare([(old,new)]*3)["orchard_book"]["passed"])
        self.assertIsNone(compare([(old,new)]*3)["orchard_book"]["base_us"])
        slow = dict(new, orchard_tasks=NEW_FEATURE_BUDGET["orchard_tasks"]+1)
        self.assertFalse(compare([(old,slow)]*3)["orchard_tasks"]["passed"])
        slower = dict(new, orchard_book=551)
        self.assertFalse(compare([(new,slower)]*3)["orchard_book"]["passed"])

    def test_limits_and_outlier(self):
        old = dict.fromkeys(BUDGET, 100)
        bad = dict(old, full_walk=111)
        self.assertFalse(compare([(old,bad)]*3)["full_walk"]["passed"])
        self.assertTrue(compare([(old,bad),(old,old),(old,old)])["full_walk"]["passed"])
        slow = dict(old, full_save=10001)
        self.assertFalse(compare([(slow,slow)]*3)["full_save"]["passed"])


if __name__ == "__main__":
    unittest.main()

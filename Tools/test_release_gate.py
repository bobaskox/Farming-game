import unittest
from release_gate import BENCH, BUDGET, compare, coverage, parse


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

    def test_limits_and_outlier(self):
        old = dict.fromkeys(BUDGET, 100)
        bad = dict(old, full_walk=111)
        self.assertFalse(compare([(old,bad)]*3)["full_walk"]["passed"])
        self.assertTrue(compare([(old,bad),(old,old),(old,old)])["full_walk"]["passed"])
        slow = dict(old, full_save=10001)
        self.assertFalse(compare([(slow,slow)]*3)["full_save"]["passed"])


if __name__ == "__main__":
    unittest.main()

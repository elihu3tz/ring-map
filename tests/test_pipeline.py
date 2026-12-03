import sys
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT))
from original import GitStore, original, require
from runtime import gate, compile_cache
from asserts import parse, raw_pair
from original import capture

class Pipeline(unittest.TestCase):
    def test_pipeline(self):
        with tempfile.TemporaryDirectory(dir=ROOT) as d:
            store=GitStore(Path(d)/"ledger.git")
            f=ROOT/"fixtures"
            one=gate(store,1,[f/"first.yaml",f/"first.yml"])
            self.assertEqual(one["result"]["resolved"],{"inner_radius":1})
            two=gate(store,2,[f/"real.yml"])
            self.assertEqual(two["result"]["resolved"],{"radial_growth":2})
            three=gate(store,3,[f/"third.yaml"])
            self.assertEqual(three["result"]["reopened"],{"radial_growth":2})
            self.assertEqual(two["inputs"][0],three["inputs"][1])
            self.assertTrue(three["result"]["replay_verified"])
            four=gate(store,4,[])
            five=gate(store,5,[])
            self.assertEqual(four["result"]["remainder"],five["result"]["remainder"])
            self.assertIn("last_card",five["result"]["remainder"])
            self.assertFalse(five["result"]["success"])
            self.assertEqual(len(store.history()),5)
            self.assertEqual(store.history()[0]["stages"][0],{k:v for k,v in one.items() if k!="commit"})
            with self.assertRaises(AssertionError):
                gate(store,5,[])
    def test_original(self):
        out=original([{"state":False,"statement":True}]*4)
        self.assertEqual(out["statistics"]["state"]["rate"],0)
        self.assertEqual(out["statistics"]["statement"]["rate"],1)
        self.assertEqual(original([{"state":None,"statement":True}])["statistics"]["state"]["rate"],None)
    def test_supplied_sources(self):
        files=ROOT/"source"/"saved"
        yaml=files/"code(1).yaml"
        yml=files/"code(1).yml"
        evidence=raw_pair(capture(files/"string(1) (1)(1).raw"),
                          capture(files/"string(1)(2).raw"))
        self.assertTrue(evidence["byte_comparison"]["exact_equal"])
        self.assertEqual(evidence["left"]["registers"]["WINDOWS"]["U"],2)
        self.assertEqual(evidence["left"]["registers"]["IOS"]["U"],3)
        with tempfile.TemporaryDirectory(dir=ROOT) as d:
            store=GitStore(Path(d)/"ledger.git")
            one=gate(store,1,[yaml,yml],evidence)
            self.assertFalse(one["verified"])
            self.assertFalse(one["result"]["byte_comparison"]["exact_equal"])
            self.assertTrue(one["result"]["byte_comparison"]["equal_after_explicit_outer_ascii_whitespace_test"])
            two=gate(store,2,[yml])
            self.assertFalse(two["verified"])
            three=gate(store,3,[yaml])
            self.assertFalse(three["verified"])
            self.assertTrue(three["result"]["replay_verified"])
            self.assertFalse(three["result"]["new_yaml"])
            four=gate(store,4,[])
            self.assertTrue(four["verified"])
            self.assertEqual(four["result"]["next_input"]["evidence"],evidence)
            five=gate(store,5,[])
            self.assertTrue(five["verified"])
            self.assertFalse(five["result"]["success"])
            self.assertEqual(len(five["result"]["remainder"]),12)
    def test_bytecode(self):
        self.assertIn(sys.implementation.cache_tag,compile_cache()["asserts.py"])

if __name__=="__main__": unittest.main()

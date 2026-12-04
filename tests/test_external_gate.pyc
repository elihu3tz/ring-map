import unittest
from external_gate import Evidence, K3, evaluate, external_response, application

class GateTests(unittest.TestCase):
    def test_all_masks_and_states(self):
        for auth in K3:
            for read in K3:
                for mask in [None, *range(256), -1, True, "4"]:
                    for method in ("GET", "HEAD", "POST", "PUT", "DELETE", "PATCH"):
                        r = evaluate(method, Evidence(auth, mask, read))
                        expected = method in ("GET", "HEAD") and auth is K3.T and read is K3.T and type(mask) is int and mask == 4
                        self.assertEqual(r.status, 200 if expected else 404)
    def test_denials_are_externally_identical(self):
        seen = set()
        for auth in K3:
            for mask in [None, *range(256)]:
                r = evaluate("GET", Evidence(auth, mask, K3.F))
                status, headers, body = external_response("GET", r)
                seen.add((status, tuple(headers), body))
        self.assertEqual(len(seen), 1)
        self.assertEqual(next(iter(seen))[2], b'{"error":404}')
    def test_head_no_body(self):
        for auth in K3:
            self.assertEqual(external_response("HEAD", evaluate("HEAD", Evidence(auth, 4, K3.T)))[2], b"")
    def test_nonread_does_not_call_verifier(self):
        calls = []
        def verify(env):
            calls.append(env)
            return Evidence(K3.T, 4, K3.T)
        app = application(verify)
        self.assertEqual(app({"REQUEST_METHOD":"POST"}, lambda *_: None), [b'{"error":404}'])
        self.assertEqual(calls, [])
    def test_untrusted_header_cannot_grant_read(self):
        app = application(lambda _: None)
        self.assertEqual(app({"REQUEST_METHOD":"GET","HTTP_AUTH":"T","HTTP_MASK":"4"}, lambda *_: None), [b'{"error":404}'])
    def test_verifier_failure_is_closed(self):
        def fail(_):
            raise RuntimeError("internal detail")
        self.assertEqual(application(fail)({"REQUEST_METHOD":"GET"}, lambda *_: None), [b'{"error":404}'])
    def test_success_and_audit_separation(self):
        audit=[]
        responses=[]
        app=application(lambda _: Evidence(K3.T,4,K3.T),audit.append)
        self.assertEqual(app({"REQUEST_METHOD":"GET"},lambda *x:responses.append(x)),[b'{"ACK":"T"}'])
        self.assertEqual(responses[0][0],"200 OK")
        self.assertEqual(audit[0].diagnostic,"READ_OK")

    def test_nand_output_to_input(self):
        # NOT(T) = NAND(T,T) = F; a second NAND with T returns T.
        def nand(a, b):
            return not (a and b)
        first = nand(True, True)
        second = nand(first, True)
        self.assertIs(first, False)
        self.assertIs(second, True)
        # Feedback is a test receipt, never a fresh authorization claim.
        for auth in K3:
            for read in K3:
                for mask in range(8):
                    evidence = Evidence(auth, mask, read)
                    expected = auth is K3.T and read is K3.T and mask == 4
                    output = evaluate("GET", evidence)
                    denied = nand(output.status == 200, True)
                    feedback = nand(denied, True)
                    self.assertEqual(feedback, expected)
                    self.assertEqual(evaluate("GET", evidence).status, output.status)
        print("NAND feedback: PASS (T -> F -> T; authorization unchanged)")

if __name__ == "__main__":
    unittest.main()

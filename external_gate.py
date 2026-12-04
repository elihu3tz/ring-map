"""External read-only receipt gate. No Git, network, or mutation operations."""
from dataclasses import dataclass
from enum import Enum
from typing import Callable

class K3(Enum):
    T = "T"
    F = "F"
    U = "U"

@dataclass(frozen=True)
class Evidence:
    auth: K3
    mask: int | None
    read_succeeded: K3

@dataclass(frozen=True)
class InternalReceipt:
    status: int
    diagnostic: str

def evaluate(method: str, evidence: Evidence | None) -> InternalReceipt:
    if method not in ("GET", "HEAD"):
        return InternalReceipt(404, "METHOD_DENIED")
    if not isinstance(evidence, Evidence) or evidence.auth is not K3.T:
        return InternalReceipt(404, "AUTH_DENIED" if isinstance(evidence, Evidence) and evidence.auth is K3.F else "UNKNOWN_AUTH")
    m = evidence.mask
    if m is None:
        return InternalReceipt(404, "UNKNOWN_MODE")
    if type(m) is not int or not 0 <= m <= 7:
        return InternalReceipt(404, "INVALID_MASK")
    if m == 4:
        if evidence.read_succeeded is K3.T:
            return InternalReceipt(200, "READ_OK")
        return InternalReceipt(404, "READ_NOT_VERIFIED")
    if m == 0:
        return InternalReceipt(404, "NO_ACCESS")
    if m & 3 == 3:
        return InternalReceipt(404, "WX_DENIED")
    if m & 2:
        return InternalReceipt(404, "WRITE_DENIED")
    return InternalReceipt(404, "EXEC_DENIED")

def external_response(method: str, receipt: InternalReceipt):
    """Never expose internal evidence or rejection diagnostic."""
    allowed = receipt.status == 200
    body = b"" if method == "HEAD" else (b'{"ACK":"T"}' if allowed else b'{"error":404}')
    return ("200 OK" if allowed else "404 Not Found",
            [("Content-Type", "application/json"), ("Cache-Control", "no-store"),
             ("Content-Length", str(len(body)))], body)

def application(verify: Callable, audit: Callable | None = None):
    """The host supplies a trusted resource-specific authorization/read verifier.
    The optional audit sink must be access-controlled; no external response includes it."""
    def app(environ, start_response):
        method = environ.get("REQUEST_METHOD", "")
        if method not in ("GET", "HEAD"):
            r = evaluate(method, None)
        else:
            try:
                r = evaluate(method, verify(environ))
            except Exception:
                r = InternalReceipt(404, "VERIFIER_UNAVAILABLE")
        if audit is not None:
            try:
                audit(r)
            except Exception:
                r = InternalReceipt(404, "AUDIT_UNAVAILABLE")
        status, headers, body = external_response(method, r)
        start_response(status, headers)
        return [body]
    return app

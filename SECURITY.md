# Security policy

## Reporting a vulnerability

Please report vulnerabilities privately through GitHub's private vulnerability reporting:
<https://github.com/lukegalea/ash_operations_github/security/advisories/new>. Do not open a public
issue or pull request for a suspected vulnerability. You will get an acknowledgement, and we
will agree a disclosure date with you once the fix is ready.

## Scope

This package declares GitHub's read operations over `AshOperations` and carries the vendored
OpenAPI document. It sends no credentials of its own: the transport reads its token from the
application environment, as the host's runtime secret.

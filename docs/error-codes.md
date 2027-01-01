# Application errors

[ro_errors_pkg](../db/03_packages/ro_errors_pkg.pks) owns the domain constants. ODP.NET exposes the absolute number. The client restores the sign on RewardException.Code.

| Code | Meaning | Client exception |
| --- | --- | --- |
| -20001 | Invalid amount, alias, reason or identifier | ValidationException |
| -20002 | Existing credit differs or request ID reused | ConflictException |
| -20003 | Inactive player or invalid status transition | ValidationException |
| -20004 | Event unknown, disabled, expired or pending | ValidationException |
| -20005 | Not enough currency | InsufficientFundsException |
| -20006 | Currency balance cap exceeded | ValidationException |
| -20007 | Player, region or currency missing | ValidationException |
| -20999 | Incomplete schema or compilation errors | Installation failure |

POST grants returns 201 on creation, 200 on replay, 409 for a conflict and 400 for other domain rejections. Requests without credentials return 401. Unexpected database exceptions propagate. Batch rows also preserve native Oracle codes such as -1 for a unique constraint violation.

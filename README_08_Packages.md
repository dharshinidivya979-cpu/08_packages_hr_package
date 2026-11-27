# Module 08: Packages
**Mini project:** HR Package (`hr_pkg`)
**Script:** `08_packages_hr_package.sql`
**Database created:** `m8_hr_db`

## What this project does
Groups all HR routines under one name (`hr_pkg_`) with shared settings, like an Oracle package.

## Important
MySQL has **no PACKAGE object**. The script emulates it:
| Package part | MySQL equivalent |
|---|---|
| Specification | Comment list plus a query on `information_schema.ROUTINES` |
| Body | Procedures and functions named `hr_pkg_...` |
| Package variables | Session variables `@hr_pkg_min_salary`, `@hr_pkg_max_raise_pct` |
| Initialization | `hr_pkg_init()` |
| Private routine | `hr_pkg_validate_salary` (only used inside the package) |

## Package contents
`hr_pkg_init`, `hr_pkg_hire`, `hr_pkg_give_raise`, `hr_pkg_dept_report`, `hr_pkg_dept_avg`, `hr_pkg_validate_salary`

## How to run
Execute the whole file. Run `hr_pkg_init()` first in any new session, because the package variables live only for that connection.

## What you should see
- Hiring with salary 8000 is REJECTED (minimum is 15000).
- A raise above 20 percent is rejected, a missing employee gives "not found".
- After `SET @hr_pkg_min_salary = 35000`, a salary of 30000 is now rejected. This shows a shared package variable.
- The last query lists all 6 routines, which acts as the package specification.

## Advantages to mention
Grouping, clear naming, shared variables, one place to grant access (`GRANT EXECUTE ON m8_hr_db.*`).

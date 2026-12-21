# ssdtests

ssdtests holds the slow and unstable tests for ssdtools.
See `CONTRIBUTING.md` for what belongs here and the snapshot conventions.

## Which ssdtools the tests run against

The `Remotes` field in `DESCRIPTION` sets which ssdtools the continuous integration installs.
It must match the repository and branch that ssdtests is on.

| ssdtests                          | `Remotes` entry for ssdtools     |
|:----------------------------------|:---------------------------------|
| `bcgov/ssdtests` (any branch)     | `bcgov/ssdtools`                 |
| `poissonconsulting/ssdtests@main` | `bcgov/ssdtools`                 |
| `poissonconsulting/ssdtests@dev`  | `poissonconsulting/ssdtools@dev` |

When merging `dev` into `main`, or opening a pull request to `bcgov/ssdtests`, change the entry back to `bcgov/ssdtools`.
Do not merge `poissonconsulting/ssdtools@dev` into `main` or push it to `bcgov/ssdtests`.

On `dev`, snapshots are generated against `poissonconsulting/ssdtools@dev`, so a change to ssdtools `dev` that alters a snapshot needs a matching pull request here, merged after the ssdtools one.

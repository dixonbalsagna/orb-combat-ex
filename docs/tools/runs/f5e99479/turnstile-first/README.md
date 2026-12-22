# turnstile-first: name one session that goes first (Tools, 2026-12-21)

Apply `turnstile-first.patch` on main. It was asked for with the hold for Simulation's gate and was missing from the landed turnstile.

`node tools/machine/turnstile.mjs first <session> [--only] [--minutes N]`; `first --clear`. With `--only` nobody else starts. It ends by itself after 2 hours. Running jobs are never stopped. Self-test 28 ok (stand-ins).

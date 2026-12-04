# Terms, Privacy and Email us links

## Needs your review

1. **Temporary addresses.** The env files point at the `workers.dev` site and a personal email. Change `TERMS_URL`, `PRIVACY_URL` and `SUPPORT_EMAIL` once the domain exists, then rebuild; update the website's contact address too.
2. **Not checked on a device:** opening the browser and the email app.

## Decisions

- `url_launcher` (listed in `docs/PLAN.md` section 5). Links open in the system browser or email app.
- Shared code is in `core/links/`, with one app-wide `LinkBloc`; `LinkFeedback` shows the snackbar once.
- The three env keys are optional. Without one, its link still says "Coming soon". Web addresses must be `https`.

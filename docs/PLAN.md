# Remaining items

Not needed for the first Android release. Release tasks are in `PRE_DEPLOYMENT.md`.

## iOS release
- [ ] Apple Developer account, distribution certificate and profiles
- [ ] Sign in with Apple: enable on both App IDs, set `CODE_SIGN_ENTITLEMENTS` to `Runner/Runner.entitlements`, enable Apple in Supabase with the bundle ID
- [ ] Revoke Apple tokens on account deletion (not built; required by App Store review)
- [ ] Register the email domain with Apple's private relay
- [ ] Set `GOOGLE_REVERSED_CLIENT_ID` in the Xcode build settings
- [ ] iOS push: APNs key, push entitlement, iOS Firebase values and startup code
- [ ] Build and test on a real iPhone (maps, trips, notifications)
- [ ] App Store assets, privacy labels, and review note for the `location` background mode

## Features
- [ ] Assistant chatbot (LLM behind an Edge Function, cost limits, moderation)
- [ ] Charts
- [ ] Units and currency settings
- [ ] Admin dashboard for support tickets (until then use the Supabase dashboard)

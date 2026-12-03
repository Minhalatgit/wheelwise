## Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | Nothing has been delivered yet | No Firebase project exists, so no push has reached a device. Locally the Edge Function starts and rejects unauthorised calls; sending has not run. | Follow "Push notifications" in `docs/PRODUCTION.md`, then check on an Android phone: app closed, in the background, open; tap; log out. |
| 2 | Permission prompt | Approved 2026-12-04: asked once per install after sign-in (an already signed-in user is asked at the next start), besides the oil reminder and first trip prompts. A time reminder granted this way is scheduled at the next reminder sync. | Check the prompt on an Android 13+ phone. |
| 3 | iOS | Push is off on iOS (no Apple Developer account). The Firebase packages are included but never started. | Later: APNs key, push entitlement and iOS Firebase values. |
| 4 | Which notifications push | Approved 2026-12-04: oil change due, monthly summary, fuel average improved. Not welcome or trip saved. | Nothing. |
| 5 | Oil change "due soon" by distance | Approved: where push is on, the device no longer shows its own distance reminder; the time reminder stays local. If the server side isn't set up while the app has Firebase values, the distance reminder is only in the inbox. | Set up the app values and the server together. |
| 6 | Push wording | Approved exception: `supabase/functions/send-push/text.ts` holds English text, because the database stores none and the app isn't running. | Nothing. |
| 7 | Push while the app is open | Android shows nothing then, so the app shows a snackbar with the notification's title. | Confirm. |
| 8 | Device ID, not FCM token | `firebase_messaging` 17 deprecates tokens for Firebase Installation IDs. The app uses the new API, saves the ID in `device_tokens.token` and the function sends with `fid`. | Verify on the first real send. |
| 9 | No `google-services.json` | The four Firebase values live in `.env.<flavor>`; Gradle turns them into the string resources Firebase reads. | Nothing. |
| 10 | Log out without a connection | Waits up to 5 s per step to unregister, then signs out. A leftover row is removed by the server on a later send. | Nothing. |
| 11 | Database checked locally only | The migration is applied to the local database and all 123 integration tests pass. A rolled-back check showed the trigger queues a request for `oil_change_due` and not for `welcome`. | Apply to hosted dev / prod (`docs/PRODUCTION.md` item 29). |

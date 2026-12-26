AOS26

# Release the Academy app

## Get the APK

Every push to `main` builds one. On GitHub: Actions > AOS26 app APK > a run > Artifacts > `aos26-academy-app-apk`. It uses the live server.

That APK is signed with a debug key: for testing only. For real academies, run `flutter build apk --release` on Aathi's PC, where `aos_academy_app/android/key.properties` (git ignores it) points to the permanent key, `AOS26-academy.jks`. Phones accept an update only when it has the same key, so keep a copy of the `.jks` off this PC and its password in a password manager. To move from a debug-key app to this one, uninstall the old app first.

Order: the server goes live first, then the app.

## Release notes for testers: the first version with Phone alerts

The app has a new Android id, `com.markitech.aos_academy_app`, so phones see it as a different app. Tell testers:

1. Remove the old Academy app.
2. Install the new one.
3. Log in again, and allow alerts when the phone asks.

Nothing is lost: all data is on the server.

## Firebase (Phone alerts)

1. The project is [`aos26-mobileapp`](https://console.firebase.google.com/project/aos26-mobileapp), shared with the Student app. This app is in it as `com.markitech.aos_academy_app`. The older `com.example.aos_academy_app` there is not used any more.
2. Its file is `aos_academy_app/android/app/google-services.json`. It names the project and is not a secret. To get it again: `firebase apps:sdkconfig ANDROID 1:667730019776:android:5698bed169821f0c46b425 --project aos26-mobileapp`, then take out the old `com.example` part.
3. The server sends with the secret key in `FCM_SERVICE_ACCOUNT` on Render, the same key as for the Student app. How to make it: `docs/AOS26-release.md` in the Student app's repo.

## Known limit

Log out without internet: Google can only be told once the app is opened again with internet, so alerts can still show on that phone until then. The Student app has the same limit.

## Check Phone alerts on a real phone

After the server is live and has its Firebase key, and the Student app's own check has passed. Use a test academy.

"Registration opened" goes to **every** academy with an active plan. Do step 4 while the live server has only test academies, or agree a time with Aathi.

1. Install the app, log in as the test academy, and allow alerts.
2. Close the app (swipe it away). On the website press Remind for that academy: an alert and an email arrive. Press the alert: Plan and payments opens.
3. Press Home, then open the app from the recent apps: Plan doesn't open again by itself.
4. Make a test Competition with a fee:
   - Open registration: an alert arrives. Press it: the Competition opens.
   - Register a student and don't pay. The day before the exam, after 9 am: an alert arrives. Press it: the Competition opens.
   - Pay for one entry, let the exam pass, then release the results: an alert arrives within a minute. Press it: the results open.
5. Log in on a second phone too and press Remind: both phones get the alert.
6. Change the password on one phone and press Remind: only that phone gets the alert.
7. Leave an alert on the screen and log out: it goes away. Press Remind: nothing arrives.
8. Log in, turn alerts off in Android's settings, and press Remind: no alert, the email arrives, and the app works as usual.

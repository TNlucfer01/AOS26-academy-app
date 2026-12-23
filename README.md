AOS26

# Abacus Online: Academy app

The Flutter phone app that academy owners use to run their students, assessments, promotions and competition entries. It talks to the shared Abacus Online backend in `TNlucfer01/AOS26`.

Start with the UI plan: [design/AOS26-11-academy-app.md](design/AOS26-11-academy-app.md).

Company rule: every doc is named `AOS26-<name>.md` with `AOS26` on line 1, commits start with `AOS26:`, branches are named `AOS26-<topic>`.

## Local Android build (Windows)

Run from `aos_academy_app/`:

```powershell
flutter build apk --release
```

The Login help line ("Trouble logging in? WhatsApp Markitech") shows only when the app is built with Markitech's WhatsApp number. Put it in `aos_academy_app/.env` (not committed):

```text
AOS26_MARKITECH_WHATSAPP=91XXXXXXXXXX
```

and build with `flutter build apk --release --dart-define-from-file=.env`. The APK that GitHub Actions builds from `main` takes it from the repository variable `AOS26_MARKITECH_WHATSAPP` (Settings > Secrets and variables > Actions > Variables).

If Gradle fails with `Package ndk not found.` (because newer `sdkmanager.bat` wrappers delegate to `android.exe` and `cmd.exe` splits `ndk;<version>` on `;`), install the NDK directly with a slash separator:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\android.exe" sdk install "ndk/<version>"
```

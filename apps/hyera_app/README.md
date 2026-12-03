# hyera_app

Client Android HYERA App, dibangun dengan Flutter. Aplikasi ini hanya **antarmuka**: identitas, state, policy, dan data otoritatif tetap di backend HYERA.

- Blueprint dan gate: [docs/app/README.md](../../docs/app/README.md)
- Progres `app-v0.1.x`: [docs/app/app-v0.1-progress.md](../../docs/app/app-v0.1-progress.md)

## Perintah

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Base URL API hanya lewat `--dart-define=HYERA_API_BASE_URL=...`. Defaultnya `http://localhost` untuk mock. Jangan menaruh URL produksi, token, atau credential di source.

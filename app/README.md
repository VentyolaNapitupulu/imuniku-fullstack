# ImuniKu – Flutter app

MVVM with Provider: `views/` (UI) → `viewmodels/` (state) → `services/repository.dart` → `services/api_client.dart` (HTTP + JWT).

## Run
1. Start the API (`dotnet run` in `src/Imuniku.Api`, port 5080).
2. In this `app` folder:
   ```
   flutter create . --project-name imuniku_app --platforms web,android
   flutter pub get
   flutter run -d chrome
   ```
   `flutter create .` only adds the platform folders. If it replaced `lib/main.dart`, copy `lib/` back from the repository.
3. Android emulator: the app uses `http://10.0.2.2:5080` automatically (see `lib/config.dart`).

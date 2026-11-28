# Runnable Cache Graph example

This Flutter app demonstrates Cache Graph without a server or internet connection. A custom Dio adapter acts as an in-memory API while the package stores GET responses in SQLite.

Run it from this directory:

```sh
flutter pub get
flutter run -d macos
```

You can also select an Android or iOS device with `flutter devices` and run with its device ID. The example supports English and Vietnamese according to the device locale.

1. Select **Load items**. The first GET reaches the in-memory API; its request counter becomes 1.
2. Select **Load items** again. The response comes from SQLite and the request counter stays 1.
3. Select **Add item**. A POST adds an item and invalidates the related GET cache asynchronously.
4. Select **Load items** again. A new GET reaches the API and displays the added item. If you press immediately after POST, allow the asynchronous invalidation to finish and press Load again.

After three cache hits for one request within a minute, the package may also refresh it in the background. That can increase the API counter independently of a button press.

The app configures a `loginSession` cache rule, a POST-to-GET relationship, and the three Dio interceptors in `lib/main.dart`. `example.md` contains a shorter integration snippet for a real API.

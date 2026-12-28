# Bilgi Yarışı

Node.js, Socket.IO ve Flutter ile çalışan canlı quiz uygulaması.

## Yerel kullanım

```powershell
cd c:\Users\L2\Desktop\kahootebu
npm start
```

Tarayıcıdan `http://localhost:3000` adresini açın. Aynı ağdaki telefonlar için bilgisayarın IP adresini kullanın, örneğin `http://192.168.1.61:3000`.

## Kalıcı dış ağ sunucusu

Render ile yayınlamak için `render.yaml` dosyasını kullanın. Sunucu HTTPS ve WebSocket bağlantısını aynı adres üzerinden sağlar.

## Farklı ağdaki cihazlar

Bu sunucu 3000 portunda 0.0.0.0 üzerinden dinlemektedir. Aynı ağda bilgisayarın LAN adresini kullanın: `http://192.168.1.61:3000`.

Farklı ağlardan bağlanmak için bu Node sunucusunu bir Render, Railway, Fly.io veya benzeri Node.js hizmetine yayınlayın. Telefondaki Flutter uygulamasında HTTPS sunucu adresini girin. Ardından Flutter uygulamasındaki “Oyun sunucusu” alanına HTTPS adresini girin.

```text
https://sizin-uygulamaniz.onrender.com
```

## Flutter Android ve iOS uygulaması

```powershell
cd c:\Users\L2\Desktop\kahootebu\mobile_app
flutter pub get
flutter run
flutter build apk --release
```

Debug APK: `mobile_app/build/app/outputs/flutter-apk/app-debug.apk`

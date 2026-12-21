# Rota Leve

Aplicativo Flutter com mapa do Google e pesquisa global de endereços. Digite pelo
menos três caracteres para ver sugestões; ao escolher um resultado, o mapa
centraliza o local e mostra um marcador.

## Requisitos

- Flutter instalado
- Uma conta Google Cloud com faturamento ativo
- Chaves de API separadas e restritas para Android e iOS

No Google Cloud, habilite **Maps SDK for Android**, **Maps SDK for iOS**,
**Places API (New)** e **Places SDK for Android/iOS** conforme as APIs
disponíveis para o projeto. Restrinja cada chave ao identificador do aplicativo
da plataforma e somente às APIs necessárias. Com o projeto nativo padrão, o
identificador Android começa como `com.example.rota_leve`; restrinja a chave
iOS ao bundle identifier gerado em `ios/Runner.xcodeproj`. Nunca envie chaves
reais para o GitHub.

## Preparar e executar

Gere os projetos nativos Android e iOS a partir da raiz deste repositório:

```sh
flutter create --project-name rota_leve --platforms=android,ios .
flutter pub get
```

O Google Maps Flutter atual requer Android SDK mínimo 24 e iOS mínimo 15.
Confirme `minSdk = 24` em `android/app/build.gradle(.kts)` e a versão mínima
15.0 no `ios/Podfile` e no target Runner do Xcode.

Configure a chave Android no arquivo
`android/app/src/main/AndroidManifest.xml`, dentro de `<application>`:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="SUA_CHAVE_ANDROID" />
```

Configure a chave iOS em `ios/Runner/AppDelegate.swift`, antes de chamar
`super.application(...)`:

```swift
GMSServices.provideAPIKey("SUA_CHAVE_IOS")
```

Adicione `import GoogleMaps` ao início do arquivo Swift se ainda não estiver
presente. Não versione as chaves reais nem os arquivos nativos que as contenham.

Passe à busca a mesma chave restrita para a plataforma durante a execução:

```sh
# Android
flutter run --dart-define=GOOGLE_PLACES_API_KEY=SUA_CHAVE_ANDROID

# iOS
flutter run --dart-define=GOOGLE_PLACES_API_KEY=SUA_CHAVE_IOS
```

O mapa e as sugestões dependem de chaves válidas e das APIs habilitadas. A
cobertura de resultados depende dos dados disponíveis no Google Maps para cada
região.

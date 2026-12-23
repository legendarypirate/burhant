# Бурхант — ажилтны апп

MeatR-ийн ажилтнуудад зориулсан хүний нөөцийн мобайл апп. Дэлгүүр, түлш,
техник хүлээлцэх зэрэг функц агуулаагүй — зөвхөн хүний нөөц.

## Функцууд

| Хэсэг | Тайлбар |
| --- | --- |
| Ирц | Ирсэн/явсан цаг бүртгэх (оффисын байршлын хүрээнд), өнөөдрийн хуваарь, ажилласан цаг |
| Ирцийн түүх | Сараар харах, ажилласан цаг/хоцролтын нэгтгэл |
| Цаг залруулга | Бүртгэгдээгүй ирсэн/явсан цагийг нөхөх хүсэлт (сүүлийн 14 хоног) |
| Чөлөөний хүсэлт | Цалинтай/цалингүй/өвчний чөлөө, өдрөөр эсвэл цагаар |
| Профайл (анкет) | Хувийн мэдээлэл, банк, боловсрол, шагнал, гэр бүл, яаралтай холбоо |
| Хамтын үнэлгээ | Хамт ажиллагчаа өдөрт нэг удаа үнэлэх, өөрийн дундажийг харах, хариу бичих |
| Тэмдэглэл | Хугацаатай хувийн сануулга |
| Мэдэгдэл | Хүсэлтийн шийдвэр, хүний нөөцийн мэдэгдэл |

Анкет 90%-д хүрч, банкны данс бүрэн болтол ирц бүртгэх боломж хаалттай байдаг.

## Шаардлага

- Flutter SDK 3.10 ба дээш (Dart ^3.10.7)
- Ажиллаж байгаа MeatR API (`meatR/server`, default `http://localhost:3001`)

## Тохиргоо

API-ийн хаягийг build-ийн үед `--dart-define`-аар дамжуулна:

```bash
flutter pub get

# Android эмулятор (host machine = 10.0.2.2, default)
flutter run

# iOS симулятор / desktop
flutter run --dart-define=API_URL=http://localhost:3001

# Production
flutter build apk --dart-define=API_URL=https://api.burhant.mn
```

`lib/config/app_config.dart` дээрх `API_URL` нь өгөгдөөгүй үед
`http://10.0.2.2:3001` руу холбогдоно.

## Нэвтрэх

Хүний нөөцийн ажилтан `meatadmin` дээрээс ажилтанд хандах эрх (утасны дугаар +
нууц үг) үүсгэж өгнө. Апп нь утасны дугаар/нууц үгээр нэвтэрч, анхны нууц үгээ
солихыг шаардана.

Dev fixtures (`cd server && npm run db:seed-hr`):

```
99112233 / user12
88112233 / user12
```

## Зөвшөөрөл

- **Байршил** — ирц бүртгэхэд оффисын geofence-ийг шалгана (заавал).
- **Зураг/камер** — профайлын зураг оруулахад.

## Лого, апп icon

Брэндийн лого `assets/nandinlogo.png` (эх файл). Түүнээс дараах файлууд
гаргаж авсан:

| Файл | Хэрэглээ |
| --- | --- |
| `assets/logo.png` | Апп дотор (splash, нэвтрэх дэлгэц) — дэвсгэр тунгалаг |
| `assets/icon/launcher.png` | iOS / Android launcher icon |
| `assets/icon/launcher_foreground.png` | Android adaptive icon-ы foreground |
| `android/.../drawable-*/launch_image.png` | Android cold-start splash |
| `ios/.../LaunchImage.imageset/*` | iOS cold-start splash |

Эх логог сольсон бол icon-уудыг дахин гаргана:

```bash
dart run flutter_launcher_icons
```

Брэндийн өнгө `AppTheme.brand` = `#7A0C0E` (бараан улаан). Лого өөрийн
тод улаанаа хадгална — товч, дэвсгэрт логоны улааныг хэрэглэхгүй.

## Бүтэц

```
lib/
  config/app_config.dart        build-time тохиргоо
  models/                       API-ийн өгөгдлийн моделууд
  services/
    api_client.dart             HTTP + JWT сесс, token refresh
    hr_repository.dart          /api/mobile-ийн typed wrapper
    session_store.dart          нэвтэрсэн ажилтны кэш
    location_service.dart       GPS + зөвшөөрөл
  theme/                        өнгө, фонт, огноо/цагийн формат (UTC+8)
  widgets/app_widgets.dart      дундын UI хэсгүүд
  screens/                      auth gate, login, нууц үг солих, home shell
  features/
    attendance/                 ирц, түүх
    requests/                   чөлөө, цаг залруулга
    profile/                    анкет
    peer_review/                хамтын үнэлгээ
    notes/                      тэмдэглэл
    notifications/              мэдэгдлийн inbox
```

## Тест

```bash
flutter analyze
flutter test
```

Сервер тал руу end-to-end smoke тест: `cd server && node scripts/smoke-hr.mjs`.

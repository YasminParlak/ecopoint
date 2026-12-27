# ♻️ EcoPoint — карта пунктов приёма вторсырья

Мобильное приложение для поиска ближайших пунктов сбора вторичного сырья
в Миассе и Златоусте: интерактивная карта, актуальный статус «открыто/закрыто»,
поиск, фильтры, построение маршрута, геолокационный check-in и система
достижений для формирования эко-привычки.

## 🚀 Функционал

### Карта и навигация
- **Яндекс.Карты (MapKit)** с маркерами: 🟢 открыто, 🔴 закрыто
- **Поиск** по названию, адресу и типу отходов
- **Фильтры** по типам отходов (пластик, стекло, бумага, металл, батарейки,
  одежда, электроника, опасные) + чип «🟢 Открыто» и сброс одним нажатием
- **Счётчик результатов** «Найдено: X из Y»
- **Карточка пункта**: адрес, график на сегодня, статус, принимаемые типы,
  расстояние по прямой, кнопки «Построить маршрут» и «Поделиться»
- **Построение маршрута** (OSRM, fallback — прямая линия)
- **Живое GPS-слежение**: маркер движется, камера следует (опционально)
- **Автопересчёт маршрута** при отклонении > порога (настраивается)
- **Runtime-разрешение** на геолокацию (Android 6+)

### Избранное и посещения
- **Избранное** с локальным хранением и облачной синхронизацией (Supabase)
- **Check-in** при приближении к пункту: геозона 100 м + dwell 20 с +
  подтверждение пользователя, кулдаун 12 ч
- **Баннер «Вы рядом… Отметить посещение?»** с живым трекингом позиции

### Профиль и мотивация
- **Серии недель подряд** и лучшая серия (неделя засчитана, если был ≥ 1 визит)
- **7 бейджей** за посещения, разнообразие и ритм (тапом — описание и статус)
- **Статистика**: число избранных и посещённых пунктов

### Системные настройки
- 🌗 **Тёмная тема** с мгновенным переключением (везде: карта, маршрут, карточки)
- 🔔 **Внутриприложенческие напоминания** (баннер при близости избранного пункта)
- 📏 **Единицы расстояния**: километры / мили
- 🎯 **Порог пересчёта маршрута**: 20–200 м (слайдер)
- 📍 **Следование камеры** за пользователем (вкл/выкл)
- 💾 **Офлайн-кэш точек**: работа без интернета + очистка и дата обновления
- 👤 **Редактирование имени профиля**

### Прочее
- **Онбординг** при первом запуске, гид по раздельному сбору
- **Поделиться пунктом** — готовый текст с ссылкой в Яндекс.Карты
- **Нижняя навигация**: Карта / Избранное / Гид / Профиль
- **Адаптивный UI** под мобильные экраны (2 карточки в ряд на телефоне,
  5 элементов меню в ряд на ноутбуке)

## 🛠 Технологии и зафиксированные версии

| Компонент | Версия |
|---|---|
| Flutter / Dart | 3.27.0 / 3.6.0 |
| yandex_mapkit | 4.1.0 (без `^`) |
| Yandex MapKit (native) | `com.yandex.android:maps.mobile:4.6.1-lite` |
| Gradle / AGP / Kotlin | 8.9 / 8.7.0 / 2.1.0 |
| Android NDK | 27.0.12077973 |
| minSdk / targetSdk | 26 / flutter.targetSdkVersion |
| compileSdk | 36 |
| База данных | Supabase (PostgreSQL + Auth + RLS) |
| Маршрутизация | OSRM public API |
| Ключевые пакеты | `geolocator`, `shared_preferences`, `url_launcher`, `google_fonts`, `http`, `share_plus` |

> ⚠️ Версии намеренно зафиксированы. Не выполняйте `flutter upgrade` /
> `flutter pub upgrade` — это ломает совместимость MapKit и Gradle.

## 📁 Структура проекта

```
lib/
├── core/
│   ├── constants/       # colors, text_styles, theme_controller, env, app_strings
│   └── widgets/         # eco_button, achievements_section, reminder_banner, checkin_banner
├── features/
│   ├── map/             # yandex_map_screen, route_screen, widgets/point_details_sheet
│   ├── favorites/       # favorites_screen
│   ├── guide/           # гид по раздельному сбору
│   ├── onboarding/      # онбординг
│   └── profile/         # profile_screen, auth_screen, settings_screen
├── models/              # collection_point
└── services/            # supabase, auth, favorites, visits, settings, achievements, share
```

## 🗄 Supabase: таблицы и политики

| Таблица | Назначение |
|---|---|
| `collection_points` | Пункты приёма (публичная, только чтение) |
| `favorites` | Избранное пользователей (RLS: только свои) |
| `visits` | Посещения / check-in (RLS: только свои, upsert по `user_id,point_id,visited_at`) |

Все write-политики используют `auth.uid() = user_id`. Синхронизация при
входе (`syncOnLogin`) и очистка локальной копии при выходе (`clearLocalOnLogout`).

## 📦 Сборка релиза

### 1. Создать релизный ключ (один раз)

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore android/app/release-key.jks -keyalg RSA -keysize 2048 `
  -validity 10000 -alias ecopoint `
  -storepass <ПАРОЛЬ> -keypass <ПАРОЛЬ> `
  -dname "CN=Твоё Имя, OU=Dev, O=EcoPoint, L=Miass, ST=Chelyabinsk, C=RU"
```

### 2. Создать `android/key.properties` (НЕ коммитится!)

```
storePassword=<ПАРОЛЬ>
keyPassword=<ПАРОЛЬ>
keyAlias=ecopoint
storeFile=../app/release-key.jks
```

### 3. Собрать APK

```bash
flutter build apk --release
```

Готовый файл: `build/app/outputs/flutter-apk/app-release.apk`

### 4. Установить на устройство

```bash
flutter install --release
# или через adb:
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## ⚙️ Запуск из исходников

1. Клонируйте репозиторий:
   ```bash
   git clone https://github.com/YasminParlak/ecopoint
   cd ecopoint
   ```

2. Скопируйте `lib/core/constants/env.example.dart` → `lib/core/constants/env.dart`
   и заполните ключи Supabase:
   ```dart
   class Env {
     static const String supabaseUrl = 'https://***.supabase.co';
     static const String supabaseAnonKey = 'eyJ...';
   }
   ```

3. Добавьте ключ MapKit в `android/local.properties`:
   ```properties
   yandexApiKey=ВАШ_КЛЮЧ_MapKit_Mobile_SDK
   ```
   Ключ автоматически прокидывается через `manifestPlaceholders["YANDEX_MAPS_API_KEY"]`
   и дополнительно устанавливается в `MainApplication.kt` через
   `MapKitFactory.setApiKey(...)`.

4. Убедитесь, что установлен **Android NDK 27.0.12077973**
   (зафиксирован в `android/app/build.gradle.kts`).

5. Запустите:
   ```bash
   flutter pub get
   flutter run
   ```

### 💡 Windows с кириллицей в имени пользователя

Если профиль Windows содержит кириллицу (например `C:\Users\Татьяна`),
вынесите кэш Gradle в путь без кириллицы, иначе сборка падает:

```powershell
setx GRADLE_USER_HOME "C:\gradle_home"
```

После этого перезапустите PowerShell / VS Code.

## 🔑 Необходимые ключи

- **MapKit Mobile SDK** — получить в [кабинете разработчика Яндекса](https://developer.tech.yandex.ru/)
  (сервис именно «MapKit SDK», не JavaScript API и не Geocoder).
- **Supabase** — URL и publishable-key проекта + таблицы из раздела выше.

## ⚠️ Что не коммитится в git

В `.gitignore` обязательно должны быть:

```
# Секреты
lib/core/constants/env.dart
lib/core/constants/env.example.dart   # можно оставить как шаблон без значений
android/local.properties
android/key.properties
android/app/release-key.jks
```

## 📸 Скриншоты

| Карта | Маршрут | Профиль |
|---|---|---|
| ![карта](docs/screenshots/map.png) | ![маршрут](docs/screenshots/route.png) | ![профиль](docs/screenshots/profile.png) |

> Добавьте реальные скриншоты в папку `docs/screenshots/`.

## 🗺 Roadmap

- [ ] Партнёрский режим: подтверждение приёма оператором пункта
- [ ] Бейджи за серии месяцев и «разведчика» новых пунктов
- [ ] Push-уведомления через FCM (при напоминаниях и достижениях)
- [ ] Публикация в RuStore и Google Play

## 📄 Лицензия

MIT

## 📬 Контакты

- Автор: Ясмина Парлак
- Email: yasminaparlak@yandex.ru
- Город: Миасс, Челябинская область
# Findora — مسیریاب آفلاین پارکینگ مسقف (MVP)

Findora کمک می‌کند خودروی پارک‌شده در پارکینگ مسقف را **بدون GPS و بدون اینترنت** پیدا کنید.
موقعیت با روش PDR (Pedestrian Dead Reckoning) از شتاب‌سنج، ژیروسکوپ و مغناطیس‌سنج گوشی تخمین زده می‌شود.

> **وضعیت این تحویل:** سورس کامل، نقشه نمونه، تست‌ها و راهنماها آماده است، اما
> **فایل APK ساخته نشده** و **تست‌ها اجرا نشده‌اند** (در محیط تولید این پروژه Flutter/Android SDK و دسترسی شبکه نبود).
> جزئیات در [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

## ساختار

```
findora/
├── assets/maps/            sample_floor_0.json (داده آزمایشی), index.json
├── lib/
│   ├── main.dart
│   ├── models/             vec2, sensor_models, parking_map, car_position(+PdrSession)
│   ├── services/
│   │   ├── sensor_service.dart   جریان حسگرها + watchdog قطع/وصل
│   │   ├── pdr_service.dart      StepDetector, HeadingEstimator, PdrEngine
│   │   ├── storage_service.dart  SQLite (sqflite)
│   │   ├── map_service.dart      بارگذاری نقشه JSON محلی
│   │   └── sync_service.dart     رابط ماژول آنلاین فاز بعد (غیرفعال)
│   ├── controllers/        app_controller.dart, app_scope.dart
│   ├── screens/            ۸ صفحه (intro, home, slot_picker, save_car, map, navigate, calibration, settings)
│   ├── widgets/            parking_map_view (CustomPainter), common
│   └── utils/              geo, format, theme
├── test/                   تست‌های واحد
└── docs/TEST_REPORT.md
```

پوشه `android/` عمداً در مخزن نیست؛ با `flutter create` تولید می‌شود (پایین).

## پیش‌نیازها

- Flutter **3.27 یا بالاتر** (Dart ≥ 3.6)
- Android SDK (از طریق Android Studio) و JDK 17
- برای تست ذخیره‌سازی روی دسکتاپ: کتابخانه native SQLite (`libsqlite3` در لینوکس)

## اجرای پروژه

```bash
cd findora
flutter create --platforms=android --org com.findora --project-name findora .
rm -f test/widget_test.dart      # فایل نمونه‌ای که flutter create می‌سازد
flutter pub get
flutter test
flutter run                      # روی گوشی واقعی (حسگرها در شبیه‌ساز معنی‌دار نیستند)
```

مجوز خاصی لازم نیست (حسگرهای حرکتی مجوز runtime ندارند و نمونه‌برداری ۵۰ هرتز نیازی
به `HIGH_SAMPLING_RATE_SENSORS` ندارد). برنامه هیچ مجوز اینترنت استفاده نمی‌کند؛
`flutter create` در حالت debug مجوز INTERNET را فقط برای hot reload اضافه می‌کند.

## ساخت APK

```bash
flutter build apk --release                 # build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release --split-per-abi # APK کوچک‌تر برای هر معماری
```

- به‌صورت پیش‌فرض APK با کلید debug امضا می‌شود؛ برای نصب دستی (sideload) کافی است.
  برای انتشار در فروشگاه باید keystore خودتان را طبق مستندات Flutter تنظیم کنید.
- نصب: `adb install build/app/outputs/flutter-apk/app-release.apk`
  (یا انتقال فایل به گوشی و فعال‌کردن «نصب از منابع ناشناس»).

## نحوه استفاده

1. ثبت موقعیت خودرو: جایگاه (مثلاً `C5`) را از نقشه یا ردیف‌ها انتخاب و ثبت کنید → P0 ذخیره می‌شود.
2. «شروع ردیابی» را بزنید و گوشی را **صاف در دست، لبه بالا به سمت جلو** نگه دارید.
3. با راه‌رفتن، موقعیت شما به‌روز می‌شود. موقع بازگشت فلش جهت و فاصله باقی‌مانده تا P0 نشان داده می‌شود.
4. برای دقت بهتر، یک بار «کالیبراسیون طول قدم» را انجام دهید.

## الگوریتم (خلاصه)

- **قدم:** قله‌یابی روی اندازه‌ی بردار شتاب (مستقل از جهت گوشی): فیلتر EMA، حذف baseline، آستانه دامنه،
  حداقل swing قله‌تا‌دره، حداقل فاصله ۳۰۰ms، سقف دامنه برای ضربه/تکان.
- **جهت:** تلفیق مکمل (complementary): انتگرال ژیروسکوپ حول محور عمود + تصحیح آهسته با جهت مغناطیسی
  جبران‌شده با شیب (همان ریاضیات `getRotationMatrix` اندروید). نمونه‌های مغناطیسی با شدت خارج از ۲۰–۸۰ µT
  تداخل فرض و نادیده گرفته می‌شوند. بدون ژیروسکوپ، حالت فقط‌قطب‌نما با ضریب بالاتر.
- **مختصات:** `X += L·sin θ ; Y += L·cos θ` با `θ = جهت مغناطیسی − northOffset نقشه`
  (زاویه رادیان، ساعتگرد از +Y نقشه؛ X شرق، Y شمال). مقدار `northOffsetDeg` در JSON نقشه
  زاویه‌ی +Y نقشه نسبت به شمال مغناطیسی است (انحراف مغناطیسی را هم باید در همان مقدار لحاظ کرد).
- **کاهش drift:** کالیبراسیون طول قدم، تلفیق حسگر، محدودسازی موقعیت به ابعاد نقشه، هشدار تداخل مغناطیسی.

## فرمت نقشه JSON

`assets/maps/index.json` فهرست نقشه‌ها را می‌دهد؛ هر نقشه شامل `id, name, isSample, floorLabel, widthM, heightM,
northOffsetDeg, entrance, slots[{code,row,x,y,w,h}], lanes[], pillars[]` (واحد متر، مبدأ گوشه پایین-چپ).
برای افزودن نقشه جدید یک فایل JSON بسازید و در `index.json` ثبت کنید.
**`sample_floor_0` داده آزمایشی است و نقشه واقعی هیچ پارکینگی نیست.**

## فاز بعد (طراحی‌شده، پیاده‌سازی‌نشده)

ورود تلگرامی و همگام‌سازی آنلاین از طریق رابط `SyncService` (فعلاً `DisabledSyncService`)؛
هسته آفلاین به آن وابسته نیست.

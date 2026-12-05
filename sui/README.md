# SUI (встроенная копия)

Дизайн-кит [StrelaTech/SUI](https://github.com/StrelaTech/SUI), модуль `kit`.

Код скопирован в проект, чтобы сборка OneBox не зависела от соседнего каталога
`../SUI`. Оригинальный upstream — Kotlin Multiplatform (Android/JVM/JS); здесь
оставлена только Android-часть, а `expect/actual platformName` сведён к
Android-реализации.

- Upstream-коммит: `6fee9a6`
- Лицензия: MIT, см. [LICENSE.txt](LICENSE.txt)
- При обновлении SUI переносим изменения из `kit/src/commonMain` (+ Android
  `Platform.android.kt`) в `sui/src/main/kotlin`.

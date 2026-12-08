# SoundCloud-Extended
Native macOS SoundCloud client built with SwiftUI &amp; Liquid Glass. Features a 5-band AVAudioEngine EQ, menu bar mini-player, dynamic artwork full-screen mode, My Mix, MP3 downloads with ID3 tags, custom hotkeys, and 7 UI languages.
## Preview 


https://github.com/user-attachments/assets/3eca96ce-0346-4da8-9fdd-84e26e76d525




# SoundCloud Extended
A native **macOS** desktop client for **SoundCloud** built with **SwiftUI** and **Liquid Glass**.
> **Version:** `0.1.0` • **Minimum OS:** macOS 26.0+ • **Author:** [xdaceo](https://t.me/xdaceo)
## Features
- **Liquid Glass UI & Themes**
  - **Classic** (two-column home with selections, sidebar artists & likes) and **Visual** (artwork mosaic & grid) layouts.
  - System, Light, and Dark appearance modes with adjustable Liquid Glass intensity.
  - Customizable app icon styles, color tints, and translucent Liquid Glass icon mode.
- **Full-Screen Now Playing**
  - Dynamic animated `MeshGradient` background adapting to the current track's cover art colors.
  - SoundCloud waveform scrub bar (`WaveformSeekBar`) and frosted glass playback controls card.
  - Responsive layout that adapts cleanly to any window size.
- **Menu Bar Mini-Player**
  - Quick playback controls directly from the macOS menu bar (`MenuBarExtra`).
  - Automatic light/dark wallpaper adaptation for the status bar icon and track label.
  - Configurable in Settings: label format (icon only, track title, artist & track), max text length, hide when idle, toggle artwork/progress/volume sliders, and optional background mode when closing the main window.
- **Audio & 5-Band Equalizer**
  - Built-in 5-band equalizer (`60 Hz`, `230 Hz`, `910 Hz`, `3.6 kHz`, `14 kHz`) powered by `AVAudioEngine` & `AVAudioUnitEQ`.
  - Presets, manual slider tuning, and JSON export/import.
- **Discovery, Library & My Mix**
  - **My Mix**: automatically shuffled personal mix refreshed on home reload, with Favorites support.
  - **Search**: live autocomplete suggestions and results for tracks, artists, and albums (dismisses with `Escape` or clicking empty space).
  - **Library & Profiles**: Liked tracks, playlists, followed artists, artist pages, and track comments.
- **Downloads, Shortcuts & macOS Integration**
  - Download tracks as MP3 to Downloads with embedded **ID3 tags** and cover artwork.
  - Customizable keyboard shortcuts, trackpad swipe & mouse side-button history navigation, macOS media keys & Control Center Now Playing integration.
  - **7 UI languages**: Русский, English, Українська, Deutsch, Français, Español, 日本語.
  - Full JSON backup export/import for settings and account configuration.
---
## Installation
### From Releases
1. Download `SoundCloud-Extended-macOS.dmg` from the [Releases](https://github.com/semyatech/SoundCloud-Extended/releases) page.
2. Open the `.dmg` and drag **SoundCloud Extended.app** into **Applications**.
3. On first launch (since the app uses local ad-hoc signing), right-click the app and select **Open**, or run:
   ```bash
   xattr -cr "/Applications/SoundCloud Extended.app"
   ```
### Build from Source
Requirements: **macOS 26.0+** and **Xcode** (Swift 6.2 toolchain).
```bash
git clone https://github.com/semyatech/SoundCloud-Extended.git
cd SoundCloud-Extended
./build_app.sh
```
The built app bundle will appear as `SoundCloud Extended.app` in the project root.
---
## Project Structure
```text
SoundCloudMac/
├── Package.swift
├── build_app.sh
├── Resources/
│   └── Icons/
└── Sources/SoundCloudMac/
    ├── SoundCloudMacApp.swift
    ├── Models/
    │   └── Track.swift
    ├── Services/
    │   ├── AppIconRenderer.swift
    │   ├── AudioPlayer.swift
    │   ├── ConfigBackupManager.swift
    │   ├── EqualizerManager.swift
    │   ├── GlassStyle.swift
    │   ├── ID3Tagger.swift
    │   ├── KeybindManager.swift
    │   ├── Localization.swift
    │   └── SoundCloudAPI.swift
    └── Views/
        ├── ArtistProfileView.swift
        ├── ArtistStudioAndPlansSheet.swift
        ├── CachedAsyncImage.swift
        ├── ContentView.swift
        ├── HorizontalMouseScrollView.swift
        ├── MenuBarMiniPlayerView.swift
        ├── MosaicGridView.swift
        ├── NowPlayingFullView.swift
        ├── PlayerBarView.swift
        ├── TrackCommentsView.swift
        ├── WaveformSeekBar.swift
        └── WebLoginSheet.swift
```
---
## Disclaimer
This is an unofficial open-source macOS client for SoundCloud created for personal use and does not apply SoundCloud Global Limited & Co. KG.

# SoundCloud Extended
Нативный десктопный клиент **SoundCloud** для **macOS**, написанный на **SwiftUI** в стиле **Liquid Glass**.
> **Версия:** `0.1.0` • **Минимальная ОС:** macOS 26.0+ • **Автор:** [xdaceo](https://t.me/xdaceo)
---
## Возможности
- **Интерфейс Liquid Glass и темы оформления**
  - **Классический** (двухколоночная главная с подборками, боковой панелью артистов и лайками) и **Визуальный** (мозаика и сетка обложек) режимы.
  - Системная, светлая и тёмная темы с регулировкой интенсивности эффекта Liquid Glass.
  - Настраиваемые стили, оттенки и полупрозрачный режим иконки приложения.
- **Полноэкранный плеер**
  - Динамический анимированный `MeshGradient`-фон, автоматически подстраивающийся под цвета обложки текущего трека.
  - Фирменная волновая шкала перемотки (`WaveformSeekBar`) и стеклянная карточка кнопок управления.
  - Адаптивная вёрстка, корректно подстраивающаяся под любые размеры окна.
- **Мини-плеер в строке меню macOS**
  - Быстрое управление воспроизведением из верхней строки меню (`MenuBarExtra`).
  - Автоматическая смена цвета иконки и текста под светлые и тёмные обои рабочего стола.
  - Гибкие настройки: формат подписи (только иконка, название трека, исполнитель и трек), максимальная длина текста, скрытие при простое, показ обложки/перемотки/громкости и работа в фоне после закрытия окна.
- **Звук и 5-полосный эквалайзер**
  - Встроенный 5-полосный эквалайзер (`60 Hz`, `230 Hz`, `910 Hz`, `3.6 kHz`, `14 kHz`) на базе `AVAudioEngine` и `AVAudioUnitEQ`.
  - Готовые пресеты, ручная регулировка полос и экспорт/импорт конфигурации в JSON.
- **Подборки, поиск и библиотека**
  - **«Мой микс»**: персональная подборка с автоматическим обновлением треков и добавлением в избранное.
  - **Поиск**: живые подсказки и выдача по трекам, артистам и альбомам (строка поиска скрывается по нажатию на свободное место или клавишу `Escape`).
  - **Библиотека и профили**: лайки, плейлисты, подписки, страницы артистов и комментарии к трекам.
- **Загрузки, горячие клавиши и интеграция с macOS**
  - Скачивание треков в MP3 в папку «Загрузки» с автоматическим добавлением **ID3-тегов** и обложки.
  - Настраиваемые горячие клавиши, навигация жестами тачпада и боковыми кнопками мыши, поддержка аппаратных медиа-клавиш и виджета «Сейчас играет».
  - **7 языков интерфейса**: Русский, English, Українська, Deutsch, Français, Español, 日本語.
  - Полный экспорт и импорт настроек и профиля в JSON.
---
## Установка
### Из релизов (GitHub Releases)
1. Скачайте `SoundCloud-Extended-macOS.dmg` со страницы [Releases](https://github.com/semyatech/SoundCloud-Extended/releases).
2. Откройте `.dmg` и перетащите **SoundCloud Extended.app** в папку **Программы (Applications)**.
3. При первом запуске (из-за локальной ad-hoc подписи) нажмите по приложению **ПКМ → Открыть**, либо выполните в Терминале:
   ```bash
   xattr -cr "/Applications/SoundCloud Extended.app"
   ```
### Сборка из исходников
Требования: **macOS 26.0+** и **Xcode** (Swift 6.2).
```bash
git clone https://github.com/semyatech/SoundCloud-Extended.git
cd SoundCloud-Extended
./build_app.sh
```
Готовый `.app`-бандл `SoundCloud Extended.app` появится в корне проекта.
---
## Структура проекта
```text
SoundCloudMac/
├── Package.swift
├── build_app.sh
├── Resources/
│   └── Icons/
└── Sources/SoundCloudMac/
    ├── SoundCloudMacApp.swift
    ├── Models/
    │   └── Track.swift
    ├── Services/
    │   ├── AppIconRenderer.swift
    │   ├── AudioPlayer.swift
    │   ├── ConfigBackupManager.swift
    │   ├── EqualizerManager.swift
    │   ├── GlassStyle.swift
    │   ├── ID3Tagger.swift
    │   ├── KeybindManager.swift
    │   ├── Localization.swift
    │   └── SoundCloudAPI.swift
    └── Views/
        ├── ArtistProfileView.swift
        ├── ArtistStudioAndPlansSheet.swift
        ├── CachedAsyncImage.swift
        ├── ContentView.swift
        ├── HorizontalMouseScrollView.swift
        ├── MenuBarMiniPlayerView.swift
        ├── MosaicGridView.swift
        ├── NowPlayingFullView.swift
        ├── PlayerBarView.swift
        ├── TrackCommentsView.swift
        ├── WaveformSeekBar.swift
        └── WebLoginSheet.swift
```
---
## Отказ от ответственности
Неофициальный клиент SoundCloud с открытым исходным кодом для macOS, созданный для личного использования и не никак не относящийся к SoundCloud Global Limited & Co. KG.

## Screenshots

<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 37 59" src="https://github.com/user-attachments/assets/0f1eaf29-c7de-42a1-b4eb-f498807e0423" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 36 14" src="https://github.com/user-attachments/assets/75c71337-c15e-4957-a3b7-ff55943bfeb7" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 36 31" src="https://github.com/user-attachments/assets/5d014a7e-89a8-4d5f-9710-e67e6f2b951d" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 36 22" src="https://github.com/user-attachments/assets/55ef9c76-e446-43d6-8df8-4dfe83046dca" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 36 39" src="https://github.com/user-attachments/assets/c218909b-de2f-4e3a-908d-d5776969e12e" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 36 29" src="https://github.com/user-attachments/assets/c23e9ede-0adb-45a0-8f19-b0c3136d0b50" />
<img width="1090" height="829" alt="Снимок экрана — 2026-12-08 в 18 38 04" src="https://github.com/user-attachments/assets/33994925-7f9d-4a3a-894f-318698b79fa7" />


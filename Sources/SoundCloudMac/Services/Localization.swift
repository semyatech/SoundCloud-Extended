import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case ru
    case en
    case uk
    case de
    case fr
    case es
    case ja

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ru: return "Русский"
        case .en: return "English"
        case .uk: return "Українська"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .es: return "Español"
        case .ja: return "日本語"
        }
    }
}

func L(_ ru: String, _ en: String, lang: AppLanguage) -> String {
    switch lang {
    case .ru:
        return ru
    case .en:
        return en
    default:
        return AppTranslations.table[ru]?[lang] ?? en
    }
}

func L(_ ru: String, lang: AppLanguage) -> String {
    if lang == .ru { return ru }
    return AppTranslations.table[ru]?[lang] ?? AppTranslations.table[ru]?[.en] ?? ru
}

private enum AppTranslations {
    static let table: [String: [AppLanguage: String]] = [
        // Sidebar & Navigation
        "Профиль": [.en: "Profile", .uk: "Профіль", .de: "Profil", .fr: "Profil", .es: "Perfil", .ja: "プロフィール"],
        "Главная": [.en: "Home", .uk: "Головна", .de: "Start", .fr: "Accueil", .es: "Inicio", .ja: "ホーム"],
        "Библиотека": [.en: "Library", .uk: "Бібліотека", .de: "Mediathek", .fr: "Bibliothèque", .es: "Biblioteca", .ja: "ライブラリ"],
        "Настройки": [.en: "Settings", .uk: "Налаштування", .de: "Einstellungen", .fr: "Réglages", .es: "Ajustes", .ja: "設定"],
        "Поиск": [.en: "Search", .uk: "Пошук", .de: "Suche", .fr: "Recherche", .es: "Buscar", .ja: "検索"],
        "Популярное": [.en: "Trending", .uk: "Популярне", .de: "Beliebt", .fr: "Tendances", .es: "Popular", .ja: "人気"],
        "Очередь": [.en: "Queue", .uk: "Черга", .de: "Warteschlange", .fr: "File d'attente", .es: "Cola", .ja: "キュー"],
        "Назад": [.en: "Back", .uk: "Назад", .de: "Zurück", .fr: "Retour", .es: "Atrás", .ja: "戻る"],
        "Закрыть": [.en: "Close", .uk: "Закрити", .de: "Schließen", .fr: "Fermer", .es: "Cerrar", .ja: "閉じる"],
        "Отмена": [.en: "Cancel", .uk: "Скасувати", .de: "Abbrechen", .fr: "Annuler", .es: "Cancelar", .ja: "キャンセル"],
        "Сохранить": [.en: "Save", .uk: "Зберегти", .de: "Sichern", .fr: "Enregistrer", .es: "Guardar", .ja: "保存"],
        "Повторить": [.en: "Retry", .uk: "Повторити", .de: "Wiederholen", .fr: "Réessayer", .es: "Reintentar", .ja: "再試行"],
        "Обновить": [.en: "Refresh", .uk: "Оновити", .de: "Aktualisieren", .fr: "Actualiser", .es: "Actualizar", .ja: "更新"],

        // Home
        "Загрузка...": [.en: "Loading...", .uk: "Завантаження...", .de: "Laden...", .fr: "Chargement...", .es: "Cargando...", .ja: "読み込み中..."],
        "Подборка": [.en: "Selection", .uk: "Добірка", .de: "Auswahl", .fr: "Sélection", .es: "Selección", .ja: "セレクション"],
        "Слушать всё": [.en: "Play All", .uk: "Слухати все", .de: "Alle abspielen", .fr: "Tout lire", .es: "Reproducir todo", .ja: "すべて再生"],
        "Скачать плейлист": [.en: "Download Playlist", .uk: "Завантажити плейлист", .de: "Playlist laden", .fr: "Télécharger la playlist", .es: "Descargar lista", .ja: "プレイリストを保存"],
        "Скачивание...": [.en: "Downloading...", .uk: "Завантаження...", .de: "Lädt...", .fr: "Téléchargement...", .es: "Descargando...", .ja: "ダウンロード中..."],
        "Загрузка треков подборки...": [.en: "Loading selection tracks...", .uk: "Завантаження треків добірки...", .de: "Auswahltitel werden geladen...", .fr: "Chargement des titres de la sélection...", .es: "Cargando pistas de la selección...", .ja: "セレクションのトラックを読み込み中..."],
        "Вход в SoundCloud": [.en: "Sign in to SoundCloud", .uk: "Вхід у SoundCloud", .de: "Bei SoundCloud anmelden", .fr: "Connexion à SoundCloud", .es: "Iniciar sesión en SoundCloud", .ja: "SoundCloudにサインイン"],
        "Вход в аккаунт SoundCloud": [.en: "Sign in to your SoundCloud account", .uk: "Вхід в акаунт SoundCloud", .de: "Bei deinem SoundCloud-Konto anmelden", .fr: "Connectez-vous à votre compte SoundCloud", .es: "Inicia sesión en tu cuenta de SoundCloud", .ja: "SoundCloudアカウントにサインイン"],
        "В этой подборке пока нет доступных треков.": [.en: "No tracks available in this selection.", .uk: "У цій добірці поки немає треків.", .de: "Keine Titel verfügbar.", .fr: "Aucun titre disponible.", .es: "No hay pistas disponibles.", .ja: "利用可能なトラックがありません。"],
        "Загрузка рекомендаций...": [.en: "Loading suggestions...", .uk: "Завантаження рекомендацій...", .de: "Vorschläge laden...", .fr: "Chargement...", .es: "Cargando sugerencias...", .ja: "おすすめを読み込み中..."],
        "Подписаться": [.en: "Follow", .uk: "Підписатися", .de: "Folgen", .fr: "Suivre", .es: "Seguir", .ja: "フォロー"],
        "Вы подписаны": [.en: "Following", .uk: "Ви підписані", .de: "Gefolgt", .fr: "Suivi", .es: "Siguiendo", .ja: "フォロー中"],
        "Показать все": [.en: "View all", .uk: "Показати всі", .de: "Alle anzeigen", .fr: "Tout voir", .es: "Ver todo", .ja: "すべて表示"],

        // Search, Library, Queue
        "Артист, трек или ссылка soundcloud.com/...": [.en: "Artist, track or soundcloud.com/... URL", .uk: "Артист, трек або посилання soundcloud.com/...", .de: "Künstler, Titel oder soundcloud.com/...", .fr: "Artiste, titre ou lien soundcloud.com/...", .es: "Artista, pista o enlace soundcloud.com/...", .ja: "アーティスト、曲名、またはURL"],
        "Поиск в SoundCloud...": [.en: "Searching SoundCloud...", .uk: "Пошук у SoundCloud...", .de: "Suche auf SoundCloud...", .fr: "Recherche sur SoundCloud...", .es: "Buscando en SoundCloud...", .ja: "SoundCloudを検索中..."],
        "Поиск по SoundCloud": [.en: "Search SoundCloud", .uk: "Пошук по SoundCloud", .de: "SoundCloud durchsuchen", .fr: "Rechercher sur SoundCloud", .es: "Buscar en SoundCloud", .ja: "SoundCloudを検索"],
        "Введите название трека, артиста или вставьте ссылку soundcloud.com/... в строку поиска сверху": [
            .en: "Enter a track name, artist, or paste a soundcloud.com/... link in the search bar above",
            .uk: "Введіть назву треку, артиста або вставте посилання soundcloud.com/... у рядок пошуку",
            .de: "Titel, Künstler oder soundcloud.com/-Link oben eingeben",
            .fr: "Saisissez un titre, un artiste ou un lien soundcloud.com/...",
            .es: "Introduce un título, artista o enlace soundcloud.com/...",
            .ja: "上の検索バーに曲名、アーティスト名、またはURLを入力"
        ],
        "Ваша библиотека SoundCloud": [.en: "Your SoundCloud Library", .uk: "Ваша бібліотека SoundCloud", .de: "Deine SoundCloud-Mediathek", .fr: "Votre bibliothèque SoundCloud", .es: "Tu biblioteca de SoundCloud", .ja: "SoundCloudライブラリ"],
        "Войдите в свой аккаунт, чтобы слушать лайкнутые треки и оставлять комментарии.": [
            .en: "Sign in to listen to your liked tracks and post comments.",
            .uk: "Увійдіть в акаунт, щоб слухати вподобані треки та залишати коментарі.",
            .de: "Melde dich an, um Likes zu hören und Kommentare zu schreiben.",
            .fr: "Connectez-vous pour écouter vos J'aime et commenter.",
            .es: "Inicia sesión para escuchar tus me gusta y comentar.",
            .ja: "ログインしていいねした曲の再生やコメントができます。"
        ],
        "Загрузка библиотеки...": [.en: "Loading library...", .uk: "Завантаження бібліотеки...", .de: "Mediathek laden...", .fr: "Chargement de la bibliothèque...", .es: "Cargando biblioteca...", .ja: "ライブラリを読み込み中..."],
        "В библиотеке пока нет лайкнутых треков": [.en: "No liked tracks yet", .uk: "У бібліотеці поки немає вподобаних треків", .de: "Noch keine Likes", .fr: "Aucun titre aimé", .es: "Aún no hay me gusta", .ja: "いいねした曲はまだありません"],
        "Понравившиеся треки": [.en: "Liked Tracks", .uk: "Вподобані треки", .de: "Gelikte Titel", .fr: "Titres aimés", .es: "Pistas favoritas", .ja: "いいねした曲"],
        "Очередь пуста": [.en: "Queue is empty", .uk: "Черга порожня", .de: "Warteschlange ist leer", .fr: "File d'attente vide", .es: "La cola está vacía", .ja: "キューは空です"],
        "Подписчики": [.en: "Followers", .uk: "Підписники", .de: "Follower", .fr: "Abonnés", .es: "Seguidores", .ja: "フォロワー"],
        "Лучшие треки": [.en: "Top Tracks", .uk: "Найкращі треки", .de: "Top-Tracks", .fr: "Meilleurs titres", .es: "Mejores pistas", .ja: "トップトラック"],
        "Репосты": [.en: "Reposts", .uk: "Репости", .de: "Reposts", .fr: "Reposts", .es: "Reposts", .ja: "リポスト"],
        "Нравится": [.en: "Likes", .uk: "Подобається", .de: "Gefällt mir", .fr: "J'aime", .es: "Me gusta", .ja: "いいね"],
        "Сообщения": [.en: "Messages", .uk: "Повідомлення", .de: "Nachrichten", .fr: "Messages", .es: "Mensajes", .ja: "メッセージ"],
        "Написать сообщение": [.en: "Message", .uk: "Написати повідомлення", .de: "Nachricht", .fr: "Message", .es: "Mensaje", .ja: "メッセージ"],
        "Введите сообщение...": [.en: "Write a message...", .uk: "Введіть повідомлення...", .de: "Nachricht schreiben...", .fr: "Écrire un message...", .es: "Escribe un mensaje...", .ja: "メッセージを入力..."],
        "Сообщений пока нет.": [.en: "No messages yet.", .uk: "Повідомлень поки немає.", .de: "Noch keine Nachrichten.", .fr: "Aucun message pour le moment.", .es: "Aún no hay mensajes.", .ja: "メッセージはまだありません。"],
        "В Spotlight пока ничего не закреплено.": [.en: "Nothing pinned to Spotlight yet.", .uk: "У Spotlight поки нічого не закріплено.", .de: "Noch nichts im Spotlight angeheftet.", .fr: "Rien d'épinglé dans Spotlight.", .es: "Nada fijado en Spotlight aún.", .ja: "Spotlightに固定されたものはありません。"],
        "Репостов пока нет.": [.en: "No reposts yet.", .uk: "Репостів поки немає.", .de: "Noch keine Reposts.", .fr: "Aucun repost pour le moment.", .es: "Aún no hay reposts.", .ja: "リポストはまだありません。"],
        "Лучших треков пока нет.": [.en: "No top tracks yet.", .uk: "Найкращих треків поки немає.", .de: "Noch keine Top-Tracks.", .fr: "Aucun meilleur titre pour le moment.", .es: "Aún no hay mejores pistas.", .ja: "トップトラックはまだありません。"],
        "Понравившихся треков пока нет.": [.en: "No liked tracks yet.", .uk: "Вподобаних треків поки немає.", .de: "Noch keine gelikten Titel.", .fr: "Aucun titre aimé pour le moment.", .es: "Aún no hay pistas con me gusta.", .ja: "いいねしたトラックはまだありません。"],
        "Подписчиков пока нет.": [.en: "No followers yet.", .uk: "Підписників поки немає.", .de: "Noch keine Follower.", .fr: "Aucun abonné pour le moment.", .es: "Aún no hay seguidores.", .ja: "フォロワーはまだいません。"],

        // Player & Actions
        "Не воспроизводится": [.en: "Not Playing", .uk: "Нічого не грає", .de: "Keine Wiedergabe", .fr: "Aucune lecture", .es: "Sin reproducción", .ja: "再生していません"],
        "Выберите трек": [.en: "Select a track", .uk: "Виберіть трек", .de: "Titel auswählen", .fr: "Choisir un titre", .es: "Elige una pista", .ja: "トラックを選択"],
        "Перемешать": [.en: "Shuffle", .uk: "Перемішати", .de: "Zufallswiedergabe", .fr: "Aléatoire", .es: "Aleatorio", .ja: "シャッフル"],
        "Повтор выключен": [.en: "Repeat Off", .uk: "Повтор вимкнено", .de: "Wiederholen aus", .fr: "Répétition désactivée", .es: "Repetición desactivada", .ja: "リピートオフ"],
        "Повтор очереди": [.en: "Repeat All", .uk: "Повтор черги", .de: "Alle wiederholen", .fr: "Tout répéter", .es: "Repetir todo", .ja: "全曲リピート"],
        "Повтор трека": [.en: "Repeat One", .uk: "Повтор треку", .de: "Titel wiederholen", .fr: "Répéter le titre", .es: "Repetir pista", .ja: "1曲リピート"],
        "Добавить в избранное": [.en: "Like", .uk: "Додати в обране", .de: "Liken", .fr: "Aimer", .es: "Me gusta", .ja: "いいね"],
        "Убрать из избранного": [.en: "Unlike", .uk: "Прибрати з обраного", .de: "Like entfernen", .fr: "Ne plus aimer", .es: "Quitar me gusta", .ja: "いいね解除"],
        "Добавлено в избранное": [.en: "Added to Likes", .uk: "Додано в обране", .de: "Zu Likes hinzugefügt", .fr: "Ajouté aux J'aime", .es: "Añadido a Me gusta", .ja: "いいねに追加しました"],
        "Убрано из избранного": [.en: "Removed from Likes", .uk: "Прибрано з обраного", .de: "Aus Likes entfernt", .fr: "Retiré des J'aime", .es: "Eliminado de Me gusta", .ja: "いいねから削除しました"],
        "Репостнуть": [.en: "Repost", .uk: "Репостнути", .de: "Reposten", .fr: "Reposter", .es: "Repostear", .ja: "リポスト"],
        "Убрать репост": [.en: "Remove Repost", .uk: "Прибрати репост", .de: "Repost entfernen", .fr: "Retirer le repost", .es: "Quitar repost", .ja: "リポスト解除"],
        "Комментарии": [.en: "Comments", .uk: "Коментарі", .de: "Kommentare", .fr: "Commentaires", .es: "Comentarios", .ja: "コメント"],
        "Скачать MP3 в Загрузки": [.en: "Download MP3 to Downloads", .uk: "Завантажити MP3 у Завантаження", .de: "MP3 in Downloads laden", .fr: "Télécharger en MP3", .es: "Descargar MP3", .ja: "MP3をダウンロード"],
        "Профиль исполнителя": [.en: "Artist Profile", .uk: "Профіль виконавця", .de: "Künstlerprofil", .fr: "Profil de l'artiste", .es: "Perfil del artista", .ja: "アーティストのプロフィール"],
        "Поделиться": [.en: "Share", .uk: "Поділитися", .de: "Teilen", .fr: "Partager", .es: "Compartir", .ja: "共有"],
        "Очередь воспроизведения": [.en: "Playback Queue", .uk: "Черга відтворення", .de: "Wiedergabeliste", .fr: "File de lecture", .es: "Cola de reproducción", .ja: "再生キュー"],
        "Свернуть": [.en: "Minimize", .uk: "Згорнути", .de: "Minimieren", .fr: "Réduire", .es: "Minimizar", .ja: "閉じる"],
        "Развернуть плеер": [.en: "Expand Player", .uk: "Розгорнути плеєр", .de: "Player vergrößern", .fr: "Agrandir le lecteur", .es: "Expandir reproductor", .ja: "プレーヤーを拡大"],

        // Profile
        "Ваш профиль SoundCloud": [.en: "Your SoundCloud Profile", .uk: "Ваш профіль SoundCloud", .de: "Dein SoundCloud-Profil", .fr: "Votre profil SoundCloud", .es: "Tu perfil de SoundCloud", .ja: "SoundCloudプロフィール"],
        "Войдите в аккаунт, чтобы просматривать свои треки и редактировать профиль.": [
            .en: "Sign in to view your tracks and edit your profile.",
            .uk: "Увійдіть в акаунт, щоб переглядати треки та редагувати профіль.",
            .de: "Melde dich an, um deine Titel zu sehen und dein Profil zu bearbeiten.",
            .fr: "Connectez-vous pour voir vos titres et modifier votre profil.",
            .es: "Inicia sesión para ver tus pistas y editar tu perfil.",
            .ja: "ログインして自分の曲の確認やプロフィール編集ができます。"
        ],
        "Войти в SoundCloud": [.en: "Sign in to SoundCloud", .uk: "Увійти в SoundCloud", .de: "Bei SoundCloud anmelden", .fr: "Se connecter à SoundCloud", .es: "Iniciar sesión en SoundCloud", .ja: "SoundCloudにログイン"],
        "Редактировать": [.en: "Edit Profile", .uk: "Редагувати", .de: "Bearbeiten", .fr: "Modifier", .es: "Editar", .ja: "編集"],
        "Загрузить трек": [.en: "Upload Track", .uk: "Завантажити трек", .de: "Titel hochladen", .fr: "Importer un titre", .es: "Subir pista", .ja: "曲をアップロード"],
        "Подписки": [.en: "Subscriptions", .uk: "Підписки", .de: "Abos", .fr: "Abonnements", .es: "Suscripciones", .ja: "サブスク"],
        "Избранное": [.en: "Likes", .uk: "Обране", .de: "Likes", .fr: "J'aime", .es: "Me gusta", .ja: "いいね"],
        "Плейлисты": [.en: "Playlists", .uk: "Плейлисти", .de: "Playlists", .fr: "Playlists", .es: "Listas", .ja: "プレイリスト"],
        "Треки": [.en: "Tracks", .uk: "Треки", .de: "Titel", .fr: "Titres", .es: "Pistas", .ja: "トラック"],
        "Альбомы": [.en: "Albums", .uk: "Альбоми", .de: "Alben", .fr: "Albums", .es: "Álbumes", .ja: "アルバム"],
        "Загрузка профиля...": [.en: "Loading profile...", .uk: "Завантаження профілю...", .de: "Profil wird geladen...", .fr: "Chargement du profil...", .es: "Cargando perfil...", .ja: "プロフィールを読み込み中..."],

        // Settings
        "Внешний вид и язык": [.en: "Appearance & Language", .uk: "Зовнішній вигляд і мова", .de: "Darstellung & Sprache", .fr: "Apparence et langue", .es: "Apariencia e idioma", .ja: "外観と言語"],
        "Тема оформления": [.en: "Theme", .uk: "Тема оформлення", .de: "Erscheinungsbild", .fr: "Thème", .es: "Tema", .ja: "テーマ"],
        "Язык интерфейса": [.en: "Language", .uk: "Мова інтерфейсу", .de: "Sprache", .fr: "Langue", .es: "Idioma", .ja: "言語"],
        "Системная": [.en: "System", .uk: "Системна", .de: "System", .fr: "Système", .es: "Sistema", .ja: "システム"],
        "Светлая": [.en: "Light", .uk: "Світла", .de: "Hell", .fr: "Clair", .es: "Claro", .ja: "ライト"],
        "Тёмная": [.en: "Dark", .uk: "Темна", .de: "Dunkel", .fr: "Sombre", .es: "Oscuro", .ja: "ダーク"],
        "Иконка приложения": [.en: "App Icon", .uk: "Іконка додатка", .de: "App-Symbol", .fr: "Icône de l'app", .es: "Icono de la app", .ja: "アプリアイコン"],
        "Оттенок:": [.en: "Tint:", .uk: "Відтінок:", .de: "Farbton:", .fr: "Teinte :", .es: "Tono:", .ja: "色合い:"],
        "Полупрозрачная иконка Liquid Glass": [.en: "Translucent Liquid Glass Icon", .uk: "Напівпрозора іконка Liquid Glass", .de: "Transparentes Liquid-Glass-Symbol", .fr: "Icône Liquid Glass translucide", .es: "Icono Liquid Glass translúcido", .ja: "半透明Liquid Glassアイコン"],
        "Классическая": [.en: "Classic", .uk: "Класична", .de: "Klassisch", .fr: "Classique", .es: "Clásico", .ja: "クラシック"],
        "Закат": [.en: "Sunset", .uk: "Захід", .de: "Sonnenuntergang", .fr: "Coucher de soleil", .es: "Atardecer", .ja: "サンセット"],
        "Подписки SoundCloud": [.en: "SoundCloud Subscriptions", .uk: "Підписки SoundCloud", .de: "SoundCloud-Abos", .fr: "Abonnements SoundCloud", .es: "Suscripciones SoundCloud", .ja: "SoundCloudサブスク"],
        "Оформить SoundCloud Go+ или Artist Pro": [.en: "Upgrade to SoundCloud Go+ or Artist Pro", .uk: "Оформити SoundCloud Go+ або Artist Pro", .de: "Auf Go+ oder Artist Pro upgraden", .fr: "Passer à Go+ ou Artist Pro", .es: "Mejorar a Go+ o Artist Pro", .ja: "Go+ / Artist Proにアップグレード"],
        "Аккаунт SoundCloud": [.en: "SoundCloud Account", .uk: "Акаунт SoundCloud", .de: "SoundCloud-Konto", .fr: "Compte SoundCloud", .es: "Cuenta de SoundCloud", .ja: "SoundCloudアカウント"],
        "Вы вошли как:": [.en: "Signed in as:", .uk: "Ви увійшли як:", .de: "Angemeldet als:", .fr: "Connecté en tant que :", .es: "Conectado como:", .ja: "ログイン中:"],
        "Выйти из аккаунта": [.en: "Sign Out", .uk: "Вийти з акаунта", .de: "Abmelden", .fr: "Se déconnecter", .es: "Cerrar sesión", .ja: "ログアウト"],
        "Войти через SoundCloud": [.en: "Sign in with SoundCloud", .uk: "Увійти через SoundCloud", .de: "Mit SoundCloud anmelden", .fr: "Se connecter via SoundCloud", .es: "Iniciar sesión con SoundCloud", .ja: "SoundCloudでログイン"],
        "OAuth токен вручную (если нужно)": [.en: "Manual OAuth token (optional)", .uk: "OAuth токен вручну", .de: "Manuelles OAuth-Token", .fr: "Jeton OAuth manuel", .es: "Token OAuth manual", .ja: "手動OAuthトークン"],
        "Применить OAuth токен": [.en: "Apply OAuth Token", .uk: "Застосувати OAuth токен", .de: "OAuth-Token anwenden", .fr: "Appliquer le jeton OAuth", .es: "Aplicar token OAuth", .ja: "OAuthトークンを適用"],
        "Текущий client_id:": [.en: "Current client_id:", .uk: "Поточний client_id:", .de: "Aktuelle client_id:", .fr: "client_id actuel :", .es: "client_id actual:", .ja: "現在のclient_id:"],
        "Свой client_id (необязательно)": [.en: "Custom client_id (optional)", .uk: "Свій client_id (необов'язково)", .de: "Eigene client_id (optional)", .fr: "client_id personnalisé", .es: "client_id personalizado", .ja: "カスタムclient_id"],
        "Применить свой client_id": [.en: "Apply Custom client_id", .uk: "Застосувати свій client_id", .de: "Eigene client_id nutzen", .fr: "Appliquer", .es: "Aplicar client_id", .ja: "適用"],
        "Обновить автоматически": [.en: "Auto-Refresh", .uk: "Оновити автоматично", .de: "Automatisch laden", .fr: "Actualiser auto", .es: "Actualizar auto", .ja: "自動更新"],
        "Интеграция с macOS": [.en: "macOS Integration", .uk: "Інтеграція з macOS", .de: "macOS-Integration", .fr: "Intégration macOS", .es: "Integración macOS", .ja: "macOS連携"],
        "Поддерживаются аппаратные медиа-клавиши (Play/Pause, Next, Previous), AirPods и виджет «Сейчас играет» в Пункте управления.": [
            .en: "Supports hardware media keys (Play/Pause, Next, Previous), AirPods, and Control Center Now Playing widget.",
            .uk: "Підтримуються апаратні медіа-клавіші, AirPods та віджет «Зараз грає» у Центрі керування.",
            .de: "Unterstützt Medientasten, AirPods und das Kontrollzentrum-Widget.",
            .fr: "Prend en charge les touches multimédia, AirPods et le widget À l'écoute.",
            .es: "Compatible con teclas multimedia, AirPods y el widget En reproducción.",
            .ja: "メディアキー、AirPods、コントロールセンターの再生中ウィジェットに対応しています。"
        ],
        "О приложении": [.en: "About", .uk: "Про додаток", .de: "Über die App", .fr: "À propos", .es: "Acerca de", .ja: "アプリについて"],
        "Приложение": [.en: "App", .uk: "Додаток", .de: "App", .fr: "Application", .es: "Aplicación", .ja: "アプリ"],
        "Разработчик": [.en: "Developer", .uk: "Розробник", .de: "Entwickler", .fr: "Développeur", .es: "Desarrollador", .ja: "開発者"],

        "Войти в аккаунт SoundCloud": [.en: "Sign in to SoundCloud", .uk: "Увійти в акаунт SoundCloud", .de: "Bei SoundCloud anmelden", .fr: "Se connecter à SoundCloud", .es: "Iniciar sesión en SoundCloud", .ja: "SoundCloudにログイン"],
        "Войдите по Email или вставьте oauth_token из браузера": [
            .en: "Sign in with Email or paste your browser oauth_token",
            .uk: "Увійдіть через Email або вставте oauth_token з браузера",
            .de: "Mit E-Mail anmelden oder oauth_token einfügen",
            .fr: "Connectez-vous par e-mail ou collez votre oauth_token",
            .es: "Inicia sesión con correo o pega tu oauth_token",
            .ja: "メールでログインするかoauth_tokenを貼り付け"
        ],
        "Вставить": [.en: "Paste", .uk: "Вставити", .de: "Einfügen", .fr: "Coller", .es: "Pegar", .ja: "貼り付け"],
        "Войти": [.en: "Sign In", .uk: "Увійти", .de: "Anmelden", .fr: "Connexion", .es: "Entrar", .ja: "ログイン"],
        "Проверка...": [.en: "Verifying...", .uk: "Перевірка...", .de: "Prüfe...", .fr: "Vérification...", .es: "Verificando...", .ja: "確認中..."],
        "Вставьте oauth_token...": [.en: "Paste oauth_token...", .uk: "Вставте oauth_token...", .de: "oauth_token einfügen...", .fr: "Coller oauth_token...", .es: "Pegar oauth_token...", .ja: "oauth_tokenを貼り付け..."],
        "Войти по Email в приложении": [.en: "Sign in with Email in App", .uk: "Увійти через Email у додатку", .de: "Per E-Mail in der App anmelden", .fr: "Connexion par e-mail dans l'app", .es: "Entrar con correo en la app", .ja: "アプリ内でメールログイン"],
        "Вход в аккаунт": [.en: "Sign In", .uk: "Вхід в акаунт", .de: "Anmelden", .fr: "Connexion", .es: "Iniciar sesión", .ja: "ログイン"],
        "Войдите, чтобы просматривать свои треки и редактировать профиль.": [
            .en: "Sign in to view your tracks and edit your profile.",
            .uk: "Увійдіть, щоб переглядати треки та редагувати профіль.",
            .de: "Melde dich an, um deine Titel zu sehen und dein Profil zu bearbeiten.",
            .fr: "Connectez-vous pour voir vos titres et modifier votre profil.",
            .es: "Inicia sesión para ver tus pistas y editar tu perfil.",
            .ja: "ログインして自分の曲の確認やプロフィール編集ができます。"
        ],
        "Войти в приложении": [.en: "Sign in inside App", .uk: "Увійти в додатку", .de: "In der App anmelden", .fr: "Se connecter dans l'app", .es: "Entrar en la app", .ja: "アプリ内でログイン"],
        "Или войдите по токену": [.en: "Or sign in with token", .uk: "Або увійдіть за токеном", .de: "Oder mit Token anmelden", .fr: "Ou connectez-vous avec un jeton", .es: "O entra con un token", .ja: "またはトークンでログイン"],
        "Открыть soundcloud.com в браузере": [.en: "Open soundcloud.com in Browser", .uk: "Відкрити soundcloud.com у браузері", .de: "soundcloud.com im Browser öffnen", .fr: "Ouvrir soundcloud.com dans le navigateur", .es: "Abrir soundcloud.com en el navegador", .ja: "ブラウザでsoundcloud.comを開く"],

        // Comments
        "Слушать": [.en: "Play", .uk: "Слухати", .de: "Abspielen", .fr: "Écouter", .es: "Reproducir", .ja: "再生"],
        "Пауза": [.en: "Pause", .uk: "Пауза", .de: "Pause", .fr: "Pause", .es: "Pausa", .ja: "一時停止"],
        "Стиль Liquid Glass": [.en: "Liquid Glass Style", .uk: "Стиль Liquid Glass", .de: "Liquid Glass-Stil", .fr: "Style Liquid Glass", .es: "Estilo Liquid Glass", .ja: "Liquid Glassスタイル"],
        "Матовое": [.en: "Frosted", .uk: "Матове", .de: "Matt", .fr: "Dépoli", .es: "Esmerilado", .ja: "フロスト"],
        "Сбалансированное": [.en: "Balanced", .uk: "Збалансоване", .de: "Ausgewogen", .fr: "Équilibré", .es: "Equilibrado", .ja: "バランス"],
        "Полное стекло": [.en: "Clear Glass", .uk: "Повне скло", .de: "Klarglas", .fr: "Verre clair", .es: "Cristal puro", .ja: "クリアガラス"],
        "Горячие клавиши": [.en: "Keybindings", .uk: "Гарячі клавіші", .de: "Tastenkürzel", .fr: "Raccourcis clavier", .es: "Atajos de teclado", .ja: "ショートカット"],
        "Нажмите клавиши...": [.en: "Press keys...", .uk: "Натисніть клавіші...", .de: "Tasten drücken...", .fr: "Appuyez...", .es: "Pulsa teclas...", .ja: "キーを押してください..."],
        "Не назначено": [.en: "Not set", .uk: "Не призначено", .de: "Nicht belegt", .fr: "Non défini", .es: "Sin asignar", .ja: "未設定"],
        "Сбросить по умолчанию": [.en: "Reset to Defaults", .uk: "Скинути за замовчуванням", .de: "Zurücksetzen", .fr: "Réinitialiser", .es: "Restablecer", .ja: "デフォルトに戻す"],
        "Воспроизведение / Пауза": [.en: "Play / Pause", .uk: "Відтворення / Пауза", .de: "Wiedergabe / Pause", .fr: "Lecture / Pause", .es: "Reproducir / Pausa", .ja: "再生 / 一時停止"],
        "Следующий трек": [.en: "Next Track", .uk: "Наступний трек", .de: "Nächster Titel", .fr: "Titre suivant", .es: "Siguiente pista", .ja: "次のトラック"],
        "Предыдущий трек": [.en: "Previous Track", .uk: "Попередній трек", .de: "Vorheriger Titel", .fr: "Titre précédent", .es: "Pista anterior", .ja: "前のトラック"],
        "Лайк текущего трека": [.en: "Like Current Track", .uk: "Лайк поточного треку", .de: "Aktuellen Titel liken", .fr: "Aimer le titre", .es: "Me gusta a la pista", .ja: "再生中の曲をいいね"],
        "Повтор": [.en: "Cycle Repeat", .uk: "Повтор", .de: "Wiederholen", .fr: "Répéter", .es: "Repetir", .ja: "リピート切替"],
        "Развернуть / Свернуть плеер": [.en: "Toggle Full Player", .uk: "Розгорнути / Згорнути плеєр", .de: "Vollbild-Player", .fr: "Plein écran lecteur", .es: "Alternar reproductor", .ja: "プレイヤー全画面切替"],
        "Увеличить громкость": [.en: "Volume Up", .uk: "Збільшити гучність", .de: "Lauter", .fr: "Monter le volume", .es: "Subir volumen", .ja: "音量を上げる"],
        "Уменьшить громкость": [.en: "Volume Down", .uk: "Зменшити гучність", .de: "Leiser", .fr: "Baisser le volume", .es: "Bajar volumen", .ja: "音量を下げる"],
        "Выключить / Включить звук": [.en: "Mute / Unmute", .uk: "Вимкнути / Увімкнути звук", .de: "Stumm / Ton an", .fr: "Muet / Son", .es: "Silenciar", .ja: "ミュート切替"],
        "Открыть Главную": [.en: "Open Home", .uk: "Відкрити Головну", .de: "Startseite öffnen", .fr: "Ouvrir Accueil", .es: "Abrir Inicio", .ja: "ホームを開く"],
        "Открыть Поиск": [.en: "Open Search", .uk: "Відкрити Пошук", .de: "Suche öffnen", .fr: "Ouvrir Recherche", .es: "Abrir Buscar", .ja: "検索を開く"],
        "Открыть Библиотеку": [.en: "Open Library", .uk: "Відкрити Бібліотеку", .de: "Mediathek öffnen", .fr: "Ouvrir Bibliothèque", .es: "Abrir Biblioteca", .ja: "ライブラリを開く"],
        "Открыть Профиль": [.en: "Open Profile", .uk: "Відкрити Профіль", .de: "Profil öffnen", .fr: "Ouvrir Profil", .es: "Abrir Perfil", .ja: "プロフィールを開く"],
        "Открыть Очередь": [.en: "Open Queue", .uk: "Відкрити Чергу", .de: "Warteschlange öffnen", .fr: "Ouvrir File d'attente", .es: "Abrir Cola", .ja: "キューを開く"],
        "Открыть Настройки": [.en: "Open Settings", .uk: "Відкрити Налаштування", .de: "Einstellungen öffnen", .fr: "Ouvrir Paramètres", .es: "Abrir Ajustes", .ja: "設定を開く"],
        "Сортировка": [.en: "Sort", .uk: "Сортування", .de: "Sortierung", .fr: "Trier", .es: "Ordenar", .ja: "並び替え"],
        "По умолчанию": [.en: "Default", .uk: "За замовчуванням", .de: "Standard", .fr: "Par défaut", .es: "Por defecto", .ja: "デフォルト"],
        "По названию": [.en: "Title", .uk: "За назвою", .de: "Titel", .fr: "Titre", .es: "Título", .ja: "タイトル"],
        "По исполнителю": [.en: "Artist", .uk: "За виконавцем", .de: "Künstler", .fr: "Artiste", .es: "Artista", .ja: "アーティスト"],
        "По длительности": [.en: "Duration", .uk: "За тривалістю", .de: "Dauer", .fr: "Durée", .es: "Duración", .ja: "再生時間"],
        "По популярности": [.en: "Popularity", .uk: "За популярністю", .de: "Beliebtheit", .fr: "Popularité", .es: "Popularidad", .ja: "人気順"],
        "По количеству треков": [.en: "Track Count", .uk: "За кількістю треків", .de: "Titelanzahl", .fr: "Nombre de titres", .es: "Número de pistas", .ja: "トラック数"],
        "Эквалайзер": [.en: "Equalizer", .uk: "Еквалайзер", .de: "Equalizer", .fr: "Égaliseur", .es: "Ecualizador", .ja: "イコライザー"],
        "Включить эквалайзер": [.en: "Enable Equalizer", .uk: "Увімкнути еквалайзер", .de: "Equalizer aktivieren", .fr: "Activer l'égaliseur", .es: "Activar ecualizador", .ja: "イコライザーを有効にする"],
        "Пресет": [.en: "Preset", .uk: "Пресет", .de: "Preset", .fr: "Préréglage", .es: "Preajuste", .ja: "プリセット"],
        "Обычный": [.en: "Flat", .uk: "Звичайний", .de: "Linear", .fr: "Plat", .es: "Plano", .ja: "フラット"],
        "Усиление баса": [.en: "Bass Boost", .uk: "Підсилення баса", .de: "Bass-Boost", .fr: "Amplification des basses", .es: "Refuerzo de graves", .ja: "低音ブースト"],
        "Вокал": [.en: "Vocal", .uk: "Вокал", .de: "Gesang", .fr: "Voix", .es: "Vocal", .ja: "ボーカル"],
        "Свой": [.en: "Custom", .uk: "Власний", .de: "Benutzerdefiniert", .fr: "Personnalisé", .es: "Personalizado", .ja: "カスタム"],
        "Вид интерфейса": [.en: "Layout Style", .uk: "Вигляд інтерфейсу", .de: "Layout-Stil", .fr: "Style d'interface", .es: "Estilo de interfaz", .ja: "レイアウト"],
        "Классический": [.en: "Classic", .uk: "Класичний", .de: "Klassisch", .fr: "Classique", .es: "Clásico", .ja: "クラシック"],
        "Мозаика": [.en: "Mosaic", .uk: "Мозаїка", .de: "Mosaik", .fr: "Mosaïque", .es: "Mosaico", .ja: "モザイク"],
        "Подборки": [.en: "Selections", .uk: "Добірки", .de: "Auswahl", .fr: "Sélections", .es: "Selecciones", .ja: "セレクション"],
        "Экспорт": [.en: "Export", .uk: "Експорт", .de: "Export", .fr: "Exporter", .es: "Exportar", .ja: "書き出し"],
        "Импорт": [.en: "Import", .uk: "Імпорт", .de: "Import", .fr: "Importer", .es: "Importar", .ja: "読み込み"],
        "Резервная копия и перенос": [.en: "Backup & Transfer", .uk: "Резервна копія та перенесення", .de: "Sicherung & Übertragung", .fr: "Sauvegarde et transfert", .es: "Copia y transferencia", .ja: "バックアップと移行"],
        "Экспорт всех настроек и аккаунта": [.en: "Export All Settings & Account", .uk: "Експорт усіх налаштувань та акаунта", .de: "Alle Einstellungen & Konto exportieren", .fr: "Exporter paramètres et compte", .es: "Exportar ajustes y cuenta", .ja: "全設定とアカウントを書き出し"],
        "Импорт настроек и аккаунта": [.en: "Import Settings & Account", .uk: "Імпорт налаштувань та акаунта", .de: "Einstellungen & Konto importieren", .fr: "Importer paramètres et compte", .es: "Importar ajustes y cuenta", .ja: "設定とアカウントを読み込み"],
        "Конфиг эквалайзера экспортирован": [.en: "Equalizer config exported", .uk: "Конфіг еквалайзера експортовано", .de: "Equalizer-Konfiguration exportiert", .fr: "Configuration de l'égaliseur exportée", .es: "Configuración del ecualizador exportada", .ja: "イコライザー設定を書き出しました"],
        "Конфиг эквалайзера импортирован": [.en: "Equalizer config imported", .uk: "Конфіг еквалайзера імпортовано", .de: "Equalizer-Konfiguration importiert", .fr: "Configuration de l'égaliseur importée", .es: "Configuración del ecualizador importada", .ja: "イコライザー設定を読み込みました"],
        "Конфиг кейбиндов экспортирован": [.en: "Keybinds config exported", .uk: "Конфіг гарячих клавіш експортовано", .de: "Tastenkürzel exportiert", .fr: "Raccourcis exportés", .es: "Atajos exportados", .ja: "ショートカット設定を書き出しました"],
        "Конфиг кейбиндов импортирован": [.en: "Keybinds config imported", .uk: "Конфіг гарячих клавіш імпортовано", .de: "Tastenkürzel importiert", .fr: "Raccourcis importés", .es: "Atajos importados", .ja: "ショートカット設定を読み込みました"],
        "Полный конфиг настроек экспортирован": [.en: "Full settings backup exported", .uk: "Повний бекап налаштувань експортовано", .de: "Vollständige Sicherung exportiert", .fr: "Sauvegarde complète exportée", .es: "Copia completa exportada", .ja: "完全バックアップを書き出しました"],
        "Настройки и учётная запись перенесены": [.en: "Settings and account transferred", .uk: "Налаштування та акаунт перенесено", .de: "Einstellungen und Konto übertragen", .fr: "Paramètres et compte transférés", .es: "Ajustes y cuenta transferidos", .ja: "設定とアカウントを移行しました"],
        "Любимые исполнители": [.en: "Favorite Artists", .uk: "Улюблені виконавці", .de: "Lieblingskünstler", .fr: "Artistes favoris", .es: "Artistas favoritos", .ja: "お気に入りアーティスト"],
        "У вас пока нет подписок на исполнителей.": [.en: "You are not following any artists yet.", .uk: "Ви поки не підписані на жодного виконавця.", .de: "Du folgst noch keinen Künstlern.", .fr: "Vous ne suivez aucun artiste.", .es: "Aún no sigues a ningún artista.", .ja: "フォロー中のアーティストはいません。"],
        "У вас пока нет плейлистов.": [.en: "You have no playlists yet.", .uk: "У вас поки немає плейлистів.", .de: "Noch keine Playlists.", .fr: "Aucune playlist pour le moment.", .es: "Aún no tienes listas.", .ja: "プレイリストはまだありません。"],
        "Качество звука": [.en: "Audio Quality", .uk: "Якість звуку", .de: "Audioqualität", .fr: "Qualité audio", .es: "Calidad de audio", .ja: "音質"],
        "Авто (максимальное)": [.en: "Auto (Best)", .uk: "Авто (максимальна)", .de: "Automatisch (Beste)", .fr: "Auto (Maximale)", .es: "Auto (Máxima)", .ja: "自動（最高音質）"],
        "Высокое (HQ / AAC)": [.en: "High (HQ / AAC)", .uk: "Висока (HQ / AAC)", .de: "Hoch (HQ / AAC)", .fr: "Haute (HQ / AAC)", .es: "Alta (HQ / AAC)", .ja: "高音質 (HQ / AAC)"],
        "Стандартное (MP3 128 kbps)": [.en: "Standard (MP3 128 kbps)", .uk: "Стандартна (MP3 128 kbps)", .de: "Standard (MP3 128 kbps)", .fr: "Standard (MP3 128 kbps)", .es: "Estándar (MP3 128 kbps)", .ja: "標準 (MP3 128 kbps)"],
        "Экономия трафика": [.en: "Data Saver", .uk: "Економія трафіку", .de: "Datensparmodus", .fr: "Économie de données", .es: "Ahorro de datos", .ja: "データ節約"],
        "Версия": [.en: "Version", .uk: "Версія", .de: "Version", .fr: "Version", .es: "Versión", .ja: "バージョン"],
        "Мой микс": [.en: "My Mix", .uk: "Мій мікс", .de: "Mein Mix", .fr: "Mon Mix", .es: "Mi Mix", .ja: "マイミックス"],
        "Персональная подборка": [.en: "Personal selection", .uk: "Персональна добірка", .de: "Persönliche Auswahl", .fr: "Sélection personnelle", .es: "Selección personal", .ja: "パーソナルセレクション"],
        "Открыть": [.en: "Open", .uk: "Відкрити", .de: "Öffnen", .fr: "Ouvrir", .es: "Abrir", .ja: "開く"],
        "Написать комментарий...": [.en: "Write a comment...", .uk: "Написати коментар...", .de: "Kommentar schreiben...", .fr: "Écrire un commentaire...", .es: "Escribe un comentario...", .ja: "コメントを入力..."],
        "Отправить": [.en: "Send", .uk: "Надіслати", .de: "Senden", .fr: "Envoyer", .es: "Enviar", .ja: "送信"],
        "Загрузка комментариев...": [.en: "Loading comments...", .uk: "Завантаження коментарів...", .de: "Kommentare laden...", .fr: "Chargement des commentaires...", .es: "Cargando comentarios...", .ja: "コメントを読み込み中..."],
        "Комментариев пока нет.": [.en: "No comments yet.", .uk: "Коментарів поки немає.", .de: "Noch keine Kommentare.", .fr: "Aucun commentaire.", .es: "Sin comentarios aún.", .ja: "コメントはまだありません。"],
        "Войдите в аккаунт SoundCloud, чтобы оставлять комментарии.": [
            .en: "Sign in to SoundCloud to post comments.",
            .uk: "Увійдіть в акаунт SoundCloud, щоб залишати коментарі.",
            .de: "Melde dich an, um Kommentare zu schreiben.",
            .fr: "Connectez-vous pour commenter.",
            .es: "Inicia sesión para comentar.",
            .ja: "コメントするにはログインしてください。"
        ],

        // Profile & Upload & Edit
        "подписчиков": [.en: "followers", .uk: "підписників", .de: "Follower", .fr: "abonnés", .es: "seguidores", .ja: "フォロワー"],
        "треков": [.en: "tracks", .uk: "треків", .de: "Titel", .fr: "titres", .es: "pistas", .ja: "トラック"],
        "Избранные треки": [.en: "Liked Tracks", .uk: "Обрані треки", .de: "Gelikte Titel", .fr: "Titres aimés", .es: "Pistas favoritas", .ja: "いいねした曲"],
        "Мои треки": [.en: "My Tracks", .uk: "Мої треки", .de: "Meine Titel", .fr: "Mes titres", .es: "Mis pistas", .ja: "自分の曲"],
        "Все плейлисты": [.en: "All Playlists", .uk: "Усі плейлисти", .de: "Alle Playlists", .fr: "Toutes les playlists", .es: "Todas las listas", .ja: "すべてのプレイリスト"],
        "Все альбомы": [.en: "All Albums", .uk: "Усі альбоми", .de: "Alle Alben", .fr: "Tous les albums", .es: "Todos los álbumes", .ja: "すべてのアルバム"],
        "У вас пока нет избранных треков.": [.en: "You have no liked tracks yet.", .uk: "У вас поки немає обраних треків.", .de: "Noch keine Likes.", .fr: "Aucun titre aimé.", .es: "Aún no tienes me gusta.", .ja: "いいねした曲はまだありません。"],
        "У вас пока нет избранных или созданных плейлистов.": [.en: "No liked or created playlists yet.", .uk: "У вас поки немає плейлистів.", .de: "Noch keine Playlists.", .fr: "Aucune playlist.", .es: "Aún no tienes listas.", .ja: "プレイリストはまだありません。"],
        "У вас пока нет загруженных треков.": [.en: "You have no uploaded tracks yet.", .uk: "У вас поки немає завантажених треків.", .de: "Noch keine hochgeladenen Titel.", .fr: "Aucun titre importé.", .es: "Aún no has subido pistas.", .ja: "アップロードした曲はまだありません。"],
        "У этого пользователя пока нет загруженных треков.": [.en: "This user has no uploaded tracks yet.", .uk: "У цього користувача поки немає треків.", .de: "Dieser Nutzer hat noch keine Titel.", .fr: "Aucun titre pour cet utilisateur.", .es: "Este usuario no tiene pistas.", .ja: "このユーザーの曲はまだありません。"],
        "У этого артиста пока нет альбомов.": [.en: "This artist has no albums yet.", .uk: "У цього артиста поки немає альбомів.", .de: "Dieser Künstler hat keine Alben.", .fr: "Aucun album pour cet artiste.", .es: "Este artista no tiene álbumes.", .ja: "アルバムはまだありません。"],
        "Здесь пока нет доступных треков.": [.en: "No tracks available here.", .uk: "Тут поки немає доступних треків.", .de: "Hier sind keine Titel verfügbar.", .fr: "Aucun titre disponible ici.", .es: "No hay pistas disponibles aquí.", .ja: "利用可能なトラックがありません。"],
        "Загрузка треков...": [.en: "Loading tracks...", .uk: "Завантаження треків...", .de: "Titel werden geladen...", .fr: "Chargement des titres...", .es: "Cargando pistas...", .ja: "トラックを読み込み中..."],
        "Изменить аватарку": [.en: "Change Avatar", .uk: "Змінити аватарку", .de: "Avatar ändern", .fr: "Changer l'avatar", .es: "Cambiar avatar", .ja: "アバターを変更"],
        "Выберите новую аватарку": [.en: "Choose New Avatar", .uk: "Виберіть нову аватарку", .de: "Neuen Avatar wählen", .fr: "Choisir un nouvel avatar", .es: "Elegir nuevo avatar", .ja: "新しいアバターを選択"],
        "Редактировать профиль": [.en: "Edit Profile", .uk: "Редагувати профіль", .de: "Profil bearbeiten", .fr: "Modifier le profil", .es: "Editar perfil", .ja: "プロフィールを編集"],
        "Никнейм (username)": [.en: "Username", .uk: "Нікнейм (username)", .de: "Benutzername", .fr: "Nom d'utilisateur", .es: "Usuario", .ja: "ユーザー名"],
        "Имя (full name)": [.en: "Full Name", .uk: "Ім'я (full name)", .de: "Vollständiger Name", .fr: "Nom complet", .es: "Nombre completo", .ja: "氏名"],
        "Город": [.en: "City", .uk: "Місто", .de: "Stadt", .fr: "Ville", .es: "Ciudad", .ja: "都市"],
        "О себе": [.en: "Bio", .uk: "Про себе", .de: "Über mich", .fr: "Bio", .es: "Biografía", .ja: "自己紹介"],
        "Аудиофайл": [.en: "Audio File", .uk: "Аудіофайл", .de: "Audiodatei", .fr: "Fichier audio", .es: "Archivo de audio", .ja: "オーディオファイル"],
        "Файл не выбран": [.en: "No file selected", .uk: "Файл не вибрано", .de: "Keine Datei ausgewählt", .fr: "Aucun fichier sélectionné", .es: "Ningún archivo", .ja: "ファイル未選択"],
        "Выбрать аудио...": [.en: "Choose Audio...", .uk: "Вибрати аудіо...", .de: "Audio wählen...", .fr: "Choisir l'audio...", .es: "Elegir audio...", .ja: "オーディオを選択..."],
        "Информация о треке": [.en: "Track Info", .uk: "Інформація про трек", .de: "Titelinfos", .fr: "Infos du titre", .es: "Info de la pista", .ja: "トラック情報"],
        "Название трека": [.en: "Track Title", .uk: "Назва треку", .de: "Titelname", .fr: "Nom du titre", .es: "Título de la pista", .ja: "曲名"],
        "Жанр (например, Electronic)": [.en: "Genre (e.g. Electronic)", .uk: "Жанр (напр. Electronic)", .de: "Genre (z.B. Electronic)", .fr: "Genre (ex. Electronic)", .es: "Género (ej. Electronic)", .ja: "ジャンル (例: Electronic)"],
        "Публичный доступ": [.en: "Public", .uk: "Публічний доступ", .de: "Öffentlich", .fr: "Public", .es: "Público", .ja: "公開"],
        "Обложка (необязательно)": [.en: "Artwork (optional)", .uk: "Обкладинка (необов'язково)", .de: "Cover (optional)", .fr: "Pochette (optionnel)", .es: "Portada (opcional)", .ja: "アートワーク (任意)"],
        "Выбрать обложку...": [.en: "Choose Artwork...", .uk: "Вибрати обкладинку...", .de: "Cover wählen...", .fr: "Choisir une pochette...", .es: "Elegir portada...", .ja: "画像を選択..."],
        "Описание": [.en: "Description", .uk: "Опис", .de: "Beschreibung", .fr: "Description", .es: "Descripción", .ja: "説明"],
        "Опубликовать": [.en: "Publish", .uk: "Опублікувати", .de: "Veröffentlichen", .fr: "Publier", .es: "Publicar", .ja: "公開する"],
        "Открыть загрузку на soundcloud.com": [.en: "Open upload on soundcloud.com", .uk: "Відкрити завантаження на soundcloud.com", .de: "Upload auf soundcloud.com öffnen", .fr: "Ouvrir sur soundcloud.com", .es: "Abrir en soundcloud.com", .ja: "soundcloud.comで開く"],
        "Действия с треком": [.en: "Track Actions", .uk: "Дії з треком", .de: "Titelaktionen", .fr: "Actions", .es: "Acciones", .ja: "トラック操作"],
        "Автоопределение...": [.en: "Auto-detecting...", .uk: "Автовизначення...", .de: "Automatisch...", .fr: "Détection...", .es: "Detectando...", .ja: "自動検出中..."],
        "Будет получен при первом запросе": [.en: "Fetched on first request", .uk: "Буде отримано при першому запиті", .de: "Wird bei erster Anfrage geladen", .fr: "Récupéré à la 1re requête", .es: "Se obtendrá al primer uso", .ja: "初回リクエスト時に取得"],
        "Трек репостнут": [.en: "Reposted", .uk: "Трек репостнуто", .de: "Repostet", .fr: "Reposté", .es: "Reposteado", .ja: "リポストしました"],
        "Репост убран": [.en: "Repost removed", .uk: "Репост прибрано", .de: "Repost entfernt", .fr: "Repost retiré", .es: "Repost quitado", .ja: "リポストを取り消しました"]
    ]
}

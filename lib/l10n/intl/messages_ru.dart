// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ru locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'ru';

  static String m0(count) => "Выбрано приложений: ${count}";

  static String m1(count) =>
      "Режим белого списка: только выбранные приложения идут через VPN. Режим чёрного списка: выбранные приложения не идут через VPN. В новом режиме сейчас выбрано приложений: ${count}; после переключения он вступит в силу.";

  static String m2(length) =>
      "Журнал сбоев скопирован в буфер обмена (${length} симв.)";

  static String m3(files) => "Файлы сбоев: ${files}";

  static String m4(length) => "Длина журнала: ${length} симв.";

  static String m5(path) => "Расположение: ${path}";

  static String m6(count) =>
      "${Intl.plural(count, one: '${count} день назад', few: '${count} дня назад', many: '${count} дней назад', other: '${count} дня назад')}";

  static String m7(label) =>
      "Вы уверены, что хотите удалить выбранные ${label}?";

  static String m8(label) => "Вы уверены, что хотите удалить текущий ${label}?";

  static String m9(label) => "Детали {}";

  static String m10(label) => "${label} не может быть пустым";

  static String m11(count) => "${count} записей";

  static String m12(label) => "Текущий ${label} уже существует";

  static String m13(name) => "Для ${name} уже установлена последняя версия";

  static String m14(name) => "${name} обновлено";

  static String m15(name) => "Обновление ${name}...";

  static String m16(count) =>
      "${Intl.plural(count, one: '${count} час назад', few: '${count} часа назад', many: '${count} часов назад', other: '${count} часа назад')}";

  static String m17(count) => "${count} часов";

  static String m18(target) => "${target} является недопустимой политикой";

  static String m19(proxyName) => "${proxyName} является недопустимым прокси";

  static String m20(providerName) =>
      "${providerName} является недопустимым провайдером прокси";

  static String m21(subRule) => "${subRule} является недопустимым подправилом";

  static String m22(file, size, time) =>
      "Последняя доставка: ${file} (${size}) · ${time}";

  static String m23(error) => ": ${error}";

  static String m24(kind, time) => "Ошибка: ${kind} (${time})";

  static String m25(appName) =>
      "1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check ${appName} in the right list\n\nAfter completing the setup, return to the app and use it normally. Thank you for your cooperation.";

  static String m26(coverage) => "Покрытие ${coverage}";

  static String m27(used, limit) => "Использовано ${used} / лимит ${limit}";

  static String m28(name, size) =>
      "Передано в системное меню «Поделиться»: ${name} (${size})";

  static String m29(count) =>
      "${Intl.plural(count, one: '${count} минута назад', few: '${count} минуты назад', many: '${count} минут назад', other: '${count} минуты назад')}";

  static String m30(count) =>
      "${Intl.plural(count, one: '${count} месяц назад', few: '${count} месяца назад', many: '${count} месяцев назад', other: '${count} месяца назад')}";

  static String m31(a) => "${a} с назад";

  static String m32(a) => "смешанный порт ${a}";

  static String m33(a) => "${a} мин (база сброшена)";

  static String m34(a) => "Путей: ${a}";

  static String m35(a) => "последний пакет ${a} мин назад";

  static String m36(a) => "Пиров-устройств: ${a}";

  static String m37(a, b, c) =>
      "Устройств-пиров: ${a} · прямо ${b} · релей ${c}";

  static String m38(a) => "Устройств-пиров: ${a} · тип соединения неизвестен";

  static String m39(a) => "Пиров-устройств: ${a}+";

  static String m40(a) => "Проверено ${a} с назад";

  static String m41(a) => "Прошлый таймаут ${a} с";

  static String m42(a, b) => "TCP успешно ${a}/${b}";

  static String m43(a) => "Таймаут ${a} с";

  static String m44(a) => "${a} - VPN не запущен";

  static String m45(a) => "Маршрутов: ${a}";

  static String m46(a) => "Подключено - выходов активно: ${a}";

  static String m47(a) => "Запуск не применился: ${a}";

  static String m48(error) => "Ошибка запуска: ${error}";

  static String m49(a, b) =>
      "нет входящих ${a} с (за это время отправлено ${b} пакетов)";

  static String m50(a, b) => "Приём ${a} · Отправка ${b}";

  static String m51(a, b) =>
      "Автоматическое пересоздание socket… (попытка ${a}/${b})";

  static String m52(a) => "Сеть ${a}… подключена, IP ещё не выдан";

  static String m53(label) => "${label} пока отсутствуют";

  static String m54(label) => "${label} должно быть числом";

  static String m55(label) => "${label} должен быть числом от 1024 до 49151";

  static String m56(count) => "${count} секунд";

  static String m57(count) => "Выбрано ${count} элементов";

  static String m58(name) => "Применено: ${name}";

  static String m59(error) => "Ошибка применения: ${error}";

  static String m60(name) => "Скопировано: ${name}";

  static String m61(name) => "Текущий UI: ${name}";

  static String m62(month, day) => "Мой стиль ${month}-${day}";

  static String m63(error) => "Ошибка удаления: ${error}";

  static String m64(name) => "Удалить ${name}?";

  static String m65(name) => "Удалено: ${name}";

  static String m66(error) => "Ошибка загрузки: ${error}";

  static String m67(error) => "Ошибка импорта (не применено): ${error}";

  static String m68(name) => "Импортировано и применено: ${name}";

  static String m69(error) => "Ошибка чтения: ${error}";

  static String m70(count) => "Пропущено элементов: ${count}";

  static String m71(label) => "${label} должен быть URL";

  static String m72(count) =>
      "${Intl.plural(count, one: '${count} год назад', few: '${count} года назад', many: '${count} лет назад', other: '${count} года назад')}";

  static String m73(id, peers) => "Сеть ${id} · пиров: ${peers}";

  static String m74(node, ip) => "Узел ${node} · IP ${ip}";

  static String m75(count) => "маршрутов: ${count}";

  static String m76(id) => "Настроен ${id}, но сеть отключена (ID сохранён)";

  static String m77(length) =>
      "Неверно: Network ID должен состоять из 16 шестнадцатеричных символов (сейчас ${length}), не сохранено";

  static String m78(id) =>
      "Сохранено ${id}; вступит в силу после перезапуска VPN";

  static String m79(id) => "Настроен ${id} · вступит в силу после запуска VPN";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("О программе"),
    "accessControl": MessageLookupByLibrary.simpleMessage("Контроль доступа"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить только выбранным приложениям доступ к VPN",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "Настройка доступа приложений к прокси",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Выбранные приложения будут исключены из VPN",
    ),
    "accessControlSelectedCount": m0,
    "accessControlSettings": MessageLookupByLibrary.simpleMessage(
      "Настройки контроля доступа",
    ),
    "accessControlSwitchBlacklistTitle": MessageLookupByLibrary.simpleMessage(
      "Переключить на режим чёрного списка?",
    ),
    "accessControlSwitchModeBody": m1,
    "accessControlSwitchWhitelistTitle": MessageLookupByLibrary.simpleMessage(
      "Переключить на режим белого списка?",
    ),
    "account": MessageLookupByLibrary.simpleMessage("Аккаунт"),
    "action": MessageLookupByLibrary.simpleMessage("Действие"),
    "action_mode": MessageLookupByLibrary.simpleMessage("Переключить режим"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("Системный прокси"),
    "action_start": MessageLookupByLibrary.simpleMessage("Старт/Стоп"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("Показать/Скрыть"),
    "add": MessageLookupByLibrary.simpleMessage("Добавить"),
    "addProfile": MessageLookupByLibrary.simpleMessage("Добавить профиль"),
    "addProxies": MessageLookupByLibrary.simpleMessage("Добавить прокси"),
    "addProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Добавить группу прокси",
    ),
    "addProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Добавить провайдеров прокси",
    ),
    "addRule": MessageLookupByLibrary.simpleMessage("Добавить правило"),
    "addSsid": MessageLookupByLibrary.simpleMessage("Добавить SSID"),
    "addedRules": MessageLookupByLibrary.simpleMessage("Добавленные правила"),
    "additionalParameters": MessageLookupByLibrary.simpleMessage(
      "Дополнительные параметры",
    ),
    "address": MessageLookupByLibrary.simpleMessage("Адрес"),
    "addressHelp": MessageLookupByLibrary.simpleMessage("Адрес сервера WebDAV"),
    "addressTip": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите действительный адрес WebDAV",
    ),
    "advancedConfig": MessageLookupByLibrary.simpleMessage(
      "Расширенная конфигурация",
    ),
    "advancedConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Предоставляет разнообразные варианты конфигурации",
    ),
    "agree": MessageLookupByLibrary.simpleMessage("Согласен"),
    "allowBypass": MessageLookupByLibrary.simpleMessage(
      "Разрешить приложениям обходить VPN",
    ),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "Некоторые приложения могут обходить VPN при включении",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("Разрешить LAN"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить доступ к прокси через локальную сеть",
    ),
    "app": MessageLookupByLibrary.simpleMessage("Приложение"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage(
      "Контроль доступа приложений",
    ),
    "appBehavior": MessageLookupByLibrary.simpleMessage("Поведение приложения"),
    "appBehaviorConnection": MessageLookupByLibrary.simpleMessage(
      "Соединения и статистика",
    ),
    "appBehaviorDesc": MessageLookupByLibrary.simpleMessage(
      "Запуск, интерфейс, статистика соединений и обновления",
    ),
    "appBehaviorDesktop": MessageLookupByLibrary.simpleMessage("Только для ПК"),
    "appBehaviorInterface": MessageLookupByLibrary.simpleMessage("Интерфейс"),
    "appBehaviorLogs": MessageLookupByLibrary.simpleMessage(
      "Журналы и диагностика",
    ),
    "appBehaviorMaintenance": MessageLookupByLibrary.simpleMessage(
      "Обслуживание и обновления",
    ),
    "appBehaviorStartExit": MessageLookupByLibrary.simpleMessage(
      "Запуск и выход",
    ),
    "appendSystemDns": MessageLookupByLibrary.simpleMessage(
      "Добавить системный DNS",
    ),
    "appendSystemDnsTip": MessageLookupByLibrary.simpleMessage(
      "Принудительно добавить системный DNS к конфигурации",
    ),
    "application": MessageLookupByLibrary.simpleMessage("Приложение"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage(
      "Изменение настроек, связанных с приложением",
    ),
    "archiveLogs": MessageLookupByLibrary.simpleMessage(
      "Загрузить дневной архив",
    ),
    "archiveNoDays": MessageLookupByLibrary.simpleMessage(
      "Нет сегментов для архива",
    ),
    "archiveSelectDay": MessageLookupByLibrary.simpleMessage(
      "Выберите день для архива",
    ),
    "authorized": MessageLookupByLibrary.simpleMessage("Разрешено"),
    "auto": MessageLookupByLibrary.simpleMessage("Авто"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage(
      "Автопроверка обновлений",
    ),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически проверять обновления при запуске приложения",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage(
      "Автоматическое закрытие соединений",
    ),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически закрывать соединения после смены узла",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("Автозапуск"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Следовать автозапуску системы",
    ),
    "autoRun": MessageLookupByLibrary.simpleMessage("Автозапуск"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматический запуск при открытии приложения",
    ),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage(
      "Автоматическая настройка системного DNS",
    ),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("Автообновление"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Интервал автообновления (минуты)",
    ),
    "autoUpload": MessageLookupByLibrary.simpleMessage("Автозагрузка"),
    "backup": MessageLookupByLibrary.simpleMessage("Резервное копирование"),
    "backupAndRestore": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование и восстановление",
    ),
    "backupAndRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "Синхронизация данных через WebDAV или файлы",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование успешно",
    ),
    "basicConfig": MessageLookupByLibrary.simpleMessage("Базовая конфигурация"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Глобальное изменение базовых настроек",
    ),
    "basicInfo": MessageLookupByLibrary.simpleMessage("Основная информация"),
    "basicStrategy": MessageLookupByLibrary.simpleMessage("Базовая стратегия"),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "To ensure background operation, please disable battery optimization for this app. Tap to go to settings.",
    ),
    "batteryOptimizationStatusTip": MessageLookupByLibrary.simpleMessage(
      "Из-за особенностей системы этот статус не всегда может быть точным.",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("Привязать"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage(
      "Режим черного списка",
    ),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("Обход домена"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Действует только при включенном системном прокси",
    ),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "Кэш поврежден. Хотите очистить его?",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("Отмена"),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage(
      "Отменить выбор всего",
    ),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("Проверить обновления"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage(
      "Текущее приложение уже является последней версией",
    ),
    "clearData": MessageLookupByLibrary.simpleMessage("Очистить данные"),
    "clearLogs": MessageLookupByLibrary.simpleMessage("Очистить журнал"),
    "clearSelection": MessageLookupByLibrary.simpleMessage("Очистить"),
    "clipboardExport": MessageLookupByLibrary.simpleMessage(
      "Экспорт в буфер обмена",
    ),
    "clipboardImport": MessageLookupByLibrary.simpleMessage(
      "Импорт из буфера обмена",
    ),
    "color": MessageLookupByLibrary.simpleMessage("Цвет"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("Цветовые схемы"),
    "columns": MessageLookupByLibrary.simpleMessage("Столбцы"),
    "compatible": MessageLookupByLibrary.simpleMessage("Режим совместимости"),
    "configDataDetected": MessageLookupByLibrary.simpleMessage(
      "Данные обнаружены в конфигурации",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("Подтвердить"),
    "confirmClearAllData": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите очистить все данные?",
    ),
    "confirmDeleteProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите удалить текущую группу прокси?",
    ),
    "confirmExitWindow": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите выйти из текущего окна?",
    ),
    "confirmForceCrashCore": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите принудительно аварийно завершить работу ядра?",
    ),
    "confirmOverwriteTip": MessageLookupByLibrary.simpleMessage(
      "Существующие данные будут перезаписаны после подтверждения",
    ),
    "connected": MessageLookupByLibrary.simpleMessage("Подключено"),
    "connecting": MessageLookupByLibrary.simpleMessage("Подключение..."),
    "connection": MessageLookupByLibrary.simpleMessage("Соединение"),
    "connections": MessageLookupByLibrary.simpleMessage("Соединения"),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Просмотр текущих данных о соединениях",
    ),
    "connectivity": MessageLookupByLibrary.simpleMessage("Связь："),
    "content": MessageLookupByLibrary.simpleMessage("Содержание"),
    "contentNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Содержимое не может быть пустым",
    ),
    "contentScheme": MessageLookupByLibrary.simpleMessage("Контентная тема"),
    "controlGlobalAddedRules": MessageLookupByLibrary.simpleMessage(
      "Управление глобальными добавленными правилами",
    ),
    "copied": MessageLookupByLibrary.simpleMessage("Скопировано"),
    "copy": MessageLookupByLibrary.simpleMessage("Копировать"),
    "copyAll": MessageLookupByLibrary.simpleMessage("Копировать всё"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage(
      "Копирование переменных окружения",
    ),
    "copyLink": MessageLookupByLibrary.simpleMessage("Копировать ссылку"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("Копирование успешно"),
    "core": MessageLookupByLibrary.simpleMessage("Ядро"),
    "coreStatus": MessageLookupByLibrary.simpleMessage("Основной статус"),
    "country": MessageLookupByLibrary.simpleMessage("Страна"),
    "crashDetected": MessageLookupByLibrary.simpleMessage("Обнаружен сбой"),
    "crashDetectedTip": MessageLookupByLibrary.simpleMessage(
      "Во время предыдущего запуска произошёл сбой приложения. Чтобы предотвратить повторный сбой, текущий профиль был сброшен, а автоматическая настройка конфигурации пропущена.",
    ),
    "crashDiagnostics": MessageLookupByLibrary.simpleMessage(
      "Диагностика сбоев",
    ),
    "crashDiagnosticsDesc": MessageLookupByLibrary.simpleMessage(
      "Переключатель отчётов о сбоях и экспорт журнала сбоев",
    ),
    "crashLog": MessageLookupByLibrary.simpleMessage("Журнал сбоев"),
    "crashLogCopied": m2,
    "crashLogFiles": m3,
    "crashLogLength": m4,
    "crashLogLocation": m5,
    "crashTest": MessageLookupByLibrary.simpleMessage("Тест на сбои"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("Анализ сбоев"),
    "crashlyticsTip": MessageLookupByLibrary.simpleMessage(
      "При включении автоматически загружает журналы сбоев без конфиденциальной информации, когда приложение выходит из строя",
    ),
    "create": MessageLookupByLibrary.simpleMessage("Создать"),
    "createProfile": MessageLookupByLibrary.simpleMessage("Create Profile"),
    "creationTime": MessageLookupByLibrary.simpleMessage("Время создания"),
    "custom": MessageLookupByLibrary.simpleMessage("Пользовательский"),
    "cut": MessageLookupByLibrary.simpleMessage("Вырезать"),
    "dark": MessageLookupByLibrary.simpleMessage("Темный"),
    "dashboard": MessageLookupByLibrary.simpleMessage("Панель управления"),
    "dataChangedSave": MessageLookupByLibrary.simpleMessage(
      "Обнаружены изменения данных, хотите сохранить?",
    ),
    "dataCollectionContent": MessageLookupByLibrary.simpleMessage(
      "Это приложение использует Firebase Crashlytics для сбора информации о сбоях nhằm улучшения стабильности приложения.\nСобираемые данные включают информацию об устройстве и подробности о сбоях, но не содержат персональных конфиденциальных данных.\nВы можете отключить эту функцию в настройках.",
    ),
    "dataCollectionTip": MessageLookupByLibrary.simpleMessage(
      "Уведомление о сборе данных",
    ),
    "dayArchiveUpload": MessageLookupByLibrary.simpleMessage(
      "Загрузка дневного архива",
    ),
    "daysAgo": m6,
    "defaultNameserver": MessageLookupByLibrary.simpleMessage(
      "Сервер имен по умолчанию",
    ),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Для разрешения DNS-сервера",
    ),
    "defaultText": MessageLookupByLibrary.simpleMessage("По умолчанию"),
    "delay": MessageLookupByLibrary.simpleMessage("Задержка"),
    "delayTest": MessageLookupByLibrary.simpleMessage("Тест задержки"),
    "delete": MessageLookupByLibrary.simpleMessage("Удалить"),
    "deleteAllLogs": MessageLookupByLibrary.simpleMessage(
      "Удалить все локальные журналы",
    ),
    "deleteAllLogsConfirm": MessageLookupByLibrary.simpleMessage(
      "Удаляет старые журналы, 12-часовые сегменты и архивы. Отменить нельзя. Новые журналы будут записываться.",
    ),
    "deleteMultipTip": m7,
    "deleteTip": m8,
    "desc": MessageLookupByLibrary.simpleMessage(
      "Многоплатформенный прокси-клиент на основе ClashMeta, простой и удобный в использовании, с открытым исходным кодом и без рекламы.",
    ),
    "destination": MessageLookupByLibrary.simpleMessage("Назначение"),
    "destinationGeoIP": MessageLookupByLibrary.simpleMessage(
      "Геолокация назначения",
    ),
    "destinationIPASN": MessageLookupByLibrary.simpleMessage("ASN назначения"),
    "details": m9,
    "detectionTip": MessageLookupByLibrary.simpleMessage(
      "Опирается на сторонний API, только для справки",
    ),
    "developerMode": MessageLookupByLibrary.simpleMessage("Режим разработчика"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "Режим разработчика активирован.",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("Прямой"),
    "disableUDP": MessageLookupByLibrary.simpleMessage("Отключить UDP"),
    "discard": MessageLookupByLibrary.simpleMessage("Не сохранять"),
    "disclaimer": MessageLookupByLibrary.simpleMessage(
      "Отказ от ответственности",
    ),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "Это программное обеспечение используется только в некоммерческих целях, таких как учебные обмены и научные исследования. Запрещено использовать это программное обеспечение в коммерческих целях. Любая коммерческая деятельность, если таковая имеется, не имеет отношения к этому программному обеспечению.",
    ),
    "disconnected": MessageLookupByLibrary.simpleMessage("Отключено"),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage(
      "Обнаружена новая версия",
    ),
    "dnsDesc": MessageLookupByLibrary.simpleMessage(
      "Обновление настроек, связанных с DNS",
    ),
    "dnsEntryDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешение доменов, серверы и правила разделения",
    ),
    "dnsGuard": MessageLookupByLibrary.simpleMessage("Защита DNS"),
    "dnsGuardDesc": MessageLookupByLibrary.simpleMessage(
      "Только известные зарубежные домены разрешаются за рубежом, остальные — внутри страны (вкл. переопределяет DNS профиля) (выключите, чтобы уважать профиль как есть)",
    ),
    "dnsHijacking": MessageLookupByLibrary.simpleMessage("DNS-перехват"),
    "dnsMode": MessageLookupByLibrary.simpleMessage("Режим DNS"),
    "dnsSectionBasics": MessageLookupByLibrary.simpleMessage(
      "Базовое поведение",
    ),
    "dnsSectionHosts": MessageLookupByLibrary.simpleMessage(
      "Hosts и системный DNS",
    ),
    "dnsSectionMode": MessageLookupByLibrary.simpleMessage("Режим"),
    "dnsSectionServers": MessageLookupByLibrary.simpleMessage("Серверы"),
    "dnsSectionSwitch": MessageLookupByLibrary.simpleMessage(
      "Переключатели и политика",
    ),
    "dnsTitle": MessageLookupByLibrary.simpleMessage("DNS"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage(
      "Вы хотите пропустить",
    ),
    "domain": MessageLookupByLibrary.simpleMessage("Домен"),
    "download": MessageLookupByLibrary.simpleMessage("Скачивание"),
    "edit": MessageLookupByLibrary.simpleMessage("Редактировать"),
    "editGlobalRules": MessageLookupByLibrary.simpleMessage(
      "Редактировать глобальные правила",
    ),
    "editProxy": MessageLookupByLibrary.simpleMessage("Редактировать прокси"),
    "editProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Редактировать группу прокси",
    ),
    "editRule": MessageLookupByLibrary.simpleMessage("Редактировать правило"),
    "editSsid": MessageLookupByLibrary.simpleMessage("Изменить SSID"),
    "effectHotReload": MessageLookupByLibrary.simpleMessage(
      "Применяется сразу",
    ),
    "effectNextProfileApply": MessageLookupByLibrary.simpleMessage(
      "Вступит в силу после применения профиля или перезапуска VPN",
    ),
    "effectNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "Вступит в силу при следующем подключении VPN",
    ),
    "effectRestartVpn": MessageLookupByLibrary.simpleMessage(
      "Вступит в силу после перезапуска VPN",
    ),
    "emptyTip": m10,
    "en": MessageLookupByLibrary.simpleMessage("Английский"),
    "entries": MessageLookupByLibrary.simpleMessage(" записей"),
    "entriesCount": m11,
    "exclude": MessageLookupByLibrary.simpleMessage(
      "Скрыть из последних задач",
    ),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "Когда приложение находится в фоновом режиме, оно скрыто из последних задач",
    ),
    "excludeProxyFilter": MessageLookupByLibrary.simpleMessage(
      "Исключить фильтр прокси",
    ),
    "excludeSsids": MessageLookupByLibrary.simpleMessage("Exclude SSIDs"),
    "excludeSsidsDesc": MessageLookupByLibrary.simpleMessage(
      "When connected to an excluded SSID Wi-Fi, the app running state will be automatically switched.",
    ),
    "excludeType": MessageLookupByLibrary.simpleMessage("Тип исключения"),
    "existsTip": m12,
    "exit": MessageLookupByLibrary.simpleMessage("Выход"),
    "expand": MessageLookupByLibrary.simpleMessage("Стандартный"),
    "expectedStatus": MessageLookupByLibrary.simpleMessage("Ожидаемый статус"),
    "exportCrashLog": MessageLookupByLibrary.simpleMessage(
      "Экспорт журнала сбоев",
    ),
    "exportCrashLogDesc": MessageLookupByLibrary.simpleMessage(
      "Просмотр/копирование локальных журналов сбоев для отправки отчёта",
    ),
    "exportFile": MessageLookupByLibrary.simpleMessage("Экспорт файла"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("Экспорт логов"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("Экспорт успешен"),
    "exportText": MessageLookupByLibrary.simpleMessage("Экспорт"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("Экспрессивные"),
    "externalController": MessageLookupByLibrary.simpleMessage(
      "Внешний контроллер",
    ),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "При включении ядро Clash можно контролировать на порту 9090",
    ),
    "externalFetch": MessageLookupByLibrary.simpleMessage("Внешнее получение"),
    "externalLink": MessageLookupByLibrary.simpleMessage("Внешняя ссылка"),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Фильтр Fakeip"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Диапазон Fakeip"),
    "fallback": MessageLookupByLibrary.simpleMessage("Резервный"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage(
      "Обычно используется оффшорный DNS",
    ),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage(
      "Фильтр резервного DNS",
    ),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("Точная передача"),
    "file": MessageLookupByLibrary.simpleMessage("Файл"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("Прямая загрузка профиля"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "Файл был изменен. Хотите сохранить изменения?",
    ),
    "findProcessMode": MessageLookupByLibrary.simpleMessage(
      "Режим поиска процесса",
    ),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "При включении возможны небольшие потери производительности",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("Семейство шрифтов"),
    "forceRestartCoreTip": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите принудительно перезапустить ядро?",
    ),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("Фруктовый микс"),
    "general": MessageLookupByLibrary.simpleMessage("Общие"),
    "geoAutoUpdate": MessageLookupByLibrary.simpleMessage("Автообновление"),
    "geoAutoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Интервал автообновления",
    ),
    "geoAutoUpdateIntervalTip": MessageLookupByLibrary.simpleMessage(
      "Интервал автообновления должен быть больше 0",
    ),
    "geoOptions": MessageLookupByLibrary.simpleMessage("Настройки Geo"),
    "geoResources": MessageLookupByLibrary.simpleMessage("Ресурсы Geo"),
    "geoSkipped": m13,
    "geoUpdated": m14,
    "geoUpdating": m15,
    "geodataLoader": MessageLookupByLibrary.simpleMessage(
      "Режим низкого потребления памяти для геоданных",
    ),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "Включение будет использовать загрузчик геоданных с низким потреблением памяти",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("Код Geoip"),
    "global": MessageLookupByLibrary.simpleMessage("Глобальный"),
    "go": MessageLookupByLibrary.simpleMessage("Перейти"),
    "goDownload": MessageLookupByLibrary.simpleMessage("Перейти к загрузке"),
    "goToConfigureScript": MessageLookupByLibrary.simpleMessage(
      "Перейти к настройке скрипта",
    ),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage(
      "Хотите сохранить изменения в кэше?",
    ),
    "helperCorruptTip": MessageLookupByLibrary.simpleMessage(
      "Служба Helper недоступна, поэтому TUN-режим включить нельзя. Переустановите FlClash.",
    ),
    "hideFromList": MessageLookupByLibrary.simpleMessage("Скрыть из списка"),
    "host": MessageLookupByLibrary.simpleMessage("Хост"),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("Добавить Hosts"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage(
      "Конфликт горячих клавиш",
    ),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage(
      "Управление горячими клавишами",
    ),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "Использование клавиатуры для управления приложением",
    ),
    "hours": MessageLookupByLibrary.simpleMessage("часов"),
    "hoursAgo": m16,
    "hoursCount": m17,
    "icon": MessageLookupByLibrary.simpleMessage("Иконка"),
    "iconRecords": MessageLookupByLibrary.simpleMessage("История иконок"),
    "iconStyle": MessageLookupByLibrary.simpleMessage("Стиль иконки"),
    "iconUrl": MessageLookupByLibrary.simpleMessage("URL иконки"),
    "ignoreBatteryOptimization": MessageLookupByLibrary.simpleMessage(
      "Ignore Battery Optimization",
    ),
    "import": MessageLookupByLibrary.simpleMessage("Импорт"),
    "importFile": MessageLookupByLibrary.simpleMessage("Импорт из файла"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("Импорт из URL"),
    "importUrl": MessageLookupByLibrary.simpleMessage("Импорт по URL"),
    "includeAllProxies": MessageLookupByLibrary.simpleMessage(
      "Включить все прокси",
    ),
    "includeAllProxiesTip": MessageLookupByLibrary.simpleMessage(
      "Импорт всех прокси, не содержащих группы прокси, дополнительные группы прокси можно добавить ниже",
    ),
    "includeAllProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Включить всех провайдеров прокси",
    ),
    "includeAllProxyProvidersTip": MessageLookupByLibrary.simpleMessage(
      "При включении это переопределит импортированных провайдеров прокси",
    ),
    "infiniteTime": MessageLookupByLibrary.simpleMessage(
      "Долгосрочное действие",
    ),
    "init": MessageLookupByLibrary.simpleMessage("Инициализация"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите правильную горячую клавишу",
    ),
    "inputProxyGroupName": MessageLookupByLibrary.simpleMessage(
      "Введите имя группы прокси",
    ),
    "inputRuleContent": MessageLookupByLibrary.simpleMessage(
      "Введите содержимое правила",
    ),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage(
      "Интеллектуальный выбор",
    ),
    "internet": MessageLookupByLibrary.simpleMessage("Интернет"),
    "interval": MessageLookupByLibrary.simpleMessage("Интервал"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("Внутренний IP"),
    "invalidBackupFile": MessageLookupByLibrary.simpleMessage(
      "Неверный файл резервной копии",
    ),
    "invalidPolicy": m18,
    "invalidProxy": m19,
    "invalidProxyProvider": m20,
    "invalidSubRule": m21,
    "ipcidr": MessageLookupByLibrary.simpleMessage("IPCIDR"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage(
      "При включении будет возможно получать IPv6 трафик",
    ),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить входящий IPv6",
    ),
    "ja": MessageLookupByLibrary.simpleMessage("Японский"),
    "justNow": MessageLookupByLibrary.simpleMessage("Только что"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "Интервал поддержания TCP-соединения",
    ),
    "key": MessageLookupByLibrary.simpleMessage("Ключ"),
    "language": MessageLookupByLibrary.simpleMessage("Язык"),
    "lastDelivery": m22,
    "lastDeliveryError": m23,
    "lastDeliveryFailed": m24,
    "layout": MessageLookupByLibrary.simpleMessage("Макет"),
    "light": MessageLookupByLibrary.simpleMessage("Светлый"),
    "list": MessageLookupByLibrary.simpleMessage("Список"),
    "listen": MessageLookupByLibrary.simpleMessage("Слушать"),
    "loadTest": MessageLookupByLibrary.simpleMessage("Тест загрузки"),
    "loading": MessageLookupByLibrary.simpleMessage("Загрузка..."),
    "local": MessageLookupByLibrary.simpleMessage("Локальный"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование локальных данных на локальный диск",
    ),
    "locationPermission": MessageLookupByLibrary.simpleMessage(
      "Location Permission",
    ),
    "locationPermissionDeniedMessage": MessageLookupByLibrary.simpleMessage(
      "Разрешение на геолокацию отклонено, поэтому невозможно получить имя текущей Wi-Fi сети. Включите разрешение на геолокацию вручную в системных настройках.",
    ),
    "locationPermissionDesc": MessageLookupByLibrary.simpleMessage(
      "According to system requirements, obtaining the Wi-Fi name requires you to grant location permission.",
    ),
    "locationPermissionGuide": m25,
    "locationPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "Location Permission Required",
    ),
    "log": MessageLookupByLibrary.simpleMessage("Журнал"),
    "logAutoUpload": MessageLookupByLibrary.simpleMessage(
      "Автозагрузка журналов",
    ),
    "logAutoUploadDesc": MessageLookupByLibrary.simpleMessage(
      "По умолчанию выключено. Если включено и WebDAV привязан, ежедневно загружает архив за прошлый день (повтор через 30 минут при ошибке).",
    ),
    "logCapacity": MessageLookupByLibrary.simpleMessage("Объём журналов"),
    "logCapacityCoverage": m26,
    "logCapacityExceeded": MessageLookupByLibrary.simpleMessage(
      "Лимит превышен: при следующей архивации будет удалён самый старый дневной архив",
    ),
    "logCapacityLimit": MessageLookupByLibrary.simpleMessage(
      "Лимит объёма журналов",
    ),
    "logCapacityLimitDesc": MessageLookupByLibrary.simpleMessage(
      "Объём — единственная причина удаления данных: при превышении лимита удаляются самые старые дневные архивы (сначала самые старые полные дни, а не по фиксированному числу дней). Сохраняется сразу, но текущая открытая сеть использует старый лимит до следующего подключения VPN.",
    ),
    "logCapacityUnavailable": MessageLookupByLibrary.simpleMessage(
      "Статистика недоступна",
    ),
    "logCapacityUsage": m27,
    "logDeleteAllConfirmDetail": MessageLookupByLibrary.simpleMessage(
      "Будет удалено:\n· скользящие журналы (zt-events.log и история .1)\n· 12-часовые сегменты (logs/live)\n· дневные архивы (logs/archive)\n· пакеты экспорта (logs/export)\n\nОтменить нельзя. Курсор экспорта также сбрасывается; новые журналы будут записываться.",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("Уровень логов"),
    "logSectionCapacityUpload": MessageLookupByLibrary.simpleMessage(
      "Объём и загрузка",
    ),
    "logSectionCapture": MessageLookupByLibrary.simpleMessage("Сбор"),
    "logSettings": MessageLookupByLibrary.simpleMessage("Настройки журналов"),
    "logSharedToSystem": m28,
    "logVerbosity": MessageLookupByLibrary.simpleMessage("Подробные журналы"),
    "logVerbosityDesc": MessageLookupByLibrary.simpleMessage(
      "По умолчанию выключено. При включении дополнительно записывает каждую ошибку отправки (endpoint + errno), чтобы понять причину сбоя; занимает больше места. Вступит в силу при следующем подключении VPN.",
    ),
    "logcat": MessageLookupByLibrary.simpleMessage("Logcat"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage(
      "Отключает сбор журналов (раздел журналов остаётся доступным)",
    ),
    "logs": MessageLookupByLibrary.simpleMessage("Логи"),
    "logsCenter": MessageLookupByLibrary.simpleMessage("Центр журналов"),
    "logsCenterDesc": MessageLookupByLibrary.simpleMessage(
      "Просмотр, экспорт и загрузка журналов; сбор, объём и подробность",
    ),
    "logsDesc": MessageLookupByLibrary.simpleMessage("Записи захвата логов"),
    "logsTest": MessageLookupByLibrary.simpleMessage("Тест журналов"),
    "loopback": MessageLookupByLibrary.simpleMessage(
      "Инструмент разблокировки Loopback",
    ),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage(
      "Используется для разблокировки Loopback UWP",
    ),
    "loose": MessageLookupByLibrary.simpleMessage("Свободный"),
    "matchSourceIp": MessageLookupByLibrary.simpleMessage(
      "Сопоставить исходный IP",
    ),
    "maxFailedTimes": MessageLookupByLibrary.simpleMessage(
      "Макс. количество неудач",
    ),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("Информация о памяти"),
    "messageTest": MessageLookupByLibrary.simpleMessage(
      "Тестирование сообщения",
    ),
    "messageTestTip": MessageLookupByLibrary.simpleMessage("Это сообщение."),
    "min": MessageLookupByLibrary.simpleMessage("Мин"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage(
      "Свернуть при выходе",
    ),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "Изменить стандартное событие выхода из системы",
    ),
    "minutesAgo": m29,
    "mixedPort": MessageLookupByLibrary.simpleMessage("Смешанный порт"),
    "mode": MessageLookupByLibrary.simpleMessage("Режим"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("Монохром"),
    "monthsAgo": m30,
    "more": MessageLookupByLibrary.simpleMessage("Еще"),
    "name": MessageLookupByLibrary.simpleMessage("Имя"),
    "nameserver": MessageLookupByLibrary.simpleMessage("Сервер имен"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Для разрешения домена",
    ),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage(
      "Политика сервера имен",
    ),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "Указать соответствующую политику сервера имен",
    ),
    "network": MessageLookupByLibrary.simpleMessage("Сеть"),
    "networkAddProbe": MessageLookupByLibrary.simpleMessage("Добавить цель"),
    "networkAppVersion": MessageLookupByLibrary.simpleMessage(
      "Версия приложения",
    ),
    "networkChangeTakesEffectNextStart": MessageLookupByLibrary.simpleMessage(
      "Изменения вступят в силу при следующем запуске VPN",
    ),
    "networkCheckedAgo": m31,
    "networkConfig": MessageLookupByLibrary.simpleMessage("Настройки сети"),
    "networkConfigDesc": MessageLookupByLibrary.simpleMessage(
      "VPN, маршрутизация, порты, поведение соединений и ресурсы",
    ),
    "networkDesc": MessageLookupByLibrary.simpleMessage(
      "Изменение настроек, связанных с сетью",
    ),
    "networkDetection": MessageLookupByLibrary.simpleMessage(
      "Обнаружение сети",
    ),
    "networkDiagnostics": MessageLookupByLibrary.simpleMessage("Диагностика"),
    "networkDirect": MessageLookupByLibrary.simpleMessage("Напрямую"),
    "networkException": MessageLookupByLibrary.simpleMessage(
      "Ошибка сети, проверьте соединение и попробуйте еще раз",
    ),
    "networkExitTakesEffectLater": MessageLookupByLibrary.simpleMessage(
      "Применится после перезапуска VPN",
    ),
    "networkExits": MessageLookupByLibrary.simpleMessage("Выходы"),
    "networkIntentKept": MessageLookupByLibrary.simpleMessage(
      "Настройка сохранена и применится при запуске VPN",
    ),
    "networkLastError": MessageLookupByLibrary.simpleMessage(
      "Последняя ошибка",
    ),
    "networkLinkDown": MessageLookupByLibrary.simpleMessage("Канал потерян"),
    "networkLiveData": MessageLookupByLibrary.simpleMessage("Реальные данные"),
    "networkManagedRoutes": MessageLookupByLibrary.simpleMessage(
      "Управляемые маршруты",
    ),
    "networkMixedPort": m32,
    "networkNoExitEnabled": MessageLookupByLibrary.simpleMessage(
      "Сначала включите хотя бы один выход, потом VPN",
    ),
    "networkNoPeers": MessageLookupByLibrary.simpleMessage("Нет пиров"),
    "networkNoProbeTargets": MessageLookupByLibrary.simpleMessage(
      "Целей проверки пока нет.",
    ),
    "networkNotChecked": MessageLookupByLibrary.simpleMessage("Не проверено"),
    "networkNotEnabled": MessageLookupByLibrary.simpleMessage("Отключён"),
    "networkObservationGap": MessageLookupByLibrary.simpleMessage(
      "Перерыв в наблюдении",
    ),
    "networkObservationGapValue": m33,
    "networkPeerPaths": m34,
    "networkPeerStale": m35,
    "networkPeers": MessageLookupByLibrary.simpleMessage("Пиры"),
    "networkPeersDevices": m36,
    "networkPeersEmptyDetail": MessageLookupByLibrary.simpleMessage(
      "Нет пиров (пиры ZeroTier создаются по требованию)",
    ),
    "networkPeersSummary": m37,
    "networkPeersSummaryUnknown": m38,
    "networkPeersTruncated": m39,
    "networkProbeAgoSeconds": m40,
    "networkProbeHint": MessageLookupByLibrary.simpleMessage(
      "Добавьте адрес, чтобы видеть доступность с этого устройства.",
    ),
    "networkProbeInvalidPort": MessageLookupByLibrary.simpleMessage(
      "Порт должен быть от 1 до 65535",
    ),
    "networkProbeIpOnly": MessageLookupByLibrary.simpleMessage(
      "Только IP-адреса (без DNS)",
    ),
    "networkProbeLastOutage": m41,
    "networkProbeOk": MessageLookupByLibrary.simpleMessage("OK"),
    "networkProbeRate": m42,
    "networkProbeTimedOutFor": m43,
    "networkProbeTimeout": MessageLookupByLibrary.simpleMessage("Таймаут"),
    "networkProbeZtNotRunning": MessageLookupByLibrary.simpleMessage(
      "Сеть не запущена · не проверялось",
    ),
    "networkProbes": MessageLookupByLibrary.simpleMessage("Проверки"),
    "networkPrototypeAction": MessageLookupByLibrary.simpleMessage(
      "Прототип: ещё не подключено",
    ),
    "networkPrototypeBanner": MessageLookupByLibrary.simpleMessage(
      "Статичный прототип - демонстрационные данные",
    ),
    "networkPrototypeSwitch": MessageLookupByLibrary.simpleMessage(
      "Отладка: смена состояния",
    ),
    "networkProxy": MessageLookupByLibrary.simpleMessage("Прокси"),
    "networkProxyLifecycleNote": MessageLookupByLibrary.simpleMessage(
      "Нужна переработка жизненного цикла ядра",
    ),
    "networkReasonVpnOff": m44,
    "networkRecoveryFailed": MessageLookupByLibrary.simpleMessage(
      "Активная проверка не прошла",
    ),
    "networkRecoveryInconclusive": MessageLookupByLibrary.simpleMessage(
      "Недостаточно доказательств",
    ),
    "networkRecoveryPending": MessageLookupByLibrary.simpleMessage(
      "Проверяем восстановление",
    ),
    "networkRecoveryRecovered": MessageLookupByLibrary.simpleMessage(
      "Входящие данные получены",
    ),
    "networkRecoveryState": MessageLookupByLibrary.simpleMessage(
      "Восстановление канала",
    ),
    "networkRelay": MessageLookupByLibrary.simpleMessage("Ретрансляция"),
    "networkRetest": MessageLookupByLibrary.simpleMessage("Проверить"),
    "networkRouteCount": m45,
    "networkRunning": MessageLookupByLibrary.simpleMessage("Работает"),
    "networkSectionConnection": MessageLookupByLibrary.simpleMessage(
      "Поведение соединений",
    ),
    "networkSectionControl": MessageLookupByLibrary.simpleMessage(
      "Интерфейс управления",
    ),
    "networkSectionData": MessageLookupByLibrary.simpleMessage(
      "Данные и ресурсы",
    ),
    "networkSectionIdentity": MessageLookupByLibrary.simpleMessage(
      "Идентификация и протокол",
    ),
    "networkSectionLocalPorts": MessageLookupByLibrary.simpleMessage(
      "Локальные порты",
    ),
    "networkSectionProxy": MessageLookupByLibrary.simpleMessage(
      "Захват и прокси",
    ),
    "networkSectionRouteStack": MessageLookupByLibrary.simpleMessage(
      "Маршрутизация и стек",
    ),
    "networkSelfHeal": MessageLookupByLibrary.simpleMessage(
      "Самовосстановление",
    ),
    "networkServiceConnected": m46,
    "networkServiceNotEffective": m47,
    "networkServiceNotEffectiveNoReason": MessageLookupByLibrary.simpleMessage(
      "повторите или посмотрите логи",
    ),
    "networkServiceOff": MessageLookupByLibrary.simpleMessage(
      "Не запущен - при включении запускаются сохранённые выходы",
    ),
    "networkSocketGen": MessageLookupByLibrary.simpleMessage(
      "Поколение сокета",
    ),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("Скорость сети"),
    "networkStartFailed": MessageLookupByLibrary.simpleMessage(
      "Ошибка запуска",
    ),
    "networkStartFailedWithError": m48,
    "networkStarting": MessageLookupByLibrary.simpleMessage("Запуск"),
    "networkStopped": MessageLookupByLibrary.simpleMessage("Остановлен"),
    "networkType": MessageLookupByLibrary.simpleMessage("Тип сети"),
    "networkUdpPort": MessageLookupByLibrary.simpleMessage("UDP-порт"),
    "networkUnreachable": MessageLookupByLibrary.simpleMessage(
      "Сеть недоступна или тайм-аут",
    ),
    "networkVirtualNetwork": MessageLookupByLibrary.simpleMessage(
      "Виртуальная сеть",
    ),
    "networkVpnNotRunning": MessageLookupByLibrary.simpleMessage(
      "VPN не запущен",
    ),
    "networkVpnService": MessageLookupByLibrary.simpleMessage("VPN-сервис"),
    "networkWaitingConfig": MessageLookupByLibrary.simpleMessage(
      "Ожидание конфигурации",
    ),
    "networkZtDisabledLine": MessageLookupByLibrary.simpleMessage(
      "Отключено в настройках · частные узлы недоступны",
    ),
    "networkZtHealExhausted": MessageLookupByLibrary.simpleMessage(
      "Попытки самовосстановления исчерпаны — выключите и включите VPN",
    ),
    "networkZtLinkStalled": m49,
    "networkZtRates": m50,
    "networkZtRebuilding": m51,
    "networkZtStarting": MessageLookupByLibrary.simpleMessage(
      "Подключение к сети…",
    ),
    "networkZtWaitingHint": MessageLookupByLibrary.simpleMessage(
      "Если это длится больше минуты, проверьте в ZeroTier Central, авторизован ли этот узел",
    ),
    "networkZtWaitingIp": m52,
    "neutralScheme": MessageLookupByLibrary.simpleMessage("Нейтральные"),
    "noData": MessageLookupByLibrary.simpleMessage("Нет данных"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("Нет горячей клавиши"),
    "noInfo": MessageLookupByLibrary.simpleMessage("Нет информации"),
    "noLongerRemind": MessageLookupByLibrary.simpleMessage(
      "Больше не напоминать",
    ),
    "noNetwork": MessageLookupByLibrary.simpleMessage("Нет сети"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("Приложение без сети"),
    "noRecords": MessageLookupByLibrary.simpleMessage("Нет записей"),
    "noResolve": MessageLookupByLibrary.simpleMessage("Не разрешать IP"),
    "noResolveHostname": MessageLookupByLibrary.simpleMessage(
      "Не разрешать имя хоста",
    ),
    "none": MessageLookupByLibrary.simpleMessage("Нет"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "Текущая группа прокси не может быть выбрана.",
    ),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "Нет профиля, пожалуйста, добавьте профиль",
    ),
    "nullTip": m53,
    "numberTip": m54,
    "onDemand": MessageLookupByLibrary.simpleMessage("On Demand"),
    "onDemandDesc": MessageLookupByLibrary.simpleMessage(
      "Configure the program running state for specific scenarios",
    ),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("Только иконка"),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage(
      "Только статистика прокси",
    ),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "При включении будет учитываться только трафик прокси",
    ),
    "optional": MessageLookupByLibrary.simpleMessage("Необязательно"),
    "options": MessageLookupByLibrary.simpleMessage("Опции"),
    "other": MessageLookupByLibrary.simpleMessage("Другое"),
    "otherContributors": MessageLookupByLibrary.simpleMessage(
      "Другие участники",
    ),
    "outboundMode": MessageLookupByLibrary.simpleMessage(
      "Режим исходящего трафика",
    ),
    "override": MessageLookupByLibrary.simpleMessage("Переопределить"),
    "overrideDns": MessageLookupByLibrary.simpleMessage("Переопределить DNS"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "Включение переопределит настройки DNS в профиле",
    ),
    "overrideMode": MessageLookupByLibrary.simpleMessage(
      "Режим переопределения",
    ),
    "overrideScript": MessageLookupByLibrary.simpleMessage(
      "Скрипт переопределения",
    ),
    "overwriteTypeCustom": MessageLookupByLibrary.simpleMessage(
      "Пользовательский",
    ),
    "overwriteTypeCustomDesc": MessageLookupByLibrary.simpleMessage(
      "Пользовательский режим, полная настройка групп прокси и правил",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("Палитра"),
    "password": MessageLookupByLibrary.simpleMessage("Пароль"),
    "paste": MessageLookupByLibrary.simpleMessage("Вставить"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, привяжите WebDAV",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите название скрипта",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите пароль администратора",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, загрузите действительный QR-код",
    ),
    "port": MessageLookupByLibrary.simpleMessage("Порт"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage(
      "Введите другой порт",
    ),
    "portTip": m55,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage(
      "Приоритетное использование HTTP/3 для DOH",
    ),
    "prerequisites": MessageLookupByLibrary.simpleMessage("Prerequisites"),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, нажмите клавишу.",
    ),
    "preview": MessageLookupByLibrary.simpleMessage("Предпросмотр"),
    "process": MessageLookupByLibrary.simpleMessage("процесс"),
    "profile": MessageLookupByLibrary.simpleMessage("Профиль"),
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Пожалуйста, введите действительный формат интервала времени",
        ),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Пожалуйста, введите интервал времени для автообновления",
        ),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "Профиль был изменен. Хотите отключить автообновление?",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите имя профиля",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите действительный URL профиля",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите URL профиля",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("Профили"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("Сортировка профилей"),
    "project": MessageLookupByLibrary.simpleMessage("Проект"),
    "providers": MessageLookupByLibrary.simpleMessage("Провайдеры"),
    "proxies": MessageLookupByLibrary.simpleMessage("Прокси"),
    "proxiesEmpty": MessageLookupByLibrary.simpleMessage("Список прокси пуст"),
    "proxyChains": MessageLookupByLibrary.simpleMessage("Цепочки прокси"),
    "proxyDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Обнаружена аномалия выбранных прокси",
    ),
    "proxyFilter": MessageLookupByLibrary.simpleMessage("Фильтр прокси"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("Группа прокси"),
    "proxyGroupDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Обнаружена аномалия текущей группы прокси",
    ),
    "proxyGroupEmpty": MessageLookupByLibrary.simpleMessage(
      "Группа прокси пуста",
    ),
    "proxyGroupNameDuplicate": MessageLookupByLibrary.simpleMessage(
      "Имя группы прокси дублируется",
    ),
    "proxyGroupNameEmpty": MessageLookupByLibrary.simpleMessage(
      "Имя группы прокси не может быть пустым",
    ),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage(
      "Прокси-сервер имен",
    ),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Домен для разрешения прокси-узлов",
    ),
    "proxyPort": MessageLookupByLibrary.simpleMessage("Порт прокси"),
    "proxyProviderDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Обнаружена аномалия выбранных провайдеров прокси",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("Провайдеры прокси"),
    "proxyProvidersEmpty": MessageLookupByLibrary.simpleMessage(
      "Провайдеры прокси пусты",
    ),
    "proxyProvidersNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Провайдеры прокси не могут быть пустыми",
    ),
    "proxyType": MessageLookupByLibrary.simpleMessage("Тип прокси"),
    "pruneCache": MessageLookupByLibrary.simpleMessage("Очистить кэш"),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("Чисто черный режим"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QR-код"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage(
      "Сканируйте QR-код для получения профиля",
    ),
    "quickFill": MessageLookupByLibrary.simpleMessage("Быстрое заполнение"),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("Радужные"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redir-порт"),
    "redo": MessageLookupByLibrary.simpleMessage("Повторить"),
    "remote": MessageLookupByLibrary.simpleMessage("Удаленный"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование локальных данных на WebDAV",
    ),
    "remoteDestination": MessageLookupByLibrary.simpleMessage(
      "Удалённое назначение",
    ),
    "remove": MessageLookupByLibrary.simpleMessage("Удалить"),
    "rename": MessageLookupByLibrary.simpleMessage("Переименовать"),
    "request": MessageLookupByLibrary.simpleMessage("Запрос"),
    "requests": MessageLookupByLibrary.simpleMessage("Запросы"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage(
      "Просмотр последних записей запросов",
    ),
    "reset": MessageLookupByLibrary.simpleMessage("Сброс"),
    "resetPageChangesTip": MessageLookupByLibrary.simpleMessage(
      "На текущей странице есть изменения. Вы уверены, что хотите сбросить?",
    ),
    "resetTip": MessageLookupByLibrary.simpleMessage(
      "Убедитесь, что хотите сбросить",
    ),
    "resources": MessageLookupByLibrary.simpleMessage("Ресурсы"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage(
      "Информация, связанная с внешними ресурсами",
    ),
    "respectRules": MessageLookupByLibrary.simpleMessage("Соблюдение правил"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS-соединение следует правилам, необходимо настроить proxy-server-nameserver",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("Перезапустить"),
    "restartCoreTip": MessageLookupByLibrary.simpleMessage(
      "Вы уверены, что хотите перезапустить ядро?",
    ),
    "restore": MessageLookupByLibrary.simpleMessage("Восстановить"),
    "restoreAllData": MessageLookupByLibrary.simpleMessage(
      "Восстановить все данные",
    ),
    "restoreException": MessageLookupByLibrary.simpleMessage(
      "Ошибка восстановления",
    ),
    "restoreFromFileDesc": MessageLookupByLibrary.simpleMessage(
      "Восстановить данные из файла",
    ),
    "restoreFromWebDAVDesc": MessageLookupByLibrary.simpleMessage(
      "Восстановить данные через WebDAV",
    ),
    "restoreOnlyConfig": MessageLookupByLibrary.simpleMessage(
      "Восстановить только файлы конфигурации",
    ),
    "restoreStrategy": MessageLookupByLibrary.simpleMessage(
      "Стратегия восстановления",
    ),
    "restoreStrategy_compatible": MessageLookupByLibrary.simpleMessage(
      "Совместимый",
    ),
    "restoreStrategy_override": MessageLookupByLibrary.simpleMessage(
      "Перезаписать",
    ),
    "restoreSuccess": MessageLookupByLibrary.simpleMessage(
      "Восстановление успешно",
    ),
    "retry": MessageLookupByLibrary.simpleMessage("Повторить"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("Адрес маршрутизации"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage(
      "Настройка адреса прослушивания маршрутизации",
    ),
    "routeMode": MessageLookupByLibrary.simpleMessage("Режим маршрутизации"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "Обход частных адресов маршрутизации",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage(
      "Использовать конфигурацию",
    ),
    "ru": MessageLookupByLibrary.simpleMessage("Русский"),
    "rule": MessageLookupByLibrary.simpleMessage("Правило"),
    "ruleActionAndDesc": MessageLookupByLibrary.simpleMessage(
      "Логическое правило AND",
    ),
    "ruleActionDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить полный домен",
    ),
    "ruleActionDomainKeywordDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить ключевое слово домена",
    ),
    "ruleActionDomainRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставление по маске, поддерживает только * и ?",
    ),
    "ruleActionDomainSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить суффикс домена",
    ),
    "ruleActionDscpDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить метку DSCP (только для tproxy udp inbound)",
    ),
    "ruleActionDstPortDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон портов назначения запроса",
    ),
    "ruleActionGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить код страны IP-адреса",
    ),
    "ruleActionGeositeDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить домены внутри Geosite",
    ),
    "ruleActionInNameDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить входящее имя",
    ),
    "ruleActionInPortDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить входящий порт",
    ),
    "ruleActionInTypeDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить входящий тип",
    ),
    "ruleActionInUserDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить входящее имя пользователя, поддерживает несколько имен через /",
    ),
    "ruleActionIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить ASN IP-адреса",
    ),
    "ruleActionIpCidr6Desc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон IP-адресов (IP-CIDR6 — это просто псевдоним)",
    ),
    "ruleActionIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон IP-адресов",
    ),
    "ruleActionIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон суффиксов IP",
    ),
    "ruleActionMatchDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить все запросы, условия не требуются",
    ),
    "ruleActionNetworkDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить TCP или UDP",
    ),
    "ruleActionNotDesc": MessageLookupByLibrary.simpleMessage(
      "Логическое правило NOT",
    ),
    "ruleActionOrDesc": MessageLookupByLibrary.simpleMessage(
      "Логическое правило OR",
    ),
    "ruleActionProcessNameDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить по имени процесса, на Android соответствует имени пакета",
    ),
    "ruleActionProcessNameRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить по регулярному выражению имени процесса, на Android соответствует имени пакета",
    ),
    "ruleActionProcessPathDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить по полному пути процесса",
    ),
    "ruleActionProcessPathRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить по регулярному выражению пути процесса",
    ),
    "ruleActionRuleSetDesc": MessageLookupByLibrary.simpleMessage(
      "Ссылка на набор правил, требуется настройка rule-providers",
    ),
    "ruleActionSrcGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить код страны исходного IP",
    ),
    "ruleActionSrcIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить ASN исходного IP",
    ),
    "ruleActionSrcIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон исходных IP-адресов",
    ),
    "ruleActionSrcIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон исходных суффиксов IP",
    ),
    "ruleActionSrcPortDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить диапазон портов источника запроса",
    ),
    "ruleActionSubRuleDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить с подправилом, обратите внимание на использование скобок",
    ),
    "ruleActionUidDesc": MessageLookupByLibrary.simpleMessage(
      "Сопоставить Linux USER ID",
    ),
    "ruleEmpty": MessageLookupByLibrary.simpleMessage("Правило пусто"),
    "ruleName": MessageLookupByLibrary.simpleMessage("Название правила"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("Провайдеры правил"),
    "ruleSet": MessageLookupByLibrary.simpleMessage("Набор правил"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("Цель правила"),
    "rulesAndScripts": MessageLookupByLibrary.simpleMessage(
      "Маршрутизация и правила",
    ),
    "rulesAndScriptsDesc": MessageLookupByLibrary.simpleMessage(
      "Дополнительные правила и скрипты",
    ),
    "save": MessageLookupByLibrary.simpleMessage("Сохранить"),
    "saveChanges": MessageLookupByLibrary.simpleMessage("Сохранить изменения?"),
    "savedNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "Сохранено. Вступит в силу при следующем подключении VPN.",
    ),
    "script": MessageLookupByLibrary.simpleMessage("Скрипт"),
    "scriptModeDesc": MessageLookupByLibrary.simpleMessage(
      "Режим скрипта, использование внешних расширяющих скриптов, предоставление возможности переопределения конфигурации одним кликом",
    ),
    "search": MessageLookupByLibrary.simpleMessage("Поиск"),
    "searchNoResults": MessageLookupByLibrary.simpleMessage(
      "Подходящих функций не найдено",
    ),
    "searchToolsHint": MessageLookupByLibrary.simpleMessage(
      "Поиск функций и настроек",
    ),
    "seconds": MessageLookupByLibrary.simpleMessage("Секунд"),
    "secondsCount": m56,
    "selectAll": MessageLookupByLibrary.simpleMessage("Выбрать все"),
    "selectInvert": MessageLookupByLibrary.simpleMessage("Инвертировать"),
    "selectProxies": MessageLookupByLibrary.simpleMessage("Выбрать прокси"),
    "selectProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Выбрать провайдеров прокси",
    ),
    "selectRuleSet": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, выберите набор правил",
    ),
    "selectSplitStrategy": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, выберите стратегию разделения",
    ),
    "selectSubRule": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, выберите подправило",
    ),
    "selected": MessageLookupByLibrary.simpleMessage("Выбрано"),
    "selectedCountTitle": m57,
    "settings": MessageLookupByLibrary.simpleMessage("Настройки"),
    "share": MessageLookupByLibrary.simpleMessage("Поделиться"),
    "shareLogsTitle": MessageLookupByLibrary.simpleMessage(
      "Поделиться журналами",
    ),
    "shareSheetNotStarted": MessageLookupByLibrary.simpleMessage(
      "Панель общего доступа не открылась",
    ),
    "show": MessageLookupByLibrary.simpleMessage("Показать"),
    "shrink": MessageLookupByLibrary.simpleMessage("Сжать"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("Тихий запуск"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Запуск в фоновом режиме",
    ),
    "size": MessageLookupByLibrary.simpleMessage("Размер"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socks-порт"),
    "sort": MessageLookupByLibrary.simpleMessage("Сортировка"),
    "sortAndSource": MessageLookupByLibrary.simpleMessage(
      "Сортировка и источник",
    ),
    "source": MessageLookupByLibrary.simpleMessage("Источник"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("Исходный IP"),
    "specialProxy": MessageLookupByLibrary.simpleMessage("Специальный прокси"),
    "specialRules": MessageLookupByLibrary.simpleMessage("Специальные правила"),
    "speedStatistics": MessageLookupByLibrary.simpleMessage(
      "Статистика скорости",
    ),
    "splitStrategy": MessageLookupByLibrary.simpleMessage(
      "Стратегия разделения",
    ),
    "splitStrategyNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Стратегия разделения не может быть пустой",
    ),
    "ssidsEmpty": MessageLookupByLibrary.simpleMessage("SSIDs is empty"),
    "stackMode": MessageLookupByLibrary.simpleMessage("Режим стека"),
    "standard": MessageLookupByLibrary.simpleMessage("Стандартный"),
    "standardModeDesc": MessageLookupByLibrary.simpleMessage(
      "Стандартный режим, переопределение базовой конфигурации, предоставление возможности простого добавления правил",
    ),
    "start": MessageLookupByLibrary.simpleMessage("Старт"),
    "startVpn": MessageLookupByLibrary.simpleMessage("Запуск VPN..."),
    "startupRestore": MessageLookupByLibrary.simpleMessage(
      "Восстанавливать VPN при запуске",
    ),
    "startupRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "Включать VPN при открытии приложения, если он был включён в прошлый раз. Автозапуск при загрузке управляется системной настройкой «Постоянная VPN».",
    ),
    "status": MessageLookupByLibrary.simpleMessage("Статус"),
    "statusDesc": MessageLookupByLibrary.simpleMessage(
      "Системный DNS будет использоваться при выключении",
    ),
    "statusSaved": MessageLookupByLibrary.simpleMessage("Сохранено"),
    "statusUnsaved": MessageLookupByLibrary.simpleMessage("Не сохранено"),
    "stop": MessageLookupByLibrary.simpleMessage("Стоп"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("Остановка VPN..."),
    "style": MessageLookupByLibrary.simpleMessage("Стиль"),
    "subRule": MessageLookupByLibrary.simpleMessage("Подправило"),
    "subRuleEmpty": MessageLookupByLibrary.simpleMessage("Подправило пусто"),
    "subRuleNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Подправило не может быть пустым",
    ),
    "submit": MessageLookupByLibrary.simpleMessage("Отправить"),
    "suspended": MessageLookupByLibrary.simpleMessage("Приостановлено..."),
    "sync": MessageLookupByLibrary.simpleMessage("Синхронизация"),
    "system": MessageLookupByLibrary.simpleMessage("Система"),
    "systemApp": MessageLookupByLibrary.simpleMessage("Системное приложение"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("Системный прокси"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Прикрепить HTTP-прокси к VpnService",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("Вкладка"),
    "tabAnimation": MessageLookupByLibrary.simpleMessage("Анимация вкладок"),
    "tabAnimationDesc": MessageLookupByLibrary.simpleMessage(
      "Действительно только в мобильном виде",
    ),
    "tapToAuthorize": MessageLookupByLibrary.simpleMessage(
      "Нажмите, чтобы разрешить",
    ),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP параллелизм"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage(
      "Включение позволит использовать параллелизм TCP",
    ),
    "testInterval": MessageLookupByLibrary.simpleMessage(
      "Интервал тестирования",
    ),
    "testUrl": MessageLookupByLibrary.simpleMessage("Тест URL"),
    "testWhenUsed": MessageLookupByLibrary.simpleMessage(
      "Тестировать при использовании",
    ),
    "textScale": MessageLookupByLibrary.simpleMessage("Масштабирование текста"),
    "theme": MessageLookupByLibrary.simpleMessage("Тема"),
    "themeColor": MessageLookupByLibrary.simpleMessage("Цвет темы"),
    "themeDesc": MessageLookupByLibrary.simpleMessage(
      "Установить темный режим, настроить цвет",
    ),
    "themeMode": MessageLookupByLibrary.simpleMessage("Режим темы"),
    "tight": MessageLookupByLibrary.simpleMessage("Плотный"),
    "time": MessageLookupByLibrary.simpleMessage("Время"),
    "timeout": MessageLookupByLibrary.simpleMessage("Таймаут"),
    "tip": MessageLookupByLibrary.simpleMessage("подсказка"),
    "toggle": MessageLookupByLibrary.simpleMessage("Переключить"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("Тональный акцент"),
    "tools": MessageLookupByLibrary.simpleMessage("Инструменты"),
    "toolsGroupAppearance": MessageLookupByLibrary.simpleMessage(
      "Интерфейс и внешний вид",
    ),
    "toolsGroupDataBackup": MessageLookupByLibrary.simpleMessage(
      "Данные и резервные копии",
    ),
    "toolsGroupDiagnostics": MessageLookupByLibrary.simpleMessage(
      "Записи и диагностика",
    ),
    "toolsGroupNetwork": MessageLookupByLibrary.simpleMessage(
      "Сеть и подключение",
    ),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxy-порт"),
    "trafficUsage": MessageLookupByLibrary.simpleMessage(
      "Использование трафика",
    ),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage(
      "действительно только в режиме администратора",
    ),
    "turnOff": MessageLookupByLibrary.simpleMessage("Выключить"),
    "turnOn": MessageLookupByLibrary.simpleMessage("Включить"),
    "uiLayout": MessageLookupByLibrary.simpleMessage("Макет интерфейса"),
    "uiLayoutApplied": m58,
    "uiLayoutApplyFailed": m59,
    "uiLayoutBuiltinDefault": MessageLookupByLibrary.simpleMessage(
      "Встроенный макет по умолчанию",
    ),
    "uiLayoutClipboardEmpty": MessageLookupByLibrary.simpleMessage(
      "Буфер обмена пуст",
    ),
    "uiLayoutCopied": m60,
    "uiLayoutCopyJson": MessageLookupByLibrary.simpleMessage("Копировать JSON"),
    "uiLayoutCurrent": MessageLookupByLibrary.simpleMessage("Текущий"),
    "uiLayoutCurrentName": m61,
    "uiLayoutCustomPreset": MessageLookupByLibrary.simpleMessage(
      "Пользовательский пресет (нажмите любой ниже, чтобы переключить)",
    ),
    "uiLayoutDefaultPresetName": m62,
    "uiLayoutDeleteBody": MessageLookupByLibrary.simpleMessage(
      "Удаляется только файл пресета; остальные настройки не затрагиваются.",
    ),
    "uiLayoutDeleteFailed": m63,
    "uiLayoutDeleteTitle": m64,
    "uiLayoutDeleted": m65,
    "uiLayoutDownload": MessageLookupByLibrary.simpleMessage("Скачать"),
    "uiLayoutDownloadFailed": m66,
    "uiLayoutEntryDesc": MessageLookupByLibrary.simpleMessage(
      "Импортируйте ui.json, чтобы сменить макет без переустановки",
    ),
    "uiLayoutFromClipboard": MessageLookupByLibrary.simpleMessage(
      "Из буфера обмена",
    ),
    "uiLayoutFromClipboardDesc": MessageLookupByLibrary.simpleMessage(
      "Вставьте JSON",
    ),
    "uiLayoutFromFile": MessageLookupByLibrary.simpleMessage("Из файла"),
    "uiLayoutFromFileDesc": MessageLookupByLibrary.simpleMessage(
      "Выберите .json",
    ),
    "uiLayoutFromUrl": MessageLookupByLibrary.simpleMessage("Из URL"),
    "uiLayoutImportFailed": m67,
    "uiLayoutImportNew": MessageLookupByLibrary.simpleMessage(
      "Импортировать как новый пресет",
    ),
    "uiLayoutImportUrlTitle": MessageLookupByLibrary.simpleMessage(
      "Импорт из URL",
    ),
    "uiLayoutImported": m68,
    "uiLayoutLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Последнее чтение не удалось; применён макет по умолчанию",
    ),
    "uiLayoutLoading": MessageLookupByLibrary.simpleMessage("Загрузка…"),
    "uiLayoutOther": MessageLookupByLibrary.simpleMessage("Прочее"),
    "uiLayoutPresetBuiltin": MessageLookupByLibrary.simpleMessage("Встроенный"),
    "uiLayoutPresetImported": MessageLookupByLibrary.simpleMessage(
      "Импортирован",
    ),
    "uiLayoutPresetInUse": MessageLookupByLibrary.simpleMessage("Используется"),
    "uiLayoutPresetList": MessageLookupByLibrary.simpleMessage(
      "Список макетов",
    ),
    "uiLayoutPresetName": MessageLookupByLibrary.simpleMessage(
      "Название пресета",
    ),
    "uiLayoutPresetNameHint": MessageLookupByLibrary.simpleMessage(
      "Например: Минимал",
    ),
    "uiLayoutPresetUndeletable": MessageLookupByLibrary.simpleMessage(
      "Нельзя удалить",
    ),
    "uiLayoutReadFailed": m69,
    "uiLayoutRestoreDefault": MessageLookupByLibrary.simpleMessage(
      "Восстановить по умолчанию",
    ),
    "uiLayoutRestoreDefaultDesc": MessageLookupByLibrary.simpleMessage(
      "Применить стиль по умолчанию",
    ),
    "uiLayoutSaveAndApply": MessageLookupByLibrary.simpleMessage(
      "Сохранить и применить",
    ),
    "uiLayoutSkipped": m70,
    "uiLayoutUrlEmpty": MessageLookupByLibrary.simpleMessage(
      "URL вернул пустое содержимое",
    ),
    "undo": MessageLookupByLibrary.simpleMessage("Отменить"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage(
      "Унифицированная задержка",
    ),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "Убрать дополнительные задержки, такие как рукопожатие",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("Неизвестно"),
    "unknownNetworkError": MessageLookupByLibrary.simpleMessage(
      "Неизвестная сетевая ошибка",
    ),
    "unnamed": MessageLookupByLibrary.simpleMessage("Без имени"),
    "update": MessageLookupByLibrary.simpleMessage("Обновить"),
    "upload": MessageLookupByLibrary.simpleMessage("Загрузка"),
    "uploadFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось загрузить",
    ),
    "uploadLogs": MessageLookupByLibrary.simpleMessage("Загрузить журнал"),
    "uploadSuccess": MessageLookupByLibrary.simpleMessage("Журнал загружен"),
    "uploadingLogs": MessageLookupByLibrary.simpleMessage("Загрузка журнала…"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage(
      "Получить профиль через URL",
    ),
    "urlTip": m71,
    "useHosts": MessageLookupByLibrary.simpleMessage("Использовать hosts"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage(
      "Использовать системные hosts",
    ),
    "userAgent": MessageLookupByLibrary.simpleMessage("User-Agent"),
    "value": MessageLookupByLibrary.simpleMessage("Значение"),
    "versionAndInfo": MessageLookupByLibrary.simpleMessage(
      "Версия и информация",
    ),
    "versionAndInfoDesc": MessageLookupByLibrary.simpleMessage(
      "Версия, проверка обновлений и открытый код",
    ),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("Яркие"),
    "view": MessageLookupByLibrary.simpleMessage("Просмотр"),
    "vpnConfigChangeDetected": MessageLookupByLibrary.simpleMessage(
      "Обнаружено изменение конфигурации VPN",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически направляет весь системный трафик через VpnService",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage(
      "Изменения вступят в силу после перезапуска VPN",
    ),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage(
      "Конфигурация WebDAV",
    ),
    "whitelistMode": MessageLookupByLibrary.simpleMessage(
      "Режим белого списка",
    ),
    "yearsAgo": m72,
    "zeroTier": MessageLookupByLibrary.simpleMessage("ZeroTier"),
    "zeroTierDisabled": MessageLookupByLibrary.simpleMessage("Отключено"),
    "zeroTierEnableLabel": MessageLookupByLibrary.simpleMessage(
      "Сеть включена",
    ),
    "zeroTierEntryDesc": MessageLookupByLibrary.simpleMessage(
      "ZeroTier Network ID / настройки частной сети",
    ),
    "zeroTierGroup": MessageLookupByLibrary.simpleMessage("Сеть ZeroTier"),
    "zeroTierGuideTitle": MessageLookupByLibrary.simpleMessage(
      "Руководство по первой настройке",
    ),
    "zeroTierIntro": MessageLookupByLibrary.simpleMessage(
      "Частная сеть ZeroTier: после настройки Network ID трафик, попадающий в ZeroTier Managed Routes, идёт через ZeroTier, остальной — через mihomo.",
    ),
    "zeroTierLog": MessageLookupByLibrary.simpleMessage("Журнал ZeroTier"),
    "zeroTierLogDesc": MessageLookupByLibrary.simpleMessage(
      "Диагностический файл записывается всегда (около 1–2 МБ/день); переключатель влияет только на этот список.",
    ),
    "zeroTierNetworkIdHint": MessageLookupByLibrary.simpleMessage(
      "16-символьный hex Network ID (пусто = не настроено)",
    ),
    "zeroTierNetworkSummary": m73,
    "zeroTierNodeSummary": m74,
    "zeroTierNotConfigured": MessageLookupByLibrary.simpleMessage(
      "ZeroTier не настроен",
    ),
    "zeroTierOk": MessageLookupByLibrary.simpleMessage("ОК"),
    "zeroTierRoutesCount": m75,
    "zeroTierRunning": MessageLookupByLibrary.simpleMessage("Работает"),
    "zeroTierStarting": MessageLookupByLibrary.simpleMessage("Запуск"),
    "zeroTierStartingDetail": MessageLookupByLibrary.simpleMessage(
      "Движок запускается",
    ),
    "zeroTierStatusDisabled": m76,
    "zeroTierStatusInvalid": m77,
    "zeroTierStatusSaveFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось сохранить (ядро отклонило); проверьте ID",
    ),
    "zeroTierStatusSaved": m78,
    "zeroTierStatusUnconfigured": MessageLookupByLibrary.simpleMessage(
      "Не настроено: используется только mihomo (без частной сети)",
    ),
    "zeroTierStatusWaitingVpn": m79,
    "zeroTierStep1": MessageLookupByLibrary.simpleMessage(
      "1. Сначала импортируйте профиль Clash (URL/файл) на странице «Профили» — после этого на главной появится кнопка запуска VPN.",
    ),
    "zeroTierStep2": MessageLookupByLibrary.simpleMessage(
      "2. Укажите здесь ZeroTier Network ID (получается после создания сети в ZeroTier Central).",
    ),
    "zeroTierStep3": MessageLookupByLibrary.simpleMessage(
      "3. Запустите VPN (при первом запуске система запросит разрешение), затем авторизуйте устройство в ZeroTier Central.",
    ),
    "zeroTierStep4": MessageLookupByLibrary.simpleMessage(
      "4. Изменение Network ID и включение/отключение сети на странице «Сеть» вступают в силу после перезапуска VPN; отключение не стирает ID.",
    ),
    "zeroTierSteps": MessageLookupByLibrary.simpleMessage("Шаги настройки"),
    "zeroTierStopped": MessageLookupByLibrary.simpleMessage("Остановлен"),
    "zeroTierStoppedDetail": MessageLookupByLibrary.simpleMessage(
      "Движок остановлен",
    ),
    "zeroTierStopping": MessageLookupByLibrary.simpleMessage("Остановка"),
    "zeroTierStoppingDetail": MessageLookupByLibrary.simpleMessage(
      "Движок останавливается",
    ),
    "zeroTierUnconfigured": MessageLookupByLibrary.simpleMessage(
      "Не настроено",
    ),
    "zeroTierViewLogs": MessageLookupByLibrary.simpleMessage(
      "Открыть журналы ZeroTier",
    ),
    "zeroTierViewRealtime": MessageLookupByLibrary.simpleMessage(
      "Открыть реальное состояние",
    ),
    "zeroTierWaitingIp": MessageLookupByLibrary.simpleMessage(
      "Движок работает, ожидание IP",
    ),
    "zh_CN": MessageLookupByLibrary.simpleMessage("Упрощенный китайский"),
  };
}

// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ja locale. All the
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
  String get localeName => 'ja';

  static String m0(count) => "${count} 個のアプリを選択中";

  static String m1(count) =>
      "ホワイトリストモード：選択したアプリのみ VPN に通します。ブラックリストモード：選択したアプリを VPN から除外します。切替先のモードでは現在 ${count} 個のアプリが選択されており、切替後はそのまま有効になります。";

  static String m2(length) => "クラッシュログをクリップボードにコピーしました（${length} 文字）";

  static String m3(files) => "クラッシュファイル: ${files}";

  static String m4(length) => "ログ長: ${length} 文字";

  static String m5(path) => "場所: ${path}";

  static String m6(count) => "${count}日前";

  static String m7(label) => "選択された${label}を削除してもよろしいですか？";

  static String m8(label) => "現在の${label}を削除してもよろしいですか？";

  static String m9(label) => "${label}詳細";

  static String m10(label) => "${label}は空欄にできません";

  static String m11(count) => "${count} エントリ";

  static String m12(label) => "現在の${label}は既に存在しています";

  static String m13(name) => "${name} はすでに最新です";

  static String m14(name) => "${name} 更新済み";

  static String m15(name) => "${name}を更新中...";

  static String m16(count) => "${count}時間前";

  static String m17(count) => "${count} 時間";

  static String m18(target) => "${target} は無効なポリシーです";

  static String m19(proxyName) => "${proxyName} は無効なプロキシです";

  static String m20(providerName) => "${providerName} は無効なプロキシプロバイダーです";

  static String m21(subRule) => "${subRule} は無効なSUB_RULEです";

  static String m22(file, size, time) => "前回の配信：${file}（${size}）· ${time}";

  static String m23(error) => "：${error}";

  static String m24(kind, time) => "前回の${kind}に失敗しました（${time}）";

  static String m25(appName) =>
      "1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check ${appName} in the right list\n\nAfter completing the setup, return to the app and use it normally. Thank you for your cooperation.";

  static String m26(coverage) => "期間 ${coverage}";

  static String m27(used, limit) => "使用 ${used} / 上限 ${limit}";

  static String m28(name, size) => "システムの共有に渡しました：${name}（${size}）";

  static String m29(count) => "${count}分前";

  static String m30(count) => "${count}ヶ月前";

  static String m31(a) => "${a} 秒前";

  static String m32(a) => "混合ポート ${a}";

  static String m33(a) => "${a} 分（基準をリセット）";

  static String m34(a) => "${a} 本のパス";

  static String m35(a) => "最終受信 ${a} 分前";

  static String m36(a) => "${a} 台のデバイスピア";

  static String m37(a, b, c) => "${a} 個のデバイスピア · ${b} 直接 · ${c} リレー";

  static String m38(a) => "${a} 個のデバイスピア · 接続方式は不明";

  static String m39(a) => "${a}+ のデバイスピア";

  static String m40(a) => "${a} 秒前に検査";

  static String m41(a) => "前回のタイムアウトは ${a} 秒";

  static String m42(a, b) => "TCP 成功 ${a}/${b}";

  static String m43(a) => "${a} 秒タイムアウト中";

  static String m44(a) => "${a} - VPN 停止中";

  static String m45(a) => "${a} 件のルート";

  static String m46(a) => "接続済み - ${a} 個の出口が有効";

  static String m47(a) => "起動が反映されていません：${a}";

  static String m48(error) => "起動に失敗しました：${error}";

  static String m49(a, b) => "${a} 秒間受信なし（その間に ${b} パケット送信）";

  static String m50(a, b) => "受信 ${a} · 送信 ${b}";

  static String m51(a, b) => "socket を自動再構築中…（${a}/${b} 回目）";

  static String m52(a) => "ネットワーク ${a}… に参加済み、IP は未割当";

  static String m53(label) => "まだ${label}はありません";

  static String m54(label) => "${label}は数字でなければなりません";

  static String m55(label) => "${label} は 1024 から 49151 の間でなければなりません";

  static String m56(count) => "${count} 秒";

  static String m57(count) => "${count} 項目が選択されています";

  static String m58(name) => "${name} を適用しました";

  static String m59(error) => "適用に失敗しました：${error}";

  static String m60(name) => "${name} をコピーしました";

  static String m61(name) => "現在の UI：${name}";

  static String m62(month, day) => "マイスタイル ${month}-${day}";

  static String m63(error) => "削除に失敗しました：${error}";

  static String m64(name) => "${name} を削除しますか？";

  static String m65(name) => "${name} を削除しました";

  static String m66(error) => "ダウンロードに失敗しました：${error}";

  static String m67(error) => "インポートに失敗しました（未適用）：${error}";

  static String m68(name) => "${name} をインポートして適用しました";

  static String m69(error) => "読み込みに失敗しました：${error}";

  static String m70(count) => "${count} 項目をスキップしました";

  static String m71(label) => "${label}はURLである必要があります";

  static String m72(count) => "${count}年前";

  static String m73(id, peers) => "ネットワーク ${id} · ピア ${peers} 台";

  static String m74(node, ip) => "ノード ${node} · IP ${ip}";

  static String m75(count) => "${count} 件のルート";

  static String m76(id) => "${id} を設定済みですが、ネットワークは無効です（ID は保持）";

  static String m77(length) =>
      "無効：Network ID は 16 桁の 16 進数である必要があります（現在 ${length} 桁）。保存されていません";

  static String m78(id) => "${id} を保存しました。VPN 再起動後に有効です";

  static String m79(id) => "${id} を設定済み · VPN 起動後に有効";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("について"),
    "accessControl": MessageLookupByLibrary.simpleMessage("アクセス制御"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "選択したアプリのみVPNを許可",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "アプリケーションのプロキシアクセスを設定",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "選択したアプリをVPNから除外",
    ),
    "accessControlSelectedCount": m0,
    "accessControlSettings": MessageLookupByLibrary.simpleMessage("アクセス制御設定"),
    "accessControlSwitchBlacklistTitle": MessageLookupByLibrary.simpleMessage(
      "ブラックリストモードに切り替えますか？",
    ),
    "accessControlSwitchModeBody": m1,
    "accessControlSwitchWhitelistTitle": MessageLookupByLibrary.simpleMessage(
      "ホワイトリストモードに切り替えますか？",
    ),
    "account": MessageLookupByLibrary.simpleMessage("アカウント"),
    "action": MessageLookupByLibrary.simpleMessage("アクション"),
    "action_mode": MessageLookupByLibrary.simpleMessage("モード切替"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("システムプロキシ"),
    "action_start": MessageLookupByLibrary.simpleMessage("開始/停止"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("表示/非表示"),
    "add": MessageLookupByLibrary.simpleMessage("追加"),
    "addProfile": MessageLookupByLibrary.simpleMessage("プロファイルを追加"),
    "addProxies": MessageLookupByLibrary.simpleMessage("プロキシを追加"),
    "addProxyGroup": MessageLookupByLibrary.simpleMessage("プロキシグループを追加"),
    "addProxyProviders": MessageLookupByLibrary.simpleMessage("プロキシプロバイダーを追加"),
    "addRule": MessageLookupByLibrary.simpleMessage("ルールを追加"),
    "addSsid": MessageLookupByLibrary.simpleMessage("SSIDを追加"),
    "addedRules": MessageLookupByLibrary.simpleMessage("追加ルール"),
    "additionalParameters": MessageLookupByLibrary.simpleMessage("追加パラメータ"),
    "address": MessageLookupByLibrary.simpleMessage("アドレス"),
    "addressHelp": MessageLookupByLibrary.simpleMessage("WebDAVサーバーアドレス"),
    "addressTip": MessageLookupByLibrary.simpleMessage("有効なWebDAVアドレスを入力"),
    "advancedConfig": MessageLookupByLibrary.simpleMessage("高度な設定"),
    "advancedConfigDesc": MessageLookupByLibrary.simpleMessage("多様な設定を提供"),
    "agree": MessageLookupByLibrary.simpleMessage("同意"),
    "allowBypass": MessageLookupByLibrary.simpleMessage("アプリがVPNをバイパスすることを許可"),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "有効化すると一部アプリがVPNをバイパス",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("LANを許可"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage("LAN経由でのプロキシアクセスを許可"),
    "app": MessageLookupByLibrary.simpleMessage("アプリ"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage("アプリアクセス制御"),
    "appBehavior": MessageLookupByLibrary.simpleMessage("アプリの動作"),
    "appBehaviorConnection": MessageLookupByLibrary.simpleMessage("接続と統計"),
    "appBehaviorDesc": MessageLookupByLibrary.simpleMessage(
      "起動と終了、画面操作、接続統計、メンテナンスと更新",
    ),
    "appBehaviorDesktop": MessageLookupByLibrary.simpleMessage("デスクトップ専用"),
    "appBehaviorInterface": MessageLookupByLibrary.simpleMessage("画面操作"),
    "appBehaviorLogs": MessageLookupByLibrary.simpleMessage("ログと診断"),
    "appBehaviorMaintenance": MessageLookupByLibrary.simpleMessage("メンテナンスと更新"),
    "appBehaviorStartExit": MessageLookupByLibrary.simpleMessage("起動と終了"),
    "appendSystemDns": MessageLookupByLibrary.simpleMessage("システムDNSを追加"),
    "appendSystemDnsTip": MessageLookupByLibrary.simpleMessage(
      "設定にシステムDNSを強制的に追加します",
    ),
    "application": MessageLookupByLibrary.simpleMessage("アプリケーション"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage("アプリ関連設定を変更"),
    "archiveLogs": MessageLookupByLibrary.simpleMessage("日次アーカイブをアップロード"),
    "archiveNoDays": MessageLookupByLibrary.simpleMessage(
      "アーカイブ可能なセグメントがありません",
    ),
    "archiveSelectDay": MessageLookupByLibrary.simpleMessage("アーカイブする日を選択"),
    "authorized": MessageLookupByLibrary.simpleMessage("許可済み"),
    "auto": MessageLookupByLibrary.simpleMessage("自動"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage("自動更新チェック"),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "起動時に更新を自動チェック",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage("接続を自動閉じる"),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "ノード変更後に接続を自動閉じる",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("自動起動"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage("システムの自動起動に従う"),
    "autoRun": MessageLookupByLibrary.simpleMessage("自動実行"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage("アプリ起動時に自動実行"),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage("オートセットシステムDNS"),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("自動更新"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage("自動更新間隔（分）"),
    "autoUpload": MessageLookupByLibrary.simpleMessage("自動アップロード"),
    "backup": MessageLookupByLibrary.simpleMessage("バックアップ"),
    "backupAndRestore": MessageLookupByLibrary.simpleMessage("バックアップと復元"),
    "backupAndRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVまたはファイルを介してデータを同期する",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage("バックアップ成功"),
    "basicConfig": MessageLookupByLibrary.simpleMessage("基本設定"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage("基本設定をグローバルに変更"),
    "basicInfo": MessageLookupByLibrary.simpleMessage("基本情報"),
    "basicStrategy": MessageLookupByLibrary.simpleMessage("基本戦略"),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "To ensure background operation, please disable battery optimization for this app. Tap to go to settings.",
    ),
    "batteryOptimizationStatusTip": MessageLookupByLibrary.simpleMessage(
      "システムの影響により、この状態は必ずしも正確とは限りません。",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("バインド"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage("ブラックリストモード"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("バイパスドメイン"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage("システムプロキシ有効時のみ適用"),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "キャッシュが破損しています。クリアしますか？",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("キャンセル"),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage("全選択解除"),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("更新を確認"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage("アプリは最新版です"),
    "clearData": MessageLookupByLibrary.simpleMessage("データを消去"),
    "clearLogs": MessageLookupByLibrary.simpleMessage("ログをクリア"),
    "clearSelection": MessageLookupByLibrary.simpleMessage("クリア"),
    "clipboardExport": MessageLookupByLibrary.simpleMessage("クリップボードにエクスポート"),
    "clipboardImport": MessageLookupByLibrary.simpleMessage("クリップボードからインポート"),
    "color": MessageLookupByLibrary.simpleMessage("カラー"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("カラースキーム"),
    "columns": MessageLookupByLibrary.simpleMessage("列"),
    "compatible": MessageLookupByLibrary.simpleMessage("互換モード"),
    "configDataDetected": MessageLookupByLibrary.simpleMessage(
      "設定内にデータが検出されました",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("確認"),
    "confirmClearAllData": MessageLookupByLibrary.simpleMessage(
      "すべてのデータをクリアしてもよろしいですか？",
    ),
    "confirmDeleteProxyGroup": MessageLookupByLibrary.simpleMessage(
      "現在のプロキシグループを削除してもよろしいですか？",
    ),
    "confirmExitWindow": MessageLookupByLibrary.simpleMessage(
      "現在のウィンドウを閉じてもよろしいですか？",
    ),
    "confirmForceCrashCore": MessageLookupByLibrary.simpleMessage(
      "コアを強制的にクラッシュさせてもよろしいですか？",
    ),
    "confirmOverwriteTip": MessageLookupByLibrary.simpleMessage(
      "確認後、既存のデータは上書きされます",
    ),
    "connected": MessageLookupByLibrary.simpleMessage("接続済み"),
    "connecting": MessageLookupByLibrary.simpleMessage("接続中..."),
    "connection": MessageLookupByLibrary.simpleMessage("接続"),
    "connections": MessageLookupByLibrary.simpleMessage("接続"),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage("現在の接続データを表示"),
    "connectivity": MessageLookupByLibrary.simpleMessage("接続性："),
    "content": MessageLookupByLibrary.simpleMessage("内容"),
    "contentNotEmpty": MessageLookupByLibrary.simpleMessage("内容は空にできません"),
    "contentScheme": MessageLookupByLibrary.simpleMessage("コンテンツテーマ"),
    "controlGlobalAddedRules": MessageLookupByLibrary.simpleMessage(
      "グローバル追加ルールを制御",
    ),
    "copied": MessageLookupByLibrary.simpleMessage("コピーしました"),
    "copy": MessageLookupByLibrary.simpleMessage("コピー"),
    "copyAll": MessageLookupByLibrary.simpleMessage("すべてコピー"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage("環境変数をコピー"),
    "copyLink": MessageLookupByLibrary.simpleMessage("リンクをコピー"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("コピー成功"),
    "core": MessageLookupByLibrary.simpleMessage("コア"),
    "coreStatus": MessageLookupByLibrary.simpleMessage("コアステータス"),
    "country": MessageLookupByLibrary.simpleMessage("国"),
    "crashDetected": MessageLookupByLibrary.simpleMessage("クラッシュを検出しました"),
    "crashDetectedTip": MessageLookupByLibrary.simpleMessage(
      "前回の実行中にアプリがクラッシュしました。クラッシュの繰り返しを防ぐため、現在のプロファイルを解除し、設定の自動セットアップをスキップしました。",
    ),
    "crashDiagnostics": MessageLookupByLibrary.simpleMessage("クラッシュ診断"),
    "crashDiagnosticsDesc": MessageLookupByLibrary.simpleMessage(
      "クラッシュレポートの切替とクラッシュログの書き出し",
    ),
    "crashLog": MessageLookupByLibrary.simpleMessage("クラッシュログ"),
    "crashLogCopied": m2,
    "crashLogFiles": m3,
    "crashLogLength": m4,
    "crashLogLocation": m5,
    "crashTest": MessageLookupByLibrary.simpleMessage("クラッシュテスト"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("クラッシュ分析"),
    "crashlyticsTip": MessageLookupByLibrary.simpleMessage(
      "有効にすると、アプリがクラッシュした際に機密情報を含まないクラッシュログを自動的にアップロードします",
    ),
    "create": MessageLookupByLibrary.simpleMessage("作成"),
    "createProfile": MessageLookupByLibrary.simpleMessage("Create Profile"),
    "creationTime": MessageLookupByLibrary.simpleMessage("作成時間"),
    "custom": MessageLookupByLibrary.simpleMessage("カスタム"),
    "cut": MessageLookupByLibrary.simpleMessage("切り取り"),
    "dark": MessageLookupByLibrary.simpleMessage("ダーク"),
    "dashboard": MessageLookupByLibrary.simpleMessage("ダッシュボード"),
    "dataChangedSave": MessageLookupByLibrary.simpleMessage(
      "データの変更が検出されました。保存しますか？",
    ),
    "dataCollectionContent": MessageLookupByLibrary.simpleMessage(
      "本アプリはFirebase Crashlyticsを使用してクラッシュ情報を収集し、アプリの安定性を向上させます。\n収集されるデータにはデバイス情報とクラッシュ詳細が含まれますが、個人の機密データは含まれません。\n設定でこの機能を無効にすることができます。",
    ),
    "dataCollectionTip": MessageLookupByLibrary.simpleMessage("データ収集説明"),
    "dayArchiveUpload": MessageLookupByLibrary.simpleMessage("日次アーカイブのアップロード"),
    "daysAgo": m6,
    "defaultNameserver": MessageLookupByLibrary.simpleMessage("デフォルトネームサーバー"),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "DNSサーバーの解決用",
    ),
    "defaultText": MessageLookupByLibrary.simpleMessage("デフォルト"),
    "delay": MessageLookupByLibrary.simpleMessage("遅延"),
    "delayTest": MessageLookupByLibrary.simpleMessage("遅延テスト"),
    "delete": MessageLookupByLibrary.simpleMessage("削除"),
    "deleteAllLogs": MessageLookupByLibrary.simpleMessage("ローカルログをすべて削除"),
    "deleteAllLogsConfirm": MessageLookupByLibrary.simpleMessage(
      "旧ログ・12時間セグメント・アーカイブを削除します。元に戻せません。新しいログは引き続き記録されます。",
    ),
    "deleteMultipTip": m7,
    "deleteTip": m8,
    "desc": MessageLookupByLibrary.simpleMessage(
      "ClashMetaベースのマルチプラットフォームプロキシクライアント。シンプルで使いやすく、オープンソースで広告なし。",
    ),
    "destination": MessageLookupByLibrary.simpleMessage("宛先"),
    "destinationGeoIP": MessageLookupByLibrary.simpleMessage("宛先地理情報"),
    "destinationIPASN": MessageLookupByLibrary.simpleMessage("宛先IP ASN"),
    "details": m9,
    "detectionTip": MessageLookupByLibrary.simpleMessage("サードパーティAPIに依存（参考値）"),
    "developerMode": MessageLookupByLibrary.simpleMessage("デベロッパーモード"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "デベロッパーモードが有効になりました。",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("ダイレクト"),
    "disableUDP": MessageLookupByLibrary.simpleMessage("UDPを無効化"),
    "discard": MessageLookupByLibrary.simpleMessage("保存しない"),
    "disclaimer": MessageLookupByLibrary.simpleMessage("免責事項"),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "本ソフトウェアは学習交流や科学研究などの非営利目的でのみ使用されます。商用利用は厳禁です。いかなる商用活動も本ソフトウェアとは無関係です。",
    ),
    "disconnected": MessageLookupByLibrary.simpleMessage("切断済み"),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage("新バージョンを発見"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("DNS関連設定の更新"),
    "dnsEntryDesc": MessageLookupByLibrary.simpleMessage("名前解決・サーバー・振り分けルール"),
    "dnsGuard": MessageLookupByLibrary.simpleMessage("DNSガード"),
    "dnsGuardDesc": MessageLookupByLibrary.simpleMessage(
      "既知の海外ドメインのみ海外で解決し、それ以外は国内で解決します（オンでプロファイルのDNSを上書き）（オフでプロファイルをそのまま尊重）",
    ),
    "dnsHijacking": MessageLookupByLibrary.simpleMessage("DNSハイジャッキング"),
    "dnsMode": MessageLookupByLibrary.simpleMessage("DNSモード"),
    "dnsSectionBasics": MessageLookupByLibrary.simpleMessage("基本動作"),
    "dnsSectionHosts": MessageLookupByLibrary.simpleMessage("ホストとシステム DNS"),
    "dnsSectionMode": MessageLookupByLibrary.simpleMessage("モード"),
    "dnsSectionServers": MessageLookupByLibrary.simpleMessage("サーバー"),
    "dnsSectionSwitch": MessageLookupByLibrary.simpleMessage("スイッチとポリシー"),
    "dnsTitle": MessageLookupByLibrary.simpleMessage("DNS"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage("通過させますか？"),
    "domain": MessageLookupByLibrary.simpleMessage("ドメイン"),
    "download": MessageLookupByLibrary.simpleMessage("ダウンロード"),
    "edit": MessageLookupByLibrary.simpleMessage("編集"),
    "editGlobalRules": MessageLookupByLibrary.simpleMessage("グローバルルールを編集"),
    "editProxy": MessageLookupByLibrary.simpleMessage("プロキシを編集"),
    "editProxyGroup": MessageLookupByLibrary.simpleMessage("プロキシグループを編集"),
    "editRule": MessageLookupByLibrary.simpleMessage("ルールを編集"),
    "editSsid": MessageLookupByLibrary.simpleMessage("SSIDを編集"),
    "effectHotReload": MessageLookupByLibrary.simpleMessage("すぐに有効"),
    "effectNextProfileApply": MessageLookupByLibrary.simpleMessage(
      "次回設定の適用または VPN 再起動後に有効",
    ),
    "effectNextVpnStart": MessageLookupByLibrary.simpleMessage("次回 VPN 接続時に有効"),
    "effectRestartVpn": MessageLookupByLibrary.simpleMessage("VPN 再起動後に有効"),
    "emptyTip": m10,
    "en": MessageLookupByLibrary.simpleMessage("英語"),
    "entries": MessageLookupByLibrary.simpleMessage(" エントリ"),
    "entriesCount": m11,
    "exclude": MessageLookupByLibrary.simpleMessage("最近のタスクから非表示"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "アプリがバックグラウンド時に最近のタスクから非表示",
    ),
    "excludeProxyFilter": MessageLookupByLibrary.simpleMessage("除外プロキシフィルター"),
    "excludeSsids": MessageLookupByLibrary.simpleMessage("Exclude SSIDs"),
    "excludeSsidsDesc": MessageLookupByLibrary.simpleMessage(
      "When connected to an excluded SSID Wi-Fi, the app running state will be automatically switched.",
    ),
    "excludeType": MessageLookupByLibrary.simpleMessage("除外タイプ"),
    "existsTip": m12,
    "exit": MessageLookupByLibrary.simpleMessage("終了"),
    "expand": MessageLookupByLibrary.simpleMessage("標準"),
    "expectedStatus": MessageLookupByLibrary.simpleMessage("期待されるステータス"),
    "exportCrashLog": MessageLookupByLibrary.simpleMessage("クラッシュログを書き出す"),
    "exportCrashLogDesc": MessageLookupByLibrary.simpleMessage(
      "ローカルのクラッシュログを表示・コピーして問題報告に利用",
    ),
    "exportFile": MessageLookupByLibrary.simpleMessage("ファイルをエクスポート"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("ログをエクスポート"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("エクスポート成功"),
    "exportText": MessageLookupByLibrary.simpleMessage("エクスポート"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("エクスプレッシブ"),
    "externalController": MessageLookupByLibrary.simpleMessage("外部コントローラー"),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとClashコアをポート9090で制御可能",
    ),
    "externalFetch": MessageLookupByLibrary.simpleMessage("外部取得"),
    "externalLink": MessageLookupByLibrary.simpleMessage("外部リンク"),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Fakeipフィルター"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Fakeip範囲"),
    "fallback": MessageLookupByLibrary.simpleMessage("フォールバック"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage("通常はオフショアDNSを使用"),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage("フォールバックフィルター"),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("ハイファイデリティー"),
    "file": MessageLookupByLibrary.simpleMessage("ファイル"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("プロファイルを直接アップロード"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "ファイルが変更されました。保存しますか？",
    ),
    "findProcessMode": MessageLookupByLibrary.simpleMessage("プロセス検出"),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとパフォーマンスが若干低下します",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("フォントファミリー"),
    "forceRestartCoreTip": MessageLookupByLibrary.simpleMessage(
      "コアを強制再起動してもよろしいですか？",
    ),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("フルーツサラダ"),
    "general": MessageLookupByLibrary.simpleMessage("一般"),
    "geoAutoUpdate": MessageLookupByLibrary.simpleMessage("自動更新"),
    "geoAutoUpdateInterval": MessageLookupByLibrary.simpleMessage("自動更新間隔"),
    "geoAutoUpdateIntervalTip": MessageLookupByLibrary.simpleMessage(
      "自動更新間隔は0より大きくなければなりません",
    ),
    "geoOptions": MessageLookupByLibrary.simpleMessage("Geoオプション"),
    "geoResources": MessageLookupByLibrary.simpleMessage("Geoリソース"),
    "geoSkipped": m13,
    "geoUpdated": m14,
    "geoUpdating": m15,
    "geodataLoader": MessageLookupByLibrary.simpleMessage("Geo低メモリモード"),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとGeo低メモリローダーを使用",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("GeoIPコード"),
    "global": MessageLookupByLibrary.simpleMessage("グローバル"),
    "go": MessageLookupByLibrary.simpleMessage("移動"),
    "goDownload": MessageLookupByLibrary.simpleMessage("ダウンロードへ"),
    "goToConfigureScript": MessageLookupByLibrary.simpleMessage("スクリプト設定に移動"),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage("変更をキャッシュしますか？"),
    "helperCorruptTip": MessageLookupByLibrary.simpleMessage(
      "Helper サービスが利用できないため、TUN モードを有効にできません。再インストールしてください。",
    ),
    "hideFromList": MessageLookupByLibrary.simpleMessage("リストから隠す"),
    "host": MessageLookupByLibrary.simpleMessage("ホスト"),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("ホストを追加"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage("ホットキー競合"),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage("ホットキー管理"),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "キーボードでアプリを制御",
    ),
    "hours": MessageLookupByLibrary.simpleMessage("時間"),
    "hoursAgo": m16,
    "hoursCount": m17,
    "icon": MessageLookupByLibrary.simpleMessage("アイコン"),
    "iconRecords": MessageLookupByLibrary.simpleMessage("アイコン履歴"),
    "iconStyle": MessageLookupByLibrary.simpleMessage("アイコンスタイル"),
    "iconUrl": MessageLookupByLibrary.simpleMessage("アイコンURL"),
    "ignoreBatteryOptimization": MessageLookupByLibrary.simpleMessage(
      "Ignore Battery Optimization",
    ),
    "import": MessageLookupByLibrary.simpleMessage("インポート"),
    "importFile": MessageLookupByLibrary.simpleMessage("ファイルからインポート"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("URLからインポート"),
    "importUrl": MessageLookupByLibrary.simpleMessage("URLからインポート"),
    "includeAllProxies": MessageLookupByLibrary.simpleMessage("すべてのプロキシを含める"),
    "includeAllProxiesTip": MessageLookupByLibrary.simpleMessage(
      "プロキシグループに含まれないすべてのプロキシをインポートします。下でさらにプロキシグループを追加できます",
    ),
    "includeAllProxyProviders": MessageLookupByLibrary.simpleMessage(
      "すべてのプロキシプロバイダーを含める",
    ),
    "includeAllProxyProvidersTip": MessageLookupByLibrary.simpleMessage(
      "有効にすると、インポートされたプロキシプロバイダーを上書きします",
    ),
    "infiniteTime": MessageLookupByLibrary.simpleMessage("長期有効"),
    "init": MessageLookupByLibrary.simpleMessage("初期化"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage("正しいホットキーを入力"),
    "inputProxyGroupName": MessageLookupByLibrary.simpleMessage("プロキシグループ名を入力"),
    "inputRuleContent": MessageLookupByLibrary.simpleMessage("ルール内容を入力"),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage("インテリジェント選択"),
    "internet": MessageLookupByLibrary.simpleMessage("インターネット"),
    "interval": MessageLookupByLibrary.simpleMessage("インターバル"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("イントラネットIP"),
    "invalidBackupFile": MessageLookupByLibrary.simpleMessage("無効なバックアップファイル"),
    "invalidPolicy": m18,
    "invalidProxy": m19,
    "invalidProxyProvider": m20,
    "invalidSubRule": m21,
    "ipcidr": MessageLookupByLibrary.simpleMessage("IPCIDR"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage("有効化するとIPv6トラフィックを受信可能"),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage("IPv6インバウンドを許可"),
    "ja": MessageLookupByLibrary.simpleMessage("日本語"),
    "justNow": MessageLookupByLibrary.simpleMessage("たった今"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "TCPキープアライブ間隔",
    ),
    "key": MessageLookupByLibrary.simpleMessage("キー"),
    "language": MessageLookupByLibrary.simpleMessage("言語"),
    "lastDelivery": m22,
    "lastDeliveryError": m23,
    "lastDeliveryFailed": m24,
    "layout": MessageLookupByLibrary.simpleMessage("レイアウト"),
    "light": MessageLookupByLibrary.simpleMessage("ライト"),
    "list": MessageLookupByLibrary.simpleMessage("リスト"),
    "listen": MessageLookupByLibrary.simpleMessage("リスン"),
    "loadTest": MessageLookupByLibrary.simpleMessage("読み込みテスト"),
    "loading": MessageLookupByLibrary.simpleMessage("読み込み中..."),
    "local": MessageLookupByLibrary.simpleMessage("ローカル"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage("ローカルにデータをバックアップ"),
    "locationPermission": MessageLookupByLibrary.simpleMessage(
      "Location Permission",
    ),
    "locationPermissionDeniedMessage": MessageLookupByLibrary.simpleMessage(
      "位置情報の権限が拒否されたため、現在の Wi-Fi 名を取得できません。システム設定で位置情報の権限を手動で有効にしてください。",
    ),
    "locationPermissionDesc": MessageLookupByLibrary.simpleMessage(
      "According to system requirements, obtaining the Wi-Fi name requires you to grant location permission.",
    ),
    "locationPermissionGuide": m25,
    "locationPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "Location Permission Required",
    ),
    "log": MessageLookupByLibrary.simpleMessage("ログ"),
    "logAutoUpload": MessageLookupByLibrary.simpleMessage("ログの自動アップロード"),
    "logAutoUploadDesc": MessageLookupByLibrary.simpleMessage(
      "既定ではオフ。有効かつ WebDAV が連携済みの場合は毎日、前日分のアーカイブを自動アップロードします（失敗時は 30 分後に再試行）。",
    ),
    "logCapacity": MessageLookupByLibrary.simpleMessage("ログ容量"),
    "logCapacityCoverage": m26,
    "logCapacityExceeded": MessageLookupByLibrary.simpleMessage(
      "上限超過：次回アーカイブ時に最古の日次アーカイブを削除します",
    ),
    "logCapacityLimit": MessageLookupByLibrary.simpleMessage("ログ容量の上限"),
    "logCapacityLimitDesc": MessageLookupByLibrary.simpleMessage(
      "容量がデータ削除の唯一の理由です：上限を超えると最古の日次アーカイブを削除します（最古の丸一日から削除し、日数で一律削除はしません）。変更はすぐ保存されますが、現在開いているネットワークは次回 VPN 接続まで旧上限のままです。",
    ),
    "logCapacityUnavailable": MessageLookupByLibrary.simpleMessage(
      "統計を取得できません",
    ),
    "logCapacityUsage": m27,
    "logDeleteAllConfirmDetail": MessageLookupByLibrary.simpleMessage(
      "削除対象：\n· ローリングログ（zt-events.log と .1 履歴）\n· 12 時間セグメント（logs/live）\n· 日次アーカイブ（logs/archive）\n· エクスポートパッケージ（logs/export）\n\n元に戻せません。エクスポートカーソルもリセットされます。削除後も新しいログは記録されます。",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("ログレベル"),
    "logSectionCapacityUpload": MessageLookupByLibrary.simpleMessage(
      "容量とアップロード",
    ),
    "logSectionCapture": MessageLookupByLibrary.simpleMessage("取得"),
    "logSettings": MessageLookupByLibrary.simpleMessage("ログ設定"),
    "logSharedToSystem": m28,
    "logVerbosity": MessageLookupByLibrary.simpleMessage("詳細ログ"),
    "logVerbosityDesc": MessageLookupByLibrary.simpleMessage(
      "既定ではオフ。有効にすると送信失敗ごと（エンドポイント + errno）を記録し、「なぜ失敗したか」を確認できます。容量は増えます。次回 VPN 接続時に有効。",
    ),
    "logcat": MessageLookupByLibrary.simpleMessage("ログキャット"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage(
      "ログの取得を停止します（ログ画面への入口は残ります）",
    ),
    "logs": MessageLookupByLibrary.simpleMessage("ログ"),
    "logsCenter": MessageLookupByLibrary.simpleMessage("ログセンター"),
    "logsCenterDesc": MessageLookupByLibrary.simpleMessage(
      "ログの表示・書き出し・アップロード、取得・容量設定",
    ),
    "logsDesc": MessageLookupByLibrary.simpleMessage("ログキャプチャ記録"),
    "logsTest": MessageLookupByLibrary.simpleMessage("ログテスト"),
    "loopback": MessageLookupByLibrary.simpleMessage("ループバック解除ツール"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage("UWPループバック解除用"),
    "loose": MessageLookupByLibrary.simpleMessage("疎"),
    "matchSourceIp": MessageLookupByLibrary.simpleMessage("送信元IPをマッチング"),
    "maxFailedTimes": MessageLookupByLibrary.simpleMessage("最大失敗回数"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("メモリ情報"),
    "messageTest": MessageLookupByLibrary.simpleMessage("メッセージテスト"),
    "messageTestTip": MessageLookupByLibrary.simpleMessage("これはメッセージです。"),
    "min": MessageLookupByLibrary.simpleMessage("最小化"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage("終了時に最小化"),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "システムの終了イベントを変更",
    ),
    "minutesAgo": m29,
    "mixedPort": MessageLookupByLibrary.simpleMessage("混合ポート"),
    "mode": MessageLookupByLibrary.simpleMessage("モード"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("モノクローム"),
    "monthsAgo": m30,
    "more": MessageLookupByLibrary.simpleMessage("詳細"),
    "name": MessageLookupByLibrary.simpleMessage("名前"),
    "nameserver": MessageLookupByLibrary.simpleMessage("ネームサーバー"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage("ドメイン解決用"),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage("ネームサーバーポリシー"),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "対応するネームサーバーポリシーを指定",
    ),
    "network": MessageLookupByLibrary.simpleMessage("ネットワーク"),
    "networkAddProbe": MessageLookupByLibrary.simpleMessage("計測対象を追加"),
    "networkAppVersion": MessageLookupByLibrary.simpleMessage("アプリ版"),
    "networkChangeTakesEffectNextStart": MessageLookupByLibrary.simpleMessage(
      "変更は次回 VPN 起動時に有効になります",
    ),
    "networkCheckedAgo": m31,
    "networkConfig": MessageLookupByLibrary.simpleMessage("ネットワーク設定"),
    "networkConfigDesc": MessageLookupByLibrary.simpleMessage(
      "VPN・ルーティング・ポート・接続動作・リソース",
    ),
    "networkDesc": MessageLookupByLibrary.simpleMessage("ネットワーク関連設定の変更"),
    "networkDetection": MessageLookupByLibrary.simpleMessage("ネットワーク検出"),
    "networkDiagnostics": MessageLookupByLibrary.simpleMessage("診断詳細"),
    "networkDirect": MessageLookupByLibrary.simpleMessage("直結"),
    "networkException": MessageLookupByLibrary.simpleMessage(
      "ネットワーク例外、接続を確認してもう一度お試しください",
    ),
    "networkExitTakesEffectLater": MessageLookupByLibrary.simpleMessage(
      "VPN の再起動後に反映されます",
    ),
    "networkExits": MessageLookupByLibrary.simpleMessage("出口"),
    "networkIntentKept": MessageLookupByLibrary.simpleMessage(
      "設定は保持され、VPN 起動時に適用されます",
    ),
    "networkLastError": MessageLookupByLibrary.simpleMessage("直近のエラー"),
    "networkLinkDown": MessageLookupByLibrary.simpleMessage("接続異常"),
    "networkLiveData": MessageLookupByLibrary.simpleMessage("実際のデータ"),
    "networkManagedRoutes": MessageLookupByLibrary.simpleMessage("管理ルート"),
    "networkMixedPort": m32,
    "networkNoExitEnabled": MessageLookupByLibrary.simpleMessage(
      "VPN をオンにする前に、少なくとも 1 つの出口を有効にしてください",
    ),
    "networkNoPeers": MessageLookupByLibrary.simpleMessage("ピアなし"),
    "networkNoProbeTargets": MessageLookupByLibrary.simpleMessage(
      "計測対象がまだありません。",
    ),
    "networkNotChecked": MessageLookupByLibrary.simpleMessage("未計測"),
    "networkNotEnabled": MessageLookupByLibrary.simpleMessage("無効"),
    "networkObservationGap": MessageLookupByLibrary.simpleMessage("観測中断"),
    "networkObservationGapValue": m33,
    "networkPeerPaths": m34,
    "networkPeerStale": m35,
    "networkPeers": MessageLookupByLibrary.simpleMessage("ピア"),
    "networkPeersDevices": m36,
    "networkPeersEmptyDetail": MessageLookupByLibrary.simpleMessage(
      "ピアなし（ZeroTier のピアは必要時に確立されます）",
    ),
    "networkPeersSummary": m37,
    "networkPeersSummaryUnknown": m38,
    "networkPeersTruncated": m39,
    "networkProbeAgoSeconds": m40,
    "networkProbeHint": MessageLookupByLibrary.simpleMessage(
      "アドレスを追加すると、この端末から到達できるかを表示します。",
    ),
    "networkProbeInvalidPort": MessageLookupByLibrary.simpleMessage(
      "ポートは 1〜65535 の範囲で指定してください",
    ),
    "networkProbeIpOnly": MessageLookupByLibrary.simpleMessage(
      "IP アドレスのみ（DNS 解決なし）",
    ),
    "networkProbeLastOutage": m41,
    "networkProbeOk": MessageLookupByLibrary.simpleMessage("OK"),
    "networkProbeRate": m42,
    "networkProbeTimedOutFor": m43,
    "networkProbeTimeout": MessageLookupByLibrary.simpleMessage("タイムアウト"),
    "networkProbeZtNotRunning": MessageLookupByLibrary.simpleMessage(
      "ネットワーク未稼働 · 未計測",
    ),
    "networkProbes": MessageLookupByLibrary.simpleMessage("計測"),
    "networkPrototypeAction": MessageLookupByLibrary.simpleMessage(
      "静的な原型: 未接続",
    ),
    "networkPrototypeBanner": MessageLookupByLibrary.simpleMessage(
      "静的なプロトタイプ - データはサンプルです",
    ),
    "networkPrototypeSwitch": MessageLookupByLibrary.simpleMessage(
      "デバッグ: 状態切替",
    ),
    "networkProxy": MessageLookupByLibrary.simpleMessage("プロキシ"),
    "networkProxyLifecycleNote": MessageLookupByLibrary.simpleMessage(
      "コアのライフサイクル改造が必要",
    ),
    "networkReasonVpnOff": m44,
    "networkRecoveryFailed": MessageLookupByLibrary.simpleMessage("能動検証は失敗"),
    "networkRecoveryInconclusive": MessageLookupByLibrary.simpleMessage("証拠不足"),
    "networkRecoveryPending": MessageLookupByLibrary.simpleMessage("回復を検証中"),
    "networkRecoveryRecovered": MessageLookupByLibrary.simpleMessage(
      "受信データを確認",
    ),
    "networkRecoveryState": MessageLookupByLibrary.simpleMessage("リンク回復"),
    "networkRelay": MessageLookupByLibrary.simpleMessage("リレー"),
    "networkRetest": MessageLookupByLibrary.simpleMessage("再計測"),
    "networkRouteCount": m45,
    "networkRunning": MessageLookupByLibrary.simpleMessage("稼働中"),
    "networkSectionConnection": MessageLookupByLibrary.simpleMessage("接続動作"),
    "networkSectionControl": MessageLookupByLibrary.simpleMessage("制御インターフェース"),
    "networkSectionData": MessageLookupByLibrary.simpleMessage("データとリソース"),
    "networkSectionIdentity": MessageLookupByLibrary.simpleMessage("識別とプロトコル"),
    "networkSectionLocalPorts": MessageLookupByLibrary.simpleMessage("ローカルポート"),
    "networkSectionProxy": MessageLookupByLibrary.simpleMessage("接続とプロキシ"),
    "networkSectionRouteStack": MessageLookupByLibrary.simpleMessage(
      "ルーティングとスタック",
    ),
    "networkSelfHeal": MessageLookupByLibrary.simpleMessage("自己修復"),
    "networkServiceConnected": m46,
    "networkServiceNotEffective": m47,
    "networkServiceNotEffectiveNoReason": MessageLookupByLibrary.simpleMessage(
      "再試行するかログを確認してください",
    ),
    "networkServiceOff": MessageLookupByLibrary.simpleMessage(
      "停止中 - 有効にすると保存された出口を起動します",
    ),
    "networkSocketGen": MessageLookupByLibrary.simpleMessage("ソケット世代"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("ネットワーク速度"),
    "networkStartFailed": MessageLookupByLibrary.simpleMessage("起動失敗"),
    "networkStartFailedWithError": m48,
    "networkStarting": MessageLookupByLibrary.simpleMessage("起動中"),
    "networkStopped": MessageLookupByLibrary.simpleMessage("停止"),
    "networkType": MessageLookupByLibrary.simpleMessage("ネットワーク種別"),
    "networkUdpPort": MessageLookupByLibrary.simpleMessage("UDP ポート"),
    "networkUnreachable": MessageLookupByLibrary.simpleMessage(
      "ネットワークに接続できないかタイムアウトしました",
    ),
    "networkVirtualNetwork": MessageLookupByLibrary.simpleMessage("仮想ネットワーク"),
    "networkVpnNotRunning": MessageLookupByLibrary.simpleMessage("VPN 停止中"),
    "networkVpnService": MessageLookupByLibrary.simpleMessage("VPN サービス"),
    "networkWaitingConfig": MessageLookupByLibrary.simpleMessage("設定待ち"),
    "networkZtDisabledLine": MessageLookupByLibrary.simpleMessage(
      "設定で無効 · プライベート機器にアクセス不可",
    ),
    "networkZtHealExhausted": MessageLookupByLibrary.simpleMessage(
      "自動修復の上限に達しました。VPN をオフ/オンし直してください",
    ),
    "networkZtLinkStalled": m49,
    "networkZtRates": m50,
    "networkZtRebuilding": m51,
    "networkZtStarting": MessageLookupByLibrary.simpleMessage("ネットワークに接続中…"),
    "networkZtWaitingHint": MessageLookupByLibrary.simpleMessage(
      "1 分以上続く場合は、ZeroTier Central でこのノードが承認済みか確認してください",
    ),
    "networkZtWaitingIp": m52,
    "neutralScheme": MessageLookupByLibrary.simpleMessage("ニュートラル"),
    "noData": MessageLookupByLibrary.simpleMessage("データなし"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("ホットキーなし"),
    "noInfo": MessageLookupByLibrary.simpleMessage("情報なし"),
    "noLongerRemind": MessageLookupByLibrary.simpleMessage("今後表示しない"),
    "noNetwork": MessageLookupByLibrary.simpleMessage("ネットワークなし"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("ネットワークなしアプリ"),
    "noRecords": MessageLookupByLibrary.simpleMessage("履歴なし"),
    "noResolve": MessageLookupByLibrary.simpleMessage("IPを解決しない"),
    "noResolveHostname": MessageLookupByLibrary.simpleMessage("ホスト名を解決しない"),
    "none": MessageLookupByLibrary.simpleMessage("なし"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "現在のプロキシグループは選択できません",
    ),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイルがありません。追加してください",
    ),
    "nullTip": m53,
    "numberTip": m54,
    "onDemand": MessageLookupByLibrary.simpleMessage("On Demand"),
    "onDemandDesc": MessageLookupByLibrary.simpleMessage(
      "Configure the program running state for specific scenarios",
    ),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("アイコンのみ"),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage("プロキシのみ統計"),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとプロキシトラフィックのみ統計",
    ),
    "optional": MessageLookupByLibrary.simpleMessage("オプション"),
    "options": MessageLookupByLibrary.simpleMessage("オプション"),
    "other": MessageLookupByLibrary.simpleMessage("その他"),
    "otherContributors": MessageLookupByLibrary.simpleMessage("その他の貢献者"),
    "outboundMode": MessageLookupByLibrary.simpleMessage("アウトバウンドモード"),
    "override": MessageLookupByLibrary.simpleMessage("上書き"),
    "overrideDns": MessageLookupByLibrary.simpleMessage("DNS上書き"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとプロファイルのDNS設定を上書き",
    ),
    "overrideMode": MessageLookupByLibrary.simpleMessage("上書きモード"),
    "overrideScript": MessageLookupByLibrary.simpleMessage("上書きスクリプト"),
    "overwriteTypeCustom": MessageLookupByLibrary.simpleMessage("カスタム"),
    "overwriteTypeCustomDesc": MessageLookupByLibrary.simpleMessage(
      "カスタムモード、プロキシグループとルールを完全にカスタマイズ可能",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("パレット"),
    "password": MessageLookupByLibrary.simpleMessage("パスワード"),
    "paste": MessageLookupByLibrary.simpleMessage("貼り付け"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "WebDAVをバインドしてください",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "スクリプト名を入力してください",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "管理者パスワードを入力",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "有効なQRコードをアップロードしてください",
    ),
    "port": MessageLookupByLibrary.simpleMessage("ポート"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage("別のポートを入力してください"),
    "portTip": m55,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage("DOHのHTTP/3を優先使用"),
    "prerequisites": MessageLookupByLibrary.simpleMessage("Prerequisites"),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage("キーボードを押してください"),
    "preview": MessageLookupByLibrary.simpleMessage("プレビュー"),
    "process": MessageLookupByLibrary.simpleMessage("プロセス"),
    "profile": MessageLookupByLibrary.simpleMessage("プロファイル"),
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage("有効な間隔形式を入力してください"),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage("自動更新間隔を入力してください"),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "プロファイルが変更されました。自動更新を無効化しますか？",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイル名を入力してください",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "有効なプロファイルURLを入力してください",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイルURLを入力してください",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("プロファイル一覧"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("プロファイルの並び替え"),
    "project": MessageLookupByLibrary.simpleMessage("プロジェクト"),
    "providers": MessageLookupByLibrary.simpleMessage("プロバイダー"),
    "proxies": MessageLookupByLibrary.simpleMessage("プロキシ"),
    "proxiesEmpty": MessageLookupByLibrary.simpleMessage("プロキシが空です"),
    "proxyChains": MessageLookupByLibrary.simpleMessage("プロキシチェーン"),
    "proxyDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "選択されたプロキシに異常があることを検出しました",
    ),
    "proxyFilter": MessageLookupByLibrary.simpleMessage("プロキシフィルター"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("プロキシグループ"),
    "proxyGroupDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "現在のプロキシグループが異常であることを検出しました",
    ),
    "proxyGroupEmpty": MessageLookupByLibrary.simpleMessage("プロキシグループが空です"),
    "proxyGroupNameDuplicate": MessageLookupByLibrary.simpleMessage(
      "プロキシグループ名が重複しています",
    ),
    "proxyGroupNameEmpty": MessageLookupByLibrary.simpleMessage(
      "プロキシグループ名は空にできません",
    ),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage("プロキシネームサーバー"),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "プロキシノード解決用ドメイン",
    ),
    "proxyPort": MessageLookupByLibrary.simpleMessage("プロキシポート"),
    "proxyProviderDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "選択されたプロキシプロバイダーに異常があることを検出しました",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("プロキシプロバイダー"),
    "proxyProvidersEmpty": MessageLookupByLibrary.simpleMessage(
      "プロキシプロバイダーが空です",
    ),
    "proxyProvidersNotEmpty": MessageLookupByLibrary.simpleMessage(
      "プロキシプロバイダーは空にできません",
    ),
    "proxyType": MessageLookupByLibrary.simpleMessage("プロキシタイプ"),
    "pruneCache": MessageLookupByLibrary.simpleMessage("キャッシュの削除"),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("純黒モード"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QRコード"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage("QRコードをスキャンしてプロファイルを取得"),
    "quickFill": MessageLookupByLibrary.simpleMessage("クイック入力"),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("レインボー"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redirポート"),
    "redo": MessageLookupByLibrary.simpleMessage("やり直す"),
    "remote": MessageLookupByLibrary.simpleMessage("リモート"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVにデータをバックアップ",
    ),
    "remoteDestination": MessageLookupByLibrary.simpleMessage("リモート宛先"),
    "remove": MessageLookupByLibrary.simpleMessage("削除"),
    "rename": MessageLookupByLibrary.simpleMessage("リネーム"),
    "request": MessageLookupByLibrary.simpleMessage("リクエスト"),
    "requests": MessageLookupByLibrary.simpleMessage("リクエスト"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage("最近のリクエスト記録を表示"),
    "reset": MessageLookupByLibrary.simpleMessage("リセット"),
    "resetPageChangesTip": MessageLookupByLibrary.simpleMessage(
      "現在のページに変更があります。リセットしてもよろしいですか？",
    ),
    "resetTip": MessageLookupByLibrary.simpleMessage("リセットを確定"),
    "resources": MessageLookupByLibrary.simpleMessage("リソース"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage("外部リソース関連情報"),
    "respectRules": MessageLookupByLibrary.simpleMessage("ルール尊重"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS接続がルールに従う（proxy-server-nameserverの設定が必要）",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("再起動"),
    "restartCoreTip": MessageLookupByLibrary.simpleMessage("コアを再起動してもよろしいですか？"),
    "restore": MessageLookupByLibrary.simpleMessage("復元"),
    "restoreAllData": MessageLookupByLibrary.simpleMessage("すべてのデータを復元する"),
    "restoreException": MessageLookupByLibrary.simpleMessage("復元例外"),
    "restoreFromFileDesc": MessageLookupByLibrary.simpleMessage(
      "ファイルを介してデータを復元する",
    ),
    "restoreFromWebDAVDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVを介してデータを復元する",
    ),
    "restoreOnlyConfig": MessageLookupByLibrary.simpleMessage("設定ファイルのみを復元する"),
    "restoreStrategy": MessageLookupByLibrary.simpleMessage("復元ストラテジー"),
    "restoreStrategy_compatible": MessageLookupByLibrary.simpleMessage("互換"),
    "restoreStrategy_override": MessageLookupByLibrary.simpleMessage("上書き"),
    "restoreSuccess": MessageLookupByLibrary.simpleMessage("復元に成功しました"),
    "retry": MessageLookupByLibrary.simpleMessage("再試行"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("ルートアドレス"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage("ルートアドレスを設定"),
    "routeMode": MessageLookupByLibrary.simpleMessage("ルートモード"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "プライベートルートをバイパス",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage("設定を使用"),
    "ru": MessageLookupByLibrary.simpleMessage("ロシア語"),
    "rule": MessageLookupByLibrary.simpleMessage("ルール"),
    "ruleActionAndDesc": MessageLookupByLibrary.simpleMessage("論理ルール AND"),
    "ruleActionDomainDesc": MessageLookupByLibrary.simpleMessage(
      "完全なドメインをマッチング",
    ),
    "ruleActionDomainKeywordDesc": MessageLookupByLibrary.simpleMessage(
      "ドメインキーワードをマッチング",
    ),
    "ruleActionDomainRegexDesc": MessageLookupByLibrary.simpleMessage(
      "ワイルドカードマッチング（*と?のみサポート）",
    ),
    "ruleActionDomainSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "ドメイン接尾辞をマッチング",
    ),
    "ruleActionDscpDesc": MessageLookupByLibrary.simpleMessage(
      "DSCPマークをマッチング (tproxy udp inboundのみ)",
    ),
    "ruleActionDstPortDesc": MessageLookupByLibrary.simpleMessage(
      "宛先ポート範囲をマッチング",
    ),
    "ruleActionGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "IPの国コードをマッチング",
    ),
    "ruleActionGeositeDesc": MessageLookupByLibrary.simpleMessage(
      "Match domains within Geosite",
    ),
    "ruleActionInNameDesc": MessageLookupByLibrary.simpleMessage(
      "インバウンド名をマッチング",
    ),
    "ruleActionInPortDesc": MessageLookupByLibrary.simpleMessage(
      "インバウンドポートをマッチング",
    ),
    "ruleActionInTypeDesc": MessageLookupByLibrary.simpleMessage(
      "インバウンドタイプをマッチング",
    ),
    "ruleActionInUserDesc": MessageLookupByLibrary.simpleMessage(
      "インバウンドユーザー名をマッチング（/で複数指定可）",
    ),
    "ruleActionIpAsnDesc": MessageLookupByLibrary.simpleMessage("IPのASNをマッチング"),
    "ruleActionIpCidr6Desc": MessageLookupByLibrary.simpleMessage(
      "IPアドレス範囲をマッチング（IP-CIDR6はエイリアスです）",
    ),
    "ruleActionIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "IPアドレス範囲をマッチング",
    ),
    "ruleActionIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "IP接尾辞範囲をマッチング",
    ),
    "ruleActionMatchDesc": MessageLookupByLibrary.simpleMessage(
      "すべてのリクエストにマッチ（条件なし）",
    ),
    "ruleActionNetworkDesc": MessageLookupByLibrary.simpleMessage(
      "TCPまたはUDPをマッチング",
    ),
    "ruleActionNotDesc": MessageLookupByLibrary.simpleMessage("論理ルール NOT"),
    "ruleActionOrDesc": MessageLookupByLibrary.simpleMessage("論理ルール OR"),
    "ruleActionProcessNameDesc": MessageLookupByLibrary.simpleMessage(
      "プロセス名でマッチング（Androidではパッケージ名）",
    ),
    "ruleActionProcessNameRegexDesc": MessageLookupByLibrary.simpleMessage(
      "プロセス名正規表現でマッチング（Androidではパッケージ名）",
    ),
    "ruleActionProcessPathDesc": MessageLookupByLibrary.simpleMessage(
      "フルプロセスパスでマッチング",
    ),
    "ruleActionProcessPathRegexDesc": MessageLookupByLibrary.simpleMessage(
      "プロセスパス正規表現でマッチング",
    ),
    "ruleActionRuleSetDesc": MessageLookupByLibrary.simpleMessage(
      "ルールセットを参照。rule-providersの設定が必要",
    ),
    "ruleActionSrcGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "送信元IPの国コードをマッチング",
    ),
    "ruleActionSrcIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "送信元IPのASNをマッチング",
    ),
    "ruleActionSrcIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "送信元IPアドレス範囲をマッチング",
    ),
    "ruleActionSrcIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "送信元IP接尾辞範囲をマッチング",
    ),
    "ruleActionSrcPortDesc": MessageLookupByLibrary.simpleMessage(
      "送信元ポート範囲をマッチング",
    ),
    "ruleActionSubRuleDesc": MessageLookupByLibrary.simpleMessage(
      "サブルールにマッチング。括弧の使用に注意",
    ),
    "ruleActionUidDesc": MessageLookupByLibrary.simpleMessage(
      "Linux USER IDをマッチング",
    ),
    "ruleEmpty": MessageLookupByLibrary.simpleMessage("ルールが空です"),
    "ruleName": MessageLookupByLibrary.simpleMessage("ルール名"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("ルールプロバイダー"),
    "ruleSet": MessageLookupByLibrary.simpleMessage("ルールセット"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("ルール対象"),
    "rulesAndScripts": MessageLookupByLibrary.simpleMessage("ルーティングとルール"),
    "rulesAndScriptsDesc": MessageLookupByLibrary.simpleMessage("追加ルールとスクリプト"),
    "save": MessageLookupByLibrary.simpleMessage("保存"),
    "saveChanges": MessageLookupByLibrary.simpleMessage("変更を保存しますか？"),
    "savedNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "保存しました：次回 VPN 接続時に有効になります",
    ),
    "script": MessageLookupByLibrary.simpleMessage("スクリプト"),
    "scriptModeDesc": MessageLookupByLibrary.simpleMessage(
      "スクリプトモード、外部拡張スクリプトを使用し、ワンクリックで設定を上書きする機能を提供",
    ),
    "search": MessageLookupByLibrary.simpleMessage("検索"),
    "searchNoResults": MessageLookupByLibrary.simpleMessage("一致する機能がありません"),
    "searchToolsHint": MessageLookupByLibrary.simpleMessage("機能と設定を検索"),
    "seconds": MessageLookupByLibrary.simpleMessage("秒"),
    "secondsCount": m56,
    "selectAll": MessageLookupByLibrary.simpleMessage("すべて選択"),
    "selectInvert": MessageLookupByLibrary.simpleMessage("選択を反転"),
    "selectProxies": MessageLookupByLibrary.simpleMessage("プロキシを選択"),
    "selectProxyProviders": MessageLookupByLibrary.simpleMessage(
      "プロキシプロバイダーを選択",
    ),
    "selectRuleSet": MessageLookupByLibrary.simpleMessage("ルールセットを選択してください"),
    "selectSplitStrategy": MessageLookupByLibrary.simpleMessage(
      "分流戦略を選択してください",
    ),
    "selectSubRule": MessageLookupByLibrary.simpleMessage("サブルールを選択してください"),
    "selected": MessageLookupByLibrary.simpleMessage("選択済み"),
    "selectedCountTitle": m57,
    "settings": MessageLookupByLibrary.simpleMessage("設定"),
    "share": MessageLookupByLibrary.simpleMessage("共有"),
    "shareLogsTitle": MessageLookupByLibrary.simpleMessage("ログを共有"),
    "shareSheetNotStarted": MessageLookupByLibrary.simpleMessage(
      "共有シートを開けませんでした",
    ),
    "show": MessageLookupByLibrary.simpleMessage("表示"),
    "shrink": MessageLookupByLibrary.simpleMessage("縮小"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("バックグラウンド起動"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage("バックグラウンドで起動"),
    "size": MessageLookupByLibrary.simpleMessage("サイズ"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socksポート"),
    "sort": MessageLookupByLibrary.simpleMessage("並び替え"),
    "sortAndSource": MessageLookupByLibrary.simpleMessage("並び替えと表示元"),
    "source": MessageLookupByLibrary.simpleMessage("ソース"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("送信元IP"),
    "specialProxy": MessageLookupByLibrary.simpleMessage("特殊プロキシ"),
    "specialRules": MessageLookupByLibrary.simpleMessage("特殊ルール"),
    "speedStatistics": MessageLookupByLibrary.simpleMessage("速度統計"),
    "splitStrategy": MessageLookupByLibrary.simpleMessage("分流戦略"),
    "splitStrategyNotEmpty": MessageLookupByLibrary.simpleMessage(
      "分流戦略は空にできません",
    ),
    "ssidsEmpty": MessageLookupByLibrary.simpleMessage("SSIDs is empty"),
    "stackMode": MessageLookupByLibrary.simpleMessage("スタックモード"),
    "standard": MessageLookupByLibrary.simpleMessage("標準"),
    "standardModeDesc": MessageLookupByLibrary.simpleMessage(
      "標準モード、基本設定を上書きし、シンプルなルール追加機能を提供",
    ),
    "start": MessageLookupByLibrary.simpleMessage("開始"),
    "startVpn": MessageLookupByLibrary.simpleMessage("VPNを開始中..."),
    "startupRestore": MessageLookupByLibrary.simpleMessage("起動時に前回の状態を復元"),
    "startupRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "前回 VPN がオンの場合、アプリ起動時に自動でオンにします。起動時の自動接続はシステムの「常時接続 VPN」で制御されます。",
    ),
    "status": MessageLookupByLibrary.simpleMessage("ステータス"),
    "statusDesc": MessageLookupByLibrary.simpleMessage("無効時はシステムDNSを使用"),
    "statusSaved": MessageLookupByLibrary.simpleMessage("保存済み"),
    "statusUnsaved": MessageLookupByLibrary.simpleMessage("未保存"),
    "stop": MessageLookupByLibrary.simpleMessage("停止"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("VPNを停止中..."),
    "style": MessageLookupByLibrary.simpleMessage("スタイル"),
    "subRule": MessageLookupByLibrary.simpleMessage("サブルール"),
    "subRuleEmpty": MessageLookupByLibrary.simpleMessage("サブルールが空です"),
    "subRuleNotEmpty": MessageLookupByLibrary.simpleMessage("サブルールは空にできません"),
    "submit": MessageLookupByLibrary.simpleMessage("送信"),
    "suspended": MessageLookupByLibrary.simpleMessage("一時停止中..."),
    "sync": MessageLookupByLibrary.simpleMessage("同期"),
    "system": MessageLookupByLibrary.simpleMessage("システム"),
    "systemApp": MessageLookupByLibrary.simpleMessage("システムアプリ"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("システムプロキシ"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "HTTPプロキシをVpnServiceに接続",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("タブ"),
    "tabAnimation": MessageLookupByLibrary.simpleMessage("タブアニメーション"),
    "tabAnimationDesc": MessageLookupByLibrary.simpleMessage("モバイル表示でのみ有効"),
    "tapToAuthorize": MessageLookupByLibrary.simpleMessage("タップして許可"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP並列処理"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage("TCP並列処理を許可"),
    "testInterval": MessageLookupByLibrary.simpleMessage("テスト間隔"),
    "testUrl": MessageLookupByLibrary.simpleMessage("URLテスト"),
    "testWhenUsed": MessageLookupByLibrary.simpleMessage("使用時にテスト"),
    "textScale": MessageLookupByLibrary.simpleMessage("テキストスケーリング"),
    "theme": MessageLookupByLibrary.simpleMessage("テーマ"),
    "themeColor": MessageLookupByLibrary.simpleMessage("テーマカラー"),
    "themeDesc": MessageLookupByLibrary.simpleMessage("ダークモードの設定、色の調整"),
    "themeMode": MessageLookupByLibrary.simpleMessage("テーマモード"),
    "tight": MessageLookupByLibrary.simpleMessage("密"),
    "time": MessageLookupByLibrary.simpleMessage("時間"),
    "timeout": MessageLookupByLibrary.simpleMessage("タイムアウト"),
    "tip": MessageLookupByLibrary.simpleMessage("ヒント"),
    "toggle": MessageLookupByLibrary.simpleMessage("トグル"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("トーンスポット"),
    "tools": MessageLookupByLibrary.simpleMessage("ツール"),
    "toolsGroupAppearance": MessageLookupByLibrary.simpleMessage("外観とレイアウト"),
    "toolsGroupDataBackup": MessageLookupByLibrary.simpleMessage("データとバックアップ"),
    "toolsGroupDiagnostics": MessageLookupByLibrary.simpleMessage("記録と診断"),
    "toolsGroupNetwork": MessageLookupByLibrary.simpleMessage("ネットワークと接続"),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxyポート"),
    "trafficUsage": MessageLookupByLibrary.simpleMessage("トラフィック使用量"),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage("管理者モードでのみ有効"),
    "turnOff": MessageLookupByLibrary.simpleMessage("オフ"),
    "turnOn": MessageLookupByLibrary.simpleMessage("オン"),
    "uiLayout": MessageLookupByLibrary.simpleMessage("UI レイアウト"),
    "uiLayoutApplied": m58,
    "uiLayoutApplyFailed": m59,
    "uiLayoutBuiltinDefault": MessageLookupByLibrary.simpleMessage(
      "内蔵のデフォルトレイアウト",
    ),
    "uiLayoutClipboardEmpty": MessageLookupByLibrary.simpleMessage(
      "クリップボードが空です",
    ),
    "uiLayoutCopied": m60,
    "uiLayoutCopyJson": MessageLookupByLibrary.simpleMessage("JSON をコピー"),
    "uiLayoutCurrent": MessageLookupByLibrary.simpleMessage("現在"),
    "uiLayoutCurrentName": m61,
    "uiLayoutCustomPreset": MessageLookupByLibrary.simpleMessage(
      "カスタムプリセット（下の項目をタップで切替）",
    ),
    "uiLayoutDefaultPresetName": m62,
    "uiLayoutDeleteBody": MessageLookupByLibrary.simpleMessage(
      "プリセットファイルのみ削除され、他の設定には影響しません。",
    ),
    "uiLayoutDeleteFailed": m63,
    "uiLayoutDeleteTitle": m64,
    "uiLayoutDeleted": m65,
    "uiLayoutDownload": MessageLookupByLibrary.simpleMessage("ダウンロード"),
    "uiLayoutDownloadFailed": m66,
    "uiLayoutEntryDesc": MessageLookupByLibrary.simpleMessage(
      "ui.json をインポートしてレイアウトを変更（再インストール不要）",
    ),
    "uiLayoutFromClipboard": MessageLookupByLibrary.simpleMessage("クリップボードから"),
    "uiLayoutFromClipboardDesc": MessageLookupByLibrary.simpleMessage(
      "JSON を貼り付け",
    ),
    "uiLayoutFromFile": MessageLookupByLibrary.simpleMessage("ファイルから"),
    "uiLayoutFromFileDesc": MessageLookupByLibrary.simpleMessage(".json を選択"),
    "uiLayoutFromUrl": MessageLookupByLibrary.simpleMessage("URL から"),
    "uiLayoutImportFailed": m67,
    "uiLayoutImportNew": MessageLookupByLibrary.simpleMessage(
      "新しいプリセットとしてインポート",
    ),
    "uiLayoutImportUrlTitle": MessageLookupByLibrary.simpleMessage(
      "URL からインポート",
    ),
    "uiLayoutImported": m68,
    "uiLayoutLoadFailed": MessageLookupByLibrary.simpleMessage(
      "前回の読み込みに失敗しました。デフォルトレイアウトに戻りました",
    ),
    "uiLayoutLoading": MessageLookupByLibrary.simpleMessage("読み込み中…"),
    "uiLayoutOther": MessageLookupByLibrary.simpleMessage("その他"),
    "uiLayoutPresetBuiltin": MessageLookupByLibrary.simpleMessage("内蔵"),
    "uiLayoutPresetImported": MessageLookupByLibrary.simpleMessage("インポート"),
    "uiLayoutPresetInUse": MessageLookupByLibrary.simpleMessage("使用中"),
    "uiLayoutPresetList": MessageLookupByLibrary.simpleMessage("レイアウト一覧"),
    "uiLayoutPresetName": MessageLookupByLibrary.simpleMessage("プリセット名"),
    "uiLayoutPresetNameHint": MessageLookupByLibrary.simpleMessage("例：ミニマル"),
    "uiLayoutPresetUndeletable": MessageLookupByLibrary.simpleMessage("削除不可"),
    "uiLayoutReadFailed": m69,
    "uiLayoutRestoreDefault": MessageLookupByLibrary.simpleMessage("デフォルトに戻す"),
    "uiLayoutRestoreDefaultDesc": MessageLookupByLibrary.simpleMessage(
      "「デフォルトスタイル」を適用",
    ),
    "uiLayoutSaveAndApply": MessageLookupByLibrary.simpleMessage("保存して適用"),
    "uiLayoutSkipped": m70,
    "uiLayoutUrlEmpty": MessageLookupByLibrary.simpleMessage("URL の内容が空です"),
    "undo": MessageLookupByLibrary.simpleMessage("元に戻す"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage("統一遅延"),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "ハンドシェイクなどの余分な遅延を削除",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("不明"),
    "unknownNetworkError": MessageLookupByLibrary.simpleMessage("不明なネットワークエラー"),
    "unnamed": MessageLookupByLibrary.simpleMessage("無題"),
    "update": MessageLookupByLibrary.simpleMessage("更新"),
    "upload": MessageLookupByLibrary.simpleMessage("アップロード"),
    "uploadFailed": MessageLookupByLibrary.simpleMessage("アップロードに失敗しました"),
    "uploadLogs": MessageLookupByLibrary.simpleMessage("ログをアップロード"),
    "uploadSuccess": MessageLookupByLibrary.simpleMessage("ログをアップロードしました"),
    "uploadingLogs": MessageLookupByLibrary.simpleMessage("ログをアップロード中…"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage("URL経由でプロファイルを取得"),
    "urlTip": m71,
    "useHosts": MessageLookupByLibrary.simpleMessage("ホストを使用"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage("システムホストを使用"),
    "userAgent": MessageLookupByLibrary.simpleMessage("ユーザーエージェント"),
    "value": MessageLookupByLibrary.simpleMessage("値"),
    "versionAndInfo": MessageLookupByLibrary.simpleMessage("バージョンと情報"),
    "versionAndInfoDesc": MessageLookupByLibrary.simpleMessage(
      "バージョン・更新確認・オープンソース情報",
    ),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("ビブラント"),
    "view": MessageLookupByLibrary.simpleMessage("表示"),
    "vpnConfigChangeDetected": MessageLookupByLibrary.simpleMessage(
      "VPN設定の変更が検出されました",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "VpnService経由で全システムトラフィックをルーティング",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage("変更はVPN再起動後に有効"),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage("WebDAV設定"),
    "whitelistMode": MessageLookupByLibrary.simpleMessage("ホワイトリストモード"),
    "yearsAgo": m72,
    "zeroTier": MessageLookupByLibrary.simpleMessage("ZeroTier"),
    "zeroTierDisabled": MessageLookupByLibrary.simpleMessage("無効"),
    "zeroTierEnableLabel": MessageLookupByLibrary.simpleMessage("ネットワークを有効化"),
    "zeroTierEntryDesc": MessageLookupByLibrary.simpleMessage(
      "ZeroTier ネットワーク ID / プライベートネットワーク設定",
    ),
    "zeroTierGroup": MessageLookupByLibrary.simpleMessage("ZeroTier ネットワーク"),
    "zeroTierGuideTitle": MessageLookupByLibrary.simpleMessage("初回設定ガイド"),
    "zeroTierIntro": MessageLookupByLibrary.simpleMessage(
      "ZeroTier ネットワーク連携：Network ID を設定すると、ZeroTier Managed Routes に一致する通信は ZeroTier 経由、それ以外は mihomo 経由になります。",
    ),
    "zeroTierLog": MessageLookupByLibrary.simpleMessage("ZeroTier ログ"),
    "zeroTierLogDesc": MessageLookupByLibrary.simpleMessage(
      "診断ファイルは常に記録されます（約 1〜2 MB/日）。このスイッチは一覧の表示のみを制御します。",
    ),
    "zeroTierNetworkIdHint": MessageLookupByLibrary.simpleMessage(
      "16 桁の 16 進数 Network ID（空欄 = 未設定）",
    ),
    "zeroTierNetworkSummary": m73,
    "zeroTierNodeSummary": m74,
    "zeroTierNotConfigured": MessageLookupByLibrary.simpleMessage(
      "ZeroTier が設定されていません",
    ),
    "zeroTierOk": MessageLookupByLibrary.simpleMessage("正常"),
    "zeroTierRoutesCount": m75,
    "zeroTierRunning": MessageLookupByLibrary.simpleMessage("実行中"),
    "zeroTierStarting": MessageLookupByLibrary.simpleMessage("起動中"),
    "zeroTierStartingDetail": MessageLookupByLibrary.simpleMessage("エンジン起動中"),
    "zeroTierStatusDisabled": m76,
    "zeroTierStatusInvalid": m77,
    "zeroTierStatusSaveFailed": MessageLookupByLibrary.simpleMessage(
      "保存に失敗しました（core が受け付けませんでした）。ID を確認してください",
    ),
    "zeroTierStatusSaved": m78,
    "zeroTierStatusUnconfigured": MessageLookupByLibrary.simpleMessage(
      "未設定：mihomo のみ使用（ネットワーク未参加）",
    ),
    "zeroTierStatusWaitingVpn": m79,
    "zeroTierStep1": MessageLookupByLibrary.simpleMessage(
      "1. まず「設定」ページで Clash プロファイル（購読 URL／ファイル）をインポートすると、ホームに VPN 起動ボタンが表示されます。",
    ),
    "zeroTierStep2": MessageLookupByLibrary.simpleMessage(
      "2. このページで ZeroTier Network ID を入力します（ZeroTier Central でネットワークを作成すると取得できます）。",
    ),
    "zeroTierStep3": MessageLookupByLibrary.simpleMessage(
      "3. VPN を起動し（初回はシステムの許可が表示されます）、ZeroTier Central でこの端末を承認します。",
    ),
    "zeroTierStep4": MessageLookupByLibrary.simpleMessage(
      "4. Network ID の変更やネットワークページでの有効／無効の切り替えは VPN 再起動後に有効になります。無効にしても ID は消えません。",
    ),
    "zeroTierSteps": MessageLookupByLibrary.simpleMessage("設定手順"),
    "zeroTierStopped": MessageLookupByLibrary.simpleMessage("停止済み"),
    "zeroTierStoppedDetail": MessageLookupByLibrary.simpleMessage("エンジン停止済み"),
    "zeroTierStopping": MessageLookupByLibrary.simpleMessage("停止中"),
    "zeroTierStoppingDetail": MessageLookupByLibrary.simpleMessage("エンジン停止中"),
    "zeroTierUnconfigured": MessageLookupByLibrary.simpleMessage("未設定"),
    "zeroTierViewLogs": MessageLookupByLibrary.simpleMessage("ZeroTier ログを表示"),
    "zeroTierViewRealtime": MessageLookupByLibrary.simpleMessage("リアルタイム状態を表示"),
    "zeroTierWaitingIp": MessageLookupByLibrary.simpleMessage("エンジン実行中、IP 待ち"),
    "zh_CN": MessageLookupByLibrary.simpleMessage("簡体字中国語"),
  };
}

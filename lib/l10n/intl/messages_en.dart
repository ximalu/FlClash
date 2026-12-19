// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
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
  String get localeName => 'en';

  static String m0(count) => "${count} apps selected";

  static String m1(count) =>
      "Whitelist mode: only selected apps go through VPN. Blacklist mode: selected apps bypass VPN. The target mode currently has ${count} selected apps and takes effect as-is after switching.";

  static String m2(length) => "Crash log copied to clipboard (${length} chars)";

  static String m3(files) => "Crash files: ${files}";

  static String m4(length) => "Log length: ${length} chars";

  static String m5(path) => "Location: ${path}";

  static String m6(count) =>
      "${Intl.plural(count, one: '1 day ago', other: '${count} days ago')}";

  static String m7(label) =>
      "Are you sure you want to delete the selected ${label}?";

  static String m8(label) =>
      "Are you sure you want to delete the current ${label}?";

  static String m9(label) => "${label} details";

  static String m10(label) => "${label} cannot be empty";

  static String m11(count) => "${count} entries";

  static String m12(label) => "Current ${label} already exists";

  static String m13(name) => "${name} is already up to date";

  static String m14(name) => "${name} updated";

  static String m15(name) => "Updating ${name}...";

  static String m16(count) =>
      "${Intl.plural(count, one: '1 hour ago', other: '${count} hours ago')}";

  static String m17(count) => "${count} hours";

  static String m18(target) => "${target} is an invalid policy";

  static String m19(proxyName) => "${proxyName} is an invalid proxy";

  static String m20(providerName) =>
      "${providerName} is an invalid proxy provider";

  static String m21(subRule) => "${subRule} is an invalid SUB_RULE";

  static String m22(file, size, time) =>
      "Last delivery: ${file} (${size}) · ${time}";

  static String m23(error) => ": ${error}";

  static String m24(kind, time) => "Last ${kind} failed (${time})";

  static String m25(appName) =>
      "1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check ${appName} in the right list\n\nAfter completing the setup, return to the app and use it normally. Thank you for your cooperation.";

  static String m26(coverage) => "Covering ${coverage}";

  static String m27(used, limit) => "Used ${used} / Limit ${limit}";

  static String m28(name, size) => "Handed to system share: ${name} (${size})";

  static String m29(count) =>
      "${Intl.plural(count, one: '1 minute ago', other: '${count} minutes ago')}";

  static String m30(count) =>
      "${Intl.plural(count, one: '1 month ago', other: '${count} months ago')}";

  static String m31(a) => "${a}s ago";

  static String m32(a) => "mixed port ${a}";

  static String m33(a) => "${a} min (baseline reset)";

  static String m34(a) => "${a} paths";

  static String m35(a) => "last packet ${a} min ago";

  static String m36(a) => "${a} device peers";

  static String m37(a, b, c) => "${a} device peers · ${b} direct · ${c} relay";

  static String m38(a) => "${a} device peers · connection type unknown";

  static String m39(a) => "${a}+ device peers";

  static String m40(a) => "Checked \$${a}s ago";

  static String m41(a) => "Last timeout lasted \$${a}s";

  static String m42(a, b) => "TCP ok ${a}/${b}";

  static String m43(a) => "Timed out \$${a}s";

  static String m44(a) => "${a} - VPN not running";

  static String m45(a) => "${a} routes";

  static String m46(a) => "Connected - ${a} exits enabled";

  static String m47(a) => "Start did not take effect: ${a}";

  static String m48(error) => "Start failed: ${error}";

  static String m49(a, b) =>
      "no inbound for ${a}s (${b} packets sent meanwhile)";

  static String m50(a, b) => "RX ${a} · TX ${b}";

  static String m51(a, b) =>
      "Rebuilding the socket automatically… (attempt ${a}/${b})";

  static String m52(a) => "Joined network ${a}…, no IP assigned yet";

  static String m53(label) => "No ${label} yet";

  static String m54(label) => "${label} must be a number";

  static String m55(label) => "${label} must be between 1024 and 49151";

  static String m56(count) => "${count} seconds";

  static String m57(count) => "${count} items have been selected";

  static String m58(name) => "Applied ${name}";

  static String m59(error) => "Apply failed: ${error}";

  static String m60(name) => "Copied ${name}";

  static String m61(name) => "Current UI: ${name}";

  static String m62(month, day) => "My style ${month}-${day}";

  static String m63(error) => "Delete failed: ${error}";

  static String m64(name) => "Delete ${name}?";

  static String m65(name) => "Deleted ${name}";

  static String m66(error) => "Download failed: ${error}";

  static String m67(error) => "Import failed (not applied): ${error}";

  static String m68(name) => "Imported and applied ${name}";

  static String m69(error) => "Read failed: ${error}";

  static String m70(count) => "Skipped ${count} items";

  static String m71(label) => "${label} must be a url";

  static String m72(count) =>
      "${Intl.plural(count, one: '1 year ago', other: '${count} years ago')}";

  static String m73(id, peers) => "Network ${id} · ${peers} peers";

  static String m74(node, ip) => "Node ${node} · IP ${ip}";

  static String m75(count) => "${count} routes";

  static String m76(id) =>
      "Configured ${id}, but networking is disabled (ID kept)";

  static String m77(length) =>
      "Invalid: Network ID must be 16 hex characters (currently ${length}), not saved";

  static String m78(id) => "Saved ${id}; takes effect after restarting VPN";

  static String m79(id) => "Configured ${id} · takes effect after VPN starts";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("About"),
    "accessControl": MessageLookupByLibrary.simpleMessage("AccessControl"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Only allow selected app to enter VPN",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "Configure application access proxy",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "The selected application will be excluded from VPN",
    ),
    "accessControlSelectedCount": m0,
    "accessControlSettings": MessageLookupByLibrary.simpleMessage(
      "Access Control Settings",
    ),
    "accessControlSwitchBlacklistTitle": MessageLookupByLibrary.simpleMessage(
      "Switch to blacklist mode?",
    ),
    "accessControlSwitchModeBody": m1,
    "accessControlSwitchWhitelistTitle": MessageLookupByLibrary.simpleMessage(
      "Switch to whitelist mode?",
    ),
    "account": MessageLookupByLibrary.simpleMessage("Account"),
    "action": MessageLookupByLibrary.simpleMessage("Action"),
    "action_mode": MessageLookupByLibrary.simpleMessage("Switch mode"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("System proxy"),
    "action_start": MessageLookupByLibrary.simpleMessage("Start/Stop"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("Show/Hide"),
    "add": MessageLookupByLibrary.simpleMessage("Add"),
    "addProfile": MessageLookupByLibrary.simpleMessage("Add Profile"),
    "addProxies": MessageLookupByLibrary.simpleMessage("Add proxies"),
    "addProxyGroup": MessageLookupByLibrary.simpleMessage("Add proxy group"),
    "addProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Add proxy providers",
    ),
    "addRule": MessageLookupByLibrary.simpleMessage("Add rule"),
    "addSsid": MessageLookupByLibrary.simpleMessage("Add SSID"),
    "addedRules": MessageLookupByLibrary.simpleMessage("Added rules"),
    "additionalParameters": MessageLookupByLibrary.simpleMessage(
      "Additional parameters",
    ),
    "address": MessageLookupByLibrary.simpleMessage("Address"),
    "addressHelp": MessageLookupByLibrary.simpleMessage(
      "WebDAV server address",
    ),
    "addressTip": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid WebDAV address",
    ),
    "advancedConfig": MessageLookupByLibrary.simpleMessage(
      "Advanced configuration",
    ),
    "advancedConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Provide diverse configuration options",
    ),
    "agree": MessageLookupByLibrary.simpleMessage("Agree"),
    "allowBypass": MessageLookupByLibrary.simpleMessage(
      "Allow applications to bypass VPN",
    ),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "Some apps can bypass VPN when turned on",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("AllowLan"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage(
      "Allow access proxy through the LAN",
    ),
    "app": MessageLookupByLibrary.simpleMessage("App"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage(
      "App access control",
    ),
    "appBehavior": MessageLookupByLibrary.simpleMessage("App behavior"),
    "appBehaviorConnection": MessageLookupByLibrary.simpleMessage(
      "Connections & stats",
    ),
    "appBehaviorDesc": MessageLookupByLibrary.simpleMessage(
      "Startup, interface, connection stats and updates",
    ),
    "appBehaviorDesktop": MessageLookupByLibrary.simpleMessage("Desktop only"),
    "appBehaviorInterface": MessageLookupByLibrary.simpleMessage("Interface"),
    "appBehaviorLogs": MessageLookupByLibrary.simpleMessage(
      "Logs & diagnostics",
    ),
    "appBehaviorMaintenance": MessageLookupByLibrary.simpleMessage(
      "Maintenance & updates",
    ),
    "appBehaviorStartExit": MessageLookupByLibrary.simpleMessage(
      "Startup & exit",
    ),
    "appendSystemDns": MessageLookupByLibrary.simpleMessage(
      "Append System DNS",
    ),
    "appendSystemDnsTip": MessageLookupByLibrary.simpleMessage(
      "Forcefully append system DNS to the configuration",
    ),
    "application": MessageLookupByLibrary.simpleMessage("Application"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage(
      "Modify application related settings",
    ),
    "archiveLogs": MessageLookupByLibrary.simpleMessage("Upload day archive"),
    "archiveNoDays": MessageLookupByLibrary.simpleMessage(
      "No segments available for archiving",
    ),
    "archiveSelectDay": MessageLookupByLibrary.simpleMessage(
      "Pick a day to archive",
    ),
    "authorized": MessageLookupByLibrary.simpleMessage("Authorized"),
    "auto": MessageLookupByLibrary.simpleMessage("Auto"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage(
      "Auto check updates",
    ),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "Auto check for updates when the app starts",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage(
      "Auto close connections",
    ),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Auto close connections after change node",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("Auto launch"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Follow the system self startup",
    ),
    "autoRun": MessageLookupByLibrary.simpleMessage("AutoRun"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage(
      "Auto run when the application is opened",
    ),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage(
      "Auto set system DNS",
    ),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("Auto update"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Auto update interval (minutes)",
    ),
    "autoUpload": MessageLookupByLibrary.simpleMessage("Auto upload"),
    "backup": MessageLookupByLibrary.simpleMessage("Backup"),
    "backupAndRestore": MessageLookupByLibrary.simpleMessage(
      "Backup and Restore",
    ),
    "backupAndRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "Sync data via WebDAV or files",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage("Backup success"),
    "basicConfig": MessageLookupByLibrary.simpleMessage("Basic configuration"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Modify the basic configuration globally",
    ),
    "basicInfo": MessageLookupByLibrary.simpleMessage("Basic info"),
    "basicStrategy": MessageLookupByLibrary.simpleMessage("Basic strategy"),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "To ensure background operation, please disable battery optimization for this app. Tap to go to settings.",
    ),
    "batteryOptimizationStatusTip": MessageLookupByLibrary.simpleMessage(
      "Affected by the system, this status may not always be accurate.",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("Bind"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage("Blacklist mode"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("Bypass domain"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Only takes effect when the system proxy is enabled",
    ),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "The cache is corrupt. Do you want to clear it?",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage(
      "Cancel select all",
    ),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("Check for updates"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage(
      "The current application is already the latest version",
    ),
    "clearData": MessageLookupByLibrary.simpleMessage("Clear Data"),
    "clearLogs": MessageLookupByLibrary.simpleMessage("Clear logs"),
    "clearSelection": MessageLookupByLibrary.simpleMessage("Clear"),
    "clipboardExport": MessageLookupByLibrary.simpleMessage("Export clipboard"),
    "clipboardImport": MessageLookupByLibrary.simpleMessage("Clipboard import"),
    "color": MessageLookupByLibrary.simpleMessage("Color"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("Color schemes"),
    "columns": MessageLookupByLibrary.simpleMessage("Columns"),
    "compatible": MessageLookupByLibrary.simpleMessage("Compatibility mode"),
    "configDataDetected": MessageLookupByLibrary.simpleMessage(
      "Data detected in configuration",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "confirmClearAllData": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to clear all data?",
    ),
    "confirmDeleteProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to delete the current proxy group?",
    ),
    "confirmExitWindow": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to exit the current window?",
    ),
    "confirmForceCrashCore": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to force crash the core?",
    ),
    "confirmOverwriteTip": MessageLookupByLibrary.simpleMessage(
      "Existing data will be overwritten after confirmation",
    ),
    "connected": MessageLookupByLibrary.simpleMessage("Connected"),
    "connecting": MessageLookupByLibrary.simpleMessage("Connecting..."),
    "connection": MessageLookupByLibrary.simpleMessage("Connection"),
    "connections": MessageLookupByLibrary.simpleMessage("Connections"),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage(
      "View current connections data",
    ),
    "connectivity": MessageLookupByLibrary.simpleMessage("Connectivity："),
    "content": MessageLookupByLibrary.simpleMessage("Content"),
    "contentNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Content cannot be empty",
    ),
    "contentScheme": MessageLookupByLibrary.simpleMessage("Content"),
    "controlGlobalAddedRules": MessageLookupByLibrary.simpleMessage(
      "Control global added rules",
    ),
    "copied": MessageLookupByLibrary.simpleMessage("Copied"),
    "copy": MessageLookupByLibrary.simpleMessage("Copy"),
    "copyAll": MessageLookupByLibrary.simpleMessage("Copy all"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage(
      "Copying environment variables",
    ),
    "copyLink": MessageLookupByLibrary.simpleMessage("Copy link"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("Copy success"),
    "core": MessageLookupByLibrary.simpleMessage("Core"),
    "coreStatus": MessageLookupByLibrary.simpleMessage("Core status"),
    "country": MessageLookupByLibrary.simpleMessage("Country"),
    "crashDetected": MessageLookupByLibrary.simpleMessage("Crash detected"),
    "crashDetectedTip": MessageLookupByLibrary.simpleMessage(
      "The app crashed during the previous run. To prevent repeated crashes, the current profile has been cleared and automatic configuration setup was skipped.",
    ),
    "crashDiagnostics": MessageLookupByLibrary.simpleMessage(
      "Crash diagnostics",
    ),
    "crashDiagnosticsDesc": MessageLookupByLibrary.simpleMessage(
      "Crash reporting switch and crash log export",
    ),
    "crashLog": MessageLookupByLibrary.simpleMessage("Crash log"),
    "crashLogCopied": m2,
    "crashLogFiles": m3,
    "crashLogLength": m4,
    "crashLogLocation": m5,
    "crashTest": MessageLookupByLibrary.simpleMessage("Crash test"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("Crash Analysis"),
    "crashlyticsTip": MessageLookupByLibrary.simpleMessage(
      "When enabled, automatically uploads crash logs without sensitive information when the app crashes",
    ),
    "create": MessageLookupByLibrary.simpleMessage("Create"),
    "createProfile": MessageLookupByLibrary.simpleMessage("Create Profile"),
    "creationTime": MessageLookupByLibrary.simpleMessage("Creation time"),
    "custom": MessageLookupByLibrary.simpleMessage("Custom"),
    "cut": MessageLookupByLibrary.simpleMessage("Cut"),
    "dark": MessageLookupByLibrary.simpleMessage("Dark"),
    "dashboard": MessageLookupByLibrary.simpleMessage("Dashboard"),
    "dataChangedSave": MessageLookupByLibrary.simpleMessage(
      "Data changes detected, do you want to save?",
    ),
    "dataCollectionContent": MessageLookupByLibrary.simpleMessage(
      "This app uses Firebase Crashlytics to collect crash information to improve app stability.\nThe collected data includes device information and crash details, but does not contain personal sensitive data.\nYou can disable this feature in settings.",
    ),
    "dataCollectionTip": MessageLookupByLibrary.simpleMessage(
      "Data Collection Notice",
    ),
    "dayArchiveUpload": MessageLookupByLibrary.simpleMessage(
      "Day archive upload",
    ),
    "daysAgo": m6,
    "defaultNameserver": MessageLookupByLibrary.simpleMessage(
      "Default nameserver",
    ),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "For resolving DNS server",
    ),
    "defaultText": MessageLookupByLibrary.simpleMessage("Default"),
    "delay": MessageLookupByLibrary.simpleMessage("Delay"),
    "delayTest": MessageLookupByLibrary.simpleMessage("Delay Test"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "deleteAllLogs": MessageLookupByLibrary.simpleMessage(
      "Delete all local logs",
    ),
    "deleteAllLogsConfirm": MessageLookupByLibrary.simpleMessage(
      "Deletes rolling logs, 12h segments and archives. This cannot be undone. New logs will still be written afterwards.",
    ),
    "deleteMultipTip": m7,
    "deleteTip": m8,
    "desc": MessageLookupByLibrary.simpleMessage(
      "A multi-platform proxy client based on ClashMeta, simple and easy to use, open-source and ad-free.",
    ),
    "destination": MessageLookupByLibrary.simpleMessage("Destination"),
    "destinationGeoIP": MessageLookupByLibrary.simpleMessage(
      "Destination GeoIP",
    ),
    "destinationIPASN": MessageLookupByLibrary.simpleMessage(
      "Destination IPASN",
    ),
    "details": m9,
    "detectionTip": MessageLookupByLibrary.simpleMessage(
      "Relying on third-party api is for reference only",
    ),
    "developerMode": MessageLookupByLibrary.simpleMessage("Developer mode"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "Developer mode is enabled.",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("Direct"),
    "disableUDP": MessageLookupByLibrary.simpleMessage("Disable UDP"),
    "discard": MessageLookupByLibrary.simpleMessage("Discard"),
    "disclaimer": MessageLookupByLibrary.simpleMessage("Disclaimer"),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "This software is only used for non-commercial purposes such as learning exchanges and scientific research. It is strictly prohibited to use this software for commercial purposes. Any commercial activity, if any, has nothing to do with this software.",
    ),
    "disconnected": MessageLookupByLibrary.simpleMessage("Disconnected"),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage(
      "Discover the new version",
    ),
    "dnsDesc": MessageLookupByLibrary.simpleMessage(
      "Update DNS related settings",
    ),
    "dnsEntryDesc": MessageLookupByLibrary.simpleMessage(
      "Domain resolution, servers and split rules",
    ),
    "dnsGuard": MessageLookupByLibrary.simpleMessage("DNS Guard"),
    "dnsGuardDesc": MessageLookupByLibrary.simpleMessage(
      "Resolve only known-foreign domains overseas, everything else domestically (overrides the profile DNS when on) (turn off to respect the profile as-is)",
    ),
    "dnsHijacking": MessageLookupByLibrary.simpleMessage("DNS hijacking"),
    "dnsMode": MessageLookupByLibrary.simpleMessage("DNS mode"),
    "dnsSectionBasics": MessageLookupByLibrary.simpleMessage("Basic behavior"),
    "dnsSectionHosts": MessageLookupByLibrary.simpleMessage(
      "Hosts & system DNS",
    ),
    "dnsSectionMode": MessageLookupByLibrary.simpleMessage("Mode"),
    "dnsSectionServers": MessageLookupByLibrary.simpleMessage("Servers"),
    "dnsSectionSwitch": MessageLookupByLibrary.simpleMessage(
      "Switches & policy",
    ),
    "dnsTitle": MessageLookupByLibrary.simpleMessage("DNS"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage(
      "Do you want to pass",
    ),
    "domain": MessageLookupByLibrary.simpleMessage("Domain"),
    "download": MessageLookupByLibrary.simpleMessage("Download"),
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editGlobalRules": MessageLookupByLibrary.simpleMessage(
      "Edit global rules",
    ),
    "editProxy": MessageLookupByLibrary.simpleMessage("Edit proxy"),
    "editProxyGroup": MessageLookupByLibrary.simpleMessage("Edit proxy group"),
    "editRule": MessageLookupByLibrary.simpleMessage("Edit rule"),
    "editSsid": MessageLookupByLibrary.simpleMessage("Edit SSID"),
    "effectHotReload": MessageLookupByLibrary.simpleMessage(
      "Takes effect immediately",
    ),
    "effectNextProfileApply": MessageLookupByLibrary.simpleMessage(
      "Takes effect after applying the profile or restarting VPN",
    ),
    "effectNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "Takes effect next VPN connection",
    ),
    "effectRestartVpn": MessageLookupByLibrary.simpleMessage(
      "Takes effect after restarting VPN",
    ),
    "emptyTip": m10,
    "en": MessageLookupByLibrary.simpleMessage("English"),
    "entries": MessageLookupByLibrary.simpleMessage(" entries"),
    "entriesCount": m11,
    "exclude": MessageLookupByLibrary.simpleMessage("Hidden from recent tasks"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "When the app is in the background, the app is hidden from the recent task",
    ),
    "excludeProxyFilter": MessageLookupByLibrary.simpleMessage(
      "Exclude proxy filter",
    ),
    "excludeSsids": MessageLookupByLibrary.simpleMessage("Exclude SSIDs"),
    "excludeSsidsDesc": MessageLookupByLibrary.simpleMessage(
      "When connected to an excluded SSID Wi-Fi, the app running state will be automatically switched.",
    ),
    "excludeType": MessageLookupByLibrary.simpleMessage("Exclude type"),
    "existsTip": m12,
    "exit": MessageLookupByLibrary.simpleMessage("Exit"),
    "expand": MessageLookupByLibrary.simpleMessage("Standard"),
    "expectedStatus": MessageLookupByLibrary.simpleMessage("Expected status"),
    "exportCrashLog": MessageLookupByLibrary.simpleMessage("Export crash log"),
    "exportCrashLogDesc": MessageLookupByLibrary.simpleMessage(
      "View/copy local crash logs for reporting issues",
    ),
    "exportFile": MessageLookupByLibrary.simpleMessage("Export file"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("Export logs"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("Export Success"),
    "exportText": MessageLookupByLibrary.simpleMessage("Export"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("Expressive"),
    "externalController": MessageLookupByLibrary.simpleMessage(
      "ExternalController",
    ),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "Once enabled, the Clash kernel can be controlled on port 9090",
    ),
    "externalFetch": MessageLookupByLibrary.simpleMessage("External fetch"),
    "externalLink": MessageLookupByLibrary.simpleMessage("External link"),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Fakeip filter"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Fakeip range"),
    "fallback": MessageLookupByLibrary.simpleMessage("Fallback"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage(
      "Generally use offshore DNS",
    ),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage("Fallback filter"),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("Fidelity"),
    "file": MessageLookupByLibrary.simpleMessage("File"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("Directly upload profile"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "The file has been modified. Do you want to save the changes?",
    ),
    "findProcessMode": MessageLookupByLibrary.simpleMessage("Find process"),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "There is a certain performance loss after opening",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("FontFamily"),
    "forceRestartCoreTip": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to force restart the core?",
    ),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("FruitSalad"),
    "general": MessageLookupByLibrary.simpleMessage("General"),
    "geoAutoUpdate": MessageLookupByLibrary.simpleMessage("Auto Update"),
    "geoAutoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Auto Update Interval",
    ),
    "geoAutoUpdateIntervalTip": MessageLookupByLibrary.simpleMessage(
      "Auto update interval must be greater than 0",
    ),
    "geoOptions": MessageLookupByLibrary.simpleMessage("Geo Options"),
    "geoResources": MessageLookupByLibrary.simpleMessage("Geo Resources"),
    "geoSkipped": m13,
    "geoUpdated": m14,
    "geoUpdating": m15,
    "geodataLoader": MessageLookupByLibrary.simpleMessage(
      "Geo Low Memory Mode",
    ),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "Enabling will use the Geo low memory loader",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("Geoip code"),
    "global": MessageLookupByLibrary.simpleMessage("Global"),
    "go": MessageLookupByLibrary.simpleMessage("Go"),
    "goDownload": MessageLookupByLibrary.simpleMessage("Go to download"),
    "goToConfigureScript": MessageLookupByLibrary.simpleMessage(
      "Go to configure script",
    ),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage(
      "Do you want to cache the changes?",
    ),
    "helperCorruptTip": MessageLookupByLibrary.simpleMessage(
      "Helper service unavailable; TUN mode cannot be enabled. Reinstall FlClash to restore it.",
    ),
    "hideFromList": MessageLookupByLibrary.simpleMessage("Hide from list"),
    "host": MessageLookupByLibrary.simpleMessage("Host"),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("Add Hosts"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage("Hotkey conflict"),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage(
      "Hotkey Management",
    ),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "Use keyboard to control applications",
    ),
    "hours": MessageLookupByLibrary.simpleMessage("hours"),
    "hoursAgo": m16,
    "hoursCount": m17,
    "icon": MessageLookupByLibrary.simpleMessage("Icon"),
    "iconRecords": MessageLookupByLibrary.simpleMessage("Icon records"),
    "iconStyle": MessageLookupByLibrary.simpleMessage("Icon style"),
    "iconUrl": MessageLookupByLibrary.simpleMessage("Icon URL"),
    "ignoreBatteryOptimization": MessageLookupByLibrary.simpleMessage(
      "Ignore Battery Optimization",
    ),
    "import": MessageLookupByLibrary.simpleMessage("Import"),
    "importFile": MessageLookupByLibrary.simpleMessage("Import from file"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("Import from URL"),
    "importUrl": MessageLookupByLibrary.simpleMessage("Import from URL"),
    "includeAllProxies": MessageLookupByLibrary.simpleMessage(
      "Include all proxies",
    ),
    "includeAllProxiesTip": MessageLookupByLibrary.simpleMessage(
      "Import all proxies not containing proxy groups, additional proxy groups can be added below",
    ),
    "includeAllProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Include all proxy providers",
    ),
    "includeAllProxyProvidersTip": MessageLookupByLibrary.simpleMessage(
      "When enabled, it will override the imported proxy providers",
    ),
    "infiniteTime": MessageLookupByLibrary.simpleMessage("Long term effective"),
    "init": MessageLookupByLibrary.simpleMessage("Init"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage(
      "Please enter the correct hotkey",
    ),
    "inputProxyGroupName": MessageLookupByLibrary.simpleMessage(
      "Input proxy group name",
    ),
    "inputRuleContent": MessageLookupByLibrary.simpleMessage(
      "Input rule content",
    ),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage(
      "Intelligent selection",
    ),
    "internet": MessageLookupByLibrary.simpleMessage("Internet"),
    "interval": MessageLookupByLibrary.simpleMessage("Interval"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("Intranet IP"),
    "invalidBackupFile": MessageLookupByLibrary.simpleMessage(
      "Invalid backup file",
    ),
    "invalidPolicy": m18,
    "invalidProxy": m19,
    "invalidProxyProvider": m20,
    "invalidSubRule": m21,
    "ipcidr": MessageLookupByLibrary.simpleMessage("Ipcidr"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage(
      "When turned on it will be able to receive IPv6 traffic",
    ),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage(
      "Allow IPv6 inbound",
    ),
    "ja": MessageLookupByLibrary.simpleMessage("Japanese"),
    "justNow": MessageLookupByLibrary.simpleMessage("Just now"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "Tcp keep alive interval",
    ),
    "key": MessageLookupByLibrary.simpleMessage("Key"),
    "language": MessageLookupByLibrary.simpleMessage("Language"),
    "lastDelivery": m22,
    "lastDeliveryError": m23,
    "lastDeliveryFailed": m24,
    "layout": MessageLookupByLibrary.simpleMessage("Layout"),
    "light": MessageLookupByLibrary.simpleMessage("Light"),
    "list": MessageLookupByLibrary.simpleMessage("List"),
    "listen": MessageLookupByLibrary.simpleMessage("Listen"),
    "loadTest": MessageLookupByLibrary.simpleMessage("Load test"),
    "loading": MessageLookupByLibrary.simpleMessage("Loading..."),
    "local": MessageLookupByLibrary.simpleMessage("Local"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Backup local data to local",
    ),
    "locationPermission": MessageLookupByLibrary.simpleMessage(
      "Location Permission",
    ),
    "locationPermissionDeniedMessage": MessageLookupByLibrary.simpleMessage(
      "Location permission was denied, so the current Wi-Fi name cannot be obtained. Please open location permission manually in system settings.",
    ),
    "locationPermissionDesc": MessageLookupByLibrary.simpleMessage(
      "According to system requirements, obtaining the Wi-Fi name requires you to grant location permission.",
    ),
    "locationPermissionGuide": m25,
    "locationPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "Location Permission Required",
    ),
    "log": MessageLookupByLibrary.simpleMessage("Log"),
    "logAutoUpload": MessageLookupByLibrary.simpleMessage("Auto-upload logs"),
    "logAutoUploadDesc": MessageLookupByLibrary.simpleMessage(
      "Off by default. When enabled and WebDAV is bound, uploads the previous day\'s archive daily (retries after 30 minutes on failure).",
    ),
    "logCapacity": MessageLookupByLibrary.simpleMessage("Log storage"),
    "logCapacityCoverage": m26,
    "logCapacityExceeded": MessageLookupByLibrary.simpleMessage(
      "Over limit: the oldest day archive will be deleted on next archive",
    ),
    "logCapacityLimit": MessageLookupByLibrary.simpleMessage(
      "Log storage limit",
    ),
    "logCapacityLimitDesc": MessageLookupByLibrary.simpleMessage(
      "Capacity is the only reason data gets deleted: when over the limit, the oldest day archives are removed (whole oldest days first, not by hard day count). Saved immediately, but the currently open network keeps the old limit until the next VPN connection.",
    ),
    "logCapacityUnavailable": MessageLookupByLibrary.simpleMessage(
      "Stats unavailable",
    ),
    "logCapacityUsage": m27,
    "logDeleteAllConfirmDetail": MessageLookupByLibrary.simpleMessage(
      "Will delete:\n· Rolling logs (zt-events.log and .1 history)\n· 12-hour segments (logs/live)\n· Day archives (logs/archive)\n· Export packages (logs/export)\n\nCannot be undone. Export cursor is reset too; new logs will still be recorded afterwards.",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("LogLevel"),
    "logSectionCapacityUpload": MessageLookupByLibrary.simpleMessage(
      "Storage & upload",
    ),
    "logSectionCapture": MessageLookupByLibrary.simpleMessage("Capture"),
    "logSettings": MessageLookupByLibrary.simpleMessage("Log settings"),
    "logSharedToSystem": m28,
    "logVerbosity": MessageLookupByLibrary.simpleMessage("Verbose logs"),
    "logVerbosityDesc": MessageLookupByLibrary.simpleMessage(
      "Off by default. When enabled, records every send failure (endpoint + errno) to answer \"why did it fail\"; uses more space. Takes effect next VPN connection.",
    ),
    "logcat": MessageLookupByLibrary.simpleMessage("Logcat"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage(
      "Disables log capture (the log center stays accessible)",
    ),
    "logs": MessageLookupByLibrary.simpleMessage("Logs"),
    "logsCenter": MessageLookupByLibrary.simpleMessage("Log center"),
    "logsCenterDesc": MessageLookupByLibrary.simpleMessage(
      "View, export and upload logs; capture, storage and verbosity",
    ),
    "logsDesc": MessageLookupByLibrary.simpleMessage("Log capture records"),
    "logsTest": MessageLookupByLibrary.simpleMessage("Logs test"),
    "loopback": MessageLookupByLibrary.simpleMessage("Loopback unlock tool"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage(
      "Used for UWP loopback unlocking",
    ),
    "loose": MessageLookupByLibrary.simpleMessage("Loose"),
    "matchSourceIp": MessageLookupByLibrary.simpleMessage("Match source IP"),
    "maxFailedTimes": MessageLookupByLibrary.simpleMessage("Max failed times"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("Memory info"),
    "messageTest": MessageLookupByLibrary.simpleMessage("Message test"),
    "messageTestTip": MessageLookupByLibrary.simpleMessage(
      "This is a message.",
    ),
    "min": MessageLookupByLibrary.simpleMessage("Min"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage("Minimize on exit"),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "Modify the default system exit event",
    ),
    "minutesAgo": m29,
    "mixedPort": MessageLookupByLibrary.simpleMessage("Mixed Port"),
    "mode": MessageLookupByLibrary.simpleMessage("Mode"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("Monochrome"),
    "monthsAgo": m30,
    "more": MessageLookupByLibrary.simpleMessage("More"),
    "name": MessageLookupByLibrary.simpleMessage("Name"),
    "nameserver": MessageLookupByLibrary.simpleMessage("Nameserver"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage(
      "For resolving domain",
    ),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage(
      "Nameserver policy",
    ),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "Specify the corresponding nameserver policy",
    ),
    "network": MessageLookupByLibrary.simpleMessage("Network"),
    "networkAddProbe": MessageLookupByLibrary.simpleMessage("Add probe target"),
    "networkAppVersion": MessageLookupByLibrary.simpleMessage("App version"),
    "networkChangeTakesEffectNextStart": MessageLookupByLibrary.simpleMessage(
      "Changes take effect the next time the VPN starts",
    ),
    "networkCheckedAgo": m31,
    "networkConfig": MessageLookupByLibrary.simpleMessage(
      "Network configuration",
    ),
    "networkConfigDesc": MessageLookupByLibrary.simpleMessage(
      "VPN, routing, ports, connection behavior and resources",
    ),
    "networkDesc": MessageLookupByLibrary.simpleMessage(
      "Modify network-related settings",
    ),
    "networkDetection": MessageLookupByLibrary.simpleMessage(
      "Network detection",
    ),
    "networkDiagnostics": MessageLookupByLibrary.simpleMessage("Diagnostics"),
    "networkDirect": MessageLookupByLibrary.simpleMessage("Direct"),
    "networkException": MessageLookupByLibrary.simpleMessage(
      "Network exception, please check your connection and try again",
    ),
    "networkExitTakesEffectLater": MessageLookupByLibrary.simpleMessage(
      "Takes effect after the VPN restarts",
    ),
    "networkExits": MessageLookupByLibrary.simpleMessage("Exits"),
    "networkIntentKept": MessageLookupByLibrary.simpleMessage(
      "Preference kept, applied when VPN starts",
    ),
    "networkLastError": MessageLookupByLibrary.simpleMessage("Last error"),
    "networkLinkDown": MessageLookupByLibrary.simpleMessage("Link down"),
    "networkLiveData": MessageLookupByLibrary.simpleMessage("Live data"),
    "networkManagedRoutes": MessageLookupByLibrary.simpleMessage(
      "Managed routes",
    ),
    "networkMixedPort": m32,
    "networkNoExitEnabled": MessageLookupByLibrary.simpleMessage(
      "Enable at least one exit before turning on the VPN",
    ),
    "networkNoPeers": MessageLookupByLibrary.simpleMessage("No peers"),
    "networkNoProbeTargets": MessageLookupByLibrary.simpleMessage(
      "No probe targets yet.",
    ),
    "networkNotChecked": MessageLookupByLibrary.simpleMessage("Not checked"),
    "networkNotEnabled": MessageLookupByLibrary.simpleMessage("Disabled"),
    "networkObservationGap": MessageLookupByLibrary.simpleMessage(
      "Observation gap",
    ),
    "networkObservationGapValue": m33,
    "networkPeerPaths": m34,
    "networkPeerStale": m35,
    "networkPeers": MessageLookupByLibrary.simpleMessage("Peers"),
    "networkPeersDevices": m36,
    "networkPeersEmptyDetail": MessageLookupByLibrary.simpleMessage(
      "No peers (ZeroTier peers are lazy; an idle network has no entries)",
    ),
    "networkPeersSummary": m37,
    "networkPeersSummaryUnknown": m38,
    "networkPeersTruncated": m39,
    "networkProbeAgoSeconds": m40,
    "networkProbeHint": MessageLookupByLibrary.simpleMessage(
      "Add an address to see whether it is reachable from this device.",
    ),
    "networkProbeInvalidPort": MessageLookupByLibrary.simpleMessage(
      "Port must be 1-65535",
    ),
    "networkProbeIpOnly": MessageLookupByLibrary.simpleMessage(
      "IP addresses only (no DNS lookup)",
    ),
    "networkProbeLastOutage": m41,
    "networkProbeOk": MessageLookupByLibrary.simpleMessage("OK"),
    "networkProbeRate": m42,
    "networkProbeTimedOutFor": m43,
    "networkProbeTimeout": MessageLookupByLibrary.simpleMessage("Timeout"),
    "networkProbeZtNotRunning": MessageLookupByLibrary.simpleMessage(
      "Networking is not running · not probed",
    ),
    "networkProbes": MessageLookupByLibrary.simpleMessage("Probes"),
    "networkPrototypeAction": MessageLookupByLibrary.simpleMessage(
      "Static prototype: not wired yet",
    ),
    "networkPrototypeBanner": MessageLookupByLibrary.simpleMessage(
      "Static prototype - demo data, layout and state semantics only",
    ),
    "networkPrototypeSwitch": MessageLookupByLibrary.simpleMessage(
      "Debug: switch prototype state",
    ),
    "networkProxy": MessageLookupByLibrary.simpleMessage("Proxy"),
    "networkProxyLifecycleNote": MessageLookupByLibrary.simpleMessage(
      "Requires core lifecycle rework",
    ),
    "networkReasonVpnOff": m44,
    "networkRecoveryFailed": MessageLookupByLibrary.simpleMessage(
      "Active check failed",
    ),
    "networkRecoveryInconclusive": MessageLookupByLibrary.simpleMessage(
      "Not enough evidence yet",
    ),
    "networkRecoveryPending": MessageLookupByLibrary.simpleMessage(
      "Verifying recovery",
    ),
    "networkRecoveryRecovered": MessageLookupByLibrary.simpleMessage(
      "Inbound data observed",
    ),
    "networkRecoveryState": MessageLookupByLibrary.simpleMessage(
      "Link recovery",
    ),
    "networkRelay": MessageLookupByLibrary.simpleMessage("Relay"),
    "networkRetest": MessageLookupByLibrary.simpleMessage("Re-test"),
    "networkRouteCount": m45,
    "networkRunning": MessageLookupByLibrary.simpleMessage("Running"),
    "networkSectionConnection": MessageLookupByLibrary.simpleMessage(
      "Connection behavior",
    ),
    "networkSectionControl": MessageLookupByLibrary.simpleMessage(
      "Control interface",
    ),
    "networkSectionData": MessageLookupByLibrary.simpleMessage(
      "Data & resources",
    ),
    "networkSectionIdentity": MessageLookupByLibrary.simpleMessage(
      "Identity & protocol",
    ),
    "networkSectionLocalPorts": MessageLookupByLibrary.simpleMessage(
      "Local ports",
    ),
    "networkSectionProxy": MessageLookupByLibrary.simpleMessage(
      "Capture & proxy",
    ),
    "networkSectionRouteStack": MessageLookupByLibrary.simpleMessage(
      "Routing & stack",
    ),
    "networkSelfHeal": MessageLookupByLibrary.simpleMessage("Self-heal"),
    "networkServiceConnected": m46,
    "networkServiceNotEffective": m47,
    "networkServiceNotEffectiveNoReason": MessageLookupByLibrary.simpleMessage(
      "retry or check the logs",
    ),
    "networkServiceOff": MessageLookupByLibrary.simpleMessage(
      "Not running - starts your saved exits when enabled",
    ),
    "networkSocketGen": MessageLookupByLibrary.simpleMessage("Socket gen"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("Network speed"),
    "networkStartFailed": MessageLookupByLibrary.simpleMessage("Start failed"),
    "networkStartFailedWithError": m48,
    "networkStarting": MessageLookupByLibrary.simpleMessage("Starting"),
    "networkStopped": MessageLookupByLibrary.simpleMessage("Stopped"),
    "networkType": MessageLookupByLibrary.simpleMessage("Network type"),
    "networkUdpPort": MessageLookupByLibrary.simpleMessage("UDP port"),
    "networkUnreachable": MessageLookupByLibrary.simpleMessage(
      "Network unreachable or timed out",
    ),
    "networkVirtualNetwork": MessageLookupByLibrary.simpleMessage(
      "Virtual network",
    ),
    "networkVpnNotRunning": MessageLookupByLibrary.simpleMessage(
      "VPN not running",
    ),
    "networkVpnService": MessageLookupByLibrary.simpleMessage("VPN service"),
    "networkWaitingConfig": MessageLookupByLibrary.simpleMessage(
      "Waiting for config",
    ),
    "networkZtDisabledLine": MessageLookupByLibrary.simpleMessage(
      "Disabled in settings · private hosts unreachable",
    ),
    "networkZtHealExhausted": MessageLookupByLibrary.simpleMessage(
      "Self-heal attempts exhausted — turn the VPN off and on again",
    ),
    "networkZtLinkStalled": m49,
    "networkZtRates": m50,
    "networkZtRebuilding": m51,
    "networkZtStarting": MessageLookupByLibrary.simpleMessage(
      "Connecting to the network…",
    ),
    "networkZtWaitingHint": MessageLookupByLibrary.simpleMessage(
      "If this lasts more than a minute, check in ZeroTier Central that this node is authorized",
    ),
    "networkZtWaitingIp": m52,
    "neutralScheme": MessageLookupByLibrary.simpleMessage("Neutral"),
    "noData": MessageLookupByLibrary.simpleMessage("No data"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("No HotKey"),
    "noInfo": MessageLookupByLibrary.simpleMessage("No info"),
    "noLongerRemind": MessageLookupByLibrary.simpleMessage(
      "Don\'t remind again",
    ),
    "noNetwork": MessageLookupByLibrary.simpleMessage("No network"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("No network APP"),
    "noRecords": MessageLookupByLibrary.simpleMessage("No records"),
    "noResolve": MessageLookupByLibrary.simpleMessage("No resolve IP"),
    "noResolveHostname": MessageLookupByLibrary.simpleMessage(
      "No resolve hostname",
    ),
    "none": MessageLookupByLibrary.simpleMessage("none"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "The current proxy group cannot be selected.",
    ),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "No profile, Please add a profile",
    ),
    "nullTip": m53,
    "numberTip": m54,
    "onDemand": MessageLookupByLibrary.simpleMessage("On Demand"),
    "onDemandDesc": MessageLookupByLibrary.simpleMessage(
      "Configure the program running state for specific scenarios",
    ),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("Icon"),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage(
      "Only statistics proxy",
    ),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "When turned on, only statistics proxy traffic",
    ),
    "optional": MessageLookupByLibrary.simpleMessage("Optional"),
    "options": MessageLookupByLibrary.simpleMessage("Options"),
    "other": MessageLookupByLibrary.simpleMessage("Other"),
    "otherContributors": MessageLookupByLibrary.simpleMessage(
      "Other contributors",
    ),
    "outboundMode": MessageLookupByLibrary.simpleMessage("Outbound mode"),
    "override": MessageLookupByLibrary.simpleMessage("Override"),
    "overrideDns": MessageLookupByLibrary.simpleMessage("Override Dns"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "Turning it on will override the DNS options in the profile",
    ),
    "overrideMode": MessageLookupByLibrary.simpleMessage("Override mode"),
    "overrideScript": MessageLookupByLibrary.simpleMessage("Override script"),
    "overwriteTypeCustom": MessageLookupByLibrary.simpleMessage("Custom"),
    "overwriteTypeCustomDesc": MessageLookupByLibrary.simpleMessage(
      "Custom mode, fully customize proxy groups and rules",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("Palette"),
    "password": MessageLookupByLibrary.simpleMessage("Password"),
    "paste": MessageLookupByLibrary.simpleMessage("Paste"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "Please bind WebDAV",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "Please enter a script name",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "Please enter the admin password",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "Please upload a valid QR code",
    ),
    "port": MessageLookupByLibrary.simpleMessage("Port"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage(
      "Please enter a different port",
    ),
    "portTip": m55,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage(
      "Prioritize the use of DOH\'s http/3",
    ),
    "prerequisites": MessageLookupByLibrary.simpleMessage("Prerequisites"),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage(
      "Please press the keyboard.",
    ),
    "preview": MessageLookupByLibrary.simpleMessage("Preview"),
    "process": MessageLookupByLibrary.simpleMessage("Process"),
    "profile": MessageLookupByLibrary.simpleMessage("Profile"),
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Please input a valid interval time format",
        ),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Please enter the auto update interval time",
        ),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "The profile has been modified. Do you want to disable auto update?",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input the profile name",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input a valid profile URL",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input the profile URL",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("Profiles"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("Profiles sort"),
    "project": MessageLookupByLibrary.simpleMessage("Project"),
    "providers": MessageLookupByLibrary.simpleMessage("Providers"),
    "proxies": MessageLookupByLibrary.simpleMessage("Proxies"),
    "proxiesEmpty": MessageLookupByLibrary.simpleMessage("Proxies is empty"),
    "proxyChains": MessageLookupByLibrary.simpleMessage("Proxy chains"),
    "proxyDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Detected selected proxies are abnormal",
    ),
    "proxyFilter": MessageLookupByLibrary.simpleMessage("Proxy filter"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("Proxy group"),
    "proxyGroupDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Detected current proxy group is abnormal",
    ),
    "proxyGroupEmpty": MessageLookupByLibrary.simpleMessage(
      "Proxy group is empty",
    ),
    "proxyGroupNameDuplicate": MessageLookupByLibrary.simpleMessage(
      "Proxy group name is duplicate",
    ),
    "proxyGroupNameEmpty": MessageLookupByLibrary.simpleMessage(
      "Proxy group name cannot be empty",
    ),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage("Proxy nameserver"),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Domain for resolving proxy nodes",
    ),
    "proxyPort": MessageLookupByLibrary.simpleMessage("ProxyPort"),
    "proxyProviderDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "Detected selected proxy providers are abnormal",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("Proxy providers"),
    "proxyProvidersEmpty": MessageLookupByLibrary.simpleMessage(
      "Proxy providers is empty",
    ),
    "proxyProvidersNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Proxy providers cannot be empty",
    ),
    "proxyType": MessageLookupByLibrary.simpleMessage("Proxy type"),
    "pruneCache": MessageLookupByLibrary.simpleMessage("Prune cache"),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("Pure black mode"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QR code"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage(
      "Scan QR code to obtain profile",
    ),
    "quickFill": MessageLookupByLibrary.simpleMessage("Quick fill"),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("Rainbow"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redir Port"),
    "redo": MessageLookupByLibrary.simpleMessage("redo"),
    "remote": MessageLookupByLibrary.simpleMessage("Remote"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Backup local data to WebDAV",
    ),
    "remoteDestination": MessageLookupByLibrary.simpleMessage(
      "Remote destination",
    ),
    "remove": MessageLookupByLibrary.simpleMessage("Remove"),
    "rename": MessageLookupByLibrary.simpleMessage("Rename"),
    "request": MessageLookupByLibrary.simpleMessage("Request"),
    "requests": MessageLookupByLibrary.simpleMessage("Requests"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage(
      "View recently request records",
    ),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "resetPageChangesTip": MessageLookupByLibrary.simpleMessage(
      "The current page has changes. Are you sure you want to reset?",
    ),
    "resetTip": MessageLookupByLibrary.simpleMessage("Make sure to reset"),
    "resources": MessageLookupByLibrary.simpleMessage("Resources"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage(
      "External resource related info",
    ),
    "respectRules": MessageLookupByLibrary.simpleMessage("Respect rules"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS connection following rules, need to configure proxy-server-nameserver",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("Restart"),
    "restartCoreTip": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to restart the core?",
    ),
    "restore": MessageLookupByLibrary.simpleMessage("Restore"),
    "restoreAllData": MessageLookupByLibrary.simpleMessage("Restore all data"),
    "restoreException": MessageLookupByLibrary.simpleMessage(
      "Recovery exception",
    ),
    "restoreFromFileDesc": MessageLookupByLibrary.simpleMessage(
      "Restore data via file",
    ),
    "restoreFromWebDAVDesc": MessageLookupByLibrary.simpleMessage(
      "Restore data via WebDAV",
    ),
    "restoreOnlyConfig": MessageLookupByLibrary.simpleMessage(
      "Restore configuration files only",
    ),
    "restoreStrategy": MessageLookupByLibrary.simpleMessage("Restore strategy"),
    "restoreStrategy_compatible": MessageLookupByLibrary.simpleMessage(
      "Compatible",
    ),
    "restoreStrategy_override": MessageLookupByLibrary.simpleMessage(
      "Override",
    ),
    "restoreSuccess": MessageLookupByLibrary.simpleMessage("Restore success"),
    "retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("Route address"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage(
      "Config listen route address",
    ),
    "routeMode": MessageLookupByLibrary.simpleMessage("Route mode"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "Bypass private route address",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage("Use config"),
    "ru": MessageLookupByLibrary.simpleMessage("Russian"),
    "rule": MessageLookupByLibrary.simpleMessage("Rule"),
    "ruleActionAndDesc": MessageLookupByLibrary.simpleMessage(
      "Logical rule AND",
    ),
    "ruleActionDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Match full domain",
    ),
    "ruleActionDomainKeywordDesc": MessageLookupByLibrary.simpleMessage(
      "Match domain keyword",
    ),
    "ruleActionDomainRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Wildcard match, only supports * and ? wildcards",
    ),
    "ruleActionDomainSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Match domain suffix",
    ),
    "ruleActionDscpDesc": MessageLookupByLibrary.simpleMessage(
      "Match DSCP mark (tproxy udp inbound only)",
    ),
    "ruleActionDstPortDesc": MessageLookupByLibrary.simpleMessage(
      "Match request target port range",
    ),
    "ruleActionGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "Match IP\'s country code",
    ),
    "ruleActionGeositeDesc": MessageLookupByLibrary.simpleMessage(
      "Match domains within Geosite",
    ),
    "ruleActionInNameDesc": MessageLookupByLibrary.simpleMessage(
      "Match inbound name",
    ),
    "ruleActionInPortDesc": MessageLookupByLibrary.simpleMessage(
      "Match inbound port",
    ),
    "ruleActionInTypeDesc": MessageLookupByLibrary.simpleMessage(
      "Match inbound type",
    ),
    "ruleActionInUserDesc": MessageLookupByLibrary.simpleMessage(
      "Match inbound username, supports multiple usernames separated by /",
    ),
    "ruleActionIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "Match IP\'s ASN",
    ),
    "ruleActionIpCidr6Desc": MessageLookupByLibrary.simpleMessage(
      "Match IP address range, IP-CIDR6 is just an alias",
    ),
    "ruleActionIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "Match IP address range",
    ),
    "ruleActionIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Match IP suffix range",
    ),
    "ruleActionMatchDesc": MessageLookupByLibrary.simpleMessage(
      "Match all requests, no conditions needed",
    ),
    "ruleActionNetworkDesc": MessageLookupByLibrary.simpleMessage(
      "Match TCP or UDP",
    ),
    "ruleActionNotDesc": MessageLookupByLibrary.simpleMessage(
      "Logical rule NOT",
    ),
    "ruleActionOrDesc": MessageLookupByLibrary.simpleMessage("Logical rule OR"),
    "ruleActionProcessNameDesc": MessageLookupByLibrary.simpleMessage(
      "Match using process name, matches package name on Android",
    ),
    "ruleActionProcessNameRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Match using process name regex, matches package name on Android",
    ),
    "ruleActionProcessPathDesc": MessageLookupByLibrary.simpleMessage(
      "Match using full process path",
    ),
    "ruleActionProcessPathRegexDesc": MessageLookupByLibrary.simpleMessage(
      "Match using process path regex",
    ),
    "ruleActionRuleSetDesc": MessageLookupByLibrary.simpleMessage(
      "Reference rule set, requires rule-providers configuration",
    ),
    "ruleActionSrcGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "Match source IP\'s country code",
    ),
    "ruleActionSrcIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "Match source IP\'s ASN",
    ),
    "ruleActionSrcIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "Match source IP address range",
    ),
    "ruleActionSrcIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "Match source IP suffix range",
    ),
    "ruleActionSrcPortDesc": MessageLookupByLibrary.simpleMessage(
      "Match request source port range",
    ),
    "ruleActionSubRuleDesc": MessageLookupByLibrary.simpleMessage(
      "Match to sub-rule, pay attention to the use of parentheses",
    ),
    "ruleActionUidDesc": MessageLookupByLibrary.simpleMessage(
      "Match Linux USER ID",
    ),
    "ruleEmpty": MessageLookupByLibrary.simpleMessage("Rule is empty"),
    "ruleName": MessageLookupByLibrary.simpleMessage("Rule name"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("Rule providers"),
    "ruleSet": MessageLookupByLibrary.simpleMessage("Rule set"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("Rule target"),
    "rulesAndScripts": MessageLookupByLibrary.simpleMessage("Routing & rules"),
    "rulesAndScriptsDesc": MessageLookupByLibrary.simpleMessage(
      "Added rules and scripts",
    ),
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveChanges": MessageLookupByLibrary.simpleMessage(
      "Do you want to save the changes?",
    ),
    "savedNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "Saved. Takes effect next time VPN connects.",
    ),
    "script": MessageLookupByLibrary.simpleMessage("Script"),
    "scriptModeDesc": MessageLookupByLibrary.simpleMessage(
      "Script mode, use external extension scripts, provide one-click override configuration capability",
    ),
    "search": MessageLookupByLibrary.simpleMessage("Search"),
    "searchNoResults": MessageLookupByLibrary.simpleMessage(
      "No matching features",
    ),
    "searchToolsHint": MessageLookupByLibrary.simpleMessage(
      "Search features and settings",
    ),
    "seconds": MessageLookupByLibrary.simpleMessage("Seconds"),
    "secondsCount": m56,
    "selectAll": MessageLookupByLibrary.simpleMessage("Select all"),
    "selectInvert": MessageLookupByLibrary.simpleMessage("Invert"),
    "selectProxies": MessageLookupByLibrary.simpleMessage("Select proxies"),
    "selectProxyProviders": MessageLookupByLibrary.simpleMessage(
      "Select proxy providers",
    ),
    "selectRuleSet": MessageLookupByLibrary.simpleMessage(
      "Please select rule set",
    ),
    "selectSplitStrategy": MessageLookupByLibrary.simpleMessage(
      "Please select split strategy",
    ),
    "selectSubRule": MessageLookupByLibrary.simpleMessage(
      "Please select sub rule",
    ),
    "selected": MessageLookupByLibrary.simpleMessage("Selected"),
    "selectedCountTitle": m57,
    "settings": MessageLookupByLibrary.simpleMessage("Settings"),
    "share": MessageLookupByLibrary.simpleMessage("Share"),
    "shareLogsTitle": MessageLookupByLibrary.simpleMessage("Share logs"),
    "shareSheetNotStarted": MessageLookupByLibrary.simpleMessage(
      "Share sheet did not open",
    ),
    "show": MessageLookupByLibrary.simpleMessage("Show"),
    "shrink": MessageLookupByLibrary.simpleMessage("Shrink"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("SilentLaunch"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Start in the background",
    ),
    "size": MessageLookupByLibrary.simpleMessage("Size"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socks Port"),
    "sort": MessageLookupByLibrary.simpleMessage("Sort"),
    "sortAndSource": MessageLookupByLibrary.simpleMessage("Sort & source"),
    "source": MessageLookupByLibrary.simpleMessage("Source"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("Source IP"),
    "specialProxy": MessageLookupByLibrary.simpleMessage("Special proxy"),
    "specialRules": MessageLookupByLibrary.simpleMessage("special rules"),
    "speedStatistics": MessageLookupByLibrary.simpleMessage("Speed statistics"),
    "splitStrategy": MessageLookupByLibrary.simpleMessage("Split strategy"),
    "splitStrategyNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Split strategy cannot be empty",
    ),
    "ssidsEmpty": MessageLookupByLibrary.simpleMessage("SSIDs is empty"),
    "stackMode": MessageLookupByLibrary.simpleMessage("Stack mode"),
    "standard": MessageLookupByLibrary.simpleMessage("Standard"),
    "standardModeDesc": MessageLookupByLibrary.simpleMessage(
      "Standard mode, override basic configuration, provide simple rule addition capability",
    ),
    "start": MessageLookupByLibrary.simpleMessage("Start"),
    "startVpn": MessageLookupByLibrary.simpleMessage("Starting VPN..."),
    "startupRestore": MessageLookupByLibrary.simpleMessage(
      "Restore VPN on app launch",
    ),
    "startupRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "Turn the VPN back on when you open the app if it was running last time. Boot start is controlled by the system \"Always-on VPN\" setting.",
    ),
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "statusDesc": MessageLookupByLibrary.simpleMessage(
      "System DNS will be used when turned off",
    ),
    "statusSaved": MessageLookupByLibrary.simpleMessage("Saved"),
    "statusUnsaved": MessageLookupByLibrary.simpleMessage("Unsaved"),
    "stop": MessageLookupByLibrary.simpleMessage("Stop"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("Stopping VPN..."),
    "style": MessageLookupByLibrary.simpleMessage("Style"),
    "subRule": MessageLookupByLibrary.simpleMessage("Sub rule"),
    "subRuleEmpty": MessageLookupByLibrary.simpleMessage("Sub rule is empty"),
    "subRuleNotEmpty": MessageLookupByLibrary.simpleMessage(
      "Sub rule cannot be empty",
    ),
    "submit": MessageLookupByLibrary.simpleMessage("Submit"),
    "suspended": MessageLookupByLibrary.simpleMessage("Suspended..."),
    "sync": MessageLookupByLibrary.simpleMessage("Sync"),
    "system": MessageLookupByLibrary.simpleMessage("System"),
    "systemApp": MessageLookupByLibrary.simpleMessage("System APP"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("System proxy"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Attach HTTP proxy to VpnService",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("Tab"),
    "tabAnimation": MessageLookupByLibrary.simpleMessage("Tab animation"),
    "tabAnimationDesc": MessageLookupByLibrary.simpleMessage(
      "Effective only in mobile view",
    ),
    "tapToAuthorize": MessageLookupByLibrary.simpleMessage("Tap to authorize"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP concurrent"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage(
      "Enabling it will allow TCP concurrency",
    ),
    "testInterval": MessageLookupByLibrary.simpleMessage("Test interval"),
    "testUrl": MessageLookupByLibrary.simpleMessage("Test url"),
    "testWhenUsed": MessageLookupByLibrary.simpleMessage("Test when used"),
    "textScale": MessageLookupByLibrary.simpleMessage("Text Scaling"),
    "theme": MessageLookupByLibrary.simpleMessage("Theme"),
    "themeColor": MessageLookupByLibrary.simpleMessage("Theme color"),
    "themeDesc": MessageLookupByLibrary.simpleMessage(
      "Set dark mode,adjust the color",
    ),
    "themeMode": MessageLookupByLibrary.simpleMessage("Theme mode"),
    "tight": MessageLookupByLibrary.simpleMessage("Tight"),
    "time": MessageLookupByLibrary.simpleMessage("Time"),
    "timeout": MessageLookupByLibrary.simpleMessage("Timeout"),
    "tip": MessageLookupByLibrary.simpleMessage("tip"),
    "toggle": MessageLookupByLibrary.simpleMessage("Toggle"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("TonalSpot"),
    "tools": MessageLookupByLibrary.simpleMessage("Tools"),
    "toolsGroupAppearance": MessageLookupByLibrary.simpleMessage(
      "Appearance & layout",
    ),
    "toolsGroupDataBackup": MessageLookupByLibrary.simpleMessage(
      "Data & backup",
    ),
    "toolsGroupDiagnostics": MessageLookupByLibrary.simpleMessage(
      "Records & diagnostics",
    ),
    "toolsGroupNetwork": MessageLookupByLibrary.simpleMessage(
      "Network & connectivity",
    ),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxy Port"),
    "trafficUsage": MessageLookupByLibrary.simpleMessage("Traffic usage"),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage(
      "only effective in administrator mode",
    ),
    "turnOff": MessageLookupByLibrary.simpleMessage("Turn Off"),
    "turnOn": MessageLookupByLibrary.simpleMessage("Turn On"),
    "uiLayout": MessageLookupByLibrary.simpleMessage("UI Layout"),
    "uiLayoutApplied": m58,
    "uiLayoutApplyFailed": m59,
    "uiLayoutBuiltinDefault": MessageLookupByLibrary.simpleMessage(
      "Built-in default layout",
    ),
    "uiLayoutClipboardEmpty": MessageLookupByLibrary.simpleMessage(
      "Clipboard is empty",
    ),
    "uiLayoutCopied": m60,
    "uiLayoutCopyJson": MessageLookupByLibrary.simpleMessage("Copy JSON"),
    "uiLayoutCurrent": MessageLookupByLibrary.simpleMessage("Current"),
    "uiLayoutCurrentName": m61,
    "uiLayoutCustomPreset": MessageLookupByLibrary.simpleMessage(
      "Custom preset (tap any preset below to switch)",
    ),
    "uiLayoutDefaultPresetName": m62,
    "uiLayoutDeleteBody": MessageLookupByLibrary.simpleMessage(
      "Only the preset file is deleted; other settings are unaffected.",
    ),
    "uiLayoutDeleteFailed": m63,
    "uiLayoutDeleteTitle": m64,
    "uiLayoutDeleted": m65,
    "uiLayoutDownload": MessageLookupByLibrary.simpleMessage("Download"),
    "uiLayoutDownloadFailed": m66,
    "uiLayoutEntryDesc": MessageLookupByLibrary.simpleMessage(
      "Import ui.json to change the layout without reinstalling",
    ),
    "uiLayoutFromClipboard": MessageLookupByLibrary.simpleMessage(
      "From clipboard",
    ),
    "uiLayoutFromClipboardDesc": MessageLookupByLibrary.simpleMessage(
      "Paste the JSON here",
    ),
    "uiLayoutFromFile": MessageLookupByLibrary.simpleMessage("From file"),
    "uiLayoutFromFileDesc": MessageLookupByLibrary.simpleMessage(
      "Pick a .json file",
    ),
    "uiLayoutFromUrl": MessageLookupByLibrary.simpleMessage("From URL"),
    "uiLayoutImportFailed": m67,
    "uiLayoutImportNew": MessageLookupByLibrary.simpleMessage(
      "Import as new preset",
    ),
    "uiLayoutImportUrlTitle": MessageLookupByLibrary.simpleMessage(
      "Import from URL",
    ),
    "uiLayoutImported": m68,
    "uiLayoutLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Last read failed; fell back to default layout",
    ),
    "uiLayoutLoading": MessageLookupByLibrary.simpleMessage("Loading…"),
    "uiLayoutOther": MessageLookupByLibrary.simpleMessage("Other"),
    "uiLayoutPresetBuiltin": MessageLookupByLibrary.simpleMessage("Built-in"),
    "uiLayoutPresetImported": MessageLookupByLibrary.simpleMessage("Imported"),
    "uiLayoutPresetInUse": MessageLookupByLibrary.simpleMessage("In use"),
    "uiLayoutPresetList": MessageLookupByLibrary.simpleMessage("Presets"),
    "uiLayoutPresetName": MessageLookupByLibrary.simpleMessage("Preset name"),
    "uiLayoutPresetNameHint": MessageLookupByLibrary.simpleMessage(
      "e.g. Minimal",
    ),
    "uiLayoutPresetUndeletable": MessageLookupByLibrary.simpleMessage(
      "Undeletable",
    ),
    "uiLayoutReadFailed": m69,
    "uiLayoutRestoreDefault": MessageLookupByLibrary.simpleMessage(
      "Restore default",
    ),
    "uiLayoutRestoreDefaultDesc": MessageLookupByLibrary.simpleMessage(
      "Apply the default style",
    ),
    "uiLayoutSaveAndApply": MessageLookupByLibrary.simpleMessage(
      "Save and apply",
    ),
    "uiLayoutSkipped": m70,
    "uiLayoutUrlEmpty": MessageLookupByLibrary.simpleMessage(
      "URL returned empty content",
    ),
    "undo": MessageLookupByLibrary.simpleMessage("undo"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage("Unified delay"),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "Remove extra delays such as handshaking",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("Unknown"),
    "unknownNetworkError": MessageLookupByLibrary.simpleMessage(
      "Unknown network error",
    ),
    "unnamed": MessageLookupByLibrary.simpleMessage("Unnamed"),
    "update": MessageLookupByLibrary.simpleMessage("Update"),
    "upload": MessageLookupByLibrary.simpleMessage("Upload"),
    "uploadFailed": MessageLookupByLibrary.simpleMessage("Upload failed"),
    "uploadLogs": MessageLookupByLibrary.simpleMessage("Upload logs"),
    "uploadSuccess": MessageLookupByLibrary.simpleMessage("Logs uploaded"),
    "uploadingLogs": MessageLookupByLibrary.simpleMessage("Uploading logs…"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage(
      "Obtain profile through URL",
    ),
    "urlTip": m71,
    "useHosts": MessageLookupByLibrary.simpleMessage("Use hosts"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage("Use system hosts"),
    "userAgent": MessageLookupByLibrary.simpleMessage("User-Agent"),
    "value": MessageLookupByLibrary.simpleMessage("Value"),
    "versionAndInfo": MessageLookupByLibrary.simpleMessage("Version & info"),
    "versionAndInfoDesc": MessageLookupByLibrary.simpleMessage(
      "Version, update check and open-source info",
    ),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("Vibrant"),
    "view": MessageLookupByLibrary.simpleMessage("View"),
    "vpnConfigChangeDetected": MessageLookupByLibrary.simpleMessage(
      "VPN configuration change detected",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "Auto routes all system traffic through VpnService",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage(
      "Changes take effect after restarting the VPN",
    ),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage(
      "WebDAV configuration",
    ),
    "whitelistMode": MessageLookupByLibrary.simpleMessage("Whitelist mode"),
    "yearsAgo": m72,
    "zeroTier": MessageLookupByLibrary.simpleMessage("ZeroTier"),
    "zeroTierDisabled": MessageLookupByLibrary.simpleMessage("Disabled"),
    "zeroTierEnableLabel": MessageLookupByLibrary.simpleMessage(
      "Networking enabled",
    ),
    "zeroTierEntryDesc": MessageLookupByLibrary.simpleMessage(
      "ZeroTier Network ID / private network settings",
    ),
    "zeroTierGroup": MessageLookupByLibrary.simpleMessage("ZeroTier network"),
    "zeroTierGuideTitle": MessageLookupByLibrary.simpleMessage(
      "First-time setup guide",
    ),
    "zeroTierIntro": MessageLookupByLibrary.simpleMessage(
      "ZeroTier private network: after configuring a Network ID, traffic matching ZeroTier Managed Routes goes through ZeroTier, and the rest goes through mihomo.",
    ),
    "zeroTierLog": MessageLookupByLibrary.simpleMessage("ZeroTier log"),
    "zeroTierLogDesc": MessageLookupByLibrary.simpleMessage(
      "Diagnostic file is always recorded (~1-2 MB/day); the switch only affects this list.",
    ),
    "zeroTierNetworkIdHint": MessageLookupByLibrary.simpleMessage(
      "16-character hex Network ID (empty = not configured)",
    ),
    "zeroTierNetworkSummary": m73,
    "zeroTierNodeSummary": m74,
    "zeroTierNotConfigured": MessageLookupByLibrary.simpleMessage(
      "ZeroTier is not configured",
    ),
    "zeroTierOk": MessageLookupByLibrary.simpleMessage("OK"),
    "zeroTierRoutesCount": m75,
    "zeroTierRunning": MessageLookupByLibrary.simpleMessage("Running"),
    "zeroTierStarting": MessageLookupByLibrary.simpleMessage("Starting"),
    "zeroTierStartingDetail": MessageLookupByLibrary.simpleMessage(
      "Engine starting",
    ),
    "zeroTierStatusDisabled": m76,
    "zeroTierStatusInvalid": m77,
    "zeroTierStatusSaveFailed": MessageLookupByLibrary.simpleMessage(
      "Save failed (core rejected it); check the ID",
    ),
    "zeroTierStatusSaved": m78,
    "zeroTierStatusUnconfigured": MessageLookupByLibrary.simpleMessage(
      "Not configured: using mihomo only (no private network)",
    ),
    "zeroTierStatusWaitingVpn": m79,
    "zeroTierStep1": MessageLookupByLibrary.simpleMessage(
      "1. First import a Clash profile (subscription URL/file) on the Profiles page; only then does the start VPN button appear on the home page.",
    ),
    "zeroTierStep2": MessageLookupByLibrary.simpleMessage(
      "2. Enter the ZeroTier Network ID here (obtained after creating a network in ZeroTier Central).",
    ),
    "zeroTierStep3": MessageLookupByLibrary.simpleMessage(
      "3. Start the VPN (the system asks for permission the first time), then authorize this device in ZeroTier Central.",
    ),
    "zeroTierStep4": MessageLookupByLibrary.simpleMessage(
      "4. Changes to the Network ID or enabling/disabling networking on the Network page take effect after restarting the VPN; disabling keeps the ID.",
    ),
    "zeroTierSteps": MessageLookupByLibrary.simpleMessage("Setup steps"),
    "zeroTierStopped": MessageLookupByLibrary.simpleMessage("Stopped"),
    "zeroTierStoppedDetail": MessageLookupByLibrary.simpleMessage(
      "Engine stopped",
    ),
    "zeroTierStopping": MessageLookupByLibrary.simpleMessage("Stopping"),
    "zeroTierStoppingDetail": MessageLookupByLibrary.simpleMessage(
      "Engine stopping",
    ),
    "zeroTierUnconfigured": MessageLookupByLibrary.simpleMessage(
      "Not configured",
    ),
    "zeroTierViewLogs": MessageLookupByLibrary.simpleMessage(
      "View ZeroTier logs",
    ),
    "zeroTierViewRealtime": MessageLookupByLibrary.simpleMessage(
      "View live status",
    ),
    "zeroTierWaitingIp": MessageLookupByLibrary.simpleMessage(
      "Engine running, waiting for IP",
    ),
    "zh_CN": MessageLookupByLibrary.simpleMessage("Simplified Chinese"),
  };
}

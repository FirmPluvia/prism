enum WebDavPreset {
  jianguoyun(
    id: 'jianguoyun',
    label: '坚果云',
    defaultServerUrl: 'https://dav.jianguoyun.com/dav/',
    defaultDirectory: 'PrismVault',
    helperTip: '请使用坚果云「安全选项 -> 第三方应用管理」生成的专用应用密码，而非登录密码。',
  ),
  nextcloud(
    id: 'nextcloud',
    label: 'Nextcloud',
    defaultServerUrl: 'https://cloud.example.com/remote.php/dav/files/USERNAME/',
    defaultDirectory: 'PrismVault',
    helperTip: 'Nextcloud 地址通常以 /remote.php/dav/files/<用户名>/ 结尾。',
  ),
  alist(
    id: 'alist',
    label: 'Alist / OpenList',
    defaultServerUrl: 'https://alist.example.com/dav/',
    defaultDirectory: 'PrismVault',
    helperTip: '确保 Alist 账号拥有对应目录的读写与创建目录权限。',
  ),
  custom(
    id: 'custom',
    label: '自定义 WebDAV',
    defaultServerUrl: 'https://',
    defaultDirectory: 'PrismVault',
    helperTip: '支持任意标准 RFC 4918 WebDAV 服务（HTTPS）。',
  );

  final String id;
  final String label;
  final String defaultServerUrl;
  final String defaultDirectory;
  final String helperTip;

  const WebDavPreset({
    required this.id,
    required this.label,
    required this.defaultServerUrl,
    required this.defaultDirectory,
    required this.helperTip,
  });

  static WebDavPreset fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return WebDavPreset.custom;
  }
}

class WebDavConfig {
  final bool enabled;
  final WebDavPreset preset;
  final String serverUrl;
  final String username;
  final String password;
  final String remoteDirectory;
  final String remoteFileName;
  final bool autoSyncOnSave;
  final DateTime? lastSyncAt;
  final String lastSyncMessage;

  const WebDavConfig({
    this.enabled = false,
    this.preset = WebDavPreset.jianguoyun,
    this.serverUrl = 'https://dav.jianguoyun.com/dav/',
    this.username = '',
    this.password = '',
    this.remoteDirectory = 'PrismVault',
    this.remoteFileName = 'vault.prism',
    this.autoSyncOnSave = false,
    this.lastSyncAt,
    this.lastSyncMessage = '',
  });

  bool get isConfigured =>
      serverUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  bool get isSyncEnabled => enabled && isConfigured;

  String get normalizedBaseUrl {
    final trimmed = serverUrl.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }

  String get normalizedDirectory {
    return remoteDirectory
        .trim()
        .replaceAll(RegExp(r'^/+'), '')
        .replaceAll(RegExp(r'/+$'), '');
  }

  String get normalizedFileName {
    final clean = remoteFileName.trim().replaceAll('/', '');
    return clean.isEmpty ? 'vault.prism' : clean;
  }

  Uri? get directoryUri {
    final base = normalizedBaseUrl;
    if (base.isEmpty) return null;
    final dir = normalizedDirectory;
    final raw = dir.isEmpty ? base : '$base$dir/';
    return Uri.tryParse(raw);
  }

  Uri? get remoteFileUri {
    final dirUri = directoryUri;
    if (dirUri == null) return null;
    return Uri.tryParse('${dirUri.toString()}$normalizedFileName');
  }

  WebDavConfig copyWith({
    bool? enabled,
    WebDavPreset? preset,
    String? serverUrl,
    String? username,
    String? password,
    String? remoteDirectory,
    String? remoteFileName,
    bool? autoSyncOnSave,
    DateTime? lastSyncAt,
    String? lastSyncMessage,
  }) {
    return WebDavConfig(
      enabled: enabled ?? this.enabled,
      preset: preset ?? this.preset,
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      password: password ?? this.password,
      remoteDirectory: remoteDirectory ?? this.remoteDirectory,
      remoteFileName: remoteFileName ?? this.remoteFileName,
      autoSyncOnSave: autoSyncOnSave ?? this.autoSyncOnSave,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'enabled': enabled,
        'preset': preset.id,
        'serverUrl': serverUrl,
        'username': username,
        'password': password,
        'remoteDirectory': remoteDirectory,
        'remoteFileName': remoteFileName,
        'autoSyncOnSave': autoSyncOnSave,
        'lastSyncAt': lastSyncAt?.toUtc().toIso8601String(),
        'lastSyncMessage': lastSyncMessage,
      };

  factory WebDavConfig.fromJson(Map<String, dynamic> json) {
    final serverUrl =
        json['serverUrl'] as String? ?? 'https://dav.jianguoyun.com/dav/';
    final username = json['username'] as String? ?? '';
    final password = json['password'] as String? ?? '';
    final hasLegacyCredentials =
        serverUrl.trim().isNotEmpty && username.trim().isNotEmpty && password.isNotEmpty;
    return WebDavConfig(
      enabled: json['enabled'] as bool? ?? hasLegacyCredentials,
      preset: WebDavPreset.fromId(json['preset'] as String?),
      serverUrl: serverUrl,
      username: username,
      password: password,
      remoteDirectory: json['remoteDirectory'] as String? ?? 'PrismVault',
      remoteFileName: json['remoteFileName'] as String? ?? 'vault.prism',
      autoSyncOnSave: json['autoSyncOnSave'] as bool? ?? false,
      lastSyncAt: json['lastSyncAt'] != null
          ? DateTime.tryParse(json['lastSyncAt'] as String)?.toUtc()
          : null,
      lastSyncMessage: json['lastSyncMessage'] as String? ?? '',
    );
  }
}

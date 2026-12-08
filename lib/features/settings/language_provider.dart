import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/storefuse_client.dart';
import '../../core/models/json_helpers.dart';
import 'store_language.dart';

class LanguageState {
  const LanguageState({
    this.available = const StoreLanguages(),
    this.code,
    this.revision = 0,
  });
  final StoreLanguages available;
  final String? code;
  final int revision;
  Locale get interfaceLocale =>
      available.find(code)?.interfaceLocale ?? const Locale('en');
  bool get contentRtl => available.find(code)?.rtl ?? false;
}

class LanguageController extends Notifier<LanguageState> {
  StoreFuseApiClient? _client;
  String? _store;
  @override
  LanguageState build() => const LanguageState();

  static String preferenceKey(String url) {
    final uri = Uri.parse(url);
    final normalized = Uri(
      scheme: uri.scheme.toLowerCase(),
      host: uri.host.toLowerCase(),
      port: uri.hasPort ? uri.port : null,
      path: uri.path.replaceFirst(RegExp(r'/+$'), ''),
    ).toString();
    return 'storefuse.language.$normalized';
  }

  Future<void> configure(JsonMap status, StoreFuseApiClient client) async {
    final store = preferenceKey(client.env.apiBaseUrl);
    final languages = StoreLanguages.fromStatus(status);
    var saved = _store == store ? state.code : null;
    if (saved == null && languages.enabled) {
      try {
        saved = await const FlutterSecureStorage().read(key: store);
      } catch (_) {
        /* Device/default remains usable. */
      }
    }
    final code = languages.choose(
      saved: saved,
      deviceLocales: WidgetsBinding.instance.platformDispatcher.locales,
    );
    _store = store;
    _client = client;
    client.setContentLanguage(
      languages.enabled ? code : null,
      languages.routes,
    );
    state = LanguageState(
      available: languages,
      code: code,
      revision: state.revision + (state.code != code ? 1 : 0),
    );
  }

  Future<void> select(String code) async {
    if (!state.available.enabled ||
        state.available.find(code) == null ||
        code == state.code) {
      return;
    }
    _client?.setContentLanguage(code, state.available.routes);
    state = LanguageState(
      available: state.available,
      code: code,
      revision: state.revision + 1,
    );
    if (_store != null) {
      try {
        await const FlutterSecureStorage().write(key: _store!, value: code);
      } catch (_) {
        /* Keep the choice for this session. */
      }
    }
  }
}

final languageProvider = NotifierProvider<LanguageController, LanguageState>(
  LanguageController.new,
);

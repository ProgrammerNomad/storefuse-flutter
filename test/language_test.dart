import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefuse_app/config/env.dart';
import 'package:storefuse_app/core/api/api_exception.dart';
import 'package:storefuse_app/core/api/storefuse_client.dart';
import 'package:storefuse_app/core/cache/memory_cache.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
import 'package:storefuse_app/core/widgets/confirm_dialog.dart';
import 'package:storefuse_app/features/settings/language_provider.dart';
import 'package:storefuse_app/features/settings/store_language.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

const status = <String, dynamic>{
  'catalog_multilingual': true,
  'languages': {
    'ready': true,
    'default': 'en',
    'routes': ['products', 'settings'],
    'items': [
      {
        'code': 'en',
        'locale': 'en-US',
        'native_name': 'English',
        'direction': 'ltr',
      },
      {
        'code': 'ar',
        'locale': 'ar',
        'native_name': 'العربية',
        'direction': 'rtl',
      },
    ],
  },
};

class LanguageTransport implements HttpClientAdapter {
  LanguageTransport(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => reply(options);
  @override
  void close({bool force = false}) {}
}

ResponseBody envelope(Map<String, dynamic> data) => ResponseBody.fromString(
  jsonEncode({'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('discovery gates switching and chooses saved, device, then default', () {
    final languages = StoreLanguages.fromStatus(status);
    expect(languages.enabled, isTrue);
    expect(
      languages.choose(saved: 'ar', deviceLocales: [const Locale('en')]),
      'ar',
    );
    expect(
      languages.choose(
        saved: 'removed',
        deviceLocales: [const Locale('ar', 'SA')],
      ),
      'ar',
    );
    expect(languages.choose(deviceLocales: [const Locale('fr')]), 'en');
    expect(languages.find('ar')!.rtl, isTrue);
    expect(StoreLanguages.fromStatus({}).enabled, isFalse);
    expect(
      StoreLanguages.fromStatus({
        'languages': {'ready': false},
      }).enabled,
      isFalse,
    );
  });

  test('preference key separates stores and removes URL noise', () {
    expect(
      LanguageController.preferenceKey(
        'https://SHOP.test/wp-json/storefuse/v1/?x=1#top',
      ),
      LanguageController.preferenceKey(
        'https://shop.test/wp-json/storefuse/v1',
      ),
    );
    expect(
      LanguageController.preferenceKey(
        'https://other.test/wp-json/storefuse/v1',
      ),
      isNot(
        LanguageController.preferenceKey(
          'https://shop.test/wp-json/storefuse/v1',
        ),
      ),
    );
  });

  test('Arabic and percent-encoded slugs encode once', () {
    final slug = Uri.encodeComponent('قميص');
    expect(StoreFuseApiClient.encodeSlug(slug), slug);
    expect(StoreFuseApiClient.encodeSlug('قميص'), slug);
    expect(StoreFuseApiClient.encodeSlug('50%'), '50%25');
  });

  test(
    'language scopes content reads while preserving session credentials',
    () async {
      final requests = <RequestOptions>[];
      final nonces = NonceStore()
        ..wpNonce = 'keep-wp'
        ..cartToken = 'keep-cart';
      final dio = Dio()
        ..httpClientAdapter = LanguageTransport((request) async {
          requests.add(request);
          return envelope({});
        });
      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: nonces,
        cache: MemoryCache(),
        dio: dio,
      );
      client.setContentLanguage('ar', {'products', 'settings'});
      await client.getProducts();
      await client.getSettings();
      await client.getCart();
      await client.authMe();
      expect(
        requests.take(2).every((r) => r.queryParameters['lang'] == 'ar'),
        isTrue,
      );
      expect(
        requests.skip(2).every((r) => !r.queryParameters.containsKey('lang')),
        isTrue,
      );
      client.setContentLanguage('en', {'products', 'settings'});
      expect(nonces.wpNonce, 'keep-wp');
      expect(nonces.cartToken, 'keep-cart');
    },
  );

  test(
    'late responses from previous language cannot enter the cache',
    () async {
      final pending = Completer<ResponseBody>();
      final sent = Completer<void>();
      final dio = Dio()
        ..httpClientAdapter = LanguageTransport((request) async {
          if (request.queryParameters['lang'] == 'en') {
            sent.complete();
            return pending.future;
          }
          return envelope({'title': 'العربية'});
        });
      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore(),
        cache: MemoryCache(),
        dio: dio,
      );
      client.setContentLanguage('en', {'settings'});
      final old = client.getSettings();
      final rejected = expectLater(
        old,
        throwsA(
          isA<StoreFuseApiException>().having(
            (e) => e.code,
            'code',
            'language_changed',
          ),
        ),
      );
      await sent.future;
      client.setContentLanguage('ar', {'settings'});
      pending.complete(envelope({'title': 'English'}));
      await rejected;
      expect((await client.getSettings()).data['title'], 'العربية');
    },
  );

  test('language choice persists per store', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
    );
    final controller = container.read(languageProvider.notifier);
    await controller.configure(status, client);
    await controller.select('ar');
    expect(
      container.read(languageProvider).interfaceLocale,
      const Locale('ar'),
    );
    final next = ProviderContainer();
    addTearDown(next.dispose);
    await next.read(languageProvider.notifier).configure(status, client);
    expect(next.read(languageProvider).code, 'ar');
  });

  testWidgets(
    'Arabic controls use RTL and fit a narrow screen with large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showConfirmDialog(
                  context,
                  title: AppLocalizations.of(context)!.signOut,
                  message: AppLocalizations.of(
                    context,
                  )!.youWillNeedToSignInAgainToAccessYourAccount,
                ),
                child: Text(AppLocalizations.of(context)!.signOut),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('تسجيل الخروج'))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد'), findsOneWidget);
      expect(find.text('إلغاء'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

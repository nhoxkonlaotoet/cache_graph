import 'dart:convert';
import 'dart:typed_data';

import 'package:cache_graph/api_cache.dart';
import 'package:cache_graph/model/api_cache_config.dart';
import 'package:cache_graph/model/api_cache_relationship.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final server = DemoApiAdapter();
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = server;

  ApiCache.configure(
    isEnabled: () => true,
    configs: () => const [
      ApiCacheConfig(
        paths: ['v1/items'],
        ttl: null,
        scope: ApiCacheScope.loginSession,
      ),
    ],
    relationships: () => const [
      ApiCacheRelationship(
        writePaths: [ApiCacheWritePath(path: 'v1/items')],
        stalePaths: [ApiCacheStalePath(path: 'v1/items')],
      ),
    ],
  );
  dio.interceptors.addAll([
    ApiCache.readCacheInterceptor,
    ApiCache.writeCacheInterceptor,
    ApiCache.staleCacheInterceptor,
  ]);

  ApiCache.startLoginSession();
  await ApiCache.openDatabase(id: 'cache-graph-example');
  runApp(DemoApp(dio: dio, server: server));
}

class DemoApiAdapter implements HttpClientAdapter {
  final List<int> _items = [1];
  int getCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path != '/v1/items') {
      return _jsonResponse({'error': 'not_found'}, 404);
    }
    if (options.method == 'GET') {
      getCount++;
      return _jsonResponse({'items': _items}, 200);
    }
    if (options.method == 'POST') {
      _items.add(_items.last + 1);
      return _jsonResponse({'items': _items}, 201);
    }
    return _jsonResponse({'error': 'method_not_allowed'}, 405);
  }

  ResponseBody _jsonResponse(Map<String, Object> data, int statusCode) {
    return ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );
  }

  @override
  void close({bool force = false}) {}
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key, required this.dio, required this.server});

  final Dio dio;
  final DemoApiAdapter server;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: DemoPage(dio: dio, server: server),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key, required this.dio, required this.server});

  final Dio dio;
  final DemoApiAdapter server;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  List<int> _items = [];
  String? _status;
  bool _busy = false;

  Future<void> _loadItems() async {
    setState(() => _busy = true);
    try {
      final response = await widget.dio.get<Map<String, dynamic>>('/v1/items');
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _items = (response.data!['items'] as List).cast<int>();
        _status = response.requestOptions.extra['api_response_cache_hit'] == true
            ? l10n.cacheStatus
            : l10n.networkStatus;
      });
    } catch (error) {
      debugPrint('Demo GET failed: $error');
      if (mounted) setState(() => _status = AppLocalizations.of(context)!.errorStatus);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addItem() async {
    setState(() => _busy = true);
    try {
      await widget.dio.post('/v1/items');
      if (!mounted) return;
      setState(() => _status = AppLocalizations.of(context)!.addedStatus);
    } catch (error) {
      debugPrint('Demo POST failed: $error');
      if (mounted) setState(() => _status = AppLocalizations.of(context)!.errorStatus);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.instructions),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  children: [
                    FilledButton(
                      onPressed: _busy ? null : _loadItems,
                      child: Text(l10n.loadItems),
                    ),
                    OutlinedButton(
                      onPressed: _busy ? null : _addItem,
                      child: Text(l10n.addItem),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(_status ?? l10n.initialStatus),
                Text(l10n.networkCount(widget.server.getCount)),
                Text(l10n.itemCount(_items.length)),
                const SizedBox(height: 12),
                ..._items.map((id) => Text(l10n.itemNumber(id))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

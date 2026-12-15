import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:mangayomi_core/utils/app_globals.dart' show webViewEnvironment;
import 'package:mangayomi_core/services/remote_webview/darwin_request_interceptor.dart';
import 'package:mangayomi_core/services/remote_webview/remote_webview_channel.dart';
import 'package:mangayomi_core/services/remote_webview/remote_webview_config.dart';
import 'package:mangayomi_core/utils/log/log.dart';

/// One `android.webkit.WebView` of an extension, hosted here as a headless
/// WebView.
///
/// Commands from the extension server drive it; its lifecycle goes back as
/// events in the order the engine produced them. The decisions Android makes
/// synchronously — `shouldInterceptRequest`, `shouldOverrideUrlLoading` and
/// JavaScript interface calls — hold the page until the extension answers.
class RemoteWebViewSession {
  RemoteWebViewSession({
    required this.id,
    required this._channel,
    this.onClosed,
  });

  final String id;
  final RemoteWebViewChannel _channel;

  /// Called once the WebView went away on its own (its process died).
  final void Function(RemoteWebViewSession session)? onClosed;

  static const _decisionTimeout = Duration(seconds: 30);

  HeadlessInAppWebView? _webView;
  InAppWebViewController? _controller;
  Future<InAppWebViewController>? _creating;
  RemoteWebViewConfig _config = const RemoteWebViewConfig();
  bool _nativeInterception = false;
  bool _disposed = false;

  /// The navigation this session started itself. Android does not consult
  /// `shouldOverrideUrlLoading` for `loadUrl`, only for what follows it.
  String? _programmaticUrl;

  /// Keeps events in engine order even when building one awaits (cookies).
  Future<void> _events = Future.value();

  static bool get _isApple => Platform.isIOS || Platform.isMacOS;

  JavascriptInterfaceTransport get _javascriptTransport {
    // Apple's WKUIDelegate and Android answer prompt() synchronously; WebView2
    // has no prompt callback in the plugin but intercepts requests.
    if (_isApple || Platform.isAndroid) {
      return JavascriptInterfaceTransport.prompt;
    }
    if (Platform.isWindows) return JavascriptInterfaceTransport.syncXhr;
    return JavascriptInterfaceTransport.handler;
  }

  /// Runs a command from the extension server.
  Future<Object?> handle(String method, Map<String, dynamic> params) async {
    if (_disposed) throw RemoteWebViewException('WebView was destroyed');
    switch (method) {
      case 'loadUrl':
        final url = params['url'] as String;
        final controller = await _prepare(params);
        _programmaticUrl = url;
        await controller.loadUrl(
          urlRequest: URLRequest(
            url: WebUri(url),
            headers: _stringMap(params['headers']),
          ),
        );
        return null;
      case 'postUrl':
        final url = params['url'] as String;
        final controller = await _prepare(params);
        _programmaticUrl = url;
        await controller.postUrl(
          url: WebUri(url),
          postData: base64Decode(params['body'] as String? ?? ''),
        );
        return null;
      case 'loadData':
        final controller = await _prepare(params);
        final baseUrl = params['baseUrl'] as String?;
        final historyUrl = params['historyUrl'] as String?;
        _programmaticUrl = baseUrl;
        await controller.loadData(
          data: params['data'] as String? ?? '',
          mimeType: params['mimeType'] as String? ?? 'text/html',
          encoding: params['encoding'] as String? ?? 'utf-8',
          baseUrl: WebUri(baseUrl ?? 'about:blank'),
          historyUrl: historyUrl == null ? null : WebUri(historyUrl),
        );
        return null;
      case 'evaluateJavascript':
        // Runs on the current page: a configuration change only applies to
        // the next navigation, as on Android.
        final controller =
            _controller ??
            await (_creating ?? _configured(_configFrom(params)));
        final result = await controller.evaluateJavascript(
          source: params['script'] as String? ?? '',
        );
        // Android hands back the value JSON-encoded ("null" when there is none).
        try {
          return jsonEncode(result);
        } catch (_) {
          return jsonEncode(result?.toString());
        }
      case 'stopLoading':
        await _controller?.stopLoading();
        return null;
      case 'reload':
        await _controller?.reload();
        return null;
      case 'goBack':
        await _controller?.goBack();
        return null;
      case 'goForward':
        await _controller?.goForward();
        return null;
      default:
        throw RemoteWebViewException('Unknown WebView command $method');
    }
  }

  /// Native `shouldInterceptRequest` for iOS and macOS, see
  /// [DarwinRequestInterceptor]. Returns null to load from the network.
  Future<Map<String, Object?>?> interceptForDarwin(
    Map<String, dynamic> request,
  ) async {
    if (_disposed || !_config.interceptRequests) return null;
    final result = await _ask('shouldInterceptRequest', {
      'url': request['url'],
      'method': request['method'] ?? 'GET',
      'headers': _stringMap(request['headers']),
      'isForMainFrame': request['isForMainFrame'] ?? false,
      'isRedirect': false,
      'hasGesture': false,
    });
    if (result is! Map) return null;
    return {
      'statusCode': (result['statusCode'] as num?)?.toInt() ?? 200,
      'reasonPhrase': result['reasonPhrase'] as String? ?? 'OK',
      'mimeType': result['mimeType'],
      'encoding': result['encoding'],
      'headers': _stringMap(result['headers']),
      'body': base64Decode(result['body'] as String? ?? ''),
    };
  }

  Future<void> dispose() async {
    _disposed = true;
    await _disposeWebView();
  }

  // ---------------------------------------------------------------------------
  // WebView lifecycle
  // ---------------------------------------------------------------------------

  /// The WebView configured as the command asks, creating it when needed.
  Future<InAppWebViewController> _prepare(Map<String, dynamic> params) async {
    final config = _configFrom(params);
    if (params['cookies'] case final List cookies when cookies.isNotEmpty) {
      // Cookies need a WebView on Windows, so they go in after creation.
      final controller = await _configured(config);
      await _installCookies(controller, cookies, params['url'] as String?);
      return controller;
    }
    return _configured(config);
  }

  RemoteWebViewConfig _configFrom(Map<String, dynamic> params) =>
      params.containsKey('config')
      ? RemoteWebViewConfig.fromJson(
          (params['config'] as Map?)?.cast<String, dynamic>(),
        )
      : _config;

  Future<InAppWebViewController> _configured(RemoteWebViewConfig config) async {
    final creating = _creating;
    if (creating != null) return creating;
    final existing = _controller;
    if (existing != null) {
      if (config == _config) return existing;
      // Request interception is fixed when a WebView is created; a change only
      // happens before a navigation, so starting over loses nothing.
      if (config.interceptRequests != _config.interceptRequests ||
          config.overrideUrlLoading != _config.overrideUrlLoading) {
        await _disposeWebView();
      } else {
        _config = config;
        await existing.setSettings(settings: _settings(config));
        await existing.removeAllUserScripts();
        final scripts = _userScripts(config);
        if (scripts.isNotEmpty) {
          await existing.addUserScripts(userScripts: scripts);
        }
        return existing;
      }
    }
    final future = _create(config);
    _creating = future;
    try {
      return await future;
    } finally {
      _creating = null;
    }
  }

  Future<InAppWebViewController> _create(RemoteWebViewConfig config) async {
    _config = config;
    _nativeInterception =
        _isApple &&
        config.interceptRequests &&
        await DarwinRequestInterceptor.available;
    final created = Completer<InAppWebViewController>();
    final webView = HeadlessInAppWebView(
      webViewEnvironment: webViewEnvironment,
      initialSettings: _settings(config),
      initialUserScripts: UnmodifiableListView(_userScripts(config)),
      onWebViewCreated: (controller) {
        _controller = controller;
        controller.addJavaScriptHandler(
          handlerName: javascriptInterfaceHandler,
          callback: (args) =>
              _callInterface(args.isEmpty ? null : args.first?.toString()),
        );
        if (!created.isCompleted) created.complete(controller);
      },
      onLoadStart: (controller, url) =>
          _emit('pageStarted', () async => {'url': url?.toString()}),
      onLoadStop: (controller, url) => _emit(
        'pageFinished',
        () async => {
          'url': url?.toString(),
          'cookies': await _cookies(controller, url),
        },
      ),
      onProgressChanged: (controller, progress) =>
          _emit('progressChanged', () async => {'progress': progress}),
      onTitleChanged: (controller, title) =>
          _emit('receivedTitle', () async => {'title': title ?? ''}),
      onReceivedError: (controller, request, error) {
        final code = androidErrorCode(error.type);
        if (code == null) return;
        _emit(
          'receivedError',
          () async => {
            ..._request(request),
            'errorCode': code,
            'description': error.description,
          },
        );
      },
      onReceivedHttpError: (controller, request, response) => _emit(
        'receivedHttpError',
        () async => {
          ..._request(request),
          'statusCode': response.statusCode,
          'reasonPhrase': response.reasonPhrase,
          'responseHeaders': response.headers ?? const {},
          'mimeType': response.contentType,
          'encoding': response.contentEncoding,
        },
      ),
      onConsoleMessage: (controller, message) => _emit(
        'consoleMessage',
        () async => {
          'message': message.message,
          'level': androidConsoleLevel(message.messageLevel),
        },
      ),
      onLoadResource: (controller, resource) =>
          _emit('loadResource', () async => {'url': resource.url?.toString()}),
      onUpdateVisitedHistory: (controller, url, isReload) => _emit(
        'updateVisitedHistory',
        () async => {
          'url': url?.toString(),
          'isReload': isReload ?? false,
          'canGoBack': await controller.canGoBack(),
          'canGoForward': await controller.canGoForward(),
        },
      ),
      shouldOverrideUrlLoading: (controller, action) =>
          _shouldOverrideUrlLoading(action),
      shouldInterceptRequest: (controller, request) =>
          _shouldInterceptRequest(request),
      onJsPrompt: (controller, request) async {
        final message = request.message ?? '';
        if (message.startsWith(javascriptInterfacePromptPrefix)) {
          return JsPromptResponse(
            handledByClient: true,
            action: JsPromptResponseAction.CONFIRM,
            value: await _callInterface(
              message.substring(javascriptInterfacePromptPrefix.length),

// Verifies the visual contract of [EditableAvatar]: camera badge always
// present in the idle state, placeholder person icon when photoUrl is null,
// and NO placeholder icon when a URL is provided. We deliberately never tap
// the widget — that would trigger image_picker + Cloudinary upload.
//
// NetworkImage tries to fetch over HTTP during widget tests; we wrap the
// "with photoUrl" test in HttpOverrides to serve a transparent 1x1 PNG so
// the image resolver doesn't throw.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/widgets/editable_avatar.dart';

Widget _host(Widget child) => ProviderScope(
      child: MaterialApp(home: Scaffold(body: Center(child: child))),
    );

// 1x1 transparent PNG.
final Uint8List _kTransparentPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = false;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => _kTransparentPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_kTransparentPng]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('EditableAvatar', () {
    testWidgets('renders camera badge icon when idle', (tester) async {
      await tester.pumpWidget(_host(
        const EditableAvatar(uid: 'u1', photoUrl: null),
      ));
      expect(find.byIcon(Icons.camera_alt), findsOneWidget);
    });

    testWidgets('falls back to person placeholder when photoUrl is null',
        (tester) async {
      await tester.pumpWidget(_host(
        const EditableAvatar(uid: 'u1', photoUrl: null),
      ));
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('hides the placeholder when a photoUrl is provided',
        (tester) async {
      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(_host(
          const EditableAvatar(
            uid: 'u1',
            photoUrl: 'https://example.com/a.jpg',
          ),
        ));
        expect(find.byIcon(Icons.person), findsNothing);
        // Camera badge is still visible in the idle state.
        expect(find.byIcon(Icons.camera_alt), findsOneWidget);
      }, createHttpClient: (_) => _FakeHttpClient());
    });

    testWidgets('does not show a progress indicator in the idle state',
        (tester) async {
      await tester.pumpWidget(_host(
        const EditableAvatar(uid: 'u1', photoUrl: null),
      ));
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/content_assets.dart';

class PendingAssets extends AssetBundle {
  final requests = <String, Completer<String>>{};
  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      (requests[key] = Completer<String>()).future;
  @override
  Future<ByteData> load(String key) => throw UnimplementedError();
}

void main() {
  test('starts all requests together and preserves keys when completed out of order', () async {
    final bundle = PendingAssets();
    final pending = loadContentAssets(bundle: bundle);
    expect(bundle.requests, hasLength(17));
    for (final entry in bundle.requests.entries.toList().reversed) {
      entry.value.complete('content for ${entry.key}');
    }
    final content = await pending;
    for (final key in bundle.requests.keys) {
      expect(content[key.substring('assets/'.length)], 'content for $key');
    }
  });
  test(
    'reports failed requests instead of opening with partial content',
    () async {
      final bundle = PendingAssets();
      final pending = loadContentAssets(bundle: bundle);
      final failure = expectLater(pending, throwsStateError);
      bundle.requests.values.first.completeError(
        StateError('Unavailable asset'),
      );
      for (final request in bundle.requests.values.skip(1)) {
        request.complete('{}');
      }
      await failure;
    },
  );
}

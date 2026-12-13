import 'dart:async';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/storage/pack_storage.dart';

void main() {
  testWidgets('a photo that failed to load is tried again next time', (
    tester,
  ) async {
    var loads = 0;
    final photo = FaceImage('p1/front', Object(), () async {
      loads++;
      throw const SocketException('offline');
    });

    Future<void> show() => tester.runAsync(() async {
      final failed = Completer<void>();
      photo
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) {},
              onError: (_, _) {
                if (!failed.isCompleted) failed.complete();
              },
            ),
          );
      await failed.future;
      await pumpEventQueue();
    });

    await show();
    expect(loads, 1);
    expect(imageCache.statusForKey(photo).untracked, isTrue);

    await show();
    expect(loads, 2);
  });
}

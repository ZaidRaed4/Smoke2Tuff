import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/storage/face_files.dart';
import 'package:smoke2tuff/data/storage/face_files_io.dart';

void main() {
  late Directory temp;
  late DiskFaceFiles files;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('faces');
    files = DiskFaceFiles(() async => Directory('${temp.path}/u1'));
  });

  tearDown(() => temp.delete(recursive: true));

  final jpeg = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3]);

  test('photos written to the phone are read back after a restart', () async {
    await files.write('p1/front', jpeg);
    final reopened = DiskFaceFiles(() async => Directory('${temp.path}/u1'));
    expect(await reopened.read('p1/front'), jpeg);
    expect(await reopened.read('p1/back'), isNull);
  });

  test('deleting a pack removes only its photos', () async {
    await files.write('p1/front', jpeg);
    await files.write('p1/top', jpeg);
    await files.write('p2/front', jpeg);
    await files.deletePack('p1');
    expect(await files.read('p1/front'), isNull);
    expect(await files.read('p1/top'), isNull);
    expect(await files.read('p2/front'), jpeg);
  });

  test('a photo on the phone is used without downloading', () async {
    await files.write('p1/front', jpeg);
    var downloads = 0;
    final bytes = await loadFace(
      'p1/front',
      fresh: {},
      files: files,
      download: () async {
        downloads++;
        return null;
      },
    );
    expect(bytes, jpeg);
    expect(downloads, 0);
  });

  test('a downloaded photo is kept on the phone', () async {
    final bytes = await loadFace(
      'p1/front',
      fresh: {},
      files: files,
      download: () async => jpeg,
    );
    expect(bytes, jpeg);
    expect(await files.read('p1/front'), jpeg);
  });

  test('a failed download is retried', () async {
    var tries = 0;
    final bytes = await loadFace(
      'p1/front',
      fresh: {},
      files: files,
      pause: Duration.zero,
      download: () async {
        if (++tries < 3) throw const SocketException('offline');
        return jpeg;
      },
    );
    expect(bytes, jpeg);
    expect(tries, 3);
  });

  test('a photo missing from the cloud is not downloaded again', () async {
    var tries = 0;
    await expectLater(
      loadFace(
        'p1/front',
        fresh: {},
        files: files,
        pause: Duration.zero,
        download: () async {
          tries++;
          return null;
        },
      ),
      throwsA(isA<MissingPhoto>()),
    );
    expect(tries, 1);
  });

  test('a copy saved on the phone while waiting is used', () async {
    var tries = 0;
    final bytes = await loadFace(
      'p1/front',
      fresh: {},
      files: files,
      pause: Duration.zero,
      download: () async {
        tries++;
        await files.write('p1/front', jpeg);
        throw const SocketException('offline');
      },
    );
    expect(bytes, jpeg);
    expect(tries, 1);
  });

  test('downloads run two at a time, in the order asked', () async {
    final queue = DownloadQueue();
    final gates = List.generate(5, (_) => Completer<void>());
    final started = <int>[];
    var running = 0;
    var most = 0;
    final done = [
      for (var i = 0; i < 5; i++)
        queue.run(() async {
          started.add(i);
          most = max(most, ++running);
          await gates[i].future;
          running--;
          return i;
        }),
    ];
    await pumpEventQueue();
    expect(started, [0, 1]);
    gates[1].complete();
    await pumpEventQueue();
    expect(started, [0, 1, 2]);
    for (final gate in gates) {
      if (!gate.isCompleted) gate.complete();
    }
    expect(await Future.wait(done), [0, 1, 2, 3, 4]);
    expect(started, [0, 1, 2, 3, 4]);
    expect(most, 2);
  });

  test('a failed download frees its place in the queue', () async {
    final queue = DownloadQueue(1);
    await expectLater(
      queue.run<void>(() async => throw const SocketException('offline')),
      throwsA(isA<SocketException>()),
    );
    expect(await queue.run(() async => 7), 7);
  });

  test('a photo that never arrives reports the last error', () async {
    await expectLater(
      loadFace(
        'p1/front',
        fresh: {},
        files: files,
        pause: Duration.zero,
        download: () async => throw const SocketException('offline'),
      ),
      throwsA(isA<SocketException>()),
    );
  });
}

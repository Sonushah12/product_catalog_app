
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog_app/services/background_remover.dart';

PlatformException downloading() => PlatformException(
    code: 'Subject segmentation failure!',
    message: 'Waiting for the subject segmentation optional module to be downloaded. Please wait.');

void main() {
  test('visibleBounds trims transparent margins', () {
    final rgba = ByteData(4 * 3 * 4);
    expect(visibleBounds(rgba, 4, 3), isNull);
    rgba.setUint8((1 * 4 + 1) * 4 + 3, 255);
    rgba.setUint8((2 * 4 + 2) * 4 + 3, 255);
    expect(visibleBounds(rgba, 4, 3), const Rect.fromLTRB(1, 1, 3, 3));
  });

  test('retries while the model downloads, then succeeds', () async {
    var calls = 0;
    final result = await retryWhileModelDownloads(() async {
      if (++calls < 3) throw downloading();
      return 'ok';
    }, wait: Duration.zero);
    expect(result, 'ok');
    expect(calls, 3);
  });

  test('gives a friendly message when the download never finishes', () async {
    var calls = 0;
    await expectLater(
      retryWhileModelDownloads(() async {
        calls++;
        throw downloading();
      }, attempts: 4, wait: Duration.zero),
      throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('still downloading'))),
    );
    expect(calls, 4);
  });

  test('other errors are not retried', () async {
    var calls = 0;
    await expectLater(
      retryWhileModelDownloads(() async {
        calls++;
        throw PlatformException(code: 'x', message: 'bad image');
      }, wait: Duration.zero),
      throwsA(isA<PlatformException>()),
    );
    expect(calls, 1);
  });
}

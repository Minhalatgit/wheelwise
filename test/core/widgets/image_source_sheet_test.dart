import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/widgets/image_source_sheet.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<void> openSheet(
    WidgetTester tester,
    void Function(ImageSourceType?) onResult,
  ) async {
    await tester.pumpApp(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                onResult(await showImageSourceSheet(context)),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final (label, source) in [
    ('Take a photo', ImageSourceType.camera),
    ('Choose from gallery', ImageSourceType.gallery),
  ]) {
    testWidgets('returns $source', (tester) async {
      ImageSourceType? result;
      await openSheet(tester, (value) => result = value);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(result, source);
    });
  }

  testWidgets('returns null when dismissed', (tester) async {
    ImageSourceType? result = ImageSourceType.camera;
    await openSheet(tester, (value) => result = value);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
}

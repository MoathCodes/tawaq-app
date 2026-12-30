import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/app/desktop/semantics_on_demand.dart';

void main() {
  test('describes the screen only while a screen reader is there', () async {
    final reader = StreamController<bool>();
    final binding = OnDemandSemanticsBinding(
      assistiveTechnology: reader.stream,
    );
    Future<void> say(bool there) async {
      reader.add(there);
      await pumpEventQueue();
    }

    // Flutter asks once at the start on Linux, whether or not anyone listens.
    binding.ensureSemantics();
    expect(binding.semanticsEnabled, isFalse);

    await say(true);
    expect(binding.semanticsEnabled, isTrue);
    await say(true);
    await say(false);
    expect(binding.semanticsEnabled, isFalse);

    final own = binding.ensureSemantics();
    expect(binding.semanticsEnabled, isTrue, reason: 'the app asked itself');
    await say(true);
    await say(false);
    expect(binding.semanticsEnabled, isTrue);
    own.dispose();
    expect(binding.semanticsEnabled, isFalse);
  });
}

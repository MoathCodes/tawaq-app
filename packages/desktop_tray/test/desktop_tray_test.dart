import 'dart:async';

import 'package:desktop_tray/desktop_tray.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Listener with DesktopTrayListener {
  int activations = 0;
  TrayMenuItem? selected;

  @override
  void onTrayIconMouseUp() => activations++;

  @override
  void onTrayMenuItemClick(TrayMenuItem item) => selected = item;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('desktop_tray');
  const codec = StandardMethodCodec();
  late _Listener listener;

  Future<void> send(MethodCall call) {
    final done = Completer<void>();
    binding.channelBuffers.push(
      'desktop_tray',
      codec.encodeMethodCall(call),
      (_) => done.complete(),
    );
    return done.future;
  }

  setUp(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => true,
    );
    listener = _Listener();
    desktopTray.addListener(listener);
  });

  tearDown(() async {
    await desktopTray.destroy();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('primary activation reaches the completion callback on each click', () async {
    await send(const MethodCall('onTrayIconMouseUp'));
    await send(const MethodCall('onTrayIconMouseUp'));
    expect(listener.activations, 2);
  });

  test('a click in an open menu runs the item as it is now', () async {
    final ran = <String>[];
    TrayMenu menu(String label) => TrayMenu(
      items: [
        TrayMenuItem.submenu(
          key: 'times',
          label: label,
          children: [
            TrayMenuItem(
              key: 'show',
              label: label,
              onSelected: () => ran.add(label),
            ),
          ],
        ),
      ],
    );
    final shown = menu('Show Tawaq');
    await desktopTray.setContextMenu(shown);
    await desktopTray.setContextMenu(menu('Hide Tawaq'));
    await send(
      MethodCall('onTrayMenuItemClick', {'id': shown.findByKey('show')!.id}),
    );
    expect(ran, ['Hide Tawaq']);
    expect(listener.selected?.label, 'Hide Tawaq');
  });

  test('a click on a row that is gone does nothing', () async {
    final gone = TrayMenuItem(key: 'stop', label: 'Stop adhan');
    await desktopTray.setContextMenu(TrayMenu(items: [gone]));
    await desktopTray.setContextMenu(const TrayMenu(items: []));
    await send(MethodCall('onTrayMenuItemClick', {'id': gone.id}));
    expect(listener.selected, isNull);
  });

  test('ids are never zero, and differ between keys', () {
    final ids = [
      TrayMenuItem(label: '').id,
      TrayMenuItem(key: 'a', label: '').id,
      TrayMenuItem.separator(key: 'b').id,
    ];
    expect(ids, everyElement(isPositive));
    expect(ids.toSet(), hasLength(3));
    expect(TrayMenuItem(key: 'a', label: 'x').id, ids[1]);
  });

  test('a menu that looks the same is sent once', () async {
    final sent = <MethodCall>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      sent.add(call);
      return true;
    });
    TrayMenu menu({bool rtl = false}) => TrayMenu(
      rtl: rtl,
      items: [
        TrayMenuItem(key: 'a', label: 'A', onSelected: () {}),
        TrayMenuItem.separator(key: 'line'),
        TrayMenuItem.submenu(key: 'more', label: 'More', children: const []),
      ],
    );
    await desktopTray.setContextMenu(menu());
    await desktopTray.setContextMenu(menu());
    expect(sent, hasLength(1));
    await desktopTray.setContextMenu(menu(rtl: true));
    expect(sent, hasLength(2));
    final items = sent.last.arguments['menu']['items'] as List;
    expect(items.last['submenu']['rtl'], isTrue);
    await desktopTray.destroy();
    await desktopTray.setContextMenu(menu(rtl: true));
    expect(sent.last.method, 'setContextMenu');
  });

  test('destroy drops listeners and a recreated tray receives activation', () async {
    await desktopTray.destroy();
    await send(const MethodCall('onTrayIconMouseUp'));
    expect(listener.activations, 0);
    desktopTray.addListener(listener);
    await send(const MethodCall('onTrayIconMouseUp'));
    expect(listener.activations, 1);
  });
}

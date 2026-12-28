/// Self-contained menu item model for the desktop system tray.
///
/// An item with a [key] has the same [id] every time a menu is built, so the
/// native menu can be updated while it is open and a click always finds the
/// current item. Keys must be unique within a menu. An item without a key gets
/// a new [id] each time.
class TrayMenuItem {
  TrayMenuItem({
    required this.label,
    this.key,
    this.disabled = false,
    this.onSelected,
  }) : type = TrayMenuItemType.normal,
       id = _idOf(key),
       checked = null,
       children = null;

  TrayMenuItem.separator({this.key})
    : type = TrayMenuItemType.separator,
      id = _idOf(key),
      label = '',
      disabled = false,
      checked = null,
      onSelected = null,
      children = null;

  TrayMenuItem.checkbox({
    required this.label,
    this.key,
    this.checked = false,
    this.disabled = false,
    this.onSelected,
  }) : type = TrayMenuItemType.checkbox,
       id = _idOf(key),
       children = null;

  TrayMenuItem.submenu({
    required this.label,
    required List<TrayMenuItem> this.children,
    this.key,
    this.disabled = false,
  }) : type = TrayMenuItemType.submenu,
       id = _idOf(key),
       onSelected = null,
       checked = null;

  // Zero is the root of the menu on Linux.
  static int _lastId = 0;
  static final Map<String, int> _idByKey = {};

  static int _idOf(String? key) =>
      key == null ? ++_lastId : _idByKey[key] ??= ++_lastId;

  /// Unique numeric id used by the native layer for callback matching.
  final int id;

  /// Called when the item is chosen.
  final void Function()? onSelected;

  /// Item type: normal, separator, checkbox, or submenu.
  final TrayMenuItemType type;

  /// Display text shown in the menu.
  final String label;

  /// Application-level key for identifying the item in Dart callbacks.
  final String? key;

  /// Whether the item is greyed out / non-interactive.
  final bool disabled;

  /// Checked state for checkbox items (`null` for non-checkbox items).
  final bool? checked;

  /// Child items for submenu entries.
  final List<TrayMenuItem>? children;

  /// Serialise to a map understood by the native method-channel codec.
  Map<String, dynamic> toJson({bool rtl = false}) {
    return {
      'id': id,
      'type': type.name,
      'label': label,
      'disabled': disabled,
      if (checked != null) 'checked': checked,
      if (children != null) 'submenu': TrayMenu(items: children!, rtl: rtl).toJson(),
    };
  }
}

/// Type discriminator for [TrayMenuItem].
enum TrayMenuItemType { normal, separator, checkbox, submenu }

/// A complete tray context-menu consisting of a flat list of [TrayMenuItem]s.
class TrayMenu {
  const TrayMenu({required this.items, this.rtl = false});

  final List<TrayMenuItem> items;

  /// Whether the menu reads from right to left.
  final bool rtl;

  /// Find the first item whose [TrayMenuItem.key] equals [key], or `null`.
  TrayMenuItem? findByKey(String key) {
    for (final item in items) {
      if (item.key == key) return item;
      final nested = _findInChildren(item.children, key);
      if (nested != null) return nested;
    }
    return null;
  }

  /// Find the first item whose [TrayMenuItem.id] equals [id], or `null`.
  TrayMenuItem? findById(int id) {
    for (final item in items) {
      if (item.id == id) return item;
      final nested = _findByIdInChildren(item.children, id);
      if (nested != null) return nested;
    }
    return null;
  }

  static TrayMenuItem? _findInChildren(List<TrayMenuItem>? children, String key) {
    if (children == null) return null;
    for (final child in children) {
      if (child.key == key) return child;
      final nested = _findInChildren(child.children, key);
      if (nested != null) return nested;
    }
    return null;
  }

  static TrayMenuItem? _findByIdInChildren(List<TrayMenuItem>? children, int id) {
    if (children == null) return null;
    for (final child in children) {
      if (child.id == id) return child;
      final nested = _findByIdInChildren(child.children, id);
      if (nested != null) return nested;
    }
    return null;
  }

  /// Serialise for the platform channel.
  Map<String, dynamic> toJson() {
    return {'items': items.map((e) => e.toJson(rtl: rtl)).toList(), 'rtl': rtl};
  }
}

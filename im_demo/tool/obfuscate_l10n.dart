// Post-process flutter gen-l10n output for release builds.
// Usage (from im_demo): dart run tool/obfuscate_l10n.dart

import 'dart:io';

import 'package:common/obfuscated_string.dart';

final _importLine = "import 'package:common/obfuscated_string.dart';";

final _getterPattern = RegExp(
  r"String get (\w+) => '((?:\\'|[^'])*)';",
);
final _returnPattern = RegExp(
  r"return '((?:\\'|[^'])*)';",
);

void main() {
  final dir = Directory('lib/l10n/demo_localization');
  if (!dir.existsSync()) {
    stderr.writeln('Run flutter gen-l10n first.');
    exit(1);
  }

  var patched = 0;
  for (final entity in dir.listSync()) {
    if (entity is! File) continue;
    final name = entity.uri.pathSegments.last;
    if (!name.startsWith('demo_kit_client_localizations_')) continue;
    if (name == 'demo_kit_client_localizations.dart') continue;
    patched += _patchFile(entity);
  }
  stdout.writeln('Obfuscated string literals in $patched file(s).');
}

int _patchFile(File file) {
  var content = file.readAsStringSync();
  if (content.contains('ObfuscatedString.decode')) {
    return 0;
  }

  content = content.replaceAllMapped(_getterPattern, (match) {
    final plain = _unescapeDartString(match.group(2)!);
    final encoded = ObfuscatedString.encode(plain);
    return "String get ${match.group(1)} => ObfuscatedString.decode(${_formatList(encoded)});";
  });

  content = content.replaceAllMapped(_returnPattern, (match) {
    final plain = _unescapeDartString(match.group(1)!);
    if (plain.contains(r'$')) {
      return match.group(0)!;
    }
    final encoded = ObfuscatedString.encode(plain);
    return 'return ObfuscatedString.decode(${_formatList(encoded)});';
  });

  if (!content.contains(_importLine)) {
    content = content.replaceFirst(
      "import 'demo_kit_client_localizations.dart';",
      "import 'demo_kit_client_localizations.dart';\n$_importLine",
    );
  }

  file.writeAsStringSync(content);
  return 1;
}

String _unescapeDartString(String raw) {
  return raw.replaceAll(r"\'", "'").replaceAll(r'\\', r'\');
}

String _formatList(List<int> bytes) {
  return '<int>[${bytes.join(', ')}]';
}

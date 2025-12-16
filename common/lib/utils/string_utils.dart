extension StringExtension on String? {
  String or(String? other) {
    if (this == null || this!.isEmpty) {
      return other ?? '';
    }
    return this!;
  }

  String orElse(String? other) {
    if (this == null || this!.isEmpty) {
      return other ?? '';
    }
    return this!;
  }
}

extension StringNotNullExtension on String {
  String or(String? other) {
    if (isEmpty) {
      return other ?? '';
    }
    return this;
  }
}

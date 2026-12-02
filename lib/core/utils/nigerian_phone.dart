class NigerianPhone {
  /// Checks whether the number is a valid Nigerian mobile-number format.
  static String? validate(String? value) {
    final phone = value?.trim() ?? '';

    if (phone.isEmpty) {
      return 'Enter your phone number.';
    }

    if (phone.length != 10) {
      return 'Enter all 10 digits after +234.';
    }

    // Common Nigerian mobile-number prefix ranges.
    final pattern = RegExp(r'^(70|80|81|90|91)\d{8}$');

    if (!pattern.hasMatch(phone)) {
      return 'Enter a valid Nigerian mobile number.';
    }

    return null;
  }

  /// Converts the 10-digit international-format input to the
  /// existing 11-digit Nigerian local format expected by our backend.
  static String toLocalFormat(String phone) {
    var value = phone.trim().replaceAll(RegExp(r'[\s-]'), '');

    if (value.startsWith('+234')) {
      value = '0${value.substring(4)}';
    } else if (value.startsWith('234')) {
      value = '0${value.substring(3)}';
    } else if (value.length == 10) {
      value = '0$value';
    }

    return value;
  }
}

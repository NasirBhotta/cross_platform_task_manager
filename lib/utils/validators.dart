class Validators {
  static String? notEmpty(String? value, {String message = 'Required'}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email required';
    final regex = RegExp(r'^.+@.+\..+$');
    if (!regex.hasMatch(value)) return 'Invalid email';
    return null;
  }

  static String? minLength(String? value, int min, {String? message}) {
    if (value == null || value.length < min) return message ?? 'Min $min chars';
    return null;
  }
}

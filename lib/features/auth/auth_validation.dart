final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  return _emailPattern.hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter a valid email address.';
}

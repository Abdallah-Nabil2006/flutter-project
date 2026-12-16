String? validateProfileName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter your profile name';
  }

  return null;
}

String? validateEmailOrContact(String? value) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) {
    return 'Please enter your email or contact number';
  }

  final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input);
  final phone = input.replaceAll(RegExp(r'[\s().-]'), '');
  final isPhone = RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone);

  if (!isEmail && !isPhone) {
    return 'Enter a valid email address or contact number';
  }

  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter a password';
  }

  if (value.trim().length < 6) {
    return 'Password must be at least 6 characters';
  }

  return null;
}

String? validateSearchQuery(String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }

  if (value.trim().length > 100) {
    return 'Search query must be 100 characters or less';
  }

  return null;
}


String? validateProfileName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter your profile name';
  }

  return null;
}

String? validateSearchQuery(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter a search query';
  }

  return null;
}

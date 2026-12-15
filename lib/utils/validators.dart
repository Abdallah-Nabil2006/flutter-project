String? validateProfileName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter your profile name';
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

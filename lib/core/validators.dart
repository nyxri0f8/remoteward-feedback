/// Shared, pure validators used by both the forms and the BLoC.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _phone = RegExp(r'^\+?[0-9]{10,15}$');

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter the user\'s name';
    if (s.length < 2) return 'Name is too short';
    if (s.length > 80) return 'Name is too long';
    return null;
  }

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter an email address';
    if (!_email.hasMatch(s)) return 'Enter a valid email address';
    return null;
  }

  static String? contact(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'[\s()-]'), '');
    if (s.isEmpty) return 'Enter a contact number';
    if (!_phone.hasMatch(s)) return 'Enter a valid phone number (10–15 digits)';
    return null;
  }

  static String? issueTitle(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Give the issue a short title';
    if (s.length > 100) return 'Keep the title under 100 characters';
    return null;
  }

  static String? issueDevice(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 2) return 'Enter the device model (e.g. iPhone 13, iOS 18)';
    if (s.length > 80) return 'Keep the device name under 80 characters';
    return null;
  }

  static String? description(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 15) return 'Describe the issue in a bit more detail (15+ characters)';
    if (s.length > 2000) return 'Keep it under 2000 characters';
    return null;
  }
}

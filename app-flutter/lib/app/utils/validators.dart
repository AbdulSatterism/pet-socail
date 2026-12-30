/*
use case of the validator class
 TextFormField(
  decoration: const InputDecoration(hintText: "Enter email"),
  validator: Validators.email,
),

TextFormField(
  decoration: const InputDecoration(hintText: "Enter password"),
  obscureText: true,
  validator: (value) => Validators.password(value, minLength: 8),
),

TextFormField(
  decoration: const InputDecoration(hintText: "Confirm password"),
  obscureText: true,
  validator: (value) => Validators.confirmPassword(value, originalPasswordController.text),
),
*/


class Validator {
  /// Validate email address
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Email is required";
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return "Enter a valid email address";
    }
    return null;
  }

  /// Validate password
  static String? password(String? value, {int minLength = 6}) {
    if (value == null || value.isEmpty) {
      return "Password is required";
    }
    if (value.length < minLength) {
      return "Password must be at least $minLength characters";
    }
    // Optional: Add strong password rules
    final strongRegex = RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*?&]{6,}$');
    if (!strongRegex.hasMatch(value)) {
      return "Password must contain letters and numbers";
    }
    return null;
  }

  /// Confirm password (match check)
  static String? confirmPassword(String? value, String? original) {
    if (value == null || value.isEmpty) {
      return "Confirm Password is required";
    }
    if (value != original) {
      return "Passwords do not match";
    }
    return null;
  }

  /// Validate name
  static String? name(String? value, {String fieldName = "Name"}) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName is required";
    }
    if (value.length < 3) {
      return "$fieldName must be at least 3 characters";
    }
    return null;
  }

  /// Validate username
  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Username is required";
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return "Only letters, numbers, and underscores allowed";
    }
    return null;
  }

  /// Validate phone number
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Phone number is required";
    }
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(value)) {
      return "Enter a valid phone number";
    }
    return null;
  }

  /// Validate generic required field
  static String? required(String? value, {String fieldName = "This field"}) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName is required";
    }
    return null;
  }

  /// Validate numeric field
  static String? number(String? value, {String fieldName = "This field"}) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName is required";
    }
    if (double.tryParse(value) == null) {
      return "$fieldName must be a number";
    }
    return null;
  }

  /// Validate age (min, max)
  static String? age(String? value, {int min = 18, int max = 100}) {
    if (value == null || value.isEmpty) {
      return "Age is required";
    }
    final age = int.tryParse(value);
    if (age == null) {
      return "Age must be a valid number";
    }
    if (age < min || age > max) {
      return "Age must be between $min and $max";
    }
    return null;
  }

  /// Validate URL
  static String? url(String? value) {
    if (value == null || value.isEmpty) {
      return "URL is required";
    }
    final uri = Uri.tryParse(value);
    if (uri == null || (!uri.isAbsolute)) {
      return "Enter a valid URL";
    }
    return null;
  }

  /// Validate credit card number (basic check)
  static String? creditCard(String? value) {
    if (value == null || value.isEmpty) {
      return "Card number is required";
    }
    if (!RegExp(r'^[0-9]{16}$').hasMatch(value.replaceAll(' ', ''))) {
      return "Enter a valid 16-digit card number";
    }
    return null;
  }
}

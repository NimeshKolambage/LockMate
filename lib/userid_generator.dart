import 'dart:math';

class UserIdGenerator {
  static String generateSpecialUserId(String role, String email) {
    String prefix;
    if (role == "USER") {
      prefix = "USER";
    } else if (role == "RIDER") {
      prefix = "RID";
    }
    else {

      throw ArgumentError('"Invalid role: $role. Role must be "USER" or "RIDER".');
    }

    final random = Random();
    int randomNumber = random.nextInt(900000) + 100000; 

    String specialId = "$prefix-$randomNumber";
    
    return specialId;
  }
}

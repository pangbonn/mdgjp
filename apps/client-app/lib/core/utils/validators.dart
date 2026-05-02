class Validators {
  Validators._();

  static String? required(String? v, {String label = 'ช่องนี้'}) {
    if (v == null || v.trim().isEmpty) return '$label ต้องไม่ว่าง';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'กรุณากรอกอีเมล';
    final re = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!re.hasMatch(v.trim())) return 'รูปแบบอีเมลไม่ถูกต้อง';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'กรุณากรอกรหัสผ่าน';
    if (v.length < 6) return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'กรุณากรอกเบอร์โทรศัพท์';
    final re = RegExp(r'^[0-9]{9,10}$');
    if (!re.hasMatch(v.trim())) return 'เบอร์โทรศัพท์ไม่ถูกต้อง';
    return null;
  }

  static String? Function(String?) minLength(int min, {String? label}) {
    return (v) {
      if (v == null || v.length < min) return '${label ?? 'ข้อความ'}ต้องมีอย่างน้อย $min ตัวอักษร';
      return null;
    };
  }
}

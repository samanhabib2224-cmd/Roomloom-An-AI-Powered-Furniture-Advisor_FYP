// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> sendEmail({
  required String toEmail,
  required String subject,
  required String message,
  required String name,
}) async {
  final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: json.encode({
      'service_id': 'service_w97tld4',
      'template_id': 'template_0ct0sk2',
      'user_id': 'FIPBIKbsqYMfGeIrO', // ✅ IMPORTANT
      'template_params': {
        'to_email': toEmail,
        'email': toEmail,
        'subject': subject,
        'message': message,
        'name': name,
      },
    }),
  );

  if (response.statusCode == 200) {
    print('✅ Email sent successfully');
  } else {
    print('❌ Email failed: ${response.body}');
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Fetch daily health or motivational quote
  static Future<String> fetchHealthQuote() async {
    try {
      final response = await http.get(Uri.parse('https://zenquotes.io/api/today'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return '${data[0]['q']} — ${data[0]['a']}';
      } else {
        return "Stay healthy and take care of yourself!";
      }
    } catch (e) {
      return "Health is wealth. Take your meds on time!";
    }
  }

  // Optional: Fetch a random health image from Unsplash
  static Future<String> fetchHealthImage() async {
    try {
      final response = await http.get(Uri.parse(
          'https://source.unsplash.com/600x400/?health,wellness,medicine'));
      return response.request!.url.toString();
    } catch (e) {
      return '';
    }
  }
}

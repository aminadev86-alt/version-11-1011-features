import 'dart:convert';
import 'dart:io';

void main() async {
  var client = HttpClient();
  try {
    var request = await client.postUrl(Uri.parse('https://admin.enjogerere.com/api/get_category'));
    request.headers.set('Content-Type', 'application/json');
    var response = await request.close();
    var responseBody = await response.transform(utf8.decoder).join();
    print(responseBody);
  } finally {
    client.close();
  }
}

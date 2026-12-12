import 'dart:convert';
import 'dart:io';

void main() async {
  var client = HttpClient();
  try {
    var request = await client.postUrl(Uri.parse('https://admin.enjogerere.com/api/home'));
    request.headers.set('Content-Type', 'application/x-www-form-urlencoded');
    request.write('device_id=1234');
    var response = await request.close();
    var responseBody = await response.transform(utf8.decoder).join();
    try {
      var jsonBody = json.decode(responseBody);
      var result = jsonBody['result'];
      for (var section in result) {
        if (section['video_type'] == 5) {
          print(json.encode(section['data'][0])); // print first item
          break;
        }
      }
    } catch (e) {
      print(responseBody);
    }
  } finally {
    client.close();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/services/api_client.dart';

void main() {
  test('infiere content-type por extension para subidas', () {
    expect(ApiClient.contentTypeFromName('ticket.PNG')?.mimeType, 'image/png');
    expect(ApiClient.contentTypeFromName('a.jpeg')?.mimeType, 'image/jpeg');
    expect(ApiClient.contentTypeFromName('r.pdf')?.mimeType, 'application/pdf');
    expect(ApiClient.contentTypeFromName('sin_ext'), isNull);
  });
}

import 'package:dio/dio.dart';

/// Previously pinned the API socket to the origin IP when public DNS was
/// missing. [backend.cybersense.tech] now resolves through Cloudflare with a
/// valid certificate, and a custom [HttpClient.connectionFactory] broke
/// register/login on iOS (HTTP 400 / unknownError). Keep the hook so the
/// client can add a fallback later without changing call sites.
void bindVpsHttp(Dio dio) {}

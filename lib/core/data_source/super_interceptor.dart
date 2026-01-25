import 'package:dio/dio.dart';

class SuperInterceptor implements Interceptor {
  SuperInterceptor();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Add language header only
    options.headers['Accept-Language'] = "en";
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err);
  }
}

class StatusCode {
  static const int ok = 200;
  static const int unauthorized = 401;
}

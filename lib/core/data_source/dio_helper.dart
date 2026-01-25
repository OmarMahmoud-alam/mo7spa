import 'dart:async';
import 'dart:convert';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:dio/dio.dart';
import 'package:mo7spa/core/data_source/end_points.dart';
import 'package:mo7spa/core/data_source/super_interceptor.dart';
import 'package:mo7spa/core/localization/localization_helper.dart';
import 'package:mo7spa/core/services/my_print/my_print.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/services/either.dart';
import 'package:mo7spa/core/data_source/error/failure.dart';

class DioService {
  DioService._(this._dio);

  static DioService? _instance;
  final Dio _dio;

  factory DioService({Dio? dio}) {
    if (_instance != null) return _instance!;

    final createdDio =
        dio ??
        Dio(
          BaseOptions(
            baseUrl: EndPoints.baseUrl,
            receiveDataWhenStatusError: true,
            followRedirects: false,
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            responseType: ResponseType.plain,
            headers: {
              HeadersStrings.accept: HeadersStrings.applicationJson,
              HeadersStrings.contentType: HeadersStrings.applicationJson,
              HeadersStrings.lang: LocalizationHelper.currentLocalName,
            },
          ),
        );

    // Attach interceptors only if user didn't inject a Dio
    if (dio == null) {
      createdDio.interceptors.addAll([
        locator<SuperInterceptor>(),
        PrettyDioLogger(
          request: true,
          requestHeader: true,
          requestBody: true,
          responseBody: false,
          responseHeader: true,
          error: true,
          compact: true,
        ),
      ]);
    }

    _instance = DioService._(createdDio);

    return _instance!;
  }
  // === Header Management ===
  void updateToken(String token) {
    MyPrint.infoPrint("🔑 Token updated: $token");
    _dio.options.headers[HeadersStrings.authorization] = token;
  }

  void clearToken() {
    _dio.options.headers.remove(HeadersStrings.authorization);
    MyPrint.warningPrint("🔑 Token cleared");
  }

  void updateLang(String lang) {
    _dio.options.headers[HeadersStrings.lang] = lang;
    MyPrint.infoPrint("🌍 Language updated: $lang");
  }

  // === Safe HTTP Methods ===
  Future<Either<Failure, T>> get<T>(
    String url, {
    Map<String, dynamic>? query,
    T Function(dynamic json)? parser,
  }) async {
    try {
      final response = await _dio.get(url, queryParameters: query);
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  Future<Either<Failure, T>> post<T>(
    String url, {
    dynamic body,
    Map<String, dynamic>? headers,
    T Function(dynamic json)? parser,
  }) async {
    try {
      final response = await _dio.post(
        url,
        data: body,
        options: Options(headers: headers),
      );
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  Future<Either<Failure, T>> postFormData<T>(
    String url, {
    required FormData formData,
    Map<String, dynamic>? headers,
    T Function(dynamic json)? parser,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final response = await _dio.post(
        url,
        data: formData,
        options: Options(
          headers: {
            ...?headers,
            HeadersStrings.contentType: HeadersStrings.multipartFormData,
          },
        ),
        onSendProgress: onSendProgress,
      );
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  Future<Either<Failure, T>> putFormData<T>(
    String url, {
    required FormData formData,
    Map<String, dynamic>? headers,
    T Function(dynamic json)? parser,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final response = await _dio.put(
        url,
        data: formData,
        options: Options(
          headers: {
            ...?headers,
            HeadersStrings.contentType: HeadersStrings.multipartFormData,
          },
        ),
        onSendProgress: onSendProgress,
      );
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  Future<Either<Failure, T>> put<T>(
    String url, {
    dynamic body,
    T Function(dynamic json)? parser,
  }) async {
    try {
      final response = await _dio.put(url, data: body);
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  Future<Either<Failure, T>> delete<T>(
    String url, {
    T Function(dynamic json)? parser,
  }) async {
    try {
      final response = await _dio.delete(url);
      return await _handleSuccess(response, parser);
    } on DioException catch (e) {
      return _handleError<T>(e);
    }
  }

  // === Handlers ===
  Future<Either<Failure, T>> _handleSuccess<T>(
    Response response,
    T Function(dynamic json)? parser,
  ) async {
    MyPrint.donePrint("✅ Response: ${response.data}");

    try {
      // First decode the JSON to check the Success field
      final decodedJson = jsonDecode(response.data.toString());

      // Check if Success field exists and is false
      if (decodedJson is Map<String, dynamic> &&
          decodedJson["Success"] == false) {
        final errorMessage = decodedJson["message"] ?? "Request failed";
        MyPrint.errorPrint("❌ API Error: $errorMessage");
        return Left(
          Failure(
            message: errorMessage,
            response: response,
            statusCode: response.statusCode,
          ),
        );
      }

      // If Success is true or doesn't exist, parse the data
      final data = parser != null ? parser(decodedJson) : decodedJson;
      return Right(data as T);
    } catch (e) {
      MyPrint.errorPrint("❌ Parsing Error: $e");
      return Left(Failure(message: "Data parsing error", response: response));
    }
  }

  Future<Either<Failure, T>> _handleError<T>(DioException e) async {
    String message = "Unexpected error occurred";

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      message = "Connection timeout, please try again.";
    } else if (e.type == DioExceptionType.badResponse) {
      try {
        final Map<String, dynamic> errorData = jsonDecode(
          e.response?.data.toString() ?? "{}",
        );
        message = errorData["message"] ?? "Server error";
        if (message.contains("Unauthenticated")) {
          MyPrint.errorPrint("⚠️ User unauthenticated");
        }
      } catch (_) {
        message = "Server error";
      }
    } else if (e.type == DioExceptionType.connectionError) {
      if (e.message?.contains("SocketException") ?? false) {
        message = "No Internet connection";
      }
    }

    MyPrint.errorPrint("❌ DioError: $message");

    return Left(
      Failure(
        message: message,
        response: e.response!,
        statusCode: e.response?.statusCode,
      ),
    );
  }
}

// === Header Constants ===
class HeadersStrings {
  static const String contentType = 'Content-Type';
  static const String accept = 'Accept';
  static const String authorization = 'Authorization';
  static const String lang = 'Accept-Language';
  static const String bearer = 'Bearer';
  static const String applicationJson = 'application/json';
  static const String multipartFormData = 'multipart/form-data';
}

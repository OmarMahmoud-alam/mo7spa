import 'package:dio/dio.dart';

class Failure {
  final String message;
  final Response response;
  final int? statusCode;

  Failure({required this.message, required this.response, this.statusCode});

  @override
  String toString() => message;
}

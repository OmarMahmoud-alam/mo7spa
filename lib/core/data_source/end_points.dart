class EndPoints {
  static const String production = 'https://api.pexels.com/videos';
  static const String staging = 'https://api.pexels.com/videos';
  static bool isProduction = true;
  static String baseUrl = isProduction ? production : staging;

  static const String courses = '/popular';
}

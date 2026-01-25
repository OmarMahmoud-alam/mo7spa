/* import 'package:geolocator/geolocator.dart';
import 'package:mo7spa/core/services/either.dart';

class LocationService {
  Future<Either<String, Position>> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Left('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Left('Location permissions are denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Left(
        'Location permissions are permanently denied, we cannot request.',
      );
    }

    return Right(
      await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
          timeLimit: const Duration(seconds: 10),
        ),
      ),
    );
  }
}
 */

//Wraps data returned by a service, plus where it came from.
class DataResult<T> {
  final T data;
  final bool isOffline;

  const DataResult(this.data, {this.isOffline = false});
}

//Thrown when vehicle data cannot be produced
class VehicleDataException implements Exception {
  final String message;
  const VehicleDataException(this.message);

  @override
  String toString() => message;
}
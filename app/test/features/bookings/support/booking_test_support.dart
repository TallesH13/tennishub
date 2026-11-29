import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/domain/bookings_repository.dart';

Booking bookingFromRequest(BookingRequest request) {
  return Booking(
    id: 'booking-1',
    code: 'AB12CD34',
    courtId: request.courtId,
    courtName: 'Quadra 1',
    startsAt: request.startsAt,
    customerName: request.customerName,
    customerPhone: request.customerPhone,
    status: BookingStatus.confirmed,
  );
}

/// Repositório controlado pelos testes.
class StubBookingsRepository implements BookingsRepository {
  final List<BookingRequest> createCalls = [];

  Future<Booking> Function(BookingRequest request)? createHandler;

  @override
  Future<Booking> createBooking(BookingRequest request) async {
    createCalls.add(request);

    final handler = createHandler;

    if (handler != null) {
      return handler(request);
    }

    return bookingFromRequest(request);
  }

  @override
  Future<Booking> findBooking({
    required String code,
    required String phone,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Booking> cancelBooking({
    required String code,
    required String phone,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Booking> rescheduleBooking({
    required String code,
    required String phone,
    required String courtId,
    required DateTime startsAt,
  }) async {
    throw UnimplementedError();
  }
}

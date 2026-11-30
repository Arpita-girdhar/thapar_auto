import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../models/history_booking.dart';
import 'student_home_screen.dart';
import 'student_history_screen.dart';

/// Shows the confirmed trip summary. Deliberately does NOT include live
/// GPS/auto-location tracking — out of scope for this app.
class StudentTripStatusScreen extends StatelessWidget {
  final BookingResult booking;
  final String pickupName;
  final String dropName;

  const StudentTripStatusScreen({
    super.key,
    required this.booking,
    required this.pickupName,
    required this.dropName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seat Confirmed'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 84),
            const SizedBox(height: 16),
            const Text('You\'re booked!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              booking.pooled
                  ? 'You were pooled onto an auto already on the way — should be quick.'
                  : 'A fresh auto has been dispatched for you from the queue.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$pickupName  →  $dropName', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text('${booking.seats} seat(s) • ₹${booking.fare} paid'),
                    const SizedBox(height: 6),
                    Text('Booking ID: ${booking.bookingId.substring(0, 8)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
                (route) => false,
              ),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: const Text('Book Another Ride'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () async {
                final rebook = await Navigator.of(context).push<RebookRequest>(
                  MaterialPageRoute(builder: (_) => const StudentHistoryScreen()),
                );
                if (rebook == null || !context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => StudentHomeScreen(initialRebook: rebook)),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.history_rounded),
              label: const Text('View ride history'),
            ),
          ],
        ),
      ),
    );
  }
}

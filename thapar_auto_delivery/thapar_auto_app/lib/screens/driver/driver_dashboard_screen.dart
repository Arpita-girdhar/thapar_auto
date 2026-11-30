import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/auto.dart';
import '../../models/booking.dart';
import '../../services/api_service.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_button.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  final _api = ApiService();
  Timer? _poller;

  AutoInfo? _auto;
  List<TripBooking> _bookings = [];
  int? _queuePosition;
  bool _completing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    // Poll for updates (new pooled bookings, queue movement) every 5s.
    // A production build would use WebSocket push instead — see README.
    _poller = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final autoId = context.read<AppState>().autoId;
    if (autoId == null) return;
    try {
      final auto = await _api.getAuto(autoId);
      final bookings = auto.status == 'enroute' ? await _api.getAutoBookings(autoId) : <TripBooking>[];
      final position = auto.status == 'idle' ? await _api.getQueuePosition(autoId) : null;
      if (!mounted) return;
      setState(() {
        _auto = auto;
        _bookings = bookings;
        _queuePosition = position;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not refresh status.');
    }
  }

  Future<void> _completeTrip() async {
    final autoId = context.read<AppState>().autoId;
    if (autoId == null) return;
    setState(() => _completing = true);
    try {
      await _api.completeTrip(autoId);
      await _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final auto = _auto;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${appState.driverName ?? 'Driver'}'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Log out', onPressed: () => appState.logout()),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: auto == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_error!, style: const TextStyle(color: Colors.red)),
                    ),
                  _StatusCard(auto: auto, queuePosition: _queuePosition),
                  const SizedBox(height: 20),
                  if (auto.status == 'enroute') ...[
                    Text('Passengers this trip (${_bookings.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (_bookings.isEmpty)
                      const Text('No passengers yet.', style: TextStyle(color: Colors.grey))
                    else
                      ..._bookings.map((b) => Card(
                            child: ListTile(
                              leading: CircleAvatar(child: Text('${b.seats}')),
                              title: Text(b.studentName),
                              subtitle: Text('${b.pickupName} → ${b.dropName}'),
                              trailing: Chip(
                                label: Text(b.paymentStatus),
                                backgroundColor: b.paymentStatus == 'PAID' ? Colors.green.shade100 : Colors.orange.shade100,
                              ),
                            ),
                          )),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Complete Trip',
                      icon: Icons.flag,
                      loading: _completing,
                      onPressed: _completeTrip,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Completing the trip returns you to the back of the queue for your next turn.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'You\'re idle and waiting in the cyclic queue. You\'ll be dispatched automatically '
                        'when a student books a seat and you\'re next in line.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final AutoInfo auto;
  final int? queuePosition;
  const _StatusCard({required this.auto, required this.queuePosition});

  @override
  Widget build(BuildContext context) {
    final isEnroute = auto.status == 'enroute';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isEnroute ? Colors.deepPurple.shade50 : Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isEnroute ? Icons.directions_car : Icons.hourglass_empty, color: isEnroute ? Colors.deepPurple : Colors.blueGrey),
              const SizedBox(width: 8),
              Text(
                isEnroute ? 'On a trip' : 'Idle — in queue',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Capacity: ${auto.capacity} seats'),
          if (isEnroute) Text('Seats booked: ${auto.seatsBooked} / ${auto.capacity}'),
          if (isEnroute && auto.direction != null) Text('Direction: ${auto.direction}'),
          if (!isEnroute && queuePosition != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                queuePosition == 1 ? 'You\'re next in line!' : 'Queue position: #$queuePosition',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

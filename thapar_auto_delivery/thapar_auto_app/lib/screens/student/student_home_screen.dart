import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../models/location.dart';
import '../../models/auto.dart';
import '../../models/history_booking.dart';
import '../../services/api_service.dart';
import '../../state/app_state.dart';
import '../../widgets/location_picker_field.dart';
import '../../widgets/seat_selector.dart';
import '../../widgets/primary_button.dart';
import '../role_select_screen.dart';
import 'student_payment_screen.dart';
import 'student_history_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  /// Optional route to pre-fill (used by "Book this route again").
  final RebookRequest? initialRebook;
  const StudentHomeScreen({super.key, this.initialRebook});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  final _api = ApiService();

  List<CampusLocation> _locations = [];
  CampusLocation? _pickup;
  CampusLocation? _drop;
  int _seats = 1;

  bool _loadingLocations = true;
  String? _loadError;

  AvailabilityResult? _availability;
  bool _checkingAvailability = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    try {
      final locs = await _api.getLocations();
      setState(() {
        _locations = locs;
        _loadingLocations = false;
      });
      if (widget.initialRebook != null) _applyRebook(widget.initialRebook!);
    } catch (e) {
      setState(() {
        _loadError = 'Could not reach the server. Check your connection and try again.';
        _loadingLocations = false;
      });
    }
  }

  void _onSelectionChanged() {
    setState(() => _availability = null);
    _debounce?.cancel();
    if (_pickup == null || _drop == null) return;
    if (_pickup!.id == _drop!.id) return;
    _debounce = Timer(const Duration(milliseconds: 350), _checkAvailability);
  }

  Future<void> _checkAvailability() async {
    if (_pickup == null || _drop == null) return;
    setState(() => _checkingAvailability = true);
    try {
      final result = await _api.getAvailability(
        pickupId: _pickup!.id,
        dropId: _drop!.id,
        seats: _seats,
      );
      if (!mounted) return;
      setState(() => _availability = result);
    } catch (_) {
      // silently ignore — booking will surface a clearer error if it truly fails
    } finally {
      if (mounted) setState(() => _checkingAvailability = false);
    }
  }

  Future<void> _book() async {
    final appState = context.read<AppState>();
    if (_pickup == null || _drop == null || appState.studentId == null) return;

    try {
      final result = await _api.requestBooking(
        studentId: appState.studentId!,
        pickupId: _pickup!.id,
        dropId: _drop!.id,
        seats: _seats,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StudentPaymentScreen(
            booking: result,
            pickupName: _pickup!.name,
            dropName: _drop!.name,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _openHistory() async {
    final rebook = await Navigator.of(context).push<RebookRequest>(
      MaterialPageRoute(builder: (_) => const StudentHistoryScreen()),
    );
    if (rebook == null || !mounted) return;
    _applyRebook(rebook);
  }

  void _applyRebook(RebookRequest rebook) {
    CampusLocation? find(String id) {
      for (final l in _locations) {
        if (l.id == id) return l;
      }
      return null;
    }

    final p = find(rebook.pickupId);
    final d = find(rebook.dropId);
    if (p == null || d == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('One of those stops is no longer available.')),
      );
      return;
    }
    setState(() {
      _pickup = p;
      _drop = d;
      _seats = rebook.seats.clamp(1, 4).toInt();
    });
    _onSelectionChanged();
  }

  void _swap() {
    setState(() {
      final tmp = _pickup;
      _pickup = _drop;
      _drop = tmp;
    });
    _onSelectionChanged();
  }

  bool get _canBook => _pickup != null && _drop != null && _pickup!.id != _drop!.id;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You\'ll need to sign in again to book a seat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final appState = context.read<AppState>();
    await appState.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final firstName = appState.studentName?.split(' ').first ?? 'Student';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thapar Auto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Ride history',
            onPressed: _openHistory,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: _logout,
          ),
        ],
      ),
      body: _loadingLocations
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _ErrorRetry(message: _loadError!, onRetry: () {
                  setState(() => _loadingLocations = true);
                  _loadLocations();
                })
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    // Greeting banner
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          colors: [cs.primary, Color.lerp(cs.primary, Colors.indigo, 0.55)!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Hi, $firstName 👋',
                                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text('Where are you headed?',
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14.5)),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _InfoChip(icon: Icons.currency_rupee, text: '${ApiConfig.farePerSeat} per seat'),
                                    _InfoChip(icon: Icons.schedule, text: 'Book ${ApiConfig.minAdvanceBookingMinutes} min ahead'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.electric_rickshaw_rounded, size: 64, color: Colors.white.withValues(alpha: 0.9)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Route card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.centerRight,
                              children: [
                                Column(
                                  children: [
                                    LocationPickerField(
                                      label: 'PICKUP',
                                      icon: Icons.trip_origin,
                                      iconColor: Colors.green,
                                      locations: _locations,
                                      value: _pickup,
                                      disabledId: _drop?.id,
                                      onChanged: (v) {
                                        setState(() => _pickup = v);
                                        _onSelectionChanged();
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    LocationPickerField(
                                      label: 'DROP',
                                      icon: Icons.location_on,
                                      iconColor: Colors.redAccent,
                                      locations: _locations,
                                      value: _drop,
                                      disabledId: _pickup?.id,
                                      onChanged: (v) {
                                        setState(() => _drop = v);
                                        _onSelectionChanged();
                                      },
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(right: 40),
                                  child: Material(
                                    color: cs.surface,
                                    elevation: 2,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: (_pickup != null || _drop != null) ? _swap : null,
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(Icons.swap_vert_rounded, size: 22),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
                            SeatSelector(seats: _seats, onChanged: (v) {
                              setState(() => _seats = v);
                              _onSelectionChanged();
                            }),
                          ],
                        ),
                      ),
                    ),

                    if (_checkingAvailability)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                      )
                    else if (_availability != null) ...[
                      const SizedBox(height: 14),
                      _AvailabilityCard(availability: _availability!),
                    ],
                  ],
                ),
      bottomNavigationBar: _loadingLocations || _loadError != null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: cs.surface,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, -4))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_pickup != null && _drop != null && _pickup!.id == _drop!.id)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('Pickup and drop must be different.', style: TextStyle(color: Colors.red)),
                      ),
                    PrimaryButton(
                      label: _canBook ? 'Book Auto  •  ₹${_seats * ApiConfig.farePerSeat}' : 'Choose pickup & drop',
                      icon: Icons.directions_car,
                      onPressed: _canBook ? _book : null,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _AvailabilityCard extends StatelessWidget {
  final AvailabilityResult availability;
  const _AvailabilityCard({required this.availability});

  @override
  Widget build(BuildContext context) {
    final hasAny = availability.hasAnyAuto;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasAny ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hasAny ? Colors.green.shade200 : Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(hasAny ? Icons.check_circle : Icons.warning_amber, color: hasAny ? Colors.green : Colors.orange),
              const SizedBox(width: 8),
              Text(
                hasAny ? 'Autos available near your pickup' : 'No autos free right now',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (availability.poolableAutos.isNotEmpty)
            Text(
              '${availability.poolableAutos.length} auto(s) already on the road pass your pickup — '
              'you can join without waiting for a fresh one.',
              style: const TextStyle(fontSize: 13),
            ),
          for (final a in availability.poolableAutos)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('• ${a.capacity}-seater — ${a.seatsAvailable} seat(s) left', style: const TextStyle(fontSize: 13)),
            ),
          if (availability.idleAutosAvailable > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${availability.idleAutosAvailable} idle auto(s) waiting in queue, ready to dispatch.',
                style: const TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}


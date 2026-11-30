import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/history_booking.dart';
import '../../services/api_service.dart';
import '../../state/app_state.dart';

enum _Filter { all, paid, pending }

/// The student's ride history: summary stats, filter chips, rides grouped by
/// day, and a detail sheet with a "Book again" shortcut.
/// Pops with a [RebookRequest] if the student taps "Book again".
class StudentHistoryScreen extends StatefulWidget {
  const StudentHistoryScreen({super.key});

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  final _api = ApiService();
  List<HistoryBooking> _all = [];
  bool _loading = true;
  String? _error;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = context.read<AppState>().studentId;
    if (id == null) return;
    try {
      final data = await _api.getStudentHistory(id);
      if (!mounted) return;
      setState(() {
        _all = data;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  List<HistoryBooking> get _visible => switch (_filter) {
        _Filter.all => _all,
        _Filter.paid => _all.where((b) => b.isPaid).toList(),
        _Filter.pending => _all.where((b) => !b.isPaid).toList(),
      };

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, d MMM yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ride history')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorState(message: _error!, onRetry: () {
                  setState(() => _loading = true);
                  _load();
                })
              : RefreshIndicator(onRefresh: _load, child: _buildList(context)),
    );
  }

  Widget _buildList(BuildContext context) {
    if (_all.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          _EmptyState(),
        ],
      );
    }

    final paid = _all.where((b) => b.isPaid).toList();
    final spent = paid.fold<int>(0, (sum, b) => sum + b.fare);
    final items = _visible;

    // Flatten into [header, card, card, header, card ...]
    final rows = <Widget>[];
    String? lastLabel;
    for (final b in items) {
      final label = _dayLabel(b.createdAt);
      if (label != lastLabel) {
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text(label.toUpperCase(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: Colors.grey)),
        ));
        lastLabel = label;
      }
      rows.add(_RideCard(booking: b, onTap: () => _showDetails(b)));
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Expanded(child: _StatTile(icon: Icons.directions_car_filled_outlined, value: '${paid.length}', label: 'Rides')),
            const SizedBox(width: 12),
            Expanded(child: _StatTile(icon: Icons.currency_rupee, value: '$spent', label: 'Total spent')),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final f in _Filter.values)
              ChoiceChip(
                label: Text(switch (f) {
                  _Filter.all => 'All',
                  _Filter.paid => 'Paid',
                  _Filter.pending => 'Unpaid',
                }),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(child: Text('No rides in this filter.', style: TextStyle(color: Colors.grey))),
          )
        else
          ...rows,
      ],
    );
  }

  void _showDetails(HistoryBooking b) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => _DetailsSheet(
        booking: b,
        onRebook: () {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).pop(RebookRequest(pickupId: b.pickupId, dropId: b.dropId, seats: b.seats));
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatTile({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: cs.primary),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  final HistoryBooking booking;
  final VoidCallback onTap;
  const _RideCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Column(
                children: [
                  const Icon(Icons.trip_origin, size: 16, color: Colors.green),
                  Container(width: 2, height: 22, color: Colors.grey.shade300),
                  const Icon(Icons.location_on, size: 18, color: Colors.redAccent),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.pickupName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 14),
                    Text(b.dropName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 8),
                    Text('${DateFormat('h:mm a').format(b.createdAt)}  •  ${b.seats} seat${b.seats > 1 ? 's' : ''}',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('₹${b.fare}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  _StatusPill(paid: b.isPaid),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool paid;
  const _StatusPill({required this.paid});

  @override
  Widget build(BuildContext context) {
    final color = paid ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Text(paid ? 'Paid' : 'Unpaid',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: paid ? Colors.green.shade800 : Colors.orange.shade800)),
    );
  }
}

class _DetailsSheet extends StatelessWidget {
  final HistoryBooking booking;
  final VoidCallback onRebook;
  const _DetailsSheet({required this.booking, required this.onRebook});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${b.pickupName}  →  ${b.dropName}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                _StatusPill(paid: b.isPaid),
              ],
            ),
            const SizedBox(height: 16),
            _row('Date', DateFormat('EEE, d MMM yyyy • h:mm a').format(b.createdAt)),
            _row('Seats', '${b.seats}'),
            _row('Fare', '₹${b.fare}'),
            if (b.driverName != null) _row('Driver', b.driverName!),
            if (b.vehicleNumber != null && b.vehicleNumber!.isNotEmpty) _row('Vehicle', b.vehicleNumber!),
            _row('Booking ID', b.shortId),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRebook,
              icon: const Icon(Icons.replay),
              label: const Text('Book this route again'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: Colors.grey)),
            Flexible(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(Icons.history_rounded, size: 72, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        const Text('No rides yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Your bookings will show up here.', style: TextStyle(color: Colors.grey)),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class SeatSelector extends StatelessWidget {
  final int seats;
  final int maxSeats;
  final ValueChanged<int> onChanged;

  const SeatSelector({
    super.key,
    required this.seats,
    required this.onChanged,
    this.maxSeats = 4, // a single student booking more than 4 seats is unusual; adjust if needed
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.event_seat_outlined, color: cs.primary),
        const SizedBox(width: 12),
        const Expanded(
          child: Text('Seats', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
        Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: seats > 1 ? () => onChanged(seats - 1) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              SizedBox(
                width: 28,
                child: Text('$seats', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                onPressed: seats < maxSeats ? () => onChanged(seats + 1) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

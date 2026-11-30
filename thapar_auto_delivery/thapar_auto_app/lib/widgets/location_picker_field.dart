import 'package:flutter/material.dart';
import '../models/location.dart';

/// A tappable field that opens a searchable bottom sheet of campus stops,
/// grouped into "Campus" and "Hostels". Much easier than a 20-item dropdown.
class LocationPickerField extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final List<CampusLocation> locations;
  final CampusLocation? value;
  final String? disabledId; // the stop chosen in the other field
  final ValueChanged<CampusLocation> onChanged;

  const LocationPickerField({
    super.key,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.locations,
    required this.value,
    required this.onChanged,
    this.disabledId,
  });

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<CampusLocation>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _PickerSheet(
        title: label,
        locations: locations,
        selectedId: value?.id,
        disabledId: disabledId,
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant, letterSpacing: 0.3)),
                  const SizedBox(height: 2),
                  Text(
                    value?.name ?? 'Select stop',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: value == null ? FontWeight.w400 : FontWeight.w600,
                      color: value == null ? cs.onSurfaceVariant : cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final List<CampusLocation> locations;
  final String? selectedId;
  final String? disabledId;

  const _PickerSheet({
    required this.title,
    required this.locations,
    required this.selectedId,
    required this.disabledId,
  });

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _query = '';

  bool _isHostel(CampusLocation l) => l.name.toLowerCase().startsWith('hostel');

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.locations.where((l) => q.isEmpty || l.name.toLowerCase().contains(q)).toList();
    final campus = filtered.where((l) => !_isHostel(l)).toList();
    final hostels = filtered.where(_isHostel).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search  e.g. "Hostel K", "Library"',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('No matching stop'))
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        if (campus.isNotEmpty) ...[
                          _header('CAMPUS'),
                          ...campus.map((l) => _tile(context, l, Icons.place_outlined)),
                        ],
                        if (hostels.isNotEmpty) ...[
                          _header('HOSTELS'),
                          ...hostels.map((l) => _tile(context, l, Icons.apartment_outlined)),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: Colors.grey)),
      );

  Widget _tile(BuildContext context, CampusLocation l, IconData icon) {
    final disabled = l.id == widget.disabledId;
    final selected = l.id == widget.selectedId;
    return ListTile(
      enabled: !disabled,
      leading: Icon(icon),
      title: Text(l.name, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      subtitle: disabled ? const Text('Already selected in the other field') : null,
      trailing: selected ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary) : null,
      onTap: () => Navigator.of(context).pop(l),
    );
  }
}

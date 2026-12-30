import 'package:flutter/material.dart';

import '../models/ride.dart';

class RideFormScreen extends StatefulWidget {
  const RideFormScreen({
    super.key,
    required this.onSave,
    this.ride,
    this.embedded = false,
  });

  final Future<void> Function(Ride ride) onSave;
  final Ride? ride;
  final bool embedded;

  @override
  State<RideFormScreen> createState() => _RideFormScreenState();
}

class _RideFormScreenState extends State<RideFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _distanceController;
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;
  late final TextEditingController _notesController;
  late DateTime _rideDate;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final ride = widget.ride;
    _rideDate = ride?.date ?? DateTime.now();
    _distanceController = TextEditingController(
      text: ride == null ? '' : ride.distanceKm.toString(),
    );
    _hoursController = TextEditingController(
      text: ride == null ? '' : (ride.durationMinutes ~/ 60).toString(),
    );
    _minutesController = TextEditingController(
      text: ride == null ? '' : (ride.durationMinutes % 60).toString(),
    );
    _notesController = TextEditingController(text: ride?.notes ?? '');
    _distanceController.addListener(_updatePreview);
    _hoursController.addListener(_updatePreview);
    _minutesController.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _distanceController.removeListener(_updatePreview);
    _hoursController.removeListener(_updatePreview);
    _minutesController.removeListener(_updatePreview);
    _distanceController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _rideDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) setState(() => _rideDate = selected);
  }

  void _updatePreview() {
    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final durationError = RideValidation.duration(
      _hoursController.text,
      _minutesController.text,
    );
    if (durationError != null) {
      setState(() => _saveError = durationError);
      return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });
    final previous = widget.ride;
    final ride = Ride(
      id: previous?.id,
      distanceKm: double.parse(_distanceController.text.trim()),
      durationMinutes: int.parse(_hoursController.text.trim()) * 60 +
          int.parse(_minutesController.text.trim()),
      notes: _notesController.text.trim(),
      date: _rideDate,
    );

    try {
      await widget.onSave(ride);
      if (!mounted) return;
      if (widget.embedded) {
        _formKey.currentState?.reset();
        _distanceController.clear();
        _hoursController.clear();
        _minutesController.clear();
        _notesController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride saved successfully.')),
        );
      } else {
        Navigator.of(context).pop(ride);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saveError = 'Could not save this ride: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.ride == null ? 'Add ride' : 'Edit ride'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    Text(
                      widget.ride == null
                          ? 'Log your latest ride'
                          : 'Update your ride details',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add a distance and duration to see your average speed.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _distanceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Distance',
                        hintText: 'e.g. 18.5',
                        suffixText: 'km',
                        prefixIcon: Icon(Icons.route_rounded),
                      ),
                      validator: RideValidation.distance,
                    ),
                    const SizedBox(height: 18),
                    Text('Ride duration',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final hoursField = TextFormField(
                          controller: _hoursController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Hours',
                            hintText: '0',
                            prefixIcon: Icon(Icons.schedule_rounded),
                          ),
                          validator: RideValidation.hours,
                        );
                        final minutesField = TextFormField(
                          controller: _minutesController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Minutes',
                            hintText: '30',
                          ),
                          validator: RideValidation.minutes,
                        );

                        if (constraints.maxWidth < 380) {
                          return Column(
                            children: [
                              hoursField,
                              const SizedBox(height: 12),
                              minutesField,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: hoursField),
                            const SizedBox(width: 12),
                            Expanded(child: minutesField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: ListTile(
                        onTap: _selectDate,
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Ride date'),
                        subtitle: Text(_dateLabel(_rideDate)),
                        trailing: const Icon(Icons.edit_calendar_outlined),
                      ),
                    ),
                    Builder(
                      builder: (context) {
                        final distance = double.tryParse(
                          _distanceController.text.trim(),
                        );
                        final hours = int.tryParse(
                          _hoursController.text.trim(),
                        );
                        final minutes = int.tryParse(
                          _minutesController.text.trim(),
                        );
                        final totalMinutes = (hours ?? 0) * 60 + (minutes ?? 0);
                        if (distance == null ||
                            !distance.isFinite ||
                            distance <= 0 ||
                            totalMinutes <= 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            'Estimated average speed: '
                            '${(distance / (totalMinutes / 60)).toStringAsFixed(1)} km/h',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _notesController,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Route notes',
                        hintText: 'Where did you ride? Anything to remember?',
                        alignLabelWithHint: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 48),
                          child: Icon(Icons.edit_note_rounded),
                        ),
                      ),
                      validator: RideValidation.notes,
                    ),
                    if (_saveError != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(_saving ? 'Saving...' : 'Save ride'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

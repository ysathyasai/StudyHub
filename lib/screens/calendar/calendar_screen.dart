import 'package:flutter/material.dart';
import 'package:studyhub/models/calendar_event_model.dart';
import 'package:studyhub/services/calendar_service.dart';
import 'package:studyhub/services/auth_service.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

class CalendarScreen extends StatefulWidget {
  final Stream<List<CalendarEventModel>>? eventsStream;
  final DateTime? initialDate;

  final Future<String?> Function()? loadUserId;
  final Future<void> Function(CalendarEventModel)? saveEvent;

  const CalendarScreen({
    super.key,
    this.eventsStream,
    this.initialDate,
    this.loadUserId,
    this.saveEvent,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final _calendarService = CalendarService();
  late final _authService = AuthService();
  late DateTime _selectedDate = widget.initialDate ?? DateTime.now();

  late final Stream<List<CalendarEventModel>> _ownerEvents = _watchEvents();

  Stream<List<CalendarEventModel>> _watchEvents() async* {
    final user = await _authService.getCurrentUser();
    if (user == null) {
      yield const <CalendarEventModel>[];
    } else {
      yield* _calendarService.getEventsStream(user.uid);
    }
  }

  List<CalendarEventModel> _getEventsForDate(
    DateTime date,
    List<CalendarEventModel> events,
  ) {
    final dayStart = DateUtils.dateOnly(date);
    final nextDay = DateTime(date.year, date.month, date.day + 1);
    return events.where((event) {
      if (event.isAllDay) {
        return DateUtils.isSameDay(event.startTime, dayStart);
      }
      if (!event.endTime.isAfter(event.startTime)) {
        return DateUtils.isSameDay(event.startTime.toLocal(), dayStart);
      }
      // Treat the end as exclusive: an event ending at midnight does not
      // occupy the following day.
      return event.startTime.isBefore(nextDay) &&
          event.endTime.isAfter(dayStart);
    }).toList();
  }

  String _formatEventTimes(CalendarEventModel event) {
    final start = event.isAllDay ? event.startTime : event.startTime.toLocal();
    final end = event.isAllDay ? event.endTime : event.endTime.toLocal();
    final format = event.isAllDay || DateUtils.isSameDay(start, end)
        ? DateFormat('HH:mm')
        : DateFormat('MMM d, HH:mm');
    return '${format.format(start)} - ${format.format(end)}';
  }

  Future<String?> _currentUserId() async =>
      (await _authService.getCurrentUser())?.uid;

  static Future<DateTime?> _pickEndpoint(
    BuildContext context,
    DateTime current,
  ) async {
    final initialDay = DateUtils.dateOnly(current);
    final today = DateUtils.dateOnly(DateTime.now());
    final horizon = DateTime(today.year, today.month, today.day + 365);
    final date = await showDatePicker(
      context: context,
      initialDate: initialDay,
      firstDate: initialDay.isBefore(today) ? initialDay : today,
      lastDate: initialDay.isAfter(horizon) ? initialDay : horizon,
    );
    if (date == null || !context.mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _showAddEventDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locationController = TextEditingController();
    final day = _selectedDate;
    DateTime startTime = DateTime(day.year, day.month, day.day, 10);
    DateTime endTime = DateTime(day.year, day.month, day.day, 11);
    var showRangeError = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                        labelText: 'Title', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        border: OutlineInputBorder()),
                    maxLines: 2),
                const SizedBox(height: 12),
                TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                        labelText: 'Location (optional)',
                        border: OutlineInputBorder())),
                const SizedBox(height: 12),
                ListTile(
                  title: const Text('Start Time'),
                  subtitle:
                      Text(DateFormat('MMM d, y - HH:mm').format(startTime)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final value = await _pickEndpoint(context, startTime);
                    if (value != null && context.mounted) {
                      setDialogState(() {
                        startTime = value;
                        showRangeError = false;
                      });
                    }
                  },
                ),
                ListTile(
                  title: const Text('End Time'),
                  subtitle:
                      Text(DateFormat('MMM d, y - HH:mm').format(endTime)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final value = await _pickEndpoint(context, endTime);
                    if (value != null && context.mounted) {
                      setDialogState(() {
                        endTime = value;
                        showRangeError = false;
                      });
                    }
                  },
                ),
                if (showRangeError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'End time must be after start time.',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.isEmpty) return;
                if (!endTime.isAfter(startTime)) {
                  setDialogState(() => showRangeError = true);
                  return;
                }
                final userId = await (widget.loadUserId ?? _currentUserId)();
                if (userId == null || !context.mounted) return;
                final now = DateTime.now();
                final event = CalendarEventModel(
                    id: const Uuid().v4(),
                    userId: userId,
                    title: titleController.text,
                    description: descController.text.isEmpty
                        ? null
                        : descController.text,
                    startTime: startTime,
                    endTime: endTime,
                    location: locationController.text.isEmpty
                        ? null
                        : locationController.text,
                    createdAt: now,
                    updatedAt: now);
                await (widget.saveEvent ?? _calendarService.saveEvent)(event);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: StreamBuilder<List<CalendarEventModel>>(
        stream: widget.eventsStream ?? _ownerEvents,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final events = snapshot.data ?? [];
          final selectedEvents = _getEventsForDate(_selectedDate, events);

          return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => setState(() => _selectedDate =
                              DateTime(_selectedDate.year,
                                  _selectedDate.month - 1))),
                      Text(DateFormat('MMMM yyyy').format(_selectedDate),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => setState(() => _selectedDate =
                              DateTime(_selectedDate.year,
                                  _selectedDate.month + 1))),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  height: 80,
                  child: ListView.builder(
                    key: ValueKey((_selectedDate.year, _selectedDate.month)),
                    scrollDirection: Axis.horizontal,
                    itemCount: DateUtils.getDaysInMonth(
                      _selectedDate.year,
                      _selectedDate.month,
                    ),
                    itemBuilder: (context, index) {
                      final date = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        index + 1,
                      );
                      final isSelected = date.day == _selectedDate.day &&
                          date.month == _selectedDate.month;
                      final hasEvents = _getEventsForDate(date, events).isNotEmpty;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedDate = date),
                        child: Container(
                          width: 60,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                              color: isSelected
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .outline
                                          .withValues(alpha: 0.3))),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(DateFormat('EEE').format(date),
                                  style: Theme.of(context).textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text('${date.day}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              if (hasEvents)
                                Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        shape: BoxShape.circle)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: selectedEvents.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.event_outlined,
                                  size: 64,
                                  color:
                                      Theme.of(context).colorScheme.secondary),
                              const SizedBox(height: 16),
                              Text('No events on this day',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: selectedEvents.length,
                          itemBuilder: (context, index) {
                            final event = selectedEvents[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline
                                          .withValues(alpha: 0.3))),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                          child: Text(event.title,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600))),
                                      if (event.category != null)
                                        Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                            child: Text(event.category!,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(Icons.access_time,
                                          size: 16,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .secondary),
                                      const SizedBox(width: 4),
                                      Text(
                                          _formatEventTimes(event),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium),
                                    ],
                                  ),
                                  if (event.location != null) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on_outlined,
                                            size: 16,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .secondary),
                                        const SizedBox(width: 4),
                                        Text(event.location!,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium),
                                      ],
                                    ),
                                  ],
                                  if (event.description != null) ...[
                                    const SizedBox(height: 8),
                                    Text(event.description!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .secondary)),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
        },
      ),
      floatingActionButton: FloatingActionButton(
          onPressed: _showAddEventDialog, child: const Icon(Icons.add)),
    );
  }
}

import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Fields = Map<String, String>;

int? parseInrPaise(String input) {
  final value = input.trim();
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(value)) return null;
  final p = value.split('.');
  return int.parse(p.first) * 100 +
      (p.length == 2 ? int.parse(p.last.padRight(2, '0')) : 0);
}

String formatInrPaise(int amount) {
  final n = amount.abs();
  var a = (n ~/ 100).toString();
  final groups = <String>[];
  var size = 3;
  while (a.length > size) {
    groups.insert(0, a.substring(a.length - size));
    a = a.substring(0, a.length - size);
    size = 2;
  }
  groups.insert(0, a);
  return '${amount < 0 ? '-' : ''}₹${groups.join(',')}.${(n % 100).toString().padLeft(2, '0')}';
}

class _Stop {
  const _Stop(this.place, this.nights);
  final String place;
  final int nights;
}

class _Trip {
  const _Trip(this.raw);
  final Map<String, dynamic> raw;
  String get id => raw['id'] as String;
  String get title => raw['title'] as String;
  String get origin => raw['origin'] as String;
  DateTime get departure => DateTime.parse(raw['departure'] as String);
  int get budget => raw['budget'] as int;
  int get travelers => raw['travelers'] as int;
  List<_Stop> get stops => [
    for (final row in raw['stops'] as List)
      _Stop(row['place'] as String, row['nights'] as int),
  ];
  List<_Fields> get activities => _rows('activities');
  List<_Fields> get expenses => _rows('expenses');
  List<_Fields> get bookings => _rows('bookings');
  List<_Fields> get packing => _rows('packing');
  List<_Fields> _rows(String section) => (raw[section] as List? ?? const [])
      .map((x) => (x as Map).cast<String, String>())
      .toList();
  _Trip rows(String section, List<_Fields> items) =>
      _Trip({...raw, section: items});
  _Trip updateBudget(int value) => _Trip({...raw, 'budget': value});
  int get nights => stops.fold(0, (sum, s) => sum + s.nights);
  int get days => nights + 1;
  int get total =>
      expenses.fold(0, (sum, row) => sum + int.parse(row['paise']!));
  DateTime date(int i) =>
      DateTime(departure.year, departure.month, departure.day + i);
  String place(int index) {
    for (final stop in stops) {
      if (index < stop.nights) return stop.place;
      index -= stop.nights;
    }
    return stops.last.place;
  }
}

class _TripStore extends ValueNotifier<List<_Trip>?> {
  _TripStore() : super(null);
  static const _key = 'tripmate.personal_trips.v1';
  final _prefs = SharedPreferencesAsync();
  String? error;
  Future<void>? _load;
  Future<void> _queue = Future.value();
  Future<void> load() => _load ??= _read();
  Future<void> retry() {
    value = null;
    error = null;
    _load = null;
    return load();
  }

  Future<void> _read() async {
    try {
      final raw = await _prefs.getString(_key);
      value = raw == null
          ? []
          : [
              for (final row in jsonDecode(raw) as List)
                _Trip(Map<String, dynamic>.from(row as Map)),
            ];
    } catch (_) {
      error = 'Could not read trips on this device.';
      value = [];
    }
  }

  Future<void> change(List<_Trip> Function(List<_Trip>) fn) {
    final next = _queue.then((_) async {
      await load();
      if (error != null) throw StateError(error!);
      final result = fn(value!);
      await _prefs.setString(
        _key,
        jsonEncode(result.map((t) => t.raw).toList()),
      );
      value = result;
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<void> update(_Trip trip) => change(
    (items) => [for (final item in items) item.id == trip.id ? trip : item],
  );
}

final _store = _TripStore();

void _toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> _save(BuildContext context, Future<void> write) async {
  try {
    await write;
  } catch (_) {
    if (context.mounted) {
      _toast(context, 'Could not save trips on this device.');
    }
  }
}

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});
  static Future<bool> createTrip(
    BuildContext context, {
    String? destination,
  }) async {
    final theme = Theme.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final barrierColor = theme.colorScheme.scrim.withValues(alpha: 0.48);
    final t = await showGeneralDialog<_Trip>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: barrierColor,
      transitionDuration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 190),
      pageBuilder: (context, _, _) => Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: Theme(data: theme, child: _CreateTrip(destination)),
          ),
        ],
      ),
      transitionBuilder: (context, animation, _, child) => reducedMotion
          ? child
          : FadeTransition(
              opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
              child: child,
            ),
    );
    if (t == null || !context.mounted) return false;
    try {
      await _store.change((trips) => [t, ...trips]);
      return true;
    } catch (_) {
      if (context.mounted) {
        _toast(context, 'Could not save trips on this device.');
      }
      return false;
    }
  }

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _store,
    builder: (context, trips, _) => SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text(
            'YOUR TRAVEL DESK',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your trips',
            style: Theme.of(context).textTheme.headlineLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Routes, reservations and budgets. Always with you, even offline.',
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _store.error == null
                  ? () => TripsPage.createTrip(context)
                  : null,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Plan a trip'),
            ),
          ),
          const SizedBox(height: 16),
          if (trips == null)
            const Center(child: CircularProgressIndicator())
          else if (_store.error != null)
            ListTile(
              title: Text(_store.error!),
              trailing: TextButton(
                onPressed: _store.retry,
                child: const Text('Retry'),
              ),
            )
          else if (trips.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.route_outlined),
                title: Text('Every trip starts somewhere.'),
                subtitle: Text(
                  'Plan one city or add multiple stops to make a route.',
                ),
              ),
            )
          else
            for (final t in trips)
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.route_outlined),
                  ),
                  title: Text(t.title),
                  subtitle: Text(
                    '${t.stops.map((s) => s.place).join(' → ')}\n${t.nights} nights',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _TripDetail(id: t.id),
                    ),
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

class _CreateTrip extends StatefulWidget {
  const _CreateTrip(this.destination);
  final String? destination;
  @override
  State<_CreateTrip> createState() => _CreateTripState();
}

class _CreateTripState extends State<_CreateTrip> {
  final form = GlobalKey<FormState>();
  late final stops = <_Fields>[
    {'place': widget.destination ?? '', 'nights': '2'},
  ];
  final values = <String, String>{'travelers': '1'};
  DateTime departure = DateUtils.dateOnly(DateTime.now());
  String? routeError;

  void submit() {
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !invalid.first.mounted) return;
        Scrollable.ensureVisible(
          invalid.first.context,
          alignment: 0.18,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 170),
        );
      });
      return;
    }
    final route = [
      for (final s in stops)
        {'place': s['place']!.trim(), 'nights': int.parse(s['nights']!.trim())},
    ];
    if (route.fold(0, (n, s) => n + (s['nights'] as int)) > 60) {
      setState(() => routeError = 'Choose at most 60 nights per trip.');
      return;
    }
    final name = values['title']?.trim() ?? '';
    Navigator.pop(
      context,
      _Trip({
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'title': name.isNotEmpty ? name : 'Trip to ${route.first['place']}',
        'origin': values['origin']!.trim(),
        'departure': departure.toIso8601String(),
        'stops': route,
        'budget': parseInrPaise(values['budget'] ?? '') ?? 0,
        'travelers': int.parse(values['travelers']!.trim()),
      }),
    );
  }

  Widget _section(
    BuildContext context,
    String number,
    IconData icon,
    String title,
    List<Widget> children,
  ) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.outlineVariant.withValues(alpha: .56)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: color.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    number,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color.primary,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _pair(
    Widget first,
    Widget second, {
    int firstFlex = 1,
    int secondFlex = 1,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 275 ||
          MediaQuery.textScalerOf(context).scale(14) > 19) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: firstFlex, child: first),
          const SizedBox(width: 10),
          Expanded(flex: secondFlex, child: second),
        ],
      );
    },
  );

  Future<void> _chooseDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final year = DateTime.now().year;
    final selected = await showDatePicker(
      context: context,
      initialDate: departure,
      firstDate: DateTime(year - 3),
      lastDate: DateTime(year + 5),
    );
    if (selected != null && mounted) {
      setState(() => departure = selected);
    }
  }

  Widget _stop(BuildContext context, int index) {
    final data = stops[index];
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: ObjectKey(data),
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Stop ${index + 1}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              if (index > 0)
                IconButton(
                  onPressed: () => setState(() {
                    stops.insert(index - 1, stops.removeAt(index));
                    routeError = null;
                  }),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                  tooltip: 'Move stop up',
                ),
              if (stops.length > 1)
                IconButton(
                  onPressed: () => setState(() {
                    stops.removeAt(index);
                    routeError = null;
                  }),
                  icon: const Icon(Icons.close_rounded, size: 19),
                  tooltip: 'Remove stop',
                ),
            ],
          ),
          const SizedBox(height: 8),
          _pair(
            _field(data, 'place', 'Destination'),
            _field(
              data,
              'nights',
              'Nights',
              numeric: true,
              validator: _range(1, 30),
            ),
            firstFlex: 3,
            secondFlex: 2,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final subtle = theme.textTheme.bodySmall?.copyWith(
      color: color.onSurfaceVariant,
    );
    final localizations = MaterialLocalizations.of(context);
    final headerTint = Color.alphaBlend(
      color.primary.withValues(
        alpha: theme.brightness == Brightness.dark ? .12 : .08,
      ),
      color.surfaceContainerLow,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      insetAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 130),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: color.outlineVariant.withValues(alpha: .66)),
      ),
      backgroundColor: color.surface,
      surfaceTintColor: Colors.transparent,
      child: SizedBox(
        width: 470,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerTint, color.surface],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 15, 9, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: color.primaryContainer,
                      foregroundColor: color.onPrimaryContainer,
                      child: const Icon(Icons.route_rounded, size: 23),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Plan a trip',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Build your route and save it offline.',
                            style: subtle,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: localizations.closeButtonTooltip,
                    ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: Form(
                key: form,
                child: SingleChildScrollView(
                  key: const Key('trip-plan-scroll'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 3, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section(
                        context,
                        '01',
                        Icons.my_location_rounded,
                        'Origin',
                        [
                          _field(values, 'origin', 'Starting city'),
                          _field(
                            values,
                            'title',
                            'Trip name (optional)',
                            required: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      _section(
                        context,
                        '02',
                        Icons.today_outlined,
                        'Dates & budget',
                        [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _chooseDate,
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                              ),
                              label: Text(
                                'Departure: ${localizations.formatMediumDate(departure)}',
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          _pair(
                            _field(
                              values,
                              'travelers',
                              'Travelers',
                              validator: _range(1, 99),
                              numeric: true,
                            ),
                            _field(
                              values,
                              'budget',
                              'Budget (optional)',
                              prefix: '\u20b9 ',
                              validator: _money,
                              numeric: true,
                              required: false,
                            ),
                            secondFlex: 2,
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      _section(
                        context,
                        '03',
                        Icons.alt_route_rounded,
                        'Route stops',
                        [
                          Text(
                            'Add destinations in the order you’ll visit.',
                            style: subtle,
                          ),
                          const SizedBox(height: 10),
                          for (var index = 0; index < stops.length; index++)
                            _stop(context, index),
                          if (stops.length < 12)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => setState(() {
                                  stops.add({'place': '', 'nights': '1'});
                                  routeError = null;
                                }),
                                icon: const Icon(
                                  Icons.add_location_alt_outlined,
                                ),
                                label: const Text('Add another city'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: color.surfaceContainerLow,
                border: Border(top: BorderSide(color: color.outlineVariant)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 16, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (routeError != null)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 7),
                          child: Text(
                            routeError!,
                            style: subtle?.copyWith(color: color.error),
                          ),
                        ),
                      ),
                    OverflowBar(
                      alignment: MainAxisAlignment.end,
                      spacing: 7,
                      overflowSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        FilledButton.icon(
                          onPressed: submit,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Save trip'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? Function(String) _range(int min, int max) => (v) {
  final n = int.tryParse(v);
  return n == null || n < min || n > max ? 'Enter $min to $max.' : null;
};
String? _money(String v) =>
    parseInrPaise(v) == null ? 'Enter a valid INR amount.' : null;
Widget _field(
  _Fields values,
  String key,
  String label, {
  bool required = true,
  bool numeric = false,
  String? prefix,
  String? Function(String)? validator,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: TextFormField(
    initialValue: values[key] ?? '',
    decoration: InputDecoration(labelText: label, prefixText: prefix),
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    onChanged: (v) => values[key] = v,
    validator: (raw) {
      final value = raw?.trim() ?? '';
      if (value.isEmpty) return required ? 'Required.' : null;
      if (value.length > 250) return 'Use 250 characters or fewer.';
      return validator?.call(value);
    },
  ),
);

Future<_Fields?> _edit(
  BuildContext context,
  String heading,
  List<Widget> Function(_Fields) fields, {
  _Fields initial = const {},
}) {
  final values = _Fields.from(initial);
  final form = GlobalKey<FormState>();
  return showDialog<_Fields>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(heading),
      content: SizedBox(
        width: 380,
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: fields(values),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, values);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

class _TripDetail extends StatelessWidget {
  const _TripDetail({required this.id});
  final String id;

  Future<void> _delete(BuildContext c) async {
    final yes = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: const Text(
          'This will remove the plans, bookings and expenses on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete trip'),
          ),
        ],
      ),
    );
    if (yes != true || !c.mounted) return;
    try {
      await _store.change((list) => list.where((t) => t.id != id).toList());
      if (c.mounted) Navigator.pop(c);
    } catch (_) {
      if (c.mounted) _toast(c, 'Could not delete trip.');
    }
  }

  Future<void> _export(BuildContext c, _Trip t) async {
    final loc = MaterialLocalizations.of(c);
    final b = StringBuffer()
      ..writeln(t.title)
      ..writeln([t.origin, ...t.stops.map((x) => x.place)].join(' → '));
    for (var i = 0; i < t.days; i++) {
      b.writeln(
        '\nDay ${i + 1} · ${loc.formatMediumDate(t.date(i))} · ${t.place(i)}',
      );
      for (final a in t.activities.where((a) => a['day'] == '$i')) {
        b.writeln('• ${a['slot']}: ${a['name']}');
      }
    }
    try {
      await Clipboard.setData(ClipboardData(text: b.toString()));
      if (c.mounted) {
        _toast(c, 'Itinerary copied without booking references and expenses.');
      }
    } catch (_) {
      if (c.mounted) _toast(c, 'Could not access the clipboard.');
    }
  }

  Future<void> _update(
    BuildContext c,
    _Trip t,
    String kind,
    List<_Fields> rows, {
    int? index,
    int? day,
  }) async {
    final old = index == null ? null : rows[index];
    final heading = switch (kind) {
      'activities' => 'Activity or backup plan',
      'expenses' => 'Expense',
      'bookings' => 'Booking',
      _ => 'Packing item',
    };
    final initial =
        old ??
        switch (kind) {
          'activities' => {'slot': 'Morning', 'day': '$day'},
          'expenses' => {'category': 'Transport'},
          'packing' => {'done': 'false'},
          _ => <String, String>{},
        };
    Widget options(_Fields f, String key, String label, List<String> values) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DropdownButtonFormField<String>(
            initialValue: f[key],
            decoration: InputDecoration(labelText: label),
            items: [
              for (final v in values)
                DropdownMenuItem(value: v, child: Text(v)),
            ],
            onChanged: (v) => f[key] = v!,
          ),
        );
    final updated = await _edit(
      c,
      heading,
      (f) => [
        _field(f, 'name', 'Name'),
        if (kind == 'activities') ...[
          options(f, 'slot', 'Time', [
            'Morning',
            'Afternoon',
            'Evening',
            'Backup plan',
          ]),
          _field(f, 'notes', 'Notes (optional)', required: false),
        ],
        if (kind == 'expenses') ...[
          _field(
            f,
            'amount',
            'Amount (₹)',
            numeric: true,
            validator: (v) => (parseInrPaise(v) ?? 0) > 0
                ? null
                : 'Enter an amount above zero.',
          ),
          options(f, 'category', 'Category', [
            'Transport',
            'Accommodation',
            'Food',
            'Activities',
            'Shopping',
            'Other',
          ]),
        ],
        if (kind == 'bookings') ...[
          _field(f, 'provider', 'Provider (optional)', required: false),
          _field(
            f,
            'day',
            'Trip day (optional)',
            required: false,
            validator: _range(1, t.days),
            numeric: true,
          ),
          _field(
            f,
            'reference',
            'Confirmation number (optional)',
            required: false,
          ),
          _field(
            f,
            'notes',
            'Check-in or other notes (optional)',
            required: false,
          ),
        ],
      ],
      initial: initial,
    );
    if (updated == null || !c.mounted) return;
    if (kind == 'expenses') {
      updated['paise'] = '${parseInrPaise(updated['amount']!)!}';
    }
    final next = [...rows];
    if (index == null) {
      next.add(updated);
    } else {
      next[index] = updated;
    }
    await _save(c, _store.update(t.rows(kind, next)));
  }

  Future<void> _options(
    BuildContext c,
    _Trip t,
    String kind,
    List<_Fields> rows,
    int index,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: c,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!c.mounted) return;
    if (action == 'edit') {
      await _update(c, t, kind, rows, index: index);
    } else if (action == 'remove') {
      await _save(c, _store.update(t.rows(kind, [...rows]..removeAt(index))));
    }
  }

  Widget _itinerary(BuildContext c, _Trip t) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Card(
        child: ListTile(
          leading: const Icon(Icons.route_outlined),
          title: const Text('Your route'),
          subtitle: Text(
            [
              t.origin,
              ...t.stops.map((x) => '${x.place} (${x.nights}n)'),
            ].join(' → '),
          ),
        ),
      ),
      for (var i = 0; i < t.days; i++) _day(c, t, i),
    ],
  );

  Widget _day(BuildContext c, _Trip t, int i) {
    final rows = t.activities;
    final transfer = i > 0 && t.place(i - 1) != t.place(i);
    return Card(
      child: ExpansionTile(
        key: PageStorageKey('trip-day-$i'),
        leading: CircleAvatar(child: Text('${i + 1}')),
        title: Text('${t.place(i)}${i == t.nights ? ' · Departure' : ''}'),
        subtitle: Text(
          '${MaterialLocalizations.of(c).formatMediumDate(t.date(i))}${transfer ? ' • Transfer day' : ''}',
        ),
        children: [
          for (final (index, row) in rows.indexed)
            if (row['day'] == '$i')
              ListTile(
                title: Text(row['name']!),
                subtitle: Text(
                  [
                    row['slot']!,
                    if ((row['notes'] ?? '').isNotEmpty) row['notes']!,
                  ].join(' · '),
                ),
                trailing: IconButton(
                  tooltip: 'Activity options',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onPressed: () => _options(c, t, 'activities', rows, index),
                ),
              ),
          TextButton.icon(
            onPressed: () => _update(c, t, 'activities', rows, day: i),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add an activity'),
          ),
        ],
      ),
    );
  }

  Future<void> _budgetLimit(BuildContext c, _Trip t) async {
    final result = await _edit(
      c,
      'Edit trip budget',
      (f) => [
        _field(
          f,
          'budget',
          'Trip budget (₹)',
          numeric: true,
          validator: _money,
        ),
        const Text('Use zero to clear the limit.'),
      ],
      initial: {'budget': (t.budget / 100).toStringAsFixed(2)},
    );
    if (result != null && c.mounted) {
      await _save(
        c,
        _store.update(t.updateBudget(parseInrPaise(result['budget']!)!)),
      );
    }
  }

  Widget _totals(BuildContext c, _Trip t) {
    final left = t.budget - t.total;
    final each = t.total ~/ t.travelers;
    final rem = t.total % t.travelers;
    return Card(
      color: Theme.of(c).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recorded spending'),
            Text(
              formatInrPaise(t.total),
              style: Theme.of(c).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            if (t.budget > 0) ...[
              LinearProgressIndicator(
                value: (t.total / t.budget).clamp(0.0, 1.0).toDouble(),
              ),
              const SizedBox(height: 8),
              Text(
                left < 0
                    ? '${formatInrPaise(-left)} over budget'
                    : '${formatInrPaise(left)} left of ${formatInrPaise(t.budget)}',
              ),
            ] else
              const Text('No budget limit set.'),
            if (t.travelers > 1 && t.total > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  rem == 0
                      ? 'Equal-share estimate: ${formatInrPaise(each)} each for ${t.travelers} travelers.'
                      : 'Equal-share estimate: $rem × ${formatInrPaise(each + 1)} and '
                            '${t.travelers - rem} × ${formatInrPaise(each)}.',
                ),
              ),
            TextButton(
              onPressed: () => _budgetLimit(c, t),
              child: const Text('Edit budget'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(
    BuildContext c,
    _Trip t,
    String kind,
    List<_Fields> rows,
    String label,
  ) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (kind == 'expenses') _totals(c, t),
      if (kind == 'bookings')
        const ListTile(
          title: Text('Booking organizer'),
          subtitle: Text('Save reservations you already made elsewhere.'),
        ),
      if (kind == 'packing')
        ListTile(
          title: const Text('Packing list'),
          subtitle: Text(
            '${rows.where((r) => r['done'] == 'true').length} of ${rows.length} items packed',
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _update(c, t, kind, rows),
          icon: const Icon(Icons.add_rounded),
          label: Text('Add $label'),
        ),
      ),
      if (rows.isEmpty) const ListTile(title: Text('Nothing added yet.')),
      for (final (i, row) in rows.indexed)
        if (kind == 'packing')
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  title: Text(row['name']!),
                  value: row['done'] == 'true',
                  onChanged: (checked) {
                    final next = [...rows];
                    next[i] = {...row, 'done': '${checked == true}'};
                    _save(c, _store.update(t.rows(kind, next)));
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_horiz_rounded),
                tooltip: 'Packing item options',
                onPressed: () => _options(c, t, kind, rows, i),
              ),
            ],
          )
        else
          Card(
            child: ListTile(
              leading: Icon(
                kind == 'bookings'
                    ? Icons.confirmation_number_outlined
                    : Icons.receipt_long_outlined,
              ),
              title: Text(row['name']!),
              subtitle: Text(
                kind == 'expenses'
                    ? row['category']!
                    : [
                        if ((row['provider'] ?? '').isNotEmpty)
                          row['provider']!,
                        if ((row['day'] ?? '').isNotEmpty) 'Day ${row['day']}',
                        if ((row['reference'] ?? '').isNotEmpty)
                          'Ref: ${row['reference']}',
                        if ((row['notes'] ?? '').isNotEmpty) row['notes']!,
                      ].join(' • '),
              ),
              trailing: kind == 'expenses'
                  ? Text(formatInrPaise(int.parse(row['paise']!)))
                  : const Icon(Icons.more_horiz_rounded),
              onTap: () => _options(c, t, kind, rows, i),
            ),
          ),
    ],
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _store,
    builder: (c, list, _) {
      final t = list?.where((t) => t.id == id).firstOrNull;
      if (t == null) return const Scaffold(body: SizedBox.shrink());
      return DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(t.title),
            actions: [
              IconButton(
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: 'Copy itinerary',
                onPressed: () => _export(c, t),
              ),
              PopupMenuButton<String>(
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'delete', child: Text('Delete trip')),
                ],
                onSelected: (_) => _delete(c),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(text: 'Itinerary'),
                Tab(text: 'Budget'),
                Tab(text: 'Bookings'),
                Tab(text: 'Packing'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _itinerary(c, t),
              _list(c, t, 'expenses', t.expenses, 'expense'),
              _list(c, t, 'bookings', t.bookings, 'booking'),
              _list(c, t, 'packing', t.packing, 'packing item'),
            ],
          ),
        ),
      );
    },
  );
}

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

@immutable
class IndiaDestination {
  const IndiaDestination({
    required this.name,
    required this.region,
    required this.category,
  });
  final String name;
  final String region;
  final String category;

  String get photoSlug {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug;
  }

  String get photoAsset => 'assets/destinations/$photoSlug.jpg';

  Uri get mapSearch => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$name, $region, India',
  });
}

/// Keep landmarks and shorelines in frame on cards and detail headers.
Alignment destinationPhotoAlignment(String slug) => switch (slug) {
  'hampi' => const Alignment(0, -0.32),
  'puri-beach' => Alignment.center,
  'varanasi' => const Alignment(0.16, 0.6),
  _ => Alignment.center,
};

/// Curated attractions in or near a destination. No live availability data.
List<String> placesToVisitFor(IndiaDestination place) =>
    _placesToVisit[place.photoSlug] ?? const [];

const _placesToVisit = <String, List<String>>{
  'munnar': [
    'Eravikulam National Park',
    'Mattupetty Dam',
    'Tea Museum',
    'Top Station',
  ],
  'darjeeling': [
    'Tiger Hill',
    'Batasia Loop',
    'Himalayan Mountaineering Institute',
    'Peace Pagoda',
  ],
  'gangtok': [
    'MG Marg',
    'Namgyal Institute of Tibetology',
    'Rumtek Monastery',
    'Tsomgo Lake',
  ],
  'gulmarg': [
    'Gulmarg Gondola',
    'Apharwat Peak',
    'Gulmarg Biosphere Reserve',
    'Drung Waterfall',
  ],
  'nainital': [
    'Naini Lake',
    'Naina Devi Temple',
    'Snow View Point',
    'Tiffin Top',
  ],
  'palolem-beach': [
    'Palolem Beach',
    'Patnem Beach',
    'Agonda Beach',
    'Cabo de Rama Fort',
  ],
  'varkala-beach': [
    'Varkala Beach',
    'Varkala Cliff',
    'Janardanaswamy Temple',
    'Kappil Beach',
  ],
  'puri-beach': [
    'Puri Beach',
    'Shree Jagannath Temple',
    'Gundicha Temple',
    'Raghurajpur Heritage Crafts Village',
  ],
  'hampi': [
    'Virupaksha Temple',
    'Vijaya Vittala Temple',
    'Lotus Mahal',
    'Elephant Stables',
  ],
  'konark-sun-temple': [
    'Konark Sun Temple',
    'Archaeological Museum, Konark',
    'Chandrabhaga Beach',
    'Ramachandi Temple',
  ],
  'jaipur': ['Amber Fort', 'Hawa Mahal', 'City Palace', 'Jantar Mantar'],
  'varanasi': [
    'Shri Kashi Vishwanath Temple',
    'Dashashwamedh Ghat',
    'Assi Ghat',
    'Ganga River',
  ],
  'golden-temple': [
    'Sri Harmandir Sahib',
    'Amrit Sarovar',
    'Akal Takht',
    'Jallianwala Bagh',
  ],
  'rameswaram': [
    'Ramanathaswamy Temple',
    'Agni Theertham',
    'Pamban Bridge',
    'Dhanushkodi',
  ],
};

/// Offline planning suggestions, not live routes, availability or timetables.
typedef DestinationTransport = ({
  String rail,
  String air,
  String road,
  String source,
});

DestinationTransport? transportFor(IndiaDestination place) =>
    _transport[place.name];

const _transport = <String, DestinationTransport>{
  'Munnar': (
    rail: 'Aluva railway station; continue by road.',
    air: 'Cochin International Airport (COK); continue by road.',
    road: 'Look for buses or arrange a cab from Aluva or Kochi.',
    source: 'https://www.incredibleindia.gov.in/en/kerala/munnar/munnar-travel-blog-tourist-places',
  ),
  'Darjeeling': (
    rail: 'New Jalpaiguri (NJP); plan an onward hill-road transfer.',
    air: 'Bagdogra Airport (IXB); continue by road.',
    road: 'Start the hill-road leg from Siliguri; check shared or private cab options.',
    source: 'https://www.incredibleindia.gov.in/en/west-bengal/darjeeling/darjeeling-the-queen-of-eastern-himalayas',
  ),
  'Gangtok': (
    rail: 'New Jalpaiguri (NJP); continue by road to Gangtok.',
    air: 'Bagdogra Airport (IXB); plan for a separate road transfer.',
    road: 'Use Siliguri as a road gateway; check onward shared or private cab options.',
    source: 'https://www.incredibleindia.gov.in/en/trips/trip-listing/the-perfect-coolcation-in-sikkim-darjeeling',
  ),
  'Gulmarg': (
    rail: 'Check trains serving Baramulla; arrange the onward road leg.',
    air: 'Srinagar Airport (SXR); continue by road.',
    road: 'Start from Srinagar or Baramulla and verify hill-road conditions before setting out.',
    source: 'https://divcomkashmir.jk.gov.in/tourist-place/gulmarg/',
  ),
  'Nainital': (
    rail: 'Kathgodam railway station; continue by road.',
    air: 'Pantnagar Airport (PGH); continue by road.',
    road: 'Check a cab or bus from Kathgodam or nearby Haldwani.',
    source: 'https://www.incredibleindia.gov.in/en/uttarakhand/nainital',
  ),
  'Palolem Beach': (
    rail: 'Madgaon Junction (MAO); continue south by road.',
    air: 'Dabolim Airport (GOI); continue by road to Canacona.',
    road: 'Check buses or cabs from Margao towards Canacona and Palolem.',
    source: 'https://www.incredibleindia.gov.in/en/goa/goa/palolem-beach',
  ),
  'Varkala Beach': (
    rail: 'Varkala Sivagiri railway station; continue to the beach by local transport.',
    air: 'Thiruvananthapuram International Airport (TRV); continue by road.',
    road: 'From Varkala town, check a local auto-rickshaw or cab to the beach.',
    source: 'https://www.keralatourism.org/adventure-tourism/parasailing/varkala-papanasam-beach',
  ),
  'Puri Beach': (
    rail: 'Puri railway station; continue to the beach by local transport.',
    air: 'Biju Patnaik International Airport (BBI), Bhubaneswar; continue by road.',
    road: 'Check buses or cabs from Bhubaneswar to Puri.',
    source: 'https://odishatourism.gov.in/en/destinations/puri',
  ),
  'Hampi': (
    rail: 'Hosapete Junction (HPT); continue by road to Hampi.',
    air: 'Hubballi Airport (HBX) is an option; arrange the onward drive.',
    road: 'Use Hosapete for the final road leg to Hampi.',
    source: 'https://vijayanagara.nic.in/en/tourist-place/kamalmahal-hampi/',
  ),
  'Konark Sun Temple': (
    rail: 'Puri railway station; continue by road to Konark.',
    air: 'Biju Patnaik International Airport (BBI), Bhubaneswar; continue by road.',
    road: 'Check buses or cabs from Puri for the coastal road leg.',
    source: 'https://puri.odisha.gov.in/en/tourism/tourist-places/konark',
  ),
  'Jaipur': (
    rail: 'Jaipur Junction (JP); continue to your stop by local transport.',
    air: 'Jaipur International Airport (JAI); continue into the city by road.',
    road: 'Check intercity buses to Jaipur and allow for a separate local transfer.',
    source: 'https://www.incredibleindia.gov.in/en/rajasthan/jaipur',
  ),
  'Varanasi': (
    rail: 'Varanasi Junction (BSB); plan the onward ride and walk for old-city stops.',
    air: 'Lal Bahadur Shastri International Airport (VNS); continue by road.',
    road: 'Check intercity buses or drive to the city; some lanes near the ghats are easier on foot.',
    source: 'https://www.incredibleindia.gov.in/en/uttar-pradesh/varanasi',
  ),
  'Golden Temple': (
    rail: 'Amritsar Junction (ASR); continue towards the old city by local transport.',
    air: 'Sri Guru Ram Dass Jee International Airport (ATQ); continue by road into Amritsar.',
    road: 'From central Amritsar, arrange a cab or auto-rickshaw and allow for the final walk.',
    source: 'https://www.incredibleindia.gov.in/en/punjab/amritsar',
  ),
  'Rameswaram': (
    rail: 'Check trains to Rameswaram railway station (RMM).',
    air: 'Madurai Airport (IXM); plan the onward road journey.',
    road: 'Check intercity buses or arrange a cab from Madurai.',
    source: 'https://www.tnurbantree.tn.gov.in/rameswaram/how-to-reach/',
  ),
};

Future<List<IndiaDestination>> loadIndiaDestinations([
  AssetBundle? bundle,
]) async {
  final data = jsonDecode(
    await (bundle ?? rootBundle).loadString('assets/data/india_curated.json'),
  ) as Map<String, dynamic>;
  return [
    for (final region in data['regions'] as List<dynamic>)
      for (final place in region['places'] as List<dynamic>)
        IndiaDestination(
          name: place['name'] as String,
          region: region['region'] as String,
          category: place['category'] as String,
        ),
  ];
}

String _searchText(String value) => value.toLowerCase().replaceAll('ü', 'u');

List<IndiaDestination> filterIndiaDestinations(
  Iterable<IndiaDestination> places, {
  String search = '',
  String? region,
  String? category,
  Set<String>? saved,
}) {
  final tokens = _searchText(search)
      .trim()
      .split(RegExp(r'\s+'))
      .where((n) => n.isNotEmpty);
  return places
      .where((place) {
        if (region != null && place.region != region) return false;
        if (category != null && place.category != category) return false;
        if (saved != null && !saved.contains(place.name)) return false;
        final text = _searchText(
          '${place.name} ${place.region} ${place.category}',
        );
        return tokens.every(text.contains);
      })
      .toList(growable: false);
}

IconData _categoryIcon(String category) => switch (category) {
  'Hills' => Icons.landscape_outlined,
  'Heritage' => Icons.account_balance_outlined,
  'Pilgrimage' => Icons.temple_hindu_outlined,
  'Nature' => Icons.park_outlined,
  'Culture' => Icons.palette_outlined,
  'Wildlife' => Icons.pets_outlined,
  'Beach' => Icons.beach_access_outlined,
  'Adventure' => Icons.hiking_outlined,
  _ => Icons.place_outlined,
};

class ExplorePage extends StatefulWidget {
  const ExplorePage({
    super.key,
    required this.onPlan,
    required this.saved,
    required this.onToggleSave,
    this.initialCategory,
  });
  final void Function(String) onPlan;
  final Set<String> saved;
  final String? initialCategory;
  final void Function(String) onToggleSave;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _search = TextEditingController();
  Future<List<IndiaDestination>>? _catalog;
  String? _region;
  late String? _category = widget.initialCategory;
  bool _savedOnly = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _catalog ??= loadIndiaDestinations(DefaultAssetBundle.of(context));
  }

  @override
  void didUpdateWidget(covariant ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategory != widget.initialCategory) {
      _category = widget.initialCategory;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _region = null;
      _category = null;
      _savedOnly = false;
      _search.clear();
    });
  }

  Future<void> _pickFilter(
    String title,
    List<String> options,
    String? current,
    ValueChanged<String?> update,
  ) async {
    final result = await showModalBottomSheet<({String? value})>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .66,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: options.length + 1,
                itemBuilder: (context, index) {
                  final value = index == 0 ? null : options[index - 1];
                  return ListTile(
                    title: Text(value ?? 'All'),
                    selected: value == current,
                    trailing: value == current
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.pop(context, (value: value)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => update(result.value));
  }

  void _open(IndiaDestination place) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => _DestinationDetails(
          place: place,
          initiallySaved: widget.saved.contains(place.name),
          onToggle: () => widget.onToggleSave(place.name),
          onPlan: () {
            Navigator.of(routeContext).pop();
            widget.onPlan(place.name);
          },
        ),
      ),
    );
  }

  Widget _placeCard(IndiaDestination place, {required bool grid}) {
    return _DestinationCard(
      place: place,
      saved: widget.saved.contains(place.name),
      onOpen: () => _open(place),
      onToggle: () => widget.onToggleSave(place.name),
      grid: grid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SafeArea(
      child: FutureBuilder<List<IndiaDestination>>(
        future: _catalog,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: FilledButton.tonalIcon(
                onPressed: () => setState(
                  () => _catalog = loadIndiaDestinations(
                    DefaultAssetBundle.of(context),
                  ),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Reload destination guide'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.requireData;
          final regions = all.map((p) => p.region).toSet().toList()..sort();
          final categories = all.map((p) => p.category).toSet().toList()
            ..sort();
          final places = filterIndiaDestinations(
            all,
            search: _search.text,
            region: _region,
            category: _category,
            saved: _savedOnly ? widget.saved : null,
          );
          return CustomScrollView(
            key: const PageStorageKey('explore-india'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EXPLORE  /  INDIA',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Find your next stop.',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${all.length} destinations across ${regions.length} states and territories. Browse the guide offline.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search places, states or trip types',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () => setState(_search.clear),
                                  icon: const Icon(Icons.close),
                                ),
                          filled: true,
                          fillColor: colors.surfaceContainerLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.map_outlined, size: 17),
                            label: Text(_region ?? 'State / UT'),
                            onPressed: () => _pickFilter(
                              'Choose a state or UT',
                              regions,
                              _region,
                              (value) => _region = value,
                            ),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.tune, size: 17),
                            label: Text(_category ?? 'Trip type'),
                            onPressed: () => _pickFilter(
                              'Choose a trip type',
                              categories,
                              _category,
                              (value) => _category = value,
                            ),
                          ),
                          FilterChip(
                            avatar: const Icon(
                              Icons.bookmark_outline,
                              size: 17,
                            ),
                            label: const Text('Saved'),
                            selected: _savedOnly,
                            onSelected: (value) =>
                                setState(() => _savedOnly = value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${places.length} ${places.length == 1 ? 'place' : 'places'}',
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
              ),
              if (places.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.travel_explore,
                          size: 38,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text('No destinations match those filters.'),
                        TextButton(
                          onPressed: _reset,
                          child: const Text('Reset filters'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver:
                      MediaQuery.sizeOf(context).width >= 350 &&
                          MediaQuery.textScalerOf(context).scale(16) <= 20
                      ? SliverGrid.builder(
                          itemCount: places.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 226,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                          itemBuilder: (context, index) =>
                              _placeCard(places[index], grid: true),
                        )
                      : SliverList.builder(
                          itemCount: places.length,
                          itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _placeCard(places[index], grid: false),
                          ),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DestinationPhoto extends StatelessWidget {
  const _DestinationPhoto({required this.place, required this.large});
  final IndiaDestination place;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final requested =
            (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                .round();
        final maxWidth = large ? 1280 : 800;
        return Image.asset(
          place.photoAsset,
          fit: BoxFit.cover,
          alignment: destinationPhotoAlignment(place.photoSlug),
          cacheWidth: requested.clamp(1, maxWidth),
          width: double.infinity,
          height: double.infinity,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [colors.secondaryContainer, colors.primaryContainer],
              ),
            ),
            child: Center(
              child: Icon(
                _categoryIcon(place.category),
                size: large ? 58 : 44,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.place,
    required this.saved,
    required this.onOpen,
    required this.onToggle,
    required this.grid,
  });

  final IndiaDestination place;
  final bool saved;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontSize: 14,
      height: 1.2,
      fontWeight: FontWeight.w800,
    );
    final titleHeight = MediaQuery.textScalerOf(context).scale(14) * 2.5;
    final photo = Stack(
      fit: StackFit.expand,
      children: [
        _DestinationPhoto(place: place, large: false),
        Positioned(
          left: 12,
          bottom: 12,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xDB122833),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                place.category,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: const Color(0xFFF1F8FB),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Stack(
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (grid)
                  Expanded(child: photo)
                else
                  AspectRatio(aspectRatio: 1.95, child: photo),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: grid ? titleHeight : null,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text(
                            place.name,
                            maxLines: grid
                                ? (place.name.contains(' ') ? 2 : 1)
                                : null,
                            overflow: grid ? TextOverflow.ellipsis : null,
                            style: titleStyle,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              place.region,
                              maxLines: grid ? 1 : null,
                              overflow: grid ? TextOverflow.ellipsis : null,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Material(
              color: const Color(0xDB122833),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: saved
                    ? 'Remove saved destination'
                    : 'Save destination',
                onPressed: onToggle,
                color: const Color(0xFFF1F8FB),
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoCredits extends StatefulWidget {
  const _PhotoCredits({required this.place, required this.onOpen})
    : photoSlug = null;
  final String? photoSlug;
  final IndiaDestination place;
  final Future<void> Function(Uri uri, String label) onOpen;

  @override
  State<_PhotoCredits> createState() => _PhotoCreditsState();
}

class _PhotoCreditsState extends State<_PhotoCredits> {
  Future<Map<String, dynamic>?>? _credit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _credit ??= _load(DefaultAssetBundle.of(context));
  }

  Future<Map<String, dynamic>?> _load(AssetBundle bundle) async {
    try {
      final content = await bundle.loadString(
        'assets/destinations/credits.json',
      );
      final credits = jsonDecode(content) as Map<String, dynamic>;
      return credits[widget.photoSlug ?? widget.place.photoSlug]
          as Map<String, dynamic>?;
    } on FlutterError {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Uri? _https(String? value) {
    final uri = Uri.tryParse(value ?? '');
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _credit,
      builder: (context, snapshot) {
        final credit = snapshot.data;
        if (credit == null) return const SizedBox.shrink();
        final source = _https(credit['sourceUrl'] as String?);
        final license = _https(credit['licenseUrl'] as String?);
        return Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.info_outline, size: 16),
            label: Text(credit['caption'] as String? ?? 'Photo credit'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              useSafeArea: true,
              isScrollControlled: true,
              builder: (sheetContext) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      credit['title'] as String? ?? 'Destination photograph',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text('By ${credit['creator'] ?? 'Unknown creator'}'),
                    const SizedBox(height: 4),
                    Text('${credit['license'] ?? 'See source for license'}'),
                    if ((credit['changes'] as String?)?.isNotEmpty ??
                        false) ...[
                      const SizedBox(height: 4),
                      Text('Adaptations: ${credit['changes']}'),
                    ],
                    Wrap(
                      spacing: 8,
                      children: [
                        if (source != null)
                          TextButton(
                            onPressed: () =>
                                widget.onOpen(source, 'the photo source'),
                            child: const Text('Photo source'),
                          ),
                        if (license != null)
                          TextButton(
                            onPressed: () =>
                                widget.onOpen(license, 'the photo license'),
                            child: const Text('License terms'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DestinationDetails extends StatefulWidget {
  const _DestinationDetails({
    required this.place,
    required this.initiallySaved,
    required this.onPlan,
    required this.onToggle,
  });
  final IndiaDestination place;
  final bool initiallySaved;
  final VoidCallback onPlan;
  final VoidCallback onToggle;

  @override
  State<_DestinationDetails> createState() => _DestinationDetailsState();
}

class _DestinationDetailsState extends State<_DestinationDetails> {
  late bool _saved = widget.initiallySaved;

  Future<void> _openExternal({required Uri uri, required String label}) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // An external map or browser may not be available on the device.
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $label on this device.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final placesToVisit = placesToVisitFor(place);
    final transport = transportFor(place);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Destination guide'),
        actions: [
          IconButton(
            tooltip: _saved ? 'Remove saved destination' : 'Save destination',
            onPressed: () {
              widget.onToggle();
              setState(() => _saved = !_saved);
            },
            icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              margin: EdgeInsets.zero,
              color: colors.surfaceContainer,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: _DestinationPhoto(place: place, large: true),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${place.region.toUpperCase()}  /  INDIA',
                          style: text.labelLarge?.copyWith(
                            color: colors.primary,
                            letterSpacing: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          place.name,
                          style: text.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            _PhotoCredits(
              place: place,
              onOpen: (uri, label) => _openExternal(uri: uri, label: label),
            ),
            if (placesToVisit.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text('Places to visit', style: text.titleLarge),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                color: colors.surfaceContainerLow,
                child: Column(
                  children: [
                    for (
                      var index = 0;
                      index < placesToVisit.length;
                      index++
                    ) ...[
                      if (index > 0) const Divider(height: 1, indent: 52),
                      ListTile(
                        leading: Icon(
                          Icons.place_outlined,
                          color: colors.primary,
                        ),
                        title: Text(placesToVisit[index]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (placesToVisit.isNotEmpty) const SizedBox(height: 20),
            Text(place.category, style: text.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Save this stop for later or start a trip around it. Check opening times, permits and availability with local providers before travelling.',
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: widget.onPlan,
              icon: const Icon(Icons.route_outlined),
              label: const Text('Plan a trip'),
            ),
            const SizedBox(height: 10),

            const SizedBox(height: 26),
            Text('Kaise pahunche', style: text.titleLarge),
            const SizedBox(height: 8),
            if (transport != null) ...[
              const Text(
                'Suggested gateways. Check schedules, availability and road conditions before travelling.',
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                color: colors.surfaceContainerLow,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.train_outlined),
                      title: const Text('By train'),
                      subtitle: Text(transport.rail),
                    ),
                    ListTile(
                      leading: const Icon(Icons.flight_outlined),
                      title: const Text('By air'),
                      subtitle: Text(transport.air),
                    ),
                    ListTile(
                      leading: const Icon(Icons.directions_bus_outlined),
                      title: const Text('By road'),
                      subtitle: Text(transport.road),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _openExternal(
                    uri: Uri.parse(transport.source),
                    label: 'the official guide',
                  ),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Official travel guide'),
                ),
              ),
            ] else
              const Text(
                'Open Maps below to look up directions and transport options from your starting point.',
              ),

            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () =>
                  _openExternal(uri: place.mapSearch, label: 'Maps'),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Open in Maps'),
            ),
          ],
        ),
      ),
    );
  }
}

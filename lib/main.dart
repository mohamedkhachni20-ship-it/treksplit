import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'packing.dart';

const ink = Color(0xff203e36);
const moss = Color(0xff326c52);
const sand = Color(0xfff5f4ec);
const lime = Color(0xffd2f290);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(TrekSplit(prefs));
}

class TrekSplit extends StatelessWidget {
  final SharedPreferences prefs;
  const TrekSplit(this.prefs, {super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TrekSplit',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: moss,
        primary: moss,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: sand,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: PackingPage(prefs),
  );
}

class PackingPage extends StatefulWidget {
  final SharedPreferences prefs;
  const PackingPage(this.prefs, {super.key});
  @override
  State<PackingPage> createState() => _PackingPageState();
}

class _PackingPageState extends State<PackingPage> {
  static const storageKey = 'trip.v1';
  late Trip trip;
  String? previous;
  String? filter;
  bool pendingOnly = false;

  @override
  void initState() {
    super.initState();
    final raw = widget.prefs.getString(storageKey);
    trip = raw == null ? Trip.demo() : Trip.decode(raw);
  }

  void change(VoidCallback action, {bool undo = false}) {
    setState(() {
      final before = trip.encode();
      action();
      previous = undo ? null : before;
      if (!trip.hikers.any((h) => h.name == filter)) filter = null;
    });
    save();
  }

  Future<void> save() async {
    try {
      if (await widget.prefs.setString(storageKey, trip.encode())) return;
    } catch (_) {
      // La liste reste disponible en mémoire si le stockage local est saturé.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enregistrement local impossible.')),
      );
    }
  }

  String kg(int grams) =>
      '${(grams / 1000).toStringAsFixed(2).replaceAll('.', ',')} kg';

  Future<void> edit({required bool person, int? index}) async {
    final h = person && index != null ? trip.hikers[index] : null;
    final g = !person && index != null ? trip.gear[index] : null;
    var name = h?.name ?? g?.name ?? '';
    var weight = (h?.limit ?? g?.grams)?.toString() ?? '';
    var owner = g?.owner;
    final form = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(person ? 'Sac à dos' : 'Équipement'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    maxLength: 32,
                    decoration: InputDecoration(
                      labelText: person ? 'Prénom' : 'Objet',
                    ),
                    onChanged: (v) => name = v.trim(),
                    validator: (_) {
                      if (name.isEmpty) return 'Indiquez un nom';
                      if (person &&
                          trip.hikers.any((p) => p.name == name && p != h)) {
                        return 'Ce prénom existe déjà';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    initialValue: weight,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: person
                          ? 'Capacité disponible (g)'
                          : 'Poids (g)',
                    ),
                    onChanged: (v) => weight = v,
                    validator: (_) {
                      final number = int.tryParse(weight);
                      return number == null || number <= 0 || number > 100000
                          ? 'Entrez entre 1 et 100 000 g'
                          : null;
                    },
                  ),
                  if (!person) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: owner ?? '',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Attribution',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Automatique'),
                        ),
                        for (final p in trip.hikers)
                          DropdownMenuItem(value: p.name, child: Text(p.name)),
                      ],
                      onChanged: (value) => owner = value == '' ? null : value,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          if (index != null && (!person || trip.hikers.length > 1))
            TextButton(
              onPressed: () => Navigator.pop(context, 'delete'),
              child: const Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, 'save');
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    change(() {
      if (result == 'delete') {
        if (person) {
          trip.replaceHiker(index!, null);
        } else {
          trip.gear.removeAt(index!);
        }
      } else if (person) {
        final next = (name: name, limit: int.parse(weight));
        if (index == null) {
          trip.hikers.add(next);
        } else {
          trip.replaceHiker(index, next);
        }
      } else {
        final next = (
          name: name,
          grams: int.parse(weight),
          owner: owner,
          packed: g?.packed ?? false,
        );
        if (index == null) {
          trip.gear.add(next);
          filter = null;
        } else {
          trip.gear[index] = next;
        }
      }
    });
  }

  Widget banner(int total, int count) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: ColoredBox(
      color: ink,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: Ridge())),
          Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MATÉRIEL PARTAGÉ',
                  style: TextStyle(
                    color: lime,
                    letterSpacing: 2,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  kg(total),
                  style: const TextStyle(
                    fontSize: 42,
                    letterSpacing: -1.7,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$count / ${trip.gear.length} objets dans les sacs',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget card(Pack pack, int i) {
    final h = pack.hiker;
    final selected = filter == h.name;
    final color = pack.excess > 0 ? Colors.deepOrange : moss;
    return Material(
      color: selected ? const Color(0xffe1f2cb) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => filter = selected ? null : h.name),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 14, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.backpack_outlined, color: moss),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      h.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Modifier le sac de ${h.name}',
                    icon: const Icon(Icons.tune, size: 20),
                    onPressed: () => edit(person: true, index: i),
                  ),
                ],
              ),
              Text(
                '${kg(pack.load)} / ${kg(h.limit)}',
                style: TextStyle(color: color),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (pack.load / h.limit).clamp(0, 1),
                minHeight: 8,
                color: color,
                backgroundColor: sand,
                borderRadius: BorderRadius.circular(6),
              ),
              if (pack.excess > 0)
                Text(
                  'Dépassement de ${pack.excess} g',
                  style: TextStyle(color: color),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget item(Gear g, int i, String assigned) => ListTile(
    onTap: () => edit(person: false, index: i),
    leading: Checkbox(
      key: ValueKey('gear-$i'),
      value: g.packed,
      onChanged: (_) => change(() {
        trip.gear[i] = (
          name: g.name,
          grams: g.grams,
          owner: g.owner,
          packed: !g.packed,
        );
      }),
    ),
    title: Text(
      g.name,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: g.packed ? Colors.grey.shade600 : ink,
        decoration: g.packed ? TextDecoration.lineThrough : null,
      ),
    ),
    subtitle: Row(
      children: [
        if (g.owner != null) const Icon(Icons.lock_outline, size: 14),
        Flexible(child: Text(assigned, overflow: TextOverflow.ellipsis)),
      ],
    ),
    trailing: Text(
      '${g.grams} g',
      style: const TextStyle(color: moss, fontWeight: FontWeight.w600),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final packs = trip.distribute();
    final assigned = {
      for (final p in packs)
        for (final i in p.items) i: p.hiker.name,
    };
    final visible = [
      for (var i = 0; i < trip.gear.length; i++)
        if ((filter == null || assigned[i] == filter) &&
            (!pendingOnly || !trip.gear[i].packed))
          i,
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 42),
              children: [
                Row(
                  children: [
                    const Icon(Icons.landscape_rounded, size: 36, color: moss),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          ' TrekSplit',
                          style: TextStyle(
                            fontSize: 24,
                            letterSpacing: -1,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Annuler la dernière action',
                      onPressed: previous == null
                          ? null
                          : () => change(
                              () => trip = Trip.decode(previous!),
                              undo: true,
                            ),
                      icon: const Icon(Icons.undo),
                    ),
                    FilledButton.icon(
                      onPressed: () => edit(person: false),
                      icon: const Icon(Icons.add),
                      label: const Text('Objet'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                banner(
                  packs.fold<int>(0, (sum, p) => sum + p.load),
                  trip.gear.where((g) => g.packed).length,
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Répartition',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => edit(person: true),
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter un sac'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LayoutBuilder(
                  builder: (_, constraints) {
                    final n = (constraints.maxWidth / 250).floor().clamp(1, 3);
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (var i = 0; i < packs.length; i++)
                          SizedBox(
                            width: (constraints.maxWidth - (n - 1) * 12) / n,
                            child: card(packs[i], i),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      filter ?? 'Tous les objets',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    FilterChip(
                      selected: pendingOnly,
                      onSelected: (v) => setState(() => pendingOnly = v),
                      label: const Text('À préparer'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(28),
                          child: Text('Aucun objet à afficher'),
                        ),
                      for (final i in visible) ...[
                        if (i != visible.first)
                          const Divider(height: 1, color: sand),
                        item(trip.gear[i], i, assigned[i]!),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Ridge extends CustomPainter {
  const Ridge();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(Offset(w * .84, h * .32), h * .17, Paint()..color = lime);
    void ridge(Color color, List<(double, double)> points) {
      final path = Path()..moveTo(w, h);
      for (final (x, y) in points) {
        path.lineTo(w * x, h * y);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
    }

    ridge(const Color(0xff457e62), [
      (.35, 1),
      (.61, .25),
      (.77, .72),
      (.91, .37),
      (1, .65),
    ]);
    ridge(const Color(0xff72a47b), [
      (.52, 1),
      (.75, .48),
      (.93, .85),
      (1, .71),
    ]);
    ridge(const Color(0xff305b4a), [(.63, 1), (.87, .69), (1, .46)]);
  }

  @override
  bool shouldRepaint(Ridge oldDelegate) => false;
}

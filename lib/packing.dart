import 'dart:convert';

typedef Hiker = ({String name, int limit});
typedef Gear = ({String name, int grams, String? owner, bool packed});

class Trip {
  final List<Hiker> hikers;
  final List<Gear> gear;

  Trip(this.hikers, this.gear);

  factory Trip.demo() => Trip(
    [
      (name: 'Salma', limit: 6000),
      (name: 'Yanis', limit: 7500),
      (name: 'Inès', limit: 5500),
    ],
    [
      (name: 'Tente 3 places', grams: 3400, owner: null, packed: true),
      (name: 'Réserve d’eau', grams: 3000, owner: null, packed: false),
      (name: 'Repas du soir', grams: 1850, owner: null, packed: true),
      (name: 'Réchaud + gaz', grams: 870, owner: null, packed: true),
      (name: 'Kit de secours', grams: 460, owner: 'Inès', packed: true),
      (name: 'Matelas', grams: 1450, owner: null, packed: false),
      (name: 'Petit déjeuner', grams: 930, owner: null, packed: false),
      (name: 'Filtre à eau', grams: 340, owner: null, packed: false),
      (name: 'Batterie externe', grams: 390, owner: 'Yanis', packed: true),
    ],
  );

  String encode() => jsonEncode({
    'hikers': [
      for (final h in hikers) [h.name, h.limit],
    ],
    'gear': [
      for (final g in gear) [g.name, g.grams, g.owner, g.packed],
    ],
  });

  factory Trip.decode(String raw) {
    final data = jsonDecode(raw);
    return Trip(
      [
        for (final h in data['hikers'])
          (name: h[0] as String, limit: h[1] as int),
      ],
      [
        for (final g in data['gear'])
          (
            name: g[0] as String,
            grams: g[1] as int,
            owner: g[2] as String?,
            packed: g[3] as bool,
          ),
      ],
    );
  }

  void replaceHiker(int index, Hiker? next) {
    final previous = hikers[index].name;
    if (next == null) {
      hikers.removeAt(index);
    } else {
      hikers[index] = next;
    }
    for (var i = 0; i < gear.length; i++) {
      final item = gear[i];
      if (item.owner == previous) {
        gear[i] = (
          name: item.name,
          grams: item.grams,
          owner: next?.name,
          packed: item.packed,
        );
      }
    }
  }

  // Les objets imposés passent en premier. Puis on minimise le taux de charge
  // après ajout de chaque objet, du plus lourd au plus léger.
  List<Pack> distribute() {
    final packs = hikers.map(Pack.new).toList();
    final free = <int>[];
    for (var i = 0; i < gear.length; i++) {
      final owner = gear[i].owner;
      if (owner == null) {
        free.add(i);
      } else {
        packs.firstWhere((p) => p.hiker.name == owner).add(i, gear[i]);
      }
    }
    free.sort((a, b) {
      final weight = gear[b].grams.compareTo(gear[a].grams);
      return weight == 0 ? a.compareTo(b) : weight;
    });
    for (final index in free) {
      final item = gear[index];
      final best = packs.reduce(
        (a, b) =>
            (a.load + item.grams) * b.hiker.limit <=
                (b.load + item.grams) * a.hiker.limit
            ? a
            : b,
      );
      best.add(index, item);
    }
    return packs;
  }
}

class Pack {
  final Hiker hiker;
  final List<int> items = [];
  int load = 0;
  Pack(this.hiker);

  void add(int index, Gear item) {
    items.add(index);
    load += item.grams;
  }

  int get excess => load > hiker.limit ? load - hiker.limit : 0;
}

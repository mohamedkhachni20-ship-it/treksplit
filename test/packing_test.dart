import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treksplit/main.dart';
import 'package:treksplit/packing.dart';

void main() {
  test('Chaque objet est affecté une seule fois et les attributions sont respectées', () {
    final trip = Trip.demo();
    final packs = trip.distribute();
    expect(
      packs.expand((p) => p.items),
      unorderedEquals(List.generate(trip.gear.length, (i) => i)),
    );
    for (final pack in packs) {
      for (final index in pack.items) {
        final owner = trip.gear[index].owner;
        if (owner != null) expect(owner, pack.hiker.name);
      }
    }
    expect(packs.fold<int>(0, (sum, p) => sum + p.load), 12690);
  });

  test('La charge relative prime sur le poids absolu', () {
    final trip = Trip(
      [(name: 'A', limit: 100), (name: 'B', limit: 500)],
      [
        (name: 'Tasse', grams: 100, owner: null, packed: false),
        (name: 'Bol', grams: 200, owner: 'B', packed: true),
      ],
    );
    expect(trip.distribute().last.load, 300);
  });

  test('Un dépassement reste visible', () {
    final trip = Trip(
      [(name: 'A', limit: 100)],
      [(name: 'Lampe', grams: 150, owner: null, packed: false)],
    );
    expect(trip.distribute().single.excess, 50);
  });

  test('Renommer puis supprimer un sac préserve ses objets', () {
    final trip = Trip.demo();
    trip.replaceHiker(2, (name: 'Nora', limit: 3000));
    expect(trip.gear[4].owner, 'Nora');
    trip.replaceHiker(2, null);
    expect(trip.gear[4].owner, isNull);
    expect(trip.gear.length, 9);
    expect(Trip.decode(trip.encode()).encode(), trip.encode());
  });

  testWidgets('Cocher, relancer et filtrer sur écran mobile', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(TrekSplit(prefs));
    expect(find.text('5 / 9 objets dans les sacs'), findsOneWidget);
    final firstBox = find.byKey(const ValueKey('gear-0'));
    await tester.scrollUntilVisible(firstBox, 220);
    await tester.pumpAndSettle();
    await tester.tap(firstBox);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(TrekSplit(prefs));
    expect(find.text('4 / 9 objets dans les sacs'), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(FilterChip), 220);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilterChip));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNWidgets(5));
  });
}

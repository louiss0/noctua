import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test(
    'single form applies default body padding and automatic spacing',
    () async {
      await testNocterm(
        'single form default layout',
        size: const Size(80, 24),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: const [
                TestTextField(label: 'first'),
                TestTextField(label: 'second'),
              ],
            ),
          );

          final first = tester.terminalState.findText('first').first;
          final second = tester.terminalState.findText('second').first;
          expect(first.x, 4);
          expect(first.y, 3);
          expect(second.x, 4);
          expect(second.y - first.y, 4);
        },
      );
    },
  );

  test('minimal single form body remains bounded for flex children', () async {
    await testNocterm('single bounded minimal body', size: const Size(80, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'first'),
            Spacer(),
            TestTextField(label: 'second'),
          ],
        ),
      );

      final first = tester.terminalState.findText('first').first;
      final second = tester.terminalState.findText('second').first;
      expect(second.y - first.y, greaterThan(10));
    });
  });

  test('null spacing disables automatic gaps in a single form', () async {
    await testNocterm('single form compact layout', size: const Size(80, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          layout: const FormLayout(spacing: null),
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
          ],
        ),
      );

      final first = tester.terminalState.findText('first').first;
      final second = tester.terminalState.findText('second').first;
      expect(second.y - first.y, 3);
    });
  });

  test(
    'single form horizontal body and action alignment are configurable',
    () async {
      await testNocterm(
        'single form aligned layout',
        size: const Size(80, 24),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              layout: const FormLayout(
                horizontalAlignment: CrossAxisAlignment.end,
                actionAlignment: MainAxisAlignment.end,
              ),
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          );

          final name = tester.terminalState.findText('name').first;
          final submit = tester.terminalState.findText('[ Submit ]').first;
          expect(name.x, greaterThan(60));
          expect(submit.x, greaterThan(60));
        },
      );
    },
  );

  test(
    'paginated form-level spacing applies and field set overrides win',
    () async {
      Future<int> gapFor(FieldSet secondSet) async {
        var gap = -1;
        await testNocterm(
          'paginated layout spacing',
          size: const Size(80, 24),
          (tester) async {
            await tester.pumpComponent(
              PaginatedForm(
                layout: const FormLayout(spacing: null),
                onSuccess: (_) => null,
                fieldSets: [
                  secondSet,
                  const FieldSet(
                    name: 'Other',
                    children: [TestTextField(label: 'other')],
                  ),
                ],
              ),
            );
            final first = tester.terminalState.findText('first').first;
            final second = tester.terminalState.findText('second').first;
            gap = second.y - first.y;
          },
        );
        return gap;
      }

      final inherited = await gapFor(
        const FieldSet(
          name: 'Main',
          children: [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
          ],
        ),
      );
      expect(inherited, 3);

      final overridden = await gapFor(
        const FieldSet(
          name: 'Main',
          layout: FormLayout(spacing: 2),
          children: [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
          ],
        ),
      );
      expect(overridden, 5);
    },
  );

  test('paginated vertical alignment uses bounded body height', () async {
    Future<int> firstY(MainAxisAlignment alignment) async {
      var y = -1;
      await testNocterm('paginated vertical layout', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          PaginatedForm(
            layout: FormLayout(verticalAlignment: alignment),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Main',
                children: [TestTextField(label: 'first')],
              ),
            ],
          ),
        );
        y = tester.terminalState.findText('first').first.y;
      });
      return y;
    }

    final start = await firstY(MainAxisAlignment.start);
    final end = await firstY(MainAxisAlignment.end);
    expect(end, greaterThan(start));
  });

  test('explicit paginated action alignment preserves structural progress metadata', () async {
    await testNocterm(
      'paginated aligned actions keep progress',
      size: const Size(80, 24),
      (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            width: PaginatedFormWidth.full,
            structureTheme: PaginatedFormStructureTheme.stepperHeader,
            layout: const FormLayout(actionAlignment: MainAxisAlignment.end),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'One',
                children: [TestTextField(label: 'first')],
              ),
              FieldSet(
                name: 'Two',
                children: [TestTextField(label: 'second')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('█░ 1/2'), isTrue);
        final next = tester.terminalState.findText('[ Next > ]').first;
        expect(next.x, greaterThan(60));
      },
    );
  });

  test(
    'rotating field set layout overrides body spacing and submit alignment',
    () async {
      await testNocterm('rotating field set layout', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Main',
                layout: FormLayout(
                  spacing: null,
                  actionAlignment: MainAxisAlignment.end,
                ),
                children: [
                  TestTextField(label: 'first'),
                  TestTextField(label: 'second'),
                ],
              ),
            ],
          ),
        );

        final first = tester.terminalState.findText('first').first;
        final second = tester.terminalState.findText('second').first;
        final submit = tester.terminalState.findText('[ Submit ]').first;
        expect(second.y - first.y, 3);
        expect(submit.x, greaterThan(55));
      });
    },
  );

  test(
    'rotating form-level action alignment positions the submit action',
    () async {
      await testNocterm(
        'rotating shell action alignment',
        size: const Size(80, 24),
        (tester) async {
          await tester.pumpComponent(
            RotatingForm(
              layout: const FormLayout(
                actionAlignment: MainAxisAlignment.start,
              ),
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'One',
                  children: [TestTextField(label: 'first')],
                ),
                FieldSet(
                  name: 'Two',
                  children: [TestTextField(label: 'second')],
                ),
              ],
            ),
          );

          final submit = tester.terminalState.findText('[ Submit ]').first;
          expect(submit.x, lessThan(8));
        },
      );
    },
  );

  test('form layout copyWith replaces and resets nullable properties', () {
    const base = FormLayout(spacing: 4, actionAlignment: MainAxisAlignment.end);

    final compact = base.copyWith(
      spacing: null,
      horizontalAlignment: CrossAxisAlignment.center,
    );
    expect(compact.spacing, isNull);
    expect(compact.horizontalAlignment, CrossAxisAlignment.center);
    expect(compact.actionAlignment, MainAxisAlignment.end);

    final structuralActions = compact.copyWith(actionAlignment: null);
    expect(structuralActions.actionAlignment, isNull);
    expect(structuralActions.spacing, isNull);
  });

  test('form layout validates negative spacing', () {
    expect(() => FormLayout(spacing: -1), throwsA(isA<AssertionError>()));
  });
}

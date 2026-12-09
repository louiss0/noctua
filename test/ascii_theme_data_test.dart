import 'package:nocterm/nocterm.dart'
    show BuildContext, Column, Component, StatelessComponent, Text, testNocterm;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

AsciiFrameGlyphs testFrame({
  String topLeft = '+',
  String topRight = '+',
  String bottomLeft = '+',
  String bottomRight = '+',
  String horizontal = '-',
  String vertical = '|',
}) {
  return AsciiFrameGlyphs(
    topLeft: topLeft,
    topRight: topRight,
    bottomLeft: bottomLeft,
    bottomRight: bottomRight,
    horizontal: horizontal,
    vertical: vertical,
  );
}

AsciiSkin testSkin({
  AsciiFrameGlyphs? controlFrame,
  AsciiFrameGlyphs? focusedControlFrame,
  AsciiFrameGlyphs? shellFrame,
  AsciiFrameGlyphs? focusedShellFrame,
  String horizontalDivider = '-',
  String verticalDivider = '|',
  String focusMarker = '>',
  String radioSelected = '(*)',
  String radioUnselected = '( )',
  String checkboxChecked = '[x]',
  String checkboxUnchecked = '[ ]',
  String selectOpen = '^',
  String selectClosed = 'v',
  String rangeStart = '[',
  String rangeEnd = ']',
  String rangeFill = '=',
  String rangeEmpty = '-',
  String rangeKnob = 'o',
  String? rangeScaleTick = '|',
  String stepperDecrement = '[-]',
  String stepperIncrement = '[+]',
  String progressFilled = '#',
  String progressEmpty = '-',
  String stepDone = '[x]',
  String stepCurrent = '[>]',
  String stepUpcoming = '[ ]',
  String passwordMask = '*',
  String ellipsis = '...',
  String treeBranch = '+-',
  String treeLastBranch = '+-',
  String treeVertical = '|',
  String selectedSwatchMarker = '*',
  String validationMarker = '-',
  String actionPrefix = '[',
  String actionSuffix = ']',
  AsciiControlBorderArrangement controlBorderArrangement =
      AsciiControlBorderArrangement.fullBox,
}) {
  return AsciiSkin(
    controlFrame: controlFrame ?? testFrame(),
    focusedControlFrame: focusedControlFrame ?? testFrame(horizontal: '='),
    shellFrame: shellFrame ?? testFrame(),
    focusedShellFrame: focusedShellFrame ?? testFrame(horizontal: '='),
    horizontalDivider: horizontalDivider,
    verticalDivider: verticalDivider,
    focusMarker: focusMarker,
    radioSelected: radioSelected,
    radioUnselected: radioUnselected,
    checkboxChecked: checkboxChecked,
    checkboxUnchecked: checkboxUnchecked,
    selectOpen: selectOpen,
    selectClosed: selectClosed,
    rangeStart: rangeStart,
    rangeEnd: rangeEnd,
    rangeFill: rangeFill,
    rangeEmpty: rangeEmpty,
    rangeKnob: rangeKnob,
    rangeScaleTick: rangeScaleTick,
    stepperDecrement: stepperDecrement,
    stepperIncrement: stepperIncrement,
    progressFilled: progressFilled,
    progressEmpty: progressEmpty,
    stepDone: stepDone,
    stepCurrent: stepCurrent,
    stepUpcoming: stepUpcoming,
    passwordMask: passwordMask,
    ellipsis: ellipsis,
    treeBranch: treeBranch,
    treeLastBranch: treeLastBranch,
    treeVertical: treeVertical,
    selectedSwatchMarker: selectedSwatchMarker,
    validationMarker: validationMarker,
    actionPrefix: actionPrefix,
    actionSuffix: actionSuffix,
    controlBorderArrangement: controlBorderArrangement,
  );
}

Iterable<String> skinGlyphTokens(AsciiSkin skin) sync* {
  for (final frame in [
    skin.controlFrame,
    skin.focusedControlFrame,
    skin.shellFrame,
    skin.focusedShellFrame,
  ]) {
    yield frame.topLeft;
    yield frame.topRight;
    yield frame.bottomLeft;
    yield frame.bottomRight;
    yield frame.horizontal;
    yield frame.vertical;
  }
  yield skin.horizontalDivider;
  yield skin.verticalDivider;
  yield skin.focusMarker;
  yield skin.radioSelected;
  yield skin.radioUnselected;
  yield skin.checkboxChecked;
  yield skin.checkboxUnchecked;
  yield skin.selectOpen;
  yield skin.selectClosed;
  yield skin.rangeStart;
  yield skin.rangeEnd;
  yield skin.rangeFill;
  yield skin.rangeEmpty;
  yield skin.rangeKnob;
  final rangeScaleTick = skin.rangeScaleTick;
  if (rangeScaleTick != null) {
    yield rangeScaleTick;
  }
  yield skin.stepperDecrement;
  yield skin.stepperIncrement;
  yield skin.progressFilled;
  yield skin.progressEmpty;
  yield skin.stepDone;
  yield skin.stepCurrent;
  yield skin.stepUpcoming;
  yield skin.passwordMask;
  yield skin.ellipsis;
  yield skin.treeBranch;
  yield skin.treeLastBranch;
  yield skin.treeVertical;
  yield skin.selectedSwatchMarker;
  yield skin.validationMarker;
  yield skin.actionPrefix;
  yield skin.actionSuffix;
}

void expectStrictPrintableAscii(String token) {
  expect(token, isNotEmpty);
  for (final rune in token.runes) {
    expect(
      rune,
      inInclusiveRange(0x20, 0x7e),
      reason: 'token "$token" contains a non-printable-ASCII rune',
    );
  }
}

class _AsciiProfileProbe extends StatelessComponent {
  const _AsciiProfileProbe(this.name);

  final String name;

  @override
  Component build(BuildContext context) {
    final profile = AsciiThemeScope.maybeOf(context);
    final profileName = profile == null
        ? 'none'
        : profile.skin == AsciiSkins.twinRail
        ? 'twin-rail'
        : 'classic-plus';
    return Text('$name=$profileName');
  }
}

class _RequiredAsciiProfileProbe extends StatelessComponent {
  const _RequiredAsciiProfileProbe(this.name);

  final String name;

  @override
  Component build(BuildContext context) {
    final profile = AsciiThemeScope.of(context);
    final profileName = profile.skin == AsciiSkins.twinRail
        ? 'twin-rail'
        : 'classic-plus';
    return Text('$name=$profileName');
  }
}

void main() {
  group('AsciiFrameGlyphs construction', () {
    test('accepts printable ASCII single-cell tokens', () {
      final frame = testFrame(
        topLeft: '/',
        topRight: '\\',
        bottomLeft: '\\',
        bottomRight: '/',
        horizontal: '=',
        vertical: ':',
      );

      expect(frame.topLeft, '/');
      expect(frame.topRight, '\\');
      expect(frame.horizontal, '=');
      expect(frame.vertical, ':');
    });

    test('rejects Unicode glyph tokens at construction time', () {
      expect(
        () => testFrame(topLeft: '┌'),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            allOf(contains('topLeft'), contains('printable ASCII')),
          ),
        ),
      );
    });

    test('rejects control characters in glyph tokens', () {
      expect(
        () => testFrame(horizontal: '\n'),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            allOf(contains('horizontal'), contains('printable ASCII')),
          ),
        ),
      );
    });

    test('rejects empty and multi-cell frame tokens', () {
      expect(() => testFrame(vertical: ''), throwsArgumentError);
      expect(() => testFrame(horizontal: '--'), throwsArgumentError);
    });

    test('has value-like equality', () {
      expect(testFrame(), equals(testFrame()));
      expect(testFrame().hashCode, testFrame().hashCode);
      expect(testFrame(), isNot(equals(testFrame(horizontal: '='))));
    });
  });

  group('AsciiSkin construction', () {
    test('accepts valid printable ASCII role data', () {
      final skin = testSkin(
        controlBorderArrangement: AsciiControlBorderArrangement.underlineOnly,
      );

      expect(skin.radioSelected, '(*)');
      expect(skin.checkboxChecked, '[x]');
      expect(skin.actionPrefix, '[');
      expect(
        skin.controlBorderArrangement,
        AsciiControlBorderArrangement.underlineOnly,
      );
    });

    test('rejects Unicode in any glyph token', () {
      expect(
        () => testSkin(radioSelected: '(•)'),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            allOf(contains('radioSelected'), contains('printable ASCII')),
          ),
        ),
      );
      expect(
        () => testSkin(validationMarker: '•'),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            contains('validationMarker'),
          ),
        ),
      );
    });

    test('rejects control characters and empty glyph tokens', () {
      expect(() => testSkin(ellipsis: '...\t'), throwsArgumentError);
      expect(() => testSkin(checkboxUnchecked: ''), throwsArgumentError);
    });

    test('applies single-cell rules to repeated glyphs and masks', () {
      expect(() => testSkin(horizontalDivider: '--'), throwsArgumentError);
      expect(() => testSkin(verticalDivider: '||'), throwsArgumentError);
      expect(() => testSkin(rangeFill: '=='), throwsArgumentError);
      expect(() => testSkin(rangeEmpty: '--'), throwsArgumentError);
      expect(() => testSkin(rangeKnob: 'oo'), throwsArgumentError);
      expect(() => testSkin(rangeScaleTick: '||'), throwsArgumentError);
      expect(() => testSkin(progressFilled: '##'), throwsArgumentError);
      expect(() => testSkin(progressEmpty: '--'), throwsArgumentError);
      expect(() => testSkin(passwordMask: '**'), throwsArgumentError);
      expect(() => testSkin(focusMarker: '>>'), throwsArgumentError);
      expect(() => testSkin(selectOpen: '^^'), throwsArgumentError);
      expect(() => testSkin(treeVertical: '||'), throwsArgumentError);
    });

    test('has value-like equality independent of object identity', () {
      final first = testSkin();
      final second = testSkin();

      expect(identical(first, second), isFalse);
      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(equals(testSkin(passwordMask: '#'))));
    });
  });

  group('ASCII treatment metadata', () {
    test('exposes the ten closed component treatment catalog values', () {
      expect(AsciiComponentTreatment.values, hasLength(10));
      expect(
        AsciiComponentTreatment.values,
        containsAll([
          AsciiComponentTreatment.gaugeCluster,
          AsciiComponentTreatment.radioDial,
          AsciiComponentTreatment.checkboxMatrix,
          AsciiComponentTreatment.segmentLedger,
          AsciiComponentTreatment.pathExplorer,
          AsciiComponentTreatment.swatchboard,
          AsciiComponentTreatment.vaultDoor,
          AsciiComponentTreatment.suggestionDock,
          AsciiComponentTreatment.cockpitChecklist,
          AsciiComponentTreatment.calendarStrip,
        ]),
      );
    });

    test('exposes the ten closed shell treatment catalog values', () {
      expect(AsciiShellTreatment.values, hasLength(10));
      expect(
        AsciiShellTreatment.values,
        containsAll([
          AsciiShellTreatment.stepRail,
          AsciiShellTreatment.breadcrumbWizard,
          AsciiShellTreatment.milestoneLine,
          AsciiShellTreatment.missionControl,
          AsciiShellTreatment.packetTracker,
          AsciiShellTreatment.pipelineRunner,
          AsciiShellTreatment.kanbanConsole,
          AsciiShellTreatment.reviewSpine,
          AsciiShellTreatment.triageConsole,
          AsciiShellTreatment.nightOwl,
        ]),
      );
    });

    test('component treatments declare surface-granular ownership', () {
      for (final treatment in AsciiComponentTreatment.values) {
        expect(treatment.ownedAnatomies, isNotEmpty);
      }

      expect(
        AsciiComponentTreatment.segmentLedger.ownedAnatomies,
        contains(AsciiComponentAnatomy.segmentedCivilValue),
      );
      expect(
        AsciiComponentTreatment.calendarStrip.ownedAnatomies,
        contains(AsciiComponentAnatomy.calendarContextStrip),
      );
      expect(
        AsciiComponentTreatment.radioDial.ownedAnatomies,
        contains(AsciiComponentAnatomy.yesNoControl),
      );
      expect(
        AsciiComponentTreatment.cockpitChecklist.ownedAnatomies,
        contains(AsciiComponentAnatomy.yesNoControl),
      );
      expect(
        () => AsciiComponentTreatment.gaugeCluster.ownedAnatomies.add(
          AsciiComponentAnatomy.suggestionListAttachment,
        ),
        throwsUnsupportedError,
      );
    });

    test('shell treatments declare the shell surfaces they own', () {
      for (final treatment in AsciiShellTreatment.values) {
        expect(treatment.ownedSurfaces, isNotEmpty);
      }
      expect(
        AsciiShellTreatment.stepRail.ownedSurfaces,
        contains(AsciiShellSurface.paginatedProgress),
      );
      expect(
        AsciiShellTreatment.triageConsole.ownedSurfaces,
        contains(AsciiShellSurface.validationSummary),
      );
      expect(
        () => AsciiShellTreatment.stepRail.ownedSurfaces.add(
          AsciiShellSurface.validationSummary,
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('AsciiThemeProfile construction', () {
    test('defaults to the Classic Plus ordinary skin', () {
      expect(AsciiThemeProfile().skin, AsciiSkins.classicPlus);
    });

    test('defensively copies component treatments into an immutable list', () {
      final input = [AsciiComponentTreatment.segmentLedger];
      final profile = AsciiThemeProfile(componentTreatments: input);

      input.add(AsciiComponentTreatment.vaultDoor);

      expect(profile.componentTreatments, [
        AsciiComponentTreatment.segmentLedger,
      ]);
      expect(
        () => profile.componentTreatments.add(
          AsciiComponentTreatment.swatchboard,
        ),
        throwsUnsupportedError,
      );
    });

    test('rejects duplicate component treatments clearly', () {
      expect(
        () => AsciiThemeProfile(
          componentTreatments: [
            AsciiComponentTreatment.vaultDoor,
            AsciiComponentTreatment.vaultDoor,
          ],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            allOf(contains('duplicate'), contains('vaultDoor')),
          ),
        ),
      );
    });

    test('rejects overlapping anatomy ownership with both treatment names', () {
      expect(
        () => AsciiThemeProfile(
          componentTreatments: [
            AsciiComponentTreatment.radioDial,
            AsciiComponentTreatment.cockpitChecklist,
          ],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            allOf(
              contains('radioDial'),
              contains('cockpitChecklist'),
              contains('yesNoControl'),
            ),
          ),
        ),
      );
    });

    test('allows disjoint surface ownership combinations', () {
      final profile = AsciiThemeProfile(
        componentTreatments: [
          AsciiComponentTreatment.segmentLedger,
          AsciiComponentTreatment.calendarStrip,
          AsciiComponentTreatment.vaultDoor,
        ],
        shellTreatment: AsciiShellTreatment.reviewSpine,
      );

      expect(profile.componentTreatments, hasLength(3));
      expect(profile.shellTreatment, AsciiShellTreatment.reviewSpine);
    });

    test(
      'allows Checkbox Matrix and Cockpit Checklist on disjoint surfaces',
      () {
        final matrixOwnership =
            AsciiComponentTreatment.checkboxMatrix.ownedAnatomies;
        final checklistOwnership =
            AsciiComponentTreatment.cockpitChecklist.ownedAnatomies;

        expect(matrixOwnership.intersection(checklistOwnership), isEmpty);
        expect(
          checklistOwnership,
          contains(AsciiComponentAnatomy.groupedBooleanStateRows),
        );

        final profile = AsciiThemeProfile(
          componentTreatments: [
            AsciiComponentTreatment.checkboxMatrix,
            AsciiComponentTreatment.cockpitChecklist,
          ],
        );

        expect(profile.componentTreatments, [
          AsciiComponentTreatment.checkboxMatrix,
          AsciiComponentTreatment.cockpitChecklist,
        ]);
      },
    );

    test('has value-like equality including treatment order', () {
      final first = AsciiThemeProfile(
        skin: testSkin(),
        componentTreatments: [
          AsciiComponentTreatment.segmentLedger,
          AsciiComponentTreatment.vaultDoor,
        ],
        shellTreatment: AsciiShellTreatment.stepRail,
      );
      final second = AsciiThemeProfile(
        skin: testSkin(),
        componentTreatments: [
          AsciiComponentTreatment.segmentLedger,
          AsciiComponentTreatment.vaultDoor,
        ],
        shellTreatment: AsciiShellTreatment.stepRail,
      );
      final differentOrder = AsciiThemeProfile(
        skin: testSkin(),
        componentTreatments: [
          AsciiComponentTreatment.vaultDoor,
          AsciiComponentTreatment.segmentLedger,
        ],
        shellTreatment: AsciiShellTreatment.stepRail,
      );

      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(equals(differentOrder)));
    });
  });

  group('ASCII catalog presets', () {
    test('exposes ten distinct foundational skins', () {
      final skins = [
        AsciiSkins.classicPlus,
        AsciiSkins.twinRail,
        AsciiSkins.softSlash,
        AsciiSkins.dotMatrix,
        AsciiSkins.hashWall,
        AsciiSkins.starConsole,
        AsciiSkins.bracketEngine,
        AsciiSkins.pipeLedger,
        AsciiSkins.caretGate,
        AsciiSkins.underscoreTypeform,
      ];

      expect(skins, hasLength(10));
      expect(skins.toSet(), hasLength(10));
    });

    test('every foundational skin preset is strict printable ASCII', () {
      for (final skin in [
        AsciiSkins.classicPlus,
        AsciiSkins.twinRail,
        AsciiSkins.softSlash,
        AsciiSkins.dotMatrix,
        AsciiSkins.hashWall,
        AsciiSkins.starConsole,
        AsciiSkins.bracketEngine,
        AsciiSkins.pipeLedger,
        AsciiSkins.caretGate,
        AsciiSkins.underscoreTypeform,
      ]) {
        for (final token in skinGlyphTokens(skin)) {
          expectStrictPrintableAscii(token);
        }
      }
    });

    test(
      'foundational skins encode distinguishing arrangements and actions',
      () {
        expect(
          AsciiSkins.classicPlus.controlBorderArrangement,
          AsciiControlBorderArrangement.fullBox,
        );
        expect(
          AsciiSkins.pipeLedger.controlBorderArrangement,
          AsciiControlBorderArrangement.pairedSideRails,
        );
        expect(
          AsciiSkins.underscoreTypeform.controlBorderArrangement,
          AsciiControlBorderArrangement.underlineOnly,
        );
        expect(AsciiSkins.bracketEngine.actionPrefix, '[[');
        expect(AsciiSkins.bracketEngine.actionSuffix, ']]');
        expect(AsciiSkins.caretGate.actionPrefix, '<');
        expect(AsciiSkins.caretGate.actionSuffix, '>');
        expect(AsciiSkins.twinRail.shellFrame.horizontal, '=');
        expect(AsciiSkins.hashWall.shellFrame.vertical, '#');
      },
    );

    test('component preset profiles are compositions over Classic Plus', () {
      final cases = <(AsciiThemeProfile, AsciiComponentTreatment)>[
        (AsciiThemePresets.gaugeCluster, AsciiComponentTreatment.gaugeCluster),
        (AsciiThemePresets.radioDial, AsciiComponentTreatment.radioDial),
        (
          AsciiThemePresets.checkboxMatrix,
          AsciiComponentTreatment.checkboxMatrix,
        ),
        (
          AsciiThemePresets.segmentLedger,
          AsciiComponentTreatment.segmentLedger,
        ),
        (AsciiThemePresets.pathExplorer, AsciiComponentTreatment.pathExplorer),
        (AsciiThemePresets.swatchboard, AsciiComponentTreatment.swatchboard),
        (AsciiThemePresets.vaultDoor, AsciiComponentTreatment.vaultDoor),
        (
          AsciiThemePresets.suggestionDock,
          AsciiComponentTreatment.suggestionDock,
        ),
        (
          AsciiThemePresets.cockpitChecklist,
          AsciiComponentTreatment.cockpitChecklist,
        ),
        (
          AsciiThemePresets.calendarStrip,
          AsciiComponentTreatment.calendarStrip,
        ),
      ];

      expect(cases, hasLength(10));
      for (final (profile, treatment) in cases) {
        expect(profile.skin, AsciiSkins.classicPlus);
        expect(profile.componentTreatments, [treatment]);
        expect(profile.shellTreatment, isNull);
      }
    });

    test('shell preset profiles are compositions over Classic Plus', () {
      final cases = <(AsciiThemeProfile, AsciiShellTreatment)>[
        (AsciiThemePresets.stepRail, AsciiShellTreatment.stepRail),
        (
          AsciiThemePresets.breadcrumbWizard,
          AsciiShellTreatment.breadcrumbWizard,
        ),
        (AsciiThemePresets.milestoneLine, AsciiShellTreatment.milestoneLine),
        (AsciiThemePresets.missionControl, AsciiShellTreatment.missionControl),
        (AsciiThemePresets.packetTracker, AsciiShellTreatment.packetTracker),
        (AsciiThemePresets.pipelineRunner, AsciiShellTreatment.pipelineRunner),
        (AsciiThemePresets.kanbanConsole, AsciiShellTreatment.kanbanConsole),
        (AsciiThemePresets.reviewSpine, AsciiShellTreatment.reviewSpine),
        (AsciiThemePresets.triageConsole, AsciiShellTreatment.triageConsole),
        (AsciiThemePresets.nightOwl, AsciiShellTreatment.nightOwl),
      ];

      expect(cases, hasLength(10));
      for (final (profile, treatment) in cases) {
        expect(profile.skin, AsciiSkins.classicPlus);
        expect(profile.componentTreatments, isEmpty);
        expect(profile.shellTreatment, treatment);
      }
    });

    test('foundational profile presets use their matching skins', () {
      final cases = <(AsciiThemeProfile, AsciiSkin)>[
        (AsciiThemePresets.classicPlus, AsciiSkins.classicPlus),
        (AsciiThemePresets.twinRail, AsciiSkins.twinRail),
        (AsciiThemePresets.softSlash, AsciiSkins.softSlash),
        (AsciiThemePresets.dotMatrix, AsciiSkins.dotMatrix),
        (AsciiThemePresets.hashWall, AsciiSkins.hashWall),
        (AsciiThemePresets.starConsole, AsciiSkins.starConsole),
        (AsciiThemePresets.bracketEngine, AsciiSkins.bracketEngine),
        (AsciiThemePresets.pipeLedger, AsciiSkins.pipeLedger),
        (AsciiThemePresets.caretGate, AsciiSkins.caretGate),
        (AsciiThemePresets.underscoreTypeform, AsciiSkins.underscoreTypeform),
      ];

      expect(cases, hasLength(10));
      for (final (profile, skin) in cases) {
        expect(profile.skin, same(skin));
        expect(profile.componentTreatments, isEmpty);
        expect(profile.shellTreatment, isNull);
      }
    });
  });

  group('AsciiThemeScope inheritance', () {
    test('absence means compatibility mode', () async {
      await testNocterm('ascii scope absence', (tester) async {
        await tester.pumpComponent(const _AsciiProfileProbe('root'));

        expect(tester.terminalState.containsText('root=none'), isTrue);
      });
    });

    test('nearest scope wins inside a nested subtree', () async {
      await testNocterm('nested ascii scopes', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(skin: AsciiSkins.classicPlus),
            child: Column(
              children: [
                const _AsciiProfileProbe('outer'),
                AsciiThemeScope(
                  profile: AsciiThemeProfile(skin: AsciiSkins.twinRail),
                  child: const _AsciiProfileProbe('inner'),
                ),
                const _AsciiProfileProbe('after'),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('outer=classic-plus'), isTrue);
        expect(tester.terminalState.containsText('inner=twin-rail'), isTrue);
        expect(tester.terminalState.containsText('after=classic-plus'), isTrue);
      });
    });

    test('of returns the nearest profile when a scope is required', () async {
      await testNocterm('required ascii scope', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(skin: AsciiSkins.classicPlus),
            child: AsciiThemeScope(
              profile: AsciiThemeProfile(skin: AsciiSkins.twinRail),
              child: const _RequiredAsciiProfileProbe('required'),
            ),
          ),
        );

        expect(tester.terminalState.containsText('required=twin-rail'), isTrue);
      });
    });
  });
}

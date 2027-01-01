import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skypilot_ai_mobile/core/theme/skypilot_theme.dart';
import 'package:skypilot_ai_mobile/widgets/hud_orb.dart';
import 'package:skypilot_ai_mobile/widgets/status_pill.dart';

void main() {
  testWidgets('HudOrb renders active state label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SkyPilotTheme.dark(),
        home: const Scaffold(body: Center(child: HudOrb(state: 'THINKING'))),
      ),
    );
    expect(find.text('THINKING'), findsOneWidget);
  });

  testWidgets('StatusPill renders label and icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SkyPilotTheme.dark(),
        home: const Scaffold(
          body: StatusPill(label: 'CONNECTED', icon: Icons.link_rounded),
        ),
      ),
    );
    expect(find.text('CONNECTED'), findsOneWidget);
    expect(find.byIcon(Icons.link_rounded), findsOneWidget);
  });
}

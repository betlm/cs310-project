import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/widgets/empty_state.dart';

/// Puts the widget inside a real app and screen, like in the app.
Widget wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('shows the icon, the title and the message', (tester) async {
    await tester.pumpWidget(
      wrap(
        const EmptyState(
          icon: Icons.pets,
          title: 'No pets yet',
          message: 'Add your first pet to get started.',
        ),
      ),
    );

    expect(find.byIcon(Icons.pets), findsOneWidget);
    expect(find.text('No pets yet'), findsOneWidget);
    expect(find.text('Add your first pet to get started.'), findsOneWidget);
  });

  testWidgets('shows no button when no button text is given', (tester) async {
    await tester.pumpWidget(
      wrap(
        const EmptyState(
          icon: Icons.pets,
          title: 'No pets yet',
          message: 'Add your first pet to get started.',
        ),
      ),
    );

    // The button always has a "+" icon, so no "+" means no button.
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('shows no button when there is text but no action',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const EmptyState(
          icon: Icons.pets,
          title: 'No pets yet',
          message: 'Add your first pet to get started.',
          buttonText: 'Add pet',
        ),
      ),
    );

    expect(find.text('Add pet'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('tapping the button runs its action', (tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      wrap(
        EmptyState(
          icon: Icons.pets,
          title: 'No pets yet',
          message: 'Add your first pet to get started.',
          buttonText: 'Add pet',
          onButtonPressed: () => tapped++,
        ),
      ),
    );

    expect(find.text('Add pet'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);

    await tester.tap(find.text('Add pet'));
    await tester.pump();

    expect(tapped, 1);
  });
}
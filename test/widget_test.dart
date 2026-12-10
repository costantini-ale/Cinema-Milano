import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/main.dart';
import 'package:app/screens/movie_list_screen.dart';

void main() {
  testWidgets('app boots into the movie list screen', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.byType(MovieListScreen), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

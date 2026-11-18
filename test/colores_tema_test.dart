import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/utils/colores_tema.dart';

void main() {
  testWidgets('en claro se conserva la paleta crema original', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: ColoresTema.verde,
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(ColoresTema.fondoPanel(context), ColoresTema.crema);
    expect(ColoresTema.bordePanel(context), ColoresTema.bordeCrema);
    expect(ColoresTema.textoSecundario(context), ColoresTema.marron);
    expect(ColoresTema.acento(context), ColoresTema.verde);
  });

  testWidgets('en oscuro los paneles y textos usan colores del tema', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: ColoresTema.verde,
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(ColoresTema.fondoPanel(context), isNot(ColoresTema.crema));
    expect(ColoresTema.bordePanel(context), isNot(ColoresTema.bordeCrema));
    expect(ColoresTema.textoSecundario(context), isNot(ColoresTema.marron));
    expect(ColoresTema.acento(context), ColoresTema.verdeClaro);
  });
}

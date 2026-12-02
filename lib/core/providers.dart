import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'database/app_database.dart';

/// Base de datos local. Se inyecta en `main.dart` mediante `overrideWithValue`.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider debe sobrescribirse en main()'),
);

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

/// `true` si el dispositivo tiene alguna red (wifi / datos / ethernet).
final conectividadProvider = StreamProvider<bool>((ref) async* {
  final conn = Connectivity();
  bool hayRed(List<ConnectivityResult> r) => r.any((e) => e != ConnectivityResult.none);
  yield hayRed(await conn.checkConnectivity());
  yield* conn.onConnectivityChanged.map(hayRed).distinct();
});

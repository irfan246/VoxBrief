import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';

import '../../features/notes/data/datasources/ai_remote_datasource.dart';
import '../../features/notes/data/datasources/notes_local_datasource.dart';
import '../../features/notes/data/repositories/notes_repository_impl.dart';
import '../../features/notes/domain/repositories/notes_repository.dart';
import '../../features/notes/domain/usecases/get_notes.dart';
import '../../features/notes/domain/usecases/process_note_with_ai.dart';
import '../../features/notes/domain/usecases/save_recorded_note.dart';
import '../../features/notes/domain/usecases/toggle_action_item.dart';
import '../../features/notes/presentation/bloc/notes_bloc.dart';
import '../../features/recorder/presentation/bloc/recorder_bloc.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../database/app_database.dart';
import '../monetization/entitlement_service.dart';

final sl = GetIt.instance;

Future<void> initDependencies({AppDatabase? databaseOverride}) async {
  // Monetization / Entitlements (Free by default, swappable for Pro/IAP)
  sl.registerLazySingleton<EntitlementService>(
    () => const FreeEntitlementService(),
  );

  // Local SQLite Database
  sl.registerLazySingleton<AppDatabase>(
    () => databaseOverride ?? AppDatabase(),
  );

  // External
  sl.registerLazySingleton<Dio>(() => Dio());
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  sl.registerLazySingleton<Uuid>(() => const Uuid());

  // Data sources
  sl.registerLazySingleton<NotesLocalDataSource>(
    () => DriftNotesLocalDataSource(sl()),
  );
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<AiRemoteDataSource>(
    () => AiRemoteDataSourceImpl(dio: sl(), settingsRepository: sl()),
  );

  // Repositories
  sl.registerLazySingleton<NotesRepository>(
    () => NotesRepositoryImpl(
      localDataSource: sl(),
      aiRemoteDataSource: sl(),
      uuid: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetNotes(sl()));
  sl.registerLazySingleton(() => SaveRecordedNote(sl()));
  sl.registerLazySingleton(() => ProcessNoteWithAi(sl()));
  sl.registerLazySingleton(() => ToggleActionItem(sl()));

  // BLoCs
  sl.registerFactory(
    () => NotesBloc(
      getNotes: sl(),
      saveRecordedNote: sl(),
      processNoteWithAi: sl(),
      toggleActionItem: sl(),
      notesRepository: sl(),
    ),
  );
  sl.registerFactory(() => RecorderBloc());
  sl.registerFactory(() => SettingsBloc(repository: sl()));
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notes/presentation/bloc/notes_bloc.dart';
import 'features/notes/presentation/bloc/notes_event.dart';
import 'features/recorder/presentation/bloc/recorder_bloc.dart';
import 'features/settings/presentation/bloc/settings_bloc.dart';
import 'features/settings/presentation/bloc/settings_event.dart';

class VoxBriefApp extends StatelessWidget {
  const VoxBriefApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<NotesBloc>()..add(const LoadNotes())),
        BlocProvider(create: (_) => sl<RecorderBloc>()),
        BlocProvider(
          create: (_) => sl<SettingsBloc>()..add(const LoadSettings()),
        ),
      ],
      child: MaterialApp.router(
        title: 'VoxBrief',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: AppRouter.router,
      ),
    );
  }
}

import 'package:go_router/go_router.dart';

import '../../features/notes/presentation/pages/main_shell_page.dart';
import '../../features/notes/presentation/pages/note_detail_page.dart';

abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const MainShellPage(),
      ),
      GoRoute(
        path: '/note/:id',
        builder: (context, state) {
          final noteId = state.pathParameters['id']!;
          return NoteDetailPage(noteId: noteId);
        },
      ),
    ],
  );
}

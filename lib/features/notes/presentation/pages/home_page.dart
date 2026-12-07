import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/curved_yellow_header.dart';
import '../../domain/entities/voice_note.dart';
import '../bloc/notes_bloc.dart';
import '../bloc/notes_state.dart';
import '../widgets/note_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _searchQuery = '';
  bool _showSearch = false;
  NoteCategory? _selectedCategory;

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  IconData _categoryIcon(NoteCategory? category) {
    return switch (category) {
      null => Icons.wb_sunny_outlined,
      NoteCategory.meeting => Icons.groups_outlined,
      NoteCategory.idea => Icons.lightbulb_outline,
      NoteCategory.braindump => Icons.psychology_outlined,
      NoteCategory.other => Icons.folder_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<NotesBloc, NotesState>(
        listenWhen: (prev, curr) =>
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          final notes = state.notes;
          final openTasks = notes.fold<int>(
            0,
            (sum, n) => sum + n.actionItems.where((i) => !i.isCompleted).length,
          );

          final filtered = notes.where((note) {
            final matchesCategory =
                _selectedCategory == null || note.category == _selectedCategory;
            final q = _searchQuery.toLowerCase();
            final matchesQuery = q.isEmpty ||
                note.title.toLowerCase().contains(q) ||
                note.summary.toLowerCase().contains(q) ||
                note.transcript.toLowerCase().contains(q);
            return matchesCategory && matchesQuery;
          }).toList();

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CurvedYellowHeader(
                      height: _showSearch ? 242 : 204,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          Responsive.horizontalPadding(context) + 4,
                          8,
                          Responsive.horizontalPadding(context) + 4,
                          0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    _showSearch ? Icons.close : Icons.search,
                                    color: AppTheme.charcoal,
                                    size: 26,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _showSearch = !_showSearch;
                                      if (!_showSearch) _searchQuery = '';
                                    });
                                  },
                                ),
                                const Spacer(),
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: AppTheme.pureWhite,
                                  child: SvgPicture.asset(
                                    'assets/images/logo.svg',
                                    width: 26,
                                    height: 26,
                                  ),
                                ),
                              ],
                            ),
                            if (_showSearch) ...[
                              const SizedBox(height: 6),
                              TextField(
                                autofocus: true,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v.trim()),
                                decoration: const InputDecoration(
                                  hintText: 'Cari catatan atau transkrip...',
                                  prefixIcon: Icon(Icons.search),
                                  isDense: true,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 4),
                              Text(
                                _greetingText(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize:
                                      Responsive.isSmallPhone(context) ? 23 : 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.charcoal,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Hari ini ada $openTasks tugas terbuka • ${notes.length} catatan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: Responsive.isSmallPhone(context)
                                      ? 13.5
                                      : 15,
                                  fontWeight: FontWeight.w500,
                                  color:
                                      AppTheme.charcoal.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    // Overlapping category cards (inspired by reference left screen)
                    Padding(
                      padding: EdgeInsets.only(
                        top: _showSearch ? 196 : 156,
                        left: Responsive.horizontalPadding(context),
                        right: Responsive.horizontalPadding(context),
                      ),
                      child: Responsive.constrain(
                        context: context,
                        child: Column(
                          children: [
                            _CategoryTileCard(
                              icon: _categoryIcon(null),
                              iconColor: AppTheme.amberAccent,
                              title: 'Semua Catatan',
                              subtitle:
                                  '${notes.length} Catatan • $openTasks Tugas',
                              isSelected: _selectedCategory == null,
                              onTap: () =>
                                  setState(() => _selectedCategory = null),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                NoteCategory.meeting,
                                NoteCategory.idea,
                                NoteCategory.braindump,
                              ].map((cat) {
                                final catNotes = notes
                                    .where((n) => n.category == cat)
                                    .toList();
                                final isSelected = _selectedCategory == cat;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right:
                                          cat == NoteCategory.braindump ? 0 : 8,
                                    ),
                                    child: _CompactCategoryCard(
                                      icon: _categoryIcon(cat),
                                      iconColor:
                                          AppFormatters.categoryColor(cat),
                                      title: AppFormatters.categoryLabel(cat),
                                      count: catNotes.length,
                                      isSelected: isSelected,
                                      onTap: () => setState(
                                        () => _selectedCategory =
                                            isSelected ? null : cat,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Responsive.constrain(
                  context: context,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      Responsive.horizontalPadding(context) + 4,
                      22,
                      Responsive.horizontalPadding(context) + 4,
                      10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedCategory == null
                                ? 'Catatan Terbaru'
                                : 'Kategori: ${AppFormatters.categoryLabel(_selectedCategory!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${filtered.length} item',
                          style: TextStyle(
                            fontSize: 13.5,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (state.status == NotesStatus.initial ||
                  state.status == NotesStatus.loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _searchQuery.isNotEmpty || _selectedCategory != null
                            ? 'Tidak ada catatan yang cocok.'
                            : 'Belum ada catatan suara.\nTekan tombol Rekam untuk memulai.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.horizontalPadding(context),
                    0,
                    Responsive.horizontalPadding(context),
                    96,
                  ),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final note = filtered[index];
                      return Responsive.constrain(
                        context: context,
                        child: NoteCard(
                          note: note,
                          onTap: () => context.push('/note/${note.id}'),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryTileCard extends StatelessWidget {
  const _CategoryTileCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? colors.primary : colors.outline,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.more_vert, color: colors.onSurfaceVariant, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactCategoryCard extends StatelessWidget {
  const _CompactCategoryCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? iconColor : colors.outline,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: iconColor, size: 26),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count Catatan',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

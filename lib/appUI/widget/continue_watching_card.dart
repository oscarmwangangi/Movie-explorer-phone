import 'package:flutter/material.dart';
import 'package:movie_explorer/appUI/home/movie_player.dart';
import 'package:movie_explorer/theme/app_colors.dart';
import 'package:movie_explorer/theme/app_spacing.dart';

/// A "Continue Watching" rail card. Highlights on D-pad focus and auto-scrolls into view.
class ContinueWatchingCard extends StatefulWidget {
  final Map<String, dynamic> entry;
  final VoidCallback? onRemove;

  const ContinueWatchingCard({required this.entry, this.onRemove, super.key});

  @override
  State<ContinueWatchingCard> createState() => _ContinueWatchingCardState();
}

class _ContinueWatchingCardState extends State<ContinueWatchingCard> {
  bool _hovering = false;
  bool _focused = false;

  void _handleFocusChange(bool focused) {
    setState(() => _focused = focused);
    if (focused) {
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final String title = entry['title'] ?? '';
    final String? backdrop = entry['backdrop_path'] ?? entry['poster_path'];
    final String imageUrl = backdrop != null
        ? 'https://image.tmdb.org/t/p/w500$backdrop'
        : '';
    final bool isTv = entry['is_tv'] == true;
    final int? season = entry['season'];
    final int? episode = entry['episode'];
    final bool highlighted = _hovering || _focused;

    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MouseRegion(
            onEnter: (_) => setState(() => _hovering = true),
            onExit: (_) => setState(() => _hovering = false),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MoviePlayerScreen(
                      tmdbId: entry['id'],
                      title: title,
                      isTv: isTv,
                      season: season ?? 1,
                      episode: episode ?? 1,
                      posterPath: entry['poster_path'],
                      backdropPath: entry['backdrop_path'],
                      voteAverage: entry['vote_average'],
                    ),
                  ),
                );
              },
              onFocusChange: _handleFocusChange,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: AnimatedScale(
                scale: highlighted ? 1.05 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: _focused
                        ? Border.all(color: AppColors.focusRing, width: 2.5)
                        : Border.all(color: Colors.transparent, width: 2.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imageUrl.isNotEmpty)
                            Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(color: AppColors.surfaceElevated),
                            )
                          else
                            Container(color: AppColors.surfaceElevated),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                              ),
                            ),
                          ),
                          Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: const Icon(Icons.play_arrow, color: Colors.black),
                            ),
                          ),
                          if (widget.onRemove != null)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: ExcludeFocus(
                                child: GestureDetector(
                                  onTap: widget.onRemove,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, color: Colors.white, size: 15),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(fontSize: 13),
          ),
          if (isTv && season != null && episode != null)
            Text(
              "S$season E$episode",
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

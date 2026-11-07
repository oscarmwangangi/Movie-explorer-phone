import 'package:flutter/material.dart';
import 'package:movie_explorer/theme/app_colors.dart';
import 'package:movie_explorer/appUI/search/search.dart';
import 'package:movie_explorer/appUI/favorites/favorites.dart';
import 'package:movie_explorer/appUI/home/home.dart';
import 'package:movie_explorer/appUI/movies/movies_screen.dart';
import 'package:movie_explorer/appUI/tv_shows/tv_shows_screen.dart';
import 'package:movie_explorer/authentication/profile.dart';

/// Index scheme shared with NetflixNavbar: 0 Home, 1 Movies, 2 TV
/// Shows, 3 My List, 4 Search, 5 Profile.
Widget buildFooter(BuildContext context, int activeIndex) {
  return Container(
    height: 68,
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.4),
          blurRadius: 15,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _FooterItem(icon: Icons.home, label: "Home", isActive: activeIndex == 0, onTap: () {
          if (activeIndex != 0) Navigator.pushReplacementNamed(context, HomeScreen.id);
        }),
        _FooterItem(icon: Icons.movie_outlined, label: "Movies", isActive: activeIndex == 1, onTap: () {
          if (activeIndex != 1) Navigator.pushReplacementNamed(context, MoviesScreen.id);
        }),
        _FooterItem(icon: Icons.live_tv_outlined, label: "TV Shows", isActive: activeIndex == 2, onTap: () {
          if (activeIndex != 2) Navigator.pushReplacementNamed(context, TVShowsScreen.id);
        }),
        _FooterItem(icon: Icons.favorite, label: "My List", isActive: activeIndex == 3, onTap: () {
          if (activeIndex != 3) Navigator.pushReplacementNamed(context, FavoritesScreen.id);
        }),
        _FooterItem(icon: Icons.search, label: "Search", isActive: activeIndex == 4, onTap: () {
          if (activeIndex != 4) Navigator.pushReplacementNamed(context, SearchScreen.id);
        }),
        _FooterItem(icon: Icons.person_outline, label: "Profile", isActive: activeIndex == 5, onTap: () {
          if (activeIndex != 5) Navigator.pushNamed(context, ProfileScreen.id);
        }),
      ],
    ),
  );
}

class _FooterItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FooterItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_FooterItem> createState() => _FooterItemState();
}

class _FooterItemState extends State<_FooterItem> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final bool highlighted = widget.isActive || _focused;
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        focusColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focused ? AppColors.accent : Colors.transparent,
              width: 2,
            ),
            color: _focused ? AppColors.surfaceElevated : Colors.transparent,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 22,
                color: highlighted ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
                  color: highlighted ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

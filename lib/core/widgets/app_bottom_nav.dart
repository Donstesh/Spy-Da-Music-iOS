import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppBottomNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape;
    final isTablet = mediaQuery.size.shortestSide > 600;

    // For tablet in landscape, use horizontal layout
    final bool useHorizontalLayout = isTablet && isLandscape;

    return Container(
      height: useHorizontalLayout
          ? 84.h  // Taller for horizontal layout on tablet
          : isLandscape ? 55.h : 60.h,
      color: Colors.black,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SizedBox(width: 4.w), // Reduced from 8.w
            for (int i = 0; i < 11; i++) _buildNavItem(i, context, useHorizontalLayout),
            SizedBox(width: 4.w), // Reduced from 8.w
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, BuildContext context, bool useHorizontalLayout) {
    final isSelected = currentIndex == index;
    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape;
    final isTablet = mediaQuery.size.shortestSide > 600;

    final List<Map<String, dynamic>> navItems = [
      {'icon': Icons.home, 'label': 'Home'},
      {'icon': Icons.apps, 'label': 'Browse'},
      {'icon': Icons.category, 'label': 'Genres'},
      {'icon': Icons.people, 'label': 'Artists'},
      {'icon': Icons.star, 'label': 'Featured'},
      {'icon': Icons.graphic_eq_outlined, 'label': 'Producers'},
      {'icon': Icons.business, 'label': 'Labels'},
      {'icon': Icons.new_releases, 'label': 'New Releases'},
      {'icon': Icons.music_note, 'label': 'Singles'},
      {'icon': Icons.album, 'label': 'Albums'},
      {'icon': Icons.playlist_add, 'label': 'Playlist'},
    ];

    final icon = navItems[index]['icon'] as IconData;
    final label = navItems[index]['label'] as String;

    // For tablet in landscape mode, use horizontal layout for items
    if (useHorizontalLayout) {
      return GestureDetector(
        onTap: () => onTap(index),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8.w, // Reduced from 12.w
            vertical: 6.h, // Reduced from 8.h
          ),
          margin: EdgeInsets.symmetric(horizontal: 1.w), // Reduced from 2.w
          decoration: BoxDecoration(
            color: isSelected ? Colors.red.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(6.r), // Reduced from 8.r
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18.sp, // Increased by 2 (from 16.sp)
                color: isSelected ? Colors.red : Colors.white70,
              ),
              SizedBox(width: 3.w), // Reduced from 4.w
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.red : Colors.white70,
                    fontSize: 10.sp, // Slightly increased from 9.sp
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Original vertical layout for portrait mode
    return GestureDetector(
      onTap: () => onTap(index),
      child: Container(
        constraints: BoxConstraints(
          minHeight: 45.h,
          maxHeight: 50.h,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isLandscape ? 6.w : 8.w, // Reduced from 8.w/10.w
          vertical: isLandscape ? 3.h : 4.h, // Reduced from 4.h/6.h
        ),
        margin: EdgeInsets.symmetric(horizontal: 2.w), // Reduced from 4.w
        decoration: BoxDecoration(
          color: isSelected ? Colors.red.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(6.r), // Reduced from 8.r
        ),
        child: SizedBox(
          width: isLandscape ? 55.w : 60.w, // Reduced from 60.w/65.w
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: isLandscape ? 16.sp : 18.sp, // Increased by 2 (from 14.sp/16.sp)
                color: isSelected ? Colors.red : Colors.white70,
              ),
              SizedBox(height: 1.h), // Reduced from 2.h
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.red : Colors.white70,
                    fontSize: isLandscape ? 8.sp : 9.sp, // Slightly increased
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
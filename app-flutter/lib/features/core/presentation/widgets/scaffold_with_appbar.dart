// lib/features/core/presentation/widgets/layout_scaffold.dart

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class LayoutScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const LayoutScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return SafeArea(
      child: Container(
        height: 74.h,
        margin: EdgeInsets.only(left: 20.w, right: 20.w, bottom: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xffFDF6F0),
          borderRadius: BorderRadius.circular(25.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25.r),
          child: Theme(
            data: ThemeData(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
            child: BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: const Color(0xffFDF6F0),
              selectedFontSize: 0,
              unselectedFontSize: 0,
              showUnselectedLabels: false,
              showSelectedLabels: false,
              selectedItemColor: const Color(0xffB8AEE0),
              unselectedItemColor: const Color(0xff2C3E50),
              elevation: 0,
              items: _buildNavigationItems(currentIndex),
            ),
          ),
        ),
      ),
    );
  }

  List<BottomNavigationBarItem> _buildNavigationItems(int currentIndex) {
    final tabData = [
      {'name': 'Home', 'image': 'assets/images/navbar_home.png'},
      {'name': 'Library', 'image': 'assets/images/navbar_library.png'},
      {'name': 'Create', 'image': 'assets/images/navbar_add.png'},
      {'name': 'Game', 'image': 'assets/images/navabr_game.png'},
      {'name': 'Profile', 'image': 'assets/images/navbar_profile.png'},
    ];

    return List.generate(tabData.length, (index) {
      final isSelected = currentIndex == index;
      final data = tabData[index];

      return BottomNavigationBarItem(
        icon: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon Container
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                padding: isSelected
                    ? EdgeInsets.all(8.sp)
                    : EdgeInsets.all(4.sp),
                decoration: isSelected
                    ? BoxDecoration(
                        color: const Color(0xffB8AEE0).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: const Color(0xffB8AEE0),
                          width: 1.5,
                        ),
                      )
                    : null,
                child: Image.asset(
                  data['image']!,
                  width: isSelected ? 24.sp : 20.sp,
                  height: isSelected ? 24.sp : 20.sp,
                  fit: BoxFit.contain,
                ),
              ),

              // Label (only show when not selected)
              if (!isSelected) ...[
                SizedBox(height: 3.h),
                Text(
                  data['name']!,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w500,
                    fontSize: 10.sp,
                    color: const Color(0xff2C3E50),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                ),
              ],
            ],
          ),
        ),
        label: '',
      );
    });
  }
}

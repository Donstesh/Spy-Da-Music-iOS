import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/features/auth/profile/change_password.dart';
import 'package:spyda_music/features/create_playlist/add_playlist_screen.dart';
import 'package:spyda_music/features/downloads/downloads_screen.dart';
import 'package:spyda_music/features/merchandise/promotional_list_screen.dart';
import 'package:spyda_music/features/merchandise/vinyl_list_screen.dart';
import 'package:spyda_music/features/orders/orders_screen.dart';
import 'package:spyda_music/features/payment/package_list_screen.dart';
import 'package:spyda_music/features/screens/favourite_screen.dart';
import 'package:spyda_music/features/screens/history_screen.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/features/nft/nfts_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/auth/profile/user_profile_screen.dart';
import '../../features/merchandise/apparel_list_screen.dart';
import '../../features/screens/videos_screen.dart';
import '../../providers/download_provider.dart';
import '../../services/auth_service.dart';
import '../../services/cart_provider.dart';
import '../../services/user_provider.dart';
import '../models/profile_model.dart';

class AppDrawer extends StatelessWidget {
  final ProfileResponse profileData;
  final Function(int) onItemSelected;
  final BuildContext context;
  final int currentIndex;

  const AppDrawer({
    Key? key,
    required this.profileData,
    required this.onItemSelected,
    required this.context,
    required this.currentIndex,
  }) : super(key: key);

  bool get _isTablet {
    final mediaQuery = MediaQuery.of(context);
    return mediaQuery.size.shortestSide > 600;
  }

  // Specific font size adjustments for mobile only
  double _mobileFontSize(double baseSize) {
    if (_isTablet) {
      // Keep tablet sizes as they were
      return baseSize * 0.95;
    }
    // Further reduce mobile font sizes by 2px
    return baseSize - 2.0;
  }

  double _mobileIconSize(double baseSize) {
    if (_isTablet) {
      return baseSize * 0.9;
    }
    return baseSize - 2.0; // Reduce icon size for mobile
  }

  double get _drawerWidth {
    if (_isTablet) {
      return MediaQuery.of(context).size.width * 0.45;
    }
    return 280.w;
  }

  bool _isProfileIncomplete() {
    final user = profileData.data.user;
    final detail = user.detail;

    return user.firstName.isEmpty ||
        user.lastName.isEmpty ||
        detail.contactNo.isEmpty ||
        detail.address.isEmpty ||
        detail.city.isEmpty ||
        detail.state.isEmpty ||
        detail.zipcode.isEmpty ||
        detail.country.isEmpty ||
        detail.gender.isEmpty;
  }

  Widget _buildProfileDrawerItem() {
    return ListTile(
      leading: Icon(
        Icons.manage_accounts,
        color: Colors.white70,
        size: _mobileIconSize(25),
      ),
      title: Text(
        'Update Profile',
        style: GoogleFonts.roboto(
          color: Colors.white,
          fontSize: _mobileFontSize(15), // Further reduced from 17
        ),
      ),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UserProfileScreen(
              profileData: profileData,
              forceEditMode: _isProfileIncomplete(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _launchPartnershipsURL() async {
    final Uri url = Uri.parse('https://spy-damusic.com/pi/partnerships');
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = profileData.data.user;
    final isTablet = _isTablet;

    return SizedBox(
      width: _drawerWidth,
      child: Drawer(
        backgroundColor: Colors.black,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserProfileScreen(
                      profileData: profileData,
                      forceEditMode: _isProfileIncomplete(),
                    ),
                  ),
                );
              },
              child: Container(
                decoration: const BoxDecoration(color: Colors.black),
                padding: EdgeInsets.fromLTRB(
                  isTablet ? 24.w : 16.w,
                  isTablet ? 24.h : 20.h, // Increased top padding from 14 to 20
                  isTablet ? 24.w : 16.w,
                  isTablet ? 20.h : 14.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    user.image.isNotEmpty
                        ? ClipOval(
                      child: Image.network(
                        user.image,
                        fit: BoxFit.cover,
                        width: isTablet ? 80.w : 52.w, // Increased from 45 to 52
                        height: isTablet ? 80.h : 52.h, // Increased from 45 to 52
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return SizedBox(
                            width: isTablet ? 80.w : 52.w, // Increased
                            height: isTablet ? 80.h : 52.h, // Increased
                            child: const CircularProgressIndicator(color: Colors.white),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.error,
                            color: Colors.white,
                            size: isTablet ? 50.w : 28.w, // Reduced
                          );
                        },
                      ),
                    )
                        : CircleAvatar(
                      backgroundColor: Colors.red,
                      radius: isTablet ? 40.w : 26.w, // Increased from 22 to 26
                      child: Text(
                        user.firstName.isNotEmpty
                            ? user.firstName[0].toUpperCase()
                            : 'U',
                        style: TextStyle(
                          fontSize: isTablet ? 30.sp : 20.sp, // Reduced
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h), // Reduced
                    Text(
                      '${user.firstName} ${user.lastName}',
                      style: GoogleFonts.roboto(
                        fontSize: _mobileFontSize(15), // Reduced from 16.5
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3.h), // Reduced
                    Text(
                      user.email,
                      style: GoogleFonts.roboto(
                        fontSize: _mobileFontSize(10), // Reduced from 14
                        color: Colors.white70,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            _buildSectionTitle('Browse Music'),
            _buildDrawerItem(Icons.home, 'Home', () {
              onItemSelected(0);
              Navigator.pop(context);
            }, isSelected: currentIndex == 0),

            _buildDrawerItem(Icons.category, 'Browse', () {
              onItemSelected(1);
              Navigator.pop(context);
            }, isSelected: currentIndex == 1),

            _buildDrawerItem(Icons.category, 'Genres', () {
              onItemSelected(2);
              Navigator.pop(context);
            }, isSelected: currentIndex == 2),

            _buildDrawerItem(Icons.people, 'Artists', () {
              onItemSelected(3);
              Navigator.pop(context);
            }, isSelected: currentIndex == 3),

            _buildDrawerItem(Icons.star, 'Featured Artists', () {
              onItemSelected(4);
              Navigator.pop(context);
            }, isSelected: currentIndex == 4),

            _buildDrawerItem(Icons.graphic_eq, 'Producers', () {
              onItemSelected(5);
              Navigator.pop(context);
            }, isSelected: currentIndex == 5),

            _buildDrawerItem(Icons.business, 'Labels', () {
              onItemSelected(6);
              Navigator.pop(context);
            }, isSelected: currentIndex == 6),

            _buildDrawerItem(Icons.new_releases, 'New Releases', () {
              onItemSelected(7);
              Navigator.pop(context);
            }, isSelected: currentIndex == 7),

            _buildDrawerItem(Icons.music_note, 'Singles', () {
              onItemSelected(8);
              Navigator.pop(context);
            }, isSelected: currentIndex == 8),

            _buildDrawerItem(Icons.album, 'Albums & EPs', () {
              onItemSelected(9);
              Navigator.pop(context);
            }, isSelected: currentIndex == 9),

            _buildDrawerItem(Icons.video_library, 'Videos', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const VideosScreen()),
              );
            }),

            _buildSectionTitle('Playlist'),
            _buildDrawerItem(Icons.playlist_play, 'My Playlist', () {
              onItemSelected(10);
              Navigator.pop(context);
            }, isSelected: currentIndex == 10),
            _buildDrawerItem(Icons.playlist_add, 'Create Playlist', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreatePlaylistScreen()),
              );
            }),

            _buildDrawerItem(Icons.download, 'My Downloads', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DownloadsScreen()),
              );
            }),

            _buildSectionTitle('Products'),
            _buildDrawerItem(Icons.shopping_bag, 'Apparel', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ApparelListScreen()),
              );
            }),
            _buildDrawerItem(Icons.shopping_bag, 'Vinyl', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const VinylListScreen()),
              );
            }),
            _buildDrawerItem(Icons.shopping_bag, 'Promotional', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PromotionalListScreen()),
              );
            }),

            _buildSectionTitle('Others'),
            _buildDrawerItem(Icons.monetization_on, 'NFTs', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NFTsScreen()),
              );
            }),
            _buildDrawerItem(Icons.favorite, 'Favourites', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const FavouriteScreen()),
              );
            }),
            _buildDrawerItem(Icons.history, 'History', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            }),

            _buildSectionTitle('Profile'),
            _buildProfileDrawerItem(),
            _buildDrawerItem(Icons.shopping_bag, 'Packages', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PackageListScreen()),
              );
            }),

            _buildDrawerItem(Icons.list_alt, 'Orders', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OrdersScreen()),
              );
            }),
            _buildDrawerItem(Icons.lock, 'Change Password', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
              );
            }),
            _buildDrawerItem(Icons.handshake, 'Partnerships', () {
              Navigator.pop(context);
              _launchPartnershipsURL();
            }),

            const Divider(color: Colors.white30),
            _buildLogoutButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 6.h), // Reduced padding
      child: Text(
        title,
        style: GoogleFonts.roboto(
          color: Colors.white70,
          fontSize: _mobileFontSize(14), // Reduced from 15.5
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback? onTap,
      {bool isSelected = false}) {
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? Colors.red : Colors.white70,
        size: _mobileIconSize(25),
      ),
      title: Text(
        title,
        style: GoogleFonts.roboto(
          color: isSelected ? Colors.red : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: _mobileFontSize(14), // Reduced from 15.5
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _buildLogoutButton() {
    return ListTile(
      leading: Icon(
        Icons.logout,
        color: Colors.white70,
        size: _mobileIconSize(25),
      ),
      title: Text(
        'Logout',
        style: GoogleFonts.roboto(
          color: Colors.white,
          fontSize: _mobileFontSize(14), // Reduced from 15.5
        ),
      ),
      onTap: () => _showLogoutConfirmation(context),
    );
  }

  Future<void> _showLogoutConfirmation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: Colors.red, width: 1.w),
        ),
        title: Text(
          'Confirm Logout',
          style: TextStyle(
            color: Colors.white,
            fontSize: _mobileFontSize(16), // Reduced
          ),
        ),
        content: Text(
          'Are you sure you want to logout? This will stop any playing music.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: _mobileFontSize(10), // Reduced
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white,
                fontSize: _mobileFontSize(10), // Reduced
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Logout',
              style: TextStyle(
                color: Colors.red,
                fontSize: _mobileFontSize(10), // Reduced
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    _performLogout(context);
  }

  Future<void> _performLogout(BuildContext context) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CircularProgressIndicator(
            color: Colors.red,
            strokeWidth: 3.w,
          ),
        ),
      );

      final playerController = Provider.of<PlayerController>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);

      await playerController.cleanupOnLogout();
      await AuthService.clearAuthData();
      cartProvider.clearCart();
      userProvider.clearUser();

      try {
        await ApiService().logout();
      } catch (e) {
        debugPrint('API logout failed: $e');
      }

      Navigator.pop(context);

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (route) => false,
      );
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red[900],
          content: Text(
            'Logout failed: ${e.toString()}',
            style: TextStyle(
              color: Colors.white,
              fontSize: _mobileFontSize(10), // Reduced
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/models/album_model.dart' as album_model;
import 'package:spyda_music/core/models/browse_category_model.dart';
import 'package:spyda_music/core/models/new_release_model.dart';
import 'package:spyda_music/core/models/profile_model.dart';
import 'package:spyda_music/core/models/search_model.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/core/models/user_model.dart';
import 'package:spyda_music/core/utils/debouncer.dart';
import 'package:spyda_music/core/widgets/app_bottom_nav.dart';
import 'package:spyda_music/core/widgets/app_drawer.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart';
import 'package:spyda_music/core/widgets/player/mini_player.dart';
import 'package:spyda_music/features/artists/artists_screen.dart';
import 'package:spyda_music/features/create_playlist/playlist_screen.dart';
import 'package:spyda_music/features/genres/genres_screen.dart';
import 'package:spyda_music/features/labels/labels_screen.dart';
import 'package:spyda_music/features/new_releases/new_releases_screen.dart';
import 'package:spyda_music/features/producer/producer_screen.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/cart_provider.dart';

import '../../core/widgets/player/player_controller.dart';
import '../album/album_detail_screen.dart';
import '../album/album_screen.dart';
import '../artists/artist_detail_screen.dart';
import '../artists/featured_artists_screen.dart';
import '../browse/browse_music_detail_screen.dart';
import '../browse/browse_music_screen.dart';
import '../genres/genre_detail_screen.dart';
import '../screens/singles_screen.dart';

class DashboardScreen extends StatefulWidget {
  final LoginResponse loginResponse;

  const DashboardScreen({Key? key, required this.loginResponse})
      : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  late LoginResponse _userData;
  late ApiService _apiService;
  ProfileResponse? _profileResponse;
  bool _isLoadingProfile = true;
  bool _profileLoadError = false;

  // Search related state
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  SearchResponse? _searchResults;
  bool _hasSearched = false;
  final Debouncer _debouncer = Debouncer(milliseconds: 500);

  // Fixed the order of screens to match the drawer items
  late List<Widget> _screens;

  // Helper method to check if device is tablet
  bool get _isTablet {
    final mediaQuery = MediaQuery.of(context);
    return mediaQuery.size.shortestSide > 600;
  }

  // Check if device is in landscape mode
  bool get _isLandscape {
    final mediaQuery = MediaQuery.of(context);
    return mediaQuery.orientation == Orientation.landscape;
  }

  @override
  void initState() {
    super.initState();
    _userData = widget.loginResponse;
    _apiService = ApiService();

    _screens = [
      _HomeScreenContent(),
      const BrowseMusicScreen(),
      const GenresScreen(),
      const ArtistsScreen(),
      const FeaturedArtistsScreen(),
      const ProducersScreen(),
      const LabelsScreen(),
      const NewReleasesScreen(),
      const SongsScreen(),
      const AlbumScreen(),
      const PlaylistScreen(),
    ];

    _loadProfileData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debouncer.cancel();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    try {
      setState(() {
        _isLoadingProfile = true;
        _profileLoadError = false;
      });

      final response = await _apiService.getProfile().timeout(
        const Duration(seconds: 15),
      );

      setState(() {
        _profileResponse = response;
        _isLoadingProfile = false;
      });
    } on TimeoutException {
      setState(() {
        _isLoadingProfile = false;
        _profileLoadError = true;
      });
      _showErrorSnackbar('Profile loading timed out');
    } catch (e) {
      setState(() {
        _isLoadingProfile = false;
        _profileLoadError = true;
      });
      _showErrorSnackbar('Failed to load profile: ${e.toString()}');
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = null;
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _hasSearched = true;
    });

    try {
      final results = await _apiService.search(query);
      setState(() {
        _searchResults = results;
      });
    } catch (e) {
      _showErrorSnackbar('Search failed: ${e.toString()}');
    }
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (_isSearching) {
        _searchFocusNode.requestFocus();
      } else {
        _searchController.clear();
        _searchResults = null;
        _hasSearched = false;
      }
    });
  }

  void _showErrorSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildDrawer() {
    if (_isLoadingProfile) {
      return const Drawer(
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_profileLoadError || _profileResponse == null) {
      return Drawer(
        backgroundColor: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                color: Colors.white,
                size: _isTablet ? 80.w : 50.w,
              ),
              SizedBox(height: _isTablet ? 24.h : 16.h),
              Text(
                'Failed to load profile',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _isTablet ? 22.sp : 16.sp,
                ),
              ),
              SizedBox(height: _isTablet ? 32.h : 24.h),
              ElevatedButton(
                onPressed: _loadProfileData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: EdgeInsets.symmetric(
                    horizontal: _isTablet ? 32.w : 16.w,
                    vertical: _isTablet ? 16.h : 12.h,
                  ),
                ),
                child: Text(
                  'Retry',
                  style: TextStyle(fontSize: _isTablet ? 18.sp : 14.sp),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppDrawer(
      profileData: _profileResponse!,
      onItemSelected: (index) => setState(() => _currentIndex = index),
      context: context,
      currentIndex: _currentIndex,
    );
  }

  Widget _buildSearchResults() {
    if (_searchController.text.isEmpty) {
      return Center(
        child: Text(
          'Start typing to search',
          style: TextStyle(
            color: Colors.white70,
            fontSize: _isTablet ? 20.sp : 16.sp,
          ),
        ),
      );
    }

    if (_searchResults == null) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
          strokeWidth: _isTablet ? 3.0 : 2.0,
        ),
      );
    }

    if (_searchResults!.artists.isEmpty &&
        _searchResults!.tracks.isEmpty &&
        _searchResults!.albums.isEmpty) {
      return Center(
        child: Text(
          'No results found for "${_searchController.text}"',
          style: TextStyle(
            color: Colors.white70,
            fontSize: _isTablet ? 20.sp : 16.sp,
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.all(_isTablet ? 16.w : 12.w),
      children: [
        if (_searchResults!.artists.isNotEmpty)
          _buildSection('Artists', _searchResults!.artists, 'artist'),
        if (_searchResults!.tracks.isNotEmpty)
          _buildSection('Tracks', _searchResults!.tracks, 'track'),
        if (_searchResults!.albums.isNotEmpty)
          _buildSection('Albums', _searchResults!.albums, 'album'),
      ],
    );
  }

  Widget _buildSection(String title, List<dynamic> items, String itemType) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: _isTablet ? 20.sp : 16.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];

            return ListTile(
              contentPadding: EdgeInsets.symmetric(
                vertical: 4.h,
                horizontal: 0,
              ),
              leading: itemType == 'artist' || itemType == 'album'
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: CachedNetworkImage(
                  imageUrl: item.image,
                  width: _isTablet ? 50.w : 40.w,
                  height: _isTablet ? 50.h : 40.h,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: Icon(
                      Icons.person,
                      color: Colors.white,
                      size: _isTablet ? 24.w : 20.w,
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[800],
                    child: Icon(
                      Icons.error,
                      color: Colors.white,
                      size: _isTablet ? 24.w : 20.w,
                    ),
                  ),
                ),
              )
                  : null,
              title: Text(
                item.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _isTablet ? 16.sp : 14.sp,
                ),
              ),
              subtitle: itemType == 'track'
                  ? Text(
                '\$${item.price.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: _isTablet ? 14.sp : 12.sp,
                ),
              )
                  : null,
              trailing: Icon(
                Icons.chevron_right,
                color: Colors.white,
                size: _isTablet ? 24.w : 20.w,
              ),
              onTap: () {
                if (itemType == 'artist') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ArtistDetailScreen(artistSlug: item.slug),
                    ),
                  );
                } else if (itemType == 'album') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AlbumDetailScreen(albumSlug: item.slug),
                    ),
                  );
                }
              },
            );
          },
        ),
        SizedBox(height: 8.h),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape = _isLandscape;
    final isLargeTabletLandscape =
        _isTablet && isLandscape && screenWidth > 1200;
    final isMediumTabletLandscape =
        _isTablet && isLandscape && screenWidth > 800;

    return Scaffold(
      backgroundColor: Colors.black,
      drawer: _buildDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(
                horizontal: _isTablet
                    ? (isLargeTabletLandscape
                    ? 32.w
                    : isMediumTabletLandscape
                    ? 28.w
                    : 24.w)
                    : 12.w,
                vertical: 0,
              ),
              child: Row(
                children: [
                  Builder(
                    builder: (context) => IconButton(
                      icon: Icon(
                        Icons.menu,
                        color: Colors.white,
                        size: _isTablet ? (isLandscape ? 24.w : 28.w) : 24.w,
                      ),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth:
                        _isTablet ? (isLandscape ? 40.w : 48.w) : 40.w,
                        minHeight:
                        _isTablet ? (isLandscape ? 40.w : 48.w) : 40.w,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: _isTablet ? (isLandscape ? 12.w : 16.w) : 8.w,
                  ),
                  Expanded(
                    child: _isSearching
                        ? TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: _isTablet
                            ? (isLandscape ? 16.sp : 18.sp)
                            : 14.sp,
                      ),
                      decoration: InputDecoration(
                        hintText: _isTablet
                            ? 'Search artists, albums, tracks...'
                            : 'Search...',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: _isTablet
                              ? (isLandscape ? 16.sp : 18.sp)
                              : 14.sp,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: _isTablet ? 12.h : 8.h,
                        ),
                      ),
                      onChanged: (value) {
                        _debouncer.run(() => _performSearch(value));
                      },
                    )
                        : Center(
                      child: Container(
                        color: Colors.black,
                        child: Image.asset(
                          'assets/images/splash.jpg',
                          height: _isTablet
                              ? (isLandscape ? 32.h : 36.h)
                              : 38.h,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isSearching ? Icons.close : Icons.search,
                      color: Colors.white,
                      size: _isTablet ? (isLandscape ? 22.w : 24.w) : 20.w,
                    ),
                    onPressed: _toggleSearch,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(
                      minWidth: _isTablet ? (isLandscape ? 40.w : 48.w) : 40.w,
                      minHeight:
                      _isTablet ? (isLandscape ? 40.w : 48.w) : 40.w,
                    ),
                  ),
                  if (!_isSearching)
                    Consumer<CartProvider>(
                      builder: (context, cartProvider, child) {
                        final itemCount = cartProvider.cart.itemCount;
                        return Stack(
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.shopping_cart,
                                color: Colors.white,
                                size: _isTablet
                                    ? (isLandscape ? 22.w : 24.w)
                                    : 20.w,
                              ),
                              onPressed: () {
                                Navigator.pushNamed(context, '/cart');
                              },
                              padding: EdgeInsets.zero,
                              constraints: BoxConstraints(
                                minWidth: _isTablet
                                    ? (isLandscape ? 40.w : 48.w)
                                    : 40.w,
                                minHeight: _isTablet
                                    ? (isLandscape ? 40.w : 48.w)
                                    : 40.w,
                              ),
                            ),
                            if (itemCount > 0)
                              Positioned(
                                right: _isTablet ? 8.w : 6.w,
                                top: _isTablet ? 8.h : 6.h,
                                child: Container(
                                  padding: EdgeInsets.all(
                                    _isTablet ? 3.w : 2.w,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(
                                      _isTablet ? 10.r : 8.r,
                                    ),
                                  ),
                                  constraints: BoxConstraints(
                                    minWidth: _isTablet ? 20.w : 16.w,
                                    minHeight: _isTablet ? 20.h : 16.h,
                                  ),
                                  child: Text(
                                    '$itemCount',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: _isTablet ? 12.sp : 10.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
            Expanded(
              child: _hasSearched ? _buildSearchResults() : _screens[_currentIndex],
            ),
            if (!_hasSearched) const MiniPlayer(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.black,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBottomNav(
                currentIndex: _currentIndex,
                onTap: (index) => setState(() => _currentIndex = index),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeScreenContent extends StatefulWidget {
  @override
  State<_HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<_HomeScreenContent> {
  static const int _maxItemsPerSection = 10;

  late ApiService _apiService;
  late Future<List<dynamic>> _genresFuture;
  late Future<List<album_model.Album>> _albumsFuture;
  late Future<List<dynamic>> _artistsFuture;
  late Future<List<dynamic>> _featuredArtistsFuture;
  late Future<List<BrowseCategory>> _browseFuture;
  late Future<List<NewRelease>> _newReleasesFuture;

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _genresFuture = _fetchGenres();
      _artistsFuture = _fetchArtists();
      _featuredArtistsFuture = _fetchFeaturedArtists();
      _albumsFuture = _fetchAlbums();
      _browseFuture = _fetchBrowseCategories();
      _newReleasesFuture = _fetchNewReleases();
    });
  }

  Future<List<dynamic>> _fetchGenres() async => _apiService.fetchGenres();
  Future<List<dynamic>> _fetchArtists() async => _apiService.fetchArtists();
  Future<List<dynamic>> _fetchFeaturedArtists() async =>
      _apiService.fetchFeaturedArtists();
  Future<List<album_model.Album>> _fetchAlbums() async => _apiService.fetchAlbums();
  Future<List<BrowseCategory>> _fetchBrowseCategories() async =>
      _apiService.fetchBrowseCategories();

  Future<List<NewRelease>> _fetchNewReleases() async {
    final releases = await _apiService.fetchNewReleases();
    releases.sort((a, b) {
      final aDate = a.createdAt ?? DateTime(0);
      final bDate = b.createdAt ?? DateTime(0);
      return bDate.compareTo(aDate);
    });
    return releases;
  }

  void _playNewReleaseDirectly(BuildContext context, NewRelease release) async {
    final playerController = Provider.of<PlayerController>(context, listen: false);

    final songToPlay = Song(
      id: release.id,
      title: release.name,
      artist: release.artistName ?? 'Unknown Artist',
      album: release.albumId,
      image: release.image,
      audioUrl: release.audioFile,
      price: release.price,
      plays: release.plays,
      isExplicit: release.isExplicit,
      isInstrumental: release.isInstrumental,
      isNewRelease: release.isNewRelease,
      producers: release.producers,
      category: release.category,
      isrcCode: release.isrcCode,
      copyright: release.copyright,
      publisher: release.publisher,
      createdAt: release.createdAt?.toIso8601String(),
    );

    if (playerController.currentSong?.id == release.id) {
      if (!playerController.isPlaying) {
        playerController.play();
      }
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
      );
    } else {
      playerController.playSong(songToPlay);
      await Future.delayed(const Duration(milliseconds: 300));
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _loadData(),
      color: Colors.red,
      backgroundColor: Colors.black,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _buildSection('Genres', _genresFuture, 'genre'),
            SizedBox(height: 16.h),
            _buildSection('Artists', _artistsFuture, 'artist'),
            SizedBox(height: 16.h),
            _buildSection('Featured Artists', _featuredArtistsFuture, 'featured_artist'),
            SizedBox(height: 16.h),
            _buildSection('Albums', _albumsFuture, 'album'),
            SizedBox(height: 16.h),
            _buildSection('Browse Categories', _browseFuture, 'category'),
            SizedBox(height: 16.h),
            _buildSection('New Releases', _newReleasesFuture, 'new_release'),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, Future future, String itemType) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        final screenWidth = constraints.maxWidth;
        final isTablet = screenWidth > 600;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(title, itemType, isLandscape, isTablet),
              SizedBox(height: 12.h),
              _buildFutureList(future, itemType, isLandscape, isTablet, screenWidth),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(
      String title,
      String itemType,
      bool isLandscape,
      bool isTablet,
      ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: isLandscape ? 18.sp : (isTablet ? 20.sp : 18.sp),
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: () => _navigateToFullScreen(itemType),
          child: Text(
            'See All',
            style: TextStyle(
              color: Colors.red,
              fontSize: isLandscape ? 14.sp : (isTablet ? 15.sp : 14.sp),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToFullScreen(String itemType) {
    switch (itemType) {
      case 'genre':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const GenresScreen()));
        break;
      case 'artist':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtistsScreen()));
        break;
      case 'featured_artist':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FeaturedArtistsScreen()));
        break;
      case 'album':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AlbumScreen()));
        break;
      case 'category':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BrowseMusicScreen()));
        break;
      case 'new_release':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const NewReleasesScreen()));
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No page mapped for: $itemType'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Widget _buildFutureList(
      Future future,
      String itemType,
      bool isLandscape,
      bool isTablet,
      double screenWidth,
      ) {
    return FutureBuilder(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: isLandscape ? 160.h : 180.h,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
                strokeWidth: isTablet ? 3.0 : 2.0,
              ),
            ),
          );
        } else if (snapshot.hasError) {
          return SizedBox(
            height: isLandscape ? 160.h : 180.h,
            child: _buildErrorWidget(
                  () => _retryFuture(itemType),
              isLandscape,
              isTablet,
            ),
          );
        } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          return _buildContentList(
            snapshot.data!,
            itemType,
            isLandscape,
            isTablet,
            screenWidth,
          );
        } else {
          return SizedBox(
            height: isLandscape ? 160.h : 180.h,
            child: _buildEmptyState(isLandscape, isTablet),
          );
        }
      },
    );
  }

  Widget _buildContentList(
      List<dynamic> items,
      String itemType,
      bool isLandscape,
      bool isTablet,
      double screenWidth,
      ) {
    final itemsPerRow = isLandscape ? 6 : (screenWidth > 400 ? 4 : 3);
    final spacing = isTablet ? 12.w : 8.w;
    final padding = 12.w;
    final availableWidth = screenWidth - (2 * padding);
    final itemWidth = (availableWidth - (spacing * (itemsPerRow - 1))) / itemsPerRow;
    final itemHeight = itemWidth * 1.15;

    final countToShow = items.length > _maxItemsPerSection ? _maxItemsPerSection : items.length;

    return SizedBox(
      height: itemHeight,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: countToShow,
        itemBuilder: (context, index) {
          final item = items[index];
          final image = _getItemImage(item, itemType);
          final title = _getItemTitle(item, itemType);

          return Container(
            margin: EdgeInsets.only(right: index < countToShow - 1 ? spacing : 0),
            child: GestureDetector(
              onTap: () => _navigateToDetailScreen(context, item, itemType),
              child: SizedBox(
                width: itemWidth,
                height: itemHeight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: itemWidth,
                      height: itemWidth,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(isTablet ? 8.r : 6.r),
                        color: Colors.grey[900],
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 4.r,
                            offset: Offset(0, 2.h),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(isTablet ? 8.r : 6.r),
                        child: CachedNetworkImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[800],
                            child: Center(
                              child: Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: isLandscape ? 24.w : (isTablet ? 26.w : 24.w),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[800],
                            child: Center(
                              child: Icon(
                                Icons.error,
                                color: Colors.white,
                                size: isLandscape ? 24.w : (isTablet ? 26.w : 24.w),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isLandscape ? 4.h : 6.h),
                    SizedBox(
                      height: itemHeight - itemWidth - (isLandscape ? 4.h : 6.h),
                      width: itemWidth,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isLandscape ? 10.sp : (isTablet ? 11.sp : 10.sp),
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorWidget(VoidCallback onRetry, bool isLandscape, bool isTablet) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            color: Colors.red,
            size: isLandscape ? 28.w : (isTablet ? 30.w : 28.w),
          ),
          SizedBox(height: 6.h),
          Text(
            'Failed to load',
            style: TextStyle(
              color: Colors.white,
              fontSize: isLandscape ? 13.sp : (isTablet ? 13.sp : 12.sp),
            ),
          ),
          SizedBox(height: 8.h),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              padding: EdgeInsets.symmetric(
                horizontal: isLandscape ? 16.w : (isTablet ? 16.w : 14.w),
                vertical: isLandscape ? 8.h : (isTablet ? 8.h : 7.h),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6.r),
              ),
            ),
            child: Text(
              'Retry',
              style: TextStyle(
                fontSize: isLandscape ? 12.sp : (isTablet ? 12.sp : 11.sp),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isLandscape, bool isTablet) {
    return Center(
      child: Text(
        'No items found',
        style: TextStyle(
          color: Colors.white70,
          fontSize: isLandscape ? 13.sp : (isTablet ? 13.sp : 12.sp),
        ),
      ),
    );
  }

  void _retryFuture(String itemType) {
    switch (itemType) {
      case 'genre':
        setState(() => _genresFuture = _fetchGenres());
        break;
      case 'artist':
        setState(() => _artistsFuture = _fetchArtists());
        break;
      case 'featured_artist': // ✅ FIX: allow retry for featured artists too
        setState(() => _featuredArtistsFuture = _fetchFeaturedArtists());
        break;
      case 'album':
        setState(() => _albumsFuture = _fetchAlbums());
        break;
      case 'category':
        setState(() => _browseFuture = _fetchBrowseCategories());
        break;
      case 'new_release':
        setState(() => _newReleasesFuture = _fetchNewReleases());
        break;
      default:
        _loadData();
    }
  }

  String _getItemImage(dynamic item, String itemType) {
    if (itemType == 'album' && item is album_model.Album) {
      return item.image;
    } else if (itemType == 'category' && item is BrowseCategory) {
      return item.image ?? '';
    } else if (itemType == 'new_release' && item is NewRelease) {
      return item.image;
    } else if (item is Map<String, dynamic>) {
      return item['image']?.toString() ?? '';
    }
    return '';
  }

  String _getItemTitle(dynamic item, String itemType) {
    if (itemType == 'album' && item is album_model.Album) {
      return item.name;
    } else if (itemType == 'category' && item is BrowseCategory) {
      return item.name;
    } else if (itemType == 'new_release' && item is NewRelease) {
      return item.name;
    } else if (item is Map<String, dynamic>) {
      return item['name']?.toString() ?? 'Unknown';
    }
    return 'Unknown';
  }

  // ✅ FIXED: featured_artist now navigates to ArtistDetailScreen using slug (Map-safe)
  void _navigateToDetailScreen(BuildContext context, dynamic item, String itemType) {
    try {
      switch (itemType) {
        case 'artist':
        case 'featured_artist':
          String? artistSlug;

          if (item is Map<String, dynamic>) {
            artistSlug = item['slug']?.toString();
          } else {
            try {
              artistSlug = (item.slug)?.toString();
            } catch (_) {
              artistSlug = null;
            }
          }

          if (artistSlug != null && artistSlug.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ArtistDetailScreen(artistSlug: artistSlug!),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Artist details not available (missing slug)'),
                duration: Duration(seconds: 2),
              ),
            );
          }
          break;

        case 'album':
          String? albumSlug;

          if (item is album_model.Album) {
            albumSlug = item.slug;
          } else if (item is Map<String, dynamic>) {
            albumSlug = item['slug']?.toString();
          } else {
            try {
              albumSlug = (item.slug)?.toString();
            } catch (_) {
              albumSlug = null;
            }
          }

          if (albumSlug != null && albumSlug.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AlbumDetailScreen(albumSlug: albumSlug!),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Album details not available (missing slug)'),
                duration: Duration(seconds: 2),
              ),
            );
          }
          break;

        case 'genre':
          String? genreSlug;

          if (item is Map<String, dynamic>) {
            genreSlug = item['slug']?.toString();
          } else {
            try {
              genreSlug = (item.slug)?.toString();
            } catch (_) {
              genreSlug = null;
            }
          }

          if (genreSlug != null && genreSlug.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GenreDetailScreen(genreSlug: genreSlug!),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Genre details not available (missing slug)'),
                duration: Duration(seconds: 2),
              ),
            );
          }
          break;

        case 'category':
          String? categorySlug;

          if (item is BrowseCategory) {
            categorySlug = item.slug;
          } else if (item is Map<String, dynamic>) {
            categorySlug = item['slug']?.toString();
          } else {
            try {
              categorySlug = (item.slug)?.toString();
            } catch (_) {
              categorySlug = null;
            }
          }

          if (categorySlug != null && categorySlug.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BrowseMusicDetailScreen(browseSlug: categorySlug!),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Category details not available (missing slug)'),
                duration: Duration(seconds: 2),
              ),
            );
          }
          break;

        case 'new_release':
          if (item is NewRelease) {
            _playNewReleaseDirectly(context, item);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('New release details not available'),
                duration: Duration(seconds: 2),
              ),
            );
          }
          break;

        default:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Details not available for $itemType'),
              duration: const Duration(seconds: 2),
            ),
          );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error navigating to details: ${e.toString()}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

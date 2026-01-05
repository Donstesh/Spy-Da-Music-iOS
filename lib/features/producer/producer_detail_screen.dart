import 'package:flutter/material.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'producer_albums_screen.dart';
import 'producer_beat_store_screen.dart';
import 'producer_top_songs_screen.dart';
import '../../core/models/producer_top_songs_model.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../core/widgets/player/full_screen_player.dart';
import '../../core/models/song_model.dart';
import 'package:provider/provider.dart';

enum SortOption { plays, alphabetical, newest, price, dateAdded }

class ProducerDetailScreen extends StatefulWidget {
final String producerSlug;

const ProducerDetailScreen({Key? key, required this.producerSlug}) : super(key: key);

@override
State<ProducerDetailScreen> createState() => _ProducerDetailScreenState();
}

class _ProducerDetailScreenState extends State<ProducerDetailScreen>
with SingleTickerProviderStateMixin {
late Future<Map<String, dynamic>> _producerFuture;
late Future<ProducerTopSongs> _topSongsFuture;
SortOption _sortOption = SortOption.dateAdded;
bool _isGridView = true;
late AnimationController _animationController;

@override
void initState() {
super.initState();
_producerFuture = _fetchProducerWithRetry();
_topSongsFuture = _fetchTopSongsWithRetry();

_animationController = AnimationController(
vsync: this,
duration: const Duration(milliseconds: 1000),
)..repeat();
}

@override
void dispose() {
_animationController.dispose();
super.dispose();
}

Future<Map<String, dynamic>> _fetchProducerWithRetry() async {
try {
return await ApiService().fetchProducerDetail(widget.producerSlug);
} catch (e) {
await Future.delayed(const Duration(seconds: 1));
return _fetchProducerWithRetry();
}
}

Future<ProducerTopSongs> _fetchTopSongsWithRetry() async {
try {
final response = await ApiService().fetchProducerDetail(widget.producerSlug);

if (response.containsKey('data') && response['data'] != null) {
final data = response['data'];

if (data.containsKey('music') && data['music'] != null) {
final topSongs = ProducerTopSongs.fromJson(data);
return topSongs;
} else {
return ProducerTopSongs(
producerId: '',
producerName: '',
producerSlug: '',
songs: [],
);
}
}

throw Exception('Invalid response format');
} catch (e) {
await Future.delayed(const Duration(seconds: 1));
return _fetchTopSongsWithRetry();
}
}

Future<void> _refreshData() async {
setState(() {
_producerFuture = _fetchProducerWithRetry();
_topSongsFuture = _fetchTopSongsWithRetry();
});
}

List<ProducerSong> _sortSongs(List<ProducerSong> songs, SortOption option) {
final sortedSongs = List<ProducerSong>.from(songs);

sortedSongs.sort((a, b) {
switch (option) {
case SortOption.plays:
return (b.plays ?? 0).compareTo(a.plays ?? 0);
case SortOption.alphabetical:
return a.title.toLowerCase().compareTo(b.title.toLowerCase());
case SortOption.newest:
return (b.isNewRelease ?? false) ? 1 : -1;
case SortOption.price:
return (a.price ?? 0).compareTo(b.price ?? 0);
case SortOption.dateAdded:
final aDate = a.createdAt ?? '';
final bDate = b.createdAt ?? '';
return bDate.compareTo(aDate);
}
});

return sortedSongs;
}

void _toggleView() {
setState(() {
_isGridView = !_isGridView;
});
}

Song _convertToSong(ProducerSong producerSong) {
return Song(
id: producerSong.id,
title: producerSong.title,
artist: producerSong.artist,
image: producerSong.image,
audioUrl: producerSong.audioUrl,
price: producerSong.price ?? 0.0,
plays: producerSong.plays ?? 0,
isExplicit: producerSong.isExplicit ?? false,
isInstrumental: producerSong.isInstrumental ?? false,
isNewRelease: producerSong.isNewRelease ?? false,
producers: const [],
createdAt: producerSong.createdAt,
);
}

// ✅ UPDATED: force rebuild on return from FullScreenPlayer so EQ icon updates instantly
Future<void> _playSong(BuildContext context, List<ProducerSong> songs, int index) async {
final player = Provider.of<PlayerController>(context, listen: false);
final song = songs[index];

final converted = _convertToSong(song);

Future<void> openPlayer() async {
await Navigator.push(
context,
MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
);

// ✅ Force UI rebuild when returning (NO API refresh)
if (mounted) setState(() {});
}

if (player.isSongPlaying(converted)) {
await openPlayer();
} else if (player.isCurrentSong(converted) && !player.isPlaying) {
await player.play();
await openPlayer();
} else {
final List<Song> playlist = songs.map((ps) => _convertToSong(ps)).toList();
player.playPlaylist(playlist, startIndex: index);
await openPlayer();
}
}

bool _isSongPlaying(PlayerController player, ProducerSong song) {
return player.currentSong?.id == song.id && player.isPlaying;
}

bool _isSongLoaded(PlayerController player, ProducerSong song) {
return player.currentSong?.id == song.id;
}

// ===== BIOGRAPHY MODAL =====
void _showBiographyModal(String producerName, String biographyHtml) {
final plainText = _stripHtmlTags(biographyHtml).trim();
if (plainText.isEmpty) return;

showModalBottomSheet(
context: context,
backgroundColor: Colors.black,
isScrollControlled: true,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
),
builder: (context) {
final height = MediaQuery.of(context).size.height * 0.75;
return SizedBox(
height: height,
child: Column(
children: [
Padding(
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
child: Row(
children: [
Expanded(
child: Text(
'$producerName • Biography',
style: TextStyle(
color: Colors.white,
fontSize: 16.sp,
fontWeight: FontWeight.bold,
),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
),
IconButton(
icon: Icon(Icons.close, color: Colors.white, size: 20.w),
onPressed: () => Navigator.pop(context),
),
],
),
),
Expanded(
child: Container(
width: double.infinity,
margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
padding: EdgeInsets.all(16.w),
decoration: BoxDecoration(
color: Colors.grey[900],
borderRadius: BorderRadius.circular(12.r),
),
child: SingleChildScrollView(
physics: const BouncingScrollPhysics(),
child: Text(
plainText,
style: TextStyle(
color: Colors.grey[300],
fontSize: 14.sp,
height: 1.5,
),
textAlign: TextAlign.justify,
),
),
),
),
],
),
);
},
);
}

String _stripHtmlTags(String htmlText) {
return htmlText.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
}

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: Colors.black,
body: SafeArea(
child: Column(
children: [
// Custom AppBar
Container(
color: Colors.black,
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
child: Row(
children: [
IconButton(
icon: Icon(Icons.arrow_back, color: Colors.white, size: 20.w),
onPressed: () => Navigator.pop(context),
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
),
SizedBox(width: 8.w),
Expanded(
child: FutureBuilder<Map<String, dynamic>>(
future: _producerFuture,
builder: (context, snapshot) {
if (snapshot.connectionState == ConnectionState.waiting) {
return Text(
'Loading...',
style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
);
}

if (snapshot.hasData) {
final producerData = snapshot.data!['data']['producer'] ?? snapshot.data!['data'];
return Text(
producerData['name'] ?? 'Producer',
style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
maxLines: 1,
overflow: TextOverflow.ellipsis,
);
}

return Text(
'Producer',
style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
);
},
),
),
PopupMenuButton<SortOption>(
icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
onSelected: (SortOption option) {
setState(() => _sortOption = option);
},
itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
PopupMenuItem(value: SortOption.plays, child: Text('Sort by plays', style: TextStyle(fontSize: 14.sp))),
PopupMenuItem(value: SortOption.alphabetical, child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp))),
PopupMenuItem(value: SortOption.newest, child: Text('Newest First', style: TextStyle(fontSize: 14.sp))),
PopupMenuItem(value: SortOption.price, child: Text('Price (Low to High)', style: TextStyle(fontSize: 14.sp))),
PopupMenuItem(value: SortOption.dateAdded, child: Text('Date Added', style: TextStyle(fontSize: 14.sp))),
],
),
SizedBox(width: 8.w),
IconButton(
icon: Icon(_isGridView ? Icons.list : Icons.grid_view, color: Colors.white, size: 20.w),
onPressed: _toggleView,
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
),
SizedBox(width: 8.w),
IconButton(
icon: Icon(Icons.refresh, color: Colors.white, size: 20.w),
onPressed: _refreshData,
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
),
],
),
),

Expanded(
child: RefreshIndicator(
onRefresh: _refreshData,
color: Colors.red,
backgroundColor: Colors.black,
child: FutureBuilder<Map<String, dynamic>>(
future: _producerFuture,
builder: (context, producerSnapshot) {
if (producerSnapshot.connectionState == ConnectionState.waiting) {
return _buildLoadingScreen();
}

if (producerSnapshot.hasError) {
return _buildErrorState(producerSnapshot.error!);
}

if (!producerSnapshot.hasData) {
return _buildEmptyState();
}

final producerData =
producerSnapshot.data!['data']['producer'] ?? producerSnapshot.data!['data'];

return FutureBuilder<ProducerTopSongs>(
future: _topSongsFuture,
builder: (context, topSongsSnapshot) {
List<ProducerSong> topSongs = [];

if (topSongsSnapshot.hasData) {
topSongs = _sortSongs(topSongsSnapshot.data!.songs, _sortOption);
}

return Column(
children: [
_buildProducerInfoSection(producerData),
SizedBox(height: 8.h),
Padding(
padding: EdgeInsets.symmetric(horizontal: 16.w),
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'All Songs (${topSongs.length})',
style: TextStyle(
color: Colors.white,
fontSize: 18.sp,
fontWeight: FontWeight.bold,
),
),
],
),
),
SizedBox(height: 8.h),
Expanded(
child: Consumer<PlayerController>(
builder: (context, player, child) {
return _isGridView
? _buildSongsGrid(topSongs, player)
    : _buildSongsList(topSongs, player);
},
),
),
],
);
},
);
},
),
),
),
],
),
),
);
}

Widget _buildLoadingScreen() {
return Container(
color: Colors.black,
child: Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
SizedBox(
width: 60.w,
height: 60.w,
child: CircularProgressIndicator(
valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
strokeWidth: 3.0,
),
),
SizedBox(height: 20.h),
Text(
'Loading Producer...',
style: TextStyle(
color: Colors.grey[400],
fontSize: 16.sp,
fontWeight: FontWeight.w500,
),
),
],
),
),
);
}

// ✅ Producer header with red outlined top block + buttons
Widget _buildProducerInfoSection(Map<String, dynamic> producerData) {
final producerName = producerData['name'] ?? 'Unknown Producer';
final biographyHtml = (producerData['biography'] ?? '').toString();
final hasBiography = _stripHtmlTags(biographyHtml).trim().isNotEmpty;
final recordLabel = (producerData['copyright'] ?? '').toString().trim();

final imageSize = 72.w;

return Padding(
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
child: Column(
crossAxisAlignment: CrossAxisAlignment.center,
children: [
Container(
width: double.infinity,
padding: EdgeInsets.all(14.w),
decoration: BoxDecoration(
border: Border.all(color: Colors.red, width: 1.2),
borderRadius: BorderRadius.circular(12.r),
),
child: Column(
children: [
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Container(
width: imageSize,
height: imageSize,
margin: EdgeInsets.only(right: 12.w),
decoration: BoxDecoration(
shape: BoxShape.circle,
color: Colors.grey[800],
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(0.4),
blurRadius: 6.r,
offset: Offset(0, 3.h),
),
],
),
child: ClipOval(
child: CachedNetworkImage(
imageUrl: producerData['image'] ?? '',
fit: BoxFit.cover,
placeholder: (context, url) => Icon(
Icons.person,
color: Colors.grey[500],
size: imageSize * 0.45,
),
errorWidget: (context, url, error) => Icon(
Icons.person,
color: Colors.grey[500],
size: imageSize * 0.45,
),
),
),
),
Flexible(
child: Text(
producerName,
style: TextStyle(
color: Colors.white,
fontSize: 20.sp,
fontWeight: FontWeight.bold,
height: 1.15,
),
maxLines: 2,
overflow: TextOverflow.ellipsis,
),
),
],
),

if (recordLabel.isNotEmpty) ...[
SizedBox(height: 10.h),
Center(
child: Text(
recordLabel,
style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
maxLines: 2,
overflow: TextOverflow.ellipsis,
),
),
],
],
),
),

SizedBox(height: 16.h),

_buildActionButtons(producerData),

// ✅ View Biography first, then Producer
if (hasBiography) ...[
SizedBox(height: 12.h),
Row(
children: [
Expanded(
child: OutlinedButton(
style: OutlinedButton.styleFrom(
foregroundColor: Colors.white,
side: const BorderSide(color: Colors.red),
padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10.r),
),
),
onPressed: () => _showBiographyModal(producerName, biographyHtml),
child: Text(
'View Biography',
style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
),
),
SizedBox(width: 10.w),
Expanded(
child: OutlinedButton(
style: OutlinedButton.styleFrom(
foregroundColor: Colors.white,
side: const BorderSide(color: Colors.red),
padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10.r),
),
),
onPressed: () {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Producer page coming soon')),
);
},
child: Text(
'Producer',
style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
),
),
],
),
],
],
),
);
}

// ===== Grid =====
Widget _buildSongsGrid(List<ProducerSong> songs, PlayerController player) {
return LayoutBuilder(
builder: (context, constraints) {
final screenWidth = constraints.maxWidth;
final isLandscape = screenWidth > constraints.maxHeight;
final isTablet = screenWidth > 600;

int crossAxisCount;
if (isTablet) {
crossAxisCount = isLandscape ? 6 : 5;
} else {
crossAxisCount = isLandscape ? 4 : 3;
}

final spacing = isTablet ? 16.w : 12.w;
final padding = isTablet ? 16.w : 12.w;
final availableWidth = screenWidth - (2 * padding) - (spacing * (crossAxisCount - 1));
final itemWidth = availableWidth / crossAxisCount;
final itemHeight = itemWidth * 1.3;

return Container(
color: Colors.black,
padding: EdgeInsets.all(padding),
child: GridView.builder(
gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
crossAxisCount: crossAxisCount,
crossAxisSpacing: spacing,
mainAxisSpacing: spacing,
childAspectRatio: itemWidth / itemHeight,
),
itemCount: songs.length,
itemBuilder: (context, index) {
final song = songs[index];
return _buildSongGridItem(song, index, songs, player, isTablet);
},
),
);
},
);
}

Widget _buildSongGridItem(
ProducerSong song,
int index,
List<ProducerSong> songs,
PlayerController player,
bool isTablet,
) {
final isPlaying = _isSongPlaying(player, song);
final isLoaded = _isSongLoaded(player, song);

return Container(
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(isTablet ? 16.r : 14.r),
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(0.4),
blurRadius: 8.r,
spreadRadius: 1.r,
offset: Offset(0, 4.h),
),
],
),
child: ClipRRect(
borderRadius: BorderRadius.circular(isTablet ? 16.r : 14.r),
child: Stack(
children: [
Positioned.fill(
child: CachedNetworkImage(
imageUrl: song.image,
fit: BoxFit.cover,
placeholder: (context, url) => Container(
color: Colors.grey[800],
child: Center(
child: Icon(
Icons.music_note,
color: Colors.grey[600],
size: isTablet ? 40.w : 32.w,
),
),
),
errorWidget: (context, url, error) => Container(
color: Colors.grey[800],
child: Center(
child: Icon(
Icons.error,
color: Colors.grey[600],
size: isTablet ? 40.w : 32.w,
),
),
),
),
),
Positioned.fill(
child: Container(
decoration: BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [
Colors.transparent,
Colors.black.withOpacity(0.2),
Colors.black.withOpacity(0.4),
Colors.black.withOpacity(0.7),
Colors.black.withOpacity(0.9),
],
stops: const [0.0, 0.3, 0.6, 0.8, 1.0],
),
),
),
),
if (isPlaying)
Positioned.fill(
child: Container(
color: Colors.black.withOpacity(0.6),
child: Center(
child: _buildAnimatedWaveform(
color: Colors.red,
size: isTablet ? 50.w : 40.w,
),
),
),
),
if (isLoaded && !isPlaying)
Positioned.fill(
child: Container(
color: Colors.black.withOpacity(0.4),
child: Center(
child: Icon(
Icons.music_note,
color: Colors.white,
size: isTablet ? 50.w : 40.w,
),
),
),
),
Positioned.fill(
child: Padding(
padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Container(
padding: EdgeInsets.symmetric(
horizontal: isTablet ? 10.w : 8.w,
vertical: isTablet ? 6.h : 5.h,
),
decoration: BoxDecoration(
color: Colors.black.withOpacity(0.8),
borderRadius: BorderRadius.circular(20.r),
),
child: Text(
'£${(song.price ?? 0).toStringAsFixed(2)}',
style: TextStyle(
color: Colors.white,
fontSize: isTablet ? 12.sp : 11.sp,
fontWeight: FontWeight.bold,
),
),
),
Row(
children: [
if (song.isNewRelease ?? false)
Container(
margin: EdgeInsets.only(left: 4.w),
padding: EdgeInsets.symmetric(
horizontal: isTablet ? 8.w : 6.w,
vertical: isTablet ? 6.h : 5.h,
),
decoration: BoxDecoration(
gradient: LinearGradient(
colors: [Colors.green.shade600, Colors.green.shade400],
),
borderRadius: BorderRadius.circular(8.r),
),
child: Text(
'N',
style: TextStyle(
color: Colors.white,
fontSize: isTablet ? 12.sp : 11.sp,
fontWeight: FontWeight.bold,
),
),
),
if (song.isInstrumental ?? false)
Container(
margin: EdgeInsets.only(left: 4.w),
padding: EdgeInsets.symmetric(
horizontal: isTablet ? 8.w : 6.w,
vertical: isTablet ? 6.h : 5.h,
),
decoration: BoxDecoration(
gradient: LinearGradient(
colors: [Colors.purple.shade600, Colors.purpleAccent],
),
borderRadius: BorderRadius.circular(8.r),
),
child: Text(
'I',
style: TextStyle(
color: Colors.white,
fontSize: isTablet ? 12.sp : 11.sp,
fontWeight: FontWeight.bold,
),
),
),
if (song.isExplicit ?? false)
Container(
margin: EdgeInsets.only(left: 4.w),
padding: EdgeInsets.symmetric(
horizontal: isTablet ? 8.w : 6.w,
vertical: isTablet ? 6.h : 5.h,
),
decoration: BoxDecoration(
color: Colors.red.withOpacity(0.9),
borderRadius: BorderRadius.circular(8.r),
),
child: Text(
'E',
style: TextStyle(
color: Colors.white,
fontSize: isTablet ? 12.sp : 11.sp,
fontWeight: FontWeight.bold,
),
),
),
],
),
],
),
Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
if (isPlaying)
Icon(Icons.play_arrow, color: Colors.red, size: isTablet ? 16.w : 14.w),
if (isLoaded && !isPlaying)
Icon(Icons.music_note, color: Colors.white, size: isTablet ? 16.w : 14.w),
if (isPlaying || (isLoaded && !isPlaying))
SizedBox(width: isTablet ? 8.w : 6.w),
Expanded(
child: Text(
song.title,
style: TextStyle(
color: Colors.white,
fontSize: isTablet ? 15.sp : 13.sp,
fontWeight: FontWeight.bold,
height: 1.3,
),
maxLines: 2,
overflow: TextOverflow.ellipsis,
),
),
],
),
SizedBox(height: isTablet ? 8.h : 6.h),
Text(
song.artist,
style: TextStyle(
color: Colors.grey[300],
fontSize: isTablet ? 12.sp : 10.sp,
fontWeight: FontWeight.w500,
),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
if (song.category != null && song.category!.name.isNotEmpty)
Text(
'Genre: ${song.category!.name}',
style: TextStyle(
color: Colors.grey[300],
fontSize: isTablet ? 11.sp : 9.sp,
),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
],
),
],
),
),
),
Positioned.fill(
child: Material(
color: Colors.transparent,
child: InkWell(
onTap: () => _playSong(context, songs, index),
splashColor: Colors.white.withOpacity(0.1),
highlightColor: Colors.white.withOpacity(0.05),
),
),
),
],
),
),
);
}

Widget _buildAnimatedWaveform({required Color color, required double size}) {
return AnimatedBuilder(
animation: _animationController,
builder: (context, child) {
return CustomPaint(
size: Size(size, size),
painter: WaveformPainter(
animationValue: _animationController.value,
color: color,
),
);
},
);
}

// ===== List =====
Widget _buildSongsList(List<ProducerSong> songs, PlayerController player) {
return Container(
color: Colors.black,
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
child: ListView.builder(
itemCount: songs.length,
itemBuilder: (context, index) {
final song = songs[index];
return _buildSongListItem(song, index, songs, player);
},
),
);
}

Widget _buildSongListItem(
ProducerSong song,
int index,
List<ProducerSong> songs,
PlayerController player,
) {
final isPlaying = _isSongPlaying(player, song);
final isLoaded = _isSongLoaded(player, song);

return Container(
margin: EdgeInsets.symmetric(vertical: 8.h),
height: 140.h,
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(16.r),
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(0.3),
blurRadius: 6.r,
spreadRadius: 1.r,
offset: Offset(0, 3.h),
),
],
),
child: ClipRRect(
borderRadius: BorderRadius.circular(16.r),
child: Stack(
children: [
Positioned.fill(
child: CachedNetworkImage(
imageUrl: song.image,
fit: BoxFit.cover,
placeholder: (context, url) => Container(
color: Colors.grey[800],
child: Center(
child: Icon(Icons.music_note, color: Colors.grey[600], size: 40.w),
),
),
errorWidget: (context, url, error) => Container(
color: Colors.grey[800],
child: Center(
child: Icon(Icons.error, color: Colors.grey[600], size: 40.w),
),
),
),
),
Positioned.fill(
child: Container(
decoration: BoxDecoration(
gradient: LinearGradient(
begin: Alignment.centerLeft,
end: Alignment.centerRight,
colors: [
Colors.black.withOpacity(0.9),
Colors.black.withOpacity(0.7),
Colors.black.withOpacity(0.5),
Colors.transparent,
],
stops: const [0.0, 0.4, 0.7, 1.0],
),
),
),
),
if (isPlaying)
Positioned.fill(
child: Container(
color: Colors.black.withOpacity(0.6),
child: Center(child: _buildAnimatedWaveform(color: Colors.red, size: 30.w)),
),
),
if (isLoaded && !isPlaying)
Positioned.fill(
child: Container(
color: Colors.black.withOpacity(0.4),
child: Center(
child: Icon(Icons.music_note, color: Colors.white, size: 40.w),
),
),
),
Padding(
padding: EdgeInsets.all(16.w),
child: Row(
crossAxisAlignment: CrossAxisAlignment.center,
children: [
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
mainAxisAlignment: MainAxisAlignment.center,
children: [
Row(
children: [
if (isPlaying) Icon(Icons.play_arrow, color: Colors.red, size: 16.w),
if (isLoaded && !isPlaying) Icon(Icons.music_note, color: Colors.white, size: 16.w),
if (isPlaying || (isLoaded && !isPlaying)) SizedBox(width: 6.w),
Expanded(
child: Text(
song.title,
style: TextStyle(
color: Colors.white,
fontSize: 16.sp,
fontWeight: FontWeight.bold,
),
maxLines: 2,
overflow: TextOverflow.ellipsis,
),
),
],
),
SizedBox(height: 8.h),
Text(
song.artist,
style: TextStyle(
color: Colors.grey[300],
fontSize: 12.sp,
fontWeight: FontWeight.w500,
),
maxLines: 1,
overflow: TextOverflow.ellipsis,
),
SizedBox(height: 4.h),
Row(
children: [
Icon(Icons.play_arrow, size: 14.w, color: Colors.lightGreenAccent),
SizedBox(width: 4.w),
Text(
'${song.plays ?? 0} plays',
style: TextStyle(color: Colors.lightGreenAccent, fontSize: 12.sp),
),
SizedBox(width: 16.w),
Text(
'£${(song.price ?? 0).toStringAsFixed(2)}',
style: TextStyle(color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.bold),
),
],
),
],
),
),
],
),
),
Positioned.fill(
child: Material(
color: Colors.transparent,
child: InkWell(
onTap: () => _playSong(context, songs, index),
splashColor: Colors.white.withOpacity(0.1),
highlightColor: Colors.white.withOpacity(0.05),
),
),
),
],
),
),
);
}

Widget _buildActionButtons(Map<String, dynamic> producerData) {
return Row(
mainAxisAlignment: MainAxisAlignment.spaceEvenly,
children: [
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
foregroundColor: Colors.white,
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
),
onPressed: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (context) => BeatStoreScreen(
producerSlug: widget.producerSlug,
producerName: producerData['name'] ?? 'Producer',
),
),
);
},
child: Text('Beat Store', style: TextStyle(fontSize: 14.sp)),
),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
foregroundColor: Colors.white,
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
),
onPressed: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (context) => ProducerTopSongsScreen(
producerSlug: widget.producerSlug,
producerName: producerData['name'] ?? 'Producer',
),
),
);
},
child: Text('Top Songs', style: TextStyle(fontSize: 14.sp)),
),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
foregroundColor: Colors.white,
padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
),
onPressed: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (context) => ProducerAlbumsScreen(
producerSlug: widget.producerSlug,
producerName: producerData['name'] ?? 'Producer',
),
),
);
},
child: Text('Albums', style: TextStyle(fontSize: 14.sp)),
),
],
);
}

Widget _buildErrorState(dynamic error) {
return Container(
color: Colors.black,
child: Center(
child: Padding(
padding: EdgeInsets.all(20.w),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(Icons.error_outline, size: 80.w, color: Colors.grey[700]),
SizedBox(height: 24.h),
Text(
'Failed to Load Producer',
style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
textAlign: TextAlign.center,
),
SizedBox(height: 12.h),
Text(
'Please check your internet connection and try again.',
style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
textAlign: TextAlign.center,
),
SizedBox(height: 24.h),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
),
onPressed: _refreshData,
child: Text('Retry', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
),
],
),
),
),
);
}

Widget _buildEmptyState() {
return Container(
color: Colors.black,
child: Center(
child: Padding(
padding: EdgeInsets.all(20.w),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(Icons.people_alt_outlined, size: 80.w, color: Colors.grey[700]),
SizedBox(height: 24.h),
Text(
'No Producer Available',
style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
textAlign: TextAlign.center,
),
SizedBox(height: 12.h),
Text(
'Check back soon for producer information!',
style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
textAlign: TextAlign.center,
),
SizedBox(height: 24.h),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.red,
padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
),
onPressed: _refreshData,
child: Text('Refresh', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
),
],
),
),
),
);
}
}

// WaveformPainter class
class WaveformPainter extends CustomPainter {
final double animationValue;
final Color color;

WaveformPainter({
required this.animationValue,
required this.color,
});

@override
void paint(Canvas canvas, Size size) {
final paint = Paint()
..color = color
..style = PaintingStyle.fill
..strokeWidth = 2.0;

final centerY = size.height / 2;
final barWidth = size.width / 12;
final maxBarHeight = size.height * 0.8;

for (int i = 0; i < 5; i++) {
final x = barWidth * 2 + i * barWidth * 2;
final barHeight = maxBarHeight * _getBarHeight(i, animationValue);
final top = centerY - barHeight / 2;
final bottom = centerY + barHeight / 2;

canvas.drawRect(
Rect.fromPoints(Offset(x, top), Offset(x + barWidth, bottom)),
paint,
);
}
}

double _getBarHeight(int index, double animationValue) {
switch (index) {
case 0:
return (animationValue * 0.7 + 0.3);
case 1:
return (animationValue * 0.9 + 0.1);
case 2:
return animationValue;
case 3:
return (animationValue * 0.8 + 0.2);
case 4:
return (animationValue * 0.6 + 0.4);
default:
return animationValue;
}
}

@override
bool shouldRepaint(covariant WaveformPainter oldDelegate) {
return oldDelegate.animationValue != animationValue || oldDelegate.color != color;
}
}

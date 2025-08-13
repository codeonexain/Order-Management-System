import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/help_video_model.dart';
import '../services/help_video_service.dart';
import '../services/connectivity_service.dart';
import '../widgets/connectivity_wrapper.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter/services.dart';
import 'create_order.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/transition.dart';

class HelpVideosScreen extends StatefulWidget {
  const HelpVideosScreen({Key? key}) : super(key: key);

  @override
  State<HelpVideosScreen> createState() => _HelpVideosScreenState();
}

class _HelpVideosScreenState extends State<HelpVideosScreen> {
  final HelpVideoService _helpVideoService = HelpVideoService();
  
  List<HelpVideoModel> _videos = [];
  bool _isLoading = false;
  String? _error;
  String _selectedType = 'All';
  final List<String> _videoTypes = [
    'All',
    'dashboard',
    'orders',
    'pickups',
    'shipments',
  ];

  int? _playingIndex; 
  YoutubePlayerController? _youtubeController;
  YoutubePlayerValue? _lastPlayerValue;

  
  static Map<String, dynamic>? _lastParams;
  static List<HelpVideoModel>? _cachedVideos;

  
  static void clearAllHelpVideosCaches() {
    _lastParams = null;
    _cachedVideos = null;
  }

  @override
  void initState() {
    super.initState();
    _restoreOrFetchVideos();
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    super.dispose();
  }

  
  void _restoreOrFetchVideos() async {
    final params = {
      'type': _selectedType == 'All' ? null : _selectedType,
    };
    
    // Check if we have cached data for the current filter
    if (_lastParams != null && _cachedVideos != null) {
      final lastType = _lastParams!['type'];
      final currentType = params['type'];
      
      // Only use cache if the filter type matches exactly
      if (lastType == currentType) {
        // Apply client-side filtering to cached videos
        List<HelpVideoModel> filteredVideos = _cachedVideos!;
        if (_selectedType != 'All') {
          filteredVideos = _cachedVideos!.where((video) => 
            video.type.toLowerCase() == _selectedType.toLowerCase()
          ).toList();
        }
        
        setState(() {
          _videos = filteredVideos;
          _isLoading = false;
        });
        return;
      }
    }
    
    await _loadVideos();
  }

  Future<void> _loadVideos() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
     
      
      final videos = await _helpVideoService.getHelpVideos(
        type: _selectedType == 'All' ? null : _selectedType,
      );
      
    
      
      _lastParams = {
        'type': _selectedType == 'All' ? null : _selectedType,
      };
      _cachedVideos = List<HelpVideoModel>.from(videos);
      
      // Apply client-side filtering as fallback
      List<HelpVideoModel> filteredVideos = videos;
      if (_selectedType != 'All') {
        filteredVideos = videos.where((video) => 
          video.type.toLowerCase() == _selectedType.toLowerCase()
        ).toList();
        
      }
      
      setState(() {
        _videos = filteredVideos;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading videos: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  
  Future<void> _manualRefresh() async {
    await _loadVideos();
  }

  String _getYoutubeThumbnail(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    final videoId = uri.pathSegments.isNotEmpty ? uri.pathSegments.last.split('?').first : '';
    if (videoId.isEmpty) return '';
    return 'https://img.youtube.com/vi/$videoId/0.jpg';
  }

  String _getDisplayName(String type) {
    switch (type.toLowerCase()) {
      case 'dashboard':
        return 'Dashboard';
      case 'orders':
        return 'Orders';
      case 'pickups':
        return 'Pickup';
      case 'shipments':
        return 'Shipment';
      default:
        return type;
    }
  }

  void _showVideoPlayer(BuildContext context, String youtubeUrl) {
    final videoId = YoutubePlayer.convertUrlToId(youtubeUrl);
    if (videoId == null) {
      Get.snackbar('Error', 'Invalid YouTube URL');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => YoutubePlayerFullScreenPage(videoId: videoId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text(
            'Help Videos',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: Colors.black,
            ),
          ),
          backgroundColor: Colors.white,
          
          foregroundColor: Colors.black,
          surfaceTintColor: Colors.white,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Container(
              height: 1,
              color: Colors.grey[300],
            ),
          ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          child: Column(
            children: [
              
              Container(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Type',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () async {
                                  final selected = await showModalBottomSheet<String>(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => _VideoTypeDialog(
                                      videoTypes: _videoTypes,
                                      selectedType: _selectedType,
                                    ),
                                  );
                                  if (selected != null) {
                                    
                                    setState(() {
                                      _selectedType = selected;
                                    });
                                    // Clear cache when filter changes to ensure fresh data
                                    clearAllHelpVideosCaches();
                                    _restoreOrFetchVideos(); 
                                  }
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F5F7), 
                                    borderRadius: BorderRadius.circular(12), 
                                    border: Border.all(color: Colors.grey[300]!, width: 1),
                                    
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                                                child: Text(
                          _getDisplayName(_selectedType),
                          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                                      ),
                                      const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: _buildVideosList(),
              ),
            ],
          ),
        ),
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? FloatingActionButton(
          onPressed: () {
            Get.to(() => CreateOrderScreen());
          },
          backgroundColor: const Color(0xFF0A253B),
          elevation: 4,
          shape: const CircleBorder(),
                child: SvgPicture.asset('assets/Create Order.svg', width: 28, height: 28, color: Colors.white),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onOrderListTap: () => Get.to(() => OrderListScreen(from: 'help_videos')),
          onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'help_videos')),
        ),
      ),
    );
  }

  Widget _buildVideosList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)));
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Error loading videos',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _manualRefresh, 
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library_rounded, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No help videos found',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            if (_videos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Try adjusting your search or filters',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _manualRefresh,
      child: AnimatedListView(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 80), 
        itemCount: _videos.length,
        itemBuilder: (context, index) {
        final video = _videos[index];
        final isPlaying = _playingIndex == index;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () {
              setState(() {
                if (_playingIndex == index) {
                  _playingIndex = null;
                  _youtubeController?.pause();
                  _youtubeController?.dispose();
                  _youtubeController = null;
                  SystemChrome.setPreferredOrientations([
                    DeviceOrientation.portraitUp,
                  ]);
                } else {
                  _playingIndex = index;
                  _youtubeController?.pause();
                  _youtubeController?.dispose();
                  final videoId = YoutubePlayer.convertUrlToId(video.postLink);
                  if (videoId != null) {
                    _youtubeController = YoutubePlayerController(
                      initialVideoId: videoId,
                      flags: const YoutubePlayerFlags(
                        autoPlay: true,
                        mute: false,
                        forceHD: false,
                        disableDragSeek: false,
                        enableCaption: false,
                        isLive: false,
                        hideControls: false,
                        hideThumbnail: false,
                        controlsVisibleAtStart: true,
                        useHybridComposition: true,
                        
                      ),
                    );
                    SystemChrome.setPreferredOrientations([
                      DeviceOrientation.portraitUp,
                    ]);
                  } else {
                    _youtubeController = null;
                  }
                }
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: isPlaying && _youtubeController != null
                              ? Stack(
                                  children: [
                                    YoutubePlayer(
                                      controller: _youtubeController!,
                                      showVideoProgressIndicator: true,
                                      progressIndicatorColor: Colors.blueAccent,
                                      onReady: () {
                                        _youtubeController!.addListener(() {
                                          setState(() {
                                            _lastPlayerValue = _youtubeController!.value;
                                          });
                                        });
                                      },
                                      onEnded: (meta) {
                                        setState(() {
                                          _playingIndex = null;
                                          _youtubeController?.dispose();
                                          _youtubeController = null;
                                        });
                                      },
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: GestureDetector(
                                        onTap: () {
                                          final videoId = _youtubeController!.initialVideoId;
                                          _youtubeController?.pause();
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => YoutubePlayerFullScreenPage(videoId: videoId),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(0.5),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          padding: const EdgeInsets.all(6),
                                          child: const Icon(Icons.fullscreen, color: Colors.white, size: 24),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Image.network(
                                  _getYoutubeThumbnail(video.postLink),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder: (c, e, s) => Container(
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.video_library_rounded, size: 48),
                                  ),
                                ),
                        ),
                        
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getTypeColor(video.type),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          video.type,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    video.title,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Posted: ${video.postDate}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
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

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'tutorial':
        return Colors.blue;
      case 'guide':
        return Colors.green;
      case 'faq':
        return Colors.orange;
      case 'setup':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}

class _VideoTypeDialog extends StatefulWidget {
  final List<String> videoTypes;
  final String selectedType;
  const _VideoTypeDialog({Key? key, required this.videoTypes, required this.selectedType}) : super(key: key);

  @override
  State<_VideoTypeDialog> createState() => _VideoTypeDialogState();
}

class _VideoTypeDialogState extends State<_VideoTypeDialog> {
  String? selected;

  @override
  void initState() {
    super.initState();
    selected = widget.selectedType;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Select Video Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 300,
                      child: widget.videoTypes.isEmpty
                           ? const Center(child: Text('No video types found.', style: TextStyle(color: Colors.grey)))
                           : AnimatedListViewSeparated(
                               itemCount: widget.videoTypes.length,
                               separatorBuilder: (_, __) => Container(
                                 height: 1,
                                 color: Colors.black.withOpacity(0.08),
                                 margin: const EdgeInsets.symmetric(horizontal: 8),
                               ),
                               itemBuilder: (context, i) {
                                final videoType = widget.videoTypes[i];
                                final isSelected = videoType == selected;
                                return ListTile(
                                  title: Text(
                                    videoType,
                                    style: TextStyle(
                                      color: isSelected ? Colors.black : Colors.black,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedTileColor: const Color(0xFFE6F0FF),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  onTap: () {
                                    Navigator.of(context).pop(videoType);
                                  },
                                  trailing: isSelected ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18) : null,
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class YoutubePlayerFullScreenPage extends StatelessWidget {
  final String videoId;
  const YoutubePlayerFullScreenPage({Key? key, required this.videoId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: YoutubePlayer(
          controller: YoutubePlayerController(
            initialVideoId: videoId,
            flags: const YoutubePlayerFlags(
              autoPlay: true,
              mute: false,
              
            ),
          ),
          showVideoProgressIndicator: true,
          progressIndicatorColor: Colors.blueAccent,
        ),
      ),
    );
  }
} 
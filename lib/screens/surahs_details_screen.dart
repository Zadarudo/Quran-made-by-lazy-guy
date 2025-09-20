import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:halal_app/screens/surah_details.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:halal_app/core/config.dart';
import 'package:halal_app/models/surahs.dart';

// Simple Ayah widget since the original might have issues
class AyahWidget extends StatelessWidget {
  final int verseNumber;
  final String verseArabic;
  final String verseEnglish;

  const AyahWidget({
    super.key,
    required this.verseNumber,
    required this.verseArabic,
    required this.verseEnglish,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Verse number
            Text(
              'Ayah $verseNumber',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.green.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // Arabic text
            Text(
              verseArabic,
              style: const TextStyle(
                fontSize: 24,
                height: 2,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 12),
            // English translation
            Text(
              verseEnglish,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class SurahDetailsScreen extends StatefulWidget {
  final int surahNumber;
  const SurahDetailsScreen({super.key, required this.surahNumber});

  static const String routeName = '/surah_details';

  @override
  State<SurahDetailsScreen> createState() => _SurahDetailsScreenState();
}

class _SurahDetailsScreenState extends State<SurahDetailsScreen> {
  late Future<SurahDetails> data;
  final AudioPlayer player = AudioPlayer();

  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<Duration>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    data = _fetchSurah();
    _initializeAudioListeners();
  }

  void _initializeAudioListeners() {
    _playerStateSubscription = player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
        });
      }
    });

    _durationSubscription = player.durationStream.listen((duration) {
      if (duration != null && mounted) {
        setState(() {
          _duration = duration;
        });
        if (player.processingState == ProcessingState.completed) {
          player.seek(Duration.zero);
          player.pause();
        }
      }
    });

    _positionSubscription = player.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _position = position;
        });
      }
    });
  }

  Future<SurahDetails> _fetchSurah() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.baseApiUrl}/${widget.surahNumber}.json'),
      );
      if (response.statusCode == 200) {
        return surahDetailsFromJson(response.body);
      } else {
        throw Exception('Failed to load surah details: ${response.statusCode}');
      }
    } catch (e) {
      log('Error fetching surah: $e');
      throw Exception('Failed to load surah details: $e');
    }
  }

  Future<void> _toggleAudio(String audioUrl) async {
    try {
      if (_isPlaying) {
        await player.pause();
      } else {
        if (player.processingState == ProcessingState.idle ||
            player.processingState == ProcessingState.completed) {
          await player.setUrl(audioUrl);
        }
        await player.play();
      }
    } catch (e) {
      log('Audio play error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Failed to play audio. Please check your internet connection.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _resetAudio() async {
    try {
      await player.seek(Duration.zero);
      if (mounted) {
        setState(() {
          _position = Duration.zero;
        });
      }
    } catch (e) {
      log('Audio reset error: $e');
    }
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    player.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = Colors.green.shade600;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: FutureBuilder<SurahDetails>(
        future: data,
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (asyncSnapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text('Error: ${asyncSnapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        data = _fetchSurah();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          } else if (asyncSnapshot.hasData) {
            final surahData = asyncSnapshot.data!;
            final firstReciterAudio = _getFirstReciterAudio(surahData);

            return Stack(
              children: [
                RefreshIndicator(
                  onRefresh: () async {
                    setState(() {
                      data = _fetchSurah();
                    });
                  },
                  child: CustomScrollView(
                    slivers: [
                      _buildSliverAppBar(surahData),
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 150),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            // Show Bismillah if surah is not Al-Fatihah or At-Tawbah
                            if (surahData.surahNo != 1 &&
                                surahData.surahNo != 9)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Center(
                                  child: Text(
                                    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            _buildAyahList(surahData),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                // Audio Player
                if (firstReciterAudio != null)
                  _buildAudioPlayer(theme, accentColor, firstReciterAudio),
              ],
            );
          } else {
            return const Center(child: Text('No data available.'));
          }
        },
      ),
    );
  }

  Audio? _getFirstReciterAudio(SurahDetails surahData) {
    if (surahData.audio != null && surahData.audio!.isNotEmpty) {
      return surahData.audio!.values.first;
    }
    return null;
  }

  SliverAppBar _buildSliverAppBar(SurahDetails surahData) {
    return SliverAppBar(
      expandedHeight: 200,
      backgroundColor: Colors.green.shade600,
      foregroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(bottom: 16, left: 72, right: 16),
        title: Text(
          surahData.surahNameTranslation ?? 'Surah',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.green.shade400, Colors.green.shade700],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 60),
                if (surahData.surahNameArabic != null)
                  Text(
                    surahData.surahNameArabic!,
                    style: const TextStyle(
                      fontSize: 32,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  '${surahData.revelationPlace ?? ''} • ${surahData.totalAyah ?? 0} Ayah',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAyahList(SurahDetails surahData) {
    final arabicList = surahData.arabic1 ?? [];
    final englishList = surahData.english ?? [];
    final maxLength = arabicList.length > englishList.length
        ? arabicList.length
        : englishList.length;

    if (maxLength == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('No verses available'),
        ),
      );
    }

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: maxLength,
      itemBuilder: (context, index) {
        final arabic = index < arabicList.length ? arabicList[index] : '';
        final english = index < englishList.length ? englishList[index] : '';

        return AyahWidget(
          verseNumber: index + 1,
          verseArabic: arabic,
          verseEnglish: english,
        );
      },
    );
  }

  Widget _buildAudioPlayer(
    ThemeData theme,
    Color accentColor,
    Audio audioData,
  ) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(_position),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                Expanded(
                  child: Text(
                    audioData.reciter ?? 'No Reciter',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  _formatDuration(_duration),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: accentColor,
                inactiveTrackColor: accentColor.withOpacity(0.2),
                thumbColor: accentColor,
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                min: 0,
                max: _duration.inMilliseconds.toDouble(),
                value: _position.inMilliseconds.toDouble().clamp(
                  0,
                  _duration.inMilliseconds.toDouble(),
                ),
                onChanged: (value) async {
                  final position = Duration(milliseconds: value.toInt());
                  await player.seek(position);
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Reset button
                IconButton(
                  onPressed: audioData.url != null ? _resetAudio : null,
                  icon: Icon(
                    Icons.replay,
                    size: 30,
                    color: audioData.url != null ? accentColor : Colors.grey,
                  ),
                ),
                const SizedBox(width: 20),
                // Play/Pause button
                IconButton(
                  onPressed: audioData.url != null
                      ? () => _toggleAudio(audioData.url!)
                      : null,
                  icon: Icon(
                    _isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_filled,
                    size: 50,
                    color: audioData.url != null ? accentColor : Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

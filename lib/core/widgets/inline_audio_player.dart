import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:kairete/config/app_config.dart';
import 'package:kairete/core/utils/media_playback.dart';
import 'package:kairete/core/utils/media_duration_format.dart';

/// Lazy audio playback: no network or decoder until the user presses Play.
class InlineAudioPlayer extends StatefulWidget {
  const InlineAudioPlayer({super.key, required this.source, this.local = false,
    this.durationSeconds, this.peaks = const []});
  final String source;
  final bool local;
  final int? durationSeconds;
  final List<double> peaks;
  @override
  State<InlineAudioPlayer> createState() => _InlineAudioPlayerState();
}

class _InlineAudioPlayerState extends State<InlineAudioPlayer> {
  static _InlineAudioPlayerState? _active;
  static const green = Color(0xff176249);
  VideoPlayerController? _player;
  bool _loading = false;
  bool _error = false;
  int _generation = 0;
  void _tick() { if (mounted) setState(() {}); }
  @override
  void didUpdateWidget(covariant InlineAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source || oldWidget.local != widget.local) {
      _release();
      _error = false;
      _loading = false;
    }
  }
  void _release() {
    _generation++;
    if (identical(_active, this)) _active = null;
    final p = _player;
    _player = null;
    p?.removeListener(_tick);
    p?.dispose();
  }
  @override
  void dispose() { _release(); super.dispose(); }

  Future<void> _toggle() async {
    if (_loading) return;
    if (_player?.value.isPlaying == true) { await _player!.pause(); return; }
    final previous = _active;
    _active = this;
    if (previous != null && previous != this) {
      previous._release();
      if (previous.mounted) previous.setState(() { previous._loading = false; });
    }
    final generation = ++_generation;
    if (_player != null) {
      final p = _player!;
      if (p.value.position >= p.value.duration) await p.seekTo(Duration.zero);
      if (mounted && generation == _generation) await p.play();
      return;
    }
    setState(() { _loading = true; _error = false; });
    VideoPlayerController? p;
    try {
      if (widget.local) {
        p = VideoPlayerController.file(File(widget.source));
      } else {
        final uri = Uri.parse(widget.source);
        final base = Uri.parse(AppConfig.apiBaseUrl);
        if (uri.scheme != 'https' || uri.userInfo.isNotEmpty) throw FormatException('Invalid audio URL');
        final trusted = uri.host == base.host && uri.port == base.port;
        p = VideoPlayerController.networkUrl(uri,
          httpHeaders: trusted && MediaPlayback.needsApiAuth(widget.source)
              ? MediaPlayback.apiHeaders() : const {});
      }
      await p.initialize();
      if (!mounted || generation != _generation) { await p.dispose(); return; }
      _player = p;
      p.addListener(_tick);
      await p.play();
      if (mounted && generation == _generation) setState(() => _loading = false);
    } catch (_) {
      if (identical(_player, p)) { _player = null; p?.removeListener(_tick); }
      await p?.dispose();
      if (mounted && generation == _generation) setState(() { _loading = false; _error = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _player?.value;
    final duration = value?.duration ?? Duration(seconds: widget.durationSeconds ?? 0);
    final position = value?.position ?? Duration.zero;
    final fraction = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0).toDouble() : 0.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffd5dad8))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 40, height: 40, child: _loading
          ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: green)))
          : IconButton(tooltip: value?.isPlaying == true ? 'Pausa' : 'Riproduci audio',
              onPressed: _toggle, color: green,
              icon: Icon(value?.isPlaying == true ? Icons.pause : Icons.play_arrow))),
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 40, child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
              child: CustomPaint(painter: _AudioTrack(widget.peaks, fraction)))),
            SliderTheme(data: SliderTheme.of(context).copyWith(trackHeight: 0,
              activeTrackColor: Colors.transparent, inactiveTrackColor: Colors.transparent,
              disabledActiveTrackColor: Colors.transparent, disabledInactiveTrackColor: Colors.transparent,
              thumbColor: green, disabledThumbColor: green,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: SliderComponentShape.noOverlay),
              child: Slider(value: fraction, onChanged: value?.isInitialized == true && duration.inMilliseconds > 0
                ? (v) => _player?.seekTo(Duration(milliseconds: (duration.inMilliseconds*v).round())) : null)),
          ])),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(MediaDurationFormat.formatDuration(position), style: const TextStyle(fontSize: 11, color: Colors.black54)),
            Text(_error ? 'Riprova' : duration == Duration.zero ? '—:—' : MediaDurationFormat.formatDuration(duration),
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
        ])),
        const SizedBox(width: 30, height: 40, child: Icon(Icons.mic_none, color: green, size: 20)),
      ]),
    );
  }
}

class _AudioTrack extends CustomPainter {
  const _AudioTrack(this.peaks, this.progress);
  final List<double> peaks;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeCap = StrokeCap.round;
    if (peaks.isEmpty) {
      // Neutral seek track, not a fabricated waveform.
      paint..color = const Color(0xffc5c8ca)..strokeWidth = 2;
      canvas.drawLine(Offset(0,size.height/2), Offset(size.width,size.height/2), paint);
      return;
    }
    final step = size.width / peaks.length;
    paint.strokeWidth = (step * .58).clamp(1.0, 3.0).toDouble();
    for (var i = 0; i < peaks.length; i++) {
      final h = 2 + peaks[i].clamp(0.0,1.0)*24;
      paint.color = i/peaks.length < progress ? const Color(0xff176249) : const Color(0xffc5c8ca);
      final x = (i+.5)*step;
      canvas.drawLine(Offset(x,(size.height-h)/2), Offset(x,(size.height+h)/2),paint);
    }
  }
  @override
  bool shouldRepaint(covariant _AudioTrack oldDelegate) => oldDelegate.progress != progress || oldDelegate.peaks != peaks;
}

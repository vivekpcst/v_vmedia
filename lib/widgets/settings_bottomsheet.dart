import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlayerSettingsSheet extends StatefulWidget {
  final VideoPlayerController controller;

  const PlayerSettingsSheet({required this.controller});

  @override
  State<PlayerSettingsSheet> createState() => PlayerSettingsSheetState();
}

class PlayerSettingsSheetState extends State<PlayerSettingsSheet> {
  double _speed = 1.0;
  bool _loop = false;

  @override
  void initState() {
    super.initState();
    _speed = widget.controller.value.playbackSpeed;
    _loop = widget.controller.value.isLooping;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1a1a1a),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Speed
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Playback speed',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((s) {
                  final selected = (s - _speed).abs() < 0.01;
                  return ChoiceChip(
                    label: Text(s == 1.0 ? 'Normal' : '${s}x'),
                    selected: selected,
                    onSelected: (_) {
                      widget.controller.setPlaybackSpeed(s);
                      setState(() => _speed = s);
                    },
                    selectedColor: const Color(0xFF2575fc),
                    backgroundColor: Colors.white10,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontSize: 13,
                    ),
                    side: BorderSide.none,
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),
            const Divider(color: Colors.white12, height: 1),

            // Loop
            SwitchListTile(
              title: const Text(
                'Loop video',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              value: _loop,
              activeColor: const Color(0xFF2575fc),
              onChanged: (v) {
                widget.controller.setLooping(v);
                setState(() => _loop = v);
              },
            ),

            const Divider(color: Colors.white12, height: 1),

            // Placeholder for quality / subtitles
            ListTile(
              leading: const Icon(Icons.hd_outlined, color: Colors.white70),
              title: const Text(
                'Quality',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              trailing: const Text(
                'Auto',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Quality selector coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.subtitles_outlined,
                color: Colors.white70,
              ),
              title: const Text(
                'Subtitles',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              trailing: const Text(
                'Off',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Subtitles coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class AnimatedTabBar extends StatelessWidget {
  final TabController controller;
  const AnimatedTabBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: AnimatedBuilder(
        animation: controller.animation ?? controller,
        builder: (context, _) {
          final t = controller.animation?.value ?? controller.index.toDouble();
          return Stack(
            children: [
              // Sliding indicator
              Align(
                alignment: Alignment.lerp(
                  Alignment.centerLeft,
                  Alignment.centerRight,
                  t,
                )!,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6a11cb), Color(0xFF2575fc)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2575fc).withOpacity(0.5),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Labels
              Row(
                children: [
                  _TabItem(
                    icon: Icons.phone_android_rounded,
                    label: 'Device',
                    selected: controller.index == 0,
                    onTap: () => controller.animateTo(0),
                  ),
                  _TabItem(
                    icon: Icons.cloud_queue_rounded,
                    label: 'Online',
                    selected: controller.index == 1,
                    onTap: () => controller.animateTo(1),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  icon,
                  key: ValueKey('${icon.codePoint}_$selected'),
                  size: 16,
                  color: selected ? Colors.white : Colors.white60,
                ),
              ),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : Colors.white60,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

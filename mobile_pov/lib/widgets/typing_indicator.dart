import 'package:flutter/material.dart';

class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFFEDE7F6),
              child: Icon(
                Icons.smart_toy_outlined,
                size: 18,
                color: Color(0xFF6A1FB8),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(color: const Color(0xFFEDE7F6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(3, (index) {
                  final start = index * 0.2;
                  final animation = Tween<double>(begin: 0.25, end: 1).animate(
                    CurvedAnimation(
                      parent: _controller,
                      curve: Interval(
                        start,
                        start + 0.55,
                        curve: Curves.easeInOut,
                      ),
                    ),
                  );
                  return FadeTransition(
                    opacity: animation,
                    child: Container(
                      width: 7,
                      height: 7,
                      margin: EdgeInsets.only(right: index == 2 ? 0 : 5),
                      decoration: const BoxDecoration(
                        color: Color(0xFF6A1FB8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

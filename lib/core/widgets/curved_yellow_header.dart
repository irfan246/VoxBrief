import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/responsive.dart';

/// Curved pastel-yellow header cached in a RepaintBoundary for 60fps+ scrolling.
class CurvedYellowHeader extends StatelessWidget {
  const CurvedYellowHeader({
    super.key,
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final effectiveHeight = height + (topPadding > 24 ? topPadding - 24 : 0);

    return RepaintBoundary(
      child: ClipPath(
        clipper: const _BottomArcClipper(),
        child: Container(
          width: double.infinity,
          height: effectiveHeight,
          color: AppTheme.pastelYellow,
          child: SafeArea(
            bottom: false,
            child: Responsive.constrain(
              context: context,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomArcClipper extends CustomClipper<Path> {
  const _BottomArcClipper();

  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 32)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + 16,
        size.width,
        size.height - 32,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

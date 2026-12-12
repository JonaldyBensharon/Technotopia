import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/game_session.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';
import 'session_status_bar.dart';

// Memburamkan dan menggelapkan layar
// Dipakai saat kotak dialog validasi terbuka
class DialogShade extends StatelessWidget {
  const DialogShade({
    super.key,
    required this.listenable,
    required this.child,
    this.holeKeys = const [],
  });

  final ValueListenable<bool> listenable;
  final Widget child;

  // Widget berbentuk pill yang tetap terlihat jelas
  final List<GlobalKey> holeKeys;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      child: child,
      builder: (context, isOpen, child) => Stack(
        fit: StackFit.expand,
        children: [
          child!,
          if (isOpen)
            Positioned.fill(
              child: Builder(
                builder: (areaContext) => ClipPath(
                  clipper: _HoleClipper(areaContext, holeKeys),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Area penuh dengan lubang berbentuk pill tepat pada posisi setiap widget
class _HoleClipper extends CustomClipper<Path> {
  _HoleClipper(this.areaContext, this.holeKeys);

  final BuildContext areaContext;
  final List<GlobalKey> holeKeys;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);

    final area = areaContext.findRenderObject();
    if (area is! RenderBox || !area.attached) return path;

    for (final key in holeKeys) {
      final hole = key.currentContext?.findRenderObject();
      if (hole is RenderBox && hole.attached && hole.hasSize) {
        final rect =
            hole.localToGlobal(Offset.zero, ancestor: area) & hole.size;
        path.addRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
        );
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => true;
}

// Indikator proses di tengah layar yang diburamkan
class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return AbsorbPointer(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.35),
          child: Center(
            child: GamePanel(
              padding: EdgeInsets.symmetric(
                horizontal: r.dp(28),
                vertical: r.dp(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: r.dp(44),
                    child: CircularProgressIndicator(
                      strokeWidth: r.dp(4),
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: r.dp(14)),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Kerangka layar sesi
// area yang dapat di-scroll dengan lebar konten terbatas
// kepala layar
// baris status (timer dan putaran)
// isi layar.
class SessionFrame extends StatefulWidget {
  const SessionFrame({
    super.key,
    required this.session,
    required this.header,
    required this.statusBar,
    required this.children,
    this.busyLabel,
  });

  final GameSession session;
  final Widget header;
  final SessionStatusBar statusBar;

  // Isi layar
  // Spacer pertama (langsung di daftar ini) memisahkan konten atas
  // dan bagian bawah (tombol aksi) yang selalu menempel di dasar layar
  final List<Widget> children;

  // Tidak null: indikator proses ditampilkan di atas seluruh layar
  final String? busyLabel;

  @override
  State<SessionFrame> createState() => _SessionFrameState();
}

class _SessionFrameState extends State<SessionFrame> {
  final GlobalKey _timerKey = GlobalKey();
  final GlobalKey _roundKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.session.dialogOpen.addListener(_hideSnackBarForDialog);
  }

  @override
  void dispose() {
    widget.session.dialogOpen.removeListener(_hideSnackBarForDialog);
    super.dispose();
  }

  // Snackbar berada di atas lapisan buram sehingga ditutup saat dialog terbuka
  void _hideSnackBarForDialog() {
    if (mounted && widget.session.dialogOpen.value) {
      ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(16);
    final topPadding = r.dp(8);
    final bottomPadding = r.dp(12);
    final busyLabel = widget.busyLabel;

    // Spacer pertama menandai batas konten atas dan konten bawah
    final spacerIndex = widget.children.indexWhere((child) => child is Spacer);
    final topChildren = spacerIndex < 0
        ? widget.children
        : widget.children.sublist(0, spacerIndex);
    final bottomChildren = spacerIndex < 0
        ? const <Widget>[]
        : widget.children.sublist(spacerIndex + 1);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DialogShade(
            listenable: widget.session.dialogOpen,
            holeKeys: [_timerKey, _roundKey],
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final contentWidth = math.max(
                    0.0,
                    math.min(
                      constraints.maxWidth - horizontalPadding * 2,
                      r.maxContentWidth,
                    ),
                  );
                  final minContentHeight = math.max(
                    0.0,
                    constraints.maxHeight - topPadding - bottomPadding,
                  );

                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      topPadding,
                      horizontalPadding,
                      bottomPadding,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: contentWidth,
                        child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: minContentHeight),
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  widget.header,
                                  SizedBox(height: r.dp(6)),
                                  widget.statusBar
                                      .withPillKeys(_timerKey, _roundKey),
                                  SizedBox(height: r.dp(12)),
                                  ...topChildren,
                                ],
                              ),
                              if (bottomChildren.isNotEmpty)
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: bottomChildren,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (busyLabel != null) _BusyOverlay(label: busyLabel),
        ],
      ),
    );
  }
}
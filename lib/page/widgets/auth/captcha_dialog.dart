import 'dart:math';
import 'package:flutter/material.dart';
import 'package:medifinder/page/widgets/auth/auth_widgets.dart';
import 'package:medifinder/theme/app_ui.dart';

/// Widget CAPTCHA yang tampil langsung menempel di formulir (Inline).
class InlineCaptcha extends StatefulWidget {
  const InlineCaptcha({
    super.key,
    required this.onVerified,
    this.hasError = false,
  });

  final ValueChanged<bool> onVerified;
  final bool hasError;

  @override
  State<InlineCaptcha> createState() => _InlineCaptchaState();
}

class _InlineCaptchaState extends State<InlineCaptcha> {
  final _random = Random();

  static const double _boardHeight = 125.0;
  static const double _pieceSize = 42.0;
  static const double _tolerance = 8.0;

  double _boardWidth = 280.0;
  double _targetX = 120.0;
  double _targetY = 30.0;
  double _currentX = 0.0;

  bool _isSuccess = false;
  bool _isError = false;
  bool _initialized = false;
  String _statusText = 'Geser tombol ke kanan untuk mencocokkan puzzle';

  void _generateNewPuzzle(double width) {
    _boardWidth = width;
    final maxX = (_boardWidth - _pieceSize - 60.0).clamp(60.0, 500.0);
    final minX = 70.0;
    final calculatedTargetX = minX + _random.nextDouble() * ((maxX - minX).clamp(10.0, 400.0));
    final calculatedTargetY = 15.0 + _random.nextDouble() * (_boardHeight - _pieceSize - 25.0);

    setState(() {
      _targetX = calculatedTargetX;
      _targetY = calculatedTargetY;
      _currentX = 0.0;
      _isError = false;
      _isSuccess = false;
      _statusText = 'Geser tombol ke kanan untuk mencocokkan puzzle';
    });
    widget.onVerified(false);
  }

  void _onSlideEnd() {
    if (_isSuccess) return;

    final diff = (_currentX - _targetX).abs();
    if (diff <= _tolerance) {
      setState(() {
        _isSuccess = true;
        _isError = false;
        _currentX = _targetX;
        _statusText = 'Verifikasi Berhasil!';
      });
      widget.onVerified(true);
    } else {
      setState(() {
        _isError = true;
        _statusText = 'Posisi belum pas, silakan coba lagi';
      });

      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted && !_isSuccess) {
          _generateNewPuzzle(_boardWidth);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppUi.colors(context);

    // Tampilan jika sudah berhasil terverifikasi (Clean Success Badge)
    if (_isSuccess) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF4CAF50),
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF2E7D32),
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verifikasi Keamanan Berhasil',
                    style: AuthDesign.text(
                      13,
                      weight: FontWeight.w700,
                      color: const Color(0xFF1B5E20),
                    ),
                  ),
                  Text(
                    'Terverifikasi sebagai manusia (Bukan Robot)',
                    style: AuthDesign.text(
                      11,
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => _generateNewPuzzle(_boardWidth),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.refresh_rounded,
                  color: colors.secondary,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Tampilan kotak CAPTCHA aktif
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        if (!_initialized || (_boardWidth != availableWidth && availableWidth > 50)) {
          _initialized = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _generateNewPuzzle(availableWidth);
          });
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.muted.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.hasError
                  ? AuthDesign.error
                  : (_isError
                      ? AuthDesign.error
                      : colors.line),
              width: widget.hasError || _isError ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AuthDesign.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.security_rounded,
                      color: AuthDesign.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verifikasi Keamanan',
                          style: AuthDesign.text(
                            13,
                            weight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                        Text(
                          'Geser puzzle untuk melanjutkan',
                          style: AuthDesign.text(
                            11,
                            color: colors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh_rounded, color: colors.secondary, size: 20),
                    onPressed: () => _generateNewPuzzle(availableWidth),
                    tooltip: 'Acak Ulang Puzzle',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Canvas Puzzle
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: availableWidth,
                  height: _boardHeight,
                  child: Stack(
                    children: [
                      // Background canvas
                      Container(
                        width: availableWidth,
                        height: _boardHeight,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0F756B),
                              Color(0xFF1B4D3E),
                              Color(0xFF063A34),
                            ],
                          ),
                        ),
                        child: CustomPaint(
                          painter: _PuzzleGridPainter(),
                        ),
                      ),

                      // Target slot
                      Positioned(
                        key: const ValueKey('captcha-target'),
                        left: _targetX,
                        top: _targetY,
                        child: Container(
                          width: _pieceSize,
                          height: _pieceSize,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(1, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              Icons.fit_screen_rounded,
                              size: 16,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      ),

                      // Movable piece
                      Positioned(
                        left: _currentX,
                        top: _targetY,
                        child: Container(
                          width: _pieceSize,
                          height: _pieceSize,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _isSuccess
                                    ? const Color(0xFF10B981)
                                    : (_isError
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFF5EEAD4)),
                                _isSuccess
                                    ? const Color(0xFF059669)
                                    : (_isError
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF0F756B)),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 6,
                                offset: const Offset(2, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              _isSuccess
                                  ? Icons.check_rounded
                                  : (_isError
                                      ? Icons.close_rounded
                                      : Icons.extension_rounded),
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Status text
              Text(
                _statusText,
                textAlign: TextAlign.center,
                style: AuthDesign.text(
                  11,
                  weight: FontWeight.w600,
                  color: _isSuccess
                      ? const Color(0xFF059669)
                      : (_isError ? AuthDesign.error : colors.secondary),
                ),
              ),
              const SizedBox(height: 8),

              // Slider Track
              Container(
                width: availableWidth,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _isSuccess
                        ? const Color(0xFF10B981)
                        : (_isError ? AuthDesign.error : colors.line),
                    width: 1.2,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Highlight fill
                    Container(
                      width: _currentX + _pieceSize,
                      decoration: BoxDecoration(
                        color: _isSuccess
                            ? const Color(0xFF10B981).withValues(alpha: 0.25)
                            : AuthDesign.primary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),

                    // Guide label
                    Center(
                      child: Text(
                        _isSuccess ? 'Terverifikasi' : 'Geser panah ke kanan >>',
                        style: AuthDesign.text(
                          12,
                          weight: FontWeight.w600,
                          color: _isSuccess
                              ? const Color(0xFF059669)
                              : colors.secondary.withValues(alpha: 0.7),
                        ),
                      ),
                    ),

                    // Draggable handle
                    Positioned(
                      left: _currentX,
                      child: GestureDetector(
                        key: const ValueKey('captcha-handle'),
                        onHorizontalDragUpdate: _isSuccess
                            ? null
                            : (details) {
                                setState(() {
                                  _currentX = (_currentX + details.delta.dx)
                                      .clamp(0.0, availableWidth - _pieceSize);
                                  _isError = false;
                                });
                              },
                        onHorizontalDragEnd: _isSuccess ? null : (_) => _onSlideEnd(),
                        child: Container(
                          width: _pieceSize,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _isSuccess
                                ? const Color(0xFF10B981)
                                : (_isError
                                    ? AuthDesign.error
                                    : AuthDesign.primary),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(1, 2),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Menampilkan dialog slider puzzle captcha untuk verifikasi keamanan (opsi dialog/popup).
Future<bool> showSliderCaptchaDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const SliderCaptchaDialog(),
  );
  return result ?? false;
}

class SliderCaptchaDialog extends StatefulWidget {
  const SliderCaptchaDialog({super.key});

  @override
  State<SliderCaptchaDialog> createState() => _SliderCaptchaDialogState();
}

class _SliderCaptchaDialogState extends State<SliderCaptchaDialog> {
  final _random = Random();

  static const double _boardWidth = 270.0;
  static const double _boardHeight = 140.0;
  static const double _pieceSize = 44.0;
  static const double _tolerance = 8.0;

  late double _targetX;
  late double _targetY;
  double _currentX = 0.0;

  bool _isSuccess = false;
  bool _isError = false;
  String _statusText = 'Geser tombol ke kanan untuk mencocokkan puzzle';

  @override
  void initState() {
    super.initState();
    _generateNewPuzzle();
  }

  void _generateNewPuzzle() {
    setState(() {
      _targetX = 85.0 + _random.nextDouble() * (_boardWidth - _pieceSize - 100.0);
      _targetY = 20.0 + _random.nextDouble() * (_boardHeight - _pieceSize - 35.0);
      _currentX = 0.0;
      _isError = false;
      _isSuccess = false;
      _statusText = 'Geser tombol ke kanan untuk mencocokkan puzzle';
    });
  }

  void _onSlideEnd() {
    if (_isSuccess) return;

    final diff = (_currentX - _targetX).abs();
    if (diff <= _tolerance) {
      setState(() {
        _isSuccess = true;
        _isError = false;
        _currentX = _targetX;
        _statusText = 'Verifikasi Berhasil!';
      });

      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) Navigator.of(context).pop(true);
      });
    } else {
      setState(() {
        _isError = true;
        _statusText = 'Posisi belum pas, silakan coba lagi';
      });

      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted && !_isSuccess) {
          _generateNewPuzzle();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppUi.colors(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AuthDesign.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AuthDesign.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verifikasi Keamanan',
                        style: AuthDesign.text(
                          16,
                          weight: FontWeight.w700,
                          color: colors.primaryText,
                        ),
                      ),
                      Text(
                        'Buktikan bahwa Anda bukan robot',
                        style: AuthDesign.text(
                          12,
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: colors.secondary, size: 22),
                  onPressed: () => Navigator.of(context).pop(false),
                  tooltip: 'Tutup',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Puzzle Canvas Box
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: _boardWidth,
                  height: _boardHeight,
                  child: Stack(
                    children: [
                      // Latar Belakang Puzzle
                      Container(
                        width: _boardWidth,
                        height: _boardHeight,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0F756B),
                              Color(0xFF1B4D3E),
                              Color(0xFF063A34),
                            ],
                          ),
                        ),
                        child: CustomPaint(
                          painter: _PuzzleGridPainter(),
                        ),
                      ),

                      // Kotak Lubang Target (Slot)
                      Positioned(
                        key: const ValueKey('captcha-target'),
                        left: _targetX,
                        top: _targetY,
                        child: Container(
                          width: _pieceSize,
                          height: _pieceSize,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(1, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              Icons.fit_screen_rounded,
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      ),

                      // Potongan Puzzle Bergerak
                      Positioned(
                        left: _currentX,
                        top: _targetY,
                        child: Container(
                          width: _pieceSize,
                          height: _pieceSize,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _isSuccess
                                    ? const Color(0xFF10B981)
                                    : (_isError
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFF5EEAD4)),
                                _isSuccess
                                    ? const Color(0xFF059669)
                                    : (_isError
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF0F756B)),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 8,
                                offset: const Offset(2, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              _isSuccess
                                  ? Icons.check_rounded
                                  : (_isError
                                      ? Icons.close_rounded
                                      : Icons.extension_rounded),
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                      // Tombol Refresh Acak Puzzle
                      Positioned(
                        right: 8,
                        top: 8,
                        child: InkWell(
                          onTap: _isSuccess ? null : _generateNewPuzzle,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.refresh_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Status Keterangan
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: AuthDesign.text(
                12,
                weight: FontWeight.w600,
                color: _isSuccess
                    ? const Color(0xFF059669)
                    : (_isError ? AuthDesign.error : colors.secondary),
              ),
            ),
            const SizedBox(height: 10),

            // Slider Bar Penggeser (GestureDetector Native)
            Center(
              child: Container(
                width: _boardWidth,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _isSuccess
                        ? const Color(0xFF10B981)
                        : (_isError ? AuthDesign.error : colors.line),
                    width: 1.2,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Highlight warna saat digeser
                    Container(
                      width: _currentX + _pieceSize,
                      decoration: BoxDecoration(
                        color: _isSuccess
                            ? const Color(0xFF10B981).withValues(alpha: 0.25)
                            : AuthDesign.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),

                    // Teks panduan
                    Center(
                      child: Text(
                        _isSuccess ? 'Terverifikasi' : 'Geser panah ke kanan >>',
                        style: AuthDesign.text(
                          12,
                          weight: FontWeight.w600,
                          color: _isSuccess
                              ? const Color(0xFF059669)
                              : colors.secondary.withValues(alpha: 0.7),
                        ),
                      ),
                    ),

                    // Handle Penggeser Interaktif
                    Positioned(
                      left: _currentX,
                      child: GestureDetector(
                        key: const ValueKey('captcha-handle'),
                        onHorizontalDragUpdate: _isSuccess
                            ? null
                            : (details) {
                                setState(() {
                                  _currentX = (_currentX + details.delta.dx)
                                      .clamp(0.0, _boardWidth - _pieceSize);
                                  _isError = false;
                                });
                              },
                        onHorizontalDragEnd: _isSuccess ? null : (_) => _onSlideEnd(),
                        child: Container(
                          width: _pieceSize,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _isSuccess
                                ? const Color(0xFF10B981)
                                : (_isError
                                    ? AuthDesign.error
                                    : AuthDesign.primary),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 4,
                                offset: const Offset(1, 2),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PuzzleGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    const spacing = 18.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final accentPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.5), 45, accentPaint);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.7), 60, accentPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

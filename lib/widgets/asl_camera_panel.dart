import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/app_settings_store.dart';
import '../services/asl_camera_controller.dart';
import '../utils/app_colors.dart';

class AslCameraPanel extends StatefulWidget {
  final AslCameraController controller;
  final bool compact;
  final double? captionFontSize;
  final VoidCallback? onSendPhrase;
  final bool showControls;
  final bool minimalControls;

  const AslCameraPanel({
    super.key,
    required this.controller,
    this.compact = false,
    this.captionFontSize,
    this.onSendPhrase,
    this.showControls = true,
    this.minimalControls = false,
  });

  @override
  State<AslCameraPanel> createState() => _AslCameraPanelState();
}

class _AslCameraPanelState extends State<AslCameraPanel> {
  final AppSettingsStore _settings = AppSettingsStore.instance;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _settings.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _settings.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    if (controller.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            controller.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
      );
    }

    if (!controller.isReady || controller.cameraController == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryLight),
      );
    }

    final captionSize = widget.captionFontSize ??
        (widget.compact ? 22.0 : 28.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller.cameraController!),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              widget.compact ? 10 : 16,
              widget.compact ? 10 : 16,
              widget.compact ? 10 : 16,
              widget.compact ? 12 : 20,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.darkBg.withValues(alpha: 0.95),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCaptionBox(controller, captionSize),
                if (widget.compact) ...[
                  const SizedBox(height: 8),
                  _buildCompactPreview(controller),
                ] else ...[
                  const SizedBox(height: 12),
                  _buildPreviewRow(controller),
                ],
                if (widget.showControls) ...[
                  SizedBox(height: widget.compact ? 8 : 12),
                  _buildControls(controller),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCaptionBox(AslCameraController controller, double fontSize) {
    final isLowConfidence = _isLowConfidence(controller.debugConfidence);

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: widget.compact ? 52 : 72),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        controller.confirmedText.isEmpty
            ? 'Your signs will appear here...'
            : controller.confirmedText,
        style: TextStyle(
          color: controller.confirmedText.isEmpty
              ? Colors.white54
              : Colors.white,
          fontSize: fontSize,
          fontWeight: isLowConfidence ? FontWeight.w500 : FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildCompactPreview(AslCameraController controller) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.previewHint,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: controller.holdProgress,
                  minHeight: 4,
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    controller.holdProgress >= 1.0
                        ? AppColors.success
                        : AppColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: controller.previewLetter.isEmpty
                  ? Colors.white24
                  : AppColors.primaryLight,
              width: 2,
            ),
          ),
          child: Text(
            controller.previewLetter.isEmpty ? '?' : controller.previewLetter,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewRow(AslCameraController controller) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.previewHint,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: controller.holdProgress,
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      controller.holdProgress >= 1.0
                          ? AppColors.success
                          : AppColors.primaryLight,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: controller.previewLetter.isEmpty
                    ? Colors.white24
                    : AppColors.primaryLight,
                width: 2,
              ),
            ),
            child: Text(
              controller.previewLetter.isEmpty ? '?' : controller.previewLetter,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(AslCameraController controller) {
    if (widget.minimalControls) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _iconControl(Icons.space_bar, controller.addSpace),
          _iconControl(Icons.backspace_outlined, controller.deleteLast),
          if (widget.onSendPhrase != null)
            _iconControl(
              Icons.send_rounded,
              widget.onSendPhrase!,
              color: AppColors.success,
            ),
        ],
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _actionChip('Space', Icons.space_bar, controller.addSpace),
        _actionChip('Delete', Icons.backspace_outlined, controller.deleteLast),
        if (widget.onSendPhrase != null)
          _actionChip('Send', Icons.send_rounded, widget.onSendPhrase!,
              color: AppColors.success),
      ],
    );
  }

  Widget _iconControl(IconData icon, VoidCallback onPressed, {Color? color}) {
    return SizedBox(
      width: 40,
      height: 36,
      child: IconButton.filled(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        style: IconButton.styleFrom(
          backgroundColor: color ?? AppColors.primary,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _actionChip(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    Color? color,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  bool _isLowConfidence(String confidence) {
    final value = double.tryParse(confidence.replaceAll('%', '').trim());
    return value != null && value < 50;
  }
}

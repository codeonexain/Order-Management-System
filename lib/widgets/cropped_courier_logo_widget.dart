import 'package:flutter/material.dart';
import 'courier_logo_widget.dart';

/// Widget to crop a fixed number of pixels from the left of the logo image.
class CroppedCourierLogoWidget extends StatelessWidget {
  final String? pngUrl;
  final String? courierId;
  final String? accountTitle;
  final double width;
  final double height;
  final BoxFit fit;
  final double leftCrop;

  const CroppedCourierLogoWidget({
    Key? key,
    this.pngUrl,
    this.courierId,
    this.accountTitle,
    this.width = 80,
    this.height = 32,
    this.fit = BoxFit.contain,
    this.leftCrop = 2, // Default crop 2px from left
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionalTranslation(
          translation: Offset(-leftCrop / width, 0),
          child: SizedBox(
            width: width + leftCrop,
            height: height,
            child: CourierLogoWidget(
              pngUrl: pngUrl,
              courierId: courierId,
              accountTitle: accountTitle,
              width: width + leftCrop,
              height: height,
              fit: fit,
            ),
          ),
        ),
      ),
    );
  }
}

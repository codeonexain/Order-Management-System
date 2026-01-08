import 'package:flutter/material.dart';
import '../config/api_config.dart';

class CourierLogoWidget extends StatelessWidget {
  final String? logoUrl;
  final String? pngUrl;
  final String? courierId;
  final String? accountTitle;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget? fallbackWidget;

  const CourierLogoWidget({
    Key? key,
    this.logoUrl,
    this.pngUrl,
    this.courierId,
    this.accountTitle,
    this.width = 60,
    this.height = 40,
    this.fit = BoxFit.contain,
    this.fallbackWidget,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.transparent, width: 0.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    
    if (pngUrl == null || pngUrl!.isEmpty) {
      return _buildFallback();
    }

    
    String? actualPngUrl = pngUrl;
    final String pngBaseUrl = ApiConfig.assetPngBaseUrl;

    if (pngUrl != null && !pngUrl!.startsWith('http')) {
      
      if (accountTitle?.toLowerCase().trim() == 'managed' && courierId != null) {
        final intCourierId = int.tryParse(courierId!) ?? 0;
        actualPngUrl = '${pngBaseUrl}prefered-logo-$intCourierId.png';
      } else {
        
        actualPngUrl = '${pngBaseUrl}${Uri.encodeComponent(pngUrl!.trim())}.png';
      }
    }

    return actualPngUrl!.startsWith('assets/')
        ? Image.asset(
            actualPngUrl!,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            width: width,
            height: height,
            errorBuilder: (context, error, stackTrace) {
              return _buildFallback();
            },
          )
        : Image.network(
            actualPngUrl!,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            width: width,
            height: height,
            color: null,
            colorBlendMode: null,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return _buildLoadingPlaceholder();
            },
            errorBuilder: (context, error, stackTrace) {
              return _buildFallback();
            },
          );
  }

  Widget _buildLoadingPlaceholder() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.grey[400]!),
          ),
        ),
      ),
    );
  }

  Widget _buildFallback() {
    if (fallbackWidget != null) {
      return SizedBox(
        width: width,
        height: height,
        child: fallbackWidget!,
      );
    }
    
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Icon(
          Icons.local_shipping,
          color: Colors.grey.shade600,
          size: width * 0.4,
        ),
      ),
    );
  }
} 
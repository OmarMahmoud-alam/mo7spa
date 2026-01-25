import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class CachedImageWidget extends StatelessWidget {
  const CachedImageWidget({
    required this.imageUrl,
    this.colorFilter,
    this.radius = 0,
    this.borderRadius,
    this.width,
    this.height,
    this.color,
    this.loadingColor,
    super.key,
    this.errorwidget,
  });

  final Color? loadingColor;

  final String imageUrl;
  final ColorFilter? colorFilter;
  final double radius;
  final BorderRadiusGeometry? borderRadius;
  final double? width;
  final double? height;
  final Color? color;
  final Widget? errorwidget;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      imageBuilder: (context, imageProvider) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius ?? BorderRadius.circular(radius),
          color: color,
          image: DecorationImage(
            image: imageProvider,
            fit: BoxFit.cover,
            colorFilter: colorFilter,
          ),
        ),
      ),
      progressIndicatorBuilder: (context, url, downloadProgress) => Container(
        alignment: Alignment.center,
        width: width ?? 15 - 10,
        height: height ?? 15 - 10,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: loadingColor,
        ),
        child: CircularProgressIndicator(
          value: downloadProgress.progress,
          strokeWidth: 2,
        ),
      ),
      errorWidget: (context, url, error) => Container(
        alignment: Alignment.center,
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: Colors.grey[200],
        ),
        child:
            errorwidget ??
            Icon(Icons.error, color: color ?? Theme.of(context).primaryColor),
      ),
    );
  }
}

class CachedImageCircleWidget extends StatelessWidget {
  const CachedImageCircleWidget({
    required this.imageUrl,
    this.colorFilter,
    this.radius = 0,
    this.borderRadius,
    this.color,
    super.key,
    this.loadingColor,
    this.errorwidget,
  });

  final String imageUrl;
  final ColorFilter? colorFilter;
  final double radius;
  final BorderRadiusGeometry? borderRadius;
  final Widget? errorwidget;

  final Color? color;

  final Color? loadingColor;

  @override
  Widget build(BuildContext context) {
    return CachedImageWidget(
      imageUrl: imageUrl,
      colorFilter: colorFilter,
      radius: radius,
      width: radius * 2,
      height: radius * 2,
      color: color,
      loadingColor: loadingColor,
      errorwidget: errorwidget,
    );
  }
}

/*
class CachedImageCircleWidget extends StatelessWidget {
  const CachedImageCircleWidget({
    required this.imageUrl,
    this.colorFilter,
    required this.radius,
    this.color,
    super.key,
  });

  final String imageUrl;
  final ColorFilter? colorFilter;
  final double radius;

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      imageBuilder: (context, imageProvider) => Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: color,
          image: DecorationImage(
            image: imageProvider,
            fit: BoxFit.cover,
            colorFilter: colorFilter,
          ),
        ),
      ),
      progressIndicatorBuilder: (context, url, downloadProgress) => Container(
        alignment: Alignment.center,
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: color,
        ),
        child: CircularProgressIndicator(
          value: downloadProgress.progress,
          strokeWidth: 2,
        ),
      ),
      errorWidget: (context, url, error) => Container(
        alignment: Alignment.center,
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: Colors.grey[200],
        ),
        child: Icon(
          Icons.error,
          color: color ?? Theme.of(context).primaryColor,
        ),
      ),
    );
  }
}
*/

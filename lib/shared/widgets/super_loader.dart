import 'package:flutter/material.dart';

class SuperLoader extends StatelessWidget {
  const SuperLoader({this.color, this.size, super.key});

  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

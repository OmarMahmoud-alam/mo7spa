import 'package:flutter/material.dart';

class SuperFittedBox extends FittedBox {
  const SuperFittedBox({
    super.key,
    super.fit = BoxFit.scaleDown,
    super.alignment,
    super.clipBehavior,
    super.child,
  });
}

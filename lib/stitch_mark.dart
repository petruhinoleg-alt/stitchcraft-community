import 'identity.dart';

import 'package:flutter/widgets.dart';

class StitchMark extends StatelessWidget {
  const StitchMark({super.key, this.size = 36});
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 10 / 36),
    child: Image.asset(Identity.mark, width: size, excludeFromSemantics: true),
  );
}


import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

class SBH100 extends StatelessWidget {
  /// SizedBox with Height 100
  const SBH100({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 100.h);
  }
}

class SBH70 extends StatelessWidget {
  /// SizedBox with Height 70
  const SBH70({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 70.h);
  }
}

class SBH60 extends StatelessWidget {
  /// SizedBox with Height 60
  const SBH60({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 60.h);
  }
}

class SBH55 extends StatelessWidget {
  /// SizedBox with Height 55
  const SBH55({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 55.h);
  }
}

class SBH50 extends StatelessWidget {
  /// SizedBox with Height 50
  const SBH50({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 50.h);
  }
}

class SBH40 extends StatelessWidget {
  /// SizedBox with Height 40
  const SBH40({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 40.h);
  }
}

class SBH35 extends StatelessWidget {
  /// SizedBox with Height 35
  const SBH35({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 35.h);
  }
}

class SBH32 extends StatelessWidget {
  /// SizedBox with Height 32
  const SBH32({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 32.h);
  }
}

class SBH30 extends StatelessWidget {
  /// SizedBox with Height 30
  const SBH30({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 30.h);
  }
}

class SBH25 extends StatelessWidget {
  /// SizedBox with Height 25
  const SBH25({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 25.h);
  }
}

class SBH20 extends StatelessWidget {
  /// SizedBox with Height 20
  const SBH20({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 20.h);
  }
}

class SBH15 extends StatelessWidget {
  /// SizedBox with Height 15
  const SBH15({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 15.h);
  }
}

class SBH10 extends StatelessWidget {
  /// SizedBox with Height 10
  const SBH10({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 10.h);
  }
}

class SBH7 extends StatelessWidget {
  /// SizedBox with Height 7
  const SBH7({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 7.h);
  }
}

class SBH5 extends StatelessWidget {
  /// SizedBox with Height 5
  const SBH5({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 5.h);
  }
}

class SBH2 extends StatelessWidget {
  /// SizedBox with Height 2
  const SBH2({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 2.h);
  }
}

class SBW2 extends StatelessWidget {
  /// SizedBox with Width 2
  const SBW2({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 2.w);
  }
}

class SBW5 extends StatelessWidget {
  /// SizedBox with Width 5
  const SBW5({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 5.w);
  }
}

class SBW10 extends StatelessWidget {
  /// SizedBox with Width 10
  const SBW10({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 10.w);
  }
}

class SBW15 extends StatelessWidget {
  /// SizedBox with Width 15
  const SBW15({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 15.w);
  }
}

class SBW20 extends StatelessWidget {
  /// SizedBox with Width 20
  const SBW20({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 20.w);
  }
}

class SBShrink extends StatelessWidget {
  /// Empty SizedBox
  const SBShrink({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class SBBox extends StatelessWidget {
  /// SizedBox with custom width, height, and child
  const SBBox({
    super.key,
    this.width,
    this.height,
    this.child,
  });

  final double? width;
  final double? height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: child,
    );
  }
}

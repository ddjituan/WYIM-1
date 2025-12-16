import 'package:flutter/material.dart';

class LicensePreviewPage extends StatefulWidget {
  const LicensePreviewPage({Key? key}) : super(key: key);

  @override
  State<LicensePreviewPage> createState() => _LicensePreviewPageState();
}

class _LicensePreviewPageState extends State<LicensePreviewPage>
    with SingleTickerProviderStateMixin {
  late final TransformationController _controller;
  double _currentScale = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = TransformationController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTap(TapDownDetails details) {
    // Toggle between base scale and a closer look.
    const double zoomInScale = 2.5;
    final bool zoomedIn = _currentScale > 1.0;
    final double nextScale = zoomedIn ? 1.0 : zoomInScale;

    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset tapPos = box.globalToLocal(details.globalPosition);
    final Matrix4 matrix = Matrix4.identity()
      ..translate(-tapPos.dx * (nextScale - 1), -tapPos.dy * (nextScale - 1))
      ..scale(nextScale);

    setState(() {
      _currentScale = nextScale;
      _controller.value = matrix;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              '证照信息',
              style: TextStyle(
                fontSize: 17,
                color: Color(0xFF333333),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 2),
            Text(
              '此页面由企业微信提供',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF999999),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.white,
      body: GestureDetector(
        onTapDown: _handleDoubleTap,
        child: Column(
          children: [
            InteractiveViewer(
              transformationController: _controller,
              panEnabled: true,
              minScale: 1.0,
              maxScale: 4.0,
              child: Image.asset(
                'assets/license/license.jpeg',
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(
              height: 20,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '以上证照信息，根据国家相关法律法规要求对主体营业执照等信息进行公示，相关信息均由主体自行申报填写。如需进一步核实，请联系当地市场监督管理部门。',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

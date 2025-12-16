import 'package:flutter/material.dart';

class LicensePreviewPage extends StatelessWidget {
  const LicensePreviewPage({Key? key}) : super(key: key);

  void _openImagePreview(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LicenseImagePreviewPage()),
    );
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
        onTap: () => _openImagePreview(context),
        child: Column(
          children: [
            Image.asset(
              'assets/license/license.jpeg',
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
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

class LicenseImagePreviewPage extends StatefulWidget {
  const LicenseImagePreviewPage({Key? key}) : super(key: key);

  @override
  State<LicenseImagePreviewPage> createState() =>
      _LicenseImagePreviewPageState();
}

class _LicenseImagePreviewPageState extends State<LicenseImagePreviewPage> {
  late final TransformationController _controller;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: InteractiveViewer(
            transformationController: _controller,
            scaleEnabled: true,
            panEnabled: true,
            minScale: 1.0,
            maxScale: 4.0,
            child: Image.asset(
              'assets/license/license.jpeg',
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

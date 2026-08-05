import 'package:common/enterprise_account.dart';
import 'package:flutter/material.dart';
import 'package:common/common.dart';

class LicensePreviewPage extends StatelessWidget {
  final EnterpriseAccount enterpriseAccount;
  const LicensePreviewPage({Key? key, required this.enterpriseAccount})
      : super(key: key);

  String get image {
    switch (enterpriseAccount.type) {
      case Enterprise.jd:
        return 'assets/license/license.jpeg';
      case Enterprise.dy:
        return 'assets/license/dy.jpeg';
      case Enterprise.tb:
        return 'assets/license/tb.jpeg';
      case Enterprise.tm:
        return 'assets/license/tm.jpeg';
      default:
        return 'assets/license/license.jpeg';
    }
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
      body: Column(
        children: [
          CommonImage.asset(
            image,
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
    );
  }
}

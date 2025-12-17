import 'package:common/enterprise_account.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

class EnterpriseInfoPage extends StatefulWidget {
  final EnterpriseAccount enterpriseAccount;
  const EnterpriseInfoPage({Key? key, required this.enterpriseAccount})
      : super(key: key);

  @override
  State<EnterpriseInfoPage> createState() => _EnterpriseInfoPageState();
}

class _EnterpriseInfoPageState extends State<EnterpriseInfoPage> {
  bool _scopeExpanded = false;

  List<String> serviceProvider = [
    '名冠天下',
    '杭州萝卜智能技术有限公司',
    '简单点科技',
    '京东超新星计划',
    '尘锋',
    '探马',
    '图样科技',
    '我辈科技',
    '上海驿氪信息科技有限公司',
    '零一裂变',
    '小裂变',
    '易汇众盟',
    '云中客',
    '联海',
    '有机云',
    '语鹦企服',
    '腾讯',
    '无码科技',
    '艾客',
    '获客宝营销软件',
    '夜莺科技',
    '北京齐蚁科技有限公司',
    '星耀裂变',
    '商羚',
    '群应用',
    '微盛企微管家',
    '北京中科在线',
    '未命名企业'
        '圈量',
    '汇数力量',
    '推宝科技',
    '圈量网络',
    '由创科技'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              '企业信息',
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
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeaderCard(),
              const SizedBox(height: 12),
              _buildSection(
                title: '认证信息',
                items: [
                  _InfoRow(
                      label: '企业简称',
                      value: widget.enterpriseAccount.enterprise),
                  _InfoRow(label: '企业全称', value: '北京京东叁佰陆拾度电子商务有限公司'),
                  _InfoRow(label: '经营类目', value: 'IT互联网-互联网平台'),
                ],
              ),
              const SizedBox(height: 12),
              _buildSection(
                title: '主体证件信息',
                items: [
                  const _InfoRow(
                      label: '统一社会信用代码', value: '9111030266052765XB'),
                  const _InfoRow(label: '企业类型', value: '有限责任公司(自然人投资或控股)'),
                  const _InfoRow(label: '企业成立日期', value: '2007年04月04日'),
                  const _InfoRow(label: '企业营业期限', value: '2027年04月03日'),
                  const _InfoRow(
                      label: '企业地址', value: '北京市北京市经济技术开发区科创十一街18号C座2层222室'),
                  _BusinessScopeRow(
                    label: '经营范围',
                    value:
                        ' 一般项目：机械设备销售；五金产品零售；五金产品批发；建筑材料销售；电子产品销售；文具用品零售；文具用品批发；照相机及器材销售；计算机软硬件及辅助设备零售；计算机软硬件及辅助设备批发；化妆品零售；化妆品批发；个人卫生用品销售；化工产品销售（不含许可类化工产品）；体育用品及器材零售；体育用品及器材批发；针纺织品销售；服装服饰零售；服装服饰批发；日用品销售；家具销售；珠宝首饰零售；珠宝首饰批发；第二类医疗器械销售；畜牧渔业饲料销售；新鲜水果零售；新鲜水果批发；新鲜蔬菜零售；新鲜蔬菜批发；工艺美术品及礼仪用品销售（象牙及其制品除外）；钟表销售；眼镜销售（不含隐形眼镜）；玩具销售；汽车零配件零售；汽车零配件批发；摩托车及零配件零售；摩托车及零配件批发；通讯设备销售；广告制作；广告发布；广告设计、代理；版权代理；技术服务、技术开发、技术咨询、技术交流、技术转让、技术推广；软件开发；普通机械设备安装服务；通用设备修理；家政服务；商务代理代办服务；国内货物运输代理；国际货物运输代理；地理遥感信息服务；成品油批发（不含危险化学品）；食品销售（仅销售预包装食品）；成人情趣用品销售（不含药品、医疗器械）。（除依法须经批准的项目外，凭营业执照依法自主开展经营活动）许可项目：互联网信息服务；网络文化经营；基础电信业务；第一类增值电信业务；第二类增值电信业务；道路货物运输（不含危险货物）；测绘服务。（依法须经批准的项目，经相关部门批准后方可开展经营活动，具体经营项目以相关部门批准文件或许可证件为准）（不得从事国家和本市产业政策禁止和限制类项目的经营活动。） ',
                    expanded: _scopeExpanded,
                    onExpand: () => setState(() => _scopeExpanded = true),
                  ),
                ],
              ),
              // _buildSection(title: '授权第三方服务商', items: [
              //   SizedBox(
              //     height: 12,
              //   ),
              //   GridView.builder(
              //     shrinkWrap: true,
              //     physics: const NeverScrollableScrollPhysics(),
              //     gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              //       crossAxisCount: 4,
              //       mainAxisSpacing: 2,
              //       crossAxisSpacing: 2,
              //       childAspectRatio: 1.8,
              //     ),
              //     padding: EdgeInsets.zero,
              //     itemCount: serviceProvider.length,
              //     itemBuilder: (context, index) {
              //       return Text(
              //         serviceProvider[index],
              //         style: TextStyle(
              //           fontSize: 14,
              //           color: Theme.of(context).primaryColor,
              //         ),
              //         textAlign: TextAlign.center,
              //       );
              //     },
              //   ),
              // ]),
              // _buildSection(title: '企业微信认证说明', items: [
              //   Padding(
              //     padding: const EdgeInsets.all(8.0),
              //     child: Text(
              //       '该企业于2025年05月06日完成企业微信认证，每年腾讯及第三方审核机构都将对其资料进行审核。企业微信认证是腾讯对企业微信主体所提交的主体信息、资质文件的真实性与合法性进行书面甄别与核实的过程。企业微信认证有效期为一年。企业微信是企业办公沟通、协作的平台，企业微信的所有行为并不因认证成功而具备真实性与合法性，敬请留意甄别。',
              //       style: TextStyle(
              //         color: Color(0xff666666),
              //       ),
              //     ),
              //   )
              // ])
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(
            widget.enterpriseAccount.enterprise,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xff333333),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F6EC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.verified,
                      size: 16,
                      color: Color(0xFF22C55E),
                    ),
                    SizedBox(width: 6),
                    Text(
                      '已认证',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF22C55E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> items}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 12,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (int i = 0; i < items.length; i++) ...[
            items[i],
            if (i != items.length - 1)
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: Color(0xFFEFF1F4),
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool multiline;

  const _InfoRow({
    Key? key,
    required this.label,
    required this.value,
    this.multiline = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final textStyle = const TextStyle(
      fontSize: 15,
      color: Color(0xff666666),
    );
    final valueStyle = const TextStyle(
      fontSize: 15,
      color: Colors.black,
      fontWeight: FontWeight.w500,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: textStyle,
            ),
          ),
          SizedBox(
            width: 20,
          ),
          Expanded(
            child: Text(
              value,
              style: valueStyle,
              maxLines: multiline ? null : 2,
              overflow:
                  multiline ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessScopeRow extends StatelessWidget {
  final String label;
  final String value;
  final bool expanded;
  final VoidCallback onExpand;

  const _BusinessScopeRow({
    Key? key,
    required this.label,
    required this.value,
    required this.expanded,
    required this.onExpand,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final labelStyle = const TextStyle(
      fontSize: 15,
      color: Color(0xff666666),
    );
    final valueStyle = const TextStyle(
      fontSize: 15,
      color: Colors.black,
      fontWeight: FontWeight.w400,
    );
    final expandStyle = TextStyle(
      fontSize: 15,
      color: Theme.of(context).primaryColor,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: labelStyle,
            ),
          ),
          SizedBox(
            width: 20,
          ),
          Expanded(
            child: expanded
                ? Text(
                    value,
                    style: valueStyle,
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      String textToDisplay = value.trim();

                      InlineSpan buildSpan(String text) {
                        return TextSpan(
                          children: [
                            TextSpan(text: text, style: valueStyle),
                            const TextSpan(
                                text: '... ',
                                style: TextStyle(color: Color(0xff666666))),
                            TextSpan(
                              text: '展开',
                              style: expandStyle,
                              recognizer: TapGestureRecognizer()
                                ..onTap = onExpand,
                            ),
                          ],
                        );
                      }

                      final painter = TextPainter(
                        text: buildSpan(textToDisplay),
                        maxLines: 3,
                        textDirection: TextDirection.ltr,
                        ellipsis: '',
                      );

                      painter.layout(maxWidth: constraints.maxWidth);

                      while (painter.didExceedMaxLines &&
                          textToDisplay.isNotEmpty) {
                        textToDisplay = textToDisplay.substring(
                            0, textToDisplay.length - 1);
                        painter.text = buildSpan(textToDisplay);
                        painter.layout(maxWidth: constraints.maxWidth);
                      }

                      return RichText(
                        text: buildSpan(textToDisplay),
                        maxLines: 3,
                        overflow: TextOverflow.clip,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

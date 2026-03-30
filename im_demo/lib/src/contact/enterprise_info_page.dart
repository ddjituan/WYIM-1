import 'package:common/enterprise_account.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

class EnterpriseInfoModel {
  const EnterpriseInfoModel({
    required this.fullName,
    required this.category,
    required this.creditCode,
    required this.companyType,
    required this.foundedDate,
    required this.validPeriod,
    required this.address,
    required this.scope,
  });

  final String fullName;
  final String category;
  final String creditCode;
  final String companyType;
  final String foundedDate;
  final String validPeriod;
  final String address;
  final String scope;

  static EnterpriseInfoModel jd() {
    return const EnterpriseInfoModel(
      fullName: '北京京东叁佰陆拾度电子商务有限公司',
      category: 'IT互联网-互联网平台',
      creditCode: '9111030266052765XB',
      companyType: '有限责任公司(自然人投资或控股)',
      foundedDate: '2007年04月04日',
      validPeriod: '2027年04月03日',
      address: '北京市北京市经济技术开发区科创十一街18号C座2层222室',
      scope:
          ' 一般项目：机械设备销售；五金产品零售；五金产品批发；建筑材料销售；电子产品销售；文具用品零售；文具用品批发；照相机及器材销售；计算机软硬件及辅助设备零售；计算机软硬件及辅助设备批发；化妆品零售；化妆品批发；个人卫生用品销售；化工产品销售（不含许可类化工产品）；体育用品及器材零售；体育用品及器材批发；针纺织品销售；服装服饰零售；服装服饰批发；日用品销售；家具销售；珠宝首饰零售；珠宝首饰批发；第二类医疗器械销售；畜牧渔业饲料销售；新鲜水果零售；新鲜水果批发；新鲜蔬菜零售；新鲜蔬菜批发；工艺美术品及礼仪用品销售（象牙及其制品除外）；钟表销售；眼镜销售（不含隐形眼镜）；玩具销售；汽车零配件零售；汽车零配件批发；摩托车及零配件零售；摩托车及零配件批发；通讯设备销售；广告制作；广告发布；广告设计、代理；版权代理；技术服务、技术开发、技术咨询、技术交流、技术转让、技术推广；软件开发；普通机械设备安装服务；通用设备修理；家政服务；商务代理代办服务；国内货物运输代理；国际货物运输代理；地理遥感信息服务；成品油批发（不含危险化学品）；食品销售（仅销售预包装食品）；成人情趣用品销售（不含药品、医疗器械）。（除依法须经批准的项目外，凭营业执照依法自主开展经营活动）许可项目：互联网信息服务；网络文化经营；基础电信业务；第一类增值电信业务；第二类增值电信业务；道路货物运输（不含危险货物）；测绘服务。（依法须经批准的项目，经相关部门批准后方可开展经营活动，具体经营项目以相关部门批准文件或许可证件为准）（不得从事国家和本市产业政策禁止和限制类项目的经营活动。） ',
    );
  }

  static EnterpriseInfoModel dy() {
    return const EnterpriseInfoModel(
      fullName: '北京抖音科技有限公司',
      category: 'IT互联网-互联网平台',
      creditCode: '91110101MA0045N17U',
      companyType: '有限责任公司(法人独资)',
      foundedDate: '2016年3月11日',
      validPeriod: '2046年3月10日',
      address: '北京市海淀区北三环西路甲18号院4号楼2层2022',
      scope:
          '一般项目:技术服务、技术开发、技术咨询、技术交流、技术转让、技术推广;业务培训(不含教育培训、职业技能培训等需取得许可的培训);计算机系统服务;数据处理服务;信息咨询服务(不含许可类信息咨询服务);广告制作;广告设计、代理;广告发布;软件开发;会议及展览服务;票务代理服务;组织文化艺术交流活动。(除依法须经批准的项目外,凭营业执照依法自主开展经营活动)许可项目:出版物零售;音像制品制作;食品销售;互联网信息服务;广播电视节目制作经营;网络文化经营;出版物批发;演出经纪。(依法须经批准的项目,经相关部门批准后方可开展经营活动,具体经营项目以相关部门批准文件或许可证件为准)(不得从事国家和本市产业政策禁止和限制类项目的经营活动。)',
    );
  }

  static EnterpriseInfoModel tb() {
    return const EnterpriseInfoModel(
      fullName: '浙江淘宝网络有限公司',
      category: 'IT互联网-互联网平台',
      creditCode: '913301107517434382',
      companyType: '有限责任公司(非自然人投资或控股的法人独资)',
      foundedDate: '2003年09月04日',
      validPeriod: '2033年09月03日',
      address: '杭州市余杭区五常街道文一西路969号1幢6楼601室',
      scope:
          '互联网信息服务；信息网络传播视听节目；网络文化经营；演出经纪；广播电视节目制作经营；电视剧制作；电视剧发行；营业性演出；第二类增值电信业务；药品互联网信息服务；医疗器械互联网信息服务；出版物互联网销售；出版物批发；出版物零售；食品互联网销售（依法须经批准的项目，经相关部门批准后方可开展经营活动，具体经营项目以审批结果为准）。一般项目：技术服务、技术开发、技术咨询、技术交流、技术转让、技术推广；会议及展览服务；票务代理服务；翻译服务；广告制作；广告发布；广告设计、代理；业务培训（不含教育培训、职业技能培训等需取得许可的培训）；计算机软硬件及辅助设备零售；计算机软硬件及辅助设备批发；互联网销售（除销售需要许可的商品）（除依法须经批准的项目外，凭营业执照依法自主开展经营活动）',
    );
  }

  static EnterpriseInfoModel tm() {
    return const EnterpriseInfoModel(
      fullName: '浙江天猫网络有限公司',
      category: 'IT互联网-互联网平台',
      creditCode: '91330110571460916M',
      companyType: '有限责任公司(自然人投资或控股的法人独资)',
      foundedDate: '2011年03月28日',
      validPeriod: '2041年03月27日',
      address: '浙江省杭州市余杭区五常街道文一西路969号3幢5层506室',
      scope:
          '增值电信业务；互联网药品交易服务；互联网药品信息服务；经营性互联网文化，举办演出剧（节目）、表演；经营演出及经纪业务；为利用互联网经营出版物提供服务平台。 服务：商城网络平台技术研发；计算机网络技术开发、技术咨询、技术服务、成果转让，承办会议展览，翻译，设计、制作、代理、发布国内广告（除需前置审批的项目）；批发、零售：计算机软硬件及辅助设备、计算机相关产品、服务器及配套设备、通信设备、网络设备、电子产品、电器、办公设备、办公用品、家具；提供与广告、票务代理相关的技术服务与票务代理（除航空机票代理）（依法须经批准的项目，经相关部门批准后方可开展经营活动）',
    );
  }
}

class EnterpriseInfoPage extends StatefulWidget {
  final EnterpriseAccount enterpriseAccount;
  const EnterpriseInfoPage({Key? key, required this.enterpriseAccount})
      : super(key: key);

  @override
  State<EnterpriseInfoPage> createState() => _EnterpriseInfoPageState();
}

class _EnterpriseInfoPageState extends State<EnterpriseInfoPage> {
  bool _scopeExpanded = false;

  EnterpriseInfoModel get _enterpriseInfo {
    switch (widget.enterpriseAccount.type) {
      case Enterprise.jd:
        return EnterpriseInfoModel.jd();
      case Enterprise.dy:
        return EnterpriseInfoModel.dy();
      case Enterprise.tb:
        return EnterpriseInfoModel.tb();
      case Enterprise.tm:
        return EnterpriseInfoModel.tm();
      default:
        return EnterpriseInfoModel.jd();
    }
  }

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
                  _InfoRow(label: '企业全称', value: _enterpriseInfo.fullName),
                  _InfoRow(label: '经营类目', value: _enterpriseInfo.category),
                ],
              ),
              const SizedBox(height: 12),
              _buildSection(
                title: '主体证件信息',
                items: [
                  _InfoRow(
                      label: '统一社会信用代码', value: _enterpriseInfo.creditCode),
                  _InfoRow(label: '企业类型', value: _enterpriseInfo.companyType),
                  _InfoRow(label: '企业成立日期', value: _enterpriseInfo.foundedDate),
                  _InfoRow(label: '企业营业期限', value: _enterpriseInfo.validPeriod),
                  _InfoRow(label: '企业地址', value: _enterpriseInfo.address),
                  _BusinessScopeRow(
                    label: '经营范围',
                    value: _enterpriseInfo.scope,
                    expanded: _scopeExpanded,
                    onExpand: () => setState(() => _scopeExpanded = true),
                  ),
                ],
              ),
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

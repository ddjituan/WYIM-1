enum Enterprise {
  jd,
  dy,
  tb,
  tm;

  String get label {
    switch (this) {
      case Enterprise.jd:
        return '京东';
      case Enterprise.dy:
        return '抖音';
      case Enterprise.tb:
        return '淘宝';
      case Enterprise.tm:
        return '天猫';
    }
  }
}

class EnterpriseAccount {
  final String enterprise;
  final String realName;
  final String number;
  final Enterprise? type;

  EnterpriseAccount({
    required this.enterprise,
    required this.realName,
    required this.number,
    this.type,
  });

  Map<String, dynamic> toJson() {
    return {
      'enterprise': enterprise,
      'realName': realName,
      'number': '$number|${type?.index ?? Enterprise.jd.index}',
    };
  }

  static EnterpriseAccount? fromJson(Map<String, dynamic> json) {
    final enterprise = json['enterprise'] ?? json['e'];
    if (enterprise == null) {
      return null;
    }
    final realName = json['realName'] ?? json['r'];
    if (realName == null) {
      return null;
    }
    final number = json['number'] ?? json['n'];
    if (number == null) {
      return null;
    }

    return EnterpriseAccount(
      enterprise: enterprise,
      realName: realName,
      number: number.split('|')[0],
      type: number.split('|').length > 1
          ? Enterprise.values[int.parse(number.split('|')[1])]
          : Enterprise.jd,
    );
  }
}

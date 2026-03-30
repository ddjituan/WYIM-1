enum Enterprise { jd, dy, tb, tm }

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
      'number': number,
      'type': type?.toString(),
    };
  }

  static EnterpriseAccount? fromJson(Map<String, dynamic> json) {
    final enterprise = json['enterprise'];
    if (enterprise == null) {
      return null;
    }
    final realName = json['realName'];
    if (realName == null) {
      return null;
    }
    final number = json['number'];
    if (number == null) {
      return null;
    }
    return EnterpriseAccount(
      enterprise: enterprise,
      realName: realName,
      number: number,
      type: json['type'] != null
          ? Enterprise.values.firstWhere((e) => e.toString() == json['type'])
          : Enterprise.jd,
    );
  }
}

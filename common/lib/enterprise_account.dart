class EnterpriseAccount {
  final String enterprise;
  final String realName;
  final String number;

  EnterpriseAccount({
    required this.enterprise,
    required this.realName,
    required this.number,
  });

  Map<String, dynamic> toJson() {
    return {'enterprise': enterprise, 'realName': realName, 'number': number};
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
    );
  }
}

class RegisterResponseModel {
    final String id;
    final String code;
    final String zoneId;

    RegisterResponseModel({
        required this.id,
        required this.code,
        required this.zoneId,
    });

    factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
        return RegisterResponseModel(
            id: json['id']?.toString() ?? '',
            code: json['code']?.toString() ?? '',
            zoneId: json['zoneId']?.toString() ?? '',
        );
    }

    Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'zoneId': zoneId,
    };
}
class RegisterResponseModel {
    final String id;
    final String code;
    final String? zoneId;
    final String? token;

    RegisterResponseModel({
        required this.id,
        required this.code,
        this.zoneId, //bỏ required đi vì hiện tại đang test, có thể thêm lại sau này
        this.token,
    });

    factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
        //parse response format mới: {success, data: {device: {...}, token: ...}}
        if (json.containsKey('data') && json['data'] != null) {
            final data = json['data'] as Map<String, dynamic>;
            final device = data['device'] as Map<String, dynamic>;

            return RegisterResponseModel(
                id: device['id']?.toString() ?? '',
                code: device['code']?.toString() ?? '',
                zoneId: device['zoneId']?.toString(),
                token: data['token']?.toString(),
            );
        }
        return RegisterResponseModel(
            id: json['id']?.toString() ?? '',
            code: json['code']?.toString() ?? '',
            zoneId: json['zoneId']?.toString(),
            token: json['token']?.toString(),
        );
    }

    Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'zoneId': zoneId,
        'token': token,
    };
}
class CountryModel {
  int? id;
  String? name;
  String? code;
  String? dialCode;
  int? numberLength;

  CountryModel(
      {this.id, this.name, this.code, this.dialCode, this.numberLength});

  CountryModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    code = json['code'];
    dialCode = json['dial_code'];
    numberLength = json['number_length'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['code'] = code;
    data['dial_code'] = dialCode;
    data['number_length'] = numberLength;
    return data;
  }
}

// To parse this JSON data, do
// final loginRegisterModel = loginRegisterModelFromJson(jsonString);

import 'dart:convert';

LoginRegisterModel profileModelFromJson(String str) =>
    LoginRegisterModel.fromJson(json.decode(str));

String profileModelToJson(LoginRegisterModel data) =>
    json.encode(data.toJson());

class LoginRegisterModel {
  int? status;
  String? message;
  List<Result>? result;

  LoginRegisterModel({this.status, this.message, this.result});

  LoginRegisterModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['result'] != null) {
      result = <Result>[];
      json['result'].forEach((v) {
        result!.add(Result.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['message'] = message;
    if (result != null) {
      data['result'] = result!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Result {
  int? id;
  String? userName;
  String? fullName;
  String? email;
  String? mobileNumber;
  int? storageType;
  int? imageType;
  String? image;
  int? type;
  int? parentControlStatus;
  String? parentControlPassword;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? isBuy;
  String? deviceId;
  int? deviceType;
  String? deviceToken;

  Result(
      {this.id,
      this.userName,
      this.fullName,
      this.email,
      this.mobileNumber,
      this.storageType,
      this.imageType,
      this.image,
      this.type,
      this.parentControlStatus,
      this.parentControlPassword,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.isBuy,
      this.deviceId,
      this.deviceType,
      this.deviceToken});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    userName = json['user_name'];
    fullName = json['full_name'];
    email = json['email'];
    mobileNumber = json['mobile_number'];
    storageType = json['storage_type'];
    imageType = json['image_type'];
    image = json['image'];
    type = json['type'];
    parentControlStatus = json['parent_control_status'];
    parentControlPassword = json['parent_control_password'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    isBuy = json['is_buy'];
    deviceId = json['device_id'];
    deviceType = json['device_type'];
    deviceToken = json['device_token'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['user_name'] = userName;
    data['full_name'] = fullName;
    data['email'] = email;
    data['mobile_number'] = mobileNumber;
    data['storage_type'] = storageType;
    data['image_type'] = imageType;
    data['image'] = image;
    data['type'] = type;
    data['parent_control_status'] = parentControlStatus;
    data['parent_control_password'] = parentControlPassword;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['is_buy'] = isBuy;
    data['device_id'] = deviceId;
    data['device_type'] = deviceType;
    data['device_token'] = deviceToken;
    return data;
  }
}

// To parse this JSON data, do
// final subscriptionModel = subscriptionModelFromJson(jsonString);

import 'dart:convert';

SubscriptionModel subscriptionModelFromJson(String str) =>
    SubscriptionModel.fromJson(json.decode(str));

String subscriptionModelToJson(SubscriptionModel data) =>
    json.encode(data.toJson());

class SubscriptionModel {
  int? status;
  String? message;
  List<Result>? result;

  SubscriptionModel({this.status, this.message, this.result});

  SubscriptionModel.fromJson(Map<String, dynamic> json) {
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
  int? packageType;
  String? name;
  double? price;
  String? time;
  String? type;
  String? androidProductPackage;
  String? iosProductPackage;
  String? webProductPackage;
  int? isBuy;
  int? isActivePlan;
  List<Data>? data;

  Result(
      {this.id,
      this.packageType,
      this.name,
      this.price,
      this.time,
      this.type,
      this.androidProductPackage,
      this.iosProductPackage,
      this.webProductPackage,
      this.isBuy,
      this.isActivePlan,
      this.data});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    packageType = json['package_type'];
    name = json['name'];
    // price may come as int or double from backend, normalize to double
    if (json['price'] != null) {
      try {
        price = (json['price'] as num).toDouble();
      } catch (e) {
        // fallback in case of unexpected type
        price = double.tryParse(json['price'].toString());
      }
    } else {
      price = null;
    }
    time = json['time'];
    type = json['type'];
    androidProductPackage = json['android_product_package'];
    iosProductPackage = json['ios_product_package'];
    webProductPackage = json['web_product_package'];
    isBuy = json['is_buy'];
    isActivePlan = json['is_active_plan'];
    if (json['data'] != null) {
      data = <Data>[];
      json['data'].forEach((v) {
        data!.add(Data.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['package_type'] = packageType;
    data['name'] = name;
    data['price'] = price;
    data['time'] = time;
    data['type'] = type;
    data['android_product_package'] = androidProductPackage;
    data['ios_product_package'] = iosProductPackage;
    data['web_product_package'] = webProductPackage;
    data['is_buy'] = isBuy;
    data['is_active_plan'] = isActivePlan;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Data {
  int? id;
  int? packageId;
  String? packageKey;
  String? packageValue;
  String? createdAt;
  String? updatedAt;

  Data(
      {this.id,
      this.packageId,
      this.packageKey,
      this.packageValue,
      this.createdAt,
      this.updatedAt});

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    packageId = json['package_id'];
    packageKey = json['package_key'];
    packageValue = json['package_value'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['package_id'] = packageId;
    data['package_key'] = packageKey;
    data['package_value'] = packageValue;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

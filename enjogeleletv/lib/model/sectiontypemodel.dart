// To parse this JSON data, do
// final sectionTypeModel = sectionTypeModelFromJson(jsonString);

import 'dart:convert';

SectionTypeModel sectionTypeModelFromJson(String str) =>
    SectionTypeModel.fromJson(json.decode(str));

String sectionTypeModelToJson(SectionTypeModel data) =>
    json.encode(data.toJson());

class SectionTypeModel {
  int? status;
  String? message;
  List<Result>? result;

  SectionTypeModel({this.status, this.message, this.result});

  SectionTypeModel.fromJson(Map<String, dynamic> json) {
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
  String? name;
  int? type;
  int? storageType;
  String? icon;
  int? sortOrder;
  int? status;
  String? createdAt;
  String? updatedAt;

  Result(
      {this.id,
      this.name,
      this.type,
      this.storageType,
      this.icon,
      this.sortOrder,
      this.status,
      this.createdAt,
      this.updatedAt});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    type = json['type'];
    storageType = json['storage_type'];
    icon = json['icon'];
    sortOrder = json['sort_order'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['type'] = type;
    data['storage_type'] = storageType;
    data['icon'] = icon;
    data['sort_order'] = sortOrder;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

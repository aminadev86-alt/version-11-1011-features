// To parse this JSON data, do
// final profileModel = profileModelFromJson(jsonString);

import 'dart:convert';

ProfileModel profileModelFromJson(String str) =>
    ProfileModel.fromJson(json.decode(str));

String profileModelToJson(ProfileModel data) => json.encode(data.toJson());

class ProfileModel {
  int? status;
  String? message;
  List<Result>? result;

  ProfileModel({this.status, this.message, this.result});

  ProfileModel.fromJson(Map<String, dynamic> json) {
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
  String? packageName;
  String? expiryDate;
  List<UpcomingPackage>? upcomingPackage;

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
      this.packageName,
      this.expiryDate,
      this.upcomingPackage});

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
    packageName = json['package_name'];
    expiryDate = json['expiry_date'];
    if (json['upcoming_package'] != null) {
      upcomingPackage = <UpcomingPackage>[];
      json['upcoming_package'].forEach((v) {
        upcomingPackage!.add( UpcomingPackage.fromJson(v));
      });
    }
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
    data['package_name'] = packageName;
    data['expiry_date'] = expiryDate;
    if (upcomingPackage != null) {
      data['upcoming_package'] =
          upcomingPackage!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class UpcomingPackage {
  int? id;
  int? packageType;
  String? name;
  int? price;
  String? type;
  String? time;
  String? watchOnLaptopTv;
  int? adsFreeContent;
  int? noOfDeviceSync;
  String? androidProductPackage;
  String? iosProductPackage;
  String? webProductPackage;
  int? status;
  String? createdAt;
  String? updatedAt;

  UpcomingPackage(
      {this.id,
      this.packageType,
      this.name,
      this.price,
      this.type,
      this.time,
      this.watchOnLaptopTv,
      this.adsFreeContent,
      this.noOfDeviceSync,
      this.androidProductPackage,
      this.iosProductPackage,
      this.webProductPackage,
      this.status,
      this.createdAt,
      this.updatedAt});

  UpcomingPackage.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    packageType = json['package_type'];
    name = json['name'];
    price = json['price'];
    type = json['type'];
    time = json['time'];
    watchOnLaptopTv = json['watch_on_laptop_tv'];
    adsFreeContent = json['ads_free_content'];
    noOfDeviceSync = json['no_of_device_sync'];
    androidProductPackage = json['android_product_package'];
    iosProductPackage = json['ios_product_package'];
    webProductPackage = json['web_product_package'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data =  <String, dynamic>{};
    data['id'] = id;
    data['package_type'] = packageType;
    data['name'] = name;
    data['price'] = price;
    data['type'] = type;
    data['time'] = time;
    data['watch_on_laptop_tv'] = watchOnLaptopTv;
    data['ads_free_content'] = adsFreeContent;
    data['no_of_device_sync'] = noOfDeviceSync;
    data['android_product_package'] = androidProductPackage;
    data['ios_product_package'] = iosProductPackage;
    data['web_product_package'] = webProductPackage;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

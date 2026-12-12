class ChannelModel {
  int? status;
  String? message;
  List<Result>? result;

  ChannelModel({this.status, this.message, this.result});

  ChannelModel.fromJson(Map<String, dynamic> json) {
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
  int? storageType;
  String? portraitImg;
  String? landscapeImg;
  int? isTitle;
  int? status;
  String? createdAt;
  String? updatedAt;

  Result(
      {this.id,
      this.name,
      this.storageType,
      this.portraitImg,
      this.landscapeImg,
      this.isTitle,
      this.status,
      this.createdAt,
      this.updatedAt});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    storageType = json['storage_type'];
    portraitImg = json['portrait_img'];
    landscapeImg = json['landscape_img'];
    isTitle = json['is_title'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['portrait_img'] = portraitImg;
    data['landscape_img'] = landscapeImg;
    data['is_title'] = isTitle;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class Visitor {
  String name;
  String gender;
  String dob;
  String weight;
  String bloodGroup;
  String nationality;
  String mobileNo;
  bool isMinor;
  String relation;
  XFile? photoFile;
  Uint8List? signBytes;

  Visitor({
    this.name = '',
    this.gender = 'Male',
    this.dob = '',
    this.weight = '',
    this.bloodGroup = '',
    this.nationality = 'Indian',
    this.relation = 'Self',
    this.mobileNo = '',
    this.isMinor = false,
    this.photoFile,
    this.signBytes,
  });
}

import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MaterialApp(
    home: FirebaseBase64Screen(),
    debugShowCheckedModeBanner: false,
  ));
}

class FirebaseBase64Screen extends StatefulWidget {
  const FirebaseBase64Screen({super.key});

  @override
  State<FirebaseBase64Screen> createState() => _FirebaseBase64ScreenState();
}

class _FirebaseBase64ScreenState extends State<FirebaseBase64Screen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _selectedDate;

  String? _base64String;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAndConvertImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      imageQuality: 50,
    );

    if (pickedFile != null) {
      final File imageFile = File(pickedFile.path);
      final List<int> imageBytes = await imageFile.readAsBytes();
      setState(() {
        _base64String = base64Encode(imageBytes);
      });
    }
  }

  Future<void> _saveData() async {
    if (_base64String == null || _nameController.text.isEmpty || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("الرجاء إكمال البيانات واختيار صورة")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('users_base64').add({
        'name': _nameController.text,
        'phone': _phoneController.text,
        'date': "${_selectedDate!.year}-${_selectedDate!.month}-${_selectedDate!.day}",
        'imagePath64': _base64String,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تسجيل🎉")),
      );

      _resetForm();
    } catch (e) {
      debugPrint("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("حدث خطأ أثناء الحفظ: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _nameController.clear();
    _phoneController.clear();
    setState(() {
      _base64String = null;
      _selectedDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Base64 Memory Storage")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickAndConvertImage,
              child: CircleAvatar(
                radius: 65,
                backgroundColor: Colors.blue[50],
                backgroundImage: _base64String != null
                    ? MemoryImage(base64Decode(_base64String!))
                    : null,
                child: _base64String == null
                    ? const Icon(Icons.add_photo_alternate, size: 40, color: Colors.blue)
                    : null,
              ),
            ),
            const SizedBox(height: 30),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "الاسم", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "رقم الجوال", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),

            ListTile(
              tileColor: Colors.grey[100],
              leading: const Icon(Icons.calendar_today, color: Colors.blue),
              title: Text(
                _selectedDate == null
                    ? "اختر التاريخ"
                    : "التاريخ: ${_selectedDate!.year}/${_selectedDate!.month}/${_selectedDate!.day}",
              ),
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => _selectedDate = picked);
              },
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _saveData,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text("تسجيل", style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
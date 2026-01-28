import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'api_service.dart';

class ReAccessScreen extends StatefulWidget {
  final int idUser;

  const ReAccessScreen({super.key, required this.idUser});

  @override
  State<ReAccessScreen> createState() => _ReAccessScreenState();
}

class _ReAccessScreenState extends State<ReAccessScreen> {
  final _reasonController = TextEditingController();
  String? _fileName;
  List<int>? _fileBytes;
  PlatformFile? _fileResult;
  bool _isLoading = false;

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
        withData: true, // Important for web - loads bytes
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        setState(() {
          _fileName = file.name;
          _fileBytes = file.bytes?.toList();
          _fileResult = file;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم اختيار الملف: $_fileName')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في اختيار الملف: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إدخال سبب الغياب')));
      return;
    }
    if (_fileName == null || _fileBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إرفاق ملف التبرير')));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      print('=== Re-access Submission Debug ===');
      print('User ID: ${widget.idUser}');
      print('Reason: ${_reasonController.text.trim()}');
      print('File Name: $_fileName');
      print('File Bytes Length: ${_fileBytes!.length}');
      
      final response = await ApiService.submitReAccessRequest(
        idUser: widget.idUser,
        reason: _reasonController.text.trim(),
        fileBytes: _fileBytes!,
        fileName: _fileName!,
      );
      
      print('Response: $response');
      
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (response['state'] == 'success') {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('تم بنجاح'),
            content: const Text('تم إرسال طلب إعادة التفعيل بنجاح. سيتم مراجعته من قبل الإدارة.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop(); // dialog
                  Navigator.of(context).pop(); // screen
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'فشل إرسال الطلب'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('Error in _submit: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: $e'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: NetworkImage('https://images.unsplash.com/photo-1500382017468-9049fed747ef?q=80&w=2832&auto=format&fit=crop'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black38, BlendMode.darken),
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Re-access',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black26)],
                    ),
                  ),
                  const Text(
                    're access to your account',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 40),
                  
                  // Reason TextField
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE4B5).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: TextField(
                      controller: _reasonController,
                      decoration: const InputDecoration(
                        hintText: 'write the reason',
                        prefixIcon: Icon(Icons.edit, color: Colors.brown),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 15),
                  
                  // File Picker
                  InkWell(
                    onTap: _pickFile,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4B5).withOpacity(0.9),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file, color: Colors.brown),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _fileName ?? 'Enter your justification (choose file)',
                              style: TextStyle(color: _fileName == null ? Colors.grey : Colors.black),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  // Submit Button
                  _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D4037),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          elevation: 5,
                        ),
                        child: const Text('Re-access'),
                      ),
                  
                  const SizedBox(height: 20),
                  
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Text(
                      "Cancel",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

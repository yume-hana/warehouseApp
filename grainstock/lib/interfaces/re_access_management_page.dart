import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api_service.dart';

class ReAccessManagementPage extends StatefulWidget {
  const ReAccessManagementPage({super.key});

  @override
  State<ReAccessManagementPage> createState() => _ReAccessManagementPageState();
}

class _ReAccessManagementPageState extends State<ReAccessManagementPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() => _isLoading = true);
    final data = await ApiService.getReAccessRequests();
    setState(() {
      _requests = data;
      _isLoading = false;
    });
  }

  Future<void> _handleAction(int idRequest, String action) async {
    // action: 'APPROVED' or 'REJECTED'
    
    // Show confirmation dialog
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action == 'APPROVED' ? 'Approve Request' : 'Reject Request'),
        content: Text(
          action == 'APPROVED' 
            ? 'Are you sure you want to APPROVE this request?\nThe farmer account will be reactivated.'
            : 'Are you sure you want to REJECT this request?\nThe farmer account will be PERMANENTLY DELETED.'
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            child: Text(action == 'APPROVED' ? 'Approve' : 'Reject', 
              style: TextStyle(color: action == 'APPROVED' ? Colors.green : Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    
    // Call API (we need to make sure this method exists in ApiService or add it)
    // Based on my research, updateReAccessStatus exists in ApiService
    final result = await ApiService.updateReAccessStatus(idRequest, action);
    
    setState(() => _isLoading = false);

    if (result['state'] == 'success') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request updated successfully!')));
      _fetchRequests(); // Refresh list
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? 'Operation failed')));
    }
  }

  Future<void> _launchURL(String urlString) async {
    // The url might be relative or absolute. If relative, prepend base url.
    // However, justificationPath is likely just the filename.
    // We should construct the full URL.
    
    // Assuming the file is in serverfarmer/uploads/
    // ApiService.baseUrl is .../serverfarmer
    // So full path: .../serverfarmer/uploads/filename
    
    Uri url;
    if (urlString.startsWith('http')) {
      url = Uri.parse(urlString);
    } else {
      String baseUrl = ApiService.baseUrl; 
      // If urlString already starts with uploads/, don't add it again if we were adding it.
      // Actually simpler: just append urlString to baseUrl/ because baseUrl is .../serverfarmer
      // and urlString is uploads/re_access/...
      url = Uri.parse('$baseUrl/$urlString');
    }

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open file: $urlString')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Re-access Requests management'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : _requests.isEmpty 
          ? const Center(child: Text('No pending requests'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _requests.length,
              itemBuilder: (context, index) {
                final req = _requests[index];
                final idRequest = int.tryParse(req['idRequest'].toString()) ?? 0;
                final farmerName = '${req['firstName'] ?? ''} ${req['lastName'] ?? ''}';
                final reason = req['reason'] ?? 'No reason provided';
                final justification = req['justificationPath'];
                final status = req['status'] ?? 'PENDING';

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Name and Date?
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(farmerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(status, style: const TextStyle(fontSize: 12, color: Colors.deepOrange)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('Reason:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        Text(reason, style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 12),
                        
                        // Justification Link
                        if (justification != null && justification.isNotEmpty)
                          InkWell(
                            onTap: () => _launchURL(justification),
                            child: Row(
                              children: [
                                const Icon(Icons.attachment, color: Colors.blue),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'View Justification Document',
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      decoration: TextDecoration.underline,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                        const SizedBox(height: 20),
                        
                        // Action Buttons
                        if (status == 'PENDING')
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _handleAction(idRequest, 'REJECTED'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red[50],
                                  foregroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                child: const Text('REJECT'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _handleAction(idRequest, 'APPROVED'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[50],
                                  foregroundColor: Colors.green,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                child: const Text('APPROVE'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

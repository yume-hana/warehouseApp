import 'package:flutter/material.dart';
import 'api_service.dart';
import 'interfaces/re_access_management_page.dart';

class AdminScreen extends StatefulWidget {
  final String? firstName;
  final String? role;

  const AdminScreen({super.key, this.firstName, this.role});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _statusTabController;
  String _selectedRole = 'ALL';
  List<Map<String, dynamic>> _allUsers = [];
  bool _isLoading = false;

  final List<String> _statuses = ['ALL', 'PENDING', 'ACTIVE', 'REJECTED'];
  final List<String> _roles = ['ALL', 'ADMIN_WAREHOUSE', 'FARMER'];

  @override
  void initState() {
    super.initState();
    _statusTabController = TabController(length: _statuses.length, vsync: this);
    _statusTabController.addListener(() {
      if (!_statusTabController.indexIsChanging) {
        setState(() {});
      }
    });
    _fetchUsers();
  }

  @override
  void dispose() {
    _statusTabController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    final data = await ApiService.getAllUsers();
    
    setState(() {
      _allUsers = data;
      _isLoading = false;
    });
  }

  void _showCreateWarehouseDialog() {
    final nameController = TextEditingController();
    final locationController = TextEditingController();
    final capacityController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Warehouse'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Location')),
            TextField(controller: capacityController, decoration: const InputDecoration(labelText: 'Capacity (T)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              // Call ApiService.createWarehouse(...)
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Warehouse creation request sent')));
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue[100]!, Colors.blue[50]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome, ${widget.firstName ?? 'Admin'}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(child: Text('System Management Dashboard', style: TextStyle(color: Colors.black54))),
                      const SizedBox(width: 8),
                      if (widget.role == 'ADMIN_SYSTEM') ...[
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReAccessManagementPage(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF793B12),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text('Re-access Farmer'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      ElevatedButton(
                        onPressed: _showCreateWarehouseDialog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D4037),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Create WH'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Status Tabs (Primary Filter)
          Container(
            height: 50,
            margin: const EdgeInsets.only(bottom: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _statuses.length,
              itemBuilder: (context, index) {
                final status = _statuses[index];
                final isSelected = _statusTabController.index == index;
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () {
                      _statusTabController.animateTo(index);
                      setState(() {});
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF5D4037) : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: isSelected 
                          ? [BoxShadow(color: const Color(0xFF5D4037).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))]
                          : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                        border: isSelected ? null : Border.all(color: Colors.grey.shade200),
                      ),
                      child: Center(
                        child: Text(
                          status,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Role Chips (Secondary Filter)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: _roles.map((role) {
                final isSelected = _selectedRole == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(role.replaceAll('_', ' ')),
                    selected: isSelected,
                    onSelected: (bool selected) {
                      setState(() => _selectedRole = role);
                    },
                    selectedColor: Colors.orange[200],
                    checkmarkColor: Colors.brown,
                  ),
                );
              }).toList(),
            ),
          ),

          // User List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildUserList(),
          ),
        ],
      ),
    );
  }

  Widget _buildUserList() {
    final statusFilter = _statuses[_statusTabController.index];
    
    final filteredUsers = _allUsers.where((user) {
      // Determine effective status
      String rawStatus = user['status'] ?? 'PENDING';
      String roleStatus = '';
      if (user['role'] == 'FARMER') {
        roleStatus = (user['farmerStatus'] ?? '').toString().toUpperCase();
      } else if (user['role'] == 'ADMIN_WAREHOUSE') {
        roleStatus = (user['adminStatus'] ?? '').toString().toUpperCase();
      }

      // If specific role status exists and isn't empty, use it, otherwise use main status
      String effectiveStatus = roleStatus.isNotEmpty ? roleStatus : rawStatus.toUpperCase();

      // Filter out ADMIN_SYSTEM and SUSPENDED
      if (user['role'] == 'ADMIN_SYSTEM') return false;
      if (effectiveStatus == 'SUSPENDED') return false;

      bool statusMatch = statusFilter == 'ALL' || effectiveStatus == statusFilter;
      bool roleMatch = _selectedRole == 'ALL' || user['role'] == _selectedRole;
      
      user['_uiStatus'] = effectiveStatus; // Save for display
      return statusMatch && roleMatch;
    }).toList();

    if (filteredUsers.isEmpty) {
      return const Center(child: Text('No users found for this criteria'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredUsers.length,
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final displayStatus = user['_uiStatus'] ?? user['status'];
        final fullName = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim();
        
        final hasName = fullName.isNotEmpty;
        final title = hasName ? fullName : (user['email'] ?? 'No Email');
        
        List<String> subtitleParts = [];
        
        if (hasName) {
          subtitleParts.add(user['email'] ?? '');
        }

        if (user['role'] == 'FARMER' && user['farmerCard'] != null) {
          subtitleParts.add('Farmer Card: ${user['farmerCard']}');
        } else if (user['role'] == 'ADMIN_WAREHOUSE' && user['rc_number'] != null) {
          subtitleParts.add('RC Number: ${user['rc_number']}');
        }

        subtitleParts.add('Role: ${user['role']}');

        final subtitleText = subtitleParts.join('\n');

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: displayStatus == 'PENDING' ? Colors.orange[100] : Colors.green[100],
                    child: Icon(
                      user['role'] == 'FARMER' ? Icons.agriculture : Icons.business,
                      color: Colors.brown,
                    ),
                  ),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(subtitleText),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(displayStatus),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          displayStatus,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                if (displayStatus != 'ACTIVE')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0, left: 16, right: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Confirm Activation'),
                              content: Text('Are you sure you want to activate $title?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Activate')),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            final res = await ApiService.approveUser(int.parse(user['idUser'].toString()));
                            if (res['state'] == 'success') {
                              _fetchUsers();
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User activated successfully!')));
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'Failed to activate user')));
                            }
                          }
                        },
                        child: const Text('Activate Account'),
                      ),
                    ),
                  ),
                ],
              
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'ACTIVE': return Colors.green;
      case 'PENDING': return Colors.orange;
      case 'SUSPENDED': return Colors.red;
      case 'REJECTED': return Colors.black54;
      default: return Colors.grey;
    }
  }
}

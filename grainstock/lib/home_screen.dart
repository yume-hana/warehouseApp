import 'package:flutter/material.dart';
import 'api_service.dart';

class HomeScreen extends StatefulWidget {
  final String role;
  final int? idFarmer;
  final String? firstName;

  const HomeScreen({
    super.key,
    required this.role,
    this.idFarmer,
    this.firstName,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _appointments = [];
  bool _isLoading = false;

  // Colors from request
  final Color _schedulerColor = const Color(0xFF793B12); // #793B12
  final Color _completedColor = const Color(0xFFC88349); // #C88349
  final Color _goldColor = const Color(0xFFC68E17);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabSelection);
    if (widget.role == 'FARMER' && widget.idFarmer != null) {
      _fetchAppointments();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) {
      setState(() {});
    }
  }

  Future<void> _fetchAppointments() async {
    setState(() => _isLoading = true);
    final data = await ApiService.getFarmerAppointments(widget.idFarmer!);
    setState(() {
      _appointments = data;
      _isLoading = false;
    });
  }

  Future<void> _cancelAppointment(int idAppointment) async {
    final result = await ApiService.cancelAppointment(idAppointment);
    if (result['state'] == 'success') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled')),
      );
      _fetchAppointments();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'])),
      );
    }
  }

  // Request Appointment Flow
  void _showRequestAppointmentSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (ctx) => RequestAppointmentSheet(idFarmer: widget.idFarmer!, onSuccess: _fetchAppointments),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Light background for contrast
      appBar: AppBar(
        title: const Text('G-stock'),
        backgroundColor: Colors.transparent, 
        elevation: 0,
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              backgroundColor: Colors.grey[200],
              child: const Icon(Icons.person, color: Colors.grey),
            ),
          )
        ],
      ),
      body: widget.role != 'FARMER'
          ? const Center(child: Text("Welcome! Functionality for this role is under construction."))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Welcome
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.orange[100]!, Colors.orange[50]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${widget.firstName ?? 'FARMER'}',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'You can request an appointment now',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _showRequestAppointmentSheet,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5D4037),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              ),
                              child: const Text('Request'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Filter Tabs
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Container(
                     decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: const Color(0xFF5D4037),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.black,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      tabs: const [
                        Tab(text: 'All'),
                        Tab(text: 'Schedule'),
                        Tab(text: 'Complited'), // Keeping user's typo "Complited" or safely correcting? Correcting to "Completed" for better UX, but usually stick to design. Let's use "Completed"
                      ],
                    ),
                  ),
                ),

                // List
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _fetchAppointments,
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildAppointmentList('All'),
                              _buildAppointmentList('SCHEDULED'),
                              _buildAppointmentList('COMPLETED'),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppointmentList(String filter) {
    // Filter logic
    // 'All' shows all? Or just scheduled + completed? 
    // User said: "Page 1 displays all appointments"
    // "Schedule filter displays only scheduled"
    // "Completed displays those that are done" (Assuming 'COMPLETED' status)
    
    // Status Logic for Colors:
    // User said: "Date is #793B12 when scheduled and not done yet (SCHEDULED)"
    // "When it appears in #C88349 it is done (COMPLETED?)"
    // And "Schedule filter only scheduled" -> has cancel button.
    
    List<Map<String, dynamic>> filteredList = [];
    if (filter == 'All') {
      filteredList = _appointments;
    } else {
      filteredList = _appointments.where((a) {
        // Simple string matching based on what server returns. 
        // Typically server returns UPPERCASE status like 'SCHEDULED', 'COMPLETED', 'CANCELLED'
        return (a['status'] ?? '').toString().toUpperCase() == filter;
      }).toList();
    }

    if (filteredList.isEmpty) {
      return const Center(child: Text('No appointments found'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: filteredList.length,
      itemBuilder: (context, index) {
        final item = filteredList[index];
        final status = (item['status'] ?? '').toString().toUpperCase();
        final isScheduled = status == 'SCHEDULED';
        
        // Color logic based on status
        // User: "Date is #793B12 when scheduled" -> I will apply this to the whole card background or highlight as per design image logic.
        // User image shows Card background is beige/gold, but there is a colored strip or text? 
        // User prompt: "التاريخ يكون ب793B12 عندما تكون مجولة ... اما عندما يظهر بهذا اللون C88349 فهي قد تمت"
        // Translates: "Date is #793B12 when scheduled... when it appears in #C88349 it is done"
        // But user also said "Scheduled ... only have button to delete".
        
        // Let's interpret "Date is #..." means the text color of the date? Or the background of the date badge?
        // Looking at the Figma image (though not verifying pixels), it looks like the date is inside a small container.
        // I will use these colors for the Card's primary accent or the Date's background to be distinct.
        
        Color statusColor = isScheduled ? _schedulerColor : _completedColor;

        return Card(
          color: const Color(0xFFFFE4B5), // Light wheat base
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Type: ${item['grainType']}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Quantity: ${item['quantity']}T',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Date Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Text(
                          item['appointmentDateTime'] ?? '',
                          style: TextStyle(
                            color: statusColor, 
                            fontWeight: FontWeight.bold,
                            fontSize: 12
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Warehouse Name
                      Text(
                        item['warehouseName'] ?? '',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.end,
                      ),
                      const SizedBox(height: 10),
                      if (isScheduled)
                        InkWell(
                          onTap: () => _cancelAppointment(int.parse(item['idAppointment'].toString())),
                           child: const Icon(Icons.cancel, color: Color(0xFF793B12)), 
                        )
                      else 
                         Icon(Icons.check_circle, color: _completedColor, size: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RequestAppointmentSheet extends StatefulWidget {
  final int idFarmer;
  final VoidCallback onSuccess;

  const RequestAppointmentSheet({super.key, required this.idFarmer, required this.onSuccess});

  @override
  State<RequestAppointmentSheet> createState() => _RequestAppointmentSheetState();
}

class _RequestAppointmentSheetState extends State<RequestAppointmentSheet> {
  // Form Data
  List<String> _grainTypes = [];
  String? _selectedGrain;
  final _quantityController = TextEditingController();
  
  List<Map<String, dynamic>> _warehouses = [];
  Map<String, dynamic>? _selectedWarehouse;
  
  bool _isLoading = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadGrainTypes();
    _quantityController.addListener(_onInputChanged);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    // Basic debounce or check could go here, for now just manual trigger or robust check
    if (_selectedGrain != null && _quantityController.text.isNotEmpty) {
      _searchWarehouses();
    }
  }

  Future<void> _loadGrainTypes() async {
    final types = await ApiService.getGrainTypes();
    setState(() {
      _grainTypes = types;
    });
  }

  Future<void> _searchWarehouses() async {
    if (_selectedGrain == null || _quantityController.text.isEmpty) {
       setState(() => _warehouses = []);
       return;
    }
    
    // Avoid too many calls during typing? 
    // Ideally we debounce. Implementation:
    setState(() => _isSearching = true);
    
    final qty = double.tryParse(_quantityController.text) ?? 0;
    
    try {
      final results = await ApiService.searchWarehouses(_selectedGrain!, qty);
      if (mounted) {
        // Deduplicate results based on rc_number
        final Map<String, Map<String, dynamic>> uniqueWarehouses = {};
        for (var w in results) {
          final rc = w['rc_number']?.toString();
          if (rc != null) {
            uniqueWarehouses[rc] = w;
          }
        }

        setState(() {
          _warehouses = uniqueWarehouses.values.toList();
          _isSearching = false;
          // If previously selected warehouse is not in new list, deselect
          if (_selectedWarehouse != null) {
             final exists = _warehouses.any((w) => w['rc_number'] == _selectedWarehouse!['rc_number']);
             if (!exists) _selectedWarehouse = null;
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _confirmRequest() async {
    if (_selectedWarehouse == null) return;
    
    setState(() => _isLoading = true);
    final qty = double.tryParse(_quantityController.text) ?? 0;
    
    final result = await ApiService.createAppointment(
      grainType: _selectedGrain!,
      quantity: qty,
      idFarmer: widget.idFarmer,
      idWarehouse: _selectedWarehouse!['rc_number'].toString(),
    );
    
    if (!mounted) return;
    setState(() => _isLoading = false);
    
    if (result['state'] == 'success') {
       Navigator.pop(context);
       widget.onSuccess();
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment Scheduled Successfully!')),
      );
    } else {
       ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 20, 
        left: 20, 
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20
      ),
      height: MediaQuery.of(context).size.height * 0.85, 
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
               const Icon(Icons.arrow_back_ios, color: Colors.transparent), // Placeholder for alignment
               const Text(
                'Request an appointment', 
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
              ),
              const SizedBox(width: 24),
            ],
          ),
          const SizedBox(height: 5),
          const Center(child: Text('fill the form', style: TextStyle(color: Colors.grey))),
          const SizedBox(height: 20),
          
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grain Type Dropdown
                  const Text('Type of grain :', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedGrain,
                        hint: const Text('choose your type'),
                        isExpanded: true,
                        items: _grainTypes.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                        onChanged: (val) {
                          setState(() => _selectedGrain = val);
                          _onInputChanged();
                        },
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Quantity Input
                  const Text('Quantity of grain :', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'ex: 50T',
                      filled: true,
                      fillColor: Colors.orange[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // Warehouses List
                  const Text('Warehouses that accept this request:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  
                  if (_isSearching)
                     const Center(child: Padding(
                       padding: EdgeInsets.all(20.0),
                       child: CircularProgressIndicator(),
                     ))
                  else if (_warehouses.isEmpty)
                     const Padding(
                       padding: EdgeInsets.all(20.0),
                       child: Center(child: Text('No warehouses found yet. Enter details.', style: TextStyle(color: Colors.grey))),
                     )
                  else
                    ListView.builder(
                      shrinkWrap: true, // Important for nested scroll
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _warehouses.length,
                      itemBuilder: (context, index) {
                        final w = _warehouses[index];
                        final isSelected = _selectedWarehouse == w;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedWarehouse = w),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFC88349) : const Color(0xFFFFE4B5), // Using requested colors roughly
                              borderRadius: BorderRadius.circular(15),
                               border: isSelected ? Border.all(color: const Color(0xFF5D4037), width: 2) : null,
                            ),
                            child: Text(
                              w['name'] ?? w['rc_number'] ?? 'Warehouse #${index+1}',
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 10),
          
          // Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    side: const BorderSide(color: Color(0xFF5D4037)),
                  ),
                  child: const Text('Cancel', style: TextStyle(color: Color(0xFF5D4037))),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: ElevatedButton(
                  onPressed: (_selectedWarehouse != null && !_isLoading) ? _confirmRequest : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D4037),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Confirm'), 
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

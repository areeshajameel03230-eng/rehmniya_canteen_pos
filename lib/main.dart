import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RehmniyaCanteenApp());
}

class RehmniyaCanteenApp extends StatelessWidget {
  const RehmniyaCanteenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rehmniya Masjid Canteen',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F6B4B)),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

class CanteenItem {
  String id;
  String name;
  double price;

  CanteenItem({required this.id, required this.name, required this.price});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price};

  factory CanteenItem.fromJson(Map<String, dynamic> json) => CanteenItem(
        id: json['id'],
        name: json['name'],
        price: (json['price'] as num).toDouble(),
      );
}

class AppUser {
  String username;
  String password;
  String role; // Admin, Manager, Cashier
  bool canAddItems;
  bool canEditToken;
  bool canManageUsers;
  bool canOrder;

  AppUser({
    required this.username,
    required this.password,
    required this.role,
    required this.canAddItems,
    required this.canEditToken,
    required this.canManageUsers,
    required this.canOrder,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'password': password,
        'role': role,
        'canAddItems': canAddItems,
        'canEditToken': canEditToken,
        'canManageUsers': canManageUsers,
        'canOrder': canOrder,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        username: json['username'],
        password: json['password'],
        role: json['role'] ?? 'Cashier',
        canAddItems: json['canAddItems'] ?? false,
        canEditToken: json['canEditToken'] ?? false,
        canManageUsers: json['canManageUsers'] ?? false,
        canOrder: json['canOrder'] ?? true,
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController(text: '1234');
  List<AppUser> _users = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('users_v1');
    if (raw == null) {
      _users = [
        AppUser(
          username: 'admin',
          password: '1234',
          role: 'Admin',
          canAddItems: true,
          canEditToken: true,
          canManageUsers: true,
          canOrder: true,
        ),
        AppUser(
          username: 'cashier',
          password: '111',
          role: 'Cashier',
          canAddItems: false,
          canEditToken: false,
          canManageUsers: false,
          canOrder: true,
        ),
      ];
      await prefs.setString(
          'users_v1', jsonEncode(_users.map((e) => e.toJson()).toList()));
    } else {
      final list = jsonDecode(raw) as List;
      _users = list.map((e) => AppUser.fromJson(e)).toList();
    }
    setState(() => _loading = false);
  }

  void _login() {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text.trim();
    AppUser? matched;
    for (final user in _users) {
      if (user.username == u && user.password == p) {
        matched = user;
        break;
      }
    }
    if (matched == null) {
      setState(() => _error = 'Galat username ya password!');
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PosHomeScreen(currentUser: matched!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F7F5),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.mosque,
                            size: 54, color: Color(0xFF0F6B4B)),
                        const SizedBox(height: 10),
                        const Text(
                          'Rehmniya Masjid Canteen',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text('POS & Token System Login',
                            style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _userCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Username',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Text(_error!,
                              style: const TextStyle(color: Colors.red)),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            onPressed: _login,
                            child: const Text('Login',
                                style: TextStyle(fontSize: 16)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Default Admin: admin / 1234',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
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

class PosHomeScreen extends StatefulWidget {
  final AppUser currentUser;
  const PosHomeScreen({super.key, required this.currentUser});

  @override
  State<PosHomeScreen> createState() => _PosHomeScreenState();
}

class _PosHomeScreenState extends State<PosHomeScreen> {
  int _tabIndex = 0;

  List<CanteenItem> _items = [];
  Map<String, int> _cartQty = {};
  List<AppUser> _users = [];

  // Token editable lines
  String _tokenHeader = 'Rehmniya Masjid Canteen';
  String _tokenExtraLine = '';
  String _tokenFooter = 'Development by Ali Vayani\n0323-3895584';
  int _tokenCounter = 1;

  // Bluetooth printer state
  List<BluetoothInfo> _devices = [];
  String? _connectedMac;
  bool _printerConnected = false;
  String _printerStatus = 'Disconnected';

  // Add item controllers
  final _itemNameCtrl = TextEditingController();
  final _itemPriceCtrl = TextEditingController();

  // Token edit controllers
  final _headerCtrl = TextEditingController();
  final _extraCtrl = TextEditingController();
  final _footerCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();

    final rawItems = prefs.getString('items_v1');
    if (rawItems == null) {
      _items = [
        CanteenItem(id: '1', name: 'Halwa', price: 100),
        CanteenItem(id: '2', name: 'Chicken Biryani', price: 350),
        CanteenItem(id: '3', name: 'Sadi Biryani', price: 220),
      ];
      await _saveItems();
    } else {
      final list = jsonDecode(rawItems) as List;
      _items = list.map((e) => CanteenItem.fromJson(e)).toList();
    }

    final rawUsers = prefs.getString('users_v1');
    if (rawUsers != null) {
      final list = jsonDecode(rawUsers) as List;
      _users = list.map((e) => AppUser.fromJson(e)).toList();
    }

    _tokenHeader = prefs.getString('token_header') ?? 'Rehmniya Masjid Canteen';
    _tokenExtraLine = prefs.getString('token_extra') ?? '';
    _tokenFooter = prefs.getString('token_footer') ??
        'Development by Ali Vayani\n0323-3895584';
    _tokenCounter = prefs.getInt('token_counter') ?? 1;

    _headerCtrl.text = _tokenHeader;
    _extraCtrl.text = _tokenExtraLine;
    _footerCtrl.text = _tokenFooter;

    setState(() {});
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'items_v1', jsonEncode(_items.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveUsers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'users_v1', jsonEncode(_users.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveTokenSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _tokenHeader = _headerCtrl.text.trim().isEmpty
        ? 'Rehmniya Masjid Canteen'
        : _headerCtrl.text.trim();
    _tokenExtraLine = _extraCtrl.text.trim();
    _tokenFooter = _footerCtrl.text.trim();
    await prefs.setString('token_header', _tokenHeader);
    await prefs.setString('token_extra', _tokenExtraLine);
    await prefs.setString('token_footer', _tokenFooter);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token settings save ho gayi!')));
    setState(() {});
  }

  void _addItem() {
    if (!widget.currentUser.canAddItems) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Aapko Item add karne ki ijazat nahi hai.')));
      return;
    }
    final name = _itemNameCtrl.text.trim();
    final price = double.tryParse(_itemPriceCtrl.text.trim());
    if (name.isEmpty || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sahi item naam aur charges likhein.')));
      return;
    }
    _items.add(CanteenItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      price: price,
    ));
    _itemNameCtrl.clear();
    _itemPriceCtrl.clear();
    _saveItems();
    setState(() {});
  }

  double get _totalAmount {
    double sum = 0;
    for (final item in _items) {
      final qty = _cartQty[item.id] ?? 0;
      sum += item.price * qty;
    }
    return sum;
  }

  Future<void> _scanBluetooth() async {
    try {
      final list = await PrintBluetoothThermal.pairedBluetooths;
      setState(() {
        _devices = list;
        _printerStatus = '${list.length} paired printers mile';
      });
    } catch (e) {
      setState(() => _printerStatus = 'Scan error: $e');
    }
  }

  Future<void> _connectBluetooth(String mac) async {
    try {
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      setState(() {
        _printerConnected = ok;
        _connectedMac = ok ? mac : null;
        _printerStatus = ok ? 'Connected: $mac' : 'Connect nahi ho saka';
      });
    } catch (e) {
      setState(() => _printerStatus = 'Connect error: $e');
    }
  }

  Future<void> _saveAndPrintSeparateTokens() async {
    final selected = _items.where((it) => (_cartQty[it.id] ?? 0) > 0).toList();
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pehle koi item select karein.')));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    List<String> tokenPreviews = [];

    for (final item in selected) {
      final qty = _cartQty[item.id]!;
      final tokenNo = _tokenCounter++;
      final lineTotal = item.price * qty;

      final tokenText = [
        '==============================',
        _tokenHeader,
        if (_tokenExtraLine.isNotEmpty) _tokenExtraLine,
        'Token #: $tokenNo',
        '------------------------------',
        'Item: ${item.name}',
        'Qty : $qty',
        'Rate: Rs. ${item.price.toStringAsFixed(0)}',
        'Amt : Rs. ${lineTotal.toStringAsFixed(0)}',
        '------------------------------',
        _tokenFooter,
        '==============================',
      ].join('\n');

      tokenPreviews.add(tokenText);

      if (_printerConnected) {
        try {
          final profile = await CapabilityProfile.load();
          final generator = Generator(PaperSize.mm58, profile);
          List<int> bytes = [];
          bytes += generator.text(_tokenHeader,
              styles: const PosStyles(align: PosAlign.center, bold: true));
          if (_tokenExtraLine.isNotEmpty) {
            bytes += generator.text(_tokenExtraLine,
                styles: const PosStyles(align: PosAlign.center));
          }
          bytes += generator.text('Token #: $tokenNo',
              styles: const PosStyles(align: PosAlign.center, bold: true));
          bytes += generator.hr();
          bytes += generator.text('Item: ${item.name}',
              styles: const PosStyles(bold: true, height: PosTextSize.size2));
          bytes += generator.text('Qty : $qty',
              styles: const PosStyles(bold: true, height: PosTextSize.size2));
          bytes += generator.text('Amt : Rs. ${lineTotal.toStringAsFixed(0)}');
          bytes += generator.hr();
          for (final line in _tokenFooter.split('\n')) {
            bytes += generator.text(line,
                styles: const PosStyles(align: PosAlign.center));
          }
          bytes += generator.feed(3);
          bytes += generator.cut();
          await PrintBluetoothThermal.writeBytes(bytes);
        } catch (_) {}
      }
    }

    await prefs.setInt('token_counter', _tokenCounter);
    _cartQty.clear();
    setState(() {});

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${tokenPreviews.length} Alag Tokens Tayyar'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: tokenPreviews.length,
            separatorBuilder: (_, __) => const Divider(height: 20),
            itemBuilder: (_, i) => Container(
              padding: const EdgeInsets.all(10),
              color: const Color(0xFFF6F6F6),
              child: Text(tokenPreviews[i],
                  style:
                      const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _openAddUserDialog() {
    final uCtrl = TextEditingController();
    final pCtrl = TextEditingController();
    String role = 'Cashier';
    bool addItems = false;
    bool editToken = false;
    bool manageUsers = false;
    bool order = true;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Naya User & Rights'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: uCtrl,
                    decoration: const InputDecoration(labelText: 'Username')),
                TextField(
                    controller: pCtrl,
                    decoration: const InputDecoration(labelText: 'Password')),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: role,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'Manager', child: Text('Manager')),
                    DropdownMenuItem(value: 'Cashier', child: Text('Cashier')),
                  ],
                  onChanged: (v) => setDlg(() => role = v ?? 'Cashier'),
                ),
                CheckboxListTile(
                    title: const Text('Order le sake'),
                    value: order,
                    onChanged: (v) => setDlg(() => order = v ?? true)),
                CheckboxListTile(
                    title: const Text('Item Add/Delete'),
                    value: addItems,
                    onChanged: (v) => setDlg(() => addItems = v ?? false)),
                CheckboxListTile(
                    title: const Text('Token Edit'),
                    value: editToken,
                    onChanged: (v) => setDlg(() => editToken = v ?? false)),
                CheckboxListTile(
                    title: const Text('Users & Roles'),
                    value: manageUsers,
                    onChanged: (v) => setDlg(() => manageUsers = v ?? false)),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (uCtrl.text.trim().isEmpty || pCtrl.text.trim().isEmpty)
                  return;
                _users.add(AppUser(
                  username: uCtrl.text.trim(),
                  password: pCtrl.text.trim(),
                  role: role,
                  canAddItems: addItems,
                  canEditToken: editToken,
                  canManageUsers: manageUsers,
                  canOrder: order,
                ));
                _saveUsers();
                setState(() {});
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildOrderTab(),
      _buildAddItemsTab(),
      _buildTokenEditTab(),
      _buildUsersTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tokenHeader,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text(
              'User: ${widget.currentUser.username} (${widget.currentUser.role}) • $_printerStatus',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
        ],
      ),
      body: tabs[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Order'),
          NavigationDestination(icon: Icon(Icons.add_box), label: 'Add Item'),
          NavigationDestination(
              icon: Icon(Icons.edit_note), label: 'Token Edit'),
          NavigationDestination(
              icon: Icon(Icons.admin_panel_settings), label: 'Users'),
        ],
      ),
    );
  }

  Widget _buildOrderTab() {
    if (!widget.currentUser.canOrder) {
      return const Center(child: Text('Order tab ki ijazat nahi hai.'));
    }
    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.15,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _items.length,
            itemBuilder: (_, i) {
              final item = _items[i];
              final qty = _cartQty[item.id] ?? 0;
              return Card(
                color: qty > 0 ? const Color(0xFFDFF3EA) : null,
                child: InkWell(
                  onTap: () => setState(() => _cartQty[item.id] = qty + 1),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(item.name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center),
                        Text('Rs. ${item.price.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 14)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: qty > 0
                                  ? () => setState(
                                      () => _cartQty[item.id] = qty - 1)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text('$qty',
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _cartQty[item.id] = qty + 1),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(blurRadius: 6, color: Colors.black12)]),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Total: Rs. ${_totalAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              FilledButton.icon(
                onPressed: _saveAndPrintSeparateTokens,
                icon: const Icon(Icons.print),
                label: const Text('Save & Print'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddItemsTab() {
    if (!widget.currentUser.canAddItems) {
      return const Center(
          child: Text('Aapko Item add/edit karne ki ijazat nahi hai.'));
    }
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: TextField(
                      controller: _itemNameCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Item (e.g. Halwa)',
                          border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              SizedBox(
                  width: 110,
                  child: TextField(
                      controller: _itemPriceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Charges', border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              FilledButton(onPressed: _addItem, child: const Text('Add')),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final item = _items[i];
                return ListTile(
                  title: Text(item.name),
                  subtitle: Text('Rs. ${item.price.toStringAsFixed(0)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      _items.removeAt(i);
                      _saveItems();
                      setState(() {});
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTokenEditTab() {
    if (!widget.currentUser.canEditToken) {
      return const Center(
          child: Text('Aapko Token edit karne ki ijazat nahi hai.'));
    }
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
            controller: _headerCtrl,
            decoration: const InputDecoration(
                labelText: 'Token Top Heading', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(
            controller: _extraCtrl,
            decoration: const InputDecoration(
                labelText: 'Extra Line (Optional)',
                border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(
            controller: _footerCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Token Footer', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: _saveTokenSettings,
            child: const Text('Save Token Format')),
        const Divider(height: 28),
        Row(
          children: [
            const Expanded(
                child: Text('Bluetooth Thermal Printer',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            OutlinedButton(
                onPressed: _scanBluetooth, child: const Text('Scan')),
          ],
        ),
        ..._devices.map((d) => ListTile(
              title: Text(d.name),
              subtitle: Text(d.macAdress),
              trailing: FilledButton(
                onPressed: () => _connectBluetooth(d.macAdress),
                child: Text(
                    _connectedMac == d.macAdress ? 'Connected' : 'Connect'),
              ),
            )),
      ],
    );
  }

  Widget _buildUsersTab() {
    if (!widget.currentUser.canManageUsers) {
      return const Center(
          child: Text('Sirf Admin users aur roles manage kar sakta hai.'));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openAddUserDialog,
              icon: const Icon(Icons.person_add),
              label: const Text('Add User & Assign Role'),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _users.length,
            itemBuilder: (_, i) {
              final u = _users[i];
              return ListTile(
                title: Text('${u.username} (${u.role})'),
                subtitle: Text(
                  'Order:${u.canOrder ? "Y" : "N"} | Items:${u.canAddItems ? "Y" : "N"} | Token:${u.canEditToken ? "Y" : "N"} | Users:${u.canManageUsers ? "Y" : "N"}',
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

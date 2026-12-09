import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/store_config.dart';
import '../../config/supabase_config.dart';
import '../../providers/store_config_provider.dart';
import '../../services/supabase_store_service.dart';
import 'admin_dashboard_screen.dart';

class StoreSetupScreen extends ConsumerStatefulWidget {
  const StoreSetupScreen({super.key});

  @override
  ConsumerState<StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends ConsumerState<StoreSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sloganController = TextEditingController();
  final _hotlineController = TextEditingController(text: '1900 6868');
  final _addressController = TextEditingController();
  StoreType _storeType = StoreType.bakery;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _sloganController.dispose();
    _hotlineController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _createStore() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final name = _nameController.text.trim();
    final slogan = _sloganController.text.trim();
    final hotline = _hotlineController.text.trim();
    final address = _addressController.text.trim();

    final newConfig = StoreConfig(
      storeName: name,
      slogan: slogan.isEmpty ? 'Chất lượng tạo nên thương hiệu' : slogan,
      storeType: _storeType,
      hotline: hotline,
      address: address,
    );

    try {
      if (SupabaseConfig.isConfigured) {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          final inserted = await Supabase.instance.client
              .from('stores')
              .insert({
                'owner_id': user.id,
                'name': newConfig.storeName,
                'slogan': newConfig.slogan,
                'currency_symbol': newConfig.currencySymbol,
                'primary_color_hex': newConfig.primaryColorHex,
                'hotline': newConfig.hotline,
                'address': newConfig.address,
                'store_type': _storeType.name,
              })
              .select('id')
              .single()
              .timeout(const Duration(seconds: 8));
          final service = ref.read(storeServiceProvider);
          if (service is SupabaseStoreService) {
            service.activeStoreId = inserted['id'] as String?;
          }
        }
      }

      await ref.read(activeStoreConfigProvider.notifier).switchStore(newConfig);

      if (!mounted) return;
      setState(() => _isSaving = false);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi khi khởi tạo cửa hàng: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thiết lập Cửa hàng mới',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Khởi tạo thương hiệu White-Label',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Cấu hình thông tin nhận diện cửa hàng và thiết lập giao diện storefront.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Tên cửa hàng *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập tên cửa hàng'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _sloganController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Slogan',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<StoreType>(
                        initialValue: _storeType,
                        decoration: const InputDecoration(
                          labelText: 'Ngành hàng',
                          border: OutlineInputBorder(),
                        ),
                        items: StoreType.values
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t.name.toUpperCase()),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _storeType = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _hotlineController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Hotline',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Địa chỉ',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _isSaving ? null : _createStore,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Hoàn tất & Vào Admin'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

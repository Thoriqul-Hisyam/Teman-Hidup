import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../providers/vehicles_provider.dart';
import '../providers/reminders_provider.dart';
import '../models/models.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<VehiclesProvider>(context, listen: false).fetchVehicles();
    });
  }

  void _openAddVehicleSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _VehicleFormSheet(),
    );
  }

  void _openEditVehicleSheet(BuildContext context, Vehicle vehicle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _VehicleFormSheet(vehicle: vehicle),
    );
  }

  void _deleteVehicle(BuildContext context, Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Vehicle'),
        content: Text('Are you sure you want to delete ${vehicle.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final nav = Navigator.of(ctx);
              final ok = await Provider.of<VehiclesProvider>(context, listen: false)
                  .deleteVehicle(vehicle.id);
              nav.pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Vehicle deleted' : 'Failed to delete vehicle'),
                  backgroundColor: ok ? AppTheme.successGreen : AppTheme.errorRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicleProvider = Provider.of<VehiclesProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF090B12) : AppTheme.lightGray,
      appBar: AppBar(
        title: const Text(
          'Vehicle Manager',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: vehicleProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vehicleProvider.vehicles.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.directions_car_filled_outlined,
                        size: 72,
                        color: const Color(0xFF8A93A5).withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No vehicles registered',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: (isDark ? Colors.white : AppTheme.primaryBlack).withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tap the "+" button below to register a vehicle',
                        style: TextStyle(color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 96),
                  itemCount: vehicleProvider.vehicles.length,
                  itemBuilder: (context, index) {
                    final vehicle = vehicleProvider.vehicles[index];
                    return _VehicleCard(
                      vehicle: vehicle,
                      onEdit: () => _openEditVehicleSheet(context, vehicle),
                      onDelete: () => _deleteVehicle(context, vehicle),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddVehicleSheet(context),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VehicleCard({
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _buildProgressBar({
    required BuildContext context,
    required String label,
    required double progress,
    required String statusText,
    required Color activeColor,
  }) {
    final displayProgress = progress.clamp(0.0, 1.0);
    final percentVal = (progress * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: progress >= 1.0 ? AppTheme.errorRed : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: displayProgress,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.topRight,
          child: Text(
            '$percentVal% Used',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: progress >= 0.9 ? AppTheme.errorRed : const Color(0xFF8A93A5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpiryRow({
    required String label,
    required DateTime? expiryDate,
  }) {
    if (expiryDate == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
          const Text('Not set', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF8A93A5))),
        ],
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    final daysRemaining = exp.difference(today).inDays;

    Color badgeColor;
    String status;

    if (daysRemaining < 0) {
      badgeColor = AppTheme.errorRed;
      status = 'Expired';
    } else if (daysRemaining <= 30) {
      badgeColor = const Color(0xFFF2B84B); // Yellow
      status = '$daysRemaining days left';
    } else {
      badgeColor = AppTheme.successGreen;
      status = DateFormat('dd MMM yyyy').format(expiryDate);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: badgeColor.withValues(alpha: 0.2), width: 1),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Maintenance progress math
    final maintenanceRange = vehicle.nextServiceOdo - vehicle.lastServiceOdo;
    final traveledForMaintenance = vehicle.odometer - vehicle.lastServiceOdo;
    final maintenanceProgress = maintenanceRange <= 0 ? 0.0 : traveledForMaintenance / maintenanceRange;

    // Oil progress math
    final oilRange = vehicle.oilChangeDueOdo - vehicle.lastServiceOdo;
    final traveledForOil = vehicle.odometer - vehicle.lastServiceOdo;
    final oilProgress = oilRange <= 0 ? 0.0 : traveledForOil / oilRange;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.premiumSurfaceDecoration(context: context, radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    // License plate style badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        vehicle.licensePlate.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryBlue, size: 22),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorRed, size: 22),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Odometer reading
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Current Odometer',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              Text(
                '${NumberFormat('#,###').format(vehicle.odometer)} km',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 0.8),

          // Progress status indicators
          _buildProgressBar(
            context: context,
            label: 'Maintenance Cycle',
            progress: maintenanceProgress,
            statusText: '${NumberFormat('#,###').format(vehicle.nextServiceOdo - vehicle.odometer)} km left',
            activeColor: maintenanceProgress >= 1.0
                ? AppTheme.errorRed
                : (maintenanceProgress >= 0.9 ? const Color(0xFFF2B84B) : AppTheme.primaryBlue),
          ),
          const SizedBox(height: 16),
          _buildProgressBar(
            context: context,
            label: 'Engine Oil Life',
            progress: oilProgress,
            statusText: '${NumberFormat('#,###').format(vehicle.oilChangeDueOdo - vehicle.odometer)} km left',
            activeColor: oilProgress >= 1.0
                ? AppTheme.errorRed
                : (oilProgress >= 0.9 ? const Color(0xFFF2B84B) : AppTheme.successGreen),
          ),
          const Divider(height: 32, thickness: 0.8),

          // Document Expirations
          const Text(
            'Documents Expiry Check',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildExpiryRow(label: 'Vehicle Tax Expiry', expiryDate: vehicle.taxExpiry),
          const SizedBox(height: 10),
          _buildExpiryRow(label: 'STNK Expiry', expiryDate: vehicle.stnkExpiry),
          const SizedBox(height: 10),
          _buildExpiryRow(label: 'SIM Expiry', expiryDate: vehicle.simExpiry),
        ],
      ),
    );
  }
}

class _VehicleFormSheet extends StatefulWidget {
  final Vehicle? vehicle;

  const _VehicleFormSheet({this.vehicle});

  @override
  State<_VehicleFormSheet> createState() => _VehicleFormSheetState();
}

class _VehicleFormSheetState extends State<_VehicleFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _plateController;
  late TextEditingController _odoController;
  late TextEditingController _lastServiceController;
  late TextEditingController _nextServiceController;
  late TextEditingController _oilController;

  DateTime? _taxExpiry;
  DateTime? _stnkExpiry;
  DateTime? _simExpiry;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    _nameController = TextEditingController(text: v?.name ?? '');
    _plateController = TextEditingController(text: v?.licensePlate ?? '');
    _odoController = TextEditingController(text: v != null ? '${v.odometer}' : '');
    _lastServiceController = TextEditingController(text: v != null ? '${v.lastServiceOdo}' : '');
    _nextServiceController = TextEditingController(text: v != null ? '${v.nextServiceOdo}' : '');
    _oilController = TextEditingController(text: v != null ? '${v.oilChangeDueOdo}' : '');

    _taxExpiry = v?.taxExpiry;
    _stnkExpiry = v?.stnkExpiry;
    _simExpiry = v?.simExpiry;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _odoController.dispose();
    _lastServiceController.dispose();
    _nextServiceController.dispose();
    _oilController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, String field) async {
    DateTime initial = DateTime.now().add(const Duration(days: 365));
    if (field == 'tax' && _taxExpiry != null) initial = _taxExpiry!;
    if (field == 'stnk' && _stnkExpiry != null) initial = _stnkExpiry!;
    if (field == 'sim' && _simExpiry != null) initial = _simExpiry!;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );

    if (picked != null) {
      setState(() {
        if (field == 'tax') _taxExpiry = picked;
        if (field == 'stnk') _stnkExpiry = picked;
        if (field == 'sim') _simExpiry = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = Provider.of<VehiclesProvider>(context, listen: false);
    final remindersProvider = Provider.of<RemindersProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final name = _nameController.text.trim();
    final plate = _plateController.text.trim();
    final odo = int.parse(_odoController.text.trim());
    final lastS = int.parse(_lastServiceController.text.trim());
    final nextS = int.parse(_nextServiceController.text.trim());
    final oil = int.parse(_oilController.text.trim());

    bool ok;
    if (widget.vehicle != null) {
      ok = await provider.updateVehicle(
        widget.vehicle!.id,
        name: name,
        licensePlate: plate,
        odometer: odo,
        lastServiceOdo: lastS,
        nextServiceOdo: nextS,
        oilChangeDueOdo: oil,
        taxExpiry: _taxExpiry,
        stnkExpiry: _stnkExpiry,
        simExpiry: _simExpiry,
      );
    } else {
      ok = await provider.addVehicle(
        name: name,
        licensePlate: plate,
        odometer: odo,
        lastServiceOdo: lastS,
        nextServiceOdo: nextS,
        oilChangeDueOdo: oil,
        taxExpiry: _taxExpiry,
        stnkExpiry: _stnkExpiry,
        simExpiry: _simExpiry,
      );
    }

    if (ok) {
      try {
        Future<void> syncReminder({
          required String title,
          required String message,
          required String type,
          required DateTime? expiryDate,
        }) async {
          final existingIdx = remindersProvider.reminders.indexWhere((r) => r.title == title);
          if (expiryDate == null) {
            if (existingIdx != -1) {
              await remindersProvider.deleteReminder(remindersProvider.reminders[existingIdx].id);
            }
          } else {
            if (existingIdx != -1) {
              final existing = remindersProvider.reminders[existingIdx];
              if (existing.triggerTime.year != expiryDate.year ||
                  existing.triggerTime.month != expiryDate.month ||
                  existing.triggerTime.day != expiryDate.day ||
                  existing.type != type) {
                await remindersProvider.deleteReminder(existing.id);
                await remindersProvider.addReminder(
                  title: title,
                  message: message,
                  type: type,
                  triggerTime: expiryDate,
                  intervalDays: 0,
                );
              }
            } else {
              await remindersProvider.addReminder(
                title: title,
                message: message,
                type: type,
                triggerTime: expiryDate,
                intervalDays: 0,
              );
            }
          }
        }

        await syncReminder(
          title: 'Pajak $name',
          message: 'Masa berlaku Pajak Tahunan kendaraan $name ($plate) berakhir hari ini.',
          type: 'yearly',
          expiryDate: _taxExpiry,
        );

        await syncReminder(
          title: 'STNK $name',
          message: 'Masa berlaku STNK 5 Tahunan kendaraan $name ($plate) berakhir hari ini.',
          type: 'once',
          expiryDate: _stnkExpiry,
        );

        await syncReminder(
          title: 'SIM $name',
          message: 'Masa berlaku SIM kendaraan $name berakhir hari ini. Segera lakukan perpanjangan.',
          type: 'once',
          expiryDate: _simExpiry,
        );
      } catch (_) {
        // Fail-safe if reminders provider fails
      }
    }

    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Vehicle details saved' : 'Registration failed'),
        backgroundColor: ok ? AppTheme.successGreen : AppTheme.errorRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.vehicle != null ? 'Edit Vehicle Details' : 'Register New Vehicle',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Fields grid or single fields
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Vehicle Name (e.g. Honda Vario 160)',
                  prefixIcon: Icon(Icons.directions_car_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _plateController,
                decoration: const InputDecoration(
                  labelText: 'License Plate Number',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a plate' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _odoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Odometer (km)',
                        prefixIcon: Icon(Icons.speed_rounded),
                      ),
                      validator: (val) => val == null || int.tryParse(val.trim()) == null ? 'Invalid km' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lastServiceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Last Service (km)',
                        prefixIcon: Icon(Icons.build_outlined),
                      ),
                      validator: (val) => val == null || int.tryParse(val.trim()) == null ? 'Invalid km' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nextServiceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Next Service (km)',
                        prefixIcon: Icon(Icons.notifications_outlined),
                      ),
                      validator: (val) => val == null || int.tryParse(val.trim()) == null ? 'Invalid km' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _oilController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Next Oil Change (km)',
                        prefixIcon: Icon(Icons.opacity_rounded),
                      ),
                      validator: (val) => val == null || int.tryParse(val.trim()) == null ? 'Invalid km' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Date Expirations
              const Text(
                'Legal Documents Expiry Dates',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ExpiryDateSelector(
                      label: 'Vehicle Tax',
                      selectedDate: _taxExpiry,
                      onTap: () => _selectDate(context, 'tax'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ExpiryDateSelector(
                      label: 'STNK Expiry',
                      selectedDate: _stnkExpiry,
                      onTap: () => _selectDate(context, 'stnk'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ExpiryDateSelector(
                      label: 'SIM Expiry',
                      selectedDate: _simExpiry,
                      onTap: () => _selectDate(context, 'sim'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text(
                  'Save Vehicle Details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpiryDateSelector extends StatelessWidget {
  final String label;
  final DateTime? selectedDate;
  final VoidCallback onTap;

  const _ExpiryDateSelector({
    required this.label,
    required this.selectedDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.lightGray,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 4),
            Text(
              selectedDate != null ? DateFormat('dd/MM/yy').format(selectedDate!) : 'Set Date',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selectedDate != null ? AppTheme.primaryBlue : const Color(0xFF8A93A5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

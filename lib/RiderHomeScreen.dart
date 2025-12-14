import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'constants.dart';
import 'profilescreen.dart';

class RiderHomeScreen extends StatefulWidget {
  final String riderName;
  const RiderHomeScreen({super.key, required this.riderName});

  @override
  State<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends State<RiderHomeScreen> {
  int _selectedIndex = 0;
  final List<Map<String, dynamic>> _scannedParcels = [];

  final List<Widget> _widgetOptions = <Widget>[];

  @override
  void initState() {
    super.initState();
    _widgetOptions.addAll([
      _RiderDashboardTab(
        scannedParcels: _scannedParcels,
        onParcelScanned: _onParcelScanned,
      ),
      const _HistoryTab(),
      const _NotificationTab(),
    ]);
  }

  void _onParcelScanned(String qrData) {
    setState(() {
      _scannedParcels.add({
        'qr_code': qrData,
        'scanned_at': DateTime.now(),
        'status': 'pending',
      });
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget currentBody = _widgetOptions.elementAt(_selectedIndex);

    return Scaffold(
      backgroundColor: AppColors.darkSlateBlue,
      appBar: AppBar(
        title: Text(
          'Hello  ${widget.riderName}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.darkSlateBlue,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),

      body: _selectedIndex == 0
          ? Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: _selectedIndex == 0
                          ? const BorderRadius.only(
                              topLeft: Radius.circular(30.0),
                              topRight: Radius.circular(30.0),
                            )
                          : BorderRadius.zero,
                    ),
                    child: currentBody,
                  ),
                ),
              ],
            )
          : currentBody,

      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(
            icon: Icon(Icons.notification_add),
            label: 'Notifications',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: AppColors.goldenYellow,
        unselectedItemColor: AppColors.charcoalBlack.withOpacity(0.7),
        backgroundColor: Colors.white,
        onTap: _onItemTapped,
        selectedFontSize: 12,
        unselectedFontSize: 10,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}

class _RiderDashboardTab extends StatelessWidget {
  final List<Map<String, dynamic>> scannedParcels;
  final Function(String) onParcelScanned;

  const _RiderDashboardTab({
    required this.scannedParcels,
    required this.onParcelScanned,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 25.0,
              vertical: 30.0,
            ),
            decoration: const BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(30.0),
                topRight: Radius.circular(30.0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ParcelTypeCard(
                  title: 'Scan Parcel QR',
                  subtitle: 'Scan the parcel QR code to update status.',
                  icon: Icons.qr_code_scanner,
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const _QRScannerScreen(),
                      ),
                    );
                    if (result != null) {
                      onParcelScanned(result);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✅ Parcel scanned: $result'),
                          backgroundColor: Colors.green,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 15),

                _ParcelTypeCard(
                  title: 'My Assigned Deliveries',
                  subtitle: 'View the list of parcels assigned to you.',
                  icon: Icons.delivery_dining,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _MyAssignedDeliveriesScreen(
                          scannedParcels: scannedParcels,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 15),

                const SizedBox(height: 20),
                // Blue and White space divider
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.darkSlateBlue, Colors.white],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 20),

                const SizedBox(height: 10),
                const Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.charcoalBlack,
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _PromoCard(
                        title: 'Delivery Map',
                        subtitle: 'Navigate to next pickup/drop-off.',
                        backgroundColor: AppColors.darkSlateBlue.withOpacity(
                          0.8,
                        ),
                        onTap: () {},
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _PromoCard(
                        title: 'Support',
                        subtitle: 'Contact dispatch or support team.',
                        backgroundColor: AppColors.goldenYellow,
                        onTap: () {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QRScannerScreen extends StatefulWidget {
  const _QRScannerScreen();

  @override
  State<_QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<_QRScannerScreen> {
  late MobileScannerController cameraController;
  bool _isPermissionGranted = false;
  String _scanResult = '';
  bool _scannedSuccessfully = false;

  @override
  void initState() {
    super.initState();
    cameraController = MobileScannerController();
    _checkAndRequestCameraPermission();
  }

  Future<void> _checkAndRequestCameraPermission() async {
    try {
      print('🔍 Checking camera permission status...');
      final currentStatus = await Permission.camera.status;
      print('📱 Current permission status: $currentStatus');

      if (currentStatus.isGranted) {
        print('✅ Camera permission already granted');
        if (mounted) {
          setState(() {
            _isPermissionGranted = true;
          });
        }
      } else if (currentStatus.isDenied) {
        print('❌ Permission denied, showing permission request button');
      } else if (currentStatus.isPermanentlyDenied) {
        print('❌ Permission permanently denied');
        if (mounted) {
          _showOpenAppSettingsDialog();
        }
      }
    } catch (e) {
      print('❌ Error checking permission: $e');
    }
  }

  Future<void> _requestCameraPermission() async {
    try {
      print('📱 Requesting camera permission...');
      final PermissionStatus status = await Permission.camera.request();

      print('📱 Permission request completed');
      print('📱 Status: $status');
      print('📱 Is Granted: ${status.isGranted}');

      if (mounted) {
        setState(() {
          _isPermissionGranted = status.isGranted;
        });

        if (status.isGranted) {
          print('✅ Camera permission granted successfully');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Camera permission granted!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        } else if (status.isDenied) {
          print('❌ Camera permission denied by user');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Camera permission is required'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        } else if (status.isPermanentlyDenied) {
          print('❌ Camera permission permanently denied');
          _showOpenAppSettingsDialog();
        }
      }
    } catch (e) {
      print('❌ Error requesting permission: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showOpenAppSettingsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Camera Permission'),
        content: const Text(
          'Camera permission is permanently denied. '
          'Please enable it in app settings to scan QR codes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              openAppSettings();
              Navigator.pop(context);
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scannedSuccessfully) return;

    final List<Barcode> barcodes = capture.barcodes;

    if (barcodes.isNotEmpty) {
      final scannedValue = barcodes.first.rawValue;

      if (scannedValue != null) {
        setState(() {
          _scannedSuccessfully = true;
          _scanResult = scannedValue;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ QR Scanned: $scannedValue'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.pop(context, scannedValue);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Parcel QR Code'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.charcoalBlack,
      body: !_isPermissionGranted
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.camera_alt,
                    size: 80,
                    color: AppColors.goldenYellow,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Camera Permission Required',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.0),
                    child: Text(
                      'This app needs camera access to scan QR codes.\nPlease grant the permission to continue.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton.icon(
                    onPressed: _requestCameraPermission,
                    icon: const Icon(Icons.check),
                    label: const Text('Grant Permission'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.goldenYellow,
                      foregroundColor: AppColors.darkSlateBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : _scannedSuccessfully
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: Colors.greenAccent,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Scan Complete',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Card(
                      color: Colors.white,
                      elevation: 5,
                      child: Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Text(
                          _scanResult,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.charcoalBlack,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : MobileScanner(controller: cameraController, onDetect: _onDetect),
    );
  }
}

class _ParcelTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ParcelTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(15.0),
          child: Row(
            children: [
              Icon(icon, size: 30, color: AppColors.darkSlateBlue),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.charcoalBlack,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.charcoalBlack.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyAssignedDeliveriesScreen extends StatelessWidget {
  final List<Map<String, dynamic>> scannedParcels;

  const _MyAssignedDeliveriesScreen({required this.scannedParcels});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Assigned Deliveries'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.lightGrey,
      body: scannedParcels.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.inbox,
                    size: 80,
                    color: AppColors.goldenYellow,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'No Parcels Scanned Yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkSlateBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Scan a parcel QR code to see it here',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.charcoalBlack,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(15),
              itemCount: scannedParcels.length,
              itemBuilder: (context, index) {
                final parcel = scannedParcels[index];
                final scannedAt = parcel['scanned_at'] as DateTime;
                final status = parcel['status'] as String;

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.only(bottom: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Parcel ${index + 1}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkSlateBlue,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                // color: status == 'pending'
                                //   ? Colors.orange
                                //    : Colors.green,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 15),
                        _buildDetailRow('QR Code:', parcel['qr_code']),
                        _buildDetailRow(
                          'Scanned At:',
                          '${scannedAt.hour}:${scannedAt.minute.toString().padLeft(2, '0')} - ${scannedAt.day}/${scannedAt.month}/${scannedAt.year}',
                        ),
                        const SizedBox(height: 15),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.charcoalBlack,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.charcoalBlack),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final VoidCallback onTap;

  const _PromoCard({
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(15.0),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.darkSlateBlue,
      child: const Center(
        child: Text(
          'Delivery History Goes Here',
          style: TextStyle(fontSize: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _NotificationTab extends StatelessWidget {
  const _NotificationTab();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.darkSlateBlue,
      child: const Center(
        child: Text(
          'Notifications Are Not Available Yet',
          style: TextStyle(fontSize: 20, color: Colors.white),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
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

  final List<Widget> _widgetOptions = <Widget>[
    const _RiderDashboardTab(), 
    const _HistoryTab(), 
    const _NotificationTab() 
  ];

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
          'Hello,Rider  ${widget.riderName}',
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
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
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
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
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
  const _RiderDashboardTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 30.0),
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
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const _QRScannerScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 15),

                _ParcelTypeCard(
                  title: 'My Assigned Deliveries',
                  subtitle: 'View the list of parcels assigned to you.',
                  icon: Icons.delivery_dining,
                  onTap: () {
                  
                  },
                ),
                const SizedBox(height: 15),
                _ParcelTypeCard(
                  title: 'Today\'s Summary',
                  subtitle: 'View your daily delivery count and earnings.',
                  icon: Icons.monetization_on_outlined,
                  onTap: () {
                
                  },
                ),

                const SizedBox(height: 30),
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
                        backgroundColor: AppColors.darkSlateBlue.withOpacity(0.8),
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
  String _scanResult = 'Scanning...';
  bool _isScanning = true;

  @override
  void initState() {
    super.initState();
    _startScanSimulation();
  }

  void _startScanSimulation() {
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanResult =
            ' Scan Successful!\nParcel ID: PKG-2025-4521\nNext Action: Ready for Delivery';
      });
      
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Parcel QR Code'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.charcoalBlack,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
         
            Container(
              height: 300,
              width: 300,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.goldenYellow, width: 3),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isScanning ? Icons.qr_code_scanner : Icons.check_circle_outline,
                      size: 80,
                      color: _isScanning ? AppColors.goldenYellow : Colors.greenAccent,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isScanning ? 'Place QR Code in the Box' : 'Scan Complete',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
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
                      fontSize: 16,
                      color: AppColors.charcoalBlack,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white70,
              ),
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


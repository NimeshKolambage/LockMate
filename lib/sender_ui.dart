import 'package:flutter/material.dart';
import 'constants.dart'; 
import 'login.dart ';
import 'profilescreen.dart';

class SenderHomeScreen extends StatefulWidget {
  final String senderName;
  const SenderHomeScreen({super.key, required this.senderName});

  @override
  State<SenderHomeScreen> createState() => _SenderHomeScreenState();
}

class _SenderHomeScreenState extends State<SenderHomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _widgetOptions = <Widget>[
    const _SenderDashboardTab(),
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
          'Hello, ${widget.senderName}!',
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
                      color: AppColors.darkSlateBlue, 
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
            icon: Icon(Icons.home),
            label: 'Home',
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

class _SenderDashboardTab extends StatelessWidget {
  const _SenderDashboardTab();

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
                  title: 'Dilivery Request',
                  subtitle: 'Request a new parcel for delivery.',
                  icon: Icons.local_shipping_outlined, 
                  onTap: () {
                    Navigator.push(
                     context,
                     MaterialPageRoute(
                       builder: (context) => const _SendParcelFormScreen(), 
                     ),
                   );
                  },
                ),
                const SizedBox(height: 15),
                _ParcelTypeCard(
                  title: 'Assigned Parcels',
                  subtitle: 'View parcels assigned to you for delivery.',
                  icon: Icons.pending_actions,
                  onTap: () {},
                ),
                const SizedBox(height: 15),
                _ParcelTypeCard(
                  title: 'Track Parcel',
                  subtitle: 'Track your parcel in real-time.',
                  icon: Icons.map,
                 onTap: () {
                   Navigator.push(
                     context,
                     MaterialPageRoute(
                       builder: (context) => const _TrackParcelFormScreen(), 
                     ),
                   );
                 },
                ),

                const SizedBox(height: 30),
                const Text(
                  'More User Helps',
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
                        title: 'User Analytics',
                        subtitle: 'dataintelligent analysis',
                        backgroundColor: AppColors.goldenYellow,
                        onTap: () {},
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _PromoCard(
                        title: 'People Finder',
                        subtitle: 'Find people and view their details easily',
                        backgroundColor: AppColors.darkSlateBlue.withOpacity(0.8),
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

class _SendParcelFormScreen extends StatelessWidget {
  const _SendParcelFormScreen();

  Widget _buildInputField({
    required String labelText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: labelText,
        prefixIcon: Icon(icon, color: AppColors.darkSlateBlue),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.charcoalBlack),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: AppColors.darkSlateBlue.withOpacity(0.5),
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.goldenYellow,
            width: 2.0,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      ),
      style: const TextStyle(fontSize: 16, color: AppColors.charcoalBlack),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Delivery Request'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.lightGrey,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter Shipment Details',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.darkSlateBlue,
              ),
            ),
            const SizedBox(height: 20),
            _buildInputField(
              labelText: 'Receiver\'s Name',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Receiver\'s Phone Number',
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Receiver\'s Address',
              icon: Icons.location_on_outlined,
              maxLines: 3,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Parcel Description',
              icon: Icons.description_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 15),
            _buildInputField(
              labelText: 'Weight (kg)',
              icon: Icons.scale,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Send Parcel button tapped!')),
                  );
                },
                icon: const Icon(Icons.local_shipping, color: Colors.white),
                label: const Text(
                  'Confirm Send',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldenYellow,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackParcelFormScreen extends StatefulWidget {
  const _TrackParcelFormScreen();

  @override
  State<_TrackParcelFormScreen> createState() => _TrackParcelFormScreenState();
}

class _TrackParcelFormScreenState extends State<_TrackParcelFormScreen> {
  final TextEditingController _trackingIdController = TextEditingController();
  String _trackingStatus = 'Enter Tracking ID above';

  void _trackParcel() {
    String trackingId = _trackingIdController.text;
    if (trackingId.isEmpty) {
      setState(() {
        _trackingStatus = 'Please enter a Tracking ID.';
      });
      return;
    }

    setState(() {
      _trackingStatus = 'Tracking ID: $trackingId\nFetching status...';
    });

    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        if (trackingId == 'XYZ123') {
          _trackingStatus = 'Tracking ID: XYZ123\nStatus: In Transit \nLast Update: Warehouse A, 10:30 AM';
        } else if (trackingId == 'ABC456') {
          _trackingStatus = 'Tracking ID: ABC456\nStatus: Delivered \nDelivered by: John Doe, 02:15 PM';
        } else if (trackingId == 'DEF789') {
          _trackingStatus = 'Tracking ID: DEF789\nStatus: Pending Pickup \nLocation: Sender\'s address';
        }
        else if (trackingId == 'REC001') {
          _trackingStatus = 'Tracking ID: REC001\nStatus: Received from Receiver \nProcessing: Incoming shipment check';
        }
        else {
          _trackingStatus = 'Tracking ID: $trackingId\nStatus: Not Found ';
        }
      });
    });
  }

  @override
  void dispose() {
    _trackingIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Your Parcel'),
        backgroundColor: AppColors.darkSlateBlue,
      ),
      backgroundColor: AppColors.lightGrey,
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Real-Time Tracking',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.darkSlateBlue,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _trackingIdController,
              decoration: InputDecoration(
                labelText: 'Enter Tracking ID',
                prefixIcon: const Icon(Icons.qr_code_rounded, color: AppColors.darkSlateBlue),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: AppColors.darkSlateBlue.withOpacity(0.5),
                    width: 1.0,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.goldenYellow,
                    width: 2.0,
                  ),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: _trackParcel,
                icon: const Icon(Icons.search, color: Colors.white),
                label: const Text(
                  'Track Parcel',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkSlateBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 5,
                ),
              ),
            ),
            const SizedBox(height: 30),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Status:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.charcoalBlack,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _trackingStatus,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.charcoalBlack,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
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
    return const Center(
      child: Text(
        'Shipment History Goes Here',
        style: TextStyle(fontSize: 20, color: Color.fromARGB(255, 255, 255, 255)),
      ),
    );
  }
}


class _NotificationTab extends StatelessWidget {
  const _NotificationTab();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
          'Notification not availble',
        style: TextStyle(fontSize: 20, color: Color.fromARGB(255, 255, 255, 255)),
      ),
    );
  }
}

